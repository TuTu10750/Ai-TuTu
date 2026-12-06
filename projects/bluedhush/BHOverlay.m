// BHOverlay.m — 悬浮球 + 水晶球面板（公开 UIKit API，无宿主私有 API）
#import "BHOverlay.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>
#import <stdarg.h>

static NSString *const kBHBuildTag = @"064-20261206";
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

#pragma mark - 外观常量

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

/// 玻璃底：iOS 26+ 有 UIGlassEffect 就用，没有就普通磨砂。
static BOOL gBHGlassPlainFallback = NO; // key window 取不到时，退化为纯半透明 tint
static NSMutableArray *gBHCategoryVelocities = nil;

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
        // 圆角放回 effectView 自身；祖先容器不再做 mask/clips（会破坏 blur）。
        effectView.layer.cornerRadius = cornerRadius;
        effectView.layer.masksToBounds = YES;
        [host insertSubview:effectView atIndex:0];
    }

    CGFloat tintAlpha;
    if (gBHGlassPlainFallback) {
        tintAlpha = 0.14; // 退路：只铺很淡的白，保证透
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
    UIImage *img = [UIImage systemImageNamed:name withConfiguration:cfg];
    return img;
}

#pragma mark - 悬浮球

@interface BHBallView : UIControl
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

@end

#pragma mark - 分类球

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

#pragma mark - 功能圈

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

#pragma mark - 水晶球面板

@interface BHGlassPanel : UIView
@property (nonatomic, copy) void (^onClose)(void);
- (void)presentAtPoint:(CGPoint)point;
- (void)bhMoveFieldToPoint:(CGPoint)point;
- (void)closeAll;
- (BOOL)bhIsRenderable;
- (CGRect)bhFieldFrame;
@end

@implementation BHGlassPanel {
    UIView *_dim;
    UIView *_field;
    CGFloat _fieldSide;
    CGFloat _fieldR;

    NSMutableArray<BHCategoryBall *> *_balls;
    NSMutableArray<NSValue *> *_velocities;
    NSMutableArray<NSNumber *> *_jelly;
    NSMutableArray<NSNumber *> *_jellyT;

    CADisplayLink *_link;
    CFTimeInterval _lastTime;
    NSUInteger _tickCount;
    NSUInteger _lastTickCount;
    NSTimer *_tickWatchdog;
    NSTimer *_fallbackTimer;

    UIView *_funcPanel;
    UIView *_circleView;
    BHCategoryBall *_centerBall;
    NSMutableArray<BHFuncButton *> *_funcButtons;
    UIView *_bar;
    UILabel *_barLabel;
    UIButton *_allBtn;

    NSInteger _openGroup;
    BOOL _closingSub;
    BOOL _closingAll;
    UIView *_barClip;
    UIButton *_closeAllBtn;
    NSArray<NSDictionary *> *_groups;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        _openGroup = -1;
        _balls = [NSMutableArray array];
        if (!gBHCategoryVelocities) gBHCategoryVelocities = [NSMutableArray array];
        _velocities = gBHCategoryVelocities;
        _jelly = [NSMutableArray array];
        _jellyT = [NSMutableArray array];
        _funcButtons = [NSMutableArray array];
        [self buildGroups];
    }
    return self;
}

- (void)buildGroups {
    _groups = @[
        @{ @"name": @"消息", @"full": @"消息", @"icon": @"bubble.left",
           @"items": @[
               @{ @"key": BHKeyMsgRecall, @"short": @"防撤", @"title": @"防撤回 · 闪照转正常" },
               @{ @"key": BHKeyMsgLabel, @"short": @"标签", @"title": @"消息小标签" }
           ] },
        @{ @"name": @"去广", @"full": @"广告净化", @"icon": @"sparkles",
           @"items": @[
               @{ @"key": BHKeyNoSplash, @"short": @"开屏", @"title": @"去开屏广告" },
               @{ @"key": BHKeyNoNearbyAd, @"short": @"身边", @"title": @"去身边广告" },
               @{ @"key": BHKeyNoDatingBanner, @"short": @"横幅", @"title": @"去交友横幅" },
               @{ @"key": BHKeyNoCarousel, @"short": @"轮播", @"title": @"去轮播广告" },
               @{ @"key": BHKeyNoNearbyListAd, @"short": @"列表", @"title": @"身边列表去广告" },
               @{ @"key": BHKeyNoVisitorAd, @"short": @"访客", @"title": @"访客广告过滤" },
               @{ @"key": BHKeyCleanTabbar, @"short": @"底栏", @"title": @"底栏净化" }
           ] },
        @{ @"name": @"特权", @"full": @"特权", @"icon": @"crown",
           @"items": @[
               @{ @"key": BHKeyLocalSVIP, @"short": @"SVIP", @"title": @"本地 SVIP" },
               @{ @"key": BHKeyPrivilegeAll, @"short": @"全开", @"title": @"特权全开" }
           ] },
        @{ @"name": @"相册", @"full": @"相册", @"icon": @"photo",
           @"items": @[
               @{ @"key": BHKeyAlbumSave, @"short": @"保存", @"title": @"相册保存解锁" }
           ] }
    ];
}

#pragma mark 展示

- (void)addCircleBorder:(UIView *)view width:(CGFloat)width {
    CAShapeLayer *border = [CAShapeLayer layer];
    border.frame = view.bounds;
    border.path = [UIBezierPath bezierPathWithOvalInRect:CGRectInset(view.bounds, width / 2.0, width / 2.0)].CGPath;
    border.fillColor = [UIColor clearColor].CGColor;
    border.strokeColor = BHInk().CGColor;
    border.lineWidth = width;
    [view.layer addSublayer:border];
}

- (BOOL)bhIsRenderable {
    if (!self.superview || !self.window) return NO;
    if (self.hidden || self.alpha < 0.01) return NO;
    if (self.frame.size.width < 100.0 || self.frame.size.height < 100.0) return NO;
    if (!_field || _field.frame.size.width < 100.0 || _field.frame.size.height < 100.0) return NO;
    return YES;
}

- (CGRect)bhFieldFrame {
    return _field ? _field.frame : CGRectZero;
}

- (void)presentAtPoint:(CGPoint)point {
    _dim = [[UIView alloc] initWithFrame:self.bounds];
    _dim.backgroundColor = [UIColor colorWithWhite:0.0 alpha:kBHDimAlpha];
    _dim.alpha = 0.0;
    _dim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [_dim addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleBackgroundTap)]];
    [self addSubview:_dim];

    _fieldSide = MIN(CGRectGetWidth(self.bounds) - 32.0, 340.0);
    if (_fieldSide < 160.0) _fieldSide = 160.0;
    _field = [[UIView alloc] initWithFrame:CGRectMake(0, 0, _fieldSide, _fieldSide)];
    // 主面板从球心展开（064），之后由 BHOverlay 每帧跟随
    CGFloat halfSide = _fieldSide / 2.0;
    CGFloat fcx = MIN(MAX(point.x, halfSide + 8.0), CGRectGetWidth(self.bounds) - halfSide - 8.0);
    CGFloat fcy = MIN(MAX(point.y, halfSide + 8.0), CGRectGetHeight(self.bounds) - halfSide - 8.0);
    if (point.x <= 0.0 && point.y <= 0.0) {
        fcx = CGRectGetMidX(self.bounds);
        fcy = CGRectGetMidY(self.bounds);
    }
    _field.center = CGPointMake(fcx, fcy);
    _field.backgroundColor = [UIColor clearColor];
    BHHardShadow(_field, 4.0, 4.0, 0.10);
    _field.layer.shadowPath = [UIBezierPath bezierPathWithOvalInRect:_field.bounds].CGPath;
    [self addSubview:_field];

    BHAddGlass(_field, _fieldSide / 2.0);
    [self addFieldDecorations];
    [self addCircleBorder:_field width:2.5];

    UIView *fieldBg = [[UIView alloc] initWithFrame:_field.bounds];
    fieldBg.backgroundColor = [UIColor clearColor];
    [fieldBg addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleBackgroundTap)]];
    [_field addSubview:fieldBg];

    _fieldR = (_fieldSide - 56.0) / 2.0 - 2.0;
    CGPoint c = CGPointMake(_fieldSide / 2.0, _fieldSide / 2.0);

    for (NSInteger i = 0; i < (NSInteger)_groups.count; i++) {
        NSDictionary *g = _groups[i];
        BHCategoryBall *ball = [[BHCategoryBall alloc] initWithFrame:CGRectMake(0, 0, 56, 56)];
        ball.titleText = g[@"name"];
        ball.iconName = g[@"icon"];
        ball.on = NO;
        ball.tag = i;
        [ball addTarget:self action:@selector(categoryTapped:) forControlEvents:UIControlEventTouchUpInside];

        CGFloat angle = ((CGFloat)arc4random_uniform(360)) * M_PI / 180.0;
        CGFloat radius = _fieldR * 0.72 * sqrtf((CGFloat)arc4random_uniform(1000) / 1000.0);
        ball.center = CGPointMake(c.x + cos(angle) * radius, c.y + sin(angle) * radius);
        [_field addSubview:ball];
        [_balls addObject:ball];

        if (i >= (NSInteger)_velocities.count) {
            CGFloat va = ((CGFloat)arc4random_uniform(360)) * M_PI / 180.0;
            CGFloat speed = 20.0 + (CGFloat)arc4random_uniform(800) / 100.0; // 20~28
            [_velocities addObject:[NSValue valueWithCGPoint:CGPointMake(cos(va) * speed, sin(va) * speed)]];
        }
        [_jelly addObject:@0.0];
        [_jellyT addObject:@((CGFloat)arc4random_uniform(100) / 100.0)];
    }

    _closeAllBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    CGFloat closeR = 120.0;
    _closeAllBtn.frame = CGRectMake(_fieldSide / 2.0 + closeR * cos(-M_PI / 4.0) - 14.0,
                                    _fieldSide / 2.0 + closeR * sin(-M_PI / 4.0) - 14.0,
                                    28.0, 28.0);
    _closeAllBtn.backgroundColor = BHYellow();
    _closeAllBtn.layer.cornerRadius = 14.0;
    _closeAllBtn.layer.borderWidth = 2.0;
    _closeAllBtn.layer.borderColor = BHInk().CGColor;
    [_closeAllBtn setTitle:@"✕" forState:UIControlStateNormal];
    [_closeAllBtn setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    _closeAllBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightHeavy];
    [_closeAllBtn addTarget:self action:@selector(closeAll) forControlEvents:UIControlEventTouchUpInside];
    [_field addSubview:_closeAllBtn];

    _field.transform = CGAffineTransformMakeScale(0.6, 0.6);
    [UIView animateWithDuration:0.34 delay:0 usingSpringWithDamping:0.55 initialSpringVelocity:0.6 options:0 animations:^{
        self->_dim.alpha = 1.0;
        self->_field.transform = CGAffineTransformIdentity;
    } completion:nil];

    _lastTime = 0.0;
    _tickCount = 0;
    _lastTickCount = 0;
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
    _link.preferredFramesPerSecond = 60;
    [_link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];

    _tickWatchdog = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                     target:self
                                                   selector:@selector(checkTickProgress:)
                                                   userInfo:nil
                                                    repeats:YES];
}

- (void)addFieldDecorations {
    // 装饰层单独裁剪，不能裁 _field（会把 effectView 的 blur 裁坏）
    UIView *decor = [[UIView alloc] initWithFrame:_field.bounds];
    decor.backgroundColor = [UIColor clearColor];
    decor.layer.cornerRadius = _fieldSide / 2.0;
    decor.clipsToBounds = YES;
    decor.userInteractionEnabled = NO;
    [_field addSubview:decor];

    // 左上高光
    CAGradientLayer *hl = [CAGradientLayer layer];
    hl.type = kCAGradientLayerRadial;
    hl.colors = @[(id)[UIColor colorWithWhite:1.0 alpha:0.25].CGColor,
                  (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor];
    hl.frame = CGRectMake(_fieldSide * 0.08, _fieldSide * 0.05, _fieldSide * 0.56, _fieldSide * 0.34);
    hl.startPoint = CGPointMake(0.5, 0.5);
    hl.endPoint = CGPointMake(1.0, 1.0);
    hl.transform = CATransform3DMakeRotation(-0.31, 0, 0, 1);
    [decor.layer addSublayer:hl];

    // 底部内阴影
    CAGradientLayer *sh = [CAGradientLayer layer];
    sh.colors = @[(id)[UIColor colorWithWhite:0.0 alpha:0.0].CGColor,
                  (id)[UIColor colorWithWhite:0.0 alpha:0.06].CGColor];
    sh.frame = CGRectMake(0, _fieldSide * 0.55, _fieldSide, _fieldSide * 0.45);
    [decor.layer addSublayer:sh];

    // 一条虚线球面线
    CAShapeLayer *dash = [CAShapeLayer layer];
    dash.frame = decor.bounds;
    dash.fillColor = [UIColor clearColor].CGColor;
    dash.strokeColor = [BHInk() colorWithAlphaComponent:0.18].CGColor;
    dash.lineWidth = 1.0;
    dash.lineDashPattern = @[@4, @6];
    UIBezierPath *path = [UIBezierPath bezierPathWithOvalInRect:CGRectInset(decor.bounds, _fieldSide * 0.16, _fieldSide * 0.16)];
    dash.path = path.CGPath;
    [decor.layer addSublayer:dash];
}

#pragma mark 物理

- (void)tick:(CADisplayLink *)link {
    [self stepPhysics];
}

- (void)fallbackTick:(NSTimer *)timer {
    [self stepPhysics];
}

- (void)checkTickProgress:(NSTimer *)timer {
    if (_tickCount == _lastTickCount) {
        BHLog(@"tick stalled (count=%lu), switching to NSTimer", (unsigned long)_tickCount);
        [_link invalidate];
        _link = nil;
        if (!_fallbackTimer) {
            _fallbackTimer = [NSTimer timerWithTimeInterval:1.0 / 60.0
                                                     target:self
                                                   selector:@selector(fallbackTick:)
                                                   userInfo:nil
                                                    repeats:YES];
            [[NSRunLoop mainRunLoop] addTimer:_fallbackTimer forMode:NSRunLoopCommonModes];
        }
    } else {
        _lastTickCount = _tickCount;
    }
}

- (void)stepPhysics {
    CFTimeInterval now = CACurrentMediaTime();
    if (_lastTime <= 0.0) {
        _lastTime = now;
        return;
    }
    CGFloat dt = (CGFloat)(now - _lastTime);
    _lastTime = now;
    if (dt > 0.05) dt = 0.05;

    CGPoint c = CGPointMake(_fieldSide / 2.0, _fieldSide / 2.0);

    for (NSInteger i = 0; i < (NSInteger)_balls.count; i++) {
        BHCategoryBall *ball = _balls[i];
        CGPoint v = [_velocities[i] CGPointValue];
        CGFloat speed = hypot(v.x, v.y);
        CGFloat base = 24.0;
        if (speed > base * 1.5) {
            CGFloat ns = base + (speed - base) * expf(-(float)dt * 1.8f);
            v.x *= ns / speed;
            v.y *= ns / speed;
        }

        ball.center = CGPointMake(ball.center.x + v.x * dt, ball.center.y + v.y * dt);

        CGFloat bx = ball.center.x - c.x;
        CGFloat by = ball.center.y - c.y;
        CGFloat d = hypot(bx, by);
        if (d > _fieldR) {
            CGFloat nx = bx / d, ny = by / d;
            ball.center = CGPointMake(c.x + nx * _fieldR, c.y + ny * _fieldR);
            CGFloat vn = v.x * nx + v.y * ny;
            if (vn > 0) {
                v.x -= 2.0 * vn * nx;
                v.y -= 2.0 * vn * ny;
            }
        }

        CGFloat j = [_jelly[i] doubleValue];
        CGFloat jt = [_jellyT[i] doubleValue];
        if (j > 0.01) {
            jt += dt;
            j *= expf(-(float)dt * 2.0f);
        }
        [_jelly replaceObjectAtIndex:i withObject:@(j)];
        [_jellyT replaceObjectAtIndex:i withObject:@(jt)];
        CGFloat scale = 1.0 + 0.18 * j * sin(jt * 14.0);
        ball.transform = CGAffineTransformMakeScale(scale, scale);

        [_velocities replaceObjectAtIndex:i withObject:[NSValue valueWithCGPoint:v]];
    }

    for (NSInteger i = 0; i < (NSInteger)_balls.count; i++) {
        for (NSInteger j = i + 1; j < (NSInteger)_balls.count; j++) {
            BHCategoryBall *a = _balls[i];
            BHCategoryBall *b = _balls[j];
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

    if (_openGroup >= 0) {
        [self positionFuncPanelForGroup:_openGroup];
    }

    _tickCount++;
    if (_tickCount % 60 == 0) {
        CGPoint b0 = _balls.count ? _balls[0].center : CGPointZero;
        CGPoint v0 = _velocities.count ? [_velocities[0] CGPointValue] : CGPointZero;
        BHLog(@"tick#%lu ball0=%@ v=%@ field=%@ panel=%@",
              (unsigned long)_tickCount, NSStringFromCGPoint(b0), NSStringFromCGPoint(v0),
              NSStringFromCGPoint(_field.center),
              _funcPanel ? NSStringFromCGPoint(_funcPanel.center) : @"nil");
    }
}

- (void)positionFuncPanelForGroup:(NSInteger)idx {
    if (!_funcPanel || idx < 0 || idx >= (NSInteger)_balls.count) return;
    CGPoint bc = [_field convertPoint:_balls[idx].center toView:self];
    CGFloat cx = MIN(MAX(bc.x, 148.0), CGRectGetWidth(self.bounds) - 148.0);
    CGFloat cy = MIN(MAX(bc.y, 148.0), CGRectGetHeight(self.bounds) - 184.0);
    if (CGRectGetWidth(self.bounds) < 296.0) cx = CGRectGetMidX(self.bounds);
    if (CGRectGetHeight(self.bounds) < 354.0) cy = CGRectGetMidY(self.bounds);
    _funcPanel.center = CGPointMake(cx, cy + 29.0);
}

- (void)bhMoveFieldToPoint:(CGPoint)point {
    if (!_field) return;
    CGFloat half = _fieldSide / 2.0;
    CGFloat cx = MIN(MAX(point.x, half + 8.0), CGRectGetWidth(self.bounds) - half - 8.0);
    CGFloat cy = MIN(MAX(point.y, half + 8.0), CGRectGetHeight(self.bounds) - half - 8.0);
    _field.center = CGPointMake(cx, cy);
    if (_openGroup >= 0) [self positionFuncPanelForGroup:_openGroup];
}

#pragma mark 展开 / 收起

- (void)categoryTapped:(BHCategoryBall *)sender {
    if (_closingSub) return;
    NSInteger idx = sender.tag;
    if (_openGroup == idx) {
        [self closeSubPanel];
        return;
    }
    [self openGroupAtIndex:idx];
}

- (void)openGroupAtIndex:(NSInteger)idx {
    if (_closingSub) return;
    if (_openGroup >= 0 && _openGroup < (NSInteger)_balls.count) {
        _balls[_openGroup].on = NO;
    }
    _openGroup = idx;
    NSDictionary *g = _groups[idx];
    NSArray *items = g[@"items"];
    _balls[idx].on = YES;

    if (_funcPanel) {
        [_funcPanel removeFromSuperview];
        _funcPanel = nil;
    }
    [_funcButtons removeAllObjects];

    CGFloat circleSide = 280.0;
    _funcPanel = [[UIView alloc] initWithFrame:CGRectMake(0, 0, circleSide, circleSide + 58.0)];
    _funcPanel.backgroundColor = [UIColor clearColor];

    _circleView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, circleSide, circleSide)];
    BHHardShadow(_circleView, 4.0, 4.0, 0.10);
    _circleView.layer.shadowPath = [UIBezierPath bezierPathWithOvalInRect:_circleView.bounds].CGPath;
    BHAddGlass(_circleView, circleSide / 2.0);
    [self addCircleBorder:_circleView width:2.5];
    UIView *circleBg = [[UIView alloc] initWithFrame:_circleView.bounds];
    circleBg.backgroundColor = [UIColor clearColor];
    [circleBg addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(closeSubPanel)]];
    [_circleView addSubview:circleBg];
    [_funcPanel addSubview:_circleView];

    _centerBall = [[BHCategoryBall alloc] initWithFrame:CGRectMake(0, 0, 64, 64)];
    _centerBall.titleText = g[@"name"];
    _centerBall.iconName = g[@"icon"];
    _centerBall.on = YES;
    _centerBall.center = CGPointMake(circleSide / 2.0, circleSide / 2.0);
    [_centerBall addTarget:self action:@selector(closeSubPanel) forControlEvents:UIControlEventTouchUpInside];
    [_circleView addSubview:_centerBall];

    NSInteger n = (NSInteger)items.count;
    for (NSInteger i = 0; i < n; i++) {
        NSDictionary *item = items[i];
        CGFloat angle = (-90.0 + (CGFloat)i * 360.0 / (CGFloat)n) * M_PI / 180.0;
        CGPoint pos = CGPointMake(circleSide / 2.0 + cos(angle) * 100.0,
                                  circleSide / 2.0 + sin(angle) * 100.0);

        BHFuncButton *btn = [[BHFuncButton alloc] initWithFrame:CGRectMake(0, 0, 48, 48)];
        btn.center = pos;
        btn.key = item[@"key"];
        btn.shortTitle = item[@"short"];
        btn.on = BHSwitchEnabled(item[@"key"]);
        btn.tag = i;
        [btn addTarget:self action:@selector(funcTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_circleView addSubview:btn];
        [_funcButtons addObject:btn];
    }

    [self buildBarForGroup:idx];

    [self positionFuncPanelForGroup:idx];
    [self addSubview:_funcPanel];
    [UIView animateWithDuration:0.15 animations:^{
        self->_field.alpha = 0.12;
    }];

    _funcPanel.transform = CGAffineTransformMakeScale(0.6, 0.6);
    _funcPanel.alpha = 0.0;
    [UIView animateWithDuration:0.32 delay:0 usingSpringWithDamping:0.55 initialSpringVelocity:0.6 options:0 animations:^{
        self->_funcPanel.transform = CGAffineTransformIdentity;
        self->_funcPanel.alpha = 1.0;
    } completion:nil];

    for (NSInteger i = 0; i < (NSInteger)_funcButtons.count; i++) {
        BHFuncButton *btn = _funcButtons[i];
        btn.transform = CGAffineTransformMakeScale(0.01, 0.01);
        [UIView animateWithDuration:0.32 delay:(0.035 * i) usingSpringWithDamping:0.6 initialSpringVelocity:0.8 options:0 animations:^{
            btn.transform = CGAffineTransformIdentity;
        } completion:nil];
    }
}

- (void)buildBarForGroup:(NSInteger)idx {
    if (_bar) {
        [_bar removeFromSuperview];
        _bar = nil;
    }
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

    _barClip = [[UIView alloc] initWithFrame:_bar.bounds];
    _barClip.userInteractionEnabled = NO;
    [_bar addSubview:_barClip];
    BHAddGlass(_barClip, 17.0);
    [_funcPanel addSubview:_bar];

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

    UIButton *close = [UIButton buttonWithType:UIButtonTypeCustom];
    close.frame = CGRectMake(0, 0, 24, 24);
    close.backgroundColor = BHYellow();
    close.layer.cornerRadius = 12.0;
    close.layer.borderWidth = 2.0;
    close.layer.borderColor = BHInk().CGColor;
    [close setTitle:@"✕" forState:UIControlStateNormal];
    [close setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    close.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightHeavy];
    [close addTarget:self action:@selector(closeSubPanel) forControlEvents:UIControlEventTouchUpInside];
    [_bar addSubview:close];

    CGSize labelSize = [_barLabel sizeThatFits:CGSizeMake(200, 20)];
    CGFloat width = 12 + labelSize.width + 8 + 46 + 8 + 24 + 12;
    _bar.frame = CGRectMake(0, 0, width, 34);
    _barClip.frame = _bar.bounds;
    _bar.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:_bar.bounds cornerRadius:17.0].CGPath;
    _bar.center = CGPointMake(140.0, 280.0 + 29.0);

    _barLabel.frame = CGRectMake(12, 7, labelSize.width, 20);
    _allBtn.frame = CGRectMake(CGRectGetMaxX(_barLabel.frame) + 8, 5, 46, 24);
    close.frame = CGRectMake(CGRectGetMaxX(_allBtn.frame) + 8, 5, 24, 24);
}

- (void)funcTapped:(BHFuncButton *)btn {
    BOOL now = !BHSwitchEnabled(btn.key);
    BHSetSwitch(btn.key, now);
    btn.on = now;
    [btn bump];
    [self refreshBar];
}

- (void)allTapped {
    if (_openGroup < 0) return;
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
    if (_openGroup < 0) return;
    NSDictionary *g = _groups[_openGroup];
    NSArray *items = g[@"items"];
    NSInteger onCount = 0;
    for (NSDictionary *item in items) {
        if (BHSwitchEnabled(item[@"key"])) onCount++;
    }
    _barLabel.text = [NSString stringWithFormat:@"%@ %ld/%ld 已开", g[@"full"], (long)onCount, (long)items.count];
    [_allBtn setTitle:(onCount == (NSInteger)items.count ? @"全关" : @"全开") forState:UIControlStateNormal];

    CGSize labelSize = [_barLabel sizeThatFits:CGSizeMake(200, 20)];
    CGFloat width = 12 + labelSize.width + 8 + 46 + 8 + 24 + 12;
    CGRect barFrame = _bar.frame;
    barFrame.size.width = width;
    _bar.frame = barFrame;
    _barClip.frame = _bar.bounds;
    _barLabel.frame = CGRectMake(12, 7, labelSize.width, 20);
    _allBtn.frame = CGRectMake(CGRectGetMaxX(_barLabel.frame) + 8, 5, 46, 24);
    // close 按钮位置随宽度更新
    for (UIView *v in _bar.subviews) {
        if ([v isKindOfClass:[UIButton class]] && v != _allBtn) {
            v.frame = CGRectMake(CGRectGetMaxX(_allBtn.frame) + 8, 5, 24, 24);
        }
    }
}

- (void)handleBackgroundTap {
    if (_openGroup >= 0) {
        [self closeSubPanel];
    } else {
        [self closeAll];
    }
}

- (void)closeSubPanel {
    if (_openGroup < 0 || _closingSub) return;
    _closingSub = YES;

    NSInteger idx = _openGroup;
    if (idx >= 0 && idx < (NSInteger)_balls.count) {
        BHCategoryBall *ball = _balls[idx];
        CGFloat intensity = 0.2 + (CGFloat)arc4random_uniform(800) / 1000.0;
        CGFloat angle = ((CGFloat)arc4random_uniform(360)) * M_PI / 180.0;
        CGFloat speed = 184.0 + intensity * 336.0;
        CGPoint v = CGPointMake(cos(angle) * speed, sin(angle) * speed);
        [_velocities replaceObjectAtIndex:idx withObject:[NSValue valueWithCGPoint:v]];
        [_jelly replaceObjectAtIndex:idx withObject:@1.0];
        [_jellyT replaceObjectAtIndex:idx withObject:@((CGFloat)arc4random_uniform(100) / 100.0)];
        ball.on = NO;
    }
    [UIView animateWithDuration:0.15 animations:^{
        self->_field.alpha = 1.0;
    }];

    UIView *panel = _funcPanel;
    [UIView animateWithDuration:0.14 animations:^{
        panel.transform = CGAffineTransformMakeScale(0.5, 0.5);
        panel.alpha = 0.0;
    } completion:^(BOOL finished) {
        [panel removeFromSuperview];
        if (self->_funcPanel == panel) self->_funcPanel = nil;
        self->_openGroup = -1;
        self->_closingSub = NO;
    }];
}

- (void)closeAll {
    if (_closingAll) return;
    _closingAll = YES;
    if (_openGroup >= 0 && _openGroup < (NSInteger)_balls.count) {
        _balls[_openGroup].on = NO;
    }
    _openGroup = -1;

    [UIView animateWithDuration:0.16 animations:^{
        self->_funcPanel.transform = CGAffineTransformMakeScale(0.5, 0.5);
        self->_funcPanel.alpha = 0.0;
        self->_field.transform = CGAffineTransformMakeScale(0.9, 0.9);
        self->_field.alpha = 0.0;
        self->_dim.alpha = 0.0;
    } completion:^(BOOL finished) {
        [self->_link invalidate];
        self->_link = nil;
        [self->_tickWatchdog invalidate];
        self->_tickWatchdog = nil;
        [self->_fallbackTimer invalidate];
        self->_fallbackTimer = nil;
        [self removeFromSuperview];
        if (self.onClose) self.onClose();
    }];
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
    BHGlassPanel *_panel;
    CGPoint _ballCenter;
    BOOL _usingWindow;
    BOOL _panelFallback;
    __weak UIWindow *_panelHostWindow;
    BOOL _observingWindow;
    CADisplayLink *_ballLink;
    CFTimeInterval _ballLastTime;
    CGPoint _ballVelocity;
    NSUInteger _ballTickCount;
    BOOL _dragging;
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
        sx = CGRectGetWidth(screen) - 40.0;
        sy = CGRectGetHeight(screen) * 0.62;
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
        // 兜底：拿不到 scene 就挂到 keyWindow 上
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

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [_ball addGestureRecognizer:pan];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap:)];
    [_ball addGestureRecognizer:tap];

    CGFloat va = ((CGFloat)arc4random_uniform(360)) * M_PI / 180.0;
    CGFloat vs = 20.0 + (CGFloat)arc4random_uniform(800) / 100.0;
    _ballVelocity = CGPointMake(cos(va) * vs, sin(va) * vs);
    _ballLastTime = 0.0;
    _ballLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(ballTick:)];
    [_ballLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];

    BHLog(@"build=%@", kBHBuildTag);
    BHLog(@"log=%@", BHLogFilePath());
}

- (void)ballTick:(CADisplayLink *)link {
    CFTimeInterval now = CACurrentMediaTime();
    if (_ballLastTime <= 0.0) {
        _ballLastTime = now;
        return;
    }
    CGFloat dt = (CGFloat)(now - _ballLastTime);
    _ballLastTime = now;
    if (dt > 0.05) dt = 0.05;

    if (_dragging) return;
    if (_panel && _panelFallback) return; // 退路：面板居中，不跟随

    CGRect screen = [UIScreen mainScreen].bounds;
    CGFloat minX = 30.0, maxX = CGRectGetWidth(screen) - 30.0;
    CGFloat minY = 50.0, maxY = CGRectGetHeight(screen) - 40.0;

    _ballCenter.x += _ballVelocity.x * dt;
    _ballCenter.y += _ballVelocity.y * dt;

    if (_ballCenter.x < minX) { _ballCenter.x = minX; _ballVelocity.x = fabs(_ballVelocity.x); }
    if (_ballCenter.x > maxX) { _ballCenter.x = maxX; _ballVelocity.x = -fabs(_ballVelocity.x); }
    if (_ballCenter.y < minY) { _ballCenter.y = minY; _ballVelocity.y = fabs(_ballVelocity.y); }
    if (_ballCenter.y > maxY) { _ballCenter.y = maxY; _ballVelocity.y = -fabs(_ballVelocity.y); }

    if (_usingWindow) {
        gBHWindow.center = _ballCenter;
    } else {
        _ball.center = _ballCenter;
    }
    if (_panel) {
        [_panel bhMoveFieldToPoint:_ballCenter];
    }

    _ballTickCount++;
    if (_ballTickCount % 120 == 0) {
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        [defaults setDouble:_ballCenter.x forKey:@"BHBallCenterX"];
        [defaults setDouble:_ballCenter.y forKey:@"BHBallCenterY"];
        BHLog(@"ball tick#%lu center=%@ v=%@ panel=%@", (unsigned long)_ballTickCount,
              NSStringFromCGPoint(_ballCenter), NSStringFromCGPoint(_ballVelocity),
              _panel ? @"open" : @"closed");
    }
}

- (CGPoint)clampCenter:(CGPoint)center inBounds:(CGRect)bounds {
    CGFloat minX = 30.0;
    CGFloat maxX = CGRectGetWidth(bounds) - 30.0;
    CGFloat minY = 50.0;
    CGFloat maxY = CGRectGetHeight(bounds) - 40.0;
    if (maxX < minX) maxX = minX;
    if (maxY < minY) maxY = minY;
    center.x = MIN(MAX(center.x, minX), maxX);
    center.y = MIN(MAX(center.y, minY), maxY);
    return center;
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    if (_panel && _panelFallback) return; // 退路面板居中，不跟随拖动
    UIView *ref = _usingWindow ? gBHWindow : _ball.superview;
    if (!ref) return;

    if (pan.state == UIGestureRecognizerStateBegan) {
        _dragging = YES;
    }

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
    if (_panel) {
        [_panel bhMoveFieldToPoint:newCenter];
    }

    if (pan.state == UIGestureRecognizerStateEnded ||
        pan.state == UIGestureRecognizerStateCancelled) {
        _dragging = NO;
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        [defaults setDouble:_ballCenter.x forKey:@"BHBallCenterX"];
        [defaults setDouble:_ballCenter.y forKey:@"BHBallCenterY"];
        [defaults synchronize];
    }
}

- (void)handleTap:(UITapGestureRecognizer *)tap {
    BHLog(@"tap: ballCenter=%@ overlayHidden=%d panel=%@", NSStringFromCGPoint(_ballCenter),
          _usingWindow ? gBHWindow.hidden : 1, _panel ? @"yes" : @"no");
    if (_panel) {
        BOOL stale = (_panel.window == nil || _panel.window.hidden || _panel.hidden ||
                      _panel.superview == nil ||
                      _panel.frame.size.width < 100.0 || _panel.frame.size.height < 100.0);
        if (!stale) {
            [_panel closeAll];
            return;
        }
        BHLog(@"stale panel detected, clearing");
        [_panel removeFromSuperview];
        _panel = nil;
        gBHGlassPlainFallback = NO;
        [self stopObservingWindowChanges];
        [self restoreBallWindow];
    }
    if (_usingWindow && gBHWindow.hidden) {
        BHLog(@"ball window was hidden without panel, restoring");
        [self restoreBallWindow];
    }
    [self openPanel];
}

- (void)restoreBallWindow {
    if (!_usingWindow) return;
    gBHWindow.frame = CGRectMake(_ballCenter.x - 28.0, _ballCenter.y - 28.0, 56.0, 56.0);
    _ball.center = CGPointMake(28.0, 28.0);
    gBHWindow.hidden = NO;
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
    for (UIWindow *w in all) {
        if (w == gBHWindow) continue;                    // 绝不选自己的球窗口
        if (w.hidden) continue;
        if (w.windowLevel != UIWindowLevelNormal) continue;
        if (w.bounds.size.width <= 0 || w.bounds.size.height <= 0) continue;
        if (fabs(w.bounds.size.width - screen.size.width) > 1.0 ||
            fabs(w.bounds.size.height - screen.size.height) > 1.0) continue;
        if (w.isKeyWindow) { best = w; break; } // 只认 key window，避免加到不可见窗口
    }

    if (best) {
        BHLog(@"host chosen: %@ isSelf=0 bounds=%@ hidden=%d key=%d",
              NSStringFromClass(best.class), NSStringFromCGRect(best.bounds), best.hidden, best.isKeyWindow);
    } else {
        BHLog(@"host chosen: nil");
    }
    return best;
}

- (void)logPanelState:(NSString *)tag {
    if (!_panel) { BHLog(@"%@ panel=nil", tag); return; }
    NSInteger idx = -1;
    if (_panel.superview) idx = (NSInteger)[_panel.superview.subviews indexOfObject:_panel];
    NSString *superName = _panel.superview ? NSStringFromClass(_panel.superview.class) : @"nil";
    BHLog(@"%@ frame=%@ super=%@ window=%@ alpha=%.2f hidden=%d topIndex=%ld field=%@ renderable=%d",
          tag, NSStringFromCGRect(_panel.frame), superName,
          _panel.window ? @"yes" : @"nil", _panel.alpha, _panel.hidden, (long)idx,
          NSStringFromCGRect([_panel bhFieldFrame]), [_panel bhIsRenderable]);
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

    UIView *container = _panel.superview;
    if (container.subviews.lastObject != _panel) [container bringSubviewToFront:_panel];
    BOOL top = (container.subviews.lastObject == _panel);
    BHLog(@"verify: top=%d", top);
    return top;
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
        BHLog(@"showPanel: host nil, restoring ball");
        [self restoreBallWindow];
        return;
    }
    _panelFallback = fallback;
    gBHGlassPlainFallback = fallback;

    if (fallback) {
        gBHWindow.frame = [UIScreen mainScreen].bounds;
        gBHWindow.hidden = NO;
    }

    _panel = [[BHGlassPanel alloc] initWithFrame:host.bounds];
    __weak typeof(self) weakSelf = self;
    _panel.onClose = ^{
        [weakSelf panelDidClose];
    };

    UIView *container = fallback ? host.rootViewController.view : host;
    [container addSubview:_panel];
    if (!fallback) [host bringSubviewToFront:_panel];
    [self logPanelState:@"after addSubview"];
    CGPoint anchor = fallback ? CGPointMake(CGRectGetMidX(host.bounds), CGRectGetMidY(host.bounds)) : _ballCenter;
    [_panel presentAtPoint:anchor];
    if (!fallback) [host bringSubviewToFront:_panel];

    _panelHostWindow = host;
    BHLog(@"render: branch=%@ glass=%@ tintAlpha=%.2f dimAlpha=%.2f host=%@",
          fallback ? @"fallback" : @"host", gBHLastGlassType, gBHLastTintAlpha,
          kBHDimAlpha, NSStringFromClass(host.class));
    [self logPanelState:@"after present"];
    [self startObservingWindowChanges];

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
    UIWindow *host = _panelHostWindow;
    if (![self verifyPanelInHost:host]) {
        BHLog(@"panel verify failed at +0.3s");
        [self abortPanelAndMaybeFallback];
        return;
    }
    BHLog(@"panel verified (ball stays visible)");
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
    [_panel removeFromSuperview];
    _panel = nil;
    _panelHostWindow = nil;
    _panelFallback = NO;
    gBHGlassPlainFallback = NO;
    [self stopObservingWindowChanges];

    if (!wasFallback) {
        BHLog(@"fallback to overlay window with plain tint");
        [self showPanelInHost:gBHWindow fallback:YES];
        return;
    }

    BHLog(@"fallback also failed, restoring ball");
    [self restoreBallWindow];
}

- (void)startObservingWindowChanges {
    if (_observingWindow) return;
    _observingWindow = YES;
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleWindowChanged:)
                                                 name:UIWindowDidBecomeKeyNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleWindowChanged:)
                                                 name:UISceneDidActivateNotification
                                               object:nil];
}

- (void)stopObservingWindowChanges {
    if (!_observingWindow) return;
    _observingWindow = NO;
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIWindowDidBecomeKeyNotification object:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UISceneDidActivateNotification object:nil];
}

- (void)handleWindowChanged:(NSNotification *)note {
    if (!_panel || _panelFallback) return;
    UIWindow *newHost = [self bhHostWindow];
    if (!newHost || newHost == _panelHostWindow) return;
    BHLog(@"host changed -> %@", NSStringFromClass(newHost.class));
    [_panel removeFromSuperview];
    _panel.frame = newHost.bounds;
    [newHost addSubview:_panel];
    [newHost bringSubviewToFront:_panel];
    _panelHostWindow = newHost;
    [self logPanelState:@"after host change"];
}

- (void)panelDidClose {
    [self stopObservingWindowChanges];
    _panel = nil;
    _panelHostWindow = nil;
    gBHGlassPlainFallback = NO;
    if (_usingWindow) {
        if (_panelFallback) {
            [self restoreBallWindow];
        }
        gBHWindow.hidden = NO;
    }
    _panelFallback = NO;
}

@end
