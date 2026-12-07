// BHRemove.m — 074 REV3
//
// REV2 三个残留缺陷：
//   ① 子类实例 orig 丢 → 已由 BHRemoveDelegatePatch.m 的「定义方类存 + 沿 superclass 查找」修掉；
//   ② 单开关关闭恢复不了 → 缓存逐行带类别（BHGroupMask），高度/size 查该行自己的开关；
//   ③ 下拉刷新后缓存变脏 → willDisplay 里做自我清理（indexPath 在缓存但 cell 不是目标类 → 剔除 + 有界重查）；
//   ④ 首屏触发器滚动中不消耗 → 滚动中直接 return，不更新计数。
#import "BHRemove.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>

extern void BHLog(NSString *fmt, ...);

typedef NS_ENUM(NSUInteger, BHGroupMask) {
    BHGroupNone = 0,
    BHGroupDatingBanner = 1 << 0,   // no_dating_banner
    BHGroupCarousel = 1 << 1,       // no_carousel
};

// 容器 → { "section/row": @(BHGroupMask) }
static NSMapTable<UIView *, NSMutableDictionary<NSString *, NSNumber *> *> *gBHTargetRows = nil;
// 容器 → 上次触发重查时的目标行数量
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

// ---------- 目标类（18 类）→ 所属开关 ----------
static BHGroupMask BHGroupForClass(NSString *cls) {
    if (!cls.length) return BHGroupNone;
    if ([cls containsString:@"BDNearbySceneMatching"] ||
        [cls isEqualToString:@"BDNearbyTopFixNowView"] ||
        [cls isEqualToString:@"BDNearbyTopFixCallTableViewCell"] ||
        [cls isEqualToString:@"BDNearbyTopFixAtTheMomentView_V2"]) {
        return BHGroupDatingBanner;
    }
    if ([cls isEqualToString:@"BDSessionCallLiveHeader"] ||
        [cls containsString:@"BDSessionCallLiveCardView"] ||
        [cls containsString:@"BDSessionCallLiveItemCell"]) {
        return BHGroupDatingBanner;
    }
    if ([cls isEqualToString:@"BDMineBannerCell"] ||
        [cls isEqualToString:@"BDMineBannerTwoImageCollectionViewCell"] ||
        [cls isEqualToString:@"BDMineServiceCollectionCell3"] ||
        [cls isEqualToString:@"BDMineWalletCollectionCell3"] ||
        [cls isEqualToString:@"BDOtherServiceCollectionCell"] ||
        [cls isEqualToString:@"BDLiveServiceCollectionCell3"] ||
        [cls isEqualToString:@"BDHealthServiceCollectionCell"] ||
        [cls isEqualToString:@"BDMenHealthCareCenterCollectionViewCell"]) {
        return BHGroupDatingBanner;
    }
    if ([cls isEqualToString:@"BDMineVipCarouselCardView"] || [cls isEqualToString:@"BDCarouselView"]) {
        return BHGroupCarousel;
    }
    if ([cls isEqualToString:@"BDMineVipPurchasePrivilegeCardView"]) {
        return BHGroupDatingBanner;
    }
    return BHGroupNone;
}

static BOOL BHGroupSwitchOn(BHGroupMask g) {
    BOOL dating = BHSwitchEnabled(BHKeyNoDatingBanner);
    BOOL carousel = BHSwitchEnabled(BHKeyNoCarousel);
    if ((g & BHGroupDatingBanner) && dating) return YES;
    if ((g & BHGroupCarousel) && carousel) return YES;
    return NO;
}

// 该类现在是否应被去掉（类归属 + 它自己那个开关）
static BOOL BHShouldRemoveClass(NSString *cls, BHGroupMask *outGroup) {
    BHGroupMask g = BHGroupForClass(cls);
    if (outGroup) *outGroup = g;
    if (g == BHGroupNone) return NO;
    return BHGroupSwitchOn(g);
}

@implementation BHRemove

+ (void)install {
    if (!gBHTargetRows) gBHTargetRows = [NSMapTable weakToStrongObjectsMapTable];
    if (!gBHLastCount) gBHLastCount = [NSMapTable weakToStrongObjectsMapTable];
    if (!gBHLogged) gBHLogged = [NSMutableSet set];
    if (!gBHPatchedDelegateNames) gBHPatchedDelegateNames = [NSMutableSet set];
    BHRemoveLog(@"installed (074R3: per-row switch mask + dirty purge + non-consuming scroll)");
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

// 有界重查：滚动中**不消耗**触发机会（不更新计数），等不滚动了再触发
static void BHKickRelayoutIfNeeded(UIView *container, NSUInteger count) {
    if (!container) return;

    if ([container isKindOfClass:[UITableView class]]) {
        UITableView *tv = (UITableView *)container;
        if (tv.isTracking || tv.isDragging || tv.isDecelerating) return;   // 不更新计数、不消耗
    } else if ([container isKindOfClass:[UICollectionView class]]) {
        UICollectionView *cv = (UICollectionView *)container;
        if (cv.isTracking || cv.isDragging || cv.isDecelerating) return;
    }

    NSNumber *last = [gBHLastCount objectForKey:container];
    if (last && [last unsignedIntegerValue] == count) return;   // 目标数没变：不再触发
    [gBHLastCount setObject:@(count) forKey:container];

    if ([container isKindOfClass:[UITableView class]]) {
        UITableView *tv = (UITableView *)container;
        [tv beginUpdates];
        [tv endUpdates];
    } else if ([container isKindOfClass:[UICollectionView class]]) {
        UICollectionView *cv = (UICollectionView *)container;
        [cv.collectionViewLayout invalidateLayout];   // 只重算布局，不 reloadData
    }
}

// 1.1 身边 header 收缩：BDNearbyHeaderView 是高表格的 tableHeaderView（内部嵌套 UITableView 的行已塌 0），
// 行塌 0 后 header 自身高度不会自动缩，白块还在。这里把 header 高度改到内部 TopFixView 的实际底边（一次、非滚动）。
// 从内层容器往上找外层 UITableView（BDNearbyHeaderView 是其 tableHeaderView）
static UITableView *BHOuterTableForContainer(UIView *container) {
    if ([container isKindOfClass:[UITableView class]]) return (UITableView *)container;
    UIView *p = container.superview;
    while (p) {
        if ([p isKindOfClass:[UITableView class]]) return (UITableView *)p;
        p = p.superview;
    }
    return nil;
}

static void BHShrinkNearbyHeader(UIView *container) {
    if (!container) return;
    UITableView *outer = BHOuterTableForContainer(container);
    if (outer) {
        if (outer.isTracking || outer.isDragging || outer.isDecelerating) return;
        UIView *header = outer.tableHeaderView;
        if (header && [NSStringFromClass([header class]) isEqualToString:@"BDNearbyHeaderView"]) {
            CGFloat bottom = 0.0;
            for (UIView *v in header.subviews) {
                if (![NSStringFromClass([v class]) isEqualToString:@"BDNearbyTopFixView"]) continue;
                for (UIView *sub in v.subviews) {
                    if (sub.hidden || sub.alpha < 0.01) continue;
                    CGFloat b = CGRectGetMaxY(sub.frame);
                    if (b > bottom) bottom = b;
                }
                CGRect vf = v.frame;
                vf.size.height = bottom;
                v.frame = vf;
            }
            CGRect hf = header.frame;
            if (fabs(hf.size.height - bottom) < 1.0) return;   // 已相等：不重复写（防循环）
            hf.size.height = bottom;
            header.frame = hf;
            outer.tableHeaderView = header;   // 重新赋值才会让外层表重排（一次，非滚动）
            BHLog(@"[BHRemove] header shrunk to %.1f", bottom);
            return;
        }
    }

    if ([container isKindOfClass:[UITableView class]]) {
        UITableView *tv = (UITableView *)container;
        if (tv.isTracking || tv.isDragging || tv.isDecelerating) return;
        UIView *header = tv.tableHeaderView;
        if (!header) return;
        if (![NSStringFromClass([header class]) isEqualToString:@"BDNearbyHeaderView"]) return;

        // 找内部 BDNearbyTopFixView，用它的内容高度算目标高度
        CGFloat bottom = 0.0;
        for (UIView *v in header.subviews) {
            if ([NSStringFromClass([v class]) isEqualToString:@"BDNearbyTopFixView"]) {
                for (UIView *sub in v.subviews) {
                    if ((sub.hidden || sub.alpha < 0.01)) continue;
                    CGFloat b = CGRectGetMaxY(sub.frame);
                    if (b > bottom) bottom = b;
                }
                CGRect vf = v.frame;
                vf.size.height = bottom;
                v.frame = vf;
            }
        }
        CGFloat newH = bottom > 0.0 ? bottom : 0.0;
        CGRect hf = header.frame;
        if (fabs(hf.size.height - newH) < 1.0) return;   // 已相等，不重复写（防循环）
        hf.size.height = newH;
        header.frame = hf;
        tv.tableHeaderView = header;   // 重新赋值才会重排（一次，非滚动）
        BHLog(@"[BHRemove] header shrunk to %.1f", newH);
    }
}

+ (void)markTarget:(UIView *)cell group:(BHGroupType)group container:(UIView *)container indexPath:(NSIndexPath *)ip {
    if (!cell || !container || !ip) return;
    NSMutableDictionary<NSString *, NSNumber *> *map = [gBHTargetRows objectForKey:container];
    if (!map) { map = [NSMutableDictionary dictionary]; [gBHTargetRows setObject:map forKey:container]; }
    NSString *key = BHIndexKey(ip);
    NSNumber *old = map[key];
    map[key] = @(group);
    BOOL isNew = (old == nil);

    NSString *cls = NSStringFromClass([cell class]);
    if (cls.length && ![gBHLogged containsObject:cls]) {
        [gBHLogged addObject:cls];
        BHRemoveLog(@"removed %@", cls);
    }
    if (!cell.hidden) cell.hidden = YES;

    if (isNew) {
        BHKickRelayoutIfNeeded(container, map.count);
        BHShrinkNearbyHeader(container);
    }
}

// 脏条目自我清理：该 indexPath 在缓存里但当前 cell 不是目标 → 剔除 + 有界重查
+ (void)purgeIfDirty:(NSIndexPath *)ip container:(UIView *)container {
    if (!ip || !container) return;
    NSMutableDictionary<NSString *, NSNumber *> *map = [gBHTargetRows objectForKey:container];
    if (!map) return;
    NSString *key = BHIndexKey(ip);
    if (map[key] == nil) return;
    [map removeObjectForKey:key];
    BHRemoveLog(@"purge dirty ip=%@ on %@", key, NSStringFromClass([container class]));
    BHKickRelayoutIfNeeded(container, map.count);
}

+ (void)handleTableCell:(UITableViewCell *)cell indexPath:(NSIndexPath *)ip container:(UITableView *)tv {
    if (!cell) return;
    NSString *cls = NSStringFromClass([cell class]);
    BHGroupMask g = BHGroupNone;
    if (BHShouldRemoveClass(cls, &g)) {
        [self markTarget:cell group:g container:tv indexPath:ip];
    } else {
        // ① 复用：恢复我们藏过的
        if ([gBHLogged containsObject:cls] && cell.hidden) cell.hidden = NO;
        // ③ 脏条目清理：缓存说这行是目标，但这次展示的不是目标类
        [self purgeIfDirty:ip container:tv];
    }
}

+ (void)handleCollectionCell:(UICollectionViewCell *)cell indexPath:(NSIndexPath *)ip container:(UICollectionView *)cv {
    if (!cell) return;
    NSString *cls = NSStringFromClass([cell class]);
    BHGroupMask g = BHGroupNone;
    if (BHShouldRemoveClass(cls, &g)) {
        [self markTarget:cell group:g container:cv indexPath:ip];
    } else {
        if ([gBHLogged containsObject:cls] && cell.hidden) cell.hidden = NO;
        [self purgeIfDirty:ip container:cv];
    }
}

// 补充视图：只藏自己，不进 indexPath 缓存、不标容器
+ (void)handleSupplementary:(UICollectionReusableView *)view
                       kind:(NSString *)kind
                 indexPath:(NSIndexPath *)ip
                 container:(UICollectionView *)cv {
    if (!view) return;
    NSString *cls = NSStringFromClass([view class]);
    BHGroupMask g = BHGroupNone;
    if (!BHShouldRemoveClass(cls, &g)) {
        if ([gBHLogged containsObject:cls] && view.hidden) view.hidden = NO;
        return;
    }
    if (!view.hidden) view.hidden = YES;
    if (![gBHLogged containsObject:cls]) {
        [gBHLogged addObject:cls];
        BHRemoveLog(@"removed %@ (kind=%@ ip=%@)", cls, kind ?: @"-", BHIndexKey(ip));
    }
}

// ② 高度/size 判定：先查该行自己的开关（逐行带 mask，单开关关闭也能恢复）
+ (BOOL)isTargetIndexPath:(NSIndexPath *)ip container:(UIView *)container {
    if (!container || !ip) return NO;
    NSMutableDictionary<NSString *, NSNumber *> *map = [gBHTargetRows objectForKey:container];
    if (!map) return NO;
    NSString *key = BHIndexKey(ip);
    NSNumber *maskNum = map[key];
    if (!maskNum) return NO;

    BHGroupMask g = (BHGroupMask)[maskNum unsignedIntegerValue];
    if (!BHGroupSwitchOn(g)) {
        // 该行所属开关已关：剔除这条缓存，本次直接走原实现
        [map removeObjectForKey:key];
        BHLog(@"[BHRemove] row off by switch ip=%@ mask=%lu", key, (unsigned long)g);
        return NO;
    }
    return YES;
}

// 供以后开关切换时整体清缓存（本轮保留为 API）
+ (void)resetCache {
    [gBHTargetRows removeAllObjects];
    [gBHLastCount removeAllObjects];
}

@end