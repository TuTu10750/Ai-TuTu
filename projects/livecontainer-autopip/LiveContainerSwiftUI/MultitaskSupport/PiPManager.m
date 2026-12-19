//
//  PiPManager.m
//  LiveContainer
//
//  Created by s s on 2025/6/3.
//
#include "PiPManager.h"
@import CoreMedia;
@import CoreVideo;
#include "AppSceneViewController.h"
#include "DecoratedAppSceneViewController.h"
#include "../../LiveContainer/utils.h"
#include "../../LiveContainer/LCSharedUtils.h"
#include "../../LiveContainer/LivePlugInSupport/LivePlugInServer.h"

#pragma mark - Diagnostics
// Written to Documents/LC-AutoPiP.log so the file can be pulled out through Files.app
// (UIFileSharingEnabled is on) and the last lines are shown by the test button alert.
static NSMutableArray<NSString *> *LCPiPDiagLines(void) {
    static NSMutableArray *lines;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ lines = [NSMutableArray array]; });
    return lines;
}

static NSString *LCPiPDiagFilePath(void) {
    static NSString *path;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSString *docs = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
        path = [docs stringByAppendingPathComponent:@"LC-AutoPiP.log"];
    });
    return path;
}

// 画中画固定为横向比例（1.55:1）：最大时接近方形占半屏，缩小时自然成顶部横条
static CGSize LCSquarePiPSize(void) {
    UIWindow *w = [UIApplication sharedApplication].keyWindow;
    CGSize s = w.bounds.size;
    if (s.width < 10 || s.height < 10) s = UIScreen.mainScreen.bounds.size;
    // 窗口比例跟内容一致（竖屏），这样内容能完整铺满、不裁切也不留黑边
    // 申请满屏基准，让系统按它能给的最大尺寸开窗（内容比例另行约束）
    BOOL fullContent = [NSUserDefaults.lcSharedDefaults boolForKey:@"LCPiPFullContent"];
    CGFloat wd = s.width * 1.15;
    wd = MAX(380.0, MIN(wd, 640.0));
    if (fullContent) {
        // 完整显示内容：比例跟内容一致（窗口会窄一些，但不裁不黑边）
        CGFloat aspect = s.height / MAX(1.0, s.width);
        return CGSizeMake(wd, wd * aspect);
    }
    // 大窗口：方形（系统高度封顶，方形能拿到最大面积 418x418）
    return CGSizeMake(wd, wd);
}

static void LCPiPLog(NSString *format, ...) {
    va_list args;
    va_start(args, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    NSDateFormatter *formatter = [NSDateFormatter new];
    formatter.dateFormat = @"HH:mm:ss.SSS";
    NSString *line = [NSString stringWithFormat:@"[%@] %@", [formatter stringFromDate:[NSDate date]], message];
    NSLog(@"[AutoPiP] %@", line);
    @synchronized (LCPiPDiagLines()) {
        [LCPiPDiagLines() addObject:line];
        while (LCPiPDiagLines().count > 80) {
            [LCPiPDiagLines() removeObjectAtIndex:0];
        }
    }
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSString *path = LCPiPDiagFilePath();
        if (!path) return;
        NSFileManager *manager = [NSFileManager defaultManager];
        NSDictionary *attributes = [manager attributesOfItemAtPath:path error:nil];
        if (attributes && [attributes fileSize] > 256 * 1024) {
            [manager removeItemAtPath:path error:nil];
        }
        NSData *data = [[line stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
        if (![manager fileExistsAtPath:path]) {
            [data writeToFile:path atomically:YES];
            return;
        }
        NSFileHandle *handle = [NSFileHandle fileHandleForWritingAtPath:path];
        if (!handle) return;
        @try {
            [handle seekToEndOfFile];
            [handle writeData:data];
        } @catch (__unused NSException *exception) {
        }
        [handle closeFile];
    });
}

static char kAutoPiPPossibleContext;
static char kAutoPiPBoundsContext;

#pragma mark - Per window frame slot
@interface LCPiPWindowItem : NSObject
@property(nonatomic, weak) DecoratedAppSceneViewController *decorated;
@property(nonatomic, strong) UIImageView *imageView;
@property(nonatomic) BOOL requestInFlight;
@property(nonatomic) CFTimeInterval requestStartedAt;
@property(nonatomic) CFTimeInterval lastMirrorRequest;
@end

@implementation LCPiPWindowItem
@end

API_AVAILABLE(ios(16.0))
@interface PiPManager() <AVPictureInPictureSampleBufferPlaybackDelegate>
@property(nonatomic, strong) UIView *pipVideoCallContentView;
@property(nonatomic, strong) AVPictureInPictureVideoCallViewController *pipVideoCallViewController;
@property(nonatomic, strong) AVPictureInPictureController *pipController;
@property(nonatomic) AppSceneViewController* displayingVC;
@property(nonatomic) BOOL autoPipMode;
@property(nonatomic, strong) NSMutableArray<NSDictionary*>* autoPipSaved;
@property(nonatomic, strong) AVSampleBufferDisplayLayer *autoPiPLayer;
@property(nonatomic, strong) UIView *autoPiPLayerHost;
@property(nonatomic, weak) UIWindow *autoPiPWindow;
@property(nonatomic, strong) UIView *autoPiPBackgroundView;
// Auto PiP: live guest frame mirroring, no view reparenting at all.
@property(nonatomic, strong) UIView *autoContainer;
@property(nonatomic, strong) NSMutableArray<LCPiPWindowItem*> *autoItems;
@property(nonatomic, strong) NSMutableDictionary<NSNumber *, UIImage *> *autoFrameCache;
@property(nonatomic, strong) NSMutableDictionary<NSString *, NSNumber *> *autoMirrorStamps;
@property(nonatomic) dispatch_source_t autoFrameTimer;
@property(nonatomic) BOOL autoArmed;
@property(nonatomic) BOOL autoPendingStart;
@property(nonatomic, copy) NSString *autoLastError;
@property(nonatomic) CFTimeInterval autoStartAttemptTime;
@property(nonatomic) NSInteger autoRearmCount;
@property(nonatomic) BOOL autoTransitionStarted;
@property(nonatomic) CFTimeInterval autoLastStartCall;
@property(nonatomic) CFTimeInterval autoLastStartRequest;
@property(nonatomic) BOOL autoLoggedFirstFrame;
@property(nonatomic) BOOL autoLiveViews;
@property(nonatomic, strong) NSMutableArray<NSDictionary *> *autoAttachedViews;
@property(nonatomic) CFTimeInterval autoLastProbe;
@property(nonatomic, copy) NSString *autoLastProbeResult;
@property(nonatomic) NSUInteger autoFrameCount;
@property(nonatomic) UIBackgroundTaskIdentifier autoBackgroundTask;
@end


@implementation PiPManager

- (void)dumpPiPPrivateAPI {
    @try {
        Class cls = [self.pipController class];
        unsigned int count = 0;
        Method *methods = class_copyMethodList(cls, &count);
        NSMutableArray *hits = [NSMutableArray array];
        for (unsigned int i = 0; i < count; i++) {
            NSString *name = NSStringFromSelector(method_getName(methods[i]));
            NSString *low = name.lowercaseString;
            if ([low containsString:@"size"] || [low containsString:@"scale"] ||
                [low containsString:@"frame"] || [low containsString:@"window"] ||
                [low containsString:@"pip"]) {
                [hits addObject:name];
            }
        }
        free(methods);
        LCPiPLog(@"PiP私有方法(%lu): %@", (unsigned long)hits.count,
                 [[hits subarrayWithRange:NSMakeRange(0, MIN((NSUInteger)60, hits.count))] componentsJoinedByString:@", "]);

        unsigned int ivc = 0;
        Ivar *ivars = class_copyIvarList(cls, &ivc);
        NSMutableArray *ivh = [NSMutableArray array];
        for (unsigned int i = 0; i < ivc; i++) {
            NSString *name = [NSString stringWithUTF8String:ivar_getName(ivars[i])];
            NSString *low = name.lowercaseString;
            if ([low containsString:@"size"] || [low containsString:@"scale"] ||
                [low containsString:@"frame"] || [low containsString:@"window"]) {
                [ivh addObject:name];
            }
        }
        free(ivars);
        LCPiPLog(@"PiP私有成员(%lu): %@", (unsigned long)ivh.count, [ivh componentsJoinedByString:@", "]);

        Class viewCls = [self.pipVideoCallViewController.view.window class];
        unsigned int mc2 = 0;
        Method *ms2 = class_copyMethodList(viewCls, &mc2);
        NSMutableArray *h2 = [NSMutableArray array];
        for (unsigned int i = 0; i < mc2 && h2.count < 40; i++) {
            NSString *name = NSStringFromSelector(method_getName(ms2[i]));
            NSString *low = name.lowercaseString;
            if ([low containsString:@"size"] || [low containsString:@"scale"]) [h2 addObject:name];
        }
        free(ms2);
        LCPiPLog(@"PiP窗口类(%@)方法: %@", NSStringFromClass(viewCls), [h2 componentsJoinedByString:@", "]);
    } @catch (NSException *e) {
        LCPiPLog(@"dumpPiPPrivateAPI exception: %@", e.reason);
    }
}

- (void)attemptEnlargePiPWindow:(NSString *)tag {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
    NSArray<NSString *> *keys = @[@"_pipWindowScale", @"_contentScale", @"_preferredScale",
                                 @"_pipSize", @"_windowSize", @"_contentSizeScale"];
    CGFloat value = 1.8;
    for (NSString *k in keys) {
        @try {
            [self.pipController setValue:@(value) forKey:k];
            LCPiPLog(@"kvc %@ (%@) set ok", k, tag);
        } @catch (NSException *e) {
            LCPiPLog(@"kvc %@ (%@) fail: %@", k, tag, e.reason ?: @"?");
        }
    }
    @try {
        [self.pipVideoCallViewController.view setValue:@(value) forKey:@"_windowScale"];
        LCPiPLog(@"kvc pipView._windowScale (%@) ok", tag);
    } @catch (NSException *e) {}
#pragma clang diagnostic pop
}


API_AVAILABLE(ios(16.0))
static PiPManager* sharedInstance = nil;

+ (instancetype)shared {
    if(!sharedInstance)
        sharedInstance = [[self alloc] init];
    return sharedInstance;
}

- (DecoratedAppSceneViewController *)displayingDecoratedVC {
    return (id)self.displayingVC.delegate;
}

- (BOOL)isPiP {
    return self.pipController.isPictureInPictureActive;
}

- (void)notifyAutoPiPState {
    [[NSNotificationCenter defaultCenter] postNotificationName:@"LCAutoPiPStateChanged" object:nil];
}

- (BOOL)isAutoPiPActive {
    return self.autoPipMode && self.pipController.isPictureInPictureActive;
}

- (NSString *)autoPiPDiagnostics {
    NSMutableString *text = [NSMutableString string];
    [text appendFormat:@"supported=%d armed=%d active=%d possible=%d windows=%lu\n",
        [AVPictureInPictureController isPictureInPictureSupported],
        self.autoArmed,
        [self isAutoPiPActive],
        self.pipController.isPictureInPicturePossible,
        (unsigned long)self.autoItems.count];
    if (self.autoLastError.length) {
        [text appendFormat:@"lastError=%@\n", self.autoLastError];
    }
    [text appendString:@"--- log ---\n"];
    @synchronized (LCPiPDiagLines()) {
        NSArray *lines = [LCPiPDiagLines() copy];
        NSUInteger start = lines.count > 24 ? lines.count - 24 : 0;
        for (NSUInteger i = start; i < lines.count; i++) {
            [text appendFormat:@"%@\n", lines[i]];
        }
    }
    return text;
}

- (BOOL)isPiPWithVC:(AppSceneViewController*)vc {
    return self.pipController.isPictureInPictureActive && self.displayingVC == vc;
}

- (BOOL)isPiPWithDecoratedVC:(UIViewController*)vc {
    return self.pipController.isPictureInPictureActive && self.displayingDecoratedVC == vc;
}

- (instancetype)init {
    NSError* error = nil;
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:&error];
    [[AVAudioSession sharedInstance] setActive:YES withOptions:1 error:&error];
    self.autoBackgroundTask = UIBackgroundTaskInvalid;
    self.autoFrameCache = [NSMutableDictionary dictionary];
    self.autoMirrorStamps = [NSMutableDictionary dictionary];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleLiveFrame:) name:@"LCLivePlugInFrame" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleLiveFrameError:) name:@"LCLivePlugInFrameError" object:nil];
    return self;
}

#pragma mark - Shared helpers
- (UIWindow *)lcKeyWindow {
    UIApplication *app = [UIApplication sharedApplication];
    for (UIScene *scene in app.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *w in ((UIWindowScene *)scene).windows) {
            if (w.isKeyWindow) return w;
        }
    }
    for (UIScene *scene in app.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        UIWindow *w = ((UIWindowScene *)scene).windows.firstObject;
        if (w) return w;
    }
    return app.windows.firstObject;
}

- (void)configurePiPAudioSession {
    NSError *err = nil;
    AVAudioSession *sess = [AVAudioSession sharedInstance];
    [sess setCategory:AVAudioSessionCategoryPlayback mode:AVAudioSessionModeMoviePlayback options:AVAudioSessionCategoryOptionMixWithOthers error:&err];
    [sess setActive:YES error:&err];
    if (err) {
        LCPiPLog(@"audio session: %@", err.localizedDescription);
    }
}

- (UIImage *)lcSnapshotWindow:(UIWindow *)window {
    if (!window || window.bounds.size.width < 1 || window.bounds.size.height < 1) return nil;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:window.bounds.size];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [window.layer renderInContext:ctx.CGContext];
    }];
}

- (UIView *)findViewNamed:(NSString *)className inView:(UIView *)view depth:(NSInteger)depth {
    if (!view || depth < 0) return nil;
    if ([NSStringFromClass(view.class) containsString:className]) return view;
    for (UIView *subview in view.subviews) {
        UIView *found = [self findViewNamed:className inView:subview depth:depth - 1];
        if (found) return found;
    }
    return nil;
}

- (UIView *)autoHostView {
    Class dockClass = NSClassFromString(@"LiveContainerSwiftUI.MultitaskDockManager");
    if (!dockClass) dockClass = NSClassFromString(@"MultitaskDockManager");
    if (dockClass) {
        id dock = [dockClass performSelector:@selector(shared)];
        if (dock) {
            id host = nil;
            @try {
                host = [dock valueForKey:@"windowHostingView"];
            } @catch (__unused NSException *exception) {
                host = nil;
            }
            if ([host isKindOfClass:UIView.class]) return host;
        }
    }
    // Fallback that does not depend on the Swift symbol name or KVC.
    UIView *root = [self lcKeyWindow].rootViewController.view;
    UIView *found = [self findViewNamed:@"VirtualWindowsHostView" inView:root depth:12];
    if (found) return found;
    return nil;
}

- (DecoratedAppSceneViewController *)decoratedForWindowView:(UIView *)view {
    id responder = view;
    NSUInteger guard = 0;
    while (responder && ![responder isKindOfClass:UIViewController.class] && guard < 16) {
        responder = [responder nextResponder];
        guard++;
    }
    if ([responder isKindOfClass:DecoratedAppSceneViewController.class]) {
        return responder;
    }
    return nil;
}

#pragma mark - Auto PiP (foreground pre-arm + live guest frames)
// PiP with a video-call content source is only reliable when the controller already
// exists and reports isPictureInPicturePossible=YES *before* the app resigns active.
// Arming while still foreground removes that race entirely.
// LCLivePlugIn lookup by pid can fail on newer iOS, so the source of truth for
// guests is a shared flag plus a Darwin notification. Guests start pushing frames
// themselves; the host only has to receive them.
- (void)broadcastMirrorState:(BOOL)enabled {
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    [defaults setBool:enabled forKey:@"LCMirrorOn"];
    if (!enabled) [defaults setBool:NO forKey:@"LCMirrorActive"];
    [defaults synchronize];
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR("com.kdt.livecontainer.mirror"), NULL, NULL, YES);
    LCPiPLog(@"mirror broadcast=%d", enabled);
}

- (void)broadcastMirrorActive:(BOOL)active {
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    [defaults setBool:active forKey:@"LCMirrorActive"];
    [defaults synchronize];
    [self broadcastMirrorState:YES];
}

- (BOOL)armAutoPiP {
    if (self.autoPipMode && self.pipController) return YES;
    if (![AVPictureInPictureController isPictureInPictureSupported]) {
        LCPiPLog(@"arm: PiP unsupported on this device");
        return NO;
    }
    UIWindow *window = [self lcKeyWindow];
    if (!window) {
        LCPiPLog(@"arm: no key window yet");
        return NO;
    }
    UIView *host = [self autoHostView];
    if (!host) {
        LCPiPLog(@"arm: MultitaskDockManager/windowHostingView unavailable");
        return NO;
    }

    CGSize size = host.bounds.size;
    if (size.width < 2 || size.height < 2) size = window.bounds.size;
    if (size.width < 2 || size.height < 2) {
        LCPiPLog(@"arm: host has zero size");
        return NO;
    }

    [self configurePiPAudioSession];

    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, size.width, size.height)];
    container.backgroundColor = UIColor.systemGray6Color;
    container.clipsToBounds = YES;
    container.layer.anchorPoint = CGPointMake(0, 0);
    container.layer.position = CGPointMake(0, 0);

    // Keep the LiveContainer look as the backdrop, but take the shot with the window
    // host and the dock hidden so window chrome / the bottom bar grabber is not baked in.
    BOOL oldHidden = host.hidden;
    host.hidden = YES;
    UIView *dockView = nil;
    @try {
        Class dockClass = NSClassFromString(@"LiveContainerSwiftUI.MultitaskDockManager");
        if (!dockClass) dockClass = NSClassFromString(@"MultitaskDockManager");
        id dock = [dockClass performSelector:@selector(shared)];
        id dockHost = [dock valueForKey:@"hostingController"];
        dockView = [dockHost valueForKey:@"view"];
    } @catch (__unused NSException *exception) {
        dockView = nil;
    }
    BOOL dockWasHidden = dockView.hidden;
    dockView.hidden = YES;
    if (dockView) {
        [dockView.superview layoutIfNeeded];
    }
    UIImage *background = [self lcSnapshotWindow:window];
    dockView.hidden = dockWasHidden;
    host.hidden = oldHidden;
    if (background) {
        UIImageView *backgroundView = [[UIImageView alloc] initWithFrame:container.bounds];
        backgroundView.contentMode = UIViewContentModeScaleAspectFit;
        backgroundView.image = background;
        [container addSubview:backgroundView];
        self.autoPiPBackgroundView = backgroundView;
    }

    self.autoContainer = container;
    self.autoItems = [NSMutableArray array];
    self.pipVideoCallContentView = container;
    self.autoPiPWindow = window;

    AVPictureInPictureVideoCallViewController *videoCallVC = [AVPictureInPictureVideoCallViewController new];
    videoCallVC.preferredContentSize = LCSquarePiPSize();
    videoCallVC.view.backgroundColor = UIColor.systemGray6Color;
    videoCallVC.view.frame = CGRectMake(0, 0, size.width, size.height);
    [videoCallVC.view addSubview:container];
    self.pipVideoCallViewController = videoCallVC;

    AVPictureInPictureControllerContentSource *source = [[AVPictureInPictureControllerContentSource alloc] initWithActiveVideoCallSourceView:host contentViewController:videoCallVC];
    self.pipController = [[AVPictureInPictureController alloc] initWithContentSource:source];
    self.pipController.delegate = self;
    self.pipController.canStartPictureInPictureAutomaticallyFromInline = NO;   // 禁止系统在进后台时自动起画中画，只允许手动开启
    @try {
        [self.pipController setValue:@1 forKey:@"controlsStyle"];
    } @catch (__unused NSException *exception) {
        LCPiPLog(@"claim: controlsStyle unavailable, ignored");
    }
    [self.pipController addObserver:self forKeyPath:@"isPictureInPicturePossible" options:NSKeyValueObservingOptionNew context:&kAutoPiPPossibleContext];
    [videoCallVC.view.layer addObserver:self forKeyPath:@"bounds" options:NSKeyValueObservingOptionNew context:&kAutoPiPBoundsContext];
    [self applyAutoContainerScale];

    self.autoPipMode = YES;
    self.autoArmed = YES;
    self.autoLiveViews = YES;
    [self syncAutoPiPItems];
    LCPiPLog(@"armed: %.0fx%.0f windows=%lu possible=%d", size.width, size.height,
             (unsigned long)self.autoItems.count, self.pipController.isPictureInPicturePossible);
    return YES;
}

// Live-view mode: reuse the exact mechanism the working single-app PiP uses.
// Each guest scene keeps rendering itself; we only move its content view into the
// Picture in Picture controller and freeze the scene settings so it is not pushed
// offscreen by the host.
- (NSArray<DecoratedAppSceneViewController *> *)decoratedWindowsInHost {
    NSMutableArray *windows = [NSMutableArray array];
    UIView *host = [self autoHostView];
    for (UIView *view in host.subviews) {
        DecoratedAppSceneViewController *decorated = [self decoratedForWindowView:view];
        if (decorated) [windows addObject:decorated];
    }
    return windows;
}

- (NSInteger)attachLiveViews {
    UIView *host = [self autoHostView];
    if (!host || !self.autoContainer) return 0;
    if (!self.autoAttachedViews) self.autoAttachedViews = [NSMutableArray array];
    NSInteger moved = 0;
    for (UIView *view in host.subviews) {
        DecoratedAppSceneViewController *decorated = [self decoratedForWindowView:view];
        if (!decorated || view.hidden) continue;
        AppSceneViewController *svc = decorated.appSceneVC;
        UIView *content = svc.contentView;
        if (!content || content.superview == self.autoContainer) continue;
        UIView *originalSuper = content.superview;
        if (!originalSuper) continue;
        // LC renders the guest scene through the content view's own transform /
        // sublayerTransform. Leave both untouched and only re-parent the view, so the
        // picture keeps the exact scaling it has inside LiveContainer.
        CGRect rect = [originalSuper convertRect:content.frame toView:host];
        if (rect.size.width < 1 || rect.size.height < 1) continue;
        // LiveContainer pins the scene view with anchorPoint (0,0); "center" would
        // therefore mean its top-left corner and push the picture out of the window.
        CGPoint anchor = content.layer.anchorPoint;
        CGPoint originalPosition = content.layer.position;
        [self.autoAttachedViews addObject:@{@"view": content,
                                            @"super": originalSuper,
                                            @"position": [NSValue valueWithCGPoint:originalPosition]}];
        svc.shouldIgnoreSceneUpdates = YES;
        [svc setBackgroundNotificationEnabled:NO];
        [decorated minimizeWindowPiP];
        [self.autoContainer addSubview:content];
        content.layer.position = CGPointMake(CGRectGetMinX(rect) + rect.size.width * anchor.x,
                                             CGRectGetMinY(rect) + rect.size.height * anchor.y);
        moved++;
    }
    NSInteger hidden = 0;
    for (UIView *v in host.subviews) if (v.hidden) hidden++;
    LCPiPLog(@"live views attached: %ld (host subviews=%lu hidden=%ld autoContainer=%d)",
             (long)moved, (unsigned long)host.subviews.count, (long)hidden, self.autoContainer != nil);
    return moved;
}

- (void)detachLiveViews {
    for (NSDictionary *entry in self.autoAttachedViews) {
        UIView *content = entry[@"view"];
        UIView *originalSuper = entry[@"super"];
        NSValue *position = entry[@"position"];
        if (!content || !originalSuper) continue;
        [originalSuper addSubview:content];
        if (position) content.layer.position = position.CGPointValue;
    }
    [self.autoAttachedViews removeAllObjects];
    UIView *host = [self autoHostView];
    for (UIView *view in host.subviews) {
        DecoratedAppSceneViewController *decorated = [self decoratedForWindowView:view];
        if (!decorated) continue;
        AppSceneViewController *svc = decorated.appSceneVC;
        svc.shouldIgnoreSceneUpdates = NO;
        [svc setBackgroundNotificationEnabled:YES];
        [decorated unminimizeWindowPiP];
        [decorated updateVerticalConstraints];
    }
    LCPiPLog(@"live views detached");
}

- (void)startMirroringForItem:(LCPiPWindowItem *)item {
    AppSceneViewController *sceneVC = item.decorated.appSceneVC;
    if (!sceneVC || sceneVC.pid <= 0) return;
    item.lastMirrorRequest = CACurrentMediaTime();
    LCLivePlugIn *process = [LCLivePlugIn processWithPID:sceneVC.pid];
    if (!process) {
        // Expected on newer iOS; guests are driven by the shared flag instead.
        return;
    }
    if (!process.isConnected) {
        LCPiPLog(@"mirror: pid=%d not connected yet", sceneVC.pid);
    }
    [process startMirroring];
    __weak typeof(self) weakSelf = self;
    [process probeWithCompletion:^(NSString *info, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) LCPiPLog(@"probe pid=%d failed: %@", sceneVC.pid, error.localizedDescription);
            else LCPiPLog(@"probe pid=%d -> %@", sceneVC.pid, info);
            (void)weakSelf;
        });
    }];
}

- (void)stopMirroringForItem:(LCPiPWindowItem *)item {
    AppSceneViewController *sceneVC = item.decorated.appSceneVC;
    if (!sceneVC || sceneVC.pid <= 0) return;
    [[LCLivePlugIn processWithPID:sceneVC.pid] stopMirroring];
}

// The PiP window is much smaller than the mirrored LC screen; without this the
// container keeps full-screen size and only its top-left corner is visible.
- (void)applyAutoContainerScale {
    UIView *container = self.autoContainer;
    UIView *pipView = self.pipVideoCallViewController.view;
    if (!container || !pipView) return;
    CGRect bounds = pipView.bounds;
    CGSize content = container.bounds.size;
    if (bounds.size.width < 2 || bounds.size.height < 2 || content.width < 2 || content.height < 2) return;
    BOOL fullContent = [NSUserDefaults.lcSharedDefaults boolForKey:@"LCPiPFullContent"];
    CGFloat scale = fullContent
        ? MIN(bounds.size.width / content.width, bounds.size.height / content.height)
        : MAX(bounds.size.width / content.width, bounds.size.height / content.height);
    // 内容跟随窗口尺寸之外，再按系数整体放大（字更大，边缘多裁一点）
    NSNumber *zoomNum = [NSUserDefaults.lcSharedDefaults objectForKey:@"LCPiPContentZoom"];
    CGFloat zoom = zoomNum ? zoomNum.doubleValue : 1.15;
    scale *= zoom;
    CGFloat dx = (bounds.size.width - content.width * scale) * 0.5;
    CGFloat dy = (bounds.size.height - content.height * scale) * 0.5;
    CGAffineTransform transform = CGAffineTransformMakeScale(scale, scale);
    transform = CGAffineTransformTranslate(transform, dx / scale, dy / scale);
    container.transform = transform;
}

- (void)syncAutoPiPItems {
    UIView *host = [self autoHostView];
    UIView *container = self.autoContainer;
    if (!host || !container || !self.autoPipMode) return;
    NSMutableArray<LCPiPWindowItem *> *live = [NSMutableArray array];
    for (UIView *view in host.subviews) {
        DecoratedAppSceneViewController *decorated = [self decoratedForWindowView:view];
        if (!decorated) continue;
        LCPiPWindowItem *item = nil;
        for (LCPiPWindowItem *existing in self.autoItems) {
            if (existing.decorated == decorated) {
                item = existing;
                break;
            }
        }
        if (!item) {
            item = [LCPiPWindowItem new];
            item.decorated = decorated;
            item.imageView = [[UIImageView alloc] initWithFrame:CGRectZero];
            item.imageView.contentMode = UIViewContentModeScaleToFill;
            item.imageView.clipsToBounds = YES;
            item.imageView.backgroundColor = UIColor.clearColor;
            [container addSubview:item.imageView];
            LCPiPLog(@"slot %@ frame=%@ content=%@", decorated.title,
                     NSStringFromCGRect(item.imageView.frame), NSStringFromCGRect(container.bounds));
            UIImage *cached = self.autoFrameCache[@(decorated.appSceneVC.pid)];
            if (cached) item.imageView.image = cached;
            [self startMirroringForItem:item];
            LCPiPLog(@"window slot added: %@ pid=%d", decorated.title, decorated.appSceneVC.pid);
        }
        CGRect rect = CGRectZero;
        if (decorated.contentView) {
            rect = [decorated.contentView convertRect:decorated.contentView.bounds toView:host];
        }
        if (rect.size.width < 1 || rect.size.height < 1) {
            rect = [view convertRect:view.bounds toView:host];
        }
        if (rect.size.width < 1 || rect.size.height < 1) {
            rect = view.frame;
        }
        if (rect.size.width < 1 || rect.size.height < 1) {
            // Never leave a zero slot: fall back to the whole mirror area.
            rect = CGRectMake(0, 0, host.bounds.size.width, host.bounds.size.height);
        }
        item.imageView.frame = rect;
        BOOL hidden = view.hidden || view.alpha < 0.05;
        item.imageView.hidden = hidden;
        [live addObject:item];
    }
    for (LCPiPWindowItem *existing in self.autoItems) {
        if (![live containsObject:existing]) {
            [self stopMirroringForItem:existing];
            [existing.imageView removeFromSuperview];
        }
    }
    self.autoItems = live;
}

- (void)startAutoFramePipeline {
    if (self.autoFrameTimer) return;
    dispatch_queue_t queue = dispatch_queue_create("com.kdt.livecontainer.autopip.frames", DISPATCH_QUEUE_SERIAL);
    dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, queue);
    uint64_t interval = NSEC_PER_SEC / 15;
    dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, 0), interval, interval / 2);
    __weak typeof(self) weakSelf = self;
    dispatch_source_set_event_handler(timer, ^{
        PiPManager *strongSelf = weakSelf;
        if (!strongSelf) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            [strongSelf captureAutoPiPFrames];
        });
    });
    dispatch_resume(timer);
    self.autoFrameTimer = timer;
    LCPiPLog(@"layout ticker started (15 fps)");
}

- (void)stopAutoFramePipeline {
    if (!self.autoFrameTimer) return;
    dispatch_source_cancel(self.autoFrameTimer);
    self.autoFrameTimer = nil;
    for (LCPiPWindowItem *item in self.autoItems) {
        item.requestInFlight = NO;
    }
    LCPiPLog(@"frame pipeline stopped (%lu frames)", (unsigned long)self.autoFrameCount);
}

- (void)handleLiveFrame:(NSNotification *)notification {
    if (!self.autoPipMode) return;
    NSNumber *framePid = notification.userInfo[@"pid"];
    NSData *jpeg = notification.userInfo[@"jpeg"];
    if (![framePid isKindOfClass:NSNumber.class] || ![jpeg isKindOfClass:NSData.class]) return;
    int pid = framePid.intValue;
    NSString *bundleId = notification.userInfo[@"bundle"];
    if (![bundleId isKindOfClass:NSString.class]) bundleId = @"";
    __weak typeof(self) weakSelf = self;
    // Decode off the main thread: lazy JPEG decoding during the CA commit is what
    // makes the mirrored window stutter.
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INTERACTIVE, 0), ^{
        PiPManager *strongSelf = weakSelf;
        if (!strongSelf) return;
        UIImage *image = [strongSelf decodedImageFromData:jpeg];
        if (!image) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!strongSelf.autoPipMode) return;
            if (strongSelf.autoFrameCache.count > 8) [strongSelf.autoFrameCache removeAllObjects];
            strongSelf.autoFrameCache[@(pid)] = image;
            [strongSelf applyFrameImage:image bundleId:bundleId pid:pid size:jpeg.length];
        });
    });
}


// pid from PluginKit can differ from the real guest pid; the bundle id is stable.
- (void)applyFrameImage:(UIImage *)image bundleId:(NSString *)bundleId pid:(int)pid size:(NSUInteger)bytes {
    if (!self.autoPipMode || !image) return;
    LCPiPWindowItem *target = nil;
    for (LCPiPWindowItem *item in self.autoItems) {
        AppSceneViewController *svc = item.decorated.appSceneVC;
        if (bundleId.length && [svc.bundleId isEqualToString:bundleId]) { target = item; break; }
    }
    if (!target) {
        for (LCPiPWindowItem *item in self.autoItems) {
            if (item.decorated.appSceneVC.pid == pid) { target = item; break; }
        }
    }
    if (!target) {
        for (LCPiPWindowItem *item in self.autoItems) {
            if (!item.imageView.image) { target = item; break; }
        }
    }
    if (!target) return;
    target.imageView.image = image;
    self.autoFrameCount++;
    if ((self.autoFrameCount % 300) == 1) {
        LCPiPLog(@"frames=%lu (pid=%d)", (unsigned long)self.autoFrameCount, pid);
    }
    if (!self.autoLoggedFirstFrame) {
        self.autoLoggedFirstFrame = YES;
        LCPiPLog(@"first live frame: pid=%d %.0fx%.0f %lu bytes bundle=%@", pid,
                 image.size.width, image.size.height, (unsigned long)bytes, bundleId);
    }
}

- (NSString *)mirrorDirectory {
    NSURL *group = [[NSFileManager defaultManager] containerURLForSecurityApplicationGroupIdentifier:LCSharedUtils.appGroupID];
    if (!group) return nil;
    return [group.path stringByAppendingPathComponent:@"pip"];
}

- (void)pollMirrorFiles {
    if (!self.autoPipMode) return;
    NSString *dir = [self mirrorDirectory];
    if (!dir) return;
    NSArray *names = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:dir error:nil];
    if (names.count == 0) return;
    for (NSString *name in names) {
        if (![name.pathExtension.lowercaseString isEqualToString:@"jpg"]) continue;
        NSString *path = [dir stringByAppendingPathComponent:name];
        NSDictionary *attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil];
        NSDate *modified = attributes[NSFileModificationDate];
        if (!modified) continue;
        NSNumber *stamp = @(modified.timeIntervalSince1970);
        if ([self.autoMirrorStamps[name] isEqual:stamp]) continue;
        self.autoMirrorStamps[name] = stamp;
        NSString *bundleId = name.stringByDeletingPathExtension;
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INTERACTIVE, 0), ^{
            PiPManager *strongSelf = weakSelf;
            NSData *data = [NSData dataWithContentsOfFile:path];
            UIImage *image = data.length ? [strongSelf decodedImageFromData:data] : nil;
            if (!image) return;
            dispatch_async(dispatch_get_main_queue(), ^{
                [strongSelf applyFrameImage:image bundleId:bundleId pid:0 size:data.length];
            });
        });
    }
}

- (UIImage *)decodedImageFromData:(NSData *)data {
    UIImage *image = [UIImage imageWithData:data];
    if (!image) return nil;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = image.scale;
    format.opaque = YES;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:image.size format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [image drawInRect:CGRectMake(0, 0, image.size.width, image.size.height)];
    }];
}

- (void)layoutAttachedLiveViews {
    UIView *host = [self autoHostView];
    if (!host || !self.autoContainer) return;
    for (NSDictionary *entry in self.autoAttachedViews) {
        UIView *content = entry[@"view"];
        UIView *originalSuper = entry[@"super"];
        if (!content || !originalSuper) continue;
        CGRect rect = [originalSuper convertRect:originalSuper.bounds toView:host];
        if (rect.size.width < 1 || rect.size.height < 1) continue;
        CGPoint anchor = content.layer.anchorPoint;
        content.layer.position = CGPointMake(CGRectGetMinX(rect) + rect.size.width * anchor.x,
                                             CGRectGetMinY(rect) + rect.size.height * anchor.y);
    }
}

- (void)captureAutoPiPFrames {
    // Frames are pushed by each guest process; this tick keeps the layout slots in
    // sync, re-asks quiet streams, and collects guest-side window diagnostics.
    if (!self.autoPipMode) return;
    [self syncAutoPiPItems];
    if (self.autoLiveViews) [self layoutAttachedLiveViews];
    [self pollMirrorFiles];
    CFTimeInterval now = CACurrentMediaTime();
    for (LCPiPWindowItem *item in self.autoItems) {
        if (item.imageView.image) continue;
        if (now - item.lastMirrorRequest < 2.0) continue;
        [self startMirroringForItem:item];
    }
    if (now - self.autoLastProbe > 2.0) {
        self.autoLastProbe = now;
        NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
        [defaults setObject:@(now) forKey:@"LCMirrorProbe"];
        [defaults synchronize];
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                             CFSTR("com.kdt.livecontainer.mirror"), NULL, NULL, YES);
    }
    NSString *probeResult = [NSUserDefaults.lcSharedDefaults stringForKey:@"LCMirrorProbeResult"];
    if (probeResult.length && ![probeResult isEqualToString:self.autoLastProbeResult]) {
        self.autoLastProbeResult = probeResult;
        LCPiPLog(@"guest probe: %@", probeResult);
    }
}

- (void)beginAutoBackgroundTask {
    if (self.autoBackgroundTask != UIBackgroundTaskInvalid) return;
    __weak typeof(self) weakSelf = self;
    self.autoBackgroundTask = [[UIApplication sharedApplication] beginBackgroundTaskWithName:@"LCAutoPiPStart" expirationHandler:^{
        [weakSelf endAutoBackgroundTask];
    }];
}

- (void)endAutoBackgroundTask {
    if (self.autoBackgroundTask == UIBackgroundTaskInvalid) return;
    [[UIApplication sharedApplication] endBackgroundTask:self.autoBackgroundTask];
    self.autoBackgroundTask = UIBackgroundTaskInvalid;
}

- (void)attemptAutoPiPStart:(NSString *)reason {
    if (!self.pipController || self.pipController.isPictureInPictureActive) return;
    // Once the system has begun the transition, more start calls only cancel it
    // and produce AVKitErrorDomain -1001. Wait for didStart / failedToStart.
    if (self.autoTransitionStarted) return;
    CFTimeInterval now = CACurrentMediaTime();
    if (now - self.autoLastStartCall < 1.2) return;
    self.autoLastStartCall = now;
    if (!self.autoPipMode && ![self armAutoPiP]) return;
    // A controller that never reports "possible" is dead weight; rebuild it once.
    if (!self.pipController.isPictureInPicturePossible && self.autoRearmCount < 1 &&
        CACurrentMediaTime() - self.autoStartAttemptTime > 1.5) {
        self.autoRearmCount++;
        LCPiPLog(@"never became possible, rebuilding controller once (%@)", reason);
        [self restoreAutoPiP];
        if (![self armAutoPiP]) return;
        self.autoPendingStart = YES;
        [self startAutoFramePipeline];
    }
    [self syncAutoPiPItems];
    [self configurePiPAudioSession];
    self.autoLastError = nil;
    self.autoStartAttemptTime = CACurrentMediaTime();
    LCPiPLog(@"start(%@): possible=%d windows=%lu frames=%lu", reason,
             self.pipController.isPictureInPicturePossible, (unsigned long)self.autoItems.count,
             (unsigned long)self.autoFrameCount);
    [self.pipController startPictureInPicture];
}

// Called from AppDelegate on didBecomeActive so the controller is already warm.
- (void)prepareAutoPiP {
    if (self.pipController.isPictureInPictureActive && !self.autoPipMode) return;
    if (self.autoPipMode) return;
    if (![self armAutoPiP]) {
        __weak typeof(self) weakSelf = self;
        NSArray<NSNumber *> *delays = @[@0.5, @1.5, @3.0];
        for (NSNumber *delay in delays) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay.doubleValue * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [weakSelf armAutoPiP];
            });
        }
    }
}

- (void)startAutoPiP {
    LCPiPLog(@"startAutoPiP called from: %@", [[NSThread callStackSymbols] componentsJoinedByString:@" <- "]);
    CFTimeInterval requestNow = CACurrentMediaTime();
    if (requestNow - self.autoLastStartRequest < 1.0) return;
    self.autoLastStartRequest = requestNow;
    if (self.pipController.isPictureInPictureActive && self.autoPipMode) {
        LCPiPLog(@"start ignored: auto PiP already active");
        return;
    }
    if (self.pipController.isPictureInPictureActive && !self.autoPipMode) {
        // The user is running the single-app PiP. Leave it alone; taking it over
        // produced the white-screen fight between two PiP sessions.
        LCPiPLog(@"start ignored: single-app PiP owns the session");
        return;
    }
    if (![self armAutoPiP]) {
        LCPiPLog(@"start aborted: arm failed");
        return;
    }
    [self startAutoFramePipeline];
    self.autoPendingStart = YES;
    self.autoRearmCount = 0;
    self.autoTransitionStarted = NO;
    self.autoFrameCount = 0;
    [self beginAutoBackgroundTask];
    [self attemptAutoPiPStart:@"initial"];

    __weak typeof(self) weakSelf = self;
    NSArray<NSNumber *> *delays = @[@1.2, @2.5, @4.0];
    for (NSNumber *delay in delays) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay.doubleValue * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            PiPManager *strongSelf = weakSelf;
            if (!strongSelf || !strongSelf.autoPendingStart) return;
            if (strongSelf.pipController.isPictureInPictureActive) return;
            [strongSelf attemptAutoPiPStart:[NSString stringWithFormat:@"retry %.2fs", delay.doubleValue]];
        });
    }
}

#pragma mark - Single app PiP (unchanged behaviour)
- (void)startPiPWithVC:(AppSceneViewController*)vc {
    if (self.autoPipMode) {
        self.autoPendingStart = NO;
        if (self.pipController.isPictureInPictureActive) {
            [self.pipController stopPictureInPicture];
        }
        [self restoreAutoPiP];
    }
    [self.pipController stopPictureInPicture];
    if(self.displayingVC) {
        [self.displayingDecoratedVC unminimizeWindowPiP];
        [self pictureInPictureControllerDidStopPictureInPicture:self.pipController];
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)([self.pipController isPictureInPictureActive] * 0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        self.displayingVC = vc;
        self.pipVideoCallViewController = [AVPictureInPictureVideoCallViewController new];
        self.pipVideoCallViewController.preferredContentSize = LCSquarePiPSize();
        if(vc.usesHostingControllerAPI) {
            self.pipVideoCallContentView = [[UIView alloc] initWithFrame:self.pipVideoCallViewController.view.bounds];
            self.pipVideoCallContentView.layer.anchorPoint = CGPointMake(0, 0);
            self.pipVideoCallContentView.layer.position = CGPointMake(0, 0);
            [self.pipVideoCallViewController.view addSubview:self.pipVideoCallContentView];
        } else {
            self.pipVideoCallContentView = vc.contentView;
        }
        AVPictureInPictureControllerContentSource* contentSource =  [[AVPictureInPictureControllerContentSource alloc] initWithActiveVideoCallSourceView:vc.view contentViewController:self.pipVideoCallViewController];
        self.pipController = [[AVPictureInPictureController alloc] initWithContentSource:contentSource];
        self.pipController.canStartPictureInPictureAutomaticallyFromInline = NO;   // 禁止系统在进后台时自动起画中画，只允许手动开启
        self.pipController.delegate = self;
        [self.pipController setValue:@1 forKey:@"controlsStyle"];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self.pipController startPictureInPicture];
        });
    });
}

- (void)stopAutoPiPIfNeeded {
    if (!self.autoPipMode) return;
    // 手动结束模式：画中画开启期间回前台不停（用户可能只是想操作容器）。
    // 只有系统回调（点 X / 返回 App 按钮）或 LiveContainer 里的画中画图标才会真正停止。
    if (self.pipController.isPictureInPictureActive) {
        LCPiPLog(@"foreground: keep PiP alive (manual stop mode)");
        return;
    }
    if (!self.autoPendingStart) {
        [self restoreAutoPiP];
    }
}

- (void)pictureInPictureController:(AVPictureInPictureController *)controller
    restoreUserInterfaceForPictureInPictureStopWithCompletionHandler:(void (^)(BOOL restored))completionHandler {
    LCPiPLog(@"restore UI requested (auto=%d)", self.autoPipMode);
    if (completionHandler) completionHandler(YES);
}

- (void)restoreAutoPiP {
    if (self.autoLiveViews) {
        [self detachLiveViews];
        self.autoLiveViews = NO;
    }
    [self.autoAttachedViews removeAllObjects];
    [self stopAutoFramePipeline];
    for (LCPiPWindowItem *item in self.autoItems) {
        [self stopMirroringForItem:item];
        [item.imageView removeFromSuperview];
    }
    [self.autoItems removeAllObjects];
    self.autoLoggedFirstFrame = NO;
    self.autoItems = nil;
    [self.autoPiPBackgroundView removeFromSuperview];
    self.autoPiPBackgroundView = nil;
    [self.autoContainer removeFromSuperview];
    self.autoContainer = nil;
    self.autoPiPWindow = nil;
    self.autoPipSaved = nil;
    self.autoPipMode = NO;
    self.autoArmed = NO;
    self.autoPendingStart = NO;
    self.autoTransitionStarted = NO;
    if (self.pipController) {
        @try {
            [self.pipController removeObserver:self forKeyPath:@"isPictureInPicturePossible"];
        } @catch (__unused NSException *exception) {
        }
    }
    if (self.pipVideoCallViewController) {
        @try {
            [self.pipVideoCallViewController.view.layer removeObserver:self forKeyPath:@"bounds" context:&kAutoPiPBoundsContext];
        } @catch (__unused NSException *exception) {
        }
    }
    if (!self.displayingVC) {
        self.pipVideoCallContentView = nil;
        self.pipVideoCallViewController = nil;
        self.pipController = nil;
    }
    [self endAutoBackgroundTask];
    [self broadcastMirrorState:NO];
    // Drop stale frame files so the next session cannot show an old picture.
    NSString *dir = [self mirrorDirectory];
    if (dir) {
        for (NSString *name in [[NSFileManager defaultManager] contentsOfDirectoryAtPath:dir error:nil]) {
            if ([name.pathExtension.lowercaseString isEqualToString:@"jpg"]) {
                [[NSFileManager defaultManager] removeItemAtPath:[dir stringByAppendingPathComponent:name] error:nil];
            }
        }
    }
    [self.autoMirrorStamps removeAllObjects];
}

- (void)stopPiP {
    [self.pipController stopPictureInPicture];
}

// PIP delegate
- (void)pictureInPictureControllerWillStartPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    if (self.autoPipMode) {
        self.autoTransitionStarted = YES;
        if (self.autoLiveViews) {
            [self attachLiveViews];
            [self applyAutoContainerScale];
        }
        LCPiPLog(@"willStart (auto)");
        return;
    }
    [self.displayingDecoratedVC minimizeWindowPiP];
    if(self.displayingVC.usesHostingControllerAPI) {
        self.pipVideoCallContentView.frame = CGRectMake(0, 0, self.displayingVC.view.bounds.size.width, self.displayingVC.view.bounds.size.height);
        self.pipVideoCallViewController.additionalSafeAreaInsets = self.displayingVC.view.safeAreaInsets;
        [self.pipVideoCallContentView addSubview:self.displayingVC.contentView];
    } else {
        self.displayingVC.contentView.frame = CGRectMake(0, 0, self.displayingVC.view.bounds.size.width, self.displayingVC.view.bounds.size.height);
    }
    [self.pipVideoCallViewController.view addSubview:self.pipVideoCallContentView];
    [self.pipVideoCallViewController.view.layer addObserver:self
                                forKeyPath:@"bounds"
                                   options:NSKeyValueObservingOptionNew
                                   context:NULL];
    self.pipVideoCallViewController.preferredContentSize = LCSquarePiPSize();
    self.pipVideoCallViewController.view.backgroundColor = UIColor.blackColor;
    if (self.pipVideoCallContentView) self.pipVideoCallContentView.backgroundColor = UIColor.blackColor;
    [self.displayingVC setBackgroundNotificationEnabled:false];
    self.displayingVC.shouldIgnoreSceneUpdates = YES;
}

- (void)pictureInPictureControllerDidStartPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    if (self.autoPipMode) {
        self.autoPendingStart = NO;
        self.autoTransitionStarted = NO;
        if (self.autoLiveViews) {
            NSInteger moved = [self attachLiveViews];
            if (moved == 0) {
                __weak typeof(self) ws = self;
                NSArray *delays = @[@0.45, @1.2];
                for (NSNumber *d in delays) {
                    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(d.doubleValue * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                        if (!ws.autoPipMode) return;
                        NSInteger again = [ws attachLiveViews];
                        LCPiPLog(@"attach retry %.1fs -> %ld", d.doubleValue, (long)again);
                    });
                }
            }
        }
        [self applyAutoContainerScale];
        [self startAutoFramePipeline];
        [self endAutoBackgroundTask];
        // 恢复 AutoPiP v10 删掉的镜像标志写入：guest 侧 LivePlugIn 靠它全速推流，
        // AutoClick 的画中画保活也靠它识别镜像态。不写则 LCMirrorActive 恒 NO。
        [self broadcastMirrorActive:YES];
        self.pipVideoCallViewController.view.backgroundColor = UIColor.blackColor;
        if (self.autoContainer) self.autoContainer.backgroundColor = UIColor.blackColor;
        CGSize pipBounds = self.pipVideoCallViewController.view.bounds.size;
        CGSize want = LCSquarePiPSize();
        [self dumpPiPPrivateAPI];
        [self attemptEnlargePiPWindow:@"auto"];
        LCPiPLog(@"PiP did start (auto), windows=%lu want=%.0fx%.0f got=%.0fx%.0f screen=%.0fx%.0f",
                 (unsigned long)self.autoItems.count, want.width, want.height,
                 pipBounds.width, pipBounds.height,
                 UIScreen.mainScreen.bounds.size.width, UIScreen.mainScreen.bounds.size.height);
        [self notifyAutoPiPState];
    }
}

- (void)pictureInPictureControllerWillStopPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    if (self.autoPipMode) { LCPiPLog(@"willStop (auto)"); return; }
    self.displayingVC.shouldIgnoreSceneUpdates = NO;
    [self.displayingDecoratedVC unminimizeWindowPiP];
}

- (void)pictureInPictureControllerDidStopPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    if (self.autoPipMode) {
        LCPiPLog(@"didStop (auto)");
        [self restoreAutoPiP];
        [self notifyAutoPiPState];
        return;
    }
    self.autoPendingStart = NO;
    [self.displayingVC.view insertSubview:self.displayingVC.contentView atIndex:0];
    [self.displayingVC setBackgroundNotificationEnabled:true];
    // resize if needed (eg orientation differs)
    [self.displayingDecoratedVC updateVerticalConstraints];

    self.pipVideoCallContentView.transform = CGAffineTransformIdentity;
    if([NSUserDefaults.lcSharedDefaults boolForKey:@"LCAutoEndPiP"]) {
        self.pipController = nil;
        self.pipVideoCallViewController = nil;
    }
}

- (void)pictureInPictureController:(AVPictureInPictureController *)pictureInPictureController failedToStartPictureInPictureWithError:(NSError *)error {
    self.autoTransitionStarted = NO;
    self.autoLastError = [NSString stringWithFormat:@"%@ (%@ %ld)", error.localizedDescription, error.domain, (long)error.code];
    LCPiPLog(@"failed to start: %@", self.autoLastError);
}

- (void)observeValueForKeyPath:(NSString*)keyPath ofObject:(NSObject*)object change:(NSDictionary<NSString *,id> *) change context:(void *) context {
    if (context == &kAutoPiPPossibleContext) {
        BOOL possible = [change[NSKeyValueChangeNewKey] boolValue];
        LCPiPLog(@"isPictureInPicturePossible=%d (pending=%d)", possible, self.autoPendingStart);
        if (possible && self.autoPendingStart && self.pipController && !self.pipController.isPictureInPictureActive) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [self attemptAutoPiPStart:@"kvo-possible"];
            });
        }
        return;
    }
    if (context == &kAutoPiPBoundsContext) {
        [self applyAutoContainerScale];
        return;
    }
    CGRect rect = [change[@"new"] CGRectValue];
    CGSize content = self.displayingVC.contentView.bounds.size;
    if (content.width < 2 || content.height < 2) return;
    BOOL fullContent = [NSUserDefaults.lcSharedDefaults boolForKey:@"LCPiPFullContent"];
    CGFloat scale = fullContent
        ? MIN(rect.size.width / content.width, rect.size.height / content.height)
        : MAX(rect.size.width / content.width, rect.size.height / content.height);
    NSNumber *zoomNum = [NSUserDefaults.lcSharedDefaults objectForKey:@"LCPiPContentZoom"];
    CGFloat zoom = zoomNum ? zoomNum.doubleValue : 1.15;
    scale *= zoom;
    if (self.displayingVC.usesHostingControllerAPI) scale /= MAX(0.0001, self.displayingVC.scaleRatio);
    self.pipVideoCallContentView.transform = CGAffineTransformMakeScale(scale, scale);
    if (self.displayingVC.usesHostingControllerAPI) {
        // anchorPoint 是 (0,0)，用 position 把内容摆到居中
        CGFloat dx = (rect.size.width - content.width * scale) * 0.5;
        CGFloat dy = (rect.size.height - content.height * scale) * 0.5;
        self.pipVideoCallContentView.layer.position = CGPointMake(dx, dy);
    }
}

- (void)pictureInPictureController:(AVPictureInPictureController *)controller setPlaying:(BOOL)playing {}
- (CMTimeRange)pictureInPictureControllerTimeRangeForPlayback:(AVPictureInPictureController *)controller {
    return CMTimeRangeMake(kCMTimeZero, kCMTimePositiveInfinity);
}
- (BOOL)pictureInPictureControllerIsPlaybackPaused:(AVPictureInPictureController *)controller { return NO; }
- (void)pictureInPictureController:(AVPictureInPictureController *)controller didTransitionToRenderSize:(CMVideoDimensions)newRenderSize {}
- (void)pictureInPictureController:(AVPictureInPictureController *)controller skipByInterval:(CMTime)skipInterval completionHandler:(void (^)(void))completionHandler { if (completionHandler) completionHandler(); }

@end