// FLEXTest — FLEX Stage 1 最小真机验证 tweak
// 只做四件事：入口日志 + 红色 FLEX 测试球（可拖动，单击 toggle）+ dlopen(两条候选路径) + showExplorer/hideExplorer
// 不写任何 replacement、不 hook 任何 BD* 类、不碰网络、不碰面板、不碰开关；FLEX 源码不参与编译。
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <dlfcn.h>

#pragma mark - 日志（独立文件 BHFlexTest.log，与主插件 BHOverlay.log 分开）

static NSString *BHFTLogPath(void) {
    static NSString *p = nil;
    if (!p) {
        NSString *docs = [NSHomeDirectory() stringByAppendingPathComponent:@"Documents"];
        [[NSFileManager defaultManager] createDirectoryAtPath:docs withIntermediateDirectories:YES attributes:nil error:NULL];
        p = [docs stringByAppendingPathComponent:@"BHFlexTest.log"];
    }
    return p;
}

static void BHFTLog(NSString *fmt, ...) {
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
    if (!fh) {
        [d writeToFile:path atomically:YES];
    } else {
        @try { [fh seekToEndOfFile]; [fh writeData:d]; } @finally { [fh closeFile]; }
    }
    NSLog(@"[BHFlexTest] %@", msg);
}

#pragma mark - FLEXManager 最小声明（不引入 FLEX 头文件，零链接依赖）

@interface FLEXManager : NSObject
+ (instancetype)sharedManager;
- (void)showExplorer;
- (void)hideExplorer;
@end

#pragma mark - 测试球

static UIWindow *gFTWindow = nil;
static BOOL gFTShown = NO;
static BOOL gFTLoaded = NO;
static BOOL gFTDragging = NO;

static void *BHFTTryDlopen(NSString *path) {
    BHFTLog(@"[BHFlexTest] dlopen try %@", path);
    void *h = dlopen([path fileSystemRepresentation], RTLD_NOW);
    if (h) {
        BHFTLog(@"[BHFlexTest] dlopen ok %p", h);
    } else {
        const char *err = dlerror();
        BHFTLog(@"[BHFlexTest] dlopen fail %s", err ? err : "(null)");
    }
    return h;
}

// 候选 A：与本 tweak dylib 同目录
static NSString *BHFTNeighborPath(void) {
    Dl_info info;
    memset(&info, 0, sizeof(info));
    if (dladdr((void *)&BHFTTryDlopen, &info) == 0 || !info.dli_fname) return nil;
    NSString *selfPath = [NSString stringWithUTF8String:info.dli_fname];
    return [[selfPath stringByDeletingLastPathComponent] stringByAppendingPathComponent:@"libFLEX.dylib"];
}

// 候选 B：FLEXLoader 老路（rootful 越狱路径，自签环境多半不通，只作为"试过、记过"）
static NSString *BHFTLegacyPath(void) {
    return @"/Library/Application Support/FLEXLoader/libFLEX.dylib";
}

static void BHFTToggle(void) {
    BHFTLog(@"[BHFlexTest] ball tap");
    if (!gFTLoaded) {
        NSString *pA = BHFTNeighborPath();
        if (pA) {
            if (BHFTTryDlopen(pA)) { gFTLoaded = YES; }
        } else {
            BHFTLog(@"[BHFlexTest] dlopen fail dladdr() 未取到自身路径（候选 A 不可用）");
        }
        if (!gFTLoaded) {
            NSString *pB = BHFTLegacyPath();
            if (BHFTTryDlopen(pB)) { gFTLoaded = YES; }
        }
    }
    Class fm = objc_getClass("FLEXManager");
    if (!fm) {
        BHFTLog(@"[BHFlexTest] FLEXManager nil");
        return;
    }
    BHFTLog(@"[BHFlexTest] FLEXManager got");
    id mgr = ((id (*)(id, SEL))objc_msgSend)((id)fm, @selector(sharedManager));
    if (!mgr) { BHFTLog(@"[BHFlexTest] FLEXManager nil (sharedManager 返回 nil)"); return; }
    if (!gFTShown) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id v = [ud objectForKey:@"flex_networkObserverEnabled"];
        BHFTLog(@"[BHFlexTest] networkObserverEnabled=%d", v ? ([v boolValue] ? 1 : 0) : 0);
        dispatch_async(dispatch_get_main_queue(), ^{
            BHFTLog(@"[BHFlexTest] showExplorer called");
            ((void (*)(id, SEL))objc_msgSend)(mgr, @selector(showExplorer));
        });
        gFTShown = YES;
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{
            BHFTLog(@"[BHFlexTest] hideExplorer called");
            ((void (*)(id, SEL))objc_msgSend)(mgr, @selector(hideExplorer));
        });
        gFTShown = NO;
    }
}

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
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onTap:)];
        [self addGestureRecognizer:tap];
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPan:)];
        [self addGestureRecognizer:pan];
    }
    return self;
}
- (void)onTap:(UITapGestureRecognizer *)g {
    if (gFTDragging) return;
    BHFTToggle();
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
    } else if (g.state == UIGestureRecognizerStateEnded || g.state == UIGestureRecognizerStateCancelled) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            gFTDragging = NO;
        });
    }
}
@end

static UIWindowScene *BHFTActiveScene(void) {
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]] && s.activationState == UISceneActivationStateForegroundActive) {
            return (UIWindowScene *)s;
        }
    }
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) return (UIWindowScene *)s;
    }
    return nil;
}

static void BHFTCreateBall(void) {
    if (gFTWindow) return;
    UIWindowScene *scene = BHFTActiveScene();
    UIWindow *w = nil;
    if (scene) w = [[UIWindow alloc] initWithWindowScene:scene];
    else w = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    CGRect scr = [UIScreen mainScreen].bounds;
    w.frame = CGRectMake(CGRectGetWidth(scr) - 60.0, CGRectGetHeight(scr) - 120.0, 40.0, 40.0);
    w.windowLevel = UIWindowLevelAlert + 1.0;   // 2001
    w.backgroundColor = [UIColor clearColor];
    w.rootViewController = [[UIViewController alloc] init];
    w.rootViewController.view.backgroundColor = [UIColor clearColor];
    BHFlexBallView *ball = [[BHFlexBallView alloc] initWithFrame:CGRectMake(0, 0, 40, 40)];
    [w.rootViewController.view addSubview:ball];
    [w setHidden:NO];
    gFTWindow = w;
    BHFTLog(@"[BHFlexTest] ball created level=%.0f", (double)w.windowLevel);
}

#pragma mark - 入口

%ctor {
    BHFTLog(@"[BHFlexTest] ctor");
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        BHFTCreateBall();
    });
}
