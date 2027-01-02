//
//  VirtualWindowsHostView.m
//  LiveContainer
//
//  Created by Duy Tran on 22/2/26.
//
#import "DecoratedAppSceneViewController.h"
#import "VirtualWindowsHostView.h"
#import "PiPManager.h"
#import <UIKit/UIGestureRecognizerSubclass.h>

// mac143 宿主边角仲裁识别器:最上客体下两角扇区由宿主
// hitTest 先 claim(返回宿主自身),识别器才真正拿到触摸。
// mac141/142 复盘病根:客体是远程 scene,落点进客体内容时父
// 视图识别器 shouldReceiveTouch 根本不被调用(candidate 全哑),
// 扩区/delays 都救不了;mac138 fan-overlay 证明 hitTest 先返回
// 宿主视图时触摸归宿主。扇区收窄:窗内只认 24、窗外/向下认
// 84(108x108),主要 claim 被副层盖住的溢出带;窗内深处起手
// 仍走最上客体自家 corner-pan。代价明说:扇区内起手的副层
// 竖刷/点按/长按被宿主吃掉,reject 不能补送远程客体;扇区外
// 不受影响。最上客体优先(Arue 口径:Dokkan 叠抖音滑 Dokkan
// 三键;想滑下面客体先点它提层再滑)。
@interface LCHostCornerGesture143 : UIGestureRecognizer
@property(nonatomic, weak) DecoratedAppSceneViewController *candidate143;
@property(nonatomic) BOOL fromRight143;
@property(nonatomic) CGPoint start143;
@property(nonatomic) BOOL topPriority143;
@property(nonatomic) CGPoint last143;
@property(nonatomic) BOOL terminalLogged143;
@property(nonatomic) BOOL fired143;
@property(nonatomic) NSUInteger generation143;
@end
@implementation LCHostCornerGesture143
// mac143 reject 探针补全:旧版只在观察窗满/外滑记 reject,短滑
// 结束/触摸被取消/多指全是哑巴死,真机账上 reject 0 行无从对账
// (且旧行不含关键事件子串,走普通行限速/合并可能被吞;本轮
// PiPManager 已给 host-corner 开 noisy 豁免+关键通道)。现每条
// 终局死路都记一行:落点/双分量/比值/距离/死因。一次触摸至多
// 一行,天然节流不刷屏。
- (void)lcLogReject143:(NSString *)reason loc:(CGPoint)loc {
    if (self.terminalLogged143) return;
    self.terminalLogged143 = YES;
    CGFloat dx = loc.x - self.start143.x, dy = loc.y - self.start143.y;
    CGFloat ix = self.fromRight143 ? -dx : dx;
    CGFloat iy = -dy;
    CGFloat ratio = (iy > 0) ? ix / iy : 0;
    LCPiPLog(@"mac143 probe host-corner reject reason=%@ top-priority=%d app=%@ fromRight=%d inward=%.0f,%.0f ratio=%.2f dist=%.0f start=%.0f,%.0f",
             reason, self.topPriority143 ? 1 : 0,
             self.candidate143.title ?: @"-", self.fromRight143 ? 1 : 0,
             ix, iy, ratio, hypot(dx, dy),
             self.start143.x, self.start143.y);
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.start143 = [touches.anyObject locationInView:self.view];
    self.last143 = self.start143;
    self.terminalLogged143 = NO;
    self.fired143 = NO;
    NSUInteger gen143 = ++self.generation143;
    if (event.allTouches.count > 1 || !self.candidate143) {
        [self lcLogReject143:event.allTouches.count > 1 ? @"multi" : @"no-candidate"
                         loc:self.start143];
        self.state = UIGestureRecognizerStateFailed; return;
    }
    // mac143 claim 静止超时:角区长按/按住不动时判定窗不许无限
    // 扣住触摸,0.35s 内位移<6pt 判 hold-timeout 放行,客体长按
    // 迟到但能触发;已明显移动的拖动不超时,继续等方向判定。
    __weak typeof(self) weak143 = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        LCHostCornerGesture143 *strong143 = weak143;
        if (!strong143 || strong143.generation143 != gen143) return;
        if (strong143.state != UIGestureRecognizerStatePossible) return;
        CGFloat moved143 = hypot(strong143.last143.x - strong143.start143.x,
                                 strong143.last143.y - strong143.start143.y);
        if (moved143 >= 6) return;
        [strong143 lcLogReject143:@"hold-timeout" loc:strong143.last143];
        strong143.state = UIGestureRecognizerStateFailed;
    });
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state != UIGestureRecognizerStatePossible) return;
    if (event.allTouches.count > 1) {
        [self lcLogReject143:@"multi"
                         loc:[touches.anyObject locationInView:self.view]];
        self.state = UIGestureRecognizerStateFailed; return;
    }
    CGPoint loc = [touches.anyObject locationInView:self.view];
    self.last143 = loc;
    CGFloat dx = loc.x - self.start143.x, dy = loc.y - self.start143.y;
    CGFloat dist143 = hypot(dx, dy);
    CGFloat ix = self.fromRight143 ? -dx : dx;
    CGFloat iy = -dy; // 只认下两角,向内=向上
    CGFloat ratio = (iy > 0) ? ix / iy : 0;
    // mac143 claim 后判定提前:斜滑双分量>=6、位移>=12 即 fire,
    // 不再等 16pt;竖/横刷单分量到 20 而另一分量<6 提前判死
    // 放行滚动,不扣到 48pt 观察窗满。
    if (dist143 >= 12 && ix >= 6 && iy >= 6 && ratio >= 0.3 && ratio <= 3.5) {
        LCPiPLog(@"mac143 probe host-corner fire top-priority=%d app=%@ fromRight=%d inward=%.0f,%.0f ratio=%.2f start=%.0f,%.0f",
                 self.topPriority143 ? 1 : 0,
                 self.candidate143.title, self.fromRight143 ? 1 : 0, ix, iy, ratio,
                 self.start143.x, self.start143.y);
        self.terminalLogged143 = YES;
        self.fired143 = YES;
        self.state = UIGestureRecognizerStateBegan;
    } else if (ix < -8 || iy < -8 ||
               (iy >= 20 && ix < 6) || (ix >= 20 && iy < 6) ||
               dist143 >= 48) {
        // mac143 外滑/纯竖/纯横提前判死放行;斜度不够但双分量都
        // 在涨的慢斜滑留到 48pt 观察窗,不冤杀(02:10 轨迹总比
        // 值 0.39 被门槛卡死实锤)。Failed 后本次触摸结束,扇区内不补送客体。
        NSString *reason143 = (ix < -8 || iy < -8) ? @"outward"
            : (iy >= 20 && ix < 6) ? @"vertical"
            : (ix >= 20 && iy < 6) ? @"horizontal" : @"window";
        [self lcLogReject143:reason143 loc:loc];
        self.state = UIGestureRecognizerStateFailed;
    }
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state == UIGestureRecognizerStatePossible) {
        // mac143 短滑/点按未凑够判定就结束:旧版哑巴死,现记账。
        [self lcLogReject143:@"ended"
                         loc:[touches.anyObject locationInView:self.view]];
        self.state = UIGestureRecognizerStateFailed;
    }
    else if (self.state == UIGestureRecognizerStateBegan) self.state = UIGestureRecognizerStateEnded;
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state == UIGestureRecognizerStatePossible) {
        // mac143 触摸被取消(客体 pan cancelsTouches/系统回收):
        // 旧版哑巴死,宿主判定死因无账的嫌疑路,现记账。
        [self lcLogReject143:@"cancelled"
                         loc:[touches.anyObject locationInView:self.view]];
    }
    self.state = (self.state == UIGestureRecognizerStateBegan)
        ? UIGestureRecognizerStateCancelled : UIGestureRecognizerStateFailed;
}
- (void)reset {
    // mac143 reject 兜底记账:mac140 账上 reject 0 行,识别器被
    // 系统静默 reset(无 ended/cancelled 回调)是嫌疑路。候选在、
    // 没 fire、没记过终局就补一行 reason=reset,死因不再无账。
    if (self.candidate143 && !self.fired143 && !self.terminalLogged143) {
        [self lcLogReject143:@"reset" loc:self.last143];
    }
    [super reset];
    self.candidate143 = nil;
    self.topPriority143 = NO;
    self.terminalLogged143 = NO;
    self.fired143 = NO;
    self.generation143++;
}
@end

@interface VirtualWindowsHostView () <UIGestureRecognizerDelegate>
@property(nonatomic, copy) NSString *lcLastHitClassName;
@property(nonatomic, strong) LCHostCornerGesture143 *lcHostCorner143;
@property(nonatomic, copy) NSString *lcTouchProbeSig143;
@property(nonatomic) NSTimeInterval lcTouchProbeTime143;
@end

@implementation VirtualWindowsHostView
- (instancetype)init {
    // REV3 A8: keyWindow 正确取法——遍历 scene 找 isKeyWindow，
    // 不拿 connectedScenes.anyObject 碰运气（可能拿到客体/后台 scene）。
    CGRect frame = UIScreen.mainScreen.bounds;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.isKeyWindow) { frame = window.bounds; break; }
        }
    }
    self = [super initWithFrame:frame];
    if (self) {
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        self.backgroundColor = UIColor.clearColor;
        self.opaque = NO;
        self.shouldForwardTapAction = YES;
        // mac143 宿主边角仲裁:识别器挂宿主层;最上客体角扇区
        // 由 hitTest 返回宿主自身 claim,触摸不进远程客体。
        LCHostCornerGesture143 *corner143 = [[LCHostCornerGesture143 alloc]
            initWithTarget:self action:@selector(lcHostCornerFired143:)];
        corner143.cancelsTouchesInView = YES;
        corner143.delaysTouchesBegan = NO; // mac143 hitTest 已 claim,无需 delay
        corner143.delaysTouchesEnded = NO;
        corner143.delegate = self;
        corner143.name = @"LCHostCorner143";
        [self addGestureRecognizer:corner143];
        self.lcHostCorner143 = corner143;
        // 生命周期对账：宿主层常驻（无客体窗口时 Decorated VC 不存在），
        // 隐藏应用面板的关闭通知只能靠这里兜底发。面板本体在 SwiftUI
        // （isHiddenAppUnlocked），ObjC 够不着，发 LCHiddenAppsDismissRequest
        // 等 Swift 侧监听后置 false；通知幂等，多发无害。
        [[NSNotificationCenter defaultCenter] addObserver:self
            selector:@selector(lcDidBecomeActive)
            name:UIApplicationDidBecomeActiveNotification object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self
            selector:@selector(lcDidEnterBackground)
            name:UIApplicationDidEnterBackgroundNotification object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

// 可见窗口判定：hidden / alpha≈0 / 关交互 / 零尺寸一律不算可见，
// 隐藏窗口（最小化、PiP 藏窗）绝不许截命中——2026-12-27 后台返回
// 卡死实锤：全屏宿主层 + hidden alpha=0 窗口压桌面吞触摸。
- (BOOL)lcIsVisibleWindow:(UIView *)view {
    return view && !view.hidden && view.alpha > 0.01 &&
           view.userInteractionEnabled &&
           view.bounds.size.width > 0 && view.bounds.size.height > 0;
}

- (NSUInteger)lcVisibleWindowCount {
    NSUInteger count = 0;
    for (UIView *subview in self.subviews) {
        if ([self lcIsVisibleWindow:subview]) count++;
    }
    return count;
}

- (void)lcDidBecomeActive {
    self.shouldForwardTapAction = NO;
    self.lcLastHitClassName = nil;
    // mac25 隐藏本次活动一直显示，生命周期不关。
    LCPiPLog(@"host lifecycle becomeActive: visibleWindows=%lu subviews=%lu dismissHiddenPanel=0",
             (unsigned long)[self lcVisibleWindowCount],
             (unsigned long)self.subviews.count);
}

- (void)lcDidEnterBackground {
    self.shouldForwardTapAction = NO;
    self.lcLastHitClassName = nil;
    LCPiPLog(@"host lifecycle enterBackground: visibleWindows=%lu dismissHiddenPanel=0",
             (unsigned long)[self lcVisibleWindowCount]);
}

// mac143 最上客体下两角 claim 扇区:窗内 24 + 窗外/向下 84
// (108x108)。mac142 扩到 184 仍全哑,证明问题不在区大小而在
// 触摸路由;本轮收窄扇区减小吃掉副层操作的代价,起手分布
// (mac139 失败组偏外 +31..+67、偏下 +45..+54)仍在扇区内。
- (DecoratedAppSceneViewController *)lcTopCorner143AtPoint:(CGPoint)point
                                                 fromRight:(BOOL *)fromRight
                                                   topView:(UIView **)topView {
    UIView *topVisible = nil;
    NSUInteger visible143 = 0;
    for (UIView *cand in self.subviews) {
        if (![self lcIsVisibleWindow:cand]) continue;
        visible143++;
        topVisible = cand;
    }
    if (topView) *topView = topVisible;
    if (!topVisible || visible143 < 2) return nil;
    DecoratedAppSceneViewController *dec = (id)topVisible._viewDelegate;
    if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) return nil;
    if (dec.isMaximized) return nil;
    CGRect f = topVisible.frame;
    CGRect bl = CGRectMake(f.origin.x - 84, f.origin.y + f.size.height - 24, 108, 108);
    CGRect br = CGRectMake(f.origin.x + f.size.width - 24, f.origin.y + f.size.height - 24, 108, 108);
    BOOL inBL = CGRectContainsPoint(bl, point);
    BOOL inBR = CGRectContainsPoint(br, point);
    if (!inBL && !inBR) return nil;
    if (fromRight) *fromRight = inBR && !inBL;
    return dec;
}

// mac143 候选选定:最上客体下两角优先——起手落最上客体角区扩
// 展接受面,候选就是最上客体,不选被盖客体(治 Dokkan 叠抖音
// 滑 Dokkan 三键老滑到抖音)。起手不在最上客体角区,才走被盖
// 客体原仲裁(扇区窗内28+窗外36,多候选重叠取面积小者);想滑
// 下面客体先点它提层再滑。
// mac143 候选成立即武装副层开扇抑制:所有非候选可见客体本次
// 触摸不自家开扇(与提层抑制同口径再加一层),宿主 fire 后
// summon 候选;reject/放行后令牌靠触摸时间戳自然失效,副层后
// 续触摸照常。开扇抑制与 claim 并行:claim 扣触摸压滚动,令
// 牌压副层自家 corner-pan 抢开错扇。返回被压
// 客体数记进 candidate 账,三层以上叠窗压没压全一眼可查。
- (NSUInteger)lcArmFanSuppression143:(DecoratedAppSceneViewController *)candidate
                               touch:(UITouch *)touch {
    NSUInteger suppressed = 0;
    for (UIView *sub in self.subviews) {
        if (![self lcIsVisibleWindow:sub]) continue;
        DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
        if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
        if (dec != candidate) suppressed++;
    }
    [DecoratedAppSceneViewController
        lcArmFanSuppression143Candidate:candidate
                       touchTimestamp:touch.timestamp];
    return suppressed;
}
// mac143 候选选定抽成共用口径:shouldReceiveTouch(claim 武装)
// 与 hitTest(提层抑制)必须认同一个候选,否则 hitTest 先把非
// 候选提层、claim 判定还没开始画面先翻。最上客体下两角优先,
// 不在最上客体角区才走被盖客体原仲裁。
- (DecoratedAppSceneViewController *)lcCornerCandidate143AtPoint:(CGPoint)point
                                                       fromRight:(BOOL *)fromRight
                                                     topPriority:(BOOL *)topPriority {
    BOOL topRight143 = NO;
    UIView *topVisible = nil;
    DecoratedAppSceneViewController *topDec143 =
        [self lcTopCorner143AtPoint:point fromRight:&topRight143 topView:&topVisible];
    if (topDec143) {
        if (fromRight) *fromRight = topRight143;
        if (topPriority) *topPriority = YES;
        return topDec143;
    }
    DecoratedAppSceneViewController *best = nil;
    BOOL bestRight = NO;
    CGFloat bestArea = CGFLOAT_MAX;
    for (UIView *sub in self.subviews) {
        if (sub == topVisible || ![self lcIsVisibleWindow:sub]) continue;
        DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
        if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
        if (dec.isMaximized || [dec lcFanIsOpen143]) continue;
        CGRect f = sub.frame;
        CGRect bl = CGRectMake(f.origin.x - 36, f.origin.y + f.size.height - 28, 64, 64);
        CGRect br = CGRectMake(f.origin.x + f.size.width - 28, f.origin.y + f.size.height - 28, 64, 64);
        BOOL inBL = CGRectContainsPoint(bl, point);
        BOOL inBR = CGRectContainsPoint(br, point);
        if (!inBL && !inBR) continue;
        CGFloat area = f.size.width * f.size.height;
        if (area < bestArea) { bestArea = area; best = dec; bestRight = inBR && !inBL; }
    }
    if (!best) return nil;
    if (fromRight) *fromRight = bestRight;
    if (topPriority) *topPriority = NO;
    return best;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gr shouldReceiveTouch:(UITouch *)touch {
    if (gr != self.lcHostCorner143) return YES;
    CGPoint point = [touch locationInView:self];
    BOOL candRight143 = NO;
    BOOL candTop143 = NO;
    DecoratedAppSceneViewController *candidate143 =
        [self lcCornerCandidate143AtPoint:point
                                fromRight:&candRight143
                              topPriority:&candTop143];
    // mac143 定层探针:mac141 candidate 全程 0 行,死在区外起手/
    // 没被调用/日志掉段分不清。现多窗时每次触摸记落点+候选结果+
    // 最上客体与两角区框+模态在场,同桶 0.3s 节流。有 touch-seen
    // 无 candidate=区外起手;连 touch-seen 都没有=识别器没被调用
    // 或整段掉账(与 click-front 行对照)。
    {
        UIView *top143 = nil; NSUInteger visible143 = 0;
        for (UIView *cand143 in self.subviews) {
            if (![self lcIsVisibleWindow:cand143]) continue;
            visible143++; top143 = cand143;
        }
        if (visible143 >= 2) {
            DecoratedAppSceneViewController *topDec143 = (id)top143._viewDelegate;
            BOOL topIsDec143 = [topDec143 isKindOfClass:DecoratedAppSceneViewController.class];
            CGRect tf143 = top143.frame;
            CGRect bl143 = CGRectMake(tf143.origin.x - 84, tf143.origin.y + tf143.size.height - 24, 108, 108);
            CGRect br143 = CGRectMake(tf143.origin.x + tf143.size.width - 24, tf143.origin.y + tf143.size.height - 24, 108, 108);
            NSString *sig143 = [NSString stringWithFormat:@"tp143-%ld-%ld-%@-%d",
                (long)(point.x / 40), (long)(point.y / 40),
                candidate143 ? candidate143.dataUUID : @"-", candTop143 ? 1 : 0];
            NSTimeInterval now143 = touch.timestamp;
            if (![sig143 isEqualToString:self.lcTouchProbeSig143] ||
                now143 - self.lcTouchProbeTime143 >= 0.3) {
                self.lcTouchProbeSig143 = sig143;
                self.lcTouchProbeTime143 = now143;
                LCPiPLog(@"mac143 probe host-corner touch-seen point=%.0f,%.0f candidate=%@ top-priority=%d visible=%lu top=%@ topFrame=%.0f,%.0f,%.0fx%.0f bl=%.0f,%.0f,%.0fx%.0f br=%.0f,%.0f,%.0fx%.0f presented=%d maximized=%d",
                         point.x, point.y,
                         candidate143 ? candidate143.title : @"-",
                         candTop143 ? 1 : 0, (unsigned long)visible143,
                         topIsDec143 ? topDec143.title : @"-",
                         tf143.origin.x, tf143.origin.y, tf143.size.width, tf143.size.height,
                         bl143.origin.x, bl143.origin.y, bl143.size.width, bl143.size.height,
                         br143.origin.x, br143.origin.y, br143.size.width, br143.size.height,
                         self.window.rootViewController.presentedViewController ? 1 : 0,
                         (topIsDec143 && topDec143.isMaximized) ? 1 : 0);
            }
        }
    }
    if (self.window.rootViewController.presentedViewController) return NO;
    if (!candidate143) return NO;
    self.lcHostCorner143.candidate143 = candidate143;
    self.lcHostCorner143.fromRight143 = candRight143;
    self.lcHostCorner143.topPriority143 = candTop143;
    NSUInteger suppressed143 =
        [self lcArmFanSuppression143:candidate143 touch:touch];
    LCPiPLog(@"mac143 probe host-corner candidate top-priority=%d app=%@ fromRight=%d point=%.0f,%.0f suppressGuests=%lu claim=overlayHitTest",
             candTop143 ? 1 : 0, candidate143.title,
             candRight143 ? 1 : 0, point.x, point.y,
             (unsigned long)suppressed143);
    return YES;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gr
    shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return gr == self.lcHostCorner143;
}
- (void)lcHostCornerFired143:(LCHostCornerGesture143 *)sender {
    if (sender.state != UIGestureRecognizerStateBegan || !sender.candidate143) return;
    [sender.candidate143 lcSummonFan143FromRight:sender.fromRight143 bottom:YES];
}

- (BOOL)handleStatusBarTapAction:(UIAction *)action {
    if(!self.shouldForwardTapAction) return NO;
    // grab the frontmost *visible* app window; hidden/minimized windows
    // on top of the stack must not swallow the status-bar tap.
    for (UIView *candidate in self.subviews.reverseObjectEnumerator) {
        if (![self lcIsVisibleWindow:candidate]) continue;
        DecoratedAppSceneViewController *decoratedVC = (id)candidate._viewDelegate;
        if (![decoratedVC isKindOfClass:DecoratedAppSceneViewController.class]) continue;
        [decoratedVC.appSceneVC handleStatusBarTapAction:action];
        return YES;
    }
    return NO;
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    // mac143 模态在场(导入文件管理器/弹窗):宿主层整层让触摸,
    // 客窗在模态底下不许截命中——选择器整页点不动滑不动实锤嫌疑。
    if (self.window.rootViewController.presentedViewController) {
        // mac143 专项探针:导入模态触摸定层。落点分桶记账——有账=触摸
        // 到了宿主层被让行;整页操作无账=触摸根本没到宿主(选择器层)。
        NSString *modalSig92 = [NSString stringWithFormat:@"modal92-%@-%ld-%ld",
            NSStringFromClass(self.window.rootViewController.presentedViewController.class),
            (long)(point.x / 60), (long)(point.y / 60)];
        if (![self.lcLastHitClassName isEqualToString:modalSig92]) {
            self.lcLastHitClassName = modalSig92;
            LCPiPLog(@"mac143 probe import-modal host-hit presented=%@ point=%.0f,%.0f key=%d",
                     NSStringFromClass(self.window.rootViewController.presentedViewController.class),
                     point.x, point.y, self.window.isKeyWindow ? 1 : 0);
            LCFerrisEvidence(@"import-modal",
                [NSString stringWithFormat:@"host-hit presented=%@ point=%.0f,%.0f",
                 NSStringFromClass(self.window.rootViewController.presentedViewController.class),
                 point.x, point.y]);
        }
        return nil;
    }
    UIView *hitView = nil;
    UIView *hitWindow = nil;
    if (!self.hidden && self.alpha > 0.01 && self.userInteractionEnabled) {
        // mac143 三键覆盖预检:已呼出的三键几何上可能落在别的客体
        // 内容里,窗身命中会先被盖住它的客体吃掉。三键在宿主层
        // 先认(只认三键本体外扩命中框),其余照旧两遍判定穿透。
        if (event && event.type == UIEventTypeTouches) {
            for (UIView *sub in self.subviews.reverseObjectEnumerator) {
                if (![self lcIsVisibleWindow:sub]) continue;
                DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
                if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
                UIView *fanHit = [dec lcFanHit143:point];
                if (fanHit) {
                    self.shouldForwardTapAction = YES;
                    NSString *fanSig = [NSString stringWithFormat:@"fan143-%@", dec.dataUUID];
                    if (![self.lcLastHitClassName isEqualToString:fanSig]) {
                        self.lcLastHitClassName = fanSig;
                        LCPiPLog(@"mac143 probe fan-overlay hit app=%@ point=%.0f,%.0f",
                                 dec.title, point.x, point.y);
                    }
                    return fanHit;
                }
            }
        }
        // mac143 角扇区 claim:最上客体下两角扇区 hitTest 直接
        // 返回宿主自身,触摸归宿主识别器,不进被盖住它的远程客体
        // (fan-overlay 预检已在上方,三键本体优先;扇已开不 claim)。
        if (event && event.type == UIEventTypeTouches) {
            BOOL claimRight143 = NO;
            BOOL claimTop143 = NO;
            DecoratedAppSceneViewController *claimDec143 =
                [self lcCornerCandidate143AtPoint:point
                                        fromRight:&claimRight143
                                      topPriority:&claimTop143];
            if (claimDec143 && claimTop143 && ![claimDec143 lcFanIsOpen143]) {
                self.shouldForwardTapAction = YES;
                NSString *claimSig143 = [NSString stringWithFormat:@"claim143-%@-%ld-%ld",
                    claimDec143.dataUUID, (long)(point.x / 40), (long)(point.y / 40)];
                if (![self.lcLastHitClassName isEqualToString:claimSig143]) {
                    self.lcLastHitClassName = claimSig143;
                    LCPiPLog(@"mac143 probe host-corner hitTest-claim app=%@ fromRight=%d point=%.0f,%.0f",
                             claimDec143.title, claimRight143 ? 1 : 0, point.x, point.y);
                }
                return self;
            }
        }
        // mac143 两遍判定:第一遍只认窗身(bounds内)命中,盖住的app
        // 顶部把手/扇形键溢出区不许抢被盖app露出部分的点击(点Altare
        // 不上层根之一);第二遍才查溢出子视图。宿主层永不作命中结果。
        for (NSInteger pass = 0; pass < 2 && !hitView; pass++) {
            for (UIView *subview in self.subviews.reverseObjectEnumerator) {
                if (![self lcIsVisibleWindow:subview]) continue;
                CGPoint subPoint = [self convertPoint:point toView:subview];
                BOOL inBody = CGRectContainsPoint(subview.bounds, subPoint);
                if (pass == 0 && !inBody) continue;
                if (pass == 1 && inBody) continue;
                UIView *subHit = [subview hitTest:subPoint withEvent:event];
                if (subHit) { hitView = subHit; hitWindow = subview; break; }
            }
        }
        // mac143 点击置顶:真实触摸落窗身即上层。旧门控拿 subviews.lastObject
        // 比,末位是隐藏窗/扇形层时判错且无证据账;改比最上可见窗。
        // 窗身主路在 Decorated 根视图零时长长按旁听(客体远程视图触摸
        // 不走 touchesBegan),这里 hitTest 命中时同步兜底。异步提层
        // 不搅本次 hitTest,客体触摸照常送达不取消。
        // mac143 专项探针:点击置顶窗口内定层。分清落点在窗身内/顶横条
        // 溢出区/其他溢出、命中窗是否已最上、本次会不会提层。用户口径:
        // 点app窗口内任意位置该app置顶,不是点窗外顶横条才置顶。
        if (hitWindow && event && event.type == UIEventTypeTouches) {
            CGPoint subPt92 = [self convertPoint:point toView:hitWindow];
            BOOL inBody92 = CGRectContainsPoint(hitWindow.bounds, subPt92);
            NSString *zone92 = inBody92 ? @"inside"
                : (subPt92.y < 0 ? @"top-strip" : @"overflow");
            UIView *topChk92 = nil;
            for (UIView *cand92 in self.subviews.reverseObjectEnumerator)
                if ([self lcIsVisibleWindow:cand92]) { topChk92 = cand92; break; }
            DecoratedAppSceneViewController *dec92 =
                (id)hitWindow._viewDelegate;
            BOOL isDec92 = [dec92 isKindOfClass:DecoratedAppSceneViewController.class];
            NSString *cfSig92 = [NSString stringWithFormat:@"cf92-%@-%@-%ld-%ld-%d",
                isDec92 ? dec92.dataUUID : @"-", zone92,
                (long)(point.x / 80), (long)(point.y / 80),
                topChk92 == hitWindow ? 1 : 0];
            if (![self.lcLastHitClassName isEqualToString:cfSig92]) {
                // 不覆盖hitClass去重键语义:只借道比对,写回由下方hitClass段完成
                LCPiPLog(@"mac143 probe click-front host zone=%@ app=%@ uuid=%@ point=%.0f,%.0f sub=%.0f,%.0f winFrame=%.0f,%.0f,%.0fx%.0f hit=%@ alreadyTop=%d willRaise=%d",
                         zone92, isDec92 ? dec92.title : @"-",
                         isDec92 ? dec92.dataUUID : @"-", point.x, point.y,
                         subPt92.x, subPt92.y,
                         hitWindow.frame.origin.x, hitWindow.frame.origin.y,
                         hitWindow.frame.size.width, hitWindow.frame.size.height,
                         NSStringFromClass(hitView.class),
                         topChk92 == hitWindow ? 1 : 0,
                         topChk92 != hitWindow ? 1 : 0);
                LCFerrisEvidence(@"click-front-probe",
                    [NSString stringWithFormat:@"zone=%@ app=%@ point=%.0f,%.0f alreadyTop=%d",
                     zone92, isDec92 ? (dec92.title ?: @"-") : @"-",
                     point.x, point.y, topChk92 == hitWindow ? 1 : 0]);
            }
        }
        UIView *topVisible83 = nil;
        for (UIView *cand83 in self.subviews.reverseObjectEnumerator)
            if ([self lcIsVisibleWindow:cand83]) { topVisible83 = cand83; break; }
        // mac143 角区起手抑制点击置顶抢层:落点有边角候选、命中
        // 窗却不是候选时,不先把命中客体提层(画面先翻、三键还没
        // 判定)。与 shouldReceiveTouch 共用候选口径,最上优先与
        // 被盖仲裁两条路都压;普通点窗身置顶照常。
        BOOL suppressRaise143 = NO;
        if (hitWindow && event && event.type == UIEventTypeTouches &&
            topVisible83 != hitWindow) {
            DecoratedAppSceneViewController *cand143 =
                [self lcCornerCandidate143AtPoint:point
                                        fromRight:NULL topPriority:NULL];
            DecoratedAppSceneViewController *hitDec143 =
                (id)hitWindow._viewDelegate;
            if (cand143 && hitDec143 != cand143) {
                suppressRaise143 = YES;
                NSString *supSig143 = [NSString stringWithFormat:@"sup143-%ld-%ld",
                    (long)(point.x / 80), (long)(point.y / 80)];
                if (![self.lcLastHitClassName isEqualToString:supSig143]) {
                    LCPiPLog(@"mac143 probe host-corner raise-suppressed candidate=%@ hit=%@ point=%.0f,%.0f",
                             cand143.title,
                             [hitDec143 isKindOfClass:DecoratedAppSceneViewController.class]
                                 ? hitDec143.title : @"-",
                             point.x, point.y);
                }
            }
        }
        if (!suppressRaise143 && hitWindow && event && event.type == UIEventTypeTouches &&
            topVisible83 != hitWindow) {
            UIView *win83 = hitWindow;
            DecoratedAppSceneViewController *dec83 =
                (id)win83._viewDelegate;
            BOOL isDec83 = [dec83 isKindOfClass:DecoratedAppSceneViewController.class];
            dispatch_async(dispatch_get_main_queue(), ^{
                [self bringSubviewToFront:win83];
                LCPiPLog(@"mac143 probe bring-to-front host uuid=%@ title=%@ point=%.0f,%.0f",
                         isDec83 ? dec83.dataUUID : @"-",
                         isDec83 ? dec83.title : @"-", point.x, point.y);
                LCFerrisEvidence(@"bring-to-front",
                    [NSString stringWithFormat:@"via=host-hitTest app=%@ uuid=%@ point=%.0f,%.0f",
                     isDec83 ? (dec83.title ?: @"-") : @"-",
                     isDec83 ? (dec83.dataUUID ?: @"-") : @"-", point.x, point.y]);
            });
        }
    }
    self.shouldForwardTapAction = hitView != nil;
    // 命中关键行：只记命中目标变化（类名），不逐次刷屏。
    NSString *hitClass = hitView ? NSStringFromClass(hitView.class) : @"nil";
    if (![hitClass isEqualToString:self.lcLastHitClassName]) {
        self.lcLastHitClassName = hitClass;
        LCPiPLog(@"host hitTest -> %@ point=%.0f,%.0f visibleWindows=%lu",
                 hitClass, point.x, point.y,
                 (unsigned long)[self lcVisibleWindowCount]);
    }
    return hitView;
}
@end
