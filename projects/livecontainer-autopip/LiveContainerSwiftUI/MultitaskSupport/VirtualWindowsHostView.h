//
//  VirtualWindowsHostView.h
//  LiveContainer
//
//  Created by Duy Tran on 22/2/26.
//
@import UIKit;

API_AVAILABLE(ios(16.0))
@interface VirtualWindowsHostView: UIView
@property(nonatomic) BOOL shouldForwardTapAction;
- (BOOL)handleStatusBarTapAction:(UIAction *)action;
// mac146:角扇区 overlay 装独立 UIWindow(windowLevel 高于主 window),
// Swift 提层路径后调用本方法确保 overlay window 场景/尺寸/可见状态
// 就位;层级不靠同 window 内抢 z 序(145 实锤 hosting view 提层压死)。
- (void)lcEnsureCornerOverlayWindow146;
// mac146:隐藏面板让行认本体状态(isHiddenAppUnlocked),Swift 侧
// 状态变化即时发布,不再拿 root z 序当代理(144 守卫疑似永久关死 claim)。
- (void)lcSetHiddenPanelUnlocked146:(BOOL)unlocked;
@end
