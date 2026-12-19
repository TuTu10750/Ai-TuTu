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
#import <CoreLocation/CoreLocation.h>
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import "BHVLocPanel.h"

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
extern BOOL BHSwitchEnabled(NSString *key);

static NSString *const BHVLOC_LAT_KEY = @"BHVLocLat";
static NSString *const BHVLOC_LNG_KEY = @"BHVLocLng";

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

// EXP121 drift root cause: only latitude/longitude/save were hooked. Host
// BDLocationService still receives real GPS via
// locationManager:didUpdateLocations: (orig registry HushLocation.m) and
// other readers use p_getCacheLatitude/Longitude + CLLocationManager.location,
// so effective position slowly drifted toward real GPS. Close the app-layer
// chain: replace delivered locations, cache getters, reverse-geocode input,
// and manager.location when its delegate is the host location service.
static void (*gBVOrigDidUpdate)(id, SEL, id, id) = NULL;
static NSString *(*gBVOrigCacheLat)(id, SEL) = NULL;
static NSString *(*gBVOrigCacheLng)(id, SEL) = NULL;
static void (*gBVOrigReverse)(id, SEL, id) = NULL;
static CLLocation *(*gBVOrigMgrLocation)(id, SEL) = NULL;
static CLLocation *bhv_virtualLocation(void){
    double la=0,ln=0; BHVLocGetTarget(&la,&ln);
    return [[CLLocation alloc] initWithCoordinate:CLLocationCoordinate2DMake(la,ln)
        altitude:0 horizontalAccuracy:5 verticalAccuracy:5 timestamp:[NSDate date]];
}
static void bhv_didUpdate(id self, SEL _cmd, id mgr, id locs){
    if(bhv_active() && gBVOrigDidUpdate){
        static unsigned long n=0; if(n++<5) BHLog(@"[BHVLoc] v121 didUpdate replaced real->virtual tag=076ALBUMCITY121");
        gBVOrigDidUpdate(self,_cmd,mgr,@[bhv_virtualLocation()]); return;
    }
    if(gBVOrigDidUpdate) gBVOrigDidUpdate(self,_cmd,mgr,locs);
}
static NSString *bhv_cacheLat(id self, SEL _cmd){
    if(bhv_active()){ double la=0,ln=0; BHVLocGetTarget(&la,&ln); return [NSString stringWithFormat:@"%.6f",la]; }
    return gBVOrigCacheLat?gBVOrigCacheLat(self,_cmd):nil;
}
static NSString *bhv_cacheLng(id self, SEL _cmd){
    if(bhv_active()){ double la=0,ln=0; BHVLocGetTarget(&la,&ln); return [NSString stringWithFormat:@"%.6f",ln]; }
    return gBVOrigCacheLng?gBVOrigCacheLng(self,_cmd):nil;
}
static void bhv_reverse(id self, SEL _cmd, id loc){
    if(bhv_active() && gBVOrigReverse){ gBVOrigReverse(self,_cmd,bhv_virtualLocation()); return; }
    if(gBVOrigReverse) gBVOrigReverse(self,_cmd,loc);
}
static CLLocation *bhv_mgrLocation(id self, SEL _cmd){
    if(bhv_active()){
        id d=nil; @try{ d=[self valueForKey:@"delegate"]; }@catch(NSException*e){}
        if(d && [NSStringFromClass([d class]) containsString:@"BDLocation"]){
            static unsigned long n=0; if(n++<5) BHLog(@"[BHVLoc] v121 mgr.location virtual tag=076ALBUMCITY121");
            return bhv_virtualLocation();
        }
    }
    return gBVOrigMgrLocation?gBVOrigMgrLocation(self,_cmd):nil;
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
    static BOOL sDone=NO; if(sDone) return; sDone=YES;
    BHLog(@"[BHVLoc] install begin build=076ALBUMCITY77 key=%@ hasTarget=%d target=%@",
          BHKeyVirtualLocation, (int)BHVLocHasTarget(), BHVLocTargetText());
    Class svc = NSClassFromString(@"BDLocationService");
    BVInstall(svc, @"latitude", @"@16@0:8", (IMP)bhv_latitude, (IMP *)&gBVOrigLatitude, @"vloc.latitude");
    BVInstall(svc, @"longitude", @"@16@0:8", (IMP)bhv_longitude, (IMP *)&gBVOrigLongitude, @"vloc.longitude");
    BVInstall(svc, @"p_saveLocationWithLot:lat:", @"v@:@@", (IMP)bhv_save, (IMP *)&gBVOrigSave, @"vloc.saveLocation");
    BVInstall(svc, @"locationManager:didUpdateLocations:", @"v@:@@", (IMP)bhv_didUpdate, (IMP *)&gBVOrigDidUpdate, @"v121.didUpdate");
    BVInstall(svc, @"p_getCacheLatitude", @"@16@0:8", (IMP)bhv_cacheLat, (IMP *)&gBVOrigCacheLat, @"v121.cacheLat");
    BVInstall(svc, @"p_getCacheLongitude", @"@16@0:8", (IMP)bhv_cacheLng, (IMP *)&gBVOrigCacheLng, @"v121.cacheLng");
    BVInstall(svc, @"p_reverseGeocodeLocation:", @"v@:@", (IMP)bhv_reverse, (IMP *)&gBVOrigReverse, @"v121.reverse");
    BVInstall([CLLocationManager class], @"location", @"@16@0:8", (IMP)bhv_mgrLocation, (IMP *)&gBVOrigMgrLocation, @"v121.mgrLocation");
    BHLog(@"[BHVLoc] install end tag=076ALBUMCITY13");
}
// 076ALBUMCITY44 §3：启动即把虚拟坐标写入宿主定位缓存（原版字符串证据 BDLocationService p_saveLocationWithLot:lat:）
// 只在 hasTarget 时调用；走我们已 hook 的 p_saveLocation，宿主缓存一启动就是虚拟值，首列表请求不再等数秒
void BHVLocPrimeHost(void){
    static BOOL sPrimed=NO; if(sPrimed) return; sPrimed=YES;
    if(!BHSwitchEnabled(BHKeyVirtualLocation)) { BHLog(@"[BHVLoc] v50 prime skip switch-off"); return; }
    if(!BHVLocHasTarget()) return;
    double la=0,ln=0; BHVLocGetTarget(&la,&ln);
    Class c=objc_getClass("BDLocationService");
    if(!c) { BHLog(@"[BHVLoc] prime host cls absent"); return; }
    id svc=nil;
    @try{ if([c respondsToSelector:@selector(sharedInstance)]) svc=((id(*)(id,SEL))objc_msgSend)(c,@selector(sharedInstance)); }@catch(NSException*e){}
    SEL sel=NSSelectorFromString(@"p_saveLocationWithLot:lat:");
    if(svc&&[svc respondsToSelector:sel]){
        @try{ ((void(*)(id,SEL,id,id))objc_msgSend)(svc,sel,@(ln),@(la)); BHLog(@"[BHVLoc] v50 prime host write=1 early=ctor"); }@catch(NSException*e){ BHLog(@"[BHVLoc] prime host exception=%@",e.reason); }
    } else { BHLog(@"[BHVLoc] prime host unavailable"); }
}
