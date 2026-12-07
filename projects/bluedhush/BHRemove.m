// BHRemove.m — 074 去广三页（路线 A：展示时机 hidden + 高度补偿）
//
// 073 事故复盘（真机证据）：路线 B（0.6s 全树扫描 + hidden + frame 归零 + beginUpdates/performBatchUpdates）
//   ① 藏 cell 塌不了行高 —— 行高由表/集合视图按数据源算，藏视图只会留白洞；
//   ② 宿主一刷新就重建 —— 扫描器与宿主拉锯，肉眼“闪回”；
//   ③ 我的页（UICollectionView）滚动中每 0.6s performBatchUpdates + 归零 frame，
//      把 contentSize/contentOffset 弄不一致 → UIKit 钳制 offset → didScroll → 宿主设回 → 无限重入 → 栈溢出闪退
//      （Blued-2026-12-07-171708.ips：__NSFireTimer 栈底，setContentOffset 重入 6 次，BluedHush 帧 0 个）。
// 本轮全部拆掉，改走：
//   ① 展示时机（willDisplayCell）只 hidden，绝不碰 frame、绝不调重排、滚动中不碰布局；
//   ② 采集统计：每次展示命中目标就累计；并在 CATransaction 结束后把父表/集合一次性 reloadData
//      （reloadData 由 UIKit 自己重新计算行高，cell 高度按内容塌陷 —— 这是“数据源说了算”的正确用法）；
//   ③ 目标类从 dump 抓取（不硬编码），未在 dump 出现的类自然不会被处理。
#import "BHRemove.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>
#import <stdarg.h>

// ---- 日志：统一走 BHOverlay 的 BHLog（写 Documents/BHOverlay.log），073 只走 NSLog 导致日志 0 行 ----
#ifdef __cplusplus
extern "C" void BHLog(NSString *fmt, ...);
#else
extern void BHLog(NSString *fmt, ...);
#endif

static NSMutableSet<NSString *> *gBHHiddenClasses = nil;   // 本次已处理过的类
static NSMutableSet<UIView *> *gBHScheduledReload = nil;   // 待 reload 的父视图

static void BHRemoveLog(NSString *fmt, ...) {
    va_list args;
    va_start(args, fmt);
    NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:args];
    va_end(args);
    BHLog(@"[BHRemove] %@", msg);
}

// ---------- 目标类判定（全部来自真机 BHViewDump，前缀/全名匹配）----------

static BOOL BHIsNearbyTarget(NSString *cls) {
    if ([cls containsString:@"BDNearbySceneMatching"]) return YES;   // L1939/L1942/L1952/L1962
    if ([cls isEqualToString:@"BDNearbyTopFixNowView"]) return YES;  // L1992 等你聊天
    if ([cls isEqualToString:@"BDNearbyTopFixCallTableViewCell"]) return YES; // L1838
    if ([cls isEqualToString:@"BDNearbyTopFixAtTheMomentView_V2"]) return YES; // L2016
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

// 按当前开关判断这个类该不该去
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

// 在 CATransaction 结束后统一 reload（不在滚动/布局过程中直接动布局）
static void BHScheduleReload(UIView *container) {
    if (!container) return;
    if (!gBHScheduledReload) gBHScheduledReload = [NSMutableSet set];
    if ([gBHScheduledReload containsObject:container]) return;
    [gBHScheduledReload addObject:container];
    __weak UIView *weakContainer = container;
    void (^commit)(void) = ^{
        UIView *c = weakContainer;
        if (!c) return;
        [gBHScheduledReload removeObject:c];
        if ([c isKindOfClass:[UITableView class]]) {
            [(UITableView *)c reloadData];
        } else if ([c isKindOfClass:[UICollectionView class]]) {
            [(UICollectionView *)c reloadData];
        }
    };
    [CATransaction begin];
    [CATransaction setCompletionBlock:commit];
    [CATransaction commit];
}

@implementation BHRemove

+ (void)install {
    static BHRemove *shared = nil;
    if (shared) return;
    shared = [[BHRemove alloc] init];
    if (!gBHHiddenClasses) gBHHiddenClasses = [NSMutableSet set];
    BHRemoveLog(@"installed (74: willDisplay hidden + reloadData, no frame touching)");
}

// 单个视图或 cell 进来时统一走这里
+ (void)handleView:(UIView *)view {
    if (!view) return;
    NSString *cls = NSStringFromClass([view class]);
    if (!BHShouldRemoveClass(cls)) return;

    if ([gBHHiddenClasses containsObject:cls]) {
        // 同一类已记过日志，只做隐藏
    } else {
        [gBHHiddenClasses addObject:cls];
        BHRemoveLog(@"removed %@", cls);
    }

    // 铁律：只 hidden，不碰 frame、不调重排、不动 contentOffset
    if (!view.hidden) view.hidden = YES;

    // 让父容器在本次 runloop 结束后重新走一遍数据源（cell 高度会被重新计算）
    UIView *p = view.superview;
    while (p && ![p isKindOfClass:[UITableView class]] && ![p isKindOfClass:[UICollectionView class]]) {
        p = p.superview;
    }
    if (p) BHScheduleReload(p);
}

@end