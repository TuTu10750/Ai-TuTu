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

// mac145 宿主边角仲裁识别器:挂在独立 overlay 层上(见下方
// LCCornerOverlay145),不再挂客体父视图。mac141-143 三轮实锤:
// 客体是远程 scene,落点进客体窗身时父视图 hitTest/识别器
// shouldReceiveTouch 根本不被调用(candidate/hitTest-claim 全哑),
// 扩区/delays/父层 claim 全救不了;只有溢出到窗身外的落点宿主
// 才看得见(副体一滑就出、主体滑不出就是这么来的)。mac145 改
// 真·路 A:透明 overlay 作宿主层兄弟视图压在客体之上,系统命中
// 先问它,hitTest 只认最上客体下两角扇区 claim、其余穿透。
// 扇区窗内 24+窗外/向下 84(108x108)不变。代价明说:扇区内
// 起手的副层竖刷/点按/长按被 overlay 吃掉,reject 不能补送远程
// 客体;扇区外不受影响。最上客体优先(Arue 口径:Dokkan 叠抖音
// 滑 Dokkan 三键;想滑下面客体先点它提层再滑)。
@interface LCHostCornerGesture145 : UIGestureRecognizer
@property(nonatomic, weak) DecoratedAppSceneViewController *candidate145;
@property(nonatomic) BOOL fromRight145;
@property(nonatomic) CGPoint start145;
@property(nonatomic) BOOL topPriority145;
@property(nonatomic) CGPoint last145;
@property(nonatomic) BOOL terminalLogged145;
@property(nonatomic) BOOL fired145;
@property(nonatomic) NSUInteger generation145;
@end
@implementation LCHostCornerGesture145
// mac145 reject 探针补全:旧版只在观察窗满/外滑记 reject,短滑
// 结束/触摸被取消/多指全是哑巴死,真机账上 reject 0 行无从对账
// (且旧行不含关键事件子串,走普通行限速/合并可能被吞;本轮
// PiPManager 已给 host-corner 开 noisy 豁免+关键通道)。现每条
// 终局死路都记一行:落点/双分量/比值/距离/死因。一次触摸至多
// 一行,天然节流不刷屏。
- (void)lcLogReject145:(NSString *)reason loc:(CGPoint)loc {
    if (self.terminalLogged145) return;
    self.terminalLogged145 = YES;
    CGFloat dx = loc.x - self.start145.x, dy = loc.y - self.start145.y;
    CGFloat ix = self.fromRight145 ? -dx : dx;
    CGFloat iy = -dy;
    CGFloat ratio = (iy > 0) ? ix / iy : 0;
    LCPiPLog(@"mac145 probe host-corner reject reason=%@ top-priority=%d app=%@ fromRight=%d inward=%.0f,%.0f ratio=%.2f dist=%.0f start=%.0f,%.0f",
             reason, self.topPriority145 ? 1 : 0,
             self.candidate145.title ?: @"-", self.fromRight145 ? 1 : 0,
             ix, iy, ratio, hypot(dx, dy),
             self.start145.x, self.start145.y);
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.start145 = [touches.anyObject locationInView:self.view];
    self.last145 = self.start145;
    self.terminalLogged145 = NO;
    self.fired145 = NO;
    NSUInteger gen145 = ++self.generation145;
    if (event.allTouches.count > 1 || !self.candidate145) {
        [self lcLogReject145:event.allTouches.count > 1 ? @"multi" : @"no-candidate"
                         loc:self.start145];
        self.state = UIGestureRecognizerStateFailed; return;
    }
    // mac145 claim 静止超时:角区长按/按住不动时判定窗不许无限
    // 扣住触摸,0.35s 内位移<6pt 判 hold-timeout 放行,客体长按
    // 迟到但能触发;已明显移动的拖动不超时,继续等方向判定。
    __weak typeof(self) weak145 = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        LCHostCornerGesture145 *strong145 = weak145;
        if (!strong145 || strong145.generation145 != gen145) return;
        if (strong145.state != UIGestureRecognizerStatePossible) return;
        CGFloat moved145 = hypot(strong145.last145.x - strong145.start145.x,
                                 strong145.last145.y - strong145.start145.y);
        if (moved145 >= 6) return;
        [strong145 lcLogReject145:@"hold-timeout" loc:strong145.last145];
        strong145.state = UIGestureRecognizerStateFailed;
    });
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state != UIGestureRecognizerStatePossible) return;
    if (event.allTouches.count > 1) {
        [self lcLogReject145:@"multi"
                         loc:[touches.anyObject locationInView:self.view]];
        self.state = UIGestureRecognizerStateFailed; return;
    }
    CGPoint loc = [touches.anyObject locationInView:self.view];
    self.last145 = loc;
    CGFloat dx = loc.x - self.start145.x, dy = loc.y - self.start145.y;
    CGFloat dist145 = hypot(dx, dy);
    CGFloat ix = self.fromRight145 ? -dx : dx;
    CGFloat iy = -dy; // 只认下两角,向内=向上
    CGFloat ratio = (iy > 0) ? ix / iy : 0;
    // mac145 claim 后判定提前:斜滑双分量>=6、位移>=12 即 fire,
    // 不再等 16pt;竖/横刷单分量到 20 而另一分量<6 提前判死
    // 放行滚动,不扣到 48pt 观察窗满。
    if (dist145 >= 12 && ix >= 6 && iy >= 6 && ratio >= 0.3 && ratio <= 3.5) {
        LCPiPLog(@"mac145 probe host-corner fire top-priority=%d app=%@ fromRight=%d inward=%.0f,%.0f ratio=%.2f start=%.0f,%.0f",
                 self.topPriority145 ? 1 : 0,
                 self.candidate145.title, self.fromRight145 ? 1 : 0, ix, iy, ratio,
                 self.start145.x, self.start145.y);
        self.terminalLogged145 = YES;
        self.fired145 = YES;
        self.state = UIGestureRecognizerStateBegan;
    } else if (ix < -8 || iy < -8 ||
               (iy >= 20 && ix < 6) || (ix >= 20 && iy < 6) ||
               dist145 >= 48) {
        // mac145 外滑/纯竖/纯横提前判死放行;斜度不够但双分量都
        // 在涨的慢斜滑留到 48pt 观察窗,不冤杀(02:10 轨迹总比
        // 值 0.39 被门槛卡死实锤)。Failed 后本次触摸结束,扇区内不补送客体。
        NSString *reason145 = (ix < -8 || iy < -8) ? @"outward"
            : (iy >= 20 && ix < 6) ? @"vertical"
            : (ix >= 20 && iy < 6) ? @"horizontal" : @"window";
        [self lcLogReject145:reason145 loc:loc];
        self.state = UIGestureRecognizerStateFailed;
    }
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state == UIGestureRecognizerStatePossible) {
        // mac145 短滑/点按未凑够判定就结束:旧版哑巴死,现记账。
        [self lcLogReject145:@"ended"
                         loc:[touches.anyObject locationInView:self.view]];
        self.state = UIGestureRecognizerStateFailed;
    }
    else if (self.state == UIGestureRecognizerStateBegan) self.state = UIGestureRecognizerStateEnded;
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state == UIGestureRecognizerStatePossible) {
        // mac145 触摸被取消(客体 pan cancelsTouches/系统回收):
        // 旧版哑巴死,宿主判定死因无账的嫌疑路,现记账。
        [self lcLogReject145:@"cancelled"
                         loc:[touches.anyObject locationInView:self.view]];
    }
    self.state = (self.state == UIGestureRecognizerStateBegan)
        ? UIGestureRecognizerStateCancelled : UIGestureRecognizerStateFailed;
}
- (void)reset {
    // mac145 reject 兜底记账:mac140 账上 reject 0 行,识别器被
    // 系统静默 reset(无 ended/cancelled 回调)是嫌疑路。候选在、
    // 没 fire、没记过终局就补一行 reason=reset,死因不再无账。
    if (self.candidate145 && !self.fired145 && !self.terminalLogged145) {
        [self lcLogReject145:@"reset" loc:self.last145];
    }
    [super reset];
    self.candidate145 = nil;
    self.topPriority145 = NO;
    self.terminalLogged145 = NO;
    self.fired145 = NO;
    self.generation145++;
}
@end

@class LCCornerOverlay145;
@interface VirtualWindowsHostView () <UIGestureRecognizerDelegate>
@property(nonatomic, copy) NSString *lcLastHitClassName;
@property(nonatomic, strong) LCHostCornerGesture145 *lcHostCorner145;
@property(nonatomic, copy) NSString *lcTouchProbeSig145;
@property(nonatomic) NSTimeInterval lcTouchProbeTime145;
@property(nonatomic, strong) LCCornerOverlay145 *lcCornerOverlay145;
@property(nonatomic) BOOL lcHiddenPanelUnlocked145;
@property(nonatomic, copy) NSString *lcOverlayProbeSig145;
@property(nonatomic) NSTimeInterval lcOverlayProbeTime145;
- (BOOL)lcOverlayClaim145AtPoint:(CGPoint)point;
@end

// mac145 独立 overlay 层:宿主层兄弟视图、z 序压在客体窗之上
// (Dock 轮盘再压它之上),透明全屏。hitTest 只在宿主判定扇区
// claim 时返回自身,其余一律 nil 穿透给客体/宿主层;模态在场
// 整层让行。它不是客体的父视图,系统命中先问它——这是与
// mac143 父层 claim 的关键区别,一轮定生死:hitTest-claim 有账
// =新层被问到;仍 0 行=远程 scene 连上层兄弟视图也绕过,转
// 客体侧 TweakLoader 仲裁(路 B)。
@interface LCCornerOverlay145 : UIView
@property(nonatomic, weak) VirtualWindowsHostView *host145;
@end
@implementation LCCornerOverlay145
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.hidden || self.alpha <= 0.01 || !self.userInteractionEnabled)
        return nil;
    if (!event || event.type != UIEventTypeTouches) return nil;
    if (!CGRectContainsPoint(self.bounds, point)) return nil;
    // overlay 与宿主层同 frame(全屏原点对齐),坐标同口径。
    return [self.host145 lcOverlayClaim145AtPoint:point] ? self : nil;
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
        // mac145 宿主边角仲裁:识别器挂独立 overlay 层;扇区由
        // overlay hitTest claim,触摸不进被盖住它的远程客体。
        LCCornerOverlay145 *overlay145 = [[LCCornerOverlay145 alloc]
            initWithFrame:frame];
        overlay145.backgroundColor = UIColor.clearColor;
        overlay145.opaque = NO;
        overlay145.autoresizingMask =
            UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        overlay145.host145 = self;
        self.lcCornerOverlay145 = overlay145;
        LCHostCornerGesture145 *corner145 = [[LCHostCornerGesture145 alloc]
            initWithTarget:self action:@selector(lcHostCornerFired145:)];
        corner145.cancelsTouchesInView = YES;
        corner145.delaysTouchesBegan = NO; // mac145 overlay 已 claim,无需 delay
        corner145.delaysTouchesEnded = NO;
        corner145.delegate = self;
        corner145.name = @"LCHostCorner145";
        [overlay145 addGestureRecognizer:corner145];
        self.lcHostCorner145 = corner145;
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

// mac145 overlay 安装:宿主层进 keyWindow 时把 overlay 提到宿主
// 层与 root 之上(兄弟视图);宿主层离窗 overlay 同步撤下,不留孤层
// 盖桌面。144 只插宿主层正上方,root 被提层后 overlay 被压到 root
// 之下、hitTest 根本轮不到,且 root z 序守卫把 claim 关死,两死法
// 账面全 0 分不清。145 层级做实:overlay 恒在 host/root 之上,
// Swift 侧提层后调 lcBringCornerOverlay145 复位,Dock 轮盘再提其上;
// hitTest 入口另做廉价自愈兜底。
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.window) {
        [self lcBringCornerOverlay145];
    } else {
        [self.lcCornerOverlay145 removeFromSuperview];
    }
}
- (void)lcSetHiddenPanelUnlocked145:(BOOL)unlocked {
    self.lcHiddenPanelUnlocked145 = unlocked;
}
- (void)lcBringCornerOverlay145 {
    UIWindow *win145 = self.window;
    if (!win145 || !self.lcCornerOverlay145) return;
    self.lcCornerOverlay145.frame = self.frame;
    BOOL wasInstalled145 = self.lcCornerOverlay145.superview == win145;
    if (!wasInstalled145) {
        [win145 insertSubview:self.lcCornerOverlay145 aboveSubview:self];
    }
    // 恒压 host 与 root 之上;Dock rail 由调用方随后提至 overlay 之上。
    [win145 bringSubviewToFront:self.lcCornerOverlay145];
    if (!wasInstalled145) {
        UIView *root145 = win145.rootViewController.view;
        LCPiPLog(@"mac145 probe host-corner overlay-installed frame=%.0f,%.0f,%.0fx%.0f zOverlay=%ld zHost=%ld zRoot=%ld subviews=%lu",
                 self.frame.origin.x, self.frame.origin.y,
                 self.frame.size.width, self.frame.size.height,
                 (long)[win145.subviews indexOfObject:self.lcCornerOverlay145],
                 (long)[win145.subviews indexOfObject:self],
                 root145 ? (long)[win145.subviews indexOfObject:root145] : -1L,
                 (unsigned long)win145.subviews.count);
    }
}
- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.lcCornerOverlay145.superview == self.window &&
        !CGRectEqualToRect(self.lcCornerOverlay145.frame, self.frame)) {
        self.lcCornerOverlay145.frame = self.frame;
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

// mac145 最上客体下两角 claim 扇区:窗内 24 + 窗外/向下 84
// (108x108)。mac142 扩到 184 仍全哑,证明问题不在区大小而在
// 触摸路由;本轮收窄扇区减小吃掉副层操作的代价,起手分布
// (mac139 失败组偏外 +31..+67、偏下 +45..+54)仍在扇区内。
- (DecoratedAppSceneViewController *)lcTopCorner145AtPoint:(CGPoint)point
                                                 fromRight:(BOOL *)fromRight
                                                   topView:(UIView **)topView {
    UIView *topVisible = nil;
    NSUInteger visible145 = 0;
    for (UIView *cand in self.subviews) {
        if (![self lcIsVisibleWindow:cand]) continue;
        visible145++;
        topVisible = cand;
    }
    if (topView) *topView = topVisible;
    if (!topVisible || visible145 < 2) return nil;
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

// mac145 候选选定:最上客体下两角优先——起手落最上客体角区扩
// 展接受面,候选就是最上客体,不选被盖客体(治 Dokkan 叠抖音
// 滑 Dokkan 三键老滑到抖音)。起手不在最上客体角区,才走被盖
// 客体原仲裁(扇区窗内28+窗外36,多候选重叠取面积小者);想滑
// 下面客体先点它提层再滑。
// mac145 候选成立即武装副层开扇抑制:所有非候选可见客体本次
// 触摸不自家开扇(与提层抑制同口径再加一层),宿主 fire 后
// summon 候选;reject/放行后令牌靠触摸时间戳自然失效,副层后
// 续触摸照常。开扇抑制与 claim 并行:claim 扣触摸压滚动,令
// 牌压副层自家 corner-pan 抢开错扇。返回被压
// 客体数记进 candidate 账,三层以上叠窗压没压全一眼可查。
- (NSUInteger)lcArmFanSuppression145:(DecoratedAppSceneViewController *)candidate
                               touch:(UITouch *)touch {
    NSUInteger suppressed = 0;
    for (UIView *sub in self.subviews) {
        if (![self lcIsVisibleWindow:sub]) continue;
        DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
        if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
        if (dec != candidate) suppressed++;
    }
    [DecoratedAppSceneViewController
        lcArmFanSuppression145Candidate:candidate
                       touchTimestamp:touch.timestamp];
    return suppressed;
}
// mac145 候选选定抽成共用口径:shouldReceiveTouch(claim 武装)
// 与 hitTest(提层抑制)必须认同一个候选,否则 hitTest 先把非
// 候选提层、claim 判定还没开始画面先翻。最上客体下两角优先,
// 不在最上客体角区才走被盖客体原仲裁。
- (DecoratedAppSceneViewController *)lcCornerCandidate145AtPoint:(CGPoint)point
                                                       fromRight:(BOOL *)fromRight
                                                     topPriority:(BOOL *)topPriority {
    BOOL topRight145 = NO;
    UIView *topVisible = nil;
    DecoratedAppSceneViewController *topDec145 =
        [self lcTopCorner145AtPoint:point fromRight:&topRight145 topView:&topVisible];
    if (topDec145) {
        if (fromRight) *fromRight = topRight145;
        if (topPriority) *topPriority = YES;
        return topDec145;
    }
    DecoratedAppSceneViewController *best = nil;
    BOOL bestRight = NO;
    CGFloat bestArea = CGFLOAT_MAX;
    for (UIView *sub in self.subviews) {
        if (sub == topVisible || ![self lcIsVisibleWindow:sub]) continue;
        DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
        if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
        if (dec.isMaximized || [dec lcFanIsOpen145]) continue;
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
// mac145 overlay claim 判定:模态在场整层让行;隐藏面板让行认
// 本体状态 lcHiddenPanelUnlocked145(Swift 发布),不再拿 root z 序
// 当代理——144 那道守卫疑似把 claim 永久关死且 NO 路径不记账,
// 与 overlay 被压 root 之下账面一模一样。145 每次 hitTest 节流记
// result/reason+z 快照,一轮分清守卫/层级/远程 scene 绕过。最上
// 客体下两角扇区无条件 claim(窗身内落点也认);被盖客体候选只在
// 落点溢出到所有客体窗身外时 claim,保住副体溢出滑出通路。
- (BOOL)lcOverlayClaim145AtPoint:(CGPoint)point {
    UIWindow *win145 = self.window;
    UIView *root145 = win145.rootViewController.view;
    // 层级自愈:overlay 被异步提层压到 host/root 之下时先复位再判定。
    BOOL healed145 = NO;
    if (win145 && self.lcCornerOverlay145.superview == win145) {
        NSInteger zOverlay145 =
            (NSInteger)[win145.subviews indexOfObject:self.lcCornerOverlay145];
        NSInteger zHost145 = (NSInteger)[win145.subviews indexOfObject:self];
        NSInteger zRoot145 = root145 && root145.superview == win145
            ? (NSInteger)[win145.subviews indexOfObject:root145] : -1;
        if (zOverlay145 < zHost145 || zOverlay145 < zRoot145) {
            [win145 bringSubviewToFront:self.lcCornerOverlay145];
            healed145 = YES;
        }
    }
    NSString *reason145 = nil;
    BOOL claimRight145 = NO;
    BOOL claimTop145 = NO;
    DecoratedAppSceneViewController *claimDec145 = nil;
    if (self.hidden || self.alpha <= 0.01 || !self.userInteractionEnabled) {
        reason145 = @"host-hidden";
    } else if (!win145) {
        reason145 = @"no-window";
    } else if (win145.rootViewController.presentedViewController) {
        reason145 = @"modal";
    } else if (self.lcHiddenPanelUnlocked145) {
        reason145 = @"hidden-panel";
    } else {
        claimDec145 = [self lcCornerCandidate145AtPoint:point
                                               fromRight:&claimRight145
                                             topPriority:&claimTop145];
        if (!claimDec145) {
            reason145 = @"no-candidate";
        } else if ([claimDec145 lcFanIsOpen145]) {
            reason145 = @"fan-open";
        } else if (!claimTop145) {
            reason145 = @"claim";
            for (UIView *sub145 in self.subviews) {
                if (![self lcIsVisibleWindow:sub145]) continue;
                if (CGRectContainsPoint(sub145.frame, point)) {
                    reason145 = @"covered";
                    break;
                }
            }
        } else {
            reason145 = @"claim";
        }
    }
    BOOL claim145 = [reason145 isEqualToString:@"claim"];
    if (claim145) self.shouldForwardTapAction = YES;
    // 全终局探针:同 reason+落点桶 0.3s 节流,防 hitTest 高频刷屏。
    NSString *sig145 = [NSString stringWithFormat:@"ov145-%@-%ld-%ld-%@",
        reason145, (long)(point.x / 40), (long)(point.y / 40),
        claimDec145 ? claimDec145.dataUUID : @"-"];
    NSTimeInterval now145 = CACurrentMediaTime();
    if (![sig145 isEqualToString:self.lcOverlayProbeSig145] ||
        now145 - self.lcOverlayProbeTime145 >= 0.3) {
        self.lcOverlayProbeSig145 = sig145;
        self.lcOverlayProbeTime145 = now145;
        NSUInteger visible145 = 0;
        for (UIView *sub145 in self.subviews)
            if ([self lcIsVisibleWindow:sub145]) visible145++;
        LCPiPLog(@"mac145 probe host-corner overlay-hitTest result=%d reason=%@ point=%.0f,%.0f candidate=%@ top-priority=%d fromRight=%d visible=%lu presented=%d hiddenPanel=%d fanOpen=%d healed=%d zOverlay=%ld zHost=%ld zRoot=%ld subviews=%lu topClass=%@",
                 claim145 ? 1 : 0, reason145, point.x, point.y,
                 claimDec145 ? claimDec145.title : @"-",
                 claimTop145 ? 1 : 0, claimRight145 ? 1 : 0,
                 (unsigned long)visible145,
                 win145.rootViewController.presentedViewController ? 1 : 0,
                 self.lcHiddenPanelUnlocked145 ? 1 : 0,
                 claimDec145 && [claimDec145 lcFanIsOpen145] ? 1 : 0,
                 healed145 ? 1 : 0,
                 win145 ? (long)[win145.subviews indexOfObject:self.lcCornerOverlay145] : -1L,
                 win145 ? (long)[win145.subviews indexOfObject:self] : -1L,
                 root145 && root145.superview == win145
                     ? (long)[win145.subviews indexOfObject:root145] : -1L,
                 (unsigned long)win145.subviews.count,
                 win145.subviews.lastObject
                     ? NSStringFromClass([win145.subviews.lastObject class]) : @"-");
        if (claim145) {
            LCPiPLog(@"mac145 probe host-corner hitTest-claim app=%@ fromRight=%d top-priority=%d point=%.0f,%.0f overlay=1",
                     claimDec145.title, claimRight145 ? 1 : 0,
                     claimTop145 ? 1 : 0, point.x, point.y);
        }
    }
    return claim145;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gr shouldReceiveTouch:(UITouch *)touch {
    if (gr != self.lcHostCorner145) return YES;
    CGPoint point = [touch locationInView:self];
    BOOL candRight145 = NO;
    BOOL candTop145 = NO;
    DecoratedAppSceneViewController *candidate145 =
        [self lcCornerCandidate145AtPoint:point
                                fromRight:&candRight145
                              topPriority:&candTop145];
    // mac145 定层探针:mac141 candidate 全程 0 行,死在区外起手/
    // 没被调用/日志掉段分不清。现多窗时每次触摸记落点+候选结果+
    // 最上客体与两角区框+模态在场,同桶 0.3s 节流。有 touch-seen
    // 无 candidate=区外起手;连 touch-seen 都没有=识别器没被调用
    // 或整段掉账(与 click-front 行对照)。
    {
        UIView *top145 = nil; NSUInteger visible145 = 0;
        for (UIView *cand145 in self.subviews) {
            if (![self lcIsVisibleWindow:cand145]) continue;
            visible145++; top145 = cand145;
        }
        if (visible145 >= 2) {
            DecoratedAppSceneViewController *topDec145 = (id)top145._viewDelegate;
            BOOL topIsDec145 = [topDec145 isKindOfClass:DecoratedAppSceneViewController.class];
            CGRect tf145 = top145.frame;
            CGRect bl145 = CGRectMake(tf145.origin.x - 84, tf145.origin.y + tf145.size.height - 24, 108, 108);
            CGRect br145 = CGRectMake(tf145.origin.x + tf145.size.width - 24, tf145.origin.y + tf145.size.height - 24, 108, 108);
            NSString *sig145 = [NSString stringWithFormat:@"tp145-%ld-%ld-%@-%d",
                (long)(point.x / 40), (long)(point.y / 40),
                candidate145 ? candidate145.dataUUID : @"-", candTop145 ? 1 : 0];
            NSTimeInterval now145 = touch.timestamp;
            if (![sig145 isEqualToString:self.lcTouchProbeSig145] ||
                now145 - self.lcTouchProbeTime145 >= 0.3) {
                self.lcTouchProbeSig145 = sig145;
                self.lcTouchProbeTime145 = now145;
                LCPiPLog(@"mac145 probe host-corner touch-seen point=%.0f,%.0f candidate=%@ top-priority=%d visible=%lu top=%@ topFrame=%.0f,%.0f,%.0fx%.0f bl=%.0f,%.0f,%.0fx%.0f br=%.0f,%.0f,%.0fx%.0f presented=%d maximized=%d",
                         point.x, point.y,
                         candidate145 ? candidate145.title : @"-",
                         candTop145 ? 1 : 0, (unsigned long)visible145,
                         topIsDec145 ? topDec145.title : @"-",
                         tf145.origin.x, tf145.origin.y, tf145.size.width, tf145.size.height,
                         bl145.origin.x, bl145.origin.y, bl145.size.width, bl145.size.height,
                         br145.origin.x, br145.origin.y, br145.size.width, br145.size.height,
                         self.window.rootViewController.presentedViewController ? 1 : 0,
                         (topIsDec145 && topDec145.isMaximized) ? 1 : 0);
            }
        }
    }
    if (self.window.rootViewController.presentedViewController) return NO;
    if (!candidate145) return NO;
    self.lcHostCorner145.candidate145 = candidate145;
    self.lcHostCorner145.fromRight145 = candRight145;
    self.lcHostCorner145.topPriority145 = candTop145;
    NSUInteger suppressed145 =
        [self lcArmFanSuppression145:candidate145 touch:touch];
    LCPiPLog(@"mac145 probe host-corner candidate top-priority=%d app=%@ fromRight=%d point=%.0f,%.0f suppressGuests=%lu claim=independentOverlay145",
             candTop145 ? 1 : 0, candidate145.title,
             candRight145 ? 1 : 0, point.x, point.y,
             (unsigned long)suppressed145);
    return YES;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gr
    shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return gr == self.lcHostCorner145;
}
- (void)lcHostCornerFired145:(LCHostCornerGesture145 *)sender {
    if (sender.state != UIGestureRecognizerStateBegan || !sender.candidate145) return;
    [sender.candidate145 lcSummonFan145FromRight:sender.fromRight145 bottom:YES];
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
    // mac145 模态在场(导入文件管理器/弹窗):宿主层整层让触摸,
    // 客窗在模态底下不许截命中——选择器整页点不动滑不动实锤嫌疑。
    if (self.window.rootViewController.presentedViewController) {
        // mac145 专项探针:导入模态触摸定层。落点分桶记账——有账=触摸
        // 到了宿主层被让行;整页操作无账=触摸根本没到宿主(选择器层)。
        NSString *modalSig92 = [NSString stringWithFormat:@"modal92-%@-%ld-%ld",
            NSStringFromClass(self.window.rootViewController.presentedViewController.class),
            (long)(point.x / 60), (long)(point.y / 60)];
        if (![self.lcLastHitClassName isEqualToString:modalSig92]) {
            self.lcLastHitClassName = modalSig92;
            LCPiPLog(@"mac145 probe import-modal host-hit presented=%@ point=%.0f,%.0f key=%d",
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
        // mac145 三键覆盖预检:已呼出的三键几何上可能落在别的客体
        // 内容里,窗身命中会先被盖住它的客体吃掉。三键在宿主层
        // 先认(只认三键本体外扩命中框),其余照旧两遍判定穿透。
        if (event && event.type == UIEventTypeTouches) {
            for (UIView *sub in self.subviews.reverseObjectEnumerator) {
                if (![self lcIsVisibleWindow:sub]) continue;
                DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
                if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
                UIView *fanHit = [dec lcFanHit145:point];
                if (fanHit) {
                    self.shouldForwardTapAction = YES;
                    NSString *fanSig = [NSString stringWithFormat:@"fan145-%@", dec.dataUUID];
                    if (![self.lcLastHitClassName isEqualToString:fanSig]) {
                        self.lcLastHitClassName = fanSig;
                        LCPiPLog(@"mac145 probe fan-overlay hit app=%@ point=%.0f,%.0f",
                                 dec.title, point.x, point.y);
                    }
                    return fanHit;
                }
            }
        }
        // mac145 角扇区 claim 已搬独立 overlay 层(lcOverlayClaim145AtPoint),
        // 父层 hitTest 对客体窗身内落点根本不被调用(mac143 实锤),
        // 这里不再 claim,免得认领了却没识别器接(识别器在 overlay 上)。
        // mac145 两遍判定:第一遍只认窗身(bounds内)命中,盖住的app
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
        // mac145 点击置顶:真实触摸落窗身即上层。旧门控拿 subviews.lastObject
        // 比,末位是隐藏窗/扇形层时判错且无证据账;改比最上可见窗。
        // 窗身主路在 Decorated 根视图零时长长按旁听(客体远程视图触摸
        // 不走 touchesBegan),这里 hitTest 命中时同步兜底。异步提层
        // 不搅本次 hitTest,客体触摸照常送达不取消。
        // mac145 专项探针:点击置顶窗口内定层。分清落点在窗身内/顶横条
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
                LCPiPLog(@"mac145 probe click-front host zone=%@ app=%@ uuid=%@ point=%.0f,%.0f sub=%.0f,%.0f winFrame=%.0f,%.0f,%.0fx%.0f hit=%@ alreadyTop=%d willRaise=%d",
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
        // mac145 角区起手抑制点击置顶抢层:落点有边角候选、命中
        // 窗却不是候选时,不先把命中客体提层(画面先翻、三键还没
        // 判定)。与 shouldReceiveTouch 共用候选口径,最上优先与
        // 被盖仲裁两条路都压;普通点窗身置顶照常。
        BOOL suppressRaise145 = NO;
        if (hitWindow && event && event.type == UIEventTypeTouches &&
            topVisible83 != hitWindow) {
            DecoratedAppSceneViewController *cand145 =
                [self lcCornerCandidate145AtPoint:point
                                        fromRight:NULL topPriority:NULL];
            DecoratedAppSceneViewController *hitDec145 =
                (id)hitWindow._viewDelegate;
            if (cand145 && hitDec145 != cand145) {
                suppressRaise145 = YES;
                NSString *supSig145 = [NSString stringWithFormat:@"sup145-%ld-%ld",
                    (long)(point.x / 80), (long)(point.y / 80)];
                if (![self.lcLastHitClassName isEqualToString:supSig145]) {
                    LCPiPLog(@"mac145 probe host-corner raise-suppressed candidate=%@ hit=%@ point=%.0f,%.0f",
                             cand145.title,
                             [hitDec145 isKindOfClass:DecoratedAppSceneViewController.class]
                                 ? hitDec145.title : @"-",
                             point.x, point.y);
                }
            }
        }
        if (!suppressRaise145 && hitWindow && event && event.type == UIEventTypeTouches &&
            topVisible83 != hitWindow) {
            UIView *win83 = hitWindow;
            DecoratedAppSceneViewController *dec83 =
                (id)win83._viewDelegate;
            BOOL isDec83 = [dec83 isKindOfClass:DecoratedAppSceneViewController.class];
            dispatch_async(dispatch_get_main_queue(), ^{
                [self bringSubviewToFront:win83];
                LCPiPLog(@"mac145 probe bring-to-front host uuid=%@ title=%@ point=%.0f,%.0f",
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
