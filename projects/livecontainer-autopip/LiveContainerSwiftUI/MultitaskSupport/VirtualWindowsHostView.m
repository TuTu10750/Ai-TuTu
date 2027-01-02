//
//  VirtualWindowsHostView.m
//  LiveContainer
//
//  Created by Duy Tran on 22/2/26.
//
#import "DecoratedAppSceneViewController.h"
#import "VirtualWindowsHostView.h"
#import "PiPManager.h"

// mac147 换形态:叠层边角滑动整套下线。八轮实锤落点进客体窗身
// 宿主拿不到触摸(父层 claim/同 window 兄弟层/独立 UIWindow 全被
// 远程 scene deferring 绕过),隐藏滑出死透。改切层自动出窗控:
// 最上客体独占三键(窗外右上竖排)+缩放角(右下)+把手球(窗底
// 正中),窗控本体在窗外/窗边,点拖都是宿主层的事(mac138 三键
// 覆盖预检已验通)。层序:Dock rail 最高>窗控组>客体窗>桌面,
// rail 复位收口在 Swift assertLayerOrder147;本层只管客体内部
// 窗控主人转移+窗控本体预检+点击置顶。mac146 独立 overlay
// window 整层撤(压 Dock+抢 keyWindow),扇区吃副层竖刷的丑话
// 一并消失。窗控自动收回口径不变(3 秒自收/点别处回收),点
// Dock 已在最上也重新展开(force)。
@interface VirtualWindowsHostView ()
@property(nonatomic, copy) NSString *lcLastHitClassName;
@property(nonatomic) BOOL lcHiddenPanelUnlocked147;
@property(nonatomic, copy) NSString *lcChromeOwnerUUID147;
@property(nonatomic, copy) NSString *lcLayerProbeSig147;
@property(nonatomic) NSUInteger lcChromeDebounceGen147;
@end

@implementation VirtualWindowsHostView
- (instancetype)init {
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

- (void)lcSetHiddenPanelUnlocked147:(BOOL)unlocked {
    self.lcHiddenPanelUnlocked147 = unlocked;
    // 面板开:窗控全收让行;面板关:按当前最上客体恢复展开。
    [self lcSyncChrome147Force:!unlocked
                        reason:unlocked ? @"hidden-panel-open" : @"hidden-panel-close"];
}

// 可见窗口判定:hidden/alpha≈0/关交互/零尺寸不算可见,隐藏窗口
// (最小化、PiP 藏窗)绝不截命中、也不当窗控主人。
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

- (DecoratedAppSceneViewController *)lcTopGuest147 {
    for (UIView *cand in self.subviews.reverseObjectEnumerator) {
        if (![self lcIsVisibleWindow:cand]) continue;
        DecoratedAppSceneViewController *dec = (id)cand._viewDelegate;
        if ([dec isKindOfClass:DecoratedAppSceneViewController.class])
            return dec;
    }
    return nil;
}

// mac147 窗控主人同步:永远只有一套窗控。主人变化自动转移展开,
// 旧主人同时收;force 时主人没变也展开(点 Dock 已在最上/最大化
// 最小化完成/PiP 回来/面板关闭)。模态 presented 或隐藏面板在场
// 全收让行,主人记账保留,结束 force 恢复。探针记 from/to+reason,
// 同签名不重复刷。
- (void)lcSyncChrome147Force:(BOOL)force reason:(NSString *)reason {
    BOOL modal = self.window.rootViewController.presentedViewController != nil;
    DecoratedAppSceneViewController *top = [self lcTopGuest147];
    NSString *topUUID = top ? top.dataUUID : nil;
    BOOL ownerChanged = (topUUID != self.lcChromeOwnerUUID147) &&
        !(topUUID && self.lcChromeOwnerUUID147 &&
          [topUUID isEqualToString:self.lcChromeOwnerUUID147]);
    NSString *fromUUID = self.lcChromeOwnerUUID147;
    if (modal || self.lcHiddenPanelUnlocked147) {
        self.lcChromeDebounceGen147++;
        for (UIView *sub in self.subviews) {
            DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
            if ([dec isKindOfClass:DecoratedAppSceneViewController.class])
                [dec lcCollapseChrome147];
        }
        NSString *sig = [NSString stringWithFormat:@"yield-%@-%d-%@",
            reason, modal ? 1 : 0, topUUID ?: @"-"];
        if (![sig isEqualToString:self.lcLayerProbeSig147]) {
            self.lcLayerProbeSig147 = sig;
            LCPiPLog(@"mac147 probe chrome-sync yield reason=%@ modal=%d hiddenPanel=%d owner=%@",
                     reason, modal ? 1 : 0,
                     self.lcHiddenPanelUnlocked147 ? 1 : 0,
                     top ? top.title : @"-");
        }
        return;
    }
    for (UIView *sub in self.subviews) {
        DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
        if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
        if (dec != top) [dec lcCollapseChrome147];
    }
    if (top && force) {
        self.lcChromeDebounceGen147++;
        [top lcExpandChrome147];
    } else if (top && ownerChanged) {
        // mac147 快切防抖(Arue 定版):短时间内来回切层不出窗控,
        // 停稳在某个客体上才展开。视频里约1.2秒一换,落定延迟取
        // 1.35秒盖过快切间隔;连续切每次重置计时,旧主人窗控已
        // 立刻收掉。点 Dock/新开/最大化/PiP 回来走 force 立刻出,
        // 不受防抖影响。延迟真机嫌慢可调小。
        NSUInteger gen147 = ++self.lcChromeDebounceGen147;
        NSString *wantUUID147 = topUUID;
        LCPiPLog(@"mac147 probe chrome-debounce schedule app=%@ delay=1.35 reason=%@",
                 top.title, reason);
        __weak typeof(self) weakSelf147 = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.35 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            VirtualWindowsHostView *strong147 = weakSelf147;
            if (!strong147 || gen147 != strong147.lcChromeDebounceGen147) return;
            if (strong147.window.rootViewController.presentedViewController ||
                strong147.lcHiddenPanelUnlocked147) return;
            DecoratedAppSceneViewController *nowTop147 = [strong147 lcTopGuest147];
            if (!nowTop147 || ![nowTop147.dataUUID isEqualToString:wantUUID147]) {
                LCPiPLog(@"mac147 probe chrome-debounce cancel want=%@ now=%@",
                         wantUUID147 ?: @"-", nowTop147 ? nowTop147.title : @"-");
                return;
            }
            LCPiPLog(@"mac147 probe chrome-debounce settled expand app=%@",
                     nowTop147.title);
            [nowTop147 lcExpandChrome147];
        });
    } else if (!top) {
        self.lcChromeDebounceGen147++;
    }
    self.lcChromeOwnerUUID147 = topUUID;
    NSString *sig = [NSString stringWithFormat:@"sync-%@-%@-%d-%d",
        reason, topUUID ?: @"-", ownerChanged ? 1 : 0, force ? 1 : 0];
    if (ownerChanged || force ||
        ![sig isEqualToString:self.lcLayerProbeSig147]) {
        self.lcLayerProbeSig147 = sig;
        LCPiPLog(@"mac147 probe chrome-sync reason=%@ from=%@ to=%@ ownerChanged=%d force=%d visible=%lu fanOpen=%d maximized=%d",
                 reason, fromUUID ?: @"-", top ? top.title : @"-",
                 ownerChanged ? 1 : 0, force ? 1 : 0,
                 (unsigned long)[self lcVisibleWindowCount],
                 top && [top lcFanIsOpen147] ? 1 : 0,
                 top && top.isMaximized ? 1 : 0);
    }
}

- (void)lcDidBecomeActive {
    self.shouldForwardTapAction = NO;
    self.lcLastHitClassName = nil;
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

- (BOOL)handleStatusBarTapAction:(UIAction *)action {
    if(!self.shouldForwardTapAction) return NO;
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
    // 模态在场(导入文件管理器/选择器桥):宿主层整层让触摸。
    if (self.window.rootViewController.presentedViewController) {
        NSString *modalSig92 = [NSString stringWithFormat:@"modal92-%@-%ld-%ld",
            NSStringFromClass(self.window.rootViewController.presentedViewController.class),
            (long)(point.x / 60), (long)(point.y / 60)];
        if (![self.lcLastHitClassName isEqualToString:modalSig92]) {
            self.lcLastHitClassName = modalSig92;
            LCPiPLog(@"mac147 probe import-modal host-hit presented=%@ point=%.0f,%.0f key=%d",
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
        // mac147 窗控本体预检:三键/缩放角/把手球几何上可能落在
        // 别的客体内容里,窗身命中会先被盖住它的客体吃掉。窗控
        // 在宿主层先认(只认本体外扩命中框),其余照旧两遍判定。
        // 只有最上客体有窗控,预检天然只命中主人那套。
        if (event && event.type == UIEventTypeTouches &&
            !self.lcHiddenPanelUnlocked147) {
            for (UIView *sub in self.subviews.reverseObjectEnumerator) {
                if (![self lcIsVisibleWindow:sub]) continue;
                DecoratedAppSceneViewController *dec = (id)sub._viewDelegate;
                if (![dec isKindOfClass:DecoratedAppSceneViewController.class]) continue;
                UIView *chromeHit = [dec lcChromeHit147:point];
                if (chromeHit) {
                    self.shouldForwardTapAction = YES;
                    NSString *chromeSig = [NSString stringWithFormat:@"chrome147-%@", dec.dataUUID];
                    if (![self.lcLastHitClassName isEqualToString:chromeSig]) {
                        self.lcLastHitClassName = chromeSig;
                        LCPiPLog(@"mac147 probe chrome-overlay hit app=%@ point=%.0f,%.0f hit=%@",
                                 dec.title, point.x, point.y,
                                 NSStringFromClass(chromeHit.class));
                    }
                    return chromeHit;
                }
            }
        }
        // 两遍判定:第一遍只认窗身(bounds内)命中,溢出区不许抢被
        // 盖app露出部分的点击;第二遍才查溢出子视图。宿主层永不
        // 作命中结果。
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
        if (hitWindow && event && event.type == UIEventTypeTouches) {
            CGPoint subPt92 = [self convertPoint:point toView:hitWindow];
            BOOL inBody92 = CGRectContainsPoint(hitWindow.bounds, subPt92);
            NSString *zone92 = inBody92 ? @"inside"
                : (subPt92.y < 0 ? @"top-overflow" : @"overflow");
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
                LCPiPLog(@"mac147 probe click-front host zone=%@ app=%@ uuid=%@ point=%.0f,%.0f sub=%.0f,%.0f winFrame=%.0f,%.0f,%.0fx%.0f hit=%@ alreadyTop=%d willRaise=%d",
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
        // 点击置顶:命中窗非最上即异步提层,不搅本次 hitTest,客体
        // 触摸照常送达。提层后发层序断言通知:窗控转移到新最上
        // 客体、Dock rail 复位最上(Swift 收口)。
        if (hitWindow && event && event.type == UIEventTypeTouches &&
            topVisible83 != hitWindow) {
            UIView *win83 = hitWindow;
            DecoratedAppSceneViewController *dec83 =
                (id)win83._viewDelegate;
            BOOL isDec83 = [dec83 isKindOfClass:DecoratedAppSceneViewController.class];
            dispatch_async(dispatch_get_main_queue(), ^{
                [self bringSubviewToFront:win83];
                LCPiPLog(@"mac147 probe bring-to-front host uuid=%@ title=%@ point=%.0f,%.0f",
                         isDec83 ? dec83.dataUUID : @"-",
                         isDec83 ? dec83.title : @"-", point.x, point.y);
                LCFerrisEvidence(@"bring-to-front",
                    [NSString stringWithFormat:@"via=host-hitTest app=%@ uuid=%@ point=%.0f,%.0f",
                     isDec83 ? (dec83.title ?: @"-") : @"-",
                     isDec83 ? (dec83.dataUUID ?: @"-") : @"-", point.x, point.y]);
                [[NSNotificationCenter defaultCenter]
                    postNotificationName:@"LCLayerOrderAssert147" object:nil
                    userInfo:@{@"reason": @"host-hitTest-raise",
                               @"force": @NO}];
            });
        }
    }
    self.shouldForwardTapAction = hitView != nil;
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
