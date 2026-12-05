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

- (void)startAutoPiP {
    if (self.autoPipMode) return;
    if (self.pipController.isPictureInPictureActive) return;

    Class dockClass = NSClassFromString(@"LiveContainerSwiftUI.MultitaskDockManager");
    if (!dockClass) dockClass = NSClassFromString(@"MultitaskDockManager");
    id dock = [dockClass performSelector:@selector(shared)];
    UIView *host = [dock valueForKey:@"windowHostingView"];
    if (!host || host.subviews.count == 0) return;

    NSMutableArray<NSDictionary*> *entries = [NSMutableArray array];
    CGRect unionRect = CGRectNull;
    for (UIView *sub in host.subviews) {
        id dec = [sub performSelector:NSSelectorFromString(@"_viewDelegate")];
        AppSceneViewController *vc = [dec valueForKey:@"appSceneVC"];
        UIView *content = [vc valueForKey:@"contentView"];
        if (!content) continue;
        CGRect windowFrame = sub.frame;
        unionRect = CGRectIsNull(unionRect) ? windowFrame : CGRectUnion(unionRect, windowFrame);
        NSInteger idx = content.superview ? [content.superview.subviews indexOfObject:content] : 0;
        [entries addObject:[NSMutableDictionary dictionaryWithDictionary:@{
            @"content": content,
            @"super": content.superview ?: NSNull.null,
            @"index": @(idx),
            @"frame": [NSValue valueWithCGRect:content.frame],
            @"transform": [NSValue valueWithCGAffineTransform:content.transform],
            @"windowFrame": [NSValue valueWithCGRect:windowFrame]
        }]];
    }
    if (entries.count == 0) return;

    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, unionRect.size.width, unionRect.size.height)];
    container.clipsToBounds = YES;
    container.backgroundColor = UIColor.blackColor;

    for (NSMutableDictionary *item in entries) {
        CGRect wf = [item[@"windowFrame"] CGRectValue];
        UIView *content = item[@"content"];
        UIView *wrapper = [[UIView alloc] initWithFrame:CGRectMake(wf.origin.x - unionRect.origin.x,
                                                                   wf.origin.y - unionRect.origin.y,
                                                                   wf.size.width, wf.size.height)];
        wrapper.clipsToBounds = YES;
        wrapper.backgroundColor = UIColor.clearColor;
        [wrapper addSubview:content];
        content.frame = wrapper.bounds;
        content.transform = CGAffineTransformIdentity;
        [container addSubview:wrapper];
        item[@"wrapper"] = wrapper;
    }

    self.autoPipSaved = entries;
    self.autoPipMode = YES;
    self.pipVideoCallViewController = [AVPictureInPictureVideoCallViewController new];
    self.pipVideoCallViewController.preferredContentSize = container.bounds.size;
    self.pipVideoCallViewController.view.backgroundColor = UIColor.blackColor;
    [self.pipVideoCallViewController.view addSubview:container];
    container.frame = self.pipVideoCallViewController.view.bounds;
    self.pipVideoCallContentView = container;

    AVPictureInPictureControllerContentSource *source = [[AVPictureInPictureControllerContentSource alloc] initWithActiveVideoCallSourceView:host contentViewController:self.pipVideoCallViewController];
    self.pipController = [[AVPictureInPictureController alloc] initWithContentSource:source];
    self.pipController.canStartPictureInPictureAutomaticallyFromInline = YES;
    self.pipController.delegate = self;
    [self.pipController setValue:@1 forKey:@"controlsStyle"];
    [self.pipController startPictureInPicture];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.autoPipMode && !self.pipController.isPictureInPictureActive) {
            [self.pipController startPictureInPicture];
        }
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.autoPipMode && !self.pipController.isPictureInPictureActive) {
            [self.pipController startPictureInPicture];
        }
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
    for (NSDictionary *item in self.autoPipSaved) {
        UIView *v = item[@"view"];
        id old = item[@"super"];
        if (!v || old == NSNull.null) continue;
        [old insertSubview:v atIndex:[item[@"index"] unsignedIntegerValue]];
        v.frame = [item[@"frame"] CGRectValue];
        v.transform = [item[@"transform"] CGAffineTransformValue];
    }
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
