//
//  BHProbeBundle.m — PROBE-BUNDLE-20261210 新增探针（A9/A10/B4/C4/D1/D2）
//  只读：先调 orig、原样返回；不读开关；不建 cell。
//
#import "BHProbeBundle.h"
#import <objc/runtime.h>
#import <objc/message.h>

extern void BHLog(NSString *fmt, ...);

#pragma mark - 编码核对（结构化：只剥数字与空格）

static NSString *BHProbeBNorm(const char *enc) {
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

static BOOL BHPBEncOK(Class cls, SEL sel, BOOL classMethod, NSString *expect, const char **encOut, Method *mOut) {
    Method m = classMethod ? class_getClassMethod(cls, sel) : class_getInstanceMethod(cls, sel);
    if (!m) return NO;
    const char *enc = method_getTypeEncoding(m);
    if (encOut) *encOut = enc;
    if (mOut) *mOut = m;
    NSString *norm = BHProbeBNorm(enc);
    if (!norm || ![norm isEqualToString:expect]) return NO;
    NSUInteger colons = 0;
    for (NSUInteger i = 0; i < expect.length; i++) if ([expect characterAtIndex:i] == ':') colons++;
    if (method_getNumberOfArguments(m) != colons + 2) return NO;
    char *rt = method_copyReturnType(m);
    if (!rt) return NO;
    BOOL ok = (rt[0] == [expect characterAtIndex:0]);
    free(rt);
    return ok;
}

static void BHPBInstallOne(Class cls, NSString *selName, BOOL classMethod, NSString *expect,
                           IMP imp, IMP *origOut, NSString *label) {
    if (!cls) { BHLog(@"[BHProbeBundle] probe %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Class owner = classMethod ? object_getClass((id)cls) : cls;
    if (!BHPBDefinesSelf(owner, sel)) {
        BHLog(@"[BHProbeBundle] probe %@ installed=0 reason=not defined by self", label);
        return;
    }
    const char *enc = NULL; Method m = NULL;
    if (!BHPBEncOK(cls, sel, classMethod, expect, &enc, &m) || !m) {
        const char *actual = method_getTypeEncoding(classMethod ? class_getClassMethod(cls, sel) : class_getInstanceMethod(cls, sel));
        BHLog(@"[BHProbeBundle] probe %@ installed=0 reason=expected=%@ actual=%@",
              label, expect, actual ? [NSString stringWithUTF8String:actual] : @"(null)");
        return;
    }
    IMP cur = method_getImplementation(m);
    if (cur == imp) { BHLog(@"[BHProbeBundle] probe %@ installed=1 enc=%s (already)", label, enc); return; }
    if (origOut && *origOut == NULL) *origOut = cur;
    method_setImplementation(m, imp);
    BHLog(@"[BHProbeBundle] probe %@ installed=1 enc=%s", label, enc);
}

#pragma mark - A9：U-2 候选方法只读（返回值 + 前 3 帧）

#define BHPB_D_PROBE(NAME, METHOD, SELNAME) \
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

BHPB_D_PROBE(totalHeight, "p_totalHeight", @"p_totalHeight")
BHPB_D_PROBE(switchTopHeight, "switchTopHeight", @"switchTopHeight")
BHPB_D_PROBE(footerH, "p_footerHeight", @"p_footerHeight")

#pragma mark - A9：heightForHeader/FooterInSection（d@:@q）

static double (*gA9_HeaderH)(id, SEL, UITableView *, NSInteger) = NULL;
static double a9_headerHeight(id self, SEL _cmd, UITableView *tv, NSInteger sec) {
    double r = gA9_HeaderH ? gA9_HeaderH(self, _cmd, tv, sec) : -1.0;
    @try { BHLog(@"[BHProbeBundle] probe A9 heightForHeader sec=%ld ret=%.1f", (long)sec, r); } @catch (__unused NSException *e) {}
    return r;
}
static double (*gA9_FooterH)(id, SEL, UITableView *, NSInteger) = NULL;
static double a9_hfFooter(id self, SEL _cmd, UITableView *tv, NSInteger sec) {
    double r = gA9_FooterH ? gA9_FooterH(self, _cmd, tv, sec) : -1.0;
    @try { BHLog(@"[BHProbeBundle] probe A9 heightForFooter sec=%ld ret=%.1f", (long)sec, r); } @catch (__unused NSException *e) {}
    return r;
}

#pragma mark - A10：p_rowForData:（只读）

static NSInteger (*gA10_RowForData)(id, SEL, id) = NULL;
static NSInteger a10_rowForData(id self, SEL _cmd, id data) {
    NSInteger r = gA10_RowForData ? gA10_RowForData(self, _cmd, data) : -1;
    @try { BHLog(@"[BHProbeBundle] probe A10 rowForData ret=%ld dataCls=%@", (long)r, data ? NSStringFromClass([data class]) : @"nil"); } @catch (__unused NSException *e) {}
    return r;
}

#pragma mark - B4：initWithCoder: 只记（是否走 xib）

#define BHPB_NIB_PROBE(NAME, CLSNAME) \
static id (*gB4_##NAME)(id, SEL, NSCoder *) = NULL; \
static id b4_##NAME(id self, SEL _cmd, NSCoder *coder) { \
    id r = gB4_##NAME ? gB4_##NAME(self, _cmd, coder) : nil; \
    @try { BHLog(@"[BHProbeBundle] probe nibInit cls=%@ called=1", NSStringFromClass([self class])); } @catch (__unused NSException *e) {} \
    return r; \
}

BHPB_NIB_PROBE(scrollView, "BDNearbyScrollView")
BHPB_NIB_PROBE(adTopView, "BDDynamicADTopView")
BHPB_NIB_PROBE(partSlider, "BDNewPartSliderView")

#pragma mark - D1：聊天列表行只读（类名 + kind）

static id (*gD1_CellForRow)(id, SEL, UITableView *, NSIndexPath *) = NULL;
static id d1_cellForRow(id self, SEL _cmd, UITableView *tv, NSIndexPath *ip) {
    id cell = gD1_CellForRow ? gD1_CellForRow(self, _cmd, tv, ip) : nil;
    @try {
        NSString *kind = @"nil";
        if (cell) {
            @try {
                id m = [cell valueForKey:@"model"];
                if (!m) m = [cell valueForKey:@"sessionModel"];
                if (m) kind = NSStringFromClass([m class]);
            } @catch (__unused NSException *e) {}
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

    // A9
    BHPBInstallOne(topFix, @"p_totalHeight", NO, @"d@:", (IMP)a9_totalHeight, (IMP *)&gA9_totalHeight, @"A9.p_totalHeight");
    BHPBInstallOne(topFix, @"switchTopHeight", NO, @"d@:", (IMP)a9_switchTopHeight, (IMP *)&gA9_switchTopHeight, @"A9.switchTopHeight");
    BHPBInstallOne(topFix, @"p_footerHeight", NO, @"d@:", (IMP)a9_footerH, (IMP *)&gA9_footerH, @"A9.p_footerHeight");
    BHPBInstallOne(topFix, @"heightForHeaderInSection:", NO, @"d@:@q", (IMP)a9_headerHeight, (IMP *)&gA9_HeaderH, @"A9.heightForHeader");
    BHPBInstallOne(topFix, @"heightForFooterInSection:", NO, @"d@:@q", (IMP)a9_hfFooter, (IMP *)&gA9_FooterH, @"A9.heightForFooter");

    // A10
    BHPBInstallOne(topFix, @"p_rowForData:", NO, @"q@:@", (IMP)a10_rowForData, (IMP *)&gA10_RowForData, @"A10.p_rowForData");
    if (topFix) {
        long mc = -1;
        @try {
            if ([topFix instancesRespondToSelector:NSSelectorFromString(@"nearbySceneMatchingModelArray")]) {
                // 无实例：只在安装时记“方法存在”，实例计数由 P-1 已有的 heightForRow modelCount 覆盖
                mc = 0;
            }
        } @catch (__unused NSException *e) {}
        BHLog(@"[BHProbeBundle] probe A10 modelArrayGetter present=%ld", mc);
    }

    // B4
    Class sv = NSClassFromString(@"BDNearbyScrollView");
    Class ad = NSClassFromString(@"BDDynamicADTopView");
    Class ps = NSClassFromString(@"BDNewPartSliderView");
    BHPBInstallOne(sv, @"initWithCoder:", NO, @"@24@0:8@16", (IMP)b4_scrollView, (IMP *)&gB4_scrollView, @"B4.BDNearbyScrollView.initWithCoder");
    BHPBInstallOne(ad, @"initWithCoder:", NO, @"@24@0:8@16", (IMP)b4_adTopView, (IMP *)&gB4_adTopView, @"B4.BDDynamicADTopView.initWithCoder");
    BHPBInstallOne(ps, @"initWithCoder:", NO, @"@24@0:8@16", (IMP)b4_partSlider, (IMP *)&gB4_partSlider, @"B4.BDNewPartSliderView.initWithCoder");

    // D1
    Class svc = NSClassFromString(@"BDSessionViewController");
    BHPBInstallOne(svc, @"tableView:cellForRowAtIndexPath:", NO, @"@@:@@", (IMP)d1_cellForRow, (IMP *)&gD1_CellForRow, @"D1.BDSessionViewController.cellForRow");

    // D2：开关现状只读 + 爱心谓词（方法未经 076 表核实 → 记 missing）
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
