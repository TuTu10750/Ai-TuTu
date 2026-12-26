#import "DecoratedAppSceneViewController.h"
#import "ResizeHandleView.h"
#import "LiveContainerSwiftUI-Swift.h"
#import "AppSceneViewController.h"
#import "UIKitPrivate+MultitaskSupport.h"
#import "PiPManager.h"
#import "VirtualWindowsHostView.h"
#import "../../LiveContainer/Localization.h"
#import "utils.h"

@interface DecoratedAppSceneViewController()
@property(nonatomic) NSArray* activatedVerticalConstraints;
@property(nonatomic) NSString* dataUUID;
@property(nonatomic) int pid;
@property(nonatomic) CGRect originalFrame;
@property(nonatomic) UIBarButtonItem *maximizeButton;
@property(nonatomic) bool isAppTerminationRequested;
@property(nonatomic, strong) NSDictionary *savedWindowState;
@property(nonatomic) BOOL hasRestoredWindowState;
@property(nonatomic) BOOL isRestartingForReflow;
@property(nonatomic) CGFloat lastFitScale;
@property(nonatomic) CGSize lastVirtualScreenSize;
@property(nonatomic) CGRect resizeStartFrame;
@property(nonatomic) CGFloat resizeStartScale;
// 窗口工具栏隐藏式（mac15 爸爸定版）：默认隐藏不占空间，只留贴边小把手，
// 点把手/向内滑出显示，几秒自动隐藏。windowBarRevealed=当前是否已滑出。
@property(nonatomic, strong) UIView *windowBarHandleView;
@property(nonatomic) BOOL windowBarRevealed;
@property(nonatomic) NSInteger windowBarAutoHideGeneration;
@end

@implementation DecoratedAppSceneViewController
- (instancetype)initWindowName:(NSString*)windowName bundleId:(NSString*)bundleId dataUUID:(NSString*)dataUUID rootVC:(UIViewController*)rootVC {
    self = [super initWithNibName:nil bundle:nil];
    self.view = [[UIStackView alloc] initWithFrame:self.view.frame];
    [MultitaskDockManager.shared.windowHostingView addSubview:self.view];
    [rootVC addChildViewController:self];
    
    _dataUUID = dataUUID;
    _scaleRatio = 1.0;
    _isMaximized = [NSUserDefaults.lcUserDefaults boolForKey:@"LCLaunchMultitaskMaximized"];
    _appSceneVC = [[AppSceneViewController alloc] initWithBundleId:bundleId dataUUID:dataUUID delegate:self];
    self.title = windowName;
    [self setupDecoratedView];
    [self restoreSavedWindowState];
    
    [MultitaskDockManager.shared addRunningApp:windowName appUUID:dataUUID view:self.view];
    
    NSArray *menuItems = @[
        [UIAction actionWithTitle:@"lc.multitask.copyPid".loc image:[UIImage systemImageNamed:@"doc.on.doc"] identifier:nil handler:^(UIAction * _Nonnull action) {
            UIPasteboard.generalPasteboard.string = @(self.appSceneVC.pid).stringValue;
        }],
        [UIAction actionWithTitle:@"lc.multitask.enablePip".loc image:[UIImage systemImageNamed:@"pip.enter"] identifier:nil handler:^(UIAction * _Nonnull action) {
            if ([PiPManager.shared isPiPWithVC:self.appSceneVC]) {
                [PiPManager.shared stopPiP];
            } else {
                [PiPManager.shared startPiPWithVC:self.appSceneVC];
            }
        }],
        [UICustomViewMenuElement elementWithViewProvider:^UIView *(UICustomViewMenuElement *element) {
            return [self scaleSliderViewWithTitle:@"lc.multitask.scale".loc min:0.5 max:2.0 value:self.scaleRatio stepInterval:0.01];
        }]
    ];
    

    __weak typeof(self) weakSelf = self;
    [self.navigationItem setTitleMenuProvider:^UIMenu *(NSArray<UIMenuElement *> *suggestedActions){
        if(!weakSelf.appSceneVC.isAppRunning) {
            return [UIMenu menuWithTitle:NSLocalizedString(@"lc.multitaskAppWindow.appTerminated", nil) children:@[]];
        } else {
            NSString *pidText = [NSString stringWithFormat:@"PID: %d", weakSelf.pid];
            return [UIMenu menuWithTitle:pidText children:menuItems];
        }
    }];
    
    UIImage *minimizeImage = [UIImage systemImageNamed:@"minus.circle"];
    UIImageConfiguration *minimizeConfig = [UIImageSymbolConfiguration configurationWithPointSize:16.0 weight:UIImageSymbolWeightMedium];
    minimizeImage = [minimizeImage imageWithConfiguration:minimizeConfig];
    UIBarButtonItem *minimizeButton = [[UIBarButtonItem alloc] initWithImage:minimizeImage style:UIBarButtonItemStylePlain target:self action:@selector(minimizeWindow)];
    minimizeButton.tintColor = [UIColor systemYellowColor];
    
    NSString *maximizeImageName = _isMaximized ? @"arrow.down.right.and.arrow.up.left.circle" : @"arrow.up.left.and.arrow.down.right.circle";
    UIImage *maximizeImage = [UIImage systemImageNamed:maximizeImageName];
    UIImageConfiguration *maximizeConfig = [UIImageSymbolConfiguration configurationWithPointSize:16.0 weight:UIImageSymbolWeightMedium];
    maximizeImage = [maximizeImage imageWithConfiguration:maximizeConfig];
    self.maximizeButton = [[UIBarButtonItem alloc] initWithImage:maximizeImage style:UIBarButtonItemStylePlain target:self action:@selector(maximizeWindow)];
    self.maximizeButton.tintColor = [UIColor systemGreenColor];
    
    UIImage *closeImage = [UIImage systemImageNamed:@"xmark.circle"];
    UIImageConfiguration *closeConfig = [UIImageSymbolConfiguration configurationWithPointSize:16.0 weight:UIImageSymbolWeightMedium];
    closeImage = [closeImage imageWithConfiguration:closeConfig];
    UIBarButtonItem *closeButton = [[UIBarButtonItem alloc] initWithImage:closeImage style:UIBarButtonItemStylePlain target:self action:@selector(closeWindow)];
    closeButton.tintColor = [UIColor systemRedColor];
    
    NSArray *barButtonItems = @[closeButton, self.maximizeButton, minimizeButton];
    if([NSUserDefaults.lcSharedDefaults boolForKey:@"LCMultitaskBottomWindowBar"]) {
        // resize handle overlaps the close button, so put the buttons on the left
        self.navigationItem.leftBarButtonItems = barButtonItems;
    } else {
        self.navigationItem.rightBarButtonItems = barButtonItems;
    }

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self adjustNavigationBarButtonSpacingWithNegativeSpacing:-8.0 rightMargin:-4.0];
    });

    return self;
}

- (void)setupDecoratedView {
    CGFloat navBarHeight = 44;
    BOOL isLandscape = UIInterfaceOrientationIsLandscape(UIApp.statusBarOrientation);
    CGRect frame = CGRectMake(0, 0, isLandscape ? 480 : 320, (isLandscape ? 320 : 480) + navBarHeight);
    CGPoint rootViewCenter = self.view.superview.center;
    frame.origin = CGPointMake(rootViewCenter.x - frame.size.width / 2, rootViewCenter.y - frame.size.height / 2);
    
    if(_isMaximized) {
        CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame, self.view.window.safeAreaInsets);
        // save origin as normalized coordinates
        frame.origin.x /= maxFrame.size.width;
        frame.origin.y /= maxFrame.size.height;
        self.originalFrame = frame;
    } else {
        self.view.frame = frame;
    }
    
    // Navigation bar
    UINavigationBar *navigationBar = [[UINavigationBar alloc] initWithFrame:CGRectMake(0, 0, self.view.frame.size.width, navBarHeight)];
    navigationBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    UINavigationItem *navigationItem = [[UINavigationItem alloc] initWithTitle:self.title];
    navigationBar.items = @[navigationItem];
    
    self.view.axis = UILayoutConstraintAxisVertical;
    self.view.backgroundColor = UIColor.systemBackgroundColor;
    self.view.layer.cornerRadius = 10;
    self.view.layer.masksToBounds = YES;

    self.navigationBar = navigationBar;
    self.navigationItem = navigationBar.items.firstObject;
    if (!self.navigationBar.superview) {
        [self.view addArrangedSubview:self.navigationBar];
    }
    
    CGRect contentFrame = CGRectMake(0, 0, self.view.frame.size.width, self.view.frame.size.height - navBarHeight);
    UIView *fixedPositionContentView = [[UIView alloc] initWithFrame:contentFrame];
    self.contentView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    if([NSUserDefaults.lcSharedDefaults boolForKey:@"LCMultitaskBottomWindowBar"]) {
        [self.view insertArrangedSubview:fixedPositionContentView atIndex:0];
    } else {
        [self.view addArrangedSubview:fixedPositionContentView];
    }
    [self.view sendSubviewToBack:fixedPositionContentView];
    
    self.contentView = [[UIView alloc] initWithFrame:contentFrame];
    self.contentView.layer.anchorPoint = self.contentView.layer.position = CGPointMake(0, 0);
    self.contentView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [fixedPositionContentView addSubview:self.contentView];
    
    UIPanGestureRecognizer *moveGesture = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(moveWindow:)];
    moveGesture.minimumNumberOfTouches = 1;
    moveGesture.maximumNumberOfTouches = 1;
    [self.navigationBar addGestureRecognizer:moveGesture];

    // Resize handle (idea stolen from Notes debugging window)
    UIPanGestureRecognizer *resizeGesture = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(resizeWindow:)];
    resizeGesture.minimumNumberOfTouches = 1;
    resizeGesture.maximumNumberOfTouches = 1;
    self.resizeHandle = [[ResizeHandleView alloc] initWithFrame:CGRectMake(self.view.frame.size.width - navBarHeight, self.view.frame.size.height - navBarHeight, navBarHeight, navBarHeight)];
    self.resizeHandle.alpha = _isMaximized ? 0.0 : 1.0;
    [self.resizeHandle addGestureRecognizer:resizeGesture];
    self.resizeHandle.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleTopMargin;
    [self.view addSubview:self.resizeHandle];

    [self setupWindowBarHandle];
    
    self.view.layer.borderWidth = _isMaximized ? 0.0 : 1.0;
    self.view.layer.borderColor = UIColor.secondarySystemBackgroundColor.CGColor;
    
    [self addChildViewController:_appSceneVC];
    [self.view insertSubview:_appSceneVC.view atIndex:0];
    _appSceneVC.view.translatesAutoresizingMaskIntoConstraints = NO;
    
    [self updateVerticalConstraints];
    [NSLayoutConstraint activateConstraints:@[
        [_appSceneVC.view.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_appSceneVC.view.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor]
    ]];
    
    
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;

    [defaults addObserver:self forKeyPath:@"LCMultitaskBottomWindowBar" options:NSKeyValueObservingOptionNew context:NULL];
    [self updateOriginalFrame];
}


// Stolen from UIKitester
- (UIView *)scaleSliderViewWithTitle:(NSString *)title min:(CGFloat)minValue max:(CGFloat)maxValue value:(CGFloat)initialValue stepInterval:(CGFloat)step {
    UIView *containerView = [[UIView alloc] init];
    containerView.translatesAutoresizingMaskIntoConstraints = NO;
    containerView.exclusiveTouch = YES;

    UIStackView *stackView = [[UIStackView alloc] init];
    stackView.axis = UILayoutConstraintAxisVertical;
    stackView.spacing = 0.0;
    stackView.translatesAutoresizingMaskIntoConstraints = NO;
    [containerView addSubview:stackView];
    
    [NSLayoutConstraint activateConstraints:@[
        [stackView.topAnchor constraintEqualToAnchor:containerView.topAnchor constant:10.0],
        [stackView.bottomAnchor constraintEqualToAnchor:containerView.bottomAnchor constant:-8.0],
        [stackView.leadingAnchor constraintEqualToAnchor:containerView.leadingAnchor constant:16.0],
        [stackView.trailingAnchor constraintEqualToAnchor:containerView.trailingAnchor constant:-16.0]
    ]];
    
    UILabel *label = [[UILabel alloc] init];
    label.text = title;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.font = [UIFont boldSystemFontOfSize:12.0];
    [stackView addArrangedSubview:label];
    
    _UIPrototypingMenuSlider *slider = [[_UIPrototypingMenuSlider alloc] init];
    slider.minimumValue = minValue;
    slider.maximumValue = maxValue;
    slider.value = initialValue;
    slider.stepSize = step;
    
    NSLayoutConstraint *sliderHeight = [slider.heightAnchor constraintEqualToConstant:40.0];
    sliderHeight.active = YES;
    
    [stackView addArrangedSubview:slider];
    
    [slider addTarget:self action:@selector(scaleSliderChanged:) forControlEvents:UIControlEventValueChanged];
    
    return containerView;
}

// LiveContainer pins the scene view with anchorPoint (0,0), so every transform grew
// towards the bottom-right and pushed taps off target. Move the anchor to the middle
// and re-apply the same frame so the picture scales around the window centre.
- (BOOL)scaleWithResizeEnabled {
    NSString *key = [NSString stringWithFormat:@"LCFitOnResize.%@", self.dataUUID];
    return [NSUserDefaults.lcSharedDefaults boolForKey:key];
}

- (void)normalizeContentAnchor {
    UIView *content = self.appSceneVC.contentView;
    if (!content) return;
    if (fabs(content.layer.anchorPoint.x - 0.5) < 0.01 &&
        fabs(content.layer.anchorPoint.y - 0.5) < 0.01) return;
    CGRect frame = content.frame;
    content.layer.anchorPoint = CGPointMake(0.5, 0.5);
    content.frame = frame;
}

- (void)applyContentScale {
    UIView *content = self.appSceneVC.contentView;
    if (!content) return;
    if ([self scaleWithResizeEnabled]) {
        [self normalizeContentAnchor];
    }
    CGFloat scale = self.scaleRatio > 0.1 ? self.scaleRatio : 1.0;
    if (self.appSceneVC.usesHostingControllerAPI) {
        content.transform = CGAffineTransformMakeScale(scale, scale);
    } else {
        content.layer.sublayerTransform = CATransform3DMakeScale(scale, scale, 1.0);
    }
}

- (void)scaleSliderChanged:(_UIPrototypingMenuSlider *)slider {
    self.scaleRatio = slider.value;
    self.appSceneVC.scaleRatio = _scaleRatio;
    [self applyContentScale];
    [self saveWindowState];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.12 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.appSceneVC.usesHostingControllerAPI) {
            self.appSceneVC.contentView.transform = CGAffineTransformMakeScale(self.scaleRatio, self.scaleRatio);
        } else {
            self.appSceneVC.contentView.layer.sublayerTransform = CATransform3DMakeScale(self.scaleRatio, self.scaleRatio, 1.0);
        }
    });
    [self.appSceneVC updateFrameWithSettingsBlock:^(UIMutableApplicationSceneSettings *settings) {
        if(weakSelf.isMaximized) {
            [weakSelf updateMaximizedSafeAreaWithSettings:settings];
        } else {
            // it seems some apps don't honor these settings so we don't cover the top of the app
            settings.peripheryInsets = UIEdgeInsetsZero;
            settings.safeAreaInsetsPortrait = UIEdgeInsetsZero;
        }
    }];
}

#pragma mark - Window bar auto-hide (mac15)
// 工具栏（关闭/全屏/最小化+App名条）默认隐藏：高度 0、客体铺满不占空间，
// 只留贴边小把手浮在客体之上。点把手或向内滑动滑出工具栏，3.5 秒自动隐藏。
// 逃生开关 LCAutoHideWindowBar（lcSharedDefaults，缺省开）：明确关掉恢复旧行为
// （工具栏常显，仅 dock 折叠+最大化时隐藏）。麦克风/美颜不在此文件，不受影响。
- (BOOL)windowBarAutoHideEnabled {
    id stored = [NSUserDefaults.lcSharedDefaults objectForKey:@"LCAutoHideWindowBar"];
    return stored == nil ? YES : [stored boolValue];
}

- (BOOL)windowBarIsBottom {
    return [NSUserDefaults.lcSharedDefaults boolForKey:@"LCMultitaskBottomWindowBar"];
}

- (void)setupWindowBarHandle {
    UIView *handle = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 72, 22)];
    handle.backgroundColor = [UIColor.systemBackgroundColor colorWithAlphaComponent:0.25];
    handle.layer.cornerRadius = 11;
    handle.layer.masksToBounds = YES;
    UIView *pill = [[UIView alloc] initWithFrame:CGRectMake(16, 8.5, 40, 5)];
    pill.backgroundColor = [UIColor.secondaryLabelColor colorWithAlphaComponent:0.55];
    pill.layer.cornerRadius = 2.5;
    pill.userInteractionEnabled = NO;
    [handle addSubview:pill];
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(windowBarHandleTapped:)];
    [handle addGestureRecognizer:tap];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(windowBarHandlePanned:)];
    pan.minimumNumberOfTouches = 1;
    pan.maximumNumberOfTouches = 1;
    [handle addGestureRecognizer:pan];
    self.windowBarHandleView = handle;
    [self.view addSubview:handle];
    [self layoutWindowBarHandle];
}

// 把手贴工具栏所在边居中（底栏贴底、顶栏贴顶），浮层不进 stack 不占空间。
- (void)layoutWindowBarHandle {
    UIView *handle = self.windowBarHandleView;
    if (!handle || handle.superview != self.view) return;
    CGSize bounds = self.view.bounds.size;
    if (bounds.width < 80 || bounds.height < 60) return;
    CGFloat x = (bounds.width - 72) * 0.5;
    CGFloat y = [self windowBarIsBottom] ? bounds.height - 22 : 0;
    handle.frame = CGRectMake(x, y, 72, 22);
    [self.view bringSubviewToFront:handle];
    // 缩放把手在角落，窄窗时与居中把手可能重叠，角落优先。
    if (self.resizeHandle.superview == self.view) {
        [self.view bringSubviewToFront:self.resizeHandle];
    }
}

- (void)windowBarHandleTapped:(UITapGestureRecognizer *)sender {
    [self revealWindowBar];
}

- (void)windowBarHandlePanned:(UIPanGestureRecognizer *)sender {
    CGPoint translation = [sender translationInView:self.view];
    BOOL inward = [self windowBarIsBottom] ? translation.y < -10 : translation.y > 10;
    if (inward) [self revealWindowBar];
}

- (void)revealWindowBar {
    if (![self windowBarAutoHideEnabled]) return;
    if (!self.windowBarRevealed) {
        self.windowBarRevealed = YES;
        [self updateVerticalConstraints];
        [self pushSceneFrameForWindowBar];
        LCPiPLog(@"window bar revealed: %@ bottom=%d maximized=%d",
                 self.title, [self windowBarIsBottom], self.isMaximized);
    }
    [self scheduleWindowBarAutoHide];
}

- (void)hideWindowBar {
    if (!self.windowBarRevealed) return;
    self.windowBarRevealed = NO;
    [self updateVerticalConstraints];
    [self pushSceneFrameForWindowBar];
    LCPiPLog(@"window bar auto-hidden: %@", self.title);
}

- (void)scheduleWindowBarAutoHide {
    NSInteger generation = ++self.windowBarAutoHideGeneration;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        DecoratedAppSceneViewController *strongSelf = weakSelf;
        if (!strongSelf || generation != strongSelf.windowBarAutoHideGeneration) return;
        if (!strongSelf.windowBarRevealed || !strongSelf.view.superview) return;
        [strongSelf hideWindowBar];
    });
}

// 工具栏显隐改变客体可用高度：窗口化时 updateVerticalConstraints 不推 scene
// settings，这里补推（最大化已在 updateVerticalConstraints 内推，不重复）。
// 高度按目标状态算（显 44 / 隐 0），不等动画结束，避免客体底栏被压住。
- (void)pushSceneFrameForWindowBar {
    if (self.isMaximized || !self.appSceneVC.isAppRunning) return;
    CGFloat navBarHeight = ([self windowBarAutoHideEnabled] && !self.windowBarRevealed) ? 0 : 44;
    self.appSceneVC.shouldSkipDebounceOnce = YES;
    __weak typeof(self) weakSelf = self;
    [self.appSceneVC updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *settings) {
        settings.peripheryInsets = UIEdgeInsetsZero;
        settings.safeAreaInsetsPortrait = UIEdgeInsetsZero;
        CGRect newFrame = CGRectMake(0, 0, weakSelf.view.bounds.size.width,
            weakSelf.view.bounds.size.height - navBarHeight / MAX(0.1, weakSelf.scaleRatio));
        if (UIInterfaceOrientationIsLandscape(settings.interfaceOrientation)) {
            settings.frame = CGRectMake(0, 0, newFrame.size.height, newFrame.size.width);
        } else {
            settings.frame = newFrame;
        }
    }];
}

- (void)closeWindow {
    _isAppTerminationRequested = true;
    if([_appSceneVC isAppRunning]) {
        [_appSceneVC terminate];
    } else {
        [self appSceneVCAppDidExit:self.appSceneVC];
    }
}

- (void)minimizeWindow {
    if (self.view.hidden) return;
    [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        self.view.alpha = 0;
        self.view.transform = CGAffineTransformMakeScale(0.1, 0.1);
    } completion:^(BOOL finished) {
        if (!finished) return;
        self.view.hidden = YES;
        self.view.transform = CGAffineTransformIdentity;
        [self.view.superview sendSubviewToBack:self.view];
    }];
}

- (void)minimizeWindowPiP {
    [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        self.view.alpha = 0;
    } completion:^(BOOL finished) {
        self.view.hidden = YES;
    }];
}

- (void)restoreAfterPiP {
    // PiP 返回同步恢复：先 unhide+布局拿终值，再两模式都强制重推 scene
    // settings（旧 updateVerticalConstraints 窗口化不推，客体按旧高度布局，
    // 底栏压进工具栏区 2026-12-25）。
    self.view.hidden = NO;
    self.view.alpha = 1;
    // 回容器工具栏恢复默认隐藏，把手待命；作废 PiP 期间的自动隐藏计时。
    self.windowBarRevealed = NO;
    self.windowBarAutoHideGeneration++;
    [self updateVerticalConstraints];
    [self.view layoutIfNeeded];
    self.appSceneVC.shouldSkipDebounceOnce = YES;
    __weak typeof(self) weakSelf = self;
    [self.appSceneVC updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *settings) {
        if (weakSelf.isMaximized) {
            [weakSelf updateMaximizedFrameWithSettings:settings];
        } else {
            settings.peripheryInsets = UIEdgeInsetsZero;
            settings.safeAreaInsetsPortrait = UIEdgeInsetsZero;
        }
        CGRect newFrame = CGRectMake(0, 0, weakSelf.view.bounds.size.width,
            weakSelf.view.bounds.size.height - weakSelf.navigationBar.frame.size.height / MAX(0.1, weakSelf.scaleRatio));
        if (UIInterfaceOrientationIsLandscape(settings.interfaceOrientation)) {
            settings.frame = CGRectMake(0, 0, newFrame.size.height, newFrame.size.width);
        } else {
            settings.frame = newFrame;
        }
    }];
    [self.view setNeedsLayout];
    [self.view layoutIfNeeded];
}

- (void)unminimizeWindowPiP {
    self.windowBarRevealed = NO;
    self.windowBarAutoHideGeneration++;
    [self updateVerticalConstraints];
    [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        self.view.hidden = NO;
        self.view.alpha = 1;
    } completion:nil];
}

- (void)maximizeWindow {
    if (self.windowBarRevealed) [self scheduleWindowBarAutoHide];
    void (^updateSettingsBlock)(UIMutableApplicationSceneSettings *settings);
    
    [self.view layoutIfNeeded];
    if (self.isMaximized) {
        updateSettingsBlock = ^(UIMutableApplicationSceneSettings *settings) {
            [self updateWindowedFrameWithSettings:settings];
        };
        CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame, self.view.window.safeAreaInsets);
        CGRect newFrame = [self safeWindowedFrameInMaxFrame:maxFrame];
        [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
            self.view.frame = newFrame;
            self.view.layer.borderWidth = 1;
            self.resizeHandle.alpha = 1;
            
            [self.appSceneVC updateSettingsWithBlock:updateSettingsBlock];
            
            [self.view layoutIfNeeded];
        } completion:^(BOOL finished) {
            self.isMaximized = NO;
            [self saveWindowState];
            UIImage *maximizeImage = [UIImage systemImageNamed:@"arrow.up.left.and.arrow.down.right.circle"];
            UIImageConfiguration *maximizeConfig = [UIImageSymbolConfiguration configurationWithPointSize:16.0 weight:UIImageSymbolWeightMedium];
            self.maximizeButton.image = [maximizeImage imageWithConfiguration:maximizeConfig];
        }];
    } else {
        updateSettingsBlock = ^(UIMutableApplicationSceneSettings *settings) {
            [self updateMaximizedFrameWithSettings:settings];
        };
        [self updateOriginalFrame];
        [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
            self.isMaximized = YES;
            [self saveWindowState];
            [self updateVerticalConstraints];
            
            self.view.layer.borderWidth = 0;
            self.resizeHandle.alpha = 0;
            
            [self.appSceneVC updateSettingsWithBlock:updateSettingsBlock];
            
            [self.view layoutIfNeeded];
        } completion:^(BOOL finished) {
            UIImage *restoreImage = [UIImage systemImageNamed:@"arrow.down.right.and.arrow.up.left.circle"];
            UIImageConfiguration *restoreConfig = [UIImageSymbolConfiguration configurationWithPointSize:16.0 weight:UIImageSymbolWeightMedium];
            self.maximizeButton.image = [restoreImage imageWithConfiguration:restoreConfig];
        }];
    }
}

- (void)appSceneVCAppDidExit:(AppSceneViewController*)vc {
    BOOL skipTerminationScreen = [NSUserDefaults.lcSharedDefaults boolForKey:@"LCSkipTerminatedScreen"];
    BOOL isManual = _isAppTerminationRequested;
    BOOL reflowRestart = self.isRestartingForReflow;
    if(isManual || skipTerminationScreen || reflowRestart) {
        
        MultitaskDockManager *dock = [MultitaskDockManager shared];
        [dock removeRunningApp:self.dataUUID];
        
        self.view.layer.masksToBounds = NO;
        [UIView transitionWithView:self.view duration:0.4 options:UIViewAnimationOptionTransitionCurlUp animations:^{
            self.view.hidden = YES;
        } completion:^(BOOL b){
            [self.view removeFromSuperview];
        }];
        
        if(reflowRestart) {
            [MultitaskRelaunchManager relaunchNowWithBundleId:self.appSceneVC.bundleId dataUUID:self.dataUUID];
        } else if(skipTerminationScreen) {
            [MultitaskRelaunchManager scheduleRelaunchIfNeededWithBundleId:self.appSceneVC.bundleId dataUUID:self.dataUUID isManualTermination:isManual];
        }
    } else {
        UILabel *label = [[UILabel alloc] initWithFrame:self.view.bounds];
        label.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        label.lineBreakMode = NSLineBreakByWordWrapping;
        label.numberOfLines = 0;
        label.text = NSLocalizedString(@"lc.multitaskAppWindow.appTerminated", @"");
        label.textAlignment = NSTextAlignmentCenter;
        [self.view insertSubview:label atIndex:0];
    }
}

- (void)appSceneVC:(AppSceneViewController*)vc didInitializeWithError:(NSError *)error {
    dispatch_async(dispatch_get_main_queue(), ^{
        if(error) {
            [vc appTerminationCleanUp];
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"lc.common.error".loc message:error.localizedDescription preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:@"lc.common.ok".loc style:UIAlertActionStyleCancel handler:nil]];
            [alert addAction:[UIAlertAction actionWithTitle:@"lc.common.copy".loc style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
                UIPasteboard.generalPasteboard.string = error.localizedDescription;
            }]];
            [self presentViewController:alert animated:YES completion:nil];
        } else {
            self.pid = vc.pid;
            [self updateOriginalFrame];
            if (self.pidAvailableHandler) {
                self.pidAvailableHandler(@(self.pid), nil);
            }
        }
    });
}

- (void)appSceneVCWillActivateScene:(AppSceneViewController *)vc {
    // Set up initial settings such as frame, safe area, etc
    [self appSceneVC:vc didUpdateFromSettings:vc.presenter.scene.settings.mutableCopy transitionContext:nil lifecycleActionType:0];
}

- (void)appSceneVC:(AppSceneViewController*)vc didUpdateFromSettings:(UIMutableApplicationSceneSettings *)baseSettings transitionContext:(id)newContext lifecycleActionType:(uint32_t)actionType {
    [self.appSceneVC updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *settings) {
        settings.userInterfaceStyle = baseSettings.userInterfaceStyle;
        settings.interfaceOrientation = baseSettings.interfaceOrientation;
        settings.deviceOrientation = baseSettings.deviceOrientation;
        settings.foreground = YES;
        
        if(self.isMaximized) {
            [self updateMaximizedFrameWithSettings:settings];
        } else {
            [self updateWindowedFrameWithSettings:settings];
        }
        CGRect newFrame = CGRectMake(0, 0, self.view.bounds.size.width, self.view.bounds.size.height - self.navigationBar.frame.size.height/self.scaleRatio);
        
        if(UIInterfaceOrientationIsLandscape(baseSettings.interfaceOrientation)) {
            settings.frame = CGRectMake(0, 0, newFrame.size.height, newFrame.size.width);
        } else {
            settings.frame = CGRectMake(0, 0, newFrame.size.width, newFrame.size.height);
        }
    }];
}

- (void)adjustNavigationBarButtonSpacingWithNegativeSpacing:(CGFloat)spacing rightMargin:(CGFloat)margin {
    if (!self.navigationBar) return;
    [self findAndAdjustButtonBarStackView:self.navigationBar withSpacing:spacing rightMargin:margin];
}

- (void)findAndAdjustButtonBarStackView:(UIView *)view withSpacing:(CGFloat)spacing rightMargin:(CGFloat)margin {
    for (UIView *subview in view.subviews) {
        if ([subview isKindOfClass:NSClassFromString(@"_UIButtonBarStackView")]) {
            if ([subview respondsToSelector:@selector(setSpacing:)]) {
                [(_UIButtonBarStackView *)subview setSpacing:spacing];
            }
            
            if (subview.superview) {
                for (NSLayoutConstraint *constraint in subview.superview.constraints) {
                    if ((constraint.firstItem == subview && constraint.firstAttribute == NSLayoutAttributeTrailing) ||
                        (constraint.secondItem == subview && constraint.secondAttribute == NSLayoutAttributeTrailing)) {
                        constraint.constant = (constraint.firstItem == subview) ? -margin : margin;
                        break;
                    }
                }
                
                [subview setNeedsLayout];
                [subview.superview setNeedsLayout];
            }
            
            return;
        }
        
        [self findAndAdjustButtonBarStackView:subview withSpacing:spacing rightMargin:margin];
    }
}


- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    [self.view layoutIfNeeded];
    [UIView animateWithDuration:0.3 animations:^{
        BOOL bottomWindowBar = [change[NSKeyValueChangeNewKey] boolValue];
        if(bottomWindowBar) {
            self.navigationItem.leftBarButtonItems = self.navigationItem.rightBarButtonItems;
            self.navigationItem.rightBarButtonItems = nil;
            [self.view addArrangedSubview:self.navigationBar];
        } else {
            self.navigationItem.rightBarButtonItems = self.navigationItem.leftBarButtonItems;
            self.navigationItem.leftBarButtonItems = nil;
            [self.view insertArrangedSubview:self.navigationBar atIndex:0];
        }
        
        [self updateVerticalConstraints];
        [self layoutWindowBarHandle];
        [self adjustNavigationBarButtonSpacingWithNegativeSpacing:-8.0 rightMargin:-4.0];
        
        if(_isMaximized) {
            [self.appSceneVC updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *settings) {
                [self updateMaximizedFrameWithSettings:settings];
            }];
        }
        [self.view layoutIfNeeded];
    }];
}

- (void)moveWindow:(UIPanGestureRecognizer*)sender {
    if (self.windowBarRevealed) [self scheduleWindowBarAutoHide];
    if(_isMaximized) return;
    
    CGPoint point = [sender translationInView:self.view];
    [sender setTranslation:CGPointZero inView:self.view];

    self.view.center = CGPointMake(self.view.center.x + point.x, self.view.center.y + point.y);
    [self updateOriginalFrame];
    [self saveWindowState];
}

- (void)resizeWindow:(UIPanGestureRecognizer*)sender {
    if(_isMaximized) return;

    if (sender.state == UIGestureRecognizerStateBegan) {
        self.resizeStartFrame = self.view.frame;
        self.resizeStartScale = self.scaleRatio > 0.1 ? self.scaleRatio : 1.0;
    }

    CGPoint point = [sender translationInView:self.view];
    [sender setTranslation:CGPointZero inView:self.view];

    CGRect frame = self.view.frame;
    frame.size.width = MAX(50, frame.size.width + point.x);
    frame.size.height = MAX(50, frame.size.height + point.y);
    // Optional: keep the window at the picture's own aspect so games (fixed launch
    // resolution) never get stretched or letterboxed by a free resize.
    NSString *aspectKey = [NSString stringWithFormat:@"LCAspectLockOnResize.%@", self.dataUUID];
    if ([NSUserDefaults.lcSharedDefaults boolForKey:aspectKey]) {
        // Scale BOTH axes by one factor taken from the dominant drag direction, so the
        // window really changes height too instead of only getting wider.
        CGRect start = self.resizeStartFrame;
        if (start.size.width > 1 && start.size.height > 1) {
            CGFloat dx = frame.size.width / start.size.width;
            CGFloat dy = frame.size.height / start.size.height;
            CGFloat factor = fabs(point.x) >= fabs(point.y) ? dx : dy;
            factor = MAX(0.2, factor);
            frame.size.width = MAX(50, start.size.width * factor);
            frame.size.height = MAX(50, start.size.height * factor);
        }
    }
    self.view.frame = frame;

    // Bump the picture scale by the same factor the window grew/shrank, so a free
    // resize keeps the content proportional instead of cropping it.
    CGRect start = self.resizeStartFrame;
    if ([self scaleWithResizeEnabled] && start.size.width > 1 && start.size.height > 1) {
        CGFloat factorX = frame.size.width / start.size.width;
        CGFloat factorY = frame.size.height / start.size.height;
        CGFloat factor = MIN(factorX, factorY);
        CGFloat scale = MIN(2.0, MAX(0.5, self.resizeStartScale * factor));
        if (fabs(scale - self.scaleRatio) > 0.001) {
            self.scaleRatio = scale;
            self.appSceneVC.scaleRatio = scale;
            [self applyContentScale];
        }
    }
    [self updateOriginalFrame];
    [self saveWindowState];
    [self.view layoutIfNeeded];
    [self.contentView layoutIfNeeded];
    [self.appSceneVC.view layoutIfNeeded];
    BOOL relaunch = [NSUserDefaults.lcSharedDefaults boolForKey:[NSString stringWithFormat:@"LCRestartOnResize.%@", self.dataUUID]];
    [self.appSceneVC updateFrameWithSettingsBlock:^(UIMutableApplicationSceneSettings *settings) {
        settings.peripheryInsets = UIEdgeInsetsZero;
        settings.safeAreaInsetsPortrait = UIEdgeInsetsZero;
    }];
    if (sender.state == UIGestureRecognizerStateEnded) {
        [self applyVirtualScreenIfEnabled];
    }
    if (relaunch && sender.state == UIGestureRecognizerStateEnded && !self.isRestartingForReflow) {
        // Many apps ignore scene resize, so the only way to make them reflow is to
        // start them again at the new size. Window frame is already saved above.
        [self saveWindowState];
        self.isRestartingForReflow = YES;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self.appSceneVC terminate];
        });
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesBegan:touches withEvent:event];
    // FIXME: how to bring view to front when touching the passthrough view?
    [self.view.superview bringSubviewToFront:self.view];
}

- (void)updateVerticalConstraints {
    [self.view layoutIfNeeded];
    [UIView animateWithDuration:0.3 animations:^{
        BOOL bottomWindowBar = [NSUserDefaults.lcSharedDefaults boolForKey:@"LCMultitaskBottomWindowBar"];
        // 隐藏式工具栏：默认隐藏（高度 0 不占空间），滑出后才占 44；
        // 关掉 LCAutoHideWindowBar 时恢复旧口径（dock 折叠+最大化才隐藏）。
        BOOL autoHideBar = [self windowBarAutoHideEnabled];
        BOOL hideWindowBar = autoHideBar ? !self.windowBarRevealed
                                         : (MultitaskDockManager.shared.isCollapsed && self.isMaximized);
        CGFloat navBarHeight = hideWindowBar ? 0 : 44;
        self.navigationBar.alpha = hideWindowBar ? 0 : 1;
        self.navigationBar.hidden = hideWindowBar;
        // 把手只在工具栏隐藏时露面；工具栏滑出后把手收起不挡按钮/App名。
        self.windowBarHandleView.hidden = !(autoHideBar && hideWindowBar);
        
        // Update safe area insets
        if(self.isMaximized) {
            self.appSceneVC.shouldSkipDebounceOnce = YES;
            __weak typeof(self) weakSelf = self;
            [self.appSceneVC updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *settings) {
                [weakSelf updateMaximizedFrameWithSettings:settings];
            }];
        }
        
        [NSLayoutConstraint deactivateConstraints:self.activatedVerticalConstraints];
        if(bottomWindowBar) {
            self.activatedVerticalConstraints = @[
                [self.appSceneVC.view.topAnchor constraintEqualToAnchor:self.view.topAnchor],
                [self.appSceneVC.view.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor constant:-navBarHeight],
                [self.navigationBar.heightAnchor constraintEqualToConstant:navBarHeight]
            ];
        } else {
            self.activatedVerticalConstraints = @[
                [self.appSceneVC.view.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:navBarHeight],
                [self.appSceneVC.view.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
                [self.navigationBar.heightAnchor constraintEqualToConstant:navBarHeight]
            ];
        }
        [NSLayoutConstraint activateConstraints:self.activatedVerticalConstraints];

        [self.view layoutIfNeeded];
    }];
}

- (UIEdgeInsets)updateMaximizedSafeAreaWithSettings:(UIMutableApplicationSceneSettings *)settings {
    BOOL bottomWindowBar = [NSUserDefaults.lcSharedDefaults boolForKey:@"LCMultitaskBottomWindowBar"];
    UIEdgeInsets safeAreaInsets = self.view.window.safeAreaInsets;
    if(self.navigationBar.hidden) {
        settings.peripheryInsets = safeAreaInsets;
        safeAreaInsets = UIEdgeInsetsZero;
    } else if(bottomWindowBar) {
        // allow the control bar to overlap the bottom safe area
        safeAreaInsets.bottom = 0;
        settings.peripheryInsets = safeAreaInsets;
        safeAreaInsets.top = safeAreaInsets.left = safeAreaInsets.right = 0;
    } else {
        settings.peripheryInsets = UIEdgeInsetsMake(0, safeAreaInsets.left, safeAreaInsets.bottom, safeAreaInsets.right);
        safeAreaInsets.bottom = safeAreaInsets.left = safeAreaInsets.right = 0;
    }
    
    // scale peripheryInsets to match the scale ratio
    settings.peripheryInsets = UIEdgeInsetsMake(settings.peripheryInsets.top/_scaleRatio, settings.peripheryInsets.left/_scaleRatio, settings.peripheryInsets.bottom/_scaleRatio, settings.peripheryInsets.right/_scaleRatio);
    if(UIDevice.currentDevice.userInterfaceIdiom != UIUserInterfaceIdiomPad) {
        UIInterfaceOrientation currentOrientation = UIApp.statusBarOrientation;
        if(UIInterfaceOrientationIsLandscape(currentOrientation)) {
            safeAreaInsets.top = 0;
        }
        settings.safeAreaInsetsPortrait = LCUIEdgeInsetsRotateToOrientation(settings.peripheryInsets, currentOrientation);

    } else {
        settings.safeAreaInsetsPortrait = UIEdgeInsetsMake(settings.peripheryInsets.top, settings.peripheryInsets.left, settings.peripheryInsets.bottom, settings.peripheryInsets.right);
    }
    
    safeAreaInsets.bottom = 0;
    return safeAreaInsets;
}

- (void)updateMaximizedFrameWithSettings:(UIMutableApplicationSceneSettings *)settings {
    CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame, [self updateMaximizedSafeAreaWithSettings:settings]);
    self.view.frame = maxFrame;
}

// 还原悬浮窗时兜底：originalFrame 为空/过小（例如以最大化启动、从未记录悬浮尺寸）时，
// 用一个安全的居中窗口尺寸，避免缩小到左上角(0,0)后看不见。
- (CGRect)safeWindowedFrameInMaxFrame:(CGRect)maxFrame {
    CGRect of = self.originalFrame;
    if (of.size.width < 60 || of.size.height < 60 ||
        of.origin.x < -1 || of.origin.y < -1 || of.origin.x > 2 || of.origin.y > 2) {
        CGFloat w = MIN(MAX(260, maxFrame.size.width * 0.72), maxFrame.size.width);
        CGFloat h = MIN(MAX(360, maxFrame.size.height * 0.78), maxFrame.size.height);
        return CGRectMake(maxFrame.origin.x + (maxFrame.size.width - w) / 2,
                          maxFrame.origin.y + (maxFrame.size.height - h) / 2, w, h);
    }
    CGFloat w = MIN(of.size.width, maxFrame.size.width);
    CGFloat h = MIN(of.size.height, maxFrame.size.height);
    CGFloat x = MAX(maxFrame.origin.x, MIN(maxFrame.origin.x + (of.origin.x * maxFrame.size.width), CGRectGetMaxX(maxFrame) - w));
    CGFloat y = MAX(maxFrame.origin.y, MIN(maxFrame.origin.y + (of.origin.y * maxFrame.size.height), CGRectGetMaxY(maxFrame) - h));
    return CGRectMake(x, y, w, h);
}

- (void)updateWindowedFrameWithSettings:(UIMutableApplicationSceneSettings *)settings {
    UIEdgeInsets safeAreaInsets = self.view.window.safeAreaInsets;
    CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame, safeAreaInsets);
    settings.peripheryInsets = UIEdgeInsetsZero;
    settings.safeAreaInsetsPortrait = UIEdgeInsetsZero;
    
    CGRect frame = [self safeWindowedFrameInMaxFrame:maxFrame];
    [UIView animateWithDuration:0.3 animations:^{
        self.view.frame = frame;
    }];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (!self.hasRestoredWindowState && self.view.window) {
        self.hasRestoredWindowState = YES;
        [self restoreSavedWindowState];
    }
    if ([self scaleWithResizeEnabled]) {
        [self applyContentScale];
    }
    [self applyVirtualScreenIfEnabled];
    [self layoutWindowBarHandle];
}

// One place that decides how the guest picture is scaled and where it sits.
// LC pins the scene view at anchorPoint (0,0), so a bare transform grows towards the
// bottom-right and drags clicks out of place. We scale around the window centre and
// fold in the window/app ratio, so dragging the resize handle rescales the picture.
- (CGFloat)effectiveContentScale {
    CGSize appSize = self.appSceneVC.contentView.bounds.size;
    CGSize viewSize = self.appSceneVC.view.bounds.size;
    CGFloat user = self.scaleRatio > 0.1 ? self.scaleRatio : 1.0;
    if (appSize.width < 2 || appSize.height < 2 || viewSize.width < 2 || viewSize.height < 2) {
        return user;
    }
    CGFloat fit = viewSize.width / appSize.width;
    CGFloat fitY = viewSize.height / appSize.height;
    if (fitY < fit) fit = fitY;
    if (fit > 1.0) fit = 1.0;
    return fit * user;
}

- (void)applyContentScaleCentered {
    UIView *content = self.appSceneVC.contentView;
    if (!content) return;
    CGSize appSize = content.bounds.size;
    CGSize viewSize = self.appSceneVC.view.bounds.size;
    if (appSize.width < 2 || appSize.height < 2 || viewSize.width < 2 || viewSize.height < 2) return;
    CGFloat scale = [self effectiveContentScale];
    if (self.appSceneVC.usesHostingControllerAPI) {
        content.transform = CGAffineTransformMakeScale(scale, scale);
    } else {
        content.layer.sublayerTransform = CATransform3DMakeScale(scale, scale, 1.0);
    }
    CGPoint anchor = content.layer.anchorPoint;
    CGFloat scaledWidth = appSize.width * scale;
    CGFloat scaledHeight = appSize.height * scale;
    content.layer.position = CGPointMake((viewSize.width - scaledWidth) * 0.5 + scaledWidth * anchor.x,
                                         (viewSize.height - scaledHeight) * 0.5 + scaledHeight * anchor.y);
    self.lastFitScale = scale;
}

// In-place adaptation (no restart): if the app still laid itself out for a larger
// screen than the window, scale the whole picture down to fit instead of cropping it.
- (void)applyContentFitIfEnabled {
    NSString *key = [NSString stringWithFormat:@"LCFitOnResize.%@", self.dataUUID];
    if (![NSUserDefaults.lcSharedDefaults boolForKey:key]) return;
    CGSize appSize = self.appSceneVC.contentView.bounds.size;
    CGSize viewSize = self.appSceneVC.view.bounds.size;
    if (appSize.width < 2 || appSize.height < 2 || viewSize.width < 2 || viewSize.height < 2) return;
    CGFloat scale = MIN(viewSize.width / appSize.width, viewSize.height / appSize.height);
    if (scale > 1.0) scale = 1.0;
    if (fabs(scale - self.lastFitScale) < 0.005) return;
    self.lastFitScale = scale;
    UIView *content = self.appSceneVC.contentView;
    if (self.appSceneVC.usesHostingControllerAPI) {
        content.transform = CGAffineTransformMakeScale(scale, scale);
    } else {
        content.layer.sublayerTransform = CATransform3DMakeScale(scale, scale, 1.0);
    }
    // LC pins the scene view at anchorPoint (0,0); centre the scaled picture instead
    // of leaving it glued to the top-left corner (that looked "更奇怪").
    CGPoint anchor = content.layer.anchorPoint;
    CGFloat scaledWidth = appSize.width * scale;
    CGFloat scaledHeight = appSize.height * scale;
    content.layer.position = CGPointMake((viewSize.width - scaledWidth) * 0.5 + scaledWidth * anchor.x,
                                         (viewSize.height - scaledHeight) * 0.5 + scaledHeight * anchor.y);
}

// Experimental: hand the guest a display configuration that matches the window, so
// apps reading UIScreen.main.bounds lay themselves out for this window size.
- (void)applyVirtualScreenIfEnabled {
    NSString *key = [NSString stringWithFormat:@"LCVirtualScreen.%@", self.dataUUID];
    NSString *bundleIdKey = self.appSceneVC.bundleId ?: @"";
    if (![NSUserDefaults.lcSharedDefaults boolForKey:key]) {
        // Leaving stale values behind would keep the guest's UIScreen overridden even
        // after the toggle is turned off.
        NSUserDefaults *shared = NSUserDefaults.lcSharedDefaults;
        [shared removeObjectForKey:[@"LCVirtualScreenW." stringByAppendingString:bundleIdKey]];
        [shared removeObjectForKey:[@"LCVirtualScreenH." stringByAppendingString:bundleIdKey]];
        self.lastVirtualScreenSize = CGSizeZero;
        return;
    }
    CGSize viewSize = self.appSceneVC.view.bounds.size;
    if (viewSize.width < 50 || viewSize.height < 50) return;
    if (CGSizeEqualToSize(viewSize, self.lastVirtualScreenSize)) return;
    self.lastVirtualScreenSize = viewSize;
    // Guest side hook answers UIScreen with this size.
    NSUserDefaults *shared = NSUserDefaults.lcSharedDefaults;
    NSString *bundleId = self.appSceneVC.bundleId ?: @"";
    [shared setDouble:viewSize.width forKey:[@"LCVirtualScreenW." stringByAppendingString:bundleId]];
    [shared setDouble:viewSize.height forKey:[@"LCVirtualScreenH." stringByAppendingString:bundleId]];
    [shared synchronize];
    UIScreen *screen = [UIScreen mainScreen];
    id base = nil;
    @try {
        base = [screen valueForKey:@"displayConfiguration"];
    } @catch (__unused NSException *exception) {
        base = nil;
    }
    if (!base) return;
    id config = nil;
    @try {
        config = [base mutableCopy];
        CGFloat scale = screen.scale > 0 ? screen.scale : 3.0;
        [config setValue:[NSValue valueWithCGRect:CGRectMake(0, 0, viewSize.width, viewSize.height)] forKey:@"bounds"];
        [config setValue:@(scale) forKey:@"scale"];
        [config setValue:[NSValue valueWithCGRect:CGRectMake(0, 0, viewSize.width * scale, viewSize.height * scale)] forKey:@"nativeBounds"];
    } @catch (__unused NSException *exception) {
        config = nil;
    }
    if (!config) return;
    @try {
        [self.appSceneVC updateFrameWithSettingsBlock:^(UIMutableApplicationSceneSettings *settings) {
            settings.displayConfiguration = config;
        }];
    } @catch (__unused NSException *exception) {
    }
}

- (NSString *)windowStateKey {
    return [NSString stringWithFormat:@"LCWindowState.%@", self.dataUUID];
}

- (BOOL)windowStateMemoryEnabled {
    id v = [NSUserDefaults.lcSharedDefaults objectForKey:@"LCWindowStateMemory"];
    return v == nil ? YES : [v boolValue];
}

- (void)restoreSavedWindowState {
    if (![self windowStateMemoryEnabled]) return;
    NSDictionary *st = [NSUserDefaults.lcSharedDefaults dictionaryForKey:[self windowStateKey]];
    if (!st) return;
    self.hasRestoredWindowState = YES;
    self.savedWindowState = st;
    CGFloat scale = [st[@"scale"] doubleValue];
    if (scale >= 0.5 && scale <= 2.0) {
        self.scaleRatio = scale;
        self.appSceneVC.scaleRatio = scale;
        [self applyContentScale];
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [weakSelf applyContentScale];
        });
    }
    BOOL maximized = [st[@"maximized"] boolValue];
    if (maximized != self.isMaximized) {
        self.isMaximized = maximized;
        self.maximizeButton.image = [UIImage systemImageNamed:(maximized ? @"arrow.down.right.and.arrow.up.left.circle" : @"arrow.up.left.and.arrow.down.right.circle")];
    }
    if (!maximized && self.view.window) {
        CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame, self.view.window.safeAreaInsets);
        CGFloat w = [st[@"w"] doubleValue];
        CGFloat h = [st[@"h"] doubleValue];
        CGFloat x = [st[@"x"] doubleValue] * maxFrame.size.width;
        CGFloat y = [st[@"y"] doubleValue] * maxFrame.size.height;
        if (w > 50 && h > 50) {
            CGRect frame = CGRectMake(x, y, MIN(w, maxFrame.size.width), MIN(h, maxFrame.size.height));
            frame.origin.x = MAX(maxFrame.origin.x - MAX(30, frame.size.width - 30), MIN(CGRectGetMaxX(maxFrame) - frame.size.width + MAX(30, frame.size.width - 30), frame.origin.x));
            frame.origin.y = MAX(maxFrame.origin.y, MIN(CGRectGetMaxY(maxFrame) - frame.size.height, frame.origin.y));
            self.view.frame = frame;
            self.originalFrame = CGRectMake(x / maxFrame.size.width, y / maxFrame.size.height, frame.size.width, frame.size.height);
            [self updateOriginalFrame];
        }
    }
}

- (void)saveWindowState {
    if (![self windowStateMemoryEnabled]) return;
    if (!self.view.window || self.dataUUID.length == 0) return;
    CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame, self.view.window.safeAreaInsets);
    if (maxFrame.size.width < 1 || maxFrame.size.height < 1) return;
    NSDictionary *st = @{
        @"x": @(self.view.frame.origin.x / maxFrame.size.width),
        @"y": @(self.view.frame.origin.y / maxFrame.size.height),
        @"w": @(self.view.frame.size.width),
        @"h": @(self.view.frame.size.height),
        @"scale": @(self.scaleRatio),
        @"maximized": @(self.isMaximized)
    };
    [NSUserDefaults.lcSharedDefaults setObject:st forKey:[self windowStateKey]];
}

- (void)updateOriginalFrame {
    if(_isMaximized) return;
    CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame, self.view.window.safeAreaInsets);
    // save origin as normalized coordinates
    self.originalFrame = CGRectMake(self.view.frame.origin.x / maxFrame.size.width, self.view.frame.origin.y / maxFrame.size.height, self.view.frame.size.width, self.view.frame.size.height);
}

@end
