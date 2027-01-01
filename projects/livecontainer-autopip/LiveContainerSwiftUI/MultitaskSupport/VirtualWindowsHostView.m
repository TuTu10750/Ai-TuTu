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

// mac139 宿主边角仲裁识别器:观察起手落在客体下两角扇区的单指
// 触摸。最上客体下两角优先(Arue 口径:Dokkan 叠抖音上要滑
// Dokkan 三键,老滑到抖音;想滑下面客体先点它提层再滑)。
// 位移>=16pt 起累计判定到 48pt 观察窗(向内斜滑双分量>=7、
// 比值0.3-3.5),成立才 Began 并取消客体本次触摸;竖滑刷视频
// 比值不够观察窗满 Failed 放行,不取消滚动。候选由宿主选定。
@interface LCHostCornerGesture139 : UIGestureRecognizer
@property(nonatomic, weak) DecoratedAppSceneViewController *candidate139;
@property(nonatomic) BOOL fromRight139;
@property(nonatomic) CGPoint start139;
@property(nonatomic) BOOL topPriority139;
@end
@implementation LCHostCornerGesture139
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (event.allTouches.count > 1 || !self.candidate139) { self.state = UIGestureRecognizerStateFailed; return; }
    self.start139 = [touches.anyObject locationInView:self.view];
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state != UIGestureRecognizerStatePossible) return;
    if (event.allTouches.count > 1) { self.state = UIGestureRecognizerStateFailed; return; }
    CGPoint loc = [touches.anyObject locationInView:self.view];
    CGFloat dx = loc.x - self.start139.x, dy = loc.y - self.start139.y;
    CGFloat dist139 = hypot(dx, dy);
    if (dist139 < 16) return;
    CGFloat ix = self.fromRight139 ? -dx : dx;
    CGFloat iy = -dy; // 只认下两角,向内=向上
    CGFloat ratio = (iy > 0) ? ix / iy : 0;
    if (ix >= 7 && iy >= 7 && ratio >= 0.3 && ratio <= 3.5) {
        LCPiPLog(@"mac139 probe host-corner fire top-priority=%d app=%@ fromRight=%d inward=%.0f,%.0f ratio=%.2f start=%.0f,%.0f",
                 self.topPriority139 ? 1 : 0,
                 self.candidate139.title, self.fromRight139 ? 1 : 0, ix, iy, ratio,
                 self.start139.x, self.start139.y);
        self.state = UIGestureRecognizerStateBegan;
    } else if (dist139 >= 48 || ix < -12 || iy < -12) {
        // mac139 观察窗满/明显外滑才判死:首个16pt采样偏竖不冤杀
        // 斜滑(02:10轨迹总比值0.39被0.4门槛卡死实锤),竖滑刷
        // 视频到48pt比值仍不够照样放行,不取消客体滚动。
        LCPiPLog(@"mac139 probe host-corner reject top-priority=%d app=%@ fromRight=%d inward=%.0f,%.0f ratio=%.2f dist=%.0f start=%.0f,%.0f",
                 self.topPriority139 ? 1 : 0,
                 self.candidate139.title, self.fromRight139 ? 1 : 0, ix, iy, ratio,
                 dist139, self.start139.x, self.start139.y);
        self.state = UIGestureRecognizerStateFailed;
    }
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.state == UIGestureRecognizerStatePossible) self.state = UIGestureRecognizerStateFailed;
    else if (self.state == UIGestureRecognizerStateBegan) self.state = UIGestureRecognizerStateEnded;
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    self.state = (self.state == UIGestureRecognizerStateBegan)
        ? UIGestureRecognizerStateCancelled : UIGestureRecognizerStateFailed;
}
- (void)reset { [super reset]; self.candidate139 = nil; self.topPriority139 = NO; }
@end

@interface VirtualWindowsHostView () <UIGestureRecognizerDelegate>
@property(nonatomic, copy) NSString *lcLastHitClassName;
@property(nonatomic, strong) LCHostCornerGesture139 *lcHostCorner139;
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
        // mac139 宿主边角仲裁:挂宿主层旁听全部客体触摸,候选过滤
        // 在 shouldReceiveTouch;观察式同轨,成立才取消客体触摸。
        LCHostCornerGesture139 *corner139 = [[LCHostCornerGesture139 alloc]
            initWithTarget:self action:@selector(lcHostCornerFired139:)];
        corner139.cancelsTouchesInView = YES;
        corner139.delaysTouchesBegan = NO;
        corner139.delaysTouchesEnded = NO;
        corner139.delegate = self;
        corner139.name = @"LCHostCorner139";
        [self addGestureRecognizer:corner139];
        self.lcHostCorner139 = corner139;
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

// mac139 最上客体下两角扩展接受区:与自家 corner pan 同口径
// (zone 64x64 再 inset -36 扩到 136x136)。起手落这里=想滑最上
// 客体三键,哪怕落点几何上在被盖客体内容里/窗外溢出条。
- (DecoratedAppSceneViewController *)lcTopCorner139AtPoint:(CGPoint)point
                                                 fromRight:(BOOL *)fromRight
                                                   topView:(UIView **)topView {
    UIView *topVisible = nil;
    NSUInteger visible139 = 0;
    for (UIView *cand in self.subviews) {
        if (![self lcIsVisibleWindow:cand]) continue;
        visible139++;
        topVisible = cand;
    }
    if (topView) *topView = topVisible;
    if (!topVisible || visible139 < 2) return nil;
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

// mac139 候选选定:最上客体下两角优先——起手落最上客体角区扩
// 展接受面,候选就是最上客体,不选被盖客体(治 Dokkan 叠抖音
// 滑 Dokkan 三键老滑到抖音)。起手不在最上客体角区,才走被盖
// 客体原仲裁(扇区窗内28+窗外36,多候选重叠取面积小者);想滑
// 下面客体先点它提层再滑。
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gr shouldReceiveTouch:(UITouch *)touch {
    if (gr != self.lcHostCorner139) return YES;
    if (self.window.rootViewController.presentedViewController) return NO;
    CGPoint point = [touch locationInView:self];
    BOOL topRight139 = NO;
    UIView *topVisible = nil;
    DecoratedAppSceneViewController *topDec139 =
        [self lcTopCorner139AtPoint:point fromRight:&topRight139 topView:&topVisible];
    if (topDec139) {
        self.lcHostCorner139.candidate139 = topDec139;
        self.lcHostCorner139.fromRight139 = topRight139;
        self.lcHostCorner139.topPriority139 = YES;
        LCPiPLog(@"mac139 probe host-corner candidate top-priority=1 app=%@ fromRight=%d point=%.0f,%.0f",
                 topDec139.title, topRight139 ? 1 : 0, point.x, point.y);
        return YES;
    }
    DecoratedAppSceneViewController *best = nil;
    BOOL bestRight = NO;
    CGFloat bestArea = CGFLOAT_MAX;
    for (UIView *sub in self.subviews) {
        if (sub == topVisible || ![self lcIsVisibleWindow:sub]) continue;
        DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
        if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
        if (dec.isMaximized || [dec lcFanIsOpen139]) continue;
        CGRect f = sub.frame;
        CGRect bl = CGRectMake(f.origin.x - 36, f.origin.y + f.size.height - 28, 64, 64);
        CGRect br = CGRectMake(f.origin.x + f.size.width - 28, f.origin.y + f.size.height - 28, 64, 64);
        BOOL inBL = CGRectContainsPoint(bl, point);
        BOOL inBR = CGRectContainsPoint(br, point);
        if (!inBL && !inBR) continue;
        CGFloat area = f.size.width * f.size.height;
        if (area < bestArea) { bestArea = area; best = dec; bestRight = inBR && !inBL; }
    }
    if (!best) return NO;
    self.lcHostCorner139.candidate139 = best;
    self.lcHostCorner139.fromRight139 = bestRight;
    self.lcHostCorner139.topPriority139 = NO;
    LCPiPLog(@"mac139 probe host-corner candidate top-priority=0 app=%@ fromRight=%d point=%.0f,%.0f",
             best.title, bestRight ? 1 : 0, point.x, point.y);
    return YES;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gr
    shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return gr == self.lcHostCorner139;
}
- (void)lcHostCornerFired139:(LCHostCornerGesture139 *)sender {
    if (sender.state != UIGestureRecognizerStateBegan || !sender.candidate139) return;
    [sender.candidate139 lcSummonFan139FromRight:sender.fromRight139 bottom:YES];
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
    // mac139 模态在场(导入文件管理器/弹窗):宿主层整层让触摸,
    // 客窗在模态底下不许截命中——选择器整页点不动滑不动实锤嫌疑。
    if (self.window.rootViewController.presentedViewController) {
        // mac139 专项探针:导入模态触摸定层。落点分桶记账——有账=触摸
        // 到了宿主层被让行;整页操作无账=触摸根本没到宿主(选择器层)。
        NSString *modalSig92 = [NSString stringWithFormat:@"modal92-%@-%ld-%ld",
            NSStringFromClass(self.window.rootViewController.presentedViewController.class),
            (long)(point.x / 60), (long)(point.y / 60)];
        if (![self.lcLastHitClassName isEqualToString:modalSig92]) {
            self.lcLastHitClassName = modalSig92;
            LCPiPLog(@"mac139 probe import-modal host-hit presented=%@ point=%.0f,%.0f key=%d",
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
        // mac139 三键覆盖预检:已呼出的三键几何上可能落在别的客体
        // 内容里,窗身命中会先被盖住它的客体吃掉。三键在宿主层
        // 先认(只认三键本体外扩命中框),其余照旧两遍判定穿透。
        if (event && event.type == UIEventTypeTouches) {
            for (UIView *sub in self.subviews.reverseObjectEnumerator) {
                if (![self lcIsVisibleWindow:sub]) continue;
                DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
                if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
                UIView *fanHit = [dec lcFanHit139:point];
                if (fanHit) {
                    self.shouldForwardTapAction = YES;
                    NSString *fanSig = [NSString stringWithFormat:@"fan139-%@", dec.dataUUID];
                    if (![self.lcLastHitClassName isEqualToString:fanSig]) {
                        self.lcLastHitClassName = fanSig;
                        LCPiPLog(@"mac139 probe fan-overlay hit app=%@ point=%.0f,%.0f",
                                 dec.title, point.x, point.y);
                    }
                    return fanHit;
                }
            }
        }
        // mac139 两遍判定:第一遍只认窗身(bounds内)命中,盖住的app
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
        // mac139 点击置顶:真实触摸落窗身即上层。旧门控拿 subviews.lastObject
        // 比,末位是隐藏窗/扇形层时判错且无证据账;改比最上可见窗。
        // 窗身主路在 Decorated 根视图零时长长按旁听(客体远程视图触摸
        // 不走 touchesBegan),这里 hitTest 命中时同步兜底。异步提层
        // 不搅本次 hitTest,客体触摸照常送达不取消。
        // mac139 专项探针:点击置顶窗口内定层。分清落点在窗身内/顶横条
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
                LCPiPLog(@"mac139 probe click-front host zone=%@ app=%@ uuid=%@ point=%.0f,%.0f sub=%.0f,%.0f winFrame=%.0f,%.0f,%.0fx%.0f hit=%@ alreadyTop=%d willRaise=%d",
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
        // mac139 角区起手抑制点击置顶抢层:落点在最上客体下两角
        // 扩展区却命中被盖客体时,不先把被盖客体提层(画面先翻到
        // 抖音、三键还没判定),触摸照常送达命中客体不取消;普通
        // 点窗身置顶照常。探针记 top-priority raise-suppressed。
        BOOL suppressRaise139 = NO;
        if (hitWindow && event && event.type == UIEventTypeTouches &&
            topVisible83 != hitWindow &&
            [self lcTopCorner139AtPoint:point fromRight:NULL topView:NULL]) {
            suppressRaise139 = YES;
            NSString *supSig139 = [NSString stringWithFormat:@"sup139-%ld-%ld",
                (long)(point.x / 80), (long)(point.y / 80)];
            if (![self.lcLastHitClassName isEqualToString:supSig139]) {
                LCPiPLog(@"mac139 probe host-corner top-priority raise-suppressed point=%.0f,%.0f",
                         point.x, point.y);
            }
        }
        if (!suppressRaise139 && hitWindow && event && event.type == UIEventTypeTouches &&
            topVisible83 != hitWindow) {
            UIView *win83 = hitWindow;
            DecoratedAppSceneViewController *dec83 =
                (id)win83._viewDelegate;
            BOOL isDec83 = [dec83 isKindOfClass:DecoratedAppSceneViewController.class];
            dispatch_async(dispatch_get_main_queue(), ^{
                [self bringSubviewToFront:win83];
                LCPiPLog(@"mac139 probe bring-to-front host uuid=%@ title=%@ point=%.0f,%.0f",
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
