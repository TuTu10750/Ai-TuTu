#pragma once

#import <Foundation/Foundation.h>

typedef NS_ENUM(int64_t, LCLivePlugInCommand) {
    LCLivePlugInCommandLaunchConfiguration = 1,
    LCLivePlugInCommandError = 2,
    LCLivePlugInCommandConnect = 3,
    // Host -> guest: capture the guest's own window and return a JPEG in the reply.
    LCLivePlugInCommandCaptureFrame = 4,
};

static const NSTimeInterval LCLivePlugInLaunchTimeout = 30;

static inline NSString *LCLivePlugInServiceName(NSString *appGroup, pid_t hostPID) {
    return [NSString stringWithFormat:@"%@.LiveContainer.LivePlugIn-%d", appGroup, hostPID];
}

@interface LCLivePlugIn : NSObject
@property(nonatomic) pid_t pid;
+ (void)startServer;
+ (void)resolvePendingRequests;
+ (LCLivePlugIn *)processWithPID:(pid_t)pid;
// Asks the guest process for a JPEG snapshot of its own window. The guest renders
// locally, so remote/guest-only scene content (Metal, WKWebView, games) is included,
// which host-side snapshotting of the remote scene view can never capture.
- (void)requestFrameWithMaxWidth:(double)maxWidth
                      completion:(void (^)(NSData *jpeg, double width, double height, NSError *error))completion;
- (instancetype)initWithUUID:(NSUUID*)identifier configuration:(NSDictionary *)configuration;
@end
