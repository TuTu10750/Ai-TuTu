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
// mac154 切层自动出窗控:层序收口在 Swift MultitaskDockManager
// assertLayerOrder150(Dock rail 最高>窗控组>客体窗>桌面),本方法
// 只管客体层内部:最上可见客体独占窗控(三键+缩放角+把手球),
// 其余客体窗控收掉。force=YES 时最上客体已是主人也重新展开
// (点 Dock 已在最上也出窗控);force=NO 只在主人变化时展开,
// 点窗身/点别处自动收回口径不变。模态/隐藏面板在场全收让行。
- (void)lcSyncChrome150Force:(BOOL)force reason:(NSString *)reason;
- (void)lcSetHiddenPanelUnlocked150:(BOOL)unlocked;
@property(nonatomic, readonly, copy) NSString *lcChromeOwnerUUID150;
// mac154 dock 当前头像锚点(Swift 点头像 force 前写入)。
@property(nonatomic) CGPoint lcChromeAnchor154;
@property(nonatomic) BOOL lcChromeSideRight154;
@property(nonatomic) BOOL lcChromeAnchorValid154;
@end
