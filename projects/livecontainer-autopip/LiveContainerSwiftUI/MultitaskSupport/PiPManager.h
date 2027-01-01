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
// mac132 ferris-evidence.log host dual-write (appGroup+Documents), deduped.
void LCFerrisEvidence(NSString *kind, NSString *detail);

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
// REV3 远程端点/诊断：request* 返回 nil=已接受，非 nil=拒绝原因（如实回，不假装成功）。
- (NSString *)requestStartAutoPiP;
- (NSString *)requestStopPiP;
// 状态区分 accepted/started/visible/frame_updated/stale/failed + 末帧 PTS/帧龄/序号。
- (NSDictionary *)autoPiPStatusInfo;
// 客体 JPEG 镜像帧缓存（/screenshot 合成复用）：image/rect(宿主坐标)/pts/seq/bundleId/pid。
- (NSArray<NSDictionary *> *)guestMirrorFrames;
// REV3 音频仲裁：有录音需求 PlayAndRecord；无需求且 PiP 开才 Playback；
// 无需求 PiP 关不动会话。只修 PiP 降级，不改采集/路由链。
- (void)applyAudioSessionMicDemand:(BOOL)micDemand pipActive:(BOOL)pipActive;

@end

// mac132 retrigger2 queue-cancelled

// mac132 convergence retrigger: queue cancelled
