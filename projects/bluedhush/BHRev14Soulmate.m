// BHRev14Soulmate.m — REV14 §1.7 爱心 (a) 状态层（独立补丁模块），REV15 §1.1 修返回类型
//
// 为什么需要：打法 (b)（BDPagView 生命周期钩子）在原理上永远赢不了首帧——视图必须先加进层级、
// 至少渲染一帧，钩子才能命中，所以「闪一下」消除不掉（REV13 真机 Arue 肉眼确认）。
// 想首帧无粉色，只能让灵魂伴侣状态本身报「无心形」，宿主根本不建 PAG 视图。
//
// 红线（Arue 2026-12-08 13:42 立规）：原工程 Enhancer 的 soulmate 替换函数体一律不抄；
// 行为目标只有两条 —— 开关开时状态报 0、开关关时原样返回 orig。实现是本项目自己的机制。
//
// REV15 §1.1（修 REV14 致命 F-1）：
//   ① 三个 getter 的值类型一律按 **int** 处理（REV14 把值当对象处理，原方法若返回 int，
//      开关开且有真实灵魂伴侣时 orig 的 1 会被当作对象指针解引用 → EXC_BAD_ACCESS；
//      且把包装对象指针返回给期望 int 的调用方，抑制静默失效）。
//   ② 安装前用 method_getTypeEncoding 核对返回类型，只装返回类型为整型的方法，类型对不上记日志跳过。
//   ③ 安装前查 definesSelf，继承来的方法只探不钩（method_setImplementation 会改到超类，影响全部子类）。
//   ④ 原工程钩的是 GJIMChatSessionModel 的同三个 getter；本轮一并探测，存在且自实现且是整型就装
//      （独立替换函数、独立 flag、独立 orig 槽，与 UserBasic 的完全分开）。
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>
#import <UIKit/UIKit.h>
extern void BHLog(NSString *fmt, ...);

static BOOL BHR14SoulmateStateOn(void) { return BHSwitchEnabled(BHKeyNoChatHeart); }

// REV16 §1.7：入口日志节流——REV15 真机 soulmate 入口日志 994 行占全日志 55%（GS enable ≈11 次/秒）。
// 规则：**采样记**，每 100 次记第 1 次；**开关关恢复行与类型校验行不节流**（诊断关键行照常记）。
// 只改日志调用，返回值 / orig 调用 / 重入守卫 / 安装逻辑一律不动。
static NSUInteger gR16LogTickEnable = 0;
static NSUInteger gR16LogTickStage1 = 0;
static NSUInteger gR16LogTickStage2 = 0;
#define BHR16_LOG_SAMPLE(tickVar, fmt, ...) \
    do { if (((tickVar)++ % 100) == 0) BHLog(fmt, ##__VA_ARGS__); } while (0)

// 原 IMP 在安装前抓一份存这里。getter 里绝不能用 class_getMethodImplementation(object_getClass(self), _cmd)——
// 那个 API 会查到我们自己刚装上去的 IMP，一调就自递归（方法库 M-006）。
static IMP gR14OrigUBEnable = NULL, gR14OrigUBStage1 = NULL, gR14OrigUBStage2 = NULL;
static IMP gR14OrigGSEnable = NULL, gR14OrigGSStage1 = NULL, gR14OrigGSStage2 = NULL;

// ---------------- UserBasic ----------------
static BOOL gInR14UBEnable = NO;
static int BHR14_ub_enable(id self, SEL _cmd) {
    if (gInR14UBEnable) { BHLog(@"[BHRemove] reentrancy blocked §1.7a -soulmate_enable(UserBasic)"); return 0; }
    gInR14UBEnable = YES;
    @try {
    int v = 0;
    if (gR14OrigUBEnable) v = ((int (*)(id, SEL))gR14OrigUBEnable)(self, _cmd);
    if (!BHR14SoulmateStateOn()) { BHLog(@"[BHRemove] §1.7a -soulmate_enable orig=%d (switch off, restored)", v); return v; }
    BHR16_LOG_SAMPLE(gR16LogTickEnable, @"[BHRemove] §1.7a -soulmate_enable orig=%d -> 0 (key=BHSwitch_no_chat_heart)", v);
    return 0;
    } @finally { gInR14UBEnable = NO; }
}
static BOOL gInR14UBStage1 = NO;
static int BHR14_ub_stage1(id self, SEL _cmd) {
    if (gInR14UBStage1) { BHLog(@"[BHRemove] reentrancy blocked §1.7a -soulmate_stage1(UserBasic)"); return 0; }
    gInR14UBStage1 = YES;
    @try {
    int v = 0;
    if (gR14OrigUBStage1) v = ((int (*)(id, SEL))gR14OrigUBStage1)(self, _cmd);
    if (!BHR14SoulmateStateOn()) { BHLog(@"[BHRemove] §1.7a -soulmate_stage1 orig=%d (switch off, restored)", v); return v; }
    BHR16_LOG_SAMPLE(gR16LogTickStage1, @"[BHRemove] §1.7a -soulmate_stage1 orig=%d -> 0 (key=BHSwitch_no_chat_heart)", v);
    return 0;
    } @finally { gInR14UBStage1 = NO; }
}
static BOOL gInR14UBStage2 = NO;
static int BHR14_ub_stage2(id self, SEL _cmd) {
    if (gInR14UBStage2) { BHLog(@"[BHRemove] reentrancy blocked §1.7a -soulmate_stage2(UserBasic)"); return 0; }
    gInR14UBStage2 = YES;
    @try {
    int v = 0;
    if (gR14OrigUBStage2) v = ((int (*)(id, SEL))gR14OrigUBStage2)(self, _cmd);
    if (!BHR14SoulmateStateOn()) { BHLog(@"[BHRemove] §1.7a -soulmate_stage2 orig=%d (switch off, restored)", v); return v; }
    BHR16_LOG_SAMPLE(gR16LogTickStage2, @"[BHRemove] §1.7a -soulmate_stage2 orig=%d -> 0 (key=BHSwitch_no_chat_heart)", v);
    return 0;
    } @finally { gInR14UBStage2 = NO; }
}

// ---------------- GJIMChatSessionModel（原工程钩的类，独立替换 + 独立 flag + 独立 orig 槽）----------------
static BOOL gInR14GSEnable = NO;
static int BHR14_gs_enable(id self, SEL _cmd) {
    if (gInR14GSEnable) { BHLog(@"[BHRemove] reentrancy blocked §1.7a -soulmate_enable(GJIMChatSessionModel)"); return 0; }
    gInR14GSEnable = YES;
    @try {
    int v = 0;
    if (gR14OrigGSEnable) v = ((int (*)(id, SEL))gR14OrigGSEnable)(self, _cmd);
    if (!BHR14SoulmateStateOn()) { BHLog(@"[BHRemove] §1.7a GS -soulmate_enable orig=%d (switch off, restored)", v); return v; }
    BHR16_LOG_SAMPLE(gR16LogTickEnable, @"[BHRemove] §1.7a GS -soulmate_enable orig=%d -> 0 (key=BHSwitch_no_chat_heart)", v);
    return 0;
    } @finally { gInR14GSEnable = NO; }
}
static BOOL gInR14GSStage1 = NO;
static int BHR14_gs_stage1(id self, SEL _cmd) {
    if (gInR14GSStage1) { BHLog(@"[BHRemove] reentrancy blocked §1.7a -soulmate_stage1(GJIMChatSessionModel)"); return 0; }
    gInR14GSStage1 = YES;
    @try {
    int v = 0;
    if (gR14OrigGSStage1) v = ((int (*)(id, SEL))gR14OrigGSStage1)(self, _cmd);
    if (!BHR14SoulmateStateOn()) { BHLog(@"[BHRemove] §1.7a GS -soulmate_stage1 orig=%d (switch off, restored)", v); return v; }
    BHR16_LOG_SAMPLE(gR16LogTickStage1, @"[BHRemove] §1.7a GS -soulmate_stage1 orig=%d -> 0 (key=BHSwitch_no_chat_heart)", v);
    return 0;
    } @finally { gInR14GSStage1 = NO; }
}
static BOOL gInR14GSStage2 = NO;
static int BHR14_gs_stage2(id self, SEL _cmd) {
    if (gInR14GSStage2) { BHLog(@"[BHRemove] reentrancy blocked §1.7a -soulmate_stage2(GJIMChatSessionModel)"); return 0; }
    gInR14GSStage2 = YES;
    @try {
    int v = 0;
    if (gR14OrigGSStage2) v = ((int (*)(id, SEL))gR14OrigGSStage2)(self, _cmd);
    if (!BHR14SoulmateStateOn()) { BHLog(@"[BHRemove] §1.7a GS -soulmate_stage2 orig=%d (switch off, restored)", v); return v; }
    BHR16_LOG_SAMPLE(gR16LogTickStage2, @"[BHRemove] §1.7a GS -soulmate_stage2 orig=%d -> 0 (key=BHSwitch_no_chat_heart)", v);
    return 0;
    } @finally { gInR14GSStage2 = NO; }
}

// ---- 共用判定：该类自己是否实现了该方法（继承来的不钩）----
static BOOL BHR15DefinesSelf(Class c, SEL sel) {
    unsigned int n = 0;
    BOOL owns = NO;
    Method *ms = class_copyMethodList(c, &n);
    for (unsigned int k = 0; k < n; k++) { if (method_getName(ms[k]) == sel) { owns = YES; break; } }
    if (ms) free(ms);
    return owns;
}

// ---- 共用判定：返回类型是否整型（method_getTypeEncoding 第一段）----
// REV15 §1.1：返回 int 的原方法编码形如 "i16@0:8"；BOOL 是 "B16@"；NSNumber* 是 "@16@"。
// 只接受 i / I / s / S / l / L / q / Q / c / C / B（各种整型），其它一律不装。
static BOOL BHR15IntegerReturn(const char *enc, char *outChar) {
    if (!enc) return NO;
    char c0 = enc[0];
    if (outChar) *outChar = c0;
    switch (c0) {
        case 'i': case 'I': case 's': case 'S': case 'l': case 'L':
        case 'q': case 'Q': case 'c': case 'C': case 'B':
            return YES;
        default:
            return NO;
    }
    (void)outChar;
}

// 存在性 + definesSelf + typeEncoding 三档逐条记（REV15 §1.1 第 5 点）
void BHR14ProbeSoulmateState(void) {
    struct { const char *cls; const char *sel; } rows[] = {
        {"UserBasic", "soulmate_enable"},
        {"UserBasic", "soulmate_stage1"},
        {"UserBasic", "soulmate_stage2"},
        {"GJIMChatSessionModel", "soulmate_enable"},
        {"GJIMChatSessionModel", "soulmate_stage1"},
        {"GJIMChatSessionModel", "soulmate_stage2"},
        {"GJIMSessionService", "setSoulmate_enable:soulmate_stage1:soulmate_stage2:soulmate_type:byToken:"},
    };
    for (size_t i = 0; i < sizeof(rows)/sizeof(rows[0]); i++) {
        Class c = NSClassFromString([NSString stringWithUTF8String:rows[i].cls]);
        if (!c) { BHLog(@"[BHRemove] §1.7a probe %s: class absent, 不存在，不做", rows[i].cls); continue; }
        SEL sel = sel_registerName(rows[i].sel);
        Method m = class_getInstanceMethod(c, sel);
        if (!m) { BHLog(@"[BHRemove] §1.7a probe %s -%s: absent, 不存在，不做", rows[i].cls, rows[i].sel); continue; }
        BOOL owns = BHR15DefinesSelf(c, sel);
        const char *enc = method_getTypeEncoding(m);
        BHLog(@"[BHRemove] §1.7a probe %s -%s: exists definesSelf=%d typeEncoding=%s",
              rows[i].cls, rows[i].sel, owns ? 1 : 0, enc ? enc : "(null)");
    }
}

// 安装：类 + 方法存在 → definesSelf → typeEncoding 整型 → 抓原 IMP → 装。
// 任一关不过就记日志跳过，绝不凭推测装（§3「新 replacement 写之前先核类型编码」）。
void BHR14InstallSoulmateGetters(void) {
    struct { const char *cls; const char *sel; IMP imp; int slot; } rows[] = {
        {"UserBasic", "soulmate_enable", (IMP)BHR14_ub_enable, 0},
        {"UserBasic", "soulmate_stage1", (IMP)BHR14_ub_stage1, 1},
        {"UserBasic", "soulmate_stage2", (IMP)BHR14_ub_stage2, 2},
        {"GJIMChatSessionModel", "soulmate_enable", (IMP)BHR14_gs_enable, 3},
        {"GJIMChatSessionModel", "soulmate_stage1", (IMP)BHR14_gs_stage1, 4},
        {"GJIMChatSessionModel", "soulmate_stage2", (IMP)BHR14_gs_stage2, 5},
    };
    for (size_t i = 0; i < sizeof(rows)/sizeof(rows[0]); i++) {
        Class c = NSClassFromString([NSString stringWithUTF8String:rows[i].cls]);
        if (!c) { BHLog(@"[BHRemove] §1.7a install %s: class absent, 不存在，不做", rows[i].cls); continue; }
        SEL sel = sel_registerName(rows[i].sel);
        Method m = class_getInstanceMethod(c, sel);
        if (!m) { BHLog(@"[BHRemove] §1.7a install %s -%s: absent, 不存在，不做", rows[i].cls, rows[i].sel); continue; }
        if (!BHR15DefinesSelf(c, sel)) {
            BHLog(@"[BHRemove] §1.7a install %s -%s: skip (definesSelf=0, 继承方法不钩)", rows[i].cls, rows[i].sel);
            continue;
        }
        const char *enc = method_getTypeEncoding(m);
        char retChar = 0;
        if (!BHR15IntegerReturn(enc, &retChar)) {
            BHLog(@"[BHRemove] §1.7a install %s -%s: skip (return type '%c' not integer, typeEncoding=%s)",
                  rows[i].cls, rows[i].sel, retChar, enc ? enc : "(null)");
            continue;
        }
        IMP cur = method_getImplementation(m);
        if (cur == rows[i].imp) { BHLog(@"[BHRemove] §1.7a install %s -%s: already patched", rows[i].cls, rows[i].sel); continue; }
        switch (rows[i].slot) {
            case 0: gR14OrigUBEnable = cur; break;
            case 1: gR14OrigUBStage1 = cur; break;
            case 2: gR14OrigUBStage2 = cur; break;
            case 3: gR14OrigGSEnable = cur; break;
            case 4: gR14OrigGSStage1 = cur; break;
            default: gR14OrigGSStage2 = cur; break;
        }
        method_setImplementation(m, rows[i].imp);
        BHLog(@"[BHRemove] §1.7a install %s -%s (ret '%c', switch=BHSwitch_no_chat_heart)",
              rows[i].cls, rows[i].sel, retChar);
    }
}
