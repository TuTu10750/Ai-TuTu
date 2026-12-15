// BHOverlay.m — 066 无大圆盘自由漂浮面板
// 入口球 56pt 可拖；点开后 4 颗分类球全屏自由漂；点分类球开功能环；收子面板球弹飞、功能球追着吸回；点空白 4 球飞回入口球。
#import "BHVirtualLocation.h"
#import "BHOverlay.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import "BHRemove.h"
#import "BHFlex.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>
#import <stdarg.h>

#pragma mark - 日志（NSLog + Documents/BHOverlay.log）

static NSString *const kBHBuildTag = @"076ALBUMCITY13";   // REV14 §3 旧 tag 清零
// REV14 §1.13：独立取证球编译期开关（成品时由 Arue 定：移除或并入功能，代码里不写死）
#define BH_ENABLE_DUMP_BALL 1

// REV8 §1.3：供其它翻译单元取当前 build tag（替代写死的旧文案）
NSString *BHCurrentBuildTag(void) { return kBHBuildTag; }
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

// PROBE-BUNDLE §1：日志可靠性修法（只动写盘）
static void BHLogArchivePreviousIfNeeded(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSString *path = BHLogFilePath();
        NSFileManager *fm = [NSFileManager defaultManager];
        NSDictionary *a = [fm attributesOfItemAtPath:path error:nil];
        if (a && [a fileSize] > 0) {
            NSDateFormatter *df = [[NSDateFormatter alloc] init];
            df.dateFormat = @"yyyyMMdd-HHmmss";
            NSString *dst = [[path stringByDeletingLastPathComponent]
                             stringByAppendingPathComponent:[NSString stringWithFormat:@"BHOverlay-%@.log", [df stringFromDate:[NSDate date]]]];
            [fm moveItemAtPath:path toPath:dst error:nil];
        }
        [[NSData data] writeToFile:path atomically:YES];
    });
}

static void BHLogWriteLine(NSString *line) {
    static NSLock *lock = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ lock = [[NSLock alloc] init]; });
    [lock lock];
    BHLogArchivePreviousIfNeeded();
    NSString *path = BHLogFilePath();
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:path]) [fm createFileAtPath:path contents:[NSData data] attributes:nil];
    NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
    if (fh) {
        @try {
            [fh seekToEndOfFile];
            [fh writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
            [fh synchronizeFile];
        } @finally { [fh closeFile]; }
    }
    [lock unlock];
}

void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);   // REV20：让编译器做格式检查
void BHLog(NSString *fmt, ...) {   // 074：去 static，给 BHRemove.m 用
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
    static dispatch_once_t bootOnce;
    dispatch_once(&bootOnce, ^{
        NSString *boot = [NSString stringWithFormat:@"[%@] probe log boot build=%@ base=7e111ecf4def33cf7abbe83417a17dba6eac83cf injected=1\n", stamp, kBHBuildTag];
        BHLogWriteLine(boot);
    });
    BHLogWriteLine([NSString stringWithFormat:@"[%@] %@\n", stamp, msg]);
}

#pragma mark - 外观

static UIColor *BHYellow(void) {
    return [UIColor colorWithRed:1.0 green:0.835 blue:0.0 alpha:1.0];
}

// 069R2：横条删除后 BHMuted 已无调用点，一并删除避免 -Werror
static UIColor *BHInk(void) {
    return [UIColor labelColor];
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

static CGFloat BHBreatScaleForPhase(CGFloat phase) {
    CGFloat tri = phase < 0.5 ? phase * 2.0 : (2.0 - phase * 2.0);
    return 1.0 + 0.06 * (tri * tri * (3.0 - 2.0 * tri));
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
    CALayer *pres = [self.layer presentationLayer];
    CGFloat cur = [self breatScaleNow];
    if (pres) {
        CGFloat pv = [[pres valueForKeyPath:@"transform.scale"] doubleValue];
        if (pv >= 0.99 && pv <= 1.07) cur = pv;
    }

    CFTimeInterval now = CACurrentMediaTime();
    CGFloat phase = (CGFloat)fmod(now, 3.4) / 3.4;
    CFTimeInterval remain = (phase < 0.5 ? 0.5 - phase : 1.5 - phase) * 3.4;
    if (remain < 0.05) remain = 0.05;

    CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
    a.calculationMode = kCAAnimationLinear;
    NSMutableArray *vals = [NSMutableArray array];
    NSMutableArray *keys = [NSMutableArray array];
    [vals addObject:@(cur)];
    [keys addObject:@0.0];
    CGFloat t = 0.0;
    CGFloat ph = phase;
    while (t < 3.4 - remain) {
        ph = fmod(ph + 0.05, 1.0);
        t += 0.05;
        [vals addObject:@(BHBreatScaleForPhase(ph))];
        [keys addObject:@(t / 3.4)];
    }
    [vals addObject:@(BHBreatScaleForPhase(phase))];
    [keys addObject:@1.0];
    a.values = vals;
    a.keyTimes = keys;
    a.duration = 3.4;
    a.repeatCount = HUGE_VALF;
    a.removedOnCompletion = NO;
    [self.layer addAnimation:a forKey:@"breathe"];
}

- (CGFloat)breatScaleNow {
    CFTimeInterval now = CACurrentMediaTime();
    return BHBreatScaleForPhase((CGFloat)fmod(now, 3.4) / 3.4);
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
@property (nonatomic, copy) NSString *key;      // 单开关球（非去广分类）
@property (nonatomic, copy) NSArray<NSString *> *keys;   // 页面球：整组 key（PANEL-REGROUP）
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

@class BHOverlay;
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
    NSUInteger _ringGen;
    BOOL _closingSub;
    BOOL _closingAll;
    NSInteger _closingAllDone;
    NSUInteger _panelGen;      // 071：面板世代号，旧定时器见到增代直接退出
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
        // PANEL-REGROUP：去广按页合并——13 个单开关 → 6 个页面球（底层 key 一个没动）
        @{ @"name": @"去广", @"full": @"广告净化", @"icon": @"sparkles",
           @"items": @[
               @{ @"short": @"身边", @"keys": @[ BHKeyNoNearbyAd, BHKeyNoDatingBanner, BHKeyNoCarousel, BHKeyNoNearbyListAd ] },
               @{ @"short": @"聊天", @"keys": @[ BHKeyNoOfficialAcct, BHKeyNoCallModule, BHKeyNoSessionCallCard, BHKeyNoChatHeart ] },
               @{ @"short": @"我的", @"keys": @[ BHKeyNoMineVip, BHKeyNoMineService ] },
               @{ @"short": @"访客", @"keys": @[ BHKeyNoVisitorAd ] },
               @{ @"short": @"开屏", @"keys": @[ BHKeyNoSplash ] },
               @{ @"short": @"底栏", @"keys": @[ BHKeyCleanTabbar ] },
               @{ @"key": BHKeyNoSameCityAd, @"short": @"同城" }
           ] },
        @{ @"name": @"特权", @"full": @"特权", @"icon": @"crown",
           @"items": @[
               @{ @"key": BHKeyLocalSVIP, @"short": @"SVIP" },
               @{ @"key": BHKeyPrivilegeAll, @"short": @"全开" }
           ] },
        @{ @"name": @"相册", @"full": @"相册", @"icon": @"photo",
           @"items": @[
               @{ @"key": BHKeyAlbumSave, @"short": @"保存" },
               @{ @"key": BHKeyPrivacyAlbum, @"short": @"隐私" },
               @{ @"key": BHKeySaveNoWatermark, @"short": @"水印" },
               @{ @"key": BHKeyScreenshotOff, @"short": @"截图" },
               @{ @"key": BHKeyPhotoIndexFix, @"short": @"索引" },
               @{ @"key": BHKeyPhotoSwipeFix, @"short": @"滑动" },
               @{ @"key": BHKeyHiQuality, @"short": @"画质" },
               @{ @"key": BHKeyChatScreenshotOff, @"short": @"聊截" },
               @{ @"key": BHKeyLocalCache, @"short": @"缓存" },   // 076ALBUMCITY12i   // 076ALBUMCITY12
           ] },
        // 069：第 5 个分类球「增强」，只放操作轨迹开关
        // 076ALBUMCITY13：独立「定位」球（点「虚拟」= 开关并在开启时弹设点框）
        @{ @"name": @"定位", @"full": @"虚拟定位", @"icon": @"location.fill",
           @"items": @[
               @{ @"key": BHKeyVirtualLocation, @"short": @"虚拟" }
           ] },
        @{ @"name": @"增强", @"full": @"增强", @"icon": @"wand.and.stars",
           @"items": @[
               @{ @"key": BHKeyTouchTrail, @"short": @"轨迹" },
               @{ @"key": BHKeyFlexDebug, @"short": @"调试" }   // REV22：FLEX 调试球开关（默认关）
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
        case 3: p = CGPointMake(0.62 * W, 0.62 * H); break;
        default: p = CGPointMake(0.78 * W, 0.86 * H); break;   // 069：第 5 个锚点，与其余 4 点分离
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
    if (_balls.count < 5) return NO;   // 069：5 个分类球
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
            // 069R2 b：把飞出末速度交给漂移状态（用落点方向的曲率速度，不从随机 24pt/s 冷启动）
            ball.center = to;
            ball.transform = CGAffineTransformIdentity;
            [_flyActive replaceObjectAtIndex:i withObject:@0.0];
            {
                CGFloat total = 0.55;
                CGFloat prevT = 0.94;
                CGFloat e0 = BHEaseOutBack(prevT);
                CGFloat e1 = BHEaseOutBack(1.0);
                CGFloat vx = (to.x - from.x) * (e1 - e0) / (0.06 * total);
                CGFloat vy = (to.y - from.y) * (e1 - e0) / (0.06 * total);
                CGFloat vsp = hypot(vx, vy);
                CGFloat cap = 240.0;
                if (vsp > cap) { vx *= cap / vsp; vy *= cap / vsp; }
                if (vsp < 24.0) {
                    CGFloat a = ((CGFloat)arc4random_uniform(360)) * M_PI / 180.0;
                    vx = cos(a) * 24.0; vy = sin(a) * 24.0;
                }
                [_velocities replaceObjectAtIndex:i withObject:[NSValue valueWithCGPoint:CGPointMake(vx, vy)]];
            }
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

        // 069 a/b：漂移改弹簧——速度向目标速度指数收敛，转向连续（角速度缓变），边界软回弹
        CGPoint v = [_velocities[i] CGPointValue];
        CGFloat sp = hypot(v.x, v.y);
        if (sp < 0.001) { v = CGPointMake(base, 0); sp = base; }
        CGFloat targetAngle = atan2(v.y, v.x);
        targetAngle += sin(now * 0.37 + (CGFloat)i * 1.7) * 0.9 * dt; // 连续转向，不做随机跳变
        CGFloat want = base + sin(now * 0.21 + (CGFloat)i) * 4.0;      // 24 ± 4 pt/s 缓慢起伏
        CGFloat kc = 1.0 - expf(-(float)dt * 2.2f);
        CGFloat nvx = cos(targetAngle) * want;
        CGFloat nvy = sin(targetAngle) * want;
        v.x += (nvx - v.x) * kc;
        v.y += (nvy - v.y) * kc;

        // 软边界：侵入带（36pt）内施加正比回复力，不归零、不取反，保留切向速度
        CGFloat band = 36.0;
        CGFloat minX = 28.0, maxX = W - 28.0, minY = 28.0, maxY = H - 28.0;
        CGFloat push = 900.0;
        if (ball.center.x < minX - band) { ball.center = CGPointMake(minX - band, ball.center.y); }
        if (ball.center.x > maxX + band) { ball.center = CGPointMake(maxX + band, ball.center.y); }
        if (ball.center.y < minY - band) { ball.center = CGPointMake(ball.center.x, minY - band); }
        if (ball.center.y > maxY + band) { ball.center = CGPointMake(ball.center.x, maxY + band); }
        if (ball.center.x < minX) v.x += (minX - ball.center.x) * push * dt;
        if (ball.center.x > maxX) v.x -= (ball.center.x - maxX) * push * dt;
        if (ball.center.y < minY) v.y += (minY - ball.center.y) * push * dt;
        if (ball.center.y > maxY) v.y -= (ball.center.y - maxY) * push * dt;

        ball.center = CGPointMake(ball.center.x + v.x * dt, ball.center.y + v.y * dt);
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
                // 069 a：弹簧斥力，按重叠量施力，平滑分开（不硬推）
                CGFloat d = sqrt(d2);
                CGFloat overlap = 62.0 - d;
                CGFloat nx = dx / d, ny = dy / d;
                CGPoint va = [_velocities[i] CGPointValue];
                CGPoint vb = [_velocities[j] CGPointValue];
                CGFloat f = overlap * 12.0 * dt;
                va.x -= nx * f; va.y -= ny * f;
                vb.x += nx * f; vb.y += ny * f;
                [_velocities replaceObjectAtIndex:i withObject:[NSValue valueWithCGPoint:va]];
                [_velocities replaceObjectAtIndex:j withObject:[NSValue valueWithCGPoint:vb]];
                CGFloat corr = overlap * 0.25;
                a.center = CGPointMake(a.center.x - nx * corr, a.center.y - ny * corr);
                b.center = CGPointMake(b.center.x + nx * corr, b.center.y + ny * corr);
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
                // 069 a：软排斥——按侵入量逐步推开，不直接写死位置
                CGFloat nx = dx / d, ny = dy / d;
                CGFloat over = 170.0 - d;
                CGFloat step = MIN(over, over * 6.0 * dt + 1.2);
                b.center = CGPointMake(b.center.x + nx * step, b.center.y + ny * step);
                CGPoint vb = [_velocities[i] CGPointValue];
                vb.x += nx * over * 6.0 * dt;
                vb.y += ny * over * 6.0 * dt;
                [_velocities replaceObjectAtIndex:i withObject:[NSValue valueWithCGPoint:vb]];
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
            subOffStr = @"none"; // 069R2：横条已删除，subOff 恒为 none
        }
        BHLog(@"tick#%lu ball=%@ balls={%@} open=%@ ring=%@ off=%@ subOff=%@",
              (unsigned long)_tickCount, NSStringFromCGPoint(_entryCenter), bs,
              openStr, ringStr, offStr, subOffStr);
    }
}

#pragma mark 点按 / 开环

// REV15 §1.4：BHPanel 的两个关闭入口转调 -=BHOverlay dropCloseShouldSkip:=（见 BHOverlay 实现体里的 shouldDropClose:）。

- (void)backgroundTapped {
    if ([BHOverlay dropCloseShouldSkip:@"background"]) return;
    if (_closingAll) return;
    if (_openGroup >= 0) {
        [self closeSubPanel];
    } else {
        [self closeAll];
    }
}

- (void)ballTapped:(BHCategoryBall *)ball {
    if ([BHOverlay dropCloseShouldSkip:@"category"]) return;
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
    CGFloat radius = (n >= 7) ? 110.0 : 100.0;   // PANEL-REGROUP：去广 6 个页面球，走 n<7 的 100pt 分支（半径本身未改）
    CGFloat W = CGRectGetWidth(self.bounds), H = CGRectGetHeight(self.bounds);

    for (NSInteger i = 0; i < n; i++) {
        NSDictionary *item = items[i];
        BHFuncButton *btn = [[BHFuncButton alloc] initWithFrame:CGRectMake(0, 0, 48, 48)];
        btn.key = item[@"key"];
        btn.keys = item[@"keys"];
        btn.shortTitle = item[@"short"];
        if (btn.keys.count > 0) {
            // 页面球状态 = 该组是否全开（不许半开态）
            BOOL allOn = YES;
            for (NSString *k in btn.keys) { if (!BHSwitchEnabled(k)) { allOn = NO; break; } }
            btn.on = allOn;
        } else {
            btn.on = BHSwitchEnabled(item[@"key"]);
        }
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
        // 069 c：去掉 0.70 死区，关键帧从 0 开始；duration 按距离（0.45s ± 0.1s）
        CGFloat dist = hypot(target.x - ball.center.x, target.y - ball.center.y);
        CGFloat dur = MIN(0.55, MAX(0.35, 0.35 + dist / 800.0));
        [UIView animateKeyframesWithDuration:dur delay:(0.045 * i)
                                     options:UIViewKeyframeAnimationOptionCalculationModeCubic
                                  animations:^{
            [UIView addKeyframeWithRelativeStartTime:0.0 relativeDuration:0.62 animations:^{
                btn.center = overshoot;
                btn.transform = CGAffineTransformMakeScale(1.14, 1.14);
                btn.alpha = 1.0;
            }];
            [UIView addKeyframeWithRelativeStartTime:0.62 relativeDuration:0.38 animations:^{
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

// 076ALBUMCITY13：虚拟定位设点对话框
//   纬度/经度两个输入框，预填当前值；「清除」按钮清掉已设点。
// 076ALBUMCITY13：取当前最上层可用于 present 的 VC（keyWindow 根 + 一路 presented）
- (UIViewController *)vlocTopVC {
    UIWindow *kw = [UIApplication sharedApplication].keyWindow;
    if (!kw) {
        for (UIWindow *w in [UIApplication sharedApplication].windows) {
            if (w.isKeyWindow) { kw = w; break; }
        }
    }
    if (!kw) kw = [UIApplication sharedApplication].windows.firstObject;
    UIViewController *vc = kw.rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    return vc;
}

- (void)vlocAskTarget {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"虚拟定位设点"
                                                               message:@"输入纬度 / 经度（例如 31.2304 / 121.4737）"
                                                        preferredStyle:UIAlertControllerStyleAlert];
    double curLat = 0, curLng = 0;
    BHVLocGetTarget(&curLat, &curLng);
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"纬度 -90 ~ 90";
        tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
        if (BHVLocHasTarget()) tf.text = [NSString stringWithFormat:@"%.6f", curLat];
    }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"经度 -180 ~ 180";
        tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
        if (BHVLocHasTarget()) tf.text = [NSString stringWithFormat:@"%.6f", curLng];
    }];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"清除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        BHVLocClearTarget();
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *ls = ac.textFields.firstObject.text ?: @"";
        NSString *gs = ac.textFields.lastObject.text ?: @"";
        double lat = ls.doubleValue, lng = gs.doubleValue;
        if (fabs(lat) > 90.0 || fabs(lng) > 180.0 ||
            (fabs(lat) < 0.000001 && fabs(lng) < 0.000001)) {
            BHLog(@"[BHVLoc] reject invalid lat=%.6f lng=%.6f", lat, lng);
            UIAlertController *bad = [UIAlertController alertControllerWithTitle:@"坐标无效"
                                                                          message:@"纬度须在 -90~90、经度在 -180~180，且不能是 0,0"
                                                                   preferredStyle:UIAlertControllerStyleAlert];
            [bad addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
            UIViewController *top = [self vlocTopVC];
            if (top) [top presentViewController:bad animated:YES completion:nil];
            return;
        }
        BHVLocSetTarget(lat, lng);
    }]];
    UIViewController *top = [self vlocTopVC];
    if (top) [top presentViewController:ac animated:YES completion:nil];
    else BHLog(@"[BHVLoc] no top VC to present");
}

- (void)funcTapped:(BHFuncButton *)btn {
    if (_closingSub || _closingAll) return;
    if (btn.keys.count > 0) {
        // PANEL-REGROUP：页面球——整组一起开/关（未全开→全开；已全开→全关），只此一处实现
        BOOL allOn = YES;
        for (NSString *k in btn.keys) { if (!BHSwitchEnabled(k)) { allOn = NO; break; } }
        BOOL now = !allOn;
        for (NSString *k in btn.keys) BHSetSwitch(k, now);
        btn.on = now;
        [btn bump];
        BHLog(@"panel: page-ball %@ -> %@ (n=%lu)", btn.shortTitle, now ? @"on" : @"off", (unsigned long)btn.keys.count);
        return;
    }
    BOOL now = !BHSwitchEnabled(btn.key);
    BHSetSwitch(btn.key, now);
    btn.on = now;
    [btn bump];

    // 076ALBUMCITY13：虚拟定位——开启时弹设点框（输入纬度/经度）
    if ([btn.key isEqualToString:BHKeyVirtualLocation]) {
        BHLog(@"vloc: switch=%@ target=%@", now ? @"on" : @"off", BHVLocTargetText());
        if (now) [self vlocAskTarget];
    }

    if ([btn.key isEqualToString:BHKeyTouchTrail]) {
        BHLog(@"trail: switch=%@", now ? @"on" : @"off");
    }
    if ([btn.key isEqualToString:BHKeyFlexDebug]) {
        BHLog(@"flex: switch=%@", now ? @"on" : @"off");
        BHFlexSetEnabled(now);
    }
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
    CGPoint entry = _entryCenter;
    NSInteger total = (NSInteger)_balls.count;
    __weak typeof(self) weakSelf = self;
    for (NSInteger i = 0; i < total; i++) {
        BHCategoryBall *ball = _balls[i];
        [UIView animateWithDuration:0.45 delay:(0.05 * i)
                            options:UIViewAnimationOptionCurveEaseInOut // 069 g：起步不发滞、收尾不发冲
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
static UIWindow *gBHTrailWindow = nil;

@interface BHOverlay () <UIGestureRecognizerDelegate>
- (void)bhCollapsePanelForFLEX;   // REV22：供 FLEX 球点按时收起面板
@end

@implementation BHOverlay {



    BHBallView *_ball;
    BHPanel *_panel;
    CGPoint _ballCenter;
    BOOL _usingWindow;
    BOOL _panelFallback;
    __weak UIWindow *_panelHostWindow;
    BOOL _entryHidden;
    BOOL _ballPressed;
    BOOL _ballSpringing;
    BOOL _pressing;
    BOOL _dragging;
    // 操作轨迹（BHTouchTrail）
    UIWindow *_trailHostWindow;
    UITapGestureRecognizer *_trailHostTap;
    UIPanGestureRecognizer *_trailHostPan;
    UILongPressGestureRecognizer *_trailHostLP0;
    UILongPressGestureRecognizer *_trailHostLP05;
    UITapGestureRecognizer *_trailBallTap;
    UIPanGestureRecognizer *_trailBallPan;
    UILongPressGestureRecognizer *_trailBallLP0;
    UILongPressGestureRecognizer *_trailBallLP05;
    CGPoint _trailStartPoint;
    NSTimeInterval _trailStartTime;
    CGFloat _trailPeakSpeed;
    CGPoint _trailLastPoint;
    NSTimeInterval _trailLastTime;
    BOOL _trailTracking;
    BOOL _trailClassified;
    NSString *_trailClassifiedType;
    NSMutableArray<NSValue *> *_trailPoints;
    CAShapeLayer *_trailLiveLine;
    UIView *_trailLiveContainer;
    UIView *_trailPressMark;
    NSMutableArray<UIView *> *_trailMarks;
    NSTimeInterval _trailLastClassifiedTime;
    CFTimeInterval _panLastTime;
    CGPoint _slidingVel;
    CADisplayLink *_slideLink;
    CFTimeInterval _slideLastTime;
    // 071：关面板后 watchdog 不许复活 + 三击计数
    BOOL _panelClosedByUser;
    NSUInteger _panelGen;
    // REV14 §1.6：三击仲裁已删（_ballTapCount / _ballTapLastTime / _ballTapWindow / _ballOpenDelay / _ballOpenPending 全删）
    CFAbsoluteTime _lastBallTapMs;      // REV14 §1.6 毫秒时间戳：上次点球
    CFAbsoluteTime _lastPresentMs;      // 上次面板 present
    CFAbsoluteTime _lastCloseMs;        // 上次面板 close
    CFAbsoluteTime _panelOpenBeginMs;    // REV14 §1.6 openPanel 开始时刻（算 begin->ok 用）
    BOOL _panelJustOpened;              // REV14 §1.6 防抖：present 后 0.5s 内忽略关闭动作
#if BH_ENABLE_DUMP_BALL
    // REV14 §1.13：独立取证球（调试脚手架，不是用户功能）——与主球完全独立
    UIWindow *_dumpWindow;
    UIView *_dumpBall;
    UILabel *_dumpLabel;
    CGPoint _dumpCenter;
    BOOL _dumpDragging;
#endif
}

// REV15 §1.4：防抖判定统一入口——present 后 0.5 秒内任何关闭动作都丢弃并记一行。
+ (BOOL)dropCloseShouldSkip:(NSString *)where {
    return gBHOverlay ? [gBHOverlay shouldDropClose:where] : NO;
}

- (BOOL)shouldDropClose:(NSString *)where {
    if (!_panelJustOpened || _lastPresentMs <= 0) return NO;
    CFAbsoluteTime nowMs = CACurrentMediaTime();
    if ((nowMs - _lastPresentMs) < 0.5) {
        BHLog(@"close: debounced (%@ +%.3fs after present)", where, nowMs - _lastPresentMs);
        return YES;
    }
    _panelJustOpened = NO;   // 过了防抖窗口，标志失效（只挡开面板后的头 0.5 秒）
    return NO;
}


// REV22：与"点空白收起"同一条路径
static void BHCollapsePanelForFLEX(void) {
    if (gBHOverlay) [gBHOverlay bhCollapsePanelForFLEX];
}

- (void)bhCollapsePanelForFLEX {
    if (!_panel) return;
    [_panel closeSubPanel];
    [_panel closeAll];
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
    BHFlexSetPanelCollapseFunction(BHCollapsePanelForFLEX);   // REV22：点 FLEX 球前先收面板
    [gBHOverlay setup];
    BHFlexRestoreIfEnabled();                                 // REV22：开关持久化为开则恢复建球（不 dlopen）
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

#if BH_ENABLE_DUMP_BALL
    [self setupDumpBallInScene:scene fallbackHost:host usingWindow:usingWindow];
#endif

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    // 068：默认参数会扣住 UIControl 的 touchesBegan，且不允许与轨迹 LP0 同时识别（球拖不动）
    pan.cancelsTouchesInView = NO;
    pan.delaysTouchesBegan = NO;
    pan.delegate = self;
    [_ball addGestureRecognizer:pan];
    // 067：入口球按压 → 回弹 → 爆开，UIControl 四事件驱动，唯一打开路径
    // 070：三击入口球 → 视图层级 dump（面板关闭时），与点按/按压/拖动不冲突
    // 072：三击改“延迟开面板”仲裁——第 1 下不立刻开面板，等 0.35s 窗口；
    // 窗口内累计 ≥3 下 → 直接 dump（面板一次都不开）；只 1 下 → 窗口结束再开面板。
    // REV14 §1.6：三击仲裁（1.5s 窗口 + 0.35s 延迟）已删——单击即开/关，不再等仲裁；
    // 真机实测：点球到 present 1.85s（0.35 + 1.5 窗口）是延迟主因，删后走 ballDoBounceAndOpen 的 0.45s 回弹。
    [_ball addTarget:self action:@selector(ballTouchDown:) forControlEvents:UIControlEventTouchDown];
    [_ball addTarget:self action:@selector(ballTouchUpInside:) forControlEvents:UIControlEventTouchUpInside];
    [_ball addTarget:self action:@selector(ballTouchUpOutside:) forControlEvents:UIControlEventTouchUpOutside];
    [_ball addTarget:self action:@selector(ballTouchUpOutside:) forControlEvents:UIControlEventTouchCancel];

    // 067：操作轨迹——独立轨迹窗 + 球视图观测器 + 宿主窗口观测器
    [self installTrailWindow];
    [self installTrailBallObservers];
    [self refreshTrailHostObservers:[self bhHostWindow]];
    if (!_trailHostWindow) {
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            BHOverlay *ss = weakSelf;
            if (ss && !ss->_trailHostWindow) {
                [ss refreshTrailHostObservers:[ss bhHostWindow]];
            }
        });
    }

    BHLog(@"ball: window=%@ frame=%@ center=%@ hidden=%d interaction=%d superview=%@",
          gBHWindow ? NSStringFromClass(gBHWindow.class) : @"nil",
          gBHWindow ? NSStringFromCGRect(gBHWindow.frame) : @"nil",
          NSStringFromCGPoint(_ball.center), _ball.hidden, _ball.userInteractionEnabled,
          _ball.superview ? NSStringFromClass(_ball.superview.class) : @"nil");
    if (gBHTrailWindow) {
        UIView *hit = [gBHTrailWindow hitTest:_ballCenter withEvent:nil];
        BHLog(@"trail: hitTest probe ballCenter=%@ -> %@", NSStringFromCGPoint(_ballCenter),
              hit ? NSStringFromClass(hit.class) : @"nil");
    }
    // 074：去广三页（路线 A，willDisplay 钩子 + reloadData，全部挂已有开关）
    [BHRemove install];
    [BHRemoveSweep install];   // 074 REV4：第二种杀法（普通 UIView 目标，有界遍历）

#if BH_ENABLE_DUMP_BALL
    BHLog(@"dumpball: frame=%@ center=%@ (main ball center=%@, distance=%.1f)",
          _dumpWindow ? NSStringFromCGRect(_dumpWindow.frame) : @"nil", NSStringFromCGPoint(_dumpCenter),
          NSStringFromCGPoint(_ballCenter), hypot(_dumpCenter.x - _ballCenter.x, _dumpCenter.y - _ballCenter.y));
#endif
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
    if (pan.state == UIGestureRecognizerStateBegan) {
        // 拖走即取消按压态，抬起后不爆开
        [self ballCancelPress];
        _dragging = YES;
        _panLastTime = CACurrentMediaTime();
        _slidingVel = CGPointZero;
    }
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
        _dragging = NO;
        // 松手滑行：取松手速度，交给 slideTick: 做摩擦衰减
        CGPoint v = [pan velocityInView:ref];
        _slidingVel = v;
        if (hypot(v.x, v.y) > 5.0) {
            [self startSlide];
        } else {
            _slidingVel = CGPointZero;
            NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
            [defaults setDouble:_ballCenter.x forKey:@"BHBallCenterX"];
            [defaults setDouble:_ballCenter.y forKey:@"BHBallCenterY"];
            [defaults synchronize];
        }
    }
}

- (void)startSlide {
    if (_slideLink) return;
    _slideLastTime = CACurrentMediaTime();
    _slideLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(slideTick:)];
    [_slideLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}

- (void)slideTick:(CADisplayLink *)link {
    CFTimeInterval now = CACurrentMediaTime();
    CGFloat dt = (CGFloat)(now - _slideLastTime);
    _slideLastTime = now;
    if (dt > 0.10) dt = 0.10; // 070 滑行单独限幅（漂移 tick 仍 0.05）

    // 摩擦衰减 exp(-dt*3)
    CGFloat decay = expf(-3.0f * (float)dt);
    _slidingVel.x *= decay;
    _slidingVel.y *= decay;

    CGPoint pos = _usingWindow ? gBHWindow.center : _ball.center;
    pos.x += _slidingVel.x * dt;
    pos.y += _slidingVel.y * dt;

    CGPoint clamped = [self clampCenter:pos inBounds:[UIScreen mainScreen].bounds];
    if (clamped.x != pos.x) _slidingVel.x = 0;
    if (clamped.y != pos.y) _slidingVel.y = 0;

    _ballCenter = clamped;
    if (_usingWindow) {
        gBHWindow.center = clamped;
    } else {
        _ball.center = clamped;
    }

    if (hypot(_slidingVel.x, _slidingVel.y) < 5.0) {
        [_slideLink invalidate];
        _slideLink = nil;
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        [defaults setDouble:_ballCenter.x forKey:@"BHBallCenterX"];
        [defaults setDouble:_ballCenter.y forKey:@"BHBallCenterY"];
        [defaults synchronize];
    }
}

// ============================================================
// 070：视图层级 dump（三击入口球，面板关闭时）——只为去广拿类名证据
// ============================================================
#if BH_ENABLE_DUMP_BALL
// REV14 §1.13：独立取证球 —— 红色 40pt 圆 + 下方「取证」小标签，默认右下角，单击立即 dump。
// 与主球完全独立：独立窗口、独立位置 key（BHDumpBallCenterX/Y）、独立手势、独立 tap 处理；
// 不进面板球阵、不开面板、不触发 watchdog；开关全关时仍可导 dump。
- (void)setupDumpBallInScene:(UIWindowScene *)scene fallbackHost:(UIView *)host usingWindow:(BOOL)usingWindow {
    CGRect screen = [UIScreen mainScreen].bounds;
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    CGFloat dx = [defaults doubleForKey:@"BHDumpBallCenterX"];
    CGFloat dy = [defaults doubleForKey:@"BHDumpBallCenterY"];
    if (dx <= 0.0 || dy <= 0.0) {
        dx = CGRectGetWidth(screen) - 72.0;      // 默认右下角，与主球默认位置（x=W-38, y=0.42H+28）错开
        dy = CGRectGetHeight(screen) - 74.0;
    }
    _dumpCenter = CGPointMake(MIN(MAX(dx, 24.0), CGRectGetWidth(screen) - 24.0),
                              MIN(MAX(dy, 24.0), CGRectGetHeight(screen) - 24.0));

    UIView *hostView = nil;
    if (scene) {
        UIWindow *w = [[UIWindow alloc] initWithWindowScene:scene];
        w.frame = CGRectMake(_dumpCenter.x - 20.0, _dumpCenter.y - 20.0, 40.0, 40.0);
        w.windowLevel = UIWindowLevelAlert + 2.0;      // 比主球窗口高一层，永远点得到
        w.backgroundColor = [UIColor clearColor];
        w.rootViewController = [[UIViewController alloc] init];
        w.rootViewController.view.backgroundColor = [UIColor clearColor];
        [w setHidden:NO];
        _dumpWindow = w;
        hostView = w.rootViewController.view;
    } else {
        hostView = usingWindow ? gBHWindow.rootViewController.view : host;
    }
    if (!hostView) return;

    _dumpBall = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 40, 40)];
    _dumpBall.backgroundColor = [UIColor colorWithRed:0.86 green:0.15 blue:0.15 alpha:0.92];
    _dumpBall.layer.cornerRadius = 20.0;
    _dumpBall.layer.borderWidth = 2.0;
    _dumpBall.layer.borderColor = [UIColor whiteColor].CGColor;
    _dumpBall.accessibilityLabel = @"BluedHush 取证球";
    _dumpBall.userInteractionEnabled = YES;
    if (_dumpWindow) _dumpBall.center = CGPointMake(20.0, 20.0);
    else _dumpBall.center = _dumpCenter;
    [hostView addSubview:_dumpBall];

    // 「取证」小标签挂在球下方
    _dumpLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 40.0, 40.0, 14.0)];
    _dumpLabel.text = @"取证";
    _dumpLabel.font = [UIFont boldSystemFontOfSize:9.0];
    _dumpLabel.textColor = [UIColor whiteColor];
    _dumpLabel.textAlignment = NSTextAlignmentCenter;
    _dumpLabel.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.55];
    _dumpLabel.layer.cornerRadius = 4.0;
    _dumpLabel.layer.masksToBounds = YES;
    _dumpLabel.userInteractionEnabled = NO;
    [_dumpBall addSubview:_dumpLabel];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dumpBallTapped:)];
    tap.numberOfTapsRequired = 1;
    [_dumpBall addGestureRecognizer:tap];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dumpBallPan:)];
    pan.cancelsTouchesInView = NO;
    pan.delaysTouchesBegan = NO;
    [_dumpBall addGestureRecognizer:pan];
    [tap requireGestureRecognizerToFail:pan];   // 拖动优先，不让 tap 抢走
}

- (void)dumpBallTapped:(UITapGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateEnded) return;
    BHLog(@"dumpball: tapped -> dump");
    [self dumpViewHierarchy];
}

- (void)dumpBallPan:(UIPanGestureRecognizer *)pan {
    UIView *ref = _dumpWindow ? _dumpWindow : _dumpBall.superview;
    if (!ref) return;
    if (pan.state == UIGestureRecognizerStateBegan) { _dumpDragging = YES; }
    CGPoint t = [pan translationInView:ref];
    [pan setTranslation:CGPointZero inView:ref];
    CGPoint base = _dumpWindow ? _dumpWindow.center : _dumpBall.center;
    CGPoint nc = CGPointMake(base.x + t.x, base.y + t.y);
    CGRect screen = [UIScreen mainScreen].bounds;
    nc.x = MIN(MAX(nc.x, 24.0), CGRectGetWidth(screen) - 24.0);
    nc.y = MIN(MAX(nc.y, 24.0), CGRectGetHeight(screen) - 24.0);
    _dumpCenter = nc;
    if (_dumpWindow) _dumpWindow.center = nc; else _dumpBall.center = nc;
    if (pan.state == UIGestureRecognizerStateEnded || pan.state == UIGestureRecognizerStateCancelled) {
        _dumpDragging = NO;
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        [defaults setDouble:_dumpCenter.x forKey:@"BHDumpBallCenterX"];   // 独立 key，不碰主球
        [defaults setDouble:_dumpCenter.y forKey:@"BHDumpBallCenterY"];
        [defaults synchronize];
        BHLog(@"dumpball: moved to %@ (main ball %@ 未动)", NSStringFromCGPoint(_dumpCenter), NSStringFromCGPoint(_ballCenter));
    }
}
#endif

- (NSString *)viewDumpPath {
    NSArray *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    NSString *dir = docs.firstObject;
    NSDateFormatter *df = [[NSDateFormatter alloc] init];
    df.dateFormat = @"yyyyMMdd-HHmmss";
    NSString *stamp = [df stringFromDate:[NSDate date]];
    return [dir stringByAppendingPathComponent:[NSString stringWithFormat:@"BHViewDump-%@.txt", stamp]];
}

- (NSString *)dumpRecursive:(UIView *)view depth:(NSInteger)depth {
    NSMutableString *out = [NSMutableString string];
    NSString *prefix = [@"" stringByPaddingToLength:depth * 2 withString:@" " startingAtIndex:0];
    [out appendFormat:@"%@%@ frame=%@@%.1f,%.1f alpha=%.2f hidden=%d interaction=%d\n",
     prefix, NSStringFromClass(view.class), @"",
     view.frame.origin.x, view.frame.origin.y, view.alpha, view.hidden, view.userInteractionEnabled];
    for (UIView *sub in view.subviews) {
        [out appendString:[self dumpRecursive:sub depth:depth + 1]];
    }
    return out;
}

- (void)dumpViewHierarchy {
    if (_panel) {
        BHLog(@"dump: panel open, closing before dump");
        [_panel closeAll];
        [self panelDidCloseAll];
    }
    UIWindow *kw = [self bhHostWindow];
    if (!kw) { BHLog(@"dump: no host window"); return; }

    NSMutableString *out = [NSMutableString string];
    [out appendFormat:@"# BHViewDump %@\n", kBHBuildTag];
    [out appendFormat:@"# window=%@ bounds=%@\n", NSStringFromClass(kw.class), NSStringFromCGRect(kw.bounds)];
    for (UIView *v in kw.subviews) {
        [out appendString:[self dumpRecursive:v depth:0]];
    }

    NSString *path = [self viewDumpPath];
    NSError *err = nil;
    [out writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:&err];
    NSInteger lines = (NSInteger)[out componentsSeparatedByString:@"\n"].count;
    if (err) {
        BHLog(@"dump: write failed %@", err);
    } else {
        BHLog(@"dump: wrote %@ %ld行", path.lastPathComponent, (long)lines);
    }
}

- (void)ballTouchDown:(BHBallView *)ball {
    // 068：日志放到守卫之前，下次卡住时一眼能看 panel / springing 的取值
    BHLog(@"press: down? panel=%@ springing=%@", _panel ? @"yes" : @"no", _ballSpringing ? @"yes" : @"no");
    if (_panel || _ballSpringing) return; // _panel 非 nil 即含收回动画进行中（closeAll 未调 onCloseAll 前 _panel 仍在），球已隐藏，压不到
    _ballPressed = YES;
    _pressing = YES;
    [_ball stopBreathing]; // 呼吸是 layer 循环缩放，与按压 transform 打架，必须先停
    BHLog(@"press: down center=%@", NSStringFromCGPoint(_ballCenter));
    [UIView animateWithDuration:0.08 animations:^{
        self->_ball.transform = CGAffineTransformMakeScale(0.85, 0.85);
        self->_ball.alpha = 0.75;
    }];
}

- (void)ballTouchUpInside:(BHBallView *)ball {
    if (BHFlexIsShown()) {   // REV22：FLEX 开着时点主球 = 收起 FLEX（面板会被 FLEX 盖住）
        BHLog(@"flex: main ball -> hideExplorer");
        BHFlexHide();
        return;
    }
    if (!_ballPressed) return;
    _ballPressed = NO;
    _pressing = NO;

    // REV14 §1.6/§1.13：三击仲裁与三击取证全部删除——单击直通，不再等任何窗口。
    // 取证的活全给独立取证球（§1.13），主球上不再有任何取证路径。
    _lastBallTapMs = CACurrentMediaTime();
    BHLog(@"ball tap t=%.3f panel=%@", _lastBallTapMs, _panel ? @"yes" : @"no");
    [self ballPlayBounce:NO];
    [self ballDoBounceAndOpen];
}

// 072：只播回弹（不开面板），供 tap 仲裁复用
- (void)ballPlayBounce:(BOOL)cancelOnly {
    if (cancelOnly) return;
    CALayer *presented = [_ball.layer presentationLayer];
    CGFloat fromScale = presented ? [[presented valueForKeyPath:@"transform.scale"] doubleValue] : 0.85;
    if (fromScale < 0.99) {
        CASpringAnimation *a = [CASpringAnimation animationWithKeyPath:@"transform.scale"];
        a.fromValue = @(fromScale);
        a.toValue = @1.0;
        a.damping = 9.0;
        a.stiffness = 130.0;
        a.mass = 1.0;
        a.duration = a.settlingDuration;
        [_ball.layer addAnimation:a forKey:@"pressSpring"];
        _ball.transform = CGAffineTransformIdentity;
    }
}

- (void)ballDoBounceAndOpen {
    // REV14 §1.6 防抖：present 后 0.5 秒内忽略重复切换（排队的关闭动作过期即丢）
    if ([BHOverlay dropCloseShouldSkip:@"ball"]) return;   // REV15 §1.4：统一防抖入口
    if (_panel) {
        [self ballCancelPress];
        return;
    }
    // 弹簧回 1.0 带超调（0.85→1.08→0.96→1.0，0.45s），回弹结束后再爆开，三段串行
    _ballSpringing = YES;
    // 069 f：固定关键帧表换成真弹簧（damping 0.6），从当前 presentation 值续接
    CALayer *presented = [_ball.layer presentationLayer];
    CGFloat fromScale = presented ? [[presented valueForKeyPath:@"transform.scale"] doubleValue] : 0.85;
    CASpringAnimation *a = [CASpringAnimation animationWithKeyPath:@"transform.scale"];
    a.fromValue = @(fromScale);
    a.toValue = @1.0;
    a.damping = 9.0;
    a.stiffness = 130.0;
    a.mass = 1.0;
    a.duration = a.settlingDuration;
    [_ball.layer addAnimation:a forKey:@"pressSpring"];
    _ball.transform = CGAffineTransformIdentity;
    [UIView animateWithDuration:0.45 animations:^{
        self->_ball.alpha = 1.0;
    }];
    // REV15 §1.4：原先 present 串在 0.45s bounce 之后（bounce 结束才 openPanel），点按→现面板必然 >0.5s。
    // 改成并行：present 立即走，bounce 只动球的 transform/alpha，不再阻塞。保留 _ballSpringing 供按压路径判断。
    [self openPanel];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.45 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        BHOverlay *ss = weakSelf;
        if (!ss) return;
        ss->_ballSpringing = NO;
        [ss->_ball startBreathing];
    });
}

- (void)ballTouchUpOutside:(BHBallView *)ball {
    if (!_ballPressed) return;
    [self ballCancelPress];
}

- (void)ballCancelPress {
    if (!_ballPressed && !_ballSpringing) return;
    _ballPressed = NO;
    _ballSpringing = NO;
    [_ball.layer removeAnimationForKey:@"pressSpring"];
    [UIView animateWithDuration:0.15 animations:^{
        self->_ball.transform = CGAffineTransformIdentity;
        self->_ball.alpha = 1.0;
    } completion:^(BOOL finished) {
        [self->_ball startBreathing];
    }];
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
        // 067：防御性无条件重置——不分退路/host，凡进 restoreEntry 都把窗口收回 56×56
        gBHWindow.frame = CGRectMake(_ballCenter.x - 28.0, _ballCenter.y - 28.0, 56.0, 56.0);
        _ball.center = CGPointMake(28.0, 28.0);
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

// 072：verify 只在“面板真的不在屏上”时才算丢。
// 071 的写法把 bhIsRenderable（含 _balls[0] 的 alpha/hidden）也当成硬条件 —— 收起子面板、
// 分类球飞出/收回动画的中间帧都会让 _balls[0] alpha=0 或 hidden=1，于是面板明明开着也被
// 判成 not renderable，watchdog 又 present 一遍（肉眼就是“面板自己又打开”）。
- (BOOL)panelOnScreen {
    if (!_panel) return NO;
    if (!_panel.superview) return NO;
    if (!_panel.window) return NO;
    if (_panel.hidden || _panel.alpha < 0.01) return NO;
    if (_panel.frame.size.width < 100.0 || _panel.frame.size.height < 100.0) return NO;
    return YES;
}

- (BOOL)verifyPanelInHost:(UIWindow *)host {
    if (!_panel) { BHLog(@"verify: panel=nil"); return NO; }
    if ([self panelOnScreen]) { BHLog(@"verify: ok"); return YES; } // 072：在屏上即视为正常
    if (!_panel.superview) { BHLog(@"verify: no superview"); return NO; }
    if (_panel.window != host) { BHLog(@"verify: window mismatch"); return NO; }
    if (_panel.hidden || _panel.alpha < 0.01) { BHLog(@"verify: hidden/alpha"); return NO; }
    if (_panel.frame.size.width < 100.0 || _panel.frame.size.height < 100.0) {
        BHLog(@"verify: frame too small");
        return NO;
    }
    BHLog(@"verify: not renderable");
    return NO;
}

- (void)openPanel {
    if (_panel) return; // 067：单一打开路径守卫，一次点按只执行一次
#if DEBUG
    [self logCandidates];   // REV14 §1.6：10 个 window 的枚举日志只在 DEBUG 记，release 不再每开一次刷一行
#endif
    _panelOpenBeginMs = CACurrentMediaTime();
    BHLog(@"present: begin t=%.3f (tap->open %.3fs)", _panelOpenBeginMs, _lastBallTapMs > 0 ? (_panelOpenBeginMs - _lastBallTapMs) : -1.0);
    UIWindow *host = [self bhHostWindow];
    [self refreshTrailHostObservers:host];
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

    _panelClosedByUser = NO;
    _panelGen += 1;
    NSUInteger gen = _panelGen;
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
    _lastPresentMs = CACurrentMediaTime();
    _panelJustOpened = YES;
    BHLog(@"present: ok t=%.3f (begin->ok %.3fs)", _lastPresentMs, _lastPresentMs - _panelOpenBeginMs);

    __weak typeof(self) weakSelf2 = self;
    // REV14 §1.6：原 +0.3s recheck 与 +0.5s log 两次 dispatch 合并为一次（保留 recheck，log 并进 recheck 行）
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [weakSelf2 recheckPanelAfterDelay:gen];
    });
}

- (void)recheckPanelAfterDelay:(NSUInteger)gen {
    if (_panelClosedByUser || gen != _panelGen || !_panel) return;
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
        [weakSelf watchdogPanel:gen];
    });
}

- (void)watchdogPanel:(NSUInteger)gen {
    // 072：用户主动关闭 / 世代已变 / 面板不在，一律不复活
    if (_panelClosedByUser) { BHLog(@"watchdog: skipped (closed by user)"); return; }
    if (gen != _panelGen) { BHLog(@"watchdog: skipped (stale gen)"); return; }
    if (!_panel) { BHLog(@"watchdog: skipped (no panel)"); return; }

    // 072：铁律——开着的面板绝不当“丢了”。先在屏上判一次，再 0.6s 后复核一次，
    // 两次都确认不在屏上才允许恢复；期间任何一次说在，就放弃恢复。
    if ([self panelOnScreen]) {
        BHLog(@"watchdog: ok (panel on screen)");
        return;
    }
    BHLog(@"watchdog: first miss, will re-check in 0.6s");
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        BHOverlay *ss = weakSelf;
        if (!ss) return;
        if (ss->_panelClosedByUser || gen != ss->_panelGen || !ss->_panel) {
            BHLog(@"watchdog: recheck skipped (state changed)");
            return;
        }
        if ([ss panelOnScreen]) {
            BHLog(@"watchdog: ok on recheck (panel on screen)");
            return;
        }
        BHLog(@"watchdog: panel really gone, recovering");
        [ss abortPanelAndMaybeFallback];
    });
}

- (void)abortPanelAndMaybeFallback {
    _panelGen += 1;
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
    // 071：用户主动关闭 → 关掉标志 + 增代，所有在途 watchdog/verify 定时器立即失效
    _panelClosedByUser = YES;
    _panelGen += 1;
    [_panel stopAnimation];
    [_panel removeFromSuperview];
    _panel = nil;
    _panelHostWindow = nil;
    // 067：先恢复窗口帧（restoreEntry 内无条件重置 56×56），再清退路标志——定序 bug 修法
    [self restoreEntry];
    _panelFallback = NO;
    gBHGlassPlainFallback = NO;
    // 收回后宿主窗口重新变 key，触摸完整还给宿主
    UIWindow *host = [self bhHostWindow];
    if (host) {
        [host makeKeyWindow];
        [self refreshTrailHostObservers:host];
        BHLog(@"closed: gBHWindow frame=%@ hidden=%d key=%d host key=%d",
              NSStringFromCGRect(gBHWindow.frame), gBHWindow.hidden, gBHWindow.isKeyWindow, host.isKeyWindow);
    } else {
        BHLog(@"closed: host=nil");
    }
    BOOL frameOK = !_usingWindow || CGRectEqualToRect(gBHWindow.frame,
        CGRectMake(_ballCenter.x - 28.0, _ballCenter.y - 28.0, 56.0, 56.0));
    if (_panel == nil && _panel.superview == nil && frameOK) {
        _lastCloseMs = CACurrentMediaTime();
        _panelJustOpened = NO;
        BHLog(@"closed: ok t=%.3f (present->close %.3fs)", _lastCloseMs,
              _lastPresentMs > 0 ? (_lastCloseMs - _lastPresentMs) : -1.0);
    } else {
        BHLog(@"closed: INCOMPLETE panel=%@ superview=%@ frame=%@",
              _panel ? @"yes" : @"nil",
              _panel.superview ? NSStringFromClass(_panel.superview.class) : @"nil",
              NSStringFromCGRect(gBHWindow.frame));
    }
}

#pragma mark - 操作轨迹 BHTouchTrail（067）
//
// 观测只读、不拦截的证明：全部识别器 cancelsTouchesInView=NO、delaysTouchesBegan=NO，
// delegate 只返回 shouldRecognizeSimultaneously=YES（允许共存，不拦截）；
// 轨迹窗窗口本身 userInteractionEnabled=NO（hitTest 第一步直接返回 nil），触摸漏到下层；
// 只给 rootView 设 NO 是不够的——窗口自身会接住触摸（067 的错误假设，068 已修）。
// 分类阈值（任务书 §1.4③写死）：点按 <0.25s 且位移 <10pt；按压 0.5s 未抬起且位移 <10pt；
// 滑动峰值速度 >500pt/s；拖动持续 >0.25s 且峰值 ≤500pt/s；一次手势只判一种。
// 补充说明：裸 tap+pan 观测不到静止 0.5s 的按压（pan 要位移才触发，tap 只在抬起时触发），
// 也拿不到准确的按下时刻，所以另加两个 UILongPress：LP0（0s）作会话跟踪器，
// LP05（0.5s）作按压触发器——这是 §1.4③2 的必要补全，不是改阈值。

- (void)installTrailWindow {
    if (gBHTrailWindow) return;
    UIWindowScene *scene = nil;
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]] &&
            s.activationState == UISceneActivationStateForegroundActive) {
            scene = (UIWindowScene *)s;
            break;
        }
    }
    BHOverlayWindow *w = nil;
    if (scene) {
        w = [[BHOverlayWindow alloc] initWithWindowScene:scene];
    } else {
        w = [[BHOverlayWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    }
    w.frame = [UIScreen mainScreen].bounds;
    w.windowLevel = UIWindowLevelAlert + 1.0; // 2001，与 gBHWindow 同层
    w.backgroundColor = [UIColor clearColor];
    w.rootViewController = [[UIViewController alloc] init];
    w.rootViewController.view.backgroundColor = [UIColor clearColor];
    w.rootViewController.view.userInteractionEnabled = NO;
    // 068：只给 root view 设 NO 不够——窗口自身默认 YES，全屏窗口会把所有触摸领走
    w.userInteractionEnabled = NO;
    w.hidden = NO; // 只 install 时设一次，之后永不改 hidden，永不 makeKeyWindow
    gBHTrailWindow = w;
    if (!_trailMarks) _trailMarks = [NSMutableArray array];
    BHLog(@"trail: window installed level=2001 interaction=NO windowInteraction=%d",
          gBHTrailWindow.userInteractionEnabled);
}

- (NSArray<UIGestureRecognizer *> *)trailMakeRecognizers {
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(trailTap:)];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(trailPan:)];
    UILongPressGestureRecognizer *lp0 = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(trailLongPress0:)];
    lp0.minimumPressDuration = 0.0; // 会话跟踪器：按下瞬间即识别，拿准确按下时刻 + 路径
    lp0.allowableMovement = 100000.0; // 绝不因位移失败，否则拖动/滑动中途会断会话
    UILongPressGestureRecognizer *lp05 = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(trailLongPress05:)];
    lp05.minimumPressDuration = 0.5; // 按压触发器：0.5s 未抬起即画环
    lp05.allowableMovement = 10.0;
    for (UIGestureRecognizer *gr in @[tap, pan, lp0, lp05]) {
        gr.cancelsTouchesInView = NO;
        gr.delaysTouchesBegan = NO;
        gr.delegate = self;
    }
    return @[tap, pan, lp0, lp05];
}

- (void)installTrailBallObservers {
    UIView *view = _ball.superview;
    if (!view) return;
    NSArray<UIGestureRecognizer *> *grs = [self trailMakeRecognizers];
    _trailBallTap = (UITapGestureRecognizer *)grs[0];
    _trailBallPan = (UIPanGestureRecognizer *)grs[1];
    _trailBallLP0 = (UILongPressGestureRecognizer *)grs[2];
    _trailBallLP05 = (UILongPressGestureRecognizer *)grs[3];
    for (UIGestureRecognizer *gr in grs) [view addGestureRecognizer:gr];
}

- (void)refreshTrailHostObservers:(UIWindow *)host {
    if (!host) return;
    if (host == _trailHostWindow) return;
    if (_trailHostWindow) {
        // C 数组逐个判 nil：@[...] 字面量含 nil 会抛异常（旧 host 走过 _ball.superview 早退分支时 4 个识别器就是 nil）
        UIGestureRecognizer *oldGRs[4] = {_trailHostTap, _trailHostPan, _trailHostLP0, _trailHostLP05};
        for (int i = 0; i < 4; i++) {
            if (oldGRs[i]) [_trailHostWindow removeGestureRecognizer:oldGRs[i]];
        }
        _trailHostTap = nil; _trailHostPan = nil; _trailHostLP0 = nil; _trailHostLP05 = nil;
    }
    _trailHostWindow = host;
    if ((UIView *)host == _ball.superview) return; // 球视图观测器已覆盖同一窗口，不重复挂
    NSArray<UIGestureRecognizer *> *grs = [self trailMakeRecognizers];
    _trailHostTap = (UITapGestureRecognizer *)grs[0];
    _trailHostPan = (UIPanGestureRecognizer *)grs[1];
    _trailHostLP0 = (UILongPressGestureRecognizer *)grs[2];
    _trailHostLP05 = (UILongPressGestureRecognizer *)grs[3];
    for (UIGestureRecognizer *gr in grs) [host addGestureRecognizer:gr];
}

- (BOOL)trailEnabled {
    return BHSwitchEnabled(BHKeyTouchTrail);
}

// delegate：只允许共存，不拦截触摸
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gr
    shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return YES;
}

- (CGPoint)trailPointFromRecognizer:(UIGestureRecognizer *)gr {
    // 071 根因修复：locationInView:nil 给的是“识别器视图所在窗口”的坐标，
    // 宿主窗口整个铺在屏幕 (0,0)，窗口坐标 = 屏幕坐标；但球窗口只有 56×56 且中心在屏幕别处，
    // 不补 origin 时球上的触摸点会被当成接近 (0,0) 的屏幕点（069R2/070 里 from 偏小一半，
    // 换成 locationInView:keyWindow 又偏大 2 倍，都是这个原因）。
    // 统一改走转换：以识别器所在视图为基准 convertPoint 到 keyWindow。
    UIWindow *win = gr.view ? gr.view.window : nil;
    if (!win) {
        CGPoint p0 = [gr locationInView:nil];
        return p0;
    }
    CGPoint inView = [gr locationInView:gr.view];
    CGPoint p = [gr.view convertPoint:inView toView:win];
    return p;
}

#pragma mark 轨迹会话

- (void)trailLongPress0:(UILongPressGestureRecognizer *)gr {
    switch (gr.state) {
        case UIGestureRecognizerStateBegan:
            [self trailTouchBegan:gr];
            break;
        case UIGestureRecognizerStateChanged:
            [self trailTouchMoved:gr];
            break;
        case UIGestureRecognizerStateEnded:
        case UIGestureRecognizerStateCancelled:
            [self trailTouchEnded:gr];
            break;
        default:
            break;
    }
}

- (void)trailLongPress05:(UILongPressGestureRecognizer *)gr {
    if (gr.state != UIGestureRecognizerStateBegan) return;
    [self trailPressFired:gr];
}

- (void)trailPan:(UIPanGestureRecognizer *)pan {
    if (pan.state == UIGestureRecognizerStateChanged) {
        [self trailTouchMoved:pan]; // 冗余路径源：LP0 万一丢点，pan 补上
    }
}

- (void)trailTap:(UITapGestureRecognizer *)tap {
    // 分类由 LP0 会话驱动；tap 只按任务书 §1.4①要求挂载，不另行分类，避免一次手势记两行
    (void)tap;
}

- (void)trailTouchBegan:(UIGestureRecognizer *)gr {
    if (![self trailEnabled]) return;
    if (_trailTracking) return; // 单会话：第二根手指忽略
    _trailTracking = YES;
    _trailClassified = NO;
    _trailClassifiedType = nil;
    _trailStartPoint = [self trailPointFromRecognizer:gr];
    _trailStartTime = CACurrentMediaTime();
    _trailPeakSpeed = 0.0;
    _trailLastPoint = _trailStartPoint;
    _trailLastTime = _trailStartTime;
    _trailPoints = [NSMutableArray arrayWithObject:[NSValue valueWithCGPoint:_trailStartPoint]];
    _trailLiveLine = nil;
    _trailLiveContainer = nil;
    _trailPressMark = nil;
}

- (void)trailTouchMoved:(UIGestureRecognizer *)gr {
    if (!_trailTracking || _trailClassified) return;
    if (![self trailEnabled]) { [self trailAbortSession]; return; }
    CGPoint p = [self trailPointFromRecognizer:gr];
    NSTimeInterval now = CACurrentMediaTime();
    CGFloat dt = now - _trailLastTime;
    if (dt > 0.001) {
        CGFloat d = hypot(p.x - _trailLastPoint.x, p.y - _trailLastPoint.y);
        CGFloat v = d / dt;
        if (v > _trailPeakSpeed) _trailPeakSpeed = v;
    }
    _trailLastPoint = p;
    _trailLastTime = now;
    // 路径点按 ≥2pt 过滤，避免同一点重复堆积
    NSValue *lastStored = _trailPoints.lastObject;
    if (!lastStored || hypot(p.x - lastStored.CGPointValue.x, p.y - lastStored.CGPointValue.y) >= 2.0) {
        [_trailPoints addObject:[NSValue valueWithCGPoint:p]];
    }
    // 071：拖动全程只保留一条活线——有活线就只更新路径，绝不新建第二个容器
    if (!_trailLiveLine && (now - _trailStartTime) > 0.25 && _trailPeakSpeed <= 500.0 && _trailPoints.count >= 2) {
        [self trailStartLiveLine];
    }
    if (_trailLiveLine && _trailLiveContainer) {
        [self trailUpdateLiveLine];
    }
}

- (void)trailPressFired:(UIGestureRecognizer *)gr {
    if (!_trailTracking || _trailClassified) return;
    if (![self trailEnabled]) { [self trailAbortSession]; return; }
    CGPoint p = [self trailPointFromRecognizer:gr];
    if (hypot(p.x - _trailStartPoint.x, p.y - _trailStartPoint.y) >= 10.0) return;
    _trailClassified = YES;
    _trailClassifiedType = @"按压";
    if (_trailLiveContainer) { // 按压胜出：清掉之前画的拖动实线
        [_trailLiveContainer removeFromSuperview];
        [_trailMarks removeObject:_trailLiveContainer];
        _trailLiveContainer = nil;
        _trailLiveLine = nil;
    }
    _trailPressMark = [self trailAddPressRingAt:_trailStartPoint];
}

- (void)trailTouchEnded:(UIGestureRecognizer *)gr {
    if (!_trailTracking) return;
    if (![self trailEnabled]) { [self trailAbortSession]; return; }
    CGPoint p = [self trailPointFromRecognizer:gr];
    NSTimeInterval now = CACurrentMediaTime();
    NSTimeInterval dur = now - _trailStartTime;
    CGFloat disp = hypot(p.x - _trailStartPoint.x, p.y - _trailStartPoint.y);
    CGFloat dt = now - _trailLastTime;
    if (dt > 0.001) {
        CGFloat d = hypot(p.x - _trailLastPoint.x, p.y - _trailLastPoint.y);
        CGFloat v = d / dt;
        if (v > _trailPeakSpeed) _trailPeakSpeed = v;
    }
    _trailLastClassifiedTime = now;

    if (_trailClassified) {
        // 按压：0.5s 时已画环；抬起后按 1.0s 淡出
        BHLog(@"trail: type=%@ from=%@ to=%@ dur=%.2f vpeak=%.0f",
              _trailClassifiedType, NSStringFromCGPoint(_trailStartPoint),
              NSStringFromCGPoint(p), dur, _trailPeakSpeed);
        [self trailScheduleFade:_trailPressMark];
        _trailPressMark = nil;
    } else if (disp < 10.0) {
        [self trailAddTapMarkAt:_trailStartPoint];
        BHLog(@"trail: type=点按 from=%@ to=%@ dur=%.2f vpeak=%.0f",
              NSStringFromCGPoint(_trailStartPoint), NSStringFromCGPoint(p), dur, _trailPeakSpeed);
    } else if (_trailPeakSpeed > 500.0) {
        if (_trailLiveContainer) { // 滑动：白线换成黄线 + 箭头
            [_trailLiveContainer removeFromSuperview];
            [_trailMarks removeObject:_trailLiveContainer];
            _trailLiveContainer = nil;
            _trailLiveLine = nil;
        }
        [self trailAddSwipeMarkWithPoints:_trailPoints];
        BHLog(@"trail: type=滑动 from=%@ to=%@ dur=%.2f vpeak=%.0f",
              NSStringFromCGPoint(_trailStartPoint), NSStringFromCGPoint(p), dur, _trailPeakSpeed);
    } else {
        if (!_trailLiveContainer) [self trailStartLiveLine]; // 短程慢移也算拖动
        if (_trailLiveLine) _trailLiveLine.strokeColor = BHYellow().CGColor; // 071：整条线转黄

        [self trailScheduleFade:_trailLiveContainer];
        _trailLiveContainer = nil;
        _trailLiveLine = nil;
        BHLog(@"trail: type=拖动 from=%@ to=%@ dur=%.2f vpeak=%.0f",
              NSStringFromCGPoint(_trailStartPoint), NSStringFromCGPoint(p), dur, _trailPeakSpeed);
    }
    _trailTracking = NO;
    _trailClassified = NO;
    _trailClassifiedType = nil;
    _trailPoints = nil;
}

- (void)trailAbortSession {
    // 开关中途被关：静默结束会话，不画标记、不写日志
    if (_trailLiveContainer) {
        [_trailLiveContainer removeFromSuperview];
        [_trailMarks removeObject:_trailLiveContainer];
        _trailLiveContainer = nil;
        _trailLiveLine = nil;
    }
    if (_trailPressMark) {
        [_trailPressMark removeFromSuperview];
        [_trailMarks removeObject:_trailPressMark];
        _trailPressMark = nil;
    }
    _trailTracking = NO;
    _trailClassified = NO;
    _trailClassifiedType = nil;
    _trailPoints = nil;
}

#pragma mark 轨迹绘制

- (UIView *)trailNewMarkContainer {
    UIView *root = gBHTrailWindow.rootViewController.view;
    // 069 §3.6：识别器给的是屏幕坐标（窗口原点），而 root view 原点是窗口原点——
    // 068 直接把屏幕坐标塞进 root 坐标空间，导致 5 条点按坐标越界（x 差 349 等）。
    // 容器原点平移到 root 在屏幕上的原点，标记坐标即可直接用屏幕坐标。
    CGRect rootInScreen = [root convertRect:root.bounds toView:nil];
    UIView *c = [[UIView alloc] initWithFrame:CGRectMake(rootInScreen.origin.x,
                                                         rootInScreen.origin.y,
                                                         root.bounds.size.width,
                                                         root.bounds.size.height)];
    c.clipsToBounds = NO;
    c.backgroundColor = [UIColor clearColor];
    c.userInteractionEnabled = NO;
    c.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [root addSubview:c];
    if (!_trailMarks) _trailMarks = [NSMutableArray array];
    if (_trailMarks.count >= 8) {
        UIView *oldest = _trailMarks.firstObject;
        [oldest removeFromSuperview];
        [_trailMarks removeObjectAtIndex:0];
    }
    [_trailMarks addObject:c];
    return c;
}

- (void)trailScheduleFade:(UIView *)mark {
    if (!mark) return;
    __weak UIView *weakMark = mark;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        UIView *m = weakMark;
        if (!m) return;
        [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
            m.alpha = 0.0;
        } completion:^(BOOL finished) {
            [m removeFromSuperview];
            [self->_trailMarks removeObject:m];
        }];
    });
}

// 069：轨迹标记只留图形，文字 pill 已删除（trailLabelPill 不再使用）
- (void)trailAddTapMarkAt:(CGPoint)p {
    UIView *c = [self trailNewMarkContainer];
    UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 28, 28)];
    dot.center = p;
    dot.backgroundColor = BHYellow();
    dot.layer.cornerRadius = 14.0;
    dot.layer.borderWidth = 2.0;
    dot.layer.borderColor = BHInk().CGColor;
    dot.userInteractionEnabled = NO;
    [c addSubview:dot];
    [self trailScheduleFade:c];
}

- (UIView *)trailAddPressRingAt:(CGPoint)p {
    UIView *c = [self trailNewMarkContainer];
    UIView *ring = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 28, 28)];
    ring.center = p;
    ring.backgroundColor = [UIColor clearColor];
    ring.layer.cornerRadius = 14.0;
    ring.layer.borderWidth = 2.5;
    ring.layer.borderColor = BHYellow().CGColor;
    ring.userInteractionEnabled = NO;
    [c addSubview:ring];
    [UIView animateWithDuration:0.35 animations:^{
        ring.transform = CGAffineTransformMakeScale(44.0 / 14.0, 44.0 / 14.0);
    }];
    return c;
}

- (void)trailAddSwipeMarkWithPoints:(NSArray<NSValue *> *)points {
    if (points.count < 2) return;
    UIView *c = [self trailNewMarkContainer];
    UIBezierPath *path = [UIBezierPath bezierPath];
    [path moveToPoint:[points[0] CGPointValue]];
    for (NSUInteger i = 1; i < points.count; i++) [path addLineToPoint:[points[i] CGPointValue]];
    CAShapeLayer *line = [CAShapeLayer layer];
    line.path = path.CGPath;
    line.strokeColor = BHYellow().CGColor;
    line.fillColor = [UIColor clearColor].CGColor;
    line.lineWidth = 2.5;
    line.lineCap = kCALineCapRound;
    line.lineJoin = kCALineJoinRound;
    [c.layer addSublayer:line];
    CGPoint last = [points.lastObject CGPointValue];
    CGPoint prev = [points[points.count - 2] CGPointValue];
    CGFloat ang = atan2(last.y - prev.y, last.x - prev.x);
    CGFloat ah = 12.0;
    UIBezierPath *arrow = [UIBezierPath bezierPath];
    [arrow moveToPoint:last];
    [arrow addLineToPoint:CGPointMake(last.x - ah * cos(ang - 0.45), last.y - ah * sin(ang - 0.45))];
    [arrow moveToPoint:last];
    [arrow addLineToPoint:CGPointMake(last.x - ah * cos(ang + 0.45), last.y - ah * sin(ang + 0.45))];
    CAShapeLayer *al = [CAShapeLayer layer];
    al.path = arrow.CGPath;
    al.strokeColor = BHYellow().CGColor;
    al.fillColor = [UIColor clearColor].CGColor;
    al.lineWidth = 2.5;
    al.lineCap = kCALineCapRound;
    [c.layer addSublayer:al];
    [self trailScheduleFade:c];
}

- (void)trailStartLiveLine {
    if (_trailLiveLine && _trailLiveContainer) { // 071：同一会话里绝不重复建容器
        [self trailUpdateLiveLine];
        return;
    }
    UIView *c = [self trailNewMarkContainer];
    _trailLiveContainer = c;
    _trailLiveLine = [CAShapeLayer layer];
    _trailLiveLine.strokeColor = [UIColor whiteColor].CGColor; // 拖动进行中：白线
    _trailLiveLine.fillColor = [UIColor clearColor].CGColor;
    _trailLiveLine.lineWidth = 2.5;
    _trailLiveLine.lineCap = kCALineCapRound;
    _trailLiveLine.lineJoin = kCALineJoinRound;
    [c.layer addSublayer:_trailLiveLine];
    [self trailUpdateLiveLine];
}

- (void)trailUpdateLiveLine {
    if (!_trailLiveLine || _trailPoints.count < 2) return;
    UIBezierPath *path = [UIBezierPath bezierPath];
    [path moveToPoint:[_trailPoints[0] CGPointValue]];
    for (NSUInteger i = 1; i < _trailPoints.count; i++) [path addLineToPoint:[_trailPoints[i] CGPointValue]];
    _trailLiveLine.path = path.CGPath;
}

@end
