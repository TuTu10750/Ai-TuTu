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
#import <mach/mach.h>
#import <AVFoundation/AVFoundation.h>
#import <sys/mman.h>
#import <fcntl.h>
#import <unistd.h>
#import <math.h>
#import <ctype.h>
#import <dlfcn.h>
void LCPiPLog(NSString *format, ...);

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

// 容器画中画跟随方向 + 尽量最大（2026-12-19 22:23 爸爸定版）：
// 证据：GitHub 真实项目/原版/Apple 官方都只报内容真实比例，窗口大小系统定；
// 报大绝对值已被本机 A/B 证伪（want=1760x3824 与 want=440x956 同 got=167x363），
// 私有 KVC 改尺寸无成功实证。所以不欺骗系统：比例跟客窗当前实际内容矩形走
// （竖屏报竖、横屏报横，B站 feed 竖 / 播视频横自动跟），内容等比 fit 不变形不裁切。
// 尽量最大只做一件事：把比例尺寸等比缩放到长边 1099 这一档再报——这是日志里
// 唯一拿到上限 got=192x418 的报法（want=506x1099，竖屏 440x956 等比放大 1.15 倍）。
// 未证实是 want 的功劳还是系统记住捏合档位；1760 那种已证无效的不再报。
// 开窗若仍是系统默认档（167x363），捏合才到上限 418，不承诺开窗即上限。
// 开关是容器（宿主）级：多任务设置页单键，默认开。键保留 LCPiPSquareExperiment
// 兼容已开状态；键不存在按默认开，明确关掉按存的值。关时按内容原尺寸报、恢复小窗。
// 不强迫 App 转向、不改 guest scene 方向，GO Play 类不动。旧按 bundleId 键不读。
static BOOL LCLargeWindowEnabled(void) {
    id stored = [NSUserDefaults.lcSharedDefaults objectForKey:@"LCPiPSquareExperiment"];
    if (!stored) return YES;
    return [NSUserDefaults.lcSharedDefaults boolForKey:@"LCPiPSquareExperiment"];
}

// 比例档位（2026-12-20 爸爸：窗口能不能再大一点）：系统只认比例不认绝对值，
// 放宽竖屏申请比例窗口面积才变大。档位扩全：高版 0原比例0.46/8=2:3/3=3:4/6=4:5/
// 4=5:6/7=6:7(默认)/5=1:1方窗，宽版 9=7:6/10=6:5/11=5:4/12=4:3/13=3:2/14=16:9，
// 旧 1稍宽0.55/2宽0.65 保留兼容。3:4 真机 got=272x363，5:6 窗口确实大了点，
// 爸爸要再长一点试 6:7 并扩全宽高两版，默认改 6:7 一次性迁移（迁移后不再覆盖）。
// 横屏客窗仍跟随方向原比例，不强迫转向。黑框靠 PiP 自动缩放铺满（摇杆）解决。
static NSInteger LCPiPAspectTier(void) {
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    if (![defaults objectForKey:@"LCPiPTier67Migrated"]) {
        [defaults setInteger:7 forKey:@"LCPiPAspectTier"];
        [defaults setBool:YES forKey:@"LCPiPTier67Migrated"];
        [defaults setBool:YES forKey:@"LCPiPTier56Migrated"];
        return 7;
    }
    id stored = [defaults objectForKey:@"LCPiPAspectTier"];
    if (!stored) return 7;
    NSInteger tier = [defaults integerForKey:@"LCPiPAspectTier"];
    return (tier >= 0 && tier <= 14) ? tier : 7;
}
static CGFloat LCPiPAspectTierValue(NSInteger tier) {
    switch (tier) {
        case 0: return 0.46; case 2: return 0.65; case 3: return 3.0/4.0;
        case 4: return 5.0/6.0; case 5: return 1.0; case 6: return 4.0/5.0;
        case 7: return 6.0/7.0; case 8: return 2.0/3.0; case 9: return 7.0/6.0;
        case 10: return 6.0/5.0; case 11: return 5.0/4.0; case 12: return 4.0/3.0;
        case 13: return 3.0/2.0; case 14: return 16.0/9.0; default: return 0.55;
    }
}
// 窗口宽/高滑杆实时调比例（2026-12-20 21:06 爸爸：宽度合适但窗口高度不够）：
// LCPiPWindowW/LCPiPWindowH 各 0.40-2.50（杠杆同步捏大峰值需容纳 >1.80），preferred 按宽/高比报、长边 1099。
// 与内容拉伸摇杆（LCPiPZoomX/Y）是两回事：这个改系统窗口形状，那个改内容缩放。
// 档位 Picker 选中时同步宽高值；滑杆手动调后以滑杆为准（存值即事实源）。
// 无存值时按当前档位比例初始化（宽=比例、高=1.00，宽版宽>1）。
// 污染迁移（2026-12-24）：旧杠杆公式跨轮复利叠加、两轴各自钳到 2.50，
// wh=2.50x2.50 把比例钳成 1:1 方窗（baseline 308x308、两边黑边）。
// 双顶格只可能是旧公式污染（档位同步写的是宽=比例/高=1.00），一次性迁回档位比例。
static void LCPiPMigratePollutedLever(void) {
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    if ([defaults boolForKey:@"LCPiPLeverRatioMathMigrated"]) return;
    [defaults setBool:YES forKey:@"LCPiPLeverRatioMathMigrated"];
    if (![defaults objectForKey:@"LCPiPWindowW"] || ![defaults objectForKey:@"LCPiPWindowH"]) return;
    double w = [defaults doubleForKey:@"LCPiPWindowW"];
    double h = [defaults doubleForKey:@"LCPiPWindowH"];
    if (w >= 2.49 && h >= 2.49) {
        double tier = LCPiPAspectTierValue(LCPiPAspectTier());
        [defaults setDouble:tier forKey:@"LCPiPWindowW"];
        [defaults setDouble:1.0 forKey:@"LCPiPWindowH"];
        LCPiPLog(@"lever migrate polluted wh=%.2fx%.2f -> tier wh=%.2fx1.00", w, h, tier);
    }
}
static double LCPiPWindowAxisSetting(NSString *key, double fallback) {
    LCPiPMigratePollutedLever();
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    double value = [defaults objectForKey:key] ? [defaults doubleForKey:key] : fallback;
    if (!(value >= 0.40)) value = 0.40;
    return MIN(value, 2.50);
}
static double LCPiPWindowWSetting(void) {
    return LCPiPWindowAxisSetting(@"LCPiPWindowW", LCPiPAspectTierValue(LCPiPAspectTier()));
}
static double LCPiPWindowHSetting(void) {
    return LCPiPWindowAxisSetting(@"LCPiPWindowH", 1.0);
}
static CGFloat LCPiPWindowAspect(void) {
    double h = LCPiPWindowHSetting();
    return (CGFloat)(LCPiPWindowWSetting() / (h > 0.01 ? h : 1.0));
}
// 锁定捏大尺寸实验（2026-12-23 爸爸：双指捏着几乎满屏，松手弹回固定最大档
// got=332x363，捏着没法点返回）：tick 高频记实际窗口峰值，松手回落瞬间按峰值
// 宽高比重报 preferredContentSize 并保持。诚实标注实验：preferred 只定比例、
// 系统天花板可能不跟，锁不住就日志实锤，不假装锁定。开关默认开。
// 后台保活（2026-12-23）：无 PiP 保命开关默认开。关 PiP 时不切断客体续命链，
// 只把镜像降到低频心跳；息屏同理降载。切后台绝不自动起 PiP 的底线不变，
// 这只是后台续期链。概率改善不保证常驻。
static BOOL LCKeepAliveEnabledHost(void) {
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    if ([defaults objectForKey:@"LCKeepAlive"]) return [defaults boolForKey:@"LCKeepAlive"];
    return YES;
}
static double LCHostFootprintMB(void) {
    task_vm_info_data_t info; mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
    if (task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&info, &count) != KERN_SUCCESS) return -1;
    return info.phys_footprint / 1048576.0;
}
static BOOL LCPiPLockPinchEnabled(void) {
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    if ([defaults objectForKey:@"LCPiPLockPinch"]) return [defaults boolForKey:@"LCPiPLockPinch"];
    return YES;
}
// 摇杆宽高分开调整（内容缩放，只在 PiP 期间生效，容器内不受影响）：
// 自动铺满开关 LCPiPZoomAuto（默认开）：开时横向自动拉到铺满窗口宽、纵向 x1
// （非等比横向拉伸消两侧黑框，不裁切）；关时横向 LCPiPZoomX x1.00-x2.50、
// 纵向 LCPiPZoomY x1.00-x2.00 两滑杆独立调（2026-12-20 爸爸：拉伸数据加大）。任何位置都不许把内容缩到比
// 完整 fit 更小。旧单滑杆 LCPiPZoom 存值迁移到横纵同值（钳 x1.00-x1.40，
// 旧 zoom<1 含 0/0.05/0.30 按 x1.00 且自动开关未存过时按自动，防全黑小条）。
static BOOL LCPiPZoomAutoEnabled(void) {
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    if ([defaults objectForKey:@"LCPiPZoomAuto"]) return [defaults boolForKey:@"LCPiPZoomAuto"];
    return !([defaults doubleForKey:@"LCPiPZoom"] >= 1.0);
}
static double LCPiPZoomAxisSetting(NSString *key, double maxZoom) {
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    double zoom;
    if ([defaults objectForKey:key]) {
        zoom = [defaults doubleForKey:key];
    } else {
        // 旧单滑杆存值迁移到横纵同值。
        zoom = [defaults doubleForKey:@"LCPiPZoom"];
    }
    if (!(zoom >= 1.0)) return 1.0;
    return MIN(zoom, maxZoom);
}
static double LCPiPZoomXSetting(void) { return LCPiPZoomAxisSetting(@"LCPiPZoomX", 2.5); }
static double LCPiPZoomYSetting(void) { return LCPiPZoomAxisSetting(@"LCPiPZoomY", 2.0); }

static CGSize LCPiPPreferredSize(CGSize contentSize, BOOL largeWindow) {
    CGSize base = contentSize;
    if (base.width < 2 || base.height < 2) {
        CGSize screen = UIScreen.mainScreen.bounds.size;
        base = screen.width >= 2 ? screen : CGSizeMake(440, 956);
    }
    if (!largeWindow) return base;
    // 甜点档：长边缩放到 1099。竖屏按比例档位放宽申请比例（窗口面积变大），
    // 横屏保持跟随方向原比例（1099x506）。
    if (base.height > base.width) {
        CGFloat aspect = LCPiPWindowAspect();
        // 宽版档位比例>1：长边仍锁 1099，宽=1099、高=1099/比例；高版宽=1099*比例。
        if (aspect >= 1.0) return CGSizeMake(1099.0, 1099.0 / aspect);
        return CGSizeMake(1099.0 * aspect, 1099.0);
    }
    CGFloat longest = MAX(base.width, base.height);
    CGFloat factor = 1099.0 / longest;
    return CGSizeMake(base.width * factor, base.height * factor);
}

// 整容器 PiP（mac15 爸爸定版）：PiP 显示整个 LiveContainer 界面，
// preferredContentSize 比例 = 宿主窗口比例，长边仍锁 1099 甜点档，
// 不再按客窗比例/档位/杠杆放宽（那套会让整容器画面留黑边）。
// 锁定捏大仍可临时覆盖（用户主动捏），拉伸 X/Y 只作兜底保留。
static BOOL LCWideLayoutEnabled(void) {
    id v = [NSUserDefaults.lcSharedDefaults objectForKey:@"LCWideLayout"];
    return v == nil ? YES : [NSUserDefaults.lcSharedDefaults boolForKey:@"LCWideLayout"];
}
// mac19 宽画布+分辨率可调：比例 LCCanvasAspect（默认 16:9.5≈1.685，
// 设置里可选 4:3/16:10/16:9/21:9），渲染分辨率 LCCanvasScale
// （0.5/0.75/1.0/1.25，乘镜像 format.scale）。竖屏宿主等比居中适配，
// PiP 吃宽画布铺满横窗；宽了桌面列数随 LCWideLayout 放更多窗口/图标。
static CGFloat LCCanvasAspect(void) {
    double v = [NSUserDefaults.lcSharedDefaults doubleForKey:@"LCCanvasAspect"];
    if (!(v >= 1.2 && v <= 2.6)) return 1099.0 / 710.0; // mac34 高度再高:比例1.686->1.548,窗更高更大
    return (CGFloat)v;
}
// mac30: PiP 合成倍率不再乘此存值（0.75 把长边1152打成864实锤）, 保留函数兼容设置页存值。
static CGFloat __attribute__((unused)) LCCanvasScale(void) {
    double v = [NSUserDefaults.lcSharedDefaults doubleForKey:@"LCCanvasScale"];
    if (!(v >= 0.4 && v <= 1.5)) return 1.0;
    return (CGFloat)v;
}
// mac21 横窗宽画布接几何：竖屏宿主进横窗，画布高=宿主高、宽=高*比例
// (LCCanvasAspect，默认 16:9.5)，宿主居中原样不裁不变形，两侧实时面板
// (时钟/日期/运行中/实时标记，每帧重绘)填满，不深色空底。选 21:9 画布
// 真变宽、选 4:3 真变窄，设置立刻看得见。横屏宿主画布=宿主。
static CGSize LCWideCanvasSize(CGSize hostSize) {
    if (hostSize.width < 2 || hostSize.height < 2) return hostSize;
    if (!LCWideLayoutEnabled() || hostSize.width >= hostSize.height)
        return hostSize;
    // mac27 三屏+默认大窗：画布比例回到 16:9.5（preferred 1099x652，
    // 系统给横屏最大档；mac26 画布 1320x956 比例1.38 系统只给 308x223
    // 小窗，用户手动放大那么大才是默认）。画布内左中右三槽分放客体。
    // mac28 单一事实源：整容器画布比例冻结 16:9.5，旧存值 21:9(2.333)
    // 与 1.686 打架是画布翻跳/窗变矮/闪乱跳根，设置存值不再决定整容器比例。
    CGFloat aspect = 1099.0 / 710.0; // mac34 与preferred同口径
    return CGSizeMake(hostSize.height * aspect, hostSize.height);
}
static CGFloat LCWideCanvasOffsetX(CGSize hostSize, CGSize canvasSize) {
    return MAX(0, (canvasSize.width - hostSize.width) / 2);
}
static CGSize LCPiPHostPreferredSize(CGSize hostSize) {
    CGSize base = LCWideCanvasSize(hostSize);
    if (base.width < 2 || base.height < 2) base = UIScreen.mainScreen.bounds.size;
    if (base.width < 2 || base.height < 2) base = CGSizeMake(1099, 710);
    CGFloat factor = 1099.0 / MAX(base.width, base.height);
    return CGSizeMake(base.width * factor, base.height * factor);
}

static NSString *LCPiPOrientationName(CGSize size) {
    if (size.width > size.height * 1.05) return @"landscape";
    if (size.height > size.width * 1.05) return @"portrait";
    return @"square";
}

void LCPiPLogString(NSString *message) { LCPiPLog(@"%@", message); }
// mac20 日志精简真落地（mac19 没压住的根子逐条修）：
// 1) 旧噪判定见 "err" 就放行，err=0/verr=- 每行都带，mic/beauty 全绕过
//    限流（日志 193/199 是 mic guest 实锤）。现只认真错误：err=非零、
//    fail/denied/reject/exception/crash；err=0、verr=- 不算错误。
// 2) 旧落盘 dispatch 到并发全局队列，多 NSFileHandle seek-end 竞态，
//    行序乱、行首截断、整段三毫秒爆发。现串行队列单写保序不截断，
//    汇总行在关键事件之前同调用内先发，不再 dispatch_async 乱序补发。
// 3) 关键事件（生命周期/触摸命中/手势/PiP 状态/帧序号/沙盒横幅回收站）
//    永不合并、永不限速、不被 mic/beauty 淹；普通行限速 30 行/秒超限
//    计数汇总；mic/beauty 默认只计数，30 秒汇一行（LCVerboseLog
//    详细开关默认关、诊断才开，开时逐行）。
static BOOL LCVerboseLogEnabled(void) {
    return [NSUserDefaults.lcSharedDefaults boolForKey:@"LCVerboseLog"];
}
static BOOL LCLogHasRealError(NSString *m) {
    NSString *lower = m.lowercaseString;
    if ([lower containsString:@"fail"] || [lower containsString:@"denied"] ||
        [lower containsString:@"reject"] || [lower containsString:@"exception"] ||
        [lower containsString:@"crash"] || [lower containsString:@"forbidden"])
        return YES;
    // err=<非零整数> 才算错误；err=0 / err=- / verr=- 都是正常行。
    NSRange search = NSMakeRange(0, lower.length);
    while (search.length > 0) {
        NSRange r = [lower rangeOfString:@"err=" options:0 range:search];
        if (r.location == NSNotFound) break;
        NSUInteger i = NSMaxRange(r);
        if (i < lower.length) {
            unichar c = [lower characterAtIndex:i];
            if (c == '-' && i + 1 < lower.length &&
                isdigit([lower characterAtIndex:i + 1])) return YES;
            if (isdigit(c) && c != '0') return YES;
        }
        search = NSMakeRange(NSMaxRange(r), lower.length - NSMaxRange(r));
    }
    return NO;
}
static BOOL LCLogIsNoisy(NSString *m) {
    // mac43 mic fake 成功行带 "(orig failed)" 被误判真错误绕过门控同秒刷31行
    if ([m containsString:@"mic relay fake"] && [m containsString:@"success"]) return YES;
    if (LCLogHasRealError(m)) return NO;
    // mac42 帧诊断永不掐:mac41 poll/push诊断被"guest "前缀门控全含没
    if ([m containsString:@"guest frame"] || [m containsString:@"frame poll"] ||
        [m containsString:@"frame diag"]) return NO;
    return [m hasPrefix:@"lock poll"] || [m hasPrefix:@"scene state"] ||
           [m containsString:@"scene diff"] ||
           [m hasPrefix:@"host mirror frame="] ||
           [m hasPrefix:@"mic "] || [m containsString:@" mic "] ||
           [m containsString:@" mic]"] || [m containsString:@"beauty"] ||
           [m containsString:@"AVAudioSession"] ||
           [m hasPrefix:@"guest "] || [m containsString:@"relay ring"] ||
           [m containsString:@"audio arbitration"] || [m hasPrefix:@"live views attached"]; // mac38刷屏3816行源头掐
}
static BOOL LCLogIsKeyEvent(NSString *m) {
    if (LCLogHasRealError(m)) return YES;
    static NSArray<NSString *> *keys = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        keys = @[@"log-summary", @"log-throttle", @"three-finger", @"tap on PiP",
                 @"willStart", @"didStart",
                 @"willStop", @"didStop", @"PiP did start", @"startAutoPiP",
                 @"start(", @"armed", @"arm:", @"orientation(", @"lock ",
                 @"lever", @"foreground", @"background", @"resign",
                 @"becomeActive", @"keepalive", @"hitTest",
                 @"touch", @"gesture", @"sandbox", @"banner", @"trash",
                 @"回收站", @"横幅", @"debug service", @"mirror broadcast",
                 @"live views", @"attach", @"detach", @"restore",
                 @"isPictureInPicturePossible", @"failed", @"memory warning",
                 @"screen-off", @"screen-on", @"hooks installed"];
    });
    for (NSString *k in keys) if ([m containsString:k]) return YES;
    return NO;
}
// 串行落盘队列：入队顺序=调用顺序，单行单 writeData，不攒批不截断。
static dispatch_queue_t LCLogFileQueue(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        queue = dispatch_queue_create("com.kdt.livecontainer.logfile",
                                      DISPATCH_QUEUE_SERIAL);
    });
    return queue;
}
// 调用方须持 LCPiPDiagLines 锁，保证多线程下行序与入队序一致。
static void LCLogEmitLocked(NSString *message) {
    static NSDateFormatter *formatter = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        formatter = [NSDateFormatter new];
        formatter.dateFormat = @"HH:mm:ss.SSS";
    });
    NSString *line = [NSString stringWithFormat:@"[%@] %@",
                      [formatter stringFromDate:[NSDate date]], message];
    NSLog(@"[AutoPiP] %@", line);
    [LCPiPDiagLines() addObject:line];
    while (LCPiPDiagLines().count > 200) {
        [LCPiPDiagLines() removeObjectAtIndex:0];
    }
    dispatch_async(LCLogFileQueue(), ^{
        NSString *path = LCPiPDiagFilePath();
        if (!path) return;
        NSFileManager *manager = [NSFileManager defaultManager];
        NSDictionary *attributes = [manager attributesOfItemAtPath:path error:nil];
        if (attributes && [attributes fileSize] > 512 * 1024) {
            // 轮转保留一份 .1，不再整文件删掉诊断史。
            NSString *old = [path stringByAppendingString:@".1"];
            [manager removeItemAtPath:old error:nil];
            [manager moveItemAtPath:path toPath:old error:nil];
        }
        NSData *data = [[line stringByAppendingString:@"\n"]
                        dataUsingEncoding:NSUTF8StringEncoding];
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
void LCPiPLog(NSString *format, ...) {
    va_list args;
    va_start(args, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    if (!message.length) return;
    static NSUInteger suppressedNoisy = 0;
    static NSUInteger suppressedOrdinary = 0;
    static NSString *lastMessage = nil;
    static NSUInteger duplicateCount = 0;
    static NSTimeInterval lastSummaryAt = 0;
    static NSTimeInterval rateWindowStart = 0;
    static NSUInteger rateWindowCount = 0;
    NSTimeInterval nowTs = [NSDate date].timeIntervalSince1970;
    BOOL verbose = LCVerboseLogEnabled();
    BOOL noisy = !verbose && LCLogIsNoisy(message);
    BOOL key = LCLogIsKeyEvent(message);
    @synchronized (LCPiPDiagLines()) {
        // 汇总到期先发（在当前行之前，保序），30 秒一行。
        if (noisy) suppressedNoisy++;
        BOOL summaryDue = lastSummaryAt > 0 &&
                          (suppressedNoisy + suppressedOrdinary) > 0 &&
                          nowTs - lastSummaryAt >= 300.0;
        if (summaryDue) {
            LCLogEmitLocked([NSString stringWithFormat:
                @"log-summary suppressed %lu mic/beauty + %lu ordinary lines in last 300s (LCVerboseLog=1 for detail)",
                (unsigned long)suppressedNoisy,
                (unsigned long)suppressedOrdinary]);
            suppressedNoisy = 0;
            suppressedOrdinary = 0;
            lastSummaryAt = nowTs;
            if (noisy) return;
        } else if (lastSummaryAt == 0) {
            lastSummaryAt = nowTs;
        }
        if (noisy) return;
        // 普通行限速：关键事件与详细模式不限。
        if (!verbose && !key) {
            if (nowTs - rateWindowStart >= 1.0) {
                rateWindowStart = nowTs;
                rateWindowCount = 0;
            }
            if (++rateWindowCount > 30) {
                suppressedOrdinary++;
                return;
            }
        }
        // 连续重复普通行合并计数；关键事件永不合并（生命周期/手势/帧）。
        if (!verbose && !key && lastMessage &&
            [message isEqualToString:lastMessage]) {
            duplicateCount++;
            if (duplicateCount < 20) return;
            LCLogEmitLocked([message stringByAppendingFormat:
                             @" (x%lu merged repeats)",
                             (unsigned long)duplicateCount]);
            duplicateCount = 0;
            return;
        }
        if (duplicateCount > 0 && lastMessage) {
            // 重复段结束，先补合并计数行再发新行，顺序不乱。
            LCLogEmitLocked([lastMessage stringByAppendingFormat:
                             @" (x%lu merged repeats)",
                             (unsigned long)duplicateCount]);
            duplicateCount = 0;
        }
        lastMessage = [message copy];
        LCLogEmitLocked(message);
    }
}


// 麦克风代录（2026-12-24 爸爸优先音频）：探针 LCMicProbe / 转发 LCMicRelay
// 转发默认开（显式关才停）、探针默认关，宿主主进程 AVAudioEngine 录音，PCM(float32 单声道) 写
// AppGroup 共享环形文件 mic-relay-ring.bin（头带单调 writeFrame，客体 mmap 读），
// 每 2s 打采样率/电平/字节数；客体假麦克风（LivePlugIn）从环里喂语音消息。
// 显式关转发且探针也关时停录并恢复 PiP Playback 会话。
#define LC_MIC_RING_MAGIC 0x4C43524Du
#define LC_MIC_RING_CAPACITY (48000 * 30)
typedef struct {
    uint32_t magic; uint32_t version; double sampleRate;
    uint32_t channels; uint32_t capacityFrames; uint64_t writeFrame;
    int32_t hostPid; uint32_t reserved; double startedAt;
} LCMicRingHeader;
static LCMicRingHeader *LCMicHostRingHdr = NULL;
static float *LCMicHostRingData = NULL;
static size_t LCMicHostRingMapLen = 0;
// LCMicRelay 默认开全客体（mac7）：键不存在=true，显式关仍关；
// 主 suite 有键以主为准，否则看候选 suite，都没键默认开。
static NSString *LCMicHostAltSuite(void) {
    NSString *gid = LCSharedUtils.appGroupID ?: @"";
    if ([gid hasPrefix:@"group.com.SideStore.SideStore"])
        return [@"group.com.rileytestut.AltStore" stringByAppendingString:[gid substringFromIndex:@"group.com.SideStore.SideStore".length]];
    if ([gid hasPrefix:@"group.com.rileytestut.AltStore"])
        return [@"group.com.SideStore.SideStore" stringByAppendingString:[gid substringFromIndex:@"group.com.rileytestut.AltStore".length]];
    return nil;
}
static double LCMicHostDemandAge = -1;
static BOOL LCMicHostRelayOn(void) { // mac10:窗口 15s->2.5s,客体停录即写 0 立即停;消费者每<=1s 续心跳,预热触发只热 2.5s
    double at = 0;
    NSURL *grp = [[NSFileManager defaultManager] containerURLForSecurityApplicationGroupIdentifier:LCSharedUtils.appGroupID];
    if (grp) { // mac11 扫 per-pid 需求文件取最新,单文件会被别的客体停录清零
        for (NSString *f in [[NSFileManager defaultManager] contentsOfDirectoryAtPath:grp.path error:nil])
            if ([f hasPrefix:@"mic-demand"] && [f hasSuffix:@".txt"])
                at = MAX(at, [[NSString stringWithContentsOfFile:[grp.path stringByAppendingPathComponent:f] encoding:NSUTF8StringEncoding error:nil] doubleValue]);
    }
    at = MAX(at, [NSUserDefaults.lcSharedDefaults doubleForKey:@"LCMicDemandAt"]);
    NSString *alt = LCMicHostAltSuite();
    if (alt) {
        at = MAX(at, [[[NSUserDefaults alloc] initWithSuiteName:alt] doubleForKey:@"LCMicDemandAt"]);
        NSURL *altGrp = [[NSFileManager defaultManager] containerURLForSecurityApplicationGroupIdentifier:alt];
        if (altGrp) at = MAX(at, [[NSString stringWithContentsOfFile:[altGrp.path stringByAppendingPathComponent:@"mic-demand.txt"] encoding:NSUTF8StringEncoding error:nil] doubleValue]);
    }
    LCMicHostDemandAge = at > 0 ? [[NSDate date] timeIntervalSince1970] - at : -1;
    return at > 0 && LCMicHostDemandAge < 3.5;
}
static BOOL LCMicHostRelayOrProbeOn(void) {
    if (LCMicHostRelayOn()) return YES;
    if ([NSUserDefaults.lcSharedDefaults boolForKey:@"LCMicProbe"]) return YES;
    NSString *alt = LCMicHostAltSuite();
    if (alt.length && [[[NSUserDefaults alloc] initWithSuiteName:alt] boolForKey:@"LCMicProbe"]) return YES;
    return NO;
}
static BOOL LCMicHostRingOpen(double sampleRate) {
    if (LCMicHostRingHdr) return YES;
    NSURL *group = [[NSFileManager defaultManager]
        containerURLForSecurityApplicationGroupIdentifier:LCSharedUtils.appGroupID];
    if (!group) return NO;
    NSString *path = [group.path stringByAppendingPathComponent:@"mic-relay-ring.bin"];
    size_t len = sizeof(LCMicRingHeader) + LC_MIC_RING_CAPACITY * sizeof(float);
    int fd = open(path.fileSystemRepresentation, O_RDWR | O_CREAT, 0644);
    if (fd < 0) return NO;
    if (ftruncate(fd, (off_t)len) != 0) { close(fd); return NO; }
    void *map = mmap(NULL, len, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    close(fd);
    if (map == MAP_FAILED) return NO;
    LCMicHostRingHdr = (LCMicRingHeader *)map;
    LCMicHostRingData = (float *)((char *)map + sizeof(LCMicRingHeader));
    LCMicHostRingMapLen = len;
    memset(LCMicHostRingData, 0, LC_MIC_RING_CAPACITY * sizeof(float));
    LCMicHostRingHdr->version = 1;
    LCMicHostRingHdr->sampleRate = sampleRate > 0 ? sampleRate : 48000.0;
    LCMicHostRingHdr->channels = 1;
    LCMicHostRingHdr->capacityFrames = LC_MIC_RING_CAPACITY;
    LCMicHostRingHdr->hostPid = getpid();
    LCMicHostRingHdr->startedAt = [[NSDate date] timeIntervalSince1970];
    __atomic_store_n(&LCMicHostRingHdr->writeFrame, 0, __ATOMIC_RELEASE);
    LCMicHostRingHdr->magic = LC_MIC_RING_MAGIC; // magic 最后写，客体见 magic 即头完整
    LCPiPLog(@"mic host relay ring ready sr=%.0f cap=%d path=%@", sampleRate, LC_MIC_RING_CAPACITY, path);
    return YES;
}
static void LCMicHostRingWrite(const float *samples, NSUInteger frames) {
    if (!LCMicHostRingHdr || !samples || frames == 0) return;
    uint64_t write = __atomic_load_n(&LCMicHostRingHdr->writeFrame, __ATOMIC_ACQUIRE);
    for (NSUInteger i = 0; i < frames; i++)
        LCMicHostRingData[(write + i) % LC_MIC_RING_CAPACITY] = samples[i];
    __atomic_store_n(&LCMicHostRingHdr->writeFrame, write + frames, __ATOMIC_RELEASE);
}
static void LCMicHostSetBypass(int on);
static AVAudioEngine *LCMicHostEngine = nil;
static unsigned long long LCMicHostBytes = 0;
static double LCMicHostRMS = 0, LCMicHostPeak = 0;
static NSArray<NSString *> *LCMicGuestLogSeen = nil;
static unsigned long long LCGuestProbeOffset = 0;
static void LCMicHostDrainGuestFile(void) {
    NSURL *group = [[NSFileManager defaultManager]
        containerURLForSecurityApplicationGroupIdentifier:LCSharedUtils.appGroupID];
    if (!group) return;
    NSString *path = [group.path stringByAppendingPathComponent:@"guest-probe.log"];
    NSDictionary *attr = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil];
    unsigned long long size = [attr fileSize];
    // mac45 首读跳过积压:offset从0起=新版启动倒灌500行旧客体日志
    static BOOL guestProbePrimed = NO;
    if (!guestProbePrimed) { guestProbePrimed = YES; LCGuestProbeOffset = size; return; }
    if (size < LCGuestProbeOffset) LCGuestProbeOffset = 0; // 客体截断重写
    if (size == LCGuestProbeOffset) return;
    NSFileHandle *fh = [NSFileHandle fileHandleForReadingAtPath:path];
    if (!fh) return;
    @try {
        [fh seekToFileOffset:LCGuestProbeOffset];
        NSData *data = [fh readDataToEndOfFile];
        LCGuestProbeOffset = size;
        NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        // mac42 连续重复行合并计数(mic fake同秒65行刷屏根)
        NSString *prevLine = nil; NSUInteger dupCount = 0;
        for (NSString *line in [text componentsSeparatedByString:@"\n"]) {
            if (!line.length) continue;
            if ([line isEqualToString:prevLine]) { dupCount++; continue; }
            if (prevLine) LCPiPLog(@"guest %@%@", prevLine,
                dupCount ? [NSString stringWithFormat:@" (x%lu merged)", (unsigned long)dupCount + 1] : @"");
            prevLine = line; dupCount = 0;
        }
        if (prevLine) LCPiPLog(@"guest %@%@", prevLine,
            dupCount ? [NSString stringWithFormat:@" (x%lu merged)", (unsigned long)dupCount + 1] : @"");
    } @catch (__unused NSException *e) {}
    [fh closeFile];
}
static void LCMicHostDrainGuestLog(void) {
    LCMicHostDrainGuestFile();
    NSUserDefaults *d = NSUserDefaults.lcSharedDefaults;
    NSArray<NSString *> *log = [d arrayForKey:@"LCMicProbeGuestLog"] ?: @[];
    NSUInteger start = 0;
    if (LCMicGuestLogSeen.count && log.count) {
        // 客体环形截断会移位：找已见尾巴在新数组中的位置，之后才是新行。
        NSString *tail = LCMicGuestLogSeen.lastObject;
        NSUInteger idx = [log indexOfObject:tail];
        start = (idx == NSNotFound) ? 0 : idx + 1;
    }
    for (NSUInteger i = start; i < log.count; i++) {
        LCPiPLog(@"mic guest %@", log[i]);
    }
    LCMicGuestLogSeen = log;
}
// REV3 B 音频仲裁（只修 PiP 降级，不改采集/路由链）：
// 有录音需求 -> PlayAndRecord；无需求且 PiP 开 -> Playback；
// 无需求 PiP 关 -> 不动会话（别把客体/系统会话踩成 Playback）。
// LCMicPipActiveFlag 由 PiPManager 在开/关 PiP 时维护。
static BOOL LCMicPipActiveFlag = NO;
static void LCApplyAudioSessionArbitration(BOOL micDemand, BOOL pipActive) {
    AVAudioSession *sess = [AVAudioSession sharedInstance];
    NSError *err = nil;
    if (micDemand) {
        if (![sess.category isEqualToString:AVAudioSessionCategoryPlayAndRecord]) {
            [sess setCategory:AVAudioSessionCategoryPlayAndRecord
                         mode:AVAudioSessionModeDefault
                      options:AVAudioSessionCategoryOptionMixWithOthers |
                              AVAudioSessionCategoryOptionDefaultToSpeaker
                        error:&err];
            [sess setActive:YES error:&err];
            LCPiPLog(@"audio arbitration: micDemand=1 pip=%d -> PlayAndRecord err=%@",
                     pipActive, err.localizedDescription ?: @"-");
        }
        return;
    }
    if (pipActive) {
        if (![sess.category isEqualToString:AVAudioSessionCategoryPlayback]) {
            [sess setCategory:AVAudioSessionCategoryPlayback
                         mode:AVAudioSessionModeMoviePlayback
                      options:AVAudioSessionCategoryOptionMixWithOthers
                        error:&err];
            [sess setActive:YES error:&err];
            LCPiPLog(@"audio arbitration: micDemand=0 pip=1 -> Playback err=%@",
                     err.localizedDescription ?: @"-");
        }
        return;
    }
    LCPiPLog(@"audio arbitration: micDemand=0 pip=0 -> leave category=%@", sess.category);
}
static void LCMicHostStopCapture(void) {
    if (!LCMicHostEngine) return;
    LCMicHostSetBypass(1);
    [LCMicHostEngine.inputNode removeTapOnBus:0];
    [LCMicHostEngine stop];
    LCMicHostSetBypass(0);
    LCMicHostEngine = nil;
    // 停录后走仲裁：PiP 还开着才回 Playback，没开不动会话。
    LCApplyAudioSessionArbitration(NO, LCMicPipActiveFlag);
    LCPiPLog(@"mic host capture stopped bytes=%llu", LCMicHostBytes);
}
static void LCMicHostSetBypass(int on) {
    void (*fn)(int) = (void (*)(int))dlsym(RTLD_DEFAULT, "LCMicSetHostBypass");
    if (fn) fn(on);
}
static void LCMicHostStartCapture(void) {
    if (LCMicHostEngine) return;
    AVAudioSession *sess = [AVAudioSession sharedInstance];
    LCMicHostSetBypass(1);
    [sess requestRecordPermission:^(BOOL granted) {
        LCMicHostSetBypass(0);
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!LCMicHostRelayOrProbeOn()) return;
            if (!granted) { LCPiPLog(@"mic host capture permission denied"); return; }
            NSError *err = nil;
            [sess setCategory:AVAudioSessionCategoryPlayAndRecord mode:AVAudioSessionModeDefault
                      options:AVAudioSessionCategoryOptionMixWithOthers |
                              AVAudioSessionCategoryOptionDefaultToSpeaker error:&err];
            [sess setActive:YES error:&err];
            if (err) { LCPiPLog(@"mic host session err=%ld %@", (long)err.code, err.localizedDescription); return; }
            AVAudioEngine *engine = [AVAudioEngine new];
            AVAudioInputNode *input = engine.inputNode;
            AVAudioFormat *fmt = [input outputFormatForBus:0];
            // AVAudioInputNode tap 不做格式转换（指定 format 只是试图设 bus 格式，
            // 硬件交错立体声直读 floatChannelData[0]=杂音，2026-12-25 实锤）。
            // tap 传硬件格式，回调内 AVAudioConverter 真转 48k 单声道 float 写环。
            AVAudioFormat *ringFmt = [[AVAudioFormat alloc]
                initWithCommonFormat:AVAudioPCMFormatFloat32 sampleRate:48000
                channels:1 interleaved:NO];
            AVAudioConverter *conv = [[AVAudioConverter alloc] initFromFormat:fmt toFormat:ringFmt];
            LCMicHostRingOpen(48000);
            LCPiPLog(@"mic host tap hw sr=%.0f ch=%u interleaved=%d common=%ld -> converter ring 48000 mono float32 conv=%d",
                     fmt.sampleRate, (unsigned)fmt.channelCount, fmt.isInterleaved, (long)fmt.commonFormat, conv != nil);
            LCMicHostSetBypass(1);
            [input installTapOnBus:0 bufferSize:1024 format:nil
                             block:^(AVAudioPCMBuffer *buf, AVAudioTime *when) {
                if (buf.frameLength == 0) return;
                AVAudioFrameCount cap = (AVAudioFrameCount)(buf.frameLength * 48000.0 / MAX(1.0, buf.format.sampleRate)) + 64;
                AVAudioPCMBuffer *out = [[AVAudioPCMBuffer alloc] initWithPCMFormat:ringFmt frameCapacity:cap];
                __block BOOL fed = NO;
                NSError *cerr = nil;
                AVAudioConverterOutputStatus st = [conv convertToBuffer:out error:&cerr
                    withInputFromBlock:^AVAudioBuffer *(AVAudioPacketCount n, AVAudioConverterInputStatus *status) {
                        if (fed) { *status = AVAudioConverterInputStatus_NoDataNow; return nil; }
                        fed = YES; *status = AVAudioConverterInputStatus_HaveData; return buf;
                    }];
                if (st == AVAudioConverterOutputStatus_Error || out.frameLength == 0 || !out.floatChannelData) return;
                float *ch = out.floatChannelData[0];
                double sum = 0, peak = 0;
                for (AVAudioFrameCount i = 0; i < out.frameLength; i++) {
                    double v = ch[i]; sum += v * v; if (fabs(v) > peak) peak = fabs(v);
                }
                LCMicHostRMS = sqrt(sum / out.frameLength);
                LCMicHostPeak = peak;
                LCMicHostRingWrite(ch, out.frameLength);
                LCMicHostBytes += out.frameLength * sizeof(float);
            }];
            BOOL started = [engine startAndReturnError:&err];
            LCMicHostSetBypass(0);
            if (!started) {
                LCPiPLog(@"mic host engine start err=%ld %@", (long)err.code, err.localizedDescription);
                return;
            }
            LCMicHostEngine = engine;
            LCPiPLog(@"mic host capture started sr=%.0f ch=%u relay=%d probe=%d",
                     fmt.sampleRate, (unsigned)fmt.channelCount,
                     LCMicHostRelayOn(),
                     [NSUserDefaults.lcSharedDefaults boolForKey:@"LCMicProbe"]);
        });
    }];
}
static void LCMicHostPoll(void) {
    BOOL on = LCMicHostRelayOrProbeOn();
    static NSTimeInterval lastStateLog = 0; static int lastOn = -1, lastEngine = -1;
    NSTimeInterval nowP = CACurrentMediaTime();
    if (nowP - lastStateLog > 1.0 || (int)on != lastOn || (LCMicHostEngine != nil) != lastEngine) {
        lastStateLog = nowP; lastOn = on; lastEngine = LCMicHostEngine != nil;
        LCPiPLog(@"mic host state on=%d engine=%d demandAge=%.2f ringWrite=%llu bytes=%llu rms=%.4f peak=%.4f",
                 on, LCMicHostEngine != nil, LCMicHostDemandAge,
                 LCMicHostRingHdr ? (unsigned long long)__atomic_load_n(&LCMicHostRingHdr->writeFrame, __ATOMIC_ACQUIRE) : 0,
                 LCMicHostBytes, LCMicHostRMS, LCMicHostPeak);
    }
    LCMicHostDrainGuestLog(); // 统一日志无条件合并，探针关也留痕
    if (on) {
        if (!LCMicHostEngine) LCMicHostStartCapture();
        // REV3: mic poll 校验 category——PiP 开启把会话降成 Playback 时
        // 在这里重设回 PlayAndRecord（只改 category，不动采集链）。
        else if (![[AVAudioSession sharedInstance].category
                     isEqualToString:AVAudioSessionCategoryPlayAndRecord]) {
            LCPiPLog(@"mic poll: category=%@ != PlayAndRecord, re-apply arbitration",
                     [AVAudioSession sharedInstance].category);
            LCApplyAudioSessionArbitration(YES, LCMicPipActiveFlag);
        }
    } else if (LCMicHostEngine) {
        LCMicHostStopCapture();
    } else if (LCMicPipActiveFlag &&
               ![[AVAudioSession sharedInstance].category
                   isEqualToString:AVAudioSessionCategoryPlayback]) {
        LCApplyAudioSessionArbitration(NO, YES);
    }
}
static void LCMicHostStartPolling(void) {
    static dispatch_source_t timer = NULL;
    if (timer) return;
    timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 10),
                              NSEC_PER_SEC / 10, NSEC_PER_SEC / 50);
    dispatch_source_set_event_handler(timer, ^{ LCMicHostPoll(); });
    dispatch_resume(timer);
}

static char kAutoPiPPossibleContext;
static char kAutoPiPBoundsContext;

#pragma mark - Per window frame slot
@interface LCPiPWindowItem : NSObject
@property(nonatomic, weak) DecoratedAppSceneViewController *decorated;
// REV3 B: imageView 不再进容器当孤儿槽位，只作帧缓存载体；
// 合成画布 draw 时按 rect/z 序把 image 贴上。帧序号/PTS 记账供 stale 判定。
@property(nonatomic, strong) UIImageView *imageView;
@property(nonatomic) BOOL requestInFlight;
@property(nonatomic) CFTimeInterval requestStartedAt;
@property(nonatomic) CFTimeInterval lastMirrorRequest;
@property(nonatomic) CFTimeInterval lastFramePTS;
@property(nonatomic) NSUInteger frameSeq;
@property(nonatomic, copy) NSString *frameBundleId;
@end

@implementation LCPiPWindowItem
@end

// mac28 系统级画中画显示通道：VideoCallVC 里只放真视频层
// (AVSampleBufferDisplayLayer)，学微信视频通话喂 CMSampleBuffer，
// 不再塞普通 UIView 镜像层被系统后台节流抽搐。
@interface LCSampleBufferVideoCallView : UIView
@property(nonatomic, readonly) AVSampleBufferDisplayLayer *sampleLayer;
@end
@implementation LCSampleBufferVideoCallView
+ (Class)layerClass { return AVSampleBufferDisplayLayer.class; }
- (AVSampleBufferDisplayLayer *)sampleLayer {
    return (AVSampleBufferDisplayLayer *)self.layer;
}
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        // mac30: 无帧瞬间也不许黑/蓝，露中性灰；有帧时帧本身铺满。
        self.backgroundColor = [UIColor colorWithWhite:0.12 alpha:1];
        self.userInteractionEnabled = NO;
        self.sampleLayer.videoGravity = AVLayerVideoGravityResizeAspect;
        self.sampleLayer.backgroundColor = [UIColor colorWithWhite:0.12 alpha:1].CGColor;
    }
    return self;
}
@end

API_AVAILABLE(ios(16.0))
@interface PiPManager() <AVPictureInPictureSampleBufferPlaybackDelegate, UIGestureRecognizerDelegate>
@property(nonatomic, strong) UIView *pipVideoCallContentView;
@property(nonatomic, strong) AVPictureInPictureVideoCallViewController *pipVideoCallViewController;
@property(nonatomic, strong) AVPictureInPictureController *pipController;
@property(nonatomic) AppSceneViewController* displayingVC;
@property(nonatomic) BOOL autoPipMode;
@property(nonatomic, strong) NSMutableArray<NSDictionary*>* autoPipSaved;
@property(nonatomic, strong) LCSampleBufferVideoCallView *autoPiPSampleView;
@property(nonatomic) CVPixelBufferPoolRef autoPiPPixelPool;
@property(nonatomic) CGSize autoPiPPixelPoolSize;
@property(nonatomic) NSUInteger autoPiPEnqueueCount;
@property(nonatomic) NSUInteger autoPiPDropCount;
@property(nonatomic, weak) UIWindow *autoPiPWindow;
@property(nonatomic) BOOL pipBoundsObserving;
// Auto PiP: live guest frame mirroring, no view reparenting at all.
@property(nonatomic, strong) UIView *autoContainer;
// 整容器镜像层：宿主 keyWindow 实时快照叠在客体 live view 之上，
// 客体区域挖洞透出下层实时画面（快照里客体已被搬走，只剩宿主界面）。
@property(nonatomic, strong) UIImageView *hostMirrorView;
@property(nonatomic) CFTimeInterval hostMirrorLastCaptureAt;
@property(nonatomic) CFTimeInterval hostMirrorLastSkipLogAt;
@property(nonatomic) NSUInteger hostMirrorFrameCount;
@property(nonatomic) NSUInteger hostMirrorSkipCount;
// mac16 宽画布几何 + 帧账本：hostSize=宿主原尺寸，offsetX=中间宿主画面
// 在画布中的左偏移（guest 位置/挖洞同偏移）；attemptSeq=截帧尝试序号，
// lastGood=上一好帧（白/空白帧拒绝时保留它不刷屏）及其 PTS。
@property(nonatomic) CGSize hostMirrorHostSize;
@property(nonatomic) CGFloat hostMirrorCanvasOffsetX;
@property(nonatomic) NSUInteger hostMirrorAttemptSeq;
@property(nonatomic, strong) UIImage *hostMirrorLastGoodImage;
@property(nonatomic) CFTimeInterval hostMirrorLastGoodPTS;
// REV3 B stale 标记：独立 overlay label，帧龄>1s 显示非实时+末帧时间。
@property(nonatomic, strong) UILabel *staleOverlayLabel;
@property(nonatomic) CFTimeInterval guestLastFramePTS;
@property(nonatomic) NSUInteger guestFrameSeq;
// 三指上滑开 PiP：手势挂 keyWindow，接现有 startAutoPiP 入口。
@property(nonatomic, strong) UIPanGestureRecognizer *threeFingerSwipeUp;
@property(nonatomic, strong) UIPanGestureRecognizer *threeFingerSwipeDown;
@property(nonatomic) BOOL threeFingerFired;
@property(nonatomic) BOOL threeFingerDownFired;
@property(nonatomic, weak) UIWindow *threeFingerWindow;
// mac20 三指只应用页：默认启用；另一路在非应用页（设置/模块/源）发
// LCPiPThreeFingerEnabled 通知 userInfo[@"enabled"]=@NO 禁用、@YES 启用，
// 禁用时 shouldBegin 直接 NO 不抢触摸，设置页滑动点击不受三指截。
@property(nonatomic) BOOL threeFingerEnabled;
@property(nonatomic) CFTimeInterval threeFingerDisabledLogAt;
// mac30 三指全屏: window 一处不够（客窗区触摸被 scene 托管视图吃掉,
// 只有底部桌面区灵）。同一 handler 的识别器挂 window/宿主层/每个客窗/
// 客体 contentView, 靠时间戳去重。watch loop 每秒补装新客窗。
@property(nonatomic, strong) NSMutableArray<UIPanGestureRecognizer *> *threeFingerRecognizers;
@property(nonatomic) CFTimeInterval threeFingerLastFireAt;
@property(nonatomic) BOOL threeFingerWatchRunning;
// mac30 宿主桌面快照缓存（2Hz 刷新）+ 喂帧 PTS 单调 + fps 实测日志。
@property(nonatomic, strong) UIImage *cachedHostImage;
@property(nonatomic) CFTimeInterval cachedHostImageAt;
@property(nonatomic) CFTimeInterval lastEnqueuedPTS;
@property(nonatomic) CFTimeInterval lastEnqueueLogAt;
@property(nonatomic) NSUInteger lastEnqueueLogCount;
// mac20 冻帧治理：连续空白拒绝计数（到阈值接受当前帧不冻死）、
// 上一好帧时客体帧序号（客体有新帧则提前接受）、独立时钟 overlay
// （tick 更新，不随合成帧拒绝而冻）、tick 合并防主队列攒批。
@property(nonatomic) NSUInteger hostMirrorConsecutiveBlank;
@property(nonatomic) NSUInteger guestSeqAtLastGood;
@property(nonatomic) CFTimeInterval pendingManualStartAt;
@property(nonatomic, strong) UILabel *clockOverlayLabel;
@property(nonatomic) NSInteger lastClockSecond;
@property(nonatomic) BOOL captureTickPending;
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
@property(nonatomic, strong) NSMutableArray<UIView *> *autoBackdropViews; // mac35 空槽桌面页
@property(nonatomic) CFTimeInterval autoLastProbe;
@property(nonatomic, copy) NSString *autoLastProbeResult;
@property(nonatomic) NSUInteger autoFrameCount;
@property(nonatomic) UIBackgroundTaskIdentifier autoBackgroundTask;
@property(nonatomic) CGRect autoContentRect;
@property(nonatomic) CGFloat autoReportedAspect;
@property(nonatomic) NSInteger autoPreferredSetCount;
@property(nonatomic) NSInteger autoPreferredSkippedCount;
@property(nonatomic) CFTimeInterval autoLastOrientationCheck;
@property(nonatomic) CFTimeInterval autoLastFgPinCheck;
// 锁定捏大实验状态：baseline=松手后固定档，peak=捏大峰值，lockWant=锁定重报值。
@property(nonatomic) CGSize lockBaselineSize;
@property(nonatomic) CGSize lockPeakSize;
@property(nonatomic) CGSize lockLastGotSize;
@property(nonatomic) CGSize lockWantSize;
@property(nonatomic) BOOL lockArmed;
@property(nonatomic) NSInteger lockFallbackPolls;
@property(nonatomic) NSInteger lockAttempts;
@property(nonatomic) CFTimeInterval lockLastAttemptAt;
@property(nonatomic) CFTimeInterval lockStableSince;
@property(nonatomic) double leverAnchorW;
@property(nonatomic) double leverAnchorH;
@property(nonatomic) CFTimeInterval lockLastPollLogAt;
@property(nonatomic) CGFloat lockLastPollLogArea;
@property(nonatomic) CGFloat lockLastSyncArea;
@property(nonatomic) CFTimeInterval lockLastSyncAt;
- (void)updateStaleOverlay;
- (void)ensureThreeFingerWatchLoop;
- (UIImage *)cachedHostDesktopImageWithWindow:(UIWindow *)window force:(BOOL)force;
- (UIImage *)captureGuestContentImage:(UIView *)content
                     slotPixelSize:(CGSize)slotPixelSize
                          alphaFrac:(double *)alphaFracOut
                             method:(NSString **)methodOut;
- (void)syncAutoPiPItems;
- (void)pollMirrorFiles;
- (BOOL)lcLiveDirectActive;
- (void)lcSetLiveDirectFlag:(BOOL)on;
- (NSArray<DecoratedAppSceneViewController *> *)decoratedWindowsInHost;
@end


// mac33 画中画闪退根修: content 本身就是 _UISceneHostingViewController
// 的 view, PiP 把它搬进容器后 VC 父子关系与视图层级对不上,
// drawViewHierarchy 做一致性检查抛异常(parent 应为 null 实为
// AppSceneViewController)直接闪退。识别 hosted scene 子树后绝不走
// drawViewHierarchy, 改 layer 渲染(渲不出客体像素则 alpha 验空返回
// nil, 调用方用 JPEG 帧/live 直显兜底), 全程 @try 兜底不许崩。
static BOOL LCViewIsHostedScene(UIView *view, NSInteger depth) {
    if (!view || depth > 6) return NO;
    NSString *cls = NSStringFromClass(view.class);
    if ([cls containsString:@"SceneHosting"] || [cls containsString:@"_UIScene"] ||
        [cls containsString:@"RemoteView"]) return YES;
    id delegate = nil;
    @try { delegate = [view valueForKey:@"_viewDelegate"]; } @catch (__unused NSException *e) {}
    if (delegate && [NSStringFromClass([delegate class]) containsString:@"SceneHosting"]) return YES;
    @try {
        if ([view valueForKey:@"_scenePresenter"]) return YES;
    } @catch (__unused NSException *e) {}
    for (UIView *sub in view.subviews) {
        if (LCViewIsHostedScene(sub, depth + 1)) return YES;
    }
    return NO;
}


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

- (void)notifyAutoPiPState {
    [[NSNotificationCenter defaultCenter] postNotificationName:@"LCAutoPiPStateChanged" object:nil];
}

- (BOOL)isAutoPiPActive {
    return self.autoPipMode && self.pipController.isPictureInPictureActive;
}

- (NSString *)autoPiPDiagnostics {
    NSMutableString *text = [NSMutableString string];
    // mac19: active 报 controller 真值 + autoMode/pending 过渡态分开，
    // 窗已出 active 还在过渡时不再误报失败。
    CFTimeInterval lastPTS = MAX(self.hostMirrorLastGoodPTS, self.guestLastFramePTS);
    double frameAge = lastPTS > 0 ? (double)(CACurrentMediaTime() - lastPTS) : -1;
    BOOL staleNow = self.pipController.isPictureInPictureActive && frameAge > 1.0;
    NSString *stateNow = staleNow ? @"stale" :
        (self.pipController.isPictureInPictureActive && frameAge >= 0) ? @"frame_updated" :
        self.pipController.isPictureInPictureActive ? @"started" :
        (self.autoPendingStart || self.autoTransitionStarted) ? @"accepted" :
        self.autoLastError.length ? @"failed" : @"idle";
    [text appendFormat:@"supported=%d armed=%d active=%d autoActive=%d autoMode=%d pending=%d state=%@ possible=%d windows=%lu frameSeq=%lu guestSeq=%lu frameAge=%.2f stale=%d\n",
        [AVPictureInPictureController isPictureInPictureSupported],
        self.autoArmed,
        self.pipController.isPictureInPictureActive,
        [self isAutoPiPActive],
        self.autoPipMode,
        self.autoPendingStart,
        stateNow,
        self.pipController.isPictureInPicturePossible,
        (unsigned long)self.autoItems.count,
        (unsigned long)self.hostMirrorFrameCount,
        (unsigned long)self.guestFrameSeq,
        frameAge,
        staleNow];
    if (self.autoLastError.length) {
        [text appendFormat:@"lastError=%@\n", self.autoLastError];
    }
    [text appendString:@"--- log ---\n"];
    @synchronized (LCPiPDiagLines()) {
        NSArray *lines = [LCPiPDiagLines() copy];
        NSUInteger start = lines.count > 24 ? lines.count - 24 : 0;
        for (NSUInteger i = start; i < lines.count; i++) {
            NSString *line = lines[i];
            if ([line containsString:@"mic "] || [line containsString:@"beauty"] ||
                [line containsString:@"AVAudioSession"]) continue;
            [text appendFormat:@"%@\n", line];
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
    // REV3 B: init 不再无条件踩成 Playback（会降级录音需求），走仲裁。
    [self applyAudioSessionMicDemand:LCMicHostRelayOrProbeOn() pipActive:NO];
    self.autoBackgroundTask = UIBackgroundTaskInvalid;
    self.autoFrameCache = [NSMutableDictionary dictionary];
    self.autoMirrorStamps = [NSMutableDictionary dictionary];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleLiveFrame:) name:@"LCLivePlugInFrame" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleLiveFrameError:) name:@"LCLivePlugInFrameError" object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleDidEnterBackground) name:UIApplicationDidEnterBackgroundNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleWillResignActive) name:UIApplicationWillResignActiveNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleMemoryWarning) name:UIApplicationDidReceiveMemoryWarningNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleProtectedDataUnavailable) name:UIApplicationProtectedDataWillBecomeUnavailable object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleProtectedDataAvailable) name:UIApplicationProtectedDataDidBecomeAvailable object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleWillEnterForeground) name:UIApplicationWillEnterForegroundNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleDidBecomeActive:) name:UIApplicationDidBecomeActiveNotification object:nil];
    self.threeFingerEnabled = YES; // 默认启用，禁用通知到才关（见属性注释）
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleThreeFingerEnabledNotification:) name:@"LCPiPThreeFingerEnabled" object:nil];
    LCMicHostStartPolling();
    // 三指上滑入口：init 时窗口可能还没建好，didBecomeActive 时再补装一次。
    dispatch_async(dispatch_get_main_queue(), ^{ [self installThreeFingerSwipeUp]; });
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

- (void)applyAudioSessionMicDemand:(BOOL)micDemand pipActive:(BOOL)pipActive {
    LCMicPipActiveFlag = pipActive;
    LCApplyAudioSessionArbitration(micDemand, pipActive);
}

- (void)configurePiPAudioSession {
    // REV3 B: PiP 音频走仲裁——有录音需求保持 PlayAndRecord，
    // 无需求才 Playback（旧版无条件 Playback 把录音降级）。
    [self applyAudioSessionMicDemand:LCMicHostRelayOrProbeOn() pipActive:YES];
}

// REV3 C: 远程 /pip 请求入口，拒绝原因如实返回（nil=已接受）。
- (NSString *)requestStartAutoPiP {
    if (![AVPictureInPictureController isPictureInPictureSupported]) {
        self.autoLastError = @"PiP unsupported on this device";
        return self.autoLastError;
    }
    if ([UIApplication sharedApplication].applicationState != UIApplicationStateActive) {
        self.autoLastError = @"app not active (no background auto-start)";
        return self.autoLastError;
    }
    if (self.pipController.isPictureInPictureActive && self.autoPipMode) {
        return @"auto PiP already active";
    }
    if (self.pipController.isPictureInPictureActive && !self.autoPipMode) {
        self.autoLastError = @"single-app PiP owns the session";
        return self.autoLastError;
    }
    if (![self lcKeyWindow]) {
        self.autoLastError = @"no key window yet";
        return self.autoLastError;
    }
    if (![self autoHostView]) {
        self.autoLastError = @"windowHostingView unavailable";
        return self.autoLastError;
    }
    [self startAutoPiP];
    // startAutoPiP 内部 1s 防抖/arm 失败都记 autoLastError 或日志；
    // 已 arm/pending/active 才算 accepted。
    if (self.autoPipMode || self.autoPendingStart ||
        self.pipController.isPictureInPictureActive) {
        return nil;
    }
    return self.autoLastError.length ? self.autoLastError
                                     : @"start not accepted (debounced or arm failed, see /log)";
}

- (NSString *)requestStopPiP {
    if (!self.pipController && !self.autoPipMode) {
        return @"PiP not active";
    }
    [self stopPiP];
    [self applyAudioSessionMicDemand:LCMicHostRelayOrProbeOn() pipActive:NO];
    return nil;
}

// REV3 C/E: PiP 状态区分 + 末帧 PTS/帧龄/序号。
- (NSDictionary *)autoPiPStatusInfo {
    CFTimeInterval now = CACurrentMediaTime();
    BOOL active = self.pipController.isPictureInPictureActive;
    CFTimeInterval lastPTS = MAX(self.hostMirrorLastGoodPTS, self.guestLastFramePTS);
    double frameAge = lastPTS > 0 ? (double)(now - lastPTS) : -1;
    BOOL visible = active && self.autoContainer &&
        self.autoContainer.bounds.size.width >= 2 &&
        self.pipVideoCallViewController.view.bounds.size.width >= 2;
    NSString *state;
    if (active && frameAge >= 0 && frameAge > 1.0) state = @"stale";
    else if (active && frameAge >= 0) state = @"frame_updated";
    else if (visible) state = @"visible";
    else if (active) state = @"started";
    else if (self.autoPendingStart || self.autoTransitionStarted) state = @"accepted";
    else if (self.autoLastError.length) state = @"failed";
    else state = @"idle";
    return @{
        @"state": state,
        @"isAutoPiPActive": @([self isAutoPiPActive]),
        @"isPiPActive": @(active),
        @"autoPipMode": @(self.autoPipMode),
        @"pendingStart": @(self.autoPendingStart),
        @"transitionStarted": @(self.autoTransitionStarted),
        @"possible": @(self.pipController.isPictureInPicturePossible),
        @"supported": @([AVPictureInPictureController isPictureInPictureSupported]),
        @"windows": @(self.autoItems.count),
        @"hostFrameSeq": @(self.hostMirrorFrameCount),
        @"hostAttemptSeq": @(self.hostMirrorAttemptSeq),
        @"guestFrameSeq": @(self.guestFrameSeq),
        @"lastFramePTS": @(lastPTS),
        @"hostLastGoodPTS": @(self.hostMirrorLastGoodPTS),
        @"guestLastFramePTS": @(self.guestLastFramePTS),
        @"frameAge": @(frameAge),
        @"stale": @(active && frameAge > 1.0),
        @"lastError": self.autoLastError ?: @"",
        @"diagnostics": [self autoPiPDiagnostics] ?: @"",
    };
}

// REV3 B/C: 客体镜像帧缓存导出（/screenshot 合成复用，rect 为宿主坐标）。
- (NSArray<NSDictionary *> *)guestMirrorFrames {
    NSMutableArray<NSDictionary *> *frames = [NSMutableArray array];
    CFTimeInterval now = CACurrentMediaTime();
    for (LCPiPWindowItem *item in self.autoItems) {
        UIImage *image = item.imageView.image;
        if (!image) continue;
        [frames addObject:@{
            @"image": image,
            @"rect": [NSValue valueWithCGRect:item.imageView.frame],
            @"hidden": @(item.imageView.hidden),
            @"pts": @(item.lastFramePTS),
            @"age": @(item.lastFramePTS > 0 ? (double)(now - item.lastFramePTS) : -1),
            @"seq": @(item.frameSeq),
            @"bundleId": item.frameBundleId ?: (item.decorated.appSceneVC.bundleId ?: @""),
            @"pid": @(item.decorated.appSceneVC.pid),
            @"title": item.decorated.title ?: @"",
        }];
    }
    return frames;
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
// mac33 live 直显标志: 客体 live view 已挂 PiP 容器直显时, 宿主合成
// 截帧与客体 JPEG 推流都是重复路(后台被杀调查: 双路截帧加重 jetsam)。
// 置位后客体 JPEG 降 1fps 心跳、宿主跳过合成截帧与 JPEG 解码;
// detach/关 PiP 清除, arm 前也清防上轮残留误降频。
- (BOOL)lcLiveDirectActive {
    // mac40 实时回归根:live直显把真视频层隐藏,普通视图后台被系统冻住,
    // 画中画只剩末帧(stale实锤)。系统只认sample layer实时,故永不走
    // liveDirect跳帧路:宿主合成+客体JPEG全速喂真视频层。
    return NO;
}
- (void)lcSetLiveDirectFlag:(BOOL)on {
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    if ([defaults boolForKey:@"LCMirrorLiveDirect"] == on) return;
    [defaults setBool:on forKey:@"LCMirrorLiveDirect"];
    [defaults synchronize];
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR("com.kdt.livecontainer.mirror"), NULL, NULL, YES);
    LCPiPLog(@"mirror liveDirect=%d (guest jpeg %@, host capture %@)",
             on, on ? @"1fps" : @"full", on ? @"skipped" : @"on");
}

- (void)broadcastMirrorState:(BOOL)enabled {
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    [self lcSetLiveDirectFlag:NO]; // mac41 开也清残留,客体别降1fps
    BOOL keepAlive = !enabled && LCKeepAliveEnabledHost();
    // 保命开时关 PiP 不断链：LCMirrorOn 保持、Active 关，客体自动降 1fps 心跳续期。
    [defaults setBool:(enabled || keepAlive) forKey:@"LCMirrorOn"];
    [defaults setBool:enabled forKey:@"LCMirrorSession"];
    if (!enabled) [defaults setBool:NO forKey:@"LCMirrorActive"];
    [defaults setBool:![UIApplication sharedApplication].protectedDataAvailable forKey:@"LCMirrorLowPower"];
    [defaults synchronize];
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR("com.kdt.livecontainer.mirror"), NULL, NULL, YES);
    LCPiPLog(@"mirror broadcast=%d keepAlive=%d", enabled, keepAlive);
}

- (void)logKeepAliveDiag:(NSString *)event {
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    // guestPids 枚举 decorated 客窗，不依赖 autoItems（关 PiP 后 autoItems=nil，
    // 旧日志 guestPids=- 是假空，PaJiPaJi 被杀也看不出谁在）。pid:running 标注存活。
    NSMutableString *pids = [NSMutableString string];
    NSMutableSet<NSNumber *> *seen = [NSMutableSet set];
    NSArray<DecoratedAppSceneViewController *> *windows = [self decoratedWindowsInHost];
    for (DecoratedAppSceneViewController *decorated in windows) {
        AppSceneViewController *svc = decorated.appSceneVC;
        if (!svc || [seen containsObject:@(svc.pid)]) continue;
        [seen addObject:@(svc.pid)];
        [pids appendFormat:@"%d:%d,", svc.pid, svc.isAppRunning];
    }
    // suite 核对：宿主 lcSharedDefaults 与客体 LCSharedDefaultsCached 同为
    // initWithSuiteName:LCSharedUtils.appGroupID；两边各打实际 suite 名，
    // guestDiagPid=0 时先看 suite 是否一致（扩展侧 group 解析可能选错 store）。
    LCPiPLog(@"keepalive %@ hostPid=%d hostMB=%.0f guestPids=%@ guestWindows=%lu guestDiagPid=%ld guestMB=%.0f guestEvent=%@ suite=%@ guestSuite=%@ guestHostConn=%@ guestTimer=%@ lowPower=%d mirrorOn=%d active=%d",
             event, getpid(), LCHostFootprintMB(), pids.length ? pids : @"-",
             (unsigned long)windows.count,
             (long)[defaults integerForKey:@"LCKeepAliveGuestPID"],
             [defaults doubleForKey:@"LCKeepAliveGuestFootprintMB"],
             [defaults stringForKey:@"LCKeepAliveDiagEvent"] ?: @"-",
             LCSharedUtils.appGroupID ?: @"-",
             [defaults stringForKey:@"LCKeepAliveGuestSuite"] ?: @"-",
             [defaults objectForKey:@"LCKeepAliveGuestHostConnection"] ?: @"-",
             [defaults objectForKey:@"LCKeepAliveGuestTimerStarted"] ?: @"-",
             [defaults boolForKey:@"LCMirrorLowPower"],
             [defaults boolForKey:@"LCMirrorOn"], [defaults boolForKey:@"LCMirrorActive"]);
    // scene/foreground 状态行（mac12）：fg/deact/pin/ignore 一眼定层。
    NSMutableSet<NSNumber *> *seenScene = [NSMutableSet set];
    for (DecoratedAppSceneViewController *decorated in windows) {
        AppSceneViewController *svc = decorated.appSceneVC;
        if (!svc || [seenScene containsObject:@(svc.pid)]) continue;
        [seenScene addObject:@(svc.pid)];
        LCPiPLog(@"scene state %@ %@", event, [svc lcSceneDiag]);
    }
}

// mac12 客体真运行：宿主 resign/background/foreground/PiP tick 时把所有
// 客体 scene 重钉前台。只写需要写的（assert 内部查 fg/deact），不刷屏。
- (void)assertAllGuestsForeground:(NSString *)reason {
    // mac33 前台钉只钉可见/PiP 客体: 最小化/隐藏客体放后台自释放缓存,
    // 全钉使多客体 footprint 只涨更招 jetsam(后台被杀调查能动项③)。
    // lcAssert 内部还有同口径门控(scene diff 直达路径也挡)。
    for (DecoratedAppSceneViewController *decorated in [self decoratedWindowsInHost]) {
        BOOL attached = NO;
        for (NSDictionary *entry in self.autoAttachedViews) {
            if (entry[@"view"] == decorated.appSceneVC.contentView) { attached = YES; break; }
        }
        // mac45 PiP槽内客体(JPEG模式content未搬)也算attached照钉,
        // 旧版hidden+未搬=不钉,PaJiPaJi启动加载被后台掐断卡绿P
        if (!attached && self.pipController.isPictureInPictureActive) {
            for (LCPiPWindowItem *item in self.autoItems) {
                if (item.decorated == decorated) { attached = YES; break; }
            }
        }
        if (!attached && (decorated.view.hidden || decorated.view.alpha < 0.05)) continue;
        [decorated.appSceneVC lcAssertForegroundPinned:reason];
    }
    if (self.displayingVC) [self.displayingVC lcAssertForegroundPinned:reason];
}

- (void)broadcastMirrorActive:(BOOL)active {
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    [defaults setBool:active forKey:@"LCMirrorActive"];
    [defaults synchronize];
    [self broadcastMirrorState:YES];
}


// 跟随方向口径：有效内容矩形 = 可见客窗在宿主坐标里的并集。
// 单窗/主窗时就是主窗矩形（方向以主窗为准）；多窗时并集整体比例。
// 这样窗口化客窗不被整屏宿主的竖屏比例拖成细条，横屏客窗自然报横宽。
- (CGRect)autoEffectiveContentRectFromHost {
    UIView *host = [self autoHostView];
    CGRect unionRect = CGRectNull;
    if (host) {
        for (UIView *view in host.subviews) {
            DecoratedAppSceneViewController *decorated = [self decoratedForWindowView:view];
            if (!decorated || view.hidden || view.alpha < 0.05) continue;
            CGRect rect = view.frame;
            if (rect.size.width < 2 || rect.size.height < 2) continue;
            unionRect = CGRectIsNull(unionRect) ? rect : CGRectUnion(unionRect, rect);
        }
    }
    if (CGRectIsNull(unionRect) || unionRect.size.width < 2 || unionRect.size.height < 2) {
        CGSize hostSize = host ? host.bounds.size : UIScreen.mainScreen.bounds.size;
        unionRect = CGRectMake(0, 0, hostSize.width, hostSize.height);
    }
    return unionRect;
}

// PiP 开着时从已挂 live view 反推内容矩形：客 App 转横屏播视频时
// contentView bounds/位置会变，这里读实际视觉矩形（bounds x 自身缩放）。
- (CGRect)autoEffectiveContentRectFromAttached {
    CGRect unionRect = CGRectNull;
    for (NSDictionary *entry in self.autoAttachedViews) {
        UIView *content = entry[@"view"];
        if (!content || content.superview != self.autoContainer) continue;
        CGSize boundsSize = content.bounds.size;
        if (boundsSize.width < 2 || boundsSize.height < 2) continue;
        CGFloat sx = fabs(content.transform.a);
        CGFloat sy = fabs(content.transform.d);
        if (sx < 0.01) sx = fabs(content.layer.sublayerTransform.m11);
        if (sy < 0.01) sy = fabs(content.layer.sublayerTransform.m22);
        if (sx < 0.01) sx = 1.0;
        if (sy < 0.01) sy = sx;
        CGSize visual = CGSizeMake(boundsSize.width * sx, boundsSize.height * sy);
        CGPoint anchor = content.layer.anchorPoint;
        CGRect rect = CGRectMake(content.layer.position.x - visual.width * anchor.x,
                                 content.layer.position.y - visual.height * anchor.y,
                                 visual.width, visual.height);
        unionRect = CGRectIsNull(unionRect) ? rect : CGRectUnion(unionRect, rect);
    }
    return unionRect;
}

// 整容器 PiP：内容矩形 = 整个容器（宿主尺寸），preferred 比例 = 宿主窗口比例，
// 铺满无黑边。宿主旋转/尺寸变了才动态改报（阈值 8% 防抖）。
// 客窗比例/档位/杠杆不再决定开窗比例；锁定捏大仍可临时覆盖（见下）。
- (void)refreshAutoPiPOrientationIfNeeded:(NSString *)reason force:(BOOL)force {
    if (!self.autoPipMode || !self.pipVideoCallViewController) return;
    // mac28 preferred 冻结：PiP 已开后绝不再改 preferredContentSize，
    // tick/方向/画布刷新只缩放容器。preferredSet 涨到 230 是闪小根。
    // mac30 再收紧: 整容器模式 arm 时设的那一次就是唯一一次, 开窗前
    // start/willStart/画布刷新也不许再设（同值设也算动系统判定）。
    if (self.pipController.isPictureInPictureActive ||
        self.autoPreferredSetCount >= 1) {
        [self applyAutoContainerScale];
        LCPiPLog(@"orientation(%@): preferred frozen want=%.0fx%.0f got=%.0fx%.0f preferredSet=%ld",
                 reason,
                 self.pipVideoCallViewController.preferredContentSize.width,
                 self.pipVideoCallViewController.preferredContentSize.height,
                 self.pipVideoCallViewController.view.bounds.size.width,
                 self.pipVideoCallViewController.view.bounds.size.height,
                 (long)self.autoPreferredSetCount);
        return;
    }
    CGRect rect = self.autoContainer ? self.autoContainer.bounds : CGRectZero;
    if (rect.size.width < 2 || rect.size.height < 2) {
        rect = [self lcKeyWindow].bounds;
    }
    if (rect.size.width < 2 || rect.size.height < 2) return;
    CGFloat aspect = rect.size.width / rect.size.height;
    BOOL changed = self.autoReportedAspect < 0.01 ||
        fabs(aspect - self.autoReportedAspect) / self.autoReportedAspect > 0.08;
    self.autoContentRect = rect;
    CGSize want = LCPiPHostPreferredSize([self lcKeyWindow].bounds.size);
    // 锁定捏大保持：锁定 want 生效期间 tick/方向刷新不许把它改回滑杆值。
    if (LCPiPLockPinchEnabled() && self.lockWantSize.width >= 2 && self.lockWantSize.height >= 2) {
        want = self.lockWantSize;
    }
    // 实时调比例：tick 轮询宽/高滑杆存值，want 变了就动态改报，
    // 试系统窗口跟不跟变（设置页与 PiP 同时可见时拖滑杆）。
    CGSize currentPreferred = self.pipVideoCallViewController.preferredContentSize;
    BOOL wantChanged = fabs(currentPreferred.width - want.width) > 2.0 ||
                       fabs(currentPreferred.height - want.height) > 2.0;
    if (!force && !changed && !wantChanged) { [self applyAutoContainerScale]; return; }
    self.autoReportedAspect = aspect;
    // A/B 第一步（2026-12-20）：preferred 同值只设一次。旧版开窗前只设 1 次
    // 得 192x418，现版 arm+refresh(arm)+refresh(start) 同值设 3 次得 167x363。
    // 方向/比例真变化时 want 不同，仍动态改报（跟随方向保留）。
    CGSize current = self.pipVideoCallViewController.preferredContentSize;
    BOOL sameValue = fabs(current.width - want.width) < 1.0 &&
                     fabs(current.height - want.height) < 1.0;
    if (sameValue) {
        self.autoPreferredSkippedCount++;
    } else {
        self.pipVideoCallViewController.preferredContentSize = want;
        self.autoPreferredSetCount++;
    }
    [self applyAutoContainerScale];
    LCPiPLog(@"orientation(%@): %@ rect=%.0fx%.0f aspect=%.3f large=%d tier=%ld wh=%.2fx%.2f ratio=%.3f zoomX=%.2f zoomY=%.2f auto=%d want=%.0fx%.0f got=%.0fx%.0f preferredSet=%ld preferredSkippedSame=%ld",
             reason, LCPiPOrientationName(rect.size), rect.size.width, rect.size.height, aspect,
             LCLargeWindowEnabled(), (long)LCPiPAspectTier(), LCPiPWindowWSetting(), LCPiPWindowHSetting(), (double)LCPiPWindowAspect(), LCPiPZoomXSetting(), LCPiPZoomYSetting(), LCPiPZoomAutoEnabled(), want.width, want.height,
             self.pipVideoCallViewController.view.bounds.size.width,
             self.pipVideoCallViewController.view.bounds.size.height,
             (long)self.autoPreferredSetCount, (long)self.autoPreferredSkippedCount);
}

- (void)handleAutoPiPTapToRestore:(UITapGestureRecognizer *)recognizer {
    if (!self.autoPipMode || !self.pipController.isPictureInPictureActive) return;
    // 只认单指短点：双指捏缩放不触发返回，捏完单指点仍可返回。
    if (recognizer.numberOfTouches > 1) return;
    LCPiPLog(@"tap on PiP content: restore + stop (user action, touches=%lu)",
             (unsigned long)recognizer.numberOfTouches);
    [self.pipController stopPictureInPicture];
}

#pragma mark - 三指上滑开 PiP
// 已有入口是 startAutoPiP（dock/设置页同款，内部 arm+手动 start，
// 自带 1s 防抖与单 App PiP 占用保护），这里只在本文件内加手势接通它。
// 手势挂 keyWindow：容器主界面和客窗区域三指上滑都能触发；
// cancelsTouchesInView=NO + 同时识别，不抢宿主/客体的正常手势。
// 与应用列表三指下滑（面容识别）方向相反，不冲突。
- (void)handleDidBecomeActive:(NSNotification *)notification {
    [self installThreeFingerSwipeUp];
    // mac24 三指上滑重试：面容/失活时 abort 的手动开启，
    // 回前台 5 秒内自动重试，不用再滑半天。
    if (self.pendingManualStartAt > 0 &&
        CACurrentMediaTime() - self.pendingManualStartAt < 5.0 &&
        !self.pipController.isPictureInPictureActive) {
        self.pendingManualStartAt = 0;
        self.autoLastStartRequest = 0;
        LCPiPLog(@"three-finger pending start retry on becomeActive");
        [self startAutoPiP];
    }
    // REV3 A7: PiP 非 active 时清 shouldIgnoreSceneUpdates（后台返回
    // 卡死对账），并按当前录音需求/PiP 状态重断言音频仲裁。
    if (!self.pipController.isPictureInPictureActive) {
        for (DecoratedAppSceneViewController *decorated in [self decoratedWindowsInHost]) {
            decorated.appSceneVC.shouldIgnoreSceneUpdates = NO;
            // 窗口自身已监听 didBecomeActive 做对账，这里不重复调。
        }
        if (self.displayingVC) {
            self.displayingVC.shouldIgnoreSceneUpdates = NO;
        }
        [self applyAudioSessionMicDemand:LCMicHostRelayOrProbeOn() pipActive:NO];
    }
}

// mac20 三指门控通知：userInfo[@"enabled"] 或 object 为 NSNumber；
// 无载荷按启用处理（另一路切回应用页可只发通知名）。禁用即摘识别
// (enabled=NO) + shouldBegin 双门，设置页不被三指抢触摸。
- (void)handleThreeFingerEnabledNotification:(NSNotification *)notification {
    id value = notification.userInfo[@"enabled"] ?: notification.object;
    BOOL enabled = [value isKindOfClass:NSNumber.class]
        ? [value boolValue] : YES;
    if (enabled == self.threeFingerEnabled &&
        self.threeFingerSwipeUp.enabled == enabled) return;
    self.threeFingerEnabled = enabled;
    for (UIPanGestureRecognizer *pan in self.threeFingerRecognizers) {
        pan.enabled = enabled;
    }
    self.threeFingerFired = NO;
    self.threeFingerDownFired = NO;
    LCPiPLog(@"three-finger gate enabled=%d (LCPiPThreeFingerEnabled)", enabled);
}

// mac30 三指全屏根因: 旧版只挂 keyWindow 一个 pan, simultaneous=NO。
// 客窗区（上/中部）触摸命中 scene 托管 contentView 后被客体 scene
// 接管/客窗拖动与滚动手势先赢, window 上的 pan 被 fail, 只有底部
// 桌面区（无客窗覆盖）能触发——真机"只有底部三分之一有效"对上。
// 修法: 同 handler 识别器挂满 window + 宿主层 + 每客窗 + 客体
// contentView（触摸落在哪层哪层认）, simultaneous=YES 不与客体/
// 滚动手势互斥 fail, shouldReceiveTouch 全收, 不等任何手势 fail。
// 防误触不变: 严格 3 指 + 累计位移 10pt + 纵向占优才触发。
- (UIPanGestureRecognizer *)makeThreeFingerRecognizer {
    UIPanGestureRecognizer *swipe = [[UIPanGestureRecognizer alloc]
        initWithTarget:self action:@selector(handleThreeFingerPan:)];
    swipe.name = @"LCThreeFinger";
    swipe.minimumNumberOfTouches = 3;
    swipe.maximumNumberOfTouches = 3;
    swipe.cancelsTouchesInView = YES;
    swipe.delaysTouchesBegan = NO;
    swipe.delaysTouchesEnded = NO;
    swipe.delegate = self;
    swipe.enabled = self.threeFingerEnabled;
    return swipe;
}

- (void)installThreeFingerSwipeUp {
    UIWindow *window = [self lcKeyWindow];
    if (!window) return;
    if (!self.threeFingerRecognizers) {
        self.threeFingerRecognizers = [NSMutableArray array];
    }
    // 清掉旧单识别器与已脱离层级的识别器（客窗关闭/content 被搬进 PiP）。
    for (UIGestureRecognizer *old in [window.gestureRecognizers copy]) {
        if (([old.name isEqualToString:@"LCThreeFingerUp"] ||
             [old.name isEqualToString:@"LCThreeFingerDown"]) &&
            ![self.threeFingerRecognizers containsObject:(id)old]) {
            [window removeGestureRecognizer:old];
        }
    }
    NSMutableArray<UIPanGestureRecognizer *> *alive = [NSMutableArray array];
    for (UIPanGestureRecognizer *pan in self.threeFingerRecognizers) {
        if (pan.view && pan.view.window == window) [alive addObject:pan];
        else [pan.view removeGestureRecognizer:pan];
    }
    self.threeFingerRecognizers = alive;

    NSMutableArray<UIView *> *targets = [NSMutableArray arrayWithObject:window];
    UIView *host = [self autoHostView];
    if (host && host.window == window) [targets addObject:host];
    for (DecoratedAppSceneViewController *decorated in [self decoratedWindowsInHost]) {
        if (decorated.view.window == window) [targets addObject:decorated.view];
        UIView *content = decorated.appSceneVC.contentView;
        if (content && content.window == window) [targets addObject:content];
    }
    NSInteger added = 0;
    for (UIView *target in targets) {
        BOOL has = NO;
        for (UIPanGestureRecognizer *pan in self.threeFingerRecognizers) {
            if (pan.view == target) { has = YES; break; }
        }
        if (has) continue;
        UIPanGestureRecognizer *pan = [self makeThreeFingerRecognizer];
        [target addGestureRecognizer:pan];
        [self.threeFingerRecognizers addObject:pan];
        added++;
    }
    self.threeFingerSwipeUp = self.threeFingerRecognizers.firstObject;
    self.threeFingerSwipeDown = self.threeFingerSwipeUp;
    self.threeFingerWindow = window;
    // mac40 掐刷屏:旧版每秒给新视图装+打日志669行;日志60秒至多一行。
    static CFTimeInterval lastThreeFingerLogAt = 0;
    if (added > 0 && CACurrentMediaTime() - lastThreeFingerLogAt > 60.0) {
        lastThreeFingerLogAt = CACurrentMediaTime();
        LCPiPLog(@"three-finger pan installed full-screen: window %.0fx%.0f recognizers=%lu added=%ld enabled=%d",
                 window.bounds.size.width, window.bounds.size.height,
                 (unsigned long)self.threeFingerRecognizers.count, (long)added,
                 self.threeFingerEnabled);
    }
    [self ensureThreeFingerWatchLoop];
}

// 客窗随时开/关, 只在 didBecomeActive 补装不够。新客窗 1 秒内补上
// 识别器; 后台不跑（回前台 handleWillEnterForeground 重新 ensure）。
- (void)ensureThreeFingerWatchLoop {
    if (self.threeFingerWatchRunning) return;
    self.threeFingerWatchRunning = YES;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        PiPManager *strongSelf = weakSelf;
        if (!strongSelf) return;
        strongSelf.threeFingerWatchRunning = NO;
        if ([UIApplication sharedApplication].applicationState !=
            UIApplicationStateActive) return;
        [strongSelf installThreeFingerSwipeUp];
    });
}

- (void)handleThreeFingerPan:(UIPanGestureRecognizer *)recognizer {
    if (!self.threeFingerEnabled) return;
    CFTimeInterval now = CACurrentMediaTime();
    if (recognizer.state == UIGestureRecognizerStateBegan) {
        static CFTimeInterval lastTFDiagAt = 0; // mac44 三指命中诊断:全屏归谁一眼看
        if (now - lastTFDiagAt > 5.0) { lastTFDiagAt = now;
            LCPiPLog(@"three-finger began view=%@ touches=%lu", NSStringFromClass(recognizer.view.class), (unsigned long)recognizer.numberOfTouches); }
        // 多层识别器同触摸会先后 Began, 刚触发过的不许重置 fired 去重。
        if (now - self.threeFingerLastFireAt > 0.8) {
            self.threeFingerFired = NO;
            self.threeFingerDownFired = NO;
        }
    }
    if (recognizer.state != UIGestureRecognizerStateChanged &&
        recognizer.state != UIGestureRecognizerStateEnded) return;
    if (now - self.threeFingerLastFireAt < 0.8) return; // 多层同触摸去重
    CGPoint t = [recognizer translationInView:recognizer.view];
    if (fabs(t.y) < fabs(t.x) * 0.5) return; // 纵向占优防误触, 保留
    if (t.y <= -10 && !self.threeFingerFired) { // 阈值10pt, 保留
        self.threeFingerFired = YES;
        self.threeFingerLastFireAt = now;
        if (self.pipController.isPictureInPictureActive) {
            LCPiPLog(@"three-finger swipe-up ignored: PiP already active");
            return;
        }
        LCPiPLog(@"three-finger swipe-up: startAutoPiP (view=%@)",
                 NSStringFromClass(recognizer.view.class));
        [self startAutoPiP];
    } else if (t.y >= 10 && !self.threeFingerDownFired) {
        self.threeFingerDownFired = YES;
        self.threeFingerLastFireAt = now;
        LCPiPLog(@"three-finger swipe-down: hidden apps Face ID (view=%@)",
                 NSStringFromClass(recognizer.view.class));
        [[NSNotificationCenter defaultCenter]
            postNotificationName:@"LCHiddenAppsFaceIDRequest" object:nil];
    }
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    // mac30: 必须同时识别。旧 NO 让客窗拖动/滚动先赢、三指被 fail,
    // 是上/中部滑不动的主因。3 指严格限定, 同时识别不误伤 1/2 指操作。
    return YES;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldRequireFailureOfGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    return NO; // 三指不等任何手势先 fail
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    return NO;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
       shouldReceiveTouch:(UITouch *)touch {
    return self.threeFingerEnabled; // 全屏任意位置都收, 无区域过滤
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if (!self.threeFingerEnabled) {
        CFTimeInterval now = CACurrentMediaTime();
        if (now - self.threeFingerDisabledLogAt > 5.0) {
            self.threeFingerDisabledLogAt = now;
            LCPiPLog(@"three-finger gate: disabled, touch left to current page");
        }
        return NO;
    }
    return YES;
}

- (void)resetLockPinchState {
    self.lockBaselineSize = CGSizeZero;
    self.lockPeakSize = CGSizeZero;
    self.lockLastGotSize = CGSizeZero;
    self.lockWantSize = CGSizeZero;
    self.lockArmed = NO;
    self.lockFallbackPolls = 0;
    self.lockAttempts = 0;
    self.lockLastAttemptAt = 0;
    self.lockStableSince = 0;
    self.leverAnchorW = 0;
    self.leverAnchorH = 0;
    self.lockLastPollLogAt = 0;
    self.lockLastPollLogArea = 0;
    self.lockLastSyncArea = 0;
    self.lockLastSyncAt = 0;
}

// 锁定捏大实验轮询（captureAutoPiPFrames 15fps 调用）：
// got = PiP 内容 VC bounds（系统实际窗口）。baseline 只取开窗首次稳定值，
// 不再上调（2026-12-24：上调分支会把捏大途中的稳定值吞成新 baseline，
// leverSync 永远等不到 armed，日志只有 baseline/armed 无 lever sync）。
// got 面积超过 baseline 3% 即 armed 且连续 leverSync，不等 armed 门槛；
// 回落到 peak 面积 92% 以下
// 首帧判定松手弹回，立刻按 peak 比例重报 preferred（长边 1099）并保持。
// 系统不跟时 1s 后微调 want 重报，最多 3 次，之后只记日志不死循环。

// 杠杆实时同步（2026-12-23 爸爸想法）：捏大过程中不等松手，tick 实时把实际
// 窗口宽高按 baseline 比例写回宽/高杠杆存值（设置页 @AppStorage 跟随），
// 同时按峰值比例实时重报 preferred。松手后杠杆值保持，下次开窗按杠杆比例。
// 诚实边界：preferred 只定比例，440x481 与 332x363 同比例 0.915，
// 杠杆数值变大不等于系统给绝对尺寸，真机看 got 是否停在峰值。
- (void)leverSyncPinchPeak:(CGSize)peak got:(CGSize)got {
    if (self.lockBaselineSize.width < 2 || self.lockBaselineSize.height < 2) return;
    // 连续 sync 但同峰值 0.5s 内不重复写/打日志，防 KVO+tick 双路刷爆日志；
    // 峰值一变立刻 sync，捏大跟随不打折。
    CFTimeInterval syncNow = CACurrentMediaTime();
    CGFloat peakArea = peak.width * peak.height;
    if (fabs(peakArea - self.lockLastSyncArea) < 1.0 &&
        syncNow - self.lockLastSyncAt < 0.5) return;
    self.lockLastSyncArea = peakArea;
    self.lockLastSyncAt = syncNow;
    double baseW = self.leverAnchorW > 0.01 ? self.leverAnchorW : LCPiPWindowWSetting();
    double baseH = self.leverAnchorH > 0.01 ? self.leverAnchorH : LCPiPWindowHSetting();
    // 以开窗杠杆为锚按峰值/baseline 等比放大，避免每 tick 复利叠加：
    // 用 lockWantSize 记录已同步峰值面积，同一峰值不重复写。
    // 只按 peak 比例写 wh：比例恒等于 peak 宽高比，量级按面积比放大；
    // 触顶/触底时两轴等比缩放，绝不单轴钳位（旧公式两轴先后顶到 2.50，
    // 比例被钳成 1:1 方窗黑边）。440x481/baseline332x363、锚 1.40x1.53
    // -> wh=1.86x2.03，比例 0.915 不变；再捏大触顶也只等比压回 2.29x2.50。
    double peakAspect = peak.width / peak.height;
    double magnitude = sqrt(baseW * baseH) *
        sqrt((peak.width * peak.height) /
             (self.lockBaselineSize.width * self.lockBaselineSize.height));
    double leverW = magnitude * sqrt(peakAspect);
    double leverH = magnitude / sqrt(peakAspect);
    double leverMax = MAX(leverW, leverH);
    if (leverMax > 2.50) { leverW *= 2.50 / leverMax; leverH *= 2.50 / leverMax; }
    double leverMin = MIN(leverW, leverH);
    if (leverMin < 0.40) { leverW *= 0.40 / leverMin; leverH *= 0.40 / leverMin; }
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    [defaults setDouble:leverW forKey:@"LCPiPWindowW"];
    [defaults setDouble:leverH forKey:@"LCPiPWindowH"];
    CGFloat aspect = peak.width / peak.height;
    CGSize want = aspect >= 1.0 ? CGSizeMake(1099, 1099 / aspect)
                                : CGSizeMake(1099 * aspect, 1099);
    self.lockWantSize = want;
    self.pipVideoCallViewController.preferredContentSize = want;
    self.autoPreferredSetCount++;
    LCPiPLog(@"lever sync peak=%.0fx%.0f wh=%.2fx%.2f want=%.0fx%.0f got=%.0fx%.0f baseline=%.0fx%.0f",
             peak.width, peak.height, leverW, leverH, want.width, want.height,
             got.width, got.height, self.lockBaselineSize.width, self.lockBaselineSize.height);
}

- (void)pollLockPinchSize {
    // mac28 整容器禁用杠杆/锁定捏大改报 preferred（冻结，见 refresh）。
    if (self.autoPipMode) return;
    if (!self.pipController.isPictureInPictureActive) return;
    if (!LCPiPLockPinchEnabled()) {
        if (self.lockWantSize.width >= 2) {
            LCPiPLog(@"lock off: clear lockWant=%.0fx%.0f", self.lockWantSize.width, self.lockWantSize.height);
            [self resetLockPinchState];
        }
        return;
    }
    CGSize got = self.pipVideoCallViewController.view.bounds.size;
    if (got.width < 50 || got.height < 50) return;
    // arm/过渡期 got 是宿主整窗尺寸，不是系统 PiP 窗口，跳过防误记峰值。
    CGSize screen = UIScreen.mainScreen.bounds.size;
    if (got.width >= screen.width - 2 && got.height >= screen.height - 2) return;
    CFTimeInterval now = CACurrentMediaTime();
    CGFloat gotArea = got.width * got.height;
    BOOL stable = fabs(got.width - self.lockLastGotSize.width) < 1.0 &&
                  fabs(got.height - self.lockLastGotSize.height) < 1.0;
    if (!stable) self.lockStableSince = now;
    self.lockLastGotSize = got;

    if (self.lockBaselineSize.width < 2) {
        if (stable && now - self.lockStableSince > 0.5) {
            self.lockBaselineSize = got;
            self.leverAnchorW = LCPiPWindowWSetting();
            self.leverAnchorH = LCPiPWindowHSetting();
            LCPiPLog(@"lock baseline got=%.0fx%.0f wh=%.2fx%.2f", got.width, got.height, self.leverAnchorW, self.leverAnchorH);
        }
        return;
    }
    CGFloat baseArea = self.lockBaselineSize.width * self.lockBaselineSize.height;
    CGFloat peakArea = self.lockPeakSize.width * self.lockPeakSize.height;
    CGFloat areaRatio = baseArea > 0 ? gotArea / baseArea : 0;
    // 采样日志：每秒一条，或面积变化超过 2% 立即一条，捏大过程看得见 got 走法。
    if (now - self.lockLastPollLogAt >= 1.0 ||
        (self.lockLastPollLogArea > 0 &&
         fabs(gotArea - self.lockLastPollLogArea) / self.lockLastPollLogArea > 0.02)) {
        self.lockLastPollLogAt = now;
        self.lockLastPollLogArea = gotArea;
        LCPiPLog(@"lock poll got=%.0fx%.0f areaRatio=%.3f armed=%d baseline=%.0fx%.0f peak=%.0fx%.0f",
                 got.width, got.height, areaRatio, self.lockArmed,
                 self.lockBaselineSize.width, self.lockBaselineSize.height,
                 self.lockPeakSize.width, self.lockPeakSize.height);
    }

    // 门槛降到 3% 且不等 armed：只要 got 大过 baseline 就连续 leverSync，
    // 捏大第一帧起杠杆就跟随，不再被 baseline 上调/armed 门槛吞掉。
    if (gotArea > baseArea * 1.03) {
        if (!self.lockArmed) {
            self.lockArmed = YES;
            LCPiPLog(@"lock armed peak=%.0fx%.0f baseline=%.0fx%.0f got=%.0fx%.0f areaRatio=%.3f",
                     got.width, got.height, self.lockBaselineSize.width, self.lockBaselineSize.height,
                     got.width, got.height, areaRatio);
        }
        if (gotArea > peakArea) {
            self.lockPeakSize = got;
            peakArea = gotArea;
        }
        self.lockFallbackPolls = 0;
        [self leverSyncPinchPeak:self.lockPeakSize got:got];
        return;
    }
    if (!self.lockArmed) return;
    if (gotArea > peakArea) { self.lockPeakSize = got; peakArea = gotArea; }
    if (gotArea >= peakArea * 0.92) { self.lockFallbackPolls = 0; return; }

    // 回落首帧立刻动手重报，不等第二帧，赶在系统弹回固定档前判定。
    self.lockFallbackPolls++;
    if (self.lockFallbackPolls < 1) return;
    if (self.lockAttempts >= 3) {
        if (self.lockAttempts == 3) {
            self.lockAttempts = 4;
            LCPiPLog(@"lock giveup peak=%.0fx%.0f got=%.0fx%.0f want=%.0fx%.0f (system ceiling, not locked)",
                     self.lockPeakSize.width, self.lockPeakSize.height, got.width, got.height,
                     self.lockWantSize.width, self.lockWantSize.height);
        }
        return;
    }
    if (self.lockLastAttemptAt > 0 && now - self.lockLastAttemptAt < 1.0) return;
    self.lockAttempts++;
    self.lockLastAttemptAt = now;
    // 按峰值宽高比重报，长边 1099；重试微调长边逼系统重新判定比例。
    CGFloat peakAspect = self.lockPeakSize.width / self.lockPeakSize.height;
    CGFloat longest = 1099.0 - (self.lockAttempts - 1) * 11.0;
    CGSize want = peakAspect >= 1.0
        ? CGSizeMake(longest, longest / peakAspect)
        : CGSizeMake(longest * peakAspect, longest);
    self.lockWantSize = want;
    self.pipVideoCallViewController.preferredContentSize = want;
    self.autoPreferredSetCount++;
    [self applyAutoContainerScale];
    LCPiPLog(@"lock attempt=%ld peak=%.0fx%.0f got=%.0fx%.0f want=%.0fx%.0f baseline=%.0fx%.0f",
             (long)self.lockAttempts, self.lockPeakSize.width, self.lockPeakSize.height,
             got.width, got.height, want.width, want.height,
             self.lockBaselineSize.width, self.lockBaselineSize.height);
}

- (BOOL)armAutoPiP {
    if (self.autoPipMode && self.pipController) return YES;
    [self lcSetLiveDirectFlag:NO]; // mac33 清上轮残留, attach 成功再置位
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
    // mac16 宽画布：容器扩成 16:9.5，宿主画面原样居中、两侧填信息面板，
    // 内容矩形 = 整画布，fit 进 PiP 窗即铺满（mac15 两侧空白的根治）。
    CGSize canvasSize = LCWideCanvasSize(size);
    CGFloat canvasOffsetX = LCWideCanvasOffsetX(size, canvasSize);
    self.hostMirrorHostSize = size;
    self.hostMirrorCanvasOffsetX = canvasOffsetX;
    self.autoContentRect = CGRectMake(0, 0, canvasSize.width, canvasSize.height);
    self.autoReportedAspect = 0;
    [self resetLockPinchState];

    [self configurePiPAudioSession];

    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, canvasSize.width, canvasSize.height)];
    // mac20: 画布=宿主尺寸无两侧，深色空底删除；系统比例偶有偏差时
    // 露出的边用自适应系统底色，不再深色条。
    container.backgroundColor = UIColor.systemBackgroundColor;
    container.clipsToBounds = YES;
    container.layer.anchorPoint = CGPointMake(0, 0);
    container.layer.position = CGPointMake(0, 0);

    // 层级（下到上）：纯色占位 -> 客体 live view（attach 时加入，右移 offsetX）
    // -> 整容器镜像层。镜像层是宽画布合成帧：中间宿主 keyWindow 实时快照
    // （主屏/设置/客体切换实时可见）+ 两侧时钟/状态/运行 App 面板，
    // 客体区域挖洞，下层客体实时画面透出，不被快照盖住。
    UIView *placeholder = [[UIView alloc] initWithFrame:container.bounds];
    placeholder.backgroundColor = container.backgroundColor;
    placeholder.userInteractionEnabled = NO;
    placeholder.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [container addSubview:placeholder];
    UIImageView *mirrorView = [[UIImageView alloc] initWithFrame:container.bounds];
    mirrorView.contentMode = UIViewContentModeScaleToFill;
    mirrorView.backgroundColor = UIColor.clearColor;
    mirrorView.opaque = NO;
    mirrorView.userInteractionEnabled = NO;
    mirrorView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [container addSubview:mirrorView];
    self.hostMirrorView = mirrorView;
    // REV3 B stale overlay label（独立层，永远在镜像层之上）。
    UILabel *staleLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, 12, 260, 28)];
    staleLabel.backgroundColor = [UIColor colorWithWhite:0 alpha:0.55];
    staleLabel.textColor = UIColor.whiteColor;
    staleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    staleLabel.textAlignment = NSTextAlignmentCenter;
    staleLabel.layer.cornerRadius = 8;
    staleLabel.layer.masksToBounds = YES;
    staleLabel.hidden = YES; // mac28 不进 PiP 窗，帧龄只记日志
    staleLabel.userInteractionEnabled = NO;
    [container addSubview:staleLabel];
    self.staleOverlayLabel = staleLabel;
    // mac20 独立时钟 overlay：tick 直接更新 HH:mm:ss+帧序号，不画进
    // 合成位图，合成帧被空白拒绝时时钟照走，冻帧一眼定层
    // （时钟走帧序号停=截帧路死；都停=tick/主线程死）。
    UILabel *clockLabel = [[UILabel alloc] initWithFrame:
        CGRectMake(MAX(0, canvasSize.width - 150), 12, 138, 24)];
    clockLabel.backgroundColor = [UIColor colorWithWhite:0 alpha:0.45];
    clockLabel.textColor = UIColor.whiteColor;
    clockLabel.font = [UIFont monospacedDigitSystemFontOfSize:12
                                                       weight:UIFontWeightMedium];
    clockLabel.textAlignment = NSTextAlignmentCenter;
    clockLabel.layer.cornerRadius = 8;
    clockLabel.layer.masksToBounds = YES;
    clockLabel.userInteractionEnabled = NO;
    clockLabel.hidden = YES; // mac28 不进 PiP 窗，帧号只记日志
    clockLabel.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    [container addSubview:clockLabel];
    self.clockOverlayLabel = clockLabel;
    self.lastClockSecond = -1;
    self.hostMirrorConsecutiveBlank = 0;
    self.guestSeqAtLastGood = 0;
    self.guestLastFramePTS = 0;
    self.guestFrameSeq = 0;
    self.hostMirrorFrameCount = 0;
    self.hostMirrorSkipCount = 0;
    self.hostMirrorLastCaptureAt = 0;
    self.hostMirrorLastSkipLogAt = 0;
    self.hostMirrorAttemptSeq = 0;
    self.hostMirrorLastGoodImage = nil;
    self.hostMirrorLastGoodPTS = 0;
    LCPiPLog(@"host mirror layer added: canvas=%.0fx%.0f host=%.0fx%.0f offsetX=%.0f wide=%d",
             canvasSize.width, canvasSize.height, size.width, size.height,
             canvasOffsetX, LCWideLayoutEnabled());
    self.autoContainer = container;
    self.autoItems = [NSMutableArray array];
    self.pipVideoCallContentView = container;
    self.autoPiPWindow = window;

    AVPictureInPictureVideoCallViewController *videoCallVC = [AVPictureInPictureVideoCallViewController new];
    // A/B 第一步：这是容器路开窗前唯一一次 preferred 设置，后续 refresh 同值跳过。
    self.autoPreferredSetCount = 1;
    self.autoPreferredSkippedCount = 0;
    if (canvasSize.height >= 2) {
        self.autoReportedAspect = canvasSize.width / canvasSize.height;
    }
    videoCallVC.preferredContentSize = LCPiPHostPreferredSize(window.bounds.size);
    videoCallVC.view.backgroundColor = UIColor.systemBackgroundColor;
    videoCallVC.view.frame = CGRectMake(0, 0, canvasSize.width, canvasSize.height);
    [videoCallVC.view addSubview:container];
    // mac28 真视频层盖在普通容器之上：系统只认这层实时显示，
    // 容器留作客体 live view 挂载/合成源，不再靠它显示。
    LCSampleBufferVideoCallView *sampleView =
        [[LCSampleBufferVideoCallView alloc] initWithFrame:videoCallVC.view.bounds];
    sampleView.autoresizingMask =
        UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [videoCallVC.view addSubview:sampleView];
    self.autoPiPSampleView = sampleView;
    self.autoPiPEnqueueCount = 0;
    self.autoPiPDropCount = 0;
    self.cachedHostImage = nil;
    self.cachedHostImageAt = 0;
    self.lastEnqueuedPTS = 0;
    self.lastEnqueueLogAt = 0;
    self.lastEnqueueLogCount = 0;
    LCPiPLog(@"sample buffer layer armed: gravity=resizeAspect canvas=%.0fx%.0f",
             canvasSize.width, canvasSize.height);
    self.pipVideoCallViewController = videoCallVC;

    AVPictureInPictureControllerContentSource *source = [[AVPictureInPictureControllerContentSource alloc] initWithActiveVideoCallSourceView:host contentViewController:videoCallVC];
    self.pipController = [[AVPictureInPictureController alloc] initWithContentSource:source];
    self.pipController.delegate = self;
    self.pipController.canStartPictureInPictureAutomaticallyFromInline = NO;   // 禁止系统在进后台时自动起画中画，只允许手动开启
    // 无图标点返回（2026-12-20 爸爸喜欢旧版：无左上X/右上返回，点画面返回结束）。
    // 证据：controlsStyle @1 只藏播放控件（快进/暂停/进度），@2 藏全部含关闭/返回
    // （iOS16+，多源实证）。现版恢复 @1 后 X/返回仍在，与证据一致；改 @2。
    @try {
        [self.pipController setValue:@2 forKey:@"controlsStyle"];
        LCPiPLog(@"controlsStyle set ok: @2 (hide all)");
    } @catch (NSException *e) {
        LCPiPLog(@"controlsStyle set fail: %@", e.reason ?: e.name);
    }
    // 点画面返回：手势挂在 PiP 内容 view 与容器上，用户主动结束并恢复 UI。
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleAutoPiPTapToRestore:)];
    tap.numberOfTouchesRequired = 1;
    tap.cancelsTouchesInView = NO;
    [videoCallVC.view addGestureRecognizer:tap];
    UITapGestureRecognizer *tap2 = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleAutoPiPTapToRestore:)];
    tap2.numberOfTouchesRequired = 1;
    tap2.cancelsTouchesInView = NO;
    [container addGestureRecognizer:tap2];
    [self.pipController addObserver:self forKeyPath:@"isPictureInPicturePossible" options:NSKeyValueObservingOptionNew context:&kAutoPiPPossibleContext];
    [self observePiPBoundsOnce];
    [self applyAutoContainerScale];

    self.autoPipMode = YES;
    self.autoArmed = YES;
    self.autoLiveViews = YES;
    [self syncAutoPiPItems];
    [self broadcastMirrorActive:YES]; // mac32 客体早推流
    [self refreshAutoPiPOrientationIfNeeded:@"arm" force:YES];
    // 开窗前先截一帧整容器，PiP 打开即是 LiveContainer 界面而不是黑占位。
    [self captureHostMirrorFrameForce:YES];
    LCPiPLog(@"armed: host=%.0fx%.0f canvas=%.0fx%.0f offsetX=%.0f windows=%lu possible=%d large=%d hostMirror=1 want=%.0fx%.0f", size.width, size.height, canvasSize.width, canvasSize.height, canvasOffsetX,
             (unsigned long)self.autoItems.count, self.pipController.isPictureInPicturePossible,
             LCLargeWindowEnabled(),
             videoCallVC.preferredContentSize.width, videoCallVC.preferredContentSize.height);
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

// bounds KVO 只注册一次，auto / 单 App 共用一条处理；注销与注册配对。
- (void)observePiPBoundsOnce {
    if (self.pipBoundsObserving || !self.pipVideoCallViewController) return;
    [self.pipVideoCallViewController.view.layer addObserver:self
                                                 forKeyPath:@"bounds"
                                                    options:NSKeyValueObservingOptionNew
                                                    context:&kAutoPiPBoundsContext];
    self.pipBoundsObserving = YES;
}

- (void)stopObservingPiPBounds {
    if (!self.pipBoundsObserving || !self.pipVideoCallViewController) return;
    @try {
        [self.pipVideoCallViewController.view.layer removeObserver:self
                                                         forKeyPath:@"bounds"
                                                            context:&kAutoPiPBoundsContext];
    } @catch (__unused NSException *exception) {
    }
    self.pipBoundsObserving = NO;
}

// 返回当前已挂总数（新挂 + 之前已挂）。已在容器里 = 成功，不是失败。
- (NSInteger)attachLiveViews {
    UIView *host = [self autoHostView];
    if (!host || !self.autoContainer) return 0;
    if (!self.autoAttachedViews) self.autoAttachedViews = [NSMutableArray array];
    NSInteger moved = 0;
    NSInteger already = 0;
    NSSet<UIView *> *desiredWins = nil;
    // mac35 四应用三槽轮换: 只挂最近/最前3个可见客窗(子视图序靠后=靠前),
    // 第4个起留在侧栏,点谁谁靠前下个tick换进槽;已挂但掉出前3的先还原回宿主。
    {
        NSMutableArray<UIView *> *visibleWins = [NSMutableArray array];
        for (UIView *v in host.subviews) {
            // mac38 已挂客窗壳被隐藏(mac37去白块),不能因此判掉出前3:
            // 旧版隐藏->desired排除->还原->再挂循环=白块闪+不流畅根。
            BOOL attached = NO;
            for (NSDictionary *e in self.autoAttachedViews)
                if (e[@"windowView"] == v) { attached = YES; break; }
            if ((!v.hidden || attached) && [self decoratedForWindowView:v]) [visibleWins addObject:v];
        }
        desiredWins = [NSSet setWithArray:
            visibleWins.count > 3 ? [visibleWins subarrayWithRange:NSMakeRange(visibleWins.count - 3, 3)] : visibleWins];
        // mac39 流畅:4Hz对账签名没变直接返回,不反复扫/写布局烧主线程。
        {
            NSMutableString *sig = [NSMutableString stringWithFormat:@"%p|%.0fx%.0f|",
                self.autoContainer, self.autoContainer.bounds.size.width, self.autoContainer.bounds.size.height];
            for (UIView *v in host.subviews) if ([desiredWins containsObject:v]) {
                DecoratedAppSceneViewController *d = [self decoratedForWindowView:v];
                CGSize b = d.appSceneVC.contentView.bounds.size;
                [sig appendFormat:@"%p:%.0fx%.0f;", v, b.width, b.height];
            }
            if (desiredWins.count >= 3) [sig appendFormat:@"t%ld", (long)CACurrentMediaTime()]; // 满槽1Hz刷桌面垫底
            static NSString *lastAttachSig = nil;
            NSInteger wantBackdrop0 = 3 - (NSInteger)desiredWins.count;
            if ([sig isEqualToString:lastAttachSig] &&
                (NSInteger)self.autoAttachedViews.count == (NSInteger)desiredWins.count &&
                (NSInteger)self.autoBackdropViews.count == MAX(wantBackdrop0, 0)) {
                return (NSInteger)self.autoAttachedViews.count;
            }
            lastAttachSig = [sig copy];
        }
        NSMutableArray<NSDictionary *> *keep = [NSMutableArray array];
        for (NSDictionary *entry in self.autoAttachedViews) {
            UIView *content = entry[@"view"];
            BOOL desired = NO;
            for (UIView *v in desiredWins) {
                DecoratedAppSceneViewController *d = [self decoratedForWindowView:v];
                if (d.appSceneVC.contentView == content) { desired = YES; break; }
            }
            if (desired || !content) { [keep addObject:entry]; continue; }
            UIView *originalSuper = entry[@"super"];
            if (originalSuper) {
                NSInteger idx = [entry[@"index"] integerValue];
                if (idx < 0 || idx > (NSInteger)originalSuper.subviews.count) idx = 0;
                [originalSuper insertSubview:content atIndex:idx];
                if (entry[@"bounds"]) content.bounds = [entry[@"bounds"] CGRectValue];
                if (entry[@"anchor"]) content.layer.anchorPoint = [entry[@"anchor"] CGPointValue];
                if (entry[@"transform"]) content.transform = [entry[@"transform"] CGAffineTransformValue];
                if (entry[@"position"]) content.layer.position = [entry[@"position"] CGPointValue];
            }
            [entry[@"slotView"] removeFromSuperview];
            ((UIView *)entry[@"windowView"]).hidden = [entry[@"windowWasHidden"] boolValue];
            LCPiPLog(@"live view rotated out (4+ apps, 3 slots)");
        }
        self.autoAttachedViews = keep;
    }
    for (UIView *view in host.subviews) {
        // mac30 三槽封顶: 第4个起不搬（旧 MIN(idx,2) 叠到右槽互相盖）。
        if (moved + already >= 3) {
            DecoratedAppSceneViewController *extra = [self decoratedForWindowView:view];
            if (extra && !view.hidden) {
                /* mac38 去刷屏 */ (void)extra;
            }
            continue;
        }
        DecoratedAppSceneViewController *decorated = [self decoratedForWindowView:view];
        if (!decorated) continue;
        if (desiredWins && ![desiredWins containsObject:view]) continue; // mac35 只挂前3轮换
        AppSceneViewController *svc = decorated.appSceneVC;
        UIView *content = svc.contentView;
        if (!content) continue;
        if (content.superview == self.autoContainer || content.superview.superview == self.autoContainer) { already++; continue; }
        if (view.hidden) continue;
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
                                            @"position": [NSValue valueWithCGPoint:originalPosition],
                                            @"frame": [NSValue valueWithCGRect:content.frame],
                                            @"bounds": [NSValue valueWithCGRect:content.bounds],
                                            @"anchor": [NSValue valueWithCGPoint:content.layer.anchorPoint],
                                            @"transform": [NSValue valueWithCGAffineTransform:content.transform],
                                            @"canvasOffsetX": @(self.hostMirrorCanvasOffsetX),
                                            @"windowView": view,
                                            @"windowWasHidden": @(view.hidden),
                                            @"index": @([originalSuper.subviews indexOfObject:content])}];
        svc.shouldIgnoreSceneUpdates = YES;
        [svc setBackgroundNotificationEnabled:NO];
        // mac37 客体画面已搬进PiP,容器内空窗壳隐藏,别留两个白块突兀。
        view.hidden = YES;
        // mac31 不隐藏客窗: 隐藏后截帧只剩桌布, 三app同屏靠客体可见截帧
        // mac26 三屏槽位：前3个客体左中右占满，槽容器裁边，内容等比填高
        NSInteger slotIdx = moved + already;
        CGSize canvas = self.autoContainer.bounds.size;
        CGFloat slotW = canvas.width / 3.0;
        NSInteger si = MIN(slotIdx,2);
        CGFloat sx0 = floor(canvas.width * si / 3.0), sx1 = floor(canvas.width * (si + 1) / 3.0);
        UIView *slotView = [[UIView alloc] initWithFrame:CGRectMake(sx0, 0, sx1 - sx0, canvas.height)]; // mac39 精确槽界不重叠不偏左
        slotView.clipsToBounds = YES;
        slotView.backgroundColor = UIColor.clearColor; // mac28 去槽间黑条
        [self.autoContainer addSubview:slotView];
        [slotView addSubview:content];
        // mac28 填满槽宽高（等比放大裁边），不再只填高留左右黑条。
        CGFloat fillScale = 1.0;
        if (content.bounds.size.width > 2 && content.bounds.size.height > 2) {
            // mac39 完整页不裁切(用户:三app左右被裁):MIN fit居中,
            // 缝隙露桌面垫底不露白条。
            fillScale = MIN((sx1 - sx0) / content.bounds.size.width,
                            canvas.height / content.bounds.size.height);
        }
        content.transform = CGAffineTransformMakeScale(fillScale, fillScale);
        content.layer.anchorPoint = CGPointMake(0.5, 0.5);
        content.layer.position = CGPointMake((sx1 - sx0) / 2, canvas.height / 2);
        // 槽视图记进 entry，detach 时移除（entry 已建，补记）
        NSMutableDictionary *lastEntry = [self.autoAttachedViews.lastObject mutableCopy];
        if (lastEntry) { lastEntry[@"slotView"] = slotView; self.autoAttachedViews[self.autoAttachedViews.count - 1] = lastEntry; }
        (void)rect; (void)anchor;
        moved++;
    }
    // mac36 摩天轮转动/切前台后三屏顺序跟换: 已挂条目按当前客窗
    // 前后序(desiredWins子视图序)重排,再走下面槽位布局。
    if (desiredWins) {
        NSMutableArray<NSDictionary *> *ordered = [NSMutableArray array];
        for (UIView *v in host.subviews) {
            if (![desiredWins containsObject:v]) continue;
            DecoratedAppSceneViewController *d = [self decoratedForWindowView:v];
            for (NSDictionary *e in self.autoAttachedViews)
                if (e[@"view"] == d.appSceneVC.contentView && ![ordered containsObject:e])
                    [ordered addObject:e];
        }
        for (NSDictionary *e in self.autoAttachedViews)
            if (![ordered containsObject:e]) [ordered addObject:e];
        self.autoAttachedViews = ordered;
    }
    // mac30 已挂客体按当前顺序重排三槽: 客体增减/顺序变后槽位与
    // 合成顺序一致, content 等比填满槽（transform+居中+槽裁边）。
    {
        CGSize canvas = self.autoContainer.bounds.size;
        CGFloat slotW = canvas.width / 3.0;
        NSInteger idx = 0;
        for (NSDictionary *entry in self.autoAttachedViews) {
            if (idx >= 3) break;
            UIView *slotView = entry[@"slotView"];
            UIView *content = entry[@"view"];
            if (!slotView || !content) continue;
            CGFloat rx0 = floor(canvas.width * idx / 3.0), rx1 = floor(canvas.width * (idx + 1) / 3.0);
            CGRect wantSlot = CGRectMake(rx0, 0, rx1 - rx0, canvas.height);
            if (!CGRectEqualToRect(slotView.frame, wantSlot)) slotView.frame = wantSlot; // mac39精确槽界
            if (content.bounds.size.width > 2 && content.bounds.size.height > 2) {
                CGFloat fillScale = MIN((rx1 - rx0) / content.bounds.size.width,
                                        canvas.height / content.bounds.size.height); // mac39完整不裁
                // mac37 只在真变时写transform/frame,4Hz对账反复写=布局抖动不流畅
                if (fabs(content.transform.a - fillScale) > 0.001 ||
                    fabs(content.layer.position.x - (rx1 - rx0) / 2) > 0.5 ||
                    fabs(content.layer.position.y - canvas.height / 2) > 0.5) {
                    content.transform = CGAffineTransformMakeScale(fillScale, fillScale);
                    content.layer.anchorPoint = CGPointMake(0.5, 0.5);
                    content.layer.position = CGPointMake((rx1 - rx0) / 2, canvas.height / 2);
                }
            }
            idx++;
        }
    }
    // 整容器镜像层必须在客体 live view 之上（挖洞透出客体），attach 后置顶。
    if (self.hostMirrorView.superview == self.autoContainer) {
        [self.autoContainer sendSubviewToBack:self.hostMirrorView]; // mac32 live客体置顶直显
    }
    if (moved + already > 0) {
        self.autoPiPSampleView.hidden = NO; // mac40 真视频层常显,后台唯一实时面
        [self lcSetLiveDirectFlag:NO]; // mac40 客体JPEG全速,别降1fps心跳
    }
    // mac35 空槽显桌面页不白板: 桌面快照垫底(aspectFill填fit缝隙)+
    // 空槽完整桌面页(aspectFit);远程操作时客槽live跟随,空槽桌面随tick刷新。
    {
        static CFTimeInterval lastBackdropAt = 0;
        NSInteger wantBackdrop = 3 - (moved + already);
        // mac39 三槽满 fit 缝隙也要桌面垫底不露白:1Hz刷垫底(旧版直接跳过露白底)
        if (wantBackdrop == 0 && self.autoBackdropViews.count == 0) {
            CFTimeInterval nowF = CACurrentMediaTime();
            if (nowF - lastBackdropAt >= 1.0) {
                lastBackdropAt = nowF;
                UIImage *fresh = [self cachedHostDesktopImageWithWindow:self.autoPiPWindow force:NO];
                if (fresh && self.hostMirrorView) {
                    self.hostMirrorView.image = fresh;
                    self.hostMirrorView.contentMode = UIViewContentModeScaleAspectFill;
                    self.hostMirrorView.clipsToBounds = YES;
                    self.hostMirrorView.hidden = NO;
                    [self.autoContainer sendSubviewToBack:self.hostMirrorView];
                }
            }
            goto backdropDone;
        }
        CFTimeInterval nowB = CACurrentMediaTime();
        // mac36 空槽桌面0.2秒刷图(旧5秒节流=桌面槽假死延迟根),原地换图不重建防闪。
        if ((NSInteger)self.autoBackdropViews.count == wantBackdrop && wantBackdrop > 0) {
            if (nowB - lastBackdropAt < 0.2) goto backdropDone;
            lastBackdropAt = nowB;
            UIImage *fresh = [self cachedHostDesktopImageWithWindow:self.autoPiPWindow force:NO];
            if (fresh) {
                if (self.hostMirrorView) self.hostMirrorView.image = fresh;
                for (UIView *b in self.autoBackdropViews)
                    for (UIView *sub in b.subviews)
                        if ([sub isKindOfClass:UIImageView.class]) ((UIImageView *)sub).image = fresh;
            }
            goto backdropDone;
        }
        lastBackdropAt = nowB;
        UIImage *desktop = [self cachedHostDesktopImageWithWindow:self.autoPiPWindow force:NO];
        if (desktop && self.hostMirrorView) {
            self.hostMirrorView.image = desktop;
            self.hostMirrorView.contentMode = UIViewContentModeScaleAspectFill;
            self.hostMirrorView.clipsToBounds = YES;
            self.hostMirrorView.hidden = NO;
            [self.autoContainer sendSubviewToBack:self.hostMirrorView];
        }
        if (!self.autoBackdropViews) self.autoBackdropViews = [NSMutableArray array];
        for (UIView *b in self.autoBackdropViews) [b removeFromSuperview];
        [self.autoBackdropViews removeAllObjects];
        CGSize canvas = self.autoContainer.bounds.size;
        CGFloat slotW = canvas.width / 3.0;
        for (NSInteger i = moved + already; i < 3; i++) {
            CGFloat ex0 = floor(canvas.width * i / 3.0), ex1 = floor(canvas.width * (i + 1) / 3.0);
            UIView *slot = [[UIView alloc] initWithFrame:CGRectMake(ex0, 0, ex1 - ex0, canvas.height)];
            slot.clipsToBounds = YES;
            slot.userInteractionEnabled = NO;
            if (desktop) {
                UIImageView *iv = [[UIImageView alloc] initWithFrame:slot.bounds];
                iv.image = desktop;
                iv.contentMode = UIViewContentModeScaleAspectFit;
                iv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
                [slot addSubview:iv];
            }
            [self.autoContainer addSubview:slot];
            [self.autoBackdropViews addObject:slot];
        }
    }
    backdropDone:;
    NSInteger hidden = 0;
    for (UIView *v in host.subviews) if (v.hidden) hidden++;
    // mac37 日志只在变化时记(旧版0.27秒一行939行刷屏)
    static NSInteger lastLogMoved = -1, lastLogAlready = -1;
    static NSUInteger lastLogHost = 0;
    if (moved != lastLogMoved || already != lastLogAlready || host.subviews.count != lastLogHost) {
        lastLogMoved = moved; lastLogAlready = already; lastLogHost = host.subviews.count;
        LCPiPLog(@"live views attached: %ld (moved=%ld already=%ld host subviews=%lu hidden=%ld autoContainer=%d canvasOffsetX=%.0f)",
                 (long)(moved + already), (long)moved, (long)already,
                 (unsigned long)host.subviews.count, (long)hidden, self.autoContainer != nil,
                 self.hostMirrorCanvasOffsetX);
    }
    return moved + already;
}

- (void)detachLiveViews {
    [self lcSetLiveDirectFlag:NO]; // mac33 恢复 JPEG/合成路
    // PiP 返回底栏重叠根因（2026-12-25）：旧 detach 只恢复 frame+position，
    // bounds 存了不用、anchor/transform/index 没存，对非 identity transform
    // 设 frame 是未定义行为，客体视觉高 stale 约 44pt 压进底部工具栏区。
    // mac37 放回容器过渡: 先抓槽位快照,恢复后从画中画位置缩回原窗淡出。
    NSMutableArray<NSDictionary *> *transitions = [NSMutableArray array];
    UIWindow *hostWindow = [self lcKeyWindow];
    NSInteger transIdx = 0;
    for (NSDictionary *entry in self.autoAttachedViews) {
        UIView *content = entry[@"view"];
        UIView *winView = entry[@"windowView"];
        if (content && hostWindow && winView) {
            UIView *snap = [content snapshotViewAfterScreenUpdates:NO];
            if (snap) {
                CGFloat W = hostWindow.bounds.size.width, H = hostWindow.bounds.size.height;
                snap.frame = CGRectMake(W / 3.0 * transIdx, H * 0.08, W / 3.0, H * 0.30);
                snap.alpha = 0.95;
                snap.layer.cornerRadius = 18;
                snap.clipsToBounds = YES;
                snap.userInteractionEnabled = NO;
                [transitions addObject:@{@"snap": snap, @"target": [NSValue valueWithCGRect:winView.frame]}];
            }
        }
        transIdx++;
    }
    for (NSDictionary *entry in self.autoAttachedViews) {
        UIView *content = entry[@"view"];
        UIView *originalSuper = entry[@"super"];
        if (!content || !originalSuper) continue;
        ((UIView *)entry[@"windowView"]).hidden = [entry[@"windowWasHidden"] boolValue]; // mac37白块壳恢复
        NSInteger idx = [entry[@"index"] integerValue];
        if (idx < 0 || idx > (NSInteger)originalSuper.subviews.count) idx = 0;
        [originalSuper insertSubview:content atIndex:idx];
        NSValue *bounds = entry[@"bounds"];
        if (bounds) content.bounds = bounds.CGRectValue;
        NSValue *anchor = entry[@"anchor"];
        if (anchor) content.layer.anchorPoint = anchor.CGPointValue;
        NSValue *transform = entry[@"transform"];
        if (transform) content.transform = transform.CGAffineTransformValue;
        NSValue *position = entry[@"position"];
        if (position) content.layer.position = position.CGPointValue;
        UIView *slotView = entry[@"slotView"];
        if (slotView) [slotView removeFromSuperview]; // mac26 三屏槽清理
        LCPiPLog(@"detach content frame=%@ bounds=%@ super=%@",
                 NSStringFromCGRect(content.frame), NSStringFromCGRect(content.bounds),
                 NSStringFromCGRect(originalSuper.bounds));
    }
    [self.autoAttachedViews removeAllObjects];
    for (UIView *b in self.autoBackdropViews) [b removeFromSuperview];
    [self.autoBackdropViews removeAllObjects];
    self.autoPiPSampleView.hidden = NO;
    self.hostMirrorView.hidden = NO;
    UIView *host = [self autoHostView];
    for (UIView *view in host.subviews) {
        DecoratedAppSceneViewController *decorated = [self decoratedForWindowView:view];
        if (!decorated) continue;
        AppSceneViewController *svc = decorated.appSceneVC;
        svc.shouldIgnoreSceneUpdates = NO;
        [svc setBackgroundNotificationEnabled:YES];
        svc.view.clipsToBounds = YES;
        [decorated restoreAfterPiP];
    }
    LCPiPLog(@"live views detached");
    // mac37 过渡动画执行(快照缩回原窗位置淡出,真内容已在底下恢复)
    for (NSDictionary *t in transitions) {
        UIView *snap = t[@"snap"];
        [hostWindow addSubview:snap];
        [UIView animateWithDuration:0.38 delay:0
                            options:UIViewAnimationOptionCurveEaseInOut
                         animations:^{
                             snap.frame = [t[@"target"] CGRectValue];
                             snap.alpha = 0.0;
                         } completion:^(__unused BOOL fin) {
                             [snap removeFromSuperview];
                         }];
    }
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
    // mac20: 画布=宿主尺寸、preferred=宿主比例，等比 fit 即整窗铺满，
    // 整容器原样多窗口不裁不变形；矩形无效时退回整画布。
    CGRect rect = self.autoContentRect;
    if (rect.size.width < 2 || rect.size.height < 2) rect = container.bounds;
    if (bounds.size.width < 2 || bounds.size.height < 2) return;
    container.clipsToBounds = YES;
    // 拉伸 X/Y 存值不再作用于整容器（非等比拉伸=变形，违定版口径）；
    // 两轴恒 fitScale，任何存值都不许把内容缩到比完整 fit 更小。
    CGFloat fitScale = MIN(bounds.size.width / rect.size.width, bounds.size.height / rect.size.height);
    CGFloat scaleX = fitScale, scaleY = fitScale;
    (void)LCPiPZoomAutoEnabled; (void)LCPiPZoomXSetting; (void)LCPiPZoomYSetting;
    CGFloat dx = (bounds.size.width - rect.size.width * scaleX) * 0.5;
    CGFloat dy = (bounds.size.height - rect.size.height * scaleY) * 0.5;
    CGAffineTransform transform = CGAffineTransformMakeScale(scaleX, scaleY);
    transform = CGAffineTransformTranslate(transform, dx / scaleX - rect.origin.x, dy / scaleY - rect.origin.y);
    container.transform = transform;
    if (self.autoPiPSampleView.superview == pipView) {
        self.autoPiPSampleView.frame = bounds;
    }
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
            // 镜像槽位不再进 PiP 容器：容器只放 live view，避免空槽位与内容叠层漏图。
            CGFloat slotW0 = container.bounds.size.width / 3.0;
            NSInteger slotIdx0 = MIN((NSInteger)live.count, 2);
            // mac30 日志写客体真实 bounds（旧版写 container.bounds=
            // 1611x956, 远程误判成 content 没缩放进槽）。
            LCPiPLog(@"slot %@ frame=%@ guestBounds=%@ canvas=%@",
                     decorated.title,
                     NSStringFromCGRect(CGRectMake(slotW0 * slotIdx0, 0, slotW0, container.bounds.size.height)),
                     NSStringFromCGRect(decorated.appSceneVC.contentView.bounds),
                     NSStringFromCGRect(container.bounds));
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
        BOOL attached = NO; for (NSDictionary *e in self.autoAttachedViews) if (e[@"view"] == decorated.appSceneVC.contentView) attached = YES;
        BOOL hidden = !attached && (view.hidden || view.alpha < 0.05); // mac32 已挂客体不误杀JPEG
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
    uint64_t interval = NSEC_PER_SEC / 30; // mac46 ticker30 gate20:15ticker+compose17ms main=9.6fps
    dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, 0), interval, interval / 10); // mac30 leeway收紧防tick合并掉帧
    __weak typeof(self) weakSelf = self;
    dispatch_source_set_event_handler(timer, ^{
        PiPManager *strongSelf = weakSelf;
        if (!strongSelf) return;
        // mac20 tick 合并：主线程忙（截帧渲染）时旧版每 100ms 往主队列
        // 塞一个 block 攒批，忙完一股脑爆发（操作/日志同构卡顿）。
        // 现只许一个待执行 tick，多余直接丢弃不排队。
        @synchronized (strongSelf) {
            if (strongSelf.captureTickPending) return;
            strongSelf.captureTickPending = YES;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            @synchronized (strongSelf) {
                strongSelf.captureTickPending = NO;
            }
            [strongSelf captureAutoPiPFrames];
        });
    });
    dispatch_resume(timer);
    self.autoFrameTimer = timer;
    LCPiPLog(@"layout ticker started (30Hz gate20)");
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
    // mac33 live 直显时 JPEG 帧只留 0.5fps 心跳兜底缓存, 不再全速解码。
    if ([self lcLiveDirectActive]) {
        static CFTimeInterval lastLiveDirectDecode = 0;
        CFTimeInterval nowLD = CACurrentMediaTime();
        if (nowLD - lastLiveDirectDecode < 2.0) return;
        lastLiveDirectDecode = nowLD;
    }
    if (![UIApplication sharedApplication].protectedDataAvailable) return; // 息屏不解码，省内存 churn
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
    // mac43 帧对账同名:客体文件名=真CFBundleIdentifier,宿主svc.bundleId=
    // relativeBundlePath(如 Gear.app),旧版直比恒失败,新鲜帧全被静默扔掉
    // guestSeq冻死2。按svc.bundleId解析真包名缓存后比。
    static NSMutableDictionary<NSString *, NSString *> *trueIdCache = nil;
    if (!trueIdCache) trueIdCache = [NSMutableDictionary dictionary];
    for (LCPiPWindowItem *item in self.autoItems) {
        AppSceneViewController *svc = item.decorated.appSceneVC;
        if (!bundleId.length) break;
        if ([svc.bundleId isEqualToString:bundleId]) { target = item; break; }
        NSString *trueId = svc.bundleId ? trueIdCache[svc.bundleId] : nil;
        if (!trueId && svc.bundleId.length) {
            bool shared = false;
            NSBundle *b = [LCSharedUtils findBundleWithBundleId:svc.bundleId
                                                 isSharedAppOut:&shared];
            trueId = b.bundleIdentifier ?: @"";
            trueIdCache[svc.bundleId] = trueId;
        }
        if (trueId.length && [trueId isEqualToString:bundleId]) { target = item; break; }
    }
    if (!target && pid > 0) {
        for (LCPiPWindowItem *item in self.autoItems) {
            if (item.decorated.appSceneVC.pid == pid) { target = item; break; }
        }
    }
    if (!target) {
        // mac43 不在槽里的具名帧不许塞空槽(陈年PaJiPaJi帧占槽根),打诊断不静默扔
        static CFTimeInterval lastMismatchAt = 0;
        CFTimeInterval nowM = CACurrentMediaTime();
        if (nowM - lastMismatchAt > 5.0) {
            lastMismatchAt = nowM;
            NSMutableString *slots = [NSMutableString string];
            for (LCPiPWindowItem *item in self.autoItems) {
                AppSceneViewController *svc = item.decorated.appSceneVC;
                [slots appendFormat:@"%@=%@ ", svc.bundleId ?: @"?",
                 svc.bundleId ? (trueIdCache[svc.bundleId] ?: @"?") : @"?"];
            }
            LCPiPLog(@"frame mismatch bundle=%@ pid=%d slots=[%@] dropped",
                     bundleId, pid, slots);
        }
        return;
    }
    target.imageView.image = image;
    // REV3 B 帧序号/PTS 记账（stale 判定与 /pip status 用）。
    target.lastFramePTS = CACurrentMediaTime();
    target.frameSeq++;
    target.frameBundleId = bundleId.length ? bundleId
        : target.decorated.appSceneVC.bundleId;
    self.guestLastFramePTS = target.lastFramePTS;
    self.guestFrameSeq++;
    self.autoFrameCount++;
    if ((self.autoFrameCount % 60) == 1) { // mac42 60帧一行看得见涨没涨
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
    if ([self lcLiveDirectActive]) return; // mac33 live 直显不读 JPEG 文件路
    // mac47 poll限20Hz:旧30Hz每tick主线程列目录+逐文件attributes抢compose预算
    static CFTimeInterval lastPollAt = 0;
    CFTimeInterval pollNow = CACurrentMediaTime();
    if (pollNow - lastPollAt < (1.0 / 20.0)) return;
    lastPollAt = pollNow;
    NSString *dir = [self mirrorDirectory];
    if (!dir) return;
    NSArray *names = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:dir error:nil];
    {   // mac41 槽位空诊断:目录里到底有没有客体帧文件,一眼定层不靠截图
        static CFTimeInterval lastPollDiagAt = 0;
        CFTimeInterval nowD = CACurrentMediaTime();
        if (nowD - lastPollDiagAt > 5.0) {
            lastPollDiagAt = nowD;
            NSMutableString *desc = [NSMutableString string];
            for (NSString *n in names) {
                NSDictionary *a = [[NSFileManager defaultManager]
                    attributesOfItemAtPath:[dir stringByAppendingPathComponent:n] error:nil];
                double age = a[NSFileModificationDate]
                    ? -[a[NSFileModificationDate] timeIntervalSinceNow] : -1;
                [desc appendFormat:@"%@:age=%.1fs,%lluB ", n, age,
                    [a[NSFileSize] unsignedLongLongValue]];
            }
            LCPiPLog(@"frame poll dir=%@ files=%lu guestSeq=%lu %@",
                     dir, (unsigned long)names.count,
                     (unsigned long)self.guestFrameSeq,
                     desc.length ? desc : @"(empty)");
        }
    }
    if (names.count == 0) return;
    for (NSString *name in names) {
        if (![name.pathExtension.lowercaseString isEqualToString:@"jpg"]) continue;
        NSString *path = [dir stringByAppendingPathComponent:name];
        NSDictionary *attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil];
        NSDate *modified = attributes[NSFileModificationDate];
        if (!modified) continue;
        // mac43 陈年帧不贴槽:只收2秒内新鲜帧,60秒以上直接清掉
        double frameAge = -[modified timeIntervalSinceNow];
        if (frameAge > 60.0) {
            [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
            [self.autoMirrorStamps removeObjectForKey:name];
            continue;
        }
        if (frameAge > 2.0) continue;
        NSNumber *stamp = @(modified.timeIntervalSince1970);
        if ([self.autoMirrorStamps[name] isEqual:stamp]) continue;
        self.autoMirrorStamps[name] = stamp;
        NSString *bundleId = name.stringByDeletingPathExtension;
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INTERACTIVE, 0), ^{
            PiPManager *strongSelf = weakSelf;
            NSData *data = [NSData dataWithContentsOfFile:path];
            // mac44 静态帧指纹去重:同长+首中尾采样哈希不变=同一张图,不解码不贴槽不涨guestSeq
            if (data.length) {
                const uint8_t *b = data.bytes; NSUInteger n = data.length;
                uint64_t h = n; for (NSUInteger k = 0; k < 64; k++) { h = h * 131 + b[(n / 64) * k % n]; }
                static NSMutableDictionary<NSString *, NSNumber *> *fingerprints = nil;
                static NSMutableDictionary<NSString *, NSNumber *> *fpSince = nil;
                static NSMutableDictionary<NSString *, NSNumber *> *fpLogged = nil;
                BOOL staleLog = NO; double staleSec = 0;
                @synchronized (PiPManager.class) {
                    if (!fingerprints) { fingerprints = [NSMutableDictionary dictionary]; fpSince = [NSMutableDictionary dictionary]; fpLogged = [NSMutableDictionary dictionary]; }
                    if ([fingerprints[name] unsignedLongLongValue] == h) {
                        double since = [fpSince[name] doubleValue];
                        if (since > 0 && CACurrentMediaTime() - since > 10.0 && ![fpLogged[name] boolValue]) {
                            fpLogged[name] = @YES; staleLog = YES; staleSec = CACurrentMediaTime() - since;
                        }
                        if (!staleLog) return;
                    } else {
                        fingerprints[name] = @(h); fpSince[name] = @(CACurrentMediaTime()); fpLogged[name] = @NO;
                    }
                }
                if (staleLog) { // mac45 启动页恒定帧超时诊断:卡加载一眼定层
                    LCPiPLog(@"stale frame bundle=%@ bytes=%lu unchanged=%.0fs (guest loading stuck?)", bundleId, (unsigned long)n, staleSec);
                    return;
                }
            }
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

// 已挂客体在容器坐标里的视觉矩形（bounds x 自身缩放，anchor 定位），
// 整容器快照按此挖洞，下层客体 live view 透出。
- (CGRect)hostMirrorHoleRectForEntry:(NSDictionary *)entry {
    UIView *content = entry[@"view"];
    UIView *slotView = entry[@"slotView"];
    if (slotView) return slotView.frame; // mac26 三屏整槽挖洞透 live view
    if (!content || content.superview != self.autoContainer) return CGRectNull;
    CGSize boundsSize = content.bounds.size;
    if (boundsSize.width < 2 || boundsSize.height < 2) return CGRectNull;
    CGFloat sx = fabs(content.transform.a);
    CGFloat sy = fabs(content.transform.d);
    if (sx < 0.01) sx = fabs(content.layer.sublayerTransform.m11);
    if (sy < 0.01) sy = fabs(content.layer.sublayerTransform.m22);
    if (sx < 0.01) sx = 1.0;
    if (sy < 0.01) sy = sx;
    CGSize visual = CGSizeMake(boundsSize.width * sx, boundsSize.height * sy);
    CGPoint anchor = content.layer.anchorPoint;
    return CGRectMake(content.layer.position.x - visual.width * anchor.x,
                      content.layer.position.y - visual.height * anchor.y,
                      visual.width, visual.height);
}

// 白/空白帧检测：只采样中间宿主画面区（两侧面板有内容不能掩盖中间白屏），
// 挖洞透出的 guest 区是透明像素、采样时排除。近全白且方差极低、或无洞
// 时近全透明/纯黑均匀，都判空白帧，调用方保留上一好帧不刷屏。
// guest 全屏挖洞时不透明采样很少，不误判（下层 guest 本身是真实画面）。
- (BOOL)hostMirrorImageIsBlank:(UIImage *)image
                    centerRect:(CGRect)centerRect
                    canvasSize:(CGSize)canvasSize
                      hasHoles:(BOOL)hasHoles
                     whiteFrac:(double *)whiteFracOut
                          mean:(double *)meanOut
                           std:(double *)stdOut
                    opaqueFrac:(double *)opaqueFracOut {
    if (whiteFracOut) *whiteFracOut = 0;
    if (meanOut) *meanOut = 0;
    if (stdOut) *stdOut = 0;
    if (opaqueFracOut) *opaqueFracOut = 0;
    CGImageRef cgImage = image.CGImage;
    if (!cgImage || canvasSize.width < 2 || canvasSize.height < 2 ||
        centerRect.size.width < 2 || centerRect.size.height < 2) return YES;
    const NSUInteger sampleSide = 64;
    uint8_t *pixels = calloc(sampleSide * sampleSide * 4, 1);
    if (!pixels) return NO; // 分配失败不误杀好帧
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGContextRef sampleCtx = CGBitmapContextCreate(pixels, sampleSide, sampleSide, 8,
        sampleSide * 4, colorSpace,
        (CGBitmapInfo)(kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big));
    CGColorSpaceRelease(colorSpace);
    if (!sampleCtx) { free(pixels); return NO; }
    CGFloat imageW = (CGFloat)CGImageGetWidth(cgImage);
    CGFloat imageH = (CGFloat)CGImageGetHeight(cgImage);
    CGRect centerPx = CGRectMake(centerRect.origin.x * imageW / canvasSize.width,
                                 centerRect.origin.y * imageH / canvasSize.height,
                                 centerRect.size.width * imageW / canvasSize.width,
                                 centerRect.size.height * imageH / canvasSize.height);
    CGContextScaleCTM(sampleCtx, sampleSide / centerPx.size.width,
                      sampleSide / centerPx.size.height);
    CGContextTranslateCTM(sampleCtx, -centerPx.origin.x, -centerPx.origin.y);
    CGContextDrawImage(sampleCtx, CGRectMake(0, 0, imageW, imageH), cgImage);
    CGContextRelease(sampleCtx);
    NSUInteger opaque = 0, white = 0;
    double sum = 0, sumSq = 0;
    for (NSUInteger i = 0; i < sampleSide * sampleSide; i++) {
        uint8_t *p = pixels + i * 4;
        if (p[3] <= 200) continue; // 挖洞透明区不算宿主画面
        opaque++;
        double r = p[0] / 255.0, g = p[1] / 255.0, b = p[2] / 255.0;
        double lum = (r + g + b) / 3.0;
        sum += lum;
        sumSq += lum * lum;
        double spread = MAX(MAX(r, g), b) - MIN(MIN(r, g), b);
        if (lum > 0.97 && spread < 0.03) white++;
    }
    free(pixels);
    double opaqueFrac = (double)opaque / (double)(sampleSide * sampleSide);
    double mean = opaque ? sum / opaque : 0;
    double variance = opaque ? MAX(0.0, sumSq / opaque - mean * mean) : 0;
    double std = sqrt(variance);
    double whiteFrac = opaque ? (double)white / (double)opaque : 0;
    if (whiteFracOut) *whiteFracOut = whiteFrac;
    if (meanOut) *meanOut = mean;
    if (stdOut) *stdOut = std;
    if (opaqueFracOut) *opaqueFracOut = opaqueFrac;
    if (opaque < 200) return !hasHoles; // 无洞又几乎全透明=空白；有洞=guest 透出
    if (whiteFrac >= 0.96 && std < 0.025) return YES;
    if (!hasHoles && opaqueFrac > 0.95 && mean < 0.01 && std < 0.005) return YES;
    return NO;
}

// mac30 宿主桌面快照（缓存 2Hz）: drawViewHierarchy 优先（能带出
// 渲染服务器合成内容）, 失败才 layer 法。预填系统底色, 永不深蓝。
// 缓存是 15fps 的关键: 旧版每帧整窗 layer 渲染 + 客体渲染 + 画布
// 渲染 + 喂帧拷贝四趟主线程活, 实测只有 9.4fps。
- (UIImage *)cachedHostDesktopImageWithWindow:(UIWindow *)window force:(BOOL)force {
    CFTimeInterval now = CACurrentMediaTime();
    // mac47 PiP开着桌面只是垫底,快照2秒一次;旧后台0.5s整窗drawHierarchy是compose尖峰203ms嫌疑
    double snapInterval = self.pipController.isPictureInPictureActive ? 2.0
        : ([UIApplication sharedApplication].applicationState == UIApplicationStateActive) ? 0.1 : 0.5;
    if (!force && self.cachedHostImage &&
        now - self.cachedHostImageAt < snapInterval) {
        return self.cachedHostImage;
    }
    if (!window || window.bounds.size.width < 2) return self.cachedHostImage;
    UIGraphicsImageRendererFormat *hf = [UIGraphicsImageRendererFormat defaultFormat];
    hf.scale = 0.5; // mac36 降截帧成本换频率
    hf.opaque = YES;
    UIGraphicsImageRenderer *hr = [[UIGraphicsImageRenderer alloc]
        initWithSize:window.bounds.size format:hf];
    // mac40 桌面快照藏客窗壳:内容已搬PiP,壳留在快照里=桌布白块回归。
    NSMutableArray<UIView *> *shellsToRestore = [NSMutableArray array];
    for (UIView *v in [self autoHostView].subviews) {
        if (!v.hidden && [self decoratedForWindowView:v]) {
            [shellsToRestore addObject:v]; v.hidden = YES;
        }
    }
    __block BOOL drew = NO;
    // mac33 整窗 drawHierarchy 含客体 hosted scene 子树, 同样可能抛
    // parent 不一致异常: @try 兜底 + 闩锁, 抛过一次永久改 layer 渲染,
    // 绝不闪退(桌面垫底缺客体像素由 live/JPEG 槽位补)。
    static BOOL hostDrawHierarchyFailed = NO;
    UIImage *hostImage = nil;
    @try {
        hostImage = [hr imageWithActions:^(UIGraphicsImageRendererContext *c) {
            [UIColor.systemBackgroundColor setFill];
            CGContextFillRect(c.CGContext, window.bounds);
            if (!hostDrawHierarchyFailed) {
                @try {
                    drew = [window drawViewHierarchyInRect:window.bounds
                                        afterScreenUpdates:NO];
                } @catch (__unused NSException *exception) {
                    hostDrawHierarchyFailed = YES;
                    drew = NO;
                    LCPiPLog(@"host desktop drawHierarchy exception, layer latch on");
                }
            }
            if (!drew) {
                @try { [window.layer renderInContext:c.CGContext]; }
                @catch (__unused NSException *exception) {}
                drew = YES;
            }
        }];
    } @catch (__unused NSException *exception) {
        for (UIView *v in shellsToRestore) v.hidden = NO;
        LCPiPLog(@"host desktop renderer exception, keep cached");
        return self.cachedHostImage;
    }
    for (UIView *v in shellsToRestore) v.hidden = NO;
    if (hostImage) {
        self.cachedHostImage = hostImage;
        self.cachedHostImageAt = now;
    }
    return self.cachedHostImage;
}

// mac30 客体截帧: 客体是跨进程 scene 托管视图, 像素在渲染服务器/
// 客体进程里, [content.layer renderInContext:] 只能渲宿主进程的
// 空层树——mac29 三槽全蓝的真根（蓝是合成底渐变透出来）。
// drawViewHierarchy 走渲染服务器快照, 是宿主侧唯一能拿到客体
// 真像素的公开路。透明占比验空: 截到空（alpha≈0）返回 nil,
// 调用方露桌面垫底, 不盖蓝/黑/白板。真白页 alpha=1 照常显示。
- (UIImage *)captureGuestContentImage:(UIView *)content
                     slotPixelSize:(CGSize)slotPixelSize
                          alphaFrac:(double *)alphaFracOut
                             method:(NSString **)methodOut {
    if (alphaFracOut) *alphaFracOut = 0;
    if (methodOut) *methodOut = @"none";
    CGSize bounds = content.bounds.size;
    if (!content || bounds.width < 2 || bounds.height < 2) return nil;
    // 按槽像素尺寸截: 等比填满所需像素倍率, 不截全分辨率浪费主线程。
    CGFloat fillPx = MAX(slotPixelSize.width / bounds.width,
                         slotPixelSize.height / bounds.height);
    if (!(fillPx > 0.05)) fillPx = 0.5;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = MIN(fillPx, 2.0);
    format.opaque = NO;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc]
        initWithSize:bounds format:format];
    __block BOOL drew = NO;
    __block BOOL hosted = LCViewIsHostedScene(content, 0);
    UIImage *image = nil;
    @try {
        image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *c) {
            CGContextClearRect(c.CGContext, CGRectMake(0, 0, bounds.width, bounds.height));
            if (!hosted) {
                @try {
                    drew = [content drawViewHierarchyInRect:CGRectMake(0, 0, bounds.width, bounds.height)
                                         afterScreenUpdates:NO];
                } @catch (__unused NSException *exception) {
                    drew = NO;
                    hosted = YES; // 抛过一次就按 hosted 处理, 不再重试 drawHierarchy
                    LCPiPLog(@"guest capture drawHierarchy exception, layer fallback");
                }
            }
            if (!drew) {
                @try { [content.layer renderInContext:c.CGContext]; }
                @catch (__unused NSException *exception) {}
            }
        }];
    } @catch (__unused NSException *exception) {
        LCPiPLog(@"guest capture renderer exception, return nil");
        return nil;
    }
    if (!image || !image.CGImage) return nil;
    if (methodOut) *methodOut = drew ? @"drawHierarchy" : (hosted ? @"layerHosted" : @"layer");
    // 抽样 alpha 验空（32x32, 便宜）。
    const NSUInteger side = 32;
    uint8_t *pixels = calloc(side * side * 4, 1);
    if (!pixels) return image;
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef sampleCtx = CGBitmapContextCreate(pixels, side, side, 8,
        side * 4, cs,
        (CGBitmapInfo)(kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big));
    CGColorSpaceRelease(cs);
    if (!sampleCtx) { free(pixels); return image; }
    CGContextDrawImage(sampleCtx, CGRectMake(0, 0, side, side), image.CGImage);
    CGContextRelease(sampleCtx);
    NSUInteger opaque = 0;
    for (NSUInteger i = 0; i < side * side; i++) {
        if (pixels[i * 4 + 3] > 200) opaque++;
    }
    free(pixels);
    double alphaFrac = (double)opaque / (double)(side * side);
    if (alphaFracOut) *alphaFracOut = alphaFrac;
    if (alphaFrac < 0.05) return nil; // 空截帧, 露桌面垫底
    return image;
}

// 合成一帧三槽镜像（mac30 重写）:
// 画布 1611x956 左中右三槽各 537x956。垫底永远是宿主桌面快照
// aspect-fill（空槽/客体截空露桌面, 不黑不蓝）; 客体 drawViewHierarchy
// 等比填满裁进槽; JPEG 帧作次选; 无客体桌面高占满居中 + 垫底填满。
// 输出长边锁死 1152px: 旧版 format.scale 乘了存值 LCCanvasScale=0.75,
// 1152 被打成 864x512 实锤, 存值不再参与 PiP 合成倍率。
- (UIImage *)renderHostMirrorWithWindow:(UIWindow *)window
                           hostInWindow:(CGRect)hostInWindow
                                  holes:(NSArray<NSValue *> *)holes
                         useLayerRender:(BOOL)useLayerRender
                                  state:(UIApplicationState)state
                                    pts:(CFTimeInterval)pts
                                    seq:(NSUInteger)seq
                                   drew:(BOOL *)drewOut {
    (void)holes; (void)hostInWindow; // mac33 useLayerRender=兜底重渲时不再重复截客体
    (void)state; (void)pts;
    CGSize canvasSize = self.autoContainer.bounds.size;
    if (canvasSize.width < 2 || canvasSize.height < 2) {
        if (drewOut) *drewOut = NO;
        return nil;
    }
    UIImage *hostImage = [self cachedHostDesktopImageWithWindow:window
                                                          force:(seq <= 1)];
    NSMutableArray<UIView *> *guestViews = [NSMutableArray array];
    for (NSDictionary *entry in self.autoAttachedViews) {
        UIView *content = entry[@"view"];
        if (content && guestViews.count < 3) [guestViews addObject:content];
    }
    if (guestViews.count == 0) {
        // mac31 attach没挂上时直接从客窗取content截帧, 不只露桌布
        for (LCPiPWindowItem *item in self.autoItems) {
            UIView *c = item.decorated.appSceneVC.contentView;
            if (c && guestViews.count < 3) [guestViews addObject:c];
        }
    }
    NSMutableArray *guestImages = [NSMutableArray array];
    for (LCPiPWindowItem *item in self.autoItems) {
        if (guestImages.count >= 3) break;
        [guestImages addObject:(item.imageView.image && !item.imageView.hidden) ? item.imageView.image : [NSNull null]]; // mac32 保位不串槽
    }
    NSUInteger guestImageCount = 0;
    for (id gi in guestImages) if ([gi isKindOfClass:UIImage.class]) guestImageCount++;
    NSUInteger guestCount = MAX(guestViews.count, guestImageCount);

    CGFloat outScale = 1152.0 / MAX(canvasSize.width, canvasSize.height); // mac45 分辨率回升:836每槽279宽糊实锤,流畅靠节拍不靠砍像素
    CGFloat slotW = canvasSize.width / 3.0;
    CGSize slotPixelSize = CGSizeMake(slotW * outScale, canvasSize.height * outScale);

    // 客体先截好（验空后才贴）, 截空的槽只露桌面垫底。
    NSMutableArray *slotImages = [NSMutableArray arrayWithCapacity:3];
    for (NSInteger i = 0; i < 3; i++) {
        UIImage *slotImage = nil;
        // mac44 GPT A:有新鲜客体JPEG(<0.35s)跳过宿主重复drawHierarchy截帧
        LCPiPWindowItem *freshItem = i < (NSInteger)self.autoItems.count ? self.autoItems[i] : nil;
        BOOL freshJPEG = freshItem && freshItem.imageView.image && !freshItem.imageView.hidden &&
            CACurrentMediaTime() - freshItem.lastFramePTS < 0.35;
        if (!useLayerRender && !freshJPEG && i < (NSInteger)guestViews.count) {
            double alphaFrac = 0;
            NSString *method = nil;
            slotImage = [self captureGuestContentImage:guestViews[i]
                                         slotPixelSize:slotPixelSize
                                              alphaFrac:&alphaFrac
                                                 method:&method];
            if (seq <= 1 || (seq % 150) == 0) {
                LCPiPLog(@"guest capture slot=%ld bounds=%.0fx%.0f method=%@ alpha=%.3f ok=%d",
                         (long)i, guestViews[i].bounds.size.width,
                         guestViews[i].bounds.size.height, method,
                         alphaFrac, slotImage != nil);
            }
        }
        if (!slotImage && i < (NSInteger)guestImages.count &&
            [guestImages[i] isKindOfClass:UIImage.class]) {
            slotImage = guestImages[i];
        }
        [slotImages addObject:slotImage ?: [NSNull null]];
    }

    // mac47 直接按联合矩形合成,不再全画布渲染后裁切拷贝;比例先算供preferred同步。
    CGFloat aspectsPre[3]; CGFloat aspectSumPre = 0;
    for (NSInteger i = 0; i < 3; i++) {
        id o = slotImages[i];
        aspectsPre[i] = [o isKindOfClass:UIImage.class] && ((UIImage *)o).size.height > 2
            ? ((UIImage *)o).size.width / ((UIImage *)o).size.height : 0.55;
        aspectsPre[i] = MIN(MAX(aspectsPre[i], 0.35), 1.2);
        aspectSumPre += aspectsPre[i];
    }
    CGFloat commonHPre = MIN(canvasSize.height, canvasSize.width / MAX(aspectSumPre, 0.1));
    CGFloat unionWPre = aspectSumPre * commonHPre;
    CGSize renderSize = guestCount > 0 ? CGSizeMake(unionWPre, commonHPre) : canvasSize;
    if (guestCount > 0) [self syncPreferredToUnionAspect:aspectSumPre];
    // mac47 桌面垫底缓存:hostImage/联合尺寸不变就不每帧fill重画全图
    static UIImage *padCache = nil; static UIImage *padSrc = nil; static CGSize padSize = {0, 0};
    UIImage *padImage = nil;
    if (hostImage && guestCount > 0) {
        if (padCache && padSrc == hostImage &&
            fabs(padSize.width - renderSize.width) < 1 && fabs(padSize.height - renderSize.height) < 1) {
            padImage = padCache;
        } else {
            UIGraphicsImageRendererFormat *pf = [UIGraphicsImageRendererFormat defaultFormat];
            pf.scale = outScale; pf.opaque = YES;
            UIGraphicsImageRenderer *pr = [[UIGraphicsImageRenderer alloc] initWithSize:renderSize format:pf];
            CGFloat ox = (canvasSize.width - unionWPre) / 2;
            CGFloat oy = (canvasSize.height - commonHPre) / 2;
            padImage = [pr imageWithActions:^(UIGraphicsImageRendererContext *pc) {
                CGFloat fs = MAX(canvasSize.width / hostImage.size.width,
                                 canvasSize.height / hostImage.size.height);
                CGSize fd = CGSizeMake(hostImage.size.width * fs, hostImage.size.height * fs);
                [hostImage drawInRect:CGRectMake((canvasSize.width - fd.width) / 2 - ox,
                    (canvasSize.height - fd.height) / 2 - oy, fd.width, fd.height)];
            }];
            padCache = padImage; padSrc = hostImage; padSize = renderSize;
        }
    }
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = outScale;
    format.opaque = YES;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc]
        initWithSize:renderSize format:format];
    __block BOOL drew = hostImage != nil || guestCount > 0;
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGContextRef ctx = context.CGContext;
        if (padImage) {
            [padImage drawInRect:CGRectMake(0, 0, renderSize.width, renderSize.height)];
            CGContextTranslateCTM(ctx, -(canvasSize.width - unionWPre) / 2,
                                  -(canvasSize.height - commonHPre) / 2);
        } else if (hostImage) {
            CGFloat fs = MAX(canvasSize.width / hostImage.size.width,
                             canvasSize.height / hostImage.size.height);
            CGSize fd = CGSizeMake(hostImage.size.width * fs,
                                   hostImage.size.height * fs);
            [hostImage drawInRect:CGRectMake((canvasSize.width - fd.width) / 2,
                (canvasSize.height - fd.height) / 2, fd.width, fd.height)];
        } else {
            [[UIColor colorWithWhite:0.12 alpha:1] setFill];
            CGContextFillRect(ctx, CGRectMake(0, 0, canvasSize.width, canvasSize.height));
        }
        if (guestCount == 0) {
            // 无客体: 桌面等比高占满居中原样, 两侧垫底已填满不窄条。
            if (hostImage) {
                CGFloat is = canvasSize.height / hostImage.size.height;
                CGSize idd = CGSizeMake(hostImage.size.width * is, canvasSize.height);
                [hostImage drawInRect:CGRectMake((canvasSize.width - idd.width) / 2,
                    0, idd.width, idd.height)];
            }
            return;
        }
        // mac45 槽宽按各app比例不等宽:等宽493时宽比例app fit上下空149粉边。
        // 共同高=min(画布高,画布宽/比例和),每槽宽=比例*共同高,上下带最小化不裁主体。
        CGFloat aspects[3]; CGFloat aspectSum = 0;
        for (NSInteger i = 0; i < 3; i++) {
            id o = slotImages[i];
            aspects[i] = [o isKindOfClass:UIImage.class] && ((UIImage *)o).size.height > 2
                ? ((UIImage *)o).size.width / ((UIImage *)o).size.height : 0.55;
            aspects[i] = MIN(MAX(aspects[i], 0.35), 1.2);
            aspectSum += aspects[i];
        }
        CGFloat commonH = MIN(canvasSize.height, canvasSize.width / MAX(aspectSum, 0.1));
        // mac46 GPT adaptive canvas: union height=commonH, slots fill output height, no top/bottom crop band
        if ((seq % 150) == 0) LCPiPLog(@"slot geom canvas=%.0fx%.0f aspects=%.3f/%.3f/%.3f sum=%.3f commonH=%.0f crop=0", canvasSize.width, canvasSize.height, aspects[0], aspects[1], aspects[2], aspectSum, commonH);
        CGFloat slotX[4]; slotX[0] = (canvasSize.width - aspectSum * commonH) / 2;
        for (NSInteger i = 0; i < 3; i++) slotX[i + 1] = slotX[i] + aspects[i] * commonH;
        for (NSInteger i = 0; i < 3; i++) {
            id slotObj = slotImages[i];
            if (![slotObj isKindOfClass:UIImage.class]) {
                if (hostImage && !padImage) { // mac47 pad缓存已含桌面fill,空槽不重复draw
                    CGFloat ex0 = floor(slotX[i]);
                    CGFloat ex1 = floor(slotX[i + 1]);
                    CGRect eslot = CGRectMake(ex0, 0, ex1 - ex0, canvasSize.height);
                    CGContextSaveGState(ctx);
                    CGContextClipToRect(ctx, eslot);
                    CGFloat es = MAX((ex1 - ex0) / hostImage.size.width,
                                     canvasSize.height / hostImage.size.height); // mac44 空槽桌面fill填满槽(裁桌面不裁app),两app右槽不灰白空白
                    CGSize ed = CGSizeMake(hostImage.size.width * es,
                                           hostImage.size.height * es);
                    [hostImage drawInRect:CGRectMake(CGRectGetMidX(eslot) - ed.width / 2,
                        CGRectGetMidY(eslot) - ed.height / 2, ed.width, ed.height)];
                    CGContextRestoreGState(ctx);
                }
                continue;
            }
            UIImage *gi = slotObj;
            CGFloat sx0 = floor(slotX[i]);
            CGFloat sx1 = floor(slotX[i + 1]);
            CGRect slot = CGRectMake(sx0, (canvasSize.height - commonH) / 2, sx1 - sx0, commonH);
            CGContextSaveGState(ctx);
            CGContextClipToRect(ctx, slot);
            // mac44 去同图fill双画:fill垫底裁切图露在fit上下=用户看成中间裁切强拼,
            // 且每槽draw两遍烧主线程。空余露桌面垫底(已fill全画布,不白不裁主体)。
            CGFloat gs = MIN((sx1 - sx0) / gi.size.width,
                             commonH / gi.size.height); // mac45 不等宽槽完整不裁上下贴共同高
            CGSize gd = CGSizeMake(gi.size.width * gs, gi.size.height * gs);
            [gi drawInRect:CGRectMake(CGRectGetMidX(slot) - gd.width / 2,
                CGRectGetMidY(slot) - gd.height / 2, gd.width, gd.height)];
            CGContextRestoreGState(ctx);
        }
    }];
    if (drewOut) *drewOut = drew;
    return image; // mac47 已直接联合矩形合成,样本比例=联合比例
}

// 整容器实时镜像：tick 里截宿主 keyWindow 整窗合成宽画布喂镜像层（约 5fps，
// 客体下层 live view 本身是实时画面，镜像负责宿主界面+两侧面板）。
// mac16 修 mac15 冻结/白屏：旧版 state!=Active 直接跳过，PiP 切后台后
// 镜像永远停在最后一帧（两边空白、截图白）。现 PiP active 时后台也截帧：
// drawViewHierarchy 失败或白/空白帧则 layer renderInContext 兜底重渲，
// 两路都空白才保留上一好帧不刷屏；日志带帧序号/PTS/state/采样统计。
// PiP 没开且不在前台时仍跳过（不给系统后台自动起留口子，底线不变）。
// REV3 B stale 标记：帧龄>1s 显示「非实时 · 末帧 HH:mm:ss」，恢复撤标记。
- (void)updateStaleOverlay {
    if (!self.staleOverlayLabel) return;
    CFTimeInterval now = CACurrentMediaTime();
    CFTimeInterval lastPTS = MAX(self.hostMirrorLastGoodPTS, self.guestLastFramePTS);
    double age = lastPTS > 0 ? (double)(now - lastPTS) : -1;
    BOOL stale = self.pipController.isPictureInPictureActive &&
        ![self lcLiveDirectActive] && // mac33 live 直显是真实时, 不报末帧
        (lastPTS <= 0 || age > 1.0);
    self.staleOverlayLabel.hidden = !stale;
    if (stale) {
        NSDate *lastDate = lastPTS > 0
            ? [NSDate dateWithTimeIntervalSinceNow:-(age)] : nil;
        static NSDateFormatter *formatter = nil;
        static dispatch_once_t once;
        dispatch_once(&once, ^{
            formatter = [NSDateFormatter new];
            formatter.dateFormat = @"HH:mm:ss";
        });
        self.staleOverlayLabel.text = lastDate
            ? [NSString stringWithFormat:@"非实时 · 末帧 %@",
                  [formatter stringFromDate:lastDate]]
            : @"非实时 · 暂无帧";
    }
}

// mac20 独立时钟：每秒更新一次（tick 10fps 调用，秒变才写 label），
// 显示当前时间+宿主帧序号+客体帧序号，帧推进肉眼可验。
- (void)updateClockOverlay {
    if (!self.clockOverlayLabel) return;
    NSDate *nowDate = [NSDate date];
    NSInteger second = (NSInteger)nowDate.timeIntervalSince1970;
    if (second == self.lastClockSecond) return;
    self.lastClockSecond = second;
    static NSDateFormatter *formatter = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        formatter = [NSDateFormatter new];
        formatter.dateFormat = @"HH:mm:ss";
    });
    self.clockOverlayLabel.text = [NSString stringWithFormat:@"%@ 帧%lu/%lu",
        [formatter stringFromDate:nowDate],
        (unsigned long)self.hostMirrorFrameCount,
        (unsigned long)self.guestFrameSeq];
}

// mac20 宿主旋转/尺寸变：画布跟随窗口新尺寸重设（旧版画布 arm 时定死，
// 旋转后快照被旧画布裁切/留边）。guest live view 位置不强改（旋转时
// 宿主自己重排客窗，JPEG 贴图 rect 每 tick sync 跟随），只记日志。
- (void)resizeCanvasIfWindowChanged:(UIWindow *)window {
    if (!window || !self.autoContainer) return;
    // mac28 PiP 已开冻结画布尺寸/比例，不许中途翻跳闪窗。
    if (self.pipController.isPictureInPictureActive) return;
    CGSize win = window.bounds.size;
    CGSize canvas = self.autoContainer.bounds.size;
    if (win.width < 2 || win.height < 2) return;
    CGSize wantCanvas = LCWideCanvasSize(win);
    if (fabs(wantCanvas.width - canvas.width) < 2 &&
        fabs(wantCanvas.height - canvas.height) < 2 &&
        fabs(win.width - self.hostMirrorHostSize.width) < 2) return;
    LCPiPLog(@"host mirror canvas resize %.0fx%.0f -> %.0fx%.0f (window changed)",
             canvas.width, canvas.height, wantCanvas.width, wantCanvas.height);
    self.hostMirrorHostSize = win;
    self.hostMirrorCanvasOffsetX = LCWideCanvasOffsetX(win, wantCanvas);
    self.autoContentRect = CGRectMake(0, 0, wantCanvas.width, wantCanvas.height);
    self.autoContainer.bounds = CGRectMake(0, 0, wantCanvas.width, wantCanvas.height);
    self.hostMirrorView.frame = self.autoContainer.bounds;
    self.clockOverlayLabel.frame =
        CGRectMake(MAX(0, wantCanvas.width - 150), 12, 138, 24);
    [self applyAutoContainerScale];
    [self refreshAutoPiPOrientationIfNeeded:@"canvas-resize" force:YES];
}

// mac28 合成帧 -> CVPixelBufferPool -> CMSampleBuffer -> 真视频层。
// PTS 单调、DisplayImmediately、背压丢帧不排队；status failed 先 flush。
- (BOOL)enqueueSampleBufferImage:(UIImage *)image pts:(CFTimeInterval)pts {
    AVSampleBufferDisplayLayer *layer = self.autoPiPSampleView.sampleLayer;
    CGImageRef cgImage = image.CGImage;
    if (!layer || !cgImage) return NO;
    if (layer.status == AVQueuedSampleBufferRenderingStatusFailed) {
        LCPiPLog(@"sample layer failed, flush err=%@", layer.error);
        [layer flush];
    }
    if (!layer.isReadyForMoreMediaData) {
        self.autoPiPDropCount++;
        return NO;
    }
    size_t width = CGImageGetWidth(cgImage);
    size_t height = CGImageGetHeight(cgImage);
    if (width < 2 || height < 2) return NO;
    // 偶数尺寸对视频层更友好
    width &= ~(size_t)1; height &= ~(size_t)1;
    if (!self.autoPiPPixelPool ||
        (size_t)self.autoPiPPixelPoolSize.width != width ||
        (size_t)self.autoPiPPixelPoolSize.height != height) {
        if (self.autoPiPPixelPool) {
            CFRelease(self.autoPiPPixelPool);
            self.autoPiPPixelPool = NULL;
        }
        NSDictionary *attrs = @{
            (NSString *)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA),
            (NSString *)kCVPixelBufferWidthKey: @(width),
            (NSString *)kCVPixelBufferHeightKey: @(height),
            (NSString *)kCVPixelBufferIOSurfacePropertiesKey: @{},
            (NSString *)kCVPixelBufferCGImageCompatibilityKey: @YES,
            (NSString *)kCVPixelBufferCGBitmapContextCompatibilityKey: @YES,
        };
        CVPixelBufferPoolRef newPool = NULL;
        CVReturn pr = CVPixelBufferPoolCreate(kCFAllocatorDefault, NULL,
                                              (__bridge CFDictionaryRef)attrs,
                                              &newPool);
        self.autoPiPPixelPool = newPool;
        if (pr != kCVReturnSuccess || !self.autoPiPPixelPool) {
            LCPiPLog(@"sample pool create fail=%d %zux%zu", pr, width, height);
            return NO;
        }
        self.autoPiPPixelPoolSize = CGSizeMake(width, height);
    }
    CVPixelBufferRef pixelBuffer = NULL;
    CVReturn pr = CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault,
                                                     self.autoPiPPixelPool,
                                                     &pixelBuffer);
    if (pr != kCVReturnSuccess || !pixelBuffer) return NO;
    CVPixelBufferLockBaseAddress(pixelBuffer, 0);
    void *base = CVPixelBufferGetBaseAddress(pixelBuffer);
    size_t bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer);
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(
        base, width, height, 8, bytesPerRow, cs,
        (CGBitmapInfo)(kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little));
    CGColorSpaceRelease(cs);
    if (!ctx) {
        CVPixelBufferUnlockBaseAddress(pixelBuffer, 0);
        CVPixelBufferRelease(pixelBuffer);
        return NO;
    }
    CGContextSetRGBFillColor(ctx, 0.12, 0.12, 0.12, 1);
    CGContextFillRect(ctx, CGRectMake(0, 0, width, height));
    // 不翻Y: mac28 手动翻转真机实锤上下颠倒（桌面图标底排变顶排）,
    // 直画才是正的。mac30 全蓝期间方向未验, 靠 mac28 A/B 结论。
    CGContextDrawImage(ctx, CGRectMake(0, 0, width, height), cgImage);
    CGContextRelease(ctx);
    CVPixelBufferUnlockBaseAddress(pixelBuffer, 0);

    CMVideoFormatDescriptionRef format = NULL;
    OSStatus st = CMVideoFormatDescriptionCreateForImageBuffer(
        kCFAllocatorDefault, pixelBuffer, &format);
    if (st != noErr || !format) {
        CVPixelBufferRelease(pixelBuffer);
        return NO;
    }
    // PTS 严格单调: 同毫秒/回退的 pts 会让视频层丢帧抽搐。
    if (pts <= self.lastEnqueuedPTS) pts = self.lastEnqueuedPTS + (1.0 / 15.0);
    self.lastEnqueuedPTS = pts;
    // mac44 GPT C真实节拍:duration用真实产帧间隔,旧写死1/15与实际10.5/6fps脱节更卡
    static CFTimeInterval lastEnqueueWall = 0;
    CFTimeInterval wallNow = CACurrentMediaTime();
    double durSec = lastEnqueueWall > 0 ? wallNow - lastEnqueueWall : (1.0 / 15.0);
    lastEnqueueWall = wallNow;
    durSec = MIN(MAX(durSec, 1.0 / 30.0), 1.0 / 5.0);
    CMSampleTimingInfo timing = {
        .duration = CMTimeMakeWithSeconds(durSec, 600),
        .presentationTimeStamp = CMTimeMakeWithSeconds(pts, 600),
        .decodeTimeStamp = kCMTimeInvalid,
    };
    CMSampleBufferRef sample = NULL;
    st = CMSampleBufferCreateReadyWithImageBuffer(
        kCFAllocatorDefault, pixelBuffer, format, &timing, &sample);
    CFRelease(format);
    CVPixelBufferRelease(pixelBuffer);
    if (st != noErr || !sample) return NO;
    CFArrayRef attachments = CMSampleBufferGetSampleAttachmentsArray(sample, YES);
    if (attachments && CFArrayGetCount(attachments) > 0) {
        CFMutableDictionaryRef dict =
            (CFMutableDictionaryRef)CFArrayGetValueAtIndex(attachments, 0);
        CFDictionarySetValue(dict, kCMSampleAttachmentKey_DisplayImmediately,
                             kCFBooleanTrue);
    }
    [layer enqueueSampleBuffer:sample];
    CFRelease(sample);
    self.autoPiPEnqueueCount++;
    if (self.autoPiPEnqueueCount == 1 || (self.autoPiPEnqueueCount % 150) == 0) {
        CFTimeInterval logNow = CACurrentMediaTime();
        double fps = 0;
        if (self.lastEnqueueLogAt > 0 && logNow > self.lastEnqueueLogAt) {
            fps = (double)(self.autoPiPEnqueueCount - self.lastEnqueueLogCount) /
                  (logNow - self.lastEnqueueLogAt);
        }
        self.lastEnqueueLogAt = logNow;
        self.lastEnqueueLogCount = self.autoPiPEnqueueCount;
        LCPiPLog(@"sample enqueue=%lu drops=%lu size=%zux%zu fps=%.1f status=%ld ready=%d",
                 (unsigned long)self.autoPiPEnqueueCount,
                 (unsigned long)self.autoPiPDropCount, width, height, fps,
                 (long)layer.status, layer.isReadyForMoreMediaData);
    }
    return YES;
}


// mac47 GPT: preferred跟联合比例走。mac46样本1.660塞进冻结窗1.548=上下黑边9pt实锤。
// 开播前比例差>3%就改报;PiP已开只在差>3%且距上次>5s改报一次(app数变化),
// 不重走mac28 preferredSet=230闪小路。桌面槽保留计入联合,样本同比例无黑边不裁。
- (void)syncPreferredToUnionAspect:(CGFloat)unionAspect {
    if (!self.pipVideoCallViewController || unionAspect < 0.5 || unionAspect > 3.0) return;
    CGSize cur = self.pipVideoCallViewController.preferredContentSize;
    if (cur.height < 2) return;
    CGFloat curAspect = cur.width / cur.height;
    if (fabs(unionAspect - curAspect) / curAspect <= 0.03) return;
    static CFTimeInterval lastUnionPreferredAt = 0;
    CFTimeInterval now = CACurrentMediaTime();
    BOOL active = self.pipController.isPictureInPictureActive;
    if (active && now - lastUnionPreferredAt < 5.0) return;
    lastUnionPreferredAt = now;
    CGSize want = CGSizeMake(1099.0, 1099.0 / unionAspect);
    self.pipVideoCallViewController.preferredContentSize = want;
    self.autoPreferredSetCount++;
    LCPiPLog(@"preferred union ratio=%.3f want=%.0fx%.0f got=%.0fx%.0f active=%d preferredSet=%ld",
             unionAspect, want.width, want.height,
             self.pipVideoCallViewController.view.bounds.size.width,
             self.pipVideoCallViewController.view.bounds.size.height,
             active, (long)self.autoPreferredSetCount);
}

- (void)captureHostMirrorFrameForce:(BOOL)force {
    if (!self.autoPipMode || !self.autoContainer || !self.hostMirrorView) return;
    // mac33 live 直显砍合成截帧一路: 客体 live view 本身就是画面,
    // hostMirror/sample 已隐藏, 再 15fps 合成纯烧内存招 jetsam。
    // 只留时钟/stale 刷新; willStop detach 后 force 补帧不受影响
    // (detach 先清 attached)。
    if ([self lcLiveDirectActive]) {
        [self updateClockOverlay];
        return;
    }
    CFTimeInterval now = CACurrentMediaTime();
    if (!force && now - self.hostMirrorLastCaptureAt < (1.0 / 20.0)) return; // mac46 gate20 guest15 true frames headroom
    UIApplicationState state = [UIApplication sharedApplication].applicationState;
    BOOL pipActive = self.pipController.isPictureInPictureActive;
    UIWindow *window = [self lcKeyWindow];
    if ((!pipActive && state != UIApplicationStateActive) || !window ||
        window.bounds.size.width < 2 || window.bounds.size.height < 2) {
        self.hostMirrorSkipCount++;
        if (now - self.hostMirrorLastSkipLogAt > 5.0) {
            self.hostMirrorLastSkipLogAt = now;
            LCPiPLog(@"host mirror skip: seq=%lu pts=%.3f state=%ld pipActive=%d window=%@ keep last good frame=%lu lastGoodPTS=%.3f skips=%lu",
                     (unsigned long)self.hostMirrorAttemptSeq, now, (long)state, pipActive,
                     window ? NSStringFromCGSize(window.bounds.size) : @"nil",
                     (unsigned long)self.hostMirrorFrameCount, self.hostMirrorLastGoodPTS,
                     (unsigned long)self.hostMirrorSkipCount);
        }
        [self updateClockOverlay]; // 跳帧时时钟照走，不冻
        return;
    }
    // mac44 GPT A静态保持:后台PiP客体无新帧(guestSeq未涨)不重合成不重喂同一张图,
    // 视频层保留末帧;有新帧立刻恢复。静态槽反复合成是掉6fps主因之一。
    // mac45 去重不停喂:静态时5fps心跳重合成喂帧保节拍,旧版44秒0帧=冻死观感
    if (!force && pipActive && state != UIApplicationStateActive &&
        self.hostMirrorLastGoodImage && self.hostMirrorFrameCount > 0 &&
        self.guestFrameSeq == self.guestSeqAtLastGood &&
        now - self.hostMirrorLastGoodPTS < 0.2) {
        static NSUInteger staticSkips = 0; static CFTimeInterval lastStaticLogAt = 0;
        staticSkips++;
        if (now - lastStaticLogAt > 10.0) {
            lastStaticLogAt = now;
            LCPiPLog(@"perf static-hold skips=%lu guestSeq=%lu (no recompose)", (unsigned long)staticSkips, (unsigned long)self.guestFrameSeq);
        }
        [self updateClockOverlay];
        return;
    }
    [self resizeCanvasIfWindowChanged:window];
    CGSize canvasSize = self.autoContainer.bounds.size;
    if (canvasSize.width < 2 || canvasSize.height < 2) return;
    self.hostMirrorLastCaptureAt = now;
    NSUInteger seq = ++self.hostMirrorAttemptSeq;
    CGSize hostSize = self.hostMirrorHostSize;
    if (hostSize.width < 2 || hostSize.height < 2) hostSize = canvasSize;
    CGRect hostRect = CGRectMake(0, 0, canvasSize.width, canvasSize.height); // mac29 全画布判定
    UIView *host = [self autoHostView];
    CGRect hostInWindow = host ? [host convertRect:host.bounds toView:nil] : window.bounds;
    NSMutableArray<NSValue *> *holes = [NSMutableArray array];
    // REV3 B: 有 JPEG 帧的客体走合成贴图，不挖洞；无帧才挖洞透 live view。
    NSMutableSet<NSNumber *> *framedPids = [NSMutableSet set];
    for (LCPiPWindowItem *item in self.autoItems) {
        if (item.imageView.image && !item.imageView.hidden) {
            [framedPids addObject:@(item.decorated.appSceneVC.pid)];
        }
    }
    for (NSDictionary *entry in self.autoAttachedViews) {
        UIView *content = entry[@"view"];
        BOOL hasFrame = NO;
        for (LCPiPWindowItem *item in self.autoItems) {
            if (item.decorated.appSceneVC.contentView == content &&
                item.imageView.image && !item.imageView.hidden) {
                hasFrame = YES;
                break;
            }
        }
        if (hasFrame) continue;
        CGRect hole = [self hostMirrorHoleRectForEntry:entry];
        if (CGRectIsNull(hole)) continue;
        hole = CGRectIntersection(CGRectInset(hole, -1, -1), CGRectMake(0,0,canvasSize.width,canvasSize.height)); // mac26 三屏洞全画布
        if (!CGRectIsNull(hole) && hole.size.width >= 2 && hole.size.height >= 2) {
            [holes addObject:[NSValue valueWithCGRect:hole]];
        }
    }
    (void)framedPids;
    BOOL drew = NO;
    CFTimeInterval composeStart = CACurrentMediaTime();
    UIImage *image = [self renderHostMirrorWithWindow:window hostInWindow:hostInWindow
                                                holes:holes useLayerRender:NO
                                                state:state pts:now seq:seq drew:&drew];
    {   // mac44 阶段耗时诊断:合成avg/max每75帧一行,不刷屏
        static double composeSumMs = 0, composeMaxMs = 0; static NSUInteger composeN = 0, composeSpikes = 0;
        double ms = (CACurrentMediaTime() - composeStart) * 1000.0;
        composeSumMs += ms; composeMaxMs = MAX(composeMaxMs, ms); composeN++;
        if (ms > 40.0) composeSpikes++; // mac47 长尾计数:avg够尖峰卡才是观感掉帧
        if (composeN >= 75) {
            LCPiPLog(@"perf compose avgMs=%.1f maxMs=%.1f spikes40=%lu guestSeq=%lu enqueue=%lu", composeSumMs / composeN, composeMaxMs, (unsigned long)composeSpikes, (unsigned long)self.guestFrameSeq, (unsigned long)self.autoPiPEnqueueCount);
            composeSumMs = 0; composeMaxMs = 0; composeN = 0; composeSpikes = 0;
        }
    }
    double whiteFrac = 0, mean = 0, std = 0, opaqueFrac = 1;
    // mac28 空白全图采样降为每5帧一次（PiP 已开且有好帧时），省主线程。
    BOOL skipBlankScan = pipActive && self.hostMirrorLastGoodImage &&
                         (seq % 30) != 0; // mac30 采样降频保15fps
    BOOL blank = !drew || !image || (!skipBlankScan &&
        [self hostMirrorImageIsBlank:image centerRect:hostRect canvasSize:canvasSize
                            hasHoles:holes.count > 0 whiteFrac:&whiteFrac
                                mean:&mean std:&std opaqueFrac:&opaqueFrac]);
    NSString *method = @"drawHierarchy";
    if (!drew || !image) { // mac25 只真失败才兜底重渲，空白启发式不再双重渲染拖帧
        // 兜底：layer renderInContext 重渲一帧（后台主靠这条）。
        BOOL drewFallback = NO;
        UIImage *fallback = [self renderHostMirrorWithWindow:window hostInWindow:hostInWindow
                                                       holes:holes useLayerRender:YES
                                                       state:state pts:now seq:seq
                                                        drew:&drewFallback];
        double fbWhite = 0, fbMean = 0, fbStd = 0, fbOpaque = 0;
        BOOL fallbackBlank = !drewFallback || !fallback ||
            [self hostMirrorImageIsBlank:fallback centerRect:hostRect canvasSize:canvasSize
                                hasHoles:holes.count > 0 whiteFrac:&fbWhite
                                    mean:&fbMean std:&fbStd opaqueFrac:&fbOpaque];
        if (!fallbackBlank) {
            image = fallback;
            blank = NO;
            method = @"layerRender";
            whiteFrac = fbWhite; mean = fbMean; std = fbStd; opaqueFrac = fbOpaque;
            if (now - self.hostMirrorLastSkipLogAt > 5.0) {
                self.hostMirrorLastSkipLogAt = now;
                LCPiPLog(@"host mirror fallback ok: seq=%lu pts=%.3f state=%ld pipActive=%d method=layerRender white=%.3f mean=%.3f std=%.3f opaque=%.3f holes=%lu",
                         (unsigned long)seq, now, (long)state, pipActive,
                         whiteFrac, mean, std, opaqueFrac, (unsigned long)holes.count);
            }
        } else {
            whiteFrac = fbWhite; mean = fbMean; std = fbStd; opaqueFrac = fbOpaque;
            method = @"drawHierarchy+layerRender";
            if (fallback) image = fallback; // 兜底帧优先，空白接受时用它
        }
    }
    if (blank && image) {
        // mac20 冻帧根治：空白判定会误杀真白页（设置页近全白）与
        // 后台 layer 树帧，旧版无限拒绝=永远停在上一好帧（时钟冻、
        // 两侧深色）。连续拒绝到阈值且画面不透明（真渲染内容）就
        // 接受当前帧；客体已有新 JPEG 帧时提前接受（多窗口实时优先）；
        // 尚无好帧时更早接受，不停在深色占位。透明/纯黑均匀帧
        // (opaque 低) 仍拒绝，stale 标记如实报帧龄。
        self.hostMirrorConsecutiveBlank++;
        BOOL guestAdvanced = self.guestFrameSeq > self.guestSeqAtLastGood;
        NSUInteger threshold = !self.hostMirrorLastGoodImage ? 2
            : guestAdvanced ? 3 : 8;
        if (opaqueFrac > 0.5 &&
            self.hostMirrorConsecutiveBlank >= threshold) {
            LCPiPLog(@"host mirror blank accept: seq=%lu streak=%lu guestAdvanced=%d opaque=%.3f white=%.3f method=%@ (accept current frame, no freeze)",
                     (unsigned long)seq,
                     (unsigned long)self.hostMirrorConsecutiveBlank,
                     guestAdvanced, opaqueFrac, whiteFrac, method);
            blank = NO;
            method = [method stringByAppendingString:@"+blankAccept"];
        }
    }
    if (blank || !image) {
        self.hostMirrorSkipCount++;
        if (now - self.hostMirrorLastSkipLogAt > 2.0) {
            self.hostMirrorLastSkipLogAt = now;
            LCPiPLog(@"host mirror blank reject: seq=%lu pts=%.3f state=%ld pipActive=%d method=%@ white=%.3f mean=%.3f std=%.3f opaque=%.3f holes=%lu keep last good frame=%lu lastGoodPTS=%.3f skips=%lu",
                     (unsigned long)seq, now, (long)state, pipActive, method,
                     whiteFrac, mean, std, opaqueFrac, (unsigned long)holes.count,
                     (unsigned long)self.hostMirrorFrameCount, self.hostMirrorLastGoodPTS,
                     (unsigned long)self.hostMirrorSkipCount);
        }
        [self updateStaleOverlay];
        [self updateClockOverlay]; // 拒绝帧时时钟照走
        return; // 保留上一好帧，绝不刷白；stale 标记如实显示帧龄
    }
    if (self.hostMirrorFrameCount == 0) self.hostMirrorView.image = image;
    [self enqueueSampleBufferImage:image pts:now];
    self.hostMirrorLastGoodImage = image;
    self.hostMirrorLastGoodPTS = now;
    self.hostMirrorConsecutiveBlank = 0;
    self.guestSeqAtLastGood = self.guestFrameSeq;
    // mac28 不再每帧 bringSubviewToFront 镜像/标签（普通视图合成成本+盖视频层）。
    [self updateStaleOverlay];
    self.hostMirrorFrameCount++;
    [self updateClockOverlay];
    // 帧序号推进日志：每 10 帧一条（约 1.8 秒），带客体序号与时钟，
    // 冻没冻看日志序号走不走，不再 60 帧一条看不出停滞。
    if (self.hostMirrorFrameCount == 1 || (self.hostMirrorFrameCount % 10) == 0) {
        LCPiPLog(@"host mirror frame=%lu seq=%lu guestSeq=%lu pts=%.3f clock=%@ state=%ld pipActive=%d method=%@ canvas=%.0fx%.0f host=%.0fx%.0f offsetX=%.0f holes=%lu white=%.3f opaque=%.3f",
                 (unsigned long)self.hostMirrorFrameCount, (unsigned long)seq,
                 (unsigned long)self.guestFrameSeq, now,
                 self.clockOverlayLabel.text ?: @"-", (long)state, pipActive, method,
                 canvasSize.width, canvasSize.height, hostSize.width, hostSize.height,
                 self.hostMirrorCanvasOffsetX, (unsigned long)holes.count,
                 whiteFrac, opaqueFrac);
    }
}

- (void)captureAutoPiPFrames {
    // tick 只做存活探针：不再重摆 live view、不再同步镜像槽位，
    // 缩放唯一事实源是 bounds KVO -> applyAutoContainerScale。
    if (!self.autoPipMode) return;
    CFTimeInterval now = CACurrentMediaTime();
    if (![UIApplication sharedApplication].protectedDataAvailable) {
        // 息屏降载：不跑锁定轮询/方向检查，只 30s 探针 + 60s 诊断，少抢内存。
        if (now - self.autoLastProbe > 30.0) {
            self.autoLastProbe = now;
            [self logKeepAliveDiag:@"screen-off-tick"];
        }
        return;
    }
    [self pollLockPinchSize];
    // PiP 期间每 1s 查客体 scene 前台钉（系统覆写了就重钉，assert 内部节流日志）。
    if (now - self.autoLastFgPinCheck > 1.0) {
        self.autoLastFgPinCheck = now;
        [self assertAllGuestsForeground:@"pip-tick"];
    }
    // 跟随方向：PiP 开着时每 0.5s 看客窗比例，feed 竖 -> 视频横就动态改报。
    // mac28 PiP 期间 preferred/画布冻结，tick 不再查方向改报。
    // REV3 B: 每 tick 读 decorated 列表跟随客体开/关/移动（sync 增删
    // item 并更新 rect/z 序），并轮询镜像文件补帧。
    // mac30 sync/poll 降到1Hz，截帧tick不被目录遍历/convertRect拖抽
    static CFTimeInterval lastSyncPoll = 0;
    if (now - lastSyncPoll > 1.0) { lastSyncPoll = now; [self syncAutoPiPItems];
    }
    [self pollMirrorFiles]; // mac40 客体帧每tick读,旧1Hz=客体画面1fps假死
    {   // mac42 宿主心跳文件:客体看新鲜度判全速,不单靠defaults suite
        static CFTimeInterval lastAliveAt = 0;
        if (now - lastAliveAt > 1.0) {
            lastAliveAt = now;
            NSString *dir = [self mirrorDirectory];
            if (dir) {
                [[NSFileManager defaultManager] createDirectoryAtPath:dir
                    withIntermediateDirectories:YES attributes:nil error:nil];
                [[NSString stringWithFormat:@"%.3f", now] writeToFile:
                    [dir stringByAppendingPathComponent:@"host-alive"]
                    atomically:YES encoding:NSUTF8StringEncoding error:nil];
            }
        }
    }
    // mac36 槽位对账1Hz->4Hz: 摩天轮转顺序跟换+空槽桌面刷图跟手,
    // 返回transform漂移自愈也更快。attach内部空槽0.2秒节流防截帧烧。
    static CFTimeInterval lastAttachReconcile = 0;
    if (now - lastAttachReconcile > 0.25) {
        lastAttachReconcile = now;
        if (self.pipController.isPictureInPictureActive && self.autoLiveViews) [self attachLiveViews];
    }
    // 整容器镜像：前台实时截宿主整窗；PiP active 时后台也截（方法内判定+日志，
    // 白/空白帧保留上一好帧），不再后台冻结。
    [self captureHostMirrorFrameForce:NO];
    [self updateStaleOverlay];
    [self updateClockOverlay];
    if (now - self.autoLastProbe > 5.0) {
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
    // 切后台绝不自动起：重试/KVO 在后台触发时直接放弃。只能前台手动点 dock 开。
    if ([UIApplication sharedApplication].applicationState != UIApplicationStateActive) {
        LCPiPLog(@"start(%@) aborted: app not active (state=%ld), no background auto-start",
                 reason, (long)[UIApplication sharedApplication].applicationState);
        self.autoPendingStart = NO;
        return;
    }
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
    [self refreshAutoPiPOrientationIfNeeded:@"start" force:YES];
    [self configurePiPAudioSession];
    self.autoLastError = nil;
    self.autoStartAttemptTime = CACurrentMediaTime();
    LCPiPLog(@"start(%@): possible=%d windows=%lu frames=%lu", reason,
             self.pipController.isPictureInPicturePossible, (unsigned long)self.autoItems.count,
             (unsigned long)self.autoFrameCount);
    [self.pipController startPictureInPicture];
}

// 预热已删：arm 过的 controller 常驻 + 全屏 source view，切后台会被系统自动起 PiP。
// 保留空方法兼容旧调用方；arm 只发生在 startAutoPiP 手动路径内。
- (void)prepareAutoPiP {
    LCPiPLog(@"prepareAutoPiP ignored: no warm-up, manual start only");
}

- (void)startAutoPiP {
    LCPiPLog(@"startAutoPiP called (manual)");
    if ([UIApplication sharedApplication].applicationState != UIApplicationStateActive) {
        self.pendingManualStartAt = CACurrentMediaTime();
        LCPiPLog(@"startAutoPiP pending: app not active, retry on becomeActive");
        return;
    }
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
            if ([UIApplication sharedApplication].applicationState != UIApplicationStateActive) {
                LCPiPLog(@"retry aborted: app not active, no background auto-start");
                strongSelf.autoPendingStart = NO;
                return;
            }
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
        self.pipVideoCallViewController.preferredContentSize = LCPiPPreferredSize(vc.view.bounds.size, NO);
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
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            if ([UIApplication sharedApplication].applicationState != UIApplicationStateActive) {
                LCPiPLog(@"single-app start aborted: app not active, no background auto-start");
                return;
            }
            LCPiPLog(@"single-app startPictureInPicture (manual menu)");
            [self.pipController startPictureInPicture];
        });
    });
}

// 进后台硬保险：PiP 没手动开着（也没在手动开启过渡中）就销毁常驻 controller，
// 系统切后台自动起无从下手。手动开着的 PiP 切后台继续，不受影响。
- (void)handleMemoryWarning {
    // mac33 内存警告真释放: 帧缓存 + lastGood + 桌面快照 + 各槽 JPEG
    // 帧图全放(旧版只清 frameCache, lastGood/桌面图常驻)。水/图标
    // 物理在 LCAppListView 自行监听同一通知释放。
    NSUInteger cached = self.autoFrameCache.count;
    [self.autoFrameCache removeAllObjects];
    [self.autoMirrorStamps removeAllObjects];
    BOOL hadLastGood = self.hostMirrorLastGoodImage != nil;
    self.hostMirrorLastGoodImage = nil;
    self.hostMirrorLastGoodPTS = 0;
    self.cachedHostImage = nil;
    self.cachedHostImageAt = 0;
    NSUInteger itemFrames = 0;
    for (LCPiPWindowItem *item in self.autoItems) {
        if (item.imageView.image) { item.imageView.image = nil; itemFrames++; }
    }
    LCPiPLog(@"memory warning: cleared frameCache=%lu lastGood=%d desktop=1 itemFrames=%lu",
             (unsigned long)cached, hadLastGood, (unsigned long)itemFrames);
    [self logKeepAliveDiag:@"memory-warning"];
}
- (void)handleProtectedDataUnavailable {
    // 息屏：镜像/续期降载，客体继续跑；宿主 tick 在 capture 里同步降频。
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    [defaults setBool:YES forKey:@"LCMirrorLowPower"];
    [defaults synchronize];
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR("com.kdt.livecontainer.mirror"), NULL, NULL, YES);
    [self logKeepAliveDiag:@"screen-off"];
}
- (void)handleProtectedDataAvailable {
    NSUserDefaults *defaults = NSUserDefaults.lcSharedDefaults;
    [defaults setBool:NO forKey:@"LCMirrorLowPower"];
    [defaults synchronize];
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR("com.kdt.livecontainer.mirror"), NULL, NULL, YES);
    [self logKeepAliveDiag:@"screen-on"];
}
- (void)handleWillResignActive {
    // 宿主将失活（切邮件/下拉等）：先把客体 scene 钉住再让系统传播。
    [self assertAllGuestsForeground:@"host-resign"];
    [self logKeepAliveDiag:@"resign"];
}
- (void)handleWillEnterForeground {
    [self assertAllGuestsForeground:@"host-foreground"];
    [self logKeepAliveDiag:@"foreground"];
    [self installThreeFingerSwipeUp]; // 窗口可能已换，回前台补装三指上滑
}
- (void)handleDidEnterBackground {
    [self assertAllGuestsForeground:@"host-background"];
    [self logKeepAliveDiag:@"background"];
    if (!self.pipController || self.pipController.isPictureInPictureActive || self.autoTransitionStarted) return;
    LCPiPLog(@"didEnterBackground: PiP not active, destroying idle controller (auto=%d)", self.autoPipMode);
    self.autoPendingStart = NO;
    if (self.autoPipMode) {
        [self restoreAutoPiP];
        [self notifyAutoPiPState];
        return;
    }
    if (self.displayingVC) {
        [self pictureInPictureControllerDidStopPictureInPicture:self.pipController];
    } else {
        [self stopObservingPiPBounds];
        self.pipVideoCallContentView = nil;
        self.pipVideoCallViewController = nil;
        self.pipController = nil;
    }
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
    [self.staleOverlayLabel removeFromSuperview];
    self.staleOverlayLabel = nil;
    [self.clockOverlayLabel removeFromSuperview];
    self.clockOverlayLabel = nil;
    self.lastClockSecond = -1;
    self.hostMirrorConsecutiveBlank = 0;
    self.guestSeqAtLastGood = 0;
    [self.hostMirrorView removeFromSuperview];
    self.hostMirrorView = nil;
    [self.autoPiPSampleView.sampleLayer flush];
    [self.autoPiPSampleView removeFromSuperview];
    self.autoPiPSampleView = nil;
    if (self.autoPiPPixelPool) {
        CFRelease(self.autoPiPPixelPool);
        self.autoPiPPixelPool = NULL;
        self.autoPiPPixelPoolSize = CGSizeZero;
    }
    [self applyAudioSessionMicDemand:LCMicHostRelayOrProbeOn() pipActive:NO];
    self.cachedHostImage = nil;
    self.cachedHostImageAt = 0;
    self.lastEnqueuedPTS = 0;
    self.hostMirrorFrameCount = 0;
    self.hostMirrorSkipCount = 0;
    self.hostMirrorLastCaptureAt = 0;
    self.hostMirrorLastSkipLogAt = 0;
    self.hostMirrorHostSize = CGSizeZero;
    self.hostMirrorCanvasOffsetX = 0;
    self.hostMirrorAttemptSeq = 0;
    self.hostMirrorLastGoodImage = nil;
    self.hostMirrorLastGoodPTS = 0;
    [self.autoContainer removeFromSuperview];
    self.autoContainer = nil;
    self.autoPiPWindow = nil;
    self.autoPipSaved = nil;
    self.autoPipMode = NO;
    self.autoArmed = NO;
    self.autoContentRect = CGRectZero;
    self.autoReportedAspect = 0;
    self.autoPendingStart = NO;
    self.autoTransitionStarted = NO;
    [self resetLockPinchState];
    if (self.pipController) {
        @try {
            [self.pipController removeObserver:self forKeyPath:@"isPictureInPicturePossible"];
        } @catch (__unused NSException *exception) {
        }
    }
    [self stopObservingPiPBounds];
    // 停了无条件销毁 controller：video-call 型 PiP 的 source view 全屏时，
    // canStart...=NO 拦不住系统切后台自动起；controller 不存在才绝不自动起。
    self.pipVideoCallContentView = nil;
    self.pipVideoCallViewController = nil;
    self.pipController = nil;
    self.displayingVC = nil;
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
    [self.autoFrameCache removeAllObjects];
}

- (void)stopPiP {
    if (self.autoPipMode && !self.pipController.isPictureInPictureActive) {
        // 已 arm 未起时手动关：直接销毁，不留常驻 controller 给系统自动起。
        self.autoPendingStart = NO;
        [self restoreAutoPiP];
        [self notifyAutoPiPState];
        return;
    }
    [self.pipController stopPictureInPicture];
}

// PIP delegate
- (void)pictureInPictureControllerWillStartPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    if (self.autoPipMode) {
        self.autoTransitionStarted = YES;
        if (self.autoLiveViews) {
            [self attachLiveViews];
            [self refreshAutoPiPOrientationIfNeeded:@"willStart" force:NO];
            [self applyAutoContainerScale];
        }
        // 客体已搬进容器，立刻重截整容器并挖洞，开窗动画里就是整界面+客体。
        [self captureHostMirrorFrameForce:YES];
        LCPiPLog(@"willStart (auto)");
        return;
    }
    self.autoTransitionStarted = YES;
    LCPiPLog(@"willStart (auto=0) appState=%ld want=%.0fx%.0f",
             (long)[UIApplication sharedApplication].applicationState,
             self.pipVideoCallViewController.preferredContentSize.width,
             self.pipVideoCallViewController.preferredContentSize.height);
    [self.displayingDecoratedVC minimizeWindowPiP];
    if(self.displayingVC.usesHostingControllerAPI) {
        self.pipVideoCallContentView.frame = CGRectMake(0, 0, self.displayingVC.view.bounds.size.width, self.displayingVC.view.bounds.size.height);
        self.pipVideoCallViewController.additionalSafeAreaInsets = self.displayingVC.view.safeAreaInsets;
        [self.pipVideoCallContentView addSubview:self.displayingVC.contentView];
    } else {
        self.displayingVC.contentView.frame = CGRectMake(0, 0, self.displayingVC.view.bounds.size.width, self.displayingVC.view.bounds.size.height);
    }
    [self.pipVideoCallViewController.view addSubview:self.pipVideoCallContentView];
    [self observePiPBoundsOnce];
    self.pipVideoCallViewController.preferredContentSize =
        LCPiPPreferredSize(self.displayingVC.view.bounds.size, NO);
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
            NSInteger attached = [self attachLiveViews];
            if (attached == 0) {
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
        [self captureHostMirrorFrameForce:YES];
        [self startAutoFramePipeline];
        [self endAutoBackgroundTask];
        // 恢复 AutoPiP v10 删掉的镜像标志写入：guest 侧 LivePlugIn 靠它全速推流，
        // AutoClick 的画中画保活也靠它识别镜像态。不写则 LCMirrorActive 恒 NO。
        [self broadcastMirrorActive:YES];
        CGSize pipBounds = self.pipVideoCallViewController.view.bounds.size;
        CGSize want = self.pipVideoCallViewController.preferredContentSize;
        [self refreshAutoPiPOrientationIfNeeded:@"didStart" force:NO];
        CGSize containerSize = self.autoContentRect.size;
        CGFloat logScale = (containerSize.width >= 2 && containerSize.height >= 2)
            ? MIN(pipBounds.width / containerSize.width, pipBounds.height / containerSize.height) : 0;
        LCPiPLog(@"PiP did start (auto), windows=%lu large=%d tier=%ld zoomX=%.2f zoomY=%.2f auto=%d orient=%@ want=%.0fx%.0f got=%.0fx%.0f scale=%.3f preferredSet=%ld preferredSkippedSame=%ld screen=%.0fx%.0f",
                 (unsigned long)self.autoItems.count, LCLargeWindowEnabled(), (long)LCPiPAspectTier(), LCPiPZoomXSetting(), LCPiPZoomYSetting(), LCPiPZoomAutoEnabled(),
                 LCPiPOrientationName(containerSize),
                 want.width, want.height,
                 pipBounds.width, pipBounds.height, logScale,
                 (long)self.autoPreferredSetCount, (long)self.autoPreferredSkippedCount,
                 UIScreen.mainScreen.bounds.size.width, UIScreen.mainScreen.bounds.size.height);
        [self notifyAutoPiPState];
        return;
    }
    self.autoTransitionStarted = NO;
    CGSize pipBounds = self.pipVideoCallViewController.view.bounds.size;
    CGSize want = self.pipVideoCallViewController.preferredContentSize;
    LCPiPLog(@"PiP did start (auto=0), appState=%ld want=%.0fx%.0f got=%.0fx%.0f",
             (long)[UIApplication sharedApplication].applicationState,
             want.width, want.height, pipBounds.width, pipBounds.height);
}

- (void)pictureInPictureControllerWillStopPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    if (self.autoPipMode) {
        LCPiPLog(@"willStop (auto)");
        if (self.autoLiveViews) [self detachLiveViews];
        // 客体已回宿主窗口：补截一帧无洞整容器，关闭动画不露黑洞；
        // PiP 尚 active，后台也截，白帧则保留上一好帧。
        [self captureHostMirrorFrameForce:YES];
        return;
    }
    LCPiPLog(@"willStop (auto=0) appState=%ld",
             (long)[UIApplication sharedApplication].applicationState);
    self.displayingVC.shouldIgnoreSceneUpdates = NO;
    [self.displayingDecoratedVC unminimizeWindowPiP];
}

- (void)pictureInPictureControllerDidStopPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    if (self.autoPipMode) {
        LCPiPLog(@"didStop (auto) lock peak=%.0fx%.0f baseline=%.0fx%.0f lever=%.2fx%.2f armed=%d attempts=%ld",
                 self.lockPeakSize.width, self.lockPeakSize.height,
                 self.lockBaselineSize.width, self.lockBaselineSize.height,
                 LCPiPWindowWSetting(), LCPiPWindowHSetting(),
                 self.lockArmed, (long)self.lockAttempts);
        [self restoreAutoPiP];
        [self notifyAutoPiPState];
        return;
    }
    self.autoTransitionStarted = NO;
    LCPiPLog(@"didStop (auto=0) appState=%ld",
             (long)[UIApplication sharedApplication].applicationState);
    self.autoPendingStart = NO;
    [self stopObservingPiPBounds];
    [self.displayingVC.view insertSubview:self.displayingVC.contentView atIndex:0];
    [self.displayingVC setBackgroundNotificationEnabled:true];
    // resize if needed (eg orientation differs)
    [self.displayingDecoratedVC updateVerticalConstraints];

    self.pipVideoCallContentView.transform = CGAffineTransformIdentity;
    // 无条件销毁，不再看 LCAutoEndPiP：常驻 controller + 全屏 source 切后台会被系统自动起。
    if (self.pipController) {
        @try {
            [self.pipController removeObserver:self forKeyPath:@"isPictureInPicturePossible"];
        } @catch (__unused NSException *exception) {
        }
    }
    self.pipVideoCallContentView = nil;
    self.pipVideoCallViewController = nil;
    self.pipController = nil;
    self.displayingVC = nil;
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
        if (possible && self.autoPendingStart && self.pipController && !self.pipController.isPictureInPictureActive &&
            [UIApplication sharedApplication].applicationState == UIApplicationStateActive) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [self attemptAutoPiPStart:@"kvo-possible"];
            });
        }
        return;
    }
    if (context == &kAutoPiPBoundsContext) {
        if (self.autoPipMode) {
            [self applyAutoContainerScale];
            // bounds 一变立刻 poll，不等 10fps tick，捏大峰值不漏采。
            [self pollLockPinchSize];
            return;
        }
        // 单 App 路：同一定死完整不裁的等比 fit + 居中。
        CGRect rect = [change[@"new"] CGRectValue];
        CGSize content = self.displayingVC.contentView.bounds.size;
        if (content.width < 2 || content.height < 2 || rect.size.width < 2 || rect.size.height < 2) return;
        CGFloat scale = MIN(rect.size.width / content.width, rect.size.height / content.height);
        if (self.displayingVC.usesHostingControllerAPI) scale /= MAX(0.0001, self.displayingVC.scaleRatio);
        self.pipVideoCallContentView.transform = CGAffineTransformMakeScale(scale, scale);
        CGFloat dx = (rect.size.width - content.width * scale) * 0.5;
        CGFloat dy = (rect.size.height - content.height * scale) * 0.5;
        CGPoint anchor = self.pipVideoCallContentView.layer.anchorPoint;
        self.pipVideoCallContentView.layer.position =
            CGPointMake(dx + content.width * scale * anchor.x,
                        dy + content.height * scale * anchor.y);
        return;
    }
    [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
}

- (void)pictureInPictureController:(AVPictureInPictureController *)controller setPlaying:(BOOL)playing {}
- (CMTimeRange)pictureInPictureControllerTimeRangeForPlayback:(AVPictureInPictureController *)controller {
    return CMTimeRangeMake(kCMTimeZero, kCMTimePositiveInfinity);
}
- (BOOL)pictureInPictureControllerIsPlaybackPaused:(AVPictureInPictureController *)controller { return NO; }
- (void)pictureInPictureController:(AVPictureInPictureController *)controller didTransitionToRenderSize:(CMVideoDimensions)newRenderSize {}
- (void)pictureInPictureController:(AVPictureInPictureController *)controller skipByInterval:(CMTime)skipInterval completionHandler:(void (^)(void))completionHandler { if (completionHandler) completionHandler(); }

@end