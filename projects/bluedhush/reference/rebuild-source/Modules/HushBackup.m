// HushBackup.m — Backup 模块 hook 注册表（由 manifest.json 生成，共 0 条）
// 安装入口走 thunk 模式：已装标志位 → 类存在检查 → HushPatch 注册 → 写回标志位 → 日志。
// 替换函数待实现（replacement 为 NULL，安装时只登记不 hook）。
// 填实现时按深挖报告 §6 的原 IMP 地址逐个反编译。
#import "HushPatch.h"
#import "HushConfig.h"
#import "HushLogger.h"

static BOOL sHushBackupInstalled = NO;

typedef struct { const char *cls; const char *sel; uintptr_t origImp; } HushHookEntry;

static const HushHookEntry kHushBackupHooks[] = {
};

void HushInstallBackup(void) {
    if (sHushBackupInstalled) { [HushLogger log:@"[Backup] 已装载，跳过"]; return; }
    NSUInteger installed = 0, pending = 0;
    for (NSUInteger i = 0; i < sizeof(kHushBackupHooks)/sizeof(kHushBackupHooks[0]); i++) {
        NSString *cls = @(kHushBackupHooks[i].cls);
        SEL sel = NSSelectorFromString(@(kHushBackupHooks[i].sel));
        // TODO: 待实现替换函数后，把 NULL 换成对应 IMP 并传入 orig 槽位。
        (void)cls; (void)sel;
        pending++;
    }
    sHushBackupInstalled = YES;
    [HushLogger log:@"[Backup] 登记完成：%lu 条待实现，%lu 条已装", (unsigned long)pending, (unsigned long)installed];
}
