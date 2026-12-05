//
//  PiPManager.m
//  LiveContainer
//
//  Created by s s on 2025/6/3.
//
#include "PiPManager.h"
#include "AppSceneViewController.h"
#include "DecoratedAppSceneViewController.h"
#include "../../LiveContainer/utils.h"

API_AVAILABLE(ios(16.0))
@interface PiPManager()
@property(nonatomic, strong) UIView *pipVideoCallContentView;
@property(nonatomic, strong) AVPictureInPictureVideoCallViewController *pipVideoCallViewController;
@property(nonatomic, strong) AVPictureInPictureController *pipController;
@property(nonatomic) AppSceneViewController* displayingVC;
@property(nonatomic) BOOL autoPipMode;
@property(nonatomic, strong) NSMutableArray<NSDictionary*>* autoPipSaved;
@property(nonatomic, strong) NSTimer *autoPiPTimer;
@property(nonatomic, strong) UIImageView *autoPiPSnapshotView;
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
    for (UIWindow *w in app.windows) {
        if (w.isKeyWindow) return w;
    }
    return app.windows.firstObject;
}

- (UIImage *)lcSnapshotWindow:(UIWindow *)window {
    if (!window || window.bounds.size.width < 1 || window.bounds.size.height < 1) return nil;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:window.bounds.size];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [window drawViewHierarchyInRect:window.bounds afterScreenUpdates:NO];
    }];
}

- (void)updateAutoPiPSnapshot {
    if (!self.autoPipMode || !self.autoPiPSnapshotView) return;
    UIImage *img = [self lcSnapshotWindow:self.autoPiPWindow];
    if (img) self.autoPiPSnapshotView.image = img;
}

- (void)startAutoPiP {
    if (self.autoPipMode) return;
    if (self.pipController.isPictureInPictureActive) return;
    UIWindow *window = [self lcKeyWindow];
    if (!window) return;

    Class dockClass = NSClassFromString(@"LiveContainerSwiftUI.MultitaskDockManager");
    if (!dockClass) dockClass = NSClassFromString(@"MultitaskDockManager");
    id dock = [dockClass performSelector:@selector(shared)];
    UIView *host = [dock valueForKey:@"windowHostingView"];
    if (!host || !host.superview) return;

    // 整页背景：把窗口宿主临时隐藏后截整个 keyWindow，得到标签栏、Dock、背景等静态元素
    BOOL oldHidden = host.hidden;
    host.hidden = YES;
    UIImage *bg = [self lcSnapshotWindow:window];
    host.hidden = oldHidden;
    if (!bg) return;

    CGRect hostFrame = host.frame;
    UIView *hostSuper = host.superview;
    NSUInteger hostIndex = [hostSuper.subviews indexOfObject:host];

    self.autoPiPWindow = window;
    self.autoPiPHostView = host;
    self.autoPiPHostSuper = hostSuper;
    self.autoPiPHostIndex = hostIndex;
    self.autoPiPHostFrame = hostFrame;
    self.autoPipMode = YES;

    UIView *container = [[UIView alloc] initWithFrame:window.bounds];
    container.clipsToBounds = YES;
    container.backgroundColor = UIColor.blackColor;

    self.autoPiPBackgroundView = [[UIImageView alloc] initWithFrame:container.bounds];
    self.autoPiPBackgroundView.contentMode = UIViewContentModeScaleAspectFit;
    self.autoPiPBackgroundView.image = bg;
    self.autoPiPBackgroundView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [container addSubview:self.autoPiPBackgroundView];

    host.frame = container.bounds;
    [container addSubview:host];

    self.pipVideoCallViewController = [AVPictureInPictureVideoCallViewController new];
    self.pipVideoCallViewController.preferredContentSize = window.bounds.size;
    self.pipVideoCallViewController.view.backgroundColor = UIColor.blackColor;
    [self.pipVideoCallViewController.view addSubview:container];
    container.frame = self.pipVideoCallViewController.view.bounds;

    AVPictureInPictureControllerContentSource *source = [[AVPictureInPictureControllerContentSource alloc] initWithActiveVideoCallSourceView:window contentViewController:self.pipVideoCallViewController];
    self.pipController = [[AVPictureInPictureController alloc] initWithContentSource:source];
    self.pipController.canStartPictureInPictureAutomaticallyFromInline = YES;
    self.pipController.delegate = self;
    [self.pipController setValue:@1 forKey:@"controlsStyle"];
    [self.pipController startPictureInPicture];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.autoPipMode && !self.pipController.isPictureInPictureActive) [self.pipController startPictureInPicture];
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.autoPipMode && !self.pipController.isPictureInPictureActive) [self.pipController startPictureInPicture];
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
    if (self.autoPiPHostView) {
        self.autoPiPHostView.frame = self.autoPiPHostFrame;
        if (self.autoPiPHostSuper) {
            [self.autoPiPHostSuper insertSubview:self.autoPiPHostView atIndex:self.autoPiPHostIndex];
        }
    }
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

@end
