// BHRemoveSweep.m — 074 REV4 第二种杀法：key-window 有界遍历，只隐藏、不碰布局
//
// 为什么需要：聊天两卡 BDSessionCallLiveCardView ×2 是 BDSessionCallLiveHeader 的普通 UIView 子视图（不是 cell），
// BDMineVipPurchasePrivilegeCardView / BDSuperCallBannerView4 / BDNearbyTopFixAtTheMomentView_V2 也都是普通 UIView，
// delegate 的 willDisplay 够不着它们。
//
// 红线（073 教训）：只 hidden = YES。不碰 frame、不清零、不调 beginUpdates/performBatchUpdates/setNeedsLayout，
// 不在滚动中动布局。
//
// 触发（事件驱动 + 节流，没有循环定时器）：
//   ① UIView -didAddSubview: 被调用时做一次「0.5 秒节流」的检查（瞬时卡如 BDSuperCallBannerView4 加入即命中）；
//   ② UIApplicationDidBecomeActive / UIWindowDidBecomeKey 各做一次。
#import "BHRemove.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>
#import <UIKit/UIKit.h>

extern void BHLog(NSString *fmt, ...);

static CFTimeInterval gBHLastSweep = 0.0;
static const CFTimeInterval kBHSweepInterval = 0.5;
static NSMutableSet<NSString *> *gBHSweepLogged = nil;

static BOOL BHSweepClass(NSString *cls) {
    if (!cls.length) return NO;
    return [cls isEqualToString:@"BDSessionCallLiveHeader"] ||
           [cls isEqualToString:@"BDSessionCallLiveCardView"] ||
           [cls isEqualToString:@"BDSessionCallLiveItemCell"] ||
           [cls isEqualToString:@"BDMineVipPurchasePrivilegeCardView"] ||
           [cls isEqualToString:@"BDSuperCallBannerView4"] ||
           [cls isEqualToString:@"BDNearbyTopFixAtTheMomentView_V2"] ||
           [cls hasSuffix:@"BDSuperCallBannerPhotoCell"];
}

@implementation BHRemoveSweep

+ (void)install {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        if (!gBHSweepLogged) gBHSweepLogged = [NSMutableSet set];
        Method m = class_getInstanceMethod([UIView class], @selector(didAddSubview:));
        if (m) {
            IMP orig = method_getImplementation(m);
            IMP newImp = imp_implementationWithBlock(^(UIView *self, UIView *sub) {
                ((void (*)(id, SEL, UIView *))orig)(self, @selector(didAddSubview:), sub);
                [BHRemoveSweep sweepThrottled];
            });
            method_setImplementation(m, newImp);
        }
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *n) {
            [BHRemoveSweep sweepNow];
        }];
        [[NSNotificationCenter defaultCenter] addObserverForName:UIWindowDidBecomeKeyNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *n) {
            [BHRemoveSweep sweepNow];
        }];
        BHLog(@"[BHRemove] sweep installed (didAddSubview throttled 0.5s + activate)");
    });
}

+ (void)sweepThrottled {
    CFTimeInterval now = CACurrentMediaTime();
    if (now - gBHLastSweep < kBHSweepInterval) return;
    gBHLastSweep = now;
    [self sweepNow];
}

+ (void)sweepNow {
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
    [self walk:host depth:0];
}

+ (void)walk:(UIView *)view depth:(NSInteger)depth {
    if (!view || depth > 40) return;
    for (UIView *sub in view.subviews) {
        NSString *cls = NSStringFromClass([sub class]);
        BOOL hit = BHSweepClass(cls);
        if ([cls isEqualToString:@"BDNewNavigationTitleView"]) {
            CGFloat x = sub.frame.origin.x;
            if (x > 40.0 && x < 120.0) hit = YES;   // 「深圳」在 x=69；「交友」在 x=9，绝不动
        }
        if (hit) {
            if (BHSwitchEnabled(BHKeyNoDatingBanner)) {
                if (!sub.hidden) sub.hidden = YES;
                if (![gBHSweepLogged containsObject:cls]) {
                    [gBHSweepLogged addObject:cls];
                    BHLog(@"[BHRemove] removed %@", cls);
                }
            } else if (sub.hidden) {
                sub.hidden = NO;   // 开关关了：恢复（重进页面即生效）
            }
        }
        [self walk:sub depth:depth + 1];
    }
}

@end