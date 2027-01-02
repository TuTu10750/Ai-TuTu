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

// mac146 宿主边角仲裁识别器:挂在独立 overlay 层上(见下方
// LCCornerOverlay146),不再挂客体父视图。mac141-143 三轮实锤:
// 客体是远程 scene,落点进客体窗身时父视图 hitTest/识别器
// shouldReceiveTouch 根本不被调用(candidate/hitTest-claim 全哑),
// 扩区/delays/父层 claim 全救不了;只有溢出到窗身外的落点宿主
// 才看得见(副体一滑就出、主体滑不出就是这么来的)。mac146 改
// 真·路 A:透明 overlay 作宿主层兄弟视图压在客体之上,系统命中
// 先问它,hitTest 只认最上客体下两角扇区 claim、其余穿透。
// 扇区窗内 24+窗外/向下 84(108x108)不变。代价明说:扇区内
// 起手的副层竖刷/点按/长按被 overlay 吃掉,reject 不能补送远程
// 客体;扇区外不受影响。最上客体优先(Arue 口径:Dokkan 叠抖音
// 滑 Dokkan 三键;想滑下面客体先点它提层再滑)。
@interface LCHostCornerGesture146 : UIGestureRecognizer
@property(nonatomic, weak) DecoratedAppSceneViewController *candidate146;
@property(nonatomic) BOOL fromRight146;
@property(nonatomic) CGPoint start146;
@property(nonatomic) BOOL topPriority146;
@property(nonatomic) CGPoint last146;
@property(nonatomic) BOOL terminalLogged146;
@property(nonatomic) BOOL fired146;
@property(nonatomic) NSUInteger generation146;
@end
@implementation LCHostCornerGesture146
// mac146 reject 探针补全:旧版只在观察窗满/外滑记 reject,短滑
// 结束/触摸被取消/多指全是哑巴死,真机账上 reject 0 行无从对账
// (且旧行不含关键事件子串,走普通行限速/合并可能被吞;本轮
// PiPManager 已给 host-corner 开 noisy 豁免+关键通道)。现每条
// 终局死路都记一行:落点/双分量/比值/距离/死因。一次触摸至多
// 一行,天然节流不刷屏。
- (void)lcLogReject146:(NSString *)reason loc:(CGPoint)loc {
    if (self.terminalLogged146) return;
    self.terminalLogged146 = YES;
    CGFloat dx = loc.x - self.start146.x, dy = loc.y - self.start146.y;
    CGFloat ix = self.fromRight146 ? -dx : dx;
    CGFloat iy = -dy;
    CGFloat ratio = (iy > 0) ? ix / iy : 0;
    LCPiPLog(@"mac146 probe host-corner reject reason=%@ top-priority=%d app=%@ fromRight=%d inward=%.0f,%.0f ratio=%.2f dist=%.0f start=%.0f,%.0f",
             reason, self.topPriority146 ? 1 : 0,
             self.candidate146.title ?: @"-", self.fromRight146 ? 1 : 0,
             ix, iy, ratio, hypot(dx, dy),
             self.start146.x, self.start146.y);
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.start146 = [touches.anyObject locationInView:self.view];
    self.last146 = self.start146;
    self.terminalLogged146 = NO;
    self.fired146 = NO;
    NSUInteger gen146 = ++self.generation146;
    if (event.allTouches.count > 1 || !self.candidate146) {
        [self lcLogReject146:event.allTouches.count > 1 ? @"multi" : @"no-candidate"
                         loc:self.start146];
        self.state = UIGestureRecognizerStateFailed; return;
    }
    // mac146 claim 静止超时:角区长按/按住不动时判定窗不许无限
    // 扣住触摸,0.35s 内位移<6pt 判 hold-timeout 放行,客体长按
    // 迟到但能触发;已明显移动的拖动不超时,继续等方向判定。
    __weak typeof(self) weak146 = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        LCHostCornerGesture146 *strong146 = weak146;
        if (!strong146 || strong146.generation146 != gen146) return;
        if (strong146.state != UIGestureRecognizerStatePossible) return;
        CGFloat moved146 = hypot(strong146.last146.x - strong146.start146.x,
                                 strong146.last146.y - strong146.start146.y);
        if (moved146 >= 6) return;
        [strong146 lcLogReject146:@"hold-timeout" loc:strong146.last146];
        strong146.state = UIGestureRecognizerStateFailed;
    });
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state != UIGestureRecognizerStatePossible) return;
    if (event.allTouches.count > 1) {
        [self lcLogReject146:@"multi"
                         loc:[touches.anyObject locationInView:self.view]];
        self.state = UIGestureRecognizerStateFailed; return;
    }
    CGPoint loc = [touches.anyObject locationInView:self.view];
    self.last146 = loc;
    CGFloat dx = loc.x - self.start146.x, dy = loc.y - self.start146.y;
    CGFloat dist146 = hypot(dx, dy);
    CGFloat ix = self.fromRight146 ? -dx : dx;
    CGFloat iy = -dy; // 只认下两角,向内=向上
    CGFloat ratio = (iy > 0) ? ix / iy : 0;
    // mac146 claim 后判定提前:斜滑双分量>=6、位移>=12 即 fire,
    // 不再等 16pt;竖/横刷单分量到 20 而另一分量<6 提前判死
    // 放行滚动,不扣到 48pt 观察窗满。
    if (dist146 >= 12 && ix >= 6 && iy >= 6 && ratio >= 0.3 && ratio <= 3.5) {
        LCPiPLog(@"mac146 probe host-corner fire top-priority=%d app=%@ fromRight=%d inward=%.0f,%.0f ratio=%.2f start=%.0f,%.0f",
                 self.topPriority146 ? 1 : 0,
                 self.candidate146.title, self.fromRight146 ? 1 : 0, ix, iy, ratio,
                 self.start146.x, self.start146.y);
        self.terminalLogged146 = YES;
        self.fired146 = YES;
        self.state = UIGestureRecognizerStateBegan;
    } else if (ix < -8 || iy < -8 ||
               (iy >= 20 && ix < 6) || (ix >= 20 && iy < 6) ||
               dist146 >= 48) {
        // mac146 外滑/纯竖/纯横提前判死放行;斜度不够但双分量都
        // 在涨的慢斜滑留到 48pt 观察窗,不冤杀(02:10 轨迹总比
        // 值 0.39 被门槛卡死实锤)。Failed 后本次触摸结束,扇区内不补送客体。
        NSString *reason146 = (ix < -8 || iy < -8) ? @"outward"
            : (iy >= 20 && ix < 6) ? @"vertical"
            : (ix >= 20 && iy < 6) ? @"horizontal" : @"window";
        [self lcLogReject146:reason146 loc:loc];
        self.state = UIGestureRecognizerStateFailed;
    }
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state == UIGestureRecognizerStatePossible) {
        // mac146 短滑/点按未凑够判定就结束:旧版哑巴死,现记账。
        [self lcLogReject146:@"ended"
                         loc:[touches.anyObject locationInView:self.view]];
        self.state = UIGestureRecognizerStateFailed;
    }
    else if (self.state == UIGestureRecognizerStateBegan) self.state = UIGestureRecognizerStateEnded;
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state == UIGestureRecognizerStatePossible) {
        // mac146 触摸被取消(客体 pan cancelsTouches/系统回收):
        // 旧版哑巴死,宿主判定死因无账的嫌疑路,现记账。
        [self lcLogReject146:@"cancelled"
                         loc:[touches.anyObject locationInView:self.view]];
    }
    self.state = (self.state == UIGestureRecognizerStateBegan)
        ? UIGestureRecognizerStateCancelled : UIGestureRecognizerStateFailed;
}
- (void)reset {
    // mac146 reject 兜底记账:mac140 账上 reject 0 行,识别器被
    // 系统静默 reset(无 ended/cancelled 回调)是嫌疑路。候选在、
    // 没 fire、没记过终局就补一行 reason=reset,死因不再无账。
    if (self.candidate146 && !self.fired146 && !self.terminalLogged146) {
        [self lcLogReject146:@"reset" loc:self.last146];
    }
    [super reset];
    self.candidate146 = nil;
    self.topPriority146 = NO;
    self.terminalLogged146 = NO;
    self.fired146 = NO;
    self.generation146++;
}
@end

@class LCCornerOverlay146;
@class LCCornerOverlayWindow146;
@interface VirtualWindowsHostView () <UIGestureRecognizerDelegate>
@property(nonatomic, copy) NSString *lcLastHitClassName;
@property(nonatomic, strong) LCHostCornerGesture146 *lcHostCorner146;
@property(nonatomic, copy) NSString *lcTouchProbeSig146;
@property(nonatomic) NSTimeInterval lcTouchProbeTime146;
@property(nonatomic, strong) LCCornerOverlay146 *lcCornerOverlay146;
@property(nonatomic, strong) LCCornerOverlayWindow146 *lcCornerOverlayWindow146;
@property(nonatomic) BOOL lcOverlayWindowLogged146;
@property(nonatomic) BOOL lcHiddenPanelUnlocked146;
@property(nonatomic, copy) NSString *lcOverlayProbeSig146;
@property(nonatomic) NSTimeInterval lcOverlayProbeTime146;
- (BOOL)lcOverlayClaim146AtPoint:(CGPoint)point;
@end

// mac146 独立 overlay window:145 实锤同 window 兄弟视图靠不住——
// overlay 装上后 SwiftUI hosting view 被提层压回其上,z 快照
// topClass=_UIHostingView,角区滑动一次没问到 overlay;自愈写在
// hitTest 入口,被压住永远轮不到,死锁。146 改独立 UIWindow:
// windowLevel=Normal+1 恒在主 window 之上,不跟 hosting view/Dock
// rail 抢 z 序;扇区外 hitTest 返回 nil 穿透下层 window,扇区内
// claim 返回 overlay 视图,识别器挂 overlay 视图接触摸。绝不
// makeKeyWindow:键盘/第一响应/状态栏 tap 仍归主 window。模态
// (选择器桥/导入)在主 window presented,claim 判定认 presented
// 让行穿透;隐藏面板认 isHiddenAppUnlocked 状态让行;fan 已开不
// claim;单客体/最大化无候选穿透;PiP 是系统层在更高处不受影响;
// 三指一指落扇区仍可能被 claim 吃掉(丑话,真机验)。若独立
// window 仍被远程 scene 绕过,overlay-hitTest 探针记 windowLevel/
// key 状态可证明,转路 B 客体侧 TweakLoader 仲裁。
@interface LCCornerOverlay146 : UIView
@property(nonatomic, weak) VirtualWindowsHostView *host146;
@end
@implementation LCCornerOverlay146
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.hidden || self.alpha <= 0.01 || !self.userInteractionEnabled)
        return nil;
    if (!event || event.type != UIEventTypeTouches) return nil;
    if (!CGRectContainsPoint(self.bounds, point)) return nil;
    // overlay window 与主 window 同 scene 同 bounds,坐标同口径。
    return [self.host146 lcOverlayClaim146AtPoint:point] ? self : nil;
}
@end

@interface LCCornerOverlayWindow146 : UIWindow
@property(nonatomic, weak) VirtualWindowsHostView *host146;
@property(nonatomic, weak) LCCornerOverlay146 *overlay146;
@end
@implementation LCCornerOverlayWindow146
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.hidden || self.alpha <= 0.01 || !self.userInteractionEnabled)
        return nil;
    if (!event || event.type != UIEventTypeTouches) return nil;
    if (!CGRectContainsPoint(self.bounds, point)) return nil;
    // 扇区外返回 nil:触摸穿透到下层主 window/客体,不吞桌面/Dock/
    // 模态操作;扇区内 claim 才返回 overlay 视图接管判定。
    return [self.host146 lcOverlayClaim146AtPoint:point]
        ? (UIView *)self.overlay146 : nil;
}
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
        // mac146 宿主边角仲裁:识别器挂独立 overlay 层;扇区由
        // overlay hitTest claim,触摸不进被盖住它的远程客体。
        LCCornerOverlay146 *overlay146 = [[LCCornerOverlay146 alloc]
            initWithFrame:frame];
        overlay146.backgroundColor = UIColor.clearColor;
        overlay146.opaque = NO;
        overlay146.autoresizingMask =
            UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        overlay146.host146 = self;
        self.lcCornerOverlay146 = overlay146;
        LCHostCornerGesture146 *corner146 = [[LCHostCornerGesture146 alloc]
            initWithTarget:self action:@selector(lcHostCornerFired146:)];
        corner146.cancelsTouchesInView = YES;
        corner146.delaysTouchesBegan = NO; // mac146 overlay 已 claim,无需 delay
        corner146.delaysTouchesEnded = NO;
        corner146.delegate = self;
        corner146.name = @"LCHostCorner146";
        [overlay146 addGestureRecognizer:corner146];
        self.lcHostCorner146 = corner146;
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

// mac146 overlay window 安装:宿主层进 window 时把独立 overlay
// window 挂到同一 windowScene 并显示(不 makeKey);宿主层离窗
// 同步隐藏 overlay window,不留孤层盖桌面。Swift 提层路径调
// lcEnsureCornerOverlayWindow146 只校场景/尺寸/可见,层级靠
// windowLevel 恒定,不再 bringSubviewToFront 抢 z 序。
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.window) {
        [self lcEnsureCornerOverlayWindow146];
    } else {
        self.lcCornerOverlayWindow146.hidden = YES;
        self.lcOverlayWindowLogged146 = NO;
    }
}
- (void)lcSetHiddenPanelUnlocked146:(BOOL)unlocked {
    self.lcHiddenPanelUnlocked146 = unlocked;
}
- (void)lcEnsureCornerOverlayWindow146 {
    UIWindow *mainWin146 = self.window;
    if (!mainWin146 || !self.lcCornerOverlay146) return;
    UIWindowScene *scene146 = mainWin146.windowScene;
    if (!scene146) return;
    if (!self.lcCornerOverlayWindow146) {
        LCCornerOverlayWindow146 *win146 =
            [[LCCornerOverlayWindow146 alloc] initWithWindowScene:scene146];
        win146.frame = mainWin146.bounds;
        win146.windowLevel = UIWindowLevelNormal + 1;
        win146.backgroundColor = UIColor.clearColor;
        win146.opaque = NO;
        win146.userInteractionEnabled = YES;
        win146.host146 = self;
        win146.overlay146 = self.lcCornerOverlay146;
        self.lcCornerOverlay146.frame = win146.bounds;
        self.lcCornerOverlay146.autoresizingMask =
            UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [win146 addSubview:self.lcCornerOverlay146];
        self.lcCornerOverlayWindow146 = win146;
    }
    LCCornerOverlayWindow146 *win146 = self.lcCornerOverlayWindow146;
    if (win146.windowScene != scene146) win146.windowScene = scene146;
    if (!CGRectEqualToRect(win146.frame, mainWin146.bounds))
        win146.frame = mainWin146.bounds;
    if (!CGRectEqualToRect(self.lcCornerOverlay146.frame, win146.bounds))
        self.lcCornerOverlay146.frame = win146.bounds;
    win146.hidden = NO; // 只显示,绝不 makeKeyWindow
    if (!self.lcOverlayWindowLogged146) {
        self.lcOverlayWindowLogged146 = YES;
        LCPiPLog(@"mac146 probe host-corner overlay-installed frame=%.0f,%.0f,%.0fx%.0f winLevel=%.0f overlayWinHidden=%d overlayWinKey=%d mainKey=%d sceneMatch=%d",
                 win146.frame.origin.x, win146.frame.origin.y,
                 win146.frame.size.width, win146.frame.size.height,
                 win146.windowLevel, win146.hidden ? 1 : 0,
                 win146.isKeyWindow ? 1 : 0,
                 mainWin146.isKeyWindow ? 1 : 0,
                 win146.windowScene == scene146 ? 1 : 0);
    }
}
- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.window && self.lcCornerOverlayWindow146 &&
        !CGRectEqualToRect(self.lcCornerOverlayWindow146.frame, self.window.bounds)) {
        self.lcCornerOverlayWindow146.frame = self.window.bounds;
        self.lcCornerOverlay146.frame = self.lcCornerOverlayWindow146.bounds;
    }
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

// mac146 最上客体下两角 claim 扇区:窗内 24 + 窗外/向下 84
// (108x108)。mac142 扩到 184 仍全哑,证明问题不在区大小而在
// 触摸路由;本轮收窄扇区减小吃掉副层操作的代价,起手分布
// (mac139 失败组偏外 +31..+67、偏下 +45..+54)仍在扇区内。
- (DecoratedAppSceneViewController *)lcTopCorner146AtPoint:(CGPoint)point
                                                 fromRight:(BOOL *)fromRight
                                                   topView:(UIView **)topView {
    UIView *topVisible = nil;
    NSUInteger visible146 = 0;
    for (UIView *cand in self.subviews) {
        if (![self lcIsVisibleWindow:cand]) continue;
        visible146++;
        topVisible = cand;
    }
    if (topView) *topView = topVisible;
    if (!topVisible || visible146 < 2) return nil;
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

// mac146 候选选定:最上客体下两角优先——起手落最上客体角区扩
// 展接受面,候选就是最上客体,不选被盖客体(治 Dokkan 叠抖音
// 滑 Dokkan 三键老滑到抖音)。起手不在最上客体角区,才走被盖
// 客体原仲裁(扇区窗内28+窗外36,多候选重叠取面积小者);想滑
// 下面客体先点它提层再滑。
// mac146 候选成立即武装副层开扇抑制:所有非候选可见客体本次
// 触摸不自家开扇(与提层抑制同口径再加一层),宿主 fire 后
// summon 候选;reject/放行后令牌靠触摸时间戳自然失效,副层后
// 续触摸照常。开扇抑制与 claim 并行:claim 扣触摸压滚动,令
// 牌压副层自家 corner-pan 抢开错扇。返回被压
// 客体数记进 candidate 账,三层以上叠窗压没压全一眼可查。
- (NSUInteger)lcArmFanSuppression146:(DecoratedAppSceneViewController *)candidate
                               touch:(UITouch *)touch {
    NSUInteger suppressed = 0;
    for (UIView *sub in self.subviews) {
        if (![self lcIsVisibleWindow:sub]) continue;
        DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
        if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
        if (dec != candidate) suppressed++;
    }
    [DecoratedAppSceneViewController
        lcArmFanSuppression146Candidate:candidate
                       touchTimestamp:touch.timestamp];
    return suppressed;
}
// mac146 候选选定抽成共用口径:shouldReceiveTouch(claim 武装)
// 与 hitTest(提层抑制)必须认同一个候选,否则 hitTest 先把非
// 候选提层、claim 判定还没开始画面先翻。最上客体下两角优先,
// 不在最上客体角区才走被盖客体原仲裁。
- (DecoratedAppSceneViewController *)lcCornerCandidate146AtPoint:(CGPoint)point
                                                       fromRight:(BOOL *)fromRight
                                                     topPriority:(BOOL *)topPriority {
    BOOL topRight146 = NO;
    UIView *topVisible = nil;
    DecoratedAppSceneViewController *topDec146 =
        [self lcTopCorner146AtPoint:point fromRight:&topRight146 topView:&topVisible];
    if (topDec146) {
        if (fromRight) *fromRight = topRight146;
        if (topPriority) *topPriority = YES;
        return topDec146;
    }
    DecoratedAppSceneViewController *best = nil;
    BOOL bestRight = NO;
    CGFloat bestArea = CGFLOAT_MAX;
    for (UIView *sub in self.subviews) {
        if (sub == topVisible || ![self lcIsVisibleWindow:sub]) continue;
        DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
        if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
        if (dec.isMaximized || [dec lcFanIsOpen146]) continue;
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
// mac146 overlay claim 判定:模态在场整层让行;隐藏面板让行认
// 本体状态 lcHiddenPanelUnlocked146(Swift 发布),不再拿 root z 序
// 当代理——144 那道守卫疑似把 claim 永久关死且 NO 路径不记账,
// 与 overlay 被压 root 之下账面一模一样。145 每次 hitTest 节流记
// result/reason+z 快照,一轮分清守卫/层级/远程 scene 绕过。最上
// 客体下两角扇区无条件 claim(窗身内落点也认);被盖客体候选只在
// 落点溢出到所有客体窗身外时 claim,保住副体溢出滑出通路。
- (BOOL)lcOverlayClaim146AtPoint:(CGPoint)point {
    UIWindow *win146 = self.window;
    NSString *reason146 = nil;
    BOOL claimRight146 = NO;
    BOOL claimTop146 = NO;
    DecoratedAppSceneViewController *claimDec146 = nil;
    if (self.hidden || self.alpha <= 0.01 || !self.userInteractionEnabled) {
        reason146 = @"host-hidden";
    } else if (!win146) {
        reason146 = @"no-window";
    } else if (win146.rootViewController.presentedViewController) {
        reason146 = @"modal";
    } else if (self.lcHiddenPanelUnlocked146) {
        reason146 = @"hidden-panel";
    } else {
        claimDec146 = [self lcCornerCandidate146AtPoint:point
                                               fromRight:&claimRight146
                                             topPriority:&claimTop146];
        if (!claimDec146) {
            reason146 = @"no-candidate";
        } else if ([claimDec146 lcFanIsOpen146]) {
            reason146 = @"fan-open";
        } else if (!claimTop146) {
            reason146 = @"claim";
            for (UIView *sub146 in self.subviews) {
                if (![self lcIsVisibleWindow:sub146]) continue;
                if (CGRectContainsPoint(sub146.frame, point)) {
                    reason146 = @"covered";
                    break;
                }
            }
        } else {
            reason146 = @"claim";
        }
    }
    BOOL claim146 = [reason146 isEqualToString:@"claim"];
    if (claim146) self.shouldForwardTapAction = YES;
    // 全终局探针:同 reason+落点桶 0.3s 节流,防 hitTest 高频刷屏。
    // 独立 window 后改记 windowLevel/key 状态:有 overlay-hitTest
    // 账=独立 window 被问到;仍 0 行且 overlay-installed 证明
    // winLevel>Normal 且未隐藏,才判远程 scene 绕过、转路 B。
    NSString *sig146 = [NSString stringWithFormat:@"ov146-%@-%ld-%ld-%@",
        reason146, (long)(point.x / 40), (long)(point.y / 40),
        claimDec146 ? claimDec146.dataUUID : @"-"];
    NSTimeInterval now146 = CACurrentMediaTime();
    if (![sig146 isEqualToString:self.lcOverlayProbeSig146] ||
        now146 - self.lcOverlayProbeTime146 >= 0.3) {
        self.lcOverlayProbeSig146 = sig146;
        self.lcOverlayProbeTime146 = now146;
        NSUInteger visible146 = 0;
        for (UIView *sub146 in self.subviews)
            if ([self lcIsVisibleWindow:sub146]) visible146++;
        LCCornerOverlayWindow146 *ow146 = self.lcCornerOverlayWindow146;
        LCPiPLog(@"mac146 probe host-corner overlay-hitTest result=%d reason=%@ point=%.0f,%.0f candidate=%@ top-priority=%d fromRight=%d visible=%lu presented=%d hiddenPanel=%d fanOpen=%d winLevel=%.0f overlayWinHidden=%d overlayWinKey=%d mainKey=%d sceneMatch=%d",
                 claim146 ? 1 : 0, reason146, point.x, point.y,
                 claimDec146 ? claimDec146.title : @"-",
                 claimTop146 ? 1 : 0, claimRight146 ? 1 : 0,
                 (unsigned long)visible146,
                 win146.rootViewController.presentedViewController ? 1 : 0,
                 self.lcHiddenPanelUnlocked146 ? 1 : 0,
                 claimDec146 && [claimDec146 lcFanIsOpen146] ? 1 : 0,
                 ow146 ? ow146.windowLevel : -1.0,
                 ow146 ? (ow146.hidden ? 1 : 0) : -1,
                 ow146 ? (ow146.isKeyWindow ? 1 : 0) : -1,
                 win146.isKeyWindow ? 1 : 0,
                 ow146 && win146 && ow146.windowScene == win146.windowScene ? 1 : 0);
        if (claim146) {
            LCPiPLog(@"mac146 probe host-corner hitTest-claim app=%@ fromRight=%d top-priority=%d point=%.0f,%.0f overlayWindow=1",
                     claimDec146.title, claimRight146 ? 1 : 0,
                     claimTop146 ? 1 : 0, point.x, point.y);
        }
    }
    return claim146;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gr shouldReceiveTouch:(UITouch *)touch {
    if (gr != self.lcHostCorner146) return YES;
    CGPoint point = [touch locationInView:self];
    BOOL candRight146 = NO;
    BOOL candTop146 = NO;
    DecoratedAppSceneViewController *candidate146 =
        [self lcCornerCandidate146AtPoint:point
                                fromRight:&candRight146
                              topPriority:&candTop146];
    // mac146 定层探针:mac141 candidate 全程 0 行,死在区外起手/
    // 没被调用/日志掉段分不清。现多窗时每次触摸记落点+候选结果+
    // 最上客体与两角区框+模态在场,同桶 0.3s 节流。有 touch-seen
    // 无 candidate=区外起手;连 touch-seen 都没有=识别器没被调用
    // 或整段掉账(与 click-front 行对照)。
    {
        UIView *top146 = nil; NSUInteger visible146 = 0;
        for (UIView *cand146 in self.subviews) {
            if (![self lcIsVisibleWindow:cand146]) continue;
            visible146++; top146 = cand146;
        }
        if (visible146 >= 2) {
            DecoratedAppSceneViewController *topDec146 = (id)top146._viewDelegate;
            BOOL topIsDec146 = [topDec146 isKindOfClass:DecoratedAppSceneViewController.class];
            CGRect tf146 = top146.frame;
            CGRect bl146 = CGRectMake(tf146.origin.x - 84, tf146.origin.y + tf146.size.height - 24, 108, 108);
            CGRect br146 = CGRectMake(tf146.origin.x + tf146.size.width - 24, tf146.origin.y + tf146.size.height - 24, 108, 108);
            NSString *sig146 = [NSString stringWithFormat:@"tp146-%ld-%ld-%@-%d",
                (long)(point.x / 40), (long)(point.y / 40),
                candidate146 ? candidate146.dataUUID : @"-", candTop146 ? 1 : 0];
            NSTimeInterval now146 = touch.timestamp;
            if (![sig146 isEqualToString:self.lcTouchProbeSig146] ||
                now146 - self.lcTouchProbeTime146 >= 0.3) {
                self.lcTouchProbeSig146 = sig146;
                self.lcTouchProbeTime146 = now146;
                LCPiPLog(@"mac146 probe host-corner touch-seen point=%.0f,%.0f candidate=%@ top-priority=%d visible=%lu top=%@ topFrame=%.0f,%.0f,%.0fx%.0f bl=%.0f,%.0f,%.0fx%.0f br=%.0f,%.0f,%.0fx%.0f presented=%d maximized=%d",
                         point.x, point.y,
                         candidate146 ? candidate146.title : @"-",
                         candTop146 ? 1 : 0, (unsigned long)visible146,
                         topIsDec146 ? topDec146.title : @"-",
                         tf146.origin.x, tf146.origin.y, tf146.size.width, tf146.size.height,
                         bl146.origin.x, bl146.origin.y, bl146.size.width, bl146.size.height,
                         br146.origin.x, br146.origin.y, br146.size.width, br146.size.height,
                         self.window.rootViewController.presentedViewController ? 1 : 0,
                         (topIsDec146 && topDec146.isMaximized) ? 1 : 0);
            }
        }
    }
    if (self.window.rootViewController.presentedViewController) return NO;
    if (!candidate146) return NO;
    self.lcHostCorner146.candidate146 = candidate146;
    self.lcHostCorner146.fromRight146 = candRight146;
    self.lcHostCorner146.topPriority146 = candTop146;
    NSUInteger suppressed146 =
        [self lcArmFanSuppression146:candidate146 touch:touch];
    LCPiPLog(@"mac146 probe host-corner candidate top-priority=%d app=%@ fromRight=%d point=%.0f,%.0f suppressGuests=%lu claim=independentWindow146",
             candTop146 ? 1 : 0, candidate146.title,
             candRight146 ? 1 : 0, point.x, point.y,
             (unsigned long)suppressed146);
    return YES;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gr
    shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return gr == self.lcHostCorner146;
}
- (void)lcHostCornerFired146:(LCHostCornerGesture146 *)sender {
    if (sender.state != UIGestureRecognizerStateBegan || !sender.candidate146) return;
    [sender.candidate146 lcSummonFan146FromRight:sender.fromRight146 bottom:YES];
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
    // mac146 模态在场(导入文件管理器/弹窗):宿主层整层让触摸,
    // 客窗在模态底下不许截命中——选择器整页点不动滑不动实锤嫌疑。
    if (self.window.rootViewController.presentedViewController) {
        // mac146 专项探针:导入模态触摸定层。落点分桶记账——有账=触摸
        // 到了宿主层被让行;整页操作无账=触摸根本没到宿主(选择器层)。
        NSString *modalSig92 = [NSString stringWithFormat:@"modal92-%@-%ld-%ld",
            NSStringFromClass(self.window.rootViewController.presentedViewController.class),
            (long)(point.x / 60), (long)(point.y / 60)];
        if (![self.lcLastHitClassName isEqualToString:modalSig92]) {
            self.lcLastHitClassName = modalSig92;
            LCPiPLog(@"mac146 probe import-modal host-hit presented=%@ point=%.0f,%.0f key=%d",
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
        // mac146 三键覆盖预检:已呼出的三键几何上可能落在别的客体
        // 内容里,窗身命中会先被盖住它的客体吃掉。三键在宿主层
        // 先认(只认三键本体外扩命中框),其余照旧两遍判定穿透。
        if (event && event.type == UIEventTypeTouches) {
            for (UIView *sub in self.subviews.reverseObjectEnumerator) {
                if (![self lcIsVisibleWindow:sub]) continue;
                DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
                if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
                UIView *fanHit = [dec lcFanHit146:point];
                if (fanHit) {
                    self.shouldForwardTapAction = YES;
                    NSString *fanSig = [NSString stringWithFormat:@"fan146-%@", dec.dataUUID];
                    if (![self.lcLastHitClassName isEqualToString:fanSig]) {
                        self.lcLastHitClassName = fanSig;
                        LCPiPLog(@"mac146 probe fan-overlay hit app=%@ point=%.0f,%.0f",
                                 dec.title, point.x, point.y);
                    }
                    return fanHit;
                }
            }
        }
        // mac146 角扇区 claim 已搬独立 overlay 层(lcOverlayClaim146AtPoint),
        // 父层 hitTest 对客体窗身内落点根本不被调用(mac143 实锤),
        // 这里不再 claim,免得认领了却没识别器接(识别器在 overlay 上)。
        // mac146 两遍判定:第一遍只认窗身(bounds内)命中,盖住的app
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
        // mac146 点击置顶:真实触摸落窗身即上层。旧门控拿 subviews.lastObject
        // 比,末位是隐藏窗/扇形层时判错且无证据账;改比最上可见窗。
        // 窗身主路在 Decorated 根视图零时长长按旁听(客体远程视图触摸
        // 不走 touchesBegan),这里 hitTest 命中时同步兜底。异步提层
        // 不搅本次 hitTest,客体触摸照常送达不取消。
        // mac146 专项探针:点击置顶窗口内定层。分清落点在窗身内/顶横条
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
                LCPiPLog(@"mac146 probe click-front host zone=%@ app=%@ uuid=%@ point=%.0f,%.0f sub=%.0f,%.0f winFrame=%.0f,%.0f,%.0fx%.0f hit=%@ alreadyTop=%d willRaise=%d",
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
        // mac146 角区起手抑制点击置顶抢层:落点有边角候选、命中
        // 窗却不是候选时,不先把命中客体提层(画面先翻、三键还没
        // 判定)。与 shouldReceiveTouch 共用候选口径,最上优先与
        // 被盖仲裁两条路都压;普通点窗身置顶照常。
        BOOL suppressRaise146 = NO;
        if (hitWindow && event && event.type == UIEventTypeTouches &&
            topVisible83 != hitWindow) {
            DecoratedAppSceneViewController *cand146 =
                [self lcCornerCandidate146AtPoint:point
                                        fromRight:NULL topPriority:NULL];
            DecoratedAppSceneViewController *hitDec146 =
                (id)hitWindow._viewDelegate;
            if (cand146 && hitDec146 != cand146) {
                suppressRaise146 = YES;
                NSString *supSig146 = [NSString stringWithFormat:@"sup146-%ld-%ld",
                    (long)(point.x / 80), (long)(point.y / 80)];
                if (![self.lcLastHitClassName isEqualToString:supSig146]) {
                    LCPiPLog(@"mac146 probe host-corner raise-suppressed candidate=%@ hit=%@ point=%.0f,%.0f",
                             cand146.title,
                             [hitDec146 isKindOfClass:DecoratedAppSceneViewController.class]
                                 ? hitDec146.title : @"-",
                             point.x, point.y);
                }
            }
        }
        if (!suppressRaise146 && hitWindow && event && event.type == UIEventTypeTouches &&
            topVisible83 != hitWindow) {
            UIView *win83 = hitWindow;
            DecoratedAppSceneViewController *dec83 =
                (id)win83._viewDelegate;
            BOOL isDec83 = [dec83 isKindOfClass:DecoratedAppSceneViewController.class];
            dispatch_async(dispatch_get_main_queue(), ^{
                [self bringSubviewToFront:win83];
                LCPiPLog(@"mac146 probe bring-to-front host uuid=%@ title=%@ point=%.0f,%.0f",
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
