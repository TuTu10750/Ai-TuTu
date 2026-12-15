//
//  BHVirtualLocation.m — 076ALBUMCITY13 虚拟定位（应用层）
//
//  ── 证据锚点（先证据后施工）─────────────────────────────────────────────
//
//  ① 原版对照库：`reference/future-features-comparison.md` §K. 定位（FakeGPS / 定位欺骗）
//     - §K.0 / §K.1：FakeGPS 是**系统层**（装 MobileSubstrate 目录、hook CLLocation/CLLocationManager），
//       坐标存 NSUserDefaults 的 latitude/longitude，靠 ① 改 CLLocation getter ② startUpdatingLocation 主动投递。
//     - §K.3.1：**原版 BluedHush 051 的 HushLocation.m 25 条 hook 全部 replacement = NULL**
//       （文件原话「替换函数待实现，安装时只登记不 hook」）→ **原版没有实际实现**，本功能属自研。
//     - 裁决点 3（GPT 2026-12-05）：BluedHush 保持**应用层**，不采纳 FakeGPS 的系统层欺骗。
//       → 所以本模块**完全不碰 CLLocation / CLLocationManager / MKUserLocation**，
//         只 hook Blued 自己的定位服务，影响面仅限本进程内的宿主逻辑。
//
//  ② 原版注册表：`reference/hooks_final.json` func 754580（HushLocation 模块）20 条实测条目，
//     其中与宿主 7.50.3 对应、且属应用层的正是：
//       { "class": "BDLocationService", "sel": "p_saveLocationWithLot:lat:", "imp": 756372 }
//       { "class": "BDLocationService", "sel": "latitude",                 "imp": 758284 }
//       { "class": "BDLocationService", "sel": "longitude",                "imp": 758452 }
//
//  ③ 宿主 7.50.3 实测（`python3 /tmp/mdcls.py Blued BDLocationService`）：
//       -[BDLocationService latitude]                        @16@0:8   imp 0x10199cf50   ← 返回 NSString，不是 double
//       -[BDLocationService longitude]                       @16@0:8   imp 0x10199cf40
//       -[BDLocationService p_saveLocationWithLot:lat:]      v32@0:8@16@24 imp 0x10199bb50
//       -[BDLocationService p_getCacheLatitude]              @16@0:8   imp 0x10199bcc8
//       -[BDLocationService p_getCacheLongitude]             @16@0:8   imp 0x10199bc48
//       反汇编 `p_saveLocationWithLot:lat:`（0x10199bb50）：
//         date → timeIntervalSince1970 → setOldLocationTime:
//         standardUserDefaults → setObject:forKey: ×2 → synchronize
//       → 它就是宿主把当前定位写进 NSUserDefaults 的那个落点，参数顺序为 (lot=经度, lat=纬度)。
//
//  ── 做法 ────────────────────────────────────────────────────────────────
//    门控 = 开关开（BHSwitch_virtual_location）**且** 已设点（坐标非 0,0 且在合法范围内）。
//    满足时：
//      ① -latitude / -longitude 直接返回虚拟值（宿主各处读这两个 getter）
//      ② -p_saveLocationWithLot:lat: 把入参换成虚拟值再走原实现
//         → 宿主自己的缓存与后续上报都拿到假坐标，不需要碰任何系统 API
//    不满足时全部透传（真定位）。
//
//    日志：`[BHVLoc] lat= lng=`（前 10 条 + 每 200 条）、`install … installed=`
//
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <UIKit/UIKit.h>
#import "BHSettings.h"
#import "BHSettingsKeys.h"

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
extern BOOL BHSwitchEnabled(NSString *key);

static NSString *const BHVLOC_LAT_KEY = @"BHVLocLat";
static NSString *const BHVLOC_LNG_KEY = @"BHVLocLng";

#pragma mark - 坐标存储

BOOL BHVLocHasTarget(void) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if (![d objectForKey:BHVLOC_LAT_KEY] || ![d objectForKey:BHVLOC_LNG_KEY]) return NO;
    double lat = [d doubleForKey:BHVLOC_LAT_KEY];
    double lng = [d doubleForKey:BHVLOC_LNG_KEY];
    if (fabs(lat) > 90.0 || fabs(lng) > 180.0) return NO;
    if (fabs(lat) < 0.000001 && fabs(lng) < 0.000001) return NO;   // 0,0 视为未设点
    return YES;
}

void BHVLocGetTarget(double *lat, double *lng) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if (lat) *lat = [d doubleForKey:BHVLOC_LAT_KEY];
    if (lng) *lng = [d doubleForKey:BHVLOC_LNG_KEY];
}

void BHVLocSetTarget(double lat, double lng) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setDouble:lat forKey:BHVLOC_LAT_KEY];
    [d setDouble:lng forKey:BHVLOC_LNG_KEY];
    [d synchronize];
    BHLog(@"[BHVLoc] target set lat=%.6f lng=%.6f", lat, lng);
}

void BHVLocClearTarget(void) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d removeObjectForKey:BHVLOC_LAT_KEY];
    [d removeObjectForKey:BHVLOC_LNG_KEY];
    [d synchronize];
    BHLog(@"[BHVLoc] target cleared");
}

NSString *BHVLocTargetText(void) {
    if (!BHVLocHasTarget()) return @"未设点";
    double lat = 0, lng = 0;
    BHVLocGetTarget(&lat, &lng);
    return [NSString stringWithFormat:@"%.5f, %.5f", lat, lng];
}

// 门控：开关开 且 已设点
static BOOL bhv_active(void) {
    return BHSwitchEnabled(BHKeyVirtualLocation) && BHVLocHasTarget();
}

#pragma mark - hook

static NSString *(*gBVOrigLatitude)(id, SEL) = NULL;
static NSString *(*gBVOrigLongitude)(id, SEL) = NULL;
static void (*gBVOrigSave)(id, SEL, id, id) = NULL;
static unsigned long gBV_n = 0;

static void bhv_log(void) {
    gBV_n++;
    if (gBV_n <= 10 || (gBV_n % 200) == 0) {
        double lat = 0, lng = 0;
        BHVLocGetTarget(&lat, &lng);
        BHLog(@"[BHVLoc] lat=%.6f lng=%.6f n=%lu", lat, lng, gBV_n);
    }
}

static NSString *bhv_latitude(id self, SEL _cmd) {
    if (bhv_active()) {
        double lat = 0, lng = 0;
        BHVLocGetTarget(&lat, &lng);
        bhv_log();
        return [NSString stringWithFormat:@"%.6f", lat];
    }
    return gBVOrigLatitude ? gBVOrigLatitude(self, _cmd) : nil;
}

static NSString *bhv_longitude(id self, SEL _cmd) {
    if (bhv_active()) {
        double lat = 0, lng = 0;
        BHVLocGetTarget(&lat, &lng);
        return [NSString stringWithFormat:@"%.6f", lng];
    }
    return gBVOrigLongitude ? gBVOrigLongitude(self, _cmd) : nil;
}

// 参数顺序：p_saveLocationWithLot:(经度) lat:(纬度)
static void bhv_save(id self, SEL _cmd, id lot, id lat) {
    if (bhv_active()) {
        double vlat = 0, vlng = 0;
        BHVLocGetTarget(&vlat, &vlng);
        id newLot = [NSString stringWithFormat:@"%.6f", vlng];
        id newLat = [NSString stringWithFormat:@"%.6f", vlat];
        bhv_log();
        if (gBVOrigSave) gBVOrigSave(self, _cmd, newLot, newLat);
        return;
    }
    if (gBVOrigSave) gBVOrigSave(self, _cmd, lot, lat);
}

#pragma mark - 安装

static BOOL BVInstall(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHVLoc] install %@ installed=0 reason=class absent", label); return NO; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSMutableString *na = [NSMutableString string];
    NSMutableString *ne = [NSMutableString string];
    for (const char *q = enc; q && *q; q++) { if ((*q >= '0' && *q <= '9') || *q == ' ') continue; [na appendFormat:@"%c", *q]; }
    for (const char *q = [expect UTF8String]; q && *q; q++) { if ((*q >= '0' && *q <= '9') || *q == ' ') continue; [ne appendFormat:@"%c", *q]; }
    BOOL sim = (na.length && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHVLoc] install %@ expected=%@ actual=%@ sim_match=0 installed=0 (STOP)", label, expect,
              enc ? @(enc) : @"(null)");
        return NO;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHVLoc] install %@ expected=%@ actual=%s sim_match=1 installed=1 orig=%p", label, expect, enc, (void *)cur);
    return YES;
}

void BHVirtualLocationInstall(void) {
    BHLog(@"[BHVLoc] install begin build=076ALBUMCITY13 key=%@ hasTarget=%d target=%@",
          BHKeyVirtualLocation, (int)BHVLocHasTarget(), BHVLocTargetText());
    Class svc = NSClassFromString(@"BDLocationService");
    BVInstall(svc, @"latitude", @"@16@0:8", (IMP)bhv_latitude, (IMP *)&gBVOrigLatitude, @"vloc.latitude");
    BVInstall(svc, @"longitude", @"@16@0:8", (IMP)bhv_longitude, (IMP *)&gBVOrigLongitude, @"vloc.longitude");
    BVInstall(svc, @"p_saveLocationWithLot:lat:", @"v@:@@", (IMP)bhv_save, (IMP *)&gBVOrigSave, @"vloc.saveLocation");
    BHLog(@"[BHVLoc] install end tag=076ALBUMCITY13");
}