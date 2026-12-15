//
//  BHVLocBar.m — 076ALBUMCITY14 身边页顶部「位置信息」条
//
//  任务书要求：
//    · 身边页顶部显示位置信息：开关开 = 「虚拟定位」+ 虚拟地址；关 = 「虚拟定位关」+ 真实实时地址
//    · 点击/切换时弹窗提示（开：「位置已更新」；关：「已关闭」+ 选项「自动刷新距离列表」）
//    · 长按位置信息 → 打开地图面板（BHVLocPanelShow）
//
//  实现方式（零侵入）：
//    不改宿主任何视图树 —— 自己建一个浮条挂在 keyWindow 上，
//    用一个 0.5s 的 NSTimer 判断当前顶层 VC 类名是否含 "Nearby"，
//    是则显示并把条贴在安全区顶部，否则隐藏。
//    这样既满足「身边页顶部显示」，又不会像往宿主视图里塞东西那样引起布局问题。
//
#import <MapKit/MapKit.h>
#import <CoreLocation/CoreLocation.h>
#import "BHVLocPanel.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
extern BOOL BHSwitchEnabled(NSString *key);
extern void BHSetSwitch(NSString *key, BOOL on);

@interface BHVLocBarView : UIView
@property (nonatomic, strong) UILabel *label;
@property (nonatomic, strong) UIView *dot;
@end

@implementation BHVLocBarView
- (instancetype)initWithFrame:(CGRect)f {
    if (self = [super initWithFrame:f]) {
        // 076ALBUMCITY18：真机要求「无底色」——完全透明，靠文字阴影保证在深色/浅色背景上都可读
        self.backgroundColor = [UIColor clearColor];
        self.layer.cornerRadius = 0;
        self.userInteractionEnabled = YES;

        _dot = [[UIView alloc] initWithFrame:CGRectMake(10, 9, 8, 8)];
        _dot.layer.cornerRadius = 4;
        _dot.layer.shadowColor = [UIColor blackColor].CGColor;
        _dot.layer.shadowOpacity = 0.5;
        _dot.layer.shadowRadius = 1.0;
        _dot.layer.shadowOffset = CGSizeZero;
        [self addSubview:_dot];

        // 076ALBUMCITY15：照截图改成两行——第一行状态、第二行地址
        _label = [[UILabel alloc] initWithFrame:CGRectMake(22, 1, f.size.width - 28, f.size.height - 2)];
        _label.font = [UIFont systemFontOfSize:10 weight:UIFontWeightRegular];
        _label.textColor = [UIColor whiteColor];   // 深色界面下用白字；_dot 区分状态
        _label.numberOfLines = 2;
        _label.lineBreakMode = NSLineBreakByTruncatingTail;
        // 透明底色 → 用双向阴影保证可读性
        _label.layer.shadowColor = [UIColor blackColor].CGColor;
        _label.layer.shadowOpacity = 0.55;
        _label.layer.shadowRadius = 1.2;
        _label.layer.shadowOffset = CGSizeZero;
        [self addSubview:_label];

        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped:)];
        [self addGestureRecognizer:tap];
        UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(longPressed:)];
        lp.minimumPressDuration = 0.45;
        [self addGestureRecognizer:lp];
    }
    return self;
}
- (void)tapped:(id)s {
    BHVLocBarToggle(BHSwitchEnabled(BHKeyVirtualLocation) ? NO : YES);
}
- (void)longPressed:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) return;
    BHLog(@"[BHVLoc] bar long-press -> open panel");
    BHVLocPanelShow();
}
@end

#pragma mark - 状态

// 076ALBUMCITY17：iOS 13+ 在部分时机 [UIApplication sharedApplication].keyWindow 会返回 nil
//   （多 scene / 转场中），EXP16 的 tick 里只用了 keyWindow 且 `if (!kw) return;`
//   → frame 永远停在 install 时的初始值，真机表现就是"灰条、无地址、位置不对"。
static UIWindow *bhv_keyWindow(void) {
    UIWindow *kw = [UIApplication sharedApplication].keyWindow;
    if (kw) return kw;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if (w.isKeyWindow) return w;
    }
    UIWindow *best = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if (!w.hidden && w.bounds.size.width > 100) { best = w; break; }
    }
    if (best) return best;
    return [UIApplication sharedApplication].windows.firstObject;
}

static BHVLocBarView *gBar = nil;
static NSTimer *gTimer = nil;
static NSString *gRealAddr = nil;
static CLLocationManager *gRealMgr = nil;
static unsigned long gTick = 0;

@interface BHVLocBarHelper : NSObject <CLLocationManagerDelegate>
@end
@implementation BHVLocBarHelper
- (void)locationManager:(CLLocationManager *)m didUpdateLocations:(NSArray<CLLocation *> *)locs {
    CLLocation *l = locs.lastObject;
    if (!l) return;
    [m stopUpdatingLocation];
    CLGeocoder *gc = [CLGeocoder new];
    [gc reverseGeocodeLocation:l completionHandler:^(NSArray<CLPlacemark *> *marks, NSError *e) {
        NSString *a = nil;
        if (marks.count) {
            CLPlacemark *p = marks.firstObject;
            NSMutableArray *parts = [NSMutableArray array];
            if (p.locality.length) [parts addObject:p.locality];
            if (p.subLocality.length) [parts addObject:p.subLocality];
            if (p.thoroughfare.length) [parts addObject:p.thoroughfare];
            if (!parts.count && p.name.length) [parts addObject:p.name];
            a = [parts componentsJoinedByString:@" "];
        }
        if (!a.length) {
            a = [NSString stringWithFormat:@"%.4f, %.4f", l.coordinate.latitude, l.coordinate.longitude];
        }
        gRealAddr = a;
        BHLog(@"[BHVLoc] real addr=%@", a);
    }];
}
- (void)locationManager:(CLLocationManager *)m didFailWithError:(NSError *)e {
    [m stopUpdatingLocation];
}
@end

static BHVLocBarHelper *gHelper = nil;

void BHVLocBarRefresh(void) {
    if (!gBar) return;
    BOOL sim = BHSwitchEnabled(BHKeyVirtualLocation) && BHVLocHasTarget();
    if (sim) {
        double la = 0, ln = 0;
        BHVLocGetTarget(&la, &ln);
        NSString *addr = gRealAddr ? @"" : @"";
        (void)addr;
        // 虚拟地址：优先用历史里最新一条的地址（就是刚确认的那个点）
        NSArray *hist = [[NSUserDefaults standardUserDefaults] arrayForKey:@"BHVLocHistory"];
        NSString *name = nil;
        if (hist.count) {
            NSDictionary *d = hist.firstObject;
            if ([d isKindOfClass:[NSDictionary class]]) {
                name = d[@"addr"];
                if (![name isKindOfClass:[NSString class]] || !name.length) name = d[@"name"];
            }
        }
        if (![name isKindOfClass:[NSString class]] || !name.length) {
            name = [NSString stringWithFormat:@"%.4f, %.4f", la, ln];
        }
        gBar.label.text = [NSString stringWithFormat:@"虚拟定位开\n%@", name];
        gBar.dot.backgroundColor = [UIColor systemGreenColor];
    } else {
        NSString *t = gRealAddr.length ? gRealAddr : @"定位中…";
        gBar.label.text = [NSString stringWithFormat:@"虚拟定位关\n%@", t];
        gBar.dot.backgroundColor = [UIColor systemGrayColor];
    }
}

void BHVLocBarToggle(BOOL on) {
    BHSetSwitch(BHKeyVirtualLocation, on);
    BHLog(@"[BHVLoc] toggle %d", on ? 1 : 0);

    UIWindow *kw = [UIApplication sharedApplication].keyWindow;
    if (!kw) return;
    // 076ALBUMCITY16：EXP15 这里也只沿 presented 往下钻，停在 tabbar 根 → 弹窗没弹出来。
    UIViewController *top = kw.rootViewController;
    for (int hop = 0; hop < 12 && top; hop++) {
        if ([top isKindOfClass:[UITabBarController class]]) {
            UIViewController *sel = ((UITabBarController *)top).selectedViewController;
            if (!sel || sel == top) break;
            top = sel; continue;
        }
        if ([top isKindOfClass:[UINavigationController class]]) {
            UIViewController *t = ((UINavigationController *)top).topViewController;
            if (!t || t == top) break;
            top = t; continue;
        }
        if (top.presentedViewController) { top = top.presentedViewController; continue; }
        break;
    }
    if (!top) return;

    if (on) {
        UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"位置已更新"
                                                                   message:@"已按新坐标重新生效，身边列表正在刷新"
                                                            preferredStyle:UIAlertControllerStyleAlert];
        [ac addAction:[UIAlertAction actionWithTitle:@"好的" style:UIAlertActionStyleDefault handler:nil]];
        [top presentViewController:ac animated:YES completion:nil];
    } else {
        UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"虚拟定位已关闭"
                                                                   message:@"是否自动刷新距离列表?"
                                                            preferredStyle:UIAlertControllerStyleAlert];
        [ac addAction:[UIAlertAction actionWithTitle:@"自动刷新" style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction *a) {
            BHLog(@"[BHVLoc] auto refresh distance list requested");
            [[NSNotificationCenter defaultCenter] postNotificationName:@"BHVLocRefreshDistance" object:nil];
        }]];
        [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        [top presentViewController:ac animated:YES completion:nil];
    }
    BHVLocBarRefresh();
}

#pragma mark - 安装

static void bhv_tick(void) {
    if (!gBar) return;
    gTick++;
    UIWindow *kw = bhv_keyWindow();
    if (!kw) return;

    // 076ALBUMCITY15：原来只沿 presentedViewController 往下钻，停在 tabbar 根上，
    // 类名永远不是 Nearby → 浮条永远 hidden（真机「顶部无位置条」的直接原因）。
    // 现在把 tabbar 的 selectedViewController、nav 的 topViewController 也一并钻到底。
    UIViewController *top = kw.rootViewController;
    for (int hop = 0; hop < 12 && top; hop++) {
        if ([top isKindOfClass:[UITabBarController class]]) {
            UIViewController *sel = ((UITabBarController *)top).selectedViewController;
            if (!sel || sel == top) break;
            top = sel; continue;
        }
        if ([top isKindOfClass:[UINavigationController class]]) {
            UIViewController *t = ((UINavigationController *)top).topViewController;
            if (!t || t == top) break;
            top = t; continue;
        }
        if (top.presentedViewController) { top = top.presentedViewController; continue; }
        break;
    }

    NSString *cls = NSStringFromClass([top class]);
    BOOL onNearby = [cls containsString:@"Nearby"] || [cls containsString:@"MakeFriends"];
    gBar.hidden = !onNearby;

    // 076ALBUMCITY17：frame 无条件更新（不再因为 onNearby=false 提前 return 就保持旧尺寸），
    // 这样即使页面判断有偏差，条也是正确尺寸，不会出现"320x26 单行灰条"。
    {

    // 贴到安全区顶部（身边页导航栏下方一点）
    // 076ALBUMCITY15：照截图贴在页面标题右侧（不是整条居中）
    CGFloat topInset = 44;
    if ([kw respondsToSelector:NSSelectorFromString(@"safeAreaInsets")]) {
        topInset = kw.safeAreaInsets.top + 2;
    }
    CGFloat W = kw.bounds.size.width;
    // 076ALBUMCITY18：面积收窄（原来 248 太宽，压到「深圳」两个字上）
    CGFloat x = 96;
    CGFloat w = 178;
    if (W - x - 110 < w) w = W - x - 110;
    if (w < 140) w = 140;
    gBar.frame = CGRectMake(x, topInset + 6, w, 34);
    static unsigned long sFrameLog = 0;
    if (++sFrameLog <= 3) {
        BHLog(@"[BHVLoc] bar v17 frame=({%.0f},{%.0f},{%.0f},{%.0f}) nearby=%d win=%0.f",
              gBar.frame.origin.x, gBar.frame.origin.y, gBar.frame.size.width, gBar.frame.size.height,
              (int)onNearby, W);
    }

    }   // 076ALBUMCITY17：frame 更新块结束

    if ((gTick % 40) == 1) {   // 每 20 秒刷一次真实地址
        BHVLocBarRefresh();
    }
}

void BHVLocBarInstall(void) {
    if (gBar) return;
    UIWindow *kw = [UIApplication sharedApplication].keyWindow;
    if (!kw) {
        for (UIWindow *w in [UIApplication sharedApplication].windows) {
            if (w.isKeyWindow) { kw = w; break; }
        }
    }
    if (!kw) kw = [UIApplication sharedApplication].windows.firstObject;
    if (!kw) { BHLog(@"[BHVLoc] bar install skipped (no window)"); return; }

    // 076ALBUMCITY17：初始 frame 直接给最终形态（贴标题右侧 / 两行 / 36 高），
    // 不再依赖 tick 才纠正 —— 这是 EXP16 "灰条无地址"的另一半原因。
    CGFloat initTop = 44;
    if ([kw respondsToSelector:NSSelectorFromString(@"safeAreaInsets")]) {
        initTop = kw.safeAreaInsets.top + 2;
    }
    CGFloat initW = kw.bounds.size.width;
    CGFloat initBarW = 178;
    if (initW - 96 - 110 < initBarW) initBarW = initW - 96 - 110;
    if (initBarW < 140) initBarW = 140;
    gBar = [[BHVLocBarView alloc] initWithFrame:CGRectMake(96, initTop + 6, initBarW, 34)];
    gBar.hidden = YES;
    [kw addSubview:gBar];

    if (!gHelper) gHelper = [BHVLocBarHelper new];
    if (!gRealMgr) {
        gRealMgr = [CLLocationManager new];
        gRealMgr.delegate = gHelper;
        gRealMgr.desiredAccuracy = kCLLocationAccuracyHundredMeters;
    }
    [gRealMgr requestWhenInUseAuthorization];
    [gRealMgr startUpdatingLocation];

    [gTimer invalidate];
    gTimer = [NSTimer timerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *t) {
        bhv_tick();
    }];
    [[NSRunLoop mainRunLoop] addTimer:gTimer forMode:NSRunLoopCommonModes];

    BHVLocBarRefresh();
    BHLog(@"[BHVLoc] bar installed build=076ALBUMCITY17 frame=({%.0f},{%.0f},{%.0f},{%.0f})",
          gBar.frame.origin.x, gBar.frame.origin.y, gBar.frame.size.width, gBar.frame.size.height);
}