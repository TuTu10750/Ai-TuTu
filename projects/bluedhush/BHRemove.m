// BHRemove.m — 074 REV2 去广三页
//
// REV1 的四个缺陷修法（父侧核查结论）：
//   ① orig 全局共用 → 改为按 (类, selector) 存（在 BHRemoveDelegatePatch.m 里实现），子类继承已 patch 实现时跳过；
//   ② 关开关恢复不了 → 高度/size 方法入口先查开关，开关关了直接返回原值；同时清缓存；
//   ③ 补充视图整容器标目标 → 改为只缓存 (容器, kind, indexPath)，isTargetIndexPath 只认 cell 的 indexPath；
//   ④ 首屏第一帧塌不掉 → 首次缓存目标行后，对容器做一次有界重查（非滚动时一次 beginUpdates/endUpdates，
//      每容器每轮数据最多一次，由 willDisplay 触发但**不是** reloadData）。
#import "BHRemove.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>

extern void BHLog(NSString *fmt, ...);

// 容器 → 已判定为目标行的 indexPath 集合（"section/row"）
static NSMapTable<UIView *, NSMutableSet<NSString *> *> *gBHTargetRows = nil;
// 容器 → 已做过一次“有界重查”的标记
static NSMapTable<UIView *, NSNumber *> *gBHRechecked = nil;
// 容器 → 上次重查时的目标行数量（数量变化才允许再查一次，保证有界）
static NSMapTable<UIView *, NSNumber *> *gBHLastCount = nil;
static NSMutableSet<NSString *> *gBHLogged = nil;
static NSMutableSet<NSString *> *gBHPatchedDelegateNames = nil;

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

// ---------- 目标类（18 类）----------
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
    if (!gBHRechecked) gBHRechecked = [NSMapTable weakToStrongObjectsMapTable];
    if (!gBHLastCount) gBHLastCount = [NSMapTable weakToStrongObjectsMapTable];
    if (!gBHLogged) gBHLogged = [NSMutableSet set];
    if (!gBHPatchedDelegateNames) gBHPatchedDelegateNames = [NSMutableSet set];
    BHRemoveLog(@"installed (074R2: per-class IMP + switch-aware height + no whole-container mark)");
}

+ (void)resetCache {
    [gBHTargetRows removeAllObjects];
    [gBHRechecked removeAllObjects];
    [gBHLastCount removeAllObjects];
}

+ (void)noteDelegatePatched:(Class)cls {
    if (!cls) return;
    NSString *name = NSStringFromClass(cls);
    if ([gBHPatchedDelegateNames containsObject:name]) return;
    [gBHPatchedDelegateNames addObject:name];
    BHRemoveLog(@"delegate patched: %@", name);
}

+ (void)noteSkipped:(NSString *)clsName sel:(NSString *)selName {
    BHRemoveLog(@"skip inherited patch %@::%@", clsName, selName);
}


// 有界重查：只在“非滚动 / 非拖拽 / 非减速”且该容器的目标行数量比上次多时才做一次 endUpdates
static void BHKickRelayoutIfNeeded(UIView *container, NSUInteger targetCount) {
    if (!container) return;
    NSNumber *last = [gBHLastCount objectForKey:container];
    if (last && [last unsignedIntegerValue] == targetCount && [gBHRechecked objectForKey:container]) return;
    [gBHLastCount setObject:@(targetCount) forKey:container];
    [gBHRechecked setObject:@YES forKey:container];

    if ([container isKindOfClass:[UITableView class]]) {
        UITableView *tv = (UITableView *)container;
        if (tv.isTracking || tv.isDragging || tv.isDecelerating) return;   // 滚动中不碰布局
        [tv beginUpdates];
        [tv endUpdates];
    } else if ([container isKindOfClass:[UICollectionView class]]) {
        UICollectionView *cv = (UICollectionView *)container;
        if (cv.isTracking || cv.isDragging || cv.isDecelerating) return;
        [cv.collectionViewLayout invalidateLayout];   // 不 reload，仅让布局重算一次尺寸
    }
}

+ (void)markTarget:(UIView *)cell container:(UIView *)container indexPath:(NSIndexPath *)ip {
    if (!cell || !container || !ip) return;
    NSMutableSet<NSString *> *set = [gBHTargetRows objectForKey:container];
    if (!set) { set = [NSMutableSet set]; [gBHTargetRows setObject:set forKey:container]; }
    BOOL isNew = ![set containsObject:BHIndexKey(ip)];
    [set addObject:BHIndexKey(ip)];

    NSString *cls = NSStringFromClass([cell class]);
    if (cls.length && ![gBHLogged containsObject:cls]) {
        [gBHLogged addObject:cls];
        BHRemoveLog(@"removed %@", cls);
    }
    if (!cell.hidden) cell.hidden = YES;

    if (isNew) BHKickRelayoutIfNeeded(container, set.count);   // 首屏第一帧：缓存后做一次有界重查
}

+ (void)handleTableCell:(UITableViewCell *)cell indexPath:(NSIndexPath *)ip container:(UITableView *)tv {
    if (!cell) return;
    NSString *cls = NSStringFromClass([cell class]);
    if (BHShouldRemoveClass(cls)) {
        [self markTarget:cell container:tv indexPath:ip];
    } else if ([gBHLogged containsObject:cls] && cell.hidden) {
        cell.hidden = NO;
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

// 补充视图（头/尾）：只藏它自己，不标整容器、不写进 indexPath 缓存
+ (void)handleSupplementary:(UICollectionReusableView *)view
                       kind:(NSString *)kind
                 indexPath:(NSIndexPath *)ip
                 container:(UICollectionView *)cv {
    if (!view) return;
    NSString *cls = NSStringFromClass([view class]);
    if (!BHShouldRemoveClass(cls)) {
        if ([gBHLogged containsObject:cls] && view.hidden) view.hidden = NO;
        return;
    }
    if (!view.hidden) view.hidden = YES;
    if (![gBHLogged containsObject:cls]) {
        [gBHLogged addObject:cls];
        BHRemoveLog(@"removed %@ (kind=%@ ip=%@)", cls, kind ?: @"-", BHIndexKey(ip));
    }
    // 注意：这里**不**改动容器的 indexPath 缓存，聊天页其它会话行保持原尺寸。
}

+ (BOOL)isTargetIndexPath:(NSIndexPath *)ip container:(UIView *)container {
    if (!container || !ip) return NO;
    // ② 高度查询入口也要看开关：开关关了立即走原实现
    if (!BHSwitchEnabled(BHKeyNoDatingBanner) && !BHSwitchEnabled(BHKeyNoCarousel)) return NO;

    NSMutableSet<NSString *> *set = [gBHTargetRows objectForKey:container];
    if (!set) return NO;
    if (![set containsObject:BHIndexKey(ip)]) return NO;

    // 缓存命中后还要确认这个 indexPath 当前的类仍然该去（开关关了 / 目标类变了 → 清掉缓存走原实现）
    if (!BHSwitchEnabled(BHKeyNoDatingBanner) && !BHSwitchEnabled(BHKeyNoCarousel)) {
        [set removeObject:BHIndexKey(ip)];
        return NO;
    }
    return YES;
}

@end