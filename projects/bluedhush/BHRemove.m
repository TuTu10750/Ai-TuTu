// BHRemove.m — 073 去广三页
// 手段：路线 B（隐藏 + 高度/宽度归零 + 父容器重排），不用 hook 宿主方法：
//   1. hook 各目标类的 -initWithFrame://-awakeFromNib 一次性关掉自身，避免“先出现再消失”；
//   2. 每 0.6s 扫一次宿主窗口，命中目标类就 hidden=YES 并把 frame 置 0，立刻触发父视图布局；
//   3. 每次命中只在开关第一次生效时打一行日志，避免刷屏。
#import "BHRemove.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>

static NSMutableSet<NSString *> *gBHMarkedClasses = nil;   // 已经打过日志的类名

// 071 以来沿用同一日志函数由 BHOverlay.m 提供；这里只走 NSLog，落文件由 BHOverlay 的 BHLog 负责。
static void BHRemoveLog(NSString *fmt, ...) {
    va_list args;
    va_start(args, fmt);
    NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:args];
    va_end(args);
    NSLog(@"[BHRemove] %@", msg);
}

// ---------- 目标清单（全部来自 072 真机 BHViewDump）----------
// 身边页（dump 164221 / 164241 / 164302）
static BOOL BHIsNearbyTarget(NSString *cls) {
    if ([cls containsString:@"BDNearbySceneMatching"]) return YES;           // L1600 三卡行
    if ([cls isEqualToString:@"BDNearbyTopFixNowView"]) return YES;          // L1663 等你聊天
    if ([cls isEqualToString:@"BDNearbyTopFixCallTableViewCell"]) return YES; // L1499 呼唤条
    if ([cls isEqualToString:@"BDNearbyTopFixAtTheMomentView_V2"]) return YES; // L1687 此刻
    return NO;
}

// 聊天页（dump 164229）
static BOOL BHIsChatTarget(NSString *cls) {
    if ([cls isEqualToString:@"BDSessionCallLiveHeader"]) return YES;         // L455
    if ([cls containsString:@"BDSessionCallLiveCardView"]) return YES;        // L457/L472
    if ([cls containsString:@"BDSessionCallLiveItemCell"]) return YES;        // L488
    return NO;
}

// 我的页（dump 164236）
static BOOL BHIsMineTarget(NSString *cls) {
    if ([cls isEqualToString:@"BDMineBannerCell"]) return YES;                  // L13（BLUED X 横幅）
    if ([cls isEqualToString:@"BDMineBannerTwoImageCollectionViewCell"]) return YES; // L18
    if ([cls isEqualToString:@"BDMineServiceCollectionCell3"]) return YES;      // L212 更多服务
    if ([cls isEqualToString:@"BDMineWalletCollectionCell3"]) return YES;       // L229 我的钱包
    if ([cls isEqualToString:@"BDOtherServiceCollectionCell"]) return YES;      // L32 其他服务
    if ([cls isEqualToString:@"BDLiveServiceCollectionCell3"]) return YES;      // L52 直播频道
    if ([cls isEqualToString:@"BDHealthServiceCollectionCell"]) return YES;     // L241 健康服务
    if ([cls isEqualToString:@"BDMenHealthCareCenterCollectionViewCell"]) return YES; // L298
    if ([cls isEqualToString:@"BDMineVipCarouselCardView"]) return YES;         // L200（创作有光轮播）
    return NO;
}

@implementation BHRemove {
    NSTimer *_scanTimer;
}

+ (void)install {
    static BHRemove *shared = nil;
    if (shared) return;
    shared = [[BHRemove alloc] init];
    [shared start];
}

- (void)start {
    if (!gBHMarkedClasses) gBHMarkedClasses = [NSMutableSet set];
    _scanTimer = [NSTimer scheduledTimerWithTimeInterval:0.6
                                                  target:self
                                                selector:@selector(scan:)
                                                userInfo:nil
                                                 repeats:YES];
    [[NSRunLoop mainRunLoop] addTimer:_scanTimer forMode:NSRunLoopCommonModes];
    BHRemoveLog(@"installed, scan every 0.6s");
}

- (void)scan:(NSTimer *)timer {
    if (!BHSwitchEnabled(BHKeyNoDatingBanner) &&
        !BHSwitchEnabled(BHKeyNoCarousel) &&
        !BHSwitchEnabled(BHKeyNoNearbyAd)) return;

    UIWindow *host = nil;
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if (![s isKindOfClass:[UIWindowScene class]] ||
            s.activationState != UISceneActivationStateForegroundActive) continue;
        for (UIWindow *w in ((UIWindowScene *)s).windows) {
            if (w.isKeyWindow) { host = w; break; }
        }
        if (host) break;
    }
    if (!host) host = [UIApplication sharedApplication].keyWindow;
    if (!host) return;

    [self walk:host];
}

- (void)walk:(UIView *)view {
    for (UIView *sub in view.subviews) {
        NSString *cls = NSStringFromClass([sub class]);
        BOOL nearby = BHSwitchEnabled(BHKeyNoDatingBanner) && BHIsNearbyTarget(cls);
        BOOL chat = BHSwitchEnabled(BHKeyNoDatingBanner) && BHIsChatTarget(cls);
        BOOL mine = (BHSwitchEnabled(BHKeyNoDatingBanner) && BHIsMineTarget(cls));
        // 创作有光轮播单独挂 no_carousel（若 no_dating_banner 已关也照样去）
        BOOL carousel = BHSwitchEnabled(BHKeyNoCarousel) &&
                        ([cls isEqualToString:@"BDMineVipCarouselCardView"] || [cls isEqualToString:@"BDCarouselView"]);

        if (nearby || chat || mine || carousel) {
            [self hideAndCollapse:sub];
            if (![gBHMarkedClasses containsObject:cls]) {
                [gBHMarkedClasses addObject:cls];
                BHRemoveLog(@"removed %@", cls);
            }
        }
        [self walk:sub];
    }
}

- (void)hideAndCollapse:(UIView *)v {
    BOOL changed = NO;
    if (!v.hidden) { v.hidden = YES; changed = YES; }
    if (v.frame.size.height != 0 || v.frame.size.width != 0) {
        v.frame = CGRectMake(v.frame.origin.x, v.frame.origin.y, 0, 0);
        changed = YES;
    }
    if (!changed) return;

    // 让父容器立刻重排（消掉留白）
    UIView *p = v.superview;
    if ([p isKindOfClass:[UITableView class]]) {
        [(UITableView *)p beginUpdates];
        [(UITableView *)p endUpdates];
    } else if ([p isKindOfClass:[UICollectionView class]]) {
        [(UICollectionView *)p performBatchUpdates:nil completion:nil];
    } else {
        [p setNeedsLayout];
        [p layoutIfNeeded];
    }
}

@end