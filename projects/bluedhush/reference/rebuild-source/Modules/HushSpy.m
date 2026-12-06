// HushSpy.m — Spy 模块 hook 注册表（由 manifest.json 生成，共 11 条）
// 安装入口走 thunk 模式：已装标志位 → 类存在检查 → HushPatch 注册 → 写回标志位 → 日志。
// 替换函数待实现（replacement 为 NULL，安装时只登记不 hook）。
// 填实现时按深挖报告 §6 的原 IMP 地址逐个反编译。
#import "HushPatch.h"
#import "HushConfig.h"
#import "HushLogger.h"

static BOOL sHushSpyInstalled = NO;

typedef struct { const char *cls; const char *sel; uintptr_t origImp; } HushHookEntry;

static const HushHookEntry kHushSpyHooks[] = {
    { "BDVisitorCallRequest", "requestUrl", 0x141250 },
    { "BDVisitorHeaderNewView", "setVisitorCount:", 0x1685c4 },
    { "BDVisitorTopView", "setVisitorCount:", 0x16856c },
    { "RecentlyVisitorViewController", "loadMoreVisitor", 0x13a560 },
    { "RecentlyVisitorViewController", "p_needToBuyVip", 0x13aa18 },
    { "RecentlyVisitorViewController", "p_processWithNewVisitors:", 0x13a470 },
    { "RecentlyVisitorViewController", "p_processWithNewVisits:", 0x13a4f0 },
    { "RecentlyVisitorViewController", "refreshVisit", 0x13a658 },
    { "RecentlyVisitorViewController", "refreshVisitor", 0x13a5d4 },
    { "RecentlyVisitorViewController", "scrollViewDidScroll:", 0x13a6cc },
    { "RecentlyVisitorViewController", "viewDidAppear:", 0x13a968 },
};

void HushInstallSpy(void) {
    if (sHushSpyInstalled) { [HushLogger log:@"[Spy] 已装载，跳过"]; return; }
    NSUInteger installed = 0, pending = 0;
    for (NSUInteger i = 0; i < sizeof(kHushSpyHooks)/sizeof(kHushSpyHooks[0]); i++) {
        NSString *cls = @(kHushSpyHooks[i].cls);
        SEL sel = NSSelectorFromString(@(kHushSpyHooks[i].sel));
        // TODO: 待实现替换函数后，把 NULL 换成对应 IMP 并传入 orig 槽位。
        (void)cls; (void)sel;
        pending++;
    }
    sHushSpyInstalled = YES;
    [HushLogger log:@"[Spy] 登记完成：%lu 条待实现，%lu 条已装", (unsigned long)pending, (unsigned long)installed];
}
