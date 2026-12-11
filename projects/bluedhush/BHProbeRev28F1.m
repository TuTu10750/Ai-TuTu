//
//  BHProbeRev28F1.m — REV28-1-FIX2（build 074R28A1F3）
//
//  只装两处，独立安装入口，不挂在 P1-B 的安装路径上：
//    R28.SYNC      -[BDNearbyMakeFriendsSubPageController synchronizeTopHeaderWithHeight:]
//    R28.SETHEIGHT -[BDNearbyHeaderView setHeight:]（class_addMethod 只在本类加，不影响父类/分类）
//
//  修正点：
//    F1：setHeight: 装到 BDNearbyHeaderView 本类（class_addMethod），装前用 class_getMethodImplementation +
//        class_copyMethodList 核实 IMP/归属/编码，编码结构比对通过才装；严禁装 UIView、严禁对继承来的
//        Method 做 method_setImplementation。
//    F2：insideChain 只在 SYNC enter..最外层 exit 的窗口内有效，深度计数，exit 清零；只对同线程 setHeight: 有效。
//
//  只读：不改参数、不改返回值、不改调用顺序、不改布局、无目标高度数字字面量。
//
#import "BHProbeRev28F1.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <pthread.h>
#import <dlfcn.h>
#import <mach-o/dyld.h>
#import <string.h>
#import <stdlib.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

#pragma mark - 编码归一化（结构比对：只剥 ABI 布局数字与空格）

static NSString *P2F1Norm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

// REV28A1F2 (M1)：slide 归一化修正。
// 旧实现 `imp - 0x100000000` 不是 slide，ASLR 下 static_imp_match 永假 —— 作废，不得再引用旧值。
// 新实现：取 Blued 主镜像的 vmaddr slide（_dyld_get_image_vmaddr_slide），归一化地址 = imp - slide。
// REV28A1F3（新 M1）：消除悬垂栈指针 —— 路径不再存局部数组。
// 改法①：把主镜像路径拷进 static 缓冲（进程常驻），pathOut 指向它；缓冲生命周期 = 进程生命周期。
static char gF1MainImagePath[1024] = {0};

static BOOL P2F1MainImageSlide(uintptr_t *slideOut, const char **pathOut) {
    if (slideOut) *slideOut = 0;
    if (pathOut) *pathOut = "(none)";
    const char *p0 = _dyld_get_image_name(0);
    if (p0 && _dyld_get_image_header(0)) {
        size_t n = strlen(p0);
        if (n >= sizeof(gF1MainImagePath)) n = sizeof(gF1MainImagePath) - 1;
        memcpy(gF1MainImagePath, p0, n);
        gF1MainImagePath[n] = '\0';
        uintptr_t sl = (uintptr_t)_dyld_get_image_vmaddr_slide(0);
        if (slideOut) *slideOut = sl;
        if (pathOut) *pathOut = gF1MainImagePath[0] ? gF1MainImagePath : "(index0)";
        return (strstr(gF1MainImagePath, "Blued") != NULL) ? YES : NO;   // 主镜像是否确实是 Blued
    }
    return NO;
}

static long long P2F1NormIMP(IMP imp, BOOL *ok) {
    if (ok) *ok = NO;
    if (!imp) return -1;
    uintptr_t slide = 0; const char *path = NULL;
    BOOL isMain = P2F1MainImageSlide(&slide, &path);
    if (!isMain) return -1;      // 主镜像确认不了 -> 不可确认，不用旧算法兜底
    if (ok) *ok = YES;
    return (long long)((uintptr_t)imp - slide);
}

#pragma mark - SYNC 窗口状态（F2）

static NSInteger gF1SeqCounter = 0;
static volatile int gF1SyncDepth = 0;          // 嵌套深度：>0 表示处于 SYNC 窗口内
static volatile NSInteger gF1WinSeq = 0;       // 当前窗口绑定的 SYNC seq（0 = 无窗口）
// 线程局部（iOS 目标不支持 __thread，用 pthread 键）
static pthread_key_t gF1Key;
static pthread_once_t gF1Once = PTHREAD_ONCE_INIT;
static void gF1MakeKey(void) { pthread_key_create(&gF1Key, NULL); }
static void gF1KeyInit(void) { pthread_once(&gF1Once, gF1MakeKey); }
typedef struct { int depth; NSInteger seq; __unsafe_unretained id ctrl; } F1TLS;
static F1TLS *gF1TL(void) {
    gF1KeyInit();
    F1TLS *t = (F1TLS *)pthread_getspecific(gF1Key);
    if (!t) { t = (F1TLS *)calloc(1, sizeof(F1TLS)); pthread_setspecific(gF1Key, t); }
    return t;
}

#pragma mark - SYNC

static void (*gF1_sync)(id, SEL, double) = NULL;

static void f1_sync(id self, SEL _cmd, double h) {
    NSInteger seq = ++gF1SeqCounter;
    gF1TL()->depth++;
    if (gF1TL()->depth == 1) {
        gF1TL()->seq = seq;      // 最外层进入：绑定本次 seq
        gF1TL()->ctrl = self;
        gF1SyncDepth = 1;
        gF1WinSeq = seq;
    } else {
        gF1SyncDepth = gF1TL()->depth;
    }
    BHLog(@"[BHProbeR28] probe SYNC enter seq=%ld self=%p h=%.3f thread=%s depth=%d",
          (long)seq, (__bridge void *)self, h,
          ([[NSThread currentThread] isMainThread] ? "main" : "bg"), gF1TL()->depth);
    if (gF1_sync) gF1_sync(self, _cmd, h);
    BHLog(@"[BHProbeR28] probe SYNC exit seq=%ld self=%p depth=%d", (long)seq, (__bridge void *)self, gF1TL()->depth);
    gF1TL()->depth--;
    if (gF1TL()->depth <= 0) {          // 只有最外层 exit 才清零（F2）
        gF1TL()->depth = 0;
        gF1TL()->seq = 0;
        gF1TL()->ctrl = nil;
        gF1SyncDepth = 0;
        gF1WinSeq = 0;
    }
}

#pragma mark - SETHEIGHT（F1：只在本类加）

static void (*gF1_setHeightOrig)(id, SEL, double) = NULL;

static void f1_setHeight(id self, SEL _cmd, double h) {
    int inside = (gF1TL()->depth > 0);
    NSInteger seq = inside ? gF1TL()->seq : 0;      // 窗口外：seq 记 0（§2.2 二选一，本轮取“记 0”）
    BHLog(@"[BHProbeR28] probe SETHEIGHT enter seq=%ld recv=%p cls=%s h=%.3f insideChain=%d thread=%s",
          (long)seq, (__bridge void *)self, [NSStringFromClass([self class]) UTF8String], h, inside ? 1 : 0,
          ([[NSThread currentThread] isMainThread] ? "main" : "bg"));
    if (gF1_setHeightOrig) gF1_setHeightOrig(self, _cmd, h);
    BHLog(@"[BHProbeR28] probe SETHEIGHT exit seq=%ld recv=%p", (long)seq, (__bridge void *)self);
}

#pragma mark - 安装工具

static BOOL P2F1DefinesSelf(Class cls, SEL sel, Method *out) {
    unsigned int n = 0;
    Method *list = class_copyMethodList(cls, &n);
    BOOL found = NO;
    for (unsigned int i = 0; i < n; i++) {
        if (method_getName(list[i]) == sel) {
            if (out) *out = list[i];
            found = YES;
            break;
        }
    }
    if (list) free(list);
    return found;
}

// 通用实例方法安装（本类已有该方法：只替换本类这条 Method）
static BOOL P2F1InstallOwn(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *origOut, NSString *label) {
    SEL sel = NSSelectorFromString(selName);
    if (!cls) { BHLog(@"[BHProbeR28] install %@ installed=0 reason=class absent", label); return NO; }
    Method m = class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = P2F1Norm(enc), *ne = P2F1Norm([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHProbeR28] install %@ expected=%@ actual=%@ sim_match=0 installed=0 reason=encoding/selector mismatch",
              label, expect, enc ? @(enc) : @"(null)");
        return NO;
    }
    Method own = NULL;
    BOOL defines = P2F1DefinesSelf(cls, sel, &own);
    IMP cur = method_getImplementation(m);
    {
        uintptr_t sl = 0; const char *mp = NULL;
        BOOL mainOK = P2F1MainImageSlide(&sl, &mp);
        BOOL normOK = NO; long long norm = P2F1NormIMP(cur, &normOK);
        BHLog(@"[BHProbeR28] install %@ resolved_imp=%p slide=0x%llx main_image=%@ slide_ok=%d norm_addr=0x%llx norm_ok=%d static_imp_match=%d enc=%s definesSelf=%d",
              label, (void *)cur, (unsigned long long)sl, (mp ? [NSString stringWithUTF8String:mp] : @"(none)"),
              mainOK ? 1 : 0, (unsigned long long)(normOK ? norm : 0), normOK ? 1 : 0,
              (normOK && (uintptr_t)norm == 0x10192cfacULL) ? 1 : 0, enc, defines ? 1 : 0);
    }
    if (!defines) {
        // 继承来的：必须 class_addMethod 在本类加（严禁对继承 Method 做 setImplementation）
        if (class_addMethod(cls, sel, repl, enc)) {
            if (origOut && *origOut == NULL) *origOut = cur;
            BHLog(@"[BHProbeR28] install %@ installed=1 via class_addMethod (own=false) scope=%@ and subclasses", label,
                  NSStringFromClass(cls));
            return YES;
        }
        BHLog(@"[BHProbeR28] install %@ installed=0 reason=class_addMethod failed", label);
        return NO;
    }
    if (origOut && *origOut == NULL) *origOut = cur;
    method_setImplementation(own, repl);
    BHLog(@"[BHProbeR28] install %@ installed=1 via method_setImplementation on own Method (own=true)", label);
    return YES;
}

void BHProbeRev28F1Install(void) {
    Class subVC = NSClassFromString(@"BDNearbyMakeFriendsSubPageController");
    Class hdr = NSClassFromString(@"BDNearbyHeaderView");
    BHLog(@"[BHProbeR28] probe install begin build=074R28A1F3 subVC=%@ hdr=%@", subVC ? @"ok" : @"absent",
          hdr ? @"ok" : @"absent");

    // ---- SYNC ----
    P2F1InstallOwn(subVC, @"synchronizeTopHeaderWithHeight:", @"v@:d", (IMP)f1_sync, (IMP *)&gF1_sync, @"R28.SYNC");

    // ---- SETHEIGHT：先运行时解析，再只在本类加 ----
    if (!hdr) {
        BHLog(@"[BHProbeR28] install R28.SETHEIGHT installed=0 reason=BDNearbyHeaderView absent");
    } else {
        SEL sel = NSSelectorFromString(@"setHeight:");
        Method resolved = class_getInstanceMethod(hdr, sel);
        IMP imp = class_getMethodImplementation(hdr, sel);
        const char *enc = resolved ? method_getTypeEncoding(resolved) : NULL;
        Method own = NULL;
        BOOL defines = P2F1DefinesSelf(hdr, sel, &own);
        {
            uintptr_t sl = 0; const char *mp = NULL;
            BOOL mainOK = P2F1MainImageSlide(&sl, &mp);
            BOOL normOK = NO; long long norm = P2F1NormIMP(imp, &normOK);
            BHLog(@"[BHProbeR28] probe SETHEIGHT resolve class=BDNearbyHeaderView sel=setHeight: resolved_imp=%p slide=0x%llx main_image=%@ slide_ok=%d norm_addr=0x%llx norm_ok=%d static_imp_match=%d enc=string(%s) definesSelf=%d",
                  (void *)imp, (unsigned long long)sl, (mp ? [NSString stringWithUTF8String:mp] : @"(none)"),
                  mainOK ? 1 : 0, (unsigned long long)(normOK ? norm : 0), normOK ? 1 : 0,
                  (normOK && (uintptr_t)norm == 0x10192cfacULL) ? 1 : 0, enc ? enc : "(null)", defines ? 1 : 0);
        }
        NSString *na = P2F1Norm(enc), *ne = P2F1Norm("v@:d");
        BOOL sim = (na && ne && [na isEqualToString:ne]);
        BHLog(@"[BHProbeR28] probe SETHEIGHT expect=v@:d actual=%@ sim_match=%d", enc ? @(enc) : @"(null)", sim ? 1 : 0);
        {
            BOOL normOK = NO; long long norm = P2F1NormIMP(imp, &normOK);
            BHLog(@"[BHProbeR28] probe SETHEIGHT static_imp_match_note norm_ok=%d norm_addr=0x%llx vs_static=0x10192cfac result=%d",
                  normOK ? 1 : 0, (unsigned long long)(normOK ? norm : 0),
                  (normOK && (uintptr_t)norm == 0x10192cfacULL) ? 1 : 0);
        }
        if (!resolved || !sim) {
            BHLog(@"[BHProbeR28] install R28.SETHEIGHT installed=0 reason=resolve/encoding failed -> STOPPED (no fallback class)");
        } else if (!defines) {
            if (class_addMethod(hdr, sel, (IMP)f1_setHeight, enc)) {
                gF1_setHeightOrig = (void (*)(id, SEL, double))imp;   // orig = 解析到的实现（继承/分类来的）
                BHLog(@"[BHProbeR28] install R28.SETHEIGHT installed=1 via class_addMethod(BDNearbyHeaderView) own=false orig=%p scope=BDNearbyHeaderView and subclasses",
                      (void *)imp);
            } else {
                BHLog(@"[BHProbeR28] install R28.SETHEIGHT installed=0 reason=class_addMethod failed");
            }
        } else {
            gF1_setHeightOrig = (void (*)(id, SEL, double))imp;
            method_setImplementation(own, (IMP)f1_setHeight);
            BHLog(@"[BHProbeR28] install R28.SETHEIGHT installed=1 via method_setImplementation(own Method) orig=%p",
                  (void *)imp);
        }
    }

    // ---- bd_setFrame: 继续停装（§3.2）：不装、不改、不探测 ----
    BHLog(@"[BHProbeR28] probe BDSETFRAME installed=0 reason=STOPPED per task 3.1(a)/6(6) - owner would be a generic class; owner_probe NOT run this round, no raw log line exists");

    BHLog(@"[BHProbeR28] probe install end build=074R28A1F3 active={R28.SYNC, R28.SETHEIGHT}");
}