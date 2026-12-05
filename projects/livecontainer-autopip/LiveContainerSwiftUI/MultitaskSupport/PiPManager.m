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

API_AVAILABLE(ios(16.0))
@interface PiPManager() <AVPictureInPictureSampleBufferPlaybackDelegate>
@property(nonatomic, strong) UIView *pipVideoCallContentView;
@property(nonatomic, strong) AVPictureInPictureVideoCallViewController *pipVideoCallViewController;
@property(nonatomic, strong) AVPictureInPictureController *pipController;
@property(nonatomic) AppSceneViewController* displayingVC;
@property(nonatomic) BOOL autoPipMode;
@property(nonatomic, strong) NSMutableArray<NSDictionary*>* autoPipSaved;
@property(nonatomic, strong) NSTimer *autoPiPTimer;
@property(nonatomic, strong) UIImageView *autoPiPSnapshotView;
@property(nonatomic, strong) NSMutableArray<UIView*> *autoPiPSnapshotViews;
@property(nonatomic, strong) AVSampleBufferDisplayLayer *autoPiPLayer;
@property(nonatomic, strong) UIView *autoPiPLayerHost;
@property(nonatomic, weak) UIWindow *autoPiPWindow;
@property(nonatomic, strong) UIView *autoPiPHostView;
@property(nonatomic, weak) UIView *autoPiPHostSuper;
@property(nonatomic) NSUInteger autoPiPHostIndex;
@property(nonatomic) CGRect autoPiPHostFrame;
@property(nonatomic, strong) UIImageView *autoPiPBackgroundView;
@end


@implementation PiPManager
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
    return self;
}

- (void)startPiPWithVC:(AppSceneViewController*)vc {
    [self.pipController stopPictureInPicture];
    if(self.displayingVC) {
        [self.displayingDecoratedVC unminimizeWindowPiP];
        [self pictureInPictureControllerDidStopPictureInPicture:self.pipController];
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)([self.pipController isPictureInPictureActive] * 0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        self.displayingVC = vc;
        self.pipVideoCallViewController = [AVPictureInPictureVideoCallViewController new];
        self.pipVideoCallViewController.preferredContentSize = vc.view.bounds.size;
        if(vc.usesHostingControllerAPI) {
            self.pipVideoCallContentView = [[UIView alloc] initWithFrame:self.pipVideoCallViewController.view.bounds];
            //self.pipVideoCallContentView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            self.pipVideoCallContentView.layer.anchorPoint = CGPointMake(0, 0);
            self.pipVideoCallContentView.layer.position = CGPointMake(0, 0);
            [self.pipVideoCallViewController.view addSubview:self.pipVideoCallContentView];
        } else {
            self.pipVideoCallContentView = vc.contentView;
        }
        AVPictureInPictureControllerContentSource* contentSource =  [[AVPictureInPictureControllerContentSource alloc] initWithActiveVideoCallSourceView:vc.view contentViewController:self.pipVideoCallViewController];
        self.pipController = [[AVPictureInPictureController alloc] initWithContentSource:contentSource];
        self.pipController.canStartPictureInPictureAutomaticallyFromInline = YES;
        self.pipController.delegate = self;
        [self.pipController setValue:@1 forKey:@"controlsStyle"];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self.pipController startPictureInPicture];
        });
    });

}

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
}

- (UIImage *)lcSnapshotWindow:(UIWindow *)window {
    if (!window || window.bounds.size.width < 1 || window.bounds.size.height < 1) return nil;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:window.bounds.size];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [window.layer renderInContext:ctx.CGContext];
    }];
}

- (void)updateAutoPiPSnapshot {
    if (!self.autoPipMode || !self.autoPiPSnapshotView) return;
    UIImage *img = [self lcSnapshotWindow:self.autoPiPWindow];
    if (img) self.autoPiPSnapshotView.image = img;
}

- (void)enqueueAutoPiPFrame {
    if (!self.autoPipMode || !self.autoPiPLayer) return;
    UIWindow *window = self.autoPiPWindow;
    if (!window) return;
    BOOL hostHidden = self.autoPiPLayerHost.hidden;
    self.autoPiPLayerHost.hidden = YES;
    UIImage *img = [self lcSnapshotWindow:window];
    self.autoPiPLayerHost.hidden = hostHidden;
    if (!img) return;
    CGFloat scale = 2.0;
    size_t w = (size_t)(img.size.width * scale);
    size_t h = (size_t)(img.size.height * scale);
    if (w < 2 || h < 2) return;
    NSDictionary *attrs = @{(id)kCVPixelBufferIOSurfacePropertiesKey: @{}};
    CVPixelBufferRef px = NULL;
    if (CVPixelBufferCreate(kCFAllocatorDefault, w, h, kCVPixelFormatType_32BGRA, (__bridge CFDictionaryRef)attrs, &px) != kCVReturnSuccess || !px) return;
    CVPixelBufferLockBaseAddress(px, 0);
    void *base = CVPixelBufferGetBaseAddress(px);
    size_t bytesPerRow = CVPixelBufferGetBytesPerRow(px);
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(base, w, h, 8, bytesPerRow, cs, kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
    CGColorSpaceRelease(cs);
    if (ctx) {
        CGContextDrawImage(ctx, CGRectMake(0, 0, w, h), img.CGImage);
        CGContextRelease(ctx);
    }
    CVPixelBufferUnlockBaseAddress(px, 0);
    CMVideoFormatDescriptionRef fmt = NULL;
    if (CMVideoFormatDescriptionCreateForImageBuffer(kCFAllocatorDefault, px, &fmt) != noErr) {
        CVPixelBufferRelease(px);
        return;
    }
    CMSampleTimingInfo timing = { CMTimeMake(1, 30), CMClockGetTime(CMClockGetHostTimeClock()), kCMTimeInvalid };
    CMSampleBufferRef sb = NULL;
    OSStatus st = CMSampleBufferCreateReadyWithImageBuffer(kCFAllocatorDefault, px, fmt, &timing, &sb);
    CFRelease(fmt);
    CVPixelBufferRelease(px);
    if (st != noErr || !sb) return;
    CFArrayRef attachments = CMSampleBufferGetSampleAttachmentsArray(sb, true);
    if (attachments && CFArrayGetCount(attachments) > 0) {
        CFMutableDictionaryRef d = (CFMutableDictionaryRef)CFArrayGetValueAtIndex(attachments, 0);
        CFDictionarySetValue(d, kCMSampleAttachmentKey_DisplayImmediately, kCFBooleanTrue);
    }
    if ([self.autoPiPLayer respondsToSelector:@selector(enqueueSampleBuffer:)]) {
        [self.autoPiPLayer enqueueSampleBuffer:sb];
    } else {
        AVSampleBufferVideoRenderer *renderer = self.autoPiPLayer.sampleBufferRenderer;
        if (renderer.status == AVQueuedSampleBufferRenderingStatusFailed) [renderer flush];
        [renderer enqueueSampleBuffer:sb];
    }
    CFRelease(sb);
}

- (void)refreshAutoPiPSnapshots {
    if (!self.autoPipMode || !self.autoPiPBackgroundView) return;
    for (UIView *v in self.autoPiPSnapshotViews) [v removeFromSuperview];
    [self.autoPiPSnapshotViews removeAllObjects];
    UIView *container = self.pipVideoCallContentView;
    if (!container) return;
    Class dockClass = NSClassFromString(@"LiveContainerSwiftUI.MultitaskDockManager");
    if (!dockClass) dockClass = NSClassFromString(@"MultitaskDockManager");
    id dock = [dockClass performSelector:@selector(shared)];
    UIView *host = [dock valueForKey:@"windowHostingView"];
    if (!host) return;
    for (UIView *v in host.subviews) {
        UIView *snap = [v snapshotViewAfterScreenUpdates:NO];
        if (!snap) continue;
        snap.frame = v.frame;
        [container addSubview:snap];
        [self.autoPiPSnapshotViews addObject:snap];
    }
}

- (void)startAutoPiP {
    if (self.autoPipMode) {
        if (self.pipController.isPictureInPictureActive) return;
        [self restoreAutoPiP];
    }
    if (self.pipController.isPictureInPictureActive) return;
    UIWindow *window = [self lcKeyWindow];
    if (!window) return;
    Class dockClass = NSClassFromString(@"LiveContainerSwiftUI.MultitaskDockManager");
    if (!dockClass) dockClass = NSClassFromString(@"MultitaskDockManager");
    id dock = [dockClass performSelector:@selector(shared)];
    UIView *host = [dock valueForKey:@"windowHostingView"];
    if (!host || host.subviews.count == 0) return;
    [self configurePiPAudioSession];

    BOOL oldHidden = host.hidden;
    host.hidden = YES;
    UIImage *bg = [self lcSnapshotWindow:window];
    host.hidden = oldHidden;

    self.autoPiPSnapshotViews = [NSMutableArray array];
    self.autoPiPWindow = window;
    self.autoPipMode = YES;

    UIView *container = [[UIView alloc] initWithFrame:host.bounds];
    container.clipsToBounds = YES;
    container.backgroundColor = UIColor.blackColor;
    if (bg) {
        self.autoPiPBackgroundView = [[UIImageView alloc] initWithFrame:container.bounds];
        self.autoPiPBackgroundView.contentMode = UIViewContentModeScaleAspectFit;
        self.autoPiPBackgroundView.image = bg;
        [container addSubview:self.autoPiPBackgroundView];
    }
    self.pipVideoCallContentView = container;
    [self refreshAutoPiPSnapshots];

    self.pipVideoCallViewController = [AVPictureInPictureVideoCallViewController new];
    self.pipVideoCallViewController.preferredContentSize = host.bounds.size;
    self.pipVideoCallViewController.view.backgroundColor = UIColor.blackColor;
    [self.pipVideoCallViewController.view addSubview:container];
    container.frame = self.pipVideoCallViewController.view.bounds;

    AVPictureInPictureControllerContentSource *source = [[AVPictureInPictureControllerContentSource alloc] initWithActiveVideoCallSourceView:window contentViewController:self.pipVideoCallViewController];
    self.pipController = [[AVPictureInPictureController alloc] initWithContentSource:source];
    self.pipController.canStartPictureInPictureAutomaticallyFromInline = YES;
    self.pipController.delegate = self;
    [self.pipController setValue:@1 forKey:@"controlsStyle"];
    [self.pipController startPictureInPicture];

    self.autoPiPTimer = [NSTimer scheduledTimerWithTimeInterval:0.2 repeats:YES block:^(NSTimer *t) {
        [self refreshAutoPiPSnapshots];
    }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.autoPipMode && !self.pipController.isPictureInPictureActive) [self.pipController startPictureInPicture];
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.autoPipMode && !self.pipController.isPictureInPictureActive) [self.pipController startPictureInPicture];
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.autoPipMode && !self.pipController.isPictureInPictureActive) [self restoreAutoPiP];
    });
}

- (void)stopAutoPiPIfNeeded {
    if (!self.autoPipMode) return;
    if (self.pipController.isPictureInPictureActive) {
        [self.pipController stopPictureInPicture];
    } else {
        [self restoreAutoPiP];
    }
}

- (void)restoreAutoPiP {
    [self.autoPiPTimer invalidate];
    self.autoPiPTimer = nil;
    for (UIView *v in self.autoPiPSnapshotViews) [v removeFromSuperview];
    [self.autoPiPSnapshotViews removeAllObjects];
    self.autoPiPSnapshotViews = nil;
    [self.autoPiPBackgroundView removeFromSuperview];
    self.autoPiPBackgroundView = nil;
    self.autoPiPHostView = nil;
    self.autoPiPHostSuper = nil;
    self.autoPiPWindow = nil;
    self.autoPipSaved = nil;
    self.autoPipMode = NO;
    self.pipVideoCallContentView = nil;
    self.pipVideoCallViewController = nil;
    self.pipController = nil;
}

- (void)stopPiP {
    [self.pipController stopPictureInPicture];
}

// PIP delegate
- (void)pictureInPictureControllerWillStartPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    if (self.autoPipMode) return;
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
    self.pipVideoCallViewController.preferredContentSize = self.displayingVC.view.bounds.size;
    [self.displayingVC setBackgroundNotificationEnabled:false];
    self.displayingVC.shouldIgnoreSceneUpdates = YES;
}



- (void)pictureInPictureControllerDidStartPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    
}

- (void)pictureInPictureControllerWillStopPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    if (self.autoPipMode) { [self restoreAutoPiP]; return; }
    self.displayingVC.shouldIgnoreSceneUpdates = NO;
    [self.displayingDecoratedVC unminimizeWindowPiP];
}

- (void)pictureInPictureControllerDidStopPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    if (self.autoPipMode) { [self restoreAutoPiP]; return; }
    [self.displayingVC.view insertSubview:self.displayingVC.contentView atIndex:0];
    [self.displayingVC setBackgroundNotificationEnabled:true];
    // resize if needed (eg orientation differs)
    [self.displayingDecoratedVC updateVerticalConstraints];
    
    self.pipVideoCallContentView.transform = CGAffineTransformIdentity;
    if([NSUserDefaults.lcSharedDefaults boolForKey:@"LCAutoEndPiP"]) {
        self.pipController = nil;
        self.pipVideoCallViewController = nil;
    }
    // FIXME: HostingController path causes a tiny flicker during transition to and from PiP.
}

- (void)pictureInPictureController:(AVPictureInPictureController *)pictureInPictureController failedToStartPictureInPictureWithError:(NSError *)error {
    NSLog(@"%@", error.description);
}

- (void)observeValueForKeyPath:(NSString*)keyPath ofObject:(NSObject*)object change:(NSDictionary<NSString *,id> *) change context:(void *) context {
    CGRect rect = [change[@"new"] CGRectValue];
    CGFloat scale = self.displayingVC.usesHostingControllerAPI ? self.displayingVC.scaleRatio : 1;
    CGAffineTransform transform1 = CGAffineTransformScale(CGAffineTransformIdentity, rect.size.width / self.displayingVC.contentView.bounds.size.width/scale,rect.size.height /self.displayingVC.contentView.bounds.size.height/scale);
    self.pipVideoCallContentView.transform = transform1;
}

- (void)pictureInPictureController:(AVPictureInPictureController *)controller setPlaying:(BOOL)playing {}
- (CMTimeRange)pictureInPictureControllerTimeRangeForPlayback:(AVPictureInPictureController *)controller {
    return CMTimeRangeMake(kCMTimeZero, kCMTimePositiveInfinity);
}
- (BOOL)pictureInPictureControllerIsPlaybackPaused:(AVPictureInPictureController *)controller { return NO; }
- (void)pictureInPictureController:(AVPictureInPictureController *)controller didTransitionToRenderSize:(CMVideoDimensions)newRenderSize {}
- (void)pictureInPictureController:(AVPictureInPictureController *)controller skipByInterval:(CMTime)skipInterval completionHandler:(void (^)(void))completionHandler { if (completionHandler) completionHandler(); }

@end
