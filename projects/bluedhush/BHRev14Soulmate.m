// BHRev14Soulmate.m — REV14 §1.7 爱心 (a) 状态层（独立补丁模块）
//
// 为什么需要：打法 (b)（BDPagView 生命周期钩子）在原理上永远赢不了首帧——视图必须先加进层级、
// 至少渲染一帧，钩子才能命中，所以「闪一下」消除不掉（REV13 真机 Arue 肉眼确认）。
// 想首帧无粉色，只能让灵魂伴侣状态本身报「无心形」，宿主根本不建 PAG 视图。
//
// 红线（Arue 2026-12-08 13:42 立规）：原工程 Enhancer 的 soulmate 替换函数体一律不抄；
// 行为目标只有两条 —— 开关开时状态报 0、开关关时原样返回 orig。实现是本项目自己的机制。
//
// 与 (b) 的分工：(a) 管状态 getter（本文件 3 个），(b) 管 BDPagView 视图生命周期（BHRemoveSweep.m），
// 两边方法不重叠，同一方法只装一套钩子；(b) 保留作兜底（宿主若仍建 PAG，(b) 同秒藏）。
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>
#import <UIKit/UIKit.h>
extern void BHLog(NSString *fmt, ...);

static BOOL BHR14SoulmateStateOn(void) { return BHSwitchEnabled(BHKeyNoChatHeart); }

// 原 IMP 在安装前抓一份存这里。getter 里绝不能用 class_getMethodImplementation(object_getClass(self), _cmd)——
// 那个 API 会查到我们自己刚装上去的 IMP，一调就自递归。
static IMP gR14OrigEnable = NULL;
static IMP gR14OrigStage1 = NULL;
static IMP gR14OrigStage2 = NULL;

static BOOL gInR14Enable = NO;
static id BHR14_soulmate_enable(id self, SEL _cmd) {
    if (gInR14Enable) { BHLog(@"[BHRemove] reentrancy blocked §1.7a -soulmate_enable"); return @(0); }
    gInR14Enable = YES;
    @try {
    id v = nil;
    if (gR14OrigEnable && gR14OrigEnable != (IMP)BHR14_soulmate_enable) v = ((id (*)(id, SEL))gR14OrigEnable)(self, _cmd);
    if (!BHR14SoulmateStateOn()) { BHLog(@"[BHRemove] §1.7a -soulmate_enable orig=%@ (switch off, restored)", v); return v; }
    BHLog(@"[BHRemove] §1.7a -soulmate_enable orig=%@ -> 0 (key=BHSwitch_no_chat_heart)", v);
    return [v isKindOfClass:[NSNumber class]] ? @(0) : v;
    } @finally { gInR14Enable = NO; }
}

static BOOL gInR14Stage1 = NO;
static id BHR14_soulmate_stage1(id self, SEL _cmd) {
    if (gInR14Stage1) { BHLog(@"[BHRemove] reentrancy blocked §1.7a -soulmate_stage1"); return @(0); }
    gInR14Stage1 = YES;
    @try {
    id v = nil;
    if (gR14OrigStage1 && gR14OrigStage1 != (IMP)BHR14_soulmate_stage1) v = ((id (*)(id, SEL))gR14OrigStage1)(self, _cmd);
    if (!BHR14SoulmateStateOn()) { BHLog(@"[BHRemove] §1.7a -soulmate_stage1 orig=%@ (switch off, restored)", v); return v; }
    BHLog(@"[BHRemove] §1.7a -soulmate_stage1 orig=%@ -> 0 (key=BHSwitch_no_chat_heart)", v);
    return [v isKindOfClass:[NSNumber class]] ? @(0) : v;
    } @finally { gInR14Stage1 = NO; }
}

static BOOL gInR14Stage2 = NO;
static id BHR14_soulmate_stage2(id self, SEL _cmd) {
    if (gInR14Stage2) { BHLog(@"[BHRemove] reentrancy blocked §1.7a -soulmate_stage2"); return @(0); }
    gInR14Stage2 = YES;
    @try {
    id v = nil;
    if (gR14OrigStage2 && gR14OrigStage2 != (IMP)BHR14_soulmate_stage2) v = ((id (*)(id, SEL))gR14OrigStage2)(self, _cmd);
    if (!BHR14SoulmateStateOn()) { BHLog(@"[BHRemove] §1.7a -soulmate_stage2 orig=%@ (switch off, restored)", v); return v; }
    BHLog(@"[BHRemove] §1.7a -soulmate_stage2 orig=%@ -> 0 (key=BHSwitch_no_chat_heart)", v);
    return [v isKindOfClass:[NSNumber class]] ? @(0) : v;
    } @finally { gInR14Stage2 = NO; }
}

// 存在性先探后钩：类不在 / 方法不在就写「不存在，不做」，绝不补实现（§3 铁律）
void BHR14ProbeSoulmateState(void) {
    struct { const char *cls; const char *sel; } rows[] = {
        {"UserBasic", "soulmate_enable"},
        {"UserBasic", "soulmate_stage1"},
        {"UserBasic", "soulmate_stage2"},
        {"GJIMSessionService", "setSoulmate_enable:soulmate_stage1:soulmate_stage2:soulmate_type:byToken:"},
    };
    for (size_t i = 0; i < sizeof(rows)/sizeof(rows[0]); i++) {
        Class c = NSClassFromString([NSString stringWithUTF8String:rows[i].cls]);
        if (!c) { BHLog(@"[BHRemove] §1.7a probe %s: class absent, 不存在，不做", rows[i].cls); continue; }
        SEL sel = sel_registerName(rows[i].sel);
        Method m = class_getInstanceMethod(c, sel);
        if (!m) { BHLog(@"[BHRemove] §1.7a probe %s -%s: absent, 不存在，不做", rows[i].cls, rows[i].sel); continue; }
        unsigned int n = 0;
        BOOL owns = NO;
        Method *ms = class_copyMethodList(c, &n);
        for (unsigned int k = 0; k < n; k++) { if (method_getName(ms[k]) == sel) { owns = YES; break; } }
        if (ms) free(ms);
        BHLog(@"[BHRemove] §1.7a probe %s -%s: exists (definesSelf=%d)", rows[i].cls, rows[i].sel, owns);
    }
}

void BHR14InstallSoulmateGetters(void) {
    struct { const char *cls; const char *sel; IMP imp; int slot; } rows[] = {
        {"UserBasic", "soulmate_enable", (IMP)BHR14_soulmate_enable, 0},
        {"UserBasic", "soulmate_stage1", (IMP)BHR14_soulmate_stage1, 1},
        {"UserBasic", "soulmate_stage2", (IMP)BHR14_soulmate_stage2, 2},
    };
    for (size_t i = 0; i < sizeof(rows)/sizeof(rows[0]); i++) {
        Class c = NSClassFromString([NSString stringWithUTF8String:rows[i].cls]);
        if (!c) { BHLog(@"[BHRemove] §1.7a install %s: class absent, 不存在，不做", rows[i].cls); continue; }
        SEL sel = sel_registerName(rows[i].sel);
        Method m = class_getInstanceMethod(c, sel);
        if (!m) { BHLog(@"[BHRemove] §1.7a install %s -%s: absent, 不存在，不做", rows[i].cls, rows[i].sel); continue; }
        IMP cur = method_getImplementation(m);
        if (cur == rows[i].imp) { BHLog(@"[BHRemove] §1.7a install %s -%s: already patched", rows[i].cls, rows[i].sel); continue; }
        if (rows[i].slot == 0) gR14OrigEnable = cur;
        else if (rows[i].slot == 1) gR14OrigStage1 = cur;
        else gR14OrigStage2 = cur;
        method_setImplementation(m, rows[i].imp);
        BHLog(@"[BHRemove] §1.7a install %s -%s (switch=BHSwitch_no_chat_heart)", rows[i].cls, rows[i].sel);
    }
}
