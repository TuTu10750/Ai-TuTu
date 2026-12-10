//
//  BHProbeBundle.m — PROBE-BUNDLE 新增探针（A9/A10/B4/C4/D1/D2）
//  PROBE-FIX-20261210：安装编码比对修正（归一化整串 + 返回类型首字符；删除错误的“冒号+2”参数核），
//  父类方法一律“父类安装 + 类名过滤”，只记目标任务类实例。
//
#import "BHProbeBundle.h"
#import <objc/runtime.h>
#import <objc/message.h>

extern void BHLog(NSString *fmt, ...);

static NSString *BHPBNorm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static BOOL BHPBDefinesSelf(Class cls, SEL sel) {
    if (!cls) return NO;
    unsigned int n = 0;
    Method *list = class_copyMethodList(cls, &n);
    BOOL found = NO;
    for (unsigned int i = 0; i < n; i++) if (method_getName(list[i]) == sel) { found = YES; break; }
    if (list) free(list);
    return found;
}

static BOOL BHPBEncOK(Method m, NSString *expect, const char **encOut) {
    if (!m) return NO;
    const char *enc = method_getTypeEncoding(m);
    if (encOut) *encOut = enc;
    NSString *norm = BHPBNorm(enc);
    NSString *expectNorm = BHPBNorm([expect UTF8String]);   // F1-3：expect 同样归一化
    if (!norm || !expectNorm || ![norm isEqualToString:expectNorm]) return NO;
    char *rt = method_copyReturnType(m);
    if (!rt) return NO;
    BOOL ok = (rt[0] == [expect characterAtIndex:0]);
    free(rt);
    return ok;
}

// 普通安装（必须 definesSelf）
static void BHPBInstallOne(Class cls, NSString *selName, BOOL classMethod, NSString *expect,
                           IMP imp, IMP *origOut, NSString *label) {
    if (!cls) { BHLog(@"[BHProbeBundle] probe %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Class owner = classMethod ? object_getClass((id)cls) : cls;
    if (!BHPBDefinesSelf(owner, sel)) { BHLog(@"[BHProbeBundle] probe %@ installed=0 reason=not defined by self", label); return; }
    Method m = classMethod ? class_getClassMethod(cls, sel) : class_getInstanceMethod(cls, sel);
    const char *enc = NULL;
    if (!BHPBEncOK(m, expect, &enc)) {
        BHLog(@"[BHProbeBundle] probe %@ installed=0 reason=expected=%@ actual=%@", label, expect,
              (enc ? @(enc) : @"(null)"));
        return;
    }
    IMP cur = method_getImplementation(m);
    if (cur == imp) { BHLog(@"[BHProbeBundle] probe %@ installed=1 enc=%s (already)", label, enc); return; }
    if (origOut && *origOut == NULL) *origOut = cur;
    method_setImplementation(m, imp);
    BHLog(@"[BHProbeBundle] probe %@ installed=1 enc=%s", label, enc);
}

// 父类/定义类安装 + 类名过滤（只记 targetCls 实例；targetCls=nil 表示不限）
static void BHPBInstallFiltered(Class lookupCls, NSString *selName, NSString *expect,
                                IMP imp, IMP *origOut, NSString *label, NSString *targetName) {
    if (!lookupCls) { BHLog(@"[BHProbeBundle] probe %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(lookupCls, sel);
    const char *enc = NULL;
    if (!BHPBEncOK(m, expect, &enc)) {
        BHLog(@"[BHProbeBundle] probe %@ installed=0 reason=expected=%@ actual=%@", label, expect,
              (enc ? @(enc) : @"(null)"));
        return;
    }
    IMP cur = method_getImplementation(m);
    if (cur == imp) { BHLog(@"[BHProbeBundle] probe %@ installed=1 enc=%s (already, filtered %@)", label, enc, targetName ?: @"-"); return; }
    if (origOut && *origOut == NULL) *origOut = cur;
    method_setImplementation(m, imp);
    BHLog(@"[BHProbeBundle] probe %@ installed=1 enc=%s (filtered %@)", label, enc, targetName ?: @"-");
}

#pragma mark - A9：U-2 候选方法只读

#define BHPB_D_PROBE(NAME, METHOD) \
static double (*gA9_##NAME)(id, SEL) = NULL; \
static double a9_##NAME(id self, SEL _cmd) { \
    double r = gA9_##NAME ? gA9_##NAME(self, _cmd) : -1.0; \
    @try { \
        NSArray<NSString *> *sym = [NSThread callStackSymbols]; \
        NSString *c0 = sym.count > 1 ? sym[1] : @"(none)"; \
        NSString *c1 = sym.count > 2 ? sym[2] : @"(none)"; \
        NSString *c2 = sym.count > 3 ? sym[3] : @"(none)"; \
        BHLog(@"[BHProbeBundle] probe A9 " METHOD " ret=%.1f caller0=%@ caller1=%@ caller2=%@", r, c0, c1, c2); \
    } @catch (__unused NSException *e) {} \
    return r; \
}

// B1（REV23）：p_totalHeight 返回值 + 同刻采样 switchTopHeight / p_footerHeight / p_topHeight（只读）
static double (*gA9_totalHeight)(id, SEL) = NULL;
static double a9_totalHeight(id self, SEL _cmd) {
    double r = gA9_totalHeight ? gA9_totalHeight(self, _cmd) : -1.0;
    @try {
        double st = -1.0, fh = -1.0, th = -1.0;
        SEL s1 = NSSelectorFromString(@"switchTopHeight");
        SEL s2 = NSSelectorFromString(@"p_footerHeight");
        SEL s3 = NSSelectorFromString(@"p_topHeight");
        if ([self respondsToSelector:s1]) st = ((double (*)(id, SEL))objc_msgSend)(self, s1);
        if ([self respondsToSelector:s2]) fh = ((double (*)(id, SEL))objc_msgSend)(self, s2);
        if ([self respondsToSelector:s3]) th = ((double (*)(id, SEL))objc_msgSend)(self, s3);
        // 缺失 getter 记 -1.0（%.1f 哨兵；= -1.0 表示该 getter 不存在/不可调用）
        BHLog(@"[BHProbeBundle] probe A9 p_totalHeight ret=%.1f switchTop=%.1f footer=%.1f top=%.1f sum=%.1f match=%d",
              r, st, fh, th, st + fh + th,
              (fabs(r - (st + fh + th)) < 0.01) ? 1 : 0);
    } @catch (__unused NSException *e) {}
    return r;
}
BHPB_D_PROBE(switchTopHeight, "switchTopHeight")
BHPB_D_PROBE(footerH, "p_footerHeight")

static double (*gA9_HeaderH)(id, SEL, UITableView *, NSInteger) = NULL;
static double a9_hfHeader(id self, SEL _cmd, UITableView *tv, NSInteger sec) {
    double r = gA9_HeaderH ? gA9_HeaderH(self, _cmd, tv, sec) : -1.0;
    @try {
        if ([self isKindOfClass:NSClassFromString(@"BDNearbyTopFixView")])
            BHLog(@"[BHProbeBundle] probe A9 heightForHeader sec=%ld ret=%.1f", (long)sec, r);
    } @catch (__unused NSException *e) {}
    return r;
}
static double (*gA9_FooterH)(id, SEL, UITableView *, NSInteger) = NULL;
static double a9_hfFooter(id self, SEL _cmd, UITableView *tv, NSInteger sec) {
    double r = gA9_FooterH ? gA9_FooterH(self, _cmd, tv, sec) : -1.0;
    @try {
        if ([self isKindOfClass:NSClassFromString(@"BDNearbyTopFixView")])
            BHLog(@"[BHProbeBundle] probe A9 heightForFooter sec=%ld ret=%.1f", (long)sec, r);
    } @catch (__unused NSException *e) {}
    return r;
}

#pragma mark - A10

static NSInteger (*gA10_RowForData)(id, SEL, id) = NULL;
static NSInteger a10_rowForData(id self, SEL _cmd, id data) {
    NSInteger r = gA10_RowForData ? gA10_RowForData(self, _cmd, data) : -1;
    @try { BHLog(@"[BHProbeBundle] probe A10 rowForData ret=%ld dataCls=%@", (long)r, data ? NSStringFromClass([data class]) : @"nil"); } @catch (__unused NSException *e) {}
    return r;
}

#pragma mark - B4

static BOOL BHPBIsB4Class(id obj) {
    NSString *cn = NSStringFromClass([obj class]);
    return [cn isEqualToString:@"BDNearbyScrollView"] || [cn isEqualToString:@"BDDynamicADTopView"] || [cn isEqualToString:@"BDNewPartSliderView"];
}

static id (*gB4_Coder)(id, SEL, NSCoder *) = NULL;
static id b4_initWithCoder(id self, SEL _cmd, NSCoder *coder) {
    id r = gB4_Coder ? gB4_Coder(self, _cmd, coder) : nil;
    @try { if (BHPBIsB4Class(self)) BHLog(@"[BHProbeBundle] probe nibInit cls=%@ called=1", NSStringFromClass([self class])); } @catch (__unused NSException *e) {}
    return r;
}


#pragma mark - B3：刷新事件只读探针

static void (*gRefreshBegin)(id, SEL) = NULL;
static void b3_beginRefreshing(id self, SEL _cmd) {
    if (gRefreshBegin) gRefreshBegin(self, _cmd);
    @try { BHLog(@"[BHProbeBundle] refresh event=1 cls=%@", NSStringFromClass([self class])); } @catch (__unused NSException *e) {}
}

#pragma mark - D1

static id (*gD1_CellForRow)(id, SEL, UITableView *, NSIndexPath *) = NULL;
static id d1_cellForRow(id self, SEL _cmd, UITableView *tv, NSIndexPath *ip) {
    id cell = gD1_CellForRow ? gD1_CellForRow(self, _cmd, tv, ip) : nil;
    @try {
        NSString *kind = @"nil";
        if (cell) {
            NSArray *kindKeys = @[@"sessionModel", @"model", @"data", @"session", @"dataModel"];
            for (NSString *kk in kindKeys) {
                @try {
                    id m = [cell valueForKey:kk];
                    if (m && ![m isKindOfClass:[NSNull class]]) {
                        kind = [NSString stringWithFormat:@"%@:%@", kk, NSStringFromClass([m class])];
                        break;
                    }
                } @catch (__unused NSException *e) {}
            }
        }
        BHLog(@"[BHProbeBundle] probe sessionRow cls=%@ kind=%@ sec=%ld row=%ld",
              cell ? NSStringFromClass([cell class]) : @"nil", kind,
              (long)(ip ? ip.section : -1), (long)(ip ? ip.row : -1));
    } @catch (__unused NSException *e) {}
    return cell;
}

#pragma mark - 安装

void BHProbeBundleInstall(void) {
    Class topFix = NSClassFromString(@"BDNearbyTopFixView");
    BHLog(@"[BHProbeBundle] bundle install begin topFix=%@", topFix ? @"ok" : @"absent");

    BHPBInstallOne(topFix, @"p_totalHeight", NO, @"d@:", (IMP)a9_totalHeight, (IMP *)&gA9_totalHeight, @"A9.p_totalHeight");
    BHPBInstallOne(topFix, @"switchTopHeight", NO, @"d@:", (IMP)a9_switchTopHeight, (IMP *)&gA9_switchTopHeight, @"A9.switchTopHeight");
    BHPBInstallOne(topFix, @"p_footerHeight", NO, @"d@:", (IMP)a9_footerH, (IMP *)&gA9_footerH, @"A9.p_footerHeight");
    BHPBInstallFiltered(topFix, @"tableView:heightForHeaderInSection:", @"d@:@q", (IMP)a9_hfHeader, (IMP *)&gA9_HeaderH, @"A9.heightForHeader", @"BDNearbyTopFixView");
    BHPBInstallFiltered(topFix, @"tableView:heightForFooterInSection:", @"d@:@q", (IMP)a9_hfFooter, (IMP *)&gA9_FooterH, @"A9.heightForFooter", @"BDNearbyTopFixView");

    BHPBInstallOne(topFix, @"p_rowForData:", NO, @"q@:@", (IMP)a10_rowForData, (IMP *)&gA10_RowForData, @"A10.p_rowForData");
    BOOL present = NO;
    @try { present = [topFix instancesRespondToSelector:NSSelectorFromString(@"nearbySceneMatchingModelArray")]; } @catch (__unused NSException *e) {}
    BHLog(@"[BHProbeBundle] probe A10 modelArrayGetter present=%d (BDNearbyTopFixView -> nearbySceneMatchingModelArray, 076 L23213)", present ? 1 : 0);

    // B4：initWithCoder: 定义在父类，父类安装 + 类名过滤
    BHPBInstallFiltered(topFix ? topFix : NSClassFromString(@"UIView"), @"initWithCoder:", @"@@:@", (IMP)b4_initWithCoder, (IMP *)&gB4_Coder, @"B4.initWithCoder(all)", @"BDNearbyScrollView|BDDynamicADTopView|BDNewPartSliderView");

    // B3：MJRefreshComponent beginRefreshing（下拉刷新统一入口，只记数）
    Class mj = NSClassFromString(@"MJRefreshComponent");
    BHPBInstallOne(mj, @"beginRefreshing", NO, @"v@:", (IMP)b3_beginRefreshing, (IMP *)&gRefreshBegin, @"B3.beginRefreshing");

    Class svc = NSClassFromString(@"BDSessionViewController");
    BHPBInstallOne(svc, @"tableView:cellForRowAtIndexPath:", NO, @"@@:@@", (IMP)d1_cellForRow, (IMP *)&gD1_CellForRow, @"D1.BDSessionViewController.cellForRow");

    @try {
        NSArray *keys = @[@"BHSwitch_no_splash", @"BHSwitch_no_nearby_ad", @"BHSwitch_no_dating_banner", @"BHSwitch_no_carousel", @"BHSwitch_no_nearby_list_ad", @"BHSwitch_no_visitor_ad", @"BHSwitch_clean_tabbar", @"BHSwitch_no_mine_vip", @"BHSwitch_no_mine_service", @"BHSwitch_no_call_module", @"BHSwitch_no_session_call_card", @"BHSwitch_no_chat_heart", @"BHSwitch_no_official_acct"];
        for (NSString *k in keys) {
            id v = [[NSUserDefaults standardUserDefaults] objectForKey:k];
            BHLog(@"[BHProbeBundle] probe switchState key=%@ on=%d", k, v ? ([v boolValue] ? 1 : 0) : 0);
        }
    } @catch (__unused NSException *e) {}
    BHLog(@"[BHProbeBundle] probe heartProbe missing=1 (076 表无聊天窗口爱心按钮响应方法，按任务书记 missing 并停下该条)");

    BHLog(@"[BHProbeBundle] bundle install end");
}
