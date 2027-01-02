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
// mac145 宿主覆盖层三键:宿主 hitTest 预检已呼出三键(被别的客体
// 内容盖住也点得到)+宿主边角仲裁呼出入口。实现见 .m。
- (BOOL)lcFanIsOpen145;
- (UIView *)lcFanHit145:(CGPoint)pointInHost;
- (void)lcSummonFan145FromRight:(BOOL)fromRight bottom:(BOOL)bottom;
// mac145 副层抑制:宿主边角仲裁候选成立的触摸,武装抑制令牌
// (候选客体+触摸时间戳)。宿主 claim 扣触摸压副层滚动,令牌压
// 非候选客体本次触摸开扇+提层(hitTest/bodyFront/touchesBegan
// 三路);候选客体不受抑制。令牌靠触摸时间戳对账+4秒过期,下
// 一次触摸自动失效,不靠宿主 reject 时机清。
+ (void)lcArmFanSuppression145Candidate:(DecoratedAppSceneViewController *)candidate
                       touchTimestamp:(NSTimeInterval)touchTimestamp;
@end

