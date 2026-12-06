// HushStalk.m — Stalk 模块 hook 注册表（由 manifest.json 生成，共 43 条）
// 安装入口走 thunk 模式：已装标志位 → 类存在检查 → HushPatch 注册 → 写回标志位 → 日志。
// 替换函数待实现（replacement 为 NULL，安装时只登记不 hook）。
// 填实现时按深挖报告 §6 的原 IMP 地址逐个反编译。
#import "HushPatch.h"
#import "HushConfig.h"
#import "HushLogger.h"

static BOOL sHushStalkInstalled = NO;

typedef struct { const char *cls; const char *sel; uintptr_t origImp; } HushHookEntry;

static const HushHookEntry kHushStalkHooks[] = {
    { "BDAvatarSurroundingModel", "avatar", 0xd71a8 },
    { "BDAvatarSurroundingModel", "avatar_is_fuzzy", 0xd7a88 },
    { "BDAvatarSurroundingModel", "distance", 0xd79f8 },
    { "BDAvatarSurroundingModel", "is_hide_distance", 0x117a24 },
    { "BDAvatarSurroundingModel", "is_hide_last_operate", 0x117a80 },
    { "BDAvatarSurroundingModel", "is_unlock", 0xd7b00 },
    { "BDAvatarSurroundingModel", "needBlur", 0xd7a10 },
    { "BDAvatarSurroundingModel", "outOfDistance", 0xd7b78 },
    { "BDAvatarSurroundingModel", "setAvatar:", 0xd6a6c },
    { "BDAvatarSurroundingModel", "uid", 0xd727c },
    { "BDBlurredLabel", "blurRadius", 0x13bd88 },
    { "BDBlurredLabel", "isBlurringForDesc", 0x13bd40 },
    { "BDBlurredLabel", "isBlurringForName", 0x13bcf8 },
    { "BDBlurredLabel", "setBlurRadius:", 0x13bcac },
    { "BDBlurredLabel", "setIsBlurringForDesc:", 0x13bc68 },
    { "BDBlurredLabel", "setIsBlurringForName:", 0x13bc24 },
    { "BDProfile", "expire_type", 0x1183b0 },
    { "BDProfile", "is_eco_user", 0x11c9d8 },
    { "BDProfile", "is_hide_distance", 0x116d60 },
    { "BDProfile", "is_hide_last_operate", 0x116dbc },
    { "BDProfile", "is_prohibit_chat_screenshot", 0x11c3f8 },
    { "BDProfile", "is_vip_annual", 0x118318 },
    { "BDProfile", "vip_exp_lvl", 0x11827c },
    { "BDProfile", "vip_grade", 0x1181e0 },
    { "BDUserVisitorCell", "layoutSubviews", 0x13ae80 },
    { "BDUserVisitorCell", "removeVistorAction:", 0x17b3a8 },
    { "BDUserVisitorCell", "setShowBlur:", 0x13ac34 },
    { "BDUserVisitorCell", "setVisitor:", 0x13acc0 },
    { "BDUserVisitorCell", "showBlur", 0x13ab50 },
    { "UserBasic", "is_hide_distance", 0x117980 },
    { "UserBasic", "is_hide_last_operate", 0x1179dc },
    { "UserBasic", "soulmate_enable", 0x14df94 },
    { "UserBasic", "soulmate_stage1", 0x14e028 },
    { "UserBasic", "soulmate_stage2", 0x14e0bc },
    { "UserInformation", "distance", 0x1177b0 },
    { "UserInformation", "followed_count", 0x117ff0 },
    { "UserInformation", "followers_count", 0x118068 },
    { "UserInformation", "is_global_view_secretly", 0x1172ac },
    { "UserInformation", "is_hide_followers_count", 0x118160 },
    { "UserInformation", "is_hide_follows_count", 0x1180e0 },
    { "UserInformation", "last_operate", 0x1178a4 },
    { "UserInformation", "setUid:", 0x81c04 },
    { "UserInformation", "setUnion_uid:", 0x11cac4 },
};

void HushInstallStalk(void) {
    if (sHushStalkInstalled) { [HushLogger log:@"[Stalk] 已装载，跳过"]; return; }
    NSUInteger installed = 0, pending = 0;
    for (NSUInteger i = 0; i < sizeof(kHushStalkHooks)/sizeof(kHushStalkHooks[0]); i++) {
        NSString *cls = @(kHushStalkHooks[i].cls);
        SEL sel = NSSelectorFromString(@(kHushStalkHooks[i].sel));
        // TODO: 待实现替换函数后，把 NULL 换成对应 IMP 并传入 orig 槽位。
        (void)cls; (void)sel;
        pending++;
    }
    sHushStalkInstalled = YES;
    [HushLogger log:@"[Stalk] 登记完成：%lu 条待实现，%lu 条已装", (unsigned long)pending, (unsigned long)installed];
}
