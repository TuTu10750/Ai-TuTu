//
//  BHWhite109Fix.m — 白块 EXP11：列表 inset 对齐 140（build 074W109EXP11）
//
//  EXP7 真机：刚进锁得稳，滑动后筛选消失。日志 host=BDNearbyMakeFriendsSubPageController，
//  它的 view 本身随滚动平移（winBefore y=-74/90/23），pin 只在 refresh/layout 时纠正，滚动中无人补钉。
//
//  EXP8 做法（门控 = BHSwitch_no_nearby_ad 去广开关，开=修，关=全透传）：
//    1) p_totalHeight 277→140 / sync 钳 140 / header setFrame 钉 {0,0,宽,140}（EXP10）
//    2) host 上移一层：筛选 + 白底 reparent 到 BDNearbyBViewController（pager owner，parentViewController 链找）的 view
//    3) CADisplayLink 逐帧校验：身边页可见期间每帧查 superview/frame/hidden，漂移即复位；
//       离页（host 不在 window 或 header 横向偏移）隐藏 backing+筛选，返回恢复
//    4) 日志只记纠正与显隐切换
//
#import "BHWhite109Fix.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <QuartzCore/QuartzCore.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
extern BOOL BHSwitchEnabled(NSString *key);

#define WHITE_BLOCK_109     109.0
#define WHITE_BLOCK_277     277.0
#define WHITE_BLOCK_TARGET  140.0   // EXP10：总高 277→140（列表紧贴筛选）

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

#pragma mark - 1) p_totalHeight 277 -> 140

static double (*gW5_pTotalOrig)(id, SEL) = NULL;
static unsigned long gW5Hit = 0, gW5Pass = 0;

static double w5_pTotalHeight(id self, SEL _cmd) {
    double ret = gW5_pTotalOrig ? gW5_pTotalOrig(self, _cmd) : -1.0;
    BOOL sw = W5SwitchOn();
    double out = ret;
    if (sw && fabs(ret - WHITE_BLOCK_277) < 0.01) {
        out = WHITE_BLOCK_TARGET;
        gW5Hit++;
        BHLog(@"[BHWhite109] hit tag=074W109EXP11 self=%p ret=%.1f returned=%.1f delta=%.1f n=%lu",
              (__bridge void *)self, ret, out, ret - out, (unsigned long)gW5Hit);
    } else {
        gW5Pass++;
        if (gW5Pass <= 20) {
            BHLog(@"[BHWhite109] pass tag=074W109EXP11 self=%p ret=%.1f returned=%.1f nearbyAd=%d n=%lu",
                  (__bridge void *)self, ret, out, sw ? 1 : 0, (unsigned long)gW5Pass);
        }
    }
    return out;
}

#pragma mark - 2) synchronizeTopHeaderWithHeight: 恒钳 140

static void (*gW5_syncOrig)(id, SEL, double) = NULL;
static int gW5_syncLog = 0;

static void w5_syncTopHeader(id self, SEL _cmd, double h) {
    double pass = h;
    BOOL sw = W5SwitchOn();
    if (sw) pass = WHITE_BLOCK_TARGET;   // 140.0，杀变大变小
    if (gW5_syncLog < 20) {
        gW5_syncLog++;
        BHLog(@"[BHWhite109] sync tag=074W109EXP11 n=%d nearAd=%@ hOrig=%.1f hPass=%.1f", gW5_syncLog, sw ? @"on" : @"off", h, pass);
    }
    if (gW5_syncOrig) gW5_syncOrig(self, _cmd, pass);
}

#pragma mark - 3) 筛选钉 pager 视图

static __weak UIView *gW8Header = nil;
static __weak UIView *gW8Host = nil;
static __weak UIView *gW7Row = nil;
static __weak UIView *gW7Backing = nil;
static BOOL gW5_inPin = NO;
static BOOL gW5_hadRow = NO;
static BOOL gW7_backingOffLogged = NO;
static BOOL gW8_visible = YES;
static BOOL gW8_hasVis = NO;
static unsigned long gW8_corr = 0;
static CADisplayLink *gW8Link = nil;

static UIView *W7FindRow(UIView *root, int depth) {
    if (!root || depth > 8) return nil;
    NSString *cn = NSStringFromClass([root class]);
    if ([cn containsString:@"TabSwitchView"] || [cn containsString:@"TabSwitch"]) return root;
    for (UIView *s in root.subviews) {
        UIView *r = W7FindRow(s, depth + 1);
        if (r) return r;
    }
    return nil;
}

// 只扫直接子视图（逐帧用，便宜）
static UIView *W7FindRowShallow(UIView *root) {
    for (UIView *s in root.subviews) {
        NSString *cn = NSStringFromClass([s class]);
        if ([cn containsString:@"TabSwitchView"] || [cn containsString:@"TabSwitch"]) return s;
    }
    return nil;
}

static UIViewController *W7FindVC(UIView *v) {
    id r = v;
    int guard = 0;
    while (r && guard++ < 64) {
        if ([r isKindOfClass:[UIViewController class]]) return (UIViewController *)r;
        r = [r nextResponder];
    }
    return nil;
}

// pager owner：沿 parentViewController 链找 BDNearbyBViewController，找不到退回最上层父 VC
static UIView *W8ResolveHost(UIView *header) {
    UIViewController *vc = W7FindVC(header);
    if (!vc) return header;
    UIViewController *pager = nil;
    UIViewController *cur = vc;
    UIViewController *top = vc;
    int guard = 0;
    while (cur && guard++ < 16) {
        top = cur;
        NSString *cn = NSStringFromClass([cur class]);
        if ([cn containsString:@"BDNearbyBViewController"]) { pager = cur; break; }
        cur = cur.parentViewController;
    }
    UIViewController *use = pager ?: top;
    UIView *v = use.view;
    if (!v) v = vc.view;
    return v ?: header;
}

// 身边页可见：host 在 window，且 header 横向没被 pager 推走（同城页 x 偏移）
static BOOL W8IsVisible(UIView *host, UIView *header) {
    if (!host || !host.window) return NO;
    if (!header || !header.window) return NO;
    CGRect hw = [host.superview convertRect:host.frame toView:host.window];
    if (fabs(hw.origin.x) >= 1.0) return NO;          // pager 本身被推走
    CGRect hr = [header.superview convertRect:header.frame toView:header.window];
    return fabs(hr.origin.x) < 1.0;                    // 同城页横向偏移
}

static void W8RemoveBacking(void) {
    UIView *b = gW7Backing;
    if (b) {
        [b removeFromSuperview];
        gW7Backing = nil;
        if (!gW7_backingOffLogged) {
            gW7_backingOffLogged = YES;
            BHLog(@"[BHWhite109] backing tag=074W109EXP11 removed (gate off)");
        }
    }
}

#pragma mark - 3.5) 列表 contentInset 对齐 140（收滑动白块）

static __weak UIScrollView *gW11List = nil;
static unsigned long gW11_fix = 0;
static unsigned long gW11_miss = 0;

// 找身边页里最大的竖向滚动列表（排除横向 pager）
static UIScrollView *W11FindList(UIView *root, int depth) {
    if (!root || depth > 8) return nil;
    UIScrollView *best = nil;
    if ([root isKindOfClass:[UIScrollView class]]) {
        UIScrollView *sv = (UIScrollView *)root;
        CGSize cs = sv.contentSize, bs = sv.bounds.size;
        if (bs.height > 200.0 && cs.height > bs.height * 1.2 && cs.width <= bs.width * 1.5) best = sv;
    }
    for (UIView *s in root.subviews) {
        UIScrollView *r = W11FindList(s, depth + 1);
        if (r && (!best || (r.bounds.size.height * r.bounds.size.width) > (best.bounds.size.height * best.bounds.size.width))) best = r;
    }
    return best;
}

static void W11FixList(UIView *header) {
    @try {
        UIScrollView *sv = gW11List;
        if (!sv || !sv.window) {
            if ((gW11_miss++ % 15) != 0) return;      // 找不到时限频重试
            UIViewController *vc = W7FindVC(header);
            UIView *page = vc.view ?: header;
            sv = W11FindList(page, 0);
            gW11List = sv;
        }
        if (!sv) return;
        gW11_miss = 0;

        CGFloat target = WHITE_BLOCK_TARGET;           // 140
        CGFloat insetBefore = sv.contentInset.top;
        BOOL changed = NO;
        if (fabs(insetBefore - target) > 0.5) {
            UIEdgeInsets in = sv.contentInset;
            in.top = target;
            sv.contentInset = in;
            changed = YES;
        }
        CGFloat offBefore = sv.contentOffset.y;
        CGFloat rest = -sv.contentInset.top;
        BOOL offChanged = NO;
        if (!sv.isDragging && !sv.isDecelerating && !sv.isTracking) {
            if (offBefore <= rest - 0.5 && offBefore >= rest - 80.0) {
                sv.contentOffset = CGPointMake(sv.contentOffset.x, rest);
                offChanged = YES;
            }
        }
        if (changed || offChanged) {
            gW11_fix++;
            if (gW11_fix <= 10 || (gW11_fix % 60) == 0) {
                BHLog(@"[BHWhite109] inset tag=074W109EXP11 n=%lu cls=%@ insetBefore=%.1f insetAfter=%.1f offsetBefore=%.1f offsetAfter=%.1f",
                      gW11_fix, NSStringFromClass([sv class]), insetBefore, sv.contentInset.top, offBefore, sv.contentOffset.y);
            }
        }
    } @catch (__unused NSException *e) {}
}

static void W8Ensure(UIView *header, UIView *topFix) {
    @try {
        if (!header || gW5_inPin) return;
        if (!W5SwitchOn()) { W8RemoveBacking(); return; }
        gW8Header = header;
        gW7_backingOffLogged = NO;

        UIView *host = gW8Host;
        if (!host || !host.window) { host = W8ResolveHost(header); gW8Host = host; }
        if (!host) host = header;

        BOOL vis = W8IsVisible(host, header);
        if (!gW8_hasVis || vis != gW8_visible) {
            gW8_hasVis = YES;
            gW8_visible = vis;
            BHLog(@"[BHWhite109] vis tag=074W109EXP11 visible=%d host=%@ headerWin=%@",
                  vis ? 1 : 0, NSStringFromClass([host class]), W5WStr(header));
        }

        UIView *row = gW7Row;
        if (!row || row.superview != host) {
            UIView *found = W7FindRowShallow(header);
            if (!found) found = W7FindRow(header, 0);
            if (!found) found = W7FindRow(topFix, 0);
            if (found && found != row) {
                if (row && row.superview) [row removeFromSuperview];
                row = found;
            } else if (!row || !row.superview) {
                row = found ?: row;
            }
        }
        if (!row) {
            if (gW5_hadRow) {
                gW5_hadRow = NO;
                BHLog(@"[BHWhite109] pin tag=074W109EXP11 row=(lost) header=%@ — 本帧未找到", W5Fstr(header));
            }
            return;
        }
        gW7Row = row;

        if (!vis) {
            BOOL changed = NO;
            if (!row.hidden) { row.hidden = YES; changed = YES; }
            UIView *b = gW7Backing;
            if (b && !b.hidden) { b.hidden = YES; changed = YES; }
            if (changed) BHLog(@"[BHWhite109] hide tag=074W109EXP11 row=%@ host=%@ — 离页隐藏", NSStringFromClass([row class]), NSStringFromClass([host class]));
            return;
        }

        NSString *cls = NSStringFromClass([row class]);
        NSString *fBefore = W5Fstr(row);
        NSString *wBefore = W5WStr(row);
        BOOL wasHidden = row.hidden;

        gW5_inPin = YES;
        BOOL reparented = NO;
        if (row.superview != host) {
            [row removeFromSuperview];
            [host addSubview:row];
            reparented = YES;
        }
        CGRect target = CGRectMake(15.0, 108.0, 425.0, 27.0);
        BOOL moved = !CGRectEqualToRect(row.frame, target);
        if (moved) row.frame = target;
        if (wasHidden) row.hidden = NO;

        BOOL backingNew = NO, backingMoved = NO;
        UIView *backing = gW7Backing;
        CGFloat bw = host.bounds.size.width;
        if (bw <= 0.5) bw = 440.0;
        if (bw > 440.0) bw = 440.0;
        CGRect bTarget = CGRectMake(0.0, 102.0, bw, 38.0);
        if (!backing) {
            backing = [[UIView alloc] init];
            backing.backgroundColor = [UIColor whiteColor];
            backing.userInteractionEnabled = NO;
            backing.frame = bTarget;
            gW7Backing = backing;
            [host insertSubview:backing belowSubview:row];
            backingNew = YES;
        } else {
            if (backing.superview != host) {
                [backing removeFromSuperview];
                [host insertSubview:backing belowSubview:row];
                backingMoved = YES;
            }
            if (!CGRectEqualToRect(backing.frame, bTarget)) { backing.frame = bTarget; backingMoved = YES; }
            if (backing.hidden) { backing.hidden = NO; backingMoved = YES; }
        }
        if (reparented || moved || wasHidden || backingNew || backingMoved) {
            [host bringSubviewToFront:row];
        }
        gW5_inPin = NO;

        if (reparented || moved || wasHidden || backingNew || backingMoved) {
            gW5_hadRow = YES;
            gW8_corr++;
            if (gW8_corr <= 20 || (gW8_corr % 60) == 0) {
                BHLog(@"[BHWhite109] pin tag=074W109EXP11 n=%lu row=%@ host=%@ reparented=%d moved=%d hiddenReset=%d backing=%d/%d frameBefore=%@ frameAfter=%@ winBefore=%@ winAfter=%@",
                      gW8_corr, cls, NSStringFromClass([host class]), reparented ? 1 : 0, moved ? 1 : 0, wasHidden ? 1 : 0,
                      backingNew ? 1 : 0, backingMoved ? 1 : 0, fBefore, W5Fstr(row), wBefore, W5WStr(row));
            }
        }
        W11FixList(header);
    } @catch (__unused NSException *e) {}
}

#pragma mark - 4) 逐帧校验（CADisplayLink）

static void W8FrameTick(void);

@interface BHW8Ticker : NSObject
- (void)onTick:(CADisplayLink *)link;
@end

@implementation BHW8Ticker
- (void)onTick:(CADisplayLink *)link { W8FrameTick(); }
@end

static BHW8Ticker *gW8Ticker = nil;

static void W8StartLink(void) {
    if (gW8Link) return;
    if (!gW8Ticker) gW8Ticker = [[BHW8Ticker alloc] init];
    gW8Link = [CADisplayLink displayLinkWithTarget:gW8Ticker selector:@selector(onTick:)];
    [gW8Link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}

static void W8FrameTick(void) {
    if (!W5SwitchOn()) {
        if (gW8Link) { [gW8Link invalidate]; gW8Link = nil; }
        W8RemoveBacking();
        return;
    }
    UIView *header = gW8Header;
    if (!header) return;
    W8Ensure(header, header.superview);
}

#pragma mark - 5) BDNearbyHeaderView setFrame: 恒 {0,0,宽,140}

static void (*gW5_setFrameOrig)(id, SEL, CGRect) = NULL;
static int gW5_frameLog = 0;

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
        BHLog(@"[BHWhite109] header tag=074W109EXP11 n=%d nearAd=%@ orig=%@ pass=%@",
              gW5_frameLog, sw ? @"on" : @"off", W5Fstr((UIView *)self),
              [NSString stringWithFormat:@"{%.1f,%.1f,%.1f,%.1f}", out.origin.x, out.origin.y, out.size.width, out.size.height]);
    }
    if (gW5_setFrameOrig) ((void (*)(id, SEL, CGRect))gW5_setFrameOrig)(self, _cmd, out);
    if (sw) { W8StartLink(); W8Ensure(self, self.superview); }
}

#pragma mark - 6) BDNearbyHeaderView layoutSubviews：持续校验

static void (*gW5_layoutOrig)(id, SEL) = NULL;

static void w5_headerLayoutSubviews(UIView *self, SEL _cmd) {
    if (gW5_layoutOrig) ((void (*)(id, SEL))gW5_layoutOrig)(self, _cmd);
    if (!W5SwitchOn()) return;
    W8StartLink();
    W8Ensure(self, self.superview);
}

#pragma mark - 7) refreshUI：校验筛选位置

static void (*gW5_refreshOrig)(id, SEL) = NULL;

static void w5_refreshUI(id self, SEL _cmd) {
    if (gW5_refreshOrig) gW5_refreshOrig(self, _cmd);
    UIView *topFix = (UIView *)self;
    UIView *hdr = (UIView *)W5Obj(self, @"emptyHeader");
    if (hdr) { W8StartLink(); W8Ensure(hdr, topFix); }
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

static void W5EnsureOwnMethod(Class cls, SEL sel, const char *expect, IMP repl, IMP *origOut, NSString *label) {
    if (!cls) { BHLog(@"[BHWhite109] install %@ installed=0 reason=class absent", label); return; }
    Method inherited = class_getInstanceMethod(cls, sel);
    const char *enc = inherited ? method_getTypeEncoding(inherited) : NULL;
    NSString *na = W5Norm(enc), *ne = W5Norm(expect);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!inherited || !sim) {
        BHLog(@"[BHWhite109] install %@ expected=%@ actual=%@ sim_match=0 installed=0 (STOP)", label, @(expect),
              enc ? @(enc) : @"(null)");
        return;
    }
    IMP orig = method_getImplementation(inherited);
    if (origOut) *origOut = orig;
    BOOL defined = NO;
    unsigned int cnt = 0;
    Method *list = class_copyMethodList(cls, &cnt);
    for (unsigned int i = 0; i < cnt; i++) {
        if (method_getName(list[i]) == sel) { defined = YES; break; }
    }
    if (list) free(list);
    BOOL ok = NO;
    if (defined) {
        method_setImplementation(inherited, repl);
        ok = YES;
    } else {
        ok = class_addMethod(cls, sel, repl, enc);
    }
    BHLog(@"[BHWhite109] install %@ actual=%s sim_match=1 definedSelf=%d addMethod=%d installed=%d orig=%p super=%@",
          label, enc, defined ? 1 : 0, defined ? 0 : 1, ok ? 1 : 0, (void *)orig,
          NSStringFromClass(class_getSuperclass(cls)) ?: @"(nil)");
}

void BHWhite109FixInstall(void) {
    Class topFix = NSClassFromString(@"BDNearbyTopFixView");
    if (!topFix) { BHLog(@"[BHWhite109] install aborted: BDNearbyTopFixView absent"); return; }
    BHLog(@"[BHWhite109] install begin build=074W109EXP11 switch=%@ target=%.1f row={15,108,425,27} backing={0,102,440,38} displaylink=1 inset=140.0",
          kSwitchKey, WHITE_BLOCK_TARGET);
    W5Install(topFix, @"p_totalHeight", @"d@:", (IMP)w5_pTotalHeight, (IMP *)&gW5_pTotalOrig, @"W109EXP8.p_totalHeight");
    W5Install(topFix, @"refreshUI", @"v@:", (IMP)w5_refreshUI, (IMP *)&gW5_refreshOrig, @"W109EXP8.refreshUI(pin)");
    Class subVC = NSClassFromString(@"BDNearbyMakeFriendsSubPageController");
    W5Install(subVC, @"synchronizeTopHeaderWithHeight:", @"v@:d", (IMP)w5_syncTopHeader, (IMP *)&gW5_syncOrig, @"W109EXP8.synchronizeTopHeaderWithHeight");
    Class headerCls = NSClassFromString(@"BDNearbyHeaderView");
    W5EnsureOwnMethod(headerCls, @selector(setFrame:), "v@:{CGRect={CGPoint=dd}{CGSize=dd}}",
                      (IMP)w5_headerSetFrame, (IMP *)&gW5_setFrameOrig, @"W109EXP8.header.setFrame");
    W5EnsureOwnMethod(headerCls, @selector(layoutSubviews), "v@:",
                      (IMP)w5_headerLayoutSubviews, (IMP *)&gW5_layoutOrig, @"W109EXP8.header.layoutSubviews");
    BHLog(@"[BHWhite109] install end tag=074W109EXP11 target=%.1f", WHITE_BLOCK_TARGET);
}
