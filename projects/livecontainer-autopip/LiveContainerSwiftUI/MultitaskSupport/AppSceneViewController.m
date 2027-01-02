//
//  AppSceneView.m
//  LiveContainer
//
//  Created by s s on 2025/5/17.
//
#import "AppSceneViewController.h"
#import "DecoratedAppSceneViewController.h"
#import "LiveContainerSwiftUI-Swift.h"
#import "../../LiveContainerSwiftUI/Utilities/LCUtils.h"
#import "PiPManager.h"
#import "Localization.h"
#import "LCSharedUtils.h"
#import "utils.h"
#import "UIKitPrivate+MultitaskSupport.h"

@interface AppSceneViewController()
@property int resizeDebounceToken;
@property CFTimeInterval lastResizeRequestTime;
@property CGPoint normalizedOrigin;
@property bool isNativeWindow;
@property NSUUID* identifier;
@end

@interface AppSceneViewController()
@property(nonatomic) UIWindowScene *hostScene;
@property(nonatomic) NSString *sceneID;
@property(nonatomic) NSExtension* extension;
@property(nonatomic) bool isAppTerminationCleanUpCalled;
@property(nonatomic) NSUInteger lcPinAssertCount;
@property(nonatomic) CFTimeInterval lcPinLastLogAt;
@end

// mac12 客体真运行（2026-12-26 爸爸：Andarium 里 Google 登录挂 PiP 去邮件
// 回来要重输，客体没死是 scene 被冻结/后台化）：
// 原版链路三处漏气——①PiP 时 shouldIgnoreSceneUpdates=YES 只冻 LC 自己的
// frame 更新，挡不住系统 _UISceneHostingActivationStateExtension 把宿主
// resign/background 传播给客体；②hosting 路径 setBackgroundNotificationEnabled
// 忽略 enabled、只写一次 foreground=YES，系统随后照样覆写成后台；
// ③Decorated didUpdate 里写的 settings.foreground=YES 在 hosting 路径的
// updateSettingsWithBlock 里被丢弃（只落 contentView.frame）。
// 修法：pin 开时在 scene diff 到达、宿主生命周期、PiP tick 三个时机把
// presenter.scene 直接重钉 foreground=YES/deactivationReasons=0（绕开
// updateSettingsWithBlock 的 frame-only 路径）；客体侧 LivePlugIn 再改写
// FBSSceneParameters 让客体 UIKit 根本看不到后台转换。双保险，日志定层。
static BOOL LCKeepAliveEnabledScene(void) {
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    if ([defaults objectForKey:@"LCKeepAlive"]) return [defaults boolForKey:@"LCKeepAlive"];
    return YES;
}

// mac155 真绑定:宿主失焦(进后台无PiP)时宿主侧也停前台钉,
// 与客体侧 LivePlugIn 停改写配套,让真后台 scene 状态进客体。
// demand 客体由 PiPManager 广播时逐个豁免(不推后台),但 scene-diff
// 直达 assert 这条路读不到 demand pid,靠客体侧 demand 豁免照钉兜底。
static BOOL LCAudioDefocusedScene136(void) {
    return [NSUserDefaults.lcSharedDefaults boolForKey:@"LCAudioDefocus133"];
}

@implementation AppSceneViewController


- (instancetype)initWithBundleId:(NSString*)bundleId dataUUID:(NSString*)dataUUID delegate:(id<AppSceneViewControllerDelegate>)delegate {
    self = [super initWithNibName:nil bundle:nil];
    self.delegate = delegate;
    self.dataUUID = dataUUID;
    self.bundleId = bundleId;
    self.scaleRatio = 1.0;
    // mac65 客体逻辑启动即真机原生尺寸,scene首帧不按小窗排版。
    {
        CGSize dev = UIScreen.mainScreen.bounds.size;
        CGFloat devW = MIN(dev.width, dev.height), devH = MAX(dev.width, dev.height);
        if (devW < 50) { devW = 440; devH = 956; }
        self.lcGuestLogicalSize = CGSizeMake(devW, devH);
    }
    self.lcPinForeground = LCKeepAliveEnabledScene();
    self.isAppTerminationCleanUpCalled = false;
    self.isNativeWindow = [NSUserDefaults.lcSharedDefaults integerForKey:@"LCMultitaskMode" ] == 1;
    
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        UIKitFixesInit();
    });
    
    // init extension
    NSError* error = nil;
    _extension = [NSExtension extensionWithIdentifier:LCUtils.liveProcessBundleIdentifier error:&error];
    if(error) {
        [delegate appSceneVC:self didInitializeWithError:error];
        return nil;
    }
    _extension.preferredLanguages = @[];
    
    NSExtensionItem *item = [NSExtensionItem new];
    NSMutableArray* bookmarks = [NSMutableArray array];
    NSMutableDictionary *userInfo = @{
        @"hostUrlScheme": NSUserDefaults.lcAppUrlScheme,
        @"selected": _bundleId,
        @"selectedContainer": _dataUUID,
        @"bookmarks": bookmarks,
        @"lcHomePath": NSHomeDirectory(),
    }.mutableCopy;
    
    NSString* launchAppUrlScheme = [NSUserDefaults.standardUserDefaults stringForKey:@"launchAppUrlScheme"];
    [NSUserDefaults.lcUserDefaults removeObjectForKey:@"launchAppUrlScheme"];
    if(launchAppUrlScheme) {
        [userInfo setValue:launchAppUrlScheme forKey:@"launchAppUrlScheme"];
    }
    
    NSURL *docURL = [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].lastObject;
    if ([NSUserDefaults.standardUserDefaults boolForKey:@"LCSharePrivateDataWithLiveProcess"]) {
        NSData* bookmarkData = [docURL bookmarkDataWithOptions:(1<<11) includingResourceValuesForKeys:0 relativeToURL:0 error:0];
        [bookmarks addObject:bookmarkData];
    } else {
        bool isSharedApp = false;
        NSBundle* bundle = [LCSharedUtils findBundleWithBundleId:bundleId isSharedAppOut:&isSharedApp];
        // when mutlitask with private app, we can restrict its sandbox to only its own container
        if (!isSharedApp) {
            NSURL *dataURL = [docURL URLByAppendingPathComponent:[NSString stringWithFormat:@"Data/Application/%@", dataUUID]];
            NSURL *tweaksURL = [docURL URLByAppendingPathComponent:@"Tweaks"];
            [bookmarks addObject:[bundle.bundleURL bookmarkDataWithOptions:(1<<11) includingResourceValuesForKeys:0 relativeToURL:0 error:0]];
            NSData* containerBookmark = [dataURL bookmarkDataWithOptions:(1<<11) includingResourceValuesForKeys:0 relativeToURL:0 error:0];
            if(containerBookmark) {
                [bookmarks addObject:containerBookmark];
            }
            [bookmarks addObject:[tweaksURL bookmarkDataWithOptions:(1<<11) includingResourceValuesForKeys:0 relativeToURL:0 error:0]];
        }
    }
    item.userInfo = userInfo;
    
    __weak typeof(self) weakSelf = self;
    [_extension setRequestCancellationBlock:^(NSUUID *uuid, NSError *error) {
        [weakSelf appTerminationCleanUp];
        [weakSelf.delegate appSceneVC:weakSelf didInitializeWithError:error];
    }];
    [_extension setRequestInterruptionBlock:^(NSUUID *uuid) {
        [weakSelf appTerminationCleanUp];
    }];
    [_extension beginExtensionRequestWithInputItems:@[item] completion:^(NSUUID *identifier) {
        if(identifier) {
            [MultitaskManager registerMultitaskContainerWithContainer:self.dataUUID];
            self.identifier = identifier;
            self.pid = [self.extension pidForRequestIdentifier:self.identifier];
            [delegate appSceneVC:self didInitializeWithError:nil];
            dispatch_async(dispatch_get_main_queue(), ^{
                [self setUpAppPresenter];
            });
        } else {
            NSError* error = [NSError errorWithDomain:@"LiveProcess" code:2 userInfo:@{NSLocalizedDescriptionKey: @"Failed to start app. Child process has unexpectedly crashed"}];
            [delegate appSceneVC:self didInitializeWithError:error];
        }
    }];
    
    return self;
}

- (void)setUpAppPresenter {
    RBSProcessPredicate* predicate = [PrivClass(RBSProcessPredicate) predicateMatchingIdentifier:@(self.pid)];
    FBProcessManager *manager = [PrivClass(FBProcessManager) sharedInstance];
    // At this point, the process is spawned and we're ready to create a scene to render in our app
    RBSProcessHandle* processHandle = [PrivClass(RBSProcessHandle) handleForPredicate:predicate error:nil];
    [manager registerProcessForAuditToken:processHandle.auditToken];
    UIApplicationSceneSpecification *specification = [UIApplicationSceneSpecification specification];
    
    void (^updateSceneSettings)(id) = ^void(UIMutableApplicationSceneSettings *settings) {
        settings.canShowAlerts = YES;
        settings.cornerRadiusConfiguration = [[PrivClass(BSCornerRadiusConfiguration) alloc] initWithTopLeft:self.view.layer.cornerRadius bottomLeft:self.view.layer.cornerRadius bottomRight:self.view.layer.cornerRadius topRight:self.view.layer.cornerRadius];
        settings.displayConfiguration = UIScreen.mainScreen.displayConfiguration;
        settings.foreground = YES;
        // mac65 初始帧=真机原生逻辑尺寸,客体按原生整页排版,
        // 宿主 fit transform 缩进小窗;不按小窗尺寸逼客体重排。
        if (self.lcGuestLogicalSize.width > 50)
            settings.frame = CGRectMake(0, 0, self.lcGuestLogicalSize.width,
                                        self.lcGuestLogicalSize.height);
        //settings.interruptionPolicy = 2; // reconnect
        settings.level = 1;
        settings.persistenceIdentifier = self.dataUUID;
        settings.statusBarDisabled = !self.isNativeWindow;
        //settings.previewMaximumSize =
        //settings.deviceOrientationEventsEnabled = YES;
        if(!self.usesHostingControllerAPI) {
            settings.safeAreaInsetsPortrait = self.view.safeAreaInsets;
        }
    };
    void (^updateSceneClientSettings)(id) = ^void(UIMutableApplicationSceneClientSettings *clientSettings) {
        clientSettings.interfaceOrientation = UIInterfaceOrientationPortrait;
        clientSettings.statusBarStyle = 0;
    };

    if (@available(iOS 18.0, *)) {
        // Use new API for iOS 18+. While some of these APIs are available since 17.0, we're only interested in fixing event deferring issue
        _UISceneHostingControllerAdvancedConfiguration *config = [[_UISceneHostingControllerAdvancedConfiguration alloc] initWithProcessIdentity:processHandle.identity];
        config.sceneSpecification = specification;
        if (@available(iOS 27.0, *)) {} else {
            // on 27 manually adding this is not need, also setAdditionalExtensions: doesn't exist for some reason
            config.additionalExtensions = [NSOrderedSet orderedSetWithArray:@[
                PrivClass(_UISceneHostingEventDeferringExtension),
            ]];
        }
        self.hostingController = [[_UISceneHostingController alloc] initWithAdvancedConfiguration:config];
        /// !! do NOT use self.hostingController.sceneView here as it breaks keyboard focus on iOS 26 below. I have no idea why this happens even though both return the same object. Maybe sceneView didn't initialize its ViewController properly?
        self.contentView = self.hostingController.sceneViewController.view;
        self.contentView.clipsToBounds = NO;
        // _scenePresenter was a property in 26, but made only ivar in 27
        self.presenter = [self.contentView valueForKey:@"_scenePresenter"];
        self.sceneID = self.presenter.identifier;
        FBScene *scene = self.presenter.scene;
        [scene configureParameters:^(FBSMutableSceneParameters *parameters) {
            [parameters updateSettingsWithBlock:updateSceneSettings];
            [parameters updateClientSettingsWithBlock:updateSceneClientSettings];
        }];
        
        /// Fix keyboard focus by setting up event deferring extension. Previously we worked around it by changing identifier, but that broke other things
        _UISceneEventDeferringHostComponent *deferringComponent = self.hostingController._eventDeferringComponent;
        NSAssert(deferringComponent, @"Unexpectedly nil _UISceneEventDeferringHostComponent");
        if (@available(iOS 27.0, *)) { // _UIKeyboardArbiterUsesDeferringGraph()
            /// UIKitCore`__85-[_UIRemoteViewControllerSceneHostingImpl _viewServiceHostSessionDidConnectToClient:]_block_invoke
            /// iOS 27 requires setting up _UISceneEventDeferringHostComponent for keyboard focus to work
            
            /// Replicate these methods since they are made private
            /// -[_UISceneEventDeferringHostComponent setFirstResponderTrackingSelectionPath:]:
            [deferringComponent setValue:self forKey:@"_firstResponderTrackingSelectionPath"];
            // if (!deferringComponent->_flags.clientIsInChain) return;
            /// -[_UISceneEventDeferringHostComponent becomeFirstResponderIfNecessary]:
            // if (deferringComponent->_flags.maintainHostFirstResponderWhenClientWantsKeyboard)
            
            deferringComponent.grantBehavior = 2;
            deferringComponent.selectionRequestBehavior = 2;
        }
        /// UIKitCore`-[_UISceneHostingController createSceneWithConfiguration:]
        /// Lower iOS uses _UISceneHostingEventDeferringExtension, no further setup needed
        
        // Now it's time to get the initial settings from decorated VC
        [self.delegate appSceneVCWillActivateScene:self];
        [self addChildViewController:self.hostingController.sceneViewController];
        // mac34 VC/view层级断裂appearance传不到hosted scene,手工转发激活客体
        // (Flutter lifecycle停inactive=骨架不动点不了有声音);已appear时系统会忽略重复begin?用isBeingPresented守卫避免异常
        if (!self.hostingController.sceneViewController.isBeingPresented) {
            [self.hostingController.sceneViewController beginAppearanceTransition:YES animated:NO];
            [self.hostingController.sceneViewController endAppearanceTransition];
        }
        
        // For new API, let FBSSceneObserver send host scene events instead of NSExtensionContext
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        [center removeObserver:self.extension name:UIApplicationDidBecomeActiveNotification object:UIApp];
        [center removeObserver:self.extension name:UIApplicationWillResignActiveNotification object:UIApp];
        [center removeObserver:self.extension name:UIApplicationDidEnterBackgroundNotification object:UIApp];
        [center removeObserver:self.extension name:UIApplicationWillEnterForegroundNotification object:UIApp];
    } else {
        self.sceneID = [NSString stringWithFormat:@"sceneID:%@-%@", @"LiveProcess", self.dataUUID];
        FBSMutableSceneDefinition *definition = [PrivClass(FBSMutableSceneDefinition) definition];
        definition.identity = [PrivClass(FBSSceneIdentity) identityForIdentifier:self.sceneID];
        definition.clientIdentity = [PrivClass(FBSSceneClientIdentity) identityForProcessIdentity:processHandle.identity];
        definition.specification = specification;
        
        FBSMutableSceneParameters *parameters = [PrivClass(FBSMutableSceneParameters) parametersForSpecification:specification];
        [parameters updateSettingsWithBlock:updateSceneSettings];
        [parameters updateClientSettingsWithBlock:updateSceneClientSettings];
        FBScene *scene = [[PrivClass(FBSceneManager) sharedInstance] createSceneWithDefinition:definition initialParameters:parameters];
        self.presenter = [scene.uiPresentationManager createPresenterWithIdentifier:self.sceneID];
        [self.presenter modifyPresentationContext:^(UIMutableScenePresentationContext *context) {
            context.appearanceStyle = 2;
        }];
        [self.presenter activate];
        
        self.contentView = [[UIView alloc] init];
        [self.contentView addSubview:self.presenter.presentationView];
    }
    [self.view addSubview:_contentView];
    
    // If we have a staging URL scheme, pass it now
    NSString *launchUrl = [NSUserDefaults.standardUserDefaults stringForKey:@"launchAppUrlScheme"];
    if(launchUrl) {
        [NSUserDefaults.standardUserDefaults removeObjectForKey:@"launchAppUrlScheme"];
        [self openURLScheme:launchUrl];
    }
    
    __weak typeof(self) weakSelf = self;
    [self.extension setRequestInterruptionBlock:^(NSUUID *uuid) {
        [weakSelf appTerminationCleanUp];
    }];
    self.contentView.layer.anchorPoint = CGPointMake(0, 0);
    self.contentView.layer.position = CGPointMake(0, 0);
    
    [self.view.window.windowScene _registerSettingsDiffActionArray:@[self] forKey:self.sceneID];
    [self lcAssertForegroundPinned:@"scene-setup"];
    // mac34 一行定层诊断:窗/content bounds/transform/scene fg/deact/frame
    __weak typeof(self) weakDiag = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        AppSceneViewController *d = weakDiag; if (!d) return;
        LCPiPLog(@"guest diag %@ view=%@ contentBounds=%@ transform=%.2f scale=%.2f %@",
                 d.bundleId, NSStringFromCGRect(d.view.bounds),
                 NSStringFromCGRect(d.contentView.bounds),
                 d.contentView.transform.a, d.scaleRatio, [d lcSceneDiag]);
    });
}

- (NSString *)lcSceneDiag {
    id settings = self.presenter.scene.settings;
    if (!settings) return [NSString stringWithFormat:@"pid=%d pin=%d ignore=%d scene=nil", self.pid, self.lcPinForeground, self.shouldIgnoreSceneUpdates];
    BOOL fg = [settings respondsToSelector:@selector(isForeground)] ? [settings isForeground] : NO;
    NSUInteger deact = [[settings valueForKey:@"deactivationReasons"] unsignedIntegerValue];
    CGRect frame = [settings respondsToSelector:@selector(frame)] ? [settings frame] : CGRectZero;
    return [NSString stringWithFormat:@"pid=%d pin=%d ignore=%d fg=%d deact=%lu frame=%.0fx%.0f running=%d",
            self.pid, self.lcPinForeground, self.shouldIgnoreSceneUpdates, fg,
            (unsigned long)deact, frame.size.width, frame.size.height, self.isAppRunning];
}

- (void)lcAssertForegroundPinned:(NSString *)reason {
    if (!self.lcPinForeground) return;
    // mac155 失焦期停钉:不再把客体 scene 改回 foreground,
    // 真后台状态留给客体走原生暂停。回前台标志清后 host-foreground
    // assert 自动续钉。PiP 开不广播失焦,不受影响。
    if (LCAudioDefocusedScene136()) {
        CFTimeInterval now136 = CACurrentMediaTime();
        if (now136 - self.lcPinLastLogAt > 10.0) {
            self.lcPinLastLogAt = now136;
            LCPiPLog(@"mac155 audio fg-pin suspended defocus pid=%d reason=%@ %@",
                     self.pid, reason ?: @"-", [self lcSceneDiag]);
        }
        return;
    }
    // mac33 前台钉只钉可见/PiP 客体: 窗口隐藏(最小化)且 content 还在
    // 本窗内 = 不在 PiP 里, 放它后台自释放; content 被搬去 PiP 容器
    // (superview 不是本 view)时照钉。pin 标志保留, 恢复可见后
    // foreground/tick 断言自动续钉。
    // mac45 宿主后台/PiP时hidden客体照钉(启动加载不掐断);仅宿主前台
    // 最小化才放后台自释放。旧门控把PiP槽客体全挡在钉外。
    if ((self.view.hidden || self.view.alpha < 0.05) &&
        self.contentView.superview == self.view &&
        [UIApplication sharedApplication].applicationState == UIApplicationStateActive) return;
    FBScene *scene = self.presenter.scene;
    if (!scene) return;
    id settings = scene.settings;
    BOOL fg = settings && [settings respondsToSelector:@selector(isForeground)] ? [settings isForeground] : NO;
    NSUInteger deact = settings ? [[settings valueForKey:@"deactivationReasons"] unsignedIntegerValue] : 0;
    if (fg && deact == 0) return;
    // mac155 fg-pin别反复失活钉回搅客体(抖音搜索停住声音还在嫌疑):
    // 同客体5秒内只钉一次(旧2秒仍 churn),宿主前后台关键reason不节流。
    static NSMutableDictionary<NSNumber *, NSNumber *> *pinLast82 = nil;
    if (!pinLast82) pinLast82 = [NSMutableDictionary dictionary];
    BOOL critical82 = [reason hasPrefix:@"host-"] || [reason isEqualToString:@"scene-setup"] || [reason isEqualToString:@"scene-diff"]; // mac155 系统覆写失活立即钉回,5秒节流窗内抖音暂停吞搜索
    CFTimeInterval now82 = CACurrentMediaTime();
    if (!critical82 && now82 - [pinLast82[@(self.pid)] doubleValue] < 5.0) return; // mac155
    pinLast82[@(self.pid)] = @(now82);
    [scene updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *s) {
        s.foreground = YES;
        s.deactivationReasons = 0;
    }];
    self.lcPinAssertCount++;
    CFTimeInterval now = CACurrentMediaTime();
    if (self.lcPinAssertCount <= 3 || now - self.lcPinLastLogAt > 10.0) {
        self.lcPinLastLogAt = now;
        LCPiPLog(@"scene fg-pin assert #%lu reason=%@ was fg=%d deact=%lu %@",
                 (unsigned long)self.lcPinAssertCount, reason ?: @"-", fg,
                 (unsigned long)deact, [self lcSceneDiag]);
    }
}

// mac155 失焦主动推后台:系统 diff 可能在失焦标志置位前到达并被
// 旧钉改回前台,之后无新 diff 就一直假前台。广播失焦时主动把
// scene 推 foreground=NO(deact 保留系统原值),客体侧停改写后
// 真参数直通。demand 客体 PiPManager 不调用本方法。
- (void)lcApplyDefocusBackground136 {
    FBScene *scene = self.presenter.scene;
    if (!scene) return;
    id settings = scene.settings;
    BOOL fg = settings && [settings respondsToSelector:@selector(isForeground)] ? [settings isForeground] : NO;
    if (!fg) {
        LCPiPLog(@"mac155 audio defocus scene already background pid=%d %@", self.pid, [self lcSceneDiag]);
        return;
    }
    [scene updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *s) {
        s.foreground = NO;
    }];
    LCPiPLog(@"mac155 audio defocus scene pushed background pid=%d %@", self.pid, [self lcSceneDiag]);
}

- (void)lcPushSceneFrameSize:(CGSize)size {
    if (size.width < 50 || size.height < 50) return;
    FBScene *scene = self.presenter.scene;
    if (!scene) return;
    // mac155 scene帧同尺寸不重推,宽度推拉停手
    id curSettings82 = scene.settings;
    CGRect curFrame82 = [curSettings82 respondsToSelector:@selector(frame)]
        ? [curSettings82 frame] : CGRectZero;
    BOOL landscape82 = [curSettings82 respondsToSelector:@selector(interfaceOrientation)] &&
        UIInterfaceOrientationIsLandscape([curSettings82 interfaceOrientation]);
    CGSize want82 = size;
    if (landscape82 == (want82.height > want82.width))
        want82 = CGSizeMake(want82.height, want82.width);
    if (fabs(curFrame82.size.width - want82.width) <= 2 &&
        fabs(curFrame82.size.height - want82.height) <= 2 &&
        [curSettings82 isForeground] &&
        [[curSettings82 valueForKey:@"deactivationReasons"] unsignedIntegerValue] == 0)
        return;
    [scene updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *s) {
        CGSize sz = size;
        BOOL landscape = UIInterfaceOrientationIsLandscape(s.interfaceOrientation);
        if (landscape == (sz.height > sz.width)) sz = CGSizeMake(sz.height, sz.width);
        s.frame = CGRectMake(0, 0, sz.width, sz.height);
        s.peripheryInsets = UIEdgeInsetsZero;
        s.safeAreaInsetsPortrait = UIEdgeInsetsZero;
        if (self.lcPinForeground && !LCAudioDefocusedScene136()) { s.foreground = YES; s.deactivationReasons = 0; } // mac155 失焦不强钉
    }];
    LCPiPLog(@"mac155 probe scene-push pid=%d frame=%.0fx%.0f", self.pid, size.width, size.height);
}

- (void)terminate {
    if(self.isAppRunning) {
        [self.extension _kill:SIGTERM];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self.extension _kill:SIGKILL];
        });
    }
}

- (void)_performActionsForUIScene:(UIScene *)scene withUpdatedFBSScene:(id)fbsScene settingsDiff:(FBSSceneSettingsDiff *)diff fromSettings:(UIApplicationSceneSettings *)settings transitionContext:(id)context lifecycleActionType:(uint32_t)actionType {
    if(!self.isAppRunning) {
        [self appTerminationCleanUp];
    }
    if(!diff) return;
    
    UIMutableApplicationSceneSettings *baseSettings = [diff settingsByApplyingToMutableCopyOfSettings:settings];
    UIApplicationSceneTransitionContext *newContext = [context copy];
    newContext.actions = nil;
    [self.delegate appSceneVC:self didUpdateFromSettings:baseSettings transitionContext:newContext lifecycleActionType:actionType];
    // 系统把宿主后台态传播进客体 scene 时 diff 里 fg=0/deact!=0：记一行定层，
    // 随即重钉。delegate 的 frame 更新照常走，不受 pin 影响。
    if (!baseSettings.isForeground || baseSettings.deactivationReasons != 0) {
        LCPiPLog(@"scene diff background pid=%d fg=%d deact=%lu action=%u pin=%d ignore=%d",
                 self.pid, baseSettings.isForeground,
                 (unsigned long)baseSettings.deactivationReasons, actionType,
                 self.lcPinForeground, self.shouldIgnoreSceneUpdates);
    }
    [self lcAssertForegroundPinned:@"scene-diff"];
}

- (void)viewWillLayoutSubviews {
    /// For native window we let iPadOS handle it however it wants, which is usually live resize (autoresizingMask set in appSceneVCWillActivateScene)
    if(_contentView.autoresizingMask != (UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight)) {
        [self updateFrameWithSettingsBlock:nil];
    }
}
- (void)updateFrameWithSettingsBlock:(void (^)(UIMutableApplicationSceneSettings *settings))block {
    __block int currentDebounceToken = ++_resizeDebounceToken;
    dispatch_block_t queueBlock = ^{
        if(currentDebounceToken != self.resizeDebounceToken) {
            return;
        }
        [self updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *settings) {
            settings.deviceOrientation = UIDevice.currentDevice.orientation;
            settings.interfaceOrientation = self.view.window.windowScene.interfaceOrientation;
            CGRect frame = self.view.frame;
            if(!self.usesHostingControllerAPI) {
                frame.size.width /= self.scaleRatio;
                frame.size.height /= self.scaleRatio;
            }
            if(UIInterfaceOrientationIsLandscape(settings.interfaceOrientation)) {
                CGSize size = frame.size;
                frame.size.width = size.height;
                frame.size.height = size.width;
            }
            settings.frame = frame;
            if(block) {
                block(settings);
            }
        }];
    };
    if(_shouldSkipDebounceOnce) {
        _shouldSkipDebounceOnce = NO;
        queueBlock();
    } else {
        dispatch_time_t delay = dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC));
        dispatch_after(delay, dispatch_get_main_queue(), queueBlock);
    }
}
- (void)updateSettingsWithBlock:(void(^)(UIMutableApplicationSceneSettings *settings))updateSettingsBlock {
    if(_shouldIgnoreSceneUpdates) {
        // PiP 期间冻 frame/方向（客体尺寸不跟宿主推下屏），但前台钉不冻：
        // 真运行要求 scene 一直 foreground，只冻几何不冻激活态。
        [self lcAssertForegroundPinned:@"ignore-updates"];
        return;
    }
    
    if(!_hostingController && self.contentView) {
        // Legacy path
        CGSize logical = self.lcGuestLogicalSize;
        [self.presenter.scene updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *settings) {
            updateSettingsBlock(settings);
            // mac61 同口径:scene 帧=客体逻辑尺寸,不许退回窗口尺寸
            // (GO vs260/scene189 右切71、Dokkan vs320/scene229 点击
            // 压0.716 实锤)。方向与逻辑尺寸不一致时交换宽高。
            if (logical.width > 50 && logical.height > 50) {
                CGSize sz = logical;
                BOOL landscape = UIInterfaceOrientationIsLandscape(settings.interfaceOrientation);
                if (landscape == (sz.height > sz.width)) sz = CGSizeMake(sz.height, sz.width);
                settings.frame = CGRectMake(0, 0, sz.width, sz.height);
            }
        }];
        return;
    }
    
    /// iOS 18.0 path, most are automatically handled by setting values to _UISceneHostingViewController
    /// This is also reachable on legacy path when contentView is nil during early setup
    UIMutableApplicationSceneSettings *tempSettings = [self.presenter.scene.settings mutableCopy];
    if(!tempSettings) {
        tempSettings = [UIMutableApplicationSceneSettings new];
    }
    updateSettingsBlock(tempSettings);
    // mac61 同口径(hosting 路径只落 contentView.frame,旧版落窗口尺寸
    // 致 scene=窗口、vs=逻辑双口径):中央覆盖为客体逻辑尺寸,
    // content bounds=scene=vs,宿主 fit 一次缩放居中,tap 同源。
    if (self.lcGuestLogicalSize.width > 50 && self.lcGuestLogicalSize.height > 50) {
        CGSize sz = self.lcGuestLogicalSize;
        BOOL landscape = UIInterfaceOrientationIsLandscape(tempSettings.interfaceOrientation);
        if (landscape == (sz.height > sz.width)) sz = CGSizeMake(sz.height, sz.width);
        tempSettings.frame = CGRectMake(0, 0, sz.width, sz.height);
    }
    // hosting 路径下面只落 frame，调用方写的 foreground/deactivationReasons
    // 以前全被丢弃（Decorated didUpdate 写 fg=YES 从没生效过）。pin 开时
    // 把前台态直写 presenter.scene，让它真的落到客体。
    // mac33 走带可见门控的断言, 不再无条件直写 fg(隐藏客体也钉)。
    [self lcAssertForegroundPinned:@"update-settings"];
    CGRect frame = tempSettings.frame;
    if(UIInterfaceOrientationIsLandscape(tempSettings.interfaceOrientation)) {
        frame = CGRectMake(frame.origin.x, frame.origin.y, frame.size.height, frame.size.width);
    }
    
    if (self.contentView) {
        BOOL isiOS26 = NO;
        if(@available(iOS 19.0, *)) { if(@available(iOS 27.0, *)) {} else isiOS26 = YES; }
        // Discard position
        frame.origin = CGPointZero;
        // mac62 restore重置根治:contentView带fit transform时写
        // frame=逻辑尺寸,UIKit按frame/transform反推bounds,每推一次
        // bounds复合放大一轮(GO260->1500->8657白窗实锤)。
        // 只写bounds=逻辑尺寸,transform/anchor/position不动,
        // 视觉矩形=bounds x fit恒定,往返N次不漂。
        if (!CGRectEqualToRect(self.contentView.bounds, frame)) {
            self.contentView.bounds = frame;
        }
    } else {
        // This method can be called while contentView is nil to set up initial frame
        self.view.frame = frame;
    }
}

- (BOOL)isAppRunning {
    return _pid > 0 && getpgid(_pid) > 0;
}

- (void)appTerminationCleanUp {
    if(_isAppTerminationCleanUpCalled) {
        return;
    }
    _isAppTerminationCleanUpCalled = true;
    dispatch_async(dispatch_get_main_queue(), ^{
        if(self.sceneID) {
            [[PrivClass(FBSceneManager) sharedInstance] destroyScene:self.sceneID withTransitionContext:nil];
        }
        if(self.usesHostingControllerAPI) {
            if(@available(iOS 17.0, *)) {
                [self.hostingController invalidate];
                [self.hostingController.sceneViewController removeFromParentViewController];
                self.hostingController = nil;
            }
        } else if(self.presenter){
            [self.presenter deactivate];
            [self.presenter invalidate];
        }
        self.presenter = nil;
        
        [self.delegate appSceneVCAppDidExit:self];
        [MultitaskManager unregisterMultitaskContainerWithContainer:self.dataUUID];
    });
}

- (void)setBackgroundNotificationEnabled:(bool)enabled {
    // mac12：enabled=NO（进 PiP）开钉；enabled=YES（出 PiP）时保活开着就
    // 继续钉（客体真运行不因关 PiP 断），保活关了才解钉回原版行为。
    // 以前 hosting 路径忽略 enabled 恒写一次 fg=YES，写完系统照样覆写后台。
    if (!enabled) {
        self.lcPinForeground = YES;
    } else if (!LCKeepAliveEnabledScene()) {
        self.lcPinForeground = NO;
    }
    LCPiPLog(@"scene bg-notify enabled=%d pin=%d %@", enabled, self.lcPinForeground, [self lcSceneDiag]);
    if(self.usesHostingControllerAPI) {
        /// Issue with new API: FBSSceneObserver takes priority over to send UIApplicationWillResignActiveNotification regressed #942,
        /// so here we make it foreground (UIApplicationDidBecomeActiveNotification) again.
        if (!LCAudioDefocusedScene136()) { // mac155 失焦不强钉
            [self.presenter.scene updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *settings) {
                settings.foreground = YES;
                settings.deactivationReasons = 0;
            }];
        }
        return;
    }
    [self lcAssertForegroundPinned:@"bg-notify"];
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    if(enabled) {
        // Re-add UIApplicationDidEnterBackgroundNotification
        [center addObserver:self.extension selector:@selector(_hostDidEnterBackgroundNote:) name:UIApplicationDidEnterBackgroundNotification object:UIApp];
        [center addObserver:self.extension selector:@selector(_hostWillResignActiveNote:) name:UIApplicationWillResignActiveNotification object:UIApp];
    } else {
        // Remove UIApplicationDidEnterBackgroundNotification so apps like YouTube can continue playing video
        [center removeObserver:self.extension name:UIApplicationDidEnterBackgroundNotification object:UIApp];
        [center removeObserver:self.extension name:UIApplicationWillResignActiveNotification object:UIApp];
    }
}

- (void)viewDidMoveToWindow:(UIWindow *)newWindow shouldAppearOrDisappear:(BOOL)appear {
    [super viewDidMoveToWindow:newWindow shouldAppearOrDisappear:appear];
    if(!newWindow) {
        if(self.sceneID) {
            [self.view.window.windowScene _unregisterSettingsDiffActionArrayForKey:self.sceneID];
        }
        self.delegate = nil;
    }
}

- (void)openURLScheme:(NSString *)urlString {
    [self.presenter.scene updateSettingsWithTransitionBlock:^(id settings) {
        // pull from UserDefaults.standard.setValue(launchURLStr, forKey: "launchAppUrlScheme")
        UIApplicationSceneTransitionContext *context = [UIApplicationSceneTransitionContext new];
        NSURL *url = [NSURL URLWithString:urlString];
        context.payload = @{UIApplicationLaunchOptionsURLKey: urlString};
        context.actions = [NSSet setWithObject:[[UIOpenURLAction alloc] initWithURL:url]];
        return context;
    }];
}

- (void)handleStatusBarTapAction:(UIAction *)action {
    [self.presenter.scene updateSettingsWithTransitionBlock:^(id settings) {
        UIApplicationSceneTransitionContext *context = [UIApplicationSceneTransitionContext new];
        context.actions = [NSSet setWithObject:action];
        return context;
    }];
}

- (BOOL)usesHostingControllerAPI {
    return _hostingController != nil;
}

@end
 
