// FlexUniversal — 通用 FLEX 球包装：注任意 App 自动出红球，点球 toggle 汉化 FLEX。
// 复用 flextest 红球+dlopen+i18n，剥宿主专属：不认 bundleId、不依赖宿主特有类。
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <dlfcn.h>
#import "FLEXI18N.h"

#pragma mark - 日志

static NSString *FULogPath(void) {
    static NSString *p = nil;
    if (!p) {
        NSString *docs = [NSHomeDirectory() stringByAppendingPathComponent:@"Documents"];
        [[NSFileManager defaultManager] createDirectoryAtPath:docs withIntermediateDirectories:YES attributes:nil error:NULL];
        p = [docs stringByAppendingPathComponent:@"FlexUniversal.log"];
    }
    return p;
}

#ifdef __cplusplus
extern "C"
#endif
void FULog(NSString *fmt, ...) {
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
    NSString *path = FULogPath();
    NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
    if (!fh) [d writeToFile:path atomically:YES];
    else { @try { [fh seekToEndOfFile]; [fh writeData:d]; } @finally { [fh closeFile]; } }
    NSLog(@"[FlexUniversal] %@", msg);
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
static UILabel *gFTBallLabel = nil;
static UIView *gFTBallView = nil;
static int gFUBallTries = 0;

#pragma mark - 窗口工具（只读 + 调用侧改 frame，不碰 FLEX 类）

static NSString *FUDescWindow(UIWindow *w) {
    if (!w) return @"nil";
    return [NSString stringWithFormat:@"cls=%@ frame=%@ level=%.1f hidden=%d key=%d",
            NSStringFromClass([w class]), NSStringFromCGRect(w.frame),
            (double)w.windowLevel, w.hidden ? 1 : 0, w.isKeyWindow ? 1 : 0];
}

static void FUDumpWindows(NSString *tag) {
    NSArray<UIWindow *> *ws = [UIApplication sharedApplication].windows;
    FULog(@"[FlexUniversal] %@ windowCount=%lu", tag, (unsigned long)ws.count);
    for (UIWindow *w in ws) {
        FULog(@"[FlexUniversal] %@ win %@", tag, FUDescWindow(w));
    }
    UIWindow *kw = [UIApplication sharedApplication].keyWindow;
    FULog(@"[FlexUniversal] %@ appKeyWindow %@", tag, FUDescWindow(kw));
}

static UIWindow *FUFullscreenHostWindow(void) {
    CGRect scr = [UIScreen mainScreen].bounds;
    UIWindow *best = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if (w == gFTWindow || w.hidden || w.alpha < 0.01) continue;
        if ([NSStringFromClass([w class]) rangeOfString:@"FLEX"].location != NSNotFound) continue;
        if (fabs(w.bounds.size.width - scr.size.width) > 1.0) continue;
        if (fabs(w.bounds.size.height - scr.size.height) > 1.0) continue;
        if (!w.rootViewController) continue;
        if (w.isKeyWindow) return w;
        if (!best) best = w;
    }
    return best;
}

static UIWindow *FUExplorerWindow(id mgr) {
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

static UIWindowScene *FUSceneForWindow(UIWindow *w) {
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

static UIView *FUFindByClassContains(UIView *root, NSString *needle) {
    if (!root) return nil;
    if ([NSStringFromClass([root class]) rangeOfString:needle].location != NSNotFound) return root;
    for (UIView *s in root.subviews) {
        UIView *hit = FUFindByClassContains(s, needle);
        if (hit) return hit;
    }
    return nil;
}

#pragma mark - 修法 B：UIGlassEffect → UIBlurEffect

static int FUReplaceGlass(UIView *v, NSMutableArray<NSString *> *befores) {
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
    for (UIView *s in v.subviews) n += FUReplaceGlass(s, befores);
    return n;
}

static void FUFixGlass(id mgr, NSString *tag) {
    UIWindow *ew = FUExplorerWindow(mgr);
    if (!ew) { FULog(@"[FlexUniversal] %@ glass replaced count=0 (no explorerWindow)", tag); return; }
    NSMutableArray<NSString *> *befores = [NSMutableArray array];
    int n = FUReplaceGlass(ew, befores);
    if (n == 0) {
        FULog(@"[FlexUniversal] %@ glass replaced count=0 (no UIGlassEffect found)", tag);
    } else {
        FULog(@"[FlexUniversal] %@ glass replaced count=%d before=%@ after=UIBlurEffect(SystemMaterial)",
                tag, n, [befores componentsJoinedByString:@","]);
    }
}

#pragma mark - show 后日志

static void FUDumpExplorer(id mgr, NSString *tag) {
    UIWindow *ew = FUExplorerWindow(mgr);
    if (!ew) { FULog(@"[FlexUniversal] %@ explorerWindow=nil", tag); return; }
    FULog(@"[FlexUniversal] %@ explorerWindow.frame=%@", tag, NSStringFromCGRect(ew.frame));
    id vc = nil;
    @try { vc = [mgr valueForKey:@"explorerViewController"]; } @catch (__unused NSException *e) {}
    UIView *v = nil;
    @try { v = [vc valueForKey:@"view"]; } @catch (__unused NSException *e) {}
    if ([v isKindOfClass:[UIView class]]) {
        FULog(@"[FlexUniversal] %@ explorerVC.view.bounds=%@ safeArea=%@",
                tag, NSStringFromCGRect(v.bounds), NSStringFromUIEdgeInsets(v.safeAreaInsets));
    } else {
        FULog(@"[FlexUniversal] %@ explorerVC.view=nil", tag);
    }
    UIView *tb = FUFindByClassContains(ew, @"FLEXExplorerToolbar");
    if (tb) {
        FULog(@"[FlexUniversal] %@ toolbar cls=%@ frame=%@", tag, NSStringFromClass([tb class]), NSStringFromCGRect(tb.frame));
        id items = nil;
        @try { items = [tb valueForKey:@"toolbarItems"]; } @catch (__unused NSException *e) {}
        if ([items isKindOfClass:[NSArray class]]) {
            NSInteger i = 0;
            for (id it in (NSArray *)items) {
                if ([it isKindOfClass:[UIView class]]) {
                    FULog(@"[FlexUniversal] %@ toolbar item[%ld] cls=%@ frame=%@", tag, (long)i,
                            NSStringFromClass([(UIView *)it class]), NSStringFromCGRect(((UIView *)it).frame));
                }
                i++;
            }
        } else {
            FULog(@"[FlexUniversal] %@ toolbarItems=nil", tag);
        }
        id dh = nil;
        @try { dh = [tb valueForKey:@"dragHandle"]; } @catch (__unused NSException *e) {}
        if ([dh isKindOfClass:[UIView class]]) {
            FULog(@"[FlexUniversal] %@ dragHandle frame=%@", tag, NSStringFromCGRect(((UIView *)dh).frame));
        } else {
            FULog(@"[FlexUniversal] %@ dragHandle=nil", tag);
        }
    } else {
        FULog(@"[FlexUniversal] %@ toolbar=nil", tag);
    }
}

#pragma mark - dlopen

static void *FUTryDlopen(NSString *path) {
    FULog(@"[FlexUniversal] dlopen try %@", path);
    void *h = dlopen([path fileSystemRepresentation], RTLD_NOW);
    if (h) FULog(@"[FlexUniversal] dlopen ok %p", h);
    else {
        const char *err = dlerror();
        FULog(@"[FlexUniversal] dlopen fail %s", err ? err : "(null)");
    }
    return h;
}

static NSString *FUNeighborPath(void) {
    Dl_info info;
    memset(&info, 0, sizeof(info));
    if (dladdr((void *)&FUTryDlopen, &info) == 0 || !info.dli_fname) return nil;
    NSString *selfPath = [NSString stringWithUTF8String:info.dli_fname];
    return [[selfPath stringByDeletingLastPathComponent] stringByAppendingPathComponent:@"libFLEX.dylib"];
}

static NSString *FULegacyPath(void) {
    return @"/Library/Application Support/FLEXLoader/libFLEX.dylib";
}

#pragma mark - toggle（以实际状态为准）

static BOOL FUExplorerIsFullscreen(UIWindow *ew) {
    if (!ew) return NO;
    CGRect scr = [UIScreen mainScreen].bounds;
    return fabs(ew.frame.size.width - scr.size.width) <= 1.0 && fabs(ew.frame.size.height - scr.size.height) <= 1.0;
}

static void FUShow(void) {
    if (!gFTLoaded && objc_getClass("FLEXManager")) {
        // 单文件版：FLEX 已静态编入本 dylib，类在进程里，无需 dlopen 第二个文件
        gFTLoaded = YES;
        FULog(@"[FlexUniversal] FLEXManager already in-process (single-file build), skip dlopen");
    }
    if (!gFTLoaded) {
        NSString *pA = FUNeighborPath();
        if (pA) { if (FUTryDlopen(pA)) gFTLoaded = YES; }
        else FULog(@"[FlexUniversal] dlopen fail dladdr() 未取到自身路径（候选 A 不可用）");
        if (!gFTLoaded) { if (FUTryDlopen(FULegacyPath())) gFTLoaded = YES; }
    }
    Class fm = objc_getClass("FLEXManager");
    if (!fm) {
        FULog(@"[FlexUniversal] FLEXManager nil（libFLEX.dylib 未加载成功，检查两文件是否同目录）");
        if (gFTBallView) gFTBallView.backgroundColor = [UIColor grayColor];
        if (gFTBallLabel) gFTBallLabel.text = @"ERR";
        return;
    }
    if (gFTBallView) gFTBallView.backgroundColor = [UIColor colorWithRed:0.85 green:0.10 blue:0.10 alpha:0.92];
    if (gFTBallLabel) gFTBallLabel.text = @"FLEX";
    FULog(@"[FlexUniversal] FLEXManager got");
    id mgr = ((id (*)(id, SEL))objc_msgSend)((id)fm, @selector(sharedManager));
    if (!mgr) { FULog(@"[FlexUniversal] FLEXManager nil (sharedManager 返回 nil)"); return; }


    // §1.1 第 1 组：show 前窗口清单
    FUDumpWindows(@"pre-show");
    // §1.1 第 2 条：explorerWindow 是否已创建
    // 注意：这里**不能**调 KVC 取 explorerWindow——那会触发懒加载，等于替 A1 提前把它建出来。
    // 只扫 UIApplication.windows 里已有的 FLEXWindow（纯只读，不创建）。
    UIWindow *ewBefore = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if ([NSStringFromClass([w class]) rangeOfString:@"FLEXWindow"].location != NSNotFound) { ewBefore = w; break; }
    }
    FULog(@"[FlexUniversal] pre-show explorerWindow created=%d frame=%@",
            ewBefore ? 1 : 0, ewBefore ? NSStringFromCGRect(ewBefore.frame) : @"nil");

    // 修法 A1：把主窗设回 key（必须在第一次访问 explorerWindow 之前）
    UIWindow *host = FUFullscreenHostWindow();
    if (host) {
        [host makeKeyWindow];
        FULog(@"[FlexUniversal] key restored to host window=%@ bounds=%@",
                NSStringFromClass([host class]), NSStringFromCGRect(host.bounds));
    } else {
        FULog(@"[FlexUniversal] key restore failed: no fullscreen host window");
    }

    // 修法 A2：show 前强制重设 explorerWindow.frame（触发懒加载后立刻改）
    UIWindow *ew = FUExplorerWindow(mgr);
    CGRect before = ew ? ew.frame : CGRectZero;
    UIWindowScene *scene = FUSceneForWindow(host ?: [UIApplication sharedApplication].keyWindow);
    CGRect target = scene ? scene.coordinateSpace.bounds : [UIScreen mainScreen].bounds;
    NSString *from = scene ? @"scene" : @"screen";
    if (ew) {
        ew.frame = target;
        if (!ew.windowScene && scene) {
            @try { [ew setValue:scene forKey:@"windowScene"]; } @catch (__unused NSException *e) {}
        }
    }
    FULog(@"[FlexUniversal] explorerWindow frame set to %@ from %@ (before=%@)",
            NSStringFromCGRect(target), from, NSStringFromCGRect(before));

    FULog(@"[FlexUniversal] showExplorer called");
    @try {
        ((void (*)(id, SEL))objc_msgSend)(mgr, @selector(showExplorer));
    } @catch (NSException *e) {
        FULog(@"[FlexUniversal] showExplorer exception %@", e.reason ?: @"(nil)");
        return;   // 失败：不置位，下次点按重试 show
    }

    UIWindow *ewAfter = FUExplorerWindow(mgr);
    BOOL full = FUExplorerIsFullscreen(ewAfter);
    FULog(@"[FlexUniversal] fixA effective=%d frame=%@", full ? 1 : 0,
            ewAfter ? NSStringFromCGRect(ewAfter.frame) : @"nil");

    // §1.1 第 3 组 + 修法 B（立即一次）
    FUDumpExplorer(mgr, @"post-show");
    FUFixGlass(mgr, @"post-show");

    // 下一 runloop 再试一次（工具条可能刚建完）
    __weak id wmgr = mgr;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        id m = wmgr;
        if (!m) return;
        FUDumpExplorer(m, @"post-show+0.3s");
        FUFixGlass(m, @"post-show+0.3s");
    });

    // 汉化：show 成功后启动（0.5s 复扫）；窗口没成全屏就当没成功，不启动
    if (full && ewAfter) FLEXI18NStart(ewAfter);
    else FLEXI18NStop();

    // 以实际状态为准：窗口不全是全屏 → 视为 show 未成功，下次点按重试
    gFTShown = full;
}

static void FUHide(void) {
    Class fm = objc_getClass("FLEXManager");
    if (!fm) {
        FULog(@"[FlexUniversal] FLEXManager nil（libFLEX.dylib 未加载成功，检查两文件是否同目录）");
        if (gFTBallView) gFTBallView.backgroundColor = [UIColor grayColor];
        if (gFTBallLabel) gFTBallLabel.text = @"ERR";
        return;
    }
    if (gFTBallView) gFTBallView.backgroundColor = [UIColor colorWithRed:0.85 green:0.10 blue:0.10 alpha:0.92];
    if (gFTBallLabel) gFTBallLabel.text = @"FLEX";
    id mgr = ((id (*)(id, SEL))objc_msgSend)((id)fm, @selector(sharedManager));
    FULog(@"[FlexUniversal] hideExplorer called");
    @try { ((void (*)(id, SEL))objc_msgSend)(mgr, @selector(hideExplorer)); }
    @catch (NSException *e) { FULog(@"[FlexUniversal] hideExplorer exception %@", e.reason ?: @"(nil)"); }
    FLEXI18NStop();
    gFTShown = NO;
}

#pragma mark - 测试球

@interface FUBallView : UIView
@end

@implementation FUBallView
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
        gFTBallLabel = l;
        [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onTap:)]];
        [self addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPan:)]];
    }
    return self;
}
- (void)onTap:(UITapGestureRecognizer *)g {
    if (gFTDragging) return;
    FULog(@"[FlexUniversal] ball tap");
    dispatch_async(dispatch_get_main_queue(), ^{
        if (gFTShown) FUHide(); else FUShow();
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

static UIWindowScene *FUActiveScene(void) {
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]] && s.activationState == UISceneActivationStateForegroundActive)
            return (UIWindowScene *)s;
    }
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) return (UIWindowScene *)s;
    }
    return nil;
}

static void FUCreateBall(void) {
    if (gFTWindow) return;
    UIWindowScene *scene = FUActiveScene();
    UIWindow *w = scene ? [[UIWindow alloc] initWithWindowScene:scene]
                        : [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    CGRect scr = [UIScreen mainScreen].bounds;
    w.frame = CGRectMake(CGRectGetWidth(scr) - 60.0, CGRectGetHeight(scr) - 120.0, 40.0, 40.0);
    w.windowLevel = UIWindowLevelAlert + 1.0;
    w.backgroundColor = [UIColor clearColor];
    w.rootViewController = [[UIViewController alloc] init];
    w.rootViewController.view.backgroundColor = [UIColor clearColor];
    gFTBallView = [[FUBallView alloc] initWithFrame:CGRectMake(0, 0, 40, 40)];
    [w.rootViewController.view addSubview:gFTBallView];
    [w setHidden:NO];
    gFTWindow = w;
    FULog(@"[FlexUniversal] ball created level=%.0f", (double)w.windowLevel);
}

static void FUTryCreateBall(void) {
    @try {
        if (gFTWindow) return;
        if (!FUActiveScene() && gFUBallTries < 60) {
            gFUBallTries++;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{ FUTryCreateBall(); });
            return;
        }
        FUCreateBall();
    } @catch (NSException *e) {
        FULog(@"[FlexUniversal] ball create exception %@", e.reason ?: @"(nil)");
    }
}

__attribute__((constructor)) static void FUInit(void) {
    @try {
        FULog(@"[FlexUniversal] ctor host=%@", [[NSBundle mainBundle] bundleIdentifier] ?: @"?");
        [[NSNotificationCenter defaultCenter] addObserverForName:UISceneDidActivateNotification
            object:nil queue:[NSOperationQueue mainQueue]
            usingBlock:^(__unused NSNotification *n) { FUTryCreateBall(); }];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ FUTryCreateBall(); });
    } @catch (NSException *e) {}
}
