//
//  BHProbeRev28C3.m — REV28-3 同城隔离只读探针（build 074R28C3）
//
//  目的：回答「同城页（x=440）是否走高度生产链/应用链、同城页 header 高度是否独立于该链」
//  只读：不改返回值、不改参数、不改调用顺序、不改布局；无目标高度字面量。
//
//  安装清单（10 hook + 1 写入行）：
//    生产链 4：p_totalHeight / p_topHeight / p_footerHeight / +[BDUIDefine bd_statusBar_H]
//    应用链 4：p_fixTopHeaderOfSubTabs / synchronizeTopHeaderWithHeight: / setHeight: / bd_setFrame:
//    中继入口 2：p_refreshUIWithFetchingCallChatUsers: / subViewRefreshHeaderController:isFirstLoadData:
//    写入行 1：refreshUI 的 _switchTopHeight
//  附加（非 hook 计数）：BDNearbyBViewController viewDidAppear/Disappear（页面标记）+ 心跳
//
//  每条记录带：self、类名、x（分页偏移）、页面角色、窗口序号、线程、时间戳。
//  setHeight:/bd_setFrame: 记录接收者地址与类名（仅记录，不做判定）。
//
#import "BHProbeRev28C3.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <pthread.h>
#import <stdlib.h>
#import <string.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

static BOOL gC3InProbe = NO;
static NSString *C3Cls(id o) { return o ? NSStringFromClass([o class]) : @"nil"; }

static NSString *C3Norm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}


static double C3D(id o, NSString *name) {
    if (!o) return -1.0;
    SEL s = NSSelectorFromString(name);
    if (![o respondsToSelector:s]) return -1.0;
    @try { return ((double (*)(id, SEL))objc_msgSend)(o, s); } @catch (__unused NSException *e) { return -1.0; }
}

#pragma mark - 页面状态（x + 角色 + 窗口）

static NSInteger gC3Win = 0;          // 采样窗口序号（每次进入分页器页面自增）
static double    gC3LastX = -1.0;     // 最近观测到的 contentOffset.x
static NSString *gC3Role = @"none";
static __unsafe_unretained id gC3BVC = nil;
static NSInteger gC3CallsInCity = 0;  // 同城页停留期间链调用计数（心跳行用）

// 当前分页偏移：从 BDNearbyBViewController 持有的 scrollView 读，读不到就沿用上次值
static double C3CurrentX(void) {
    @try {
        if (!gC3BVC) return gC3LastX;
        for (NSString *k in @[@"scrollView", @"nearbyScrollView", @"mainScrollView"]) {
            id sv = [gC3BVC valueForKey:k];
            if ([sv isKindOfClass:[UIScrollView class]]) {
                double x = ((UIScrollView *)sv).contentOffset.x;
                gC3LastX = x;
                gC3Role = (x >= 200.0) ? @"city" : @"nearby";
                return x;
            }
        }
        id v = [gC3BVC valueForKey:@"view"];
        if ([v isKindOfClass:[UIView class]]) {
            for (UIView *sub in ((UIView *)v).subviews) {
                if ([sub isKindOfClass:[UIScrollView class]]) {
                    double x = ((UIScrollView *)sub).contentOffset.x;
                    gC3LastX = x;
                    gC3Role = (x >= 200.0) ? @"city" : @"nearby";
                    return x;
                }
            }
        }
    } @catch (__unused NSException *e) {}
    return gC3LastX;
}

static NSString *C3CtxLine(id self) {
    return [NSString stringWithFormat:@"win=%ld x=%.1f role=%@ self=%p cls=%@ t=%.3f thread=%s",
            (long)gC3Win, C3CurrentX(), gC3Role, (__bridge void *)self, C3Cls(self), (double)[NSDate timeIntervalSinceReferenceDate],
            ([[NSThread currentThread] isMainThread] ? "main" : "bg")];
}

#pragma mark - 分页器生命周期（页面标记）

static void (*gC3_appear)(id, SEL, BOOL) = NULL;
static void (*gC3_disappear)(id, SEL, BOOL) = NULL;
static BOOL gC3HBOn = NO;

static void c3_viewDidAppear(id self, SEL _cmd, BOOL a) {
    if (gC3_appear) gC3_appear(self, _cmd, a);
    if (gC3InProbe) return;
    gC3InProbe = YES;
    gC3BVC = self; gC3Win++;
    gC3CallsInCity = 0;
    BHLog(@"[BHProbeC3] MARK n=%ld op=enter-pager ctrl=%p cls=%@", (long)gC3Win, (__bridge void *)self, C3Cls(self));
    BHLog(@"[BHProbeC3] MARK n=%ld op=begin-sample %@", (long)gC3Win, C3CtxLine(self));
    gC3HBOn = YES;
    gC3InProbe = NO;
}

static void c3_viewDidDisappear(id self, SEL _cmd, BOOL a) {
    if (gC3_disappear) gC3_disappear(self, _cmd, a);
    if (gC3InProbe) return;
    gC3InProbe = YES;
    BHLog(@"[BHProbeC3] MARK n=%ld op=leave-pager ctrl=%p callsInCity=%ld", (long)gC3Win, (__bridge void *)self, (long)gC3CallsInCity);
    gC3HBOn = NO;
    gC3InProbe = NO;
}

// 心跳：每 5 秒一行（含当前 x 与角色），保证静默段可还原
static void C3Heartbeat(void) {
    if (!gC3HBOn) return;
    @try {
        BHLog(@"[BHProbeC3] HEARTBEAT win=%ld x=%.1f role=%@ callsInCity=%ld", (long)gC3Win, C3CurrentX(), gC3Role,
              (long)gC3CallsInCity);
    } @catch (__unused NSException *e) {}
}

#pragma mark - 生产链

static double (*gC3_pTotal)(id, SEL) = NULL;
static double (*gC3_pTop)(id, SEL) = NULL;
static double (*gC3_pFooter)(id, SEL) = NULL;
static void *gC3_statusBarOrig = NULL;

typedef struct { BOOL active; id self; double top, footer, sb; int n; } C3Grp;
static C3Grp gC3Grp = { NO, nil, -1, -1, -1, 0 };
static void C3GrpReset(void) { gC3Grp.active = NO; gC3Grp.self = nil; gC3Grp.top = gC3Grp.footer = gC3Grp.sb = -1; gC3Grp.n = 0; }

static double c3_pTotalHeight(id self, SEL _cmd) {
    if (gC3InProbe) return gC3_pTotal ? gC3_pTotal(self, _cmd) : -1.0;
    if (gC3Grp.active) return gC3_pTotal ? gC3_pTotal(self, _cmd) : -1.0;
    C3GrpReset(); gC3Grp.active = YES; gC3Grp.self = self;
    if ([gC3Role isEqualToString:@"city"]) gC3CallsInCity++;
    BHLog(@"[BHProbeC3] C3-PROD-ENTRY m=p_totalHeight %@", C3CtxLine(self));
    double r = gC3_pTotal ? gC3_pTotal(self, _cmd) : -1.0;
    BHLog(@"[BHProbeC3] C3-PROD m=p_totalHeight ret=%.3f top=%.3f footer=%.3f sb=%.3f %@",
          r, gC3Grp.top, gC3Grp.footer, gC3Grp.sb, C3CtxLine(self));
    C3GrpReset();
    return r;
}

static double c3_pTopHeight(id self, SEL _cmd) {
    if (gC3InProbe) return gC3_pTop ? gC3_pTop(self, _cmd) : -1.0;
    BOOL cap = (gC3Grp.active && gC3Grp.self == self);
    double r = gC3_pTop ? gC3_pTop(self, _cmd) : -1.0;
    if (cap && gC3Grp.top < 0) gC3Grp.top = r;
    if (!cap) BHLog(@"[BHProbeC3] C3-HIT m=p_topHeight ret=%.3f %@", r, C3CtxLine(self));
    return r;
}

static double c3_pFooterHeight(id self, SEL _cmd) {
    if (gC3InProbe) return gC3_pFooter ? gC3_pFooter(self, _cmd) : -1.0;
    BOOL cap = (gC3Grp.active && gC3Grp.self == self);
    double r = gC3_pFooter ? gC3_pFooter(self, _cmd) : -1.0;
    if (cap && gC3Grp.footer < 0) gC3Grp.footer = r;
    if (!cap) BHLog(@"[BHProbeC3] C3-HIT m=p_footerHeight ret=%.3f %@", r, C3CtxLine(self));
    return r;
}

static double c3_statusBar(id self, SEL _cmd) {
    double r = gC3_statusBarOrig ? ((double (*)(id, SEL))gC3_statusBarOrig)(self, _cmd) : -1.0;
    if (gC3InProbe) return r;
    if (gC3Grp.active && gC3Grp.sb < 0) gC3Grp.sb = r;
    BHLog(@"[BHProbeC3] C3-HIT m=bd_statusBar_H cls=%@ recv_is_class=1 ret=%.3f %@", C3Cls(self), r, C3CtxLine(self));
    return r;
}

#pragma mark - 应用链

static void (*gC3_pFix)(id, SEL) = NULL;
static void (*gC3_sync)(id, SEL, double) = NULL;
static void (*gC3_setHeightOrig)(id, SEL, double) = NULL;
static void (*gC3_bdSetFrameOrig)(id, SEL, CGRect) = NULL;
static BOOL gC3InRelay = NO;

static void c3_pFixTopHeader(id self, SEL _cmd) {
    if (gC3InProbe) { if (gC3_pFix) gC3_pFix(self, _cmd); return; }
    if ([gC3Role isEqualToString:@"city"]) gC3CallsInCity++;
    id hdr = nil;
    @try { hdr = [self valueForKey:@"headerView"]; } @catch (__unused NSException *e) {}
    BHLog(@"[BHProbeC3] C3-HIT m=p_fixTopHeaderOfSubTabs hdr=%p inRELAY=%d %@", (__bridge void *)hdr,
          gC3InRelay ? 1 : 0, C3CtxLine(self));
    if (gC3_pFix) gC3_pFix(self, _cmd);
}

static void c3_synchronize(id self, SEL _cmd, double h) {
    if (gC3InProbe) { if (gC3_sync) gC3_sync(self, _cmd, h); return; }
    if ([gC3Role isEqualToString:@"city"]) gC3CallsInCity++;
    id hdr = nil; @try { hdr = [self valueForKey:@"emptyHeader"]; } @catch (__unused NSException *e) {}
    BHLog(@"[BHProbeC3] C3-HIT m=synchronizeTopHeaderWithHeight hdr=%p h=%.3f %@", (__bridge void *)hdr, h, C3CtxLine(self));
    if (gC3_sync) gC3_sync(self, _cmd, h);
}

static void c3_setHeight(id self, SEL _cmd, double h) {
    if (gC3InProbe) { if (gC3_setHeightOrig) gC3_setHeightOrig(self, _cmd, h); return; }
    if ([gC3Role isEqualToString:@"city"]) gC3CallsInCity++;
    BHLog(@"[BHProbeC3] C3-HIT m=setHeight recv=%p cls=%@ h=%.3f %@", (__bridge void *)self, C3Cls(self), h, C3CtxLine(self));
    if (gC3_setHeightOrig) gC3_setHeightOrig(self, _cmd, h);
}

// bd_setFrame: 只记录 Header 类实例（BDNearbyHeaderView / 同城页的 *HeaderView 类），其它对象不记、不改
static BOOL C3IsHeaderLike(id o) {
    NSString *cn = C3Cls(o);
    if ([cn hasSuffix:@"HeaderView"] || [cn hasSuffix:@"HeaderView3"]) return YES;
    return NO;
}

static void c3_bdSetFrame(id self, SEL _cmd, CGRect f) {
    if (gC3_bdSetFrameOrig) gC3_bdSetFrameOrig(self, _cmd, f);
    if (gC3InProbe) return;
    @try {
        if (C3IsHeaderLike(self)) {
            BHLog(@"[BHProbeC3] C3-HIT m=bd_setFrame recv=%p cls=%@ frame={%.1f,%.1f,%.1f,%.1f} %@",
                  (__bridge void *)self, C3Cls(self), f.origin.x, f.origin.y, f.size.width, f.size.height, C3CtxLine(self));
        }
    } @catch (__unused NSException *e) {}
}

#pragma mark - 中继 / 入口 / 写入行

static void (*gC3_relay)(id, SEL, BOOL) = NULL;
static void c3_relay(id self, SEL _cmd, BOOL flag) {
    if (gC3InProbe) { if (gC3_relay) gC3_relay(self, _cmd, flag); return; }
    if ([gC3Role isEqualToString:@"city"]) gC3CallsInCity++;
    BHLog(@"[BHProbeC3] C3-HIT m=p_refreshUIWithFetchingCallChatUsers flag=%d %@", flag ? 1 : 0, C3CtxLine(self));
    BOOL prev = gC3InRelay; gC3InRelay = YES;
    if (gC3_relay) gC3_relay(self, _cmd, flag);
    gC3InRelay = prev;
}

static void (*gC3_subView)(id, SEL, id, BOOL) = NULL;
static void c3_subViewRefresh(id self, SEL _cmd, id ctrl, BOOL first) {
    if (gC3InProbe) { if (gC3_subView) gC3_subView(self, _cmd, ctrl, first); return; }
    if ([gC3Role isEqualToString:@"city"]) gC3CallsInCity++;
    BHLog(@"[BHProbeC3] C3-HIT m=subViewRefreshHeaderController ctrl=%p first=%d inRELAY=%d %@",
          (__bridge void *)ctrl, first ? 1 : 0, gC3InRelay ? 1 : 0, C3CtxLine(self));
    if (gC3_subView) gC3_subView(self, _cmd, ctrl, first);
}

static void (*gC3_refreshUI)(id, SEL) = NULL;
static void c3_refreshUI(id self, SEL _cmd) {
    if (gC3InProbe) { if (gC3_refreshUI) gC3_refreshUI(self, _cmd); return; }
    double before = C3D(self, @"switchTopHeight");
    if ([gC3Role isEqualToString:@"city"]) gC3CallsInCity++;
    if (gC3_refreshUI) gC3_refreshUI(self, _cmd);
    double after = C3D(self, @"switchTopHeight");
    double top = C3D(self, @"p_topHeight");
    BHLog(@"[BHProbeC3] C3-WRITE m=refreshUI_switchTop before=%.3f after=%.3f topNow=%.3f match=%d %@",
          before, after, top, (after >= 0 && top >= 0 && fabs(after - top) < 0.001) ? 1 : 0, C3CtxLine(self));
}

#pragma mark - 同城页 header 高度读数（切页前后各一次）

static void C3LogHeaderReadings(NSString *why) {
    @try {
        id bvc = gC3BVC;
        if (!bvc) { BHLog(@"[BHProbeC3] C3-HDR why=%@ bvc=nil", why); return; }
        // 同城页 header：liveHeader / marqueeItemView / sectionHeaderView
        for (NSString *k in @[@"liveHeader", @"marqueeItemView", @"sectionHeaderView"]) {
            id v = nil;
            @try { v = [bvc valueForKey:k]; } @catch (__unused NSException *e) {}
            double hh = (v && [v isKindOfClass:[UIView class]]) ? ((UIView *)v).frame.size.height : -1.0;
            BHLog(@"[BHProbeC3] C3-HDR why=%@ key=%@ obj=%p cls=%@ headerH=%.1f x=%.1f role=%@ win=%ld",
                  why, k, (__bridge void *)v, C3Cls(v), hh, C3CurrentX(), gC3Role, (long)gC3Win);
        }
        // 身边页 header（对照）：从分页器找 TopFix 的 tableView.tableHeaderView
        id nearbyVC = nil;
        @try { nearbyVC = [bvc valueForKey:@"nearbyVC"]; } @catch (__unused NSException *e) {}
        (void)nearbyVC;
    } @catch (__unused NSException *e) {}
}

// 切页检测：每次链调用时若 role 变了，先打一行 C3-PAGE
static void C3PageTransitionCheck(void) {
    static NSString *lastRole = nil;
    NSString *cur = [gC3Role copy];
    if (!lastRole || ![lastRole isEqualToString:cur]) {
        lastRole = cur;
        BHLog(@"[BHProbeC3] C3-PAGE role=%@ x=%.1f win=%ld t=%.3f", cur, C3CurrentX(), (long)gC3Win,
              (double)[NSDate timeIntervalSinceReferenceDate]);
        C3LogHeaderReadings(@"on-role-change");
    }
}

#pragma mark - 安装

static void C3Install(Class cls, NSString *selName, BOOL meta, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHProbeC3] install %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = meta ? class_getClassMethod(cls, sel) : class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = C3Norm(enc), *ne = C3Norm([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHProbeC3] install %@ expected=%@ actual=%@ sim_match=0 installed=0", label, expect, enc ? @(enc) : @"(null)");
        return;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHProbeC3] install %@ expected=%@ actual=%s sim_match=1 installed=1 owner=%@", label, expect, enc, NSStringFromClass(cls));
}

void BHProbeRev28C3Install(void) {
    Class topFix = NSClassFromString(@"BDNearbyTopFixView");
    Class uiDefine = NSClassFromString(@"BDUIDefine");
    Class mfCtrl = NSClassFromString(@"BDNearbyMakeFriendsController");
    Class subPage = NSClassFromString(@"BDNearbyMakeFriendsSubPageController");
    Class hdr = NSClassFromString(@"BDNearbyHeaderView");
    Class bvc = NSClassFromString(@"BDNearbyBViewController");
    Class uiv = NSClassFromString(@"UIView");

    BHLog(@"[BHProbeC3] probe install begin build=074R28C3 hooks=10 writeRows=1 markers=2 topFix=%@ bvc=%@",
          topFix ? @"ok" : @"absent", bvc ? @"ok" : @"absent");

    // 生产链 4
    C3Install(topFix, @"p_totalHeight", NO, @"d@:", (IMP)c3_pTotalHeight, (IMP *)&gC3_pTotal, @"C3.PROD.p_totalHeight");
    C3Install(topFix, @"p_topHeight", NO, @"d@:", (IMP)c3_pTopHeight, (IMP *)&gC3_pTop, @"C3.PROD.p_topHeight");
    C3Install(topFix, @"p_footerHeight", NO, @"d@:", (IMP)c3_pFooterHeight, (IMP *)&gC3_pFooter, @"C3.PROD.p_footerHeight");
    C3Install(uiDefine, @"bd_statusBar_H", YES, @"d@:", (IMP)c3_statusBar, (IMP *)&gC3_statusBarOrig, @"C3.PROD.bd_statusBar_H");

    // 应用链 4
    C3Install(mfCtrl, @"p_fixTopHeaderOfSubTabs", NO, @"v@:", (IMP)c3_pFixTopHeader, (IMP *)&gC3_pFix, @"C3.APP.p_fixTopHeaderOfSubTabs");
    C3Install(subPage, @"synchronizeTopHeaderWithHeight:", NO, @"v@:d", (IMP)c3_synchronize, (IMP *)&gC3_sync, @"C3.APP.synchronize");
    // setHeight: 只装 BDNearbyHeaderView（同 REV28-1 已验装法）
    SEL sh = NSSelectorFromString(@"setHeight:");
    Method shm = hdr ? class_getInstanceMethod(hdr, sh) : NULL;
    const char *shEnc = shm ? method_getTypeEncoding(shm) : NULL;
    NSString *sha = C3Norm(shEnc), *she = C3Norm("v@:d");
    BOOL shOK = (sha && she && [sha isEqualToString:she]);
    BHLog(@"[BHProbeC3] SETHEIGHT resolve imp=%p enc=%s sim_match=%d", (void *)(shm ? method_getImplementation(shm) : NULL),
          shEnc ? shEnc : "(null)", shOK ? 1 : 0);
    if (hdr && shOK) {
        unsigned int nn = 0; Method *list = class_copyMethodList(hdr, &nn); BOOL defines = NO;
        for (unsigned int i = 0; i < nn; i++) if (method_getName(list[i]) == sh) { defines = YES; break; }
        if (list) free(list);
        gC3_setHeightOrig = (void (*)(id, SEL, double))class_getMethodImplementation(hdr, sh);
        if (!defines && class_addMethod(hdr, sh, (IMP)c3_setHeight, shEnc)) {
            BHLog(@"[BHProbeC3] install C3.APP.setHeight installed=1 via class_addMethod scope=BDNearbyHeaderView");
        } else if (defines) {
            method_setImplementation(shm, (IMP)c3_setHeight);
            BHLog(@"[BHProbeC3] install C3.APP.setHeight installed=1 via method_setImplementation(own)");
        } else {
            BHLog(@"[BHProbeC3] install C3.APP.setHeight installed=0 reason=addMethod failed");
        }
    } else {
        BHLog(@"[BHProbeC3] install C3.APP.setHeight installed=0 reason=resolve/encoding failed");
    }
    // bd_setFrame: 只对 *HeaderView 记录（先看 owner 编码）
    if (uiv && class_getInstanceMethod(uiv, NSSelectorFromString(@"bd_setFrame:"))) {
        C3Install(uiv, @"bd_setFrame:", NO, @"v@:{CGRect={CGPoint=dd}{CGSize=dd}}", (IMP)c3_bdSetFrame,
                  (IMP *)&gC3_bdSetFrameOrig, @"C3.APP.bd_setFrame(filter=*HeaderView only)");
    } else {
        BHLog(@"[BHProbeC3] install C3.APP.bd_setFrame installed=0 reason=selector absent");
    }

    // 中继/入口 2
    C3Install(mfCtrl, @"p_refreshUIWithFetchingCallChatUsers:", NO, @"v@:B", (IMP)c3_relay, (IMP *)&gC3_relay, @"C3.RELAY");
    C3Install(mfCtrl, @"subViewRefreshHeaderController:isFirstLoadData:", NO, @"v@:@B", (IMP)c3_subViewRefresh, (IMP *)&gC3_subView, @"C3.ENTRY.subViewRefresh");

    // 写入行 1
    C3Install(topFix, @"refreshUI", NO, @"v@:", (IMP)c3_refreshUI, (IMP *)&gC3_refreshUI, @"C3.WRITE.refreshUI");

    // 页面标记 2（不进 hook 计数）
    C3Install(bvc, @"viewDidAppear:", NO, @"v@:B", (IMP)c3_viewDidAppear, (IMP *)&gC3_appear, @"C3.PAGE.viewDidAppear");
    C3Install(bvc, @"viewDidDisappear:", NO, @"v@:B", (IMP)c3_viewDidDisappear, (IMP *)&gC3_disappear, @"C3.PAGE.viewDidDisappear");

    // 心跳 5s
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [NSTimer scheduledTimerWithTimeInterval:5.0 repeats:YES block:^(NSTimer *t) { C3Heartbeat(); C3PageTransitionCheck(); }];
    });

    BHLog(@"[BHProbeC3] probe install end build=074R28C3 hooks=10 writeRows=1 markers=2 heartbeat=5s");
}