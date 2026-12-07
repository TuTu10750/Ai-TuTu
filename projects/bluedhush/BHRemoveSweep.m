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
#import <objc/message.h>
#import <UIKit/UIKit.h>

extern void BHLog(NSString *fmt, ...);
void BHRemoveSweepRunMineProbe(void);
void BHChatKickHeaderRelayout(void);
static void BHRemoveSweepStartMineProbe(void);
NSString *BHCurrentBuildTag(void);

static CFTimeInterval gBHLastSweep = 0.0;
static const CFTimeInterval kBHSweepInterval = 0.5;
static NSMutableSet<NSString *> *gBHSweepLogged = nil;

// REV6 §4.1：粉色心形所在 BDPagView —— 必须「父链里有聊天窗口根视图」+ 位置 (378,100)，不许全窗杀 BDPagView
// （同窗口另有 BDPagView @382,2.5，位置不同，不会误杀）
static BOOL BHSweepHeartView(UIView *v) {
    if (![NSStringFromClass([v class]) isEqualToString:@"BDPagView"]) return NO;
    CGRect f = v.frame;
    if (!(fabs(f.origin.x - 378.0) < 6.0 && fabs(f.origin.y - 100.0) < 6.0)) return NO;
    UIView *p = v.superview;
    while (p) {
        NSString *pc = NSStringFromClass([p class]);
        if ([pc hasPrefix:@"BDChat"] || [pc isEqualToString:@"BDSecurityView"] ||
            [pc isEqualToString:@"BDMessageTableView"]) return YES;
        p = p.superview;
    }
    return NO;
}

// ===== REV9 §1.1：身边 header 的嵌套表 y 必须归 0（REV8 只在 markTarget 时写一次，活实例没吃到）=====
// 每次 sweep 经过 BDNearbyHeaderView 都校验：嵌套表 y != 0 就重写 y=0 + 高度收到内容高度，并重设 tableHeaderView。
static void BHSweepFixNearbyHeader(UIView *header) {
    if (!header) return;
    UIView *topFix = nil;
    for (UIView *v in header.subviews) {
        if ([NSStringFromClass([v class]) isEqualToString:@"BDNearbyTopFixView"]) { topFix = v; break; }
    }
    if (!topFix) return;

    UITableView *nested = nil;
    for (UIView *v in topFix.subviews) {
        if ([v isKindOfClass:[UITableView class]]) { nested = (UITableView *)v; break; }
    }
    if (!nested) return;
    if (nested.isTracking || nested.isDragging || nested.isDecelerating) return;

    // 嵌套表：y 归 0，高度收到 contentSize（兜底未隐藏 cell 行高之和）
    CGFloat ch = nested.contentSize.height;
    if (ch <= 1.0) {
        ch = 0.0;
        for (NSInteger s = 0; s < (NSInteger)nested.numberOfSections; s++) {
            for (NSInteger r = 0; r < (NSInteger)[nested numberOfRowsInSection:s]; r++) {
                UITableViewCell *c = [nested cellForRowAtIndexPath:[NSIndexPath indexPathForRow:r inSection:s]];
                if (c && !c.hidden) ch += (c.frame.size.height > 1.0 ? c.frame.size.height : nested.rowHeight);
            }
        }
    }
    if (ch < 1.0) ch = 1.0;
    CGRect nf = nested.frame;
    BOOL changed = NO;
    if (fabs(nf.origin.y) >= 1.0) { nf.origin.y = 0.0; changed = YES; }
    if (fabs(nf.size.height - ch) >= 1.0) { nf.size.height = ch; changed = YES; }
    if (changed) nested.frame = nf;

    // TopFixView 高度 = 未隐藏子视图最大底边（嵌套表已收紧到 y=0 起）
    CGFloat contentH = 0.0;
    for (UIView *v in topFix.subviews) {
        if (v.hidden || v.alpha < 0.01) continue;
        CGFloat b = CGRectGetMaxY(v.frame);
        if (b > contentH) contentH = b;
    }
    if (contentH <= 1.0) return;
    CGRect tf = topFix.frame;
    if (fabs(tf.size.height - contentH) >= 1.0) { tf.size.height = contentH; topFix.frame = tf; }

    // 外层表：tableHeaderView 高度收紧（1pt 容差幂等）
    UIView *p = header.superview;
    UITableView *outer = nil;
    while (p) {
        if ([p isKindOfClass:[UITableView class]] && ((UITableView *)p).tableHeaderView == header) {
            outer = (UITableView *)p; break;
        }
        p = p.superview;
    }
    if (!outer) return;
    if (outer.isTracking || outer.isDragging || outer.isDecelerating) return;
    CGRect hf = header.frame;
    if (fabs(hf.size.height - contentH) < 1.0) return;
    hf.size.height = contentH;
    header.frame = hf;
    outer.tableHeaderView = header;
    BHLog(@"[BHRemove] nearby header fixed: nestedY=0 nestedH=%.1f headerH=%.1f", ch, contentH);
}

// ===== REV9 §1.5：我的页 header 收缩 =====
// dump 234052 结构：主 UICollectionView(L12) → BDMineHeaderView3(L148，含 BDMineNewHeaderView3@y=252 与 5 张 VIP 卡)
//   5 张 VIP 卡（Operate/Privilege/Purchase/PendingPay/Carousel）全 hidden=1，但 header 高 324pt 一分没缩。
// 做法：header 内所有可见子视图的最大底边作为新高度；只改 header 自身 frame，不碰 collection layout（禁 reloadData）。
static void BHSweepFixMineHeader(UIView *header) {
    if (!header) return;
    CGFloat contentH = 0.0;
    for (UIView *v in header.subviews) {
        if (v.hidden || v.alpha < 0.01) continue;
        CGFloat b = CGRectGetMaxY(v.frame);
        if (b > contentH) contentH = b;
    }
    if (contentH <= 1.0) return;   // 算不出来：不动
    CGRect hf = header.frame;
    if (fabs(hf.size.height - contentH) < 1.0) return;   // 幂等
    hf.size.height = contentH;
    header.frame = hf;
    BHLog(@"[BHRemove] mine header shrunk to %.1f", contentH);
}

static BOOL BHSweepClass(NSString *cls) {
    if (!cls.length) return NO;
    return [cls isEqualToString:@"BDSessionCallLiveHeader"] ||
           [cls isEqualToString:@"BDSessionCallLiveCardView"] ||
           [cls isEqualToString:@"BDSessionCallLiveItemCell"] ||
           [cls isEqualToString:@"BDMineVipPurchasePrivilegeCardView"] ||
           [cls isEqualToString:@"BDSuperCallBannerView4"] ||
           [cls isEqualToString:@"BDNearbyTopFixAtTheMomentView_V2"] ||
           [cls hasSuffix:@"BDSuperCallBannerPhotoCell"] ||
           [cls isEqualToString:@"NewKeyBoard"];
}

// 输入栏心形按钮：NewKeyBoard 内第 4 个 UIButton（x≈301.5,y≈59）——按位置兜底，不按类杀整个键盘
static BOOL BHSweepKeyboardHeart(UIView *v) {
    UIView *p = v.superview;
    while (p && ![NSStringFromClass([p class]) isEqualToString:@"NewKeyBoard"]) p = p.superview;
    if (!p) return NO;
    if (![v isKindOfClass:[UIButton class]]) return NO;
    CGRect f = v.frame;
    return fabs(f.origin.x - 301.5) < 6.0 && fabs(f.origin.y - 59.0) < 6.0;
    // 位置兜底：dump 203100 NewKeyBoard 内 301.5,59 是第 5 个按钮（橙红心形）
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
                // REV5 1.2：全量遍历被节流挡住时，新加进来的子视图**本身立刻检查**（只看它自己的子树），
                // 这样 BDSuperCallBannerView4 加入瞬间就被 catch，不等下一轮全量遍历。
                [BHRemoveSweep inspectSubtree:sub depth:0];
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
        // §8 探查（只记日志，不拨开关）：BDVIPPrivilegeConfigModel is_filter_ads
        Class cfgCls = NSClassFromString(@"BDVIPPrivilegeConfigModel");
        if (cfgCls) {
            id shared = nil;
            if ([cfgCls respondsToSelector:@selector(sharedInstance)]) {
                shared = ((id (*)(id, SEL))objc_msgSend)(cfgCls, @selector(sharedInstance));
            }
            if (shared && [shared respondsToSelector:@selector(is_filter_ads)]) {
                BOOL v = ((BOOL (*)(id, SEL))objc_msgSend)(shared, @selector(is_filter_ads));
                BHLog(@"[BHRemove] probe is_filter_ads = %d", v);
            } else {
                BHLog(@"[BHRemove] probe is_filter_ads: absent");
            }
        } else {
            BHLog(@"[BHRemove] probe BDVIPPrivilegeConfigModel: absent");
        }
        // REV9 §1.8：只读探测第三处 BDPagView @382,2.5（HPGrowingTextView 输入框内），不改隐藏逻辑
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(8.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            UIWindow *host = nil;
            for (UIScene *sc in [UIApplication sharedApplication].connectedScenes) {
                if (![sc isKindOfClass:[UIWindowScene class]] ||
                    sc.activationState != UISceneActivationStateForegroundActive) continue;
                for (UIWindow *w in ((UIWindowScene *)sc).windows) { if (w.isKeyWindow) { host = w; break; } }
                if (host) break;
            }
            if (!host) return;
            NSMutableArray *st = [NSMutableArray arrayWithObject:host];
            while (st.count) {
                UIView *v = [st lastObject];
                [st removeLastObject];
                if ([NSStringFromClass([v class]) isEqualToString:@"BDPagView"]) {
                    CGRect f = v.frame;
                    if (fabs(f.origin.x - 382.0) < 4.0 && fabs(f.origin.y - 2.5) < 4.0) {
                        NSString *sup = v.superview ? NSStringFromClass([v.superview class]) : @"nil";
                        NSString *sup2 = (v.superview && v.superview.superview) ? NSStringFromClass([v.superview.superview class]) : @"nil";
                        BHLog(@"[BHRemove] probe BDPagView@382,2.5: super=%@ super2=%@ hidden=%d size=%@",
                              sup, sup2, v.hidden, NSStringFromCGRect(f));
                    }
                }
                for (UIView *s in v.subviews) [st addObject:s];
            }
        });
        BHRemoveSweepStartMineProbe();   // REV8 §1.2：每 2s 重试，命中即停
        BHLog(@"[BHRemove] sweep installed (%@: didAddSubview throttled 0.5s + activate + install-now)", BHCurrentBuildTag());
        // REV6 §3.1：安装时立即全量遍历一次，不等 didAddSubview/activate 通知（深圳冷启动闪、切页闪现都是第一轮遍历太晚）
        dispatch_async(dispatch_get_main_queue(), ^{
            [BHRemoveSweep sweepNow];
        });
    });
}

// 只走一个新加入子视图的子树（深度上限 40），命中就藏；不碰布局
+ (void)inspectSubtree:(UIView *)root depth:(NSInteger)depth {
    if (!root || depth > 40) return;
    NSString *cls = NSStringFromClass([root class]);
    BOOL hit = BHSweepClass(cls);
    if ([cls isEqualToString:@"BDNewNavigationTitleView"] && [self isNearbyNavTitle:root]) hit = YES;
    if (BHSweepHeartView(root)) hit = YES;
    if (BHSweepKeyboardHeart(root)) hit = YES;
    // NewKeyBoard 自身不藏（会连输入栏一起消失），只藏它里面的心形按钮
    if ([cls isEqualToString:@"NewKeyBoard"]) hit = NO;
    if (hit) {
        if (BHSwitchEnabled(BHKeyNoDatingBanner)) {
            root.hidden = YES;   // 同上：每次都设，不做动作去重
            if (![gBHSweepLogged containsObject:cls]) {
                [gBHSweepLogged addObject:cls];
                BHLog(@"[BHRemove] removed %@", cls);
            }
        }
    }
    if (BHSweepHeartView(root) && root.hidden && ![gBHSweepLogged containsObject:@"BDPagView-heart-sync"]) {
        [gBHSweepLogged addObject:@"BDPagView-heart-sync"];
        BHLog(@"[BHRemove] removed BDPagView (heart, sync on didAddSubview)");   // REV9 §1.7 首帧同步藏的证据行
    }
    if ([cls containsString:@"BDSessionCallLiveCardView"]) BHChatKickHeaderRelayout();   // REV9 §1.3/1.4
    for (UIView *sub in root.subviews) [self inspectSubtree:sub depth:depth + 1];
}

// REV5 1.4：深圳判定加页面限定——必须挂在 BDNewNavigationView 的祖先链里
+ (BOOL)isNearbyNavTitle:(UIView *)view {
    CGFloat x = view.frame.origin.x;
    if (!(x > 40.0 && x < 120.0)) return NO;
    UIView *p = view.superview;
    while (p) {
        if ([NSStringFromClass([p class]) isEqualToString:@"BDNewNavigationView"]) return YES;
        p = p.superview;
    }
    return NO;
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
    BHRemoveSweepRunMineProbe();   // REV8 §1.2：命中即停，未命中由重试定时器兜
}

+ (void)walk:(UIView *)view depth:(NSInteger)depth {
    if (!view || depth > 40) return;
    for (UIView *sub in view.subviews) {
        NSString *cls = NSStringFromClass([sub class]);
        BOOL hit = BHSweepClass(cls);
        if ([cls isEqualToString:@"BDNewNavigationTitleView"]) {
            if ([self isNearbyNavTitle:sub]) hit = YES;
        }
        if (BHSweepHeartView(sub)) hit = YES;
        if (BHSweepKeyboardHeart(sub)) hit = YES;
        if ([cls isEqualToString:@"NewKeyBoard"]) hit = NO;
        if ([cls isEqualToString:@"BDNearbyHeaderView"]) BHSweepFixNearbyHeader(sub);   // REV9 §1.1
        if ([cls isEqualToString:@"BDMineHeaderView3"]) BHSweepFixMineHeader(sub);      // REV9 §1.5
        if ([cls containsString:@"BDSessionCallLiveCardView"]) BHChatKickHeaderRelayout();   // REV9 §1.3
        if (hit) {
            if (BHSwitchEnabled(BHKeyNoDatingBanner)) {
                // REV6 §2.1：每次遍历都要重新设 hidden=YES —— 宿主会复位 disabled，去重只去重日志
                sub.hidden = YES;
                if (![gBHSweepLogged containsObject:cls]) {
                    [gBHSweepLogged addObject:cls];
                    BHLog(@"[BHRemove] removed %@", cls);
                }
            } else if (sub.hidden) {
                sub.hidden = NO;
            }
        }
        [self walk:sub depth:depth + 1];
    }
}

@end


// ======================= REV8 §1.2 我的页结构诊断 =======================
// REV7 死因：诊断嵌在 %ctor 的 1.0s + 再套 6.0s 定时器里，只在 dylib 加载后 ~7 秒跑一次；
// App 启动落在身边页，那时几乎不可能已在“我的”页，于是只记一行 no mine collection 就永远停。
// 本轮：判定放宽（容器类名或祖先链含 BDMine 即可，不要求已有 cell 子视图）+ 每 2 秒重试、命中即停、30 秒放弃。
static BOOL gBHMineProbeDone = NO;
static NSTimer *gBHMineProbeTimer = nil;

// REV9 §1.6：判据改成「后代 cell/header 类前缀」——REV8 的祖先链判据永远命中不了
// （我的页主 collection 及其全部祖先都是通用 UIKit 容器，BDMineHeaderView3 是后代 supplementary view）。
static BOOL BHRemoveSweepIsMineContainer(UIView *v) {
    if (![v isKindOfClass:[UICollectionView class]]) return NO;
    NSMutableArray *stack = [NSMutableArray arrayWithArray:v.subviews];
    int guard = 0;
    while (stack.count && guard++ < 2000) {
        UIView *c = [stack lastObject];
        [stack removeLastObject];
        NSString *cls = NSStringFromClass([c class]);
        if ([cls hasPrefix:@"BDMine"] || [cls hasPrefix:@"BDOtherService"] ||
            [cls hasPrefix:@"BDLiveService"] || [cls hasPrefix:@"BDHealthService"] ||
            [cls hasPrefix:@"BDMenHealthCare"]) {
            return YES;
        }
        for (UIView *s in c.subviews) [stack addObject:s];
    }
    return NO;
}

void BHRemoveSweepRunMineProbe(void) {
    if (gBHMineProbeDone) return;
    UIWindow *host = nil;
    for (UIScene *sc in [UIApplication sharedApplication].connectedScenes) {
        if (![sc isKindOfClass:[UIWindowScene class]] ||
            sc.activationState != UISceneActivationStateForegroundActive) continue;
        for (UIWindow *w in ((UIWindowScene *)sc).windows) { if (w.isKeyWindow) { host = w; break; } }
        if (host) break;
    }
    if (!host) return;
    NSMutableArray *stack = [NSMutableArray arrayWithObject:host];
    while (stack.count) {
        UIView *v = [stack lastObject];
        [stack removeLastObject];
        if ([v isKindOfClass:[UICollectionView class]] && BHRemoveSweepIsMineContainer(v)) {
            UICollectionView *cv = (UICollectionView *)v;
            NSInteger nSec = (NSInteger)[cv numberOfSections];
            BHLog(@"[BHRemove] mine probe: collection=%@ sections=%ld frame=%@",
                  NSStringFromClass([cv class]), (long)nSec, NSStringFromCGRect(cv.frame));
            for (NSInteger s = 0; s < nSec; s++) {
                NSInteger items = (NSInteger)[cv numberOfItemsInSection:s];
                BHLog(@"[BHRemove] mine probe: section=%ld items=%ld", (long)s, (long)items);
            }
            UICollectionViewLayout *lay = cv.collectionViewLayout;
            for (NSInteger s = 0; s < nSec; s++) {
                for (NSString *kind in @[UICollectionElementKindSectionHeader, UICollectionElementKindSectionFooter]) {
                    UICollectionViewLayoutAttributes *a =
                        [lay layoutAttributesForSupplementaryViewOfKind:kind
                                                           atIndexPath:[NSIndexPath indexPathForItem:0 inSection:s]];
                    if (a) BHLog(@"[BHRemove] mine probe: supp=%@ sec=%ld size=%.1fx%.1f",
                                 kind, (long)s, a.size.width, a.size.height);
                }
            }
            gBHMineProbeDone = YES;
            [gBHMineProbeTimer invalidate];
            gBHMineProbeTimer = nil;
            return;
        }
        for (UIView *sv in v.subviews) [stack addObject:sv];
    }
}

static void BHRemoveSweepStartMineProbe(void) {
    if (gBHMineProbeTimer || gBHMineProbeDone) return;
    __block NSInteger ticks = 0;
    gBHMineProbeTimer = [NSTimer scheduledTimerWithTimeInterval:2.0 repeats:YES block:^(NSTimer *t) {
        BHRemoveSweepRunMineProbe();
        if (++ticks >= 15) {
            [t invalidate];
            gBHMineProbeTimer = nil;
            if (!gBHMineProbeDone) BHLog(@"[BHRemove] mine probe: gave up after 30s");
        }
    }];
}
