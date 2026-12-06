// HushLocation.m — Location 模块 hook 注册表（由 manifest.json 生成，共 25 条）
// 安装入口走 thunk 模式：已装标志位 → 类存在检查 → HushPatch 注册 → 写回标志位 → 日志。
// 替换函数待实现（replacement 为 NULL，安装时只登记不 hook）。
// 填实现时按深挖报告 §6 的原 IMP 地址逐个反编译。
#import "HushPatch.h"
#import "HushConfig.h"
#import "HushLogger.h"

static BOOL sHushLocationInstalled = NO;

typedef struct { const char *cls; const char *sel; uintptr_t origImp; } HushHookEntry;

static const HushHookEntry kHushLocationHooks[] = {
    { "BDLocationService", "latitude", 0xb920c },
    { "BDLocationService", "locationManager:didUpdateLocations:", 0xb8e30 },
    { "BDLocationService", "longitude", 0xb92b4 },
    { "BDLocationService", "p_reverseGeocodeLocation:", 0xb8ff0 },
    { "BDLocationService", "p_saveLocationWithLot:lat:", 0xb8a94 },
    { "BDMapBlurBaseView", "applyBlurAlpha:", 0xd7f34 },
    { "BDMapBlurBaseView", "applyBlurRadius:", 0xd7e80 },
    { "BDNearbyMapSearchController", "dismiss", 0xbc410 },
    { "BDNearbyMapSearchController", "handleMapFriendSelection:", 0xd8588 },
    { "BDNearbyMapSearchController", "mapView:viewForAnnotation:", 0xd80dc },
    { "BDNearbyMapSearchController", "p_dismissWithCompletion:", 0xbc550 },
    { "BDNearbyMapSearchController", "p_showGuideView", 0xbc6bc },
    { "BDNearbyMapSearchController", "p_showMapLocationAlert", 0xbc7a0 },
    { "BDNearbyMapSearchController", "viewDidAppear:", 0xd8594 },
    { "BDNearbyMapSearchSignal", "use_pay_map", 0xd7c6c },
    { "CLLocation", "altitude", 0xb93e4 },
    { "CLLocation", "coordinate", 0xb935c },
    { "CLLocation", "verticalAccuracy", 0xb94c4 },
    { "CLLocationManager", "accuracyAuthorization", 0xb9c28 },
    { "CLLocationManager", "location", 0xb9558 },
    { "CLLocationManager", "requestLocation", 0xb9a80 },
    { "CLLocationManager", "requestTemporaryFullAccuracyAuthorizationWithPurposeKey:completion:", 0xb9c78 },
    { "CLLocationManager", "setDelegate:", 0xb95d0 },
    { "CLLocationManager", "setDesiredAccuracy:", 0xb9bb4 },
    { "CLLocationManager", "startUpdatingLocation", 0xb988c },
};

void HushInstallLocation(void) {
    if (sHushLocationInstalled) { [HushLogger log:@"[Location] 已装载，跳过"]; return; }
    NSUInteger installed = 0, pending = 0;
    for (NSUInteger i = 0; i < sizeof(kHushLocationHooks)/sizeof(kHushLocationHooks[0]); i++) {
        NSString *cls = @(kHushLocationHooks[i].cls);
        SEL sel = NSSelectorFromString(@(kHushLocationHooks[i].sel));
        // TODO: 待实现替换函数后，把 NULL 换成对应 IMP 并传入 orig 槽位。
        (void)cls; (void)sel;
        pending++;
    }
    sHushLocationInstalled = YES;
    [HushLogger log:@"[Location] 登记完成：%lu 条待实现，%lu 条已装", (unsigned long)pending, (unsigned long)installed];
}
