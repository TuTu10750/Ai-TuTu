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
// mac145:宿主层被提至 keyWindow 前排后,把角扇区 overlay 复位到
// 宿主层与 root 之上(Dock 轮盘由调用方再提其上)。
- (void)lcBringCornerOverlay145;
// mac145:隐藏面板让行认本体状态(isHiddenAppUnlocked),Swift 侧
// 状态变化即时发布,不再拿 root z 序当代理(144 守卫疑似永久关死 claim)。
- (void)lcSetHiddenPanelUnlocked145:(BOOL)unlocked;
@end
