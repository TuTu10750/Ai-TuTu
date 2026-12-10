//
//  BHChatLiveFix.m — REV23 Part A：聊天列表通话卡「创建时藏 + 高度源头归零」
//  只 hook BDSessionCallLiveHeader 的 5 个方法；开关 BHSwitch_no_call_module 开时生效，关时原样放行。
//  不改 sweep、不改 BHChatKickHeaderRelayout、不碰 BDSessionListHeader1。
//
#import "BHChatLiveFix.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>

extern void BHLog(NSString *fmt, ...);
extern BOOL BHSwitchEnabled(NSString *key);

static NSString *BHCFNorm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) { char c = *p; if ((c >= '0' && c <= '9') || c == ' ') continue; [s appendFormat:@"%c", c]; }
    return s;
}
static BOOL BHCFDefinesSelf(Class cls, SEL sel) {
    if (!cls) return NO;
    unsigned int n = 0; Method *list = class_copyMethodList(cls, &n); BOOL f = NO;
    for (unsigned int i = 0; i < n; i++) if (method_getName(list[i]) == sel) { f = YES; break; }
    if (list) free(list);
    return f;
}
static void BHCFInstall(Class cls, NSString *selName, BOOL classMethod, NSString *expect, IMP imp, IMP *origOut, NSString *label) {
    if (!cls) { BHLog(@"[BHChatFix] %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Class owner = classMethod ? object_getClass((id)cls) : cls;
    if (!BHCFDefinesSelf(owner, sel)) { BHLog(@"[BHChatFix] %@ installed=0 reason=not defined by self", label); return; }
    Method m = classMethod ? class_getClassMethod(cls, sel) : class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *norm = BHCFNorm(enc);
    NSString *expectNorm = BHCFNorm([expect UTF8String]);   // F1-1：expect 同样归一化后再比
    if (!m || !norm || !expectNorm || ![norm isEqualToString:expectNorm]) {
        BHLog(@"[BHChatFix] %@ installed=0 reason=expected=%@ actual=%@", label, expect, enc ? @(enc) : @"(null)");
        return;
    }
    IMP cur = method_getImplementation(m);
    if (cur == imp) { BHLog(@"[BHChatFix] %@ installed=1 enc=%s (already)", label, enc); return; }
    if (origOut && *origOut == NULL) *origOut = cur;
    method_setImplementation(m, imp);
    BHLog(@"[BHChatFix] %@ installed=1 enc=%s", label, enc);
}

#pragma mark - A1 initWithFrame:（创建时就藏）

static id (*gCF_initWithFrame)(id, SEL, CGRect) = NULL;
static id cf_initWithFrame(id self, SEL _cmd, CGRect frame) {
    id r = gCF_initWithFrame ? gCF_initWithFrame(self, _cmd, frame) : nil;
    @try {
        BOOL on = BHSwitchEnabled(BHKeyNoCallModule);
        BHLog(@"[BHChatFix] entry -[BDSessionCallLiveHeader initWithFrame:] switch=%d", on ? 1 : 0);
        if (on && r) ((UIView *)r).hidden = YES;   // 创建即藏，首帧不露
    } @catch (__unused NSException *e) {}
    return r;
}

#pragma mark - A2/A3/A4 三个高度源头归零

static CGFloat (*gCF_preferredHeight)(id, SEL) = NULL;
static CGFloat cf_preferredHeight(id self, SEL _cmd) {
    CGFloat v = gCF_preferredHeight ? gCF_preferredHeight(self, _cmd) : 0.0;
    BOOL on = BHSwitchEnabled(BHKeyNoCallModule);
    BHLog(@"[BHChatFix] entry +preferredHeight orig=%.1f switch=%d -> %.1f", v, on ? 1 : 0, on ? 0.0 : v);
    return on ? 0.0 : v;
}
static CGFloat (*gCF_contentHeight)(id, SEL) = NULL;
static CGFloat cf_contentHeight(id self, SEL _cmd) {
    CGFloat v = gCF_contentHeight ? gCF_contentHeight(self, _cmd) : 0.0;
    BOOL on = BHSwitchEnabled(BHKeyNoCallModule);
    BHLog(@"[BHChatFix] entry -p_contentHeight orig=%.1f switch=%d -> %.1f", v, on ? 1 : 0, on ? 0.0 : v);
    return on ? 0.0 : v;
}
static CGFloat (*gCF_baseHeaderHeight)(id, SEL) = NULL;
static CGFloat cf_baseHeaderHeight(id self, SEL _cmd) {
    CGFloat v = gCF_baseHeaderHeight ? gCF_baseHeaderHeight(self, _cmd) : 0.0;
    BOOL on = BHSwitchEnabled(BHKeyNoCallModule);
    BHLog(@"[BHChatFix] entry -p_baseHeaderHeight orig=%.1f switch=%d -> %.1f", v, on ? 1 : 0, on ? 0.0 : v);
    return on ? 0.0 : v;
}

#pragma mark - A5 layoutSubviews 二次兜底

static void (*gCF_layout)(id, SEL) = NULL;
static void cf_layoutSubviews(id self, SEL _cmd) {
    if (gCF_layout) gCF_layout(self, _cmd);
    @try {
        if (!BHSwitchEnabled(BHKeyNoCallModule)) return;
        NSInteger hid = 0;
        for (UIView *v in ((UIView *)self).subviews) {
            if ([NSStringFromClass([v class]) isEqualToString:@"BDSessionCallLiveCardView"] && !v.hidden) {
                v.hidden = YES; hid++;
            }
        }
        if (hid > 0) BHLog(@"[BHChatFix] layoutSubviews re-hide cards=%ld", (long)hid);
    } @catch (__unused NSException *e) {}
}

void BHChatLiveFixInstall(void) {
    Class cls = NSClassFromString(@"BDSessionCallLiveHeader");
    BHLog(@"[BHChatFix] install begin cls=%@", cls ? @"ok" : @"absent");
    BHCFInstall(cls, @"initWithFrame:", NO, @"@@:{CGRect={CGPoint=dd}{CGSize=dd}}", (IMP)cf_initWithFrame, (IMP *)&gCF_initWithFrame, @"A1.initWithFrame");
    BHCFInstall(cls, @"preferredHeight", YES, @"d@:", (IMP)cf_preferredHeight, (IMP *)&gCF_preferredHeight, @"A2.preferredHeight");
    BHCFInstall(cls, @"p_contentHeight", NO, @"d@:", (IMP)cf_contentHeight, (IMP *)&gCF_contentHeight, @"A3.p_contentHeight");
    BHCFInstall(cls, @"p_baseHeaderHeight", NO, @"d@:", (IMP)cf_baseHeaderHeight, (IMP *)&gCF_baseHeaderHeight, @"A4.p_baseHeaderHeight");
    BHCFInstall(cls, @"layoutSubviews", NO, @"v@:", (IMP)cf_layoutSubviews, (IMP *)&gCF_layout, @"A5.layoutSubviews");
    BHLog(@"[BHChatFix] install end");
}
