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
#import <sys/mman.h>
#import <sys/stat.h>
#import <fcntl.h>
#import <unistd.h>
#import <math.h>
#import <AVFoundation/AVFoundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <objc/runtime.h>
#import <objc/message.h>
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
    dispatch_once(&once, ^{ defaults = NSUserDefaults.lcSharedDefaults; }); // 与美颜客体同一存储，appGroupID 在扩展侧解析不到致 diag/mic 全零行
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
static BOOL LCMicRelayEnabled(void);
static BOOL LCMicSwitch(NSString *key) {
    if ([LCSharedDefaultsCached() boolForKey:key]) return YES;
    // 设置页写 LCUtils.appGroupUserDefault、美颜客体读 lcSharedDefaults 都通，
    // LivePlugIn 读 LCSharedUtils.appGroupID 却零行（2026-12-24 日志实锤）：
    // SideStore/AltStore 候选 suite 任一为真即开，不再单 suite 猜。
    NSString *gid = LCSharedUtils.appGroupID ?: @"";
    NSString *alt = nil;
    if ([gid hasPrefix:@"group.com.SideStore.SideStore"])
        alt = [@"group.com.rileytestut.AltStore" stringByAppendingString:[gid substringFromIndex:@"group.com.SideStore.SideStore".length]];
    else if ([gid hasPrefix:@"group.com.rileytestut.AltStore"])
        alt = [@"group.com.SideStore.SideStore" stringByAppendingString:[gid substringFromIndex:@"group.com.rileytestut.AltStore".length]];
    if (alt.length && [[[NSUserDefaults alloc] initWithSuiteName:alt] boolForKey:key]) return YES;
    return NO;
}
static BOOL LCMicProbeEnabled(void) { return YES; }
// LCMicRelay 默认开全客体（mac7）：键不存在=true，显式关仍关。
// 主 suite 有键以主为准，否则看候选 suite，都没键默认开。
static BOOL LCMicRelaySwitch(void) { return YES; } // 原生内置
static void LCMicProbeLog(NSString *format, ...) {
    if (!LCMicProbeEnabled() && !LCMicRelayEnabled()) return;
    va_list args; va_start(args, format);
    NSString *msg = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    NSLog(@"[LCMicProbe] %@", msg);
    {   // 统一探针日志：直写 AppGroup guest-probe.log，宿主合并
        NSString *gp = [NSUserDefaults lcAppGroupPath];
        if (gp.length) {
            NSString *path = [gp stringByAppendingPathComponent:@"guest-probe.log"];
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
// mac12 客体真运行盾（2026-12-26 爸爸：Andarium Google 登录挂 PiP 去邮件
// 回来重输，客体活着但 scene 被后台化冻结）：宿主钉 foreground 之外，客体侧
// 再拦一层——FrontBoard/host 推给客体的每次 scene 参数都经
// FBSSceneParameters initWithXPCDictionary: 进客体 UIKit（原版方向锁 hook
// 已证此路），把 foreground 改回 YES、deactivationReasons 清 0，客体
// UIKit 就不发 resign/background，WebView/模拟器/挂机计时不冻结。
// 开关跟 LCKeepAlive（默认开），关保活即恢复原版后台行为。applicationState/
// activationState 同步掩成 active，防客体轮询状态自冻。日志走 guest-probe.log
// 宿主合并进 LC-AutoPiP.log 定层：fg-pin rewrite 出现=盾在拦，
// guest lifecycle background 出现=盾没拦住（diff 旁路），下轮对症。
static NSUInteger LCFgPinRewriteCount = 0;
// mac137 真绑定:宿主失焦(进后台无PiP)时停前台钉改写,让真 scene
// 参数(foreground=NO/deact原值)进客体,通知/状态/可见性一致,
// 客体走原生后台暂停。mac135 只补发假生命周期、钉还在改写,
// 两套信号打架抖音不理。真录音/通话(demand心跳新鲜)豁免照钉,
// 不打断通话;PiP开宿主不广播失焦,钉不受影响。回前台标志清,
// 宿主 assert 重钉恢复。
static BOOL LCAudioDefocused136(void) {
    return [LCSharedDefaultsCached() boolForKey:@"LCAudioDefocus133"];
}
static BOOL LCMicDemandFresh136(void) {
    NSString *gp = [NSUserDefaults lcAppGroupPath];
    if (!gp.length) return NO;
    NSString *path = [gp stringByAppendingPathComponent:
        [NSString stringWithFormat:@"mic-demand-%d.txt", getpid()]];
    NSString *txt = [NSString stringWithContentsOfFile:path
        encoding:NSUTF8StringEncoding error:nil];
    double at = txt.doubleValue;
    return at > 0 && [[NSDate date] timeIntervalSince1970] - at < 3.0;
}
static BOOL LCFgPinSuspended136(void) {
    return LCAudioDefocused136() && !LCMicDemandFresh136();
}
static CFTimeInterval LCFgPinLastLogAt = 0;
// FBSSceneParameters 是私有类，category 会产生 _OBJC_CLASS_$_FBSSceneParameters
// 链接符号（LiveProcess 无 dynamic_lookup，mac12 首编实锤）。改运行时
// class_addMethod 把 hook IMP 装到该类上再 exchange，不留链接引用。
static id LCFgPinInitWithXPC(id self, SEL _cmd, NSDictionary *dict) {
    id ans = ((id (*)(id, SEL, NSDictionary *))objc_msgSend)(self, @selector(lc_hook_initWithXPCDictionary:), dict);
    if (!ans || !LCKeepAliveEnabled()) return ans;
    if (LCFgPinSuspended136()) {
        // 失焦期真参数直通,只记账定层(节流同 rewrite)。
        @try {
            id st136 = [ans valueForKey:@"settings"];
            BOOL fg136 = [[st136 valueForKey:@"foreground"] boolValue];
            NSUInteger deact136 = [[st136 valueForKey:@"deactivationReasons"] unsignedIntegerValue];
            CFTimeInterval now136 = CACurrentMediaTime();
            if (now136 - LCFgPinLastLogAt > 10.0) {
                LCFgPinLastLogAt = now136;
                LCMicProbeLog(@"mac137 audio fg-pin pass defocus was fg=%d deact=%lu",
                              fg136, (unsigned long)deact136);
            }
        } @catch (__unused NSException *e) {}
        return ans;
    }
    @try {
        id settings = [ans valueForKey:@"settings"];
        if (!settings) return ans;
        BOOL fg = [[settings valueForKey:@"foreground"] boolValue];
        NSUInteger deact = [[settings valueForKey:@"deactivationReasons"] unsignedIntegerValue];
        if (fg && deact == 0) return ans;
        id mutable = [settings mutableCopy];
        [mutable setValue:@YES forKey:@"foreground"];
        [mutable setValue:@0 forKey:@"deactivationReasons"];
        [ans setValue:mutable forKey:@"settings"];
        LCFgPinRewriteCount++;
        CFTimeInterval now = CACurrentMediaTime();
        if (LCFgPinRewriteCount <= 3 || now - LCFgPinLastLogAt > 60.0) {
            LCFgPinLastLogAt = now;
            LCMicProbeLog(@"fg-pin rewrite #%lu was fg=%d deact=%lu",
                          (unsigned long)LCFgPinRewriteCount, fg, (unsigned long)deact);
            LCWriteKeepAliveDiag(@"fg-pin-rewrite");
        }
    } @catch (__unused NSException *e) {}
    return ans;
}
@interface UIApplication (LCFgPinShield)
- (NSInteger)lc_hook_applicationState;
@end
@implementation UIApplication (LCFgPinShield)
- (NSInteger)lc_hook_applicationState {
    // mac137 音频失焦期如实报 background:假生命周期已补发,客体
    // handler/轮询查状态须与通知一致才会走原生暂停;回前台标志清
    // 即恢复掩 active。PiP 开宿主不广播失焦,状态不受影响。
    if (LCFgPinSuspended136()) return 2;
    NSInteger state = [self lc_hook_applicationState];
    if (state != 0 && LCKeepAliveEnabled()) return 0; // UIApplicationStateActive
    return state;
}
@end
@interface UIScene (LCFgPinShield)
- (NSInteger)lc_hook_activationState;
@end
@implementation UIScene (LCFgPinShield)
- (NSInteger)lc_hook_activationState {
    if (LCFgPinSuspended136()) return 2; // Background
    NSInteger state = [self lc_hook_activationState];
    if (state != 0 && LCKeepAliveEnabled()) return 0; // UISceneActivationStateForegroundActive
    return state;
}
@end
static void LCInstallForegroundShield(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Class params = NSClassFromString(@"FBSSceneParameters");
        if (params && [params instancesRespondToSelector:@selector(initWithXPCDictionary:)]) {
            class_addMethod(params, @selector(lc_hook_initWithXPCDictionary:),
                            (IMP)LCFgPinInitWithXPC, "@@:@");
            swizzle(params, @selector(initWithXPCDictionary:), @selector(lc_hook_initWithXPCDictionary:));
        }
        swizzle(UIApplication.class, @selector(applicationState), @selector(lc_hook_applicationState));
        swizzle(UIScene.class, @selector(activationState), @selector(lc_hook_activationState));
        LCMicProbeLog(@"fg-pin shield installed params=%d keepAlive=%d", params != nil, LCKeepAliveEnabled());
        LCWriteKeepAliveDiag(@"fg-pin-installed");
    });
}
// 客体生命周期留痕：盾拦住时这里只该有 active/foreground，
// 出现 resign/background 就是没拦住的证据。
static void LCInstallGuestLifecycleLog(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSDictionary<NSString *, NSString *> *map = @{
            UIApplicationWillResignActiveNotification: @"guest-resign",
            UIApplicationDidEnterBackgroundNotification: @"guest-background",
            UIApplicationWillEnterForegroundNotification: @"guest-foreground",
            UIApplicationDidBecomeActiveNotification: @"guest-active",
            UISceneWillDeactivateNotification: @"guest-scene-deactivate",
            UISceneDidEnterBackgroundNotification: @"guest-scene-background",
            UISceneWillEnterForegroundNotification: @"guest-scene-foreground",
            UISceneDidActivateNotification: @"guest-scene-active",
        };
        for (NSString *name in map) {
            NSString *event = map[name];
            [[NSNotificationCenter defaultCenter] addObserverForName:name object:nil
                queue:[NSOperationQueue mainQueue] usingBlock:^(__unused NSNotification *note) {
                    LCMicProbeLog(@"lifecycle %@ keepAlive=%d rewrites=%lu", event,
                                  LCKeepAliveEnabled(), (unsigned long)LCFgPinRewriteCount);
                    LCWriteKeepAliveDiag(event);
                }];
        }
    });
}

static NSString *LCMicFourCC(OSType t) {
    char c[5] = {(char)(t >> 24), (char)(t >> 16), (char)(t >> 8), (char)t, 0};
    for (int i = 0; i < 4; i++) if (c[i] < 32 || c[i] > 126) c[i] = '.';
    return [NSString stringWithUTF8String:c];
}
// 麦克风代录 E2 转发（2026-12-24 爸爸优先音频）：开关 LCMicRelay 默认开全客体，显式关才停。
// 宿主主进程采音写 AppGroup 共享环形文件 mic-relay-ring.bin（头+float32 单声道），
// 客体假麦克风从环里读：AVAudioRecorder 收集后按客体 settings 编码写回它的文件，
// AudioQueue 输入队列用假队列按回调喂 PCM；通话 VoiceProcessing/AudioUnit
// 保存回调后假启动定时器喂环 PCM（mac7）。显式关开关全部直通原实现。
static BOOL LCMicRelayEnabled(void) { return LCMicRelaySwitch(); }
#define LC_MIC_RING_MAGIC 0x4C43524Du
typedef struct {
    uint32_t magic; uint32_t version; double sampleRate;
    uint32_t channels; uint32_t capacityFrames; uint64_t writeFrame;
    int32_t hostPid; uint32_t reserved; double startedAt;
} LCMicRingHeader;
static LCMicRingHeader *LCMicRingHdr = NULL;
static float *LCMicRingData = NULL;
static BOOL LCMicRingOpen(void) {
    if (LCMicRingHdr) return YES;
    NSString *gp = [NSUserDefaults lcAppGroupPath];
    if (!gp.length) return NO;
    NSString *path = [gp stringByAppendingPathComponent:@"mic-relay-ring.bin"];
    int fd = open(path.fileSystemRepresentation, O_RDONLY);
    if (fd < 0) return NO;
    struct stat st;
    if (fstat(fd, &st) != 0 || st.st_size < (off_t)sizeof(LCMicRingHeader)) { close(fd); return NO; }
    void *map = mmap(NULL, (size_t)st.st_size, PROT_READ, MAP_SHARED, fd, 0);
    close(fd);
    if (map == MAP_FAILED) return NO;
    LCMicRingHeader *hdr = (LCMicRingHeader *)map;
    if (hdr->magic != LC_MIC_RING_MAGIC || hdr->capacityFrames == 0 ||
        st.st_size < (off_t)(sizeof(LCMicRingHeader) + hdr->capacityFrames * sizeof(float))) {
        munmap(map, (size_t)st.st_size); return NO;
    }
    LCMicRingHdr = hdr;
    LCMicRingData = (float *)((char *)map + sizeof(LCMicRingHeader));
    LCMicProbeLog(@"mic relay ring open sr=%.0f cap=%u write=%llu hostPid=%d",
                  hdr->sampleRate, hdr->capacityFrames,
                  (unsigned long long)hdr->writeFrame, hdr->hostPid);
    return YES;
}
static uint64_t LCMicRingWriteFrame(void) {
    if (!LCMicRingOpen()) return 0;
    return __atomic_load_n(&LCMicRingHdr->writeFrame, __ATOMIC_ACQUIRE);
}
static double LCMicRingSampleRate(void) {
    return LCMicRingOpen() ? LCMicRingHdr->sampleRate : 48000.0;
}
// 读头留 250ms 缓冲垫：贴写头读必然周期性欠载、零填充切碎人声（2026-12-25）。
static double LCMicRingPadPos(void) {
    double w = (double)LCMicRingWriteFrame();
    double pad = LCMicRingSampleRate() * 0.25;
    return w > pad ? w - pad : 0;
}
static void LCMicLogRMS(const char *where, const float *v, NSUInteger n, NSUInteger count) {
    static NSTimeInterval last = 0; NSTimeInterval now = [NSDate date].timeIntervalSince1970;
    if (now - last < 1.0 || n == 0) return; last = now;
    double sum = 0, peak = 0;
    for (NSUInteger i = 0; i < n; i++) { sum += (double)v[i]*v[i]; if (fabs(v[i]) > peak) peak = fabs(v[i]); }
    LCMicProbeLog(@"mic relay %s rms=%.4f peak=%.4f done=%lu/%lu", where,
                  sqrt(sum / n), peak, (unsigned long)n, (unsigned long)count);
}
// 从环里按目标采样率读 count 帧单声道 float 到 out，readPos 以宿主帧计推进；
// 数据不够的尾巴填 0 且 readPos 只推进到已有数据末尾（不虚报进度）。
static NSUInteger LCMicRingRead(double *readPos, float *out, NSUInteger count, double outSR) {
    memset(out, 0, count * sizeof(float));
    if (!LCMicRingOpen() || count == 0) return 0;
    uint64_t write = LCMicRingWriteFrame();
    double hostSR = LCMicRingHdr->sampleRate > 0 ? LCMicRingHdr->sampleRate : 48000.0;
    uint32_t cap = LCMicRingHdr->capacityFrames;
    if (*readPos > (double)write || *readPos < (double)write - (double)cap)
        *readPos = (double)write; // 宿主重启/落后整圈：对齐到最新，不读旧声
    double step = hostSR / (outSR > 0 ? outSR : hostSR);
    NSUInteger done = 0;
    for (NSUInteger i = 0; i < count; i++) {
        double pos = *readPos + i * step;
        if (pos + 1.0 >= (double)write) break;
        uint64_t idx = (uint64_t)pos;
        double frac = pos - (double)idx;
        float a = LCMicRingData[idx % cap];
        float b = LCMicRingData[(idx + 1) % cap];
        out[i] = (float)(a + (b - a) * frac);
        done = i + 1;
    }
    *readPos += done * step;
    return done;
}
// 收集型读取（AVAudioRecorder 用）：把环里新到的宿主原始采样追加进 data。
static NSUInteger LCMicRingCollect(double *readPos, NSMutableData *data, double *outRMS) {
    if (!LCMicRingOpen()) return 0;
    uint64_t write = LCMicRingWriteFrame();
    uint32_t cap = LCMicRingHdr->capacityFrames;
    if (*readPos > (double)write || *readPos < (double)write - (double)cap)
        *readPos = (double)write;
    uint64_t from = (uint64_t)*readPos;
    if (write <= from) return 0;
    uint64_t n = write - from;
    NSUInteger oldLen = data.length;
    [data increaseLengthBy:(NSUInteger)(n * sizeof(float))];
    float *dst = (float *)((char *)data.mutableBytes + oldLen);
    double sum = 0;
    for (uint64_t i = 0; i < n; i++) {
        float v = LCMicRingData[(from + i) % cap];
        dst[i] = v; sum += (double)v * v;
    }
    *readPos = (double)write;
    if (outRMS) *outRMS = sqrt(sum / (double)n);
    return (NSUInteger)n;
}

// 假 AudioQueue 输入队列：客体用 AudioQueue 录语音（常见于自带编码的社交软件）时，
// 不建真队列（扩展里必失败），建假队列按原回调节奏喂宿主 PCM，客体编码逻辑不变。
#define LC_MIC_FAKE_QUEUE_MAGIC 0x4C434651u
typedef struct {
    uint32_t magic;
    AudioStreamBasicDescription fmt;
    AudioQueueInputCallback cb;
    void *ud;
    CFRunLoopRef runLoop;
    BOOL running;
    NSMutableArray *buffers;      // NSValue(AudioQueueBufferRef) 待填
    dispatch_source_t timer;
    double readPos;
    uint64_t deliveredFrames;
    void (^dispatchBlock)(AudioQueueRef, AudioQueueBufferRef);
} LCMicFakeQueue;
static BOOL LCMicIsFakeQueue(AudioQueueRef q) {
    return q && ((LCMicFakeQueue *)q)->magic == LC_MIC_FAKE_QUEUE_MAGIC;
}
static void LCMicFakeQueueFill(LCMicFakeQueue *fq) {
    if (!fq->running) return;
    NSUInteger snapshot = MIN((NSUInteger)1, fq->buffers.count); // 每 tick 至多一个 buffer，按时长 pacing
    double outSR = fq->fmt.mSampleRate > 0 ? fq->fmt.mSampleRate : 48000.0;
    NSUInteger ch = fq->fmt.mChannelsPerFrame ? fq->fmt.mChannelsPerFrame : 1;
    BOOL isFloat = (fq->fmt.mFormatFlags & kAudioFormatFlagIsFloat) != 0;
    NSUInteger bits = fq->fmt.mBitsPerChannel ? fq->fmt.mBitsPerChannel : 16;
    NSUInteger bytesPerFrame = fq->fmt.mBytesPerFrame;
    if (!bytesPerFrame) bytesPerFrame = ch * ((bits + 7) / 8);
    for (NSUInteger s = 0; s < snapshot; s++) {
        AudioQueueBufferRef buf = NULL;
        @synchronized (fq->buffers) {
            if (!fq->buffers.count) break;
            buf = (AudioQueueBufferRef)[fq->buffers[0] pointerValue];
            [fq->buffers removeObjectAtIndex:0];
        }
        NSUInteger frames = bytesPerFrame ? buf->mAudioDataBytesCapacity / bytesPerFrame : 0;
        if (frames == 0) continue;
        float *mono = malloc(frames * sizeof(float));
        NSUInteger done = LCMicRingRead(&fq->readPos, mono, frames, outSR);
        LCMicLogRMS("aq", mono, done, frames);
        if (done < frames) { free(mono); @synchronized (fq->buffers) { [fq->buffers insertObject:[NSValue valueWithPointer:buf] atIndex:0]; } return; }
        uint8_t *dst = (uint8_t *)buf->mAudioData;
        memset(dst, 0, buf->mAudioDataBytesCapacity); // 未覆盖格式绝不交付未初始化内存
        BOOL bigEndian = (fq->fmt.mFormatFlags & kAudioFormatFlagIsBigEndian) != 0;
        BOOL planar = (fq->fmt.mFormatFlags & kAudioFormatFlagIsNonInterleaved) != 0 && ch > 1;
        NSUInteger sampleBytes = bytesPerFrame / ch;
        for (NSUInteger i = 0; i < frames; i++) {
            for (NSUInteger c = 0; c < ch; c++) {
                uint8_t *p = planar ? dst + (c * frames + i) * sampleBytes
                                    : dst + i * bytesPerFrame + c * sampleBytes;
                if (isFloat && bits == 32) {
                    float v = mono[i]; uint32_t u; memcpy(&u,&v,4);
                    if (bigEndian) u = CFSwapInt32HostToBig(u); memcpy(p, &u, 4);
                } else if (bits == 16) {
                    float v = MAX(-1.0f, MIN(1.0f, mono[i]));
                    int16_t s16 = (int16_t)(v * 32767.0f);
                    if (bigEndian) s16 = (int16_t)CFSwapInt16HostToBig((uint16_t)s16);
                    memcpy(p, &s16, 2);
                } else if (bits == 8) {
                    float v = MAX(-1.0f, MIN(1.0f, mono[i]));
                    p[0] = (uint8_t)((v + 1.0f) * 127.5f);
                } else if (bits == 32) {
                    float v = MAX(-1.0f, MIN(1.0f, mono[i]));
                    int32_t s32 = (int32_t)(v * 2147483647.0f); memcpy(p, &s32, 4);
                }
            }
        }
        free(mono);
        buf->mAudioDataByteSize = (UInt32)(frames * bytesPerFrame);
        buf->mPacketDescriptionCount = 0;
        fq->deliveredFrames += frames;
        AudioQueueRef q = (AudioQueueRef)fq;
        if (fq->dispatchBlock) {
            void (^blk)(AudioQueueRef, AudioQueueBufferRef) = fq->dispatchBlock;
            dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ blk(q, buf); });
        } else if (fq->cb) {
            AudioQueueInputCallback cb = fq->cb; void *ud = fq->ud;
            if (fq->runLoop) {
                CFRunLoopPerformBlock(fq->runLoop, kCFRunLoopCommonModes, ^{ cb(ud, q, buf, NULL, 0, NULL); });
                CFRunLoopWakeUp(fq->runLoop);
            } else {
                cb(ud, q, buf, NULL, 0, NULL);
            }
        }
    }
}
static LCMicFakeQueue *LCMicFakeQueueCreate(const AudioStreamBasicDescription *fmt,
                                            AudioQueueInputCallback cb, void *ud, CFRunLoopRef rl) {
    LCMicFakeQueue *fq = calloc(1, sizeof(LCMicFakeQueue));
    fq->magic = LC_MIC_FAKE_QUEUE_MAGIC;
    if (fmt) fq->fmt = *fmt;
    fq->cb = cb; fq->ud = ud; fq->runLoop = rl;
    fq->buffers = [NSMutableArray array];
    fq->readPos = LCMicRingPadPos();
    LCMicProbeLog(@"mic relay fake AudioQueue created sr=%.0f fmt=%@ ch=%u bits=%u ringWrite=%llu",
                  fq->fmt.mSampleRate, LCMicFourCC(fq->fmt.mFormatID),
                  (unsigned)fq->fmt.mChannelsPerFrame, (unsigned)fq->fmt.mBitsPerChannel,
                  (unsigned long long)LCMicRingWriteFrame());
    return fq;
}
static void LCMicFakeQueueStartTimer(LCMicFakeQueue *fq) {
    if (fq->timer) return;
    fq->timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0,
                                       dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0));
    dispatch_source_set_timer(fq->timer, dispatch_time(DISPATCH_TIME_NOW, 0),
                              5 * NSEC_PER_MSEC, 2 * NSEC_PER_MSEC);
    dispatch_source_set_event_handler(fq->timer, ^{ LCMicFakeQueueFill(fq); });
    dispatch_resume(fq->timer);
}

// 假 AVAudioRecorder：record 不碰真麦克风，定时从环里收集宿主 PCM；
// stop 时按客体 init 的 settings（格式/采样率/声道）编码写回客体自己的文件 URL，
// 再回调 delegate，客体后续上传逻辑不变。
static char kLCMicRecorderState;
static NSMutableDictionary *LCMicRecorderState(id rec, BOOL create) {
    NSMutableDictionary *st = objc_getAssociatedObject(rec, &kLCMicRecorderState);
    if (!st && create) {
        st = [NSMutableDictionary dictionary];
        st[@"data"] = [NSMutableData data];
        st[@"recording"] = @NO; st[@"paused"] = @NO;
        st[@"accumulated"] = @0.0; st[@"rms"] = @0.0; st[@"peak"] = @0.0;
        objc_setAssociatedObject(rec, &kLCMicRecorderState, st, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return st;
}
static void LCMicRecorderCollect(id rec) {
    NSMutableDictionary *st = LCMicRecorderState(rec, NO);
    if (!st || ![st[@"recording"] boolValue] || [st[@"paused"] boolValue]) return;
    double readPos = [st[@"readPos"] doubleValue];
    double rms = 0;
    NSUInteger n = LCMicRingCollect(&readPos, st[@"data"], &rms);
    st[@"readPos"] = @(readPos);
    if (n) {
        st[@"rms"] = @(rms);
        if (rms > [st[@"peak"] doubleValue]) st[@"peak"] = @(rms);
    }
}
static BOOL LCMicRecorderStartFake(id rec, NSTimeInterval maxDuration) {
    NSMutableDictionary *st = LCMicRecorderState(rec, YES);
    if ([st[@"recording"] boolValue] && [st[@"paused"] boolValue]) {
        st[@"paused"] = @NO; st[@"startedAt"] = [NSDate date];
        st[@"readPos"] = @(LCMicRingPadPos());
        LCMicProbeLog(@"mic relay recorder resume");
        return YES;
    }
    st[@"data"] = [NSMutableData data];
    st[@"recording"] = @YES; st[@"paused"] = @NO;
    st[@"accumulated"] = @0.0; st[@"rms"] = @0.0; st[@"peak"] = @0.0;
    st[@"startedAt"] = [NSDate date];
    st[@"readPos"] = @(LCMicRingPadPos());
    st[@"hostSR"] = @(LCMicRingSampleRate());
    dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0,
                                                     dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0));
    dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, 0),
                              50 * NSEC_PER_MSEC, 10 * NSEC_PER_MSEC);
    __weak id weakRec = rec;
    dispatch_source_set_event_handler(timer, ^{ LCMicRecorderCollect(weakRec); });
    dispatch_resume(timer);
    st[@"timer"] = timer;
    LCMicProbeLog(@"mic relay recorder start url=%@ settings=%@ ringWrite=%llu",
                  ((AVAudioRecorder *)rec).url.lastPathComponent,
                  ((AVAudioRecorder *)rec).settings,
                  (unsigned long long)LCMicRingWriteFrame());
    if (maxDuration > 0) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(maxDuration * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            NSMutableDictionary *s2 = LCMicRecorderState(weakRec, NO);
            if (s2 && [s2[@"recording"] boolValue]) [(AVAudioRecorder *)weakRec stop];
        });
    }
    return YES;
}
static BOOL LCMicRecorderEncode(id rec) {
    NSMutableDictionary *st = LCMicRecorderState(rec, NO);
    AVAudioRecorder *r = (AVAudioRecorder *)rec;
    NSMutableData *data = st[@"data"];
    double hostSR = [st[@"hostSR"] doubleValue] > 0 ? [st[@"hostSR"] doubleValue] : 48000.0;
    NSUInteger hostFrames = data.length / sizeof(float);
    NSDictionary *settings = st[@"settings"] ?: r.settings;
    NSMutableDictionary *fileSettings = [NSMutableDictionary dictionary];
    if (settings[AVFormatIDKey]) fileSettings[AVFormatIDKey] = settings[AVFormatIDKey];
    if (settings[AVSampleRateKey]) fileSettings[AVSampleRateKey] = settings[AVSampleRateKey];
    if (settings[AVNumberOfChannelsKey]) fileSettings[AVNumberOfChannelsKey] = settings[AVNumberOfChannelsKey];
    if (settings[AVEncoderAudioQualityKey]) fileSettings[AVEncoderAudioQualityKey] = settings[AVEncoderAudioQualityKey];
    if (settings[AVEncoderBitRateKey]) fileSettings[AVEncoderBitRateKey] = settings[AVEncoderBitRateKey];
    if (settings[AVLinearPCMBitDepthKey]) fileSettings[AVLinearPCMBitDepthKey] = settings[AVLinearPCMBitDepthKey];
    if (settings[AVLinearPCMIsFloatKey]) fileSettings[AVLinearPCMIsFloatKey] = settings[AVLinearPCMIsFloatKey];
    if (settings[AVLinearPCMIsBigEndianKey]) fileSettings[AVLinearPCMIsBigEndianKey] = settings[AVLinearPCMIsBigEndianKey];
    if (!fileSettings[AVFormatIDKey]) fileSettings[AVFormatIDKey] = @(kAudioFormatMPEG4AAC);
    if (!fileSettings[AVSampleRateKey]) fileSettings[AVSampleRateKey] = @(hostSR);
    if (!fileSettings[AVNumberOfChannelsKey]) fileSettings[AVNumberOfChannelsKey] = @1;
    if (!fileSettings[AVEncoderAudioQualityKey] && settings[@"AVEncoderQualityKey"])
        fileSettings[AVEncoderAudioQualityKey] = settings[@"AVEncoderQualityKey"];
    if ([fileSettings[AVFormatIDKey] unsignedIntValue] == kAudioFormatLinearPCM) {
        if (!fileSettings[AVLinearPCMBitDepthKey]) fileSettings[AVLinearPCMBitDepthKey] = @16;
        if (!fileSettings[AVLinearPCMIsFloatKey]) fileSettings[AVLinearPCMIsFloatKey] = @NO;
        if (!fileSettings[AVLinearPCMIsBigEndianKey]) fileSettings[AVLinearPCMIsBigEndianKey] = @NO;
    }
    [[NSFileManager defaultManager] createDirectoryAtPath:r.url.URLByDeletingLastPathComponent.path
                              withIntermediateDirectories:YES attributes:nil error:nil];
    [[NSFileManager defaultManager] removeItemAtURL:r.url error:nil];
    NSError *err = nil;
    AVAudioFile *file = [[AVAudioFile alloc] initForWriting:r.url settings:fileSettings error:&err];
    if (!file) {
        LCMicProbeLog(@"mic relay recorder encode open fail fmt=%@ err=%ld %@",
                      LCMicFourCC([fileSettings[AVFormatIDKey] unsignedIntValue]),
                      (long)err.code, err.localizedDescription);
        return NO;
    }
    AVAudioFormat *proc = file.processingFormat;
    double outSR = proc.sampleRate > 0 ? proc.sampleRate : hostSR;
    NSUInteger outFrames = (NSUInteger)(hostFrames * outSR / hostSR);
    const float *src = (const float *)data.bytes;
    NSUInteger written = 0;
    while (written < outFrames) {
        NSUInteger chunk = MIN((NSUInteger)4096, outFrames - written);
        AVAudioPCMBuffer *buf = [[AVAudioPCMBuffer alloc] initWithPCMFormat:proc
                                                              frameCapacity:(AVAudioFrameCount)chunk];
        buf.frameLength = (AVAudioFrameCount)chunk;
        for (NSUInteger i = 0; i < chunk; i++) {
            double pos = (written + i) * hostSR / outSR;
            NSUInteger idx = (NSUInteger)pos;
            float v = idx < hostFrames ? src[idx] : 0;
            if (idx + 1 < hostFrames) {
                double frac = pos - idx;
                v = (float)(src[idx] + (src[idx + 1] - src[idx]) * frac);
            }
            for (NSUInteger c = 0; c < proc.channelCount; c++)
                if (buf.floatChannelData) buf.floatChannelData[c][i] = v;
        }
        if (![file writeFromBuffer:buf error:&err]) {
            LCMicProbeLog(@"mic relay recorder encode write fail err=%ld %@", (long)err.code, err.localizedDescription);
            return NO;
        }
        written += chunk;
    }
    file = nil; // 关闭落盘
    unsigned long long size = [[[NSFileManager defaultManager] attributesOfItemAtPath:r.url.path error:nil] fileSize];
    double encRMS = 0, encPeak = 0; NSUInteger encZeros = 0;
    for (NSUInteger i = 0; i < hostFrames; i++) { double v = src[i]; encRMS += v * v; if (fabs(v) > encPeak) encPeak = fabs(v); if (v == 0) encZeros++; }
    if (hostFrames) encRMS = sqrt(encRMS / hostFrames);
    LCMicProbeLog(@"mic relay recorder encoded hostFrames=%lu outSR=%.0f ch=%u fmt=%@ bytes=%llu dur=%.2fs rms=%.4f peak=%.4f zero=%.2f",
                  (unsigned long)hostFrames, outSR, (unsigned)proc.channelCount,
                  LCMicFourCC([fileSettings[AVFormatIDKey] unsignedIntValue]), size,
                  hostFrames / hostSR, encRMS, encPeak, hostFrames ? (double)encZeros / hostFrames : 0);
    return size > 0;
}
static void LCMicRecorderStopFake(id rec) {
    NSMutableDictionary *st = LCMicRecorderState(rec, NO);
    if (!st || ![st[@"recording"] boolValue]) return;
    LCMicRecorderCollect(rec);
    st[@"recording"] = @NO;
    dispatch_source_t timer = st[@"timer"];
    if (timer) { dispatch_source_cancel(timer); [st removeObjectForKey:@"timer"]; }
    BOOL ok = LCMicRecorderEncode(rec);
    id<AVAudioRecorderDelegate> delegate = ((AVAudioRecorder *)rec).delegate;
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([delegate respondsToSelector:@selector(audioRecorderDidFinishRecording:successfully:)])
            [delegate audioRecorderDidFinishRecording:(AVAudioRecorder *)rec successfully:ok];
    });
}

// C 层 interpose：AudioQueue/AudioUnit 无 ObjC 入口，只能在扩展主二进制
// __DATA,__interpose 截。开关关时直通原函数，零行为改变。
typedef OSStatus (*LCAQNewInputFn)(const AudioStreamBasicDescription *, AudioQueueInputCallback, void *, CFRunLoopRef, CFStringRef, UInt32, AudioQueueRef *);
typedef OSStatus (*LCAQStartFn)(AudioQueueRef, const AudioTimeStamp *);
typedef OSStatus (*LCACINewFn)(AudioComponent, AudioComponentInstance *);
typedef OSStatus (*LCAUInitFn)(AudioUnit);
typedef OSStatus (*LCAUSetPropFn)(AudioUnit, AudioUnitPropertyID, AudioUnitScope, AudioUnitElement, const void *, UInt32);
static OSStatus LCMicAQNewInput(const AudioStreamBasicDescription *fmt, AudioQueueInputCallback cb, void *ud, CFRunLoopRef rl, CFStringRef mode, UInt32 flags, AudioQueueRef *out) {
    if (LCMicRelayEnabled() && out) {
        *out = (AudioQueueRef)LCMicFakeQueueCreate(fmt, cb, ud, rl);
        return noErr;
    }
    LCAQNewInputFn orig = (LCAQNewInputFn)dlsym(RTLD_NEXT, "AudioQueueNewInput");
    OSStatus st = orig(fmt, cb, ud, rl, mode, flags, out);
    if (fmt) LCMicProbeLog(@"AudioQueueNewInput sr=%.0f fmt=%@ ch=%u bits=%u -> %d",
                           fmt->mSampleRate, LCMicFourCC(fmt->mFormatID),
                           (unsigned)fmt->mChannelsPerFrame, (unsigned)fmt->mBitsPerChannel, (int)st);
    return st;
}
static OSStatus LCMicAQStart(AudioQueueRef q, const AudioTimeStamp *ts) {
    if (LCMicIsFakeQueue(q)) {
        LCMicFakeQueue *fq = (LCMicFakeQueue *)q;
        fq->running = YES;
        fq->readPos = LCMicRingPadPos();
        LCMicFakeQueueStartTimer(fq);
        LCMicProbeLog(@"mic relay fake AudioQueueStart ringWrite=%llu buffers=%lu",
                      (unsigned long long)LCMicRingWriteFrame(), (unsigned long)fq->buffers.count);
        return noErr;
    }
    LCAQStartFn orig = (LCAQStartFn)dlsym(RTLD_NEXT, "AudioQueueStart");
    OSStatus st = orig(q, ts);
    LCMicProbeLog(@"AudioQueueStart -> %d", (int)st);
    return st;
}

#include <mach/mach_time.h>
// ===== 通话链 AudioUnit/VoiceProcessing 假喂（mac7）=====
// 保存 SetInputCallback/SetRenderCallback/StreamFormat；relay 开且为
// VoiceProcessingIO/RemoteIO 或已设 input callback 的 unit：
// AudioOutputUnitStart 不调原实现（真 unit 在扩展里采不到音还会与定时器
// 双路回调），假成功后 10ms 定时器以环 PCM 调 input callback（ioData 按
// 麦克风 StreamFormat 转换填充），回调内客体调 AudioUnitRender(bus1)
// 则填同一帧 pending PCM，不重复消费环。render callback 同 tick 先驱动
// （扬声器数据丢弃，只保证客体播放管线不堵；远端声音不经此 unit 出声）。
static NSMutableDictionary *LCMicAUUnits(void) {
    static NSMutableDictionary *d; static dispatch_once_t o;
    dispatch_once(&o, ^{ d = [NSMutableDictionary dictionary]; }); return d;
}
static NSMutableDictionary *LCMicAUEntry(AudioUnit unit, BOOL create) {
    if (!unit) return nil;
    NSValue *k = [NSValue valueWithPointer:(void *)unit];
    @synchronized (LCMicAUUnits()) {
        NSMutableDictionary *e = LCMicAUUnits()[k];
        if (!e && create) {
            e = [NSMutableDictionary dictionary];
            e[@"formats"] = [NSMutableDictionary dictionary];
            e[@"readPos"] = @0.0; e[@"sampleTime"] = @0.0; e[@"fed"] = @0ULL;
            LCMicAUUnits()[k] = e;
        }
        return e;
    }
}
static BOOL LCMicAUIsCall(NSMutableDictionary *e) {
    if (!e) return NO;
    OSType sub = [e[@"subtype"] unsignedIntValue];
    return sub == kAudioUnitSubType_VoiceProcessingIO ||
           sub == kAudioUnitSubType_RemoteIO || e[@"inputProc"] != nil;
}
static BOOL LCMicAUFormat(NSMutableDictionary *e, NSArray<NSString *> *keys,
                          AudioStreamBasicDescription *out) {
    for (NSString *k in keys) {
        NSData *d = e[@"formats"][k];
        if (d.length >= sizeof(*out)) { memcpy(out, d.bytes, sizeof(*out)); return YES; }
    }
    return NO;
}
static AudioStreamBasicDescription LCMicAUMicFormat(NSMutableDictionary *e) {
    AudioStreamBasicDescription f = {0};
    // VP/RemoteIO 麦克风格式惯例：output scope bus1；兼容 input scope bus1。
    if (LCMicAUFormat(e, @[@"2-1", @"1-1", @"0-1"], &f) && f.mSampleRate > 0) return f;
    f.mSampleRate = LCMicRingSampleRate(); f.mFormatID = kAudioFormatLinearPCM;
    f.mFormatFlags = kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked;
    f.mBitsPerChannel = 16; f.mChannelsPerFrame = 1;
    f.mFramesPerPacket = 1; f.mBytesPerFrame = 2; f.mBytesPerPacket = 2;
    return f;
}
static AudioStreamBasicDescription LCMicAURenderFormat(NSMutableDictionary *e) {
    AudioStreamBasicDescription f = {0};
    if (LCMicAUFormat(e, @[@"1-0", @"2-0", @"0-0"], &f) && f.mSampleRate > 0) return f;
    return LCMicAUMicFormat(e);
}
static void LCMicAUWriteSample(uint8_t *p, float v, const AudioStreamBasicDescription *f) {
    BOOL isFloat = (f->mFormatFlags & kAudioFormatFlagIsFloat) != 0;
    BOOL bigEndian = (f->mFormatFlags & kAudioFormatFlagIsBigEndian) != 0;
    NSUInteger bits = f->mBitsPerChannel ? f->mBitsPerChannel : 16;
    v = MAX(-1.0f, MIN(1.0f, v));
    if (isFloat && bits == 32) {
        uint32_t u; memcpy(&u, &v, 4);
        if (bigEndian) u = CFSwapInt32HostToBig(u); memcpy(p, &u, 4);
    } else if (isFloat && bits == 64) {
        double dv = v; uint64_t u; memcpy(&u, &dv, 8);
        if (bigEndian) u = CFSwapInt64HostToBig(u); memcpy(p, &u, 8);
    } else if (bits == 16) {
        int16_t s = (int16_t)(v * 32767.0f);
        if (bigEndian) s = (int16_t)CFSwapInt16HostToBig((uint16_t)s); memcpy(p, &s, 2);
    } else if (bits == 8) {
        BOOL isSigned = (f->mFormatFlags & kAudioFormatFlagIsSignedInteger) != 0;
        p[0] = isSigned ? (uint8_t)(int8_t)(v * 127.0f) : (uint8_t)((v + 1.0f) * 127.5f);
    } else if (bits == 24) {
        int32_t s = (int32_t)(v * 8388607.0f);
        if (bigEndian) { p[0] = (s >> 16) & 0xFF; p[1] = (s >> 8) & 0xFF; p[2] = s & 0xFF; }
        else { p[0] = s & 0xFF; p[1] = (s >> 8) & 0xFF; p[2] = (s >> 16) & 0xFF; }
    } else if (bits == 32) {
        int32_t s = (int32_t)(v * 2147483647.0f); uint32_t u = (uint32_t)s;
        if (bigEndian) u = CFSwapInt32HostToBig(u); memcpy(p, &u, 4);
    }
}
// 把单声道 float 帧按 StreamFormat 填进客体给的 AudioBufferList（交错/非交错）。
static void LCMicAUFillList(const AudioStreamBasicDescription *f, const float *mono,
                            NSUInteger frames, AudioBufferList *list) {
    if (!list || !mono) return;
    NSUInteger ch = f->mChannelsPerFrame ? f->mChannelsPerFrame : 1;
    NSUInteger bits = f->mBitsPerChannel ? f->mBitsPerChannel : 16;
    NSUInteger sampleBytes = MAX((NSUInteger)1, (bits + 7) / 8);
    BOOL planar = (f->mFormatFlags & kAudioFormatFlagIsNonInterleaved) != 0 && ch > 1;
    for (UInt32 b = 0; b < list->mNumberBuffers; b++) {
        AudioBuffer *buf = &list->mBuffers[b];
        if (!buf->mData) continue;
        NSUInteger bufCh = planar ? 1 : (buf->mNumberChannels ? buf->mNumberChannels : ch);
        NSUInteger bytesPerFrame = planar ? sampleBytes : bufCh * sampleBytes;
        NSUInteger capFrames = bytesPerFrame ? buf->mDataByteSize / bytesPerFrame : 0;
        NSUInteger n = MIN(frames, capFrames);
        memset(buf->mData, 0, buf->mDataByteSize);
        for (NSUInteger i = 0; i < n; i++)
            for (NSUInteger c = 0; c < bufCh; c++)
                LCMicAUWriteSample((uint8_t *)buf->mData + i * bytesPerFrame + c * sampleBytes,
                                   mono[i], f);
        buf->mDataByteSize = (UInt32)(n * bytesPerFrame);
        if (!buf->mNumberChannels) buf->mNumberChannels = (UInt32)bufCh;
    }
}
// 按格式造一块自有 AudioBufferList（定时器调 callback 用），用完 LCMicAUFreeList。
static AudioBufferList *LCMicAUMakeList(const AudioStreamBasicDescription *f,
                                        NSUInteger frames, const float *mono) {
    NSUInteger ch = f->mChannelsPerFrame ? f->mChannelsPerFrame : 1;
    NSUInteger bits = f->mBitsPerChannel ? f->mBitsPerChannel : 16;
    NSUInteger sampleBytes = MAX((NSUInteger)1, (bits + 7) / 8);
    BOOL planar = (f->mFormatFlags & kAudioFormatFlagIsNonInterleaved) != 0 && ch > 1;
    UInt32 nbuf = planar ? (UInt32)ch : 1;
    AudioBufferList *list = calloc(1, sizeof(AudioBufferList) + (nbuf - 1) * sizeof(AudioBuffer));
    list->mNumberBuffers = nbuf;
    for (UInt32 b = 0; b < nbuf; b++) {
        NSUInteger bufCh = planar ? 1 : ch;
        list->mBuffers[b].mNumberChannels = (UInt32)bufCh;
        list->mBuffers[b].mDataByteSize = (UInt32)(frames * bufCh * sampleBytes);
        list->mBuffers[b].mData = calloc(1, MAX((NSUInteger)1, list->mBuffers[b].mDataByteSize));
    }
    if (mono) LCMicAUFillList(f, mono, frames, list);
    return list;
}
static void LCMicAUFreeList(AudioBufferList *list) {
    if (!list) return;
    for (UInt32 b = 0; b < list->mNumberBuffers; b++) free(list->mBuffers[b].mData);
    free(list);
}
static void LCMicAULogFeed(const char *where, const float *mono, NSUInteger done,
                           NSUInteger frames, const AudioStreamBasicDescription *f,
                           unsigned long long fed) {
    static NSTimeInterval last = 0; NSTimeInterval now = [NSDate date].timeIntervalSince1970;
    if (now - last < 1.0 || frames == 0) return; last = now;
    double sum = 0, peak = 0;
    for (NSUInteger i = 0; i < frames; i++) {
        sum += (double)mono[i] * mono[i];
        if (fabs(mono[i]) > peak) peak = fabs(mono[i]);
    }
    LCMicProbeLog(@"mic call au feed rms=%.4f peak=%.4f where=%s done=%lu/%lu sr=%.0f ch=%u bits=%u fed=%llu",
                  sqrt(sum / frames), peak, where, (unsigned long)done,
                  (unsigned long)frames, f->mSampleRate,
                  (unsigned)f->mChannelsPerFrame, (unsigned)f->mBitsPerChannel, fed);
}
static void LCMicAUTick(AudioUnit unit, NSMutableDictionary *e) {
    if (![e[@"running"] boolValue] || !LCMicRelayEnabled()) return;
    AudioStreamBasicDescription micFmt = LCMicAUMicFormat(e);
    double sr = micFmt.mSampleRate > 0 ? micFmt.mSampleRate : 48000.0;
    NSUInteger frames = (NSUInteger)MAX(80.0, MIN(960.0, sr / 100.0)); // 10ms
    float *mono = calloc(frames, sizeof(float));
    double readPos;
    @synchronized (e) { readPos = [e[@"readPos"] doubleValue]; }
    NSUInteger done = LCMicRingRead(&readPos, mono, frames, sr);
    unsigned long long fed; double sampleTime;
    @synchronized (e) {
        e[@"readPos"] = @(readPos);
        e[@"pendingMono"] = [NSData dataWithBytes:mono length:frames * sizeof(float)];
        e[@"pendingFrames"] = @(frames); e[@"pendingSR"] = @(sr);
        e[@"pendingServed"] = @NO;
        fed = [e[@"fed"] unsignedLongLongValue] + frames; e[@"fed"] = @(fed);
        sampleTime = [e[@"sampleTime"] doubleValue]; e[@"sampleTime"] = @(sampleTime + frames);
    }
    LCMicAULogFeed("timer", mono, done, frames, &micFmt, fed);
    AudioTimeStamp ts = {0};
    ts.mSampleTime = sampleTime;
    ts.mHostTime = mach_absolute_time();
    ts.mRateScalar = 1.0;
    ts.mFlags = kAudioTimeStampSampleTimeValid | kAudioTimeStampHostTimeValid |
                kAudioTimeStampRateScalarValid;
    // 先驱动 render callback（扬声器侧丢弃），再 input callback 喂麦克风。
    AURenderCallback renderProc = (AURenderCallback)[e[@"renderProc"] pointerValue];
    if (renderProc) {
        AudioStreamBasicDescription rf = LCMicAURenderFormat(e);
        NSUInteger rframes = (NSUInteger)MAX(80.0, MIN(960.0, (rf.mSampleRate > 0 ? rf.mSampleRate : sr) / 100.0));
        AudioBufferList *rlist = LCMicAUMakeList(&rf, rframes, NULL);
        AudioUnitRenderActionFlags flags = 0;
        renderProc([e[@"renderRefCon"] pointerValue], &flags, &ts, 0, (UInt32)rframes, rlist);
        LCMicAUFreeList(rlist);
    }
    AURenderCallback inputProc = (AURenderCallback)[e[@"inputProc"] pointerValue];
    if (inputProc) {
        AudioBufferList *list = LCMicAUMakeList(&micFmt, frames, mono);
        AudioUnitRenderActionFlags flags = 0;
        inputProc([e[@"inputRefCon"] pointerValue], &flags, &ts, 1, (UInt32)frames, list);
        LCMicAUFreeList(list);
    }
    free(mono);
    (void)unit;
}
static void LCMicAUStopTimer(NSMutableDictionary *e) {
    dispatch_source_t t = e[@"timer"];
    if (t) { dispatch_source_cancel(t); [e removeObjectForKey:@"timer"]; }
    e[@"running"] = @NO; e[@"fake"] = @NO;
}

static OSStatus LCMicACINew(AudioComponent comp, AudioComponentInstance *out) {
    LCACINewFn orig = (LCACINewFn)dlsym(RTLD_NEXT, "AudioComponentInstanceNew");
    OSStatus st = orig(comp, out);
    AudioComponentDescription desc = {0};
    if (comp) AudioComponentGetDescription(comp, &desc);
    if (st == noErr && out && *out) {
        NSMutableDictionary *e = LCMicAUEntry(*out, YES);
        e[@"subtype"] = @(desc.componentSubType);
        e[@"type"] = @(desc.componentType);
    }
    LCMicProbeLog(@"AudioComponentInstanceNew type=%@ subtype=%@ manu=%@ voiceProcessing=%d -> %d",
                  LCMicFourCC(desc.componentType), LCMicFourCC(desc.componentSubType),
                  LCMicFourCC(desc.componentManufacturer),
                  desc.componentSubType == kAudioUnitSubType_VoiceProcessingIO, (int)st);
    return st;
}
static OSStatus LCMicAUInitialize(AudioUnit unit) {
    LCAUInitFn orig = (LCAUInitFn)dlsym(RTLD_NEXT, "AudioUnitInitialize");
    OSStatus st = orig(unit);
    NSMutableDictionary *e = LCMicAUEntry(unit, YES);
    if (st != noErr && LCMicRelayEnabled() && LCMicAUIsCall(e)) {
        LCMicProbeLog(@"mic call au initialize fake success (orig %d)", (int)st);
        return noErr;
    }
    LCMicProbeLog(@"AudioUnitInitialize -> %d", (int)st);
    return st;
}
static OSStatus LCMicAUStart(AudioUnit unit) {
    NSMutableDictionary *e = LCMicAUEntry(unit, YES);
    if (LCMicRelayEnabled() && LCMicAUIsCall(e)) {
        if ([e[@"running"] boolValue]) return noErr;
        e[@"running"] = @YES; e[@"fake"] = @YES;
        e[@"readPos"] = @(LCMicRingPadPos()); e[@"sampleTime"] = @0.0; e[@"fed"] = @0ULL;
        dispatch_queue_t q = dispatch_queue_create("com.kdt.lc.mic.au", DISPATCH_QUEUE_SERIAL);
        dispatch_source_t t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, q);
        dispatch_source_set_timer(t, dispatch_time(DISPATCH_TIME_NOW, 0),
                                  10 * NSEC_PER_MSEC, 2 * NSEC_PER_MSEC);
        e[@"timer"] = t;
        dispatch_source_set_event_handler(t, ^{ LCMicAUTick(unit, e); });
        dispatch_resume(t);
        AudioStreamBasicDescription mf = LCMicAUMicFormat(e);
        LCMicProbeLog(@"mic call au start fake success subtype=%@ inputCb=%d renderCb=%d sr=%.0f ch=%u bits=%u ringWrite=%llu",
                      LCMicFourCC([e[@"subtype"] unsignedIntValue]),
                      e[@"inputProc"] != nil, e[@"renderProc"] != nil,
                      mf.mSampleRate, (unsigned)mf.mChannelsPerFrame,
                      (unsigned)mf.mBitsPerChannel,
                      (unsigned long long)LCMicRingWriteFrame());
        return noErr; // 假成功：不调原 start，避免真 unit 静音回调与定时器双喂
    }
    LCAUInitFn orig = (LCAUInitFn)dlsym(RTLD_NEXT, "AudioOutputUnitStart");
    OSStatus st = orig(unit);
    LCMicProbeLog(@"AudioOutputUnitStart -> %d", (int)st);
    return st;
}
static OSStatus LCMicAUStop(AudioUnit unit) {
    NSMutableDictionary *e = LCMicAUEntry(unit, NO);
    if (e && [e[@"fake"] boolValue]) {
        LCMicAUStopTimer(e);
        LCMicProbeLog(@"mic call au stop fed=%llu", [e[@"fed"] unsignedLongLongValue]);
        return noErr;
    }
    LCAUInitFn orig = (LCAUInitFn)dlsym(RTLD_NEXT, "AudioOutputUnitStop");
    return orig(unit);
}
static OSStatus LCMicAUUninitialize(AudioUnit unit) {
    NSMutableDictionary *e = LCMicAUEntry(unit, NO);
    if (e && [e[@"fake"] boolValue]) LCMicAUStopTimer(e);
    LCAUInitFn orig = (LCAUInitFn)dlsym(RTLD_NEXT, "AudioUnitUninitialize");
    OSStatus st = orig(unit);
    if (st != noErr && LCMicRelayEnabled() && LCMicAUIsCall(e)) return noErr;
    return st;
}
typedef OSStatus (*LCAURenderFn)(AudioUnit, AudioUnitRenderActionFlags *,
                                 const AudioTimeStamp *, UInt32, UInt32, AudioBufferList *);
static OSStatus LCMicAURender(AudioUnit unit, AudioUnitRenderActionFlags *flags,
                              const AudioTimeStamp *ts, UInt32 bus,
                              UInt32 frames, AudioBufferList *ioData) {
    NSMutableDictionary *e = LCMicAUEntry(unit, NO);
    if (LCMicRelayEnabled() && e && LCMicAUIsCall(e) && ioData && frames > 0) {
        if (bus == 1) { // 输入 bus：填环 PCM（优先定时器本帧 pending，不重复消费）
            AudioStreamBasicDescription mf = LCMicAUMicFormat(e);
            double sr = mf.mSampleRate > 0 ? mf.mSampleRate : 48000.0;
            float *mono = calloc(frames, sizeof(float));
            NSUInteger done = 0;
            @synchronized (e) {
                NSData *pending = e[@"pendingMono"];
                if (pending && ![e[@"pendingServed"] boolValue] &&
                    [e[@"pendingSR"] doubleValue] == sr) {
                    NSUInteger n = MIN((NSUInteger)frames, pending.length / sizeof(float));
                    memcpy(mono, pending.bytes, n * sizeof(float));
                    done = n; e[@"pendingServed"] = @YES;
                }
            }
            if (done < frames) {
                double readPos;
                @synchronized (e) { readPos = [e[@"readPos"] doubleValue]; }
                done += LCMicRingRead(&readPos, mono + done, frames - done, sr);
                @synchronized (e) { e[@"readPos"] = @(readPos); }
            }
            LCMicAUFillList(&mf, mono, frames, ioData);
            LCMicAULogFeed("render", mono, done, frames, &mf,
                           [e[@"fed"] unsignedLongLongValue]);
            free(mono);
            if (flags) *flags &= ~kAudioUnitRenderAction_OutputIsSilence;
            return noErr;
        }
        if (bus == 0 && [e[@"fake"] boolValue] && e[@"renderProc"]) {
            // 假运行中客体手动 pull 扬声器 bus：转交其 render callback 填充。
            AURenderCallback rp = (AURenderCallback)[e[@"renderProc"] pointerValue];
            AudioUnitRenderActionFlags f2 = flags ? *flags : 0;
            AudioTimeStamp ts2 = ts ? *ts : (AudioTimeStamp){0};
            return rp([e[@"renderRefCon"] pointerValue], &f2, &ts2, 0, frames, ioData);
        }
    }
    LCAURenderFn orig = (LCAURenderFn)dlsym(RTLD_NEXT, "AudioUnitRender");
    return orig(unit, flags, ts, bus, frames, ioData);
}
typedef OSStatus (*LCAUGetPropFn)(AudioUnit, AudioUnitPropertyID, AudioUnitScope,
                                  AudioUnitElement, void *, UInt32 *);
static OSStatus LCMicAUGetProperty(AudioUnit unit, AudioUnitPropertyID prop,
                                   AudioUnitScope scope, AudioUnitElement elem,
                                   void *outData, UInt32 *ioSize) {
    NSMutableDictionary *e = LCMicAUEntry(unit, NO);
    if (e && [e[@"fake"] boolValue] && prop == kAudioOutputUnitProperty_IsRunning &&
        outData && ioSize && *ioSize >= 4) {
        UInt32 v = [e[@"running"] boolValue] ? 1 : 0;
        memcpy(outData, &v, 4); *ioSize = 4;
        return noErr;
    }
    LCAUGetPropFn orig = (LCAUGetPropFn)dlsym(RTLD_NEXT, "AudioUnitGetProperty");
    OSStatus st = orig(unit, prop, scope, elem, outData, ioSize);
    if (st != noErr && e && prop == kAudioUnitProperty_StreamFormat && outData && ioSize) {
        NSData *d = e[@"formats"][[NSString stringWithFormat:@"%u-%u",
                                    (unsigned)scope, (unsigned)elem]];
        if (d && *ioSize >= d.length) {
            memcpy(outData, d.bytes, d.length); *ioSize = (UInt32)d.length;
            return noErr;
        }
    }
    return st;
}
static OSStatus LCMicACIDispose(AudioComponentInstance unit) {
    NSMutableDictionary *e = LCMicAUEntry(unit, NO);
    if (e) {
        LCMicAUStopTimer(e);
        @synchronized (LCMicAUUnits()) {
            [LCMicAUUnits() removeObjectForKey:[NSValue valueWithPointer:(void *)unit]];
        }
    }
    LCAUInitFn orig = (LCAUInitFn)dlsym(RTLD_NEXT, "AudioComponentInstanceDispose");
    return orig(unit);
}
static OSStatus LCMicAUSetProperty(AudioUnit unit, AudioUnitPropertyID prop, AudioUnitScope scope, AudioUnitElement elem, const void *data, UInt32 size) {
    NSMutableDictionary *e = LCMicAUEntry(unit, YES);
    // 先保存通话链三件套，relay 开时定时器/Render 全靠它。
    if (data && prop == kAudioOutputUnitProperty_SetInputCallback &&
        size >= sizeof(AURenderCallbackStruct)) {
        const AURenderCallbackStruct *cb = (const AURenderCallbackStruct *)data;
        if (cb->inputProc) {
            e[@"inputProc"] = [NSValue valueWithPointer:(void *)cb->inputProc];
            e[@"inputRefCon"] = [NSValue valueWithPointer:cb->inputProcRefCon];
        } else { [e removeObjectForKey:@"inputProc"]; [e removeObjectForKey:@"inputRefCon"]; }
        LCMicProbeLog(@"mic call au SetInputCallback proc=%p scope=%u elem=%u",
                      (void *)cb->inputProc, (unsigned)scope, (unsigned)elem);
    } else if (data && prop == kAudioUnitProperty_SetRenderCallback &&
               size >= sizeof(AURenderCallbackStruct)) {
        const AURenderCallbackStruct *cb = (const AURenderCallbackStruct *)data;
        if (cb->inputProc) {
            e[@"renderProc"] = [NSValue valueWithPointer:(void *)cb->inputProc];
            e[@"renderRefCon"] = [NSValue valueWithPointer:cb->inputProcRefCon];
        } else { [e removeObjectForKey:@"renderProc"]; [e removeObjectForKey:@"renderRefCon"]; }
        LCMicProbeLog(@"mic call au SetRenderCallback proc=%p scope=%u elem=%u",
                      (void *)cb->inputProc, (unsigned)scope, (unsigned)elem);
    } else if (data && prop == kAudioUnitProperty_StreamFormat &&
               size >= sizeof(AudioStreamBasicDescription)) {
        e[@"formats"][[NSString stringWithFormat:@"%u-%u", (unsigned)scope, (unsigned)elem]] =
            [NSData dataWithBytes:data length:sizeof(AudioStreamBasicDescription)];
    }
    LCAUSetPropFn orig = (LCAUSetPropFn)dlsym(RTLD_NEXT, "AudioUnitSetProperty");
    OSStatus st = orig(unit, prop, scope, elem, data, size);
    if (prop == 2003 || prop == 8 || prop == 23 || prop == 2005 || prop == 2000) {
        if (prop == 2003 && data && size >= 4)
            LCMicProbeLog(@"AudioUnitSetProperty EnableIO scope=%u elem=%u value=%u -> %d",
                          (unsigned)scope, (unsigned)elem, *(const UInt32 *)data, (int)st);
        else if (prop == 8 && data && size >= sizeof(AudioStreamBasicDescription)) {
            const AudioStreamBasicDescription *f = (const AudioStreamBasicDescription *)data;
            LCMicProbeLog(@"AudioUnitSetProperty StreamFormat scope=%u elem=%u sr=%.0f fmt=%@ ch=%u bits=%u flags=0x%x -> %d",
                          (unsigned)scope, (unsigned)elem, f->mSampleRate, LCMicFourCC(f->mFormatID),
                          (unsigned)f->mChannelsPerFrame, (unsigned)f->mBitsPerChannel,
                          (unsigned)f->mFormatFlags, (int)st);
        } else
            LCMicProbeLog(@"AudioUnitSetProperty prop=%u scope=%u elem=%u size=%u -> %d",
                          (unsigned)prop, (unsigned)scope, (unsigned)elem, (unsigned)size, (int)st);
    }
    if (st != noErr && LCMicRelayEnabled() && LCMicAUIsCall(e)) {
        LCMicProbeLog(@"mic call au SetProperty prop=%u fake success (orig %d)",
                      (unsigned)prop, (int)st);
        return noErr;
    }
    return st;
}

// 假队列配套入口：只处理假队列，真队列全部直通。
typedef OSStatus (*LCAQAllocFn)(AudioQueueRef, UInt32, AudioQueueBufferRef *);
typedef OSStatus (*LCAQEnqueueFn)(AudioQueueRef, AudioQueueBufferRef, UInt32, const AudioStreamPacketDescription *);
typedef OSStatus (*LCAQStopFn)(AudioQueueRef, Boolean);
typedef OSStatus (*LCAQSimpleFn)(AudioQueueRef);
typedef OSStatus (*LCAQDisposeFn)(AudioQueueRef, Boolean);
typedef OSStatus (*LCAQFreeFn)(AudioQueueRef, AudioQueueBufferRef);
typedef OSStatus (*LCAQParamFn)(AudioQueueRef, AudioQueueParameterID, AudioQueueParameterValue);
typedef OSStatus (*LCAQGetParamFn)(AudioQueueRef, AudioQueueParameterID, AudioQueueParameterValue *);
typedef OSStatus (*LCAQSetPropFn)(AudioQueueRef, AudioQueuePropertyID, const void *, UInt32);
typedef OSStatus (*LCAQGetPropFn)(AudioQueueRef, AudioQueuePropertyID, void *, UInt32 *);
typedef OSStatus (*LCAQNewInputDQFn)(const AudioStreamBasicDescription *, UInt32, dispatch_queue_t, void (^)(AudioQueueRef, AudioQueueBufferRef), AudioQueueRef *);
static OSStatus LCMicAQAlloc(AudioQueueRef q, UInt32 size, AudioQueueBufferRef *out) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQAllocFn)dlsym(RTLD_NEXT, "AudioQueueAllocateBuffer"))(q, size, out);
    AudioQueueBuffer *buf = calloc(1, sizeof(AudioQueueBuffer));
    *(UInt32 *)&buf->mAudioDataBytesCapacity = size;
    *(void **)&buf->mAudioData = malloc(size ? size : 1);
    *out = buf;
    return noErr;
}
static OSStatus LCMicAQEnqueue(AudioQueueRef q, AudioQueueBufferRef buf, UInt32 np, const AudioStreamPacketDescription *pd) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQEnqueueFn)dlsym(RTLD_NEXT, "AudioQueueEnqueueBuffer"))(q, buf, np, pd);
    LCMicFakeQueue *fq = (LCMicFakeQueue *)q;
    @synchronized (fq->buffers) { [fq->buffers addObject:[NSValue valueWithPointer:buf]]; }
    return noErr;
}
static OSStatus LCMicAQStop(AudioQueueRef q, Boolean immediate) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQStopFn)dlsym(RTLD_NEXT, "AudioQueueStop"))(q, immediate);
    LCMicFakeQueue *fq = (LCMicFakeQueue *)q;
    fq->running = NO;
    LCMicProbeLog(@"mic relay fake AudioQueueStop deliveredFrames=%llu", fq->deliveredFrames);
    return noErr;
}
static OSStatus LCMicAQPause(AudioQueueRef q) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQSimpleFn)dlsym(RTLD_NEXT, "AudioQueuePause"))(q);
    ((LCMicFakeQueue *)q)->running = NO; return noErr;
}
static OSStatus LCMicAQReset(AudioQueueRef q) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQSimpleFn)dlsym(RTLD_NEXT, "AudioQueueReset"))(q);
    LCMicFakeQueue *fq = (LCMicFakeQueue *)q;
    @synchronized (fq->buffers) { [fq->buffers removeAllObjects]; }
    return noErr;
}
static OSStatus LCMicAQFlush(AudioQueueRef q) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQSimpleFn)dlsym(RTLD_NEXT, "AudioQueueFlush"))(q);
    return noErr;
}
static OSStatus LCMicAQDispose(AudioQueueRef q, Boolean immediate) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQDisposeFn)dlsym(RTLD_NEXT, "AudioQueueDispose"))(q, immediate);
    LCMicFakeQueue *fq = (LCMicFakeQueue *)q;
    fq->running = NO;
    if (fq->timer) dispatch_source_cancel(fq->timer);
    LCMicProbeLog(@"mic relay fake AudioQueueDispose deliveredFrames=%llu", fq->deliveredFrames);
    return noErr; // 不 free：客体可能还持有指针，泄漏一个小结构换不崩
}
static OSStatus LCMicAQFreeBuffer(AudioQueueRef q, AudioQueueBufferRef buf) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQFreeFn)dlsym(RTLD_NEXT, "AudioQueueFreeBuffer"))(q, buf);
    return noErr;
}
static OSStatus LCMicAQSetParam(AudioQueueRef q, AudioQueueParameterID pid, AudioQueueParameterValue v) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQParamFn)dlsym(RTLD_NEXT, "AudioQueueSetParameter"))(q, pid, v);
    return noErr;
}
static OSStatus LCMicAQGetParam(AudioQueueRef q, AudioQueueParameterID pid, AudioQueueParameterValue *v) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQGetParamFn)dlsym(RTLD_NEXT, "AudioQueueGetParameter"))(q, pid, v);
    if (v) *v = 1.0;
    return noErr;
}
static OSStatus LCMicAQSetProp(AudioQueueRef q, AudioQueuePropertyID pid, const void *data, UInt32 size) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQSetPropFn)dlsym(RTLD_NEXT, "AudioQueueSetProperty"))(q, pid, data, size);
    return noErr;
}
static OSStatus LCMicAQGetProp(AudioQueueRef q, AudioQueuePropertyID pid, void *data, UInt32 *size) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQGetPropFn)dlsym(RTLD_NEXT, "AudioQueueGetProperty"))(q, pid, data, size);
    if (data && size && *size >= 4) {
        UInt32 v = (pid == kAudioQueueProperty_IsRunning) ? (((LCMicFakeQueue *)q)->running ? 1 : 0) : 0;
        memcpy(data, &v, 4); *size = 4;
    }
    return noErr;
}
static OSStatus LCMicAQNewInputDQ(const AudioStreamBasicDescription *fmt, UInt32 flags, dispatch_queue_t dq,
                                  void (^block)(AudioQueueRef, AudioQueueBufferRef), AudioQueueRef *out) {
    if (LCMicRelayEnabled() && out) {
        LCMicFakeQueue *fq = LCMicFakeQueueCreate(fmt, NULL, NULL, NULL);
        fq->dispatchBlock = [block copy];
        *out = (AudioQueueRef)fq;
        return noErr;
    }
    return ((LCAQNewInputDQFn)dlsym(RTLD_NEXT, "AudioQueueNewInputWithDispatchQueue"))(fmt, flags, dq, block, out);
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
LC_MIC_INTERPOSE(LCMicAUStop, AudioOutputUnitStop)
LC_MIC_INTERPOSE(LCMicAURender, AudioUnitRender)
LC_MIC_INTERPOSE(LCMicAUUninitialize, AudioUnitUninitialize)
LC_MIC_INTERPOSE(LCMicAUGetProperty, AudioUnitGetProperty)
LC_MIC_INTERPOSE(LCMicACIDispose, AudioComponentInstanceDispose)
LC_MIC_INTERPOSE(LCMicAQAlloc, AudioQueueAllocateBuffer)
LC_MIC_INTERPOSE(LCMicAQEnqueue, AudioQueueEnqueueBuffer)
LC_MIC_INTERPOSE(LCMicAQStop, AudioQueueStop)
LC_MIC_INTERPOSE(LCMicAQPause, AudioQueuePause)
LC_MIC_INTERPOSE(LCMicAQReset, AudioQueueReset)
LC_MIC_INTERPOSE(LCMicAQFlush, AudioQueueFlush)
LC_MIC_INTERPOSE(LCMicAQDispose, AudioQueueDispose)
LC_MIC_INTERPOSE(LCMicAQFreeBuffer, AudioQueueFreeBuffer)
LC_MIC_INTERPOSE(LCMicAQSetParam, AudioQueueSetParameter)
LC_MIC_INTERPOSE(LCMicAQGetParam, AudioQueueGetParameter)
LC_MIC_INTERPOSE(LCMicAQSetProp, AudioQueueSetProperty)
LC_MIC_INTERPOSE(LCMicAQGetProp, AudioQueueGetProperty)
LC_MIC_INTERPOSE(LCMicAQNewInputDQ, AudioQueueNewInputWithDispatchQueue)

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
static BOOL LCMicCategoryIsRecord(AVAudioSessionCategory cat) {
    return [cat isEqualToString:AVAudioSessionCategoryRecord] ||
           [cat isEqualToString:AVAudioSessionCategoryPlayAndRecord];
}
static BOOL LCMicSetCategory(id self, SEL _cmd, AVAudioSessionCategory cat, NSError **err) {
    BOOL ok = lcOrigSetCategory(self, _cmd, cat, err);
    if (!ok && LCMicRelayEnabled() && LCMicCategoryIsRecord(cat)) {
        if (err) *err = nil;
        LCMicProbeLog(@"mic relay fake setCategory=%@ success (orig failed)", cat);
        return YES;
    }
    LCMicProbeLog(@"AVAudioSession setCategory=%@ -> %d err=%ld", cat, ok,
                  err && *err ? (long)(*err).code : 0L);
    return ok;
}
static BOOL LCMicSetCategoryMode(id self, SEL _cmd, AVAudioSessionCategory cat, AVAudioSessionMode mode, AVAudioSessionCategoryOptions opts, NSError **err) {
    BOOL ok = lcOrigSetCategoryMode(self, _cmd, cat, mode, opts, err);
    if (!ok && LCMicRelayEnabled() && LCMicCategoryIsRecord(cat)) {
        if (err) *err = nil;
        LCMicProbeLog(@"mic relay fake setCategory=%@ mode=%@ success (orig failed)", cat, mode);
        return YES;
    }
    LCMicProbeLog(@"AVAudioSession setCategory=%@ mode=%@ opts=%lu -> %d err=%ld", cat, mode,
                  (unsigned long)opts, ok, err && *err ? (long)(*err).code : 0L);
    return ok;
}
static BOOL LCMicSetActive(id self, SEL _cmd, BOOL active, NSError **err) {
    BOOL ok = lcOrigSetActive(self, _cmd, active, err);
    if (!ok && active && LCMicRelayEnabled()) {
        if (err) *err = nil;
        LCMicProbeLog(@"mic relay fake setActive success (orig failed) cat=%@", ((AVAudioSession *)self).category);
        return YES;
    }
    LCMicProbeLog(@"AVAudioSession setActive=%d cat=%@ -> %d err=%ld", active,
                  ((AVAudioSession *)self).category, ok, err && *err ? (long)(*err).code : 0L);
    return ok;
}
static BOOL LCMicSetActiveOpts(id self, SEL _cmd, BOOL active, AVAudioSessionSetActiveOptions opts, NSError **err) {
    BOOL ok = lcOrigSetActiveOpts(self, _cmd, active, opts, err);
    if (!ok && active && LCMicRelayEnabled()) {
        if (err) *err = nil;
        LCMicProbeLog(@"mic relay fake setActive opts success (orig failed)");
        return YES;
    }
    LCMicProbeLog(@"AVAudioSession setActive=%d opts=%lu cat=%@ -> %d err=%ld", active,
                  (unsigned long)opts, ((AVAudioSession *)self).category, ok,
                  err && *err ? (long)(*err).code : 0L);
    return ok;
}
static void LCMicReqPerm(id self, SEL _cmd, void (^handler)(BOOL)) {
    if (LCMicRelayEnabled()) {
        LCMicProbeLog(@"mic relay fake recordPermission granted");
        if (handler) handler(YES);
        return;
    }
    LCMicProbeLog(@"AVAudioSession requestRecordPermission status=%ld",
                  (long)((AVAudioSession *)self).recordPermission);
    lcOrigReqPerm(self, _cmd, ^(BOOL granted) {
        LCMicProbeLog(@"AVAudioSession recordPermission granted=%d", granted);
        if (handler) handler(granted);
    });
}
static id LCMicRecorderInit(id self, SEL _cmd, NSURL *url, NSDictionary *settings, NSError **err) {
    id rec = lcOrigRecorderInit(self, _cmd, url, settings, err);
    if (rec && settings) LCMicRecorderState(rec, YES)[@"settings"] = [settings copy];
    LCMicProbeLog(@"AVAudioRecorder init settings=%@ -> %@ err=%ld", settings,
                  rec ? @"ok" : @"nil", err && *err ? (long)(*err).code : 0L);
    return rec;
}
static BOOL LCMicRecorderRecord(id self, SEL _cmd) {
    if (LCMicRelayEnabled()) return LCMicRecorderStartFake(self, 0);
    BOOL ok = lcOrigRecorderRecord(self, _cmd);
    LCMicProbeLog(@"AVAudioRecorder record -> %d recording=%d", ok,
                  ((AVAudioRecorder *)self).isRecording);
    return ok;
}
static BOOL LCMicRecorderRecordFor(id self, SEL _cmd, NSTimeInterval dur) {
    if (LCMicRelayEnabled()) return LCMicRecorderStartFake(self, dur);
    BOOL ok = lcOrigRecorderRecordFor(self, _cmd, dur);
    LCMicProbeLog(@"AVAudioRecorder recordForDuration=%.1f -> %d recording=%d", dur, ok,
                  ((AVAudioRecorder *)self).isRecording);
    return ok;
}
static void LCMicRecorderStop(id self, SEL _cmd) {
    NSMutableDictionary *st = LCMicRecorderState(self, NO);
    if (st && [st[@"recording"] boolValue]) { LCMicRecorderStopFake(self); return; }
    LCMicProbeLog(@"AVAudioRecorder stop t=%.2f", ((AVAudioRecorder *)self).currentTime);
    lcOrigRecorderStop(self, _cmd);
}
// 假录音机配套 getter/动作：只在假录状态接管，其余直通。
static BOOL (*lcOrigRecorderIsRecording)(id, SEL);
static NSTimeInterval (*lcOrigRecorderCurrentTime)(id, SEL);
static BOOL (*lcOrigRecorderPrepare)(id, SEL);
static void (*lcOrigRecorderPause)(id, SEL);
static BOOL (*lcOrigRecorderDelete)(id, SEL);
static float (*lcOrigRecorderAvgPower)(id, SEL, NSUInteger);
static float (*lcOrigRecorderPeakPower)(id, SEL, NSUInteger);
static AVAudioSessionRecordPermission (*lcOrigRecordPermission)(id, SEL);
static BOOL LCMicRecorderIsRecording(id self, SEL _cmd) {
    NSMutableDictionary *st = LCMicRecorderState(self, NO);
    if (st && [st[@"recording"] boolValue]) return YES;
    return lcOrigRecorderIsRecording(self, _cmd);
}
static NSTimeInterval LCMicRecorderCurrentTime(id self, SEL _cmd) {
    NSMutableDictionary *st = LCMicRecorderState(self, NO);
    if (st && [st[@"recording"] boolValue]) {
        double hostSR = [st[@"hostSR"] doubleValue] > 0 ? [st[@"hostSR"] doubleValue] : 48000.0;
        return [st[@"data"] length] / sizeof(float) / hostSR;
    }
    return lcOrigRecorderCurrentTime(self, _cmd);
}
static BOOL LCMicRecorderPrepare(id self, SEL _cmd) {
    if (LCMicRelayEnabled()) return YES;
    return lcOrigRecorderPrepare(self, _cmd);
}
static void LCMicRecorderPause(id self, SEL _cmd) {
    NSMutableDictionary *st = LCMicRecorderState(self, NO);
    if (st && [st[@"recording"] boolValue]) {
        LCMicRecorderCollect(self);
        st[@"paused"] = @YES;
        LCMicProbeLog(@"mic relay recorder pause");
        return;
    }
    lcOrigRecorderPause(self, _cmd);
}
static BOOL LCMicRecorderDelete(id self, SEL _cmd) {
    NSMutableDictionary *st = LCMicRecorderState(self, NO);
    if (st) {
        st[@"data"] = [NSMutableData data];
        return [[NSFileManager defaultManager] removeItemAtURL:((AVAudioRecorder *)self).url error:nil];
    }
    return lcOrigRecorderDelete(self, _cmd);
}
static float LCMicPowerFromRMS(double rms) {
    if (rms <= 0) return -160.0f;
    return (float)MAX(-160.0, MIN(0.0, 20.0 * log10(rms)));
}
static float LCMicRecorderAvgPower(id self, SEL _cmd, NSUInteger ch) {
    NSMutableDictionary *st = LCMicRecorderState(self, NO);
    if (st && [st[@"recording"] boolValue]) return LCMicPowerFromRMS([st[@"rms"] doubleValue]);
    return lcOrigRecorderAvgPower(self, _cmd, ch);
}
static float LCMicRecorderPeakPower(id self, SEL _cmd, NSUInteger ch) {
    NSMutableDictionary *st = LCMicRecorderState(self, NO);
    if (st && [st[@"recording"] boolValue]) return LCMicPowerFromRMS([st[@"peak"] doubleValue]);
    return lcOrigRecorderPeakPower(self, _cmd, ch);
}
static AVAudioSessionRecordPermission LCMicRecordPermission(id self, SEL _cmd) {
    if (LCMicRelayEnabled()) return AVAudioSessionRecordPermissionGranted;
    return lcOrigRecordPermission(self, _cmd);
}
static NSMutableDictionary *LCMicEngineTaps(void);
static void LCMicEngineTapStart(NSMutableDictionary *st);
static BOOL LCMicEngineStart(id self, SEL _cmd, NSError **err) {
    BOOL ok = LCMicRelayEnabled() ? YES : lcOrigEngineStart(self, _cmd, err);
    if (LCMicRelayEnabled()) {
        if (err) *err = nil;
        @synchronized (LCMicEngineTaps()) {
            for (NSMutableDictionary *st in LCMicEngineTaps().allValues) LCMicEngineTapStart(st);
        }
    }
    AVAudioFormat *fmt = [((AVAudioEngine *)self).inputNode outputFormatForBus:0];
    LCMicProbeLog(@"AVAudioEngine start -> %d err=%ld input sr=%.0f ch=%u", ok,
                  err && *err ? (long)(*err).code : 0L, fmt.sampleRate, (unsigned)fmt.channelCount);
    return ok;
}

// AVAudioEngine inputNode tap 假喂（2026-12-24：Blued 录音 recorder/AudioQueue
// 零行，走别的 API）：installTap 记下回调，engine start 时定时从宿主环喂
// AVAudioPCMBuffer；真 start 失败也假报成功。removeTap/stop 停喂。
static NSMutableDictionary *LCMicEngineTaps(void) {
    static NSMutableDictionary *d; static dispatch_once_t o;
    dispatch_once(&o, ^{ d = [NSMutableDictionary dictionary]; }); return d;
}
static void (*lcOrigInstallTap)(id, SEL, AVAudioNodeBus, AVAudioFrameCount, AVAudioFormat *, AVAudioNodeTapBlock);
static void (*lcOrigRemoveTap)(id, SEL, AVAudioNodeBus);
static void (*lcOrigEngineStop)(id, SEL);
static void (*lcOrigEnginePrepare)(id, SEL);
static id (*lcOrigEngineInputNode)(id, SEL);
static void LCMicEngineTapStart(NSMutableDictionary *st) {
    if (st[@"timer"]) return;
    AVAudioFormat *fmt = st[@"format"];
    AVAudioFrameCount frames = [st[@"frames"] unsignedIntValue] ?: 4096;
    if (!fmt || fmt.sampleRate <= 0) return;
    dispatch_queue_t q = dispatch_queue_create("com.kdt.lc.mic.engine", DISPATCH_QUEUE_SERIAL);
    dispatch_source_t t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, q);
    uint64_t iv = (uint64_t)(NSEC_PER_SEC * frames / fmt.sampleRate);
    dispatch_source_set_timer(t, dispatch_time(DISPATCH_TIME_NOW, 0), iv, iv / 4);
    __block double readPos = LCMicRingPadPos();
    AVAudioNodeTapBlock block = st[@"block"];
    dispatch_source_set_event_handler(t, ^{
        AVAudioPCMBuffer *buf = [[AVAudioPCMBuffer alloc] initWithPCMFormat:fmt frameCapacity:frames];
        buf.frameLength = frames;
        float *tmp = malloc(frames * sizeof(float));
        NSUInteger done = LCMicRingRead(&readPos, tmp, frames, fmt.sampleRate);
        LCMicLogRMS("engine", tmp, done, frames);
        if (done == 0) { free(tmp); return; }
        buf.frameLength = (AVAudioFrameCount)done;
        AVAudioFrameCount useFrames = (AVAudioFrameCount)done;
        NSUInteger chN = fmt.channelCount ?: 1;
        for (AVAudioChannelCount c = 0; c < chN; c++) {
            for (AVAudioFrameCount i = 0; i < useFrames; i++) {
                NSUInteger idx = fmt.isInterleaved ? (i * chN + c) : i;
                float v = MAX(-1.0f, MIN(1.0f, tmp[i]));
                if (fmt.commonFormat == AVAudioPCMFormatFloat32 && buf.floatChannelData)
                    buf.floatChannelData[fmt.isInterleaved ? 0 : c][idx] = v;
                else if (fmt.commonFormat == AVAudioPCMFormatFloat64 && buf.audioBufferList && buf.audioBufferList->mBuffers[fmt.isInterleaved ? 0 : c].mData)
                    ((double *)buf.audioBufferList->mBuffers[fmt.isInterleaved ? 0 : c].mData)[idx] = v;
                else if (fmt.commonFormat == AVAudioPCMFormatInt16 && buf.int16ChannelData)
                    buf.int16ChannelData[fmt.isInterleaved ? 0 : c][idx] = (int16_t)(v * 32767);
                else if (fmt.commonFormat == AVAudioPCMFormatInt32 && buf.int32ChannelData)
                    buf.int32ChannelData[fmt.isInterleaved ? 0 : c][idx] = (int32_t)(v * 2147483647.0);
            }
        }
        free(tmp);
        static uint64_t fed = 0; fed += useFrames;
        if (fed % (useFrames * 50) < useFrames)
            LCMicProbeLog(@"mic relay engine tap fedFrames=%llu sr=%.0f", fed, fmt.sampleRate);
        if (block) block(buf, [AVAudioTime timeWithSampleTime:(AVAudioFramePosition)fed atRate:fmt.sampleRate]);
    });
    st[@"timer"] = t;
    dispatch_resume(t);
    LCMicProbeLog(@"mic relay engine tap start sr=%.0f ch=%u frames=%u", fmt.sampleRate, (unsigned)fmt.channelCount, (unsigned)frames);
}
static void LCMicInstallTap(id self, SEL _cmd, AVAudioNodeBus bus, AVAudioFrameCount size, AVAudioFormat *fmt, AVAudioNodeTapBlock block) {
    LCMicProbeLog(@"AVAudioEngine installTap node=%@ bus=%lu frames=%u sr=%.0f ch=%u relay=%d",
        NSStringFromClass([self class]), (unsigned long)bus, (unsigned)size,
        fmt ? fmt.sampleRate : 0, fmt ? (unsigned)fmt.channelCount : 0, LCMicRelayEnabled());
    if (!LCMicRelayEnabled()) { lcOrigInstallTap(self, _cmd, bus, size, fmt, block); return; }
    AVAudioFormat *useFmt = fmt ?: [(AVAudioNode *)self outputFormatForBus:bus];
    if (!useFmt || useFmt.sampleRate <= 0)
        useFmt = [[AVAudioFormat alloc] initWithCommonFormat:AVAudioPCMFormatFloat32
            sampleRate:LCMicRingSampleRate() channels:1 interleaved:NO];
    NSMutableDictionary *st = [@{@"format": useFmt, @"frames": @(size ?: 4096),
        @"block": [block copy]} mutableCopy];
    @synchronized (LCMicEngineTaps()) { [LCMicEngineTaps() setObject:st forKey:[NSValue valueWithNonretainedObject:self]]; }
    // 不装真 tap（扩展无麦必失败/静音）。install 后即喂（mac7 修时序：
    // 客体常 installTap 后才 start、甚至不 start 就等 tap 数据，旧码只记
    // 不喂、等 start 才动，通话链时序对不上）；start 里再确保 timer 在跑
    // （TapStart 有 timer 守卫，不重复建）。
    LCMicEngineTapStart(st);
}
static void LCMicRemoveTap(id self, SEL _cmd, AVAudioNodeBus bus) {
    LCMicProbeLog(@"AVAudioEngine removeTap node=%@ bus=%lu", NSStringFromClass([self class]), (unsigned long)bus);
    @synchronized (LCMicEngineTaps()) {
        NSMutableDictionary *st = [LCMicEngineTaps() objectForKey:[NSValue valueWithNonretainedObject:self]];
        if (st[@"timer"]) dispatch_source_cancel(st[@"timer"]);
        [LCMicEngineTaps() removeObjectForKey:[NSValue valueWithNonretainedObject:self]];
    }
    if (!LCMicRelayEnabled()) lcOrigRemoveTap(self, _cmd, bus);
}
static void LCMicEngineStop(id self, SEL _cmd) {
    LCMicProbeLog(@"AVAudioEngine stop relay=%d", LCMicRelayEnabled());
    @synchronized (LCMicEngineTaps()) {
        // stop 只停喂不清 tap：客体 stop->start 不重装 tap 时能直接续喂；
        // removeTap 才真正移除。
        for (NSMutableDictionary *st in LCMicEngineTaps().allValues) {
            if (st[@"timer"]) dispatch_source_cancel(st[@"timer"]);
            [st removeObjectForKey:@"timer"];
        }
    }
    lcOrigEngineStop(self, _cmd);
}
static void LCMicEnginePrepare(id self, SEL _cmd) {
    LCMicProbeLog(@"AVAudioEngine prepare relay=%d", LCMicRelayEnabled());
    if (!LCMicRelayEnabled()) lcOrigEnginePrepare(self, _cmd);
}
static id LCMicEngineInputNode(id self, SEL _cmd) {
    id node = lcOrigEngineInputNode(self, _cmd);
    LCMicProbeLog(@"AVAudioEngine inputNode=%@ relay=%d", NSStringFromClass([node class]), LCMicRelayEnabled());
    return node;
}
// AVCaptureAudioDataOutput 探针+假喂：RTC 类客体走 capture 音频输出时，
// delegate 记下，relay 开时定时喂宿主 PCM 的 CMSampleBuffer。
static void (*lcOrigCaptureAudioDelegate)(id, SEL, id, dispatch_queue_t);
static void LCMicCaptureAudioDelegate(id self, SEL _cmd, id delegate, dispatch_queue_t queue) {
    LCMicProbeLog(@"AVCaptureAudioDataOutput setDelegate=%@ relay=%d",
        delegate ? NSStringFromClass([delegate class]) : @"nil", LCMicRelayEnabled());
    lcOrigCaptureAudioDelegate(self, _cmd, delegate, queue);
    if (!LCMicRelayEnabled() || !delegate) return;
    static dispatch_source_t timer = NULL;
    if (timer) dispatch_source_cancel(timer);
    dispatch_queue_t q = queue ?: dispatch_queue_create("com.kdt.lc.mic.capture", DISPATCH_QUEUE_SERIAL);
    timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, q);
    dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, 0), NSEC_PER_SEC / 50, NSEC_PER_MSEC * 2);
    __weak id weakDelegate = delegate; __weak id weakSelf = self;
    __block double readPos = LCMicRingPadPos();
    __block int64_t ptsFrames = 0;
    dispatch_source_set_event_handler(timer, ^{
        if (!LCMicRelayEnabled() || !weakDelegate) return;
        int frames = 960; double sr = LCMicRingSampleRate();
        float *tmp = malloc(frames * sizeof(float));
        NSUInteger done = LCMicRingRead(&readPos, tmp, frames, sr);
        LCMicLogRMS("capture", tmp, done, frames);
        if (done == 0) { free(tmp); return; }
        frames = (int)done;
        int16_t *pcm = malloc(frames * sizeof(int16_t));
        for (int i = 0; i < frames; i++) pcm[i] = (int16_t)MAX(-32768, MIN(32767, tmp[i] * 32767));
        free(tmp);
        AudioStreamBasicDescription asbd = {0};
        asbd.mSampleRate = sr; asbd.mFormatID = kAudioFormatLinearPCM;
        asbd.mFormatFlags = kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked;
        asbd.mBitsPerChannel = 16; asbd.mChannelsPerFrame = 1;
        asbd.mFramesPerPacket = 1; asbd.mBytesPerFrame = 2; asbd.mBytesPerPacket = 2;
        CMAudioFormatDescriptionRef desc = NULL;
        if (CMAudioFormatDescriptionCreate(kCFAllocatorDefault, &asbd, 0, NULL, 0, NULL, NULL, &desc) != noErr) { free(pcm); return; }
        CMBlockBufferRef bb = NULL;
        CMBlockBufferCreateWithMemoryBlock(kCFAllocatorDefault, pcm, frames * 2,
            kCFAllocatorDefault, NULL, 0, frames * 2, kCMBlockBufferAssureMemoryNowFlag, &bb);
        CMSampleBufferRef sb = NULL;
        CMSampleTimingInfo timing = {CMTimeMake(1, (int32_t)sr), CMTimeMake(ptsFrames, (int32_t)sr), kCMTimeInvalid};
        CMSampleBufferCreateReady(kCFAllocatorDefault, bb, desc, frames, 1, &timing, 0, NULL, &sb);
        ptsFrames += frames;
        if (sb && [weakDelegate respondsToSelector:@selector(captureOutput:didOutputSampleBuffer:fromConnection:)])
            [weakDelegate captureOutput:weakSelf didOutputSampleBuffer:sb fromConnection:nil];
        if (sb) CFRelease(sb);
        if (bb) CFRelease(bb);
        CFRelease(desc);
    });
    dispatch_resume(timer);
    LCMicProbeLog(@"mic relay capture audio feed start sr=%.0f", LCMicRingSampleRate());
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
        lcOrigRecorderIsRecording = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(isRecording)));
        LCMicSwizzle(rec, @selector(isRecording), (IMP)LCMicRecorderIsRecording);
        lcOrigRecorderCurrentTime = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(currentTime)));
        LCMicSwizzle(rec, @selector(currentTime), (IMP)LCMicRecorderCurrentTime);
        lcOrigRecorderPrepare = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(prepareToRecord)));
        LCMicSwizzle(rec, @selector(prepareToRecord), (IMP)LCMicRecorderPrepare);
        lcOrigRecorderPause = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(pause)));
        LCMicSwizzle(rec, @selector(pause), (IMP)LCMicRecorderPause);
        lcOrigRecorderDelete = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(deleteRecording)));
        LCMicSwizzle(rec, @selector(deleteRecording), (IMP)LCMicRecorderDelete);
        lcOrigRecorderAvgPower = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(averagePowerForChannel:)));
        LCMicSwizzle(rec, @selector(averagePowerForChannel:), (IMP)LCMicRecorderAvgPower);
        lcOrigRecorderPeakPower = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(peakPowerForChannel:)));
        LCMicSwizzle(rec, @selector(peakPowerForChannel:), (IMP)LCMicRecorderPeakPower);
        lcOrigRecordPermission = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(recordPermission)));
        LCMicSwizzle(sess, @selector(recordPermission), (IMP)LCMicRecordPermission);
        Class eng = [AVAudioEngine class];
        lcOrigEngineStart = (void *)method_getImplementation(class_getInstanceMethod(eng, @selector(startAndReturnError:)));
        LCMicSwizzle(eng, @selector(startAndReturnError:), (IMP)LCMicEngineStart);
        Class node = [AVAudioNode class];
        lcOrigInstallTap = (void *)method_getImplementation(class_getInstanceMethod(node, @selector(installTapOnBus:bufferSize:format:block:)));
        LCMicSwizzle(node, @selector(installTapOnBus:bufferSize:format:block:), (IMP)LCMicInstallTap);
        lcOrigRemoveTap = (void *)method_getImplementation(class_getInstanceMethod(node, @selector(removeTapOnBus:)));
        LCMicSwizzle(node, @selector(removeTapOnBus:), (IMP)LCMicRemoveTap);
        lcOrigEngineStop = (void *)method_getImplementation(class_getInstanceMethod(eng, @selector(stop)));
        LCMicSwizzle(eng, @selector(stop), (IMP)LCMicEngineStop);
        lcOrigEnginePrepare = (void *)method_getImplementation(class_getInstanceMethod(eng, @selector(prepare)));
        LCMicSwizzle(eng, @selector(prepare), (IMP)LCMicEnginePrepare);
        lcOrigEngineInputNode = (void *)method_getImplementation(class_getInstanceMethod(eng, @selector(inputNode)));
        LCMicSwizzle(eng, @selector(inputNode), (IMP)LCMicEngineInputNode);
        Class capAudio = NSClassFromString(@"AVCaptureAudioDataOutput");
        if (capAudio) {
            lcOrigCaptureAudioDelegate = (void *)method_getImplementation(class_getInstanceMethod(capAudio, @selector(setSampleBufferDelegate:queue:)));
            LCMicSwizzle(capAudio, @selector(setSampleBufferDelegate:queue:), (IMP)LCMicCaptureAudioDelegate);
        }
        // 无条件留痕：开关读不到时日志本身也要能证明装过、读到什么。
        {
            NSString *gp = [NSUserDefaults lcAppGroupPath];
            if (gp.length) {
                NSString *path = [gp stringByAppendingPathComponent:@"guest-probe.log"];
                if (![[NSFileManager defaultManager] fileExistsAtPath:path])
                    [[NSFileManager defaultManager] createFileAtPath:path contents:nil attributes:nil];
                NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
                if (fh) { @try { [fh seekToEndOfFile];
                    [fh writeData:[[NSString stringWithFormat:
                        @"[guest pid=%d mic] mic probe/relay installed probe=%d relay=%d suite=%@\n",
                        getpid(), LCMicProbeEnabled(), LCMicRelayEnabled(),
                        LCSharedUtils.appGroupID ?: @"-"] dataUsingEncoding:NSUTF8StringEncoding]];
                } @catch (__unused NSException *e) {} [fh closeFile]; }
            }
        }
        LCMicProbeLog(@"mic probe/relay installed probe=%d relay=%d suite=%@",
            LCMicProbeEnabled(), LCMicRelayEnabled(), LCSharedUtils.appGroupID ?: @"-");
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
        LCInstallMicProbe(); // 探针/转发开关逐次判断，关时直通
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
    LCInstallMicProbe(); // 探针/转发开关逐次判断，关时直通
    LCInstallForegroundShield(); // mac12 真运行盾，须在客体 main 前装
    LCInstallGuestLifecycleLog();
    LCWriteKeepAliveDiag(@"plugin-main"); // 入口无条件留痕，分清没执行还是 suite 写不进
    LCInstallMirrorObserver();
    LCStartFlagPolling();

    configError = LCRunGuestExtension(appInfo, argc, argv, envp, apple);
    
    if(configError) {
        [LivePlugInHandler reportLivePlugInError:configError];
    }
    return 1;
}
