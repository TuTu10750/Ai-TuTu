#import "DecoratedAppSceneViewController.h"
#import "ResizeHandleView.h"
#import "LiveContainerSwiftUI-Swift.h"
#import "AppSceneViewController.h"
#import "UIKitPrivate+MultitaskSupport.h"
#import "PiPManager.h"
#import "VirtualWindowsHostView.h"
#import "../../LiveContainer/Localization.h"
#import "utils.h"
#import "../../LiveContainer/LCSharedUtils.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

static NSString *LCPickerBridgePresentingId114 = nil;
@interface DecoratedAppSceneViewController()<UIGestureRecognizerDelegate, UIDocumentPickerDelegate>
@property(nonatomic) NSArray* activatedVerticalConstraints;
@property(nonatomic) NSString* dataUUID;
@property(nonatomic) int pid;
@property(nonatomic) CGRect originalFrame;
@property(nonatomic) UIBarButtonItem *maximizeButton;
@property(nonatomic) bool isAppTerminationRequested;
@property(nonatomic, strong) NSDictionary *savedWindowState;
@property(nonatomic) BOOL hasRestoredWindowState;
// mac30 首帧记忆：init 挂进宿主层之前就把存档 frame 落到 view 上，
// setupDecoratedView 见此标志不再用默认帧覆盖，启动不闪中间位置。
@property(nonatomic) BOOL savedFrameAppliedFirstFrame;
// mac33 restore 时宿主还没挂 window 只能按屏幕 bounds 算(安全区原点
// 缺失, 位置偏一个安全区); 首次 layout 拿到真 window 后按存档重算
// 一次, 在首帧渲染前完成不闪。
@property(nonatomic) BOOL restoredWithFallbackBounds;
@property(nonatomic) BOOL isRestartingForReflow;
@property(nonatomic) CGFloat lastFitScale;
// mac146 文件弹窗几何归一:弹窗在场临时把窗扩到接近原生
// (fit~0.9,真机放大395x859 fit0.898能选/缩小243x529 fit0.553
// 失效实锤),关窗恢复原帧。存档守卫防临时帧污染窗口记忆。
@property(nonatomic) BOOL lcModalGeometryExpanded109;
@property(nonatomic) BOOL lcModalFollowWindow111; // mac146 弹窗期随窗,平时自适应
@property(nonatomic) CGRect lcModalGeometrySavedFrame109;
@property(nonatomic, strong) NSTimer *lcModalGeometryTimer109;
@property(nonatomic, strong) NSString *lcPickerBridgeId114;
@property(nonatomic) CGSize lastVirtualScreenSize;
@property(nonatomic) BOOL vsTransientWriteAllowed;
@property(nonatomic) NSInteger vsTransientGeneration;
@property(nonatomic) CGRect resizeStartFrame;
@property(nonatomic) CGFloat resizeStartScale;
// 窗口只留内容（2026-12-27 定版）：工具栏默认隐藏不占空间，贴边白条
// 把手彻底去掉（不显示、不占位、不截命中，对象保留只为兼容旧引用）；
// 逃生口只剩扇形键（关闭/最大/最小）。windowBarRevealed=工具栏是否滑出。
@property(nonatomic, strong) UIView *windowBarHandleView;
@property(nonatomic) BOOL windowBarRevealed;
@property(nonatomic) NSInteger windowBarAutoHideGeneration;
// mac16 定版扇形键（lc-full-ui-preview.html）：窗口只剩 App 内容，工具栏/把手
// 全隐藏；四角斜向内滑呼出扇形三液态键（关闭/最大/最小，44pt 带图标，
// 无画中画球——PiP 走三指上滑/菜单），3 秒无操作自收，点别处/反向斜滑
// 回收；「」边角标志只随按键出现，长按拖动整页等比调大小（拖时按键
// 收起、放开展开），全屏无标志；顶部隐形条直接拖动移位（免长按武装）。
// 按键显示期间发 LCFanLockChanged 通知，侧栏 Dock 据此禁用防误触。
@property(nonatomic, strong) UIView *fanContainerView;
@property(nonatomic, strong) UIButton *fanCloseButton;
@property(nonatomic, strong) UIButton *fanMaxButton;
@property(nonatomic, strong) UIButton *fanMinButton;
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
// REV3: 角区手势一次触发闩（累计位移判阈，不再每帧清零凑分量）。
// 顶部拖条免武装直接拖（2026-12-27：长按武装版真机拖不动，已废）；
// pan 挂窗口根视图、shouldReceiveTouch 按落点过滤，点按透传客体。
@property(nonatomic) BOOL cornerGestureFired;
@property(nonatomic) NSTimeInterval lcCornerTouchTs146; // mac146 本窗角区 pan 当前触摸时间戳,抑制令牌对账用
@property(nonatomic, strong) UIPanGestureRecognizer *topStripPanGesture;
@property(nonatomic, strong) UILongPressGestureRecognizer *topHandleLongPress;
@property(nonatomic, strong) UILongPressGestureRecognizer *lcBodyFrontGesture83; // mac146 窗身触摸置顶旁听
@property(nonatomic, strong) UIView *topHandleVisualView;
@property(nonatomic) BOOL topDragArmed;
@property(nonatomic) BOOL topHandleEverWorked;
@property(nonatomic) CGPoint topDragStartTouch;
@property(nonatomic) CGSize lastPushedSceneSize;
- (void)saveWindowStateWithFrame:(CGRect)frame maximized:(BOOL)maximized;
- (void)saveWindowState;
- (void)restoreSavedWindowState;
- (NSArray<UIButton *> *)fanButtons;
- (void)resetFanButtonsHidden;
@end

// 窗口根视图：子视图（「」标志半露在窗外、扇形键）允许溢出 bounds 并可点。
// 普通 UIView hitTest 只查 bounds 内，标志露在窗外那半会点不到，这里补查溢出子视图。
@interface LCDecoratedWindowView : UIStackView
@end
@implementation LCDecoratedWindowView
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    // 隐藏窗口（最小化/PiP 藏窗）整窗不截命中，溢出子视图也不例外。
    if (self.hidden || !self.userInteractionEnabled || self.alpha < 0.01) return nil;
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

// 扇形键容器：mac27 识别区域扇形三分区（用户图），无底色。
// 锚点为圆心、朝窗内为扇面，按角度分给关闭/最大/最小，整扇面都可点，
// 不再三键同框叠一起点不到。扇面外透传客体。
@interface LCFanContainerView : UIView
@property(nonatomic) CGPoint sectorAnchor;
@property(nonatomic) CGFloat sectorFX;
@property(nonatomic) CGFloat sectorFY;
@property(nonatomic) CGFloat sectorRadius;
@property(nonatomic) BOOL sectorOpen;
@end
@implementation LCFanContainerView
// mac30 整扇面判定、无底色、只留细线：扇面不填色，只描一条低透明
// 弧线 + 两条分区细线标出三键范围，图标贴角不占窗口面积。
- (void)drawRect:(CGRect)rect {
    if (!self.sectorOpen || self.sectorRadius < 10) return;
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;
    CGFloat r = self.sectorRadius;
    CGPoint a = self.sectorAnchor;
    CGFloat fx = self.sectorFX, fy = self.sectorFY;
    CGContextSetStrokeColorWithColor(ctx,
        [UIColor colorWithWhite:1.0 alpha:0.22].CGColor);
    CGContextSetLineWidth(ctx, 1.0);
    // 弧线（theta 0..90 朝窗内）
    CGContextBeginPath(ctx);
    for (NSInteger i = 0; i <= 24; i++) {
        CGFloat th = (CGFloat)i / 24.0 * M_PI_2;
        CGPoint p = CGPointMake(a.x + fx * r * cos(th), a.y + fy * r * sin(th));
        if (i == 0) CGContextMoveToPoint(ctx, p.x, p.y);
        else CGContextAddLineToPoint(ctx, p.x, p.y);
    }
    CGContextStrokePath(ctx);
    // 两条分区细线（22.5 / 67.5 度，与 hitTest 分区一致）
    for (NSInteger i = 0; i < 2; i++) {
        CGFloat th = (i == 0 ? 22.5 : 67.5) * M_PI / 180.0;
        CGContextBeginPath(ctx);
        CGContextMoveToPoint(ctx, a.x, a.y);
        CGContextAddLineToPoint(ctx, a.x + fx * r * cos(th),
                                     a.y + fy * r * sin(th));
        CGContextStrokePath(ctx);
    }
}
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.sectorOpen && self.subviews.count >= 3) {
        CGFloat ix = self.sectorFX * (point.x - self.sectorAnchor.x);
        CGFloat iy = self.sectorFY * (point.y - self.sectorAnchor.y);
        CGFloat r = hypot(ix, iy);
        if (ix >= -12 && iy >= -12 && r <= self.sectorRadius + 12) {
            CGFloat deg = atan2(MAX(iy, 0), MAX(ix, 0)) * 180.0 / M_PI;
            NSInteger idx = deg > 67.5 ? 0 : (deg > 22.5 ? 1 : 2);
            UIView *button = self.subviews[idx];
            if (!button.hidden && button.userInteractionEnabled && button.alpha >= 0.01) {
                LCPiPLog(@"fan sector hit idx=%ld point=%.0f,%.0f r=%.0f deg=%.0f",
                         (long)idx, point.x, point.y, r, deg);
                return button;
            }
        }
        return nil;
    }
    // mac33 三键小圆点(15pt)判定区外扩: 每键命中框四边外扩 10pt,
    // 重叠时取离圆心最近的键, 小点也好点; 容器外坐标同样认
    // (LCDecoratedWindowView 补查溢出子视图时会把点换算进来)。
    UIView *best = nil;
    CGFloat bestDist = CGFLOAT_MAX;
    for (UIView *subview in self.subviews) {
        if (subview.hidden || !subview.userInteractionEnabled || subview.alpha < 0.01) continue;
        if (CGRectContainsPoint(CGRectInset(subview.frame, -10, -10), point)) {
            CGFloat d = hypot(point.x - CGRectGetMidX(subview.frame),
                              point.y - CGRectGetMidY(subview.frame));
            if (d < bestDist) { bestDist = d; best = subview; }
        }
    }
    return best;
}
@end

@implementation DecoratedAppSceneViewController
- (instancetype)initWindowName:(NSString*)windowName bundleId:(NSString*)bundleId dataUUID:(NSString*)dataUUID rootVC:(UIViewController*)rootVC {
    self = [super initWithNibName:nil bundle:nil];
    self.view = [[LCDecoratedWindowView alloc] initWithFrame:self.view.frame];

    _dataUUID = dataUUID;
    _scaleRatio = 1.0;
    // mac61 初值落定:客体进程在 AppSceneVC init 就启动,会先读 suite
    // 里上一轮的旧虚拟屏(Dokkan 初值229先读3次实锤)。在建客体之前
    // 按存档窗口/scale 把落定逻辑尺寸播种进 suite,首次 query 即终值。
    [self lcSeedVirtualScreenForBundleId:bundleId dataUUID:dataUUID];
    // mac24 默认多任务窗口打开：不读启动最大化存值，视频类也不铺满。
    _isMaximized = NO;
    _appSceneVC = [[AppSceneViewController alloc] initWithBundleId:bundleId dataUUID:dataUUID delegate:self];
    self.title = windowName;
    // mac30 记忆提前：挂进宿主层（可见）之前先 restore，首帧就是存档
    // frame，不再先默认位置闪一帧再被 restore 拽过去。restore 内部
    // hasRestored 去重，setup 期间 layout 触发的二次调用直接 no-op，
    // 日志只发一次（mac29 双发根源：setup 内 layout 一次 + init 一次）。
    [self restoreSavedWindowState];
    // mac33 禁 flexible margins: 宿主层尺寸变化时旧 mask 会按边距比例
    // 拽走 restore 的位置; 调用方 LCUtils 也不再 center 覆盖(见该处)。
    self.view.autoresizingMask = UIViewAutoresizingNone;
    [MultitaskDockManager.shared.windowHostingView addSubview:self.view];
    [rootVC addChildViewController:self];
    [self setupDecoratedView];
    // mac146 几何归一巡查:0.5s看客体弹窗旗,举旗扩窗/降旗恢复。
    __weak typeof(self) weakSelf109 = self;
    _lcModalGeometryTimer109 = [NSTimer
        scheduledTimerWithTimeInterval:0.15 repeats:YES
        block:^(NSTimer *t) { [weakSelf109 lcModalGeometryCheck109]; }];
    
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
    // mac30 首帧记忆：init 已在挂窗前落存档 frame，setup 不再算默认帧
    // 覆盖（旧版默认帧先闪、restore 再拽）。无存档才走下面默认放置。
    BOOL useSavedFirstFrame = self.savedFrameAppliedFirstFrame &&
        self.view.frame.size.width > 50 && self.view.frame.size.height > 50;
    if (useSavedFirstFrame) {
        frame = self.view.frame;
        // mac44 存档frame clamp进safe区:Dokkan存档右边缘456溢出屏440,点中间偏右下
        frame.size.width = MIN(frame.size.width, safe.size.width);
        frame.size.height = MIN(frame.size.height, safe.size.height);
        frame.origin.x = MIN(MAX(frame.origin.x, CGRectGetMinX(safe)), CGRectGetMaxX(safe) - frame.size.width);
        frame.origin.y = MIN(MAX(frame.origin.y, CGRectGetMinY(safe)), CGRectGetMaxY(safe) - frame.size.height);
    }
    // mac28 两窗口小：已有窗口时新窗默认小窗错位叠放，不整屏盖住前窗；
    // 有记忆位置/大小的走上面的存档首帧，记忆优先。
    NSInteger siblingWindows = 0;
    for (UIView *sibling in self.view.superview.subviews) {
        if ([sibling isKindOfClass:LCDecoratedWindowView.class]) siblingWindows++;
    }
    if (!useSavedFirstFrame) {
        if (siblingWindows >= 2 && !isLandscape) {
            frame.size = CGSizeMake(260, 390 + navBarHeight);
        }
        frame.size.width = MIN(frame.size.width, safe.size.width);
        frame.size.height = MIN(frame.size.height, safe.size.height);
        CGFloat cascade = siblingWindows >= 2 ? (siblingWindows - 1) * 24 : 0;
        frame.origin = CGPointMake(CGRectGetMidX(safe) - frame.size.width / 2 + cascade,
                                   CGRectGetMidY(safe) - frame.size.height / 2 + cascade);
        frame.origin.x = MIN(frame.origin.x, CGRectGetMaxX(safe) - frame.size.width);
        frame.origin.y = MIN(frame.origin.y, CGRectGetMaxY(safe) - frame.size.height);
    }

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
    fixedPositionContentView.userInteractionEnabled = NO; // mac32 透明盖子不吞客体点按
    self.contentView.userInteractionEnabled = NO;
    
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
    self.resizeHandle = [[ResizeHandleView alloc] initWithFrame:CGRectMake(0, 0, 44, 44)]; // mac30 边角标志随三键一起往角落缩
    self.resizeHandle.alpha = 0.0;
    self.resizeHandle.hidden = YES;
    self.resizeHandle.userInteractionEnabled = NO;
    [self.resizeHandle addGestureRecognizer:markLongPress];
    [self.resizeHandle addGestureRecognizer:resizeGesture];
    [self.view addSubview:self.resizeHandle];

    [self setupWindowBarHandle];
    // 2026-12-27 定版：白条把手去掉，永不显示（setupWindowBarHandle
    // 已不挂进视图层级），窗口只留内容，逃生口走扇形键。
    self.windowBarHandleView.hidden = YES;
    self.windowBarHandleView.userInteractionEnabled = NO;
    [self setupFanChrome];
    // mac146 窗身点击置顶主路:客体内容是远程 scene 视图,点窗身触摸
    // 不进本 VC touchesBegan(旧 FIXME),只滑边角/把手才置顶实锤。
    // 根视图挂零时长长按旁听:祖先识别器收得到后代(客体视图)落点,
    // cancels/delays 全关+同时识别,客体点按/滚动/拖窗/缩放一概不拦,
    // Began 即提层+探针+证据。扇形键/角区落点同样提层无害。
    if (!self.lcBodyFrontGesture83) {
        UILongPressGestureRecognizer *bodyFront83 =
            [[UILongPressGestureRecognizer alloc] initWithTarget:self
                action:@selector(lcBodyTouchBringToFront83:)];
        bodyFront83.minimumPressDuration = 0;
        bodyFront83.cancelsTouchesInView = NO;
        bodyFront83.delaysTouchesBegan = NO;
        bodyFront83.delaysTouchesEnded = NO;
        bodyFront83.delegate = self;
        bodyFront83.name = @"LCBodyBringToFront83";
        [self.view addGestureRecognizer:bodyFront83];
        self.lcBodyFrontGesture83 = bodyFront83;
    }
    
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
    // 进后台先收扇形键/复位手势并关隐藏面板，返回时不留半截状态压屏。
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(lcDidEnterBackground) name:UIApplicationDidEnterBackgroundNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(fanDismissRequested:) name:@"LCFanDismissRequested" object:nil];
    
    [self updateVerticalConstraints];
    [NSLayoutConstraint activateConstraints:@[
        [_appSceneVC.view.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_appSceneVC.view.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor]
    ]];
    
    
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;

    [defaults addObserver:self forKeyPath:@"LCMultitaskBottomWindowBar" options:NSKeyValueObservingOptionNew context:NULL];
    [self updateOriginalFrame];
    // mac31 app卡启动页: 打开后多次推scene帧+重排, 客体按窗尺寸进首页
    __weak typeof(self) weakSelf2 = self;
    for (NSNumber *d in @[@0.4, @1.2, @2.5]) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(d.doubleValue * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            DecoratedAppSceneViewController *s = weakSelf2;
            if (!s || s.view.hidden) return;
            [s pushSceneFrameForWindowBar];
            [s.appSceneVC.view setNeedsLayout];
            [s.appSceneVC.contentView setNeedsLayout];
            [s.view setNeedsLayout];
        });
    }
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
// mac53 全局自适应(容器多任务设置,所有应用生效):未设=开(换签名重置后
// 默认恢复,不再裁切),明确关才关;单app旧开关仍可单独开。
- (BOOL)globalAdaptiveEnabled {
    id v = [NSUserDefaults.lcSharedDefaults objectForKey:@"LCGlobalAdaptiveScale"];
    return v == nil ? YES : [v boolValue];
}

- (BOOL)scaleWithResizeEnabled {
    if ([self globalAdaptiveEnabled]) return YES;
    NSString *key = [NSString stringWithFormat:@"LCFitOnResize.%@", self.dataUUID];
    return [NSUserDefaults.lcSharedDefaults boolForKey:key];
}

// mac63 四开关绑锁:Fit(scaleWithResizeEnabled)+AspectLock+Virtual
// (applyVirtualScreenIfEnabled)由全局自适应默认全开,单app旧键可
// 单独开;Restart 恢复读键但默认关(mac28 定拖窗不重启,不随全局
// 自适应自动开,明确开 LCGlobalRestartOnResize 或单app键才松手重排)。
- (BOOL)aspectLockEnabled {
    if ([self globalAdaptiveEnabled]) return YES;
    NSString *key = [NSString stringWithFormat:@"LCAspectLockOnResize.%@", self.dataUUID];
    return [NSUserDefaults.lcSharedDefaults boolForKey:key];
}

- (BOOL)restartOnResizeEnabled {
    if ([NSUserDefaults.lcSharedDefaults boolForKey:@"LCGlobalRestartOnResize"]) return YES;
    NSString *key = [NSString stringWithFormat:@"LCRestartOnResize.%@", self.dataUUID];
    return [NSUserDefaults.lcSharedDefaults boolForKey:key];
}

// mac65 Virtual 默认关(旧档案原文:实验、默认关、黑屏就关)。
// 全局自适应只开 Fit+AspectLock,不再连带开 Virtual;只有明确
// 开 LCGlobalVirtualScreen 或单app键才伪造屏幕。mac64 virtual=1
// 把客体塞进260宽逻辑重排叠字实锤,Fit原文"不改App"。
- (BOOL)virtualScreenEnabled {
    if ([NSUserDefaults.lcSharedDefaults boolForKey:@"LCGlobalVirtualScreen"]) return YES;
    NSString *key = [NSString stringWithFormat:@"LCVirtualScreen.%@", self.dataUUID];
    return [NSUserDefaults.lcSharedDefaults boolForKey:key];
}

- (void)normalizeContentAnchor {
    UIView *content = self.appSceneVC.contentView;
    if (!content) return;
    if (fabs(content.layer.anchorPoint.x - 0.5) < 0.01 &&
        fabs(content.layer.anchorPoint.y - 0.5) < 0.01) return;
    // mac62:带transform写frame会反推放大bounds(白窗根),改锚点
    // 只按视觉矩形重算position,bounds/transform一律不动。
    CGFloat sx = fabs(content.transform.a), sy = fabs(content.transform.d);
    if (sx < 0.01) sx = fabs(content.layer.sublayerTransform.m11);
    if (sy < 0.01) sy = fabs(content.layer.sublayerTransform.m22);
    if (sx < 0.01) sx = 1.0;
    if (sy < 0.01) sy = sx;
    CGSize visual = CGSizeMake(content.bounds.size.width * sx,
                               content.bounds.size.height * sy);
    CGPoint oldAnchor = content.layer.anchorPoint;
    CGPoint origin = CGPointMake(content.layer.position.x - visual.width * oldAnchor.x,
                                 content.layer.position.y - visual.height * oldAnchor.y);
    content.layer.anchorPoint = CGPointMake(0.5, 0.5);
    content.layer.position = CGPointMake(origin.x + visual.width * 0.5,
                                         origin.y + visual.height * 0.5);
}

- (BOOL)lcModalFlagFreshForMe111 {
    NSUserDefaults *d111 = NSUserDefaults.lcSharedDefaults;
    NSTimeInterval at111 = [d111 doubleForKey:@"LCGuestModalPicker108At"];
    NSTimeInterval age111 = [NSDate date].timeIntervalSince1970 - at111;
    NSString *flagBundle111 = [d111 stringForKey:@"LCGuestModalPicker109Bundle"];
    NSString *myBundle111 = self.appSceneVC.bundleId ?: @"";
    if ([myBundle111 hasSuffix:@".app"])
        myBundle111 = [myBundle111 substringToIndex:myBundle111.length - 4];
    return at111 > 0 && age111 >= 0 && age111 < 45 &&
        flagBundle111.length && [flagBundle111 isEqualToString:myBundle111];
}
- (void)lcPickerBridgeCheck114 {
    // mac146 A宿主代弹桥:客体文档选择器拦截后写共享请求,宿主在
    // 真实全屏scene代弹系统选择器(形态正可点滑、app窗不被顶),
    // 选中复制进app group写结果,客体合成delegate回调。只认本窗
    // bundle的请求,静态守卫防多窗重复代弹。
    NSUserDefaults *d114 = NSUserDefaults.lcSharedDefaults;
    NSDictionary *req114 = [d114 dictionaryForKey:@"LCPickerBridge146Request"];
    if (!req114) return;
    NSString *reqId114 = req114[@"id"];
    NSString *reqBundle114 = req114[@"bundle"] ?: @"";
    NSTimeInterval age114 = [NSDate date].timeIntervalSince1970 - [req114[@"at"] doubleValue];
    NSString *myBundle114 = self.appSceneVC.bundleId ?: @"";
    if ([myBundle114 hasSuffix:@".app"])
        myBundle114 = [myBundle114 substringToIndex:myBundle114.length - 4];
    if (!reqId114.length || age114 < 0 || age114 > 30 ||
        ![reqBundle114 isEqualToString:myBundle114]) return;
    if (LCPickerBridgePresentingId114) return;
    if ([[d114 stringForKey:@"LCPickerBridge146Ack"] isEqualToString:reqId114]) return;
    UIWindow *win114 = self.view.window;
    if (!win114) return;
    UIViewController *top114 = win114.rootViewController;
    while (top114.presentedViewController)
        top114 = top114.presentedViewController;
    if (!top114) return;
    LCPickerBridgePresentingId114 = reqId114;
    self.lcPickerBridgeId114 = reqId114;
    [d114 setObject:reqId114 forKey:@"LCPickerBridge146Ack"];
    [d114 synchronize];
    UIDocumentPickerViewController *picker114 =
        [[UIDocumentPickerViewController alloc]
            initForOpeningContentTypes:@[UTTypeItem, UTTypeFolder] asCopy:YES];
    picker114.allowsMultipleSelection = [req114[@"multiple"] boolValue];
    picker114.delegate = self;
    picker114.modalPresentationStyle = UIModalPresentationFullScreen;
    LCFerrisEvidence(@"picker-bridge130",
        [NSString stringWithFormat:@"host-present app=%@ id=%@ multiple=%d top=%@",
         self.title, reqId114, picker114.allowsMultipleSelection ? 1 : 0,
         NSStringFromClass(top114.class)]);
    [top114 presentViewController:picker114 animated:YES completion:nil];
}
- (void)lcPickerBridgeFinish114:(NSArray<NSURL *> *)urls cancelled:(BOOL)cancelled {
    NSString *reqId114 = self.lcPickerBridgeId114 ?: @"";
    NSMutableArray<NSString *> *paths114 = [NSMutableArray array];
    if (!cancelled && urls.count) {
        NSURL *group114 = [[NSFileManager defaultManager]
            containerURLForSecurityApplicationGroupIdentifier:LCSharedUtils.appGroupID];
        NSString *dir114 = [[group114.path stringByAppendingPathComponent:@"PickerBridge130"]
            stringByAppendingPathComponent:reqId114];
        [[NSFileManager defaultManager] createDirectoryAtPath:dir114
            withIntermediateDirectories:YES attributes:nil error:nil];
        for (NSURL *url114 in urls) {
            BOOL scoped114 = [url114 startAccessingSecurityScopedResource];
            NSString *dst114 = [dir114 stringByAppendingPathComponent:
                url114.lastPathComponent ?: @"file"];
            NSError *err114 = nil;
            if ([[NSFileManager defaultManager] copyItemAtPath:url114.path
                    toPath:dst114 error:&err114])
                [paths114 addObject:dst114];
            else
                LCFerrisEvidence(@"picker-bridge130",
                    [NSString stringWithFormat:@"host-copy-fail app=%@ id=%@ err=%@",
                     self.title, reqId114, err114.localizedDescription ?: @"-"]);
            if (scoped114) [url114 stopAccessingSecurityScopedResource];
        }
    }
    NSUserDefaults *d114 = NSUserDefaults.lcSharedDefaults;
    [d114 setObject:@{@"id": reqId114, @"cancelled": @(cancelled),
                      @"paths": paths114}
             forKey:@"LCPickerBridge146Result"];
    [d114 synchronize];
    LCFerrisEvidence(@"picker-bridge130",
        [NSString stringWithFormat:@"host-result app=%@ id=%@ cancelled=%d paths=%lu",
         self.title, reqId114, cancelled ? 1 : 0, (unsigned long)paths114.count]);
    self.lcPickerBridgeId114 = nil;
    LCPickerBridgePresentingId114 = nil;
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller
    didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    [self lcPickerBridgeFinish114:urls cancelled:NO];
}
- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
    [self lcPickerBridgeFinish114:@[] cancelled:YES];
}
- (void)lcModalGeometryCheck109 {
    [self lcPickerBridgeCheck114];
    // mac146 选择器跟窗自适应不挤:平时原生逻辑整页fit跟窗;
    // mac111随窗小逻辑(265)让系统选择器按小尺寸重排挤压拥挤
    // 真机实锤。弹窗期临时扩窗到近原生(fit~0.9,mac109扩窗
    // 选择器比例正常实锤)+scene帧=扩后窗口+变换恒等(mac111
    // 小窗可点滑实锤),选择器跟随扩后窗口等比自适应不挤;
    // mac109跳回卡死是降旗误降,实例+代次护栏已治。降旗立即
    // 恢复原帧+原生+fit(客体快速降旗,exit滞后<0.3s目标),
    // 返回不挤。临时帧不落盘(saveWindowState守卫在)。
    if (!self.view.window || self.lcPiPViewportSize.width > 50) return;
    BOOL fresh111 = [self lcModalFlagFreshForMe111] &&
        !self.view.hidden && self.view.alpha >= 0.01;
    if (fresh111 && !self.lcModalFollowWindow111) {
        // mac146 删扩窗:原窗随窗(scene=当前窗口恒等),不顶大窗。
        CGSize win111 = self.view.bounds.size;
        if (win111.width < 50 || win111.height < 50) return;
        self.lcModalFollowWindow111 = YES;
        CGSize follow111 = CGSizeMake(round(win111.width), round(win111.height));
        self.appSceneVC.lcGuestLogicalSize = follow111;
        if (self.appSceneVC.isAppRunning)
            [self.appSceneVC lcPushSceneFrameSize:follow111];
        [self applyContentScale];
        LCFerrisEvidence(@"modal-follow112",
            [NSString stringWithFormat:@"enter app=%@ win=%.0fx%.0f expanded=%d",
             self.title, follow111.width, follow111.height,
             self.lcModalGeometryExpanded109 ? 1 : 0]);
    } else if (!fresh111 && self.lcModalFollowWindow111) {
        self.lcModalFollowWindow111 = NO;
        if (self.lcModalGeometryExpanded109) {
            self.lcModalGeometryExpanded109 = NO;
            self.view.frame = self.lcModalGeometrySavedFrame109;
            [self.view layoutIfNeeded];
        }
        CGSize native111 = [self lcGuestLogicalSizeForWindowSize:self.view.bounds.size
                                                             scale:self.scaleRatio];
        self.appSceneVC.lcGuestLogicalSize = native111;
        if (self.appSceneVC.isAppRunning)
            [self.appSceneVC lcPushSceneFrameSize:native111];
        [self applyContentScale];
        LCFerrisEvidence(@"modal-follow112",
            [NSString stringWithFormat:@"exit app=%@ native=%.0fx%.0f",
             self.title, native111.width, native111.height]);
    }
}

- (void)applyContentScale {
    UIView *content = self.appSceneVC.contentView;
    if (!content) return;
    // mac45 Dokkan坐标根治:客体bounds(312x526)比窗口(268x451)大16-36%,
    // 旧版只按scaleRatio缩放+anchor(0,0)贴左上,画面溢出裁切、点中间落右下。
    // 现恒按fit=min(窗/客体)封顶缩放并居中定位,画面完整进窗,
    // transform与position同口径,触摸反变换落点与画面一致。
    [self normalizeContentAnchor];
    // mac63 canonical重置:逻辑尺寸是唯一真值,bounds被旧轮次
    // 复合放大污染时先原子拉回逻辑尺寸再算fit,GO挤压/白窗
    // 不靠下一轮自愈。横竖交换口径不误伤。
    {
        CGSize logical62 = self.appSceneVC.lcGuestLogicalSize;
        CGSize bounds62 = content.bounds.size;
        if (logical62.width > 50 && logical62.height > 50 &&
            (fabs(bounds62.width - logical62.width) > 2 ||
             fabs(bounds62.height - logical62.height) > 2) &&
            !(fabs(bounds62.width - logical62.height) <= 2 &&
              fabs(bounds62.height - logical62.width) <= 2)) {
            LCPiPLog(@"mac65 probe canonical-reset %@ bounds=%.0fx%.0f -> logical=%.0fx%.0f",
                     self.title, bounds62.width, bounds62.height,
                     logical62.width, logical62.height);
            content.bounds = CGRectMake(0, 0, logical62.width, logical62.height);
        }
    }
    // mac146 变换恒等:非PiP加宽期content bounds=窗口,scale=1,
    // 祖先链无缩放,远程选择器触摸不用复合变换。PiP槽内
    // (lcPiPViewportSize在场或content不在本窗)保留fit。
    if (self.lcModalFollowWindow111 && self.lcPiPViewportSize.width <= 50 &&
        [content isDescendantOfView:self.view]) {
        CGSize win110 = self.appSceneVC.view.bounds.size;
        if (win110.width > 50 && win110.height > 50) {
            if (fabs(content.bounds.size.width - win110.width) > 2 ||
                fabs(content.bounds.size.height - win110.height) > 2)
                content.bounds = CGRectMake(0, 0, win110.width, win110.height);
            content.transform = CGAffineTransformIdentity;
            content.layer.sublayerTransform = CATransform3DIdentity;
            CGPoint anchor110 = content.layer.anchorPoint;
            content.layer.position = CGPointMake(win110.width * anchor110.x,
                                                 win110.height * anchor110.y);
            self.lastFitScale = 1.0;
            return;
        }
    }
    CGFloat user = 1.0; // mac67 老缩放逻辑全去掉:user恒1,内容只跟窗口fit走,随意拖完整自适应
    CGSize appSize = content.bounds.size;
    CGSize viewSize = self.appSceneVC.view.bounds.size;
    CGFloat scale = user;
    if (appSize.width > 2 && appSize.height > 2 && viewSize.width > 2 && viewSize.height > 2) {
        CGFloat fit = MIN(viewSize.width / appSize.width, viewSize.height / appSize.height);
        if (fit > 1.0) fit = 1.0;
        // user<=1时取min(user,fit)完整进窗;user>1是主动放大裁切,尊重user
        // mac53 自适应关(全局+单app都关)才只按user缩放;开则fit完整进窗,
        // 画面与触摸同走content transform/position,点击坐标同步适配。
        // mac61 等比同源:fit 与 user 只乘一次。user<=1 已体现在窗口
        // 尺寸里(客体逻辑=窗口/user),再取 MIN(user,fit) 在瞬态
        // guest=window 时把 rendered 缩到窗口的 user 倍不占满,点击
        // 原点跟画面 rect 对不上(Dokkan 点簇偏左上实锤)。自适应开
        // 且 user<=1 只用 fit,rendered 至少一轴占满窗口居中留白;
        // user>1 是主动放大,fit*user 同源放大,触摸走同一 transform。
        // mac66 唯一scale所有权:resize只改窗口(available rect),fit从
        // canonical guest+当前窗口整代重算;user完整模式钳<=1,只作
        // 窗内缩小系数。旧fit*user(user>1.01)双乘拖大四边切实锤
        // (rendered354x768>window303x661),整段去掉不留放大裁切路。
        scale = fit; // mac67 唯一scale=fit,不乘任何user残留
        // mac57 三链探针(几何链):旧 fit 日志全局静态节流 10s,多窗时
        // 后来客体(如 Blued)整段无记录,证据断层。改按客体节流且
        // fit>=0.99 也记,带 adaptive/rendered/anchor/clips 定层。
        // 只观测,不改 scale/position 计算。
        {
            static NSMutableDictionary<NSString *, NSNumber *> *lastFitByGuest = nil;
            if (!lastFitByGuest) lastFitByGuest = [NSMutableDictionary dictionary];
            NSString *fitKey = [NSString stringWithFormat:@"%@/%d", self.dataUUID ?: @"?", self.appSceneVC.pid];
            CFTimeInterval nowFit = CACurrentMediaTime();
            if (nowFit - lastFitByGuest[fitKey].doubleValue > 10.0) {
                lastFitByGuest[fitKey] = @(nowFit);
                LCPiPLog(@"mac67 probe fit %@ bundle=%@ pid=%d adaptive=%d guest=%.0fx%.0f window=%.0fx%.0f fit=%.3f user=%.3f scale=%.3f rendered=%.0fx%.0f rorigin=%.0f,%.0f anchor=%.2f,%.2f clips=%d hosting=%d",
                         self.title, self.appSceneVC.bundleId ?: @"-", self.appSceneVC.pid,
                         [self scaleWithResizeEnabled],
                         appSize.width, appSize.height,
                         viewSize.width, viewSize.height, fit, user, scale,
                         appSize.width * scale, appSize.height * scale,
                         (viewSize.width - appSize.width * scale) * 0.5,
                         (viewSize.height - appSize.height * scale) * 0.5,
                         content.layer.anchorPoint.x, content.layer.anchorPoint.y,
                         self.appSceneVC.view.clipsToBounds,
                         self.appSceneVC.usesHostingControllerAPI);
                LCPiPLog(@"content fit %@ guest=%.0fx%.0f window=%.0fx%.0f fit=%.3f user=%.3f scale=%.3f (tap map centered)",
                         self.title, appSize.width, appSize.height,
                         viewSize.width, viewSize.height, fit, user, scale);
            }
        }
    }
    if (self.appSceneVC.usesHostingControllerAPI) {
        content.transform = CGAffineTransformMakeScale(scale, scale);
    } else {
        content.layer.sublayerTransform = CATransform3DMakeScale(scale, scale, 1.0);
    }
    if (appSize.width > 2 && viewSize.width > 2) {
        CGPoint anchor = content.layer.anchorPoint;
        CGFloat scaledWidth = appSize.width * scale;
        CGFloat scaledHeight = appSize.height * scale;
        content.layer.position = CGPointMake((viewSize.width - scaledWidth) * 0.5 + scaledWidth * anchor.x,
                                             (viewSize.height - scaledHeight) * 0.5 + scaledHeight * anchor.y);
    }
    self.lastFitScale = scale;
}

- (void)scaleSliderChanged:(_UIPrototypingMenuSlider *)slider {
    self.scaleRatio = 1.0; // mac67 老滑杆逻辑去掉,恒1
    self.appSceneVC.scaleRatio = _scaleRatio;
    [self applyVirtualScreenIfEnabled]; // mac61 scale 变逻辑尺寸同源跟
    [self applyContentScale];
    [self saveWindowState];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.12 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self applyContentScale]; // mac45 滑杆延迟重钉走fit口径不绕过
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
// 白条把手已去掉（2026-12-27），窗口只留内容，逃生口走扇形键。
// 逃生开关 LCAutoHideWindowBar（lcSharedDefaults，缺省开）：明确关掉恢复旧行为
// （工具栏常显，仅 dock 折叠+最大化时隐藏）。麦克风/美颜不在此文件，不受影响。
- (BOOL)windowBarAutoHideEnabled {
    id stored = [NSUserDefaults.lcSharedDefaults objectForKey:@"LCAutoHideWindowBar"];
    return stored == nil ? YES : [stored boolValue];
}

- (BOOL)windowBarIsBottom {
    return [NSUserDefaults.lcSharedDefaults boolForKey:@"LCMultitaskBottomWindowBar"];
}

// 2026-12-27 定版：白条把手去掉——对象保留兼容旧引用，但不挂进视图
// 层级、不显示、不占位、不截命中。窗口只留内容；移位走顶部隐形拖动区，
// 关闭/最大/最小走扇形键。旧把手 tap/pan 入口一并删除。
- (void)setupWindowBarHandle {
    UIView *handle = [[UIView alloc] initWithFrame:CGRectZero];
    handle.hidden = YES;
    handle.userInteractionEnabled = NO;
    handle.backgroundColor = UIColor.clearColor;
    self.windowBarHandleView = handle;
    LCPiPLog(@"window bar handle removed: %@ (content only)", self.title);
}

- (void)layoutWindowBarHandle {
    // 把手已去掉：只确保它永远藏着且不在层级里，不做任何布局占位。
    UIView *handle = self.windowBarHandleView;
    if (!handle) return;
    handle.hidden = YES;
    handle.userInteractionEnabled = NO;
    if (handle.superview) [handle removeFromSuperview];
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
// 窗口只剩 App 内容：四角斜向内滑呼出扇形三液态键（关闭/最大/最小，44pt
// 带图标，无画中画球），3 秒无操作自收，点别处/反向斜滑回收；「」标志
// 只随按键出现，长按拖动整页等比调大小（拖时按键收起、放开展开），
// 全屏无标志；顶部隐形区直接拖动移位。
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

// 扇形键三球统一 44x44（2026-12-27 远程实锤旧版关闭态 transform 缩到
// 16x16、32 子视图被裁成空圆）。关闭态只靠 hidden+alpha+关交互，
// transform 永远 identity，frame/bounds 恒 44，图标完整显示不裁。
- (NSArray<UIButton *> *)fanButtons {
    NSMutableArray<UIButton *> *buttons = [NSMutableArray array];
    if (self.fanCloseButton) [buttons addObject:self.fanCloseButton];
    if (self.fanMinButton) [buttons addObject:self.fanMinButton];
    if (self.fanMaxButton) [buttons addObject:self.fanMaxButton]; // mac31 红黄绿顺序
    return buttons;
}

// mac23 三按键随窗口大小等比缩小：窗宽 360+ 用 44，窗越小球越小（下限 28 保点按）。
- (CGFloat)fanButtonSize {
    // mac33 最新款 MacBook 液态三键: 小圆点恒 15pt, 不随窗宽放大;
    // 点按判定靠容器外扩命中框(见 LCFanContainerView hitTest)。
    return 15;
}
- (void)resetFanButtonsHidden {
    CGFloat bs = [self fanButtonSize];
    for (UIButton *button in [self fanButtons]) {
        [button.layer removeAllAnimations];
        button.transform = CGAffineTransformIdentity;
        button.layer.cornerRadius = bs / 2;
        button.alpha = 0;
        button.hidden = YES;
        button.userInteractionEnabled = NO;
    }
}

- (UIButton *)makeFanButtonWithSymbol:(NSString *)symbol tint:(UIColor *)tint action:(SEL)action {
    // mac33 液态玻璃三键: 半透明红黄绿底 + 白边 + 顶部高光渐变层 +
    // 底部内阴影渐变, 照最新款 MacBook 液态玻璃圆点质感。
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    CGFloat dot = [self fanButtonSize];
    button.frame = CGRectMake(0, 0, dot, dot);
    CGFloat r = 0, g = 0, b = 0, a = 0;
    [tint getRed:&r green:&g blue:&b alpha:&a];
    button.backgroundColor = [UIColor colorWithRed:r green:g blue:b alpha:0.58];
    button.layer.cornerRadius = dot / 2;
    button.layer.borderWidth = 0.8;
    button.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.65].CGColor;
    button.layer.shadowColor = [UIColor colorWithRed:r green:g blue:b alpha:1].CGColor;
    button.layer.shadowOpacity = 0.45;
    button.layer.shadowRadius = 3;
    button.layer.shadowOffset = CGSizeMake(0, 1);
    // 高光层: 上白下透再压一点暗, 随 layoutFanChrome 对齐 bounds。
    CAGradientLayer *glass = [CAGradientLayer layer];
    glass.name = @"lcLiquidGlass";
    glass.colors = @[(id)[UIColor colorWithWhite:1 alpha:0.55].CGColor,
                     (id)[UIColor colorWithWhite:1 alpha:0.08].CGColor,
                     (id)[UIColor colorWithWhite:0 alpha:0.14].CGColor];
    glass.locations = @[@0, @0.45, @1];
    glass.startPoint = CGPointMake(0.5, 0);
    glass.endPoint = CGPointMake(0.5, 1);
    glass.cornerRadius = dot / 2;
    glass.masksToBounds = YES;
    [button.layer insertSublayer:glass atIndex:0];
    UIImage *image = [UIImage systemImageNamed:symbol];
    UIImageConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:7 weight:UIImageSymbolWeightBold];
    [button setImage:[image imageWithConfiguration:config] forState:UIControlStateNormal];
    button.tintColor = [UIColor colorWithWhite:0 alpha:0.45];
    button.imageView.contentMode = UIViewContentModeCenter;
    button.imageView.clipsToBounds = NO;
    button.contentEdgeInsets = UIEdgeInsetsZero;
    button.imageEdgeInsets = UIEdgeInsetsZero;
    button.alpha = 0;
    button.hidden = YES;
    button.userInteractionEnabled = NO;
    // mac28 按下即触发：TouchUpInside 在扇面大判定区+全局回收 tap 下易丢。
    [button addTarget:self action:action forControlEvents:UIControlEventTouchDown];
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
        pan.cancelsTouchesInView = (i >= 2); // mac146 下两角恢复YES只下角斜滑取消,上角NO透传搜索
        pan.delaysTouchesBegan = NO;
        pan.delaysTouchesEnded = NO;
        pan.name = [NSString stringWithFormat:@"LCCornerPan89-%ld", (long)i];
        pan.delegate = self;
        if (i >= 2) { [zone addGestureRecognizer:pan]; } // mac146 下两角pan挂回zone,滑哪个窗哪个出三键
        else { [self.view addGestureRecognizer:pan]; } // mac146 上两角根视图旁听透传
        zone.userInteractionEnabled = (i >= 2); // mac146 回退mac89误伤:下角YES上角NO
        [self.view addSubview:zone];
        [self.cornerZoneViews addObject:zone];
    }

    // 顶部全隐形拖动区（2026-12-27 真能拖版）：strip 只作落点范围标记，
    // 自身不吃触摸（点按透传客体）；pan 挂窗口根视图，shouldReceiveTouch
    // 只收落在顶部条范围内的触摸，免长按武装、免扇形键先开，直接拖移位。
    // 旧版 pan 挂 strip 本体 + 长按武装门控，真机顶部拖无效。
    // mac23 顶部拖真修：旧版 strip 不吃触摸、pan 挂根视图靠落点过滤，
    // 客体/角区先赢真机拖不动。现 strip 本体吃触摸、pan 直接挂 strip，
    // 顶部条就是拖把手（左右留角区，客体顶栏按钮不被盖）。
    // mac25 顶把手新策略：顶部居中小细把手，长按0.5秒识别后自由拖；
    // 把手视觉小而细、明显度低，命中死区别太小（120x40）；手势生效后
    // 隐藏把手视觉，长按拖动判定继续留着。试验版。
    UIView *strip = [[UIView alloc] initWithFrame:CGRectZero];
    strip.backgroundColor = UIColor.clearColor;
    // mac28 把手本体吃触摸：根视图长按坐标系对不上（9条全hit=0），
    // 长按直接挂把手区，落点天然在区内；区宽120-180高48死区别太小。
    strip.userInteractionEnabled = YES;
    UIView *visual = [[UIView alloc] initWithFrame:CGRectMake(52, 24, 56, 3)];
    // mac30 把手贴窗口上边外侧、左右居中、明显度再降(0.04)，长按拖时
    // 稍明显(0.18)。判定区在 layoutFanChrome 里放大到窗外。
    visual.backgroundColor = [UIColor colorWithWhite:0.35 alpha:0.04];
    visual.hidden = NO;
    visual.layer.cornerRadius = 2;
    visual.userInteractionEnabled = NO;
    [strip addSubview:visual];
    self.topHandleVisualView = visual;
    self.topDragStripView = strip;
    [self.view addSubview:strip];
    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc]
        initWithTarget:self action:@selector(topHandleLongPressed:)];
    lp.minimumPressDuration = 0.5;
    lp.allowableMovement = 64;
    lp.cancelsTouchesInView = YES;
    lp.delegate = self;
    // mac28 长按挂把手本体，常驻判定（不是一次性），每次长按都能拖。
    [strip addGestureRecognizer:lp];
    self.topHandleLongPress = lp;
    UIPanGestureRecognizer *stripPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(topStripPanned:)];
    stripPan.minimumNumberOfTouches = 1;
    stripPan.maximumNumberOfTouches = 1;
    stripPan.cancelsTouchesInView = YES;
    stripPan.delegate = self;
    self.topStripPanGesture = stripPan;
    // mac27 stripPan 不再挂载：它 shouldBegin=NO 失败会搅长按触摸序列，长按本体拖已够。
    (void)stripPan;

    LCFanContainerView *fan = [[LCFanContainerView alloc] initWithFrame:CGRectZero];
    fan.backgroundColor = UIColor.clearColor;
    fan.opaque = NO; // mac30 扇面无底色，只描细线
    // 扇形只留三球：关闭 / 最大化 / 最小化（画中画球已去掉，
    // PiP 入口走三指上滑与标题菜单，不占扇形位）。
    self.fanCloseButton = [self makeFanButtonWithSymbol:@"xmark"
        tint:[UIColor colorWithRed:1.0 green:0.16 blue:0.12 alpha:0.98] action:@selector(fanCloseTapped:)];
    self.fanMaxButton = [self makeFanButtonWithSymbol:@"arrow.up.left.and.arrow.down.right"
        tint:[UIColor colorWithRed:0.10 green:0.72 blue:0.28 alpha:0.98] action:@selector(fanMaxTapped:)];
    self.fanMinButton = [self makeFanButtonWithSymbol:@"minus"
        tint:[UIColor colorWithRed:0.95 green:0.62 blue:0.0 alpha:0.98] action:@selector(fanMinTapped:)];
    [fan addSubview:self.fanCloseButton];
    [fan addSubview:self.fanMaxButton];
    [fan addSubview:self.fanMinButton];
    self.fanContainerView = fan;
    [self.view addSubview:fan];
    [self layoutFanChrome];
}

// 扇形键锚点在角内缩 10pt；三键按预览偏移展开：关闭 (4,62)、最大 (45,45)、
// 最小 (62,4)，方向朝窗口内侧。「」标志中心压在角点上，半露窗外。
- (CGPoint)fanAnchorPoint {
    CGSize size = self.view.bounds.size;
    CGFloat x = self.fanSideIsRight ? size.width - 4 : 4; // mac30 锚点贴角
    CGFloat y = self.fanVertIsBottom ? size.height - 4 : 4;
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
        zone.userInteractionEnabled = bottom; // mac146 下角YES上角NO,layout不覆盖
        // mac146 左下时灵时不灵实锤:进区29/29必出,滑不出是起滑擦到
        // 区外(差2-8pt)。下两角只往窗外延20->36,窗内足迹仍28不吃
        // 客体底栏;防误呼靠斜滑阈值ix>2/iy>2/sum>6不变,点按不触发。
        zone.frame = CGRectMake(right ? size.width - 28 : (bottom ? -36 : -20),
                                bottom ? size.height - 28 : -20,
                                bottom ? 64 : 48, bottom ? 64 : 48); // mac34 窗内足迹真缩28,别吃客体底栏
    }
    // 顶部隐形拖动区：左右各留至少 52（避开角区），高 30，全透明不吃触摸，
    // 只作 topStripPanGesture 的落点范围（见 shouldReceiveTouch）。
    // mac30 把手窗口外贴边：判定区整块在窗口上边外侧（y=-34..+6，
    // 只留 6pt 与窗边重叠保连续），宽 160-240、高 40 面积加大好按，
    // 左右居中；视觉细条在窗外 -10 处、alpha 0.04 明显度再降。
    // 溢出命中靠 LCDecoratedWindowView.hitTest 补查子视图 + 宿主层
    // 逐窗 hitTest，窗外那截摸得到；长按拖常驻（lp 挂 strip 本体）。
    // mac33 顶部横条延伸窗口顶部一整条: 判定区与视觉条都随窗口
    // 宽度整条伸缩; 视觉位置/明显度不变(窗上边 -1..2, alpha 0.04)。
    CGFloat handleW = size.width;
    self.topDragStripView.frame = CGRectMake(0, -36, handleW, 40);
    self.topHandleVisualView.frame = CGRectMake(0, 35, handleW, 3);
    self.topHandleVisualView.hidden = NO; // mac29 最大化也留把手视觉(不拖移)
    if (!self.topDragArmed) {
        self.topHandleVisualView.backgroundColor =
            [UIColor colorWithWhite:0.35 alpha:0.04];
    }
    self.topDragStripView.hidden = NO;
    self.topDragStripView.userInteractionEnabled = !self.isMaximized;

    // mac33 三键竖排在窗口外右上角: 红(关)/黄(最小)/绿(最大)自上
    // 而下, 贴窗口右外侧上部; 窗口贴右屏边/最大化放不下时退回窗内
    // 右上角, 不许三键跑出屏幕点不到。呼出逻辑不变(下两角斜滑
    // 依次渐变, 上两角不出)。
    CGFloat dot = [self fanButtonSize], gap = 7;
    CGFloat fanW = dot + 8, fanH = dot * 3 + gap * 2 + 8;
    CGFloat fanX = size.width + 4;
    CGFloat hostW = self.view.superview ? self.view.superview.bounds.size.width : 0;
    if (hostW > 0 && self.view.frame.origin.x + fanX + fanW > hostW - 2) {
        fanX = size.width - fanW - 4;
    }
    CGRect fanFrame = CGRectMake(fanX, 8, fanW, fanH);
    self.fanContainerView.frame = fanFrame;
    NSArray<UIButton *> *buttons = [self fanButtons];
    for (NSInteger i = 0; i < (NSInteger)buttons.count && i < 3; i++) {
        UIButton *button = buttons[i];
        button.frame = CGRectMake(4, 4 + i * (dot + gap), dot, dot);
        button.layer.cornerRadius = dot / 2;
        button.imageEdgeInsets = UIEdgeInsetsZero;
        for (CALayer *sub in button.layer.sublayers) {
            if ([sub.name isEqualToString:@"lcLiquidGlass"]) {
                sub.frame = button.bounds;
                sub.cornerRadius = dot / 2;
            }
        }
    }
    CGPoint localAnchor = CGPointMake(fanW, 0);
    CGFloat fx = -1, fy = 1;
    CGFloat fanExtent = fanW;
    // mac27 扇形分区参数同步给容器 hitTest
    if ([self.fanContainerView isKindOfClass:LCFanContainerView.class]) {
        LCFanContainerView *fc = (LCFanContainerView *)self.fanContainerView;
        fc.sectorAnchor = localAnchor; fc.sectorFX = fx; fc.sectorFY = fy;
        fc.sectorRadius = fanExtent; fc.sectorOpen = NO; // mac31 红黄绿圆点普通命中, 不扇区
        [fc setNeedsDisplay]; // mac30 细线扇面随开合/尺寸重描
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
    // mac28 顶把手在客体之上、扇形键之下（角区扇面优先于把手区）。
    if (!self.isMaximized) [self.view bringSubviewToFront:self.topDragStripView];
    [self.view bringSubviewToFront:self.fanContainerView];
    [self.view bringSubviewToFront:self.resizeHandle];
}

- (void)setFanOpen:(BOOL)open animated:(BOOL)animated {
    if (!self.fanCloseButton) return;
    if (self.fanOpen == open) {
        // 状态已对但球面可能被半截动画弄脏（后台冻结），顺手自愈。
        if (open) {
            for (UIButton *button in [self fanButtons]) {
                button.hidden = NO;
                button.alpha = 1;
                button.transform = CGAffineTransformIdentity;
                button.layer.cornerRadius = [self fanButtonSize] / 2;
                button.userInteractionEnabled = !self.fanResizing;
            }
            [self layoutFanChrome];
            [self scheduleFanAutoHide];
        } else {
            [self resetFanButtonsHidden];
        }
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
    if (open) {
        // 打开前先露面：hidden=NO、尺寸复位 44，动画只动 alpha/位置，
        // 不再用 transform 缩放（旧版缩到 16x16 裁图标）。
        for (UIButton *button in [self fanButtons]) {
            button.hidden = NO;
            button.transform = CGAffineTransformIdentity;
            button.layer.cornerRadius = [self fanButtonSize] / 2;
        }
    }
    void (^apply)(void) = ^{
        for (UIButton *button in [self fanButtons]) {
            button.alpha = open ? 1 : 0;
            button.userInteractionEnabled = open && !self.fanResizing;
            button.transform = CGAffineTransformIdentity;
        }
        [self layoutFanChrome];
    };
    void (^finish)(BOOL) = ^(BOOL finished) {
        // 关闭动画结束才真藏：hidden+alpha0+关交互三重，绝不截命中；
        // 期间被重新打开（fanOpen=YES）则不藏。
        if (!open && !self.fanOpen) [self resetFanButtonsHidden];
    };
    if (animated && open) {
        // mac31 三键依次从小到大渐变出现
        [self layoutFanChrome];
        NSArray<UIButton *> *btns = [self fanButtons];
        for (NSInteger i = 0; i < (NSInteger)btns.count; i++) {
            UIButton *b = btns[i];
            b.alpha = 0; b.transform = CGAffineTransformMakeScale(0.3, 0.3);
            b.userInteractionEnabled = !self.fanResizing;
            [UIView animateWithDuration:0.32 delay:i * 0.09 usingSpringWithDamping:0.65 initialSpringVelocity:0.5
                                options:UIViewAnimationOptionCurveEaseOut
                             animations:^{ b.alpha = 1; b.transform = CGAffineTransformIdentity; }
                             completion:nil];
        }
        finish(YES);
    } else if (animated) {
        [UIView animateWithDuration:0.25 delay:0 options:UIViewAnimationOptionCurveEaseIn
                         animations:apply completion:finish];
    } else {
        apply();
        finish(YES);
    }
    if (open) [self scheduleFanAutoHide];
    LCPiPLog(@"fan %@ %@ buttons=%lu size=%.0fx%.0f", open ? @"open" : @"closed",
             self.title, (unsigned long)[self fanButtons].count, [self fanButtonSize], [self fanButtonSize]);
}

- (void)scheduleFanAutoHide {
    if (!self.fanOpen || self.fanResizing) return;
    // mac146 三键贴边隐藏点才出来:大窗/最大化也不常驻,3秒自动收,
    // 下两角斜滑再呼出。旧大窗常驻三键一直露着盖客体右上角。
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

// mac146 宿主覆盖层三键入口:三键本体仍在本窗层级(动画/布局不
// 动),但命中与呼出判定升到宿主层——被别的客体盖住时宿主预检
// 先认三键、边角仲裁认被盖窗的下两角扇区,呼出即提层。
- (BOOL)lcFanIsOpen146 { return self.fanOpen && !self.fanResizing; }
- (UIView *)lcFanHit146:(CGPoint)pointInHost {
    if (![self lcFanIsOpen146] || !self.fanContainerView) return nil;
    if (!self.view.superview) return nil;
    CGPoint inSelf = [self.view.superview convertPoint:pointInHost toView:self.view];
    CGPoint inFan = [self.view convertPoint:inSelf toView:self.fanContainerView];
    return [self.fanContainerView hitTest:inFan withEvent:nil];
}
- (void)lcSummonFan146FromRight:(BOOL)fromRight bottom:(BOOL)bottom {
    // mac146 去重:候选客体自家 corner-pan 判定松(>2/sum>6),常抢在
    // 宿主 fire(>=16pt)前已开扇;同侧同底已开就不再 summon 一遍
    // (免动画重播/通知重发),异侧已开才走 summon 切边。
    if (self.fanOpen && !self.fanResizing &&
        self.fanSideIsRight == fromRight && self.fanVertIsBottom == bottom) {
        LCPiPLog(@"mac146 probe host-corner summon-dedup app=%@ fromRight=%d bottom=%d fanOpen=1",
                 self.title, fromRight ? 1 : 0, bottom ? 1 : 0);
        return;
    }
    LCPiPLog(@"mac146 probe host-corner summon app=%@ fromRight=%d bottom=%d fanOpen=%d",
             self.title, fromRight ? 1 : 0, bottom ? 1 : 0, self.fanOpen ? 1 : 0);
    [self summonFanFromRight:fromRight bottom:bottom];
}

// mac146 副层抑制令牌:宿主候选成立时武装。mac140 复盘:只压
// 开扇不压滚动,副层 scroll pan 抢走触摸变刷副层;且提层抑制
// 只堵 hitTest/bodyFront 两路,touchesBegan 第三路把副层提了
// 层。本轮宿主 claim(delaysTouchesBegan)扣触摸压滚动,本令牌
// 并行压非候选客体本次触摸的开扇+提层(三条提层路全堵);
// reject 后滚动放行,只是副层扇不迟开(想滑副层先点它提层)。
// 对账靠触摸时间戳:令牌只认同一次触摸,下一次触摸时间戳不同
// 自动失效;4 秒过期兜底防令牌卡死把后续开扇全压死。三层以上
// 叠窗同理:非候选全压,不只压某一层。候选客体自家 pan 不压。
static __weak DecoratedAppSceneViewController *LCFanSuppressCandidate146 = nil;
static NSTimeInterval LCFanSuppressTouchTs146 = 0;
static NSTimeInterval LCFanSuppressArmedAt146 = 0;
+ (void)lcArmFanSuppression146Candidate:(DecoratedAppSceneViewController *)candidate
                       touchTimestamp:(NSTimeInterval)touchTimestamp {
    LCFanSuppressCandidate146 = candidate;
    LCFanSuppressTouchTs146 = touchTimestamp;
    LCFanSuppressArmedAt146 = [NSDate date].timeIntervalSince1970;
}
- (BOOL)lcSuppressed146ForTouchTimestamp:(NSTimeInterval)touchTimestamp {
    DecoratedAppSceneViewController *candidate = LCFanSuppressCandidate146;
    if (!candidate || candidate == self) return NO;
    if (touchTimestamp <= 0 ||
        fabs(touchTimestamp - LCFanSuppressTouchTs146) > 0.001) return NO;
    if ([NSDate date].timeIntervalSince1970 - LCFanSuppressArmedAt146 > 4.0) return NO;
    return YES;
}
- (BOOL)lcFanSuppressed146 {
    return [self lcSuppressed146ForTouchTimestamp:self.lcCornerTouchTs146];
}

- (void)cornerZonePanned:(UIPanGestureRecognizer *)sender {
    // mac146 专项探针:边角三键呼出定层。began/changed(节流)/ended
    // 全记:落点/位移分量/阈值差多少/fanOpen/是否触发,分清手势没
    // 识别、方向门控挡、阈值没凑够、触发了三键没出。
    NSInteger ziProbe92 = [sender.name hasPrefix:@"LCCornerPan89-"]
        ? [[sender.name substringFromIndex:14] integerValue] : -1;
    CGPoint loc92 = [sender locationInView:self.view];
    CGPoint tr92 = [sender translationInView:self.view];
    BOOL right92 = (ziProbe92 == 1 || ziProbe92 == 3);
    BOOL bottom92 = (ziProbe92 >= 2);
    CGFloat ix92 = right92 ? -tr92.x : tr92.x;
    CGFloat iy92 = bottom92 ? -tr92.y : tr92.y;
    static CFTimeInterval lastCornerLog92 = 0;
    if (sender.state != UIGestureRecognizerStateChanged ||
        CACurrentMediaTime() - lastCornerLog92 > 0.25) {
        lastCornerLog92 = CACurrentMediaTime();
        LCPiPLog(@"mac146 probe corner-pan app=%@ zone=%ld state=%ld loc=%.0f,%.0f trans=%.0f,%.0f inward=%.0f,%.0f sum=%.0f fanOpen=%d fired=%d maximized=%d win=%.0fx%.0f",
                 self.title, (long)ziProbe92, (long)sender.state,
                 loc92.x, loc92.y, tr92.x, tr92.y, ix92, iy92, ix92 + iy92,
                 self.fanOpen ? 1 : 0, self.cornerGestureFired ? 1 : 0,
                 self.isMaximized ? 1 : 0,
                 self.view.bounds.size.width, self.view.bounds.size.height);
    }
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
    NSInteger zi89 = [[sender.name substringFromIndex:14] integerValue];
    UIView *zone = (zi89 >= 0 && zi89 < (NSInteger)self.cornerZoneViews.count) ? self.cornerZoneViews[zi89] : sender.view; // mac146 pan挂根视图,zone按名取
    BOOL right = (zone.tag == 1 || zone.tag == 3);
    BOOL bottom = (zone.tag >= 2);
    // REV3 A2: 累计方向判阈——translation 全程不清零，斜滑分量慢慢凑也算；
    // 旧版每帧清零后双向分量永远凑不齐阈值，扇形键呼不出。
    CGPoint translation = [sender translationInView:self.view];
    CGFloat ix = right ? -translation.x : translation.x;
    CGFloat iy = bottom ? -translation.y : translation.y;
    if (ix > 2 && iy > 2 && ix + iy > 6) { // mac146 阈值回>2/sum>6撤销上轮抬阈值
        self.cornerGestureFired = YES;
        if (!self.fanOpen) {
            // mac146 副层开扇抑制:宿主候选成立的同一次触摸,非候选
            // 客体不抢先开错扇;闩已落(cornerGestureFired)本次触摸
            // 后半程不迟开。已开扇(fanOpen)不走这里、不关扇,宿主
            // fire summon 候选时 LCFanSummoned 照旧回收别家扇。
            // 只压开扇:触摸不取消、滚动不延误。探针一次触摸一行。
            if ([self lcFanSuppressed146]) {
                LCPiPLog(@"mac146 probe host-corner fan-suppressed app=%@ candidate=%@ zone=%ld inward=%.0f,%.0f",
                         self.title,
                         LCFanSuppressCandidate146.title ?: @"-",
                         (long)zi89, ix, iy);
            } else {
                [self summonFanFromRight:right bottom:bottom];
            }
        }
    } else if (ix < -2 && iy < -2 && ix + iy < -8) {
        self.cornerGestureFired = YES;
        if (self.fanOpen) [self setFanOpen:NO animated:YES];
    }
}

- (void)fanSummonedByOtherWindow:(NSNotification *)note {
    if (note.object != self && self.fanOpen) {
        [self setFanOpen:NO animated:YES];
    }
}

- (void)fanDismissRequested:(NSNotification *)note {
    if (!self.fanOpen || self.fanResizing) return;
    // mac28 大窗点别处也不隐藏三键（反向滑才收）
    if (self.isMaximized || self.view.bounds.size.width >= 340) return;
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
    LCPiPLog(@"fan tap close %@", self.title);
    [self setFanOpen:NO animated:NO];
    [self closeWindow];
}

- (void)fanMaxTapped:(UIButton *)sender {
    LCPiPLog(@"fan tap maximize %@ wasMaximized=%d", self.title, self.isMaximized);
    [self.view.superview bringSubviewToFront:self.view];
    [self setFanOpen:NO animated:YES];
    [self maximizeWindow];
}

- (void)fanMinTapped:(UIButton *)sender {
    LCPiPLog(@"fan tap minimize %@", self.title);
    [self setFanOpen:NO animated:NO];
    [self minimizeWindow];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    if (gestureRecognizer.view == self.resizeHandle &&
        otherGestureRecognizer.view == self.resizeHandle) return YES;
    // mac22 四角失效：角区斜滑与屏幕边缘 pan/三指 pan 同属 window 级
    // 竞争，旧版互斥时边缘手势先赢、角区被 fail。角区允许与它们同时
    // 识别，斜滑先凑齐阈值呼扇形，扇形锁定随即禁用侧栏。
    if ([gestureRecognizer.name hasPrefix:@"LCCornerPan89-"]) return YES; // mac146 角区旁听与客体同时识别
    if (gestureRecognizer == self.topStripPanGesture) return YES;
    if (gestureRecognizer == self.topHandleLongPress) return YES; // mac27 与客体/三指同时识别
    if (otherGestureRecognizer == self.topHandleLongPress) return YES;
    if (gestureRecognizer == self.lcBodyFrontGesture83 ||
        otherGestureRecognizer == self.lcBodyFrontGesture83) return YES; // mac146 窗身旁听与客体/拖窗同时识别
    return NO;
}
// mac21 顶部拖真生效：顶部条内触摸让客体手势等顶部拖先判，
// 旧版客体滚动先赢、顶部滑半天窗口不动。条外触摸 shouldReceiveTouch 已过滤。
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    // mac22: 旧版写反——返回 YES 是让顶部拖等客体先 fail，客体滚动
    // 先赢顶部拖不动。顶部拖不依赖任何手势失败，直接识别。
    return NO;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldRequireFailureOfGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    return otherGestureRecognizer != self.topStripPanGesture &&
           gestureRecognizer != self.topStripPanGesture ? NO : NO;
}

// 顶部拖动 pan 挂窗口根视图：只收落在顶部隐形条范围内的触摸，
// 其余触摸（点按、客体滚动、扇形键、角区）一律不收、透传原目标。
// 最大化时不收（全屏无移位，顶部全归客体）。
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldReceiveTouch:(UITouch *)touch {
    if (gestureRecognizer == self.lcBodyFrontGesture83) {
        // mac146 文件模态让行:客体选择器举旗新鲜(<45s)时窗身零时长
        // 长按不收触摸,不跟系统远程视图抢;旗过期/降旗自动恢复
        // 点击置顶。只挡这一个全窗旁听,角区三键/顶条拖窗不动。
        NSTimeInterval modalAt108 = [NSUserDefaults.lcSharedDefaults
            doubleForKey:@"LCGuestModalPicker108At"];
        NSTimeInterval modalAge108 =
            [NSDate date].timeIntervalSince1970 - modalAt108;
        if (modalAt108 > 0 && modalAge108 >= 0 && modalAge108 < 45) {
            static NSTimeInterval lastYieldLog108 = 0;
            if ([NSDate date].timeIntervalSince1970 - lastYieldLog108 > 5) {
                lastYieldLog108 = [NSDate date].timeIntervalSince1970;
                LCPiPLog(@"mac146 probe modal-yield bodyFront yielded app=%@",
                         self.title);
                LCFerrisEvidence(@"modal-yield",
                    [NSString stringWithFormat:
                     @"bodyFront yielded app=%@", self.title]);
            }
            return NO;
        }
        // mac146 令牌提层抑制(bodyFront 路):宿主候选成立的同一次
        // 触摸,非候选客体窗身旁听不收触摸,不抢提层。时间戳精准
        // 对账,下一次触摸自动失效,普通点窗身置顶照常。
        if ([self lcSuppressed146ForTouchTimestamp:touch.timestamp]) {
            static NSTimeInterval lastTokenSupLog146 = 0;
            if ([NSDate date].timeIntervalSince1970 - lastTokenSupLog146 > 2) {
                lastTokenSupLog146 = [NSDate date].timeIntervalSince1970;
                CGPoint pt146 = [touch locationInView:self.view.superview];
                LCPiPLog(@"mac146 probe host-corner bodyFront-suppressed app=%@ candidate=%@ point=%.0f,%.0f",
                         self.title,
                         LCFanSuppressCandidate146.title ?: @"-",
                         pt146.x, pt146.y);
            }
            return NO;
        }
        // mac146 角区起手抑制窗身置顶抢层:本窗非最上、落点在最上
        // 客体下两角扩展区(136x136)时,本次触摸不收,免滑最上客体
        // 三键先把本窗提层翻到抖音;触摸照常送客体,普通点窗身置顶
        // 照常。宿主 hitTest 同口径抑制,两条提层路一起堵。
        UIView *host146 = self.view.superview;
        if (host146 && !self.view.hidden && self.view.alpha >= 0.01) {
            UIView *top146 = nil;
            NSUInteger vis146 = 0;
            for (UIView *cand146 in host146.subviews) {
                if (cand146.hidden || cand146.alpha <= 0.01 ||
                    !cand146.userInteractionEnabled ||
                    cand146.bounds.size.width <= 0 ||
                    cand146.bounds.size.height <= 0) continue;
                vis146++;
                top146 = cand146;
            }
            if (top146 && top146 != self.view && vis146 >= 2) {
                CGPoint pt146 = [touch locationInView:host146];
                CGRect tf146 = top146.frame;
                CGRect bl146 = CGRectMake(tf146.origin.x - 72,
                    tf146.origin.y + tf146.size.height - 64, 136, 136);
                CGRect br146 = CGRectMake(tf146.origin.x + tf146.size.width - 64,
                    tf146.origin.y + tf146.size.height - 64, 136, 136);
                if (CGRectContainsPoint(bl146, pt146) ||
                    CGRectContainsPoint(br146, pt146)) {
                    static NSTimeInterval lastSupLog146 = 0;
                    if ([NSDate date].timeIntervalSince1970 - lastSupLog146 > 2) {
                        lastSupLog146 = [NSDate date].timeIntervalSince1970;
                        LCPiPLog(@"mac146 probe host-corner top-priority bodyFront-suppressed app=%@ point=%.0f,%.0f",
                                 self.title, pt146.x, pt146.y);
                    }
                    return NO;
                }
            }
        }
        return !self.view.hidden && self.view.alpha >= 0.01; // mac146 窗身任何落点都旁听
    }
    if ([gestureRecognizer.name hasPrefix:@"LCCornerPan89-"]) {
        NSInteger zi89 = [[gestureRecognizer.name substringFromIndex:14] integerValue];
        if (zi89 < 0 || zi89 >= (NSInteger)self.cornerZoneViews.count) return NO;
        // mac146 记本次角区触摸时间戳:与宿主抑制令牌对账,分清同
        // 一次触摸还是下一次;武装顺序不敏感(令牌在开扇判定查)。
        self.lcCornerTouchTs146 = touch.timestamp;
        CGPoint pt89 = [touch locationInView:self.view];
        BOOL accept92 = CGRectContainsPoint(
            CGRectInset(self.cornerZoneViews[zi89].frame, -36, -36), pt89); // mac146 48区落点稍偏accept=0,感应扩到120
        // mac146 专项探针:边角落点收/拒定层(只记角区附近触摸防刷屏)。
        // 落点在窗角120内却被拒=感应区太小/坐标偏;收了没pan账=手势竞争。
        CGSize bs92 = self.view.bounds.size;
        BOOL nearCorner92 = (pt89.x < 120 || pt89.x > bs92.width - 120) &&
                            (pt89.y < 120 || pt89.y > bs92.height - 120);
        if (nearCorner92) {
            static CFTimeInterval lastCornerTouch92 = 0;
            if (CACurrentMediaTime() - lastCornerTouch92 > 0.3) {
                lastCornerTouch92 = CACurrentMediaTime();
                LCPiPLog(@"mac146 probe corner-touch app=%@ zone=%ld accept=%d pt=%.0f,%.0f zoneFrame=%@ touchView=%@ fanOpen=%d",
                         self.title, (long)zi89, accept92 ? 1 : 0,
                         pt89.x, pt89.y,
                         NSStringFromCGRect(self.cornerZoneViews[zi89].frame),
                         NSStringFromClass(touch.view.class),
                         self.fanOpen ? 1 : 0);
            }
        }
        return accept92;
    }
    if (gestureRecognizer != self.topStripPanGesture &&
        gestureRecognizer != self.topHandleLongPress) return YES;
    if (self.isMaximized || self.view.hidden || self.view.alpha < 0.01) return NO;
    if ([touch.view isKindOfClass:UIButton.class]) return NO;
    // mac28 长按挂把手本体，touch.view 就是把手区，天然命中不再算坐标。
    BOOL hit = (touch.view == self.topDragStripView);
    if (gestureRecognizer == self.topHandleLongPress)
        LCPiPLog(@"window top-handle touch %@ view=%@ strip=%@ hit=%d", self.title,
                 NSStringFromClass(touch.view.class),
                 NSStringFromCGRect(self.topDragStripView.frame), hit);
    return hit;
}

// 方向门控：角区只认斜向（内滑呼出/外滑回收），非斜向放行客体；
// 顶部拖动免武装直接识别（落点已由 shouldReceiveTouch 过滤）；
// 缩放 pan 只在长按武装后。
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if ([gestureRecognizer.name hasPrefix:@"LCCornerPan89-"] &&
        [gestureRecognizer isKindOfClass:UIPanGestureRecognizer.class]) {
        // mac19 去 velocity 门控：慢滑也触发，方向由累计位移定夺；
        // 非斜向拖动累计分量凑不齐阈值不会呼出。
        return YES;
    }
    if (gestureRecognizer == self.topStripPanGesture) {
        return self.topDragArmed && !self.isMaximized && !self.view.hidden;
    }
    if (gestureRecognizer == self.resizePanGesture) {
        return self.markArmed;
    }
    if (gestureRecognizer == self.lcBodyFrontGesture83) return YES; // mac146 不设方向/时长门控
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

// 顶部隐形区直接拖窗口：Began 记起点，Changed/Ended 按累计位移落位，
// Ended/Cancelled/Failed 一律收尾存档（旧版 Cancelled 被早退吞掉）。
- (void)topHandleLongPressed:(UILongPressGestureRecognizer *)sender {
    if (sender.state == UIGestureRecognizerStateBegan) {
        self.topDragArmed = YES;
        self.topHandleEverWorked = YES;
        self.topHandleVisualView.hidden = NO;
        self.topHandleVisualView.backgroundColor =
            [UIColor colorWithWhite:0.35 alpha:0.18]; // mac30 长按拖时稍明显(明显度再降)
        self.moveStripStartCenter = self.view.center;
        self.topDragStartTouch = [sender locationInView:self.view.superview];
        [self.topStripPanGesture setTranslation:CGPointZero inView:self.view.superview];
        [self.view.superview bringSubviewToFront:self.view];
        UIImpactFeedbackGenerator *haptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        [haptic impactOccurred];
        LCPiPLog(@"window top-handle long-press armed %@ frame=%@", self.title, NSStringFromCGRect(self.view.frame));
    } else if (sender.state == UIGestureRecognizerStateChanged && self.topDragArmed) {
        // mac26 长按本体直接拖（pan 在长按触发前已 fail 是一次性的根）：
        // 每次长按该区域都能拖，把手视觉常隐。
        CGPoint touch = [sender locationInView:self.view.superview];
        CGPoint translation = CGPointMake(touch.x - self.topDragStartTouch.x,
                                          touch.y - self.topDragStartTouch.y);
        CGSize hostSize = self.view.superview.bounds.size;
        CGSize winSize = self.view.bounds.size;
        CGFloat minX = -winSize.width + 90;
        CGFloat maxX = MAX(minX, hostSize.width - 90);
        CGFloat minY = 44;
        CGFloat maxY = MAX(minY, hostSize.height - 110);
        CGFloat newX = MIN(maxX, MAX(minX, self.moveStripStartCenter.x - winSize.width / 2 + translation.x));
        CGFloat newY = MIN(maxY, MAX(minY, self.moveStripStartCenter.y - winSize.height / 2 + translation.y));
        self.view.frame = CGRectMake(newX, newY, winSize.width, winSize.height);
    } else if (sender.state == UIGestureRecognizerStateEnded ||
               sender.state == UIGestureRecognizerStateCancelled ||
               sender.state == UIGestureRecognizerStateFailed) {
        if (self.topDragArmed) {
            [self updateOriginalFrame];
            [self saveWindowState]; // mac26 拖完存位置
        }
        self.topHandleVisualView.hidden = NO;
        self.topHandleVisualView.backgroundColor =
            [UIColor colorWithWhite:0.35 alpha:0.04]; // 回极低明显度，常驻判定一直生效
        self.topDragArmed = NO;
    }
}
- (void)topStripPanned:(UIPanGestureRecognizer *)sender {
    if (!self.topDragArmed) return; // mac25 长按0.5秒武装后才拖
    if (self.isMaximized || !self.view.superview) return;
    if (sender.state == UIGestureRecognizerStateBegan) {
        self.moveStripStartCenter = self.view.center;
        [self.view.superview bringSubviewToFront:self.view];
        LCPiPLog(@"window top-drag began %@ frame=%@", self.title,
                 NSStringFromCGRect(self.view.frame));
        return;
    }
    if (sender.state == UIGestureRecognizerStateChanged ||
        sender.state == UIGestureRecognizerStateEnded) {
        CGPoint translation = [sender translationInView:self.view.superview];
        if (hypot(translation.x, translation.y) > 4) self.topHandleEverWorked = YES;
        CGSize hostSize = self.view.superview.bounds.size;
        CGSize winSize = self.view.bounds.size;
        // 预览钳制：横向至少留 90 可抓回，纵向不钻进状态栏、不沉到底部抓不到。
        CGFloat minX = -winSize.width + 90;
        CGFloat maxX = MAX(minX, hostSize.width - 90);
        CGFloat minY = 44;
        CGFloat maxY = MAX(minY, hostSize.height - 110);
        CGFloat newX = MIN(maxX, MAX(minX, self.moveStripStartCenter.x - winSize.width / 2 + translation.x));
        CGFloat newY = MIN(maxY, MAX(minY, self.moveStripStartCenter.y - winSize.height / 2 + translation.y));
        self.view.frame = CGRectMake(newX, newY, winSize.width, winSize.height);
    }
    if (sender.state == UIGestureRecognizerStateEnded ||
        sender.state == UIGestureRecognizerStateCancelled ||
        sender.state == UIGestureRecognizerStateFailed) {
        [self updateOriginalFrame];
        [self saveWindowState];
        LCPiPLog(@"window top-drag ended %@ state=%ld frame=%@", self.title,
                 (long)sender.state, NSStringFromCGRect(self.view.frame));
    }
}

// 工具栏显隐改变客体可用高度：窗口化时 updateVerticalConstraints 不推 scene
// settings，这里补推（最大化已在 updateVerticalConstraints 内推，不重复）。
// 高度按目标状态算（显 44 / 隐 0），不等动画结束，避免客体底栏被压住。
- (void)pushSceneFrameForWindowBar {
    // mac29 最大化也推scene frame（旧版最大化早退，客体按小窗布局白板/卡住）
    if (!self.appSceneVC.isAppRunning) return;
    CGFloat navBarHeight = ([self windowBarAutoHideEnabled] && !self.windowBarRevealed) ? 0 : 44;
    [self.view setNeedsLayout];
    [self.appSceneVC.view setNeedsLayout];
    [self.appSceneVC.contentView setNeedsLayout];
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
    [self saveWindowState]; // mac26 上次关闭位置下次同位置打开
    _isAppTerminationRequested = true;
    if([_appSceneVC isAppRunning]) {
        [_appSceneVC terminate];
    } else {
        [self appSceneVCAppDidExit:self.appSceneVC];
    }
}

- (void)minimizeWindow {
    [self saveWindowState];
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
    // mac62 restore原子重置:先bounds=逻辑尺寸+transform清零+
    // anchor归一,再推scene+fit一次。旧版带着PiP槽scale推
    // frame,bounds逐轮复合放大(GO1500/Dokkan2051白窗)。
    {
        UIView *content62 = self.appSceneVC.contentView;
        CGSize logical62 = self.appSceneVC.lcGuestLogicalSize;
        if (content62 && logical62.width > 50 && logical62.height > 50) {
            LCPiPLog(@"mac65 probe restore-reset %@ bounds=%.0fx%.0f transform=%.3f -> logical=%.0fx%.0f",
                     self.title, content62.bounds.size.width,
                     content62.bounds.size.height, content62.transform.a,
                     logical62.width, logical62.height);
            content62.transform = CGAffineTransformIdentity;
            content62.layer.sublayerTransform = CATransform3DIdentity;
            content62.bounds = CGRectMake(0, 0, logical62.width, logical62.height);
            content62.layer.anchorPoint = CGPointMake(0.5, 0.5);
        }
    }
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
    [self applyContentScale]; // mac35 返回不缩小:恢复后按终值重钉content缩放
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
            self.view.frame = newFrame;
            [self.view layoutIfNeeded];
            [self pushSceneFrameForWindowBar];
            [self layoutFanChrome];
            [self setFanOpen:YES animated:YES]; // 缩小后三键入口保留
            LCPiPLog(@"window unmaximized %@ frame=%@ maximized=%d",
                     self.title, NSStringFromCGRect(self.view.frame), self.isMaximized);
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
        // mac29 最大化真铺满：frame直接设maxFrame，不再只靠settings回调撑
        // （mac28 maximized=1 frame仍256x419实锤）。window缺失退superview。
        CGRect maxFrame = self.view.window
            ? UIEdgeInsetsInsetRect(self.view.window.frame, self.view.window.safeAreaInsets)
            : self.view.superview.bounds;
        [self saveWindowStateWithFrame:maxFrame maximized:YES];
        [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
            self.view.frame = maxFrame;
            [self updateVerticalConstraints];
            self.view.layer.borderWidth = 0;
            self.appSceneVC.view.layer.cornerRadius = 0;
            [self.appSceneVC updateSettingsWithBlock:updateSettingsBlock];
            [self.view layoutIfNeeded];
        } completion:^(BOOL finished) {
            self.view.frame = maxFrame; // 状态与frame一致兜底
            [self.view layoutIfNeeded];
            [self pushSceneFrameForWindowBar]; // 客体按新尺寸重排重绘不白板
            [self layoutFanChrome];
            [self setFanOpen:YES animated:YES]; // mac29 最大化保留三键返回缩小入口
            LCPiPLog(@"window maximized %@ frame=%@ maximized=%d fanOpen=%d",
                     self.title, NSStringFromCGRect(self.view.frame),
                     self.isMaximized, self.fanOpen);
            UIImage *restoreImage = [UIImage systemImageNamed:@"arrow.down.right.and.arrow.up.left.circle"];
            UIImageConfiguration *restoreConfig = [UIImageSymbolConfiguration configurationWithPointSize:16.0 weight:UIImageSymbolWeightMedium];
            self.maximizeButton.image = [restoreImage imageWithConfiguration:restoreConfig];
        }];
    }
}

- (void)appSceneVCAppDidExit:(AppSceneViewController*)vc {
    [self.lcModalGeometryTimer109 invalidate]; // mac146 关窗停巡查
    self.lcModalGeometryTimer109 = nil;
    [self saveWindowState]; // mac29 关闭即存位置+大小，重开原样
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
    [self applyVirtualScreenIfEnabled]; // mac61 激活前逻辑尺寸先落定
    // Set up initial settings such as frame, safe area, etc
    [self appSceneVC:vc didUpdateFromSettings:vc.presenter.scene.settings.mutableCopy transitionContext:nil lifecycleActionType:0];
}

- (void)appSceneVC:(AppSceneViewController*)vc didUpdateFromSettings:(UIMutableApplicationSceneSettings *)baseSettings transitionContext:(id)newContext lifecycleActionType:(uint32_t)actionType {
    [self.appSceneVC updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *settings) {
        settings.userInterfaceStyle = baseSettings.userInterfaceStyle;
        settings.interfaceOrientation = baseSettings.interfaceOrientation;
        settings.deviceOrientation = baseSettings.deviceOrientation;
        settings.foreground = ![NSUserDefaults.lcSharedDefaults boolForKey:@"LCAudioDefocus133"]; // mac146 失焦真后台,不强钉
        
        if(self.isMaximized) {
            [self updateMaximizedFrameWithSettings:settings];
        } else {
            [self updateWindowedFrameWithSettings:settings];
        }
        CGFloat navH = ([self windowBarAutoHideEnabled] && !self.windowBarRevealed) ? 0 : 44; // mac35 统一口径不读动画中frame高
        CGRect newFrame = CGRectMake(0, 0, self.view.bounds.size.width, self.view.bounds.size.height - navH/MAX(0.1,self.scaleRatio));
        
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
            for (UIButton *button in [self fanButtons]) {
                button.alpha = 0;
                button.userInteractionEnabled = NO;
                button.transform = CGAffineTransformIdentity;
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
            for (UIButton *button in [self fanButtons]) {
                button.alpha = 0;
                button.userInteractionEnabled = NO;
                button.transform = CGAffineTransformIdentity;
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
    CGFloat minFactor = 84 / start.size.width; // mac53 缩更小:最小窗宽150->84
    factor = MIN(MAX(factor, MIN(minFactor, 1.0)), MAX(maxFactor, 0.2));

    CGRect frame;
    if ([self aspectLockEnabled]) {
        // AspectLock:窗口锁起始比例两轴同缩,内容绑锁整页跟随不留边。
        frame.size = CGSizeMake(start.size.width * factor, start.size.height * factor);
    } else {
        frame.size = CGSizeMake(MAX(84, start.size.width + dirX * translation.x),
                                MAX(84, start.size.height + dirY * translation.y));
        factor = frame.size.width / start.size.width;
    }
    // 对角锚定：「」所在角跟着手指走，相对的角不动。
    frame.origin.x = self.fanSideIsRight ? start.origin.x : CGRectGetMaxX(start) - frame.size.width;
    frame.origin.y = self.fanVertIsBottom ? start.origin.y : CGRectGetMaxY(start) - frame.size.height;
    self.view.frame = frame;

    // mac66 resize只改窗口frame(available rect),绝不写scaleRatio:
    // 旧版frame放大一份+scaleRatio再乘factor,applyContentScale里
    // fit(含新窗口)*user(>1)双乘,rendered成窗口user倍四边切。
    // 现拖窗只触发fit整代重算,内容完整自适应不裁切。
    [self normalizeContentAnchor];
    [self applyContentScale];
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
                for (UIButton *button in [self fanButtons]) {
                    button.hidden = NO;
                    button.alpha = 1;
                    button.userInteractionEnabled = YES;
                    button.transform = CGAffineTransformIdentity;
                    button.layer.cornerRadius = [self fanButtonSize] / 2; // mac33 小圆点
                }
                [self layoutFanChrome];
            } completion:nil];
            [self scheduleFanAutoHide];
        }
        // mac63 Restart 恢复读键:默认关(mac28 定),明确开才松手重启重排。
        BOOL relaunch = [self restartOnResizeEnabled];
        LCPiPLog(@"mac67 probe four-toggle %@ fit=%d aspect=%d virtual=%d restart=%d frame=%@ scale=%.3f",
                 self.title, [self scaleWithResizeEnabled], [self aspectLockEnabled],
                 [self virtualScreenEnabled], relaunch,
                 NSStringFromCGRect(self.view.frame), self.scaleRatio);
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
    // mac146 令牌提层抑制(touchesBegan 第三路):mac140 账面实锤
    // 候选成功同一次触摸副层经此路被提层,后面候选直接变副层。
    // 宿主 shouldReceiveTouch 先武装令牌,这里按触摸时间戳对账,
    // 非候选客体本次触摸不提层;普通触摸时间戳不同照常提层。
    UITouch *touch146 = touches.anyObject;
    if ([self lcSuppressed146ForTouchTimestamp:touch146.timestamp]) {
        CGPoint pt146 = [touch146 locationInView:self.view.superview];
        LCPiPLog(@"mac146 probe host-corner touchesBegan-raise-suppressed app=%@ candidate=%@ point=%.0f,%.0f",
                 self.title,
                 LCFanSuppressCandidate146.title ?: @"-",
                 pt146.x, pt146.y);
        return;
    }
    [self lcRaiseWindow83:@"touchesBegan" point:[touch146 locationInView:self.view.superview]];
}

// mac146 提层唯一口径:已是最上可见窗不重复提/不刷账,真提层才探针+证据。
- (void)lcRaiseWindow83:(NSString *)via point:(CGPoint)point {
    UIView *host83 = self.view.superview;
    if (!host83 || self.view.hidden || self.view.alpha < 0.01) return;
    UIView *top83 = nil;
    for (UIView *cand83 in host83.subviews.reverseObjectEnumerator) {
        if (!cand83.hidden && cand83.alpha > 0.01 &&
            cand83.userInteractionEnabled &&
            cand83.bounds.size.width > 0 && cand83.bounds.size.height > 0) {
            top83 = cand83; break;
        }
    }
    // mac146 专项探针:置顶提层/不提层都记账,分清窗内点没触发、
    // 触发了但已最上、触发了真提层。via分body-touch/touchesBegan。
    CGPoint local92 = [self.view convertPoint:point fromView:host83];
    BOOL inside92 = CGRectContainsPoint(self.view.bounds, local92);
    LCPiPLog(@"mac146 probe click-front raise via=%@ app=%@ uuid=%@ point=%.0f,%.0f local=%.0f,%.0f zone=%@ alreadyTop=%d",
             via, self.title, self.dataUUID, point.x, point.y,
             local92.x, local92.y,
             inside92 ? @"inside" : (local92.y < 0 ? @"top-strip" : @"overflow"),
             top83 == self.view ? 1 : 0);
    if (top83 == self.view) return;
    [host83 bringSubviewToFront:self.view];
    LCPiPLog(@"mac146 probe bring-to-front body via=%@ app=%@ uuid=%@ point=%.0f,%.0f",
             via, self.title, self.dataUUID, point.x, point.y);
    LCFerrisEvidence(@"bring-to-front",
        [NSString stringWithFormat:@"via=%@ app=%@ uuid=%@ point=%.0f,%.0f",
         via, self.title ?: @"-", self.dataUUID ?: @"-", point.x, point.y]);
}

- (void)lcBodyTouchBringToFront83:(UILongPressGestureRecognizer *)sender {
    if (sender.state != UIGestureRecognizerStateBegan) return;
    // mac146 抖音搜索点了没跳转:点窗身先把客体scene钉回前台
    // (失活态客体吞导航/暂停视频),再提层。pin内部查fg/deact,
    // 已前台零开销不搅触摸。
    [self.appSceneVC lcAssertForegroundPinned:@"host-touch"];
    [self lcRaiseWindow83:@"body-touch"
                    point:[sender locationInView:self.view.superview]];
}

- (void)updateVerticalConstraints {
    [self.view layoutIfNeeded];
    [UIView animateWithDuration:0.3 animations:^{
        BOOL bottomWindowBar = [NSUserDefaults.lcSharedDefaults boolForKey:@"LCMultitaskBottomWindowBar"];
        // 隐藏式工具栏：默认隐藏（高度 0 不占空间），滑出后才占 44；
        // 关掉 LCAutoHideWindowBar 时恢复旧口径（dock 折叠+最大化才隐藏）。
        BOOL autoHideBar = [self windowBarAutoHideEnabled];
        // hideWindowBar = autoHideBar && !windowBarRevealed；工具栏滑出
        // （revealed）才显示占 44，自动隐藏计时回收；关掉
        // LCAutoHideWindowBar 逃生开关时恢复旧口径（dock 折叠+最大化隐藏）。
        BOOL hideWindowBar = autoHideBar ? !self.windowBarRevealed
                                         : (MultitaskDockManager.shared.isCollapsed && self.isMaximized);
        CGFloat navBarHeight = hideWindowBar ? 0 : 44;
        self.navigationBar.alpha = hideWindowBar ? 0 : 1;
        self.navigationBar.hidden = hideWindowBar;
        // 白条把手已去掉（2026-12-27）：任何状态都不显示、不占位。
        [self layoutWindowBarHandle];
        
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
        [self restoreSavedWindowState]; // mac32 不预置闩
    }
    // mac33 首帧存档是用屏幕 bounds 算的: 拿到真 window 安全区后按
    // 存档重算一次落位(layout 在渲染前, 不闪中间/不偏安全区)。
    if (self.restoredWithFallbackBounds && self.view.window &&
        self.savedFrameAppliedFirstFrame && self.savedWindowState && !self.isMaximized) {
        self.restoredWithFallbackBounds = NO;
        NSDictionary *st = self.savedWindowState;
        CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame,
                                                self.view.window.safeAreaInsets);
        CGFloat w = [st[@"w"] doubleValue], h = [st[@"h"] doubleValue];
        if (w > 50 && h > 50 && maxFrame.size.width > 100) {
            CGRect frame = CGRectMake(maxFrame.origin.x + [st[@"x"] doubleValue] * maxFrame.size.width,
                                      maxFrame.origin.y + [st[@"y"] doubleValue] * maxFrame.size.height,
                                      MIN(w, maxFrame.size.width), MIN(h, maxFrame.size.height));
            frame.origin.x = MAX(maxFrame.origin.x,
                                 MIN(CGRectGetMaxX(maxFrame) - frame.size.width, frame.origin.x));
            frame.origin.y = MAX(maxFrame.origin.y,
                                 MIN(CGRectGetMaxY(maxFrame) - frame.size.height, frame.origin.y));
            self.view.frame = frame;
            [self updateOriginalFrame];
            LCPiPLog(@"window memory restore corrected %@ frame=%@", self.title,
                     NSStringFromCGRect(frame));
        }
    }
    [self applyContentScale]; // mac45 fit恒生效跟随窗口尺寸,坐标不跑偏
    [self applyVirtualScreenIfEnabled];
    [self layoutWindowBarHandle];
    [self layoutFanChrome];
    // mac26 视频有声无画：窗口尺寸变了就把新 frame 推给客体 scene，
    // 客体按新尺寸重排（旧版只在工具栏显隐时推，视频页停在旧布局）。
    CGSize sz = self.view.bounds.size;
    if (sz.width > 50 && sz.height > 50 &&
        (fabs(sz.width - self.lastPushedSceneSize.width) > 2 ||
         fabs(sz.height - self.lastPushedSceneSize.height) > 2)) {
        if (self.appSceneVC.isAppRunning) self.lastPushedSceneSize = sz; // mac32 未运行不记账
        [self pushSceneFrameForWindowBar];
        [self.appSceneVC.view setNeedsLayout];
        [self.appSceneVC.contentView setNeedsLayout];
        [self.appSceneVC.contentView.layer displayIfNeeded];
    }
}

// One place that decides how the guest picture is scaled and where it sits.
// LC pins the scene view at anchorPoint (0,0), so a bare transform grows towards the
// bottom-right and drags clicks out of place. We scale around the window centre and
// fold in the window/app ratio, so dragging the resize handle rescales the picture.
- (CGFloat)effectiveContentScale {
    CGSize appSize = self.appSceneVC.contentView.bounds.size;
    CGSize viewSize = self.appSceneVC.view.bounds.size;
    if (appSize.width < 2 || appSize.height < 2 || viewSize.width < 2 || viewSize.height < 2) {
        return 1.0; // mac67 user恒1
    }
    CGFloat fit = viewSize.width / appSize.width;
    CGFloat fitY = viewSize.height / appSize.height;
    if (fitY < fit) fit = fitY;
    if (fit > 1.0) fit = 1.0;
    // mac67 与 applyContentScale 同口径:scale=fit,user恒1。
    return fit;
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
    if (![self scaleWithResizeEnabled]) return; // mac63 Fit 全局/单app同口径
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

// mac65 原生整页缩放(纠正mac64误读旧档案)(2026-12-10窗口化裁剪§十一):Fit整页等比跟随+
// AspectLock窗口按画面比例两轴同缩,Virtual/Restart按需辅助。
// 客体逻辑保原生比例(真机竖屏比),不随窗口比例压高重排
// (mac63逻辑260x434堆挤实锤);窗口改形到原生比例后rendered
// 填满无白边,整页transform随窗口等比变小,点击同源。
- (CGFloat)lcNativeAspect {
    CGSize dev = UIScreen.mainScreen.bounds.size;
    CGFloat devW = MIN(dev.width, dev.height), devH = MAX(dev.width, dev.height);
    if (devW < 50) { devW = 440; devH = 956; }
    return devW / devH;
}

- (CGSize)lcGuestLogicalSizeForWindowSize:(CGSize)winSize scale:(CGFloat)scale {
    // mac146 平时恢复自适应:客体逻辑恒真机原生(竖440x956口径),
    // 窗口只改宿主fit倍数,整页等比跟窗完整不裁。弹窗随窗期
    // (lcModalFollowWindow111)逻辑=窗口,scene帧=窗口变换恒等,
    // 系统远程选择器几何一致小窗可点滑。PiP加宽单独下发。
    (void)scale;
    if (self.lcModalFollowWindow111 &&
        winSize.width > 50 && winSize.height > 50)
        return CGSizeMake(round(winSize.width), round(winSize.height));
    CGSize dev = UIScreen.mainScreen.bounds.size;
    CGFloat devW = MIN(dev.width, dev.height), devH = MAX(dev.width, dev.height);
    if (devW < 50) { devW = 440; devH = 956; }
    if (winSize.width > winSize.height && winSize.width > 50)
        return CGSizeMake(devH, devW);
    return CGSizeMake(devW, devH);
}

// mac65 AspectLock窗口改形:窗口比例!=原生比例时保宽改高(超宿主
// 高则保高改宽),原点钳进宿主。只在前台窗口化时动,最大化/PiP
// 隐藏/拖窗中不动。改形后fit=scale,rendered填满整页跟随。
- (void)lcReshapeWindowToNativeAspectIfNeeded {
    if (![self aspectLockEnabled] || ![self scaleWithResizeEnabled]) return;
    if (self.isMaximized || self.fanResizing) return;
    if (!self.view.window || self.view.hidden || self.view.alpha < 0.01) return;
    CGRect frame = self.view.frame;
    if (frame.size.width < 50 || frame.size.height < 50) return;
    CGFloat aspect = [self lcNativeAspect];
    CGFloat target = frame.size.width > frame.size.height ? 1.0 / aspect : aspect;
    CGFloat cur = frame.size.width / frame.size.height;
    if (fabs(cur - target) < 0.02) return;
    CGSize host = self.view.superview ? self.view.superview.bounds.size
                                      : UIScreen.mainScreen.bounds.size;
    CGFloat w = frame.size.width, h = w / target;
    CGFloat maxH = MAX(120, host.height - 90), maxW = MAX(84, host.width - 8);
    if (h > maxH) { h = maxH; w = h * target; }
    if (w > maxW) { w = maxW; h = w / target; }
    CGRect nf = CGRectMake(frame.origin.x, frame.origin.y, round(w), round(h));
    nf.origin.x = MIN(MAX(nf.origin.x, 0), MAX(0, host.width - nf.size.width));
    nf.origin.y = MIN(MAX(nf.origin.y, 44), MAX(44, host.height - nf.size.height - 40));
    LCPiPLog(@"mac65 probe reshape %@ frame=%@ -> %@ aspect=%.3f",
             self.title, NSStringFromCGRect(frame),
             NSStringFromCGRect(nf), target);
    self.view.frame = nf;
    [self updateOriginalFrame];
    [self saveWindowState];
    [self.view layoutIfNeeded];
}

- (void)lcSeedVirtualScreenForBundleId:(NSString *)bundleId dataUUID:(NSString *)dataUUID {
    // mac65 Virtual默认关:启动前清掉上一轮残留虚拟屏键,客体
    // 首次读 UIScreen 即真机原生440,不读旧260重排。明确开
    // Virtual 才播种(且播种值也是原生尺寸)。
    BOOL vsOn = [NSUserDefaults.lcSharedDefaults boolForKey:@"LCGlobalVirtualScreen"] ||
        (dataUUID.length && [NSUserDefaults.lcSharedDefaults
            boolForKey:[NSString stringWithFormat:@"LCVirtualScreen.%@", dataUUID]]);
    if (!vsOn) {
        NSUserDefaults *shared0 = NSUserDefaults.lcSharedDefaults;
        if (bundleId.length) {
            [shared0 removeObjectForKey:[@"LCVirtualScreenW." stringByAppendingString:bundleId]];
            [shared0 removeObjectForKey:[@"LCVirtualScreenH." stringByAppendingString:bundleId]];
        }
        if (dataUUID.length) {
            [shared0 removeObjectForKey:[@"LCVirtualScreenW." stringByAppendingString:dataUUID]];
            [shared0 removeObjectForKey:[@"LCVirtualScreenH." stringByAppendingString:dataUUID]];
        }
        [shared0 synchronize];
        LCPiPLog(@"mac65 probe vs-off %@ native guest, stale virtual keys cleared",
                 bundleId ?: @"-");
        return;
    }
    NSString *ident = dataUUID.length > 0 ? dataUUID : (bundleId ?: @"unknown");
    NSDictionary *st = [NSUserDefaults.lcSharedDefaults
        dictionaryForKey:[NSString stringWithFormat:@"LCWindowState.%@", ident]];
    CGFloat w = [st[@"w"] doubleValue], h = [st[@"h"] doubleValue];
    CGFloat scale = [st[@"scale"] doubleValue];
    if (w < 50 || h < 50) { // 无存档:默认窗320x480 scale1
        w = 320; h = 480; scale = 1.0;
    }
    CGSize logical = [self lcGuestLogicalSizeForWindowSize:CGSizeMake(w, h) scale:scale];
    if (logical.width < 50) return;
    NSUserDefaults *shared = NSUserDefaults.lcSharedDefaults;
    if (bundleId.length) {
        [shared setDouble:logical.width forKey:[@"LCVirtualScreenW." stringByAppendingString:bundleId]];
        [shared setDouble:logical.height forKey:[@"LCVirtualScreenH." stringByAppendingString:bundleId]];
    }
    if (dataUUID.length) {
        [shared setDouble:logical.width forKey:[@"LCVirtualScreenW." stringByAppendingString:dataUUID]];
        [shared setDouble:logical.height forKey:[@"LCVirtualScreenH." stringByAppendingString:dataUUID]];
    }
    [shared synchronize];
    self.lastVirtualScreenSize = logical;
    LCPiPLog(@"mac65 probe vs-seed %@ logical=%.0fx%.0f win=%.0fx%.0f scale=%.3f",
             bundleId ?: @"-", logical.width, logical.height, w, h, scale);
}

// Experimental: hand the guest a display configuration that matches the window, so
// apps reading UIScreen.main.bounds lay themselves out for this window size.
// mac71 PiP viewport重排:保高撑宽到目标槽比例(440x956->537x956),
// scene帧+虚拟屏同口径下发,客体自己按宽屏重排填满槽,不拉伸不裁切。
// 画质=客体按新逻辑尺寸原生渲染;掉帧风险只在重排瞬间。
- (void)lcApplyPiPViewportWithRatio:(CGFloat)ratio {
    if (ratio < 0.30 || ratio > 1.20) return;
    CGSize dev = UIScreen.mainScreen.bounds.size;
    CGFloat devH = MAX(dev.width, dev.height);
    if (devH < 50) devH = 956;
    CGSize vp = CGSizeMake(round(devH * ratio), devH);
    // mac146 宽度别推拉:槽比微抖489<->488不重下发,2pt内算同宽停手
    if (self.lcPiPViewportSize.width > 50 &&
        fabs(vp.width - self.lcPiPViewportSize.width) <= 2 &&
        fabs(vp.height - self.lcPiPViewportSize.height) <= 2) return;
    self.lcPiPViewportSize = vp;
    self.appSceneVC.lcGuestLogicalSize = vp;
    NSUserDefaults *shared = NSUserDefaults.lcSharedDefaults;
    NSString *bid = self.appSceneVC.bundleId ?: @"";
    if (bid.length) {
        [shared setDouble:vp.width forKey:[@"LCVirtualScreenW." stringByAppendingString:bid]];
        [shared setDouble:vp.height forKey:[@"LCVirtualScreenH." stringByAppendingString:bid]];
    }
    if (self.dataUUID.length) {
        [shared setDouble:vp.width forKey:[@"LCVirtualScreenW." stringByAppendingString:self.dataUUID]];
        [shared setDouble:vp.height forKey:[@"LCVirtualScreenH." stringByAppendingString:self.dataUUID]];
    }
    [shared synchronize];
    self.lastVirtualScreenSize = vp;
    if (self.appSceneVC.isAppRunning) {
        [self.appSceneVC updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *settings) {
            settings.peripheryInsets = UIEdgeInsetsZero;
            settings.safeAreaInsetsPortrait = UIEdgeInsetsZero;
        }];
        // mac72 GO分页露出根因:hosting路径帧只落contentView.bounds,
        // 客体scene没收到537帧,分页页宽停440露出97。直推scene帧同代。
        [self.appSceneVC lcPushSceneFrameSize:vp];
    }
    [self applyContentScale];
    LCPiPLog(@"mac146 probe viewport %@ ratio=%.3f vp=%.0fx%.0f", self.title, ratio, vp.width, vp.height);
}
- (void)lcClearPiPViewport {
    // mac80 切回前台强制还原:不许早退。轮换出/重进路径可能已清
    // lcPiPViewportSize,但VS键/scene帧仍停拉宽,随机app白条。
    // 无条件清VS键+直推原生帧+探针,幂等。
    BOOL hadVP80 = self.lcPiPViewportSize.width > 50;
    CGSize native = [self lcGuestLogicalSizeForWindowSize:self.view.bounds.size scale:self.scaleRatio];
    // mac146 残留判定补全:旧早退只看 lcPiPViewportSize/逻辑尺寸,
    // 两者已清但 content.bounds/VS键仍停489 时直接返回,单屏内容
    // 缩左上、抖音宽度回不到440 全是这笔。三处全原生才停手。
    CGSize content83 = self.appSceneVC.contentView.bounds.size;
    NSUserDefaults *shared83 = NSUserDefaults.lcSharedDefaults;
    CGFloat vsKey83 = 0;
    if (self.appSceneVC.bundleId.length)
        vsKey83 = MAX(vsKey83, [shared83 doubleForKey:
            [@"LCVirtualScreenW." stringByAppendingString:self.appSceneVC.bundleId]]);
    if (self.dataUUID.length)
        vsKey83 = MAX(vsKey83, [shared83 doubleForKey:
            [@"LCVirtualScreenW." stringByAppendingString:self.dataUUID]]);
    BOOL residue83 = hadVP80 || self.lastVirtualScreenSize.width > 50 ||
        !CGSizeEqualToSize(self.appSceneVC.lcGuestLogicalSize, native) ||
        content83.width > native.width + 2 || vsKey83 > native.width + 2;
    if (!residue83) return; // 真无残留停手,不推拉宽度搅播放
    self.lcPiPViewportSize = CGSizeZero;
    self.appSceneVC.lcGuestLogicalSize = native;
    NSUserDefaults *shared = NSUserDefaults.lcSharedDefaults;
    NSString *bid = self.appSceneVC.bundleId ?: @"";
    if (bid.length) {
        [shared removeObjectForKey:[@"LCVirtualScreenW." stringByAppendingString:bid]];
        [shared removeObjectForKey:[@"LCVirtualScreenH." stringByAppendingString:bid]];
    }
    if (self.dataUUID.length) {
        [shared removeObjectForKey:[@"LCVirtualScreenW." stringByAppendingString:self.dataUUID]];
        [shared removeObjectForKey:[@"LCVirtualScreenH." stringByAppendingString:self.dataUUID]];
    }
    [shared synchronize];
    self.lastVirtualScreenSize = CGSizeZero;
    // mac72 退出同代直推原生帧,分页页宽跟回原生不残留宽页。
    if (self.appSceneVC.isAppRunning) [self.appSceneVC lcPushSceneFrameSize:native];
    // mac146 content.bounds 残留拉宽同代拉回原生再 fit:单屏开窗前
    // 内容就是440原生完整,不带着489进 PiP 缩一圈。PiP 槽内 content
    // 由 attach 布局管,这里只动窗内 content(superview 是本窗层级)。
    UIView *contentView83 = self.appSceneVC.contentView;
    if (contentView83 && contentView83.bounds.size.width > native.width + 2 &&
        contentView83.superview != nil &&
        [contentView83 isDescendantOfView:self.view]) {
        contentView83.bounds = CGRectMake(0, 0, native.width, native.height);
        [self applyContentScale];
    }
    LCPiPLog(@"mac146 probe restore-native %@ native=%.0fx%.0f hadVP=%d contentWas=%.0fx%.0f vsKey=%.0f",
             self.title, native.width, native.height, hadVP80 ? 1 : 0,
             content83.width, content83.height, vsKey83);
    LCFerrisEvidence(@"restore-native-440",
        [NSString stringWithFormat:@"app=%@ native=%.0fx%.0f contentWas=%.0fx%.0f vsKey=%.0f",
         self.title ?: @"-", native.width, native.height,
         content83.width, content83.height, vsKey83]);
}

- (void)applyVirtualScreenIfEnabled {
    // mac71 PiP viewport期间:逻辑尺寸锁目标槽尺寸,不许布局拉回原生。
    if (self.lcPiPViewportSize.width > 50) {
        if (!CGSizeEqualToSize(self.appSceneVC.lcGuestLogicalSize, self.lcPiPViewportSize))
            self.appSceneVC.lcGuestLogicalSize = self.lcPiPViewportSize;
        return;
    }
    // mac61 通用修:排除口径按方向不按名字一刀切。mac58 远程实锤
    // GO Play 竖屏界面被名字排除、vs=none 读真机440排版超出scene260
    // 右切。只有真横屏(content宽>高)的 GO Play 类才排除不强制;
    // 竖屏一律给虚拟屏=客体逻辑尺寸,所有 app 同口径。
    NSString *bidLower = [(self.appSceneVC.bundleId ?: @"") lowercaseString];
    NSString *titleLower = [(self.title ?: @"") lowercaseString];
    CGSize contentNow = self.appSceneVC.contentView.bounds.size;
    BOOL isLandscapeContent = contentNow.width > contentNow.height + 2;
    if (([bidLower containsString:@"goplay"] || [titleLower containsString:@"go play"]) &&
        isLandscapeContent) {
        // 真横屏排除:清掉竖屏期写入的旧值,免得横屏还读竖屏虚拟屏。
        NSUserDefaults *shared0 = NSUserDefaults.lcSharedDefaults;
        NSString *bid0 = self.appSceneVC.bundleId ?: @"";
        [shared0 removeObjectForKey:[@"LCVirtualScreenW." stringByAppendingString:bid0]];
        [shared0 removeObjectForKey:[@"LCVirtualScreenH." stringByAppendingString:bid0]];
        if (self.dataUUID.length) {
            [shared0 removeObjectForKey:[@"LCVirtualScreenW." stringByAppendingString:self.dataUUID]];
            [shared0 removeObjectForKey:[@"LCVirtualScreenH." stringByAppendingString:self.dataUUID]];
        }
        [shared0 synchronize];
        self.lastVirtualScreenSize = CGSizeZero;
        self.appSceneVC.lcGuestLogicalSize = CGSizeZero;
        return;
    }
    NSString *key = [NSString stringWithFormat:@"LCVirtualScreen.%@", self.dataUUID];
    NSString *bundleIdKey = self.appSceneVC.bundleId ?: @"";
    // mac65 Virtual默认关:全局自适应只开Fit+AspectLock。Virtual
    // 关时清残留键、逻辑锁真机原生、scene帧推原生、宿主fit整页
    // 缩放进窗,不写虚拟屏不改displayConfiguration。
    if (![self virtualScreenEnabled]) {
        [self lcReshapeWindowToNativeAspectIfNeeded];
        CGSize winSize0 = self.appSceneVC.view.bounds.size;
        if (winSize0.width < 50 || winSize0.height < 50)
            winSize0 = self.view.bounds.size;
        CGSize native = [self lcGuestLogicalSizeForWindowSize:winSize0
                                                         scale:self.scaleRatio];
        BOOL changed0 = !CGSizeEqualToSize(native, self.appSceneVC.lcGuestLogicalSize);
        self.appSceneVC.lcGuestLogicalSize = native;
        NSUserDefaults *shared0 = NSUserDefaults.lcSharedDefaults;
        [shared0 removeObjectForKey:[@"LCVirtualScreenW." stringByAppendingString:bundleIdKey]];
        [shared0 removeObjectForKey:[@"LCVirtualScreenH." stringByAppendingString:bundleIdKey]];
        if (self.dataUUID.length) {
            [shared0 removeObjectForKey:[@"LCVirtualScreenW." stringByAppendingString:self.dataUUID]];
            [shared0 removeObjectForKey:[@"LCVirtualScreenH." stringByAppendingString:self.dataUUID]];
        }
        [shared0 synchronize];
        self.lastVirtualScreenSize = CGSizeZero;
        if (changed0 && self.appSceneVC.isAppRunning) {
            [self.appSceneVC updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *settings) {
                settings.peripheryInsets = UIEdgeInsetsZero;
                settings.safeAreaInsetsPortrait = UIEdgeInsetsZero;
            }];
            [self applyContentScale];
            LCPiPLog(@"mac65 probe native-scale %@ logical=%.0fx%.0f win=%.0fx%.0f virtual=0",
                     self.title, native.width, native.height,
                     winSize0.width, winSize0.height);
        }
        return;
    }
    if (NO) {
        // Leaving stale values behind would keep the guest's UIScreen overridden even
        // after the toggle is turned off.
        NSUserDefaults *shared = NSUserDefaults.lcSharedDefaults;
        [shared removeObjectForKey:[@"LCVirtualScreenW." stringByAppendingString:bundleIdKey]];
        [shared removeObjectForKey:[@"LCVirtualScreenH." stringByAppendingString:bundleIdKey]];
        if (self.dataUUID.length) {
            [shared removeObjectForKey:[@"LCVirtualScreenW." stringByAppendingString:self.dataUUID]];
            [shared removeObjectForKey:[@"LCVirtualScreenH." stringByAppendingString:self.dataUUID]];
        }
        self.lastVirtualScreenSize = CGSizeZero;
        self.appSceneVC.lcGuestLogicalSize = CGSizeZero;
        return;
    }
    // mac61 同口径:逻辑尺寸只从窗口/scaleRatio 推(见 helper),
    // scene 帧与虚拟屏写同一尺寸。旧版从 content bounds 推、
    // scene 又落窗口尺寸,vs/scene 双口径(GO 右切71、Dokkan
    // 点击压0.716、初值三跳全是这条)。
    [self lcReshapeWindowToNativeAspectIfNeeded]; // mac65 窗口改形原生比例
    CGSize winSize = self.appSceneVC.view.bounds.size;
    if (winSize.width < 50 || winSize.height < 50)
        winSize = self.view.bounds.size;
    CGSize viewSize = [self lcGuestLogicalSizeForWindowSize:winSize
                                                       scale:self.scaleRatio];
    if (viewSize.width < 50 || viewSize.height < 50) return;
    // 1.5pt 迟滞:窗口1pt抖动不改逻辑尺寸/排版/点击口径。
    if (self.lastVirtualScreenSize.width > 50 &&
        fabs(viewSize.width - self.lastVirtualScreenSize.width) <= 1.5 &&
        fabs(viewSize.height - self.lastVirtualScreenSize.height) <= 1.5)
        viewSize = self.lastVirtualScreenSize;
    // scene 同口径先行:即使 vs 值没变也要保证逻辑尺寸已下发
    // (启动播种后首帧、PiP 返回后重推都走这里)。
    BOOL logicalChanged = !CGSizeEqualToSize(viewSize, self.appSceneVC.lcGuestLogicalSize);
    self.appSceneVC.lcGuestLogicalSize = viewSize;
    if (logicalChanged && self.appSceneVC.isAppRunning) {
        __weak typeof(self) weakSelf = self;
        [self.appSceneVC updateSettingsWithBlock:^(UIMutableApplicationSceneSettings *settings) {
            settings.peripheryInsets = UIEdgeInsetsZero;
            settings.safeAreaInsetsPortrait = UIEdgeInsetsZero;
            (void)weakSelf;
        }];
        [self applyContentScale];
    }
    if (CGSizeEqualToSize(viewSize, self.lastVirtualScreenSize)) return;
    self.lastVirtualScreenSize = viewSize;
    // Guest side hook answers UIScreen with this size.
    NSUserDefaults *shared = NSUserDefaults.lcSharedDefaults;
    NSString *bundleId = self.appSceneVC.bundleId ?: @"";
    [shared setDouble:viewSize.width forKey:[@"LCVirtualScreenW." stringByAppendingString:bundleId]];
    [shared setDouble:viewSize.height forKey:[@"LCVirtualScreenH." stringByAppendingString:bundleId]];
    // mac54 容器键:同 app 双窗不同尺寸互不覆盖,客体优先读容器键。
    if (self.dataUUID.length) {
        [shared setDouble:viewSize.width forKey:[@"LCVirtualScreenW." stringByAppendingString:self.dataUUID]];
        [shared setDouble:viewSize.height forKey:[@"LCVirtualScreenH." stringByAppendingString:self.dataUUID]];
    }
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
    // mac33 dataUUID 为空时旧版 save 直接早退永不落盘、restore 读
    // (null) 键, 记忆永远不生效; 空时退 bundleId 作键, 存读同键。
    NSString *ident = self.dataUUID.length > 0 ? self.dataUUID
                      : (self.appSceneVC.bundleId ?: self.title ?: @"unknown");
    return [NSString stringWithFormat:@"LCWindowState.%@", ident];
}

- (BOOL)windowStateMemoryEnabled {
    id v = [NSUserDefaults.lcSharedDefaults objectForKey:@"LCWindowStateMemory"];
    return v == nil ? YES : [v boolValue];
}

- (void)restoreSavedWindowState {
    // mac30 restore 只发一次去重：init 挂窗前首帧调用即定版，setup 内
    // layout / viewDidLayoutSubviews 的二次调用直接 no-op，不双发日志、
    // 不二次拽帧。无存档/记忆关也标记完成，默认帧站定不再重试。
    if (self.hasRestoredWindowState) return;
    if (![self windowStateMemoryEnabled]) { self.hasRestoredWindowState = YES; return; }
    NSDictionary *st = [NSUserDefaults.lcSharedDefaults dictionaryForKey:[self windowStateKey]];
    if (!st) { if (self.view.window) self.hasRestoredWindowState = YES; return; } // mac32 无存档未挂窗不锁闩
    self.savedWindowState = st;
    // mac30 首帧算存档帧不依赖 view 已挂 window：优先宿主层所在
    // keyWindow 的安全区（与 save 时口径一致），拿不到退屏幕 bounds。
    UIWindow *hostWindow = self.view.window ?:
        MultitaskDockManager.shared.windowHostingView.window;
    if (!hostWindow) {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *w in ((UIWindowScene *)scene).windows) {
                if (w.isKeyWindow) { hostWindow = w; break; }
            }
            if (hostWindow) break;
        }
    }
    self.restoredWithFallbackBounds = hostWindow == nil;
    CGRect restoreMaxFrame = hostWindow
        ? UIEdgeInsetsInsetRect(hostWindow.frame, hostWindow.safeAreaInsets)
        : UIScreen.mainScreen.bounds;
    if (restoreMaxFrame.size.width < 100 || restoreMaxFrame.size.height < 100) {
        restoreMaxFrame = UIScreen.mainScreen.bounds;
    }
    CGFloat scale = [st[@"scale"] doubleValue];
    if (fabs(scale - 1.0) > 0.001) { // mac67 清旧存档scale:!=1全是老逻辑残留(0.705实锤),回默认1
        LCPiPLog(@"mac67 probe old-scale-cleared %@ scale=%.3f -> 1.000", self.title, scale);
        scale = 1.0;
    }
    if (scale >= 0.15 && scale <= 1.0) {
        self.scaleRatio = scale;
        self.appSceneVC.scaleRatio = scale;
        [self applyContentScale];
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [weakSelf applyContentScale];
        });
    }
    // mac24 返回容器窗口被放大铺满修：存档 maximized 不恢复，
    // 每次打开都是多任务窗口，最大化只当次手动。
    BOOL maximized = NO;
    (void)st[@"maximized"];
    if (maximized != self.isMaximized) {
        self.isMaximized = maximized;
        self.maximizeButton.image = [UIImage systemImageNamed:(maximized ? @"arrow.down.right.and.arrow.up.left.circle" : @"arrow.up.left.and.arrow.down.right.circle")];
    }
    // REV3 A6: 标志与 frame 同步落位，不等 didUpdate 推。
    if (maximized) {
        self.view.frame = restoreMaxFrame;
        self.view.layer.borderWidth = 0;
        self.appSceneVC.view.layer.cornerRadius = 0;
    }
    if (!maximized) {
        CGRect maxFrame = restoreMaxFrame;
        CGFloat w = [st[@"w"] doubleValue];
        CGFloat h = [st[@"h"] doubleValue];
        CGFloat x = maxFrame.origin.x + [st[@"x"] doubleValue] * maxFrame.size.width;
        CGFloat y = maxFrame.origin.y + [st[@"y"] doubleValue] * maxFrame.size.height;
        if (w > 50 && h > 50) {
            CGRect frame = CGRectMake(x, y, MIN(w, maxFrame.size.width), MIN(h, maxFrame.size.height));
            // mac28 小窗记忆位置大小生效：完整钳回安全区内，存哪开哪多大开多大。
            frame.origin.x = MAX(maxFrame.origin.x,
                                 MIN(CGRectGetMaxX(maxFrame) - frame.size.width, frame.origin.x));
            frame.origin.y = MAX(maxFrame.origin.y,
                                 MIN(CGRectGetMaxY(maxFrame) - frame.size.height, frame.origin.y));
            self.view.frame = frame;
            self.savedFrameAppliedFirstFrame = YES;
            self.hasRestoredWindowState = YES; // mac32 成功才锁闩
            LCPiPLog(@"window memory restore %@ frame=%@ firstFrame=1", self.title,
                     NSStringFromCGRect(frame));
            // mac30 删 mac29 的 0.4s reassert 拽回：首帧已是存档帧且
            // setup 不再默认覆盖，不需要事后复核拽帧（那正是闪过去的来源）。
            // mac33 归一化口径与 updateOriginalFrame/save 一致(减安全区原点),
            // 旧版不减, 最大化存档位置每轮漂移一个安全区偏移。
            self.originalFrame = CGRectMake((frame.origin.x - maxFrame.origin.x) / maxFrame.size.width,
                                            (frame.origin.y - maxFrame.origin.y) / maxFrame.size.height,
                                            frame.size.width, frame.size.height);
            if (self.view.window) [self updateOriginalFrame];
        } else {
            // mac33 存档尺寸无效(旧残档): 锁闩放行后续 save 覆盖,
            // 旧版闩永不锁+save 被 pre-restore 守卫永挡, 记忆永久卡死。
            self.hasRestoredWindowState = YES;
            LCPiPLog(@"window memory restore invalid archive %@ w=%.0f h=%.0f, latch released", self.title, w, h);
        }
    }
}

- (void)saveWindowState {
    // mac146 弹窗临时扩窗不落盘:存原帧,窗口记忆不被污染。
    if (self.lcModalGeometryExpanded109) {
        [self saveWindowStateWithFrame:self.lcModalGeometrySavedFrame109
                             maximized:self.isMaximized];
        return;
    }
    // mac33 缩放动画中 view.frame 未定义(最小化 scale 0.1), 用
    // center+bounds 还原未变换帧再落盘, 不把小框存成记忆尺寸。
    CGRect frame = self.view.frame;
    if (!CGAffineTransformIsIdentity(self.view.transform)) {
        frame = CGRectMake(self.view.center.x - self.view.bounds.size.width / 2,
                           self.view.center.y - self.view.bounds.size.height / 2,
                           self.view.bounds.size.width, self.view.bounds.size.height);
    }
    [self saveWindowStateWithFrame:frame maximized:self.isMaximized];
}

// REV3 A6: 按目标帧+目标标志落盘（动画开始前调用，状态先行）。
- (void)saveWindowStateWithFrame:(CGRect)frame maximized:(BOOL)maximized {
    if (![self windowStateMemoryEnabled]) return;
    if (!self.view.window) return; // mac33 键已退 bundleId, 不再因空 UUID 不落盘
    // mac29 未完成restore前默认帧不许覆盖存档（关闭重开默认位置根因之一）
    if (!self.hasRestoredWindowState &&
        [NSUserDefaults.lcSharedDefaults dictionaryForKey:[self windowStateKey]]) {
        LCPiPLog(@"window memory save skipped pre-restore %@", self.title);
        return;
    }
    CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame, self.view.window.safeAreaInsets);
    if (maxFrame.size.width < 1 || maxFrame.size.height < 1) return;
    // 最大化时 x/y/w/h 存悬浮原帧（originalFrame 归一化原点），
    // 还原缩小才有安全落点；窗口化存目标帧本身。
    CGRect storeFrame = frame;
    if (maximized && self.originalFrame.size.width >= 60 &&
        self.originalFrame.size.height >= 60) {
        storeFrame = CGRectMake(maxFrame.origin.x + self.originalFrame.origin.x * maxFrame.size.width,
                                maxFrame.origin.y + self.originalFrame.origin.y * maxFrame.size.height,
                                self.originalFrame.size.width,
                                self.originalFrame.size.height);
    }
    NSDictionary *st = @{
        @"x": @((storeFrame.origin.x - maxFrame.origin.x) / maxFrame.size.width), // mac31 记忆口径与restore一致
        @"y": @((storeFrame.origin.y - maxFrame.origin.y) / maxFrame.size.height),
        @"w": @(storeFrame.size.width),
        @"h": @(storeFrame.size.height),
        @"scale": @(1.0), // mac67 存档scale恒1,不再存老缩放残留
        @"maximized": @(maximized)
    };
    [NSUserDefaults.lcSharedDefaults setObject:st forKey:[self windowStateKey]];
    [NSUserDefaults.lcSharedDefaults synchronize];
    LCPiPLog(@"window memory save %@ frame=%@ maximized=%d", self.title,
             NSStringFromCGRect(storeFrame), maximized);
}

// 关隐藏应用面板：面板本体在 SwiftUI（SharedModel.isHiddenAppUnlocked，
// 非 @objc，ObjC 够不着），只能发通知等 Swift 侧监听置 false。
// 多窗口去重：1 秒内只发一次（宿主层另有兜底发，通知幂等）。
- (void)lcDismissHiddenAppsPanelWithReason:(NSString *)reason {
    static NSTimeInterval lastPost = 0;
    NSTimeInterval now = [NSDate date].timeIntervalSince1970;
    if (now - lastPost < 1.0) return;
    lastPost = now;
    [[NSNotificationCenter defaultCenter]
        postNotificationName:@"LCHiddenAppsDismissRequest" object:self
        userInfo:@{@"reason": reason ?: @""}];
    LCPiPLog(@"window dismiss hidden panel request reason=%@ %@", reason, self.title);
}

// 复位全部手势/扇形/把手状态：取消在飞手势（enabled 拨动）、清武装闩、
// 扇形三球真藏、把手永藏。进后台与回前台对账共用。
- (void)lcResetGestureAndChromeState {
    NSMutableArray<UIGestureRecognizer *> *recognizers = [NSMutableArray array];
    if (self.topStripPanGesture) [recognizers addObject:self.topStripPanGesture];
    if (self.resizePanGesture) [recognizers addObject:self.resizePanGesture];
    for (UIView *zone in self.cornerZoneViews) {
        [recognizers addObjectsFromArray:zone.gestureRecognizers ?: @[]];
    }
    [recognizers addObjectsFromArray:self.resizeHandle.gestureRecognizers ?: @[]];
    for (UIGestureRecognizer *recognizer in recognizers) {
        if (recognizer.state == UIGestureRecognizerStateBegan ||
            recognizer.state == UIGestureRecognizerStateChanged) {
            recognizer.enabled = NO;
            recognizer.enabled = YES;
        }
    }
    self.fanResizing = NO;
    self.markArmed = NO;
    self.cornerGestureFired = NO;
    [(ResizeHandleView *)self.resizeHandle setArmed:NO];
    self.resizeHandle.hidden = YES;
    self.resizeHandle.alpha = 0;
    self.resizeHandle.userInteractionEnabled = NO;
    if (self.fanOpen) {
        [self setFanOpen:NO animated:NO];
    }
    [self resetFanButtonsHidden];
    [self layoutWindowBarHandle];
}

- (void)lcDidEnterBackground {
    [self saveWindowState]; // mac26 退后台也存位置
    BOOL fanWasOpen = self.fanOpen;
    [self.view.layer removeAllAnimations];
    [self lcResetGestureAndChromeState];
    self.windowBarRevealed = NO;
    self.windowBarAutoHideGeneration++;
    self.fanAutoHideGeneration++;
    [self lcDismissHiddenAppsPanelWithReason:@"enterBackground"];
    LCPiPLog(@"window lifecycle enterBackground: %@ hidden=%d fanWasOpen=%d",
             self.title, self.view.hidden, fanWasOpen);
}

// REV3 A7 回前台对账：后台期间动画被冻结在半截（alpha/transform/hidden
// 对不上）+ 隐藏面板未关 + 全屏宿主层截命中，是返回卡死根源
// （2026-12-27 远程实锤）。取消动画、按终值复位、关隐藏面板、回收
// 扇形键与工具栏、复位手势、作废自动隐藏计时，再刷新约束与布局。
- (void)reconcileAfterBecomeActive {
    BOOL fanWasOpen = self.fanOpen;
    [self.view.layer removeAllAnimations];
    [self.navigationBar.layer removeAllAnimations];
    [self.fanContainerView.layer removeAllAnimations];
    self.view.transform = CGAffineTransformIdentity;
    if (!self.view.hidden) {
        self.view.alpha = 1;
    }
    [self lcDismissHiddenAppsPanelWithReason:@"becomeActive"];
    [self lcResetGestureAndChromeState];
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
    // layoutFanChrome 会按 fanOpen 决定「」标志显隐，扇形已关则标志藏；
    // 再兜底一次三球真藏，防布局把 alpha/frame 弄脏。
    [self resetFanButtonsHidden];
    LCPiPLog(@"window reconcile after becomeActive: %@ hidden=%d maximized=%d fanWasOpen=%d frame=%@",
             self.title, self.view.hidden, self.isMaximized, fanWasOpen,
             NSStringFromCGRect(self.view.frame));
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
    if (_isMaximized) return;
    if (!self.view.window) return; // mac32 无window不算inf污染
    CGRect maxFrame = UIEdgeInsetsInsetRect(self.view.window.frame, self.view.window.safeAreaInsets);
    if (maxFrame.size.width < 1 || maxFrame.size.height < 1) return;
    self.originalFrame = CGRectMake((self.view.frame.origin.x - maxFrame.origin.x) / maxFrame.size.width,
                                    (self.view.frame.origin.y - maxFrame.origin.y) / maxFrame.size.height,
                                    self.view.frame.size.width, self.view.frame.size.height);
}

@end
