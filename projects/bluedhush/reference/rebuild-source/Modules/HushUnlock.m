// HushUnlock.m — Unlock 模块 hook 注册表（由 manifest.json 生成，共 15 条）
// 安装入口走 thunk 模式：已装标志位 → 类存在检查 → HushPatch 注册 → 写回标志位 → 日志。
// 055-IMPL1：仅接线 DIRECT 8 行（#1/#5/#7/#10/#11/#12/#14/#15），PARTIAL 7 行继续只计数、不注册。
// 表第三字段为原版 dylib 内 replacement 函数地址，不是 orig IMP；orig 由 MSHookMessageEx 经 origOut 回填。
#import "HushPatch.h"
#import <objc/message.h>
#import <objc/runtime.h>
#import "HushConfig.h"
#import "HushKeys.h"
#import "HushLogger.h"

static BOOL sHushUnlockInstalled = NO;

typedef struct { const char *cls; const char *sel; uintptr_t origImp; } HushHookEntry;

static const HushHookEntry kHushUnlockHooks[] = {
    { "BDPrivilegeService", "canGotoSecondLevelViewWithPid:", 0x11c4a0 },
    { "BDPrivilegeService", "isHavingSomePrivilege", 0xd7d78 },
    { "BDPrivilegeService", "isHavingThePrivilege:", 0xd7cf4 },
    { "BDPrivilegeService", "needToBuyPrivilege:sender:", 0xd7dfc },
    { "BDShadowPrivilegeController", "distanceFromLocation", 0xbac08 },
    { "BDShadowPrivilegeController", "inserShadowSetRecordWithKeyword:", 0xba6c0 },
    { "BDShadowPrivilegeController", "p_confirmAction", 0xba5b8 },
    { "BDShadowPrivilegeController", "selectApplePlacemark:", 0xba2e0 },
    { "BDShadowPrivilegeController", "selectGaodePOI:", 0xba0e4 },
    { "BDVIPPrivilegeConfigModel", "is_filter_ads", 0x11885c },
    { "BDVIPPrivilegeConfigModel", "is_global_view_secretly", 0x117398 },
    { "BDVIPPrivilegeConfigModel", "is_improve_backlist", 0x1187c8 },
    { "BDVIPPrivilegeConfigModel", "is_view_secretly", 0x118724 },
    { "BDVIPPrivilegeConfigModel", "is_vip_annual_mark", 0x118974 },
    { "BDVIPPrivilegeConfigModel", "is_vip_mark", 0x1188f0 },
};

// ===== 055-IMPL1：DIRECT 8 行 replacement + orig 指针（types 逐字取自 TYPES-RECOVERY）=====
// #1 类方法 B24@0:8q16 → BOOL(id, SEL, int64_t)
static BOOL (*orig_BDPrivilegeService_canGotoSecondLevelViewWithPid_)(id, SEL, long long);
// #5 实例方法 d16@0:8 → double(id, SEL)
static double (*orig_BDShadowPrivilegeController_distanceFromLocation)(id, SEL);
// #7 实例方法 v16@0:8 → void(id, SEL)
static void (*orig_BDShadowPrivilegeController_p_confirmAction)(id, SEL);
// #10/#11/#12/#14/#15 实例方法 q16@0:8 → int64_t(id, SEL)
static long long (*orig_BDVIPPrivilegeConfigModel_is_filter_ads)(id, SEL);
static long long (*orig_BDVIPPrivilegeConfigModel_is_global_view_secretly)(id, SEL);
static long long (*orig_BDVIPPrivilegeConfigModel_is_improve_backlist)(id, SEL);
static long long (*orig_BDVIPPrivilegeConfigModel_is_vip_annual_mark)(id, SEL);
static long long (*orig_BDVIPPrivilegeConfigModel_is_vip_mark)(id, SEL);

// #1 BDPrivilegeService canGotoSecondLevelViewWithPid:（类方法）
static BOOL HushRepl_BDPrivilegeService_canGotoSecondLevelViewWithPid_(id self, SEL _cmd, long long pid) {
    [HushLogger log:@"[Unlock] 入口 BDPrivilegeService canGotoSecondLevelViewWithPid:"];
    if ([[HushConfig shared] isEnabled:HushKeyLocalVip]) {
        return YES;
    }
    if (!orig_BDPrivilegeService_canGotoSecondLevelViewWithPid_) { [HushLogger log:@"[Unlock] orig 未回填，跳过 canGotoSecondLevelViewWithPid:"]; return NO; }
    return orig_BDPrivilegeService_canGotoSecondLevelViewWithPid_(self, _cmd, pid);
}

// #5 BDShadowPrivilegeController distanceFromLocation（所有路径返回 orig 的 double）
static double HushRepl_BDShadowPrivilegeController_distanceFromLocation(id self, SEL _cmd) {
    [HushLogger log:@"[Unlock] 入口 BDShadowPrivilegeController distanceFromLocation"];
    if (!orig_BDShadowPrivilegeController_distanceFromLocation) { [HushLogger log:@"[Unlock] orig 未回填，跳过 distanceFromLocation"]; return 0.0; }
    return orig_BDShadowPrivilegeController_distanceFromLocation(self, _cmd);
}

// #7 BDShadowPrivilegeController p_confirmAction（无门控，调 orig）
static void HushRepl_BDShadowPrivilegeController_p_confirmAction(id self, SEL _cmd) {
    [HushLogger log:@"[Unlock] 入口 BDShadowPrivilegeController p_confirmAction"];
    if (!orig_BDShadowPrivilegeController_p_confirmAction) { [HushLogger log:@"[Unlock] orig 未回填，跳过 p_confirmAction"]; return; }
    orig_BDShadowPrivilegeController_p_confirmAction(self, _cmd);
}

// #10 BDVIPPrivilegeConfigModel is_filter_ads
static long long HushRepl_BDVIPPrivilegeConfigModel_is_filter_ads(id self, SEL _cmd) {
    [HushLogger log:@"[Unlock] 入口 BDVIPPrivilegeConfigModel is_filter_ads"];
    if ([[HushConfig shared] isEnabled:HushKeyPurifyMaster]) return 1;
    if (!orig_BDVIPPrivilegeConfigModel_is_filter_ads) { [HushLogger log:@"[Unlock] orig 未回填，跳过 is_filter_ads"]; return 0; }
    return orig_BDVIPPrivilegeConfigModel_is_filter_ads(self, _cmd);
}

// #11 BDVIPPrivilegeConfigModel is_global_view_secretly（OR 顺序固定：secret_view_all → read_receipt → orig）
static long long HushRepl_BDVIPPrivilegeConfigModel_is_global_view_secretly(id self, SEL _cmd) {
    [HushLogger log:@"[Unlock] 入口 BDVIPPrivilegeConfigModel is_global_view_secretly"];
    if ([[HushConfig shared] isEnabled:HushKeySecretViewAll]) return 1;
    if ([[HushConfig shared] isEnabled:HushKeyReadReceipt]) return 1;
    if (!orig_BDVIPPrivilegeConfigModel_is_global_view_secretly) { [HushLogger log:@"[Unlock] orig 未回填，跳过 is_global_view_secretly"]; return 0; }
    return orig_BDVIPPrivilegeConfigModel_is_global_view_secretly(self, _cmd);
}

// #12 BDVIPPrivilegeConfigModel is_improve_backlist
static long long HushRepl_BDVIPPrivilegeConfigModel_is_improve_backlist(id self, SEL _cmd) {
    [HushLogger log:@"[Unlock] 入口 BDVIPPrivilegeConfigModel is_improve_backlist"];
    if ([[HushConfig shared] isEnabled:HushKeyBlacklistUnlock]) return 1;
    if (!orig_BDVIPPrivilegeConfigModel_is_improve_backlist) { [HushLogger log:@"[Unlock] orig 未回填，跳过 is_improve_backlist"]; return 0; }
    return orig_BDVIPPrivilegeConfigModel_is_improve_backlist(self, _cmd);
}

// #14 BDVIPPrivilegeConfigModel is_vip_annual_mark（先调 orig 再读 key；key≠0 → max(orig,1)）
static long long HushRepl_BDVIPPrivilegeConfigModel_is_vip_annual_mark(id self, SEL _cmd) {
    [HushLogger log:@"[Unlock] 入口 BDVIPPrivilegeConfigModel is_vip_annual_mark"];
    long long origVal = orig_BDVIPPrivilegeConfigModel_is_vip_annual_mark ? orig_BDVIPPrivilegeConfigModel_is_vip_annual_mark(self, _cmd) : 0;
    if ([[HushConfig shared] isEnabled:HushKeyLocalVip]) {
        return (origVal > 1) ? origVal : 1;
    }
    return origVal;
}

// #15 BDVIPPrivilegeConfigModel is_vip_mark（同 #14：先调 orig 再读 key；key≠0 → max(orig,1)）
static long long HushRepl_BDVIPPrivilegeConfigModel_is_vip_mark(id self, SEL _cmd) {
    [HushLogger log:@"[Unlock] 入口 BDVIPPrivilegeConfigModel is_vip_mark"];
    long long origVal = orig_BDVIPPrivilegeConfigModel_is_vip_mark ? orig_BDVIPPrivilegeConfigModel_is_vip_mark(self, _cmd) : 0;
    if ([[HushConfig shared] isEnabled:HushKeyLocalVip]) {
        return (origVal > 1) ? origVal : 1;
    }
    return origVal;
}

static void HushUnlockInstallOne(NSString *cls, SEL sel, IMP repl, IMP *orig, BOOL isCls,
                                 NSUInteger *installed, NSUInteger *skipped, NSUInteger *already) {
    BOOL pre = [HushPatch isHookedClass:cls selector:sel classMethod:isCls];
    BOOL ok = isCls ? [HushPatch hookClassMethod:cls selector:sel replacement:repl original:orig]
                    : [HushPatch hookClass:cls selector:sel replacement:repl original:orig];
    if (!ok) { (*skipped)++; }
    else if (pre) { (*already)++; }
    else { (*installed)++; }
}

void HushInstallUnlock(void) {
    if (sHushUnlockInstalled) { [HushLogger log:@"[Unlock] 已装载，跳过"]; return; }
    NSUInteger installed = 0, skipped = 0, already = 0;

    // 仅 DIRECT 8 行接线
    HushUnlockInstallOne(@"BDPrivilegeService", @selector(canGotoSecondLevelViewWithPid:),
                         (IMP)HushRepl_BDPrivilegeService_canGotoSecondLevelViewWithPid_,
                         (IMP *)&orig_BDPrivilegeService_canGotoSecondLevelViewWithPid_, YES,
                         &installed, &skipped, &already);
    HushUnlockInstallOne(@"BDShadowPrivilegeController", @selector(distanceFromLocation),
                         (IMP)HushRepl_BDShadowPrivilegeController_distanceFromLocation,
                         (IMP *)&orig_BDShadowPrivilegeController_distanceFromLocation, NO,
                         &installed, &skipped, &already);
    HushUnlockInstallOne(@"BDShadowPrivilegeController", @selector(p_confirmAction),
                         (IMP)HushRepl_BDShadowPrivilegeController_p_confirmAction,
                         (IMP *)&orig_BDShadowPrivilegeController_p_confirmAction, NO,
                         &installed, &skipped, &already);
    HushUnlockInstallOne(@"BDVIPPrivilegeConfigModel", @selector(is_filter_ads),
                         (IMP)HushRepl_BDVIPPrivilegeConfigModel_is_filter_ads,
                         (IMP *)&orig_BDVIPPrivilegeConfigModel_is_filter_ads, NO,
                         &installed, &skipped, &already);
    HushUnlockInstallOne(@"BDVIPPrivilegeConfigModel", @selector(is_global_view_secretly),
                         (IMP)HushRepl_BDVIPPrivilegeConfigModel_is_global_view_secretly,
                         (IMP *)&orig_BDVIPPrivilegeConfigModel_is_global_view_secretly, NO,
                         &installed, &skipped, &already);
    HushUnlockInstallOne(@"BDVIPPrivilegeConfigModel", @selector(is_improve_backlist),
                         (IMP)HushRepl_BDVIPPrivilegeConfigModel_is_improve_backlist,
                         (IMP *)&orig_BDVIPPrivilegeConfigModel_is_improve_backlist, NO,
                         &installed, &skipped, &already);
    HushUnlockInstallOne(@"BDVIPPrivilegeConfigModel", @selector(is_vip_annual_mark),
                         (IMP)HushRepl_BDVIPPrivilegeConfigModel_is_vip_annual_mark,
                         (IMP *)&orig_BDVIPPrivilegeConfigModel_is_vip_annual_mark, NO,
                         &installed, &skipped, &already);
    HushUnlockInstallOne(@"BDVIPPrivilegeConfigModel", @selector(is_vip_mark),
                         (IMP)HushRepl_BDVIPPrivilegeConfigModel_is_vip_mark,
                         (IMP *)&orig_BDVIPPrivilegeConfigModel_is_vip_mark, NO,
                         &installed, &skipped, &already);

    // PARTIAL 7 行不接线、不调 HushPatch，仅计数
    NSArray<NSString *> *partialKeys = @[
        @"BDPrivilegeService|isHavingSomePrivilege",
        @"BDPrivilegeService|isHavingThePrivilege:",
        @"BDPrivilegeService|needToBuyPrivilege:sender:",
        @"BDShadowPrivilegeController|inserShadowSetRecordWithKeyword:",
        @"BDShadowPrivilegeController|selectApplePlacemark:",
        @"BDShadowPrivilegeController|selectGaodePOI:",
        @"BDVIPPrivilegeConfigModel|is_view_secretly",
    ];
    // 未接线 = PARTIAL 7 行（不注册、不调 HushPatch）
    NSUInteger pending = [partialKeys count];
    sHushUnlockInstalled = YES;
    [HushLogger log:@"[Unlock] 登记完成：未接线 %lu 条（PARTIAL），已装 %lu 条，跳过 %lu 条，已装载 %lu 条",
        (unsigned long)pending, (unsigned long)installed, (unsigned long)skipped, (unsigned long)already];
}
