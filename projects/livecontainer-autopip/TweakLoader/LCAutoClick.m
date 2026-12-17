#import "LCAutoClick.h"
#import "LCAutoClickCanvas.h"
#import "LCStyle.h"
#import "../LiveContainer/utils.h"

#import <CoreGraphics/CoreGraphics.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <Vision/Vision.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <dlfcn.h>
#import <mach/mach_time.h>

@class LCAutoClickWindow;

#define LCAutoClickMaxTimes 0
#define LCAutoClickDefaultTarget @"2"

static NSMutableArray *LCAutoClickLogLines = nil;

void LCAutoClickLog(NSString *format, ...) {
    if (!format) return;
    va_list args;
    va_start(args, format);
    NSString *line = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    @synchronized (LCAutoClickLogLines) {
        if (!LCAutoClickLogLines) LCAutoClickLogLines = [NSMutableArray new];
        [LCAutoClickLogLines addObject:line];
        if (LCAutoClickLogLines.count > 500) [LCAutoClickLogLines removeObjectAtIndex:0];
    }
    NSString *bid = NSBundle.mainBundle.bundleIdentifier ?: NSProcessInfo.processInfo.processName ?: @"?";
    NSString *tagged = [NSString stringWithFormat:@"[%@] %@", bid, line];
    NSLog(@"[LCAutoClick] %@", tagged);
    NSUserDefaults *sharedDefaults = [NSUserDefaults lcSharedDefaults];
    if (sharedDefaults) {
        NSMutableArray *sharedLines = [[sharedDefaults arrayForKey:@"LCAutoClickSharedLog"] mutableCopy];
        if (!sharedLines) sharedLines = [NSMutableArray array];
        [sharedLines addObject:tagged];
        if (sharedLines.count > 250) [sharedLines removeObjectsInRange:NSMakeRange(0, sharedLines.count - 250)];
        [sharedDefaults setObject:sharedLines forKey:@"LCAutoClickSharedLog"];
        [sharedDefaults synchronize];
    }
    NSString *logPath = [NSHomeDirectory() stringByAppendingPathComponent:@"Documents/LCAutoClick.log"];
    NSData *data = [[line stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
    @synchronized (LCAutoClickLogLines) {
        NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:logPath];
        if (!fh) {
            [[NSFileManager defaultManager] createFileAtPath:logPath contents:nil attributes:nil];
            fh = [NSFileHandle fileHandleForWritingAtPath:logPath];
        }
        if (fh) { [fh seekToEndOfFile]; [fh writeData:data]; [fh closeFile]; }
    }
}

static NSDictionary *LCAutoClickSettings(void) {
    NSDictionary *guest = NSUserDefaults.guestAppInfo;
    return guest ?: @{};
}

static BOOL LCAutoClickBool(NSString *key, BOOL fallback) {
    NSDictionary *s = LCAutoClickSettings();
    if (s[key] == nil) return fallback;
    return [s[key] boolValue];
}

static NSString *LCAutoClickString(NSString *key, NSString *fallback) {
    NSDictionary *s = LCAutoClickSettings();
    NSString *v = s[key];
    if (v == nil || ![v isKindOfClass:NSString.class] || v.length == 0) return fallback;
    return v;
}

static CGFloat LCAutoClickFloat(NSString *key, CGFloat fallback) {
    NSDictionary *s = LCAutoClickSettings();
    if (s[key] == nil) return fallback;
    return [s[key] doubleValue];
}

// 画中画/镜像活跃时宿主进入后台，guest 仍在推流，不能停掉自动点击
static BOOL LCAutoClickMirrorActive(void) {
    NSUserDefaults *d = [NSUserDefaults lcSharedDefaults];
    if (!d) return NO;
    return [d boolForKey:@"LCMirrorOn"] && [d boolForKey:@"LCMirrorActive"];
}

static NSString *LCAutoClickTrim(NSString *text) {
    if (![text isKindOfClass:NSString.class]) return @"";
    NSCharacterSet *ws = [NSCharacterSet whitespaceAndNewlineCharacterSet];
    NSCharacterSet *punct = [NSCharacterSet punctuationCharacterSet];
    NSString *t = [text stringByTrimmingCharactersInSet:ws];
    t = [t stringByTrimmingCharactersInSet:punct];
    return t;
}

static NSString *LCAutoClickNormalize(NSString *text) {
    if (![text isKindOfClass:NSString.class]) return @"";
    NSMutableString *m = [text mutableCopy];
    CFStringTransform((__bridge CFMutableStringRef)m, NULL, CFSTR("Hant-Hans"), NO);
    NSString *lower = [m lowercaseString];
    NSCharacterSet *junk = [NSCharacterSet characterSetWithCharactersInString:@" \t\r\n　.,，。!！?？:：;；·•|/\\-—_()（）[]【】<>《》\"'“”‘’"];
    NSArray *parts = [lower componentsSeparatedByCharactersInSet:junk];
    NSMutableString *out = [[parts componentsJoinedByString:@""] mutableCopy];
    NSArray *map = @[
        @[@"戰",@"战"], @[@"戦",@"战"], @[@"擊",@"击"], @[@"開",@"开"], @[@"發",@"发"], @[@"発",@"发"], @[@"乙",@"z"], @[@"闘",@"斗"], @[@"竜",@"龙"], @[@"図",@"图"], @[@"覧",@"览"], @[@"薬",@"药"],
        @[@"鬥",@"斗"], @[@"隊",@"队"], @[@"選",@"选"], @[@"擇",@"择"], @[@"確",@"确"],
        @[@"認",@"认"], @[@"頁",@"页"], @[@"購",@"购"], @[@"買",@"买"], @[@"賣",@"卖"],
        @[@"這",@"这"], @[@"裡",@"里"], @[@"來",@"来"], @[@"時",@"时"], @[@"間",@"间"],
        @[@"後",@"后"], @[@"進",@"进"], @[@"動",@"动"], @[@"點",@"点"], @[@"畫",@"画"],
        @[@"關",@"关"], @[@"們",@"们"], @[@"勝",@"胜"], @[@"敗",@"败"], @[@"獎",@"奖"],
        @[@"勵",@"励"], @[@"體",@"体"], @[@"力",@"力"], @[@"練",@"练"], @[@"習",@"习"]
    ];
    for (NSArray *pair in map) {
        [out replaceOccurrencesOfString:pair[0] withString:pair[1] options:0 range:NSMakeRange(0, out.length)];
    }
    return out;
}

#pragma mark - HID bridge

typedef CFTypeRef (*LCCreateDigitizerEvent)(CFAllocatorRef, uint64_t, uint32_t, uint32_t, uint32_t, uint32_t, uint32_t, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, bool, bool, uint32_t);
typedef CFTypeRef (*LCCreateFingerEvent)(CFAllocatorRef, uint64_t, uint32_t, uint32_t, uint32_t, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, bool, bool, uint32_t);
typedef void (*LCSetInteger)(CFTypeRef, uint32_t, int);
typedef void (*LCSetFloat)(CFTypeRef, uint32_t, CGFloat);
typedef void (*LCAppendEvent)(CFTypeRef, CFTypeRef, uint32_t);
typedef void (*LCSetDigitizerInfo)(CFTypeRef, uint32_t, bool, bool, CFStringRef, double, float);
typedef void (*LCSetSenderID)(CFTypeRef, uint64_t);

static LCCreateDigitizerEvent LCCreateDigitizer = NULL;
static LCCreateFingerEvent LCCreateFinger = NULL;
static LCSetInteger LCSetInt = NULL;
static LCSetFloat LCSetFloatValue = NULL;
static LCAppendEvent LCAppend = NULL;
static LCSetDigitizerInfo LCSetDigitizer = NULL;
static LCSetSenderID LCSetSender = NULL;
static BOOL LCHIDReady = NO;

static void LCHIDLoad(void) {
    if (LCHIDReady) return;
    LCHIDReady = YES;
    void *h = dlopen("/System/Library/PrivateFrameworks/IOKit.framework/IOKit", RTLD_LAZY);
    if (!h) h = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_LAZY);
    if (!h) {
        LCAutoClickLog(@"IOKit not available");
        return;
    }
    LCCreateDigitizer = (LCCreateDigitizerEvent)dlsym(h, "IOHIDEventCreateDigitizerEvent");
    LCCreateFinger = (LCCreateFingerEvent)dlsym(h, "IOHIDEventCreateDigitizerFingerEvent");
    LCSetInt = (LCSetInteger)dlsym(h, "IOHIDEventSetIntegerValue");
    LCSetFloatValue = (LCSetFloat)dlsym(h, "IOHIDEventSetFloatValue");
    LCAppend = (LCAppendEvent)dlsym(h, "IOHIDEventAppendEvent");
    LCSetSender = (LCSetSenderID)dlsym(h, "IOHIDEventSetSenderID");
    if (!LCCreateDigitizer) LCCreateDigitizer = (LCCreateDigitizerEvent)dlsym(RTLD_DEFAULT, "IOHIDEventCreateDigitizerEvent");
    if (!LCCreateFinger) LCCreateFinger = (LCCreateFingerEvent)dlsym(RTLD_DEFAULT, "IOHIDEventCreateDigitizerFingerEvent");
    if (!LCAppend) LCAppend = (LCAppendEvent)dlsym(RTLD_DEFAULT, "IOHIDEventAppendEvent");

    void *bh = dlopen("/System/Library/PrivateFrameworks/BackBoardServices.framework/BackBoardServices", RTLD_LAZY);
    if (bh) LCSetDigitizer = (LCSetDigitizerInfo)dlsym(bh, "BKSHIDEventSetDigitizerInfo");
    if (!LCSetDigitizer) LCSetDigitizer = (LCSetDigitizerInfo)dlsym(RTLD_DEFAULT, "BKSHIDEventSetDigitizerInfo");
    if (!LCCreateDigitizer || !LCCreateFinger || !LCAppend) {
        LCAutoClickLog(@"HID symbols incomplete");
    }
}

static uint32_t LCContextIdForWindow(UIWindow *window) {
    if (!window) return 0;
    SEL sel = NSSelectorFromString(@"_contextId");
    if (![window respondsToSelector:sel]) return 0;
    uint32_t (*fn)(id, SEL) = (void *)objc_msgSend;
    return fn(window, sel);
}

static uint32_t LCLastTouchID = 1;

static BOOL LCSendTouch(UIWindow *window, CGPoint point, BOOL down, uint32_t touchID) {
    LCHIDLoad();
    if (!LCCreateDigitizer || !LCCreateFinger || !LCAppend || !LCSetDigitizer) {
        LCAutoClickLog(@"HID unavailable create=%p finger=%p append=%p digitizer=%p", LCCreateDigitizer, LCCreateFinger, LCAppend, LCSetDigitizer);
        return NO;
    }

    uint64_t t = mach_absolute_time();
    uint32_t rangeMask = 1 << 0;
    uint32_t touchMask = 1 << 1;
    uint32_t changed = touchMask;

    CFTypeRef hand = LCCreateDigitizer(NULL, t, 3, 0, 0, changed, 0, 0, 0, 0, 0, 0, false, down, 0);
    if (!hand) return NO;
    if (LCSetInt) LCSetInt(hand, 0xB0019, 1);
    if (LCSetSender) LCSetSender(hand, 0x123456789);

    CFTypeRef finger = LCCreateFinger(NULL, t, touchID, 2, rangeMask | touchMask, point.x, point.y, 0, 0, 0, down, down, 0);
    if (finger) {
        if (LCSetFloatValue) {
            LCSetFloatValue(finger, 0xB0014, 5.0);
            LCSetFloatValue(finger, 0xB0015, 5.0);
        }
        LCAppend(hand, finger, 0);
    }

    uint32_t cid = LCContextIdForWindow(window);
    LCSetDigitizer(hand, cid, false, false, NULL, 0, 0);

    UIApplication *app = [UIApplication sharedApplication];
    SEL enqueue = NSSelectorFromString(@"_enqueueHIDEvent:");
    if ([app respondsToSelector:enqueue]) {
        void (*fn)(id, SEL, CFTypeRef) = (void *)objc_msgSend;
        fn(app, enqueue, hand);
        return YES;
    }
    LCAutoClickLog(@"_enqueueHIDEvent: unavailable");
    return NO;
}

static BOOL LCClickAtPoint(UIWindow *window, CGPoint point) {
    uint32_t touchID = ++LCLastTouchID;
    LCAutoClickLog(@"HID click id=%u point=%.1f,%.1f ctx=%u", touchID, point.x, point.y, LCContextIdForWindow(window));
    BOOL ok = LCSendTouch(window, point, YES, touchID);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.08 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        LCSendTouch(window, point, NO, touchID);
    });
    return ok;
}

#pragma mark - Ball

// 三态球图（用户原图抠圆，base64 内嵌，避免资源打包问题）
static UIImage *LCBallImage(NSString *b64) {
    if (!b64.length) return nil;
    NSData *d = [[NSData alloc] initWithBase64EncodedString:b64 options:0];
    return d ? [UIImage imageWithData:d] : nil;
}

#include "ballart.inc"

@interface LCAutoClickBall : UIView
@property (nonatomic, strong) UIImageView *avatar;
@property (nonatomic, strong) CAShapeLayer *aura;
@property (nonatomic, strong) NSMutableArray<CAShapeLayer *> *flames;
@property (nonatomic, strong) NSMutableArray<CAShapeLayer *> *bolts;
@property (nonatomic, strong) UILabel *stateLabel;
@property (nonatomic, assign) BOOL running;
@property (nonatomic, assign) BOOL battle;
@property (nonatomic, assign) BOOL ssj;
@property (nonatomic, assign) BOOL animated;
@property (nonatomic, assign) NSInteger ssjToken;
@property (nonatomic, assign) CGPoint panStart;
@property (nonatomic, assign) BOOL moved;
@property (nonatomic, assign) CGFloat maxMove;
- (void)setBattle:(BOOL)battle;
- (void)setSuperSaiyan:(BOOL)on;
- (void)burstSuperSaiyan;
@end

@implementation LCAutoClickBall

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = UIColor.clearColor;

    _aura = [CAShapeLayer layer];
    _aura.fillColor = [UIColor colorWithRed:0.25 green:0.53 blue:0.85 alpha:0.28].CGColor;
    [self.layer addSublayer:_aura];

    _avatar = [[UIImageView alloc] initWithFrame:CGRectZero];
    _avatar.contentMode = UIViewContentModeScaleAspectFit;
    _avatar.image = LCBallImage(LCBallArt_normal());
    [self addSubview:_avatar];

    _flames = [NSMutableArray array];
    for (NSInteger i = 0; i < 3; i++) {
        CAShapeLayer *f = [CAShapeLayer layer];
        f.fillColor = [UIColor colorWithRed:1.0 green:0.80 blue:0.25 alpha:0.95].CGColor;
        f.opacity = 0;
        [self.layer addSublayer:f];
        [_flames addObject:f];
    }

    _bolts = [NSMutableArray array];
    for (NSInteger i = 0; i < 2; i++) {
        CAShapeLayer *b = [CAShapeLayer layer];
        b.fillColor = UIColor.clearColor.CGColor;
        b.strokeColor = [UIColor colorWithRed:1.0 green:0.95 blue:0.45 alpha:0.95].CGColor;
        b.lineWidth = 1.6;
        b.lineCap = kCALineCapRound;
        b.opacity = 0;
        [self.layer addSublayer:b];
        [_bolts addObject:b];
    }

    _stateLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _stateLabel.text = @"关";
    _stateLabel.textAlignment = NSTextAlignmentCenter;
    _stateLabel.font = [UIFont boldSystemFontOfSize:9];
    _stateLabel.textColor = [UIColor whiteColor];
    _stateLabel.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.6];
    _stateLabel.layer.cornerRadius = 6;
    _stateLabel.layer.masksToBounds = YES;
    [self addSubview:_stateLabel];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onTap:)];
    [self addGestureRecognizer:tap];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPan:)];
    [self addGestureRecognizer:pan];
    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(onLongPress:)];
    lp.minimumPressDuration = 0.45;
    lp.allowableMovement = 44;   // 手抖不算拖动，长按更稳
    [self addGestureRecognizer:lp];
    [tap requireGestureRecognizerToFail:lp];   // 长按后不再误触发开关
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat d = MIN(self.bounds.size.height, self.bounds.size.width - 16);
    if (d <= 0) return;
    CGRect circle = CGRectMake(0, 0, d, d);
    _aura.path = [UIBezierPath bezierPathWithOvalInRect:circle].CGPath;

    _avatar.frame = CGRectMake(2, 2, d - 4, d - 4);
    _avatar.layer.cornerRadius = (d - 4) / 2;
    _avatar.layer.masksToBounds = YES;

    // 火焰舌：头顶三束
    for (NSInteger i = 0; i < _flames.count; i++) {
        CAShapeLayer *f = _flames[i];
        CGFloat cx = d * (0.34 + i * 0.16);
        CGFloat w = d * 0.13, h = d * 0.30;
        UIBezierPath *p = [UIBezierPath bezierPath];
        [p moveToPoint:CGPointMake(cx, d * 0.30)];
        [p addQuadCurveToPoint:CGPointMake(cx + w * 0.5, d * 0.30 - h)
                     controlPoint:CGPointMake(cx - w * 0.5, d * 0.30 - h * 0.5)];
        [p addQuadCurveToPoint:CGPointMake(cx, d * 0.30)
                     controlPoint:CGPointMake(cx + w * 1.1, d * 0.30 - h * 0.35)];
        [p closePath];
        f.path = p.CGPath;
    }
    for (NSInteger i = 0; i < _bolts.count; i++) {
        CAShapeLayer *b = _bolts[i];
        CGFloat x0 = i == 0 ? d * 0.02 : d * 0.80;
        CGFloat y0 = d * 0.16;
        UIBezierPath *p = [UIBezierPath bezierPath];
        [p moveToPoint:CGPointMake(x0, y0)];
        [p addLineToPoint:CGPointMake(x0 + d * 0.14, y0 + d * 0.10)];
        [p addLineToPoint:CGPointMake(x0 + d * 0.05, y0 + d * 0.20)];
        [p addLineToPoint:CGPointMake(x0 + d * 0.17, y0 + d * 0.30)];
        b.path = p.CGPath;
    }
    _stateLabel.frame = CGRectMake(d - 6, (self.bounds.size.height - 13) / 2.0 + 6, 15, 13);
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (!self.animated && self.window) {
        self.animated = YES;
        [self startAnimations];
    }
}

- (void)startAnimations {
    // 气焰呼吸
    CABasicAnimation *pulse = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
    pulse.fromValue = @0.94;
    pulse.toValue = @1.10;
    pulse.duration = 0.9;
    pulse.autoreverses = YES;
    pulse.repeatCount = HUGE_VALF;
    [_aura addAnimation:pulse forKey:@"auraPulse"];

    // 火焰上窜
    for (NSInteger i = 0; i < _flames.count; i++) {
        CAShapeLayer *f = _flames[i];
        CAKeyframeAnimation *rise = [CAKeyframeAnimation animationWithKeyPath:@"transform"];
        rise.values = @[
            [NSValue valueWithCATransform3D:CATransform3DMakeScale(0.5, 0.4, 1)],
            [NSValue valueWithCATransform3D:CATransform3DMakeScale(0.9, 1.15, 1)],
            [NSValue valueWithCATransform3D:CATransform3DMakeScale(0.4, 1.5, 1)]
        ];
        rise.keyTimes = @[@0, @0.35, @1];
        rise.duration = 1.1;
        rise.repeatCount = HUGE_VALF;
        rise.beginTime = CACurrentMediaTime() + i * 0.28;
        [f addAnimation:rise forKey:@"flameRise"];
        CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:@"opacity"];
        fade.fromValue = @0.0;
        fade.toValue = @0.95;
        fade.duration = 0.55;
        fade.autoreverses = YES;
        fade.repeatCount = HUGE_VALF;
        fade.beginTime = CACurrentMediaTime() + i * 0.28;
        [f addAnimation:fade forKey:@"flameFade"];
    }

    // 闪电闪烁
    for (NSInteger i = 0; i < _bolts.count; i++) {
        CAShapeLayer *b = _bolts[i];
        CAKeyframeAnimation *fl = [CAKeyframeAnimation animationWithKeyPath:@"opacity"];
        fl.values = @[@0.95, @0.1, @0.95, @0.0, @0.9];
        fl.keyTimes = @[@0, @0.25, @0.5, @0.75, @1];
        fl.duration = 0.6;
        fl.repeatCount = HUGE_VALF;
        fl.beginTime = CACurrentMediaTime() + i * 0.18;
        [b addAnimation:fl forKey:@"boltFlick"];
    }
}

- (void)refreshAppearance {
    UIColor *ring;
    BOOL gold = (self.running || self.ssj) && !self.battle;
    BOOL blue = self.battle;
    if (self.battle) ring = [UIColor colorWithRed:0.25 green:0.72 blue:0.95 alpha:1.0];
    else if (self.ssj) ring = [UIColor colorWithRed:1.0 green:0.80 blue:0.10 alpha:1.0];
    else if (self.running) ring = [UIColor colorWithRed:0.25 green:0.75 blue:0.40 alpha:1.0];
    else ring = [UIColor colorWithWhite:0.62 alpha:1.0];

    if (gold) _aura.fillColor = [UIColor colorWithRed:1.0 green:0.78 blue:0.20 alpha:0.42].CGColor;
    else if (blue) _aura.fillColor = [UIColor colorWithRed:0.25 green:0.75 blue:0.95 alpha:0.42].CGColor;
    else _aura.fillColor = [UIColor colorWithRed:0.25 green:0.53 blue:0.85 alpha:0.26].CGColor;

    UIColor *flame = blue ? [UIColor colorWithRed:0.35 green:0.85 blue:1.0 alpha:0.95]
                          : [UIColor colorWithRed:1.0 green:0.80 blue:0.25 alpha:0.95];
    for (CAShapeLayer *f in _flames) f.fillColor = flame.CGColor;
    for (CAShapeLayer *b in _bolts) b.strokeColor = (blue ? [UIColor colorWithRed:0.6 green:0.95 blue:1.0 alpha:0.95]
                                                          : [UIColor colorWithRed:1.0 green:0.95 blue:0.45 alpha:0.95]).CGColor;
    BOOL show = self.running || self.ssj || self.battle;
    for (CAShapeLayer *f in _flames) f.hidden = !show;
    for (CAShapeLayer *b in _bolts) b.hidden = !(self.ssj || self.battle);

    if (self.battle) _stateLabel.text = @"战";
    else if (self.ssj) _stateLabel.text = @"中";
    else if (self.running) _stateLabel.text = @"找";
    else _stateLabel.text = @"关";
    _stateLabel.backgroundColor = (show || self.battle) ? ring : [UIColor colorWithWhite:0.0 alpha:0.6];
}

- (void)setRunning:(BOOL)running {
    _running = running;
    self.avatar.image = LCBallImage(running ? LCBallArt_gold() : LCBallArt_normal());
    [self refreshAppearance];
}

- (void)setSuperSaiyan:(BOOL)on {
    if (_ssj == on) return;
    _ssj = on;
    if (on) self.avatar.image = LCBallImage(LCBallArt_gold());
    else if (!self.battle && !self.running) self.avatar.image = LCBallImage(LCBallArt_normal());
    [self refreshAppearance];
}

- (void)setBattle:(BOOL)battle {
    _battle = battle;
    self.avatar.image = LCBallImage(battle ? LCBallArt_blue() : (self.running ? LCBallArt_gold() : LCBallArt_normal()));
    [self refreshAppearance];
}

- (void)burstSuperSaiyan {
    self.ssjToken += 1;
    NSInteger token = self.ssjToken;
    [self setSuperSaiyan:YES];

    CABasicAnimation *pop = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
    pop.fromValue = @1.0;
    pop.toValue = @1.18;
    pop.duration = 0.16;
    pop.autoreverses = YES;
    [self.avatar.layer addAnimation:pop forKey:@"burst"];
    CABasicAnimation *flash = [CABasicAnimation animationWithKeyPath:@"opacity"];
    flash.fromValue = @1.0;
    flash.toValue = @0.35;
    flash.duration = 0.18;
    flash.autoreverses = YES;
    [_aura addAnimation:flash forKey:@"burstat"];

    __weak typeof(self) ws = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (ws.ssjToken == token && !ws.battle) [ws setSuperSaiyan:NO];
    });
}

- (void)onTap:(id)sender {
    if (self.moved) { self.moved = NO; return; }
    [[LCAutoClickOverlay shared] toggleRunning];
}

- (void)onLongPress:(UILongPressGestureRecognizer *)lp {
    if (lp.state == UIGestureRecognizerStateBegan && self.maxMove < 16) {
        [[LCAutoClickOverlay shared] showDebugPanel];
    }
}

- (void)onPan:(UIPanGestureRecognizer *)pan {
    if (pan.state == UIGestureRecognizerStateBegan) {
        self.panStart = [pan translationInView:self.superview];
        self.moved = NO;
        self.maxMove = 0;
    }
    CGPoint d = [pan translationInView:self.superview];
    CGFloat dx = fabs(d.x - self.panStart.x), dy = fabs(d.y - self.panStart.y);
    self.maxMove = MAX(self.maxMove, MAX(dx, dy));
    if (dx > 6 || dy > 6) self.moved = YES;
    self.center = CGPointMake(self.center.x + d.x - self.panStart.x, self.center.y + d.y - self.panStart.y);
    [pan setTranslation:CGPointZero inView:self.superview];
    self.panStart = CGPointZero;
    CGRect bounds = self.superview.bounds;
    self.center = CGPointMake(MIN(MAX(self.center.x, self.bounds.size.width / 2 + 5), bounds.size.width - self.bounds.size.width / 2 - 5),
                              MIN(MAX(self.center.y, self.bounds.size.height / 2 + 26), bounds.size.height - self.bounds.size.height / 2 - 5));
}

@end

#pragma mark - Root VC

@interface LCAutoClickPassthroughView : UIView
@end

@implementation LCAutoClickPassthroughView
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *v = [super hitTest:point withEvent:event];
    return (v == self) ? nil : v;
}
@end

@class LCAutoClickConfigPanel;

@interface LCAutoClickConfigPanel : UIView
@property (nonatomic, strong) UITextView *textView;
@property (nonatomic, strong) UITextField *delayField;
@property (nonatomic, copy) void (^onSave)(NSString *rawSteps, double delay);
@property (nonatomic, copy) void (^onCancel)(void);
@property (nonatomic, copy) void (^onTest)(void);
- (instancetype)initWithFrame:(CGRect)frame steps:(NSArray<NSString *> *)steps delay:(double)delay;
@end

@implementation LCAutoClickConfigPanel

- (instancetype)initWithFrame:(CGRect)frame steps:(NSArray<NSString *> *)steps delay:(double)delay {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = [UIColor colorWithWhite:0.06 alpha:0.95];
    self.layer.cornerRadius = 14;
    self.layer.borderWidth = 1.0;
    self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.22].CGColor;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectZero];
    title.text = @"自动点击设置";
    title.font = [UIFont boldSystemFontOfSize:15];
    title.textColor = [UIColor whiteColor];
    title.tag = 1001;
    [self addSubview:title];

    UILabel *hint = [[UILabel alloc] initWithFrame:CGRectZero];
    hint.text = @"一行一个要点的字，按顺序执行";
    hint.font = [UIFont systemFontOfSize:10.5];
    hint.textColor = [UIColor colorWithWhite:0.85 alpha:1.0];
    hint.numberOfLines = 0;
    hint.tag = 1002;
    [self addSubview:hint];

    _textView = [[UITextView alloc] initWithFrame:CGRectZero];
    _textView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.12];
    _textView.textColor = [UIColor whiteColor];
    _textView.font = [UIFont systemFontOfSize:12.5];
    _textView.layer.cornerRadius = 8;
    _textView.textContainerInset = UIEdgeInsetsMake(8, 6, 8, 6);
    _textView.autocapitalizationType = UITextAutocapitalizationTypeNone;
    _textView.autocorrectionType = UITextAutocorrectionTypeNo;
    _textView.keyboardType = UIKeyboardTypeDefault;
    _textView.text = [steps componentsJoinedByString:@"\n"];
    [self addSubview:_textView];

    UILabel *delayLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    delayLabel.text = @"每步等待(秒)";
    delayLabel.font = [UIFont systemFontOfSize:11];
    delayLabel.textColor = [UIColor colorWithWhite:0.85 alpha:1.0];
    delayLabel.tag = 1003;
    [self addSubview:delayLabel];

    _delayField = [[UITextField alloc] initWithFrame:CGRectZero];
    _delayField.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.12];
    _delayField.textColor = [UIColor whiteColor];
    _delayField.font = [UIFont systemFontOfSize:12.5];
    _delayField.textAlignment = NSTextAlignmentRight;
    _delayField.keyboardType = UIKeyboardTypeDecimalPad;
    _delayField.layer.cornerRadius = 8;
    _delayField.text = [NSString stringWithFormat:@"%.1f", delay];
    [self addSubview:_delayField];

    UIToolbar *kbBar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, 320, 40)];
    UIBarButtonItem *flex = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil];
    UIBarButtonItem *done = [[UIBarButtonItem alloc] initWithTitle:@"收起键盘" style:UIBarButtonItemStylePlain target:self action:@selector(dismissKeyboard)];
    UIBarButtonItem *saveBar = [[UIBarButtonItem alloc] initWithTitle:@"开始" style:UIBarButtonItemStyleDone target:self action:@selector(saveTapped)];
    kbBar.items = @[flex, done, saveBar];
    _textView.inputAccessoryView = kbBar;
    _delayField.inputAccessoryView = kbBar;

    UIButton *preset = [UIButton buttonWithType:UIButtonTypeSystem];
    [preset setTitle:@"测一测" forState:UIControlStateNormal];
    [preset setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    preset.titleLabel.font = [UIFont systemFontOfSize:12];
    preset.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.16];
    preset.layer.cornerRadius = 8;
    preset.tag = 1004;
    [preset addTarget:self action:@selector(testTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:preset];

    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    [cancel setTitle:@"取消" forState:UIControlStateNormal];
    [cancel setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    cancel.titleLabel.font = [UIFont systemFontOfSize:13];
    cancel.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.16];
    cancel.layer.cornerRadius = 8;
    [cancel addTarget:self action:@selector(cancelTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:cancel];

    UIButton *save = [UIButton buttonWithType:UIButtonTypeSystem];
    [save setTitle:@"开始" forState:UIControlStateNormal];
    [save setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    save.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    save.backgroundColor = [UIColor colorWithRed:0.18 green:0.52 blue:1.0 alpha:1.0];
    save.layer.cornerRadius = 8;
    [save addTarget:self action:@selector(saveTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:save];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat W = self.bounds.size.width;
    CGFloat H = self.bounds.size.height;
    CGFloat pad = 10;
    [self viewWithTag:1001].frame = CGRectMake(pad, 8, W - 2*pad, 22);
    [self viewWithTag:1002].frame = CGRectMake(pad, 32, W - 2*pad, 30);
    _textView.frame = CGRectMake(pad, 64, W - 2*pad, MAX(60, H - 64 - 104));
    [self viewWithTag:1003].frame = CGRectMake(pad, H - 96, 86, 24);
    _delayField.frame = CGRectMake(pad + 88, H - 96, W - 2*pad - 88, 26);
    UIButton *preset = (UIButton *)[self viewWithTag:1004];
    CGFloat btnY = H - 62;
    preset.frame = CGRectMake(pad, btnY, 58, 30);
    CGFloat cancelX = pad + 64;
    CGFloat saveX = cancelX + 64;
    ((UIButton *)[self.subviews objectAtIndex:self.subviews.count - 2]).frame = CGRectMake(cancelX, btnY, 58, 30);
    ((UIButton *)[self.subviews objectAtIndex:self.subviews.count - 1]).frame = CGRectMake(saveX, btnY, W - pad - saveX, 30);
}

- (void)presetTapped { _textView.text = @"2"; }
- (void)testTapped { [self endEditing:YES]; if (self.onTest) self.onTest(); }
- (void)dismissKeyboard { [self endEditing:YES]; }
- (void)cancelTapped { if (self.onCancel) self.onCancel(); }
- (void)saveTapped { if (self.onSave) self.onSave(_textView.text ?: @"", [_delayField.text doubleValue]); }

@end

@interface LCAutoClickRootVC : UIViewController
@property (nonatomic, strong) LCAutoClickBall *ball;
@property (nonatomic, strong) UILabel *panel;
@property (nonatomic, strong) LCAutoClickConfigPanel *configPanel;
- (void)showConfigPanelWithSteps:(NSArray<NSString *> *)steps delay:(double)delay onSave:(void (^)(NSString *rawSteps, double delay))onSave onTest:(void (^)(void))onTest;
- (void)hideConfigPanel;
@end

@implementation LCAutoClickRootVC

- (void)loadView {
    self.view = [[LCAutoClickPassthroughView alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.view.backgroundColor = [UIColor clearColor];
    self.view.userInteractionEnabled = YES;

    _ball = [[LCAutoClickBall alloc] initWithFrame:CGRectMake(self.view.bounds.size.width - 78, 150, 64, 64)];
    _ball.running = NO;
    [self.view addSubview:_ball];
}

// 状态提示浮窗已移除：状态全部由悬浮球表达（关/找/中/战 + 赛亚人形态）。
// 保留方法签名，仅写日志，避免改动所有调用点。
- (void)showPanel:(NSString *)text {
    if (text.length) LCAutoClickLog(@"状态: %@", text);
}

- (void)hideConfigPanel {
    [self.configPanel removeFromSuperview];
    self.configPanel = nil;
}

- (void)showConfigPanelWithSteps:(NSArray<NSString *> *)steps delay:(double)delay onSave:(void (^)(NSString *, double))onSave onTest:(void (^)(void))onTest {
    [self hideConfigPanel];
    CGFloat w = MIN(360.0, MAX(200.0, self.view.bounds.size.width - 16));
    CGFloat h = MIN(330.0, MAX(240.0, self.view.bounds.size.height - 24));
    CGRect f = CGRectMake((self.view.bounds.size.width - w) / 2.0, (self.view.bounds.size.height - h) / 2.0, w, h);
    LCAutoClickConfigPanel *p = [[LCAutoClickConfigPanel alloc] initWithFrame:f steps:steps delay:delay];
    __weak typeof(self) weakSelf = self;
    p.onCancel = ^{ [weakSelf hideConfigPanel]; };
    p.onTest = ^{ [weakSelf hideConfigPanel]; if (onTest) onTest(); };
    p.onSave = ^(NSString *raw, double d) {
        [weakSelf hideConfigPanel];
        if (onSave) onSave(raw, d);
    };
    [self.view addSubview:p];
    self.configPanel = p;
}

@end

#pragma mark - Overlay

@interface LCAutoClickWindow : UIWindow
@end

@interface LCAutoClickOverlay ()
@property (nonatomic, strong) LCAutoClickWindow *window;
@property (nonatomic, strong) LCAutoClickRootVC *rootVC;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, assign) BOOL busy;
@property (nonatomic, assign) NSInteger hitCount;
@property (nonatomic, copy) NSString *lastTarget;
@property (nonatomic, assign) CFTimeInterval lastClickTime;
@property (nonatomic, strong) UIImage *lastImage;
@property (nonatomic, copy) NSString *lastOCR;
@property (nonatomic, copy) NSString *lastSeen;
@property (nonatomic, assign) NSInteger currentStepIndex;
@property (nonatomic, assign) CFTimeInterval pendingAdvanceUntil;
@property (nonatomic, assign) CFTimeInterval lastNoMatchPanelTime;
@property (nonatomic, copy) NSString *lastClickedNodeId;
@property (nonatomic, assign) CFTimeInterval lastClickedTime;
@property (nonatomic, assign) BOOL battleMode;
@property (nonatomic, assign) CFTimeInterval lastBattleCheck;
@property (nonatomic, assign) NSInteger battleMissCount;
@property (nonatomic, assign) NSInteger planLoop;
@property (nonatomic, assign) NSInteger completedRounds;
@property (nonatomic, strong) NSMutableDictionary *tree;
@property (nonatomic, copy) NSString *currentNodeId;
@property (nonatomic, assign) NSInteger nodeRetryCount;
@property (nonatomic, copy) NSString *pendingNextId;
@property (nonatomic, strong) LCAutoClickCanvasPanel *canvasPanel;
@property (nonatomic, strong) UIWindow *cachedHostWindow;
@property (nonatomic, assign) BOOL userStarted;
@property (nonatomic, assign) BOOL pausedInBackground;
@property (nonatomic, assign) CFTimeInterval nextScanAt;
@property (nonatomic, assign) CGFloat scanBackoff;
@property (nonatomic, assign) unsigned long lastFrameHash;
@property (nonatomic, assign) NSInteger scanCount;
- (void)startIfEnabled;
- (void)installBall;
- (void)tick;
- (void)recognizeImage:(UIImage *)image inWindow:(UIWindow *)window;
- (NSArray<NSString *> *)recognizeAllTexts:(UIImage *)image;
- (void)testRecognition;
- (NSMutableDictionary *)loadTree;
- (void)saveTree:(NSDictionary *)tree;
- (NSMutableDictionary *)nodeById:(NSString *)nid;
- (NSString *)nextIdForNode:(NSMutableDictionary *)node;
- (void)scheduleNext:(NSString *)nextId after:(double)delay;
- (void)handleSimpleNode:(NSMutableDictionary *)node inWindow:(UIWindow *)win;
- (void)processFindNode:(NSMutableDictionary *)node image:(UIImage *)image window:(UIWindow *)win;
- (void)processColorNode:(NSMutableDictionary *)node image:(UIImage *)image window:(UIWindow *)win;

- (void)testNode:(NSString *)nodeId;
- (void)hideCanvas;
- (BOOL)isBattleText:(NSString *)text;
- (BOOL)isNonBattleText:(NSString *)text;
- (void)checkBattleImage:(UIImage *)image window:(UIWindow *)win;
@end

@implementation LCAutoClickOverlay

+ (instancetype)shared {
    static LCAutoClickOverlay *instance = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        instance = [LCAutoClickOverlay new];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (!self) return nil;
    _enabled = LCAutoClickBool(@"LCAutoClickEnabled", NO);
    _hitCount = 0;
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onForeground) name:UIApplicationDidBecomeActiveNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onBackground) name:UIApplicationDidEnterBackgroundNotification object:nil];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self startIfEnabled];
    });
    return self;
}

- (void)startIfEnabled {
    self.enabled = LCAutoClickBool(@"LCAutoClickEnabled", NO);
    if (self.enabled) {
        [self installBall];
        [self stop];
        LCAutoClickLog(@"AutoClick ready (manual start)");
    } else {
        LCAutoClickLog(@"AutoClick disabled guestKeys=%lu", (unsigned long)NSUserDefaults.guestAppInfo.count);
    }
}

- (void)installBall {
    if (self.rootVC.view.superview) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *host = [self targetWindow];
        if (!host) {
            LCAutoClickLog(@"no host window yet");
            return;
        }
        self.window = host;
        self.rootVC = [LCAutoClickRootVC new];
        self.rootVC.view.frame = host.bounds;
        self.rootVC.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        self.rootVC.ball.center = CGPointMake(host.bounds.size.width - 40, 150);
        [host addSubview:self.rootVC.view];
        [self bringBallToFront];
        LCAutoClickLog(@"ball installed in %@ level=%.0f scenes=%lu bounds=%@", NSStringFromClass(host.class), host.windowLevel, (unsigned long)[UIApplication sharedApplication].connectedScenes.count, NSStringFromCGRect(host.bounds));
    });
}

- (void)bringBallToFront {
    [self.rootVC.view.superview bringSubviewToFront:self.rootVC.view];
}

- (void)start {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.timer) return;
        self.tree = [self loadTree];
        self.currentNodeId = self.tree[@"root"] ?: @"root";
        self.nodeRetryCount = 0;
        self.planLoop = 0;
        self.completedRounds = 0;
        NSMutableDictionary *store = [LCAutoClickCanvasPanel planStore];
        NSString *active = store[@"active"];
        for (NSMutableDictionary *p in store[@"plans"]) {
            if ([p[@"id"] isEqualToString:active]) { self.planLoop = [p[@"loop"] integerValue]; break; }
        }
        self.pendingAdvanceUntil = 0;
        self.pendingNextId = nil;
        self.lastClickedNodeId = nil;
        self.lastClickedTime = 0;
        self.battleMode = NO;
        self.battleMissCount = 0;
        self.lastBattleCheck = 0;
        [self.rootVC.ball setBattle:NO];
        [self.rootVC.ball setSuperSaiyan:NO];
        self.timer = [NSTimer scheduledTimerWithTimeInterval:0.25 target:self selector:@selector(tick) userInfo:nil repeats:YES];
        [[NSRunLoop mainRunLoop] addTimer:self.timer forMode:NSRunLoopCommonModes];
        [self.rootVC.ball setRunning:YES];
        NSMutableArray *desc = [NSMutableArray array];
        for (NSDictionary *n in self.tree[@"nodes"]) {
            [desc addObject:[NSString stringWithFormat:@"%ld:%@", (long)[n[@"order"] integerValue], n[@"title"] ?: @""]];
        }
        NSMutableArray *mustList = [NSMutableArray array];
        for (NSString *w in LCGlobalWords(@"must")) [mustList addObject:w];
        LCAutoClickLog(@"engine start node=%@ enabled=%d nodes=%@ must=[%@]", self.currentNodeId, self.enabled,
                       [desc componentsJoinedByString:@", "], [mustList componentsJoinedByString:@" > "]);
    });
}

- (void)stop {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.timer invalidate];
        self.timer = nil;
        [self.rootVC.ball setRunning:NO];
        [self.rootVC.ball setBattle:NO];
        self.battleMode = NO;
        LCAutoClickLog(@"engine stopped");
    });
}

- (void)showDebugPanel {
    [self stop];
    [self hideCanvas];
    NSMutableDictionary *tree = [self loadTree];
    __weak typeof(self) weakSelf = self;
    CGRect pb = self.rootVC.view.bounds;
    CGFloat pw = MIN(270.0, MAX(200.0, pb.size.width - 18.0));
    CGFloat ph = MIN(390.0, MAX(240.0, pb.size.height - 28.0));
    CGRect pf = CGRectMake((pb.size.width - pw)/2.0, (pb.size.height - ph)/2.0, pw, ph);
    LCAutoClickCanvasPanel *p = [[LCAutoClickCanvasPanel alloc] initWithFrame:pf
        tree:tree
        onSave:^(NSMutableDictionary *t) {
            [weakSelf saveTree:t];
            [weakSelf hideCanvas];
            [weakSelf.rootVC showPanel:@"已保存，点球开始"];
        }
        onTest:^(NSString *nid) { [weakSelf testNode:nid]; }
        onCancel:^{ [weakSelf hideCanvas]; }];
    self.canvasPanel = p;
    p.alpha = 0;
    p.transform = CGAffineTransformMakeScale(0.94, 0.94);
    [self.rootVC.view addSubview:p];
    [UIView animateWithDuration:0.24 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        p.alpha = 1;
        p.transform = CGAffineTransformIdentity;
    } completion:nil];
}

- (void)hideCanvas {
    [self.canvasPanel removeFromSuperview];
    self.canvasPanel = nil;
}

- (void)toggleRunning {
    if (self.timer) {
        self.enabled = NO;
        self.userStarted = NO;
        [self stop];
        [self.rootVC showPanel:@"已停"];
    } else {
        self.enabled = YES;
        self.userStarted = YES;
        if (self.hitCount >= LCAutoClickMaxTimes) {
            self.hitCount = 0;
            self.lastTarget = nil;
        }
        self.lastOCR = nil;
        self.lastSeen = nil;
        self.pendingAdvanceUntil = 0;
        self.currentStepIndex = 0;
        [self start];
        NSArray *st = [self steps];
        [self.rootVC showPanel:@"开始"];
    }
}

- (void)onForeground {
    self.enabled = LCAutoClickBool(@"LCAutoClickEnabled", NO);
    if (self.enabled) {
        [self installBall];
    }
    if (self.pausedInBackground) {
        self.pausedInBackground = NO;
        if (self.userStarted) {
            LCAutoClickLog(@"foreground resume engine after background pause");
            [self start];
        }
    }
}

- (void)onBackground {
    // 只有画中画镜像活跃时才继续扫（PiP 期间画面在推流，需要识别）
    if (self.userStarted && self.timer && LCAutoClickMirrorActive()) {
        LCAutoClickLog(@"background with PiP mirror, keep engine");
        return;
    }
    if (self.timer) {
        // 后台且没有画中画：彻底暂停扫描，不 OCR、不截图、不占 CPU/内存。
        // 后台持续全屏识别是 guest 被系统收走的主要诱因之一。
        [self.timer invalidate];
        self.timer = nil;
        self.busy = NO;
        self.lastImage = nil;
        self.pausedInBackground = YES;
        LCAutoClickLog(@"background pause engine (no PiP), resume on foreground");
        return;
    }
    self.lastImage = nil;
}

- (UIWindow *)targetWindow {
    UIWindow *key = [UIApplication sharedApplication].keyWindow;
    if (key && !key.hidden && key.windowLevel <= UIWindowLevelNormal + 10) {
        self.cachedHostWindow = key;
        return key;
    }
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if (!w.hidden && w.windowLevel <= UIWindowLevelNormal + 10) {
            self.cachedHostWindow = w;
            return w;
        }
    }
    if (self.cachedHostWindow && self.cachedHostWindow.superview) return self.cachedHostWindow;
    return key;
}

- (void)tick {
    if (!self.enabled || self.busy) return;
    // 自适应节流：没命中时降频，避免持续全屏 OCR 造成发热
    if (self.nextScanAt > 0 && CACurrentMediaTime() < self.nextScanAt) return;
    if (!self.rootVC.view.superview) {
        [self installBall];
        return;
    }
    if (self.pendingAdvanceUntil > 0) {
        if (CACurrentMediaTime() < self.pendingAdvanceUntil) return;
        self.pendingAdvanceUntil = 0;
        if (self.pendingNextId.length) {
            self.currentNodeId = self.pendingNextId;
            self.pendingNextId = nil;
            self.nodeRetryCount = 0;
        }
        self.lastOCR = nil;
        self.lastSeen = nil;
    }
    if (self.battleMode) {
        CFTimeInterval now = CACurrentMediaTime();
        if (now - self.lastBattleCheck < 4.0) return;
        self.lastBattleCheck = now;
        self.busy = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            UIWindow *win = [self targetWindow];
            if (!win) { self.busy = NO; return; }
            UIImage *image = [self captureWindow:win];
            if (!image) { self.busy = NO; return; }
            dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
                [self checkBattleImage:image window:win];
            });
        });
        return;
    }
    if (!self.tree) self.tree = [self loadTree];
    NSMutableDictionary *node = [self nodeById:self.currentNodeId];
    if (!node) {
        self.currentNodeId = self.tree[@"root"] ?: @"root";
        node = [self nodeById:self.currentNodeId];
        if (!node) return;
    }
    NSString *type = node[@"type"] ?: @"find";
    if ([type isEqualToString:@"start"] || [type isEqualToString:@"tap"] || [type isEqualToString:@"wait"]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self handleSimpleNode:node inWindow:[self targetWindow]];
        });
        return;
    }
    if ([type isEqualToString:@"color"]) {
        self.busy = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            UIWindow *win = [self targetWindow];
            if (!win) { self.busy = NO; return; }
            UIImage *image = [self captureWindow:win];
            if (!image) { self.busy = NO; return; }
            dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
                [self processColorNode:node image:image window:win];
            });
        });
        return;
    }
    self.busy = YES;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *win = [self targetWindow];
        if (!win) { self.busy = NO; return; }
        UIImage *image = [self captureWindow:win];
        if (!image) { self.busy = NO; return; }
        self.lastImage = image;
        BOOL black = NO;
        unsigned long ph = LCFrameHash(image, &black);
        if (ph == self.lastFrameHash && !black) {
            // 画面一模一样：省掉一次全屏 OCR（画中画时这是最大开销）
            self.scanBackoff = MIN(0.9, MAX(0.35, self.scanBackoff * 1.35));
            self.nextScanAt = CACurrentMediaTime() + self.scanBackoff;
            self.busy = NO;
            return;
        }
        self.lastFrameHash = ph;
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            [self processFindNode:node image:image window:win];
        });
    });
}

// 32x32 灰度指纹：画面没变就不用重新 OCR
static unsigned long LCFrameHash(UIImage *image, BOOL *mostlyBlack) {
    if (!image || !image.CGImage) { if (mostlyBlack) *mostlyBlack = YES; return 0; }
    unsigned char px[64 * 64] = {0};
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceGray();
    CGContextRef ctx = CGBitmapContextCreate(px, 64, 64, 8, 64, cs, (CGBitmapInfo)kCGImageAlphaNone);
    CGColorSpaceRelease(cs);
    if (!ctx) { if (mostlyBlack) *mostlyBlack = NO; return 0; }
    CGContextDrawImage(ctx, CGRectMake(0, 0, 64, 64), image.CGImage);
    CGContextRelease(ctx);
    unsigned long h = 1469598103934665603UL;
    double sum = 0;
    for (int i = 0; i < 64 * 64; i++) { h = (h ^ px[i]) * 1099511628211UL; sum += px[i]; }
    if (mostlyBlack) *mostlyBlack = (sum / (64.0 * 64.0)) < 8.0;
    return h;
}

static BOOL LCImageMostlyBlack(UIImage *image) {
    if (!image || !image.CGImage) return YES;
    unsigned char pixels[32 * 32 * 4] = {0};
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(pixels, 32, 32, 8, 32 * 4, cs, kCGImageAlphaPremultipliedLast);
    if (!ctx) { CGColorSpaceRelease(cs); return NO; }
    CGContextDrawImage(ctx, CGRectMake(0, 0, 64, 64), image.CGImage);
    CGContextRelease(ctx);
    CGColorSpaceRelease(cs);
    double sum = 0;
    for (int i = 0; i < 32 * 32; i++) sum += pixels[i*4] + pixels[i*4+1] + pixels[i*4+2];
    return (sum / (32.0 * 32.0 * 3.0)) < 5.0;
}

- (UIImage *)snapshotWindow:(UIWindow *)window afterUpdates:(BOOL)afterUpdates {
    CGSize size = window.bounds.size;
    if (size.width < 10 || size.height < 10) return nil;
    UIGraphicsImageRendererFormat *fmt = [UIGraphicsImageRendererFormat defaultFormat];
    fmt.scale = 2.0;   // 精确优先：2 倍截图保证小字 OCR 与点击坐标准确
    fmt.opaque = YES;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:size format:fmt];
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [window drawViewHierarchyInRect:window.bounds afterScreenUpdates:afterUpdates];
    }];
    if (!image) {
        UIGraphicsBeginImageContextWithOptions(size, YES, 1.0);
        [window drawViewHierarchyInRect:window.bounds afterScreenUpdates:afterUpdates];
        image = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
    }
    return image;
}

- (UIImage *)captureWindow:(UIWindow *)window {
    // 截屏时整层隐藏我们自己的浮窗：球/面板/画布/关键词卡片上的短语
    // （关、找、中、战、战斗中、寻找中、命中、词、关键词分支…）绝不能进入 OCR，
    // 否则节点匹配会把它们当成游戏文字点掉，战斗检测也会把它们误判成战斗信号。
    // 主识别、战斗检测、测试识别三条路径都调用本方法，一处隐藏全覆盖。
    UIView *overlay = self.rootVC.view;
    BOOL wasHidden = overlay.hidden;
    overlay.hidden = YES;
    UIImage *image = [self snapshotWindow:window afterUpdates:NO];
    for (int attempt = 1; attempt <= 2 && LCImageMostlyBlack(image); attempt++) {
        LCAutoClickLog(@"capture black, retry #%d afterScreenUpdates=YES", attempt);
        image = nil;                      // 先释放上一张，压住内存峰值
        usleep(70000);                    // 等一帧渲染再截
        image = [self snapshotWindow:window afterUpdates:YES];
    }
    overlay.hidden = wasHidden;
    if (image) [self saveDebugImage:image];
    return image;
}

- (void)saveDebugImage:(UIImage *)image {
    NSData *data = UIImageJPEGRepresentation(image, 0.8);
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"LCAutoClick-last.jpg"];
    [data writeToFile:path atomically:YES];
}

- (NSArray<NSString *> *)steps {
    NSArray *arr = [[NSUserDefaults standardUserDefaults] arrayForKey:@"LCAutoClickRuntimeSteps"];
    if (arr.count == 0) {
        NSString *t = [[NSUserDefaults standardUserDefaults] stringForKey:@"LCAutoClickRuntimeTarget"];
        if (t.length == 0) t = LCAutoClickString(@"LCAutoClickTarget", LCAutoClickDefaultTarget);
        if (t.length == 0) t = LCAutoClickDefaultTarget;
        return @[t];
    }
    NSMutableArray *clean = [NSMutableArray array];
    for (id v in arr) {
        if ([v isKindOfClass:NSString.class] && [v length] > 0) [clean addObject:v];
    }
    return clean.count ? clean : @[LCAutoClickDefaultTarget];
}

- (CGFloat)stepDelay {
    NSNumber *n = [[NSUserDefaults standardUserDefaults] objectForKey:@"LCAutoClickRuntimeStepDelay"];
    if (!n) return 1.5;
    return MAX(0.3, MIN(10.0, [n doubleValue]));
}

- (NSString *)target {
    NSArray *s = [self steps];
    if (s.count == 0) return LCAutoClickDefaultTarget;
    NSInteger idx = self.currentStepIndex % (NSInteger)s.count;
    return s[idx];
}

- (UIViewController *)topViewController {
    UIWindow *win = [self targetWindow];
    UIViewController *vc = win.rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    return vc;
}

- (NSArray<NSString *> *)parseSteps:(NSString *)raw {
    if (raw.length == 0) return @[];
    NSCharacterSet *seps = [NSCharacterSet characterSetWithCharactersInString:@"|,，\n\r"];
    NSArray *parts = [raw componentsSeparatedByCharactersInSet:seps];
    NSMutableArray *out = [NSMutableArray array];
    for (NSString *p in parts) {
        NSString *t = [p stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (t.length > 0) [out addObject:t];
    }
    return out;
}

- (void)saveSteps:(NSArray *)steps delay:(double)delay {
    NSMutableArray *clean = [NSMutableArray array];
    for (id v in steps) {
        if ([v isKindOfClass:NSString.class]) {
            NSString *t = [v stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if (t.length) [clean addObject:t];
        }
    }
    if (clean.count == 0) [clean addObject:LCAutoClickDefaultTarget];
    [[NSUserDefaults standardUserDefaults] setObject:clean forKey:@"LCAutoClickRuntimeSteps"];
    [[NSUserDefaults standardUserDefaults] setObject:@(MAX(0.3, MIN(10.0, delay))) forKey:@"LCAutoClickRuntimeStepDelay"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    self.currentStepIndex = 0;
    self.pendingAdvanceUntil = 0;
    self.lastOCR = nil;
    self.lastSeen = nil;
    self.hitCount = 0;
    self.lastTarget = nil;
    self.enabled = YES;
    NSMutableDictionary *tree = [LCAutoClickCanvasPanel treeFromSteps:clean];
    [self saveTree:tree];
    [self start];
    [self.rootVC showPanel:@"已开始"];
}

- (void)saveRuntimeTarget:(NSString *)target {
    if (target.length == 0) target = LCAutoClickDefaultTarget;
    [self saveSteps:@[target] delay:[self stepDelay]];
}

- (NSMutableDictionary *)loadTree {
    NSMutableDictionary *store = [LCAutoClickCanvasPanel planStore];
    NSMutableDictionary *tree = nil;
    NSString *active = store[@"active"];
    for (NSMutableDictionary *p in store[@"plans"]) {
        if ([p[@"id"] isEqualToString:active]) { tree = [p[@"tree"] mutableCopy]; break; }
    }
    if (![tree isKindOfClass:NSMutableDictionary.class] || ![(NSArray *)tree[@"nodes"] count]) {
        NSData *data = [[NSUserDefaults standardUserDefaults] dataForKey:@"LCAutoClickTree"];
        if (data) tree = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableContainers error:nil];
    }
    if (![tree isKindOfClass:NSMutableDictionary.class] || ![(NSArray *)tree[@"nodes"] count]) {
        tree = [LCAutoClickCanvasPanel treeFromSteps:[self steps]];
    }
    NSMutableArray *clean = [NSMutableArray array];
    NSString *startNext = nil;
    for (NSMutableDictionary *n in tree[@"nodes"]) {
        if (![n isKindOfClass:NSDictionary.class]) continue;
        if ([n[@"type"] isEqualToString:@"start"]) {
            startNext = n[@"next"];
        } else {
            [clean addObject:[n mutableCopy]];
        }
    }
    if (clean.count == 0) return [LCAutoClickCanvasPanel treeFromSteps:[self steps]];
    NSString *root = tree[@"root"];
    if (!root.length || [root isEqualToString:@"root"]) root = startNext.length ? startNext : clean.firstObject[@"id"];
    NSInteger idx = 1;
    BOOL needsOrder = NO;
    for (NSMutableDictionary *n in clean) if (!n[@"order"]) needsOrder = YES;
    if (needsOrder) for (NSMutableDictionary *n in clean) n[@"order"] = @(idx++);
    tree[@"nodes"] = clean;
    tree[@"root"] = root;
    return tree;
}

- (void)saveTree:(NSDictionary *)tree {
    self.tree = [tree mutableCopy];
    NSData *data = [NSJSONSerialization dataWithJSONObject:tree options:0 error:nil];
    if (data) {
        [[NSUserDefaults standardUserDefaults] setObject:data forKey:@"LCAutoClickTree"];
        [[NSUserDefaults standardUserDefaults] synchronize];
    }
    NSMutableDictionary *store = [LCAutoClickCanvasPanel planStore];
    NSString *active = store[@"active"];
    for (NSMutableDictionary *p in store[@"plans"]) {
        if ([p[@"id"] isEqualToString:active]) { p[@"tree"] = tree; break; }
    }
    [LCAutoClickCanvasPanel savePlanStore:store];
}

- (NSMutableDictionary *)nodeById:(NSString *)nid {
    if (!nid.length) return nil;
    if (!self.tree) self.tree = [self loadTree];
    for (NSMutableDictionary *n in self.tree[@"nodes"]) {
        if ([n[@"id"] isEqualToString:nid]) return n;
    }
    return nil;
}

- (NSString *)nextIdForNode:(NSMutableDictionary *)node {
    NSString *next = node[@"next"];
    if (next.length && ![next isEqualToString:node[@"id"]]) return next;
    NSArray *nodes = self.tree[@"nodes"];
    if (![nodes isKindOfClass:NSArray.class] || nodes.count == 0) return nil;
    NSUInteger idx = [nodes indexOfObject:node];
    if (idx != NSNotFound && idx + 1 < nodes.count) {
        NSDictionary *n = nodes[idx + 1];
        if (![n[@"type"] isEqualToString:@"start"]) return n[@"id"];
    }
    for (NSDictionary *n in nodes) {
        if (![n[@"type"] isEqualToString:@"start"] && ![n[@"id"] isEqualToString:node[@"id"]]) return n[@"id"];
    }
    if (![node[@"type"] isEqualToString:@"start"]) return node[@"id"];
    return nil;
}

- (void)scheduleNext:(NSString *)nextId after:(double)delay {
    if (nextId.length && [nextId isEqualToString:self.tree[@"root"]]) {
        self.completedRounds += 1;
        if (self.planLoop > 0 && self.completedRounds >= self.planLoop) {
            [self stop];
            [self.rootVC showPanel:[NSString stringWithFormat:@"已完成 %ld 轮，停止", (long)self.completedRounds]];
            return;
        }
    }
    if (!nextId.length) {
        [self stop];
        [self.rootVC showPanel:@"流程结束"];
        return;
    }
    self.pendingNextId = nextId;
    self.pendingAdvanceUntil = CACurrentMediaTime() + MAX(0.1, delay);
}

- (void)handleSimpleNode:(NSMutableDictionary *)node inWindow:(UIWindow *)win {
    if (!win) return;
    NSString *type = node[@"type"] ?: @"find";
    double wait = [node[@"wait"] doubleValue] ?: 1.5;
    if ([type isEqualToString:@"tap"]) {
        CGFloat px = [node[@"xpct"] doubleValue] * win.bounds.size.width;
        CGFloat py = [node[@"ypct"] doubleValue] * win.bounds.size.height;
        LCClickAtPoint(win, CGPointMake(px, py));
        [self.rootVC showPanel:[NSString stringWithFormat:@"点到了第 %ld 步", (long)[node[@"order"] integerValue]]];
    } else if ([type isEqualToString:@"wait"]) {
        [self.rootVC showPanel:[NSString stringWithFormat:@"等待 %.1fs", wait]];
    }
    wait += [node[@"linkWait"] doubleValue];   // 连线上设置的额外等待
    [self scheduleNext:[self nextIdForNode:node] after:wait];
}

// 全局关键词三大分类：战斗 / 不点 / 必点
static NSString *LCGlobalKey(void) { return @"LCAutoClickGlobalWords"; }
static NSArray *LCGlobalWords(NSString *cat) {
    NSDictionary *d = [[NSUserDefaults standardUserDefaults] dictionaryForKey:LCGlobalKey()];
    NSArray *a = d[cat];
    return [a isKindOfClass:NSArray.class] ? a : @[];
}
// 全局词匹配（严格）：避免短词命中长句 / 单词内部
static BOOL LCGlobalWordMatches(NSString *word, NSString *nText) {
    NSString *n = LCAutoClickNormalize(word);
    if (!n.length || !nText.length) return NO;
    if ([nText isEqualToString:n]) return YES;
    if (n.length <= 3) return NO;                          // 短词只认完全相等，防止 OK 命中 DOKKAN
    if ([nText hasPrefix:n] && nText.length <= n.length + 2) return YES;
    if (nText.length <= n.length + 4 && [nText containsString:n]) return YES;  // 长句一律不命中
    return NO;
}

static BOOL LCGlobalTextHit(NSString *cat, NSString *normalizedText) {
    if (normalizedText.length == 0) return NO;
    for (NSString *w in LCGlobalWords(cat)) {
        if (LCGlobalWordMatches(w, normalizedText)) return YES;
    }
    return NO;
}

// 必点词顺序：返回该词在列表中的序号（0 最高优先），未命中返回 -1
static NSInteger LCGlobalWordRank(NSString *cat, NSString *normalizedText) {
    if (normalizedText.length == 0) return -1;
    NSArray *list = LCGlobalWords(cat);
    for (NSInteger i = 0; i < (NSInteger)list.count; i++) {
        if (LCGlobalWordMatches(list[i], normalizedText)) return i;
    }
    return -1;
}

static CGRect LCRegionROI(NSString *region) {
    if ([region isEqualToString:@"top"]) return CGRectMake(0, 0.52, 1, 0.44);
    if ([region isEqualToString:@"middle"]) return CGRectMake(0, 0.28, 1, 0.44);
    if ([region isEqualToString:@"bottom"]) return CGRectMake(0, 0.03, 1, 0.43);
    return CGRectMake(0, 0.03, 1, 0.94);
}

- (BOOL)isBattleText:(NSString *)text {
    if (!text.length) return NO;
    if (LCGlobalTextHit(@"battle", LCAutoClickNormalize(text))) return YES;
    NSString *u = [text uppercaseString];
    // only strong in-battle markers; pre-battle ENEMY page has FRIEND/ITEM/超必殺 but no TURN
    if ([u containsString:@"ENEMY"] && [u containsString:@"SKILL"]) return YES;
    if ([u containsString:@"TURN"]) return YES;
    if ([u containsString:@"NEXT CHARACTER"]) return YES;
    if ([u containsString:@"DAMAGES"]) return YES;
    if ([u containsString:@"K.O."]) return YES;
    if ([u containsString:@"MENU"] && [u containsString:@"DOKKAN"]) return YES;
    if ([u containsString:@"MENU"] && [u containsString:@"HP"]) return YES;
    return NO;
}

- (BOOL)isNonBattleText:(NSString *)text {
    if (!text.length) return NO;
    if ([text containsString:@"出發"] || [text containsString:@"故事"] || [text containsString:@"獎勵"] || [text containsString:@"培育"] || [text containsString:@"挑戰"]) return YES;
    if ([text containsString:@"主頁"] || [text containsString:@"隊伍"] || [text containsString:@"召喚"] || [text containsString:@"商店"] || [text containsString:@"交換所"]) return YES;
    if ([text containsString:@"ENEMY LV"] || [text containsString:@"ENEMY Lv"]) return YES;
    if ([text containsString:@"GO TO"] && [text containsString:@"NEXT LEVEL"]) return YES;
    return NO;
}

- (void)checkBattleImage:(UIImage *)image window:(UIWindow *)win {
    NSArray *texts = [self recognizeAllTexts:image];
    NSString *all = [texts componentsJoinedByString:@" | "];
    NSString *upper = [all uppercaseString];
    BOOL resultScreen = [upper containsString:@"CONGRATULATIONS"] || [all containsString:@"過關時間"] || [all containsString:@"过关时间"];
    BOOL battle = [self isBattleText:all] && !resultScreen;
    BOOL nonBattle = [self isNonBattleText:all];
    dispatch_async(dispatch_get_main_queue(), ^{
        self.busy = NO;
        if (battle) {
            self.battleMissCount = 0;
            self.lastBattleCheck = CACurrentMediaTime();
            [self.rootVC.ball setBattle:YES];
            LCAutoClickLog(@"battle still active");
        } else if (resultScreen || nonBattle) {
            self.battleMode = NO;
            self.battleMissCount = 0;
            [self.rootVC.ball setBattle:NO];
            [self.rootVC showPanel:@"继续"];
            LCAutoClickLog(@"battle ended by result/nonbattle");
        } else {
            self.battleMissCount += 1;
            self.lastBattleCheck = CACurrentMediaTime();
            LCAutoClickLog(@"battle uncertain %ld", (long)self.battleMissCount);
            if (self.battleMissCount >= 4) {
                self.battleMode = NO;
                self.battleMissCount = 0;
                [self.rootVC.ball setBattle:NO];
                [self.rootVC showPanel:@"继续"];
                LCAutoClickLog(@"battle ended by timeout");
            }
        }
    });
}

// 颜色识别：在 ROI 内找与目标色相近的像素簇，取最大簇中心点击
- (void)processColorNode:(NSMutableDictionary *)node image:(UIImage *)image window:(UIWindow *)win {
    NSString *hex = node[@"colorHex"] ?: @"#FF0000";
    hex = [hex stringByReplacingOccurrencesOfString:@"#" withString:@""];
    unsigned int rgb = 0;
    if (hex.length >= 6) { NSScanner *sc = [NSScanner scannerWithString:hex]; [sc scanHexInt:&rgb]; }
    CGFloat tr = ((rgb >> 16) & 0xFF) / 255.0;
    CGFloat tg = ((rgb >> 8) & 0xFF) / 255.0;
    CGFloat tb = (rgb & 0xFF) / 255.0;
    CGFloat tol = MAX(0, MIN(100, [node[@"colorTolerance"] integerValue] ?: 25)) / 100.0;
    NSString *region = node[@"region"] ?: @"full";
    CGRect roi = LCRegionROI(region);

    CGImageRef cg = image.CGImage;
    if (!cg) { dispatch_async(dispatch_get_main_queue(), ^{ self.busy = NO; }); return; }
    size_t w = CGImageGetWidth(cg), h = CGImageGetHeight(cg);
    // 降采样到 ~80 宽做快速扫描
    size_t sw = MIN((size_t)80, w), sh = MAX((size_t)1, h * sw / MAX((size_t)1, w));
    unsigned char *buf = calloc(sw * sh * 4, 1);
    if (!buf) { dispatch_async(dispatch_get_main_queue(), ^{ self.busy = NO; }); return; }
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(buf, sw, sh, 8, sw * 4, cs, kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(ctx, CGRectMake(0, 0, sw, sh), cg);
    CGContextRelease(ctx); CGColorSpaceRelease(cs);

    // ROI 转像素范围（Vision 坐标 y 向上，位图 y 向下）
    size_t x0 = (size_t)(roi.origin.x * sw), x1 = (size_t)((roi.origin.x + roi.size.width) * sw);
    size_t yTop = (size_t)((1.0 - roi.origin.y - roi.size.height) * sh), yBot = (size_t)((1.0 - roi.origin.y) * sh);
    x1 = MIN(x1, sw); yBot = MIN(yBot, sh);
    double sx = 0, sy = 0; long cnt = 0;
    for (size_t y = yTop; y < yBot; y++) {
        for (size_t x = x0; x < x1; x++) {
            size_t i = (y * sw + x) * 4;
            CGFloat pr = buf[i] / 255.0, pg = buf[i+1] / 255.0, pb = buf[i+2] / 255.0;
            if (fabs(pr - tr) <= tol && fabs(pg - tg) <= tol && fabs(pb - tb) <= tol) {
                sx += x; sy += y; cnt++;
            }
        }
    }
    free(buf);
    dispatch_async(dispatch_get_main_queue(), ^{
        self.busy = NO;
        if (cnt < (long)(sw * sh * 0.001)) {
            LCAutoClickLog(@"color no match %@ region=%@ pixels=%ld", node[@"colorHex"], region, cnt);
            return;
        }
        CGFloat px = (sx / cnt) / sw * image.size.width;
        CGFloat py = (sy / cnt) / sh * image.size.height;
        CGFloat scaleX = image.size.width / MAX(1.0, win.bounds.size.width);
        CGFloat scaleY = image.size.height / MAX(1.0, win.bounds.size.height);
        CGPoint p = CGPointMake(px / scaleX, py / scaleY);
        BOOL sameNode = [self.lastClickedNodeId isEqualToString:node[@"id"]] && (CACurrentMediaTime() - self.lastClickedTime < 2.0);
        BOOL clicked = YES;
        if (!sameNode) {
            clicked = LCClickAtPoint(win, p);
            self.lastClickedNodeId = node[@"id"];
            self.lastClickedTime = CACurrentMediaTime();
        }
        if (clicked) [self.rootVC.ball burstSuperSaiyan];
        LCAutoClickLog(@"color hit %@ at %.0f,%.0f pixels=%ld", node[@"colorHex"], p.x, p.y, cnt);
        double wait = ([node[@"wait"] doubleValue] ?: 1.5) + [node[@"linkWait"] doubleValue];
        [self scheduleNext:[self nextIdForNode:node] after:wait];
    });
}

- (void)processFindNode:(NSMutableDictionary *)node image:(UIImage *)image window:(UIWindow *)win {
    @autoreleasepool {
    NSInteger currentOrder = [node[@"order"] integerValue];
    NSArray *allNodes = self.tree[@"nodes"];
    NSMutableArray *cands = [NSMutableArray array];
    NSMutableArray *words = [NSMutableArray array];
    for (NSMutableDictionary *n in allNodes) {
        if (![n[@"type"] isEqualToString:@"find"]) continue;
        [cands addObject:n];
        NSArray *al = n[@"aliases"];
        if ([al isKindOfClass:NSArray.class]) [words addObjectsFromArray:al];
    }
    if (cands.count == 0) { dispatch_async(dispatch_get_main_queue(), ^{ self.busy = NO; }); return; }

    VNRecognizeTextRequest *request = [[VNRecognizeTextRequest alloc] init];
    self.scanCount += 1;
    request.recognitionLevel = VNRequestTextRecognitionLevelAccurate;   // 精确优先
    request.usesLanguageCorrection = YES;
    request.regionOfInterest = CGRectMake(0, 0.02, 1, 0.96);
    request.minimumTextHeight = 0.004;
    request.recognitionLanguages = @[@"zh-Hant", @"zh-Hans", @"ja-JP", @"en-US"];
    request.customWords = words;
    if (@available(iOS 16.0, *)) request.automaticallyDetectsLanguage = YES;
    NSError *err = nil;
    VNImageRequestHandler *handler = [[VNImageRequestHandler alloc] initWithCGImage:image.CGImage orientation:kCGImagePropertyOrientationUp options:@{}];
    [handler performRequests:@[request] error:&err];
    if (err) {
        LCAutoClickLog(@"tree Vision error: %@", err.localizedDescription);
        dispatch_async(dispatch_get_main_queue(), ^{ self.busy = NO; });
        return;
    }

    NSMutableArray *seenAll = [NSMutableArray array];
    for (VNRecognizedTextObservation *o in request.results) {
        NSArray *tc = [o topCandidates:1];
        if (tc.count) [seenAll addObject:((VNRecognizedText *)tc.firstObject).string];
    }
    NSString *allText = [seenAll componentsJoinedByString:@" | "];
    if (seenAll.count == 0) {
        LCAutoClickLog(@"ocr empty: image=%.0fx%.0f scale=%.2f", image.size.width, image.size.height, image.scale);
    }
    if ([self isBattleText:allText]) {
        self.battleMode = YES;
        self.battleMissCount = 0;
        self.lastBattleCheck = CACurrentMediaTime();
        dispatch_async(dispatch_get_main_queue(), ^{
            self.busy = NO;
            [self.rootVC.ball setBattle:YES];
            [self.rootVC showPanel:@"战斗中"];
            LCAutoClickLog(@"battle detected, pause clicking");
        });
        return;
    }
    CGFloat imgW = image.size.width, imgH = image.size.height;
    CGFloat sx = imgW / MAX(1.0, win.bounds.size.width);
    CGFloat sy = imgH / MAX(1.0, win.bounds.size.height);
    NSMutableDictionary *bestNode = nil;
    NSMutableDictionary *best = nil;
    NSMutableDictionary *bestMust = nil;
    NSInteger bestMustRank = NSIntegerMax;
    NSInteger bestOrder = -1;
    double bestScore = -1;

    for (VNRecognizedTextObservation *obs in request.results) {
        NSArray<VNRecognizedText *> *tops = [obs topCandidates:3];
        if (tops.count == 0) continue;
        CGRect box = obs.boundingBox;
        CGFloat w = box.size.width * imgW, h = box.size.height * imgH;
        if (h < imgH * 0.012 || w > imgW * 0.80) continue;
        CGFloat cx = (box.origin.x + box.size.width / 2.0) * imgW;
        CGFloat cy = (1.0 - box.origin.y - box.size.height / 2.0) * imgH;
        CGRect r = CGRectMake(cx - w/2, cy - h/2, w, h);
        if (self.rootVC.ball) {
            CGRect br = self.rootVC.ball.frame;
            CGRect bi = CGRectMake(br.origin.x*sx, br.origin.y*sy, br.size.width*sx, br.size.height*sy);
            if (CGRectIntersectsRect(CGRectInset(r,-2,-2), bi)) continue;
        }
        if (self.rootVC.panel.alpha > 0.05) {
            CGRect pr = self.rootVC.panel.frame;
            CGRect pi = CGRectMake(pr.origin.x*sx, pr.origin.y*sy, pr.size.width*sx, pr.size.height*sy);
            if (CGRectIntersectsRect(CGRectInset(r,-2,-2), pi)) continue;
        }
        for (VNRecognizedText *candText in tops) {
            if (candText.confidence < 0.15) continue;
            NSString *nText = LCAutoClickNormalize(candText.string);
            if (!nText.length) continue;
            // 不点：命中这些词一律跳过，防误触（优先级最高）
            if (LCGlobalTextHit(@"noclk", nText)) {
                LCAutoClickLog(@"global noclk skip: %@", candText.string);
                continue;
            }
            NSInteger mustRank = LCGlobalWordRank(@"must", nText);
            if (mustRank >= 0) {
                if (mustRank < bestMustRank) {
                    bestMustRank = mustRank;
                    bestMust = [@{@"x": @(cx), @"y": @(cy), @"text": candText.string ?: @"", @"rank": @(mustRank)} mutableCopy];
                }
            }
            for (NSMutableDictionary *candNode in cands) {
                NSString *region = candNode[@"region"] ?: @"full";
                CGRect rr = LCRegionROI(region);
                CGPoint center = CGPointMake(box.origin.x + box.size.width/2.0, box.origin.y + box.size.height/2.0);
                BOOL inRegion = CGRectContainsPoint(rr, center);
                NSArray *aliases = candNode[@"aliases"];
                if (![aliases isKindOfClass:NSArray.class] || aliases.count == 0) aliases = @[candNode[@"title"] ?: @""];
                BOOL contains = [candNode[@"match"] isEqualToString:@"contains"];
                BOOL hit = NO;
                for (NSString *a in aliases) {
                    NSString *nA = LCAutoClickNormalize(a);
                    if (!nA.length) continue;
                    if ([nText isEqualToString:nA]) { hit = YES; break; }
                    if (nA.length >= 3 && nText.length <= nA.length + 2 && [nText hasPrefix:nA]) { hit = YES; break; }
                    if (contains && nA.length >= 3 && nText.length <= nA.length + 3 && [nText containsString:nA]) { hit = YES; break; }
                }
                if (!hit) continue;
                NSInteger order = [candNode[@"order"] integerValue];
                double area = w * h;
                // 必点：无视 order、区域、节点归属，最高优先级直接点
                double mustBoost = (mustRank >= 0) ? (1.0e12 - mustRank * 1.0e10) : 0.0;
                double score = mustBoost + order * 1000000.0 + (inRegion ? 500000.0 : 0.0) + area;
                if (score > bestScore) {
                    bestScore = score;
                    bestOrder = order;
                    bestNode = candNode;
                    best = [@{@"x": @(cx), @"y": @(cy), @"text": candText.string ?: @""} mutableCopy];
                }
            }
        }
    }

    dispatch_async(dispatch_get_main_queue(), ^{
        self.busy = NO;
        if (bestMust) {
            // 必点词不属于任何节点：直接点它，不改变流程节点
            CGPoint p = CGPointMake([bestMust[@"x"] doubleValue] / sx, [bestMust[@"y"] doubleValue] / sy);
            BOOL ok = LCClickAtPoint(win, p);
            [self.rootVC.ball burstSuperSaiyan];
            NSNumber *rk = bestMust[@"rank"] ?: @(0);
            self.pendingAdvanceUntil = CACurrentMediaTime() + 1.5;   // 点完后等，跟节点同一节拍
            [self.rootVC showPanel:[NSString stringWithFormat:@"必点 %ld %@", (long)([rk integerValue] + 1), bestMust[@"text"] ?: @""]];
            LCAutoClickLog(@"global must click rank=%ld %@ ok=%d", (long)([rk integerValue] + 1), bestMust[@"text"], ok);
            return;
        }
        if (bestNode && best) {
            self.currentNodeId = bestNode[@"id"];
            self.nodeRetryCount = 0;
            CGPoint p;
            if ([bestNode[@"action"] isEqualToString:@"fixed"] || [bestNode[@"type"] isEqualToString:@"tap"]) {
                p = CGPointMake([bestNode[@"xpct"] doubleValue] * win.bounds.size.width,
                                [bestNode[@"ypct"] doubleValue] * win.bounds.size.height);
            } else if ([bestNode[@"action"] isEqualToString:@"wait"]) {
                p = CGPointMake(win.bounds.size.width / 2, win.bounds.size.height / 2);
            } else {
                p = CGPointMake([best[@"x"] doubleValue] / sx, [best[@"y"] doubleValue] / sy);
            }
            BOOL clicked = YES;
            BOOL sameNode = [self.lastClickedNodeId isEqualToString:bestNode[@"id"]] && (CACurrentMediaTime() - self.lastClickedTime < 2.0);
            if (![bestNode[@"action"] isEqualToString:@"wait"] && !sameNode) {
                clicked = LCClickAtPoint(win, p);
                self.lastClickedNodeId = bestNode[@"id"];
                self.lastClickedTime = CACurrentMediaTime();
            }
            if (clicked) {
                [self.rootVC.ball burstSuperSaiyan];
                if ([bestNode[@"order"] integerValue] > currentOrder) {
                    [self.rootVC showPanel:[NSString stringWithFormat:@"跳过 → %ld %@", (long)[bestNode[@"order"] integerValue], bestNode[@"title"] ?: @""]];
                } else {
                    [self.rootVC showPanel:[NSString stringWithFormat:@"命中 %ld %@", (long)[bestNode[@"order"] integerValue], bestNode[@"title"] ?: @""]];
                }
            } else [self.rootVC showPanel:@"命中·点不动"];
            self.scanBackoff = 0.5;
            self.nextScanAt = CACurrentMediaTime() + 0.5;
            double wait = ([bestNode[@"wait"] doubleValue] ?: 1.5) + [bestNode[@"linkWait"] doubleValue];
            [self scheduleNext:[self nextIdForNode:bestNode] after:wait];
            LCAutoClickLog(@"tree skip->step%ld %@ hit %@", (long)[bestNode[@"order"] integerValue], bestNode[@"title"], best[@"text"]);
        } else {
            NSMutableArray *seen = [NSMutableArray array];
            for (VNRecognizedTextObservation *o in request.results) {
                NSArray *tc = [o topCandidates:1];
                if (tc.count) [seen addObject:((VNRecognizedText *)tc.firstObject).string];
            }
            self.scanBackoff = MIN(0.9, MAX(0.35, self.scanBackoff * 1.35));
            self.nextScanAt = CACurrentMediaTime() + self.scanBackoff;
            LCAutoClickLog(@"tree no match order=%ld need=%@ region=%@ seen=%@", (long)currentOrder, node[@"title"], node[@"region"] ?: @"full", [seen componentsJoinedByString:@" | "]);
            NSInteger retryMax = [node[@"retry"] integerValue];
            self.nodeRetryCount += 1;
            NSString *fail = node[@"failNext"];
            if (fail.length && retryMax > 0 && self.nodeRetryCount > retryMax) {   // retry<=0 视为无限，永不跳备用
                self.nodeRetryCount = 0;
                self.currentNodeId = fail;
                [self.rootVC showPanel:[NSString stringWithFormat:@"备用 %@", node[@"title"] ?: @""]];
            } else {
                CFTimeInterval now = CACurrentMediaTime();
                if (now - self.lastNoMatchPanelTime > 3.0) {
                    self.lastNoMatchPanelTime = now;
                    [self.rootVC showPanel:@"寻找中"];
                }
            }
        }
    });
    self.lastImage = nil;   // 识别完立刻释放截图，压内存
    }

}

- (void)testNode:(NSString *)nodeId {
    NSMutableDictionary *node = nodeId.length ? [self nodeById:nodeId] : nil;
    UIWindow *win = [self targetWindow];
    if (!win) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        BOOL canvasHidden = self.canvasPanel.hidden;
        self.canvasPanel.hidden = YES;
        UIImage *image = [self captureWindow:win];
        self.canvasPanel.hidden = canvasHidden;
        if (!image) return;
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            NSArray *texts = [self recognizeAllTexts:image];
            dispatch_async(dispatch_get_main_queue(), ^{
                NSString *all = [texts componentsJoinedByString:@" | "];
                if (all.length > 120) all = [[all substringToIndex:120] stringByAppendingString:@"…"];
                if (!all.length) all = @"什么也没看到";
                [self.rootVC.view bringSubviewToFront:self.rootVC.panel];
                [self.rootVC showPanel:[NSString stringWithFormat:@"%@ 看到：%@", node ? (node[@"title"] ?: @"节点") : @"全屏", all]];
            });
        });
    });
}

- (NSArray<NSString *> *)recognizeAllTexts:(UIImage *)image {
    VNRecognizeTextRequest *request = [[VNRecognizeTextRequest alloc] init];
    request.recognitionLevel = VNRequestTextRecognitionLevelAccurate;
    request.usesLanguageCorrection = NO;
    request.regionOfInterest = CGRectMake(0, 0.04, 1.0, 0.92);
    request.recognitionLanguages = @[@"zh-Hant", @"zh-Hans", @"ja-JP", @"en-US"];
    NSError *error = nil;
    VNImageRequestHandler *handler = [[VNImageRequestHandler alloc] initWithCGImage:image.CGImage orientation:kCGImagePropertyOrientationUp options:@{}];
    [handler performRequests:@[request] error:&error];
    if (error) { LCAutoClickLog(@"test Vision error: %@", error); return @[]; }
    NSMutableArray *out = [NSMutableArray array];
    for (VNRecognizedTextObservation *obs in request.results) {
        NSArray *tops = [obs topCandidates:1];
        if (tops.count) [out addObject:((VNRecognizedText *)tops.firstObject).string];
    }
    return out;
}

- (void)testRecognition {
    if (self.busy) return;
    UIWindow *win = [self targetWindow];
    if (!win) { [self.rootVC showPanel:@"没有找到 App 窗口"]; return; }
    self.busy = YES;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIImage *img = [self captureWindow:win];
        if (!img) {
            self.busy = NO;
            [self.rootVC showPanel:@"截图失败"];
            return;
        }
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            NSArray *texts = [self recognizeAllTexts:img];
            dispatch_async(dispatch_get_main_queue(), ^{
                self.busy = NO;
                NSString *all = [texts componentsJoinedByString:@" | "];
                if (all.length > 120) all = [[all substringToIndex:120] stringByAppendingString:@"…"];
                if (all.length == 0) all = @"（什么也没看到）";
                LCAutoClickLog(@"test capture %.0fx%.0f texts=%@", img.size.width, img.size.height, all);
                [self.rootVC showPanel:[NSString stringWithFormat:@"看到：%@", all]];
            });
        });
    });
}

- (void)recognizeImage:(UIImage *)image inWindow:(UIWindow *)window {
    NSString *target = [self target];
    CGRect roi = CGRectMake(0, 0.04, 1.0, 0.92);

    VNRecognizeTextRequest *request = [[VNRecognizeTextRequest alloc] init];
    request.recognitionLevel = VNRequestTextRecognitionLevelAccurate;
    request.usesLanguageCorrection = YES;
    request.regionOfInterest = roi;
    request.minimumTextHeight = 0.004;
    request.recognitionLanguages = @[@"zh-Hant", @"zh-Hans", @"ja-JP", @"en-US"];
    request.customWords = @[target];
    if (@available(iOS 16.0, *)) request.automaticallyDetectsLanguage = YES;

    NSError *error = nil;
    VNImageRequestHandler *handler = [[VNImageRequestHandler alloc] initWithCGImage:image.CGImage orientation:kCGImagePropertyOrientationUp options:@{}];
    [handler performRequests:@[request] error:&error];
    if (error) {
        LCAutoClickLog(@"Vision error: %@", error.localizedDescription);
        self.busy = NO;
        return;
    }

    NSMutableArray *candidates = [NSMutableArray new];
    CGFloat confThreshold = LCAutoClickFloat(@"LCAutoClickConfidence", 0.50);
    CGFloat imgW = image.size.width;
    CGFloat imgH = image.size.height;

    for (VNRecognizedTextObservation *obs in request.results) {
        NSArray<VNRecognizedText *> *tops = [obs topCandidates:1];
        if (tops.count == 0) continue;
        VNRecognizedText *cand = tops.firstObject;
        NSString *trim = LCAutoClickTrim(cand.string);
        if (trim.length == 0) continue;
        NSString *nText = LCAutoClickNormalize(trim);
        NSString *nTarget = LCAutoClickNormalize(target);
        BOOL matches = [nText isEqualToString:nTarget];
        if (!matches && nTarget.length >= 3 && nText.length <= nTarget.length + 3) matches = [nText containsString:nTarget];
        if (!matches && nTarget.length >= 3 && nText.length >= 3 && nTarget.length <= nText.length + 3) matches = [nTarget containsString:nText];
        if (!matches && [nTarget isEqualToString:@"2"]) {
            matches = [nText isEqualToString:@"②"] || [nText isEqualToString:@"２"];
        }
        if (!matches) continue;
        if (cand.confidence < confThreshold) continue;

        CGRect box = obs.boundingBox;
        CGFloat h = box.size.height * imgH;
        CGFloat w = box.size.width * imgW;
        if (h < imgH * 0.03 || w > imgW * 0.60) continue;

        CGFloat cx = (box.origin.x + box.size.width / 2.0) * imgW;
        CGFloat cy = (1.0 - box.origin.y - box.size.height / 2.0) * imgH;
        CGRect boxImg = CGRectMake(cx - w/2, cy - h/2, w, h);
        CGFloat sx = imgW / MAX(1.0, window.bounds.size.width);
        CGFloat sy = imgH / MAX(1.0, window.bounds.size.height);
        if (self.rootVC.ball) {
            CGRect br = self.rootVC.ball.frame;
            CGRect brImg = CGRectMake(br.origin.x*sx, br.origin.y*sy, br.size.width*sx, br.size.height*sy);
            if (CGRectIntersectsRect(CGRectInset(boxImg, -2, -2), brImg)) continue;
        }
        if (self.rootVC.panel.alpha > 0.05) {
            CGRect pr = self.rootVC.panel.frame;
            CGRect prImg = CGRectMake(pr.origin.x*sx, pr.origin.y*sy, pr.size.width*sx, pr.size.height*sy);
            if (CGRectIntersectsRect(CGRectInset(boxImg, -2, -2), prImg)) continue;
        }
        if (self.rootVC.configPanel) {
            CGRect cr = self.rootVC.configPanel.frame;
            CGRect crImg = CGRectMake(cr.origin.x*sx, cr.origin.y*sy, cr.size.width*sx, cr.size.height*sy);
            if (CGRectIntersectsRect(CGRectInset(boxImg, -2, -2), crImg)) continue;
        }
        [candidates addObject:@{
            @"text": trim,
            @"confidence": @(cand.confidence),
            @"x": @(cx),
            @"y": @(cy),
            @"w": @(w),
            @"h": @(h)
        }];
    }

    if (candidates.count == 0) {
        NSMutableArray *seen = [NSMutableArray array];
        for (VNRecognizedTextObservation *o in request.results) {
            NSArray *tc = [o topCandidates:1];
            if (tc.count) [seen addObject:((VNRecognizedText *)tc.firstObject).string];
        }
        NSString *all = [seen componentsJoinedByString:@" | "];
        self.lastSeen = all;
        NSString *msg = [NSString stringWithFormat:@"OCR: no %@ (conf>=%.2f) saw=%@", target, confThreshold, all.length > 120 ? [all substringToIndex:120] : all];
        LCAutoClickLog(@"%@", msg);
        dispatch_async(dispatch_get_main_queue(), ^{
            CFTimeInterval now = CACurrentMediaTime();
            if (now - self.lastNoMatchPanelTime > 3.0) {
                self.lastNoMatchPanelTime = now;
                [self.rootVC showPanel:[NSString stringWithFormat:@"还没找到：%@", target]];
            }
            self.busy = NO;
        });
        return;
    }

    NSArray *sorted = [candidates sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        double aa = [a[@"w"] doubleValue] * [a[@"h"] doubleValue];
        double bb = [b[@"w"] doubleValue] * [b[@"h"] doubleValue];
        if (aa == bb) return [b[@"confidence"] compare:a[@"confidence"]];
        return (aa > bb) ? NSOrderedAscending : NSOrderedDescending;
    }];
    NSDictionary *best = sorted.firstObject;
    CGFloat x = [best[@"x"] doubleValue];
    CGFloat y = [best[@"y"] doubleValue];
    NSString *text = best[@"text"];
    self.lastOCR = text;

    dispatch_async(dispatch_get_main_queue(), ^{
        CFTimeInterval now = CACurrentMediaTime();
        CGFloat wait = [self stepDelay];
        self.lastTarget = text;
        self.lastClickTime = now;
        self.hitCount += 1;
        self.pendingAdvanceUntil = now + wait;
        BOOL clickOK = LCClickAtPoint(window, CGPointMake(x, y));
        NSArray *st = [self steps];
        NSInteger nextIdx = (self.currentStepIndex + 1) % (NSInteger)st.count;
        LCAutoClickLog(@"step %ld clicked %@ -> next %@", (long)(self.currentStepIndex+1), text, st[nextIdx]);
        if (clickOK) {
            [self.rootVC showPanel:[NSString stringWithFormat:@"点到了：%@", text]];
        } else {
            [self.rootVC showPanel:@"找到了，但点不动"];
        }
        self.busy = NO;
    });
}

@end

#pragma mark - Window

@implementation LCAutoClickWindow

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (hit == self || hit == self.rootViewController.view) return nil;
    return hit;
}

@end

#pragma mark - Constructor

__attribute__((constructor)) static void LCAutoClickConstructor(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        LCAutoClickLog(@"constructor");
        [LCAutoClickOverlay shared];
    });
}