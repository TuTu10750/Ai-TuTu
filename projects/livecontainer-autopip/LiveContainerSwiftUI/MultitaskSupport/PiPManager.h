//
//  PiPManager.h
//  LiveContainer
//
//  Created by s s on 2025/6/3.
//
@import Foundation;
@import AVKit;
@import UIKit;
#import "FoundationPrivate.h"
#import "AppSceneViewController.h"

// Shared with AppSceneViewController so scene/foreground pin events land in
// the same LC-AutoPiP.log as PiP/keepalive events (mac12 真运行定层).
void LCPiPLog(NSString *format, ...);
void LCPiPLogString(NSString *message);

API_AVAILABLE(ios(16.0))
@interface PiPManager : NSObject<AVPictureInPictureControllerDelegate>
@property (class, nonatomic, readonly) PiPManager *shared;
@property (nonatomic, readonly) bool isPiP;
@property (nonatomic, readonly) BOOL isAutoPiPActive;
- (void)prepareAutoPiP;
- (NSString *)autoPiPDiagnostics;
- (BOOL)isPiPWithVC:(AppSceneViewController*)vc;
- (BOOL)isPiPWithDecoratedVC:(UIViewController*)vc;
- (void)stopPiP;
- (void)startPiPWithVC:(AppSceneViewController*)vc;
- (void)startAutoPiP;
- (void)stopAutoPiPIfNeeded;

@end
