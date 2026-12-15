//
//  BHScreenshotFix.m — 解除截图保护（build 076ALBUMCITY10）
//
//  原版注册表截图保护锚点：BDSecurityView -secure_updateSecure:（宿主 imp 0x101a3099c）
//  宿主实据（本轮反汇编）：
//    BDSecurityView（安全层容器）方法：setup / layoutSubviews / secure_addSubview: /
//    secure_updateSecure: / getWeakContentView / dealloc …
//    属性：mRootLayer、mHackView（防截屏遮挡层）、mWeakContent
//    secure_updateSecure:：
//       mov w0,#2; mov w1,#13; …  → bl（判断是否在真机/录屏环境）
//       cbz w0 → 直接 return（不启用保护）
//       否则 → 取 self 的某个子层 → 调 update（把 hackView 挂上/更新）
//     即：B 分支才装遮挡层，A 分支什么都不做。
//
//  做法（照原版锚点，不猜 selector）：门控开时 **secure_updateSecure: 直接 return**，
//  安全层永远不启用 → 截图就是看到什么是什么。
//  另加两道兜底（只对 BDSecurityView 自身，不碰全局 UIView）：
//    ① -mHackView getter 恒返 nil（遮挡层取不到）
//    ② -secure_addSubview: 门控开时不转发（不往里塞遮挡内容）
//  开关 BHSwitch_screenshot_off（默认开，面板「相册」球「截图」）。
//
#import "BHScreenshotFix.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <UIKit/UIKit.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

static NSString *SFNorm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static BOOL SFInstall(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHScreenshot] install %@ installed=0 reason=class absent", label); return NO; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = SFNorm(enc), *ne = SFNorm([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHScreenshot] install %@ expected=%@ actual=%@ sim_match=0 installed=0 (STOP)", label, expect,
              enc ? @(enc) : @"(null)");
        return NO;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHScreenshot] install %@ expected=%@ actual=%s sim_match=1 installed=1 orig=%p", label, expect, enc, (void *)cur);
    return YES;
}

#pragma mark - ① 主锚点：secure_updateSecure: 直接 return

static void (*gSFOrigUpdateSecure)(id, SEL, BOOL) = NULL;
static unsigned long gSF_updN = 0;

static void sf_updateSecure(id self, SEL _cmd, BOOL secure) {
    if (BHSwitchEnabled(BHKeyScreenshotOff)) {
        gSF_updN++;
        if (gSF_updN <= 10 || (gSF_updN % 300) == 0) {
            BHLog(@"[BHScreenshot] tag=076ALBUMCITY10 updateSecure blocked n=%lu secure=%d cls=%@",
                  gSF_updN, secure ? 1 : 0, NSStringFromClass([self class]));
        }
        return;   // 不启用安全层
    }
    if (gSFOrigUpdateSecure) gSFOrigUpdateSecure(self, _cmd, secure);
}

#pragma mark - ② 兜底：hackView 恒 nil

static id (*gSFOrigHackView)(id, SEL) = NULL;
static unsigned long gSF_hackN = 0;

static id sf_hackView(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyScreenshotOff)) {
        gSF_hackN++;
        if (gSF_hackN <= 5) {
            BHLog(@"[BHScreenshot] tag=076ALBUMCITY10 hackView nil n=%lu", gSF_hackN);
        }
        return nil;
    }
    return gSFOrigHackView ? gSFOrigHackView(self, _cmd) : nil;
}

#pragma mark - ③ 兜底：不塞遮挡内容

static void (*gSFOrigAddSubview)(id, SEL, id) = NULL;

static void sf_addSubview(id self, SEL _cmd, id v) {
    if (BHSwitchEnabled(BHKeyScreenshotOff)) {
        BHLog(@"[BHScreenshot] tag=076ALBUMCITY10 addSubview skipped cls=%@", v ? NSStringFromClass([v class]) : @"(nil)");
        return;
    }
    if (gSFOrigAddSubview) gSFOrigAddSubview(self, _cmd, v);
}

#pragma mark - 安装

void BHScreenshotFixInstall(void) {
    BHLog(@"[BHScreenshot] install begin build=076ALBUMCITY10 key=%@", BHKeyScreenshotOff);

    Class sec = NSClassFromString(@"BDSecurityView");
    if (!sec) {
        BHLog(@"[BHScreenshot] install aborted: BDSecurityView absent");
        return;
    }
    SFInstall(sec, @"secure_updateSecure:", @"v@:B", (IMP)sf_updateSecure, (IMP *)&gSFOrigUpdateSecure, @"shot.secure_updateSecure");
    SFInstall(sec, @"mHackView", @"@16@0:8", (IMP)sf_hackView, (IMP *)&gSFOrigHackView, @"shot.mHackView");
    SFInstall(sec, @"secure_addSubview:", @"v@:@", (IMP)sf_addSubview, (IMP *)&gSFOrigAddSubview, @"shot.secure_addSubview");

    BHLog(@"[BHScreenshot] install end tag=076ALBUMCITY10");
}