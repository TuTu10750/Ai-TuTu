//  BHFlashFree.m — EXP284b：闪照次数解锁（客户端计数路线，改走"正常免费通道"）
//  ── 逆向+沙盒证据（2026-12-24）──────────────────────────────────────────
//    · /blued/flash/check 服务端响应：
//        非会员：{"is_vip":0,"free_times":2,"flash_left_times":2,"stimulate_flash":1,...}
//        会员  ：{"is_vip":1,"flash_left_times":999999,"flash_prompt":"(会员无限）"}
//      且非会员发多条后缓存仍回 flash_left_times:2（不递减）→ 次数极可能**客户端本地统计**。
//    · 本地消息库 messageTable：type=24 才是闪照；今晚 3 条全 sendState=0（发失败）——
//      上版把 is_vip 硬报 YES 导致走会员通道被服务器拒。本版**不再碰 is_vip**。
//    · 计数相关：BDBurnAfterReadManager getDestroyImageOrVideoCount:completeHandler:(统计今日已发)
//      / attemptToGetBurnAfterReadFreeCount / free_times / flash_left_times / stimulate_flash。
//  ── 本版做法（开关「闪照」开时）──────────────────────────────────────────
//    · is_vip：**透传真实值**（保持 0，走正常免费发送通道，不再触发冒用被拒）。
//    · free_times / flash_left_times / stimulate_flash：顶到 9999，让客户端认为还有次数。
//    · 探针：getDestroyImageOrVideoCount / attemptToGetBurnAfterReadFreeCount 只记录"是否被调用"，
//      用来确认"次数是不是客户端数"的真相（不改行为，安全）。
//  ── 开关 ── BHKeyFlashFree（默认关）+「特权」组「闪照」球。关=完全透传。

#import <objc/runtime.h>
#import <objc/message.h>
#import <Foundation/Foundation.h>
#import "BHFlashFree.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

static BOOL gInstalled = NO;
#define BHFLASH_BIG 9999

static BOOL BHFlashOn(void) { return BHSwitchEnabled(BHKeyFlashFree); }

static BOOL      (*orig_is_vip)(id, SEL);
static NSInteger (*orig_flash_left)(id, SEL);
static NSUInteger(*orig_free_times)(id, SEL);
static NSInteger (*orig_stimulate)(id, SEL);
static void      (*orig_getDestroy)(id, SEL, BOOL, id);
static void      (*orig_attemptFree)(id, SEL);

static int la=0, lb=0, lc=0, ld=0;

static BOOL bh_is_vip(id self, SEL _cmd) {                       // 透传真实值（关键：不再报 YES）
    BOOL v = orig_is_vip ? orig_is_vip(self, _cmd) : NO;
    if (la < 8) { la++; BHLog(@"[BHFlash] is_vip=%d (passthrough, 走正常通道)", v ? 1 : 0); }
    return v;
}
static NSInteger bh_flash_left(id self, SEL _cmd) {
    NSInteger v = orig_flash_left ? orig_flash_left(self, _cmd) : 0;
    if (BHFlashOn()) { if (lb < 8) { lb++; BHLog(@"[BHFlash] flash_left_times real=%ld -> %d", (long)v, BHFLASH_BIG); } return BHFLASH_BIG; }
    return v;
}
static NSUInteger bh_free_times(id self, SEL _cmd) {
    NSUInteger v = orig_free_times ? orig_free_times(self, _cmd) : 0;
    if (BHFlashOn()) return BHFLASH_BIG;
    return v;
}
static NSInteger bh_stimulate(id self, SEL _cmd) {
    NSInteger v = orig_stimulate ? orig_stimulate(self, _cmd) : 0;
    if (BHFlashOn()) return BHFLASH_BIG;
    return v;
}
static void bh_getDestroy(id self, SEL _cmd, BOOL flag, id handler) {   // 只探针，不改
    if (lc < 8) { lc++; BHLog(@"[BHFlash] getDestroyImageOrVideoCount 被调用 flag=%d (客户端计数证据)", flag ? 1 : 0); }
    if (orig_getDestroy) orig_getDestroy(self, _cmd, flag, handler);
}
static void bh_attemptFree(id self, SEL _cmd) {                        // 只探针
    if (ld < 6) { ld++; BHLog(@"[BHFlash] attemptToGetBurnAfterReadFreeCount 被调用"); }
    if (orig_attemptFree) orig_attemptFree(self, _cmd);
}

static void bh_hook_instance(const char *clsName, const char *selName, IMP newImp, IMP *slot) {
    Class cls = objc_getClass(clsName);
    if (!cls) { BHLog(@"[BHFlash] hook %s missing-class", clsName); return; }
    SEL sel = NSSelectorFromString([NSString stringWithUTF8String:selName]);
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) { BHLog(@"[BHFlash] hook %s.%s missing", clsName, selName); return; }
    IMP old = method_setImplementation(m, newImp);
    if (slot) *slot = old;
    BHLog(@"[BHFlash] hook %s.%s ok=1", clsName, selName);
}

void BHFlashFreeInstall(void) {
    if (gInstalled) return;
    gInstalled = YES;
    bh_hook_instance("BDBurnAfterReadManager", "is_vip",            (IMP)bh_is_vip,      (IMP *)&orig_is_vip);
    bh_hook_instance("BDBurnAfterReadManager", "flash_left_times",  (IMP)bh_flash_left,  (IMP *)&orig_flash_left);
    bh_hook_instance("BDBurnAfterReadManager", "free_times",        (IMP)bh_free_times,  (IMP *)&orig_free_times);
    bh_hook_instance("BDBurnAfterReadManager", "stimulate_flash",   (IMP)bh_stimulate,   (IMP *)&orig_stimulate);
    bh_hook_instance("BDBurnAfterReadManager", "getDestroyImageOrVideoCount:completeHandler:", (IMP)bh_getDestroy, (IMP *)&orig_getDestroy);
    bh_hook_instance("BDBurnAfterReadManager", "attemptToGetBurnAfterReadFreeCount", (IMP)bh_attemptFree, (IMP *)&orig_attemptFree);
    BHLog(@"[BHFlash] install done (v2 passthrough-is_vip) gateOn=%d", BHFlashOn() ? 1 : 0);
}
