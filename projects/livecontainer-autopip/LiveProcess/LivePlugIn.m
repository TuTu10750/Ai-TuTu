//
//  LivePlugIn.m
//  LiveProcess
//
//  Created by Duy Tran on 3/5/25.
//

#import <dlfcn.h>
#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <mach-o/dyld.h>
#include <stdio.h>
#import <mach/mach.h>
#import <malloc/malloc.h>
#import <AVFoundation/AVFoundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <objc/runtime.h>
#import "../LiveContainer/utils.h"
#import "../LiveContainer/Tweaks/Tweaks.h"
#import "../SideStoreSupport/XPCServer.h"
#import "../LiveContainer/LivePlugInSupport/PrivateXPC.h"
#import "../LiveContainer/LivePlugInSupport/LivePlugInServer.h"
#import "../LiveContainer/LCSharedUtils.h"

@interface LivePlugInHandler : NSObject

@end

static BOOL LCGuestCapturing = NO;
static dispatch_source_t LCGuestMirrorTimer = NULL;
static BOOL LCGuestMirrorBusy = NO;
static UIBackgroundTaskIdentifier LCGuestMirrorTask = 0;
static BOOL LCGuestMirrorActive = NO;
static NSUInteger LCGuestMirrorTick = 0;
// 后台保活（2026-12-23 爸爸：画面不能停、Blued 后台要收信息、之前没杀这么频繁）：
// 续命链不再只靠 PiP 镜像。LCKeepAlive 默认开时，无 PiP 也低频续期 backgroundTask；
// 息屏/无 PiP 时镜像降到 1fps 小图心跳（客体本身继续跑，截图只是证明活着），
// 亮屏 PiP 12fps（原 18fps 截图+JPEG 是内存/CPU 大头，降载减 jetsam 概率）。
// 诚实边界：概率改善，不保证常驻；iOS 无公开 API 保证扩展后台不被杀。
static BOOL LCGuestLowPower = NO;
static xpc_connection_t hostConnection;
static CFTimeInterval LCGuestLastRenew = 0;
static NSUserDefaults *LCSharedDefaultsCached(void) {
    static NSUserDefaults *defaults;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ defaults = [[NSUserDefaults alloc] initWithSuiteName:LCSharedUtils.appGroupID]; });
    return defaults;
}
static BOOL LCKeepAliveEnabled(void) {
    NSUserDefaults *defaults = LCSharedDefaultsCached();
    if ([defaults objectForKey:@"LCKeepAlive"]) return [defaults boolForKey:@"LCKeepAlive"];
    return YES;
}
static double LCGuestFootprintMB(void) {
    task_vm_info_data_t info; mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
    if (task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&info, &count) != KERN_SUCCESS) return -1;
    return info.phys_footprint / 1048576.0;
}
static void LCWriteKeepAliveDiag(NSString *event) {
    static CFTimeInterval lastWrite = 0;
    CFTimeInterval now = CACurrentMediaTime();
    BOOL urgent = ![event isEqualToString:@"renew"];
    if (!urgent && now - lastWrite < 60.0) return;
    lastWrite = now;
    NSUserDefaults *defaults = LCSharedDefaultsCached();
    [defaults setObject:@(getpid()) forKey:@"LCKeepAliveGuestPID"];
    [defaults setDouble:LCGuestFootprintMB() forKey:@"LCKeepAliveGuestFootprintMB"];
    [defaults setDouble:[[NSDate date] timeIntervalSince1970] forKey:@"LCKeepAliveDiagAt"];
    [defaults setObject:event ?: @"" forKey:@"LCKeepAliveDiagEvent"];
    [defaults setBool:LCGuestLowPower forKey:@"LCKeepAliveLowPower"];
    // suite 核对：客体与宿主同为 initWithSuiteName:LCSharedUtils.appGroupID，
    // 实际值写出来与宿主 logKeepAliveDiag 的 suite= 对照，不一致即 group 解析选错。
    [defaults setObject:LCSharedUtils.appGroupID ?: @"-" forKey:@"LCKeepAliveGuestSuite"];
    {
        NSString *gid = LCSharedUtils.appGroupID ?: @"";
        NSString *alt = nil;
        if ([gid hasPrefix:@"group.com.SideStore.SideStore"])
            alt = [@"group.com.rileytestut.AltStore" stringByAppendingString:[gid substringFromIndex:@"group.com.SideStore.SideStore".length]];
        else if ([gid hasPrefix:@"group.com.rileytestut.AltStore"])
            alt = [@"group.com.SideStore.SideStore" stringByAppendingString:[gid substringFromIndex:@"group.com.rileytestut.AltStore".length]];
        if (alt.length) {
            NSUserDefaults *d2 = [[NSUserDefaults alloc] initWithSuiteName:alt];
            for (NSString *k in @[@"LCKeepAliveDiagPid",@"LCKeepAliveDiagMB",@"LCKeepAliveDiagAt",
                                  @"LCKeepAliveDiagEvent",@"LCKeepAliveGuestSuite",
                                  @"LCKeepAliveGuestHostConnection",@"LCKeepAliveGuestTimer"])
                if ([defaults objectForKey:k]) [d2 setObject:[defaults objectForKey:k] forKey:k];
            [d2 synchronize];
        }
    }
    [defaults setObject:@(hostConnection != NULL) forKey:@"LCKeepAliveGuestHostConnection"];
    [defaults setObject:@(LCGuestMirrorTimer != NULL) forKey:@"LCKeepAliveGuestTimerStarted"];
    [defaults synchronize];
}

// 麦克风代录 E0 探针（2026-12-24 爸爸：多任务微信/Blued语音+通话都要）：
// 只记录不替换。开关 LCMicProbe 默认关；关时探针不装、已装也直通原实现。
// 日志写共享 defaults LCMicProbeGuestLog（环形200条），宿主 PiPManager 轮询
// 转打进 LC-AutoPiP.log 的 mic guest 行。定层目标：微信/Blued 各走
// AVAudioRecorder / AudioQueue / AudioUnit(VoiceProcessing) / AVAudioEngine 哪条，
// 以及 AVAudioSession category 与错误码，决定 E2/E3 shim 替换点。
static BOOL LCMicProbeEnabled(void) {
    return [LCSharedDefaultsCached() boolForKey:@"LCMicProbe"];
}
static void LCMicProbeLog(NSString *format, ...) {
    if (!LCMicProbeEnabled()) return;
    va_list args; va_start(args, format);
    NSString *msg = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    NSLog(@"[LCMicProbe] %@", msg);
    {   // 统一探针日志：直写 AppGroup guest-probe.log，宿主合并
        NSURL *g = [[NSFileManager defaultManager]
            containerURLForSecurityApplicationGroupIdentifier:LCSharedUtils.appGroupID];
        if (g) {
            NSString *path = [g.path stringByAppendingPathComponent:@"guest-probe.log"];
            NSFileManager *fm = [NSFileManager defaultManager];
            if ([[fm attributesOfItemAtPath:path error:nil] fileSize] > 512 * 1024)
                [fm removeItemAtPath:path error:nil];
            if (![fm fileExistsAtPath:path]) [fm createFileAtPath:path contents:nil attributes:nil];
            NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
            if (fh) {
                @try {
                    [fh seekToEndOfFile];
                    [fh writeData:[[NSString stringWithFormat:@"[guest pid=%d mic] %@\n", getpid(), msg]
                        dataUsingEncoding:NSUTF8StringEncoding]];
                } @catch (__unused NSException *e) {}
                [fh closeFile];
            }
        }
    }
    @synchronized ([NSUserDefaults class]) {
        NSUserDefaults *d = LCSharedDefaultsCached();
        NSMutableArray *log = [[d arrayForKey:@"LCMicProbeGuestLog"] mutableCopy] ?: [NSMutableArray array];
        [log addObject:[NSString stringWithFormat:@"pid=%d bundle=%@ %@",
                        getpid(), [NSBundle mainBundle].bundleIdentifier ?: @"-", msg]];
        while (log.count > 200) [log removeObjectAtIndex:0];
        [d setObject:log forKey:@"LCMicProbeGuestLog"];
        [d synchronize];
    }
}
static NSString *LCMicFourCC(OSType t) {
    char c[5] = {(char)(t >> 24), (char)(t >> 16), (char)(t >> 8), (char)t, 0};
    for (int i = 0; i < 4; i++) if (c[i] < 32 || c[i] > 126) c[i] = '.';
    return [NSString stringWithUTF8String:c];
}
// C 层 interpose：AudioQueue/AudioUnit 无 ObjC 入口，只能在扩展主二进制
// __DATA,__interpose 截。开关关时直通原函数，零行为改变。
typedef OSStatus (*LCAQNewInputFn)(const AudioStreamBasicDescription *, AudioQueueInputCallback, void *, CFRunLoopRef, CFStringRef, UInt32, AudioQueueRef *);
typedef OSStatus (*LCAQStartFn)(AudioQueueRef, const AudioTimeStamp *);
typedef OSStatus (*LCACINewFn)(AudioComponent, AudioComponentInstance *);
typedef OSStatus (*LCAUInitFn)(AudioUnit);
typedef OSStatus (*LCAUSetPropFn)(AudioUnit, AudioUnitPropertyID, AudioUnitScope, AudioUnitElement, const void *, UInt32);
static OSStatus LCMicAQNewInput(const AudioStreamBasicDescription *fmt, AudioQueueInputCallback cb, void *ud, CFRunLoopRef rl, CFStringRef mode, UInt32 flags, AudioQueueRef *out) {
    LCAQNewInputFn orig = (LCAQNewInputFn)dlsym(RTLD_NEXT, "AudioQueueNewInput");
    OSStatus st = orig(fmt, cb, ud, rl, mode, flags, out);
    if (fmt) LCMicProbeLog(@"AudioQueueNewInput sr=%.0f fmt=%@ ch=%u bits=%u -> %d",
                           fmt->mSampleRate, LCMicFourCC(fmt->mFormatID),
                           (unsigned)fmt->mChannelsPerFrame, (unsigned)fmt->mBitsPerChannel, (int)st);
    return st;
}
static OSStatus LCMicAQStart(AudioQueueRef q, const AudioTimeStamp *ts) {
    LCAQStartFn orig = (LCAQStartFn)dlsym(RTLD_NEXT, "AudioQueueStart");
    OSStatus st = orig(q, ts);
    LCMicProbeLog(@"AudioQueueStart -> %d", (int)st);
    return st;
}
static OSStatus LCMicACINew(AudioComponent comp, AudioComponentInstance *out) {
    LCACINewFn orig = (LCACINewFn)dlsym(RTLD_NEXT, "AudioComponentInstanceNew");
    OSStatus st = orig(comp, out);
    AudioComponentDescription desc = {0};
    if (comp) AudioComponentGetDescription(comp, &desc);
    LCMicProbeLog(@"AudioComponentInstanceNew type=%@ subtype=%@ manu=%@ -> %d",
                  LCMicFourCC(desc.componentType), LCMicFourCC(desc.componentSubType),
                  LCMicFourCC(desc.componentManufacturer), (int)st);
    return st;
}
static OSStatus LCMicAUInitialize(AudioUnit unit) {
    LCAUInitFn orig = (LCAUInitFn)dlsym(RTLD_NEXT, "AudioUnitInitialize");
    OSStatus st = orig(unit);
    LCMicProbeLog(@"AudioUnitInitialize -> %d", (int)st);
    return st;
}
static OSStatus LCMicAUStart(AudioUnit unit) {
    LCAUInitFn orig = (LCAUInitFn)dlsym(RTLD_NEXT, "AudioOutputUnitStart");
    OSStatus st = orig(unit);
    LCMicProbeLog(@"AudioOutputUnitStart -> %d", (int)st);
    return st;
}
static OSStatus LCMicAUSetProperty(AudioUnit unit, AudioUnitPropertyID prop, AudioUnitScope scope, AudioUnitElement elem, const void *data, UInt32 size) {
    LCAUSetPropFn orig = (LCAUSetPropFn)dlsym(RTLD_NEXT, "AudioUnitSetProperty");
    OSStatus st = orig(unit, prop, scope, elem, data, size);
    // 只记录音相关属性：EnableIO=2003 StreamFormat=8 SetRenderCallback=23
    // SetInputCallback=2005 CurrentDevice=2000，通话 VoiceProcessing 靠这几项定层。
    if (prop == 2003 || prop == 8 || prop == 23 || prop == 2005 || prop == 2000) {
        LCMicProbeLog(@"AudioUnitSetProperty prop=%u scope=%u elem=%u size=%u -> %d",
                      (unsigned)prop, (unsigned)scope, (unsigned)elem, (unsigned)size, (int)st);
    }
    return st;
}
#define LC_MIC_INTERPOSE(repl, orig) \
    __attribute__((used)) static struct { const void *repl; const void *orig; } \
    _lc_mic_interpose_##orig __attribute__((section("__DATA,__interpose"))) = \
    { (const void *)(repl), (const void *)(orig) };
LC_MIC_INTERPOSE(LCMicAQNewInput, AudioQueueNewInput)
LC_MIC_INTERPOSE(LCMicAQStart, AudioQueueStart)
LC_MIC_INTERPOSE(LCMicACINew, AudioComponentInstanceNew)
LC_MIC_INTERPOSE(LCMicAUInitialize, AudioUnitInitialize)
LC_MIC_INTERPOSE(LCMicAUStart, AudioOutputUnitStart)
LC_MIC_INTERPOSE(LCMicAUSetProperty, AudioUnitSetProperty)

static void LCMicSwizzle(Class cls, SEL sel, IMP imp) {
    Method m = class_getInstanceMethod(cls, sel);
    if (m) method_setImplementation(m, imp);
}
// ObjC 层 swizzle：原 IMP 存静态表，探针只包一层打日志。
static BOOL (*lcOrigSetCategory)(id, SEL, AVAudioSessionCategory, NSError **);
static BOOL (*lcOrigSetCategoryMode)(id, SEL, AVAudioSessionCategory, AVAudioSessionMode, AVAudioSessionCategoryOptions, NSError **);
static BOOL (*lcOrigSetActive)(id, SEL, BOOL, NSError **);
static BOOL (*lcOrigSetActiveOpts)(id, SEL, BOOL, AVAudioSessionSetActiveOptions, NSError **);
static void (*lcOrigReqPerm)(id, SEL, void (^)(BOOL));
static id (*lcOrigRecorderInit)(id, SEL, NSURL *, NSDictionary *, NSError **);
static BOOL (*lcOrigRecorderRecord)(id, SEL);
static BOOL (*lcOrigRecorderRecordFor)(id, SEL, NSTimeInterval);
static void (*lcOrigRecorderStop)(id, SEL);
static BOOL (*lcOrigEngineStart)(id, SEL, NSError **);
static BOOL LCMicSetCategory(id self, SEL _cmd, AVAudioSessionCategory cat, NSError **err) {
    BOOL ok = lcOrigSetCategory(self, _cmd, cat, err);
    LCMicProbeLog(@"AVAudioSession setCategory=%@ -> %d err=%ld", cat, ok,
                  err && *err ? (long)(*err).code : 0L);
    return ok;
}
static BOOL LCMicSetCategoryMode(id self, SEL _cmd, AVAudioSessionCategory cat, AVAudioSessionMode mode, AVAudioSessionCategoryOptions opts, NSError **err) {
    BOOL ok = lcOrigSetCategoryMode(self, _cmd, cat, mode, opts, err);
    LCMicProbeLog(@"AVAudioSession setCategory=%@ mode=%@ opts=%lu -> %d err=%ld", cat, mode,
                  (unsigned long)opts, ok, err && *err ? (long)(*err).code : 0L);
    return ok;
}
static BOOL LCMicSetActive(id self, SEL _cmd, BOOL active, NSError **err) {
    BOOL ok = lcOrigSetActive(self, _cmd, active, err);
    LCMicProbeLog(@"AVAudioSession setActive=%d cat=%@ -> %d err=%ld", active,
                  ((AVAudioSession *)self).category, ok, err && *err ? (long)(*err).code : 0L);
    return ok;
}
static BOOL LCMicSetActiveOpts(id self, SEL _cmd, BOOL active, AVAudioSessionSetActiveOptions opts, NSError **err) {
    BOOL ok = lcOrigSetActiveOpts(self, _cmd, active, opts, err);
    LCMicProbeLog(@"AVAudioSession setActive=%d opts=%lu cat=%@ -> %d err=%ld", active,
                  (unsigned long)opts, ((AVAudioSession *)self).category, ok,
                  err && *err ? (long)(*err).code : 0L);
    return ok;
}
static void LCMicReqPerm(id self, SEL _cmd, void (^handler)(BOOL)) {
    LCMicProbeLog(@"AVAudioSession requestRecordPermission status=%ld",
                  (long)((AVAudioSession *)self).recordPermission);
    lcOrigReqPerm(self, _cmd, ^(BOOL granted) {
        LCMicProbeLog(@"AVAudioSession recordPermission granted=%d", granted);
        if (handler) handler(granted);
    });
}
static id LCMicRecorderInit(id self, SEL _cmd, NSURL *url, NSDictionary *settings, NSError **err) {
    id rec = lcOrigRecorderInit(self, _cmd, url, settings, err);
    LCMicProbeLog(@"AVAudioRecorder init settings=%@ -> %@ err=%ld", settings,
                  rec ? @"ok" : @"nil", err && *err ? (long)(*err).code : 0L);
    return rec;
}
static BOOL LCMicRecorderRecord(id self, SEL _cmd) {
    BOOL ok = lcOrigRecorderRecord(self, _cmd);
    LCMicProbeLog(@"AVAudioRecorder record -> %d recording=%d", ok,
                  ((AVAudioRecorder *)self).isRecording);
    return ok;
}
static BOOL LCMicRecorderRecordFor(id self, SEL _cmd, NSTimeInterval dur) {
    BOOL ok = lcOrigRecorderRecordFor(self, _cmd, dur);
    LCMicProbeLog(@"AVAudioRecorder recordForDuration=%.1f -> %d recording=%d", dur, ok,
                  ((AVAudioRecorder *)self).isRecording);
    return ok;
}
static void LCMicRecorderStop(id self, SEL _cmd) {
    LCMicProbeLog(@"AVAudioRecorder stop recording=%d t=%.2f",
                  ((AVAudioRecorder *)self).isRecording, ((AVAudioRecorder *)self).currentTime);
    lcOrigRecorderStop(self, _cmd);
}
static BOOL LCMicEngineStart(id self, SEL _cmd, NSError **err) {
    BOOL ok = lcOrigEngineStart(self, _cmd, err);
    AVAudioFormat *fmt = [((AVAudioEngine *)self).inputNode outputFormatForBus:0];
    LCMicProbeLog(@"AVAudioEngine start -> %d err=%ld input sr=%.0f ch=%u", ok,
                  err && *err ? (long)(*err).code : 0L, fmt.sampleRate, (unsigned)fmt.channelCount);
    return ok;
}
static void LCInstallMicProbe(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Class sess = [AVAudioSession class];
        lcOrigSetCategory = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(setCategory:error:)));
        LCMicSwizzle(sess, @selector(setCategory:error:), (IMP)LCMicSetCategory);
        lcOrigSetCategoryMode = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(setCategory:mode:options:error:)));
        LCMicSwizzle(sess, @selector(setCategory:mode:options:error:), (IMP)LCMicSetCategoryMode);
        lcOrigSetActive = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(setActive:error:)));
        LCMicSwizzle(sess, @selector(setActive:error:), (IMP)LCMicSetActive);
        lcOrigSetActiveOpts = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(setActive:withOptions:error:)));
        LCMicSwizzle(sess, @selector(setActive:withOptions:error:), (IMP)LCMicSetActiveOpts);
        lcOrigReqPerm = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(requestRecordPermission:)));
        LCMicSwizzle(sess, @selector(requestRecordPermission:), (IMP)LCMicReqPerm);
        Class rec = [AVAudioRecorder class];
        lcOrigRecorderInit = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(initWithURL:settings:error:)));
        LCMicSwizzle(rec, @selector(initWithURL:settings:error:), (IMP)LCMicRecorderInit);
        lcOrigRecorderRecord = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(record)));
        LCMicSwizzle(rec, @selector(record), (IMP)LCMicRecorderRecord);
        lcOrigRecorderRecordFor = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(recordForDuration:)));
        LCMicSwizzle(rec, @selector(recordForDuration:), (IMP)LCMicRecorderRecordFor);
        lcOrigRecorderStop = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(stop)));
        LCMicSwizzle(rec, @selector(stop), (IMP)LCMicRecorderStop);
        Class eng = [AVAudioEngine class];
        lcOrigEngineStart = (void *)method_getImplementation(class_getInstanceMethod(eng, @selector(startAndReturnError:)));
        LCMicSwizzle(eng, @selector(startAndReturnError:), (IMP)LCMicEngineStart);
        LCMicProbeLog(@"mic probe installed");
    });
}

// LiveProcess is an app extension target, where +sharedApplication is marked
// unavailable. The guest app really does run its own UIApplication here, so look
// it up dynamically instead of going through the compile-time availability gate.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
static UIApplication *LCGuestApplication(void) {
    Class appClass = NSClassFromString(@"UIApplication");
    if (![appClass respondsToSelector:@selector(sharedApplication)]) return nil;
    return (UIApplication *)[appClass performSelector:@selector(sharedApplication)];
}
#pragma clang diagnostic pop

static UIWindow *LCGuestKeyWindow(void) {
    UIApplication *app = LCGuestApplication();
    if (!app) return nil;
    UIWindow *window = app.keyWindow;
    if (window && !window.hidden && window.bounds.size.width >= 2 && window.bounds.size.height >= 2) {
        return window;
    }
    for (UIWindow *candidate in app.windows) {
        if (!candidate.hidden && candidate.bounds.size.width >= 2 && candidate.bounds.size.height >= 2) {
            return candidate;
        }
    }
    return nil;
}

// Runs on the guest's main thread. Rendering happens in the process that actually
// owns the app UI, so remote layers are captured too.
static UIImage *LCCaptureGuestImage(CGFloat maxWidth, CGSize *outSize) {
    if (![NSThread isMainThread] || LCGuestCapturing) return nil;
    UIWindow *window = LCGuestKeyWindow();
    if (!window) return nil;
    CGSize size = window.bounds.size;
    UIImage *image = nil;
    LCGuestCapturing = YES;
    @try {
        CGFloat ratio = maxWidth > 0 ? (maxWidth / MAX(size.width, 1.0)) : 1.0;
        ratio = MIN(MAX(ratio, 0.5), 2.0);
        UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
        format.scale = ratio;
        format.opaque = YES;
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:size format:format];
        image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [window drawViewHierarchyInRect:window.bounds afterScreenUpdates:NO];
        }];
    } @catch (NSException *exception) {
        image = nil;
    } @finally {
        LCGuestCapturing = NO;
    }
    if (image && outSize) *outSize = size;
    return image;
}

// Keep the guest extension alive while the host mirrors it: PiP in the host app
// does not by itself keep child extension processes running.
static void LCRenewGuestBackgroundTask(void) {
    UIApplication *app = LCGuestApplication();
    if (!app) return;
    if (LCGuestMirrorTask != 0) {
        [app endBackgroundTask:LCGuestMirrorTask];
        LCGuestMirrorTask = 0;
    }
    LCGuestLastRenew = CACurrentMediaTime();
    LCGuestMirrorTask = [app beginBackgroundTaskWithName:@"LCMirror" expirationHandler:^{
        // 过期才续是竞速：正常路径下面每 10s 提前续，这里只兜底并留诊断痕迹。
        LCWriteKeepAliveDiag(@"expire");
        dispatch_async(dispatch_get_main_queue(), ^{
            if (LCGuestMirrorTimer) LCRenewGuestBackgroundTask();
        });
    }];
    LCWriteKeepAliveDiag(@"renew");
}

static void LCSendGuestFrame(xpc_connection_t connection, NSData *jpeg, CGSize size) {
    if (!connection || jpeg.length == 0) return;
    xpc_object_t message = xpc_dictionary_create(NULL, NULL, 0);
    xpc_dictionary_set_int64(message, "cmd", LCLivePlugInCommandFrame);
    xpc_dictionary_set_data(message, "jpeg", jpeg.bytes, jpeg.length);
    xpc_dictionary_set_double(message, "width", size.width);
    xpc_dictionary_set_double(message, "height", size.height);
    NSString *bundleId = [NSBundle mainBundle].bundleIdentifier ?: @"";
    xpc_dictionary_set_string(message, "bundle", bundleId.UTF8String);
    xpc_connection_send_message(connection, message);
}

static void LCStartGuestMirror(xpc_connection_t connection) {
    if (LCGuestMirrorTimer) return;
    LCRenewGuestBackgroundTask();
    dispatch_queue_t queue = dispatch_queue_create("com.kdt.livecontainer.guest.mirror", DISPATCH_QUEUE_SERIAL);
    LCGuestMirrorTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, queue);
    uint64_t interval = NSEC_PER_SEC / 18;
    dispatch_source_set_timer(LCGuestMirrorTimer, dispatch_time(DISPATCH_TIME_NOW, 0), interval, interval / 2);
    dispatch_source_set_event_handler(LCGuestMirrorTimer, ^{
        LCGuestMirrorTick++;
        // 提前续期：backgroundTask 剩余额度见底前就换新，不等 expiration 竞速。
        if (CACurrentMediaTime() - LCGuestLastRenew > 10.0) {
            dispatch_async(dispatch_get_main_queue(), ^{ LCRenewGuestBackgroundTask(); });
        }
        // 降载：亮屏 PiP 12fps；息屏/无 PiP 只 1fps 心跳帧，客体照常跑不冻结画面逻辑。
        BOOL low = LCGuestLowPower || !LCGuestMirrorActive;
        if (low) { if ((LCGuestMirrorTick % 18) != 0) return; }
        else if ((LCGuestMirrorTick % 3) == 0) return;
        if (LCGuestMirrorBusy) return;
        LCGuestMirrorBusy = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            CGSize size = CGSizeZero;
            BOOL low = LCGuestLowPower || !LCGuestMirrorActive;
            UIImage *image = LCCaptureGuestImage(low ? 256.0 : 448.0, &size);
            if (!image) {
                LCGuestMirrorBusy = NO;
                if ((LCGuestMirrorTick % 60) == 0) {
                    xpc_object_t note = xpc_dictionary_create(NULL, NULL, 0);
                    xpc_dictionary_set_int64(note, "cmd", LCLivePlugInCommandFrame);
                    xpc_dictionary_set_string(note, "error", "guest capture failed: no window");
                    xpc_connection_send_message(connection, note);
                }
                return;
            }
            dispatch_async(queue, ^{
                NSData *jpeg = UIImageJPEGRepresentation(image, low ? 0.5 : 0.65);
                LCSendGuestFrame(connection, jpeg, size);
                LCGuestMirrorBusy = NO;
            });
        });
    });
    dispatch_resume(LCGuestMirrorTimer);
}

static void LCStopGuestMirror(void) {
    if (LCGuestMirrorTimer) {
        dispatch_source_cancel(LCGuestMirrorTimer);
        LCGuestMirrorTimer = NULL;
    }
    LCGuestMirrorBusy = NO;
    UIApplication *app = LCGuestApplication();
    if (app && LCGuestMirrorTask != 0) {
        [app endBackgroundTask:LCGuestMirrorTask];
        LCGuestMirrorTask = 0;
    }
}

@implementation LivePlugInHandler
static NSDictionary *retrievedAppInfo;

+ (NSDictionary *)retrievedAppInfo {
    return retrievedAppInfo;
}

+ (void)reportLivePlugInError:(NSString *)error {
    if (!hostConnection) {
        return;
    }
    xpc_object_t message = xpc_dictionary_create(NULL, NULL, 0);
    xpc_dictionary_set_int64(message, "cmd", LCLivePlugInCommandError);
    xpc_dictionary_set_string(message, "error", error.UTF8String);
    dispatch_semaphore_t delivered = dispatch_semaphore_create(0);
    xpc_connection_send_message_with_reply(hostConnection, message, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^(xpc_object_t reply) {
        dispatch_semaphore_signal(delivered);
    });
    dispatch_semaphore_wait(delivered, dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC));
}

+ (NSString*)retrieveLaunchConfiguration {
    xpc_object_t properties = launch_copy_extension_properties_for_pid(getpid());
    pid_t expectedHostPID = (pid_t)xpc_dictionary_get_int64(properties, "XPCExtensionHostPID");

    NSString *appGroup = LCSharedUtils.appGroupID;

    NSString *service = LCLivePlugInServiceName(appGroup, expectedHostPID);
    mach_port_t port = MACH_PORT_NULL;
    kern_return_t status = bootstrap_look_up(bootstrap_port, service.UTF8String, &port);
    if (status != KERN_SUCCESS || !MACH_PORT_VALID(port)) {
        if (MACH_PORT_VALID(port)) mach_port_deallocate(mach_task_self(), port);
        return @"bootstrap_look_up failed";
    }
    xpc_object_t pipe = xpc_pipe_create_from_port(port, 0);
    // The pipe retains its own send reference.
    mach_port_deallocate(mach_task_self(), port);

    dispatch_queue_t queue = dispatch_queue_create("com.kdt.livecontainer.liveprocess.launch", DISPATCH_QUEUE_SERIAL);
//    dispatch_time_t deadline = dispatch_time(DISPATCH_TIME_NOW, LCLiveProcessLaunchTimeout * NSEC_PER_SEC);
    dispatch_time_t deadline = DISPATCH_TIME_FOREVER;
    dispatch_semaphore_t connected = dispatch_semaphore_create(0);
    __block xpc_endpoint_t listenerEndpoint;
    // A pipe routine has no timeout. Bound startup's wait and keep a late reply
    // local to this block, so it cannot revive an abandoned connection.
    dispatch_async(queue, ^{ @autoreleasepool {
        xpc_object_t request = xpc_dictionary_create(NULL, NULL, 0);
        xpc_dictionary_set_int64(request, "cmd", LCLivePlugInCommandConnect);
        xpc_object_t reply = nil;
        int error = xpc_pipe_routine(pipe, request, &reply);
        if (!error && reply && xpc_get_type(reply) == XPC_TYPE_DICTIONARY) {
            audit_token_t audit = {{0}};
            xpc_dictionary_get_audit_token(reply, &audit);
            xpc_object_t endpoint = xpc_dictionary_get_value(reply, "listener");
            if ((pid_t)audit.val[5] == expectedHostPID && endpoint && xpc_get_type(endpoint) == XPC_TYPE_ENDPOINT) {
                listenerEndpoint = endpoint;
            }
        }
        dispatch_semaphore_signal(connected);
    } });
    if (dispatch_semaphore_wait(connected, deadline) != 0 || !listenerEndpoint) {
        return @"Unable to connect to the LiveProcess bootstrap service";
    }
    xpc_connection_t connection = xpc_connection_create_from_endpoint(listenerEndpoint);

    hostConnection = connection;
    xpc_connection_set_target_queue(connection, queue);
    __block BOOL configured = NO;
    __block BOOL acceptingConfiguration = YES;
    xpc_connection_set_event_handler(connection, ^(xpc_object_t event) {
        xpc_type_t type = xpc_get_type(event);
        if (type == XPC_TYPE_ERROR) {
            return;
        }
        if (type != XPC_TYPE_DICTIONARY) return;
        int64_t command = xpc_dictionary_get_int64(event, "cmd");
        if (command == LCLivePlugInCommandStartMirror) {
            LCStartGuestMirror(connection);
            return;
        }
        if (command == LCLivePlugInCommandStopMirror) {
            LCStopGuestMirror();
            return;
        }
        if (command == LCLivePlugInCommandProbe) {
            xpc_object_t reply = xpc_dictionary_create_reply(event);
            if (!reply) return;
            dispatch_async(dispatch_get_main_queue(), ^{
                UIWindow *window = LCGuestKeyWindow();
                UIApplication *app = LCGuestApplication();
                if (window) {
                    NSUInteger sceneCount = app ? app.connectedScenes.count : 0;
                    char buffer[128];
                    snprintf(buffer, sizeof(buffer), "ok win=%.0fx%.0f scenes=%lu",
                             window.bounds.size.width, window.bounds.size.height,
                             (unsigned long)sceneCount);
                    xpc_dictionary_set_string(reply, "info", buffer);
                } else {
                    xpc_dictionary_set_string(reply, "error", "no guest window");
                }
                xpc_connection_send_message(connection, reply);
            });
            return;
        }
        if (command == LCLivePlugInCommandCaptureFrame) {
            xpc_object_t reply = xpc_dictionary_create_reply(event);
            if (!reply) return;
            dispatch_async(dispatch_get_main_queue(), ^{
                CGSize capturedSize = CGSizeZero;
                UIImage *image = LCCaptureGuestImage(512.0, &capturedSize);
                NSData *jpeg = image ? UIImageJPEGRepresentation(image, 0.7) : nil;
                if (jpeg.length) {
                    xpc_dictionary_set_data(reply, "jpeg", jpeg.bytes, jpeg.length);
                    xpc_dictionary_set_double(reply, "width", capturedSize.width);
                    xpc_dictionary_set_double(reply, "height", capturedSize.height);
                } else {
                    xpc_dictionary_set_string(reply, "error", "no guest window");
                }
                xpc_connection_send_message(connection, reply);
            });
            return;
        }
    });
    xpc_connection_resume(connection);
    xpc_object_t message = xpc_dictionary_create(NULL, NULL, 0);
    xpc_dictionary_set_int64(message, "cmd", LCLivePlugInCommandLaunchConfiguration);
    dispatch_semaphore_t received = dispatch_semaphore_create(0);
    __block NSDictionary *configuration;
    xpc_connection_send_message_with_reply(connection, message, queue, ^(xpc_object_t reply) {
        if (!acceptingConfiguration) return;
        if (LCXPCConnectionGetPID(connection) == expectedHostPID && xpc_get_type(reply) == XPC_TYPE_DICTIONARY) {
            size_t length = 0;
            const void *bytes = xpc_dictionary_get_data(reply, "payload", &length);
            if (bytes && length) {
                NSData *data = [NSData dataWithBytes:bytes length:length];
                NSError* err;
                
                NSSet *allowedClasses = [NSSet setWithArray:@[
                    [NSDictionary class],
                    [NSArray class],
                    [NSString class],
                    [NSNumber class],
                    [NSDate class],
                    [NSData class]
                ]];
                
                NSDictionary *payload = [NSKeyedUnarchiver unarchivedObjectOfClasses:allowedClasses
                                                                            fromData:data
                                                                               error:&err];
                
                if ([payload isKindOfClass:NSDictionary.class]) {
                    configuration = payload;
                }
            }
        }
        configured = configuration != nil;
        dispatch_semaphore_signal(received);
    });
    
    if (dispatch_semaphore_wait(received, deadline) != 0) {
        dispatch_sync(queue, ^{
            acceptingConfiguration = NO;
            configured = NO;
            xpc_connection_cancel(connection);
        });
        hostConnection = nil;
        return @"Timed out retrieving LiveProcess launch parameters";
    }
    if (!configuration) {
        xpc_connection_cancel(connection);
        hostConnection = nil;
        return @"LivePlugIn configuration failed";
    }

    retrievedAppInfo = configuration;
    return nil;
}

@end

static void LCMirrorDarwinCallback(CFNotificationCenterRef center, void *observer, CFNotificationName name, const void *object, CFDictionaryRef userInfo) {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSUserDefaults *defaults = LCSharedDefaultsCached();
        BOOL enabled = [defaults boolForKey:@"LCMirrorSession"] || LCKeepAliveEnabled();
        LCGuestMirrorActive = [defaults boolForKey:@"LCMirrorActive"];
        UIApplication *app = LCGuestApplication();
        LCGuestLowPower = [defaults boolForKey:@"LCMirrorLowPower"] || (app && !app.protectedDataAvailable);
        NSNumber *probe = [defaults objectForKey:@"LCMirrorProbe"];
        NSNumber *lastProbe = [defaults objectForKey:@"LCMirrorProbeLast"];
        if (probe && ![probe isEqual:lastProbe]) {
            [defaults setObject:probe forKey:@"LCMirrorProbeLast"];
            UIWindow *w = LCGuestKeyWindow();
            UIApplication *a = LCGuestApplication();
            NSString *result = w ? [NSString stringWithFormat:@"ok win=%.0fx%.0f scenes=%lu",
                                    w.bounds.size.width, w.bounds.size.height,
                                    (unsigned long)(a ? a.connectedScenes.count : 0)]
                                 : @"no guest window";
            [defaults setObject:result forKey:@"LCMirrorProbeResult"];
            [defaults synchronize];
        }
        if (enabled) {
            if (hostConnection) LCStartGuestMirror(hostConnection);
        } else {
            LCStopGuestMirror();
        }
    });
}

// Darwin notifications can be filtered or missed; poll the shared flags as well.
static void LCStartFlagPolling(void) {
    static dispatch_source_t flagTimer = NULL;
    if (flagTimer) return;
    dispatch_queue_t queue = dispatch_queue_create("com.kdt.livecontainer.guest.flags", DISPATCH_QUEUE_SERIAL);
    flagTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, queue);
    dispatch_source_set_timer(flagTimer, dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), 2 * NSEC_PER_SEC, NSEC_PER_SEC / 2);
    dispatch_source_set_event_handler(flagTimer, ^{
        static BOOL flagDiagWritten = NO;
        if (!flagDiagWritten) {
            flagDiagWritten = YES;
            // 首次轮询就写 diag：guestDiagPid=0 时分清是 observer 没装、
            // hostConnection 空、还是 timer 没起来。
            LCWriteKeepAliveDiag(@"flag-poll-first");
        }
        if (LCMicProbeEnabled()) LCInstallMicProbe();
        NSUserDefaults *defaults = LCSharedDefaultsCached();
        BOOL on = [defaults boolForKey:@"LCMirrorSession"] || LCKeepAliveEnabled();
        BOOL active = [defaults boolForKey:@"LCMirrorActive"];
        BOOL low = [defaults boolForKey:@"LCMirrorLowPower"];
        dispatch_async(dispatch_get_main_queue(), ^{
            LCGuestMirrorActive = active;
            UIApplication *app = LCGuestApplication();
            LCGuestLowPower = low || (app && !app.protectedDataAvailable);
            if (on && hostConnection) {
                if (!LCGuestMirrorTimer) LCStartGuestMirror(hostConnection);
            } else if (!on) {
                LCStopGuestMirror();
            }
        });
    });
    dispatch_resume(flagTimer);
}

static void LCInstallMirrorObserver(void) {
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, LCMirrorDarwinCallback,
                                    CFSTR("com.kdt.livecontainer.mirror"), NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
    NSUserDefaults *defaults = LCSharedDefaultsCached();
    LCGuestMirrorActive = [defaults boolForKey:@"LCMirrorActive"];
    LCGuestLowPower = [defaults boolForKey:@"LCMirrorLowPower"];
    // 内存警告主动还内存，别等 jetsam 挑中；息屏/亮屏事件留诊断痕迹。
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidReceiveMemoryWarningNotification
        object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(__unused NSNotification *note) {
            malloc_zone_pressure_relief(NULL, 0);
            LCWriteKeepAliveDiag(@"memory-warning");
        }];
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationProtectedDataWillBecomeUnavailable
        object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(__unused NSNotification *note) {
            LCGuestLowPower = YES; LCWriteKeepAliveDiag(@"screen-off");
        }];
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationProtectedDataDidBecomeAvailable
        object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(__unused NSNotification *note) {
            LCGuestLowPower = [LCSharedDefaultsCached() boolForKey:@"LCMirrorLowPower"];
            LCWriteKeepAliveDiag(@"screen-on");
        }];
    if (([defaults boolForKey:@"LCMirrorSession"] || LCKeepAliveEnabled()) && hostConnection) {
        LCStartGuestMirror(hostConnection);
    }
    // 装 observer 当场写首次 diag（不等 renew）：hostConnection 空否、
    // timer 启动否、suite 实际值都在 LCKeepAliveGuest* 键里，宿主日志对照。
    LCWriteKeepAliveDiag(@"install-observer");
}

extern NSString *LCRunGuestExtension(NSDictionary *request, int argc, char *argv[], char *envp[], char *apple[]);

int LivePlugInMain(int argc, char *argv[], char *envp[], char *apple[]) {
    NSString* configError = [LivePlugInHandler retrieveLaunchConfiguration];
    if (configError) {
        [LivePlugInHandler reportLivePlugInError:configError];
        return 1;
    }

    NSDictionary *appInfo = LivePlugInHandler.retrievedAppInfo;

    // The host may not be able to look us up by pid, so it flips a shared flag and
    // posts a Darwin notification; we start pushing frames on our own connection.
    if (LCMicProbeEnabled()) LCInstallMicProbe();
    LCInstallMirrorObserver();
    LCStartFlagPolling();

    configError = LCRunGuestExtension(appInfo, argc, argv, envp, apple);
    
    if(configError) {
        [LivePlugInHandler reportLivePlugInError:configError];
    }
    return 1;
}
