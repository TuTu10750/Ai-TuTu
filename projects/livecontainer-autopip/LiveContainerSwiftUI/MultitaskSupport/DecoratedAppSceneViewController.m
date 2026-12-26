#import "DecoratedAppSceneViewController.h"
#import "ResizeHandleView.h"
#import "LiveContainerSwiftUI-Swift.h"
#import "AppSceneViewController.h"
#import "UIKitPrivate+MultitaskSupport.h"
#import "PiPManager.h"
#import "VirtualWindowsHostView.h"
#import "../../LiveContainer/Localization.h"
#import "utils.h"

@interface DecoratedAppSceneViewController()<UIGestureRecognizerDelegate>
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
// mac16 定版扇形键（lc-full-ui-preview.html）：窗口只剩 App 内容，工具栏/把手
// 全隐藏；四角斜向内滑呼出扇形三小液态键（关闭/最大/最小，32pt），3 秒无操作
// 自收，点别处/反向斜滑回收；「」边角标志只随按键出现，长按拖动整页等比调大小
// （拖时按键收起、放开展开），全屏无标志；顶部隐形条拖动移位。
// 按键显示期间发 LCFanLockChanged 通知，侧栏 Dock 据此禁用防误触。
@property(nonatomic, strong) UIView *fanContainerView;
@property(nonatomic, strong) UIButton *fanCloseButton;
@property(nonatomic, strong) UIButton *fanMaxButton;
@property(nonatomic, strong) UIButton *fanMinButton;
@property(nonatomic, strong) UIButton *fanPiPButton;
@property(nonatomic, strong) UIView *topDragStripView;
@property(nonatomic, strong) NSMutableArray<UIView *> *cornerZoneViews;
@property(nonatomic) BOOL fanOpen;
@property(nonatomic) BOOL fanResizing;
@property(nonatomic) BOOL markArmed;
@property(nonatomic) BOOL fanSideIsRight;
@property(nonatomic) BOOL fanVertIsBottom;
@property(nonatomic) NSInteger fanAutoHideGeneration;
@property(nonatomic, strong) UIPanGestureRecognizer *resizePanGesture;
@property(nonatomic) CGPoint moveStripStartCenter;
// REV3: 角区手势一次触发闩（累计位移判阈，不再每帧清零凑分量）；
// 顶部拖条长按武装（扇形键开时也可直接拖），平时不抢客体顶部点击。
@property(nonatomic) BOOL cornerGestureFired;
@property(nonatomic) BOOL topStripArmed;
@property(nonatomic, strong) UIPanGestureRecognizer *topStripPanGesture;
- (void)saveWindowStateWithFrame:(CGRect)frame maximized:(BOOL)maximized;
- (void)saveWindowState;
- (void)topStripLongPressed:(UILongPressGestureRecognizer *)sender;
@end

// 窗口根视图：子视图（「」标志半露在窗外、扇形键）允许溢出 bounds 并可点。
// 普通 UIView hitTest 只查 bounds 内，标志露在窗外那半会点不到，这里补查溢出子视图。
@interface LCDecoratedWindowView : UIStackView
@end
@implementation LCDecoratedWindowView
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (hit) return hit;
    for (UIView *subview in self.subviews.reverseObjectEnumerator) {
        if (subview.hidden || !subview.userInteractionEnabled || subview.alpha < 0.01) continue;
        CGPoint subPoint = [self convertPoint:point toView:subview];
        UIView *subHit = [subview hitTest:subPoint withEvent:event];
        if (subHit) return subHit;
    }
    return nil;
}
@end

// 扇形键容器：只让按键本身吃触摸，容器空白处透传给客体。
@interface LCFanContainerView : UIView
@end
@implementation LCFanContainerView
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    for (UIView *subview in self.subviews.reverseObjectEnumerator) {
        if (subview.hidden || !subview.userInteractionEnabled || subview.alpha < 0.01) continue;
        CGPoint subPoint = [self convertPoint:point toView:subview];
        UIView *subHit = [subview hitTest:subPoint withEvent:event];
        if (subHit) return subHit;
    }
    return nil;
}
@end

@implementation DecoratedAppSceneViewController
- (instancetype)initWindowName:(NSString*)windowName bundleId:(NSString*)bundleId dataUUID:(NSString*)dataUUID rootVC:(UIViewController*)rootVC {
    self = [super initWithNibName:nil bundle:nil];
    self.view = [[LCDecoratedWindowView alloc] initWithFrame:self.view.frame];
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
    // mac19 窗口摆正：按 keyWindow safeArea 居中（init 时 superview.center
    // 未布局不准，旧版窗口压桌面时钟/图标）。无 window 用屏幕 bounds。
    UIWindow *kw = self.view.window;
    CGRect safe = kw ? UIEdgeInsetsInsetRect(kw.bounds, kw.safeAreaInsets)
                     : UIScreen.mainScreen.bounds;
    if (safe.size.width < 100) safe = UIScreen.mainScreen.bounds;
    frame.size.width = MIN(frame.size.width, safe.size.width);
    frame.size.height = MIN(frame.size.height, safe.size.height);
    frame.origin = CGPointMake(CGRectGetMidX(safe) - frame.size.width / 2,
                               CGRectGetMidY(safe) - frame.size.height / 2);
    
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
    // mac16：不裁剪根视图，「」标志半露窗外、扇形键溢出都要能显示能点；
    // 客体圆角裁剪改到 appSceneVC.view 自身（下方设置）。
    self.view.layer.masksToBounds = NO;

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

    // 「」边角标志（原 ResizeHandleView 改造）：只随扇形键出现，全屏不出现；
    // 长按 0.36 秒武装后拖动调大小，拖时扇形键收起、放开展开（见 resizeWindow:）。
    UIPanGestureRecognizer *resizeGesture = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(resizeWindow:)];
    resizeGesture.minimumNumberOfTouches = 1;
    resizeGesture.maximumNumberOfTouches = 1;
    self.resizePanGesture = resizeGesture;
    UILongPressGestureRecognizer *markLongPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(markLongPressed:)];
    markLongPress.minimumPressDuration = 0.36;
    markLongPress.delegate = self;
    resizeGesture.delegate = self;
    self.resizeHandle = [[ResizeHandleView alloc] initWithFrame:CGRectMake(0, 0, 34, 34)];
    self.resizeHandle.alpha = 0.0;
    self.resizeHandle.hidden = YES;
    self.resizeHandle.userInteractionEnabled = NO;
    [self.resizeHandle addGestureRecognizer:markLongPress];
    [self.resizeHandle addGestureRecognizer:resizeGesture];
    [self.view addSubview:self.resizeHandle];

    [self setupWindowBarHandle];
    // REV3 A1: 把手常显作逃生口（点按滑出工具栏），不再写死 hidden；
    // 工具栏滑出时把手才藏（updateVerticalConstraints 统一管显隐）。
    self.windowBarHandleView.hidden = NO;
    [self setupFanChrome];
    
    self.view.layer.borderWidth = _isMaximized ? 0.0 : 1.0;
    self.view.layer.borderColor = UIColor.secondarySystemBackgroundColor.CGColor;
    
    [self addChildViewController:_appSceneVC];
    [self.view insertSubview:_appSceneVC.view atIndex:0];
    _appSceneVC.view.translatesAutoresizingMaskIntoConstraints = NO;
    // 圆角裁剪落在客体视图自身，根视图不裁剪（「」/扇形键溢出）。
    _appSceneVC.view.layer.cornerRadius = _isMaximized ? 0 : 10;
    _appSceneVC.view.layer.masksToBounds = YES;

    // 扇形键互斥与点别处回收：别的窗口呼出扇形键时本窗回收；
    // 侧栏管理器在 keyWindow 上装了全局点按，点到扇形键/标志/角区之外发回收通知。
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(fanSummonedByOtherWindow:) name:@"LCFanSummoned" object:nil];
    // REV3 A7: 回前台对账（后台半截动画/扇形键/工具栏状态复位）。
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reconcileAfterBecomeActive) name:UIApplicationDidBecomeActiveNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(fanDismissRequested:) name:@"LCFanDismissRequested" object:nil];
    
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

#pragma mark - 扇形键定版 (mac16)
// 窗口只剩 App 内容：四角斜向内滑呼出扇形三小液态键（关闭/最大/最小，32pt），
// 3 秒无操作自收，点别处/反向斜滑回收；「」标志只随按键出现，长按拖动整页
// 等比调大小（拖时按键收起、放开展开），全屏无标志；顶部隐形条拖动移位。
// 按键显示期间发 LCFanLockChanged，侧栏 Dock 禁用防误触，回收才恢复。
// 持机手：设置 LCHoldingHand（left/right）优先，否则按触摸侧推断并记
// LCHoldingHandInferred；从非持机侧呼出时按键 260ms 后自动跑到持机侧（预览定版）。

- (BOOL)holdingHandIsRight {
    NSString *setting = [NSUserDefaults.lcSharedDefaults stringForKey:@"LCHoldingHand"];
    if ([setting isEqualToString:@"left"]) return NO;
    if ([setting isEqualToString:@"right"]) return YES;
    NSString *inferred = [NSUserDefaults.lcSharedDefaults stringForKey:@"LCHoldingHandInferred"];
    if ([inferred isEqualToString:@"left"]) return NO;
    return YES;
}

- (void)noteTouchSideIsRight:(BOOL)isRight {
    // 没设持机手时，第一次从哪侧呼出就推断哪只手持机，之后不再漂移；
    // 用户在设置里明确选过则以设置为准，推断不覆盖。
    NSString *setting = [NSUserDefaults.lcSharedDefaults stringForKey:@"LCHoldingHand"];
    if (setting.length > 0) return; // mac17: 每次呼出更新推断，不再只记第一次
    [NSUserDefaults.lcSharedDefaults setObject:(isRight ? @"right" : @"left")
                                        forKey:@"LCHoldingHandInferred"];
}

- (UIButton *)makeFanButtonWithSymbol:(NSString *)symbol tint:(UIColor *)tint action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.frame = CGRectMake(0, 0, 32, 32);
    button.layer.cornerRadius = 16;
    button.layer.masksToBounds = NO;
    button.layer.borderWidth = 1;
    button.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.65].CGColor;
    button.layer.shadowColor = UIColor.blackColor.CGColor;
    button.layer.shadowOpacity = 0.35;
    button.layer.shadowRadius = 10;
    button.layer.shadowOffset = CGSizeMake(0, 6);
    // 液态玻璃：毛玻璃垫底 + 彩色半透明罩 + 顶部高光，图标白色压在最上。
    UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:
        [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial]];
    blur.frame = button.bounds;
    blur.layer.cornerRadius = 16;
    blur.layer.masksToBounds = YES;
    blur.userInteractionEnabled = NO;
    [button addSubview:blur];
    UIView *tintView = [[UIView alloc] initWithFrame:button.bounds];
    tintView.backgroundColor = tint;
    tintView.layer.cornerRadius = 16;
    tintView.layer.masksToBounds = YES;
    tintView.userInteractionEnabled = NO;
    [button addSubview:tintView];
    UIView *highlight = [[UIView alloc] initWithFrame:CGRectMake(4, 2, 24, 12)];
    highlight.backgroundColor = [UIColor colorWithWhite:1 alpha:0.35];
    highlight.layer.cornerRadius = 6;
    highlight.userInteractionEnabled = NO;
    [button addSubview:highlight];
    UIImage *image = [UIImage systemImageNamed:symbol];
    UIImageConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightSemibold];
    [button setImage:[image imageWithConfiguration:config] forState:UIControlStateNormal];
    button.tintColor = UIColor.whiteColor;
    button.alpha = 0;
    button.userInteractionEnabled = NO;
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [button addTarget:self action:@selector(fanButtonTouchedDown:) forControlEvents:UIControlEventTouchDown];
    return button;
}

- (void)fanButtonTouchedDown:(UIButton *)sender {
    [self scheduleFanAutoHide];
}

- (void)setupFanChrome {
    self.fanSideIsRight = [self holdingHandIsRight];
    self.fanVertIsBottom = YES;
    self.cornerZoneViews = [NSMutableArray array];

    // 四角斜滑感应区 68x68（预览定版），透明，只认斜向内/反向斜滑。
    for (NSInteger i = 0; i < 4; i++) {
        UIView *zone = [[UIView alloc] initWithFrame:CGRectZero];
        zone.backgroundColor = UIColor.clearColor;
        zone.tag = i; // 0=tl 1=tr 2=bl 3=br
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(cornerZonePanned:)];
        pan.minimumNumberOfTouches = 1;
        pan.maximumNumberOfTouches = 1;
        // REV3 A2/A5: 非斜向不识别（shouldBegin 方向门控放行客体），
        // 且不取消客体触摸，角区不再整块盖住客体点击。
        pan.cancelsTouchesInView = YES; // mac19: 斜滑识别后客体收不到，防客体先赢
        pan.delegate = self;
        [zone addGestureRecognizer:pan];
        [self.view addSubview:zone];
        [self.cornerZoneViews addObject:zone];
    }

    // 顶部隐形条：左右各留 18%，高 26，拖动移位（全屏时不移）。
    UIView *strip = [[UIView alloc] initWithFrame:CGRectZero];
    strip.backgroundColor = UIColor.clearColor;
    UIPanGestureRecognizer *stripPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(topStripPanned:)];
    stripPan.minimumNumberOfTouches = 1;
    stripPan.maximumNumberOfTouches = 1;
    stripPan.cancelsTouchesInView = NO;
    stripPan.delegate = self;
    self.topStripPanGesture = stripPan;
    [strip addGestureRecognizer:stripPan];
    // REV3 A5: 顶部拖条长按武装后才拖移位（扇形键开时免长按），
    // 平时顶部 26pt 点击/滑动全归客体。
    UILongPressGestureRecognizer *stripLongPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(topStripLongPressed:)];
    stripLongPress.minimumPressDuration = 0.28;
    stripLongPress.delegate = self;
    [strip addGestureRecognizer:stripLongPress];
    self.topDragStripView = strip;
    [self.view addSubview:strip];

    LCFanContainerView *fan = [[LCFanContainerView alloc] initWithFrame:CGRectZero];
    fan.backgroundColor = UIColor.clearColor;
    self.fanCloseButton = [self makeFanButtonWithSymbol:@"xmark"
        tint:[UIColor colorWithRed:1.0 green:0.23 blue:0.19 alpha:0.45] action:@selector(fanCloseTapped:)];
    self.fanMaxButton = [self makeFanButtonWithSymbol:@"arrow.up.left.and.arrow.down.right"
        tint:[UIColor colorWithRed:0.20 green:0.78 blue:0.35 alpha:0.45] action:@selector(fanMaxTapped:)];
    self.fanMinButton = [self makeFanButtonWithSymbol:@"minus"
        tint:[UIColor colorWithRed:1.0 green:0.80 blue:0.0 alpha:0.48] action:@selector(fanMinTapped:)];
    // mac19 扇形第 4 键：整容器画中画显式入口（手势坏了按钮兜底）。
    self.fanPiPButton = [self makeFanButtonWithSymbol:@"pip.enter"
        tint:[UIColor colorWithRed:0.35 green:0.45 blue:1.0 alpha:0.48] action:@selector(fanPiPTapped:)];
    [fan addSubview:self.fanCloseButton];
    [fan addSubview:self.fanMaxButton];
    [fan addSubview:self.fanMinButton];
    [fan addSubview:self.fanPiPButton];
    self.fanContainerView = fan;
    [self.view addSubview:fan];
    [self layoutFanChrome];
}

// 扇形键锚点在角内缩 10pt；三键按预览偏移展开：关闭 (4,62)、最大 (45,45)、
// 最小 (62,4)，方向朝窗口内侧。「」标志中心压在角点上，半露窗外。
- (CGPoint)fanAnchorPoint {
    CGSize size = self.view.bounds.size;
    CGFloat x = self.fanSideIsRight ? size.width - 10 : 10;
    CGFloat y = self.fanVertIsBottom ? size.height - 10 : 10;
    return CGPointMake(x, y);
}

- (void)layoutFanChrome {
    if (!self.fanContainerView) return;
    CGSize size = self.view.bounds.size;
    if (size.width < 40 || size.height < 40) return;
    for (UIView *zone in self.cornerZoneViews) {
        BOOL right = (zone.tag == 1 || zone.tag == 3);
        BOOL bottom = (zone.tag >= 2);
        // REV3 A2/A5: 窗内足迹缩到 28x28（不再盖客体四角），感应区向窗外
        // 外延 20pt（最大化安全区内缩时角区落在 bounds 外也摸得到；
        // LCDecoratedWindowView.hitTest 已补查溢出子视图）。
        // mac19 角区扩大到 64（窗内 44+外延 20），斜滑更容易摸到。
        zone.frame = CGRectMake(right ? size.width - 44 : -20,
                                bottom ? size.height - 44 : -20, 64, 64);
    }
    CGFloat stripInset = size.width * 0.18;
    self.topDragStripView.frame = CGRectMake(stripInset, 0, size.width - stripInset * 2, 26);

    CGPoint anchor = [self fanAnchorPoint];
    // 容器覆盖扇形展开范围（锚点向内 110），空白透传只按键吃触摸。
    CGFloat fx = self.fanSideIsRight ? -1 : 1;
    CGFloat fy = self.fanVertIsBottom ? -1 : 1;
    CGRect fanFrame = CGRectMake(MIN(anchor.x, anchor.x + fx * 134),
                                 MIN(anchor.y, anchor.y + fy * 134), 134, 134);
    self.fanContainerView.frame = fanFrame;
    CGPoint localAnchor = CGPointMake(anchor.x - fanFrame.origin.x, anchor.y - fanFrame.origin.y);
    NSArray<UIButton *> *buttons = @[self.fanCloseButton, self.fanMaxButton, self.fanMinButton, self.fanPiPButton];
    CGPoint offsets[4] = {CGPointMake(4, 86), CGPointMake(34, 62), CGPointMake(62, 34), CGPointMake(86, 4)};
    for (NSInteger i = 0; i < 4; i++) {
        UIButton *button = buttons[i];
        CGPoint center = self.fanOpen && !self.fanResizing
            ? CGPointMake(localAnchor.x + fx * offsets[i].x, localAnchor.y + fy * offsets[i].y)
            : localAnchor;
        button.center = center;
    }

    // 「」标志：只随按键出现，全屏无标志。
    BOOL markVisible = self.fanOpen && !self.isMaximized;
    self.resizeHandle.hidden = !markVisible;
    self.resizeHandle.userInteractionEnabled = markVisible;
    if (markVisible) {
        [(ResizeHandleView *)self.resizeHandle setCorner:
            (self.fanVertIsBottom ? (self.fanSideIsRight ? LCResizeCornerBottomRight : LCResizeCornerBottomLeft)
                                  : (self.fanSideIsRight ? LCResizeCornerTopRight : LCResizeCornerTopLeft))];
        self.resizeHandle.center = CGPointMake(self.fanSideIsRight ? size.width : 0,
                                               self.fanVertIsBottom ? size.height : 0);
        self.resizeHandle.alpha = 1;
    }
    // mac19 层级：角区在客体之上、扇形键在角区之上。
    for (UIView *zone in self.cornerZoneViews) [self.view bringSubviewToFront:zone];
    [self.view bringSubviewToFront:self.fanContainerView];
    [self.view bringSubviewToFront:self.resizeHandle];
}

- (void)setFanOpen:(BOOL)open animated:(BOOL)animated {
    if (!self.fanCloseButton) return;
    if (self.fanOpen == open) {
        if (open) [self scheduleFanAutoHide];
        return;
    }
    self.fanOpen = open;
    if (!open) {
        self.fanAutoHideGeneration++;
        self.markArmed = NO;
        [(ResizeHandleView *)self.resizeHandle setArmed:NO];
    }
    // 按键显示期间禁用侧栏 Dock 防误触，回收才恢复（管理器监听此通知）。
    [[NSNotificationCenter defaultCenter] postNotificationName:@"LCFanLockChanged"
        object:self userInfo:@{@"open": @(open)}];
    void (^apply)(void) = ^{
        for (UIButton *button in @[self.fanCloseButton, self.fanMaxButton, self.fanMinButton, self.fanPiPButton]) {
            button.alpha = open ? 1 : 0;
            button.userInteractionEnabled = open && !self.fanResizing;
            button.transform = open ? CGAffineTransformIdentity : CGAffineTransformMakeScale(0.5, 0.5);
        }
        [self layoutFanChrome];
    };
    if (animated) {
        [UIView animateWithDuration:0.38 delay:0 usingSpringWithDamping:0.72 initialSpringVelocity:0.4
                            options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
                         animations:apply completion:nil];
    } else {
        apply();
    }
    if (open) [self scheduleFanAutoHide];
    LCPiPLog(@"fan %@ %@", open ? @"open" : @"closed", self.title);
}

- (void)scheduleFanAutoHide {
    if (!self.fanOpen || self.fanResizing) return;
    NSInteger generation = ++self.fanAutoHideGeneration;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        DecoratedAppSceneViewController *strongSelf = weakSelf;
        if (!strongSelf || generation != strongSelf.fanAutoHideGeneration) return;
        if (!strongSelf.fanOpen || strongSelf.fanResizing) return;
        [strongSelf setFanOpen:NO animated:YES];
    });
}

- (void)summonFanFromRight:(BOOL)fromRight bottom:(BOOL)bottom {
    [self noteTouchSideIsRight:fromRight];
    [self.view.superview bringSubviewToFront:self.view];
    // 别的窗口的扇形键先回收，多窗口共存但按键只出一个。
    [[NSNotificationCenter defaultCenter] postNotificationName:@"LCFanSummoned" object:self];
    self.fanSideIsRight = fromRight;
    self.fanVertIsBottom = bottom;
    [self setFanOpen:YES animated:YES];
    // 感应持机手：从非持机侧呼出，按键自动跑到持机侧（预览 260ms 后迁移）。
    BOOL handRight = [self holdingHandIsRight];
    if (fromRight != handRight) {
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.26 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            DecoratedAppSceneViewController *strongSelf = weakSelf;
            if (!strongSelf || !strongSelf.fanOpen) return;
            strongSelf.fanSideIsRight = handRight;
            [UIView animateWithDuration:0.45 delay:0 usingSpringWithDamping:0.85 initialSpringVelocity:0.3
                                options:UIViewAnimationOptionCurveEaseOut
                             animations:^{ [strongSelf layoutFanChrome]; } completion:nil];
        });
    }
}

- (void)cornerZonePanned:(UIPanGestureRecognizer *)sender {
    if (sender.state == UIGestureRecognizerStateBegan) {
        self.cornerGestureFired = NO;
        return;
    }
    if (sender.state == UIGestureRecognizerStateEnded ||
        sender.state == UIGestureRecognizerStateCancelled ||
        sender.state == UIGestureRecognizerStateFailed) {
        self.cornerGestureFired = NO;
        return;
    }
    if (sender.state != UIGestureRecognizerStateChanged || self.cornerGestureFired) return;
    UIView *zone = sender.view;
    BOOL right = (zone.tag == 1 || zone.tag == 3);
    BOOL bottom = (zone.tag >= 2);
    // REV3 A2: 累计方向判阈——translation 全程不清零，斜滑分量慢慢凑也算；
    // 旧版每帧清零后双向分量永远凑不齐阈值，扇形键呼不出。
    CGPoint translation = [sender translationInView:self.view];
    CGFloat ix = right ? -translation.x : translation.x;
    CGFloat iy = bottom ? -translation.y : translation.y;
    if (ix > 4 && iy > 4 && ix + iy > 12) {
        self.cornerGestureFired = YES;
        if (!self.fanOpen) [self summonFanFromRight:right bottom:bottom];
    } else if (ix < -4 && iy < -4 && ix + iy < -12) {
        self.cornerGestureFired = YES;
        if (self.fanOpen) [self setFanOpen:NO animated:YES];
    }
}

- (void)topStripLongPressed:(UILongPressGestureRecognizer *)sender {
    if (sender.state == UIGestureRecognizerStateBegan) {
        self.topStripArmed = YES;
    } else if (sender.state == UIGestureRecognizerStateEnded ||
               sender.state == UIGestureRecognizerStateCancelled ||
               sender.state == UIGestureRecognizerStateFailed) {
        // 拖移位 pan 还在进行时不提前解除，pan 结束分支负责复位。
        if (self.topStripPanGesture.state != UIGestureRecognizerStateChanged &&
            self.topStripPanGesture.state != UIGestureRecognizerStateBegan) {
            self.topStripArmed = NO;
        }
    }
}

- (void)fanSummonedByOtherWindow:(NSNotification *)note {
    if (note.object != self && self.fanOpen) {
        [self setFanOpen:NO animated:YES];
    }
}

- (void)fanDismissRequested:(NSNotification *)note {
    if (!self.fanOpen || self.fanResizing) return;
    NSValue *pointValue = note.userInfo[@"point"];
    if (!pointValue) {
        [self setFanOpen:NO animated:YES];
        return;
    }
    // 点在扇形键/「」标志/角区上不回收，其余任何位置回收。
    CGPoint windowPoint = pointValue.CGPointValue;
    CGPoint local = [self.view convertPoint:windowPoint fromView:nil];
    for (UIView *keep in @[self.fanContainerView, self.resizeHandle]) {
        CGPoint sub = [self.view convertPoint:local toView:keep];
        if ([keep hitTest:sub withEvent:nil]) return;
    }
    for (UIView *zone in self.cornerZoneViews) {
        if (CGRectContainsPoint(zone.frame, local)) return;
    }
    [self setFanOpen:NO animated:YES];
}

- (void)fanCloseTapped:(UIButton *)sender {
    [self setFanOpen:NO animated:NO];
    [self closeWindow];
}

- (void)fanMaxTapped:(UIButton *)sender {
    [self.view.superview bringSubviewToFront:self.view];
    [self setFanOpen:NO animated:YES];
    [self maximizeWindow];
}

- (void)fanMinTapped:(UIButton *)sender {
    [self setFanOpen:NO animated:NO];
    [self minimizeWindow];
}

- (void)fanPiPTapped:(UIButton *)sender {
    [self setFanOpen:NO animated:NO];
    LCPiPLog(@"fan pip button: startAutoPiP %@", self.title);
    [PiPManager.shared startAutoPiP];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    // 「」标志长按+拖动、顶部拖条长按+拖动允许同时识别，其余互斥。
    if (gestureRecognizer.view == self.resizeHandle &&
        otherGestureRecognizer.view == self.resizeHandle) return YES;
    if (gestureRecognizer.view == self.topDragStripView &&
        otherGestureRecognizer.view == self.topDragStripView) return YES;
    return NO;
}

// REV3 A2/A5 方向门控：角区只认斜向（内滑呼出/外滑回收），非斜向放行
// 客体；顶部拖条只在扇形键开或长按武装后识别；缩放 pan 只在长按武装后。
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if ([self.cornerZoneViews containsObject:gestureRecognizer.view] &&
        [gestureRecognizer isKindOfClass:UIPanGestureRecognizer.class]) {
        // mac19 去 velocity 门控：慢滑也触发，方向由累计位移定夺；
        // 非斜向拖动累计分量凑不齐阈值不会呼出。
        return YES;
    }
    if (gestureRecognizer == self.topStripPanGesture) {
        return self.fanOpen || self.topStripArmed;
    }
    if (gestureRecognizer == self.resizePanGesture) {
        return self.markArmed;
    }
    return YES;
}

- (void)markLongPressed:(UILongPressGestureRecognizer *)sender {
    if (sender.state == UIGestureRecognizerStateBegan) {
        self.markArmed = YES;
        [(ResizeHandleView *)self.resizeHandle setArmed:YES];
        self.resizeStartFrame = self.view.frame;
        self.resizeStartScale = self.scaleRatio > 0.1 ? self.scaleRatio : 1.0;
        [self.resizePanGesture setTranslation:CGPointZero inView:self.view];
        // 拖尺寸期间暂停 3 秒自收，放开后重新计时（见 resizeWindow: 结束分支）。
        self.fanAutoHideGeneration++;
    } else if (sender.state == UIGestureRecognizerStateEnded ||
               sender.state == UIGestureRecognizerStateCancelled) {
        if (!self.fanResizing) {
            self.markArmed = NO;
            [(ResizeHandleView *)self.resizeHandle setArmed:NO];
            [self scheduleFanAutoHide];
        }
    }
}

- (void)topStripPanned:(UIPanGestureRecognizer *)sender {
    if (self.isMaximized) return;
    if (sender.state == UIGestureRecognizerStateBegan) {
        self.moveStripStartCenter = self.view.center;
        [self.view.superview bringSubviewToFront:self.view];
    }
    if (sender.state != UIGestureRecognizerStateChanged &&
        sender.state != UIGestureRecognizerStateEnded) return;
    CGPoint translation = [sender translationInView:self.view.superview];
    CGSize hostSize = self.view.superview.bounds.size;
    CGSize winSize = self.view.bounds.size;
    // 预览钳制：横向至少留 90 可抓回，纵向不钻进状态栏、不沉到底部抓不到。
    CGFloat minX = -winSize.width + 90;
    CGFloat maxX = hostSize.width - 90;
    CGFloat newX = MIN(maxX, MAX(minX, self.moveStripStartCenter.x - winSize.width / 2 + translation.x));
    CGFloat newY = MIN(hostSize.height - 110, MAX(44, self.moveStripStartCenter.y - winSize.height / 2 + translation.y));
    self.view.frame = CGRectMake(newX, newY, winSize.width, winSize.height);
    if (sender.state == UIGestureRecognizerStateEnded ||
        sender.state == UIGestureRecognizerStateCancelled) {
        self.topStripArmed = NO;
        [self updateOriginalFrame];
        [self saveWindowState];
    }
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
    [self setFanOpen:NO animated:NO];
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
    [self setFanOpen:NO animated:NO];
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
    [self setFanOpen:NO animated:NO];
    // 回容器工具栏恢复默认隐藏；作废 PiP 期间的自动隐藏计时。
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
    // mac19 退出 PiP 恢复全量对账：位置钳回 safeArea、扇形/把手复位。
    if (!self.isMaximized && self.view.window) {
        CGRect safe = UIEdgeInsetsInsetRect(self.view.window.bounds,
                                            self.view.window.safeAreaInsets);
        CGRect f = self.view.frame;
        if (f.size.width > 50 && safe.size.width > 100) {
            f.origin.y = MAX(safe.origin.y,
                             MIN(CGRectGetMaxY(safe) - MIN(f.size.height, safe.size.height), f.origin.y));
            self.view.frame = f;
        }
    }
    [self layoutFanChrome];
    [self layoutWindowBarHandle];
    LCPiPLog(@"window restoreAfterPiP reconcile: %@ maximized=%d frame=%@",
             self.title, self.isMaximized, NSStringFromCGRect(self.view.frame));
}

- (void)unminimizeWindowPiP {
    [self setFanOpen:NO animated:NO];
    self.windowBarRevealed = NO;
    self.windowBarAutoHideGeneration++;
    [self updateVerticalConstraints];
    [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        self.view.hidden = NO;
        self.view.alpha = 1;
    } completion:nil];
}

- (void)maximizeWindow {
    [self setFanOpen:NO animated:YES];
    if (self.windowBarRevealed) [self scheduleWindowBarAutoHide];
    void (^updateSettingsBlock)(UIMutableApplicationSceneSettings *settings);
    
    [self.view layoutIfNeeded];
    if (self.isMaximized) {
        updateSettingsBlock = ^(UIMutableApplicationSceneSettings *settings) {
            [self updateWindowedFrameWithSettings:settings];
        };
        CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame, self.view.window.safeAreaInsets);
        CGRect newFrame = [self safeWindowedFrameInMaxFrame:maxFrame];
        // REV3 A6 状态先行落盘再动画：旧版缩小分支标志在 completion 才翻，
        // 动画被打断/后台返回时标志与 frame 对不上，didUpdate 又撑满。
        self.isMaximized = NO;
        [self saveWindowStateWithFrame:newFrame maximized:NO];
        [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
            self.view.frame = newFrame;
            self.view.layer.borderWidth = 1;
            self.appSceneVC.view.layer.cornerRadius = 10;

            [self.appSceneVC updateSettingsWithBlock:updateSettingsBlock];

            [self.view layoutIfNeeded];
        } completion:^(BOOL finished) {
            UIImage *maximizeImage = [UIImage systemImageNamed:@"arrow.up.left.and.arrow.down.right.circle"];
            UIImageConfiguration *maximizeConfig = [UIImageSymbolConfiguration configurationWithPointSize:16.0 weight:UIImageSymbolWeightMedium];
            self.maximizeButton.image = [maximizeImage imageWithConfiguration:maximizeConfig];
        }];
    } else {
        updateSettingsBlock = ^(UIMutableApplicationSceneSettings *settings) {
            [self updateMaximizedFrameWithSettings:settings];
        };
        [self updateOriginalFrame];
        // REV3 A6 状态先行：标志+落盘在动画前完成，动画只负责视觉过渡。
        self.isMaximized = YES;
        {
            CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame, self.view.window.safeAreaInsets);
            [self saveWindowStateWithFrame:maxFrame maximized:YES];
        }
        [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
            [self updateVerticalConstraints];
            
            self.view.layer.borderWidth = 0;
            self.appSceneVC.view.layer.cornerRadius = 0;
            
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
    // mac16 定版：App 被终止（手动关闭/被系统杀/崩溃）一律自动关窗，
    // 不留「App 已被终止」白屏。自动重启语义不变：scheduleRelaunchIfNeeded
    // 内部仍按 LCSkipTerminatedScreen+LCRestartTerminatedApp+非手动三重把关。
    BOOL isManual = _isAppTerminationRequested;
    BOOL reflowRestart = self.isRestartingForReflow;
    [self setFanOpen:NO animated:NO];

    MultitaskDockManager *dock = [MultitaskDockManager shared];
    [dock removeRunningApp:self.dataUUID];

    UIView *hostView = self.view.superview;
    self.view.layer.masksToBounds = NO;
    [UIView transitionWithView:self.view duration:0.4 options:UIViewAnimationOptionTransitionCurlUp animations:^{
        self.view.hidden = YES;
    } completion:^(BOOL b){
        [self.view removeFromSuperview];
        // 关窗后把剩下最靠前的窗口切到前面（最小化的也恢复），不留桌面空等。
        for (UIView *sibling in hostView.subviews.reverseObjectEnumerator) {
            if (sibling == self.view) continue;
            if (![sibling._viewDelegate isKindOfClass:DecoratedAppSceneViewController.class]) continue;
            sibling.hidden = NO;
            sibling.alpha = 1;
            [hostView bringSubviewToFront:sibling];
            break;
        }
    }];

    if (reflowRestart) {
        [MultitaskRelaunchManager relaunchNowWithBundleId:self.appSceneVC.bundleId dataUUID:self.dataUUID];
    } else {
        [MultitaskRelaunchManager scheduleRelaunchIfNeededWithBundleId:self.appSceneVC.bundleId dataUUID:self.dataUUID isManualTermination:isManual];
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
    // 定版：只有长按武装「」后拖动才调大小；窗口锁起始宽高比整页等比缩放，
    // 内容整页 scale 不裁切（拖动中不推 scene frame，客体逻辑尺寸冻结、画面
    // 整体缩放；放开才推一次新 frame）。拖时扇形键收起，放开展开并重新计时。
    if (_isMaximized || !self.markArmed) return;

    if (sender.state == UIGestureRecognizerStateBegan) {
        self.fanResizing = YES;
        [UIView animateWithDuration:0.25 animations:^{
            for (UIButton *button in @[self.fanCloseButton, self.fanMaxButton, self.fanMinButton, self.fanPiPButton]) {
                button.alpha = 0;
                button.userInteractionEnabled = NO;
            }
            [self layoutFanChrome];
        }];
        return;
    }

    if (!self.fanResizing) {
        // 手指先动后长按武装：pan 的 Began 已错过，这里补进入拖尺寸状态，
        // 以当前帧为起点、位移清零，避免武装前的移动量窜进缩放。
        self.fanResizing = YES;
        self.resizeStartFrame = self.view.frame;
        self.resizeStartScale = self.scaleRatio > 0.1 ? self.scaleRatio : 1.0;
        [sender setTranslation:CGPointZero inView:self.view.superview];
        [UIView animateWithDuration:0.25 animations:^{
            for (UIButton *button in @[self.fanCloseButton, self.fanMaxButton, self.fanMinButton, self.fanPiPButton]) {
                button.alpha = 0;
                button.userInteractionEnabled = NO;
            }
            [self layoutFanChrome];
        }];
        return;
    }
    CGRect start = self.resizeStartFrame;
    if (start.size.width < 2 || start.size.height < 2) return;
    CGPoint translation = [sender translationInView:self.view.superview];
    CGFloat dirX = self.fanSideIsRight ? 1 : -1;
    CGFloat dirY = self.fanVertIsBottom ? 1 : -1;
    // 横纵拖动都换算成整页缩放因子取平均，窗口锁起始比例（预览同口径）。
    CGFloat factorX = (start.size.width + dirX * translation.x) / start.size.width;
    CGFloat factorY = (start.size.height + dirY * translation.y) / start.size.height;
    CGFloat factor = (factorX + factorY) / 2;
    CGSize hostSize = self.view.superview.bounds.size;
    CGFloat maxFactor = MIN((hostSize.width - 8) / start.size.width,
                            (hostSize.height - 90) / start.size.height);
    CGFloat minFactor = 150 / start.size.width;
    factor = MIN(MAX(factor, MIN(minFactor, 1.0)), MAX(maxFactor, 0.2));

    CGRect frame;
    frame.size = CGSizeMake(start.size.width * factor, start.size.height * factor);
    // 对角锚定：「」所在角跟着手指走，相对的角不动。
    frame.origin.x = self.fanSideIsRight ? start.origin.x : CGRectGetMaxX(start) - frame.size.width;
    frame.origin.y = self.fanVertIsBottom ? start.origin.y : CGRectGetMaxY(start) - frame.size.height;
    self.view.frame = frame;

    // 内容整页 scale：缩放比随窗口因子同比例变化，居中锚点不跑偏、不裁切。
    CGFloat scale = MIN(2.5, MAX(0.3, self.resizeStartScale * factor));
    if (fabs(scale - self.scaleRatio) > 0.001) {
        self.scaleRatio = scale;
        self.appSceneVC.scaleRatio = scale;
        [self normalizeContentAnchor];
        [self applyContentScale];
    }
    [self.view layoutIfNeeded];

    if (sender.state == UIGestureRecognizerStateEnded ||
        sender.state == UIGestureRecognizerStateCancelled) {
        self.fanResizing = NO;
        self.markArmed = NO;
        [(ResizeHandleView *)self.resizeHandle setArmed:NO];
        [self updateOriginalFrame];
        [self saveWindowState];
        [self.appSceneVC updateFrameWithSettingsBlock:^(UIMutableApplicationSceneSettings *settings) {
            settings.peripheryInsets = UIEdgeInsetsZero;
            settings.safeAreaInsetsPortrait = UIEdgeInsetsZero;
        }];
        [self applyVirtualScreenIfEnabled];
        // 放开扇形键自动展开，3 秒无操作自收重新计时。
        if (self.fanOpen) {
            [UIView animateWithDuration:0.38 delay:0 usingSpringWithDamping:0.72 initialSpringVelocity:0.4
                                options:UIViewAnimationOptionCurveEaseOut
                             animations:^{
                for (UIButton *button in @[self.fanCloseButton, self.fanMaxButton, self.fanMinButton, self.fanPiPButton]) {
                    button.alpha = 1;
                    button.userInteractionEnabled = YES;
                }
                [self layoutFanChrome];
            } completion:nil];
            [self scheduleFanAutoHide];
        }
        BOOL relaunch = [NSUserDefaults.lcSharedDefaults boolForKey:[NSString stringWithFormat:@"LCRestartOnResize.%@", self.dataUUID]];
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
        // REV3 A1: hideWindowBar = autoHideBar && !windowBarRevealed。
        // 旧版 autoHide 时写死隐藏、把手写死 hidden，工具栏滑出也看不见、
        // 没地方关/开。现滑出（revealed）即显示占 44，自动隐藏计时回收；
        // 关掉 LCAutoHideWindowBar 逃生开关时恢复旧口径（dock 折叠+最大化隐藏）。
        BOOL hideWindowBar = autoHideBar ? !self.windowBarRevealed
                                         : (MultitaskDockManager.shared.isCollapsed && self.isMaximized);
        CGFloat navBarHeight = hideWindowBar ? 0 : 44;
        self.navigationBar.alpha = hideWindowBar ? 0 : 1;
        self.navigationBar.hidden = hideWindowBar;
        // 常显小把手逃生口：工具栏藏着时把手露面点按滑出，滑出后把手藏。
        self.windowBarHandleView.hidden = !hideWindowBar;
        if (!self.windowBarHandleView.hidden) {
            [self layoutWindowBarHandle];
        }
        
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
    // REV3 A6: didUpdate 不无条件重设 frame——已是目标帧就别动，
    // 免得动画中途被 didUpdate 拽回撑满/跳变。
    if (!CGRectEqualToRect(self.view.frame, maxFrame)) {
        self.view.frame = maxFrame;
    }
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
    
    // REV3 A6: 窗口化 didUpdate 只推 settings，不无条件把 frame 动画回
    // 保存位（莫名最大化/跳位根源）。仅当前帧无效（过小/整窗跑出宿主）
    // 时才兜底落到安全帧。
    CGRect current = self.view.frame;
    BOOL invalid = current.size.width < 60 || current.size.height < 60 ||
        CGRectGetMaxX(current) < CGRectGetMinX(maxFrame) + 30 ||
        CGRectGetMinX(current) > CGRectGetMaxX(maxFrame) - 30 ||
        CGRectGetMaxY(current) < CGRectGetMinY(maxFrame) + 30 ||
        CGRectGetMinY(current) > CGRectGetMaxY(maxFrame) - 30;
    if (invalid) {
        self.view.frame = [self safeWindowedFrameInMaxFrame:maxFrame];
    }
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
    [self layoutFanChrome];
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
    // mac19 GO Play 横屏排除：不强制虚拟分辨率/方向，原样跟随客体。
    NSString *bidLower = [(self.appSceneVC.bundleId ?: @"") lowercaseString];
    NSString *titleLower = [(self.title ?: @"") lowercaseString];
    if ([bidLower containsString:@"goplay"] || [titleLower containsString:@"go play"]) return;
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
    // REV3 A6: 没挂上 window 时不算恢复完成，viewDidLayoutSubviews 会再调；
    // 旧版 init 时就标记完成，最大化标志改了 frame 没设，didUpdate 见标志撑满。
    if (self.view.window) self.hasRestoredWindowState = YES;
    self.savedWindowState = st;
    CGFloat scale = [st[@"scale"] doubleValue];
    if (scale >= 0.3 && scale <= 2.5) {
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
    // REV3 A6: 标志与 frame 同步落位，不等 didUpdate 推。
    if (maximized && self.view.window) {
        CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame, self.view.window.safeAreaInsets);
        self.view.frame = maxFrame;
        self.view.layer.borderWidth = 0;
        self.appSceneVC.view.layer.cornerRadius = 0;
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
            // mac19 旧高位存档（贴 safeTop 压时钟图标）改垂直居中。
            if (frame.origin.y <= maxFrame.origin.y + 2 &&
                frame.size.height < maxFrame.size.height * 0.92) {
                frame.origin.y = CGRectGetMidY(maxFrame) - frame.size.height / 2;
            }
            self.view.frame = frame;
            self.originalFrame = CGRectMake(x / maxFrame.size.width, y / maxFrame.size.height, frame.size.width, frame.size.height);
            [self updateOriginalFrame];
        }
    }
}

- (void)saveWindowState {
    [self saveWindowStateWithFrame:self.view.frame maximized:self.isMaximized];
}

// REV3 A6: 按目标帧+目标标志落盘（动画开始前调用，状态先行）。
- (void)saveWindowStateWithFrame:(CGRect)frame maximized:(BOOL)maximized {
    if (![self windowStateMemoryEnabled]) return;
    if (!self.view.window || self.dataUUID.length == 0) return;
    CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame, self.view.window.safeAreaInsets);
    if (maxFrame.size.width < 1 || maxFrame.size.height < 1) return;
    // 最大化时 x/y/w/h 存悬浮原帧（originalFrame 归一化原点），
    // 还原缩小才有安全落点；窗口化存目标帧本身。
    CGRect storeFrame = frame;
    if (maximized && self.originalFrame.size.width >= 60 &&
        self.originalFrame.size.height >= 60) {
        storeFrame = CGRectMake(self.originalFrame.origin.x * maxFrame.size.width,
                                self.originalFrame.origin.y * maxFrame.size.height,
                                self.originalFrame.size.width,
                                self.originalFrame.size.height);
    }
    NSDictionary *st = @{
        @"x": @(storeFrame.origin.x / maxFrame.size.width),
        @"y": @(storeFrame.origin.y / maxFrame.size.height),
        @"w": @(storeFrame.size.width),
        @"h": @(storeFrame.size.height),
        @"scale": @(self.scaleRatio),
        @"maximized": @(maximized)
    };
    [NSUserDefaults.lcSharedDefaults setObject:st forKey:[self windowStateKey]];
}

// REV3 A7 回前台对账：后台期间动画被冻结在半截（alpha/transform/hidden
// 对不上）是返回卡死/白屏根源。取消动画、按终值复位、回收扇形键与
// 工具栏、作废自动隐藏计时，再统一刷新约束与扇形布局。
- (void)reconcileAfterBecomeActive {
    [self.view.layer removeAllAnimations];
    [self.navigationBar.layer removeAllAnimations];
    [self.fanContainerView.layer removeAllAnimations];
    for (UIButton *button in @[self.fanCloseButton ?: [UIButton new],
                               self.fanMaxButton ?: [UIButton new],
                               self.fanMinButton ?: [UIButton new],
                               self.fanPiPButton ?: [UIButton new]]) {
        [button.layer removeAllAnimations];
    }
    self.view.transform = CGAffineTransformIdentity;
    if (!self.view.hidden) {
        self.view.alpha = 1;
    }
    self.fanResizing = NO;
    self.markArmed = NO;
    self.topStripArmed = NO;
    self.cornerGestureFired = NO;
    [(ResizeHandleView *)self.resizeHandle setArmed:NO];
    if (self.fanOpen) {
        [self setFanOpen:NO animated:NO];
    }
    self.windowBarRevealed = NO;
    self.windowBarAutoHideGeneration++;
    self.fanAutoHideGeneration++;
    [self updateVerticalConstraints];
    // mac19 后台返回全量对账：非最大化窗口钳回 safeArea，不压时钟不沉底。
    if (!self.isMaximized && !self.view.hidden && self.view.window) {
        CGRect safe = UIEdgeInsetsInsetRect(self.view.window.bounds,
                                            self.view.window.safeAreaInsets);
        CGRect f = self.view.frame;
        if (f.size.width > 50 && f.size.height > 50 && safe.size.width > 100) {
            f.origin.x = MAX(safe.origin.x - MAX(0, f.size.width - 90),
                             MIN(CGRectGetMaxX(safe) - 90, f.origin.x));
            f.origin.y = MAX(safe.origin.y,
                             MIN(CGRectGetMaxY(safe) - MIN(f.size.height, safe.size.height), f.origin.y));
            self.view.frame = f;
        }
    }
    [self layoutFanChrome];
    [self layoutWindowBarHandle];
    LCPiPLog(@"window reconcile after becomeActive: %@ hidden=%d maximized=%d",
             self.title, self.view.hidden, self.isMaximized);
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    @try {
        [NSUserDefaults.lcSharedDefaults removeObserver:self forKeyPath:@"LCMultitaskBottomWindowBar"];
    } @catch (__unused NSException *exception) {
    }
    if (self.fanOpen) {
        [[NSNotificationCenter defaultCenter] postNotificationName:@"LCFanLockChanged"
            object:self userInfo:@{@"open": @NO}];
    }
}

- (void)updateOriginalFrame {
    if(_isMaximized) return;
    CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame, self.view.window.safeAreaInsets);
    // save origin as normalized coordinates
    self.originalFrame = CGRectMake(self.view.frame.origin.x / maxFrame.size.width, self.view.frame.origin.y / maxFrame.size.height, self.view.frame.size.width, self.view.frame.size.height);
}

@end
