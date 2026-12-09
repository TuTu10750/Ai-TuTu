//
//  BHFlex.m — FLEX 融合进 BluedHush 主插件（074 REV22）
//  从 projects/flextest 原样移植：球 + dlopen + 修法 A/B + 全汉化。
//  入口改由面板开关 BHSwitch_flex_debug 控制；开关关=球消失（FLEX 若开着先收起）。
//  不改 FLEX 源码、不重编 libFLEX；日志仍写 Documents/BHFlexTest.log，前缀 [BHFlexTest] 不变。
//
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <dlfcn.h>
#import "FLEXI18N.h"

static void (*gBHPanelCollapseFn)(void);   // 前向声明（定义在后面接口段）

#pragma mark - 日志

static NSString *BHFTLogPath(void) {
    static NSString *p = nil;
    if (!p) {
        NSString *docs = [NSHomeDirectory() stringByAppendingPathComponent:@"Documents"];
        [[NSFileManager defaultManager] createDirectoryAtPath:docs withIntermediateDirectories:YES attributes:nil error:NULL];
        p = [docs stringByAppendingPathComponent:@"BHFlexTest.log"];
    }
    return p;
}

#ifdef __cplusplus
extern "C"
#endif
void BHFTLog(NSString *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:ap];
    va_end(ap);
    NSDateFormatter *df = [[NSDateFormatter alloc] init];
    df.dateFormat = @"yyyy-MM-dd HH:mm:ss";
    NSString *line = [NSString stringWithFormat:@"[%@] [%@] %@\n",
                      [df stringFromDate:[NSDate date]],
                      [[NSProcessInfo processInfo] processName], msg];
    NSData *d = [line dataUsingEncoding:NSUTF8StringEncoding];
    NSString *path = BHFTLogPath();
    NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
    if (!fh) [d writeToFile:path atomically:YES];
    else { @try { [fh seekToEndOfFile]; [fh writeData:d]; } @finally { [fh closeFile]; } }
    NSLog(@"[BHFlexTest] %@", msg);
}

#pragma mark - FLEXManager 最小声明

@interface FLEXManager : NSObject
+ (instancetype)sharedManager;
- (void)showExplorer;
- (void)hideExplorer;
@end

#pragma mark - 状态

static UIWindow *gFTWindow = nil;
static BOOL gFTShown = NO;
static BOOL gFTLoaded = NO;
static BOOL gFTDragging = NO;

#pragma mark - 窗口工具（只读 + 调用侧改 frame，不碰 FLEX 类）

static NSString *BHFTDescWindow(UIWindow *w) {
    if (!w) return @"nil";
    return [NSString stringWithFormat:@"cls=%@ frame=%@ level=%.1f hidden=%d key=%d",
            NSStringFromClass([w class]), NSStringFromCGRect(w.frame),
            (double)w.windowLevel, w.hidden ? 1 : 0, w.isKeyWindow ? 1 : 0];
}

static void BHFTDumpWindows(NSString *tag) {
    NSArray<UIWindow *> *ws = [UIApplication sharedApplication].windows;
    BHFTLog(@"[BHFlexTest] %@ windowCount=%lu", tag, (unsigned long)ws.count);
    for (UIWindow *w in ws) {
        BHFTLog(@"[BHFlexTest] %@ win %@", tag, BHFTDescWindow(w));
    }
    UIWindow *kw = [UIApplication sharedApplication].keyWindow;
    BHFTLog(@"[BHFlexTest] %@ appKeyWindow %@", tag, BHFTDescWindow(kw));
}

static UIWindow *BHFTFullscreenHostWindow(void) {
    CGRect scr = [UIScreen mainScreen].bounds;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if (w.hidden || w.alpha < 0.01) continue;
        if (fabs(w.bounds.size.width - scr.size.width) > 1.0) continue;
        if (fabs(w.bounds.size.height - scr.size.height) > 1.0) continue;
        NSString *cls = NSStringFromClass([w.rootViewController class]);
        if ([cls rangeOfString:@"Blued"].location != NSNotFound ||
            [cls rangeOfString:@"Tabbar"].location != NSNotFound) return w;
    }
    return nil;
}

static UIWindow *BHFTExplorerWindow(id mgr) {
    if (!mgr) return nil;
    @try {
        id w = [mgr valueForKey:@"explorerWindow"];
        if ([w isKindOfClass:[UIWindow class]]) return (UIWindow *)w;
    } @catch (__unused NSException *e) {}
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if ([NSStringFromClass([w class]) rangeOfString:@"FLEXWindow"].location != NSNotFound) return w;
    }
    return nil;
}

static UIWindowScene *BHFTSceneForWindow(UIWindow *w) {
    if (w.windowScene) return w.windowScene;
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]] && s.activationState == UISceneActivationStateForegroundActive)
            return (UIWindowScene *)s;
    }
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) return (UIWindowScene *)s;
    }
    return nil;
}

static UIView *BHFTFindByClassContains(UIView *root, NSString *needle) {
    if (!root) return nil;
    if ([NSStringFromClass([root class]) rangeOfString:needle].location != NSNotFound) return root;
    for (UIView *s in root.subviews) {
        UIView *hit = BHFTFindByClassContains(s, needle);
        if (hit) return hit;
    }
    return nil;
}

#pragma mark - 修法 B：UIGlassEffect → UIBlurEffect

static int BHFTReplaceGlass(UIView *v, NSMutableArray<NSString *> *befores) {
    int n = 0;
    if ([v isKindOfClass:[UIVisualEffectView class]]) {
        UIVisualEffectView *ev = (UIVisualEffectView *)v;
        NSString *cls = ev.effect ? NSStringFromClass([ev.effect class]) : @"nil";
        if ([cls rangeOfString:@"Glass"].location != NSNotFound) {
            [befores addObject:cls];
            ev.effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
            n++;
        }
    }
    for (UIView *s in v.subviews) n += BHFTReplaceGlass(s, befores);
    return n;
}

static void BHFTFixGlass(id mgr, NSString *tag) {
    UIWindow *ew = BHFTExplorerWindow(mgr);
    if (!ew) { BHFTLog(@"[BHFlexTest] %@ glass replaced count=0 (no explorerWindow)", tag); return; }
    NSMutableArray<NSString *> *befores = [NSMutableArray array];
    int n = BHFTReplaceGlass(ew, befores);
    if (n == 0) {
        BHFTLog(@"[BHFlexTest] %@ glass replaced count=0 (no UIGlassEffect found)", tag);
    } else {
        BHFTLog(@"[BHFlexTest] %@ glass replaced count=%d before=%@ after=UIBlurEffect(SystemMaterial)",
                tag, n, [befores componentsJoinedByString:@","]);
    }
}

#pragma mark - show 后日志

static void BHFTDumpExplorer(id mgr, NSString *tag) {
    UIWindow *ew = BHFTExplorerWindow(mgr);
    if (!ew) { BHFTLog(@"[BHFlexTest] %@ explorerWindow=nil", tag); return; }
    BHFTLog(@"[BHFlexTest] %@ explorerWindow.frame=%@", tag, NSStringFromCGRect(ew.frame));
    id vc = nil;
    @try { vc = [mgr valueForKey:@"explorerViewController"]; } @catch (__unused NSException *e) {}
    UIView *v = nil;
    @try { v = [vc valueForKey:@"view"]; } @catch (__unused NSException *e) {}
    if ([v isKindOfClass:[UIView class]]) {
        BHFTLog(@"[BHFlexTest] %@ explorerVC.view.bounds=%@ safeArea=%@",
                tag, NSStringFromCGRect(v.bounds), NSStringFromUIEdgeInsets(v.safeAreaInsets));
    } else {
        BHFTLog(@"[BHFlexTest] %@ explorerVC.view=nil", tag);
    }
    UIView *tb = BHFTFindByClassContains(ew, @"FLEXExplorerToolbar");
    if (tb) {
        BHFTLog(@"[BHFlexTest] %@ toolbar cls=%@ frame=%@", tag, NSStringFromClass([tb class]), NSStringFromCGRect(tb.frame));
        id items = nil;
        @try { items = [tb valueForKey:@"toolbarItems"]; } @catch (__unused NSException *e) {}
        if ([items isKindOfClass:[NSArray class]]) {
            NSInteger i = 0;
            for (id it in (NSArray *)items) {
                if ([it isKindOfClass:[UIView class]]) {
                    BHFTLog(@"[BHFlexTest] %@ toolbar item[%ld] cls=%@ frame=%@", tag, (long)i,
                            NSStringFromClass([(UIView *)it class]), NSStringFromCGRect(((UIView *)it).frame));
                }
                i++;
            }
        } else {
            BHFTLog(@"[BHFlexTest] %@ toolbarItems=nil", tag);
        }
        id dh = nil;
        @try { dh = [tb valueForKey:@"dragHandle"]; } @catch (__unused NSException *e) {}
        if ([dh isKindOfClass:[UIView class]]) {
            BHFTLog(@"[BHFlexTest] %@ dragHandle frame=%@", tag, NSStringFromCGRect(((UIView *)dh).frame));
        } else {
            BHFTLog(@"[BHFlexTest] %@ dragHandle=nil", tag);
        }
    } else {
        BHFTLog(@"[BHFlexTest] %@ toolbar=nil", tag);
    }
}

#pragma mark - dlopen

static void *BHFTTryDlopen(NSString *path) {
    BHFTLog(@"[BHFlexTest] dlopen try %@", path);
    void *h = dlopen([path fileSystemRepresentation], RTLD_NOW);
    if (h) BHFTLog(@"[BHFlexTest] dlopen ok %p", h);
    else {
        const char *err = dlerror();
        BHFTLog(@"[BHFlexTest] dlopen fail %s", err ? err : "(null)");
    }
    return h;
}

static NSString *BHFTNeighborPath(void) {
    Dl_info info;
    memset(&info, 0, sizeof(info));
    if (dladdr((void *)&BHFTTryDlopen, &info) == 0 || !info.dli_fname) return nil;
    NSString *selfPath = [NSString stringWithUTF8String:info.dli_fname];
    return [[selfPath stringByDeletingLastPathComponent] stringByAppendingPathComponent:@"libFLEX.dylib"];
}

static NSString *BHFTLegacyPath(void) {
    return @"/Library/Application Support/FLEXLoader/libFLEX.dylib";
}

// 候选 C（S2F2 新增）：deb 实际落盘处（DynamicLibraries）
static NSString *BHFTJBPath(void) {
    return @"/var/jb/Library/MobileSubstrate/DynamicLibraries/libFLEX.dylib";
}

#pragma mark - toggle（以实际状态为准）

static BOOL BHFTExplorerIsFullscreen(UIWindow *ew) {
    if (!ew) return NO;
    CGRect scr = [UIScreen mainScreen].bounds;
    return fabs(ew.frame.size.width - scr.size.width) <= 1.0 && fabs(ew.frame.size.height - scr.size.height) <= 1.0;
}

static void BHFTShow(void) {
    if (!gFTLoaded) {
        NSString *pA = BHFTNeighborPath();
        if (pA) { if (BHFTTryDlopen(pA)) gFTLoaded = YES; }
        else BHFTLog(@"[BHFlexTest] dlopen fail dladdr() 未取到自身路径（候选 A 不可用）");
        if (!gFTLoaded) { if (BHFTTryDlopen(BHFTJBPath())) gFTLoaded = YES; }   // 候选 C：deb 落盘处
        if (!gFTLoaded) { if (BHFTTryDlopen(BHFTLegacyPath())) gFTLoaded = YES; }
    }
    Class fm = objc_getClass("FLEXManager");
    if (!fm) { BHFTLog(@"[BHFlexTest] FLEXManager nil"); return; }
    BHFTLog(@"[BHFlexTest] FLEXManager got");
    id mgr = ((id (*)(id, SEL))objc_msgSend)((id)fm, @selector(sharedManager));
    if (!mgr) { BHFTLog(@"[BHFlexTest] FLEXManager nil (sharedManager 返回 nil)"); return; }

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    id v = [ud objectForKey:@"flex_networkObserverEnabled"];
    BHFTLog(@"[BHFlexTest] networkObserverEnabled=%d", v ? ([v boolValue] ? 1 : 0) : 0);

    // 调研 §4.3：第一次 show 前把 BH* 视图排除在 FLEX 点选之外（只调一次）
    static BOOL gFTSkippedSet = NO;
    if (!gFTSkippedSet) {
        SEL skipSel = NSSelectorFromString(@"setSkippedViewPredicate:");
        if ([fm respondsToSelector:skipSel]) {
            BOOL (^pred)(UIView *) = ^BOOL(UIView *v) {
                return [NSStringFromClass([v class]) hasPrefix:@"BH"];
            };
            ((void (*)(id, SEL, id))objc_msgSend)((id)fm, skipSel, pred);
            gFTSkippedSet = YES;
            BHFTLog(@"[BHFlexTest] skippedViewPredicate set (BH* excluded)");
        } else {
            BHFTLog(@"[BHFlexTest] skippedViewPredicate absent");
        }
    }

    // §1.1 第 1 组：show 前窗口清单
    BHFTDumpWindows(@"pre-show");
    // §1.1 第 2 条：explorerWindow 是否已创建
    // 注意：这里**不能**调 KVC 取 explorerWindow——那会触发懒加载，等于替 A1 提前把它建出来。
    // 只扫 UIApplication.windows 里已有的 FLEXWindow（纯只读，不创建）。
    UIWindow *ewBefore = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if ([NSStringFromClass([w class]) rangeOfString:@"FLEXWindow"].location != NSNotFound) { ewBefore = w; break; }
    }
    BHFTLog(@"[BHFlexTest] pre-show explorerWindow created=%d frame=%@",
            ewBefore ? 1 : 0, ewBefore ? NSStringFromCGRect(ewBefore.frame) : @"nil");

    // 修法 A1：把主窗设回 key（必须在第一次访问 explorerWindow 之前）
    UIWindow *host = BHFTFullscreenHostWindow();
    if (host) {
        [host makeKeyWindow];
        BHFTLog(@"[BHFlexTest] key restored to host window=%@ bounds=%@",
                NSStringFromClass([host class]), NSStringFromCGRect(host.bounds));
    } else {
        BHFTLog(@"[BHFlexTest] key restore failed: no fullscreen host window");
    }

    // 修法 A2：show 前强制重设 explorerWindow.frame（触发懒加载后立刻改）
    UIWindow *ew = BHFTExplorerWindow(mgr);
    CGRect before = ew ? ew.frame : CGRectZero;
    UIWindowScene *scene = BHFTSceneForWindow(host ?: [UIApplication sharedApplication].keyWindow);
    CGRect target = scene ? scene.coordinateSpace.bounds : [UIScreen mainScreen].bounds;
    NSString *from = scene ? @"scene" : @"screen";
    if (ew) {
        ew.frame = target;
        if (!ew.windowScene && scene) {
            @try { [ew setValue:scene forKey:@"windowScene"]; } @catch (__unused NSException *e) {}
        }
    }
    BHFTLog(@"[BHFlexTest] explorerWindow frame set to %@ from %@ (before=%@)",
            NSStringFromCGRect(target), from, NSStringFromCGRect(before));

    BHFTLog(@"[BHFlexTest] showExplorer called");
    @try {
        ((void (*)(id, SEL))objc_msgSend)(mgr, @selector(showExplorer));
    } @catch (NSException *e) {
        BHFTLog(@"[BHFlexTest] showExplorer exception %@", e.reason ?: @"(nil)");
        return;   // 失败：不置位，下次点按重试 show
    }

    UIWindow *ewAfter = BHFTExplorerWindow(mgr);
    BOOL full = BHFTExplorerIsFullscreen(ewAfter);
    BHFTLog(@"[BHFlexTest] fixA effective=%d frame=%@", full ? 1 : 0,
            ewAfter ? NSStringFromCGRect(ewAfter.frame) : @"nil");

    // §1.1 第 3 组 + 修法 B（立即一次）
    BHFTDumpExplorer(mgr, @"post-show");
    BHFTFixGlass(mgr, @"post-show");

    // 下一 runloop 再试一次（工具条可能刚建完）
    __weak id wmgr = mgr;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        id m = wmgr;
        if (!m) return;
        BHFTDumpExplorer(m, @"post-show+0.3s");
        BHFTFixGlass(m, @"post-show+0.3s");
    });

    // 汉化：show 成功后启动（0.5s 复扫）；窗口没成全屏就当没成功，不启动
    if (full && ewAfter) FLEXI18NStart(ewAfter);
    else FLEXI18NStop();

    // 以实际状态为准：窗口不全是全屏 → 视为 show 未成功，下次点按重试
    gFTShown = full;
}

static void BHFTHide(void) {
    Class fm = objc_getClass("FLEXManager");
    if (!fm) { BHFTLog(@"[BHFlexTest] FLEXManager nil"); return; }
    id mgr = ((id (*)(id, SEL))objc_msgSend)((id)fm, @selector(sharedManager));
    BHFTLog(@"[BHFlexTest] hideExplorer called");
    @try { ((void (*)(id, SEL))objc_msgSend)(mgr, @selector(hideExplorer)); }
    @catch (NSException *e) { BHFTLog(@"[BHFlexTest] hideExplorer exception %@", e.reason ?: @"(nil)"); }
    FLEXI18NStop();
    gFTShown = NO;
}

#pragma mark - 测试球

@interface BHFlexBallView : UIView
@end

@implementation BHFlexBallView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = [UIColor colorWithRed:0.85 green:0.10 blue:0.10 alpha:0.92];
        self.layer.cornerRadius = frame.size.width / 2.0;
        self.layer.masksToBounds = YES;
        self.userInteractionEnabled = YES;
        UILabel *l = [[UILabel alloc] initWithFrame:self.bounds];
        l.text = @"FLEX";
        l.textColor = [UIColor whiteColor];
        l.font = [UIFont boldSystemFontOfSize:11];
        l.textAlignment = NSTextAlignmentCenter;
        l.userInteractionEnabled = NO;
        [self addSubview:l];
        [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onTap:)]];
        [self addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPan:)]];
    }
    return self;
}
- (void)onTap:(UITapGestureRecognizer *)g {
    if (gFTDragging) return;
    BHFTLog(@"[BHFlexTest] ball tap");
    if (gBHPanelCollapseFn) gBHPanelCollapseFn();   // 面板开着就先收（与点空白收起同一条路径）
    dispatch_async(dispatch_get_main_queue(), ^{
        if (gFTShown) BHFTHide(); else BHFTShow();
    });
}
- (void)onPan:(UIPanGestureRecognizer *)g {
    UIWindow *w = self.window;
    if (!w) return;
    CGPoint t = [g translationInView:w];
    if (g.state == UIGestureRecognizerStateBegan) {
        gFTDragging = NO;
    } else if (g.state == UIGestureRecognizerStateChanged) {
        if (fabs(t.x) > 4 || fabs(t.y) > 4) gFTDragging = YES;
        CGPoint c = CGPointMake(w.center.x + t.x, w.center.y + t.y);
        CGRect scr = [UIScreen mainScreen].bounds;
        c.x = MIN(MAX(c.x, 24), CGRectGetWidth(scr) - 24);
        c.y = MIN(MAX(c.y, 24), CGRectGetHeight(scr) - 24);
        w.center = c;
        [g setTranslation:CGPointZero inView:w];
    } else {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            gFTDragging = NO;
        });
    }
}
@end

static UIWindowScene *BHFTActiveScene(void) {
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]] && s.activationState == UISceneActivationStateForegroundActive)
            return (UIWindowScene *)s;
    }
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) return (UIWindowScene *)s;
    }
    return nil;
}

static void BHFTCreateBall(void) {
    if (gFTWindow) return;
    UIWindowScene *scene = BHFTActiveScene();
    UIWindow *w = scene ? [[UIWindow alloc] initWithWindowScene:scene]
                        : [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    CGRect scr = [UIScreen mainScreen].bounds;
    w.frame = CGRectMake(CGRectGetWidth(scr) - 60.0, CGRectGetHeight(scr) - 190.0, 40.0, 40.0);   // 上移避开取证球（y H-190..H-150 vs 取证 H-94..H-54）
    w.windowLevel = UIWindowLevelAlert + 1.0;
    w.backgroundColor = [UIColor clearColor];
    w.rootViewController = [[UIViewController alloc] init];
    w.rootViewController.view.backgroundColor = [UIColor clearColor];
    [w.rootViewController.view addSubview:[[BHFlexBallView alloc] initWithFrame:CGRectMake(0, 0, 40, 40)]];
    [w setHidden:NO];
    gFTWindow = w;
    BHFTLog(@"[BHFlexTest] ball created level=%.0f", (double)w.windowLevel);
}

#pragma mark - 对外接口（主插件接线用）

static void (*gBHPanelCollapseFn)(void) = NULL;

void BHFlexSetPanelCollapseFunction(void (*fn)(void)) { gBHPanelCollapseFn = fn; }

BOOL BHFlexIsShown(void) { return gFTShown; }

void BHFlexHide(void) { if (gFTShown) BHFTHide(); }

void BHFlexSetEnabled(BOOL on) {
    BHFTLog(@"[BHFlexTest] switch=%@", on ? @"on" : @"off");
    if (on) {
        BHFTCreateBall();
    } else {
        if (gFTShown) BHFTHide();
        FLEXI18NStop();
        if (gFTWindow) { gFTWindow.hidden = YES; gFTWindow = nil; }
        BHFTLog(@"[BHFlexTest] ball destroyed");
    }
}

BOOL BHFlexSwitchOn(void) {
    id v = [[NSUserDefaults standardUserDefaults] objectForKey:@"BHSwitch_flex_debug"];
    return v ? [v boolValue] : NO;   // 缺省必须是关（BHSettings.m 单独注册 @NO）
}

void BHFlexRestoreIfEnabled(void) {
    BOOL on = BHFlexSwitchOn();
    BHFTLog(@"[BHFlexTest] restore enabled=%d", on ? 1 : 0);
    if (on) BHFTCreateBall();
}
