// BHRemove.m — 074 REV1 去广三页（delegate 层 willDisplay 藏 + 行高/size 塌零）
//
// 074 翻车原因（父侧核查已证）：
//   ① 钩子挂错类：willDisplayCell:forRowAtIndexPath: 不存在于 UITableView 上（UIKit 发给 delegate，
//      方法名是 tableView:willDisplayCell:forRowAtIndexPath:），074 的 handleView: 一次都不会被调用；
//   ② 只 hidden 不塌行高 —— 白洞照旧；
//   ③ reloadData 由 willDisplay 触发、无终止条件 —— 无界循环；
//   ④ 被藏的 cell 复用到正常行时没有恢复 hidden=NO —— 正常内容消失。
// REV1：
//   - 钩子全部挪到 delegate 对象上（见 BHRemoveDelegatePatch.m，setDelegate: 拦截 + 运行时方法替换）；
//   - 高度锚定式决定“是否目标行”：willDisplay 命中目标 cell 时记下该 (容器 + indexPath)，
//     delegate 的 heightForRow / sizeForItem 先查缓存（首屏第一帧会比 willDisplay 早，那时查不到，
//     保持原高度，第二帧起塌零 —— 结果文件如实写明这一点）；
//   - 删除 reloadData / CATransaction 排队；
//   - 非目标 cell 一律 hidden=NO（只恢复我们藏过的类，不乱动其它属性）。
#import "BHRemove.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>

extern void BHLog(NSString *fmt, ...);

// 容器 → 已判定为目标行的 indexPath 集合
static NSMapTable<UIView *, NSMutableSet<NSString *> *> *gBHTargetRows = nil;
// 容器 → 已判定为目标（整块）的标记
static NSMapTable<UIView *, NSNumber *> *gBHTargetContainers = nil;
static NSMutableSet<NSString *> *gBHLogged = nil;
static NSMutableSet<NSString *> *gBHPatchedDelegates = nil;

static void BHRemoveLog(NSString *fmt, ...) {
    va_list args;
    va_start(args, fmt);
    NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:args];
    va_end(args);
    BHLog(@"[BHRemove] %@", msg);
}

static NSString *BHIndexKey(NSIndexPath *ip) {
    if (!ip) return @"-1/-1";
    return [NSString stringWithFormat:@"%ld/%ld", (long)ip.section, (long)ip.row];
}

// ---------- 目标类（18 类，来自真机 BHViewDump）----------

static BOOL BHIsNearbyTarget(NSString *cls) {
    if ([cls containsString:@"BDNearbySceneMatching"]) return YES;
    if ([cls isEqualToString:@"BDNearbyTopFixNowView"]) return YES;
    if ([cls isEqualToString:@"BDNearbyTopFixCallTableViewCell"]) return YES;
    if ([cls isEqualToString:@"BDNearbyTopFixAtTheMomentView_V2"]) return YES;
    return NO;
}

static BOOL BHIsChatTarget(NSString *cls) {
    if ([cls isEqualToString:@"BDSessionCallLiveHeader"]) return YES;
    if ([cls containsString:@"BDSessionCallLiveCardView"]) return YES;
    if ([cls containsString:@"BDSessionCallLiveItemCell"]) return YES;
    return NO;
}

static BOOL BHIsMineTarget(NSString *cls) {
    if ([cls isEqualToString:@"BDMineBannerCell"]) return YES;
    if ([cls isEqualToString:@"BDMineBannerTwoImageCollectionViewCell"]) return YES;
    if ([cls isEqualToString:@"BDMineServiceCollectionCell3"]) return YES;
    if ([cls isEqualToString:@"BDMineWalletCollectionCell3"]) return YES;
    if ([cls isEqualToString:@"BDOtherServiceCollectionCell"]) return YES;
    if ([cls isEqualToString:@"BDLiveServiceCollectionCell3"]) return YES;
    if ([cls isEqualToString:@"BDHealthServiceCollectionCell"]) return YES;
    if ([cls isEqualToString:@"BDMenHealthCareCenterCollectionViewCell"]) return YES;
    return NO;
}

static BOOL BHIsCarouselTarget(NSString *cls) {
    if ([cls isEqualToString:@"BDMineVipCarouselCardView"]) return YES;
    if ([cls isEqualToString:@"BDCarouselView"]) return YES;
    return NO;
}

static BOOL BHShouldRemoveClass(NSString *cls) {
    if (!cls.length) return NO;
    if (BHIsNearbyTarget(cls) || BHIsChatTarget(cls) || BHIsMineTarget(cls)) {
        return BHSwitchEnabled(BHKeyNoDatingBanner);
    }
    if (BHIsCarouselTarget(cls)) {
        return BHSwitchEnabled(BHKeyNoCarousel);
    }
    return NO;
}

@implementation BHRemove

+ (void)install {
    if (!gBHTargetRows) gBHTargetRows = [NSMapTable weakToStrongObjectsMapTable];
    if (!gBHTargetContainers) gBHTargetContainers = [NSMapTable weakToStrongObjectsMapTable];
    if (!gBHLogged) gBHLogged = [NSMutableSet set];
    if (!gBHPatchedDelegates) gBHPatchedDelegates = [NSMutableSet set];
    BHRemoveLog(@"installed (074R1: delegate-level willDisplay + height 0; no reloadData)");
    // delegate patch 的安装由 BHRemoveDelegatePatch.m 的 constructor 完成（先于这里）
}

+ (void)noteDelegatePatched:(Class)cls {
    if (!cls) return;
    NSString *name = NSStringFromClass(cls);
    if ([gBHPatchedDelegates containsObject:name]) return;
    [gBHPatchedDelegates addObject:name];
    BHRemoveLog(@"delegate patched: %@", name);
}

// 找最近的表/集合容器
static UIView *BHFindContainer(UIView *view) {
    UIView *p = view.superview;
    while (p && ![p isKindOfClass:[UITableView class]] && ![p isKindOfClass:[UICollectionView class]]) {
        p = p.superview;
    }
    return p;
}

// willDisplay 命中目标：记 indexPath，并 hidden（只 hidden）
+ (void)markTarget:(UIView *)cell container:(UIView *)container indexPath:(NSIndexPath *)ip {
    if (!cell || !container || !ip) return;
    NSMutableSet<NSString *> *set = [gBHTargetRows objectForKey:container];
    if (!set) { set = [NSMutableSet set]; [gBHTargetRows setObject:set forKey:container]; }
    [set addObject:BHIndexKey(ip)];

    NSString *cls = NSStringFromClass([cell class]);
    if (cls.length && ![gBHLogged containsObject:cls]) {
        [gBHLogged addObject:cls];
        BHRemoveLog(@"removed %@", cls);
    }
    if (!cell.hidden) cell.hidden = YES;
}

+ (void)convertToZero {
    // no-op：高度塌零由 delegate 的 heightForRow/sizeForItem 覆盖方法完成
}

+ (void)handleView:(UIView *)view {
    if (!view) return;
    NSString *cls = NSStringFromClass([view class]);
    if (!BHShouldRemoveClass(cls)) {
        // 复用泄漏修正：非目标 cell 必须恢复可见（只恢复我们自己藏过的类）
        if ([gBHLogged containsObject:cls] && view.hidden) view.hidden = NO;
        return;
    }
    UIView *container = BHFindContainer(view);
    if (!container) { if (!view.hidden) view.hidden = YES; return; }
    // supplementary view 之类没有 indexPath 的场景：整块容器标记为目标
    [gBHTargetContainers setObject:@YES forKey:container];
    if (!view.hidden) view.hidden = YES;
    if (![gBHLogged containsObject:cls]) {
        [gBHLogged addObject:cls];
        BHRemoveLog(@"removed %@", cls);
    }
}

+ (void)handleTableCell:(UITableViewCell *)cell indexPath:(NSIndexPath *)ip container:(UITableView *)tv {
    if (!cell) return;
    NSString *cls = NSStringFromClass([cell class]);
    if (BHShouldRemoveClass(cls)) {
        [self markTarget:cell container:tv indexPath:ip];
    } else if ([gBHLogged containsObject:cls] && cell.hidden) {
        cell.hidden = NO;   // 复用泄漏修正
    }
}

+ (void)handleCollectionCell:(UICollectionViewCell *)cell indexPath:(NSIndexPath *)ip container:(UICollectionView *)cv {
    if (!cell) return;
    NSString *cls = NSStringFromClass([cell class]);
    if (BHShouldRemoveClass(cls)) {
        [self markTarget:cell container:cv indexPath:ip];
    } else if ([gBHLogged containsObject:cls] && cell.hidden) {
        cell.hidden = NO;
    }
}

+ (BOOL)isTargetIndexPath:(NSIndexPath *)ip container:(UIView *)container {
    if (!container || !ip) return NO;
    if ([gBHTargetContainers objectForKey:container]) return YES;
    NSMutableSet<NSString *> *set = [gBHTargetRows objectForKey:container];
    if (!set) return NO;
    return [set containsObject:BHIndexKey(ip)];
}

@end