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

// mac141 宿主边角仲裁识别器:候选成立的触摸由宿主先 claim。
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
@interface LCHostCornerGesture141 : UIGestureRecognizer
@property(nonatomic, weak) DecoratedAppSceneViewController *candidate141;
@property(nonatomic) BOOL fromRight141;
@property(nonatomic) CGPoint start141;
@property(nonatomic) BOOL topPriority141;
@property(nonatomic) CGPoint last141;
@property(nonatomic) BOOL terminalLogged141;
@property(nonatomic) BOOL fired141;
@property(nonatomic) NSUInteger generation141;
@end
@implementation LCHostCornerGesture141
// mac141 reject 探针补全:旧版只在观察窗满/外滑记 reject,短滑
// 结束/触摸被取消/多指全是哑巴死,真机账上 reject 0 行无从对账
// (且旧行不含关键事件子串,走普通行限速/合并可能被吞;本轮
// PiPManager 已给 host-corner 开 noisy 豁免+关键通道)。现每条
// 终局死路都记一行:落点/双分量/比值/距离/死因。一次触摸至多
// 一行,天然节流不刷屏。
- (void)lcLogReject141:(NSString *)reason loc:(CGPoint)loc {
    if (self.terminalLogged141) return;
    self.terminalLogged141 = YES;
    CGFloat dx = loc.x - self.start141.x, dy = loc.y - self.start141.y;
    CGFloat ix = self.fromRight141 ? -dx : dx;
    CGFloat iy = -dy;
    CGFloat ratio = (iy > 0) ? ix / iy : 0;
    LCPiPLog(@"mac141 probe host-corner reject reason=%@ top-priority=%d app=%@ fromRight=%d inward=%.0f,%.0f ratio=%.2f dist=%.0f start=%.0f,%.0f",
             reason, self.topPriority141 ? 1 : 0,
             self.candidate141.title ?: @"-", self.fromRight141 ? 1 : 0,
             ix, iy, ratio, hypot(dx, dy),
             self.start141.x, self.start141.y);
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.start141 = [touches.anyObject locationInView:self.view];
    self.last141 = self.start141;
    self.terminalLogged141 = NO;
    self.fired141 = NO;
    NSUInteger gen141 = ++self.generation141;
    if (event.allTouches.count > 1 || !self.candidate141) {
        [self lcLogReject141:event.allTouches.count > 1 ? @"multi" : @"no-candidate"
                         loc:self.start141];
        self.state = UIGestureRecognizerStateFailed; return;
    }
    // mac141 claim 静止超时:角区长按/按住不动时判定窗不许无限
    // 扣住触摸,0.35s 内位移<6pt 判 hold-timeout 放行,客体长按
    // 迟到但能触发;已明显移动的拖动不超时,继续等方向判定。
    __weak typeof(self) weak141 = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        LCHostCornerGesture141 *strong141 = weak141;
        if (!strong141 || strong141.generation141 != gen141) return;
        if (strong141.state != UIGestureRecognizerStatePossible) return;
        CGFloat moved141 = hypot(strong141.last141.x - strong141.start141.x,
                                 strong141.last141.y - strong141.start141.y);
        if (moved141 >= 6) return;
        [strong141 lcLogReject141:@"hold-timeout" loc:strong141.last141];
        strong141.state = UIGestureRecognizerStateFailed;
    });
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state != UIGestureRecognizerStatePossible) return;
    if (event.allTouches.count > 1) {
        [self lcLogReject141:@"multi"
                         loc:[touches.anyObject locationInView:self.view]];
        self.state = UIGestureRecognizerStateFailed; return;
    }
    CGPoint loc = [touches.anyObject locationInView:self.view];
    self.last141 = loc;
    CGFloat dx = loc.x - self.start141.x, dy = loc.y - self.start141.y;
    CGFloat dist141 = hypot(dx, dy);
    CGFloat ix = self.fromRight141 ? -dx : dx;
    CGFloat iy = -dy; // 只认下两角,向内=向上
    CGFloat ratio = (iy > 0) ? ix / iy : 0;
    // mac141 claim 后判定提前:斜滑双分量>=6、位移>=12 即 fire,
    // 不再等 16pt;竖/横刷单分量到 20 而另一分量<6 提前判死
    // 放行滚动,不扣到 48pt 观察窗满。
    if (dist141 >= 12 && ix >= 6 && iy >= 6 && ratio >= 0.3 && ratio <= 3.5) {
        LCPiPLog(@"mac141 probe host-corner fire top-priority=%d app=%@ fromRight=%d inward=%.0f,%.0f ratio=%.2f start=%.0f,%.0f",
                 self.topPriority141 ? 1 : 0,
                 self.candidate141.title, self.fromRight141 ? 1 : 0, ix, iy, ratio,
                 self.start141.x, self.start141.y);
        self.terminalLogged141 = YES;
        self.fired141 = YES;
        self.state = UIGestureRecognizerStateBegan;
    } else if (ix < -8 || iy < -8 ||
               (iy >= 20 && ix < 6) || (ix >= 20 && iy < 6) ||
               dist141 >= 48) {
        // mac141 外滑/纯竖/纯横提前判死放行;斜度不够但双分量都
        // 在涨的慢斜滑留到 48pt 观察窗,不冤杀(02:10 轨迹总比
        // 值 0.39 被门槛卡死实锤)。Failed 后被扣触摸补送达客体。
        NSString *reason141 = (ix < -8 || iy < -8) ? @"outward"
            : (iy >= 20 && ix < 6) ? @"vertical"
            : (ix >= 20 && iy < 6) ? @"horizontal" : @"window";
        [self lcLogReject141:reason141 loc:loc];
        self.state = UIGestureRecognizerStateFailed;
    }
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state == UIGestureRecognizerStatePossible) {
        // mac141 短滑/点按未凑够判定就结束:旧版哑巴死,现记账。
        [self lcLogReject141:@"ended"
                         loc:[touches.anyObject locationInView:self.view]];
        self.state = UIGestureRecognizerStateFailed;
    }
    else if (self.state == UIGestureRecognizerStateBegan) self.state = UIGestureRecognizerStateEnded;
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state == UIGestureRecognizerStatePossible) {
        // mac141 触摸被取消(客体 pan cancelsTouches/系统回收):
        // 旧版哑巴死,宿主判定死因无账的嫌疑路,现记账。
        [self lcLogReject141:@"cancelled"
                         loc:[touches.anyObject locationInView:self.view]];
    }
    self.state = (self.state == UIGestureRecognizerStateBegan)
        ? UIGestureRecognizerStateCancelled : UIGestureRecognizerStateFailed;
}
- (void)reset {
    // mac141 reject 兜底记账:mac140 账上 reject 0 行,识别器被
    // 系统静默 reset(无 ended/cancelled 回调)是嫌疑路。候选在、
    // 没 fire、没记过终局就补一行 reason=reset,死因不再无账。
    if (self.candidate141 && !self.fired141 && !self.terminalLogged141) {
        [self lcLogReject141:@"reset" loc:self.last141];
    }
    [super reset];
    self.candidate141 = nil;
    self.topPriority141 = NO;
    self.terminalLogged141 = NO;
    self.fired141 = NO;
    self.generation141++;
}
@end

@interface VirtualWindowsHostView () <UIGestureRecognizerDelegate>
@property(nonatomic, copy) NSString *lcLastHitClassName;
@property(nonatomic, strong) LCHostCornerGesture141 *lcHostCorner141;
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
        // mac141 宿主边角仲裁:挂宿主层,候选过滤在
        // shouldReceiveTouch;候选成立即 claim——delaysTouchesBegan
        // 扣住触摸不送命中客体,判定 fire 取消、reject 补送放行。
        // 非候选落点 shouldReceiveTouch 返回 NO,不扣任何触摸。
        LCHostCornerGesture141 *corner141 = [[LCHostCornerGesture141 alloc]
            initWithTarget:self action:@selector(lcHostCornerFired141:)];
        corner141.cancelsTouchesInView = YES;
        corner141.delaysTouchesBegan = YES;
        corner141.delaysTouchesEnded = NO;
        corner141.delegate = self;
        corner141.name = @"LCHostCorner141";
        [self addGestureRecognizer:corner141];
        self.lcHostCorner141 = corner141;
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

// mac141 最上客体下两角扩展接受区:与自家 corner pan 同口径
// (zone 64x64 再 inset -36 扩到 136x136)。起手落这里=想滑最上
// 客体三键,哪怕落点几何上在被盖客体内容里/窗外溢出条。
- (DecoratedAppSceneViewController *)lcTopCorner141AtPoint:(CGPoint)point
                                                 fromRight:(BOOL *)fromRight
                                                   topView:(UIView **)topView {
    UIView *topVisible = nil;
    NSUInteger visible141 = 0;
    for (UIView *cand in self.subviews) {
        if (![self lcIsVisibleWindow:cand]) continue;
        visible141++;
        topVisible = cand;
    }
    if (topView) *topView = topVisible;
    if (!topVisible || visible141 < 2) return nil;
    DecoratedAppSceneViewController *dec = (id)topVisible._viewDelegate;
    if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) return nil;
    if (dec.isMaximized) return nil;
    CGRect f = topVisible.frame;
    CGRect bl = CGRectMake(f.origin.x - 72, f.origin.y + f.size.height - 64, 136, 136);
    CGRect br = CGRectMake(f.origin.x + f.size.width - 64, f.origin.y + f.size.height - 64, 136, 136);
    BOOL inBL = CGRectContainsPoint(bl, point);
    BOOL inBR = CGRectContainsPoint(br, point);
    if (!inBL && !inBR) return nil;
    if (fromRight) *fromRight = inBR && !inBL;
    return dec;
}

// mac141 候选选定:最上客体下两角优先——起手落最上客体角区扩
// 展接受面,候选就是最上客体,不选被盖客体(治 Dokkan 叠抖音
// 滑 Dokkan 三键老滑到抖音)。起手不在最上客体角区,才走被盖
// 客体原仲裁(扇区窗内28+窗外36,多候选重叠取面积小者);想滑
// 下面客体先点它提层再滑。
// mac141 候选成立即武装副层开扇抑制:所有非候选可见客体本次
// 触摸不自家开扇(与提层抑制同口径再加一层),宿主 fire 后
// summon 候选;reject/放行后令牌靠触摸时间戳自然失效,副层后
// 续触摸照常。开扇抑制与 claim 并行:claim 扣触摸压滚动,令
// 牌压副层自家 corner-pan 抢开错扇。返回被压
// 客体数记进 candidate 账,三层以上叠窗压没压全一眼可查。
- (NSUInteger)lcArmFanSuppression141:(DecoratedAppSceneViewController *)candidate
                               touch:(UITouch *)touch {
    NSUInteger suppressed = 0;
    for (UIView *sub in self.subviews) {
        if (![self lcIsVisibleWindow:sub]) continue;
        DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
        if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
        if (dec != candidate) suppressed++;
    }
    [DecoratedAppSceneViewController
        lcArmFanSuppression141Candidate:candidate
                       touchTimestamp:touch.timestamp];
    return suppressed;
}
// mac141 候选选定抽成共用口径:shouldReceiveTouch(claim 武装)
// 与 hitTest(提层抑制)必须认同一个候选,否则 hitTest 先把非
// 候选提层、claim 判定还没开始画面先翻。最上客体下两角优先,
// 不在最上客体角区才走被盖客体原仲裁。
- (DecoratedAppSceneViewController *)lcCornerCandidate141AtPoint:(CGPoint)point
                                                       fromRight:(BOOL *)fromRight
                                                     topPriority:(BOOL *)topPriority {
    BOOL topRight141 = NO;
    UIView *topVisible = nil;
    DecoratedAppSceneViewController *topDec141 =
        [self lcTopCorner141AtPoint:point fromRight:&topRight141 topView:&topVisible];
    if (topDec141) {
        if (fromRight) *fromRight = topRight141;
        if (topPriority) *topPriority = YES;
        return topDec141;
    }
    DecoratedAppSceneViewController *best = nil;
    BOOL bestRight = NO;
    CGFloat bestArea = CGFLOAT_MAX;
    for (UIView *sub in self.subviews) {
        if (sub == topVisible || ![self lcIsVisibleWindow:sub]) continue;
        DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
        if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
        if (dec.isMaximized || [dec lcFanIsOpen141]) continue;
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
    if (gr != self.lcHostCorner141) return YES;
    if (self.window.rootViewController.presentedViewController) return NO;
    CGPoint point = [touch locationInView:self];
    BOOL candRight141 = NO;
    BOOL candTop141 = NO;
    DecoratedAppSceneViewController *candidate141 =
        [self lcCornerCandidate141AtPoint:point
                                fromRight:&candRight141
                              topPriority:&candTop141];
    if (!candidate141) return NO;
    self.lcHostCorner141.candidate141 = candidate141;
    self.lcHostCorner141.fromRight141 = candRight141;
    self.lcHostCorner141.topPriority141 = candTop141;
    NSUInteger suppressed141 =
        [self lcArmFanSuppression141:candidate141 touch:touch];
    LCPiPLog(@"mac141 probe host-corner candidate top-priority=%d app=%@ fromRight=%d point=%.0f,%.0f suppressGuests=%lu claim=delaysBegan",
             candTop141 ? 1 : 0, candidate141.title,
             candRight141 ? 1 : 0, point.x, point.y,
             (unsigned long)suppressed141);
    return YES;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gr
    shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return gr == self.lcHostCorner141;
}
- (void)lcHostCornerFired141:(LCHostCornerGesture141 *)sender {
    if (sender.state != UIGestureRecognizerStateBegan || !sender.candidate141) return;
    [sender.candidate141 lcSummonFan141FromRight:sender.fromRight141 bottom:YES];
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
    // mac141 模态在场(导入文件管理器/弹窗):宿主层整层让触摸,
    // 客窗在模态底下不许截命中——选择器整页点不动滑不动实锤嫌疑。
    if (self.window.rootViewController.presentedViewController) {
        // mac141 专项探针:导入模态触摸定层。落点分桶记账——有账=触摸
        // 到了宿主层被让行;整页操作无账=触摸根本没到宿主(选择器层)。
        NSString *modalSig92 = [NSString stringWithFormat:@"modal92-%@-%ld-%ld",
            NSStringFromClass(self.window.rootViewController.presentedViewController.class),
            (long)(point.x / 60), (long)(point.y / 60)];
        if (![self.lcLastHitClassName isEqualToString:modalSig92]) {
            self.lcLastHitClassName = modalSig92;
            LCPiPLog(@"mac141 probe import-modal host-hit presented=%@ point=%.0f,%.0f key=%d",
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
        // mac141 三键覆盖预检:已呼出的三键几何上可能落在别的客体
        // 内容里,窗身命中会先被盖住它的客体吃掉。三键在宿主层
        // 先认(只认三键本体外扩命中框),其余照旧两遍判定穿透。
        if (event && event.type == UIEventTypeTouches) {
            for (UIView *sub in self.subviews.reverseObjectEnumerator) {
                if (![self lcIsVisibleWindow:sub]) continue;
                DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
                if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
                UIView *fanHit = [dec lcFanHit141:point];
                if (fanHit) {
                    self.shouldForwardTapAction = YES;
                    NSString *fanSig = [NSString stringWithFormat:@"fan141-%@", dec.dataUUID];
                    if (![self.lcLastHitClassName isEqualToString:fanSig]) {
                        self.lcLastHitClassName = fanSig;
                        LCPiPLog(@"mac141 probe fan-overlay hit app=%@ point=%.0f,%.0f",
                                 dec.title, point.x, point.y);
                    }
                    return fanHit;
                }
            }
        }
        // mac141 两遍判定:第一遍只认窗身(bounds内)命中,盖住的app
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
        // mac141 点击置顶:真实触摸落窗身即上层。旧门控拿 subviews.lastObject
        // 比,末位是隐藏窗/扇形层时判错且无证据账;改比最上可见窗。
        // 窗身主路在 Decorated 根视图零时长长按旁听(客体远程视图触摸
        // 不走 touchesBegan),这里 hitTest 命中时同步兜底。异步提层
        // 不搅本次 hitTest,客体触摸照常送达不取消。
        // mac141 专项探针:点击置顶窗口内定层。分清落点在窗身内/顶横条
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
                LCPiPLog(@"mac141 probe click-front host zone=%@ app=%@ uuid=%@ point=%.0f,%.0f sub=%.0f,%.0f winFrame=%.0f,%.0f,%.0fx%.0f hit=%@ alreadyTop=%d willRaise=%d",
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
        // mac141 角区起手抑制点击置顶抢层:落点有边角候选、命中
        // 窗却不是候选时,不先把命中客体提层(画面先翻、三键还没
        // 判定)。与 shouldReceiveTouch 共用候选口径,最上优先与
        // 被盖仲裁两条路都压;普通点窗身置顶照常。
        BOOL suppressRaise141 = NO;
        if (hitWindow && event && event.type == UIEventTypeTouches &&
            topVisible83 != hitWindow) {
            DecoratedAppSceneViewController *cand141 =
                [self lcCornerCandidate141AtPoint:point
                                        fromRight:NULL topPriority:NULL];
            DecoratedAppSceneViewController *hitDec141 =
                (id)hitWindow._viewDelegate;
            if (cand141 && hitDec141 != cand141) {
                suppressRaise141 = YES;
                NSString *supSig141 = [NSString stringWithFormat:@"sup141-%ld-%ld",
                    (long)(point.x / 80), (long)(point.y / 80)];
                if (![self.lcLastHitClassName isEqualToString:supSig141]) {
                    LCPiPLog(@"mac141 probe host-corner raise-suppressed candidate=%@ hit=%@ point=%.0f,%.0f",
                             cand141.title,
                             [hitDec141 isKindOfClass:DecoratedAppSceneViewController.class]
                                 ? hitDec141.title : @"-",
                             point.x, point.y);
                }
            }
        }
        if (!suppressRaise141 && hitWindow && event && event.type == UIEventTypeTouches &&
            topVisible83 != hitWindow) {
            UIView *win83 = hitWindow;
            DecoratedAppSceneViewController *dec83 =
                (id)win83._viewDelegate;
            BOOL isDec83 = [dec83 isKindOfClass:DecoratedAppSceneViewController.class];
            dispatch_async(dispatch_get_main_queue(), ^{
                [self bringSubviewToFront:win83];
                LCPiPLog(@"mac141 probe bring-to-front host uuid=%@ title=%@ point=%.0f,%.0f",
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
