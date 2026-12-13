//
//  BHWhite109Fix.m — 白块实验版 v2：筛选行锚定修复（build 074W109EXP2）
//
//  两处改动（都在身边页 TopFix 内，不碰 bd_statusBar_H / 聊天 / 同城）：
//  1) hook `-p_totalHeight`：ret==277.0 → 168.0（EXP1 已验证有效）；其余值（176/321）原样透传。
//  2) hook `-refreshUI`：在 orig 之后，把 TopFix 的筛选行容器（menuView）的 top 重新锚定到标题下方。
//
//  【为什么要 2】实测（静态）：refreshUI 里固定 `menuView.setTop(53.0)`（常量池 0x106a8c5b0 = 53.0），
//  53.0 是按 277 的高 header 设计的偏移；header 减到 168 后 menuView 的 top 仍按 53（相对 TopFix 顶部）放置，
//  而 TopFix 内部 title/footer 布局按新高度重排，导致筛选行被顶到标题区上方裁掉，下拉刷新才露出。
//  修正：把 menuView 的 top 锚定为「标题下方可见位置」，即 footerContentView 底边（其自身已随高度重排）。
//
//  【开关】并入身边页去广开关 `BHSwitch_no_nearby_ad`（Arue 2026-12-14 01:46 定，最终成品形态）：
//       去广开 = 168 + 筛选行锚定；去广关 = 原值透传 + 还原 menuView 原 top（不重装即可 A/B）。
//
#import "BHWhite109Fix.h"
#import <objc/runtime.h>
#import <objc/message.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
extern BOOL BHSwitchEnabled(NSString *key);

// 常量（具名 + 来源注释）
#define WHITE_BLOCK_109     109.0   // = bd_statusBar_H(59.0) + p_totalHeight 末尾 50.0
#define WHITE_BLOCK_277     277.0   // 实测稳态返回值
#define WHITE_BLOCK_TARGET  (WHITE_BLOCK_277 - WHITE_BLOCK_109)   // 168.0
#define WHITE_GAP_TITLE      53.0   // 原始 menuView.setTop 常量（常量池 0x106a8c5b0 = 53.0），仅用于日志对照

static NSString *const kSwitchKey = @"BHSwitch_no_nearby_ad";   // 身边页去广开关（最终门控）

static BOOL W2SwitchOn(void) {
    return BHSwitchEnabled(kSwitchKey);
}

static NSString *W2Norm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static id W2Obj(id o, NSString *name) {
    if (!o) return nil;
    SEL s = NSSelectorFromString(name);
    if (![o respondsToSelector:s]) return nil;
    @try { return ((id (*)(id, SEL))objc_msgSend)(o, s); } @catch (__unused NSException *e) { return nil; }
}

#pragma mark - 1) p_totalHeight: 277 → 168

static double (*gW2_pTotalOrig)(id, SEL) = NULL;
static unsigned long gW2Hit = 0, gW2Pass = 0;

static double w2_pTotalHeight(id self, SEL _cmd) {
    double ret = gW2_pTotalOrig ? gW2_pTotalOrig(self, _cmd) : -1.0;
    BOOL sw = W2SwitchOn();
    double out = ret;
    if (sw && fabs(ret - WHITE_BLOCK_277) < 0.01) {
        out = WHITE_BLOCK_TARGET;
        gW2Hit++;
        BHLog(@"[BHWhite109] hit tag=074W109EXP2 self=%p ret=%.1f returned=%.1f delta=%.1f thread=%s n=%lu",
              (__bridge void *)self, ret, out, ret - out,
              ([[NSThread currentThread] isMainThread] ? "main" : "bg"), (unsigned long)gW2Hit);
    } else {
        gW2Pass++;
        if (gW2Pass <= 20) {
            BHLog(@"[BHWhite109] pass tag=074W109EXP2 self=%p ret=%.1f returned=%.1f nearbyAdSwitch=%d n=%lu",
                  (__bridge void *)self, ret, out, sw ? 1 : 0, (unsigned long)gW2Pass);
        }
    }
    return out;
}

#pragma mark - 2) refreshUI: 筛选行（menuView）锚定到标题下方

static void (*gW2_refreshUIOrig)(id, SEL) = NULL;
static BOOL gW2InFix = NO;

static NSString *W2FrameStr(UIView *v) {
    if (!v) return @"(nil)";
    CGRect f = v.frame;
    return [NSString stringWithFormat:@"{%.1f,%.1f,%.1f,%.1f}", f.origin.x, f.origin.y, f.size.width, f.size.height];
}

static void w2_anchorFilterRow(id self) {
    @try {
        UIView *menu = (UIView *)W2Obj(self, @"menuView");
        UIView *footerContent = (UIView *)W2Obj(self, @"footerContentView");
        UIView *footer = (UIView *)W2Obj(self, @"footerView");
        UIView *header = (UIView *)W2Obj(self, @"headerView");
        if (!menu) return;

        BOOL sw = W2SwitchOn();
        CGRect mf0 = menu.frame;
        NSString *before = W2FrameStr(menu);
        CGFloat target;
        if (sw) {
            // 锚定到 footerContentView 底边（标题/筛选行容器随 header 高度重排），
            // footerContentView 缺失时退回 footerView 底边；两者都缺则退回 53.0 原值（不改）。
            UIView *anchorView = footerContent ?: footer;
            if (anchorView) {
                target = CGRectGetMaxY(anchorView.frame);
            } else {
                target = mf0.origin.y;
            }
        } else {
            target = WHITE_GAP_TITLE;   // 关：还原原始 53.0 锚点
        }
        if (fabs(mf0.origin.y - target) < 0.5) return;   // 已在目标位置，不动
        gW2InFix = YES;
        CGRect nf = mf0;
        nf.origin.y = target;
        menu.frame = nf;
        gW2InFix = NO;
        BHLog(@"[BHWhite109] anchor tag=074W109EXP2 self=%p nearAd=%@ menuBefore=%@ menuAfter=%@ target=%.1f hdrH=%.1f footerY=%.1f footerContentMaxY=%.1f t=%.3f",
              (__bridge void *)self, sw ? @"on" : @"off", before, W2FrameStr(menu), target,
              header ? header.frame.size.height : -1.0,
              footer ? footer.frame.origin.y : -1.0,
              footerContent ? CGRectGetMaxY(footerContent.frame) : -1.0,
              (double)[NSDate timeIntervalSinceReferenceDate]);
    } @catch (__unused NSException *e) {}
}

static void w2_refreshUI(id self, SEL _cmd) {
    if (gW2InFix) { if (gW2_refreshUIOrig) gW2_refreshUIOrig(self, _cmd); return; }
    if (gW2_refreshUIOrig) gW2_refreshUIOrig(self, _cmd);
    w2_anchorFilterRow(self);
}

#pragma mark - 安装

static void W2Install(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHWhite109] install %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = W2Norm(enc), *ne = W2Norm([expect UTF8String]);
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
    BHLog(@"[BHWhite109] install begin build=074W109EXP2 switchKey=%@ (nearby-ad switch is the gate; EXP1 independent switch removed)",
          kSwitchKey);
    W2Install(topFix, @"p_totalHeight", @"d@:", (IMP)w2_pTotalHeight, (IMP *)&gW2_pTotalOrig, @"W109EXP2.p_totalHeight");
    W2Install(topFix, @"refreshUI", @"v@:", (IMP)w2_refreshUI, (IMP *)&gW2_refreshUIOrig, @"W109EXP2.refreshUI(anchor)");
    BHLog(@"[BHWhite109] install end tag=074W109EXP2 constant109=%.1f (=59.0 statusBar + 50.0 const) target=%.1f filterAnchor=titleBelow(menuView.top=footerContentView.maxY when on; 53.0 when off)",
          WHITE_BLOCK_109, WHITE_BLOCK_TARGET);
}