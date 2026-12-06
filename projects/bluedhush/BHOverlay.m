// BHOverlay.m — 066 无大圆盘自由漂浮面板
// 入口球 56pt 可拖；点开后 4 颗分类球全屏自由漂；点分类球开功能环；收子面板球弹飞、功能球追着吸回；点空白 4 球飞回入口球。
#import "BHOverlay.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>
#import <stdarg.h>

#pragma mark - 日志（NSLog + Documents/BHOverlay.log）

static NSString *const kBHBuildTag = @"066-20261206";
static NSString *gBHLogPath = nil;
static NSString *gBHLastGlassType = @"none";
static CGFloat gBHLastTintAlpha = 0.0;
static const CGFloat kBHDimAlpha = 0.05;

static NSString *BHLogFilePath(void) {
    if (gBHLogPath) return gBHLogPath;
    NSArray *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    NSString *dir = docs.firstObject;
    if (!dir) {
        dir = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject;
    }
    gBHLogPath = [dir stringByAppendingPathComponent:@"BHOverlay.log"];
    return gBHLogPath;
}

static void BHLogWriteLine(NSString *line, BOOL allowFallback) {
    static NSLock *lock = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ lock = [[NSLock alloc] init]; });
    [lock lock];

    NSString *path = BHLogFilePath();
    NSFileManager *fm = [NSFileManager defaultManager];
    @try {
        if (![fm fileExistsAtPath:path]) {
            [[NSData data] writeToFile:path atomically:YES];
        }
        NSDictionary *attrs = [fm attributesOfItemAtPath:path error:nil];
        unsigned long long size = [attrs fileSize];
        if (size > 200 * 1024) {
            NSFileHandle *rf = [NSFileHandle fileHandleForReadingAtPath:path];
            [rf seekToFileOffset:size - 100 * 1024];
            NSData *tail = [rf readDataToEndOfFile];
            [rf closeFile];
            [tail writeToFile:path atomically:YES];
        }
        NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
        [fh seekToEndOfFile];
        [fh writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
        [fh closeFile];
    } @catch (NSException *e) {
        NSLog(@"[BHOverlay] log write failed: %@", e);
        if (allowFallback) {
            NSString *caches = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject;
            gBHLogPath = [caches stringByAppendingPathComponent:@"BHOverlay.log"];
            [[line dataUsingEncoding:NSUTF8StringEncoding] writeToFile:gBHLogPath atomically:YES];
        }
    }
    [lock unlock];
}

static void BHLog(NSString *fmt, ...) {
    va_list args;
    va_start(args, fmt);
    NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:args];
    va_end(args);
    NSLog(@"[BHOverlay] %@", msg);

    static NSDateFormatter *df = nil;
    static dispatch_once_t once2;
    dispatch_once(&once2, ^{
        df = [[NSDateFormatter alloc] init];
        df.dateFormat = @"yyyy-MM-dd HH:mm:ss";
    });
    NSString *stamp = [df stringFromDate:[NSDate date]];
    BHLogWriteLine([NSString stringWithFormat:@"[%@] %@\n", stamp, msg], YES);
}

#pragma mark - 外观

static UIColor *BHYellow(void) {
    return [UIColor colorWithRed:1.0 green:0.835 blue:0.0 alpha:1.0];
}

static UIColor *BHInk(void) {
    return [UIColor labelColor];
}

static UIColor *BHMuted(void) {
    return [UIColor secondaryLabelColor];
}

static UIBlurEffectStyle BHBlurStyle(UIView *host) {
    return host.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark
               ? UIBlurEffectStyleSystemUltraThinMaterialDark
               : UIBlurEffectStyleSystemUltraThinMaterialLight;
}

static BOOL gBHGlassPlainFallback = NO;

static UIVisualEffectView *BHAddGlass(UIView *host, CGFloat cornerRadius) {
    UIVisualEffectView *effectView = nil;

    if (!gBHGlassPlainFallback) {
        Class glassClass = NSClassFromString(@"UIGlassEffect");
        if (glassClass) {
            SEL sel = NSSelectorFromString(@"effectWithStyle:");
            if ([glassClass respondsToSelector:sel]) {
                id effect = ((id (*)(id, SEL, NSInteger))objc_msgSend)(glassClass, sel, (NSInteger)0);
                if (effect) {
                    effectView = [[UIVisualEffectView alloc] initWithEffect:effect];
                }
            }
        }
        if (!effectView) {
            effectView = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:BHBlurStyle(host)]];
            gBHLastGlassType = @"UIBlurEffect";
        } else {
            gBHLastGlassType = @"UIGlassEffect";
        }

        effectView.userInteractionEnabled = NO;
        effectView.frame = host.bounds;
        effectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        effectView.layer.cornerRadius = cornerRadius;
        effectView.layer.masksToBounds = YES;
        [host insertSubview:effectView atIndex:0];
    }

    CGFloat tintAlpha;
    if (gBHGlassPlainFallback) {
        tintAlpha = 0.30; // 退路：30% 白，保证可见
        gBHLastGlassType = @"none";
    } else {
        tintAlpha = (host.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark) ? 0.06 : 0.08;
    }
    gBHLastTintAlpha = tintAlpha;

    UIView *tint = [[UIView alloc] initWithFrame:host.bounds];
    tint.tag = 0x424854;
    tint.backgroundColor = [UIColor colorWithWhite:1.0 alpha:tintAlpha];
    tint.userInteractionEnabled = NO;
    tint.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    tint.layer.cornerRadius = cornerRadius;
    tint.layer.masksToBounds = YES;
    [host insertSubview:tint atIndex:(effectView ? 1 : 0)];
    return effectView;
}

static void BHHardShadow(UIView *view, CGFloat dx, CGFloat dy, CGFloat alpha) {
    view.layer.shadowColor = [UIColor blackColor].CGColor;
    view.layer.shadowOffset = CGSizeMake(dx, dy);
    view.layer.shadowOpacity = alpha;
    view.layer.shadowRadius = 0;
    view.layer.masksToBounds = NO;
}

static void BHBorder(UIView *view, CGFloat width) {
    view.layer.borderWidth = width;
    view.layer.borderColor = BHInk().CGColor;
}

static UIView *BHHighlight(CGRect frame) {
    UIView *hl = [[UIView alloc] initWithFrame:frame];
    hl.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.85];
    hl.layer.cornerRadius = frame.size.height / 2.0;
    hl.transform = CGAffineTransformMakeRotation(-0.44);
    hl.userInteractionEnabled = NO;
    return hl;
}

static CAGradientLayer *BHYellowGradient(void) {
    CAGradientLayer *g = [CAGradientLayer layer];
    g.type = kCAGradientLayerRadial;
    g.colors = @[
        (id)[UIColor colorWithRed:1.0 green:0.953 blue:0.627 alpha:1.0].CGColor,
        (id)BHYellow().CGColor,
        (id)[UIColor colorWithRed:0.961 green:0.722 blue:0.0 alpha:1.0].CGColor
    ];
    g.locations = @[@0.0, @0.6, @1.0];
    g.startPoint = CGPointMake(0.32, 0.28);
    g.endPoint = CGPointMake(0.92, 0.98);
    return g;
}

static UIImage *BHIcon(NSString *name, CGFloat size) {
    UIImageConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:size
                                                                               weight:UIImageSymbolWeightBold];
    return [UIImage systemImageNamed:name withConfiguration:cfg];
}

#pragma mark - 入口球

@interface BHBallView : UIControl
- (void)startBreathing;
- (void)stopBreathing;
@end

@implementation BHBallView {
    UIView *_clip;
    CAShapeLayer *_icon;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.layer.cornerRadius = 28.0;
        BHBorder(self, 2.5);
        BHHardShadow(self, 2.0, 2.0, 0.30);

        _clip = [[UIView alloc] initWithFrame:self.bounds];
        _clip.userInteractionEnabled = NO;
        [self addSubview:_clip];
        BHAddGlass(_clip, 28.0);
        [_clip addSubview:BHHighlight(CGRectMake(11, 8, 14, 8))];

        _icon = [CAShapeLayer layer];
        _icon.frame = CGRectMake(16, 14, 24, 24);
        _icon.strokeColor = BHInk().CGColor;
        _icon.fillColor = [UIColor clearColor].CGColor;
        _icon.lineWidth = 1.8;
        _icon.lineCap = kCALineCapRound;
        _icon.lineJoin = kCALineJoinRound;
        _icon.path = [self crystalPath];
        [self.layer addSublayer:_icon];

        UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(40, 8, 8, 8)];
        dot.backgroundColor = BHYellow();
        dot.layer.cornerRadius = 4.0;
        dot.layer.borderWidth = 1.0;
        dot.layer.borderColor = BHInk().CGColor;
        dot.userInteractionEnabled = NO;
        [self addSubview:dot];
    }
    return self;
}

- (CGPathRef)crystalPath {
    UIBezierPath *p = [UIBezierPath bezierPath];
    [p addArcWithCenter:CGPointMake(12, 9.5) radius:7.2 startAngle:0 endAngle:M_PI * 2 clockwise:YES];
    [p moveToPoint:CGPointMake(7.5, 18.5)];
    [p addLineToPoint:CGPointMake(16.5, 18.5)];
    [p moveToPoint:CGPointMake(10, 21)];
    [p addLineToPoint:CGPointMake(14, 21)];
    [p moveToPoint:CGPointMake(19.5, 2.5)];
    [p addLineToPoint:CGPointMake(20.4, 5.1)];
    [p addLineToPoint:CGPointMake(22.5, 6.0)];
    [p addLineToPoint:CGPointMake(20.4, 6.9)];
    [p addLineToPoint:CGPointMake(19.5, 9.5)];
    [p addLineToPoint:CGPointMake(18.6, 6.9)];
    [p addLineToPoint:CGPointMake(16.5, 6.0)];
    [p addLineToPoint:CGPointMake(18.6, 5.1)];
    [p closePath];
    return p.CGPath;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.layer.cornerRadius = CGRectGetWidth(self.bounds) / 2.0;
    _clip.frame = self.bounds;
    _icon.strokeColor = BHInk().CGColor;
    self.layer.borderColor = BHInk().CGColor;
}

- (void)startBreathing {
    [self.layer removeAnimationForKey:@"breathe"];
    CABasicAnimation *a = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
    a.fromValue = @1.0;
    a.toValue = @1.06;
    a.duration = 1.7;
    a.autoreverses = YES;
    a.repeatCount = HUGE_VALF;
    a.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [self.layer addAnimation:a forKey:@"breathe"];
}

- (void)stopBreathing {
    [self.layer removeAnimationForKey:@"breathe"];
}

@end

#pragma mark - 分类球 / 功能球

@interface BHCategoryBall : UIControl
@property (nonatomic, copy) NSString *titleText;
@property (nonatomic, copy) NSString *iconName;
@property (nonatomic, assign) BOOL on;
@end

@implementation BHCategoryBall {
    UIView *_clip;
    UIVisualEffectView *_glass;
    CAGradientLayer *_yellow;
    UIImageView *_iconView;
    UILabel *_label;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.layer.cornerRadius = CGRectGetWidth(frame) / 2.0;
        BHBorder(self, 2.5);
        BHHardShadow(self, 2.0, 2.0, 0.28);

        _clip = [[UIView alloc] initWithFrame:self.bounds];
        _clip.userInteractionEnabled = NO;
        [self addSubview:_clip];
        _glass = BHAddGlass(_clip, CGRectGetWidth(frame) / 2.0);

        _yellow = BHYellowGradient();
        _yellow.frame = _clip.bounds;
        _yellow.cornerRadius = CGRectGetWidth(frame) / 2.0;
        _yellow.masksToBounds = YES;
        _yellow.hidden = YES;
        [_clip.layer addSublayer:_yellow];
        [_clip addSubview:BHHighlight(CGRectMake(11, 8, 14, 8))];

        _iconView = [[UIImageView alloc] initWithFrame:CGRectMake(20, 10, 16, 16)];
        _iconView.contentMode = UIViewContentModeScaleAspectFit;
        _iconView.tintColor = BHInk();
        _iconView.userInteractionEnabled = NO;
        [self addSubview:_iconView];

        _label = [[UILabel alloc] initWithFrame:CGRectMake(0, 27, CGRectGetWidth(frame), 17)];
        _label.textAlignment = NSTextAlignmentCenter;
        _label.font = [UIFont systemFontOfSize:14 weight:UIFontWeightHeavy];
        _label.textColor = BHInk();
        _label.adjustsFontSizeToFitWidth = YES;
        _label.minimumScaleFactor = 0.75;
        _label.userInteractionEnabled = NO;
        [self addSubview:_label];
    }
    return self;
}

- (void)setTitleText:(NSString *)titleText {
    _titleText = [titleText copy];
    _label.text = titleText;
}

- (void)setIconName:(NSString *)iconName {
    _iconName = [iconName copy];
    _iconView.image = BHIcon(iconName, 15.0);
    _iconView.tintColor = _on ? [UIColor blackColor] : BHInk();
}

- (void)setOn:(BOOL)on {
    _on = on;
    _yellow.hidden = !on;
    _glass.alpha = on ? 0.0 : 1.0;
    _iconView.image = BHIcon(_iconName, 15.0);
    _iconView.tintColor = on ? [UIColor blackColor] : BHInk();
    _label.textColor = on ? [UIColor blackColor] : BHInk();
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat side = CGRectGetWidth(self.bounds);
    self.layer.cornerRadius = side / 2.0;
    self.layer.borderColor = BHInk().CGColor;
    _clip.frame = self.bounds;
    _yellow.frame = _clip.bounds;
    _yellow.cornerRadius = side / 2.0;
    _label.frame = CGRectMake(0, side * 0.48, side, 18);
    _iconView.frame = CGRectMake((side - 16) / 2.0, side * 0.18, 16, 16);
}

@end

@interface BHFuncButton : UIControl
@property (nonatomic, copy) NSString *key;
@property (nonatomic, copy) NSString *shortTitle;
@property (nonatomic, assign) BOOL on;
- (void)bump;
@end

@implementation BHFuncButton {
    UIView *_clip;
    UIView *_dot;
    UILabel *_label;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.layer.cornerRadius = CGRectGetWidth(frame) / 2.0;
        BHBorder(self, 2.5);
        BHHardShadow(self, 2.0, 2.0, 0.26);

        _clip = [[UIView alloc] initWithFrame:self.bounds];
        _clip.userInteractionEnabled = NO;
        [self addSubview:_clip];
        BHAddGlass(_clip, CGRectGetWidth(frame) / 2.0);

        _dot = [[UIView alloc] initWithFrame:CGRectMake(7, 7, CGRectGetWidth(frame) - 14, CGRectGetWidth(frame) - 14)];
        _dot.layer.cornerRadius = (CGRectGetWidth(frame) - 14) / 2.0;
        _dot.userInteractionEnabled = NO;
        [self addSubview:_dot];

        _label = [[UILabel alloc] initWithFrame:_dot.bounds];
        _label.textAlignment = NSTextAlignmentCenter;
        _label.font = [UIFont systemFontOfSize:11 weight:UIFontWeightHeavy];
        _label.userInteractionEnabled = NO;
        [_dot addSubview:_label];
    }
    return self;
}

- (void)setShortTitle:(NSString *)shortTitle {
    _shortTitle = [shortTitle copy];
    _label.text = shortTitle;
}

- (void)setOn:(BOOL)on {
    _on = on;
    CGFloat side = CGRectGetWidth(self.bounds);
    CGFloat inset = on ? 2.0 : 7.0;
    _dot.frame = CGRectMake(inset, inset, side - inset * 2.0, side - inset * 2.0);
    _dot.layer.cornerRadius = (side - inset * 2.0) / 2.0;
    _dot.backgroundColor = on ? BHYellow() : [UIColor clearColor];
    _label.frame = _dot.bounds;
    _label.textColor = on ? [UIColor blackColor] : BHInk();
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.layer.cornerRadius = CGRectGetWidth(self.bounds) / 2.0;
    self.layer.borderColor = BHInk().CGColor;
    _clip.frame = self.bounds;
    [self setOn:_on];
}

- (void)bump {
    CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
    a.values = @[@1.0, @1.22, @1.06];
    a.keyTimes = @[@0.0, @0.4, @1.0];
    a.duration = 0.35;
    a.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    [self.layer addAnimation:a forKey:@"bump"];
}

@end

#pragma mark - 自由漂浮面板

@interface BHPanel : UIView
@property (nonatomic, copy) void (^onCloseAll)(void);
- (instancetype)initWithFrame:(CGRect)frame entryCenter:(CGPoint)entryCenter fallback:(BOOL)fallback;
- (void)presentFromEntry;
- (BOOL)bhIsRenderable;
- (void)closeAll;
- (void)stopAnimation;
@end

@implementation BHPanel {
    NSArray<NSDictionary *> *_groups;
    NSMutableArray<BHCategoryBall *> *_balls;
    NSMutableArray<NSValue *> *_velocities;
    NSMutableArray<NSValue *> *_flyFrom;
    NSMutableArray<NSValue *> *_flyTo;
    NSMutableArray<NSNumber *> *_flyStart;
    NSMutableArray<NSNumber *> *_flyActive;
    NSMutableArray<NSNumber *> *_jelly;
    NSMutableArray<NSNumber *> *_jellyT;
    NSMutableArray<NSNumber *> *_brSp;
    NSMutableArray<NSNumber *> *_brPhase;

    CADisplayLink *_link;
    CFTimeInterval _lastTime;
    NSUInteger _tickCount;

    NSInteger _openGroup;
    CGPoint _openBase;
    CGFloat _bobT;
    UIView *_bg;
    NSMutableArray<BHFuncButton *> *_funcButtons;
    NSMutableArray<NSValue *> *_funcOffsets;
    NSMutableArray<BHFuncButton *> *_closingButtons;
    UIView *_bar;
    UILabel *_barLabel;
    UIButton *_allBtn;
    UIButton *_closeBtn;
    NSUInteger _ringGen;
    BOOL _closingSub;
    BOOL _closingAll;
    NSInteger _closingAllDone;
    BOOL _closeAllNotified;
    BHCategoryBall *_closingBall;

    CGPoint _entryCenter;
    BOOL _fallback;
}

- (instancetype)initWithFrame:(CGRect)frame entryCenter:(CGPoint)entryCenter fallback:(BOOL)fallback {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        _entryCenter = entryCenter;
        _fallback = fallback;
        _openGroup = -1;
        _balls = [NSMutableArray array];
        _velocities = [NSMutableArray array];
        _flyFrom = [NSMutableArray array];
        _flyTo = [NSMutableArray array];
        _flyStart = [NSMutableArray array];
        _flyActive = [NSMutableArray array];
        _jelly = [NSMutableArray array];
        _jellyT = [NSMutableArray array];
        _brSp = [NSMutableArray array];
        _brPhase = [NSMutableArray array];
        _funcButtons = [NSMutableArray array];
        _funcOffsets = [NSMutableArray array];
        _closingButtons = [NSMutableArray array];
        [self buildGroups];
        [self buildBalls];
    }
    return self;
}

- (void)buildGroups {
    _groups = @[
        @{ @"name": @"消息", @"full": @"消息", @"icon": @"bubble.left",
           @"items": @[
               @{ @"key": BHKeyMsgRecall, @"short": @"防撤" },
               @{ @"key": BHKeyMsgLabel, @"short": @"标签" }
           ] },
        @{ @"name": @"去广", @"full": @"广告净化", @"icon": @"sparkles",
           @"items": @[
               @{ @"key": BHKeyNoSplash, @"short": @"开屏" },
               @{ @"key": BHKeyNoNearbyAd, @"short": @"身边" },
               @{ @"key": BHKeyNoDatingBanner, @"short": @"横幅" },
               @{ @"key": BHKeyNoCarousel, @"short": @"轮播" },
               @{ @"key": BHKeyNoNearbyListAd, @"short": @"列表" },
               @{ @"key": BHKeyNoVisitorAd, @"short": @"访客" },
               @{ @"key": BHKeyCleanTabbar, @"short": @"底栏" }
           ] },
        @{ @"name": @"特权", @"full": @"特权", @"icon": @"crown",
           @"items": @[
               @{ @"key": BHKeyLocalSVIP, @"short": @"SVIP" },
               @{ @"key": BHKeyPrivilegeAll, @"short": @"全开" }
           ] },
        @{ @"name": @"相册", @"full": @"相册", @"icon": @"photo",
           @"items": @[
               @{ @"key": BHKeyAlbumSave, @"short": @"保存" }
           ] }
    ];
}

- (CGPoint)spotForIndex:(NSInteger)idx {
    CGFloat W = CGRectGetWidth(self.bounds), H = CGRectGetHeight(self.bounds);
    CGPoint p;
    switch (idx) {
        case 0: p = CGPointMake(0.18 * W, 0.22 * H); break;
        case 1: p = CGPointMake(0.55 * W, 0.16 * H); break;
        case 2: p = CGPointMake(0.30 * W, 0.55 * H); break;
        default: p = CGPointMake(0.62 * W, 0.62 * H); break;
    }
    p.x = MIN(MAX(p.x, 28.0), W - 28.0);
    p.y = MIN(MAX(p.y, 28.0), H - 28.0);
    return p;
}

- (void)buildBalls {
    _bg = [[UIView alloc] initWithFrame:self.bounds];
    _bg.backgroundColor = [UIColor clearColor];
    [_bg addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(backgroundTapped)]];
    [self addSubview:_bg];

    for (NSInteger i = 0; i < (NSInteger)_groups.count; i++) {
        NSDictionary *g = _groups[i];
        BHCategoryBall *ball = [[BHCategoryBall alloc] initWithFrame:CGRectMake(0, 0, 56, 56)];
        ball.titleText = g[@"name"];
        ball.iconName = g[@"icon"];
        ball.on = NO;
        ball.tag = i;
        ball.center = _entryCenter;
        ball.transform = CGAffineTransformMakeScale(0.35, 0.35);
        [ball addTarget:self action:@selector(ballTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:ball];
        [_balls addObject:ball];

        CGFloat va = ((CGFloat)arc4random_uniform(360)) * M_PI / 180.0;
        CGFloat sp = 20.0 + (CGFloat)arc4random_uniform(800) / 100.0;
        [_velocities addObject:[NSValue valueWithCGPoint:CGPointMake(cos(va) * sp, sin(va) * sp)]];
        [_flyFrom addObject:[NSValue valueWithCGPoint:_entryCenter]];
        [_flyTo addObject:[NSValue valueWithCGPoint:[self spotForIndex:i]]];
        [_flyStart addObject:@0.0];
        [_flyActive addObject:@0.0];
        [_jelly addObject:@0.0];
        [_jellyT addObject:@((CGFloat)arc4random_uniform(100) / 100.0)];
        [_brSp addObject:@(1.2 + (CGFloat)arc4random_uniform(600) / 1000.0)];
        [_brPhase addObject:@((CGFloat)arc4random_uniform(628) / 100.0)];
    }
}

- (void)stopAnimation {
    [_link invalidate];
    _link = nil;
}

- (void)dealloc {
    [_link invalidate];
}

- (void)presentFromEntry {
    CFTimeInterval now = CACurrentMediaTime();
    for (NSInteger i = 0; i < (NSInteger)_balls.count; i++) {
        [_flyStart replaceObjectAtIndex:i withObject:@(now + i * 0.06)];
        [_flyActive replaceObjectAtIndex:i withObject:@1.0];
    }
    _lastTime = 0.0;
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
    _link.preferredFramesPerSecond = 60;
    [_link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}

- (BOOL)bhIsRenderable {
    if (!self.superview || !self.window) return NO;
    if (self.hidden || self.alpha < 0.01) return NO;
    if (self.frame.size.width < 100.0 || self.frame.size.height < 100.0) return NO;
    if (_balls.count < 4) return NO;
    BHCategoryBall *b = _balls[0];
    if (b.hidden || b.alpha < 0.01) return NO;
    return YES;
}

static CGFloat BHEaseOutBack(CGFloat t) {
    CGFloat c1 = 1.70158;
    CGFloat c3 = c1 + 1.0;
    CGFloat x = t - 1.0;
    return 1.0 + c3 * x * x * x + c1 * x * x;
}

#pragma mark 物理

- (void)tick:(CADisplayLink *)link {
    CFTimeInterval now = CACurrentMediaTime();
    if (_lastTime <= 0.0) {
        _lastTime = now;
        return;
    }
    CGFloat dt = (CGFloat)(now - _lastTime);
    _lastTime = now;
    if (dt > 0.05) dt = 0.05;

    if (_closingAll) return;

    CGFloat W = CGRectGetWidth(self.bounds), H = CGRectGetHeight(self.bounds);
    CGFloat base = 24.0;

    for (NSInteger i = 0; i < (NSInteger)_balls.count; i++) {
        BHCategoryBall *ball = _balls[i];

        if ([_flyActive[i] boolValue]) {
            CFTimeInterval start = [_flyStart[i] doubleValue];
            CGFloat t = (CGFloat)((now - start) / 0.55);
            CGPoint from = [_flyFrom[i] CGPointValue];
            CGPoint to = [_flyTo[i] CGPointValue];
            if (t <= 0.0) {
                ball.center = from;
                ball.transform = CGAffineTransformMakeScale(0.35, 0.35);
                continue;
            }
            if (t < 1.0) {
                CGFloat e = BHEaseOutBack(t);
                ball.center = CGPointMake(from.x + (to.x - from.x) * e,
                                          from.y + (to.y - from.y) * e);
                CGFloat sc = 0.35 + 0.65 * e;
                ball.transform = CGAffineTransformMakeScale(sc, sc);
                continue;
            }
            ball.center = to;
            ball.transform = CGAffineTransformIdentity;
            [_flyActive replaceObjectAtIndex:i withObject:@0.0];
            [_velocities replaceObjectAtIndex:i withObject:[NSValue valueWithCGPoint:CGPointMake(cos(arc4random_uniform(360) * M_PI / 180.0) * 24.0,
                                                                                                sin(arc4random_uniform(360) * M_PI / 180.0) * 24.0)]];
        }

        if (_openGroup == i) {
            _bobT += dt;
            ball.center = CGPointMake(_openBase.x + sin(_bobT * 0.9) * 6.0,
                                      _openBase.y + sin(_bobT * 1.25) * 9.0);
            CGFloat br = 1.0 + 0.045 * sin(now * [_brSp[i] doubleValue] + [_brPhase[i] doubleValue]);
            CGFloat sc = 1.15 * br;
            ball.transform = CGAffineTransformMakeScale(sc, sc);
            continue;
        }

        CGPoint v = [_velocities[i] CGPointValue];
        CGFloat sp = hypot(v.x, v.y);
        if (sp > base * 1.5) {
            CGFloat ns = base + (sp - base) * expf(-(float)dt * 1.8f);
            v.x *= ns / sp;
            v.y *= ns / sp;
        }
        if ((CGFloat)arc4random_uniform(1000) < 10.0) {
            CGFloat a = ((CGFloat)arc4random_uniform(90) - 45.0) * M_PI / 180.0;
            CGFloat co = cos(a), si = sin(a);
            CGFloat vx = v.x * co - v.y * si;
            CGFloat vy = v.x * si + v.y * co;
            v.x = vx; v.y = vy;
        }
        ball.center = CGPointMake(ball.center.x + v.x * dt, ball.center.y + v.y * dt);

        CGFloat minX = 28.0, maxX = W - 28.0, minY = 28.0, maxY = H - 28.0;
        if (ball.center.x < minX) { ball.center = CGPointMake(minX, ball.center.y); v.x = fabs(v.x); }
        if (ball.center.x > maxX) { ball.center = CGPointMake(maxX, ball.center.y); v.x = -fabs(v.x); }
        if (ball.center.y < minY) { ball.center = CGPointMake(ball.center.x, minY); v.y = fabs(v.y); }
        if (ball.center.y > maxY) { ball.center = CGPointMake(ball.center.x, maxY); v.y = -fabs(v.y); }
        [_velocities replaceObjectAtIndex:i withObject:[NSValue valueWithCGPoint:v]];

        CGFloat sp2 = hypot(v.x, v.y);
        CGFloat k = MIN(0.22, MAX(0.0, sp2 - base) / 2000.0);
        CGFloat th = atan2(v.y, v.x);
        CGFloat jelly = [_jelly[i] doubleValue];
        CGFloat jt = [_jellyT[i] doubleValue];
        if (jelly > 0.01) {
            jt += dt;
            jelly *= expf(-(float)dt * 2.0f);
            [_jelly replaceObjectAtIndex:i withObject:@(jelly)];
            [_jellyT replaceObjectAtIndex:i withObject:@(jt)];
        }
        CGFloat br = 1.0 + 0.045 * sin(now * [_brSp[i] doubleValue] + [_brPhase[i] doubleValue]);
        CGFloat jf = 1.0 + 0.1 * jelly * sin(jt * 14.0);
        CGAffineTransform tr = CGAffineTransformMakeRotation(th);
        tr = CGAffineTransformScale(tr, 1.0 + k, 1.0 - 0.7 * k);
        tr = CGAffineTransformRotate(tr, -th);
        tr = CGAffineTransformScale(tr, br * jf, br * jf);
        ball.transform = tr;
    }

    // 两两不重叠
    for (NSInteger i = 0; i < (NSInteger)_balls.count; i++) {
        for (NSInteger j = i + 1; j < (NSInteger)_balls.count; j++) {
            BHCategoryBall *a = _balls[i], *b = _balls[j];
            CGFloat dx = b.center.x - a.center.x;
            CGFloat dy = b.center.y - a.center.y;
            CGFloat d2 = dx * dx + dy * dy;
            if (d2 > 0.01 && d2 < 62.0 * 62.0) {
                CGFloat d = sqrt(d2);
                CGFloat push = (62.0 - d) / 2.0 * 0.5;
                CGFloat nx = dx / d, ny = dy / d;
                a.center = CGPointMake(a.center.x - nx * push, a.center.y - ny * push);
                b.center = CGPointMake(b.center.x + nx * push, b.center.y + ny * push);
            }
        }
    }

    // 打开球半径 170 内推开其他球
    if (_openGroup >= 0 && _openGroup < (NSInteger)_balls.count) {
        BHCategoryBall *ob = _balls[_openGroup];
        for (NSInteger i = 0; i < (NSInteger)_balls.count; i++) {
            if (i == _openGroup) continue;
            BHCategoryBall *b = _balls[i];
            CGFloat dx = b.center.x - ob.center.x;
            CGFloat dy = b.center.y - ob.center.y;
            CGFloat d = hypot(dx, dy);
            if (d < 170.0 && d > 0.01) {
                CGFloat nx = dx / d, ny = dy / d;
                b.center = CGPointMake(ob.center.x + nx * 170.0, ob.center.y + ny * 170.0);
            }
        }
    }

    // 环与横条跟实时球心
    if (_openGroup >= 0 && _openGroup < (NSInteger)_balls.count) {
        BHCategoryBall *ob = _balls[_openGroup];
        for (NSInteger i = 0; i < (NSInteger)_funcButtons.count; i++) {
            BHFuncButton *btn = _funcButtons[i];
            CGPoint off = [_funcOffsets[i] CGPointValue];
            btn.center = CGPointMake(ob.center.x + off.x, ob.center.y + off.y);
        }
        if (_bar) {
            CGFloat bx = MIN(MAX(ob.center.x, 8.0 + CGRectGetWidth(_bar.bounds) / 2.0),
                             W - 8.0 - CGRectGetWidth(_bar.bounds) / 2.0);
            CGFloat by = MIN(ob.center.y + 78.0, H - 44.0);
            _bar.center = CGPointMake(bx, by);
        }
    }

    // 收子面板：功能球追实时球心
    if (_closingButtons.count) {
        BHCategoryBall *ob = _balls[_openGroup >= 0 ? _openGroup : 0];
        // 被点球在 closeSubPanel 时已脱离 openGroup，用 _closingTarget 球
        if (_openGroup < 0 && _balls.count) {
            ob = _closingBall;
        }
        NSMutableArray *done = [NSMutableArray array];
        for (BHFuncButton *btn in _closingButtons) {
            CGPoint target = ob.center;
            CGFloat k = 1.0 - expf(-(float)dt * 14.0f);
            btn.center = CGPointMake(btn.center.x + (target.x - btn.center.x) * k,
                                     btn.center.y + (target.y - btn.center.y) * k);
            CGFloat d = hypot(btn.center.x - target.x, btn.center.y - target.y);
            CGFloat sc = MIN(1.0, MAX(0.15, d / 110.0));
            btn.transform = CGAffineTransformMakeScale(sc, sc);
            btn.alpha = sc;
            if (d < 12.0) {
                [btn removeFromSuperview];
                [done addObject:btn];
            }
        }
        if (done.count) [_closingButtons removeObjectsInArray:done];
        if (_closingButtons.count == 0) {
            _closingSub = NO;
        }
    }

    _tickCount++;
    if (_tickCount % 60 == 0) {
        NSMutableString *bs = [NSMutableString string];
        for (BHCategoryBall *b in _balls) {
            [bs appendFormat:@"%@ ", NSStringFromCGPoint(b.center)];
        }
        NSString *openStr = @"none", *ringStr = @"none", *offStr = @"none", *subOffStr = @"none";
        if (_openGroup >= 0 && _openGroup < (NSInteger)_balls.count) {
            BHCategoryBall *ob = _balls[_openGroup];
            openStr = [NSString stringWithFormat:@"%ld", (long)_openGroup];
            ringStr = NSStringFromCGPoint(ob.center);
            offStr = NSStringFromCGPoint(CGPointMake(0, 0));
            if (_bar) {
                subOffStr = NSStringFromCGPoint(CGPointMake(_bar.center.x - ob.center.x,
                                                            _bar.center.y - ob.center.y));
            }
        }
        BHLog(@"tick#%lu ball=%@ balls={%@} open=%@ ring=%@ off=%@ subOff=%@",
              (unsigned long)_tickCount, NSStringFromCGPoint(_entryCenter), bs,
              openStr, ringStr, offStr, subOffStr);
    }
}

#pragma mark 点按 / 开环

- (void)backgroundTapped {
    if (_closingAll) return;
    if (_openGroup >= 0) {
        [self closeSubPanel];
    } else {
        [self closeAll];
    }
}

- (void)ballTapped:(BHCategoryBall *)ball {
    if (_closingAll) return;
    NSInteger idx = ball.tag;
    if (_openGroup == idx) {
        [self closeSubPanel];
        return;
    }
    [self openGroupAtIndex:idx];
}

- (void)openGroupAtIndex:(NSInteger)idx {
    if (_closingAll || idx < 0 || idx >= (NSInteger)_balls.count) return;

    if (_closingSub) {
        for (BHFuncButton *b in _closingButtons) [b removeFromSuperview];
        [_closingButtons removeAllObjects];
        _closingSub = NO;
        _ringGen++;
    }

    if (_openGroup >= 0 && _openGroup < (NSInteger)_balls.count) {
        BHCategoryBall *old = _balls[_openGroup];
        old.on = NO;
        CGFloat a = ((CGFloat)arc4random_uniform(360)) * M_PI / 180.0;
        CGFloat sp = 20.0 + (CGFloat)arc4random_uniform(800) / 100.0;
        [_velocities replaceObjectAtIndex:_openGroup withObject:[NSValue valueWithCGPoint:CGPointMake(cos(a) * sp, sin(a) * sp)]];
    }
    if (_bar) { [_bar removeFromSuperview]; _bar = nil; }
    for (BHFuncButton *b in _funcButtons) [b removeFromSuperview];
    [_funcButtons removeAllObjects];
    [_funcOffsets removeAllObjects];
    _ringGen++;

    _openGroup = idx;
    BHCategoryBall *ball = _balls[idx];
    ball.on = YES;
    [_velocities replaceObjectAtIndex:idx withObject:[NSValue valueWithCGPoint:CGPointZero]];
    _openBase = ball.center;
    _bobT = 0.0;

    [self showRippleAt:ball.center];

    NSDictionary *g = _groups[idx];
    NSArray *items = g[@"items"];
    NSInteger n = (NSInteger)items.count;
    CGFloat radius = (n == 7) ? 110.0 : 100.0;
    CGFloat W = CGRectGetWidth(self.bounds), H = CGRectGetHeight(self.bounds);

    for (NSInteger i = 0; i < n; i++) {
        NSDictionary *item = items[i];
        BHFuncButton *btn = [[BHFuncButton alloc] initWithFrame:CGRectMake(0, 0, 48, 48)];
        btn.key = item[@"key"];
        btn.shortTitle = item[@"short"];
        btn.on = BHSwitchEnabled(item[@"key"]);
        btn.center = ball.center;
        btn.transform = CGAffineTransformMakeScale(0.25, 0.25);
        btn.alpha = 0.0;
        [btn addTarget:self action:@selector(funcTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:btn];
        [_funcButtons addObject:btn];

        CGFloat angle = (-90.0 + (CGFloat)i * 360.0 / (CGFloat)n) * M_PI / 180.0;
        CGPoint target = CGPointMake(ball.center.x + cos(angle) * radius,
                                     ball.center.y + sin(angle) * radius);
        target.x = MIN(MAX(target.x, 28.0), W - 28.0);
        target.y = MIN(MAX(target.y, 28.0), H - 28.0);
        [_funcOffsets addObject:[NSValue valueWithCGPoint:CGPointMake(target.x - ball.center.x,
                                                                      target.y - ball.center.y)]];

        CGPoint overshoot = CGPointMake(target.x - (target.x - ball.center.x) * 0.14,
                                        target.y - (target.y - ball.center.y) * 0.14);
        CGFloat finalScale = btn.on ? 1.06 : 1.0;
        [UIView animateKeyframesWithDuration:0.52 delay:(0.045 * i)
                                     options:UIViewKeyframeAnimationOptionCalculationModeCubic
                                  animations:^{
            [UIView addKeyframeWithRelativeStartTime:0.70 relativeDuration:0.02 animations:^{
                btn.center = overshoot;
                btn.transform = CGAffineTransformMakeScale(1.14, 1.14);
                btn.alpha = 1.0;
            }];
            [UIView addKeyframeWithRelativeStartTime:0.72 relativeDuration:0.28 animations:^{
                btn.center = target;
                btn.transform = CGAffineTransformMakeScale(finalScale, finalScale);
                btn.alpha = 1.0;
            }];
        } completion:^(BOOL finished) {
            btn.center = target;
            btn.transform = CGAffineTransformMakeScale(finalScale, finalScale);
            btn.alpha = 1.0;
        }];
    }

    [self buildBarForGroup:idx];
}

- (void)showRippleAt:(CGPoint)center {
    UIView *r = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 56, 56)];
    r.center = center;
    r.backgroundColor = [UIColor clearColor];
    r.layer.cornerRadius = 28.0;
    r.layer.borderWidth = 2.5;
    r.layer.borderColor = BHYellow().CGColor;
    r.userInteractionEnabled = NO;
    [self addSubview:r];
    [UIView animateWithDuration:0.55 animations:^{
        r.transform = CGAffineTransformMakeScale(2.1, 2.1);
        r.alpha = 0.0;
    } completion:^(BOOL finished) {
        [r removeFromSuperview];
    }];
}

- (void)buildBarForGroup:(NSInteger)idx {
    if (_bar) { [_bar removeFromSuperview]; _bar = nil; }
    NSDictionary *g = _groups[idx];
    NSArray *items = g[@"items"];
    NSInteger onCount = 0;
    for (NSDictionary *item in items) {
        if (BHSwitchEnabled(item[@"key"])) onCount++;
    }

    _bar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 200, 34)];
    _bar.backgroundColor = [UIColor clearColor];
    _bar.layer.cornerRadius = 17.0;
    BHBorder(_bar, 2.0);
    BHHardShadow(_bar, 3.0, 3.0, 0.22);
    BHAddGlass(_bar, 17.0);
    [self addSubview:_bar];

    _barLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _barLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightBold];
    _barLabel.textColor = BHMuted();
    _barLabel.text = [NSString stringWithFormat:@"%@ %ld/%ld 已开", g[@"full"], (long)onCount, (long)items.count];
    [_bar addSubview:_barLabel];

    _allBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    _allBtn.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightHeavy];
    [_allBtn setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    _allBtn.backgroundColor = BHYellow();
    _allBtn.layer.cornerRadius = 11.0;
    _allBtn.layer.borderWidth = 2.0;
    _allBtn.layer.borderColor = BHInk().CGColor;
    [_allBtn setTitle:(onCount == (NSInteger)items.count ? @"全关" : @"全开") forState:UIControlStateNormal];
    [_allBtn addTarget:self action:@selector(allTapped) forControlEvents:UIControlEventTouchUpInside];
    [_bar addSubview:_allBtn];

    _closeBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    _closeBtn.frame = CGRectMake(0, 0, 24, 24);
    _closeBtn.backgroundColor = BHYellow();
    _closeBtn.layer.cornerRadius = 12.0;
    _closeBtn.layer.borderWidth = 2.0;
    _closeBtn.layer.borderColor = BHInk().CGColor;
    [_closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    [_closeBtn setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    _closeBtn.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightHeavy];
    [_closeBtn addTarget:self action:@selector(closeSubPanel) forControlEvents:UIControlEventTouchUpInside];
    [_bar addSubview:_closeBtn];

    [self layoutBar];
    BHCategoryBall *ball = _balls[_openGroup];
    CGFloat W = CGRectGetWidth(self.bounds), H = CGRectGetHeight(self.bounds);
    _bar.center = CGPointMake(MIN(MAX(ball.center.x, 8.0 + CGRectGetWidth(_bar.bounds) / 2.0),
                                  W - 8.0 - CGRectGetWidth(_bar.bounds) / 2.0),
                              MIN(ball.center.y + 78.0, H - 44.0));
    _bar.alpha = 0.0;
    _bar.transform = CGAffineTransformMakeTranslation(0, 8);
    [UIView animateWithDuration:0.28 animations:^{
        self->_bar.alpha = 1.0;
        self->_bar.transform = CGAffineTransformIdentity;
    }];
}

- (void)layoutBar {
    CGSize labelSize = [_barLabel sizeThatFits:CGSizeMake(220, 20)];
    CGFloat width = 12 + labelSize.width + 8 + 46 + 8 + 24 + 12;
    _bar.frame = CGRectMake(0, 0, width, 34);
    _barLabel.frame = CGRectMake(12, 7, labelSize.width, 20);
    _allBtn.frame = CGRectMake(CGRectGetMaxX(_barLabel.frame) + 8, 5, 46, 24);
    _closeBtn.frame = CGRectMake(CGRectGetMaxX(_allBtn.frame) + 8, 5, 24, 24);
}

- (void)funcTapped:(BHFuncButton *)btn {
    if (_closingSub || _closingAll) return;
    BOOL now = !BHSwitchEnabled(btn.key);
    BHSetSwitch(btn.key, now);
    btn.on = now;
    [btn bump];
    [self refreshBar];
}

- (void)allTapped {
    if (_openGroup < 0 || _closingSub || _closingAll) return;
    NSDictionary *g = _groups[_openGroup];
    NSArray *items = g[@"items"];
    NSInteger onCount = 0;
    for (NSDictionary *item in items) {
        if (BHSwitchEnabled(item[@"key"])) onCount++;
    }
    BOOL target = (onCount != (NSInteger)items.count);
    for (NSInteger i = 0; i < (NSInteger)items.count; i++) {
        BHSetSwitch(items[i][@"key"], target);
        if (i < (NSInteger)_funcButtons.count) {
            _funcButtons[i].on = target;
            [_funcButtons[i] bump];
        }
    }
    [self refreshBar];
}

- (void)refreshBar {
    if (_openGroup < 0 || !_bar) return;
    NSDictionary *g = _groups[_openGroup];
    NSArray *items = g[@"items"];
    NSInteger onCount = 0;
    for (NSDictionary *item in items) {
        if (BHSwitchEnabled(item[@"key"])) onCount++;
    }
    _barLabel.text = [NSString stringWithFormat:@"%@ %ld/%ld 已开", g[@"full"], (long)onCount, (long)items.count];
    [_allBtn setTitle:(onCount == (NSInteger)items.count ? @"全关" : @"全开") forState:UIControlStateNormal];
    [self layoutBar];

    CGFloat W = CGRectGetWidth(self.bounds), H = CGRectGetHeight(self.bounds);
    BHCategoryBall *ball = _balls[_openGroup];
    _bar.center = CGPointMake(MIN(MAX(ball.center.x, 8.0 + CGRectGetWidth(_bar.bounds) / 2.0),
                                  W - 8.0 - CGRectGetWidth(_bar.bounds) / 2.0),
                              MIN(ball.center.y + 78.0, H - 44.0));
    [UIView animateWithDuration:0.22 animations:^{
        self->_barLabel.transform = CGAffineTransformMakeScale(1.3, 1.3);
    } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.22 animations:^{
            self->_barLabel.transform = CGAffineTransformIdentity;
        }];
    }];
}

- (void)closeSubPanel {
    if (_openGroup < 0 || _closingSub) return;
    _closingSub = YES;
    NSInteger idx = _openGroup;
    _openGroup = -1;

    BHCategoryBall *ball = _balls[idx];
    _closingBall = ball;
    ball.on = NO;
    CGFloat intensity = 0.2 + (CGFloat)arc4random_uniform(800) / 1000.0;
    CGFloat angle = ((CGFloat)arc4random_uniform(360)) * M_PI / 180.0;
    CGFloat sp = 100.0 + intensity * 420.0;
    [_velocities replaceObjectAtIndex:idx withObject:[NSValue valueWithCGPoint:CGPointMake(cos(angle) * sp, sin(angle) * sp)]];
    [_jelly replaceObjectAtIndex:idx withObject:@(intensity)];
    [_jellyT replaceObjectAtIndex:idx withObject:@((CGFloat)arc4random_uniform(100) / 100.0)];

    [_closingButtons addObjectsFromArray:_funcButtons];
    for (BHFuncButton *b in _closingButtons) {
        b.userInteractionEnabled = NO;
        [b.layer removeAllAnimations];
    }
    [_funcButtons removeAllObjects];
    [_funcOffsets removeAllObjects];

    if (_bar) {
        UIView *bar = _bar;
        _bar = nil;
        bar.userInteractionEnabled = NO;
        [UIView animateWithDuration:0.28 animations:^{
            bar.alpha = 0.0;
        } completion:^(BOOL finished) {
            [bar removeFromSuperview];
        }];
    }
    _ringGen++;
}

- (void)closeAll {
    if (_closingAll) return;
    if (_openGroup >= 0) {
        [self closeSubPanel];
    }
    _closingAll = YES;
    _closingAllDone = 0;
    _closeAllNotified = NO;

    for (BHCategoryBall *b in _balls) {
        b.userInteractionEnabled = NO;
    }
    if (_bar) { [_bar removeFromSuperview]; _bar = nil; }

    CGPoint entry = _entryCenter;
    NSInteger total = (NSInteger)_balls.count;
    __weak typeof(self) weakSelf = self;
    for (NSInteger i = 0; i < total; i++) {
        BHCategoryBall *ball = _balls[i];
        [UIView animateWithDuration:0.45 delay:(0.05 * i)
                            options:UIViewAnimationOptionCurveEaseIn
                         animations:^{
            ball.center = entry;
            ball.transform = CGAffineTransformMakeScale(0.35, 0.35);
            ball.alpha = 0.0;
        } completion:^(BOOL finished) {
            ball.hidden = YES;
            BHPanel *ss = weakSelf;
            if (!ss) return;
            ss->_closingAllDone++;
            if (ss->_closingAllDone >= total) {
                [ss notifyCloseAll];
            }
        }];
    }

    __weak typeof(self) weakSelf2 = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        BHPanel *ss = weakSelf2;
        if (ss && ss->_closingAll && !ss->_closeAllNotified) {
            BHLog(@"closeAll watchdog fired");
            [ss notifyCloseAll];
        }
    });
}

- (void)notifyCloseAll {
    if (_closeAllNotified) return;
    _closeAllNotified = YES;
    [_link invalidate];
    _link = nil;
    if (self.onCloseAll) self.onCloseAll();
}

@end

#pragma mark - 悬浮窗与安装

@interface BHOverlayWindow : UIWindow
@end

@implementation BHOverlayWindow
@end

static BHOverlay *gBHOverlay = nil;
static UIWindow *gBHWindow = nil;

@implementation BHOverlay {
    BHBallView *_ball;
    BHPanel *_panel;
    CGPoint _ballCenter;
    BOOL _usingWindow;
    BOOL _panelFallback;
    __weak UIWindow *_panelHostWindow;
    BOOL _entryHidden;
}

+ (void)install {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self install];
        });
        return;
    }
    if (gBHOverlay) return;
    gBHOverlay = [[BHOverlay alloc] init];
    [gBHOverlay setup];
}

- (void)setup {
    CGRect screen = [UIScreen mainScreen].bounds;
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    CGFloat sx = [defaults doubleForKey:@"BHBallCenterX"];
    CGFloat sy = [defaults doubleForKey:@"BHBallCenterY"];
    if (sx <= 0.0 || sy <= 0.0) {
        sx = CGRectGetWidth(screen) - 38.0;
        sy = CGRectGetHeight(screen) * 0.42 + 28.0;
    }
    _ballCenter = [self clampCenter:CGPointMake(sx, sy) inBounds:screen];

    UIView *host = nil;
    BOOL usingWindow = NO;

    UIWindowScene *scene = nil;
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]] &&
            s.activationState == UISceneActivationStateForegroundActive) {
            scene = (UIWindowScene *)s;
            break;
        }
    }
    if (scene) {
        BHOverlayWindow *window = [[BHOverlayWindow alloc] initWithWindowScene:scene];
        window.frame = CGRectMake(_ballCenter.x - 28.0, _ballCenter.y - 28.0, 56.0, 56.0);
        window.windowLevel = UIWindowLevelAlert + 1.0;
        window.backgroundColor = [UIColor clearColor];
        window.rootViewController = [[UIViewController alloc] init];
        window.rootViewController.view.backgroundColor = [UIColor clearColor];
        [window setHidden:NO];
        gBHWindow = window;
        usingWindow = YES;
        host = window.rootViewController.view;
    }
    if (!host) {
        host = [UIApplication sharedApplication].keyWindow;
        usingWindow = NO;
        if (!host) return;
    }
    _usingWindow = usingWindow;

    _ball = [[BHBallView alloc] initWithFrame:CGRectMake(0, 0, 56, 56)];
    if (_usingWindow) {
        _ball.center = CGPointMake(28.0, 28.0);
    } else {
        _ball.center = _ballCenter;
    }
    _ball.autoresizingMask = UIViewAutoresizingNone;
    _ball.accessibilityLabel = @"BluedHush 面板";
    [host addSubview:_ball];
    [_ball startBreathing];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [_ball addGestureRecognizer:pan];
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap:)];
    [_ball addGestureRecognizer:tap];

    BHLog(@"build=%@", kBHBuildTag);
    BHLog(@"log=%@", BHLogFilePath());
}

- (CGPoint)clampCenter:(CGPoint)center inBounds:(CGRect)bounds {
    CGFloat minX = 30.0, maxX = CGRectGetWidth(bounds) - 30.0;
    CGFloat minY = 50.0, maxY = CGRectGetHeight(bounds) - 40.0;
    if (maxX < minX) maxX = minX;
    if (maxY < minY) maxY = minY;
    center.x = MIN(MAX(center.x, minX), maxX);
    center.y = MIN(MAX(center.y, minY), maxY);
    return center;
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    if (_panel) return;
    UIView *ref = _usingWindow ? gBHWindow : _ball.superview;
    if (!ref) return;

    CGPoint translation = [pan translationInView:ref];
    CGPoint base = _usingWindow ? gBHWindow.center : _ball.center;
    CGPoint newCenter = CGPointMake(base.x + translation.x, base.y + translation.y);
    [pan setTranslation:CGPointZero inView:ref];

    newCenter = [self clampCenter:newCenter inBounds:[UIScreen mainScreen].bounds];
    _ballCenter = newCenter;
    if (_usingWindow) {
        gBHWindow.center = newCenter;
    } else {
        _ball.center = newCenter;
    }

    if (pan.state == UIGestureRecognizerStateEnded ||
        pan.state == UIGestureRecognizerStateCancelled) {
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        [defaults setDouble:_ballCenter.x forKey:@"BHBallCenterX"];
        [defaults setDouble:_ballCenter.y forKey:@"BHBallCenterY"];
        [defaults synchronize];
    }
}

- (void)handleTap:(UITapGestureRecognizer *)tap {
    BHLog(@"tap: ballCenter=%@ panel=%@", NSStringFromCGPoint(_ballCenter), _panel ? @"yes" : @"no");
    if (_panel) return;
    [self openPanel];
}

- (void)hideEntry {
    _entryHidden = YES;
    [_ball stopBreathing];
    if (_usingWindow) {
        if (_panelFallback) {
            _ball.hidden = YES;
        } else {
            gBHWindow.hidden = YES;
        }
    } else {
        _ball.hidden = YES;
    }
}

- (void)restoreEntry {
    _entryHidden = NO;
    if (_usingWindow) {
        if (_panelFallback) {
            gBHWindow.frame = CGRectMake(_ballCenter.x - 28.0, _ballCenter.y - 28.0, 56.0, 56.0);
            _ball.center = CGPointMake(28.0, 28.0);
        }
        gBHWindow.hidden = NO;
    }
    _ball.hidden = NO;
    [_ball startBreathing];

    CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
    a.values = @[@0.4, @1.08, @0.96, @1.0];
    a.keyTimes = @[@0.0, @0.55, @0.8, @1.0];
    a.duration = 0.45;
    a.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    [_ball.layer addAnimation:a forKey:@"bounce"];
}

- (void)logCandidates {
    NSMutableString *line = [NSMutableString string];
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if (![s isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)s).windows) {
            [line appendFormat:@"[%@ lvl=%.0f f=%@ key=%d hid=%d root=%@] ",
             NSStringFromClass(w.class), w.windowLevel, NSStringFromCGRect(w.frame),
             w.isKeyWindow, w.hidden, NSStringFromClass(w.rootViewController.class)];
        }
    }
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        [line appendFormat:@"{app:%@ lvl=%.0f f=%@ key=%d hid=%d} ",
         NSStringFromClass(w.class), w.windowLevel, NSStringFromCGRect(w.frame),
         w.isKeyWindow, w.hidden];
    }
    BHLog(@"tap candidates: %@", line);
}

- (UIWindow *)bhHostWindow {
    CGRect screen = [UIScreen mainScreen].bounds;
    NSMutableArray<UIWindow *> *all = [NSMutableArray array];
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if (![s isKindOfClass:[UIWindowScene class]] ||
            s.activationState != UISceneActivationStateForegroundActive) continue;
        for (UIWindow *w in ((UIWindowScene *)s).windows) [all addObject:w];
    }
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if (![all containsObject:w]) [all addObject:w];
    }

    UIWindow *best = nil;
    UIWindow *fallbackBest = nil;
    Class tabbarClass = NSClassFromString(@"BluedBaseTabbarController");

    for (UIWindow *w in all) {
        if (w == gBHWindow) continue;
        if (w.hidden) continue;
        if (w.windowLevel != UIWindowLevelNormal) continue;
        if (w.bounds.size.width <= 0 || w.bounds.size.height <= 0) continue;
        if (fabs(w.bounds.size.width - screen.size.width) > 1.0 ||
            fabs(w.bounds.size.height - screen.size.height) > 1.0) continue;

        if (tabbarClass && [w.rootViewController isKindOfClass:tabbarClass]) {
            best = w;
            break;
        }
        if (!fallbackBest) {
            fallbackBest = w;
        } else {
            CGFloat area = w.bounds.size.width * w.bounds.size.height;
            CGFloat bestArea = fallbackBest.bounds.size.width * fallbackBest.bounds.size.height;
            if (w.windowLevel < fallbackBest.windowLevel ||
                (w.windowLevel == fallbackBest.windowLevel && area > bestArea)) {
                fallbackBest = w;
            }
        }
    }
    if (!best) best = fallbackBest;

    if (best) {
        BHLog(@"host chosen: %@ root=%@ isSelf=0 bounds=%@ hidden=%d key=%d",
              NSStringFromClass(best.class), NSStringFromClass(best.rootViewController.class),
              NSStringFromCGRect(best.bounds), best.hidden, best.isKeyWindow);
    } else {
        BHLog(@"host chosen: nil");
    }
    return best;
}

- (void)logPanelState:(NSString *)tag {
    if (!_panel) { BHLog(@"%@ panel=nil", tag); return; }
    NSInteger idx = -1;
    if (_panel.superview) idx = (NSInteger)[_panel.superview.subviews indexOfObject:_panel];
    BHLog(@"%@ frame=%@ super=%@ window=%@ alpha=%.2f hidden=%d topIndex=%ld renderable=%d",
          tag, NSStringFromCGRect(_panel.frame),
          _panel.superview ? NSStringFromClass(_panel.superview.class) : @"nil",
          _panel.window ? @"yes" : @"nil", _panel.alpha, _panel.hidden, (long)idx,
          [_panel bhIsRenderable]);
}

- (BOOL)verifyPanelInHost:(UIWindow *)host {
    if (!_panel) { BHLog(@"verify: panel=nil"); return NO; }
    if (!_panel.superview) { BHLog(@"verify: no superview"); return NO; }
    if (_panel.window != host) { BHLog(@"verify: window mismatch"); return NO; }
    if (_panel.hidden || _panel.alpha < 0.01) { BHLog(@"verify: hidden/alpha"); return NO; }
    if (_panel.frame.size.width < 100.0 || _panel.frame.size.height < 100.0) {
        BHLog(@"verify: frame too small");
        return NO;
    }
    if (![_panel bhIsRenderable]) { BHLog(@"verify: not renderable"); return NO; }
    BHLog(@"verify: ok");
    return YES;
}

- (void)openPanel {
    [self logCandidates];
    UIWindow *host = [self bhHostWindow];
    if (host) {
        [self showPanelInHost:host fallback:NO];
    } else {
        BHLog(@"no host window, go fallback");
        [self showPanelInHost:gBHWindow fallback:YES];
    }
}

- (void)showPanelInHost:(UIWindow *)host fallback:(BOOL)fallback {
    if (!host) {
        BHLog(@"showPanel: host nil, restoring entry");
        [self restoreEntry];
        return;
    }
    _panelFallback = fallback;
    gBHGlassPlainFallback = fallback;

    if (fallback) {
        gBHWindow.frame = [UIScreen mainScreen].bounds;
        gBHWindow.hidden = NO;
        _ball.center = _ballCenter; // 扩成全屏后球仍停在原屏幕位置
    }

    _panel = [[BHPanel alloc] initWithFrame:host.bounds entryCenter:_ballCenter fallback:fallback];
    __weak typeof(self) weakSelf = self;
    _panel.onCloseAll = ^{
        [weakSelf panelDidCloseAll];
    };

    UIView *container = fallback ? host.rootViewController.view : host;
    [container addSubview:_panel];
    if (!fallback) [host bringSubviewToFront:_panel];
    [self logPanelState:@"after addSubview"];
    [_panel presentFromEntry];
    if (!fallback) [host bringSubviewToFront:_panel];

    _panelHostWindow = host;
    BHLog(@"render: branch=%@ glass=%@ tintAlpha=%.2f dimAlpha=%.2f host=%@",
          fallback ? @"fallback" : @"host", gBHLastGlassType, gBHLastTintAlpha,
          kBHDimAlpha, NSStringFromClass(host.class));
    [self logPanelState:@"after present"];

    if (![self verifyPanelInHost:host]) {
        BHLog(@"panel verify failed immediately (fallback=%@)", fallback ? @"YES" : @"NO");
        [self abortPanelAndMaybeFallback];
        return;
    }

    __weak typeof(self) weakSelf2 = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [weakSelf2 recheckPanelAfterDelay];
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [weakSelf2 logPanelState:@"+0.5s"];
    });
}

- (void)recheckPanelAfterDelay {
    if (!_panel) return;
    if (![self verifyPanelInHost:_panelHostWindow]) {
        BHLog(@"panel verify failed at +0.3s");
        [self abortPanelAndMaybeFallback];
        return;
    }
    [self hideEntry];
    BHLog(@"entry hidden (panel verified)");
    [self logPanelState:@"+0.3s ok"];

    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [weakSelf watchdogPanel];
    });
}

- (void)watchdogPanel {
    if (!_panel) return;
    if (![self verifyPanelInHost:_panelHostWindow]) {
        BHLog(@"watchdog: panel lost, recovering");
        [self abortPanelAndMaybeFallback];
    }
}

- (void)abortPanelAndMaybeFallback {
    BOOL wasFallback = _panelFallback;
    [_panel stopAnimation];
    [_panel removeFromSuperview];
    _panel = nil;
    _panelHostWindow = nil;
    _panelFallback = NO;
    gBHGlassPlainFallback = NO;

    if (!wasFallback) {
        BHLog(@"fallback to overlay window with plain tint");
        [self showPanelInHost:gBHWindow fallback:YES];
        return;
    }
    BHLog(@"fallback also failed, restoring entry");
    [self restoreEntry];
}

- (void)panelDidCloseAll {
    [_panel stopAnimation];
    [_panel removeFromSuperview];
    _panel = nil;
    _panelHostWindow = nil;
    _panelFallback = NO;
    gBHGlassPlainFallback = NO;
    [self restoreEntry];
    BHLog(@"panel closed, entry restored");
}

@end
