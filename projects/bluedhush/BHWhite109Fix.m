//
//  BHWhite109Fix.m — 白块 EXP5：header 本体钉死 + 筛选钉 header（build 074W109EXP5）
//
//  EXP4 真机结论：p_totalHeight 277→168 生效、sync 钳 168 生效、筛选 reparent 到 TopFix y=132 成功；
//  但刷动时 BDNearbyHeaderView 本体随滚动上移/收缩，钉在 TopFix 里的筛选跟着走 → 仍被白块挡。
//
//  EXP5 做法（门控 = BHSwitch_no_nearby_ad 去广开关，开=修，关=全透传）：
//    1) p_totalHeight 277.0 → 168.0（保留）
//    2) synchronizeTopHeaderWithHeight: 恒钳 168.0（保留）
//    3) BDNearbyHeaderView setFrame: 恒 {0,0,宽,168}（静态核实：本类无自有 setFrame:，
//       继承自 UIView → 必须 class_addMethod 只在本类加，绝不动 UIView）
//    4) 筛选行 BDTabSwitchView reparent 到 header 本体，frame {15,132,425,27} bringToFront，
//       每次 refreshUI 校验复位；header setFrame 后也补一次
//    5) 删树 dump，保留 pin/sync/header 日志
//
#import "BHWhite109Fix.h"
#import <objc/runtime.h>
#import <objc/message.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
extern BOOL BHSwitchEnabled(NSString *key);

#define WHITE_BLOCK_109     109.0
#define WHITE_BLOCK_277     277.0
#define WHITE_BLOCK_TARGET  (WHITE_BLOCK_277 - WHITE_BLOCK_109)   // 168.0

static NSString *const kSwitchKey = @"BHSwitch_no_nearby_ad";

static BOOL W5SwitchOn(void) { return BHSwitchEnabled(kSwitchKey); }

static NSString *W5Norm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static id W5Obj(id o, NSString *name) {
    if (!o) return nil;
    SEL s = NSSelectorFromString(name);
    if (![o respondsToSelector:s]) return nil;
    @try { return ((id (*)(id, SEL))objc_msgSend)(o, s); } @catch (__unused NSException *e) { return nil; }
}

static NSString *W5Fstr(UIView *v) {
    if (!v) return @"(nil)";
    CGRect f = v.frame;
    return [NSString stringWithFormat:@"{%.1f,%.1f,%.1f,%.1f}", f.origin.x, f.origin.y, f.size.width, f.size.height];
}

static NSString *W5WStr(UIView *v) {
    if (!v || !v.window) return @"(no-window)";
    CGRect w = [v.superview convertRect:v.frame toView:v.window];
    return [NSString stringWithFormat:@"{%.1f,%.1f,%.1f,%.1f}", w.origin.x, w.origin.y, w.size.width, w.size.height];
}

#pragma mark - 1) p_totalHeight 277 -> 168

static double (*gW5_pTotalOrig)(id, SEL) = NULL;
static unsigned long gW5Hit = 0, gW5Pass = 0;

static double w5_pTotalHeight(id self, SEL _cmd) {
    double ret = gW5_pTotalOrig ? gW5_pTotalOrig(self, _cmd) : -1.0;
    BOOL sw = W5SwitchOn();
    double out = ret;
    if (sw && fabs(ret - WHITE_BLOCK_277) < 0.01) {
        out = WHITE_BLOCK_TARGET;
        gW5Hit++;
        BHLog(@"[BHWhite109] hit tag=074W109EXP5 self=%p ret=%.1f returned=%.1f delta=%.1f n=%lu",
              (__bridge void *)self, ret, out, ret - out, (unsigned long)gW5Hit);
    } else {
        gW5Pass++;
        if (gW5Pass <= 20) {
            BHLog(@"[BHWhite109] pass tag=074W109EXP5 self=%p ret=%.1f returned=%.1f nearbyAd=%d n=%lu",
                  (__bridge void *)self, ret, out, sw ? 1 : 0, (unsigned long)gW5Pass);
        }
    }
    return out;
}

#pragma mark - 2) synchronizeTopHeaderWithHeight: 恒钳 168

static void (*gW5_syncOrig)(id, SEL, double) = NULL;
static int gW5_syncLog = 0;

static void w5_syncTopHeader(id self, SEL _cmd, double h) {
    double pass = h;
    BOOL sw = W5SwitchOn();
    if (sw) pass = WHITE_BLOCK_TARGET;   // 168.0，杀变大变小
    if (gW5_syncLog < 20) {
        gW5_syncLog++;
        BHLog(@"[BHWhite109] sync tag=074W109EXP5 n=%d nearAd=%@ hOrig=%.1f hPass=%.1f", gW5_syncLog, sw ? @"on" : @"off", h, pass);
    }
    if (gW5_syncOrig) gW5_syncOrig(self, _cmd, pass);
}

#pragma mark - 3) 筛选行钉到 header 本体

static __weak UIView *gW5Row = nil;

static UIView *W5FindRow(UIView *root, int depth) {
    if (!root || depth > 8) return nil;
    NSString *cn = NSStringFromClass([root class]);
    if ([cn containsString:@"TabSwitchView"] || [cn containsString:@"TabSwitch"]) return root;
    for (UIView *s in root.subviews) {
        UIView *r = W5FindRow(s, depth + 1);
        if (r) return r;
    }
    return nil;
}

// 门控开：reparent 到 header 本体 + frame 钉死 {15,132,425,27} + bringToFront
// logIt=YES 时打 pin 行（refreshUI 校验用），NO 时静默（header setFrame 补偿用）
static void W5PinRow(UIView *header, UIView *topFix, BOOL logIt) {
    @try {
        if (!header) return;
        BOOL sw = W5SwitchOn();
        UIView *row = gW5Row;
        if (!row || ![row isDescendantOfView:header]) {
            row = W5FindRow(header, 0);
            if (!row) row = W5FindRow(topFix, 0);
            gW5Row = row;
        }
        if (!row) {
            if (logIt) BHLog(@"[BHWhite109] pin tag=074W109EXP5 row=(not-found) nearAd=%@ header=%@", sw ? @"on" : @"off", W5Fstr(header));
            return;
        }
        NSString *cls = NSStringFromClass([row class]);
        NSString *fBefore = W5Fstr(row);
        NSString *wBefore = W5WStr(row);
        if (!sw) {
            if (logIt) BHLog(@"[BHWhite109] pin tag=074W109EXP5 row=%@ nearAd=off frame=%@ win=%@ (passthrough)",
                             cls, fBefore, wBefore);
            return;
        }
        BOOL reparented = NO;
        if (row.superview != header) {
            [row removeFromSuperview];
            [header addSubview:row];
            reparented = YES;
        }
        CGRect target = CGRectMake(15.0, 132.0, 425.0, 27.0);
        BOOL moved = !CGRectEqualToRect(row.frame, target);
        if (moved) row.frame = target;
        [header bringSubviewToFront:row];
        if (logIt || reparented || moved) {
            BHLog(@"[BHWhite109] pin tag=074W109EXP5 row=%@ nearAd=on reparented=%d moved=%d frameBefore=%@ frameAfter=%@ winBefore=%@ winAfter=%@ header=%@",
                  cls, reparented ? 1 : 0, moved ? 1 : 0, fBefore, W5Fstr(row), wBefore, W5WStr(row), W5Fstr(header));
        }
    } @catch (__unused NSException *e) {}
}

#pragma mark - 4) BDNearbyHeaderView setFrame: 恒 {0,0,宽,168}

static void (*gW5_setFrameOrig)(id, SEL, CGRect) = NULL;
static int gW5_frameLog = 0;
static BOOL gW5_inSetFrame = NO;

static void w5_headerSetFrame(UIView *self, SEL _cmd, CGRect r) {
    CGRect out = r;
    BOOL sw = W5SwitchOn();
    if (sw) {
        CGFloat w = r.size.width;
        if (w <= 0.5) w = self.superview ? self.superview.bounds.size.width : 0.0;
        out = CGRectMake(0.0, 0.0, w, WHITE_BLOCK_TARGET);
    }
    if (gW5_frameLog < 20) {
        gW5_frameLog++;
        BHLog(@"[BHWhite109] header tag=074W109EXP5 n=%d nearAd=%@ orig=%@ pass=%@",
              gW5_frameLog, sw ? @"on" : @"off", W5Fstr((UIView *)self), [NSString stringWithFormat:@"{%.1f,%.1f,%.1f,%.1f}", out.origin.x, out.origin.y, out.size.width, out.size.height]);
    }
    if (gW5_setFrameOrig) ((void (*)(id, SEL, CGRect))gW5_setFrameOrig)(self, _cmd, out);
    if (sw && !gW5_inSetFrame) {
        gW5_inSetFrame = YES;
        W5PinRow(self, self.superview, NO);
        gW5_inSetFrame = NO;
    }
}

#pragma mark - 5) refreshUI：校验筛选位置

static void (*gW5_refreshOrig)(id, SEL) = NULL;

static void w5_refreshUI(id self, SEL _cmd) {
    if (gW5_refreshOrig) gW5_refreshOrig(self, _cmd);
    UIView *topFix = (UIView *)self;
    UIView *hdr = (UIView *)W5Obj(self, @"emptyHeader");
    W5PinRow(hdr, topFix, YES);
}

#pragma mark - 安装

static void W5Install(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHWhite109] install %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = W5Norm(enc), *ne = W5Norm([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHWhite109] install %@ expected=%@ actual=%@ sim_match=0 installed=0 (STOP)", label, expect,
              enc ? @(enc) : @"(null)");
        return;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHWhite109] install %@ expected=%@ actual=%s sim_match=1 installed=1 orig=%p", label, expect, enc, (void *)cur);
}

// header 的 setFrame: 是 UIView 继承来的：只在本类 class_addMethod，绝不动 UIView 的 Method
static void W5InstallHeaderSetFrame(Class headerCls) {
    if (!headerCls) { BHLog(@"[BHWhite109] install header.setFrame installed=0 reason=class absent"); return; }
    SEL sel = @selector(setFrame:);
    const char *expect = "v@:{CGRect={CGPoint=dd}{CGSize=dd}}";
    Method inherited = class_getInstanceMethod(headerCls, sel);
    const char *enc = inherited ? method_getTypeEncoding(inherited) : NULL;
    NSString *na = W5Norm(enc), *ne = W5Norm(expect);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!inherited || !sim) {
        BHLog(@"[BHWhite109] install header.setFrame expected=%@ actual=%@ sim_match=0 installed=0 (STOP)", @(expect),
              enc ? @(enc) : @"(null)");
        return;
    }
    IMP orig = method_getImplementation(inherited);
    gW5_setFrameOrig = (void (*)(id, SEL, CGRect))orig;
    BOOL defined = NO;
    unsigned int cnt = 0;
    Method *list = class_copyMethodList(headerCls, &cnt);
    for (unsigned int i = 0; i < cnt; i++) {
        if (method_getName(list[i]) == sel) { defined = YES; break; }
    }
    if (list) free(list);
    BOOL ok = NO;
    if (defined) {
        method_setImplementation(inherited, (IMP)w5_headerSetFrame);
        ok = YES;
    } else {
        ok = class_addMethod(headerCls, sel, (IMP)w5_headerSetFrame, enc);
    }
    BHLog(@"[BHWhite109] install header.setFrame actual=%s sim_match=1 definedSelf=%d addMethod=%d installed=%d orig=%p super=%@",
          enc, defined ? 1 : 0, defined ? 0 : 1, ok ? 1 : 0, (void *)orig,
          NSStringFromClass(class_getSuperclass(headerCls)) ?: @"(nil)");
}

void BHWhite109FixInstall(void) {
    Class topFix = NSClassFromString(@"BDNearbyTopFixView");
    if (!topFix) { BHLog(@"[BHWhite109] install aborted: BDNearbyTopFixView absent"); return; }
    BHLog(@"[BHWhite109] install begin build=074W109EXP5 switch=%@ target=%.1f row={15,132,425,27}",
          kSwitchKey, WHITE_BLOCK_TARGET);
    W5Install(topFix, @"p_totalHeight", @"d@:", (IMP)w5_pTotalHeight, (IMP *)&gW5_pTotalOrig, @"W109EXP5.p_totalHeight");
    W5Install(topFix, @"refreshUI", @"v@:", (IMP)w5_refreshUI, (IMP *)&gW5_refreshOrig, @"W109EXP5.refreshUI(pin)");
    Class subVC = NSClassFromString(@"BDNearbyMakeFriendsSubPageController");
    W5Install(subVC, @"synchronizeTopHeaderWithHeight:", @"v@:d", (IMP)w5_syncTopHeader, (IMP *)&gW5_syncOrig, @"W109EXP5.synchronizeTopHeaderWithHeight");
    Class headerCls = NSClassFromString(@"BDNearbyHeaderView");
    W5InstallHeaderSetFrame(headerCls);
    BHLog(@"[BHWhite109] install end tag=074W109EXP5 target=%.1f", WHITE_BLOCK_TARGET);
}
