// HushRisk.m — Risk 模块 hook 注册表（由 manifest.json 生成，共 8 条）
// 安装入口走 thunk 模式：已装标志位 → 类存在检查 → HushPatch 注册 → 写回标志位 → 日志。
// 替换函数待实现（replacement 为 NULL，安装时只登记不 hook）。
// 填实现时按深挖报告 §6 的原 IMP 地址逐个反编译。
#import "HushPatch.h"
#import "HushConfig.h"
#import "HushLogger.h"

static BOOL sHushRiskInstalled = NO;

typedef struct { const char *cls; const char *sel; uintptr_t origImp; } HushHookEntry;

static const HushHookEntry kHushRiskHooks[] = {
    { "DLRiskAppChecker", "getAutoToolsApp", 0x157628 },
    { "DLRiskAppChecker", "getCrackingToolApp", 0x15771c },
    { "DLRiskAppChecker", "getRiskApps", 0x157534 },
    { "DLRiskInfo", "isFishhooked", 0x1573e0 },
    { "DLRiskInfo", "isHooked", 0x15728c },
    { "DLRiskInfo", "mapInfo", 0x156e60 },
    { "DLRiskInfo", "systemIsJailbreak", 0x156fe4 },
    { "DLRiskInfo", "systemIsSimulator", 0x157138 },
};

void HushInstallRisk(void) {
    if (sHushRiskInstalled) { [HushLogger log:@"[Risk] 已装载，跳过"]; return; }
    NSUInteger installed = 0, pending = 0;
    for (NSUInteger i = 0; i < sizeof(kHushRiskHooks)/sizeof(kHushRiskHooks[0]); i++) {
        NSString *cls = @(kHushRiskHooks[i].cls);
        SEL sel = NSSelectorFromString(@(kHushRiskHooks[i].sel));
        // TODO: 待实现替换函数后，把 NULL 换成对应 IMP 并传入 orig 槽位。
        (void)cls; (void)sel;
        pending++;
    }
    sHushRiskInstalled = YES;
    [HushLogger log:@"[Risk] 登记完成：%lu 条待实现，%lu 条已装", (unsigned long)pending, (unsigned long)installed];
}
