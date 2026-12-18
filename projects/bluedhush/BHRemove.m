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
    BHGroupNearbyAd = 1 << 2,       // no_nearby_ad（身边三卡片，与 sweep 扫藏路径同一个 key）
    BHGroupMineVip = 1 << 3,        // no_mine_vip（我的页 VIP 蓝卡，与数据层/扫藏同一个 key）
    BHGroupMineService = 1 << 4,    // REV16 §1.4：no_mine_service（我的页 8 个服务 cell，三路同 key）
};

// 容器 → { "section/row": @(BHGroupMask) }
static NSMapTable<UIView *, NSMutableDictionary<NSString *, NSNumber *> *> *gBHTargetRows = nil;
// REV15 §1.6：容器 → { "section/row": @(当时该 section 的 numberOfRows) }——残留行判定用
static NSMapTable<UIView *, NSMutableDictionary<NSString *, NSNumber *> *> *gBHTargetRowsCount = nil;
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
    // REV15 §1.2：三卡片从 BHGroupDatingBanner 改映到 BHGroupNearbyAd（只动这一支；
    // TopFixNowView / TopFixCallTableViewCell / TopFixAtTheMomentView_V2 三类无新证据，仍走横幅组，不顺手改）
    if ([cls containsString:@"BDNearbySceneMatching"]) {
        return BHGroupNearbyAd;
    }
    if ([cls isEqualToString:@"BDNearbyTopFixNowView"] ||
        [cls isEqualToString:@"BDNearbyTopFixCallTableViewCell"] ||
        [cls isEqualToString:@"BDNearbyTopFixAtTheMomentView_V2"]) {
        return BHGroupDatingBanner;
    }
    if ([cls isEqualToString:@"BDSessionCallLiveHeader"] ||
        [cls containsString:@"BDSessionCallLiveCardView"] ||
        [cls containsString:@"BDSessionCallLiveItemCell"]) {
        return BHGroupDatingBanner;
    }
    // REV16 §1.4：我的页 8 个服务 cell 从「横幅」组改映到「我的服务」组——
    // 它们的高度/藏行门控必须是 no_mine_service，与数据层 numberOfItems 的 BHKeyNoMineService 同一个 key。
    if ([cls isEqualToString:@"BDMineBannerCell"] ||
        [cls isEqualToString:@"BDMineBannerTwoImageCollectionViewCell"] ||
        [cls isEqualToString:@"BDMineServiceCollectionCell3"] ||
        [cls isEqualToString:@"BDMineWalletCollectionCell3"] ||
        [cls isEqualToString:@"BDOtherServiceCollectionCell"] ||
        [cls isEqualToString:@"BDLiveServiceCollectionCell3"] ||
        [cls isEqualToString:@"BDHealthServiceCollectionCell"] ||
        [cls isEqualToString:@"BDMenHealthCareCenterCollectionViewCell"]) {
        return BHGroupMineService;
    }
    if ([cls isEqualToString:@"BDMineVipCarouselCardView"] || [cls isEqualToString:@"BDCarouselView"]) {
        return BHGroupCarousel;
    }
    // REV15 §1.2 第 3 点：蓝卡核对结论——isTargetIndexPath 全仓唯一调用点是 bh_table_heightRow
    // （BHRemoveDelegatePatch.m:156，UITableView 行高路径）；我的页蓝卡在 UICollectionView 里，
    // 走的是 bh_coll_sizeItem / M-3 那一套，不经过这条高度路径。这条映射实际永不命中，
    // 但仍按功能对齐改成 BHGroupMineVip（与扫藏路径/data 层同一个 no_mine_vip key），避免将来接上时错配。
    if ([cls isEqualToString:@"BDMineVipPurchasePrivilegeCardView"]) {
        return BHGroupMineVip;
    }
    // REV5 1.3：推广卡进目标表（主杀法仍是遍历，这里让目标表完整）
    if ([cls isEqualToString:@"BDSuperCallBannerView4"] || [cls hasSuffix:@"BDSuperCallBannerPhotoCell"]) {
        return BHGroupDatingBanner;
    }
    return BHGroupNone;
}

static BOOL BHGroupSwitchOn(BHGroupMask g) {
    // REV15 §1.2：每一组的 key 必须与 sweep 扫藏路径（BHSweepGatingKey）是同一个，两路一起开/关
    if ((g & BHGroupDatingBanner) && BHSwitchEnabled(BHKeyNoDatingBanner)) return YES;
    if ((g & BHGroupCarousel) && BHSwitchEnabled(BHKeyNoCarousel)) return YES;
    if ((g & BHGroupNearbyAd) && BHSwitchEnabled(BHKeyNoNearbyAd)) return YES;   // 三卡片：与扫藏同 key
    if ((g & BHGroupMineVip) && BHSwitchEnabled(BHKeyNoMineVip)) return YES;     // 蓝卡：与扫藏同 key
    if ((g & BHGroupMineService) && BHSwitchEnabled(BHKeyNoMineService)) return YES;   // REV16 §1.4：服务 cell 三路同 key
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
    BHRemoveLog(@"installed (%@: per-row switch mask + dirty purge + non-consuming scroll)", BHCurrentBuildTag());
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
// REV5：查表从 container.superview 开始（跳过容器自己——身边目标 cell 在 BDNearbyTopFixView 内嵌表里），
// 沿 superview 往上找「tableHeaderView 的类名是 BDNearbyHeaderView」的那张外层表；找不到就什么都不改。
static UITableView *BHOuterHeaderTableFor(UIView *container) {
    UIView *p = container ? container.superview : nil;
    while (p) {
        if ([p isKindOfClass:[UITableView class]]) {
            UITableView *tv = (UITableView *)p;
            UIView *h = tv.tableHeaderView;
            if (h && [NSStringFromClass([h class]) isEqualToString:@"BDNearbyHeaderView"]) return tv;
        }
        p = p.superview;
    }
    return nil;
}

// 塌掉后的实际内容高度：用内嵌表的 contentSize（行已塌 0，contentSize 跟着缩），而不是 frame.maxY
static CGFloat BHNestedTableContentHeight(UITableView *tv) {
    if (!tv) return 0.0;
    CGSize cs = tv.contentSize;
    CGFloat h = cs.height;
    // ===== REV19 P0-0（铁律 ⑪）：**删掉 visibleCells** =====
    // 旧注释「改走 visibleCells（不触发建 cell）」是错的——REV18 .ips 实证：visibleCells 在表更新中途
    // 会触发 _updateVisibleCellsNow → 重入 _createPreparedCell → UIKit 抛内部一致性异常 → abort。
    // 建 cell 调用栈里禁调一切会触发 _updateVisibleCellsNow 的 UITableView 访问器
    //（visibleCells、cellForRowAtIndexPath:、indexPathForRow... 等）。
    // 这里不再枚举任何 cell：contentSize 算不出来时直接返回 contentSize 原值（fail-closed，见 P0-1）。
    if (h <= 1.0) {
        // fail-closed：量不出来就不量，返回 0（调用方按 P0-1 三态目标处理，不据此推导高度）
        h = 0.0;
    }
    return h;
}

static void BHShrinkNearbyHeader(UIView *container) {
    if (!container) return;
    UITableView *outer = BHOuterHeaderTableFor(container);
    if (!outer) return;                                   // 结构不对：不动
    if (outer.isTracking || outer.isDragging || outer.isDecelerating) return;

    UIView *header = outer.tableHeaderView;
    if (!header) return;
    if (![NSStringFromClass([header class]) isEqualToString:@"BDNearbyHeaderView"]) return;

    UIView *topFix = nil;
    for (UIView *v in header.subviews) {
        if ([NSStringFromClass([v class]) isEqualToString:@"BDNearbyTopFixView"]) { topFix = v; break; }
    }
    if (!topFix) return;                                  // REV5 缺陷 3：绝不清 0

    // 嵌套表的布局：高度收紧到「塌后内容高度」，不吃它自己的 frame
    for (UIView *v in topFix.subviews) {
        if (v.hidden || v.alpha < 0.01) continue;
        if (![v isKindOfClass:[UITableView class]]) continue;
        UITableView *nt = (UITableView *)v;
        if (nt.isTracking || nt.isDragging || nt.isDecelerating) continue;
        CGFloat ch = BHNestedTableContentHeight(nt);
        if (ch < 1.0) ch = 1.0;
        // REV6 §1.1：把 0–109pt 空顶带折掉 —— 嵌套表 y 从 109 改到 0（只改一次、非滚动、幂等）
        CGFloat sy = 0.0;
        if (fabs(CGRectGetMinY(v.frame) - sy) < 1.0 && fabs(CGRectGetHeight(v.frame) - ch) < 1.0) continue;
        v.frame = CGRectMake(CGRectGetMinX(v.frame), sy, CGRectGetWidth(v.frame), ch);
    }

    // TopFixView 高度 = 未隐藏子视图最大底边（此时嵌套表已收紧）
    CGFloat contentH = 0.0;
    for (UIView *v in topFix.subviews) {
        if (v.hidden || v.alpha < 0.01) continue;
        CGFloat b = CGRectGetMaxY(v.frame);
        if (b > contentH) contentH = b;
    }
    if (contentH <= 1.0) return;                          // 算不出来：不动
    CGRect tff = topFix.frame;
    if (fabs(tff.size.height - contentH) >= 1.0) {
        tff.size.height = contentH;
        topFix.frame = tff;
    }

    // 外层 header 高度收紧（1pt 容差幂等，防循环）
    CGRect hf = header.frame;
    if (fabs(hf.size.height - contentH) < 1.0) return;
    hf.size.height = contentH;
    header.frame = hf;
    outer.tableHeaderView = header;
    BHLog(@"[BHRemove] header shrunk to %.1f", contentH);
}

+ (void)markTarget:(UIView *)cell group:(BHGroupType)group container:(UIView *)container indexPath:(NSIndexPath *)ip {
    if (!cell || !container || !ip) return;
    NSMutableDictionary<NSString *, NSNumber *> *map = [gBHTargetRows objectForKey:container];
    if (!map) { map = [NSMutableDictionary dictionary]; [gBHTargetRows setObject:map forKey:container]; }
    NSString *key = BHIndexKey(ip);
    NSNumber *old = map[key];
    map[key] = @(group);
    BOOL isNew = (old == nil);
    // REV15 §1.6：记下当时该 section 的行数，供残留行判定
    if (!gBHTargetRowsCount) gBHTargetRowsCount = [NSMapTable strongToStrongObjectsMapTable];
    NSMutableDictionary<NSString *, NSNumber *> *cnt = [gBHTargetRowsCount objectForKey:container];
    if (!cnt) { cnt = [NSMutableDictionary dictionary]; [gBHTargetRowsCount setObject:cnt forKey:container]; }
    NSInteger nowRows = -1;
    if ([container isKindOfClass:[UITableView class]]) {
        nowRows = (NSInteger)[(UITableView *)container numberOfRowsInSection:ip.section];
    } else if ([container isKindOfClass:[UICollectionView class]]) {
        nowRows = (NSInteger)[(UICollectionView *)container numberOfItemsInSection:ip.section];
    }
    cnt[key] = @(nowRows);
    BHLog(@"[BHRemove] mark ip=%@ rows@mark=%ld mask=%lu", key, (long)nowRows, (unsigned long)group);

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

// REV15 §1.6：残留行剔除——缓存里记的 indexPath 已经不在当前数据里（row >= 现在的 numberOfRows）就剔除，
// 与「当前布局行」区分开：当前布局行（indexPath 还在数据里）不动，交给开关判定。
+ (NSInteger)purgeResidual:(UIView *)container {
    NSMutableDictionary<NSString *, NSNumber *> *map = [gBHTargetRows objectForKey:container];
    if (!map || !container) return 0;
    NSMutableDictionary<NSString *, NSNumber *> *cnt = [gBHTargetRowsCount objectForKey:container];
    NSArray *keys = [map.allKeys copy];
    NSInteger purged = 0;
    for (NSString *k in keys) {
        NSArray *parts = [k componentsSeparatedByString:@"/"];
        if (parts.count != 2) continue;
        NSInteger sec = [parts[0] integerValue];
        NSInteger row = [parts[1] integerValue];
        NSInteger nowRows = -1;
        if ([container isKindOfClass:[UITableView class]]) {
            nowRows = (NSInteger)[(UITableView *)container numberOfRowsInSection:sec];
        } else if ([container isKindOfClass:[UICollectionView class]]) {
            nowRows = (NSInteger)[(UICollectionView *)container numberOfItemsInSection:sec];
        }
        NSInteger rowsAtMark = cnt[k] ? cnt[k].integerValue : -1;
        if (nowRows >= 0 && row >= nowRows) {
            [map removeObjectForKey:k];
            [cnt removeObjectForKey:k];
            purged++;
            BHLog(@"[BHRemove] purge residual ip=%@ rows@mark=%ld rowsNow=%ld", k, (long)rowsAtMark, (long)nowRows);
        }
    }
    if (purged > 0) BHLog(@"[BHRemove] purge residual total=%ld remain=%lu", (long)purged, (unsigned long)map.count);
    return purged;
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

static BOOL BHCellHasLiveText(UIView *v,int depth){ if(!v||depth>6)return NO;
    if([v isKindOfClass:[UILabel class]]){ NSString *t=((UILabel*)v).text; if(t&&[t containsString:@"看直播"])return YES; }
    for(UIView *sv in v.subviews) if(BHCellHasLiveText(sv,depth+1))return YES; return NO; }
// v58: nearby recommended-users banner (想要聊天…此刻在线等你say hi + avatar strip)
static BOOL BHCellHasRecommendText(UIView *v,int depth){ if(!v||depth>8)return NO;
    if([v isKindOfClass:[UILabel class]]){ NSString *t=((UILabel*)v).text;
        if(t&&([t containsString:@"想要聊天"]||[t containsString:@"此刻在线"]||[t containsString:@"等你say"]||[t containsString:@"等你Say"]))return YES; }
    for(UIView *sv in v.subviews) if(BHCellHasRecommendText(sv,depth+1))return YES; return NO; }
+ (void)handleTableCell:(UITableViewCell *)cell indexPath:(NSIndexPath *)ip container:(UITableView *)tv {
    if (!cell) return;
    NSString *cls = NSStringFromClass([cell class]);
    if(BHSwitchEnabled(BHKeyNoNearbyAd)&&BHCellHasLiveText(cell,0)){ [self markTarget:cell group:BHGroupNearbyAd container:tv indexPath:ip];
        static NSInteger sLive=0; if(++sLive<=5) BHLog(@"[BHRemove] v58 live card blocked cls=%@ ip=%@",cls,BHIndexKey(ip)); return; }
    if(BHSwitchEnabled(BHKeyNoNearbyAd)&&BHCellHasRecommendText(cell,0)){ [self markTarget:cell group:BHGroupNearbyAd container:tv indexPath:ip];
        static NSInteger sRec=0; if(++sRec<=5) BHLog(@"[BHRemove] v58 recommend banner blocked cls=%@ ip=%@",cls,BHIndexKey(ip)); return; }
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
    if(BHSwitchEnabled(BHKeyNoNearbyAd)&&BHCellHasRecommendText(cell,0)){ [self markTarget:cell group:BHGroupNearbyAd container:cv indexPath:ip];
        static NSInteger sRecC=0; if(++sRecC<=5) BHLog(@"[BHRemove] v58 recommend banner blocked cls=%@ ip=%@",cls,BHIndexKey(ip)); return; }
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

// REV15 §1.3：查这个 delegate 类是不是已经被我们 patch 过（BHPatchClass 只在 setDelegate: 时跑，
// 插件加载前就设好的 delegate 永远没 patch——这条查询把「没 patch」这件事写进日志，不再凭猜）。
+ (BOOL)isDelegatePatched:(Class)cls {
    if (!cls) return NO;
    if (!gBHPatchedDelegateNames) return NO;
    return [gBHPatchedDelegateNames containsObject:NSStringFromClass(cls)];
}

// 供以后开关切换时整体清缓存（本轮保留为 API）
+ (void)resetCache {
    [gBHTargetRows removeAllObjects];
    [gBHTargetRowsCount removeAllObjects];
    [gBHLastCount removeAllObjects];
}

@end