//
//  AppSceneView.h
//  LiveContainer
//
//  Created by s s on 2025/5/17.
//
#import "UIKitPrivate+MultitaskSupport.h"
#import "FoundationPrivate.h"
@import UIKit;
@import Foundation;


@class AppSceneViewController;

API_AVAILABLE(ios(16.0))
@protocol AppSceneViewControllerDelegate <NSObject>
- (void)appSceneVCAppDidExit:(AppSceneViewController*)vc;
- (void)appSceneVC:(AppSceneViewController*)vc didInitializeWithError:(NSError*)error;
@optional
- (void)appSceneVC:(AppSceneViewController*)vc didUpdateFromSettings:(UIMutableApplicationSceneSettings *)settings transitionContext:(id)context lifecycleActionType:(uint32_t)actionType;
- (void)appSceneVCWillActivateScene:(AppSceneViewController *)vc;
@end

API_AVAILABLE(ios(16.0))
@interface AppSceneViewController : UIViewController<_UISceneSettingsDiffAction>
@property(nonatomic) NSString* bundleId;
@property(nonatomic) NSString* dataUUID;
@property(nonatomic) int pid;
@property(nonatomic) id<AppSceneViewControllerDelegate> delegate;
@property(nonatomic) BOOL isAppRunning;
@property(nonatomic) BOOL shouldIgnoreSceneUpdates, shouldSkipDebounceOnce;
// mac12 客体真运行：pin=YES 时宿主持续把 guest scene 钉在
// foreground=YES/deactivationReasons=0，PiP/切后台不让客体 scene 冻结。
// 默认跟 LCKeepAlive（默认开）；关保活才恢复原版后台通知行为。
@property(nonatomic) BOOL lcPinForeground;
- (void)lcAssertForegroundPinned:(NSString *)reason;
- (void)lcApplyDefocusBackground136; // mac153 失焦推真后台
// mac72:直推scene帧给客体(hosting路径updateSettings只落contentView.bounds,
// 帧没真到客体scene,分页页宽停原生)。同代尺寸,前台钉不变。
- (void)lcPushSceneFrameSize:(CGSize)size;
- (NSString *)lcSceneDiag;
@property(nonatomic) CGFloat scaleRatio;
// mac61 同口径:客体逻辑尺寸(=虚拟屏尺寸)。非零时 scene frame 恒为
// 此尺寸,所有调用方写的窗口尺寸在 updateSettings 中央被覆盖,
// scene/vs/tap 同一口径;零=旧行为(scene=窗口)。PiP 冻结期不推。
@property(nonatomic) CGSize lcGuestLogicalSize;
@property(nonatomic) UIView* contentView;
@property(nonatomic) _UIScenePresenter *presenter;
@property(nonatomic) _UISceneHostingController *hostingController API_AVAILABLE(ios(17.0));
- (instancetype)initWithBundleId:(NSString*)bundleId dataUUID:(NSString*)dataUUID delegate:(id<AppSceneViewControllerDelegate>)delegate;
- (void)setBackgroundNotificationEnabled:(bool)enabled;
- (void)updateFrameWithSettingsBlock:(void (^)(UIMutableApplicationSceneSettings *settings))block;
- (void)updateSettingsWithBlock:(void(^)(UIMutableApplicationSceneSettings *settings))block;
- (void)appTerminationCleanUp;
- (void)terminate;
- (void)openURLScheme:(NSString *)urlString;
- (void)handleStatusBarTapAction:(UIAction *)action;
- (BOOL)usesHostingControllerAPI;
@end

