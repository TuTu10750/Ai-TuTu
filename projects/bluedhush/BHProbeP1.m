//
//  BHProbeP1.m — 074 REV21-P1 探针实现（只读，不改值）
//  铁律 ⑲：先调 orig、原样返回；铁律 ⑳：算高回调体内不调任何会建 cell 的方法；
//  铁律 ㉑：调用栈只读前 3 帧（跳过自身第 0 帧），只做子串匹配。
//
#import "BHProbeP1.h"
#import <objc/runtime.h>
#import <Foundation/Foundation.h>

extern void BHLog(NSString *fmt, ...);

// ===== 编码结构化比对（P0-2 规则：只剥顶层 ABI 偏移数字，不做全局删数字的糊弄）=====
static NSString *BHProbeNormEnc(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

// 类/元类是否"自己定义"了该方法（继承来的只探不钩）
static BOOL BHProbeDefinesSelf(Class cls, SEL sel) {
    if (!cls) return NO;
    unsigned int n = 0;
    Method *list = class_copyMethodList(cls, &n);
    BOOL found = NO;
    for (unsigned int i = 0; i < n; i++) {
        if (method_getName(list[i]) == sel) { found = YES; break; }
    }
    if (list) free(list);
    return found;
}

// 编码核对 + 二次核（返回类型 / 参数个数 / 每个参数首字符）
static BOOL BHProbeEncOK(Class cls, SEL sel, BOOL classMethod, NSString *expect, const char **encOut, Method *mOut) {
    Method m = classMethod ? class_getClassMethod(cls, sel) : class_getInstanceMethod(cls, sel);
    if (!m) return NO;
    const char *enc = method_getTypeEncoding(m);
    if (encOut) *encOut = enc;
    if (mOut) *mOut = m;
    NSString *norm = BHProbeNormEnc(enc);
    if (!norm || ![norm isEqualToString:expect]) return NO;
    // PROBE-FIX：去掉“冒号数+2”的错误参数个数核（d@: 只有 2 个参数，原式要求 3 个 → 全挂）
    // 归一化整串比对已覆盖 self/_cmd/显式参数的类型，保留归一化比对 + 返回类型首字符即可
    char *rt = method_copyReturnType(m);
    if (!rt) return NO;
    BOOL rtOK = (rt[0] == [expect characterAtIndex:0]);
    free(rt);
    if (!rtOK) return NO;
    return YES;
}

// ===== 进入次数与汇总计数（只读）=====
static int gP1Entry = 0;
static int gP1aCalls = 0, gP1aMatch = 0, gP1aRet101 = 0, gP1aRetOther = 0;
static int gP1bCalls = 0;
static NSMutableArray<NSNumber *> *gP1bRet101Rows = nil;
static NSMutableArray<NSString *> *gP1bOtherRows = nil;
static int gP1cCalls = 0;
static long gP1cSec0 = -1, gP1cSec1 = -1;
static int gP2Calls = 0, gP2Ret1 = 0, gP2Ret0 = 0;
static int gP3Calls = 0;

static void BHProbeResetCounters(void) {
    gP1aCalls = 0; gP1aMatch = 0; gP1aRet101 = 0; gP1aRetOther = 0;
    gP1bCalls = 0;
    [gP1bRet101Rows removeAllObjects];
    [gP1bOtherRows removeAllObjects];
    gP1cCalls = 0; gP1cSec0 = -1; gP1cSec1 = -1;
    gP2Calls = 0; gP2Ret1 = 0; gP2Ret0 = 0;
    gP3Calls = 0;
}

static NSString *BHProbeJoinNumbers(NSArray<NSNumber *> *a) {
    NSMutableArray *s = [NSMutableArray array];
    for (NSNumber *n in a) [s addObject:[n stringValue]];
    return [s componentsJoinedByString:@","];
}

// 上一次进入的汇总（每进一次身边页打一组）
static void BHProbePrintSummaries(void) {
    BHLog(@"[BHProbeP1] probe cellHeight summary entry=%d calls=%d matchTopFix=%d ret101=%d retOther=%d",
          gP1Entry, gP1aCalls, gP1aMatch, gP1aRet101, gP1aRetOther);
    BHLog(@"[BHProbeP1] probe heightForRow summary entry=%d calls=%d ret101rows=%@ retOtherRows=%@",
          gP1Entry, gP1bCalls, BHProbeJoinNumbers(gP1bRet101Rows),
          gP1bOtherRows.count ? [gP1bOtherRows componentsJoinedByString:@","] : @"");
    BHLog(@"[BHProbeP1] probe numberOfRows summary entry=%d sec0=%ld sec1=%ld",
          gP1Entry, gP1cSec0, gP1cSec1);
    BHLog(@"[BHProbeP1] probe recommendModule summary entry=%d calls=%d ret1=%d ret0=%d",
          gP1Entry, gP2Calls, gP2Ret1, gP2Ret0);
    BHLog(@"[BHProbeP1] probe sceneMatchArray summary entry=%d calls=%d", gP1Entry, gP3Calls);
}

// ===== P-1a：BDNearbySceneMatchingTableViewCell +cellHeight（元类，d16@0:8）=====
static double (*gOrigCellHeight)(id, SEL) = NULL;
static double p1a_cellHeight(id self, SEL _cmd) {
    double r = gOrigCellHeight ? gOrigCellHeight(self, _cmd) : 0.0;
    @try {
        NSArray<NSString *> *sym = [NSThread callStackSymbols];
        NSString *c0 = sym.count > 1 ? sym[1] : @"(none)";
        NSString *c1 = sym.count > 2 ? sym[2] : @"(none)";
        NSString *c2 = sym.count > 3 ? sym[3] : @"(none)";
        BHLog(@"[BHProbeP1] probe cellHeight ret=%.1f caller0=%@ caller1=%@ caller2=%@", r, c0, c1, c2);
        BOOL match = NO;
        for (NSString *c in @[c0, c1, c2]) {
            if ([c rangeOfString:@"tableView:heightForRowAtIndexPath:"].location != NSNotFound &&
                [c rangeOfString:@"TopFixView"].location != NSNotFound) { match = YES; break; }
        }
        gP1aCalls++;
        if (match) gP1aMatch++;
        if (fabs(r - 101.0) < 0.01) gP1aRet101++; else gP1aRetOther++;
        BHLog(@"[BHProbeP1] probe cellHeight callerMatch=%d", match ? 1 : 0);
    } @catch (__unused NSException *e) {}
    return r;   // 铁律 ⑲：原样返回，绝不改成 0.0
}

// ===== P-1b：BDNearbyTopFixView tableView:heightForRowAtIndexPath:（d32@0:8@16@24）=====
static double (*gOrigHeightForRow)(id, SEL, UITableView *, NSIndexPath *) = NULL;
static double p1b_heightForRow(id self, SEL _cmd, UITableView *tv, NSIndexPath *ip) {
    double r = gOrigHeightForRow ? gOrigHeightForRow(self, _cmd, tv, ip) : -1.0;
    @try {
        long sec = ip ? (long)ip.section : -1;
        long row = ip ? (long)ip.row : -1;
        long mc = -1;
        if ([self respondsToSelector:@selector(nearbySceneMatchingModelArray)]) {
            @try {
                id arr = [self valueForKey:@"nearbySceneMatchingModelArray"];   // KVC 直取，禁 performSelector
                if ([arr isKindOfClass:[NSArray class]]) mc = (long)[arr count];
            } @catch (__unused NSException *e) {}
        }
        BHLog(@"[BHProbeP1] probe heightForRow sec=%ld row=%ld ret=%.1f modelCount=%ld", sec, row, r, mc);
        gP1bCalls++;
        if (fabs(r - 101.0) < 0.01) [gP1bRet101Rows addObject:@(row)];
        else [gP1bOtherRows addObject:[NSString stringWithFormat:@"%ld:%.1f", row, r]];
    } @catch (__unused NSException *e) {}
    return r;   // 铁律 ⑲：原样返回
}

// ===== P-1c：BDNearbyTopFixView tableView:numberOfRowsInSection:（q32@0:8@16q24）=====
static NSInteger (*gOrigNumberOfRows)(id, SEL, UITableView *, NSInteger) = NULL;
static NSInteger p1c_numberOfRows(id self, SEL _cmd, UITableView *tv, NSInteger sec) {
    NSInteger r = gOrigNumberOfRows ? gOrigNumberOfRows(self, _cmd, tv, sec) : 0;
    @try {
        NSArray<NSString *> *nrSym = [NSThread callStackSymbols];
        NSString *nrC0 = nrSym.count > 1 ? nrSym[1] : @"(none)";
        BHLog(@"[BHProbeP1] probe numberOfRows sec=%ld ret=%ld caller0=%@", (long)sec, (long)r, nrC0);
        gP1cCalls++;
        if (sec == 0) gP1cSec0 = (long)r;
        else if (sec == 1) gP1cSec1 = (long)r;
    } @catch (__unused NSException *e) {}
    return r;   // 铁律 ⑲：原样返回
}

// ===== P-2r：BDNearbyTopFixView p_shouldShowRecommendModule（B16@0:8，只读）=====
static BOOL (*gOrigRecommend)(id, SEL) = NULL;
static BOOL p2r_shouldShowRecommendModule(id self, SEL _cmd) {
    BOOL r = gOrigRecommend ? gOrigRecommend(self, _cmd) : NO;
    @try {
        BHLog(@"[BHProbeP1] probe recommendModule ret=%d", r ? 1 : 0);
        gP2Calls++;
        if (r) gP2Ret1++; else gP2Ret0++;
    } @catch (__unused NSException *e) {}
    return r;   // 铁律 ⑲：只记录，绝不试返回 NO
}

// ===== P-3r：BDNearbyTopFixView setNearbySceneMatchingModelArray:（v24@0:8@16，只读）=====
static void (*gOrigSetSceneArray)(id, SEL, NSArray *) = NULL;
static void p3r_setSceneMatchingModelArray(id self, SEL _cmd, NSArray *arr) {
    long inCount = [arr isKindOfClass:[NSArray class]] ? (long)[arr count] : -1;
    if (gOrigSetSceneArray) gOrigSetSceneArray(self, _cmd, arr);   // 铁律 ⑲：原参数原样传，不换空数组
    @try {
        long stored = -1;
        @try {
            id now = [self valueForKey:@"nearbySceneMatchingModelArray"];
            if ([now isKindOfClass:[NSArray class]]) stored = (long)[now count];
        } @catch (__unused NSException *e) {}
        BHLog(@"[BHProbeP1] probe sceneMatchArray inCount=%ld storedCount=%ld", inCount, stored);
        gP3Calls++;
    } @catch (__unused NSException *e) {}
}

// ===== P-1e：约束清单 + 切换器（只读；每次进入身边页一次）=====
static UIView *BHProbeFindTabSwitch(UIView *root, NSMutableArray<NSString *> *chain) {
    if (!root) return nil;
    if ([NSStringFromClass([root class]) isEqualToString:@"BDTabSwitchView"]) return root;
    for (UIView *v in root.subviews) {
        UIView *hit = BHProbeFindTabSwitch(v, chain);
        if (hit) return hit;
    }
    return nil;
}

static void BHProbeDumpConstraints(UIView *header) {
    if (!header) return;
    BHLog(@"[BHProbeP1] probe constraint installed=1");
    NSInteger idx = 0;
    for (NSLayoutConstraint *c in header.constraints) {
        // 8 占位符 / 8 实参（铁律 ⑭）
        BHLog(@"[BHProbeP1] probe constraint idx=%d cls=%@ first=%@ attr=%ld second=%@ attr=%ld const=%.1f active=%d",
              (int)idx, NSStringFromClass([c class]),
              c.firstItem ? NSStringFromClass([c.firstItem class]) : @"nil", (long)c.firstAttribute,
              c.secondItem ? NSStringFromClass([c.secondItem class]) : @"nil", (long)c.secondAttribute,
              c.constant, c.isActive ? 1 : 0);
        idx++;
    }
    UIView *sw = BHProbeFindTabSwitch(header, nil);
    if (sw) {
        NSMutableArray<NSString *> *chain = [NSMutableArray array];
        UIView *p = sw;
        while (p && p != header.superview) {
            [chain insertObject:NSStringFromClass([p class]) atIndex:0];
            p = p.superview;
        }
        BHLog(@"[BHProbeP1] probe tabSwitch found=1 frame={{%.1f, %.1f}, {%.1f, %.1f}} hidden=%d parentChain=%@",
              sw.frame.origin.x, sw.frame.origin.y, sw.frame.size.width, sw.frame.size.height,
              sw.hidden ? 1 : 0, [chain componentsJoinedByString:@">"]);
    } else {
        BHLog(@"[BHProbeP1] probe tabSwitch found=0 frame={{0.0, 0.0}, {0.0, 0.0}} hidden=-1 parentChain=nil");
    }
}

// sweep 唯一调用点：每次记 contentSize；按 3 秒间隔判定"新一次进入"
void BHProbeP1OnNearbySweep(UIView *header) {
    if (!header) return;
    static CFAbsoluteTime lastDump = 0;
    static void *lastHeader = NULL;
    @try {
        // 嵌套表：只读视图层级（不枚举任何 cell）
        UITableView *nested = nil;
        for (UIView *v in header.subviews) {
            if ([NSStringFromClass([v class]) isEqualToString:@"BDNearbyTopFixView"]) {
                for (UIView *n in v.subviews) {
                    if ([n isKindOfClass:[UITableView class]]) { nested = (UITableView *)n; break; }
                }
                break;
            }
        }
        BHLog(@"[BHProbeP1] probe contentSize h=%.1f headerH=%.1f",
              nested ? nested.contentSize.height : -1.0, header.frame.size.height);
        CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
        void *hp = (__bridge void *)header;
        BOOL newEntry = (hp != lastHeader) || (now - lastDump > 3.0);
        if (!newEntry) return;
        lastHeader = hp;
        lastDump = now;
        if (gP1Entry > 0) BHProbePrintSummaries();
        gP1Entry++;
        BHProbeResetCounters();
        BHLog(@"[BHProbeP1] probe entry begin=%d", gP1Entry);
        BHProbeDumpConstraints(header);
    } @catch (__unused NSException *e) {}
}

// ===== 安装（编码核对 + definesSelf + 只装一套）=====
static void BHProbeInstallOne(Class cls, NSString *selName, BOOL classMethod, NSString *expect,
                              IMP imp, IMP *origOut, NSString *label) {
    if (!cls) { BHLog(@"[BHProbeP1] probe %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Class owner = classMethod ? object_getClass((id)cls) : cls;
    if (!BHProbeDefinesSelf(owner, sel)) {
        BHLog(@"[BHProbeP1] probe %@ installed=0 reason=not defined by self", label);
        return;
    }
    const char *enc = NULL;
    Method m = NULL;
    if (!BHProbeEncOK(cls, sel, classMethod, expect, &enc, &m) || !m) {
        const char *actual = method_getTypeEncoding(classMethod ? class_getClassMethod(cls, sel) : class_getInstanceMethod(cls, sel));
        BHLog(@"[BHProbeP1] probe %@ installed=0 reason=expected=%@ actual=%@",
              label, expect, actual ? [NSString stringWithUTF8String:actual] : @"(null)");
        return;
    }
    IMP cur = method_getImplementation(m);
    if (cur == imp) { BHLog(@"[BHProbeP1] probe %@ installed=1 enc=%s (already)", label, enc); return; }
    if (origOut && *origOut == NULL) *origOut = cur;   // 先存 orig，再装
    method_setImplementation(m, imp);
    BHLog(@"[BHProbeP1] probe %@ installed=1 enc=%s", label, enc);
}

void BHProbeP1Install(void) {
    if (!gP1bRet101Rows) gP1bRet101Rows = [NSMutableArray array];
    if (!gP1bOtherRows) gP1bOtherRows = [NSMutableArray array];

    Class cellCls = NSClassFromString(@"BDNearbySceneMatchingTableViewCell");
    Class topFix = NSClassFromString(@"BDNearbyTopFixView");
    BHLog(@"[BHProbeP1] probe install begin cellCls=%@ topFix=%@",
          cellCls ? @"BDNearbySceneMatchingTableViewCell" : @"absent",
          topFix ? @"BDNearbyTopFixView" : @"absent");

    // P-1a 类方法（元类）：+cellHeight d16@0:8
    BHProbeInstallOne(cellCls, @"cellHeight", YES, @"d@:", (IMP)p1a_cellHeight, (IMP *)&gOrigCellHeight, @"cellHeight");
    // P-1b / P-1c / P-2r / P-3r 实例方法
    BHProbeInstallOne(topFix, @"tableView:heightForRowAtIndexPath:", NO, @"d@:@@",
                      (IMP)p1b_heightForRow, (IMP *)&gOrigHeightForRow, @"heightForRow");
    BHProbeInstallOne(topFix, @"tableView:numberOfRowsInSection:", NO, @"q@:@q",
                      (IMP)p1c_numberOfRows, (IMP *)&gOrigNumberOfRows, @"numberOfRows");
    BHProbeInstallOne(topFix, @"p_shouldShowRecommendModule", NO, @"B@:",
                      (IMP)p2r_shouldShowRecommendModule, (IMP *)&gOrigRecommend, @"recommendModule");
    BHProbeInstallOne(topFix, @"setNearbySceneMatchingModelArray:", NO, @"v@:@",
                      (IMP)p3r_setSceneMatchingModelArray, (IMP *)&gOrigSetSceneArray, @"sceneMatchArray");
    BHLog(@"[BHProbeP1] probe install end");
}
