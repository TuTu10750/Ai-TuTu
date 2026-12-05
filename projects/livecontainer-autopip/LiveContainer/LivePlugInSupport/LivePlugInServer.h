#pragma once

#import <Foundation/Foundation.h>

typedef NS_ENUM(int64_t, LCLivePlugInCommand) {
    LCLivePlugInCommandLaunchConfiguration = 1,
    LCLivePlugInCommandError = 2,
    LCLivePlugInCommandConnect = 3,
    // Legacy pull-style capture (kept for protocol compatibility, unused by PiP v3).
    LCLivePlugInCommandCaptureFrame = 4,
    // Host -> guest: start / stop pushing JPEG frames of the guest's own window.
    LCLivePlugInCommandStartMirror = 5,
    LCLivePlugInCommandStopMirror = 6,
    // Guest -> host: one pushed frame (jpeg, width, height).
    LCLivePlugInCommandFrame = 7,
    // Host -> guest: liveness probe, guest replies with window size info.
    LCLivePlugInCommandProbe = 8,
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
- (instancetype)initWithUUID:(NSUUID*)identifier configuration:(NSDictionary *)configuration;
- (BOOL)isConnected;
// Ask the guest to stream its own window. The guest renders locally, so remote
// layers (Metal, WKWebView, games) are included, which host-side snapshotting of
// the remote scene view can never capture.
- (void)startMirroring;
- (void)stopMirroring;
- (void)probeWithCompletion:(void (^)(NSString *info, NSError *error))completion;
@end
