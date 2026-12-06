// HushFloatBall.m — 悬浮球（反编译报告 §6）
// initWithFrame: 透明底、黑阴影、UIImageView 子视图、监听 HushBallIconStyleDidChange；
// onTap 唯一动作是开设置面板；onPan 用 translation 增量改 center，松手才写
// runtime_ball_center；refreshIcon 按当前样式换图。
#import "HushFloatBall.h"
#import "HushConfig.h"
#import "HushLogger.h"
#import "HushSettingsPanel.h"

static HushFloatBall *sBall = nil;
static BOOL sObservingKeyWindow = NO;

@implementation HushFloatBall

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = [UIColor clearColor];
    self.layer.shadowColor = [UIColor blackColor].CGColor;
    self.layer.shadowOpacity = 0.35f;
    self.layer.shadowRadius = 6.0f;
    self.layer.shadowOffset = CGSizeMake(0, 2);
    self.layer.masksToBounds = NO;
    UIImageView *iv = [[UIImageView alloc] initWithFrame:self.bounds];
    iv.contentMode = UIViewContentModeScaleAspectFit;
    iv.backgroundColor = [UIColor clearColor];
    [self addSubview:iv];
    self.iconView = iv;
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc]
        initWithTarget:self action:@selector(onTap)];
    [self addGestureRecognizer:tap];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc]
        initWithTarget:self action:@selector(onPan:)];
    [self addGestureRecognizer:pan];
    [[NSNotificationCenter defaultCenter] addObserver:self
        selector:@selector(refreshIcon) name:@"HushBallIconStyleDidChange" object:nil];
    [self refreshIcon];
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

// TODO: _HushBallIconCurrentStyle / _HushBallIconImage 的样式表未细读
// （反编译报告 §6.2）；此处按 HushConfig 的 ball_icon 键取值，
// 默认 'bubble_bolt' 映射为 SF Symbol，图标资源补齐后换成本地图片。
- (void)refreshIcon {
    NSString *style = [[HushConfig shared] stringForKey:@"ball_icon"];
    NSString *symbol = @"bolt.circle.fill";
    if ([style isEqualToString:@"bubble_bolt"]) symbol = @"bolt.circle.fill";
    UIImage *img = [UIImage systemImageNamed:symbol];
    if (!img) {
        // SF Symbol 不可用时画一个可见的兜底图，避免透明球看不见
        UIGraphicsImageRendererFormat *fmt = [UIGraphicsImageRendererFormat defaultFormat];
        fmt.opaque = NO;
        img = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(56, 56) format:fmt]
            imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
                [[UIColor blackColor] setFill];
                CGContextFillEllipseInRect(ctx.CGContext, CGRectMake(2, 2, 52, 52));
                [[UIColor whiteColor] setFill];
                CGContextFillRect(ctx.CGContext, CGRectMake(26, 12, 4, 32));
                CGContextFillRect(ctx.CGContext, CGRectMake(16, 22, 24, 4));
            }];
    }
    self.iconView.image = img;
}

- (void)onTap {
    [HushSettingsPanel open];
}

- (void)onPan:(UIPanGestureRecognizer *)g {
    CGPoint t = [g translationInView:self.superview];
    self.center = CGPointMake(self.center.x + t.x, self.center.y + t.y);
    [g setTranslation:CGPointZero inView:self.superview];
    if (g.state == UIGestureRecognizerStateEnded) {
        // 松手才写位置（反编译报告 §6.2）
        [[HushConfig shared] setString:NSStringFromCGPoint(self.center)
                                forKey:@"runtime_ball_center"];
    }
}

+ (void)setPanelVisible:(BOOL)visible {
    // 面板打开时隐藏球（不吃触摸），关闭时恢复
    if (!sBall) return;
    sBall.hidden = !visible;
    sBall.userInteractionEnabled = visible;
    [HushLogger log:@"[FloatBall] panel visible=%d ball hidden=%d", visible ? 1 : 0, sBall.hidden ? 1 : 0];
}

+ (void)inject {
    [HushLogger log:@"[FloatBall] inject called, sBall=%p", sBall];
    if (sBall) {
        [HushLogger log:@"[FloatBall] already added, skip"];
        return;
    }
    BOOL enabled = [[HushConfig shared] isEnabled:@"float_ball"];
    [HushLogger log:@"[FloatBall] float_ball enabled=%d", enabled ? 1 : 0];
    if (!enabled) return;  // 默认开
    UIWindow *win = [UIApplication sharedApplication].keyWindow;
    [HushLogger log:@"[FloatBall] keyWindow=%p hidden=%d w=%f", win, win.hidden, win.bounds.size.width];
    [HushLogger log:@"[FloatBall] windows count=%lu", (unsigned long)[UIApplication sharedApplication].windows.count];
    if (!win || win.hidden || win.bounds.size.width <= 0) {
        UIWindow *fallback = nil;
        for (UIWindow *w in [UIApplication sharedApplication].windows) {
            if (w.isKeyWindow && !w.hidden && w.bounds.size.width > 0) { fallback = w; break; }
        }
        if (!fallback) {
            for (UIWindow *w in [UIApplication sharedApplication].windows) {
                if (!w.hidden && w.windowLevel == UIWindowLevelNormal && w.bounds.size.width > 0) { fallback = w; break; }
            }
        }
        if (!fallback) fallback = [UIApplication sharedApplication].windows.firstObject;
        [HushLogger log:@"[FloatBall] fallback window=%p hidden=%d w=%f", fallback, fallback.hidden, fallback.bounds.size.width];
        win = fallback;
    }
    if (!win || win.hidden || win.bounds.size.width <= 0) {
        [HushLogger log:@"[FloatBall] no valid window, observing keyWindow"];
        if (!sObservingKeyWindow) {
            sObservingKeyWindow = YES;
            [[NSNotificationCenter defaultCenter] addObserverForName:UIWindowDidBecomeKeyNotification
                                                              object:nil
                                                               queue:[NSOperationQueue mainQueue]
                                                          usingBlock:^(NSNotification *note) {
                [HushLogger log:@"[FloatBall] keyWindow notification fired, retry inject"];
                [HushFloatBall inject];
            }];
            [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                              object:nil
                                                               queue:[NSOperationQueue mainQueue]
                                                          usingBlock:^(NSNotification *note) {
                [HushLogger log:@"[FloatBall] active notification fired, retry inject"];
                [HushFloatBall inject];
            }];
        }
        return;
    }
    NSString *saved = [[HushConfig shared] stringForKey:@"runtime_ball_center"];
    CGPoint center = saved.length ? CGPointFromString(saved)
                                  : CGPointMake(win.bounds.size.width - 40, 200);
    sBall = [[HushFloatBall alloc] initWithFrame:CGRectMake(0, 0, 56, 56)];
    sBall.center = center;
    sBall.layer.cornerRadius = 28;
    [win addSubview:sBall];
    sBall.layer.zPosition = CGFLOAT_MAX;
    [win bringSubviewToFront:sBall];
    [HushLogger log:@"[FloatBall] ball added to window=%p frame=%@ zPosition=%f",
        win, NSStringFromCGRect(sBall.frame), sBall.layer.zPosition];
}

@end
