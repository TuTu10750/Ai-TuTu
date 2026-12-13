//
//  BHProbeRev26M.m — REV26-MERGED-PROBE-REV1（build 074R26M1）
//  两个独立模块：
//    CITY-GATE     同城分页门控（只记 ①–③、_disableScroll、contentOffset.x 序列）
//    NEARBY-HEADER 白块高度生产链 H-PROD / 应用链 H-APPLY / switchTop 写入 H-SWITCH-WRITE / H1 卡片行
//  硬约束：只读；不改任何宿主返回值与参数；不写 ivar；不设 frame/contentOffset/contentInset；
//          不做全局 UIView setFrame: hook；bd_setFrame: 只按 BDNearbyHeaderView 实例过滤后记录。
//
#import "BHProbeRev26M.h"

// REV27P1B：本模块的 H-PROD / H-APPLY / H-SWITCH-WRITE / H1 采样已整体移交
// BHProbeRev27P1B（同一方法只允许一套 hook，且本轮只采 §3.1 指定量）。
// 文件保留以便追溯，实现体在本轮构建中不参与编译。
#if 0  // REV27P1B
#import <objc/runtime.h>
#import <objc/message.h>
#import <string.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

#pragma mark - 通用工具

static BOOL gR26InProbe = NO;   // 探针自身读取时抑制嵌套日志（防止自己调用被当成宿主调用链）

static NSString *R26Norm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static NSString *R26Cls(id o) { return o ? NSStringFromClass([o class]) : @"nil"; }

static id R26Obj(id o, NSString *name) {
    if (!o) return nil;
    SEL s = NSSelectorFromString(name);
    if (![o respondsToSelector:s]) return nil;
    @try { return ((id (*)(id, SEL))objc_msgSend)(o, s); } @catch (__unused NSException *e) { return nil; }
}

static double R26D(id o, NSString *name) {
    if (!o) return -1.0;
    SEL s = NSSelectorFromString(name);
    if (![o respondsToSelector:s]) return -1.0;
    @try { return ((double (*)(id, SEL))objc_msgSend)(o, s); } @catch (__unused NSException *e) { return -1.0; }
}

static double R26IvarNum(id o, const char *name, BOOL *ok) {
    if (ok) *ok = NO;
    if (!o) return -1.0;
    Ivar iv = class_getInstanceVariable([o class], name);
    if (!iv) return -1.0;
    const char *t = ivar_getTypeEncoding(iv);
    ptrdiff_t off = ivar_getOffset(iv);
    const char *base = (const char *)(__bridge const void *)o;
    if (!t || !base) return -1.0;
    switch (t[0]) {
        case 'B': case 'c': { char v = 0; memcpy(&v, base + off, 1); if (ok) *ok = YES; return (double)v; }
        case 'i': { int v = 0; memcpy(&v, base + off, sizeof(v)); if (ok) *ok = YES; return (double)v; }
        case 'q': { long long v = 0; memcpy(&v, base + off, sizeof(v)); if (ok) *ok = YES; return (double)v; }
        case 'd': { double v = 0; memcpy(&v, base + off, sizeof(v)); if (ok) *ok = YES; return v; }
        case 'f': { float v = 0; memcpy(&v, base + off, sizeof(v)); if (ok) *ok = YES; return (double)v; }
        default: return -1.0;
    }
}

static NSString *R26Frame(CGRect f) {
    return [NSString stringWithFormat:@"{%.1f,%.1f,%.1f,%.1f}", f.origin.x, f.origin.y, f.size.width, f.size.height];
}

static NSString *R26Caller(int idx, NSArray<NSString *> *sym) {
    if (!sym || (NSInteger)sym.count <= idx) return @"(none)";
    NSString *s = [sym[idx] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    while ([s rangeOfString:@"  "].location != NSNotFound) s = [s stringByReplacingOccurrencesOfString:@"  " withString:@" "];
    if (s.length > 110) s = [s substringToIndex:110];
    return s;
}

// 调用栈限流：同一站点 250ms 内只打一次
static BOOL R26AllowStack(NSString *site) {
    static NSMutableDictionary<NSString *, NSNumber *> *last = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ last = [NSMutableDictionary dictionary]; });
    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
    NSNumber *prev = last[site];
    if (prev && now - prev.doubleValue < 0.25) return NO;
    last[site] = @(now);
    return YES;
}

static void R26LogStack(NSString *site, int frames) {
    @try {
        NSArray<NSString *> *sym = [NSThread callStackSymbols];
        NSMutableString *m = [NSMutableString string];
        for (int i = 1; i <= frames; i++) {
            if ((NSInteger)sym.count <= i) break;
            [m appendFormat:@" f%d=%@", i, R26Caller(i, sym)];
        }
        BHLog(@"[BHProbeBundle] probe %@ stack%@", site, m);
    } @catch (__unused NSException *e) {}
}

#pragma mark - 安装（编码归一化比对 + 模拟复算）

static void R26Install(Class lookup, NSString *selName, BOOL classMethod, NSString *expect,
                       IMP imp, IMP *origOut, NSString *module, NSString *label) {
    SEL sel = NSSelectorFromString(selName);
    Method m = lookup ? (classMethod ? class_getClassMethod(lookup, sel) : class_getInstanceMethod(lookup, sel)) : NULL;
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *normActual = R26Norm(enc);
    NSString *normExpect = R26Norm([expect UTF8String]);
    BOOL sim = (normActual && normExpect && [normActual isEqualToString:normExpect]);
    if (!m) {
        BHLog(@"[BHProbeBundle] probe %@ install %@ installed=0 reason=selector absent (%@)", module, label, selName);
        return;
    }
    if (!sim) {
        BHLog(@"[BHProbeBundle] probe %@ install %@ installed=0 reason=expected=%@ actual=%@ sim_match=0", module, label, expect,
              enc ? @(enc) : @"(null)");
        return;
    }
    IMP cur = method_getImplementation(m);
    if (cur == imp) {
        BHLog(@"[BHProbeBundle] probe %@ install %@ installed=1 enc=%s (already)", module, label, enc);
        return;
    }
    if (origOut && *origOut == NULL) *origOut = cur;
    method_setImplementation(m, imp);
    BHLog(@"[BHProbeBundle] probe %@ install %@ expect=%@ actual=%s sim_match=1 installed=1 owner=%@", module, label, expect, enc,
          NSStringFromClass(lookup));
}

#pragma mark - 上下文（控制器 / HeaderView / 外层表 / 分页 scrollView / 页面身份）

typedef struct {
    __unsafe_unretained id bvc;
    __unsafe_unretained id header;
    __unsafe_unretained id table;
    __unsafe_unretained id scroll;
} R26Ctx;

static id R26Ancestor(id start, NSString *clsName, BOOL viaSuperview, int maxDepth) {
    id p = start;
    for (int i = 0; i < maxDepth && p; i++) {
        if ([R26Cls(p) isEqualToString:clsName]) return p;
        p = R26Obj(p, viaSuperview ? @"superview" : @"nextResponder");
    }
    return nil;
}

static R26Ctx R26MakeCtx(id topFix) {
    R26Ctx c; c.bvc = nil; c.header = nil; c.table = nil; c.scroll = nil;
    c.table = R26Obj(topFix, @"tableView");
    if (c.table) {
        id th = R26Obj(c.table, @"tableHeaderView");
        if ([R26Cls(th) isEqualToString:@"BDNearbyHeaderView"]) c.header = th;
    }
    if (!c.header) c.header = R26Obj(topFix, @"headerView");
    c.bvc = R26Ancestor(c.table, @"BDNearbyBViewController", NO, 24);
    if (!c.bvc) c.bvc = R26Ancestor(topFix, @"BDNearbyBViewController", NO, 24);
    c.scroll = R26Ancestor(c.table, @"BDNearbyScrollView", YES, 12);
    if (!c.scroll) c.scroll = R26Ancestor(topFix, @"BDNearbyScrollView", YES, 12);
    return c;
}

static R26Ctx R26MakeCtxFromView(id view) {
    R26Ctx c; c.bvc = nil; c.header = nil; c.table = nil; c.scroll = nil;
    if ([R26Cls(view) isEqualToString:@"BDNearbyHeaderView"]) c.header = view;
    c.table = R26Ancestor(view, @"UITableView", YES, 4);
    if (c.table) {
        id th = R26Obj(c.table, @"tableHeaderView");
        if (!c.header && [R26Cls(th) isEqualToString:@"BDNearbyHeaderView"]) c.header = th;
    }
    c.bvc = R26Ancestor(view, @"BDNearbyBViewController", NO, 24);
    if (!c.bvc) c.bvc = R26Ancestor(c.table, @"BDNearbyBViewController", NO, 24);
    c.scroll = R26Ancestor(c.table, @"BDNearbyScrollView", YES, 12);
    return c;
}

static NSString *R26PageStr(R26Ctx c) {
    if (!c.scroll) return @"unknown";
    @try {
        CGPoint o = ((CGPoint (*)(id, SEL))objc_msgSend)(c.scroll, NSSelectorFromString(@"contentOffset"));
        if (o.x < 1.0) return [NSString stringWithFormat:@"nearby(x=%.1f)", o.x];
        return [NSString stringWithFormat:@"city(x=%.1f)", o.x];
    } @catch (__unused NSException *e) { return @"unknown"; }
}

static NSString *R26CtxStr(R26Ctx c) {
    return [NSString stringWithFormat:@"bvc=%p hdr=%p(%@) tbl=%p(%@) page=%@",
            (__bridge void *)c.bvc, (__bridge void *)c.header, R26Cls(c.header),
            (__bridge void *)c.table, R26Cls(c.table), R26PageStr(c)];
}

#pragma mark - CITY-GATE 门控链

static void R26LogGate(id scroll, NSString *site) {
    @try {
        id bvc = nil;
        @try {
            id d = [scroll valueForKey:@"delegate"];
            if ([R26Cls(d) isEqualToString:@"BDNearbyBViewController"]) bvc = d;
        } @catch (__unused NSException *e) {}
        if (!bvc) bvc = R26Ancestor(scroll, @"BDNearbyBViewController", NO, 24);
        int bvcFlag = bvc ? 1 : 0;

        id nav = R26Obj(bvc, @"newNavigationView");
        int navFlag = nav ? 1 : 0;

        NSInteger tabs = -1;
        id tab1 = nil;
        @try {
            id cfg = [nav valueForKey:@"configModel"];
            if (cfg) {
                id arr = [cfg valueForKey:@"tabLabelModels"];
                if ([arr isKindOfClass:[NSArray class]]) {
                    tabs = (NSInteger)[arr count];
                    if (tabs >= 2) tab1 = arr[1];
                }
            }
        } @catch (__unused NSException *e) {}
        int tab1Flag = tab1 ? 1 : 0;

        NSString *tab1id = @"nil";
        NSString *hitKey = @"-";
        if (tab1) {
            for (NSString *k in @[@"title", @"label", @"name", @"tabTitle"]) {
                @try {
                    id v = [tab1 valueForKeyPath:k];
                    if (v && ![v isKindOfClass:[NSNull class]] && [v description].length > 0) {
                        tab1id = [v description];
                        hitKey = k;
                        break;
                    }
                } @catch (__unused NSException *e) {}
            }
        }

        BOOL dsOK = NO;
        double ds = R26IvarNum(scroll, "_disableScroll", &dsOK);
        int gate = (bvcFlag && navFlag && tabs >= 2 && tab1Flag) ? 1 : 0;

        BHLog(@"[BHProbeBundle] probe CITY-GATE gate site=%@ bvc=%d nav=%d tabs=%ld tab1=%d tab1Key=%@ tab1Id=%@ disableScroll=%@ gate=%d scroll=%p bvcObj=%p navObj=%p tab1Obj=%p",
              site, bvcFlag, navFlag, (long)tabs, tab1Flag, hitKey, tab1id,
              dsOK ? [NSString stringWithFormat:@"%.0f", ds] : @"unreadable(-1.0)", gate,
              (__bridge void *)scroll, (__bridge void *)bvc, (__bridge void *)nav, (__bridge void *)tab1);
    } @catch (__unused NSException *e) {}
}

// CITY-GATE-1a：手势入口（返回值一律取 orig）
static BOOL (*gCG_ShouldBegin)(id, SEL, id) = NULL;
static BOOL cg_shouldBegin(id self, SEL _cmd, id gr) {
    if (gR26InProbe) return gCG_ShouldBegin ? gCG_ShouldBegin(self, _cmd, gr) : YES;
    gR26InProbe = YES;
    @try {
        BOOL isPan = NO;
        @try {
            id pan = [self valueForKey:@"panGestureRecognizer"];
            isPan = (pan && pan == gr);
        } @catch (__unused NSException *e) {}
        BHLog(@"[BHProbeBundle] probe CITY-GATE 1a entry gr=%@ isPan=%d scroll=%p", R26Cls(gr), isPan ? 1 : 0, (__bridge void *)self);
    } @catch (__unused NSException *e) {}
    BOOL r = gCG_ShouldBegin ? gCG_ShouldBegin(self, _cmd, gr) : YES;
    @try {
        BHLog(@"[BHProbeBundle] probe CITY-GATE 1a ret=%d (orig passthrough)", r ? 1 : 0);
        R26LogGate(self, @"1a.gestureRecognizerShouldBegin");
    } @catch (__unused NSException *e) {}
    gR26InProbe = NO;
    return r;
}

// CITY-GATE-1b：contentOffset 只记不钳（装在 UIScrollView，按 BDNearbyScrollView 实例过滤）
static void (*gCG_SetOffset)(id, SEL, CGPoint) = NULL;
static double gCG_lastX = -99999.0;
static void cg_setContentOffset(id self, SEL _cmd, CGPoint p) {
    if (gCG_SetOffset) gCG_SetOffset(self, _cmd, p);
    if (gR26InProbe) return;
    if (![R26Cls(self) isEqualToString:@"BDNearbyScrollView"]) return;
    @try {
        BOOL dsOK = NO;
        double ds = R26IvarNum(self, "_disableScroll", &dsOK);
        if (fabs(p.x - gCG_lastX) >= 0.5) {
            gCG_lastX = p.x;
            BHLog(@"[BHProbeBundle] probe CITY-GATE 1b setContentOffset x=%.1f y=%.1f disableScroll=%@ scroll=%p",
                  p.x, p.y, dsOK ? [NSString stringWithFormat:@"%.0f", ds] : @"unreadable(-1.0)", (__bridge void *)self);
        }
    } @catch (__unused NSException *e) {}
}

static void (*gCG_SetOffsetAnim)(id, SEL, CGPoint, BOOL) = NULL;
static void cg_setContentOffsetAnimated(id self, SEL _cmd, CGPoint p, BOOL animated) {
    if (gCG_SetOffsetAnim) gCG_SetOffsetAnim(self, _cmd, p, animated);
    if (gR26InProbe) return;
    if (![R26Cls(self) isEqualToString:@"BDNearbyScrollView"]) return;
    @try {
        BOOL dsOK = NO;
        double ds = R26IvarNum(self, "_disableScroll", &dsOK);
        BHLog(@"[BHProbeBundle] probe CITY-GATE 1b setContentOffset:animated: x=%.1f y=%.1f animated=%d disableScroll=%@ scroll=%p",
              p.x, p.y, animated ? 1 : 0, dsOK ? [NSString stringWithFormat:@"%.0f", ds] : @"unreadable(-1.0)", (__bridge void *)self);
    } @catch (__unused NSException *e) {}
}

// CITY-GATE-1c：进页/离页生命周期 + 门控链全貌
static void (*gCG_ViewDidAppear)(id, SEL, BOOL) = NULL;
static void cg_viewDidAppear(id self, SEL _cmd, BOOL animated) {
    if (gCG_ViewDidAppear) gCG_ViewDidAppear(self, _cmd, animated);
    if (gR26InProbe) return;
    @try {
        BHLog(@"[BHProbeBundle] probe CITY-GATE 1c lifecycle=viewDidAppear vc=%p animated=%d", (__bridge void *)self, animated ? 1 : 0);
        R26Ctx c; c.bvc = self; c.header = nil; c.table = nil; c.scroll = nil;
        c.scroll = R26Ancestor(self, @"BDNearbyScrollView", YES, 12);
        BHLog(@"[BHProbeBundle] probe CITY-GATE 1c scroll=%@", R26CtxStr(c));
        R26LogGate(c.scroll, @"1c.viewDidAppear");
    } @catch (__unused NSException *e) {}
}

static void (*gCG_ViewDidDisappear)(id, SEL, BOOL) = NULL;
static void cg_viewDidDisappear(id self, SEL _cmd, BOOL animated) {
    if (gCG_ViewDidDisappear) gCG_ViewDidDisappear(self, _cmd, animated);
    if (gR26InProbe) return;
    @try {
        BHLog(@"[BHProbeBundle] probe CITY-GATE 1c lifecycle=viewDidDisappear vc=%p animated=%d", (__bridge void *)self, animated ? 1 : 0);
    } @catch (__unused NSException *e) {}
}

#pragma mark - NEARBY-HEADER：H-PROD 高度生产链

static double (*gHP_pTotal)(id, SEL) = NULL;
static double (*gHP_total)(id, SEL) = NULL;
static double (*gHP_top)(id, SEL) = NULL;
static double (*gHP_footer)(id, SEL) = NULL;
static double (*gHP_switchTop)(id, SEL) = NULL;
static double (*gHP_atTop)(id, SEL) = NULL;
static double (*gHP_atLeft)(id, SEL) = NULL;
static double gHP_lastRet = -99999.0;
static NSString *gHP_lastState = @"-";

static NSString *R26State(double ret, double total) {
    if (ret < 0.0 && total < 0.0) return @"UNREADABLE";
    BOOL eq = fabs(ret - total) < 0.01;
    if (eq && ret < 200.0) return @"A";
    if (eq) return @"C";
    if (ret >= 200.0 && total < 200.0) return @"B";
    return @"X";
}

static double R26H(id o, NSString *name) {
    id v = R26Obj(o, name);
    if (!v || ![v isKindOfClass:[UIView class]]) return -1.0;
    return ((UIView *)v).frame.size.height;
}

// C 项：UIKit 表格布局读值（只读，实例身份先确认）
static void R26LogCReads(R26Ctx c, NSString *state, double ret, double total, double top) {
    @try {
        id tv = c.table;
        NSString *tblCls = R26Cls(tv);
        id th = tv ? R26Obj(tv, @"tableHeaderView") : nil;
        double thH = (th && [th isKindOfClass:[UIView class]]) ? ((UIView *)th).frame.size.height : -1.0;
        NSString *floatStr = @"UNAVAILABLE_IN_FLEX";
        if (tv) {
            SEL fs = NSSelectorFromString(@"allowsHeaderViewsToFloat");
            if ([tv respondsToSelector:fs]) {
                @try { floatStr = [NSString stringWithFormat:@"%d", ((BOOL (*)(id, SEL))objc_msgSend)(tv, fs) ? 1 : 0]; }
                @catch (__unused NSException *e) { floatStr = @"UNAVAILABLE_IN_FLEX"; }
            } else {
                @try {
                    id v = [tv valueForKey:@"allowsHeaderViewsToFloat"];
                    if (v) floatStr = [NSString stringWithFormat:@"kvc:%d", [v boolValue] ? 1 : 0];
                } @catch (__unused NSException *e) {}
            }
        }
        double shp = R26D(tv, @"sectionHeaderTopPadding");
        double esh = R26D(tv, @"estimatedSectionHeaderHeight");
        double esf = R26D(tv, @"estimatedSectionFooterHeight");
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER C-READS state=%@ ret=%.1f total=%.1f top=%.1f tableHeaderViewH=%.1f tblHeaderCls=%@ allowsHeaderViewsToFloat=%@ sectionHeaderTopPadding=%.1f estSectionHeaderH=%.1f estSectionFooterH=%.1f tbl=%p(%@) hdr=%p",
              state, ret, total, top, thH, R26Cls(th), floatStr, shp, esh, esf,
              (__bridge void *)tv, tblCls, (__bridge void *)c.header);
    } @catch (__unused NSException *e) {}
}

// REV27P1B folded (single hook in BHProbeRev27P1B)
#if 0
static double hp_pTotalHeight(id self, SEL _cmd) {
    if (gR26InProbe) return gHP_pTotal ? gHP_pTotal(self, _cmd) : -1.0;
    gR26InProbe = YES;
    @try { BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H-PROD entry p_totalHeight obj=%p", (__bridge void *)self); } @catch (__unused NSException *e) {}
    double r = gHP_pTotal ? gHP_pTotal(self, _cmd) : -1.0;
    @try {
        R26Ctx c = R26MakeCtx(self);
        double tot = R26D(self, @"totalHeight");
        double top = R26D(self, @"p_topHeight");
        double fh = R26D(self, @"p_footerHeight");
        double st = R26D(self, @"switchTopHeight");
        double atT = R26D(self, @"getAtTheMomentViewTopToSuper");
        double atL = R26D(self, @"getAtTheMomentViewLeftToSuper");
        double hv = R26H(self, @"headerView");
        double fv = R26H(self, @"footerView");
        double fcv = R26H(self, @"footerContentView");
        double mv = R26H(self, @"menuView");
        double tsv = R26H(self, @"tabSwitchView");
        double ntsv = R26H(self, @"nowTabSwitchView");
        double nv = R26H(self, @"nowView");
        double sbv = R26H(self, @"searchBarView");
        double sum = -1.0;
        if (st >= 0.0 && fh >= 0.0 && top >= 0.0) sum = st + fh + top;
        NSString *state = R26State(r, tot);
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H-PROD p_totalHeight ret=%.1f total=%.1f top=%.1f footer=%.1f switchTop=%.1f atTop=%.1f atLeft=%.1f hv=%.1f fv=%.1f fcv=%.1f mv=%.1f tsv=%.1f ntsv=%.1f nv=%.1f sbv=%.1f sum=%.1f match=%d state=%@ %@",
              r, tot, top, fh, st, atT, atL, hv, fv, fcv, mv, tsv, ntsv, nv, sbv, sum,
              (sum >= 0.0 && fabs(r - sum) < 0.01) ? 1 : 0, state,
              R26CtxStr(c));
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H-PROD verdict ret-footer=%.1f ret-top=%.1f ret-total=%.1f ret-sum=%.1f",
              r - fh, r - top, r - tot, r - sum);
        if (R26AllowStack(@"NEARBY-HEADER.H-PROD.p_totalHeight")) R26LogStack(@"NEARBY-HEADER H-PROD p_totalHeight", 5);
        if (fabs(r - gHP_lastRet) > 0.01 || ![state isEqualToString:gHP_lastState]) {
            gHP_lastRet = r;
            gHP_lastState = state;
            R26LogCReads(c, state, r, tot, top);
        }
    } @catch (__unused NSException *e) {}
    gR26InProbe = NO;
    return r;
}
#endif

static double hp_totalHeight(id self, SEL _cmd) {
    if (gR26InProbe) return gHP_total ? gHP_total(self, _cmd) : -1.0;
    gR26InProbe = YES;
    @try { BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H-PROD entry totalHeight obj=%p", (__bridge void *)self); } @catch (__unused NSException *e) {}
    double r = gHP_total ? gHP_total(self, _cmd) : -1.0;
    @try {
        R26Ctx c = R26MakeCtx(self);
        double pt = R26D(self, @"p_totalHeight");
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H-PROD totalHeight ret=%.1f p_totalHeight=%.1f state=%@ %@",
              r, pt, R26State(pt, r), R26CtxStr(c));
        if (R26AllowStack(@"NEARBY-HEADER.H-PROD.totalHeight")) R26LogStack(@"NEARBY-HEADER H-PROD totalHeight", 5);
    } @catch (__unused NSException *e) {}
    gR26InProbe = NO;
    return r;
}

#define R26_D_PROBE(NAME, METHOD, KEY) \
static double NAME(id self, SEL _cmd) { \
    if (gR26InProbe) return gHP_##KEY ? gHP_##KEY(self, _cmd) : -1.0; \
    gR26InProbe = YES; \
    @try { BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H-PROD entry " METHOD " obj=%p", (__bridge void *)self); } @catch (__unused NSException *e) {} \
    double r = gHP_##KEY ? gHP_##KEY(self, _cmd) : -1.0; \
    @try { \
        NSArray<NSString *> *sym = [NSThread callStackSymbols]; \
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H-PROD " METHOD " ret=%.1f caller0=%@ caller1=%@ obj=%p", r, R26Caller(1, sym), R26Caller(2, sym), (__bridge void *)self); \
    } @catch (__unused NSException *e) {} \
    gR26InProbe = NO; \
    return r; \
}

// REV27P1B folded: R26_D_PROBE(hp_pTop, "p_topHeight", top)
// REV27P1B folded: R26_D_PROBE(hp_pFooter, "p_footerHeight", footer)
R26_D_PROBE(hp_switchTop, "switchTopHeight", switchTop)
R26_D_PROBE(hp_atTop, "getAtTheMomentViewTopToSuper", atTop)
R26_D_PROBE(hp_atLeft, "getAtTheMomentViewLeftToSuper", atLeft)

#pragma mark - NEARBY-HEADER：H-APPLY 高度应用链

static void (*gHA_setFrame)(id, SEL, CGRect) = NULL;
static void ha_bdSetFrame(id self, SEL _cmd, CGRect f) {
    if (gR26InProbe) { if (gHA_setFrame) gHA_setFrame(self, _cmd, f); return; }
    Class hdrCls = NSClassFromString(@"BDNearbyHeaderView");
    BOOL target = (hdrCls && [self isKindOfClass:hdrCls]);
    if (!target) { if (gHA_setFrame) gHA_setFrame(self, _cmd, f); return; }
    gR26InProbe = YES;
    CGRect old = CGRectZero;
    @try { old = ((CGRect (*)(id, SEL))objc_msgSend)(self, NSSelectorFromString(@"frame")); } @catch (__unused NSException *e) {}
    @try { BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H-APPLY entry bd_setFrame hdr=%p old=%@ incoming=%@",
                 (__bridge void *)self, R26Frame(old), R26Frame(f)); } @catch (__unused NSException *e) {}
    if (gHA_setFrame) gHA_setFrame(self, _cmd, f);
    @try {
        CGRect now = ((CGRect (*)(id, SEL))objc_msgSend)(self, NSSelectorFromString(@"frame"));
        R26Ctx c = R26MakeCtxFromView(self);
        NSArray<NSString *> *sym = [NSThread callStackSymbols];
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H-APPLY bd_setFrame old=%@ new=%@ after=%@ caller0=%@ caller1=%@ caller2=%@ %@",
              R26Frame(old), R26Frame(f), R26Frame(now), R26Caller(1, sym), R26Caller(2, sym), R26Caller(3, sym), R26CtxStr(c));
        if (R26AllowStack(@"NEARBY-HEADER.H-APPLY.bd_setFrame")) R26LogStack(@"NEARBY-HEADER H-APPLY bd_setFrame", 6);
    } @catch (__unused NSException *e) {}
    gR26InProbe = NO;
}

#pragma mark - NEARBY-HEADER：H-SWITCH-WRITE（_switchTopHeight ivar 直写）

static BOOL gWSeen_tab = NO, gWSeen_nowTab = NO, gWSeen_layout = NO, gWSeen_refresh = NO,
            gWSeen_setup = NO, gWSeen_footerPos = NO;

static void R26WriterLog(NSString *m, id self, double before, double after, BOOL *seen) {
    BOOL changed = fabs(after - before) > 0.001;
    if (!changed && *seen) return;
    *seen = YES;
    @try {
        NSArray<NSString *> *sym = [NSThread callStackSymbols];
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H-SWITCH-WRITE writer=%@ ivar=_switchTopHeight before=%.1f after=%.1f changed=%d caller0=%@ caller1=%@ obj=%p",
              m, before, after, changed ? 1 : 0, R26Caller(1, sym), R26Caller(2, sym), (__bridge void *)self);
    } @catch (__unused NSException *e) {}
}

#define R26_WRITER_VOID(NAME, METHOD, SEEN) \
static void (*gW_##NAME)(id, SEL) = NULL; \
static void w_##NAME(id self, SEL _cmd) { \
    if (gR26InProbe) { if (gW_##NAME) gW_##NAME(self, _cmd); return; } \
    gR26InProbe = YES; \
    BOOL ok1 = NO; double b = R26IvarNum(self, "_switchTopHeight", &ok1); \
    if (gW_##NAME) gW_##NAME(self, _cmd); \
    BOOL ok2 = NO; double a = R26IvarNum(self, "_switchTopHeight", &ok2); \
    gR26InProbe = NO; \
    if (ok1 && ok2) R26WriterLog(@METHOD, self, b, a, &SEEN); \
}

R26_WRITER_VOID(tab, "setTabSwitchView:", gWSeen_tab)
R26_WRITER_VOID(nowTab, "setNowTabSwitchView:", gWSeen_nowTab)
R26_WRITER_VOID(layout, "layoutSubviews", gWSeen_layout)
R26_WRITER_VOID(refreshUI, "refreshUI", gWSeen_refresh)
R26_WRITER_VOID(setupData, "p_setupDisplayData", gWSeen_setup)
R26_WRITER_VOID(footerPos, "p_processFooterPoisition", gWSeen_footerPos)

#pragma mark - NEARBY-HEADER：H1-CARD-101+8

static id (*gH1_arr)(id, SEL) = NULL;
static id h1_sceneArray(id self, SEL _cmd) {
    if (gR26InProbe) return gH1_arr ? gH1_arr(self, _cmd) : nil;
    gR26InProbe = YES;
    id r = gH1_arr ? gH1_arr(self, _cmd) : nil;
    @try {
        NSInteger n = [r isKindOfClass:[NSArray class]] ? (NSInteger)[r count] : -1;
        NSArray<NSString *> *sym = [NSThread callStackSymbols];
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H1-CARD sceneMatchingArray count=%ld cls=%@ caller0=%@ obj=%p",
              (long)n, R26Cls(r), R26Caller(1, sym), (__bridge void *)self);
    } @catch (__unused NSException *e) {}
    gR26InProbe = NO;
    return r;
}

static NSInteger (*gH1_rowForData)(id, SEL, id) = NULL;
static NSInteger h1_rowForData(id self, SEL _cmd, id data) {
    if (gR26InProbe) return gH1_rowForData ? gH1_rowForData(self, _cmd, data) : -1;
    gR26InProbe = YES;
    NSInteger r = gH1_rowForData ? gH1_rowForData(self, _cmd, data) : -1;
    @try {
        NSArray<NSString *> *sym = [NSThread callStackSymbols];
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H1-CARD p_rowForData ret=%ld dataCls=%@ caller0=%@ caller1=%@",
              (long)r, R26Cls(data), R26Caller(1, sym), R26Caller(2, sym));
    } @catch (__unused NSException *e) {}
    gR26InProbe = NO;
    return r;
}

static id (*gH1_cellForRow)(id, SEL, UITableView *, NSIndexPath *) = NULL;
static id h1_cellForRow(id self, SEL _cmd, UITableView *tv, NSIndexPath *ip) {
    if (gR26InProbe) return gH1_cellForRow ? gH1_cellForRow(self, _cmd, tv, ip) : nil;
    gR26InProbe = YES;
    id cell = gH1_cellForRow ? gH1_cellForRow(self, _cmd, tv, ip) : nil;
    @try {
        if ([R26Cls(cell) rangeOfString:@"SceneMatching"].location != NSNotFound) {
            BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H1-CARD cellForRow cls=%@ sec=%ld row=%ld hidden=%d frame=%@",
                  R26Cls(cell), (long)(ip ? ip.section : -1), (long)(ip ? ip.row : -1),
                  cell ? (((UIView *)cell).hidden ? 1 : 0) : -1,
                  cell ? R26Frame(((UIView *)cell).frame) : @"nil");
        }
    } @catch (__unused NSException *e) {}
    gR26InProbe = NO;
    return cell;
}

static void (*gH1_willDisplay)(id, SEL, UITableView *, id, NSIndexPath *) = NULL;
static int gH1_willDisplayCount = 0;
static void h1_willDisplay(id self, SEL _cmd, UITableView *tv, id cell, NSIndexPath *ip) {
    if (gR26InProbe) { if (gH1_willDisplay) gH1_willDisplay(self, _cmd, tv, cell, ip); return; }
    gR26InProbe = YES;
    if (gH1_willDisplay) gH1_willDisplay(self, _cmd, tv, cell, ip);
    @try {
        BOOL target = ([R26Cls(cell) rangeOfString:@"SceneMatching"].location != NSNotFound);
        if (target || gH1_willDisplayCount < 3) {
            gH1_willDisplayCount++;
            BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H1-CARD willDisplay cls=%@ sec=%ld row=%ld hidden=%d frame=%@ reuse=%@",
                  R26Cls(cell), (long)(ip ? ip.section : -1), (long)(ip ? ip.row : -1),
                  cell ? (((UIView *)cell).hidden ? 1 : 0) : -1,
                  cell ? R26Frame(((UIView *)cell).frame) : @"nil",
                  cell ? R26Obj(cell, @"reuseIdentifier") : @"nil");
        }
    } @catch (__unused NSException *e) {}
    gR26InProbe = NO;
}

#pragma mark - 安装入口

void BHProbeRev26MInstall(void) {
    Class topFix = NSClassFromString(@"BDNearbyTopFixView");
    Class scrollCls = NSClassFromString(@"BDNearbyScrollView");
    Class bvcCls = NSClassFromString(@"BDNearbyBViewController");
    Class hdrCls = NSClassFromString(@"BDNearbyHeaderView");
    BHLog(@"[BHProbeBundle] probe REV26M install begin build=074R26M1 topFix=%@ scroll=%@ bvc=%@ header=%@",
          topFix ? @"ok" : @"absent", scrollCls ? @"ok" : @"absent", bvcCls ? @"ok" : @"absent", hdrCls ? @"ok" : @"absent");

    // ---- 运行时事实：ivar（只读，不写） ----
    @try {
        Ivar stIv = topFix ? class_getInstanceVariable(topFix, "_switchTopHeight") : NULL;
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H-SWITCH-WRITE ivar _switchTopHeight present=%d type=%s note=076_table_has_no_setSwitchTopHeight",
              stIv ? 1 : 0, stIv ? ivar_getTypeEncoding(stIv) : "(none)");
        Ivar dsIv = scrollCls ? class_getInstanceVariable(scrollCls, "_disableScroll") : NULL;
        BHLog(@"[BHProbeBundle] probe CITY-GATE ivar _disableScroll present=%d type=%s",
              dsIv ? 1 : 0, dsIv ? ivar_getTypeEncoding(dsIv) : "(none)");
        SEL setter = NSSelectorFromString(@"setTotalHeight:");
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H-PROD install H-PROD.totalHeightSetter installed=0 reason=no_setter runtime_present=%d (076 表 BDNearbyTopFixView 只有 getter totalHeight d16@0:8)",
              (topFix && class_getInstanceMethod(topFix, setter)) ? 1 : 0);
        SEL swSetter = NSSelectorFromString(@"setSwitchTopHeight:");
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H-SWITCH-WRITE install H-SWITCH-WRITE.setSwitchTopHeight installed=0 reason=no_setter runtime_present=%d",
              (topFix && class_getInstanceMethod(topFix, swSetter)) ? 1 : 0);
    } @catch (__unused NSException *e) {}

    // ---- UIKit 私有方法：只记存在性，不安装（§6.2） ----
    @try {
        Class tvCls = NSClassFromString(@"UITableView");
        NSArray *names = @[@"_rectForTableHeaderView", @"heightForAutohidingTableHeaderView",
                           @"_setHeightForTableHeaderViewHiding:", @"_pinsTableHeaderView", @"_isTableHeaderViewHidden"];
        NSMutableString *m = [NSMutableString string];
        for (NSString *n in names) {
            SEL s = NSSelectorFromString(n);
            BOOL inst = tvCls && class_getInstanceMethod(tvCls, s) != NULL;
            BOOL cls = tvCls && class_getClassMethod(tvCls, s) != NULL;
            [m appendFormat:@" %@=%d/%d", n, inst ? 1 : 0, cls ? 1 : 0];
        }
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER H-APPLY uikit_private_candidates present(instance/class):%@ (只记存在性，未安装)", m);
    } @catch (__unused NSException *e) {}

    // ---- CITY-GATE ----
    R26Install(scrollCls, @"gestureRecognizerShouldBegin:", NO, @"B@:@", (IMP)cg_shouldBegin, (IMP *)&gCG_ShouldBegin,
               @"CITY-GATE", @"CG-1a.gestureRecognizerShouldBegin");
    Class uiScroll = NSClassFromString(@"UIScrollView");
    R26Install(uiScroll, @"setContentOffset:", NO, @"v@:{CGPoint=dd}", (IMP)cg_setContentOffset, (IMP *)&gCG_SetOffset,
               @"CITY-GATE", @"CG-1b.setContentOffset(filter=BDNearbyScrollView)");
    R26Install(uiScroll, @"setContentOffset:animated:", NO, @"v@:{CGPoint=dd}B", (IMP)cg_setContentOffsetAnimated,
               (IMP *)&gCG_SetOffsetAnim, @"CITY-GATE", @"CG-1b.setContentOffsetAnimated(filter=BDNearbyScrollView)");
    R26Install(bvcCls, @"viewDidAppear:", NO, @"v@:B", (IMP)cg_viewDidAppear, (IMP *)&gCG_ViewDidAppear,
               @"CITY-GATE", @"CG-1c.viewDidAppear");
    R26Install(bvcCls, @"viewDidDisappear:", NO, @"v@:B", (IMP)cg_viewDidDisappear, (IMP *)&gCG_ViewDidDisappear,
               @"CITY-GATE", @"CG-1c.viewDidDisappear");

    // ---- NEARBY-HEADER / H-PROD ----
    // REV27P1B: 同一方法只允许一套 hook，已移交 BHProbeRev27P1B
    // R26Install(topFix, @"p_totalHeight", NO, @"d@:", (IMP)hp_pTotalHeight, (IMP *)&gHP_pTotal, @"NEARBY-HEADER", @"H-PROD.p_totalHeight");
    R26Install(topFix, @"totalHeight", NO, @"d@:", (IMP)hp_totalHeight, (IMP *)&gHP_total, @"NEARBY-HEADER", @"H-PROD.totalHeight");
    // REV27P1B: 同一方法只允许一套 hook，已移交 BHProbeRev27P1B
    // R26Install(topFix, @"p_topHeight", NO, @"d@:", (IMP)hp_pTop, (IMP *)&gHP_top, @"NEARBY-HEADER", @"H-PROD.p_topHeight");
    // REV27P1B: 同一方法只允许一套 hook，已移交 BHProbeRev27P1B
    // R26Install(topFix, @"p_footerHeight", NO, @"d@:", (IMP)hp_pFooter, (IMP *)&gHP_footer, @"NEARBY-HEADER", @"H-PROD.p_footerHeight");
    R26Install(topFix, @"switchTopHeight", NO, @"d@:", (IMP)hp_switchTop, (IMP *)&gHP_switchTop, @"NEARBY-HEADER", @"H-PROD.switchTopHeight");
    R26Install(topFix, @"getAtTheMomentViewTopToSuper", NO, @"d@:", (IMP)hp_atTop, (IMP *)&gHP_atTop, @"NEARBY-HEADER", @"H-PROD.atTheMomentTop");
    R26Install(topFix, @"getAtTheMomentViewLeftToSuper", NO, @"d@:", (IMP)hp_atLeft, (IMP *)&gHP_atLeft, @"NEARBY-HEADER", @"H-PROD.atTheMomentLeft");

    // ---- NEARBY-HEADER / H-APPLY ----
    Class uiView = NSClassFromString(@"UIView");
    if (uiView && class_getInstanceMethod(uiView, NSSelectorFromString(@"bd_setFrame:"))) {
        R26Install(uiView, @"bd_setFrame:", NO, @"v@:{CGRect={CGPoint=dd}{CGSize=dd}}", (IMP)ha_bdSetFrame,
                   (IMP *)&gHA_setFrame, @"NEARBY-HEADER", @"H-APPLY.bd_setFrame(filter=BDNearbyHeaderView)");
    } else {
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER install H-APPLY.bd_setFrame installed=0 reason=runtime selector absent (UIView 无 bd_setFrame:)");
    }

    // ---- NEARBY-HEADER / H-SWITCH-WRITE（写入者候选，只读 ivar 前后值） ----
    BOOL ivOK = (topFix && class_getInstanceVariable(topFix, "_switchTopHeight") != NULL);
    if (ivOK) {
        R26Install(topFix, @"setTabSwitchView:", NO, @"v@:@", (IMP)w_tab, (IMP *)&gW_tab, @"NEARBY-HEADER", @"H-SWITCH-WRITE.writer.setTabSwitchView");
        R26Install(topFix, @"setNowTabSwitchView:", NO, @"v@:@", (IMP)w_nowTab, (IMP *)&gW_nowTab, @"NEARBY-HEADER", @"H-SWITCH-WRITE.writer.setNowTabSwitchView");
        R26Install(topFix, @"layoutSubviews", NO, @"v@:", (IMP)w_layout, (IMP *)&gW_layout, @"NEARBY-HEADER", @"H-SWITCH-WRITE.writer.layoutSubviews");
    // REV27P1B: 同一方法只允许一套 hook，已移交 BHProbeRev27P1B
    // R26Install(topFix, @"refreshUI", NO, @"v@:", (IMP)w_refreshUI, (IMP *)&gW_refreshUI, @"NEARBY-HEADER", @"H-SWITCH-WRITE.writer.refreshUI");
        R26Install(topFix, @"p_setupDisplayData", NO, @"v@:", (IMP)w_setupData, (IMP *)&gW_setupData, @"NEARBY-HEADER", @"H-SWITCH-WRITE.writer.p_setupDisplayData");
        R26Install(topFix, @"p_processFooterPoisition", NO, @"v@:", (IMP)w_footerPos, (IMP *)&gW_footerPos, @"NEARBY-HEADER", @"H-SWITCH-WRITE.writer.p_processFooterPoisition");
    } else {
        BHLog(@"[BHProbeBundle] probe NEARBY-HEADER install H-SWITCH-WRITE.writers installed=0 reason=ivar _switchTopHeight absent");
    }

    // ---- NEARBY-HEADER / H1-CARD-101+8 ----
    R26Install(topFix, @"nearbySceneMatchingModelArray", NO, @"@16@0:8", (IMP)h1_sceneArray, (IMP *)&gH1_arr, @"NEARBY-HEADER", @"H1-CARD.sceneMatchingArray");
    R26Install(topFix, @"nearbySceneMatchingModelArray", NO, @"@:", (IMP)h1_sceneArray, (IMP *)&gH1_arr, @"NEARBY-HEADER", @"H1-CARD.sceneMatchingArray(alt)");
    R26Install(topFix, @"p_rowForData:", NO, @"q@:@", (IMP)h1_rowForData, (IMP *)&gH1_rowForData, @"NEARBY-HEADER", @"H1-CARD.p_rowForData");
    // H1-CARD.numberOfRows：已由 BHProbeP1 P-1c 单钩子安装（同方法只许一套 hook），此处不再装。
    R26Install(topFix, @"tableView:cellForRowAtIndexPath:", NO, @"@@:@@", (IMP)h1_cellForRow, (IMP *)&gH1_cellForRow, @"NEARBY-HEADER", @"H1-CARD.cellForRow");
    R26Install(topFix, @"tableView:willDisplayCell:forRowAtIndexPath:", NO, @"v@:@@@", (IMP)h1_willDisplay, (IMP *)&gH1_willDisplay, @"NEARBY-HEADER", @"H1-CARD.willDisplayCell");

    // ---- 开关对照（只读） ----
    @try {
        id v = [[NSUserDefaults standardUserDefaults] objectForKey:@"BHSwitch_no_nearby_ad"];
        BHLog(@"[BHProbeBundle] probe CITY-GATE switch BHSwitch_no_nearby_ad on=%d (对照，不参与门控判定)", v ? ([v boolValue] ? 1 : 0) : 0);
    } @catch (__unused NSException *e) {}

    BHLog(@"[BHProbeBundle] probe REV26M install end");
}
#endif  // REV27P1B

// 本轮不启用 REV26M1 探针（由 BHProbeRev27P1B 代替），保留空实现以维持 Tweak.xm 调用点。
extern void BHLog(NSString *fmt, ...);
void BHProbeRev26MInstall(void) {
    BHLog(@"[BHProbeBundle] probe REV26M-inactive build=W109-INACTIVE(inactive) (superseded by BHProbeRev27P1B; no hooks installed)");
}
