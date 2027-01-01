#import "FoundationPrivate.h"
#import "AppSceneViewController.h"

API_AVAILABLE(ios(16.0))
@interface DecoratedAppSceneViewController : UIViewController<AppSceneViewControllerDelegate>
@property(nonatomic) AppSceneViewController* appSceneVC;
@property(nonatomic) UIStackView *view;
@property(nonatomic) UINavigationBar *navigationBar;
@property(nonatomic) UINavigationItem *navigationItem;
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
// REV3: 回前台对账：取消半截动画、按终值复位、回收扇形键/工具栏。
- (void)reconcileAfterBecomeActive;
@property(nonatomic, copy) void (^pidAvailableHandler)(NSNumber *pid, NSError *error);
// mac139 宿主覆盖层三键:宿主 hitTest 预检已呼出三键(被别的客体
// 内容盖住也点得到)+宿主边角仲裁呼出入口。实现见 .m。
- (BOOL)lcFanIsOpen139;
- (UIView *)lcFanHit139:(CGPoint)pointInHost;
- (void)lcSummonFan139FromRight:(BOOL)fromRight bottom:(BOOL)bottom;
@end

