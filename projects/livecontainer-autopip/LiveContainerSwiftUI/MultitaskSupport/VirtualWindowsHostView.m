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

// mac142 宿主边角仲裁识别器:候选成立的触摸由宿主先 claim。
// mac140 复盘病根:只压副层开扇、不压副层滚动,观察式同轨竞速
// 输给副层 scroll pan,滑着滑着变刷副层,且识别器终局回调都
// 没收到(reject 0 行)。本轮 delaysTouchesBegan=YES:判定窗内
// 触摸不送达命中客体(远程客体场景收不到触摸、滚动无从开始),
// 向内斜滑成立 Began+cancelsTouches 取消本次滑动并 summon 候
// 选;竖/横刷、外滑、点按、多指判 Failed 后触摸补送达放行滚
// 动。最上客体下两角优先(Arue 口径:Dokkan 叠抖音滑 Dokkan
// 三键;想滑下面客体先点它提层再滑)。代价:候选扩展区内起手
// 的副层刷视频要等判定(竖滑约20pt放行),区外不受影响;角区
// 点按抬手才送达,静止长按 0.35s 超时放行。
@interface LCHostCornerGesture142 : UIGestureRecognizer
@property(nonatomic, weak) DecoratedAppSceneViewController *candidate142;
@property(nonatomic) BOOL fromRight142;
@property(nonatomic) CGPoint start142;
@property(nonatomic) BOOL topPriority142;
@property(nonatomic) CGPoint last142;
@property(nonatomic) BOOL terminalLogged142;
@property(nonatomic) BOOL fired142;
@property(nonatomic) NSUInteger generation142;
@end
@implementation LCHostCornerGesture142
// mac142 reject 探针补全:旧版只在观察窗满/外滑记 reject,短滑
// 结束/触摸被取消/多指全是哑巴死,真机账上 reject 0 行无从对账
// (且旧行不含关键事件子串,走普通行限速/合并可能被吞;本轮
// PiPManager 已给 host-corner 开 noisy 豁免+关键通道)。现每条
// 终局死路都记一行:落点/双分量/比值/距离/死因。一次触摸至多
// 一行,天然节流不刷屏。
- (void)lcLogReject142:(NSString *)reason loc:(CGPoint)loc {
    if (self.terminalLogged142) return;
    self.terminalLogged142 = YES;
    CGFloat dx = loc.x - self.start142.x, dy = loc.y - self.start142.y;
    CGFloat ix = self.fromRight142 ? -dx : dx;
    CGFloat iy = -dy;
    CGFloat ratio = (iy > 0) ? ix / iy : 0;
    LCPiPLog(@"mac142 probe host-corner reject reason=%@ top-priority=%d app=%@ fromRight=%d inward=%.0f,%.0f ratio=%.2f dist=%.0f start=%.0f,%.0f",
             reason, self.topPriority142 ? 1 : 0,
             self.candidate142.title ?: @"-", self.fromRight142 ? 1 : 0,
             ix, iy, ratio, hypot(dx, dy),
             self.start142.x, self.start142.y);
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.start142 = [touches.anyObject locationInView:self.view];
    self.last142 = self.start142;
    self.terminalLogged142 = NO;
    self.fired142 = NO;
    NSUInteger gen142 = ++self.generation142;
    if (event.allTouches.count > 1 || !self.candidate142) {
        [self lcLogReject142:event.allTouches.count > 1 ? @"multi" : @"no-candidate"
                         loc:self.start142];
        self.state = UIGestureRecognizerStateFailed; return;
    }
    // mac142 claim 静止超时:角区长按/按住不动时判定窗不许无限
    // 扣住触摸,0.35s 内位移<6pt 判 hold-timeout 放行,客体长按
    // 迟到但能触发;已明显移动的拖动不超时,继续等方向判定。
    __weak typeof(self) weak142 = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        LCHostCornerGesture142 *strong142 = weak142;
        if (!strong142 || strong142.generation142 != gen142) return;
        if (strong142.state != UIGestureRecognizerStatePossible) return;
        CGFloat moved142 = hypot(strong142.last142.x - strong142.start142.x,
                                 strong142.last142.y - strong142.start142.y);
        if (moved142 >= 6) return;
        [strong142 lcLogReject142:@"hold-timeout" loc:strong142.last142];
        strong142.state = UIGestureRecognizerStateFailed;
    });
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state != UIGestureRecognizerStatePossible) return;
    if (event.allTouches.count > 1) {
        [self lcLogReject142:@"multi"
                         loc:[touches.anyObject locationInView:self.view]];
        self.state = UIGestureRecognizerStateFailed; return;
    }
    CGPoint loc = [touches.anyObject locationInView:self.view];
    self.last142 = loc;
    CGFloat dx = loc.x - self.start142.x, dy = loc.y - self.start142.y;
    CGFloat dist142 = hypot(dx, dy);
    CGFloat ix = self.fromRight142 ? -dx : dx;
    CGFloat iy = -dy; // 只认下两角,向内=向上
    CGFloat ratio = (iy > 0) ? ix / iy : 0;
    // mac142 claim 后判定提前:斜滑双分量>=6、位移>=12 即 fire,
    // 不再等 16pt;竖/横刷单分量到 20 而另一分量<6 提前判死
    // 放行滚动,不扣到 48pt 观察窗满。
    if (dist142 >= 12 && ix >= 6 && iy >= 6 && ratio >= 0.3 && ratio <= 3.5) {
        LCPiPLog(@"mac142 probe host-corner fire top-priority=%d app=%@ fromRight=%d inward=%.0f,%.0f ratio=%.2f start=%.0f,%.0f",
                 self.topPriority142 ? 1 : 0,
                 self.candidate142.title, self.fromRight142 ? 1 : 0, ix, iy, ratio,
                 self.start142.x, self.start142.y);
        self.terminalLogged142 = YES;
        self.fired142 = YES;
        self.state = UIGestureRecognizerStateBegan;
    } else if (ix < -8 || iy < -8 ||
               (iy >= 20 && ix < 6) || (ix >= 20 && iy < 6) ||
               dist142 >= 48) {
        // mac142 外滑/纯竖/纯横提前判死放行;斜度不够但双分量都
        // 在涨的慢斜滑留到 48pt 观察窗,不冤杀(02:10 轨迹总比
        // 值 0.39 被门槛卡死实锤)。Failed 后被扣触摸补送达客体。
        NSString *reason142 = (ix < -8 || iy < -8) ? @"outward"
            : (iy >= 20 && ix < 6) ? @"vertical"
            : (ix >= 20 && iy < 6) ? @"horizontal" : @"window";
        [self lcLogReject142:reason142 loc:loc];
        self.state = UIGestureRecognizerStateFailed;
    }
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state == UIGestureRecognizerStatePossible) {
        // mac142 短滑/点按未凑够判定就结束:旧版哑巴死,现记账。
        [self lcLogReject142:@"ended"
                         loc:[touches.anyObject locationInView:self.view]];
        self.state = UIGestureRecognizerStateFailed;
    }
    else if (self.state == UIGestureRecognizerStateBegan) self.state = UIGestureRecognizerStateEnded;
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state == UIGestureRecognizerStatePossible) {
        // mac142 触摸被取消(客体 pan cancelsTouches/系统回收):
        // 旧版哑巴死,宿主判定死因无账的嫌疑路,现记账。
        [self lcLogReject142:@"cancelled"
                         loc:[touches.anyObject locationInView:self.view]];
    }
    self.state = (self.state == UIGestureRecognizerStateBegan)
        ? UIGestureRecognizerStateCancelled : UIGestureRecognizerStateFailed;
}
- (void)reset {
    // mac142 reject 兜底记账:mac140 账上 reject 0 行,识别器被
    // 系统静默 reset(无 ended/cancelled 回调)是嫌疑路。候选在、
    // 没 fire、没记过终局就补一行 reason=reset,死因不再无账。
    if (self.candidate142 && !self.fired142 && !self.terminalLogged142) {
        [self lcLogReject142:@"reset" loc:self.last142];
    }
    [super reset];
    self.candidate142 = nil;
    self.topPriority142 = NO;
    self.terminalLogged142 = NO;
    self.fired142 = NO;
    self.generation142++;
}
@end

@interface VirtualWindowsHostView () <UIGestureRecognizerDelegate>
@property(nonatomic, copy) NSString *lcLastHitClassName;
@property(nonatomic, strong) LCHostCornerGesture142 *lcHostCorner142;
@property(nonatomic, copy) NSString *lcTouchProbeSig142;
@property(nonatomic) NSTimeInterval lcTouchProbeTime142;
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
        // mac142 宿主边角仲裁:挂宿主层,候选过滤在
        // shouldReceiveTouch;候选成立即 claim——delaysTouchesBegan
        // 扣住触摸不送命中客体,判定 fire 取消、reject 补送放行。
        // 非候选落点 shouldReceiveTouch 返回 NO,不扣任何触摸。
        LCHostCornerGesture142 *corner142 = [[LCHostCornerGesture142 alloc]
            initWithTarget:self action:@selector(lcHostCornerFired142:)];
        corner142.cancelsTouchesInView = YES;
        corner142.delaysTouchesBegan = YES;
        corner142.delaysTouchesEnded = NO;
        corner142.delegate = self;
        corner142.name = @"LCHostCorner142";
        [self addGestureRecognizer:corner142];
        self.lcHostCorner142 = corner142;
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

// mac142 最上客体下两角扩展接受区:窗内仍认 64,向外/向下扩到
// 120(整区 184x184)。mac141 真机账面 candidate 全程 0 行、
// claim 一次没触发,滑动全喂副层滚动;嫌疑最大是贴边起手偏出
// 旧 136 区(向外/向下只扩 72)。本轮扩到 120 把自然起手兜住,
// 代价是副层露出区 claim 迟滞面变大(竖滑约20pt放行、斜滑可能
// 误呼),区外不受影响。起手落这里=想滑最上客体三键,哪怕落点
// 几何上在被盖客体内容里/窗外溢出条。
- (DecoratedAppSceneViewController *)lcTopCorner142AtPoint:(CGPoint)point
                                                 fromRight:(BOOL *)fromRight
                                                   topView:(UIView **)topView {
    UIView *topVisible = nil;
    NSUInteger visible142 = 0;
    for (UIView *cand in self.subviews) {
        if (![self lcIsVisibleWindow:cand]) continue;
        visible142++;
        topVisible = cand;
    }
    if (topView) *topView = topVisible;
    if (!topVisible || visible142 < 2) return nil;
    DecoratedAppSceneViewController *dec = (id)topVisible._viewDelegate;
    if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) return nil;
    if (dec.isMaximized) return nil;
    CGRect f = topVisible.frame;
    CGRect bl = CGRectMake(f.origin.x - 120, f.origin.y + f.size.height - 64, 184, 184);
    CGRect br = CGRectMake(f.origin.x + f.size.width - 64, f.origin.y + f.size.height - 64, 184, 184);
    BOOL inBL = CGRectContainsPoint(bl, point);
    BOOL inBR = CGRectContainsPoint(br, point);
    if (!inBL && !inBR) return nil;
    if (fromRight) *fromRight = inBR && !inBL;
    return dec;
}

// mac142 候选选定:最上客体下两角优先——起手落最上客体角区扩
// 展接受面,候选就是最上客体,不选被盖客体(治 Dokkan 叠抖音
// 滑 Dokkan 三键老滑到抖音)。起手不在最上客体角区,才走被盖
// 客体原仲裁(扇区窗内28+窗外36,多候选重叠取面积小者);想滑
// 下面客体先点它提层再滑。
// mac142 候选成立即武装副层开扇抑制:所有非候选可见客体本次
// 触摸不自家开扇(与提层抑制同口径再加一层),宿主 fire 后
// summon 候选;reject/放行后令牌靠触摸时间戳自然失效,副层后
// 续触摸照常。开扇抑制与 claim 并行:claim 扣触摸压滚动,令
// 牌压副层自家 corner-pan 抢开错扇。返回被压
// 客体数记进 candidate 账,三层以上叠窗压没压全一眼可查。
- (NSUInteger)lcArmFanSuppression142:(DecoratedAppSceneViewController *)candidate
                               touch:(UITouch *)touch {
    NSUInteger suppressed = 0;
    for (UIView *sub in self.subviews) {
        if (![self lcIsVisibleWindow:sub]) continue;
        DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
        if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
        if (dec != candidate) suppressed++;
    }
    [DecoratedAppSceneViewController
        lcArmFanSuppression142Candidate:candidate
                       touchTimestamp:touch.timestamp];
    return suppressed;
}
// mac142 候选选定抽成共用口径:shouldReceiveTouch(claim 武装)
// 与 hitTest(提层抑制)必须认同一个候选,否则 hitTest 先把非
// 候选提层、claim 判定还没开始画面先翻。最上客体下两角优先,
// 不在最上客体角区才走被盖客体原仲裁。
- (DecoratedAppSceneViewController *)lcCornerCandidate142AtPoint:(CGPoint)point
                                                       fromRight:(BOOL *)fromRight
                                                     topPriority:(BOOL *)topPriority {
    BOOL topRight142 = NO;
    UIView *topVisible = nil;
    DecoratedAppSceneViewController *topDec142 =
        [self lcTopCorner142AtPoint:point fromRight:&topRight142 topView:&topVisible];
    if (topDec142) {
        if (fromRight) *fromRight = topRight142;
        if (topPriority) *topPriority = YES;
        return topDec142;
    }
    DecoratedAppSceneViewController *best = nil;
    BOOL bestRight = NO;
    CGFloat bestArea = CGFLOAT_MAX;
    for (UIView *sub in self.subviews) {
        if (sub == topVisible || ![self lcIsVisibleWindow:sub]) continue;
        DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
        if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
        if (dec.isMaximized || [dec lcFanIsOpen142]) continue;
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
    if (gr != self.lcHostCorner142) return YES;
    CGPoint point = [touch locationInView:self];
    BOOL candRight142 = NO;
    BOOL candTop142 = NO;
    DecoratedAppSceneViewController *candidate142 =
        [self lcCornerCandidate142AtPoint:point
                                fromRight:&candRight142
                              topPriority:&candTop142];
    // mac142 定层探针:mac141 candidate 全程 0 行,死在区外起手/
    // 没被调用/日志掉段分不清。现多窗时每次触摸记落点+候选结果+
    // 最上客体与两角区框+模态在场,同桶 0.3s 节流。有 touch-seen
    // 无 candidate=区外起手;连 touch-seen 都没有=识别器没被调用
    // 或整段掉账(与 click-front 行对照)。
    {
        UIView *top142 = nil; NSUInteger visible142 = 0;
        for (UIView *cand142 in self.subviews) {
            if (![self lcIsVisibleWindow:cand142]) continue;
            visible142++; top142 = cand142;
        }
        if (visible142 >= 2) {
            DecoratedAppSceneViewController *topDec142 = (id)top142._viewDelegate;
            BOOL topIsDec142 = [topDec142 isKindOfClass:DecoratedAppSceneViewController.class];
            CGRect tf142 = top142.frame;
            CGRect bl142 = CGRectMake(tf142.origin.x - 120, tf142.origin.y + tf142.size.height - 64, 184, 184);
            CGRect br142 = CGRectMake(tf142.origin.x + tf142.size.width - 64, tf142.origin.y + tf142.size.height - 64, 184, 184);
            NSString *sig142 = [NSString stringWithFormat:@"tp142-%ld-%ld-%@-%d",
                (long)(point.x / 40), (long)(point.y / 40),
                candidate142 ? candidate142.dataUUID : @"-", candTop142 ? 1 : 0];
            NSTimeInterval now142 = touch.timestamp;
            if (![sig142 isEqualToString:self.lcTouchProbeSig142] ||
                now142 - self.lcTouchProbeTime142 >= 0.3) {
                self.lcTouchProbeSig142 = sig142;
                self.lcTouchProbeTime142 = now142;
                LCPiPLog(@"mac142 probe host-corner touch-seen point=%.0f,%.0f candidate=%@ top-priority=%d visible=%lu top=%@ topFrame=%.0f,%.0f,%.0fx%.0f bl=%.0f,%.0f,%.0fx%.0f br=%.0f,%.0f,%.0fx%.0f presented=%d maximized=%d",
                         point.x, point.y,
                         candidate142 ? candidate142.title : @"-",
                         candTop142 ? 1 : 0, (unsigned long)visible142,
                         topIsDec142 ? topDec142.title : @"-",
                         tf142.origin.x, tf142.origin.y, tf142.size.width, tf142.size.height,
                         bl142.origin.x, bl142.origin.y, bl142.size.width, bl142.size.height,
                         br142.origin.x, br142.origin.y, br142.size.width, br142.size.height,
                         self.window.rootViewController.presentedViewController ? 1 : 0,
                         (topIsDec142 && topDec142.isMaximized) ? 1 : 0);
            }
        }
    }
    if (self.window.rootViewController.presentedViewController) return NO;
    if (!candidate142) return NO;
    self.lcHostCorner142.candidate142 = candidate142;
    self.lcHostCorner142.fromRight142 = candRight142;
    self.lcHostCorner142.topPriority142 = candTop142;
    NSUInteger suppressed142 =
        [self lcArmFanSuppression142:candidate142 touch:touch];
    LCPiPLog(@"mac142 probe host-corner candidate top-priority=%d app=%@ fromRight=%d point=%.0f,%.0f suppressGuests=%lu claim=delaysBegan",
             candTop142 ? 1 : 0, candidate142.title,
             candRight142 ? 1 : 0, point.x, point.y,
             (unsigned long)suppressed142);
    return YES;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gr
    shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return gr == self.lcHostCorner142;
}
- (void)lcHostCornerFired142:(LCHostCornerGesture142 *)sender {
    if (sender.state != UIGestureRecognizerStateBegan || !sender.candidate142) return;
    [sender.candidate142 lcSummonFan142FromRight:sender.fromRight142 bottom:YES];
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
    // mac142 模态在场(导入文件管理器/弹窗):宿主层整层让触摸,
    // 客窗在模态底下不许截命中——选择器整页点不动滑不动实锤嫌疑。
    if (self.window.rootViewController.presentedViewController) {
        // mac142 专项探针:导入模态触摸定层。落点分桶记账——有账=触摸
        // 到了宿主层被让行;整页操作无账=触摸根本没到宿主(选择器层)。
        NSString *modalSig92 = [NSString stringWithFormat:@"modal92-%@-%ld-%ld",
            NSStringFromClass(self.window.rootViewController.presentedViewController.class),
            (long)(point.x / 60), (long)(point.y / 60)];
        if (![self.lcLastHitClassName isEqualToString:modalSig92]) {
            self.lcLastHitClassName = modalSig92;
            LCPiPLog(@"mac142 probe import-modal host-hit presented=%@ point=%.0f,%.0f key=%d",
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
        // mac142 三键覆盖预检:已呼出的三键几何上可能落在别的客体
        // 内容里,窗身命中会先被盖住它的客体吃掉。三键在宿主层
        // 先认(只认三键本体外扩命中框),其余照旧两遍判定穿透。
        if (event && event.type == UIEventTypeTouches) {
            for (UIView *sub in self.subviews.reverseObjectEnumerator) {
                if (![self lcIsVisibleWindow:sub]) continue;
                DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
                if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
                UIView *fanHit = [dec lcFanHit142:point];
                if (fanHit) {
                    self.shouldForwardTapAction = YES;
                    NSString *fanSig = [NSString stringWithFormat:@"fan142-%@", dec.dataUUID];
                    if (![self.lcLastHitClassName isEqualToString:fanSig]) {
                        self.lcLastHitClassName = fanSig;
                        LCPiPLog(@"mac142 probe fan-overlay hit app=%@ point=%.0f,%.0f",
                                 dec.title, point.x, point.y);
                    }
                    return fanHit;
                }
            }
        }
        // mac142 两遍判定:第一遍只认窗身(bounds内)命中,盖住的app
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
        // mac142 点击置顶:真实触摸落窗身即上层。旧门控拿 subviews.lastObject
        // 比,末位是隐藏窗/扇形层时判错且无证据账;改比最上可见窗。
        // 窗身主路在 Decorated 根视图零时长长按旁听(客体远程视图触摸
        // 不走 touchesBegan),这里 hitTest 命中时同步兜底。异步提层
        // 不搅本次 hitTest,客体触摸照常送达不取消。
        // mac142 专项探针:点击置顶窗口内定层。分清落点在窗身内/顶横条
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
                LCPiPLog(@"mac142 probe click-front host zone=%@ app=%@ uuid=%@ point=%.0f,%.0f sub=%.0f,%.0f winFrame=%.0f,%.0f,%.0fx%.0f hit=%@ alreadyTop=%d willRaise=%d",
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
        // mac142 角区起手抑制点击置顶抢层:落点有边角候选、命中
        // 窗却不是候选时,不先把命中客体提层(画面先翻、三键还没
        // 判定)。与 shouldReceiveTouch 共用候选口径,最上优先与
        // 被盖仲裁两条路都压;普通点窗身置顶照常。
        BOOL suppressRaise142 = NO;
        if (hitWindow && event && event.type == UIEventTypeTouches &&
            topVisible83 != hitWindow) {
            DecoratedAppSceneViewController *cand142 =
                [self lcCornerCandidate142AtPoint:point
                                        fromRight:NULL topPriority:NULL];
            DecoratedAppSceneViewController *hitDec142 =
                (id)hitWindow._viewDelegate;
            if (cand142 && hitDec142 != cand142) {
                suppressRaise142 = YES;
                NSString *supSig142 = [NSString stringWithFormat:@"sup142-%ld-%ld",
                    (long)(point.x / 80), (long)(point.y / 80)];
                if (![self.lcLastHitClassName isEqualToString:supSig142]) {
                    LCPiPLog(@"mac142 probe host-corner raise-suppressed candidate=%@ hit=%@ point=%.0f,%.0f",
                             cand142.title,
                             [hitDec142 isKindOfClass:DecoratedAppSceneViewController.class]
                                 ? hitDec142.title : @"-",
                             point.x, point.y);
                }
            }
        }
        if (!suppressRaise142 && hitWindow && event && event.type == UIEventTypeTouches &&
            topVisible83 != hitWindow) {
            UIView *win83 = hitWindow;
            DecoratedAppSceneViewController *dec83 =
                (id)win83._viewDelegate;
            BOOL isDec83 = [dec83 isKindOfClass:DecoratedAppSceneViewController.class];
            dispatch_async(dispatch_get_main_queue(), ^{
                [self bringSubviewToFront:win83];
                LCPiPLog(@"mac142 probe bring-to-front host uuid=%@ title=%@ point=%.0f,%.0f",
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
