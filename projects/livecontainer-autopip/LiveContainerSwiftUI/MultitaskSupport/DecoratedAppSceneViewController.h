#import "FoundationPrivate.h"
#import "AppSceneViewController.h"

API_AVAILABLE(ios(16.0))
@interface DecoratedAppSceneViewController : UIViewController<AppSceneViewControllerDelegate>
@property(nonatomic) AppSceneViewController* appSceneVC;
@property(nonatomic) UIStackView *view;
@property(nonatomic) UIView *resizeHandle;
@property(nonatomic) UIView* contentView;

@property(nonatomic) BOOL isMaximized;
@property(nonatomic) CGFloat scaleRatio;
// mac71 PiP三app大窗:开窗前给客体新viewport比例重排填满,退出清零还原原生。
@property(nonatomic) CGSize lcPiPViewportSize;
- (void)lcApplyPiPViewportWithRatio:(CGFloat)ratio;
- (void)lcClearPiPViewport;
// REV3: 远程 /window 端点与诊断只读暴露（实现仍在 .m 私有接口）。
@property(nonatomic, readonly) NSString *dataUUID;
@property(nonatomic, readonly) int pid;
- (instancetype)initWindowName:(NSString*)windowName bundleId:(NSString*)bundleId dataUUID:(NSString*)dataUUID rootVC:(UIViewController*)rootVC;
- (void)minimizeWindow;
- (void)minimizeWindowPiP;
- (void)unminimizeWindowPiP;
- (void)updateVerticalConstraints;
- (void)restoreAfterPiP;
// REV3: toggle 最大化/还原（/window 先读 isMaximized 再决定调不调）。
- (void)maximizeWindow;
// REV3: 回前台对账：取消半截动画、按终值复位、回收扇形键。
- (void)reconcileAfterBecomeActive;
@property(nonatomic, copy) void (^pidAvailableHandler)(NSNumber *pid, NSError *error);
// mac155 切层自动出窗控:最上客体独占三键+缩放角+把手球,宿主
// hitTest 预检窗控本体(被别的客体内容盖住也点得到)。展开/收起
// 由宿主层 lcSyncChrome150Force 按最上客体转移,自动收回口径
// 不变(3 秒自收/点别处回收)。边角滑动/副层抑制整套下线。
- (BOOL)lcFanIsOpen150;
- (UIView *)lcChromeHit150:(CGPoint)pointInHost;
- (void)lcExpandChrome150;
// mac155 扇形三键锚 dock 当前客体头像(宿主坐标),左右镜像。
- (void)lcExpandChrome155Anchor:(CGPoint)anchor sideRight:(BOOL)sideRight valid:(BOOL)valid;
- (void)lcCollapseChrome150;
@end
