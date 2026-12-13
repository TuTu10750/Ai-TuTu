//
//  BHProbeRev27P1B.m — REV27-P1-B 定点只读补证（build 074R27P1B）
//
//  设计要点（对应任务书 §3.1 / §5.1 / §11「同刻成组」）：
//  * 同一次 p_totalHeight 调用内，用栈上线程局部标记把三个输入的**一次**返回值各捕获一次，
//    组装成一条 PROD-GROUP 行：self + ts + ret + top + footer + statusBar + 三项算术核对。
//    不把不同调用、不同对象的数据拼成公式（输入捕获只在本调用作用域内有效）。
//  * 三个输入 getter（p_topHeight / p_footerHeight / +bd_statusBar_H）在**无活跃调用作用域**时
//    只打一行轻量行（不入组），用于观察独立调用次数。
//  * refreshUI 写值：读 _switchTopHeight（ivar offset 运行期取，不写死 #0x57c/#0x580 归属），
//    只确认「写后值 == p_topHeight() 返回值」，不追「第一次写 101 的原因」。
//  * 6 条待证实边：每条边由「目标方法入口 stamp + 推进到下一观察点」证明运行时真的走到；
//    全程不改参数、不改返回、不阻断。
//  * 一次性 printf 风格日志，全部走 BHLog；不改任何宿主/插件方法行为。
//
#import "BHProbeRev27P1B.h"

// REV28A1F1：P1-B 旧探针整体停用（hook 不再安装），由 BHProbeRev28F1 独立安装入口代替。
#if 0  // REV28A1F1
#import <objc/runtime.h>
#import <objc/message.h>
#import <string.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

#pragma mark - 基础工具

static BOOL gP1BInProbe = NO;   // 探针自身读值抑制（避免自己调用被记成宿主调用）

static NSString *P1BCls(id o) { return o ? NSStringFromClass([o class]) : @"nil"; }

static double P1BD(id o, NSString *name) {
    if (!o) return -1.0;
    SEL s = NSSelectorFromString(name);
    if (![o respondsToSelector:s]) return -1.0;
    @try { return ((double (*)(id, SEL))objc_msgSend)(o, s); } @catch (__unused NSException *e) { return -1.0; }
}

static double P1BIvarD(id o, const char *name, BOOL *ok) {
    if (ok) *ok = NO;
    if (!o) return -1.0;
    Ivar iv = class_getInstanceVariable([o class], name);
    if (!iv) return -1.0;
    const char *t = ivar_getTypeEncoding(iv);
    ptrdiff_t off = ivar_getOffset(iv);
    const char *base = (const char *)(__bridge const void *)o;
    if (!t || t[0] != 'd' || !base) return -1.0;
    double v = 0; memcpy(&v, base + off, sizeof(v));
    if (ok) *ok = YES;
    return v;
}

static NSString *P1BNum(double v) {
    return (v < -0.5) ? @"-1.0(sentinel)" : [NSString stringWithFormat:@"%.3f", v];
}

// 调用栈限流（同站点 250ms 内只打一次）
static BOOL P1BAllowStack(NSString *site) {
    static NSMutableDictionary<NSString *, NSNumber *> *last = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ last = [NSMutableDictionary dictionary]; });
    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
    NSNumber *prev = last[site];
    if (prev && now - prev.doubleValue < 0.25) return NO;
    last[site] = @(now);
    return YES;
}

static NSString *P1BFrame(int idx) {
    @try {
        NSArray<NSString *> *sym = [NSThread callStackSymbols];
        if ((NSInteger)sym.count <= idx) return @"(none)";
        NSString *s = [sym[idx] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        while ([s rangeOfString:@"  "].location != NSNotFound) s = [s stringByReplacingOccurrencesOfString:@"  " withString:@" "];
        if (s.length > 100) s = [s substringToIndex:100];
        return s;
    } @catch (__unused NSException *e) { return @"(none)"; }
}

#pragma mark - 同刻成组上下文（线程局部）

typedef struct {
    BOOL active;        // 当前有 p_totalHeight 调用在进行
    id    self;         // TopFix 对象
    double top;         // p_topHeight 在一次调用内第一次读到的值
    double footer;      // p_footerHeight 同上
    double statusBar;   // +[BDUIDefine bd_statusBar_H] 同上
    int    topHits;
    int    footerHits;
    int    sbHits;
} P1BGroup;

static P1BGroup gP1BGrp = { NO, nil, -1.0, -1.0, -1.0, 0, 0, 0 };
static NSInteger gP1BCounter = 0;

static void P1BGrpReset(void) {
    gP1BGrp.active = NO;
    gP1BGrp.self = nil;
    gP1BGrp.top = -1.0; gP1BGrp.footer = -1.0; gP1BGrp.statusBar = -1.0;
    gP1BGrp.topHits = 0; gP1BGrp.footerHits = 0; gP1BGrp.sbHits = 0;
}

#pragma mark - H-PROD：p_totalHeight 成组

static double (*gP1B_pTotal)(id, SEL) = NULL;
static double (*gP1B_pTop)(id, SEL) = NULL;
static double (*gP1B_pFooter)(id, SEL) = NULL;
static void   *gP1B_bdStatusBar = NULL;   // 类方法 IMP（无法做 orig 槽时只记录，不改）
static Class   gP1B_defineCls = Nil;

// （原实现指针由 gP1B_bdStatusBar 直接承载）

static double p1b_pTotalHeight(id self, SEL _cmd) {
    if (gP1BInProbe) return gP1B_pTotal ? gP1B_pTotal(self, _cmd) : -1.0;
    if (gP1BGrp.active) {                      // 重入（嵌套调用）：原样转发，不覆盖外层组
        return gP1B_pTotal ? gP1B_pTotal(self, _cmd) : -1.0;
    }
    P1BGrpReset();
    gP1BGrp.active = YES;
    gP1BGrp.self = self;
    gP1BCounter++;
    NSInteger seq = gP1BCounter;
    @try {
        BHLog(@"[BHProbeP1B] probe PROD entry p_totalHeight seq=%ld obj=%p state=%s",
              (long)seq, (__bridge void *)self,
              (self ? [P1BCls(self) UTF8String] : "(nil)"));
    } @catch (__unused NSException *e) {}
    double r = gP1B_pTotal ? gP1B_pTotal(self, _cmd) : -1.0;
    @try {
        NSInteger topHits = gP1BGrp.topHits, fHits = gP1BGrp.footerHits, sbHits = gP1BGrp.sbHits;
        double top = gP1BGrp.top, footer = gP1BGrp.footer, sb = gP1BGrp.statusBar;
        double formula = -1.0;
        if (top >= 0.0 && footer >= 0.0 && sb >= 0.0) formula = top + footer + sb + 50.0;
        int ok = (formula >= 0.0 && fabs(r - formula) < 0.001) ? 1 : 0;
        // 三式核对（§5.1）：注意这三式是“口径核对”，不是修法
        double d1 = (r >= 0.0 && top >= 0.0 && footer >= 0.0) ? (r - (top + footer + 50.0)) : -9999.0;   // 期望 = statusBar
        double d2 = -9999.0, d3 = -9999.0;
        double sw = P1BD(self, @"switchTopHeight");   // 只读，候选口径
        if (r >= 0.0 && top >= 0.0 && footer >= 0.0 && sw >= 0.0) d2 = r - (top + footer + sw);          // 旧口径
        if (r >= 0.0 && top >= 0.0 && footer >= 0.0 && sb >= 0.0) d3 = r - (top + footer + sb + 50.0);   // 新口径
        BHLog(@"[BHProbeP1B] probe PROD-GROUP seq=%ld obj=%p ret=%.3f top=%s footer=%s statusBar=%s topHits=%ld fHits=%ld sbHits=%ld formula=%.3f match=%d d1_retMinusTF50=%s d2_old=%s d3_new=%s switchTop=%s",
              (long)seq, (__bridge void *)self, r, P1BNum(top).UTF8String, P1BNum(footer).UTF8String, P1BNum(sb).UTF8String,
              (long)topHits, (long)fHits, (long)sbHits, formula, ok,
              (d1 < -999.0 ? @"n/a" : [NSString stringWithFormat:@"%.3f", d1]).UTF8String,
              (d2 < -999.0 ? @"n/a" : [NSString stringWithFormat:@"%.3f", d2]).UTF8String,
              (d3 < -999.0 ? @"n/a" : [NSString stringWithFormat:@"%.3f", d3]).UTF8String,
              P1BNum(sw).UTF8String);
        if (P1BAllowStack(@"P1B.PROD")) {
            BHLog(@"[BHProbeP1B] probe PROD stack seq=%ld f1=%@ f2=%@ f3=%@", (long)seq, P1BFrame(1), P1BFrame(2), P1BFrame(3));
        }
    } @catch (__unused NSException *e) {}
    P1BGrpReset();
    return r;
}

// p_topHeight：调用作用域内捕获一次（只记第一笔，防止自身多次被读造成覆盖）
static double p1b_pTopHeight(id self, SEL _cmd) {
    if (gP1BInProbe) return gP1B_pTop ? gP1B_pTop(self, _cmd) : -1.0;
    BOOL capture = (gP1BGrp.active && gP1BGrp.self == self);
    if (!capture) {
        gP1BInProbe = YES;
        @try { BHLog(@"[BHProbeP1B] probe IN-PROD entry p_topHeight obj=%p (no active group)", (__bridge void *)self); } @catch (__unused NSException *e) {}
        gP1BInProbe = NO;
    }
    double r = gP1B_pTop ? gP1B_pTop(self, _cmd) : -1.0;
    if (capture) {
        gP1BGrp.topHits++;
        if (gP1BGrp.topHits == 1) {
            gP1BGrp.top = r;
            @try { BHLog(@"[BHProbeP1B] probe IN-PROD p_topHeight ret=%.3f (captured, group self=%p)", r, (__bridge void *)self); } @catch (__unused NSException *e) {}
        }
    }
    return r;
}

static double p1b_pFooterHeight(id self, SEL _cmd) {
    if (gP1BInProbe) return gP1B_pFooter ? gP1B_pFooter(self, _cmd) : -1.0;
    BOOL capture = (gP1BGrp.active && gP1BGrp.self == self);
    if (!capture) {
        gP1BInProbe = YES;
        @try { BHLog(@"[BHProbeP1B] probe IN-PROD entry p_footerHeight obj=%p (no active group)", (__bridge void *)self); } @catch (__unused NSException *e) {}
        gP1BInProbe = NO;
    }
    double r = gP1B_pFooter ? gP1B_pFooter(self, _cmd) : -1.0;
    if (capture) {
        gP1BGrp.footerHits++;
        if (gP1BGrp.footerHits == 1) {
            gP1BGrp.footer = r;
            @try { BHLog(@"[BHProbeP1B] probe IN-PROD p_footerHeight ret=%.3f (captured)", r); } @catch (__unused NSException *e) {}
        }
    }
    return r;
}

// +[BDUIDefine bd_statusBar_H]：类方法，捕获一次
static double p1b_statusBar_H(id self, SEL _cmd) {
    if (gP1BInProbe) return gP1B_bdStatusBar ? ((double (*)(id, SEL))gP1B_bdStatusBar)(self, _cmd) : -1.0;
    double r = gP1B_bdStatusBar ? ((double (*)(id, SEL))gP1B_bdStatusBar)(self, _cmd) : -1.0;
    if (gP1BGrp.active) {
        gP1BGrp.sbHits++;
        if (gP1BGrp.sbHits == 1) {
            gP1BGrp.statusBar = r;
            @try {
                BHLog(@"[BHProbeP1B] probe IN-PROD bd_statusBar_H ret=%.3f (captured) caller0=%@", r, P1BFrame(1));
            } @catch (__unused NSException *e) {}
        }
    } else {
        @try { BHLog(@"[BHProbeP1B] probe SB entry bd_statusBar_H obj=%p ret=%.3f caller0=%@", (__bridge void *)self, r, P1BFrame(1)); } @catch (__unused NSException *e) {}
    }
    return r;
}

#pragma mark - refreshUI 写值确认（只读 _switchTopHeight，不追第一次写 101）

static void (*gP1B_refreshUI)(id, SEL) = NULL;
static BOOL gP1B_hasSwitchIvar = NO;

static void p1b_refreshUI(id self, SEL _cmd) {
    if (gP1BInProbe) { if (gP1B_refreshUI) gP1B_refreshUI(self, _cmd); return; }
    gP1BInProbe = YES;
    BOOL ok1 = NO; double before = P1BIvarD(self, "_switchTopHeight", &ok1);
    BHLog(@"[BHProbeP1B] probe W entry refreshUI obj=%p switchTopHeightBefore=%s", (__bridge void *)self,
          ok1 ? P1BNum(before).UTF8String : "unreadable");
    gP1BInProbe = NO;
    if (gP1B_refreshUI) gP1B_refreshUI(self, _cmd);
    @try {
        BOOL ok2 = NO; double after = P1BIvarD(self, "_switchTopHeight", &ok2);
        double top = P1BD(self, @"p_topHeight");
        BHLog(@"[BHProbeP1B] probe W refreshUIWrite obj=%p before=%s after=%s changed=%d topNow=%.3f writeMatchesTop=%d caller0=%@",
              (__bridge void *)self,
              ok1 ? P1BNum(before).UTF8String : "unreadable",
              ok2 ? P1BNum(after).UTF8String : "unreadable",
              (ok1 && ok2 && fabs(after - before) > 0.001) ? 1 : 0,
              top,
              (ok2 && top >= 0.0 && fabs(after - top) < 0.001) ? 1 : 0,
              P1BFrame(1));
    } @catch (__unused NSException *e) {}
}

#pragma mark - 6 条待证实调用边（运行时证据）

// P-B 边 1：addFirstPageData: -> p_requestCallChatUsersWithMomentStatus:
static void P1BStamp(NSString *edge, NSString *stage, id obj) {
    @try {
        BHLog(@"[BHProbeP1B] probe EDGE %@ stage=%@ obj=%p cls=%@ f1=%@ f2=%@",
              edge, stage, (__bridge void *)obj, P1BCls(obj), P1BFrame(1), P1BFrame(2));
    } @catch (__unused NSException *e) {}
}

static id (*gP1B_addFirstPageData)(id, SEL, id) = NULL;
static id p1b_addFirstPageData(id self, SEL _cmd, id page) {
    P1BStamp(@"PB1", @"addFirstPageData.enter", self);
    id r = gP1B_addFirstPageData ? gP1B_addFirstPageData(self, _cmd, page) : nil;
    P1BStamp(@"PB1", @"addFirstPageData.exit", self);
    return r;
}

static void (*gP1B_requestCallChatUsers)(id, SEL, id) = NULL;
static void p1b_requestCallChatUsers(id self, SEL _cmd, id status) {
    P1BStamp(@"PB1", @"p_requestCallChatUsersWithMomentStatus.enter", self);
    if (gP1B_requestCallChatUsers) gP1B_requestCallChatUsers(self, _cmd, status);
    P1BStamp(@"PB1", @"p_requestCallChatUsersWithMomentStatus.exit", self);
}

// P-B 边 2：fetchDataWithPage:... -> addFirstPageData:（block 回调）
static void (*gP1B_fetchDataWithPage)(id, SEL, long long, unsigned long long, id, id, id, id, id) = NULL;
static void p1b_fetchDataWithPage(id self, SEL _cmd, long long page, unsigned long long pageSize, id role, id rankBy,
                                  id from, id success, id failed) {
    P1BStamp(@"PB2", @"fetchDataWithPage.enter", self);
    if (gP1B_fetchDataWithPage) gP1B_fetchDataWithPage(self, _cmd, page, pageSize, role, rankBy, from, success, failed);
    P1BStamp(@"PB2", @"fetchDataWithPage.exit", self);
}

// T-B 边 3：fetchSceneMatchingWithCompletionHandler: -> checkAndRequestToFetchSceneMatching
static void (*gP1B_fetchSceneMatching)(id, SEL, id) = NULL;
static void p1b_fetchSceneMatching(id self, SEL _cmd, id block) {
    P1BStamp(@"TB3", @"fetchSceneMatchingWithCompletionHandler.enter", self);
    if (gP1B_fetchSceneMatching) gP1B_fetchSceneMatching(self, _cmd, block);
    P1BStamp(@"TB3", @"fetchSceneMatchingWithCompletionHandler.exit", self);
}

static void (*gP1B_checkAndRequest)(id, SEL) = NULL;
static void p1b_checkAndRequest(id self, SEL _cmd) {
    P1BStamp(@"TB3/TB5/TC6", @"checkAndRequestToFetchSceneMatching.enter", self);
    if (gP1B_checkAndRequest) gP1B_checkAndRequest(self, _cmd);
    P1BStamp(@"TB3/TB5/TC6", @"checkAndRequestToFetchSceneMatching.exit", self);
}

// T-B 边 4：requestDidSucceedWithRequest: -> fetchSceneMatchingWithCompletionHandler:
static void (*gP1B_requestDidSucceed)(id, SEL, id) = NULL;
static void p1b_requestDidSucceed(id self, SEL _cmd, id req) {
    P1BStamp(@"TB4", @"requestDidSucceedWithRequest.enter", self);
    if (gP1B_requestDidSucceed) gP1B_requestDidSucceed(self, _cmd, req);
    P1BStamp(@"TB4", @"requestDidSucceedWithRequest.exit", self);
}

// T-B 边 5 / T-C 边 6：checkAndRequest / subViewRefreshHeader -> p_fixTopHeaderOfSubTabs
static void (*gP1B_fixTopHeader)(id, SEL) = NULL;
static void p1b_fixTopHeader(id self, SEL _cmd) {
    P1BStamp(@"TB5/TC6", @"p_fixTopHeaderOfSubTabs.enter", self);
    if (gP1B_fixTopHeader) gP1B_fixTopHeader(self, _cmd);
    P1BStamp(@"TB5/TC6", @"p_fixTopHeaderOfSubTabs.exit", self);
}

static void (*gP1B_subViewRefreshHeader)(id, SEL, id, BOOL) = NULL;
static void p1b_subViewRefreshHeader(id self, SEL _cmd, id ctrl, BOOL first) {
    P1BStamp(@"TC6", @"subViewRefreshHeaderController.isFirstLoadData.enter", self);
    if (gP1B_subViewRefreshHeader) gP1B_subViewRefreshHeader(self, _cmd, ctrl, first);
    P1BStamp(@"TC6", @"subViewRefreshHeaderController.isFirstLoadData.exit", self);
}

// 中继方法（两条边共用同一条运行时证据，只记一次中继）
static void (*gP1B_refreshUIWithFetching)(id, SEL, BOOL) = NULL;
static void p1b_refreshUIWithFetching(id self, SEL _cmd, BOOL flag) {
    P1BStamp(@"RELAY", @"p_refreshUIWithFetchingCallChatUsers.enter", self);
    if (gP1B_refreshUIWithFetching) gP1B_refreshUIWithFetching(self, _cmd, flag);
    P1BStamp(@"RELAY", @"p_refreshUIWithFetchingCallChatUsers.exit", self);
}

#pragma mark - 安装（编码归一化 + 模拟复算）

static NSString *P1BNorm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static void P1BInstall(Class lookup, NSString *selName, BOOL classMethod, NSString *expect,
                       IMP imp, IMP *origOut, NSString *label) {
    SEL sel = NSSelectorFromString(selName);
    Method m = lookup ? (classMethod ? class_getClassMethod(lookup, sel) : class_getInstanceMethod(lookup, sel)) : NULL;
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = P1BNorm(enc), *ne = P1BNorm([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!m) {
        BHLog(@"[BHProbeP1B] install %@ installed=0 reason=selector absent (%@)", label, selName);
        return;
    }
    if (!sim) {
        BHLog(@"[BHProbeP1B] install %@ installed=0 reason=expected=%@ actual=%@ sim_match=0", label, expect,
              enc ? @(enc) : @"(null)");
        return;
    }
    IMP cur = method_getImplementation(m);
    if (cur == imp) {
        BHLog(@"[BHProbeP1B] install %@ installed=1 enc=%s (already)", label, enc);
        return;
    }
    if (origOut && *origOut == NULL) *origOut = cur;
    method_setImplementation(m, imp);
    BHLog(@"[BHProbeP1B] install %@ expect=%@ actual=%s sim_match=1 installed=1 owner=%@", label, expect, enc,
          NSStringFromClass(lookup));
}

static void BHProbeR28A1InstallAppChain(void);

void BHProbeRev27P1BInstall(void) {
    Class topFix = NSClassFromString(@"BDNearbyTopFixView");
    Class uiDefine = NSClassFromString(@"BDUIDefine");
    Class callMgr = NSClassFromString(@"BDCallForChatManager");
    Class chatReq = NSClassFromString(@"BDCallForChatUsersRequest");
    Class mgr = NSClassFromString(@"BDNearybyMakeFriendsManager");
    Class netAgent = NSClassFromString(@"BDNetworkAgent");
    Class mfCtrl = NSClassFromString(@"BDNearbyMakeFriendsController");
    BHLog(@"[BHProbeP1B] probe install begin P1B-INACTIVE topFix=%@ uiDefine=%@ callMgr=%@ chatReq=%@ mgr=%@ netAgent=%@ mfCtrl=%@",
          topFix ? @"ok" : @"absent", uiDefine ? @"ok" : @"absent", callMgr ? @"ok" : @"absent", chatReq ? @"ok" : @"absent",
          mgr ? @"ok" : @"absent", netAgent ? @"ok" : @"absent", mfCtrl ? @"ok" : @"absent");
    if (!topFix) { BHLog(@"[BHProbeP1B] install aborted: BDNearbyTopFixView absent"); return; }

    // ivar 表事实（只读）：不写死 #0x57c/#0x580 归属，只打印真实 offset
    @try {
        Ivar iv1 = class_getInstanceVariable(topFix, "_totalHeight");
        Ivar iv2 = class_getInstanceVariable(topFix, "_switchTopHeight");
        gP1B_hasSwitchIvar = (iv2 != NULL);
        BHLog(@"[BHProbeP1B] probe IVARS _totalHeight present=%d type=%s offset=%d ; _switchTopHeight present=%d type=%s offset=%d",
              iv1 ? 1 : 0, iv1 ? ivar_getTypeEncoding(iv1) : "(none)", iv1 ? (int)ivar_getOffset(iv1) : -1,
              iv2 ? 1 : 0, iv2 ? ivar_getTypeEncoding(iv2) : "(none)", iv2 ? (int)ivar_getOffset(iv2) : -1);
    } @catch (__unused NSException *e) {}

    // H-PROD：三个输入 getter + 主体
    P1BInstall(topFix, @"p_totalHeight", NO, @"d@:", (IMP)p1b_pTotalHeight, (IMP *)&gP1B_pTotal, @"H-PROD.p_totalHeight");
    P1BInstall(topFix, @"p_topHeight", NO, @"d@:", (IMP)p1b_pTopHeight, (IMP *)&gP1B_pTop, @"H-PROD.p_topHeight");
    P1BInstall(topFix, @"p_footerHeight", NO, @"d@:", (IMP)p1b_pFooterHeight, (IMP *)&gP1B_pFooter, @"H-PROD.p_footerHeight");
    if (uiDefine) {
        gP1B_defineCls = uiDefine;
        P1BInstall(uiDefine, @"bd_statusBar_H", YES, @"d@:", (IMP)p1b_statusBar_H, (IMP *)&gP1B_bdStatusBar, @"H-PROD.bd_statusBar_H(BDUIDefine)");
    } else {
        BHLog(@"[BHProbeP1B] install H-PROD.bd_statusBar_H(BDUIDefine) installed=0 reason=class absent");
    }

    // refreshUI 写值
    P1BInstall(topFix, @"refreshUI", NO, @"v@:", (IMP)p1b_refreshUI, (IMP *)&gP1B_refreshUI, @"W.refreshUI");

    // 6 条边 + 中继
    P1BInstall(callMgr, @"addFirstPageData:", NO, @"v@:@", (IMP)p1b_addFirstPageData, (IMP *)&gP1B_addFirstPageData, @"EDGE.PB1.addFirstPageData");
    P1BInstall(topFix, @"p_requestCallChatUsersWithMomentStatus:", NO, @"v@:@", (IMP)p1b_requestCallChatUsers,
               (IMP *)&gP1B_requestCallChatUsers, @"EDGE.PB1.p_requestCallChatUsers");
    P1BInstall(chatReq, @"fetchDataWithPage:pageSize:role:rank_by:from:success:failed:", NO,
               @"v@:qQ@@@@@@", (IMP)p1b_fetchDataWithPage, (IMP *)&gP1B_fetchDataWithPage, @"EDGE.PB2.fetchDataWithPage");
    P1BInstall(mgr, @"fetchSceneMatchingWithCompletionHandler:", NO, @"v@:@?",
               (IMP)p1b_fetchSceneMatching, (IMP *)&gP1B_fetchSceneMatching, @"EDGE.TB3.fetchSceneMatching");
    P1BInstall(mfCtrl, @"checkAndRequestToFetchSceneMatching", NO, @"v@:", (IMP)p1b_checkAndRequest,
               (IMP *)&gP1B_checkAndRequest, @"EDGE.TB3/TB5/TC6.checkAndRequest");
    P1BInstall(netAgent, @"requestDidSucceedWithRequest:", NO, @"v@:@", (IMP)p1b_requestDidSucceed,
               (IMP *)&gP1B_requestDidSucceed, @"EDGE.TB4.requestDidSucceed");
    P1BInstall(mfCtrl, @"p_fixTopHeaderOfSubTabs", NO, @"v@:", (IMP)p1b_fixTopHeader,
               (IMP *)&gP1B_fixTopHeader, @"EDGE.TB5/TC6.p_fixTopHeader");
    P1BInstall(mfCtrl, @"subViewRefreshHeaderController:isFirstLoadData:", NO, @"v@:@B", (IMP)p1b_subViewRefreshHeader,
               (IMP *)&gP1B_subViewRefreshHeader, @"EDGE.TC6.subViewRefreshHeader");
    P1BInstall(mfCtrl, @"p_refreshUIWithFetchingCallChatUsers:", NO, @"v@:B", (IMP)p1b_refreshUIWithFetching,
               (IMP *)&gP1B_refreshUIWithFetching, @"EDGE.RELAY.p_refreshUIWithFetching");

    BHProbeR28A1InstallAppChain();
    BHLog(@"[BHProbeP1B] probe install end");
}


#pragma mark - REV28A1 应用链三步（synchronize -> setHeight: -> bd_setFrame:）

static void (*gR28_synchronize)(id, SEL, double) = NULL;
static NSInteger gR28_seq = 0;
static NSInteger gR28_chainSeq = 0;      // 当前 synchronize 周期 ID
static id      gR28_ctrl = nil;

static void r28_synchronize(id self, SEL _cmd, double h) {
    gR28_seq++;
    gR28_chainSeq = gR28_seq;
    gR28_ctrl = self;
    BHLog(@"[BHProbeR28] probe SYNC enter seq=%ld self=%p h=%.3f thread=%s", (long)gR28_seq, (__bridge void *)self, h,
          ([[NSThread currentThread] isMainThread] ? "main" : "bg"));
    if (gR28_synchronize) gR28_synchronize(self, _cmd, h);
    BHLog(@"[BHProbeR28] probe SYNC exit seq=%ld self=%p", (long)gR28_seq, (__bridge void *)self);
}

static void (*gR28_setHeight)(id, SEL, double) = NULL;
static void r28_setHeight(id self, SEL _cmd, double h) {
    NSInteger chain = gR28_chainSeq;
    int inside = (chain > 0 && gR28_ctrl != nil);
    BHLog(@"[BHProbeR28] probe SETHEIGHT enter seq=%ld recv=%p cls=%s h=%.3f insideChain=%d",
          (long)chain, (__bridge void *)self, [NSStringFromClass([self class]) UTF8String], h, inside);
    if (gR28_setHeight) gR28_setHeight(self, _cmd, h);
    BHLog(@"[BHProbeR28] probe SETHEIGHT exit seq=%ld recv=%p", (long)chain, (__bridge void *)self);
}

// （bd_setFrame: hook 按任务书 §3.1 裁决 (a) 停止安装：owner 为通用类 UIView，影响面不可控）

static void BHProbeR28A1InstallAppChain(void) {
    Class subVC = NSClassFromString(@"BDNearbyMakeFriendsSubPageController");
    Class hdr = NSClassFromString(@"BDNearbyHeaderView");
    Class uiView = NSClassFromString(@"UIView");
    Class catImg = NSClassFromString(@"UIImageView");
    // synchronize
    P1BInstall(subVC, @"synchronizeTopHeaderWithHeight:", NO, @"v@:d", (IMP)r28_synchronize, (IMP *)&gR28_synchronize, @"R28.SYNC");
    // setHeight: 装在 ImageCorner 分类所扩展的实际类（运行时看谁实现）——先按 receive 类不存在则按 UIView
    Class sbOwner = NSClassFromString(@"UIView");
    P1BInstall(sbOwner, @"setHeight:", NO, @"v@:d", (IMP)r28_setHeight, (IMP *)&gR28_setHeight, @"R28.SETHEIGHT(UIView)");
    (void)hdr; (void)catImg;
    // bd_setFrame:：通用类，装前先看 owner 与影响面（§3.1 裁决 (a)）
    if (uiView) {
        SEL s = NSSelectorFromString(@"bd_setFrame:");
        Method m = class_getInstanceMethod(uiView, s);
        BHLog(@"[BHProbeR28] probe BDSETFRAME owner_probe UIView_responds=%@ sel=%@ enc=%@ (通用类；安装后将覆盖所有 UIView 实例)",
              (m ? @"YES" : @"NO"), NSStringFromSelector(s), (m ? @(method_getTypeEncoding(m)) : @"(none)"));
    }
    BHLog(@"[BHProbeR28] probe BDSETFRAME hook-NotInstalled reason=owner is generic class UIView (owner_probe above); per task 3.1 (a) 影响面不可控 -> 未安装");
    BHLog(@"[BHProbeR28] probe appchain install done");
}
#endif  // REV28A1F1

extern void BHLog(NSString *fmt, ...);
void BHProbeRev27P1BInstall(void) {
    BHLog(@"[BHProbeP1B] probe inactive build=W109-INACTIVE(inactive) (all P1-B hooks disabled; superseded by BHProbeRev28F1)");
}
