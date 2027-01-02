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
// mac144:宿主层被提至 keyWindow 前排后,把角扇区 overlay 复位到
// 宿主层正上方(Dock 轮盘由调用方再提其上)。
- (void)lcBringCornerOverlay144;
@end
