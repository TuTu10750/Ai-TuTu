//
//  BHWhite109Fix.m — 白块 v3：筛选行真身定位与锚定（build 074W109EXP3）
//
//  EXP2 真机结论：menuView y 13→67 已改，但「距离/在线」筛选行仍不可见 → menuView 不是筛选行本体。
//  v3 做法：
//    1) p_totalHeight 277.0 → 168.0（保留，门控 = BHSwitch_no_nearby_ad 去广开关）
//    2) refreshUI 后 dump TopFix + emptyHeader 完整子视图树（前 3 次），找含「距离/在线」的真实视图
//    3) 锚定：去广开时把真实筛选行放到「标题下方窗口可见区」；关时还原
//  只动身边页 TopFix 相关视图；不碰 bd_statusBar_H / 聊天 / 同城。
//
#import "BHWhite109Fix.h"
#import <objc/runtime.h>
#import <objc/message.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
extern BOOL BHSwitchEnabled(NSString *key);

#define WHITE_BLOCK_109     109.0
#define WHITE_BLOCK_277     277.0
#define WHITE_BLOCK_TARGET  (WHITE_BLOCK_277 - WHITE_BLOCK_109)   // 168.0

// 目标窗口带（任务书 §1.3：约 y 110–150 屏幕坐标）
#define W3_BAND_TOP     110.0
#define W3_BAND_BOTTOM  150.0

static NSString *const kSwitchKey = @"BHSwitch_no_nearby_ad";

static BOOL W3SwitchOn(void) { return BHSwitchEnabled(kSwitchKey); }

static NSString *W3Norm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static id W3Obj(id o, NSString *name) {
    if (!o) return nil;
    SEL s = NSSelectorFromString(name);
    if (![o respondsToSelector:s]) return nil;
    @try { return ((id (*)(id, SEL))objc_msgSend)(o, s); } @catch (__unused NSException *e) { return nil; }
}

static NSString *W3Fstr(UIView *v) {
    if (!v) return @"(nil)";
    CGRect f = v.frame;
    return [NSString stringWithFormat:@"{%.1f,%.1f,%.1f,%.1f}", f.origin.x, f.origin.y, f.size.width, f.size.height];
}

static NSString *W3WStr(UIView *v) {
    if (!v || !v.window) return @"(no-window)";
    CGRect w = [v.superview convertRect:v.frame toView:v.window];
    return [NSString stringWithFormat:@"{%.1f,%.1f,%.1f,%.1f}", w.origin.x, w.origin.y, w.size.width, w.size.height];
}

#pragma mark - 1) p_totalHeight

static double (*gW3_pTotalOrig)(id, SEL) = NULL;
static unsigned long gW3Hit = 0, gW3Pass = 0;

static double w3_pTotalHeight(id self, SEL _cmd) {
    double ret = gW3_pTotalOrig ? gW3_pTotalOrig(self, _cmd) : -1.0;
    BOOL sw = W3SwitchOn();
    double out = ret;
    if (sw && fabs(ret - WHITE_BLOCK_277) < 0.01) {
        out = WHITE_BLOCK_TARGET;
        gW3Hit++;
        BHLog(@"[BHWhite109] hit tag=074W109EXP3 self=%p ret=%.1f returned=%.1f delta=%.1f n=%lu",
              (__bridge void *)self, ret, out, ret - out, (unsigned long)gW3Hit);
    } else {
        gW3Pass++;
        if (gW3Pass <= 20) {
            BHLog(@"[BHWhite109] pass tag=074W109EXP3 self=%p ret=%.1f returned=%.1f nearbyAd=%d n=%lu",
                  (__bridge void *)self, ret, out, sw ? 1 : 0, (unsigned long)gW3Pass);
        }
    }
    return out;
}

#pragma mark - 树 dump（前 3 次 refreshUI）

static int gW3DumpCount = 0;

static void W3DumpTree(UIView *root, NSString *role, int depth, int *budget) {
    if (!root || *budget <= 0) return;
    *budget -= 1;
    NSString *cls = NSStringFromClass([root class]);
    // 识别可能的筛选行信号：类名/title/label 文本含“距离/在线/交友/筛选”
    NSMutableString *sig = [NSMutableString string];
    @try {
        if ([root isKindOfClass:[UILabel class]]) {
            NSString *t = ((UILabel *)root).text;
            if (t.length) [sig appendFormat:@" text=%@", t];
        }
        if ([root isKindOfClass:[UIButton class]]) {
            NSString *t = [((UIButton *)root) titleForState:UIControlStateNormal];
            if (t.length) [sig appendFormat:@" title=%@", t];
        }
        if (sig.length == 0) {
            // 遍历一层找 UILabel 文本（容器类按钮）
            for (UIView *s in root.subviews) {
                if ([s isKindOfClass:[UILabel class]] && ((UILabel *)s).text.length) {
                    [sig appendFormat:@" lbl=%@", ((UILabel *)s).text];
                    break;
                }
            }
        }
    } @catch (__unused NSException *e) {}
    BHLog(@"[BHWhite109] tree tag=074W109EXP3 role=%@ d=%d cls=%@ frame=%@ win=%@ hidden=%d alpha=%.2f super=%@%@",
          role, depth, cls, W3Fstr(root), W3WStr(root), root.hidden ? 1 : 0, (double)root.alpha,
          root.superview ? NSStringFromClass([root.superview class]) : @"(nil)", sig);
    for (UIView *s in root.subviews) {
        W3DumpTree(s, role, depth + 1, budget);
    }
}

#pragma mark - 3) 锚定真实筛选行

static void (*gW3_refreshUIOrig)(id, SEL) = NULL;
static BOOL gW3InFix = NO;

// C 递归扫描：找含「距离」「在线」的 UILabel/UIButton（不用 block，避免 retain cycle）
static BOOL W3ScanForText(UIView *x, int depth, int *scan) {
    if (!x || depth > 5 || *scan > 40) return NO;
    (*scan)++;
    @try {
        if ([x isKindOfClass:[UILabel class]]) {
            NSString *t = ((UILabel *)x).text;
            if (t.length && ([t containsString:@"距离"] || [t containsString:@"在线"])) return YES;
        }
        if ([x isKindOfClass:[UIButton class]]) {
            NSString *t = [((UIButton *)x) titleForState:UIControlStateNormal];
            if (t.length && ([t containsString:@"距离"] || [t containsString:@"在线"])) return YES;
        }
    } @catch (__unused NSException *e) {}
    for (UIView *s in x.subviews) { if (W3ScanForText(s, depth + 1, scan)) return YES; }
    return NO;
}

// 判断某视图是否为“筛选行本体”：容器内有「距离」「在线」这类文本，或类名含 Sort/Filter/Line
static BOOL W3LooksLikeFilterRow(UIView *v) {
    if (!v) return NO;
    NSString *cn = NSStringFromClass([v class]);
    if ([cn rangeOfString:@"Filter"].location != NSNotFound) return YES;
    if ([cn rangeOfString:@"Sort"].location != NSNotFound) return YES;
    // 用 C 递归（避免 block 自捕获 retain cycle，-Werror 会拦）
    __block BOOL hit = NO;
    hit = W3ScanForText(v, 0, 0);
    return hit;
}

// 在 TopFix 子树里找筛选行（最外层的匹配者）
static UIView *W3FindFilterRow(UIView *root, int depth) {
    if (!root || depth > 6) return nil;
    if (W3LooksLikeFilterRow(root)) {
        // 若子视图也匹配，取较外层（视觉上覆盖整行）
        return root;
    }
    for (UIView *s in root.subviews) {
        UIView *r = W3FindFilterRow(s, depth + 1);
        if (r) return r;
    }
    return nil;
}

static void w3_anchorFilterRow(id self, UIView *topFix) {
    @try {
        BOOL sw = W3SwitchOn();
        UIView *row = W3FindFilterRow(topFix, 0);
        if (!row) {
            BHLog(@"[BHWhite109] anchor tag=074W109EXP3 self=%p nearbyAd=%@ row=(not-found) — 等待树 dump 定位",
                  (__bridge void *)self, sw ? @"on" : @"off");
            return;
        }
        NSString *cls = NSStringFromClass([row class]);
        CGRect f0 = row.frame;
        CGRect w0 = row.window ? [row.superview convertRect:row.frame toView:row.window] : CGRectZero;
        NSString *fw0 = W3Fstr(row);
        NSString *ww0 = W3WStr(row);

        if (sw) {
            // 目标：窗口坐标落进 110–150 带
            CGFloat wy = w0.origin.y;
            if (w0.size.height <= 0) {
                BHLog(@"[BHWhite109] anchor tag=074W109EXP3 row=%@ winHeight=0 (skip)", cls);
                return;
            }
            if (wy >= W3_BAND_TOP && wy <= W3_BAND_BOTTOM) {
                BHLog(@"[BHWhite109] anchor tag=074W109EXP3 row=%@ already-in-band winBefore=%@", cls, ww0);
                return;
            }
            CGFloat targetWinY = W3_BAND_TOP;
            CGFloat deltaWin = targetWinY - wy;
            // 窗口位移 → 父坐标系位移（同父坐标系下 1:1，无缩放情况）
            CGFloat newY = f0.origin.y + deltaWin;
            gW3InFix = YES;
            CGRect nf = f0; nf.origin.y = newY;
            row.frame = nf;
            gW3InFix = NO;
            BHLog(@"[BHWhite109] anchor tag=074W109EXP3 row=%@ nearAd=on frameBefore=%@ frameAfter=%@ winBefore=%@ winAfter=%@ deltaWin=%.1f band=[%.0f,%.0f]",
                  cls, fw0, W3Fstr(row), ww0, W3WStr(row), deltaWin, W3_BAND_TOP, W3_BAND_BOTTOM);
        } else {
            // 关：不做还原（宿主下次 refreshUI 会按 53.0 重排），只记录
            BHLog(@"[BHWhite109] anchor tag=074W109EXP3 row=%@ nearAd=off frame=%@ win=%@ (host layout passthrough)",
                  cls, fw0, ww0);
        }
    } @catch (__unused NSException *e) {}
}

static void w3_refreshUI(id self, SEL _cmd) {
    if (gW3InFix) { if (gW3_refreshUIOrig) gW3_refreshUIOrig(self, _cmd); return; }
    if (gW3_refreshUIOrig) gW3_refreshUIOrig(self, _cmd);
    UIView *tf = (UIView *)self;
    if (gW3DumpCount < 3) {
        gW3DumpCount++;
        int budget = 90;
        UIView *hdr = (UIView *)W3Obj(self, @"emptyHeader");
        BHLog(@"[BHWhite109] tree begin tag=074W109EXP3 n=%d nearAd=%@ topFix=%@ hdrH=%.1f win=%@",
              gW3DumpCount, W3SwitchOn() ? @"on" : @"off", W3Fstr(tf),
              hdr ? hdr.frame.size.height : -1.0, W3WStr(tf));
        if (tf) W3DumpTree(tf, @"topfix", 0, &budget);
        if (hdr) { budget = 40; W3DumpTree(hdr, @"header", 0, &budget); }
        BHLog(@"[BHWhite109] tree end tag=074W109EXP3 n=%d", gW3DumpCount);
    }
    w3_anchorFilterRow(self, tf);
}

#pragma mark - 安装

static void W3Install(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHWhite109] install %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = W3Norm(enc), *ne = W3Norm([expect UTF8String]);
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

void BHWhite109FixInstall(void) {
    Class topFix = NSClassFromString(@"BDNearbyTopFixView");
    if (!topFix) { BHLog(@"[BHWhite109] install aborted: BDNearbyTopFixView absent"); return; }
    BHLog(@"[BHWhite109] install begin build=074W109EXP3 switch=%@ band=[%.0f,%.0f] dumpFirstN=3",
          kSwitchKey, W3_BAND_TOP, W3_BAND_BOTTOM);
    W3Install(topFix, @"p_totalHeight", @"d@:", (IMP)w3_pTotalHeight, (IMP *)&gW3_pTotalOrig, @"W109EXP3.p_totalHeight");
    W3Install(topFix, @"refreshUI", @"v@:", (IMP)w3_refreshUI, (IMP *)&gW3_refreshUIOrig, @"W109EXP3.refreshUI(dump+anchor)");
    BHLog(@"[BHWhite109] install end tag=074W109EXP3 target=%.1f", WHITE_BLOCK_TARGET);
}