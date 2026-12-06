// HushPrivacy.m — Privacy 模块 hook 注册表（由 manifest.json 生成，共 50 条）
// 安装入口走 thunk 模式：已装标志位 → 类存在检查 → HushPatch 注册 → 写回标志位 → 日志。
// 替换函数待实现（replacement 为 NULL，安装时只登记不 hook）。
// 填实现时按深挖报告 §6 的原 IMP 地址逐个反编译。
#import "HushPatch.h"
#import "HushConfig.h"
#import "HushLogger.h"

static BOOL sHushPrivacyInstalled = NO;

typedef struct { const char *cls; const char *sel; uintptr_t origImp; } HushHookEntry;

static const HushHookEntry kHushPrivacyHooks[] = {
    { "BDFingerprintManager", "fingerprint", 0x154604 },
    { "BDFingerprintManager", "getDuDeviceId", 0x1548b0 },
    { "BDFingerprintManager", "getShumeiDeviceId", 0x1546f8 },
    { "BDFingerprintManager", "lastOutSideExtra", 0x154a68 },
    { "BDFingerprintManager", "uploadDeviceInfoByLogin", 0x154084 },
    { "BDFingerprintManager", "uploadDeviceInfoByRegister", 0x1541c4 },
    { "BDJailbreakChecker", "amIJailBroken", 0 },
    { "BDJailbreakChecker", "amIRunInEmulator", 0 },
    { "BDJailbreakChecker", "canOpenURLFromList:", 0 },
    { "BDJailbreakChecker", "checkDYLD", 0 },
    { "BDJailbreakChecker", "checkExistenceOfSuspiciousFiles", 0 },
    { "BDJailbreakChecker", "checkFork", 0 },
    { "BDJailbreakChecker", "checkForkWithCompletion:", 0x153e84 },
    { "BDJailbreakChecker", "checkRestrictedDirectoriesWriteable", 0 },
    { "BDJailbreakChecker", "checkSuspiciousFilesCanBeOpened", 0 },
    { "BDJailbreakChecker", "checkSymbolicLinks", 0 },
    { "BDJailbreakChecker", "checkURLSchemes", 0 },
    { "BDJailbreakChecker", "emulatorCheckCompile", 0 },
    { "BDJailbreakChecker", "emulatorCheckRuntime", 0 },
    { "BDJailbreakChecker", "performChecks", 0 },
    { "Bugly", "start:config:", 0x15951c },
    { "Bugly", "start:config:completeHandler:", 0x159628 },
    { "Bugly", "startWithConfig:", 0x159754 },
    { "DLDeviceFingerprint", "getDeviceFingerprint", 0x154e94 },
    { "DLDeviceFingerprint", "infoClsArray", 0x154df4 },
    { "DLDeviceFingerprint", "p_deviceInfo", 0x154d54 },
    { "DLDeviceFingerprint", "p_requestParams", 0x154cb4 },
    { "DLDeviceFingerprint", "p_retryUploadDeviceInfoCompletion:", 0x154494 },
    { "DLDeviceFingerprint", "p_uploadRequest:completion:", 0x154304 },
    { "DLJailbreakChecker", "amIJailBroken", 0 },
    { "DLJailbreakChecker", "amIRunInEmulator", 0 },
    { "DLJailbreakChecker", "canOpenURLFromList:", 0 },
    { "DLJailbreakChecker", "checkDYLD", 0 },
    { "DLJailbreakChecker", "checkExistenceOfSuspiciousFiles", 0 },
    { "DLJailbreakChecker", "checkFork", 0 },
    { "DLJailbreakChecker", "checkRestrictedDirectoriesWriteable", 0 },
    { "DLJailbreakChecker", "checkSuspiciousFilesCanBeOpened", 0 },
    { "DLJailbreakChecker", "checkSymbolicLinks", 0 },
    { "DLJailbreakChecker", "checkURLSchemes", 0 },
    { "DLJailbreakChecker", "emulatorCheckCompile", 0 },
    { "DLJailbreakChecker", "emulatorCheckRuntime", 0 },
    { "DLJailbreakChecker", "performChecks", 0 },
    { "SmAntiFraud", "check:", 0x159324 },
    { "SmAntiFraud", "getDeviceId", 0x158b8c },
    { "SmAntiFraud", "getVdata", 0x159230 },
    { "SmAntiFraud", "startDetector:", 0x159428 },
    { "TXUGCLicenseChecker", "isEnterpriseFunctionSupport", 0x11cee0 },
    { "TXUGCLicenseChecker", "isIMPluginFunctionSupport", 0x11cf74 },
    { "TXUGCLicenseChecker", "isSimpleFunctionSupport", 0x11cdb8 },
    { "TXUGCLicenseChecker", "isStandardFunctionSupport", 0x11ce4c },
};

void HushInstallPrivacy(void) {
    if (sHushPrivacyInstalled) { [HushLogger log:@"[Privacy] 已装载，跳过"]; return; }
    NSUInteger installed = 0, pending = 0;
    for (NSUInteger i = 0; i < sizeof(kHushPrivacyHooks)/sizeof(kHushPrivacyHooks[0]); i++) {
        NSString *cls = @(kHushPrivacyHooks[i].cls);
        SEL sel = NSSelectorFromString(@(kHushPrivacyHooks[i].sel));
        // TODO: 待实现替换函数后，把 NULL 换成对应 IMP 并传入 orig 槽位。
        (void)cls; (void)sel;
        pending++;
    }
    sHushPrivacyInstalled = YES;
    [HushLogger log:@"[Privacy] 登记完成：%lu 条待实现，%lu 条已装", (unsigned long)pending, (unsigned long)installed];
}
