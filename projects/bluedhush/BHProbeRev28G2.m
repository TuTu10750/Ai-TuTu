//
//  BHProbeRev28G2.m — REV28-2 运行时补采（build 074R28G2）
//
//  10 个 hook 方法（生产链 4 + 应用链 4 + 中继/入口 2）+ 1 个 refreshUI 写入行 = 矩阵 11 行。
//  只读：不改返回值、参数、调用顺序、布局；无目标高度字面量。
//
#import "BHProbeRev28G2.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <pthread.h>
#import <stdlib.h>
#import <string.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

#pragma mark - 通用

static BOOL gG2InProbe = NO;

static NSString *G2Cls(id o) { return o ? NSStringFromClass([o class]) : @"nil"; }

static NSString *G2Norm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static double G2D(id o, NSString *name) {
    if (!o) return -1.0;
    SEL s = NSSelectorFromString(name);
    if (![o respondsToSelector:s]) return -1.0;
    @try { return ((double (*)(id, SEL))objc_msgSend)(o, s); } @catch (__unused NSException *e) { return -1.0; }
}

static NSString *G2Num(double v) {
    if (v < -0.5) return @"-1.0";
    return [NSString stringWithFormat:@"%.3f", v];
}

// 宿主调用者归属：跳过 BluedHush 帧，取前 3 个宿主帧
static NSString *G2HostCaller(void) {
    @try {
        NSArray<NSString *> *sym = [NSThread callStackSymbols];
        NSMutableString *m = [NSMutableString string];
        int found = 0;
        for (NSUInteger i = 1; i < sym.count && found < 3; i++) {
            NSString *s = sym[i];
            if ([s rangeOfString:@"BluedHush.dylib"].location != NSNotFound) continue;
            if ([s rangeOfString:@"BHProbe"].location != NSNotFound) continue;
            NSString *t = [s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            while ([t rangeOfString:@"  "].location != NSNotFound) t = [t stringByReplacingOccurrencesOfString:@"  " withString:@" "];
            if (t.length > 96) t = [t substringToIndex:96];
            [m appendFormat:@"%@%@", found ? @" | " : @"", t];
            found++;
        }
        return found ? m : @"(caller-unconfirmed)";
    } @catch (__unused NSException *e) { return @"(caller-unconfirmed)"; }
}

static NSTimeInterval G2Now(void) { return [NSDate timeIntervalSinceReferenceDate]; }

#pragma mark - 页面阶段自动标记

static NSInteger gG2PageSeq = 0;

// 页面序号自增（G2PageEnter/G2PageExit 共用；必须先声明再用）
static NSInteger G2NewPage(void) { return ++gG2PageSeq; }
static NSInteger gG2CurPage = 0;
static NSString *gG2CurPageRole = @"none";
static NSInteger gG2CurPageHit = 0;   // 该页内已记录的调用条数

// 被跟踪的页面控制器类 → 角色
static NSString *G2RoleForClass(NSString *cn) {
    if ([cn isEqualToString:@"BDNearbyMakeFriendsController"]) return @"nearby";
    if ([cn isEqualToString:@"BDNearbyDynamicPageViewController"]) return @"city";
    if ([cn isEqualToString:@"BDSessionViewController"] || [cn isEqualToString:@"BDMessageViewController"]) return @"chat";
    if ([cn isEqualToString:@"BDMineViewController2"] || [cn isEqualToString:@"BDMineViewController3"]) return @"mine";
    if ([cn isEqualToString:@"BDNearbyBViewController"]) return @"nearbyBVC";
    return nil;
}

static void G2PageEnter(id vc) {
    NSString *role = G2RoleForClass(G2Cls(vc));
    if (!role) return;
    gG2CurPage = G2NewPage();
    gG2CurPageRole = role;
    gG2CurPageHit = 0;
    BHLog(@"[BHProbeG2] PAGE enter seq=%ld role=%@ vc=%p cls=%@ stage=%@", (long)gG2CurPage, role,
          (__bridge void *)vc, G2Cls(vc), @"viewDidAppear");
}

static void G2PageExit(id vc) {
    NSString *role = G2RoleForClass(G2Cls(vc));
    if (!role) return;
    BHLog(@"[BHProbeG2] PAGE exit seq=%ld role=%@ vc=%p cls=%@ calls_during_page=%ld", (long)gG2CurPage, role,
          (__bridge void *)vc, G2Cls(vc), (long)gG2CurPageHit);
    gG2CurPage = G2NewPage();   // 退出后进入新的（空）阶段，避免把退出后的调用记到旧页
    gG2CurPageRole = @"after-exit";
    gG2CurPageHit = 0;
}

static void (*gG2_viewDidAppear)(id, SEL, BOOL) = NULL;
static void g2_viewDidAppear(id self, SEL _cmd, BOOL animated) {
    if (gG2_viewDidAppear) gG2_viewDidAppear(self, _cmd, animated);
    if (gG2InProbe) return;
    gG2InProbe = YES;
    G2PageEnter(self);
    gG2InProbe = NO;
}

static void (*gG2_viewDidDisappear)(id, SEL, BOOL) = NULL;
static void g2_viewDidDisappear(id self, SEL _cmd, BOOL animated) {
    if (gG2_viewDidDisappear) gG2_viewDidDisappear(self, _cmd, animated);
    if (gG2InProbe) return;
    gG2InProbe = YES;
    G2PageExit(self);
    gG2InProbe = NO;
}

#pragma mark - 同刻成组（生产链）

typedef struct {
    BOOL active;
    id self;
    double top, footer, statusBar;
    int hits;
} G2Group;

static G2Group gG2Grp = { NO, nil, -1.0, -1.0, -1.0, 0 };

static void G2GrpReset(void) { gG2Grp.active = NO; gG2Grp.self = nil; gG2Grp.top = -1.0; gG2Grp.footer = -1.0; gG2Grp.statusBar = -1.0; gG2Grp.hits = 0; }

static id G2HeaderOf(id topFix) {
    @try { return [topFix valueForKey:@"headerView"]; } @catch (__unused NSException *e) { return nil; }
}

static NSString *G2CtxLine(id self, id hdr) {
    return [NSString stringWithFormat:@"page=%ld role=%@ self=%p cls=%@ hdr=%p", (long)gG2CurPage, gG2CurPageRole,
            (__bridge void *)self, G2Cls(self), (__bridge void *)hdr];
}

// ---- 生产链 1: p_totalHeight ----
static double (*gG2_pTotal)(id, SEL) = NULL;
static double g2_pTotalHeight(id self, SEL _cmd) {
    if (gG2InProbe) return gG2_pTotal ? gG2_pTotal(self, _cmd) : -1.0;
    if (gG2Grp.active) return gG2_pTotal ? gG2_pTotal(self, _cmd) : -1.0;   // 嵌套：原样转发不覆盖
    G2GrpReset(); gG2Grp.active = YES; gG2Grp.self = self;
    id hdr = G2HeaderOf(self);
    gG2CurPageHit++;
    BHLog(@"[BHProbeG2] G2-PROD-ENTRY method=p_totalHeight page=%ld role=%@ self=%p cls=%@ hdr=%p t=%.3f thread=%s",
          (long)gG2CurPage, gG2CurPageRole, (__bridge void *)self, G2Cls(self), (__bridge void *)hdr, G2Now(),
          ([[NSThread currentThread] isMainThread] ? "main" : "bg"));
    double r = gG2_pTotal ? gG2_pTotal(self, _cmd) : -1.0;
    BHLog(@"[BHProbeG2] G2-PROD method=p_totalHeight page=%ld role=%@ self=%p ret=%.3f top=%@ footer=%@ statusBar=%@ inputs=%d formula=%.3f %@",
          (long)gG2CurPage, gG2CurPageRole, (__bridge void *)self, r, G2Num(gG2Grp.top), G2Num(gG2Grp.footer),
          G2Num(gG2Grp.statusBar), gG2Grp.hits,
          (gG2Grp.top >= 0 && gG2Grp.footer >= 0 && gG2Grp.statusBar >= 0)
              ? gG2Grp.top + gG2Grp.footer + gG2Grp.statusBar + 50.0 : -1.0,
          G2CtxLine(self, hdr));
    G2GrpReset();
    return r;
}

static double (*gG2_pTop)(id, SEL) = NULL;
static double g2_pTopHeight(id self, SEL _cmd) {
    if (gG2InProbe) return gG2_pTop ? gG2_pTop(self, _cmd) : -1.0;
    BOOL cap = (gG2Grp.active && gG2Grp.self == self);
    double r = gG2_pTop ? gG2_pTop(self, _cmd) : -1.0;
    if (cap && gG2Grp.top < 0) { gG2Grp.top = r; gG2Grp.hits++; }
    if (!cap) BHLog(@"[BHProbeG2] G2-HIT method=p_topHeight page=%ld role=%@ self=%p ret=%.3f (outside p_totalHeight)", (long)gG2CurPage, gG2CurPageRole, (__bridge void *)self, r);
    return r;
}

static double (*gG2_pFooter)(id, SEL) = NULL;
static double g2_pFooterHeight(id self, SEL _cmd) {
    if (gG2InProbe) return gG2_pFooter ? gG2_pFooter(self, _cmd) : -1.0;
    BOOL cap = (gG2Grp.active && gG2Grp.self == self);
    double r = gG2_pFooter ? gG2_pFooter(self, _cmd) : -1.0;
    if (cap && gG2Grp.footer < 0) { gG2Grp.footer = r; gG2Grp.hits++; }
    if (!cap) BHLog(@"[BHProbeG2] G2-HIT method=p_footerHeight page=%ld role=%@ self=%p ret=%.3f (outside p_totalHeight)", (long)gG2CurPage, gG2CurPageRole, (__bridge void *)self, r);
    return r;
}

// 类方法 +[BDUIDefine bd_statusBar_H]：Class 接收者，不当作控制器实例
static void *gG2_statusBarOrig = NULL;
static double g2_statusBar_H(id self, SEL _cmd) {
    double r = gG2_statusBarOrig ? ((double (*)(id, SEL))gG2_statusBarOrig)(self, _cmd) : -1.0;
    if (gG2InProbe) return r;
    BOOL cap = gG2Grp.active;
    if (cap) { if (gG2Grp.statusBar < 0) { gG2Grp.statusBar = r; gG2Grp.hits++; } }
    BHLog(@"[BHProbeG2] G2-HIT method=bd_statusBar_H page=%ld role=%@ cls=%@ recv_is_class=1 ret=%.3f captured=%d",
          (long)gG2CurPage, gG2CurPageRole, G2Cls(self), r, cap ? 1 : 0);
    return r;
}

#pragma mark - 应用链

static id gG2_headerCache(id o);



// 应用链 1: -[BDNearbyMakeFriendsController p_fixTopHeaderOfSubTabs]
static void (*gG2_pFix)(id, SEL) = NULL;
static BOOL gG2InRelay = NO;
static void g2_pFixTopHeader(id self, SEL _cmd) {
    if (gG2InProbe) { if (gG2_pFix) gG2_pFix(self, _cmd); return; }
    gG2CurPageHit++;
    id hdr = gG2_headerCache(self);
    BHLog(@"[BHProbeG2] G2-HIT method=p_fixTopHeaderOfSubTabs page=%ld role=%@ self=%p cls=%@ hdr=%p inRELAY=%d caller=%@ t=%.3f",
          (long)gG2CurPage, gG2CurPageRole, (__bridge void *)self, G2Cls(self), (__bridge void *)hdr,
          gG2InRelay ? 1 : 0, G2HostCaller(), G2Now());
    if (gG2_pFix) gG2_pFix(self, _cmd);
}

// 应用链 2: -[BDNearbyMakeFriendsSubPageController synchronizeTopHeaderWithHeight:]
static void (*gG2_sync)(id, SEL, double) = NULL;
static void g2_synchronize(id self, SEL _cmd, double h) {
    if (gG2InProbe) { if (gG2_sync) gG2_sync(self, _cmd, h); return; }
    gG2CurPageHit++;
    id hdr = nil;
    @try { hdr = [self valueForKey:@"emptyHeader"]; } @catch (__unused NSException *e) {}
    double curH = -1.0;
    if (hdr) { @try { curH = ((UIView *)hdr).frame.size.height; } @catch (__unused NSException *e) {} }
    BHLog(@"[BHProbeG2] G2-HIT method=synchronizeTopHeaderWithHeight page=%ld role=%@ self=%p cls=%@ hdr=%p h=%.3f curH=%.3f guard_skip=%d caller=%@ t=%.3f",
          (long)gG2CurPage, gG2CurPageRole, (__bridge void *)self, G2Cls(self), (__bridge void *)hdr, h, curH,
          (curH >= 0 && fabs(curH - h) < 0.001) ? 1 : 0, G2HostCaller(), G2Now());
    if (gG2_sync) gG2_sync(self, _cmd, h);
}

// 应用链 3: setHeight:（与 REV28-1-FIX3 相同装法：只在 BDNearbyHeaderView 本类 class_addMethod）
static void (*gG2_setHeightOrig)(id, SEL, double) = NULL;
static void g2_setHeight(id self, SEL _cmd, double h) {
    if (gG2InProbe) { if (gG2_setHeightOrig) gG2_setHeightOrig(self, _cmd, h); return; }
    gG2CurPageHit++;
    BHLog(@"[BHProbeG2] G2-HIT method=setHeight page=%ld role=%@ recv=%p cls=%@ h=%.3f caller=%@ t=%.3f",
          (long)gG2CurPage, gG2CurPageRole, (__bridge void *)self, G2Cls(self), h, G2HostCaller(), G2Now());
    if (gG2_setHeightOrig) gG2_setHeightOrig(self, _cmd, h);
}

// 应用链 4: bd_setFrame: —— 本轮**停装**（§3.2：拿不准就停装并报告；REV28-1 已因 owner 通用类停装）
//   仅在安装清单里记录“未安装 + 原因”，矩阵该行标未采集。

// 中继: p_refreshUIWithFetchingCallChatUsers:（带调用者归属）
static void (*gG2_relay)(id, SEL, BOOL) = NULL;
static void g2_relay(id self, SEL _cmd, BOOL flag) {
    if (gG2InProbe) { if (gG2_relay) gG2_relay(self, _cmd, flag); return; }
    gG2CurPageHit++;
    BHLog(@"[BHProbeG2] G2-HIT method=p_refreshUIWithFetchingCallChatUsers page=%ld role=%@ self=%p cls=%@ flag=%d caller=%@ t=%.3f",
          (long)gG2CurPage, gG2CurPageRole, (__bridge void *)self, G2Cls(self), flag ? 1 : 0, G2HostCaller(), G2Now());
    BOOL prev = gG2InRelay;
    gG2InRelay = YES;
    if (gG2_relay) gG2_relay(self, _cmd, flag);
    gG2InRelay = prev;
    BHLog(@"[BHProbeG2] G2-HIT method=p_refreshUIWithFetchingCallChatUsers page=%ld role=%@ exit", (long)gG2CurPage, gG2CurPageRole);
}

// 入口: subViewRefreshHeaderController:isFirstLoadData:
static void (*gG2_subViewRefreshHeader)(id, SEL, id, BOOL) = NULL;
static void g2_subViewRefreshHeader(id self, SEL _cmd, id ctrl, BOOL first) {
    if (gG2InProbe) { if (gG2_subViewRefreshHeader) gG2_subViewRefreshHeader(self, _cmd, ctrl, first); return; }
    gG2CurPageHit++;
    BHLog(@"[BHProbeG2] G2-HIT method=subViewRefreshHeaderController_isFirstLoadData page=%ld role=%@ self=%p cls=%@ ctrl=%p firstLoad=%d inRELAY=%d caller=%@ t=%.3f",
          (long)gG2CurPage, gG2CurPageRole, (__bridge void *)self, G2Cls(self), (__bridge void *)ctrl, first ? 1 : 0,
          gG2InRelay ? 1 : 0, G2HostCaller(), G2Now());
    if (gG2_subViewRefreshHeader) gG2_subViewRefreshHeader(self, _cmd, ctrl, first);
}

// 写入行: refreshUI 内的 _switchTopHeight（只确认写后值 == p_topHeight()）
static void (*gG2_refreshUI)(id, SEL) = NULL;
static void g2_refreshUI(id self, SEL _cmd) {
    if (gG2InProbe) { if (gG2_refreshUI) gG2_refreshUI(self, _cmd); return; }
    double before = G2D(self, @"switchTopHeight");
    if (gG2_refreshUI) gG2_refreshUI(self, _cmd);
    double after = G2D(self, @"switchTopHeight");
    double top = G2D(self, @"p_topHeight");
    gG2CurPageHit++;
    BHLog(@"[BHProbeG2] G2-WRITE method=refreshUI_switchTop page=%ld role=%@ self=%p before=%.3f after=%.3f topNow=%.3f changed=%d writeMatchesTop=%d t=%.3f",
          (long)gG2CurPage, gG2CurPageRole, (__bridge void *)self, before, after, top,
          (fabs(after - before) > 0.001) ? 1 : 0, (after >= 0 && top >= 0 && fabs(after - top) < 0.001) ? 1 : 0, G2Now());
}

static id gG2_headerCache(id o) {
    // 优先 headerView / emptyHeader / tableHeaderView
    for (NSString *k in @[@"headerView", @"emptyHeader", @"tableView"]) {
        @try {
            id v = [o valueForKey:k];
            if ([k isEqualToString:@"tableView"] && v) { v = [v valueForKey:@"tableHeaderView"]; }
            NSString *cn = G2Cls(v);
            if (v && [v isKindOfClass:[UIView class]] && [cn rangeOfString:@"HeaderView"].location != NSNotFound) return v;
        } @catch (__unused NSException *e) {}
    }
    return nil;
}

#pragma mark - 安装

static BOOL G2DefinesSelf(Class cls, SEL sel, Method *out) {
    unsigned int n = 0; Method *l = class_copyMethodList(cls, &n); BOOL f = NO;
    for (unsigned int i = 0; i < n; i++) if (method_getName(l[i]) == sel) { if (out) *out = l[i]; f = YES; break; }
    if (l) free(l);
    return f;
}

static void G2Install(Class cls, NSString *selName, BOOL meta, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHProbeG2] install %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = meta ? class_getClassMethod(cls, sel) : class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = G2Norm(enc), *ne = G2Norm([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHProbeG2] install %@ expected=%@ actual=%@ sim_match=0 installed=0 reason=encoding/selector mismatch",
              label, expect, enc ? @(enc) : @"(null)");
        return;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHProbeG2] install %@ expected=%@ actual=%s sim_match=1 installed=1 owner=%@ kind=%@", label, expect, enc,
          NSStringFromClass(cls), meta ? @"classmethod" : @"instance");
}

// setHeight: 只在 BDNearbyHeaderView 本类加（API 见 REV28-1-FIX3）
static void G2InstallSetHeight(void) {
    Class hdr = NSClassFromString(@"BDNearbyHeaderView");
    if (!hdr) { BHLog(@"[BHProbeG2] install R28G2.SETHEIGHT installed=0 reason=BDNearbyHeaderView absent"); return; }
    SEL sel = NSSelectorFromString(@"setHeight:");
    Method res = class_getInstanceMethod(hdr, sel);
    IMP imp = class_getMethodImplementation(hdr, sel);
    const char *enc = res ? method_getTypeEncoding(res) : NULL;
    Method own = NULL; BOOL defines = G2DefinesSelf(hdr, sel, &own);
    NSString *na = G2Norm(enc), *ne = G2Norm("v@:d");
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    BHLog(@"[BHProbeG2] SETHEIGHT resolve cls=BDNearbyHeaderView imp=%p enc=%s definesSelf=%d sim_match=%d",
          (void *)imp, enc ? enc : "(null)", defines ? 1 : 0, sim ? 1 : 0);
    if (!res || !sim) { BHLog(@"[BHProbeG2] install R28G2.SETHEIGHT installed=0 reason=resolve/encoding failed"); return; }
    gG2_setHeightOrig = (void (*)(id, SEL, double))imp;
    if (!defines) {
        if (class_addMethod(hdr, sel, (IMP)g2_setHeight, enc)) {
            BHLog(@"[BHProbeG2] install R28G2.SETHEIGHT installed=1 via class_addMethod(local) scope=BDNearbyHeaderView+subclasses");
        } else {
            BHLog(@"[BHProbeG2] install R28G2.SETHEIGHT installed=0 reason=class_addMethod failed");
        }
    } else {
        method_setImplementation(own, (IMP)g2_setHeight);
        BHLog(@"[BHProbeG2] install R28G2.SETHEIGHT installed=1 via method_setImplementation(own)");
    }
}

void BHProbeRev28G2Install(void) {
    Class topFix = NSClassFromString(@"BDNearbyTopFixView");
    Class uiDefine = NSClassFromString(@"BDUIDefine");
    Class nearbyCtrl = NSClassFromString(@"BDNearbyMakeFriendsController");
    Class subPage = NSClassFromString(@"BDNearbyMakeFriendsSubPageController");
    Class uivc = NSClassFromString(@"UIViewController");

    BHLog(@"[BHProbeG2] probe install begin build=074R28G2 topFix=%@ uiDefine=%@ nearbyCtrl=%@ subPage=%@ hooks=10 writeRows=1",
          topFix ? @"ok" : @"absent", uiDefine ? @"ok" : @"absent", nearbyCtrl ? @"ok" : @"absent", subPage ? @"ok" : @"absent");

    // 生产链 4
    G2Install(topFix, @"p_totalHeight", NO, @"d@:", (IMP)g2_pTotalHeight, (IMP *)&gG2_pTotal, @"R28G2.PROD.p_totalHeight");
    G2Install(topFix, @"p_topHeight", NO, @"d@:", (IMP)g2_pTopHeight, (IMP *)&gG2_pTop, @"R28G2.PROD.p_topHeight");
    G2Install(topFix, @"p_footerHeight", NO, @"d@:", (IMP)g2_pFooterHeight, (IMP *)&gG2_pFooter, @"R28G2.PROD.p_footerHeight");
    G2Install(uiDefine, @"bd_statusBar_H", YES, @"d@:", (IMP)g2_statusBar_H, (IMP *)&gG2_statusBarOrig, @"R28G2.PROD.bd_statusBar_H(BDUIDefine)");

    // 应用链 4（其中 bd_setFrame: 停装）
    G2Install(nearbyCtrl, @"p_fixTopHeaderOfSubTabs", NO, @"v@:", (IMP)g2_pFixTopHeader, (IMP *)&gG2_pFix, @"R28G2.APP.p_fixTopHeaderOfSubTabs");
    G2Install(subPage, @"synchronizeTopHeaderWithHeight:", NO, @"v@:d", (IMP)g2_synchronize, (IMP *)&gG2_sync, @"R28G2.APP.synchronizeTopHeaderWithHeight");
    G2InstallSetHeight();
    BHLog(@"[BHProbeG2] install R28G2.APP.bd_setFrame installed=0 reason=STOPPED - owner=generic category (cls slot NULL), scope uncontrollable; consistent with REV28-1 3.1(a); matrix row marked NOT_COLLECTED");

    // 中继/入口 2
    G2Install(nearbyCtrl, @"p_refreshUIWithFetchingCallChatUsers:", NO, @"v@:B", (IMP)g2_relay, (IMP *)&gG2_relay, @"R28G2.RELAY");
    G2Install(nearbyCtrl, @"subViewRefreshHeaderController:isFirstLoadData:", NO, @"v@:@B", (IMP)g2_subViewRefreshHeader, (IMP *)&gG2_subViewRefreshHeader, @"R28G2.ENTRY.subViewRefreshHeader");

    // 写入行 1
    G2Install(topFix, @"refreshUI", NO, @"v@:", (IMP)g2_refreshUI, (IMP *)&gG2_refreshUI, @"R28G2.WRITE.refreshUI");

    // 页面阶段（自动标记，不是 hook 方法计数内的 10 个之一；单独一节记录）
    G2Install(uivc, @"viewDidAppear:", NO, @"v@:B", (IMP)g2_viewDidAppear, (IMP *)&gG2_viewDidAppear, @"R28G2.PAGE.viewDidAppear");
    G2Install(uivc, @"viewDidDisappear:", NO, @"v@:B", (IMP)g2_viewDidDisappear, (IMP *)&gG2_viewDidDisappear, @"R28G2.PAGE.viewDidDisappear");

    BHLog(@"[BHProbeG2] probe install end build=074R28G2 hooks=10 writeRows=1 pageMarkers=2");
}