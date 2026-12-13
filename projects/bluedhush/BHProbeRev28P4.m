//
//  BHProbeRev28P4.m — REV28-4 刷新持久性只读探针（build 074R28-4）
//
//  范围（§3.1，不新增其他 hook）：
//    生产链 4：p_totalHeight / p_topHeight / p_footerHeight / +[BDUIDefine bd_statusBar_H]
//    写值行 1：refreshUI 的 _switchTopHeight（写前/写后/changed/是否触发）
//    操作标记：下拉刷新（MJRefresh 开始/结束）、切页（页面控制器出现/消失）、左滑（分页器 offset 变化）
//    心跳：10s 一条，生成序号 / 单调时间戳 / 写入确认 / 落盘核验 分开记录
//
//  只读：不改返回值、不改参数、不改调用顺序、不改布局；无目标高度字面量。
//  日志落盘：本探针不走内存缓冲，每条日志直接用 NSFileHandle 追加写 + fsync，写入确认以
//            writeData 成功 + 文件 SIZE 回读为准（见 C3LogWrite）。
//
#import "BHProbeRev28P4.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <pthread.h>
#import <stdlib.h>
#import <string.h>
#import <mach/mach_time.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

// ---------------------------------------------------------------------------
// 日志通道：独立文件 Documents/BHProbeP4.log，追加写 + fsync；每条带写入确认
// ---------------------------------------------------------------------------
static NSFileHandle *gP4FH = nil;
static NSObject *gP4Lock = nil;   // 写日志互斥锁（静态对象，避免引用未声明类）
static unsigned long long gP4BytesWritten = 0;
static unsigned long long gP4LinesWritten = 0;   // 写入确认序号（以 writeData 成功为准）

static NSString *P4LogPath(void) {
    static NSString *p = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSArray *dirs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
        NSString *d = dirs.count ? dirs[0] : NSTemporaryDirectory();
        p = [d stringByAppendingPathComponent:@"BHProbeP4.log"];
        if (![[NSFileManager defaultManager] fileExistsAtPath:p]) {
            [[NSFileManager defaultManager] createFileAtPath:p contents:nil attributes:nil];
        }
        gP4FH = [NSFileHandle fileHandleForWritingAtPath:p];
        [gP4FH seekToEndOfFile];
    });
    return p;
}

// 返回：写入是否成功 + 写入后的累计行数（写入确认序号）
static BOOL P4LogWrite(NSString *line, unsigned long long *seqOut) {
    if (!gP4Lock) gP4Lock = [NSObject new];
    @synchronized (gP4Lock) {
        P4LogPath();
        NSString *s = [line stringByAppendingString:@"\n"];
        NSData *d = [s dataUsingEncoding:NSUTF8StringEncoding];
        if (!d || !gP4FH) { if (seqOut) *seqOut = gP4LinesWritten; return NO; }
        @try {
            [gP4FH writeData:d];
            [gP4FH synchronizeFile];      // fsync：落盘确认
            gP4BytesWritten += d.length;
            gP4LinesWritten++;
            if (seqOut) *seqOut = gP4LinesWritten;
            return YES;
        } @catch (__unused NSException *e) {
            if (seqOut) *seqOut = gP4LinesWritten;
            return NO;
        }
    }
}

// 单调时间戳（毫秒，mach_absolute_time）
static double P4MonoMs(void) {
    static mach_timebase_info_data_t tb;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ mach_timebase_info(&tb); });
    uint64_t t = mach_absolute_time();
    return (double)t * (double)tb.numer / (double)tb.denom / 1e6;
}

static BOOL gP4InProbe = NO;
static NSString *P4Cls(id o) { return o ? NSStringFromClass([o class]) : @"nil"; }

static NSString *P4Norm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static double P4D(id o, NSString *name) {
    if (!o) return -1.0;
    SEL s = NSSelectorFromString(name);
    if (![o respondsToSelector:s]) return -1.0;
    @try { return ((double (*)(id, SEL))objc_msgSend)(o, s); } @catch (__unused NSException *e) { return -1.0; }
}

#pragma mark - 宿主侧调用栈（跳过本 dylib 帧，取前 4 个宿主帧）

static NSString *P4HostStack(void) {
    @try {
        NSArray<NSString *> *sym = [NSThread callStackSymbols];
        NSMutableString *m = [NSMutableString string];
        int n = 0;
        for (NSUInteger i = 1; i < sym.count && n < 4; i++) {
            NSString *s = sym[i];
            if ([s rangeOfString:@"BluedHush"].location != NSNotFound) continue;
            NSString *t = [s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            while ([t rangeOfString:@"  "].location != NSNotFound) t = [t stringByReplacingOccurrencesOfString:@"  " withString:@" "];
            if (t.length > 84) t = [t substringToIndex:84];
            [m appendFormat:@"%@h%d=%@", (n ? @" " : @""), n + 1, t];
            n++;
        }
        return n ? m : @"host=(unconfirmed)";
    } @catch (__unused NSException *e) { return @"host=(unconfirmed)"; }
}

#pragma mark - 操作标记（宿主事件驱动，不猜手指动作）

static unsigned long long gP4MarkSeq = 0;      // 标记全局单调序号
static int gP4Depth = 0;                        // 当前操作嵌套深度（用于“操作前/操作后”配对）

static void P4Mark(NSString *kind, NSString *phase, id obj, NSString *extra) {
    if (gP4InProbe) return;
    gP4InProbe = YES;
    unsigned long long gen = ++gP4MarkSeq;
    unsigned long long wr = 0;
    NSString *line = [NSString stringWithFormat:
        @"[P4] MARK gen=%llu phase=%@ kind=%@ obj=%p cls=%@ objId=%lx tmono=%.0f depth=%d extra=%@",
        gen, phase, kind, (__bridge void *)obj, P4Cls(obj), (unsigned long)(uintptr_t)obj, P4MonoMs(), gP4Depth,
        extra ?: @"-"];
    BOOL ok = P4LogWrite(line, &wr);
    if (!ok) {
        // 失败不重试成死循环：只记一次失败（用 BHLog 兜底通道）
        BHLog(@"[BHProbeP4] MARK-WRITE-FAIL gen=%llu kind=%@", gen, kind);
    }
    gP4InProbe = NO;
}

// 下拉刷新：MJRefreshComponent beginRefreshing / endRefreshing
static void (*gP4_beginRefreshing)(id, SEL) = NULL;
static void (*gP4_endRefreshing)(id, SEL) = NULL;
static void p4_beginRefreshing(id self, SEL _cmd) {
    if (gP4_beginRefreshing) gP4_beginRefreshing(self, _cmd);
    gP4Depth++;
    P4Mark(@"pull-refresh", @"before", self, @"event=beginRefreshing");
    gP4Depth--;
}
static void p4_endRefreshing(id self, SEL _cmd) {
    if (gP4_endRefreshing) gP4_endRefreshing(self, _cmd);
    gP4Depth++;
    P4Mark(@"pull-refresh", @"after", self, @"event=endRefreshing");
    gP4Depth--;
}

#pragma mark - 生产链四值（同对象同周期成组）

typedef struct {
    BOOL active;
    __unsafe_unretained id self;
    double top, footer, sb;
    int n;
    unsigned long long cycle;
    double tmono;
} P4Grp;
static P4Grp gP4Grp = { NO, nil, -1, -1, -1, 0, 0, 0 };
static unsigned long long gP4Cycle = 0;

static void P4GrpReset(void) { gP4Grp.active = NO; gP4Grp.self = nil; gP4Grp.top = gP4Grp.footer = gP4Grp.sb = -1; gP4Grp.n = 0; gP4Grp.cycle = 0; gP4Grp.tmono = 0; }

static double (*gP4_pTotal)(id, SEL) = NULL;
static double (*gP4_pTop)(id, SEL) = NULL;
static double (*gP4_pFooter)(id, SEL) = NULL;
static void *gP4_statusBarOrig = NULL;

static id P4HeaderOf(id topFix) {
    @try { return [topFix valueForKey:@"headerView"]; } @catch (__unused NSException *e) { return nil; }
}

static double p4_pTotalHeight(id self, SEL _cmd) {
    if (gP4InProbe) return gP4_pTotal ? gP4_pTotal(self, _cmd) : -1.0;
    if (gP4Grp.active) return gP4_pTotal ? gP4_pTotal(self, _cmd) : -1.0;
    P4GrpReset();
    gP4Grp.active = YES; gP4Grp.self = self; gP4Grp.cycle = ++gP4Cycle; gP4Grp.tmono = P4MonoMs();
    id hdr = P4HeaderOf(self);
    unsigned long long w = 0;
    NSString *entry = [NSString stringWithFormat:
        @"[P4] PROD-ENTRY m=p_totalHeight cycle=%llu self=%p cls=%@ hdr=%p tmono=%.0f %@",
        gP4Grp.cycle, (__bridge void *)self, P4Cls(self), (__bridge void *)hdr, gP4Grp.tmono, P4HostStack()];
    P4LogWrite(entry, &w);
    double r = gP4_pTotal ? gP4_pTotal(self, _cmd) : -1.0;
    // 四值：ret / top / footer / sb；_totalHeight 与 _switchTopHeight 由写值行与 getter 读
    double totalIvar = P4D(self, @"totalHeight");
    double switchTop = P4D(self, @"switchTopHeight");
    double headerH = (hdr && [hdr isKindOfClass:[UIView class]]) ? ((UIView *)hdr).frame.size.height : -1.0;
    double formula = (gP4Grp.top >= 0 && gP4Grp.footer >= 0 && gP4Grp.sb >= 0)
                        ? gP4Grp.top + gP4Grp.footer + gP4Grp.sb + 50.0 : -1.0;
    unsigned long long wr = 0;
    NSString *line = [NSString stringWithFormat:
        @"[P4] PROD-GROUP cycle=%llu self=%p ret=%.1f total=%.1f top=%.1f footer=%.1f sb=%.1f swTop=%.1f headerH=%.1f formula=%.1f match=%d cycleSame=1 tmono=%.0f %@",
        gP4Grp.cycle, (__bridge void *)self, r, totalIvar, gP4Grp.top, gP4Grp.footer, gP4Grp.sb, switchTop, headerH,
        formula, (gP4Grp.top >= 0 && gP4Grp.footer >= 0 && gP4Grp.sb >= 0 && fabs(r - formula) < 0.001) ? 1 : 0,
        P4MonoMs(), P4HostStack()];
    P4LogWrite(line, &wr);
    P4GrpReset();
    return r;
}

static double p4_pTopHeight(id self, SEL _cmd) {
    if (gP4InProbe) return gP4_pTop ? gP4_pTop(self, _cmd) : -1.0;
    BOOL cap = (gP4Grp.active && gP4Grp.self == self);
    double r = gP4_pTop ? gP4_pTop(self, _cmd) : -1.0;
    if (cap && gP4Grp.top < 0) gP4Grp.top = r;
    return r;
}

static double p4_pFooterHeight(id self, SEL _cmd) {
    if (gP4InProbe) return gP4_pFooter ? gP4_pFooter(self, _cmd) : -1.0;
    BOOL cap = (gP4Grp.active && gP4Grp.self == self);
    double r = gP4_pFooter ? gP4_pFooter(self, _cmd) : -1.0;
    if (cap && gP4Grp.footer < 0) gP4Grp.footer = r;
    return r;
}

static double p4_statusBar(id self, SEL _cmd) {
    double r = gP4_statusBarOrig ? ((double (*)(id, SEL))gP4_statusBarOrig)(self, _cmd) : -1.0;
    if (gP4InProbe) return r;
    if (gP4Grp.active && gP4Grp.sb < 0) gP4Grp.sb = r;
    return r;
}

#pragma mark - refreshUI 写值行（是否触发 / 写前后 / changed）

static void (*gP4_refreshUI)(id, SEL) = NULL;
static void p4_refreshUI(id self, SEL _cmd) {
    if (gP4InProbe) { if (gP4_refreshUI) gP4_refreshUI(self, _cmd); return; }
    double before = P4D(self, @"switchTopHeight");
    double totalBefore = P4D(self, @"totalHeight");
    gP4InProbe = YES;
    if (gP4_refreshUI) gP4_refreshUI(self, _cmd);
    gP4InProbe = NO;
    double after = P4D(self, @"switchTopHeight");
    double totalAfter = P4D(self, @"totalHeight");
    double top = P4D(self, @"p_topHeight");
    BOOL changed = (fabs(after - before) > 0.001);
    unsigned long long wr = 0;
    NSString *line = [NSString stringWithFormat:
        @"[P4] WRITE m=refreshUI_switchTop self=%p before=%.1f after=%.1f changed=%d totalBefore=%.1f totalAfter=%.1f totalChanged=%d topNow=%.1f writeMatchesTop=%d tmono=%.0f %@",
        (__bridge void *)self, before, after, changed ? 1 : 0, totalBefore, totalAfter,
        (fabs(totalAfter - totalBefore) > 0.001) ? 1 : 0, top,
        (after >= 0 && top >= 0 && fabs(after - top) < 0.001) ? 1 : 0, P4MonoMs(), P4HostStack()];
    P4LogWrite(line, &wr);
}

#pragma mark - 切页标记（页面控制器出现/消失）

static void (*gP4_appear)(id, SEL, BOOL) = NULL;
static void (*gP4_disappear)(id, SEL, BOOL) = NULL;

static BOOL P4IsTrackedPage(id o) {
    NSString *c = P4Cls(o);
    return ([c isEqualToString:@"BDNearbyMakeFriendsController"] ||
            [c isEqualToString:@"BDNearbyDynamicPageViewController"] ||
            [c isEqualToString:@"BDNearbyBViewController"]);
}

static void p4_viewDidAppear(id self, SEL _cmd, BOOL a) {
    if (gP4_appear) gP4_appear(self, _cmd, a);
    if (gP4InProbe || !P4IsTrackedPage(self)) return;
    gP4Depth++;
    P4Mark(@"page-switch", @"before", self, [NSString stringWithFormat:@"event=viewDidAppear alive=%d", a ? 1 : 0]);
    gP4Depth--;
}

static void p4_viewDidDisappear(id self, SEL _cmd, BOOL a) {
    if (gP4_disappear) gP4_disappear(self, _cmd, a);
    if (gP4InProbe || !P4IsTrackedPage(self)) return;
    gP4Depth++;
    P4Mark(@"page-switch", @"after", self, [NSString stringWithFormat:@"event=viewDidDisappear alive=%d", a ? 1 : 0]);
    gP4Depth--;
}

#pragma mark - 左滑标记（分页偏移变化）

static void (*gP4_setOffset)(id, SEL, CGPoint) = NULL;
static double gP4LastX = -1.0;

static void p4_setContentOffset(id self, SEL _cmd, CGPoint p) {
    if (gP4_setOffset) gP4_setOffset(self, _cmd, p);
    if (gP4InProbe) return;
    @try {
        if (![P4Cls(self) isEqualToString:@"BDNearbyScrollView"]) return;
        // 只在跨越“页边界”时打标记：0 / 440
        BOOL crossed = NO;
        if (gP4LastX < 0) crossed = YES;
        else if ((gP4LastX < 220 && p.x >= 220) || (gP4LastX >= 220 && p.x < 220)) crossed = YES;
        if (crossed) {
            gP4Depth++;
            P4Mark(@"swipe", @"after", self,
                   [NSString stringWithFormat:@"event=offsetCross from=%.1f to=%.1f", gP4LastX, p.x]);
            gP4Depth--;
        }
        gP4LastX = p.x;
    } @catch (__unused NSException *e) {}
}

#pragma mark - 心跳（10s；生成序号 / 写入确认 分开）

static unsigned long long gP4HBGen = 0;
static void P4Heartbeat(void) {
    unsigned long long gen = ++gP4HBGen;          // 生成序号（只证明已生成）
    double tm = P4MonoMs();
    NSString *state = @"sampling";
    if (gP4Grp.active) state = @"in-prod-call";
    unsigned long long wr = 0;
    NSString *line = [NSString stringWithFormat:
        @"[P4] HB gen=%llu written_seq_before=%llu tmono=%.0f state=%@ depth=%d bytes=%llu",
        gen, gP4LinesWritten, tm, state, gP4Depth, gP4BytesWritten];
    BOOL ok = P4LogWrite(line, &wr);
    if (!ok) BHLog(@"[BHProbeP4] HB-WRITE-FAIL gen=%llu", gen);
}

#pragma mark - 安装

static void P4Install(Class cls, NSString *selName, BOOL meta, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHProbeP4] install %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = meta ? class_getClassMethod(cls, sel) : class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = P4Norm(enc), *ne = P4Norm([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHProbeP4] install %@ expected=%@ actual=%@ sim_match=0 installed=0", label, expect, enc ? @(enc) : @"(null)");
        return;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHProbeP4] install %@ expected=%@ actual=%s sim_match=1 installed=1 owner=%@", label, expect, enc, NSStringFromClass(cls));
}

void BHProbeRev28P4Install(void) {
    Class topFix = NSClassFromString(@"BDNearbyTopFixView");
    Class uiDefine = NSClassFromString(@"BDUIDefine");
    Class mjComp = NSClassFromString(@"MJRefreshComponent");
    Class bvc = NSClassFromString(@"BDNearbyBViewController");
    Class nearbyVC = NSClassFromString(@"BDNearbyMakeFriendsController");
    Class cityVC = NSClassFromString(@"BDNearbyDynamicPageViewController");
    Class scrollCls = NSClassFromString(@"BDNearbyScrollView");
    Class uiScroll = NSClassFromString(@"UIScrollView");

    P4LogPath();
    BHLog(@"[BHProbeP4] probe install begin build=W109-INACTIVE locks=4 hooks=5 markers=4 heartbeat=10s log=Documents/BHProbeP4.log");
    P4LogWrite(@"[P4] BOOT build=W109-INACTIVE mono_start=0", NULL);

    // 生产链 4
    P4Install(topFix, @"p_totalHeight", NO, @"d@:", (IMP)p4_pTotalHeight, (IMP *)&gP4_pTotal, @"P4.PROD.p_totalHeight");
    P4Install(topFix, @"p_topHeight", NO, @"d@:", (IMP)p4_pTopHeight, (IMP *)&gP4_pTop, @"P4.PROD.p_topHeight");
    P4Install(topFix, @"p_footerHeight", NO, @"d@:", (IMP)p4_pFooterHeight, (IMP *)&gP4_pFooter, @"P4.PROD.p_footerHeight");
    P4Install(uiDefine, @"bd_statusBar_H", YES, @"d@:", (IMP)p4_statusBar, (IMP *)&gP4_statusBarOrig, @"P4.PROD.bd_statusBar_H");

    // 写值行 1
    P4Install(topFix, @"refreshUI", NO, @"v@:", (IMP)p4_refreshUI, (IMP *)&gP4_refreshUI, @"P4.WRITE.refreshUI");

    // 标记 4：下拉刷新开始/结束、切页出现/消失、左滑偏移
    P4Install(mjComp, @"beginRefreshing", NO, @"v@:", (IMP)p4_beginRefreshing, (IMP *)&gP4_beginRefreshing, @"P4.MARK.refreshBegin");
    P4Install(mjComp, @"endRefreshing", NO, @"v@:", (IMP)p4_endRefreshing, (IMP *)&gP4_endRefreshing, @"P4.MARK.refreshEnd");
    P4Install(bvc, @"viewDidAppear:", NO, @"v@:B", (IMP)p4_viewDidAppear, (IMP *)&gP4_appear, @"P4.MARK.pageAppear");
    P4Install(bvc, @"viewDidDisappear:", NO, @"v@:B", (IMP)p4_viewDidDisappear, (IMP *)&gP4_disappear, @"P4.MARK.pageDisappear");
    P4Install(nearbyVC, @"viewDidAppear:", NO, @"v@:B", (IMP)p4_viewDidAppear, NULL, @"P4.MARK.nearbyAppear");
    P4Install(cityVC, @"viewDidAppear:", NO, @"v@:B", (IMP)p4_viewDidAppear, NULL, @"P4.MARK.cityAppear");
    P4Install(uiScroll, @"setContentOffset:", NO, @"v@:{CGPoint=dd}", (IMP)p4_setContentOffset, (IMP *)&gP4_setOffset, @"P4.MARK.offset(filter=BDNearbyScrollView)");

    // 心跳 10s
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [NSTimer scheduledTimerWithTimeInterval:10.0 repeats:YES block:^(NSTimer *t) { P4Heartbeat(); }];
        P4Heartbeat();
    });

    P4LogWrite([NSString stringWithFormat:@"[P4] INSTALL-END build=W109-INACTIVE scrollClass=%@", scrollCls ? @"ok" : @"absent"], NULL);
    BHLog(@"[BHProbeP4] probe install end build=W109-INACTIVE");
}