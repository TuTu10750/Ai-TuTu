//
//  BHVLocPanel.m — 076ALBUMCITY20 虚拟定位面板定版重铸
//
//  规格来源（TanTa bluedhush-exchange/reference/exp20-panel/，全部实读）：
//    · exp20-panel-calm.svg        面板全景：宽 332、圆角 38、周围全透明
//    · exp20-panel-ripple.svg      水波纹：纯白高光 + 淡灰影，无蓝
//    · exp20-panel-entrance.svg    呼出中途态：clipPath inset(0 8% 22% 8% round 52px)、translateY(-44) scale(.99,1.03)
//    · exp20-detail-switch.svg     开关：54x32 轨道 + 26x26 蓝色水滴旋钮
//    · exp20-detail-confirm.svg    确认键：透明玻璃胶囊、蓝字、扫光
//    · exp20-detail-top.svg        标题左对齐 + 搜索/关闭圆钮(34) + 分段胶囊
//    · exp20-detail-map-info.svg   地图高 140 圆角 26 不透明 + 红钉 + 信息行 + 收藏星(34)
//    · exp20-detail-edge.svg       边缘：红/蓝色散边 + 白内高光，圆角 38
//    · exp20-detail-bar.svg        顶部文字：居中无底色，绿点 + 两行
//    · exp20-panel.html            水面算法与全部尺寸/色值（下面常量逐条对应）
//
//  水面算法（html 第 94–113 行逐行对应）：
//    GW=166 GH=190 双缓冲; v = ((L+R+U+D)/2 - cur[i]) * 0.985
//    shade = (prevL-prevR)*1.5 + (prevU-prevD)*2.1
//    shade>0 → 白 alpha=min(165, shade*125) ; else → 灰(120) alpha=min(52, -shade*46)
//    disturb: prev[..] += strength * cos(d/radius * PI/2)
//    停: maxA<=0.012 且无 drops
//
#import <objc/message.h>
#import <objc/runtime.h> // EXP82 主页按钮 hook
#import <MapKit/MapKit.h>
#import <CoreLocation/CoreLocation.h>
#import <QuartzCore/QuartzCore.h>
#import "BHVLocPanel.h"
#import "BHVirtualLocation.h"
#import "BHTarget.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
extern BOOL BHSwitchEnabled(NSString *key);
extern void BHSetSwitch(NSString *key, BOOL on);

static NSString *const kLatKey  = @"BHVLocLat";
static NSString *const kLngKey  = @"BHVLocLng";
static NSString *const kAltKey  = @"BHVLocAlt";
static NSString *const kAltSim  = @"BHVLocAltSim";
static NSString *const kHistKey = @"BHVLocHistory";
static NSString *const kFavKey  = @"BHVLocFavorites";

#pragma mark - 数据存取

BOOL BHVLocHasTarget(void) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if (![d objectForKey:kLatKey] || ![d objectForKey:kLngKey]) return NO;
    double lat = [d doubleForKey:kLatKey], lng = [d doubleForKey:kLngKey];
    if (fabs(lat) > 90.0 || fabs(lng) > 180.0) return NO;
    if (fabs(lat) < 0.000001 && fabs(lng) < 0.000001) return NO;
    return YES;
}
void BHVLocGetTarget(double *lat, double *lng) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if (lat) *lat = [d doubleForKey:kLatKey];
    if (lng) *lng = [d doubleForKey:kLngKey];
}
void BHVLocSetTarget(double lat, double lng) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setDouble:lat forKey:kLatKey];
    [d setDouble:lng forKey:kLngKey];
    [d synchronize];
    BHLog(@"[BHVLoc] target set lat=%.6f lng=%.6f", lat, lng);
}
void BHVLocClearTarget(void) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d removeObjectForKey:kLatKey];
    [d removeObjectForKey:kLngKey];
    [d synchronize];
    BHLog(@"[BHVLoc] target cleared");
}
NSString *BHVLocTargetText(void) {
    if (!BHVLocHasTarget()) return @"未设点";
    double lat = 0, lng = 0;
    BHVLocGetTarget(&lat, &lng);
    return [NSString stringWithFormat:@"%.5f, %.5f", lat, lng];
}
double BHVLocAltitude(void) { return [[NSUserDefaults standardUserDefaults] doubleForKey:kAltKey]; }
void BHVLocSetAltitude(double alt) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setDouble:alt forKey:kAltKey];
    [d synchronize];
}
BOOL BHVLocAltitudeSim(void) { return [[NSUserDefaults standardUserDefaults] boolForKey:kAltSim]; }
void BHVLocSetAltitudeSim(BOOL on) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setBool:on forKey:kAltSim];
    [d synchronize];
}

#pragma mark - 历史 / 收藏

static NSMutableArray<NSDictionary *> *bhv_list(NSString *key) {
    NSArray *a = [[NSUserDefaults standardUserDefaults] arrayForKey:key];
    return a ? [a mutableCopy] : [NSMutableArray array];
}
static void bhv_save(NSString *key, NSArray *arr) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setObject:(arr ?: @[]) forKey:key];
    [d synchronize];
}
static void bhv_add(NSString *key, double lat, double lng, NSString *name, NSString *addr) {
    NSMutableArray *a = bhv_list(key);
    NSDictionary *item = @{ @"lat": @(lat), @"lng": @(lng),
                            @"name": name ?: @"", @"addr": addr ?: @"" };
    [a insertObject:item atIndex:0];
    if (a.count > 50) [a removeObjectsInRange:NSMakeRange(50, a.count - 50)];
    bhv_save(key, a);
}

#pragma mark - 环境判断

// 076ALBUMCITY77 §2.3/§2.4：**本插件自有动效不门控**。
//   真机 Arue 常开「减弱动态效果」（reduceMotion=1），前几轮把它当"预期降级"，效果全 0。
//   任务书明确：效果照做，最多缩短时长，不许关。所以这里恒返回 YES（开启），
//   而真实 reduceMotion 值仍会打进日志，便于核对环境。

static BOOL bhv_reduceMotion(void) {
    // 076ALBUMCITY77 §5：门控结果必须能证明（不许静默把水面/动效关掉）
    static BOOL logged = NO;
    BOOL r = UIAccessibilityIsReduceMotionEnabled();
    if (!logged) {
        logged = YES;
        BHLog(@"[BHVLoc] v30 reduceMotion=%d", r ? 1 : 0);
    }
    return r;
}

#pragma mark - 玻璃 / 材质（§9）

//  动态取 UIGlassEffect（编译 SDK 16.5 没有该符号，绝不硬链接）：
//    clear 优先 → regular 兜底 → UIBlurEffect material → 半透明 tint
//  M-001：玻璃在内容之下、userInteractionEnabled=NO、alpha=1、圆角加自身 layer、不加祖先 clipsToBounds。
// 076ALBUMCITY77 §4：玻璃可用性判定（先判定，再决定走哪条，不再反射挑方法）
//   判定依据（全部打日志）：宿主 Info.plist UIDesignRequiresCompatibility、主程序 SDK 版本、
//                          Reduce Transparency、Reduce Motion
//   结论：宿主 Blued 是旧 SDK 构建 → 真玻璃会被系统画成不透明填充（EXP21 真机 log 证明
//         UIGlassEffect 取到了且渲染纯白），所以**直接走降级**，不许先试再白一轮。
static BOOL gBHReduceMotion = NO;
static BOOL gBHReduceTransparency = NO;
static int  gBHSdkMajor = 0;
static NSString *gBHCompat = nil;

static void bhv_judgeEnvironment(void) {
    static BOOL done = NO;
    if (done) return;
    done = YES;
    @try {
        id c = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"UIDesignRequiresCompatibility"];
        gBHCompat = c ? [c description] : nil;
    } @catch (__unused NSException *e) {}
    // 主程序 SDK 版本：读 Info.plist 的 DTSDKName（如 iphoneos15.5 → 15），
    // 不用 dyld_get_program_sdk_version（本 SDK 头文件未导出该符号）
    @try {
        NSString *sdkName = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"DTSDKName"];
        if ([sdkName isKindOfClass:[NSString class]]) {
            NSArray *parts = [sdkName componentsSeparatedByString:@"."];
            if (parts.count >= 2) {
                // iphoneos15.5 → parts[0]="iphoneos15" → 取尾部数字
                NSString *head = parts[0];
                NSString *digits = @"";
                for (NSInteger i = (NSInteger)head.length - 1; i >= 0; i--) {
                    unichar c = [head characterAtIndex:(NSUInteger)i];
                    if (c >= '0' && c <= '9') digits = [[NSString stringWithFormat:@"%C", c] stringByAppendingString:digits];
                    else break;
                }
                gBHSdkMajor = digits.length ? [digits intValue] : 0;
            }
        }
    } @catch (__unused NSException *e) {}
    gBHReduceTransparency = UIAccessibilityIsReduceTransparencyEnabled();
    gBHReduceMotion = UIAccessibilityIsReduceMotionEnabled();
    BHLog(@"[BHVLoc] v30 judge compat=%@ sdk=%d reduceTransparency=%d reduceMotion=%d",
          gBHCompat ?: @"none", gBHSdkMajor,
          gBHReduceTransparency ? 1 : 0, gBHReduceMotion ? 1 : 0);
}

static BOOL bhv_glassSupported(void) {
    bhv_judgeEnvironment();
    // 真玻璃只在：无兼容键 且 主程序 SDK>=26 且 未开降低透明度
    return (gBHCompat == nil) && (gBHSdkMajor >= 26) && !gBHReduceTransparency;
}

static UIView *bhv_makeGlass(CGFloat radius, NSString **modeOut) {
    bhv_judgeEnvironment();
    BOOL support = bhv_glassSupported();
    Class vCls = NSClassFromString(@"UIVisualEffectView");

    // ── 路线 A：真玻璃（仅当判定支持；effectWithStyle:**1 = Clear**）
    if (support) {
        Class gCls = NSClassFromString(@"UIGlassEffect");
        if (gCls && vCls) {
            id eff = nil;
            @try { eff = ((id (*)(id, SEL, long))objc_msgSend)(gCls,
                        NSSelectorFromString(@"effectWithStyle:"), 1L); } @catch (__unused NSException *e) {}
            if (eff) {
                id v = ((id (*)(id, SEL, id))objc_msgSend)([vCls alloc],
                                                           NSSelectorFromString(@"initWithEffect:"), eff);
                if (v) {
                    UIView *vv = (UIView *)v;
                    vv.userInteractionEnabled = NO;
                    vv.alpha = 1.0;
                    vv.clipsToBounds = NO;          // §3.2：形状交给 cornerConfiguration
                    // cornerConfiguration（iOS 26 API，动态；取不到则退回 layer 圆角）
                    BOOL cfgOK = NO;
                    Class cc = NSClassFromString(@"UICornerConfiguration");
                    if (cc) {
                        SEL mk = NSSelectorFromString(@"uniformRadiusConfigurationWithRadius:");
                        if ([cc respondsToSelector:mk]) {
                            id cfg = nil;
                            @try { cfg = ((id (*)(id, SEL, double))objc_msgSend)(cc, mk, radius); }
                            @catch (__unused NSException *e) {}
                            SEL set = NSSelectorFromString(@"setCornerConfiguration:");
                            if (cfg && [vv respondsToSelector:set]) {
                                @try { ((void (*)(id, SEL, id))objc_msgSend)(vv, set, cfg); cfgOK = YES; }
                                @catch (__unused NSException *e) {}
                            }
                        }
                    }
                    if (!cfgOK) {
                        vv.layer.cornerRadius = radius;
                        vv.layer.cornerCurve = kCACornerCurveContinuous;
                    }
                    BHLog(@"[BHVLoc] v30 glass route=real effect=UIGlassEffect style=1(clear) cornerCfg=%d",
                          cfgOK ? 1 : 0);
                    if (modeOut) *modeOut = @"UIGlassEffect-clear";
                    return vv;
                }
            }
        }
        BHLog(@"[BHVLoc] v30 glass route=real-failed -> fallback");
    }

    // ── 路线 B：微透折射（076ALBUMCITY77 §2）
    //  EXP28 白板根因：SystemThickMaterialLight + 白 tint 0.55 两层叠加 → 不透明白板。
    //  EXP29：ultraThinMaterialLight 模糊层 alpha=0.62（隐约透出后面列表轮廓）
    //        + 白色渐变 0.30 / 0.10 / 0.20（bhvTintGrad）
    //        + 斜向反射带 0.28→0→0.14（bhvReflect）+ 红/蓝色散边 + 白内高光。
    //  内容可读靠白字阴影 + 局部衬底（seg 0.34 / 确认 0.42 / 地图不透明）。
    UIView *clear = [[UIView alloc] init];
    clear.frame = CGRectMake(0, 0, 332, 410);
    clear.backgroundColor = [UIColor clearColor];
    clear.layer.cornerRadius = radius;
    clear.layer.cornerCurve = kCACornerCurveContinuous;
    clear.clipsToBounds = YES;
    clear.userInteractionEnabled = NO;

    BOOL blurOK = NO;
    @try {
        Class bCls = NSClassFromString(@"UIBlurEffect");
        if (bCls) {
            UIBlurEffect *be = [bCls effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight];
            UIVisualEffectView *vv = [[UIVisualEffectView alloc] initWithEffect:be];
            vv.frame = clear.bounds;
            vv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            vv.layer.cornerRadius = radius;
            vv.layer.cornerCurve = kCACornerCurveContinuous;
            vv.clipsToBounds = YES;
            vv.userInteractionEnabled = NO;
            vv.alpha = 0.62;                      // 降薄：透出后面列表，不做奶白磨砂
            [clear addSubview:vv];
            blurOK = YES;
        }
    } @catch (NSException *e) {
        BHLog(@"[BHVLoc] v30 glass exception=%@ fallback=gradient", e.reason);
        blurOK = NO;
    }

    // 白色渐变（0.30 → 0.10 → 0.20），叠在模糊层之上
    @try {
        CAGradientLayer *tg = [CAGradientLayer layer];
        tg.frame = clear.bounds;
        tg.cornerRadius = radius;
        tg.colors = @[ (id)[[UIColor whiteColor] colorWithAlphaComponent:0.30].CGColor,
                       (id)[[UIColor whiteColor] colorWithAlphaComponent:0.10].CGColor,
                       (id)[[UIColor whiteColor] colorWithAlphaComponent:0.20].CGColor ];
        tg.locations = @[ @0.0, @0.45, @1.0 ];
        tg.startPoint = CGPointMake(0.0, 0.0);
        tg.endPoint = CGPointMake(0.75, 1.0);
        tg.name = @"bhvTintGrad";
        [clear.layer addSublayer:tg];
    } @catch (__unused NSException *e) {}

    // 斜向反射带（白 0.28 → 0 → 0.14）
    @try {
        CAGradientLayer *refl = [CAGradientLayer layer];
        refl.frame = clear.bounds;
        refl.cornerRadius = radius;
        refl.colors = @[ (id)[[UIColor whiteColor] colorWithAlphaComponent:0.28].CGColor,
                         (id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor,
                         (id)[[UIColor whiteColor] colorWithAlphaComponent:0.14].CGColor ];
        refl.locations = @[ @0.0, @0.55, @1.0 ];
        refl.startPoint = CGPointMake(0.0, 0.0);
        refl.endPoint = CGPointMake(1.0, 1.0);
        refl.name = @"bhvReflect";
        [clear.layer addSublayer:refl];
    } @catch (__unused NSException *e) {}

    if (modeOut) *modeOut = blurOK ? @"blur-ultraThin tint=0.20 alpha=0.62"
                                   : @"gradient tint=0.20 alpha=0.62";
    BHLog(@"[BHVLoc] v30 glass route=%@ blur=%@ tint=0.20 alpha=0.62 grad=0.30/0.10/0.20",
          blurOK ? @"blur-ultraThin" : @"gradient",
          blurOK ? @"ultraThin" : @"none");
    return clear;
}

//  边缘色散 + 白内高光（照 exp20-detail-edge：红 2px / 蓝 4px + 四向内高光）
static void bhv_applyEdgeFringe(UIView *v, CGFloat radius) {
    v.layer.cornerRadius = radius;
    v.layer.cornerCurve = kCACornerCurveContinuous;
    v.layer.borderWidth = 0;
    // 用两条子层模拟色散（不遮内容，userInteractionEnabled=NO）
    for (int i = 0; i < 3; i++) {
        UIView *ring = [[UIView alloc] initWithFrame:v.bounds];
        ring.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        ring.userInteractionEnabled = NO;
        ring.backgroundColor = [UIColor clearColor];
        ring.layer.cornerRadius = radius;
        ring.layer.cornerCurve = kCACornerCurveContinuous;
        if (i == 0) {
            ring.layer.borderWidth = 1.6;
            ring.layer.borderColor = [UIColor colorWithRed:1.0 green:0.43 blue:0.43 alpha:0.42].CGColor;
        } else if (i == 1) {
            ring.layer.borderWidth = 3.2;
            ring.layer.borderColor = [UIColor colorWithRed:0.43 green:0.75 blue:1.0 alpha:0.32].CGColor;
        } else {
            // EXP29：白内高光边（inset 2px 白）
            ring.layer.borderWidth = 1.2;
            ring.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.85].CGColor;
        }
        ring.tag = 9000 + i;
        [v addSubview:ring];
    }
}
UIView *BHVLocMakeGlass(CGFloat radius, NSString **modeOut){ return bhv_makeGlass(radius, modeOut); }
void BHVLocApplyEdgeFringe(UIView *v, CGFloat radius){ bhv_applyEdgeFringe(v, radius); }
static void bhv_textShadow(UILabel *l) {
    if (!l) return;
    l.layer.shadowColor = [UIColor whiteColor].CGColor;
    l.layer.shadowOpacity = 0.9;
    l.layer.shadowRadius = 6.0;
    l.layer.shadowOffset = CGSizeMake(0, 1);
}

#pragma mark - 仿真清水面（§4，CPU heightfield，逐行对应 exp20-panel.html）

#define BHW_GW 166
#define BHW_GH 190
#define BHW_MAXDROPS 48

typedef struct {
    float x, y, vx, vy, r;
    float floorY;
    int life;
    int splashed;
} BHWaterDrop;

typedef NS_ENUM(NSInteger, BHVSubKind) {
    BHVSubCoord = 0, BHVSubAlt, BHVSubHist, BHVSubFav, BHVSubSearch
};

@interface BHVWaterView : UIView
@property (nonatomic, assign) BOOL simulated;
@property (nonatomic, copy) NSString *route;
- (void)disturbAt:(CGPoint)p radius:(float)radius strength:(float)strength;
- (void)splashAt:(CGPoint)p;
- (void)rippleAt:(CGPoint)p rings:(int)rings;
- (void)startIfNeeded;
- (void)stopAll;
@end

@implementation BHVWaterView {
    float *_prev;
    float *_curr;
    BHWaterDrop _drops[BHW_MAXDROPS];
    int _dropCount;
    CADisplayLink *_link;
    unsigned long _frameCount;
    int _calm;
    NSMutableArray<CALayer *> *_dropLayers;   // 清水珠本体（html 是画水滴的，EXP21 只画了 heightfield）
    BOOL _hasContent;
}

- (instancetype)initWithFrame:(CGRect)f {
    if (self = [super initWithFrame:f]) {
        self.userInteractionEnabled = NO;      // §4：不拦截触摸
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
        self.layer.magnificationFilter = kCAFilterLinear;
        self.layer.minificationFilter = kCAFilterLinear;
        _prev = (float *)calloc(BHW_GW * BHW_GH, sizeof(float));
        _curr = (float *)calloc(BHW_GW * BHW_GH, sizeof(float));
        _dropLayers = [NSMutableArray array];
        _route = @"cpu";
        self.simulated = NO;
    }
    return self;
}

- (void)dealloc {
    if (_link) { [_link invalidate]; _link = nil; }
    if (_prev) free(_prev);
    if (_curr) free(_curr);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    // 尺寸变了要重新铺满（layer.contents 会自动拉伸，无需重算网格）
}

- (void)disturbAt:(CGPoint)p radius:(float)radius strength:(float)strength {
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    if (w < 2 || h < 2 || !_prev) return;
    int gx = (int)lround(p.x / w * BHW_GW);
    int gy = (int)lround(p.y / h * BHW_GH);
    int r = (int)radius;
    if (r < 1) r = 1;
    for (int y = -r; y <= r; y++) {
        for (int x = -r; x <= r; x++) {
            float d = sqrtf((float)(x * x + y * y));
            if (d > r) continue;
            int px = gx + x, py = gy + y;
            if (px < 1 || py < 1 || px >= BHW_GW - 1 || py >= BHW_GH - 1) continue;
            _prev[py * BHW_GW + px] += strength * cosf(d / (float)r * (float)M_PI / 2.0f);
        }
    }
    [self startIfNeeded];
}

- (void)rippleAt:(CGPoint)p rings:(int)rings {
    // 076ALBUMCITY77 §4：纯透明水波纹——白高光边 + 淡灰影边，无蓝、无水滴造型
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    if (w < 2 || h < 2) return;
    int n = rings > 0 ? rings : 3;
    if (n > 6) n = 6;
    for (int i = 0; i < n; i++) {
        CGFloat d0 = 26.0 + i * 6.0;
        CGFloat d1 = 148.0 + i * 34.0;
        CFTimeInterval dur = 0.72 + i * 0.12;
        UIView *ring = [[UIView alloc] initWithFrame:CGRectMake(p.x - d0 / 2.0, p.y - d0 / 2.0, d0, d0)];
        ring.backgroundColor = [UIColor clearColor];
        ring.userInteractionEnabled = NO;
        ring.layer.cornerRadius = d0 / 2.0;
        ring.layer.borderWidth = 3.0;
        ring.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.95].CGColor;
        ring.layer.shadowColor = [UIColor colorWithWhite:0.32 alpha:1.0].CGColor;
        ring.layer.shadowOpacity = 0.55;
        ring.layer.shadowRadius = 3.0;
        ring.layer.shadowOffset = CGSizeMake(0, 1.0);
        ring.alpha = 0.95 - i * 0.12;
        [self addSubview:ring];
        [UIView animateWithDuration:dur delay:i * 0.06 options:UIViewAnimationOptionCurveEaseOut animations:^{
            ring.frame = CGRectMake(p.x - d1 / 2.0, p.y - d1 / 2.0, d1, d1);
            ring.layer.cornerRadius = d1 / 2.0;
            ring.alpha = 0.0;
        } completion:^(BOOL f) {
            [ring removeFromSuperview];
        }];
    }
    // 让水面 heightfield 明显起波（操作后 frames 必须推进）
    [self disturbAt:p radius:10 strength:14.0f];
    [self disturbAt:CGPointMake(p.x - 26, p.y - 18) radius:8 strength:6.0f];
    [self startIfNeeded];
}

- (void)splashAt:(CGPoint)p { [self rippleAt:p rings:4]; }

- (void)startIfNeeded {
    if (_link) return;
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(step)];
    [_link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    self.simulated = YES;
    _calm = 0;
}

- (void)stopAll {
    if (_link) { [_link invalidate]; _link = nil; }
    self.simulated = NO;
    if (_prev) memset(_prev, 0, sizeof(float) * BHW_GW * BHW_GH);
    if (_curr) memset(_curr, 0, sizeof(float) * BHW_GW * BHW_GH);
    _dropCount = 0;
    for (CALayer *l in _dropLayers) [l removeFromSuperlayer];
    [_dropLayers removeAllObjects];
    BHLog(@"[BHVLoc] v30 water stop frames=%lu", _frameCount);
    _frameCount = 0;
    self.layer.contents = nil;
    _hasContent = NO;
}

- (void)step {
    if (!_prev || !_curr) return;
    float maxA = 0;
    for (int y = 1; y < BHW_GH - 1; y++) {
        for (int x = 1; x < BHW_GW - 1; x++) {
            int i = y * BHW_GW + x;
            float v = ((_prev[i - 1] + _prev[i + 1] + _prev[i - BHW_GW] + _prev[i + BHW_GW]) / 2.0f
                       - _curr[i]) * 0.985f;
            _curr[i] = v;
            float av = fabsf(v);
            if (av > maxA) maxA = av;
        }
    }
    float *t = _prev; _prev = _curr; _curr = t;

    // 滴子物理（vy += 0.55；落地砸一次小波）
    for (int k = 0; k < _dropCount; k++) {
        BHWaterDrop *d = &_drops[k];
        d->vy += 0.55f;
        d->x += d->vx;
        d->y += d->vy;
        d->life--;
        if (d->vy > 0 && d->y >= d->floorY && !d->splashed) {
            d->splashed = 1;
            d->life = 0;
            [self disturbAt:CGPointMake(d->x, d->floorY) radius:4 strength:1.8f];
        }
    }
    int keep = 0;
    for (int k = 0; k < _dropCount; k++) {
        if (_drops[k].life > 0) _drops[keep++] = _drops[k];
    }
    _dropCount = keep;

    // 水滴层跟随物理（i<0 的主滴对应 _drops[0]，其余顺序对应）
    for (NSUInteger k = 0; k < _dropLayers.count; k++) {
        CALayer *dot = _dropLayers[k];
        if ((int)k >= _dropCount) { dot.opacity = 0.0f; continue; }
        BHWaterDrop *d = &_drops[k];
        CGFloat r = d->r;
        dot.bounds = CGRectMake(0, 0, r * 2, r * 2);
        dot.cornerRadius = r;
        dot.position = CGPointMake(d->x, d->y);
        dot.opacity = (d->life > 0) ? 1.0f : 0.0f;
    }

    [self render];

    _frameCount++;
    if ((_frameCount % 30) == 0) {
        BHLog(@"[BHVLoc] v30 water frames=%lu maxA=%.4f drops=%d",
              _frameCount, maxA, _dropCount);
    }

    if (maxA <= 0.012f && _dropCount == 0) _calm++; else _calm = 0;
    if (_calm >= 30) {
        [_link invalidate];
        _link = nil;
        self.simulated = NO;
        self.layer.contents = nil;
        _hasContent = NO;
        BHLog(@"[BHVLoc] v30 water stop (calm) frames=%lu", _frameCount);
        _calm = 0;
    }
}

// 着色：shade = (L-R)*1.5 + (U-D)*2.1；>0 白高光 / <0 淡灰影（无蓝）
- (void)render {
    size_t n = (size_t)BHW_GW * BHW_GH;
    uint8_t *buf = (uint8_t *)calloc(n, 4);
    if (!buf) return;
    for (int y = 1; y < BHW_GH - 1; y++) {
        for (int x = 1; x < BHW_GW - 1; x++) {
            int i = y * BHW_GW + x;
            float dx = _prev[i - 1] - _prev[i + 1];
            float dy = _prev[i - BHW_GW] - _prev[i + BHW_GW];
            float shade = dx * 1.5f + dy * 2.1f;
            int o = i * 4;
            int a;
            if (shade > 0) {
                a = (int)fminf(165.0f, shade * 125.0f);
                float af = a / 255.0f;
                buf[o + 0] = (uint8_t)(255 * af);
                buf[o + 1] = (uint8_t)(255 * af);
                buf[o + 2] = (uint8_t)(255 * af);
            } else {
                a = (int)fminf(52.0f, -shade * 46.0f);
                float af = a / 255.0f;
                buf[o + 0] = (uint8_t)(120 * af);
                buf[o + 1] = (uint8_t)(120 * af);
                buf[o + 2] = (uint8_t)(120 * af);
            }
            buf[o + 3] = (uint8_t)a;
        }
    }
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(buf, BHW_GW, BHW_GH, 8, BHW_GW * 4, cs,
                                             kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    if (ctx) {
        CGImageRef img = CGBitmapContextCreateImage(ctx);
        if (img) {
            self.layer.contents = (__bridge_transfer id)img;
            _hasContent = YES;
        }
        CGContextRelease(ctx);
    }
    CGColorSpaceRelease(cs);
    free(buf);
}
@end

#pragma mark - 玻璃开关（exp28-switch-detail：玻璃旋钮拉伸滑动 + 无蓝）

@interface BHVGlassSwitch : UIControl
@property (nonatomic, assign) BOOL on;
@property (nonatomic, copy) void (^onChange)(BOOL on);
@property (nonatomic, copy) void (^onTouchDown)(void);
- (void)setOn:(BOOL)on animated:(BOOL)animated;
@end

@implementation BHVGlassSwitch {
    UIView *_track;
    UIView *_knob;
    UIView *_gloss;
    CAGradientLayer *_knobGrad;
    BOOL _pressing;
}

- (instancetype)initWithFrame:(CGRect)f {
    if (self = [super initWithFrame:f]) {
        self.backgroundColor = [UIColor clearColor];

        _track = [[UIView alloc] initWithFrame:self.bounds];
        _track.userInteractionEnabled = NO;
        _track.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.28];
        _track.layer.cornerRadius = f.size.height / 2.0;
        _track.layer.cornerCurve = kCACornerCurveContinuous;
        _track.layer.borderWidth = 1.4;
        _track.layer.borderColor = [UIColor colorWithWhite:0.45 alpha:0.42].CGColor;
        UIView *inner = [[UIView alloc] initWithFrame:CGRectMake(1, 1, f.size.width - 2, f.size.height - 2)];
        inner.userInteractionEnabled = NO;
        inner.backgroundColor = [UIColor clearColor];
        inner.layer.cornerRadius = (f.size.height - 2) / 2.0;
        inner.layer.borderWidth = 1.2;
        inner.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.95].CGColor;
        [_track addSubview:inner];
        [self addSubview:_track];

        _gloss = [[UIView alloc] initWithFrame:self.bounds];
        _gloss.userInteractionEnabled = NO;
        _gloss.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.14];
        _gloss.layer.cornerRadius = f.size.height / 2.0;
        _gloss.layer.cornerCurve = kCACornerCurveContinuous;
        [_track addSubview:_gloss];

        CGFloat d = f.size.height - 6;
        _knob = [[UIView alloc] initWithFrame:CGRectMake(3, 3, d, d)];
        _knob.userInteractionEnabled = NO;
        _knob.layer.cornerRadius = d / 2.0;
        _knob.layer.cornerCurve = kCACornerCurveContinuous;
        _knob.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.97];
        _knob.layer.borderWidth = 1.2;
        _knob.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.95].CGColor;
        _knob.layer.shadowColor = [UIColor colorWithWhite:0.25 alpha:1].CGColor;
        _knob.layer.shadowOpacity = 0.22;
        _knob.layer.shadowRadius = 4;
        _knob.layer.shadowOffset = CGSizeMake(0, 2);
        _knobGrad = [CAGradientLayer layer];
        _knobGrad.frame = CGRectMake(0, 0, d, d);
        _knobGrad.cornerRadius = d / 2.0;
        _knobGrad.colors = @[ (id)[[UIColor whiteColor] colorWithAlphaComponent:1.0].CGColor,
                              (id)[[UIColor whiteColor] colorWithAlphaComponent:0.80].CGColor,
                              (id)[[UIColor colorWithWhite:0.80 alpha:0.80] CGColor] ];
        _knobGrad.locations = @[ @0.0, @0.45, @1.0 ];
        _knobGrad.startPoint = CGPointMake(0.30, 0.22);
        _knobGrad.endPoint = CGPointMake(0.72, 0.82);
        [_knob.layer addSublayer:_knobGrad];
        [self addSubview:_knob];

        [self addTarget:self action:@selector(touchDown) forControlEvents:UIControlEventTouchDown];
        [self addTarget:self action:@selector(touchUpInside) forControlEvents:UIControlEventTouchUpInside];
        [self addTarget:self action:@selector(touchUpCancel) forControlEvents:UIControlEventTouchUpOutside | UIControlEventTouchCancel];
        [self applyKnob:NO animated:NO];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _track.frame = self.bounds;
    _gloss.frame = self.bounds;
    _knobGrad.frame = _knob.bounds;
    _knobGrad.cornerRadius = _knob.bounds.size.height / 2.0;
}

- (void)setOn:(BOOL)on { [self setOn:on animated:NO]; }

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    _on = on;
    [self applyKnob:on animated:animated];
}

- (CGRect)knobFrameForOn:(BOOL)on stretched:(BOOL)stretched {
    CGFloat h = self.bounds.size.height;
    CGFloat d = h - 6;
    CGFloat w = stretched ? (d * 1.36) : d;
    CGFloat x;
    if (on) x = self.bounds.size.width - 3 - w;
    else x = 3;
    return CGRectMake(x, 3, w, d);
}

- (void)applyKnob:(BOOL)on animated:(BOOL)animated {
    CGRect f = [self knobFrameForOn:on stretched:NO];
    void (^style)(void) = ^{
        self->_gloss.backgroundColor = on
            ? [[UIColor whiteColor] colorWithAlphaComponent:0.24]
            : [[UIColor whiteColor] colorWithAlphaComponent:0.10];
        self->_track.backgroundColor = on
            ? [[UIColor whiteColor] colorWithAlphaComponent:0.42]
            : [[UIColor whiteColor] colorWithAlphaComponent:0.26];
    };
    if (!animated) {
        _knob.frame = f;
        _knob.layer.cornerRadius = f.size.height / 2.0;
        style();
        return;
    }
    [UIView animateWithDuration:0.30 delay:0 usingSpringWithDamping:0.66 initialSpringVelocity:0.6
                        options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        self->_knob.frame = f;
        style();
    } completion:nil];
}

- (void)touchDown {
    if (_pressing) return;
    _pressing = YES;
    if (self.onTouchDown) self.onTouchDown();
    CGRect f = [self knobFrameForOn:_on stretched:YES];
    [UIView animateWithDuration:0.12 delay:0 options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState animations:^{
        self->_knob.frame = f;
    } completion:nil];
}

- (void)touchUpInside {
    _pressing = NO;
    _on = !_on;
    [self applyKnob:_on animated:YES];
    if (self.onChange) self.onChange(_on);
}

- (void)touchUpCancel {
    _pressing = NO;
    [self applyKnob:_on animated:YES];
}
@end

#pragma mark - 列表页（历史 / 收藏，含长按备注 §7）

@interface BHVLocListVC : UITableViewController
@property (nonatomic, copy) NSString *storeKey;
@property (nonatomic, copy) NSString *titleText;
@property (nonatomic, copy) void (^onPick)(double lat, double lng, NSString *name);
@end

@implementation BHVLocListVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = self.titleText;
    self.navigationItem.leftBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"选择位置" style:UIBarButtonItemStylePlain
                                        target:self action:@selector(closeTapped)];
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"清除" style:UIBarButtonItemStylePlain
                                        target:self action:@selector(clearTapped)];
    self.tableView.tableFooterView = [UIView new];
    self.tableView.separatorInset = UIEdgeInsetsMake(0, 16, 0, 16);

    // §7：长按地址备注名称
    UILongPressGestureRecognizer *lp =
        [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(cellLongPress:)];
    lp.minimumPressDuration = 0.45;
    [self.tableView addGestureRecognizer:lp];
}
- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)clearTapped {
    bhv_save(self.storeKey, @[]);
    [self.tableView reloadData];
    BHLog(@"[BHVLoc] list cleared key=%@", self.storeKey);
}
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s {
    NSInteger n = bhv_list(self.storeKey).count;
    if (n == 0) {
        UILabel *empty = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, tv.bounds.size.width, 90)];
        empty.numberOfLines = 3;
        empty.textAlignment = NSTextAlignmentCenter;
        empty.font = [UIFont systemFontOfSize:13];
        empty.textColor = [UIColor secondaryLabelColor];
        empty.text = [self.storeKey isEqualToString:@"BHVLocFavorites"]
            ? @"还没有收藏的坐标\n（在选点页点左上角「收藏」即可加入）"
            : @"还没有保存的位置\n（点「确认位置」后自动存进历史）";
        tv.backgroundView = empty;
    } else {
        tv.backgroundView = nil;
    }
    return n;
}
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:@"c"];
    if (!c) c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"c"];
    NSArray *a = bhv_list(self.storeKey);
    if (ip.row < (NSInteger)a.count) {
        NSDictionary *d = a[ip.row];
        NSString *note = d[@"note"];
        NSString *addr = d[@"addr"];
        if (![addr isKindOfClass:[NSString class]]) addr = @"";
        if (![note isKindOfClass:[NSString class]] || !note.length) note = @"";
        c.textLabel.text = note.length ? note : (addr.length ? addr
            : [NSString stringWithFormat:@"%.5f, %.5f", [d[@"lat"] doubleValue], [d[@"lng"] doubleValue]]);
        c.detailTextLabel.text = [NSString stringWithFormat:@"%.6f, %.6f%@",
                                  [d[@"lat"] doubleValue], [d[@"lng"] doubleValue],
                                  (note.length && addr.length) ? [@"  " stringByAppendingString:addr] : @""];
        c.detailTextLabel.textColor = [UIColor secondaryLabelColor];
    }
    return c;
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSArray *a = bhv_list(self.storeKey);
    if (ip.row >= (NSInteger)a.count) return;
    NSDictionary *d = a[ip.row];
    NSString *nm = d[@"note"];
    if (![nm isKindOfClass:[NSString class]] || !nm.length) nm = d[@"name"];
    if (self.onPick) self.onPick([d[@"lat"] doubleValue], [d[@"lng"] doubleValue], nm);
    [self dismissViewControllerAnimated:YES completion:nil];
}

// §7 长按备注
- (void)cellLongPress:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) return;
    CGPoint p = [g locationInView:self.tableView];
    NSIndexPath *ip = [self.tableView indexPathForRowAtPoint:p];
    if (!ip) return;
    NSMutableArray *a = bhv_list(self.storeKey);
    if (ip.row >= (NSInteger)a.count) return;
    NSMutableDictionary *d = [a[ip.row] mutableCopy];

    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"备注名称"
                                                               message:@"给这个坐标起个名字（留空则清除备注）"
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"例如：公司 / 家";
        NSString *n = d[@"note"];
        if ([n isKindOfClass:[NSString class]]) tf.text = n;
    }];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) ws = self;
    [ac addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        NSString *t = ac.textFields.firstObject.text ?: @"";
        d[@"note"] = t;
        NSMutableArray *arr = bhv_list(ws.storeKey);
        if (ip.row < (NSInteger)arr.count) {
            arr[ip.row] = d;
            bhv_save(ws.storeKey, arr);
        }
        [ws.tableView reloadData];
        BHLog(@"[BHVLoc] v30 note saved row=%ld note=%@", (long)ip.row, t);
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}
@end

static NSString *bhv_subKindName(BHVSubKind k) {
    switch (k) {
        case BHVSubCoord: return @"coord";
        case BHVSubAlt: return @"alt";
        case BHVSubHist: return @"hist";
        case BHVSubFav: return @"fav";
        default: return @"search";
    }
}

#pragma mark - 面板（照 exp20-panel-calm.svg 布局）

@interface BHVLocPanelVC : UIViewController <MKMapViewDelegate, UISearchBarDelegate, UIGestureRecognizerDelegate>
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UIView *dim;               // 全透明遮罩（§1.2 alpha=0）
@property (nonatomic, strong) UIView *glassWrap;
@property (nonatomic, copy)   NSString *glassMode;
@property (nonatomic, strong) BHVWaterView *water;
@property (nonatomic, strong) UIView *segWrap;
@property (nonatomic, strong) UIView *segIndicator;
@property (nonatomic, strong) NSArray<UIButton *> *segButtons;
@property (nonatomic, strong) MKMapView *map;
@property (nonatomic, strong) UILabel *addrLabel;
@property (nonatomic, strong) UILabel *coordLabel;
@property (nonatomic, strong) UILabel *altLabel;
@property (nonatomic, strong) BHVGlassSwitch *locSwitch;
@property (nonatomic, strong) BHVGlassSwitch *altSwitch;
@property (nonatomic, strong) UIButton *confirmBtn;
@property (nonatomic, strong) UISearchBar *searchField;
@property (nonatomic, strong) MKPointAnnotation *pickAnno;
@property (nonatomic, assign) CLLocationCoordinate2D pickCoord;
@property (nonatomic, assign) BOOL hasPick;
@property (nonatomic, copy)   NSString *pickName;
@property (nonatomic, copy)   NSString *pickAddr;
@property (nonatomic, strong) CLGeocoder *geocoder;
@property (nonatomic, assign) NSInteger segIndex;
@property (nonatomic, assign) BOOL searchOpen;

// ---- 076ALBUMCITY77 子卡（面板内浮层，不用独立 VC，避免跨类声明）----
@property (nonatomic, strong) UIView *subCard;
@property (nonatomic, assign) BHVSubKind subKind;
@property (nonatomic, strong) UITableView *subTable;
@property (nonatomic, strong) NSMutableArray *subItems;
@property (nonatomic, strong) UITextField *subField1;
@property (nonatomic, strong) UITextField *subField2;
@property (nonatomic, strong) UISearchBar *subSearch;
@property (nonatomic, strong) UIView *subArrow;
@property (nonatomic, assign) CGPoint subAnchor;
// ---- 076ALBUMCITY77 子卡水波 ----
@property (nonatomic, strong) BHVWaterView *subWater;
// ---- 076ALBUMCITY77 地图选址放大悬浮卡（复用主面板 self.map）----
@property (nonatomic, strong) UIView *bigOverlay;
@property (nonatomic, strong) UIView *bigMapBox;
@property (nonatomic, strong) UILabel *bigAddrLabel;
@property (nonatomic, strong) UILabel *bigCoordLabel;
@property (nonatomic, strong) UITapGestureRecognizer *bigMapTap;
@property (nonatomic, assign) NSInteger bigMapIndex;
@property (nonatomic, assign) CLLocationCoordinate2D bigOrigCoord;
@property (nonatomic, assign) BOOL bigOrigHasPick;
@property (nonatomic, copy) NSString *bigOrigName;
@property (nonatomic, copy) NSString *bigOrigAddr;
- (void)openSubCard:(BHVSubKind)kind;
- (void)relayoutBubbleTable;
- (void)updateBigLabels;
- (void)closeSubCard;
- (void)applyCoord:(double)lat lng:(double)lng name:(NSString *)name;
- (void)applyAltitude:(double)alt;
- (void)stopWaterAndClear;
- (void)dropPin:(CLLocationCoordinate2D)c;
- (void)updateInfo;
- (void)hitLog:(NSString *)name;
@end

@implementation BHVLocPanelVC

- (instancetype)init {
    if (self = [super initWithNibName:nil bundle:nil]) {
        _geocoder = [CLGeocoder new];
        self.modalPresentationStyle = UIModalPresentationOverFullScreen;
        self.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    }
    return self;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    // 076ALBUMCITY77 §5：EXP21 定义了 playEnter 却没有任何调用点 → 从灵动岛掉落从未发生
    [self playEnter];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];

    // §1.2：周围全透明 —— 透明遮罩仅用于点击空白关闭，alpha 恒 0
    self.dim = [[UIView alloc] initWithFrame:self.view.bounds];
    self.dim.backgroundColor = [UIColor clearColor];
    self.dim.alpha = 0.0;                      // 日志会证明
    self.dim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.dim];
    UITapGestureRecognizer *closeTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(closeTapped)];
    closeTap.delegate = self;
    [self.dim addGestureRecognizer:closeTap];

    // 卡片（宽 332、圆角 38，内容高自适应）
    self.card = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 332, 480)];
    self.card.backgroundColor = [UIColor clearColor];
    self.card.layer.cornerRadius = 38;
    self.card.layer.cornerCurve = kCACornerCurveContinuous;
    self.card.layer.shadowColor = [UIColor colorWithRed:0.06 green:0.12 blue:0.27 alpha:1].CGColor;
    self.card.layer.shadowOpacity = 0.42;
    self.card.layer.shadowOffset = CGSizeMake(0, 22);
    self.card.layer.shadowRadius = 44;
    [self.view addSubview:self.card];

    // 玻璃（内容之下，不吃触摸）
    NSString *gm = nil;
    UIView *glass = bhv_makeGlass(38, &gm);
    self.glassMode = gm ?: @"none";
    self.glassWrap = glass;
    glass.frame = self.card.bounds;
    glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.card addSubview:glass];
    // 色散边（红/蓝双环 + 白内高光）
    bhv_applyEdgeFringe(self.card, 38);

    [self buildContent];
    [self layoutCardForce:YES];

    // 水面（玻璃之上、内容之上，NO 交互）
    self.water = [[BHVWaterView alloc] initWithFrame:self.card.bounds];
    self.water.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.water.layer.cornerRadius = 38;
    self.water.layer.cornerCurve = kCACornerCurveContinuous;
    self.water.clipsToBounds = YES;
    [self.card addSubview:self.water];
    // 076ALBUMCITY21 §2：水面/玻璃绝不吃触摸，卡片与控件全部可达
    self.card.userInteractionEnabled = YES;
    self.water.userInteractionEnabled = NO;
    self.glassWrap.userInteractionEnabled = NO;

    // 点卡片任意处起波（§4）
    UITapGestureRecognizer *wtap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(cardTapped:)];
    // 076ALBUMCITY21 §2：默认 cancelsTouchesInView=YES 会取消子控件触摸 ——
    // 真机「开关点不了」（exp21-fail-switch-dead.png）的直接原因。全部关掉。
    wtap.cancelsTouchesInView = NO;
    wtap.delaysTouchesBegan = NO;
    wtap.delaysTouchesEnded = NO;
    wtap.delegate = self;
    [self.card addGestureRecognizer:wtap];

    BHLog(@"[BHVLoc] v30 card built glass=%@ dimAlpha=%.1f cardBg=clear glassAlpha=1", self.glassMode, self.dim.alpha);
}

#pragma mark 内容

- (void)buildContent {
    CGFloat pw = 332 - 32;   // padding 16

    // ── 标题行：标题左对齐 + 右侧两个圆钮（§2 / exp20-detail-top）
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(16, 14, 160, 28)];
    title.text = @"选择位置";
    title.font = [UIFont systemFontOfSize:18 weight:UIFontWeightBold];
    title.textColor = [UIColor labelColor];
    title.tag = 1001;
    bhv_textShadow(title);
    [self.card addSubview:title];

    UIButton *searchBtn = [self roundIconBtn:@"magnifyingglass" tag:1002 action:@selector(searchTapped)];
    UIButton *closeBtn  = [self roundIconBtn:@"xmark" tag:1003 action:@selector(closeTapped)];
    searchBtn.frame = CGRectMake(332 - 16 - 34 - 8 - 34, 12, 34, 34);
    closeBtn.frame  = CGRectMake(332 - 16 - 34, 12, 34, 34);
    [self.card addSubview:searchBtn];
    [self.card addSubview:closeBtn];

    // ── 搜索框（默认收起，点放大镜展开成搜索框 §6.3）
    self.searchField = [[UISearchBar alloc] initWithFrame:CGRectMake(16, 48, pw, 0)];
    self.searchField.placeholder = @"搜索地址或地点";
    self.searchField.delegate = self;
    self.searchField.clipsToBounds = YES;
    self.searchField.alpha = 0.0;
    for (UIView *v in self.searchField.subviews) v.backgroundColor = [UIColor clearColor];
    self.searchField.backgroundImage = [[UIImage alloc] init];
    self.searchField.tintColor = [UIColor colorWithWhite:0.25 alpha:1];
    [self.card addSubview:self.searchField];

    // ── 分段：坐标 / 海拔 / 历史 / 收藏（exp20-detail-top）
    self.segWrap = [[UIView alloc] initWithFrame:CGRectMake(16, 56, pw, 36)];
    self.segWrap.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.34];
    self.segWrap.layer.cornerRadius = 18;
    self.segWrap.layer.cornerCurve = kCACornerCurveContinuous;
    self.segWrap.layer.borderWidth = 1.0;
    self.segWrap.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.55].CGColor;
    [self.card addSubview:self.segWrap];

    self.segIndicator = [[UIView alloc] initWithFrame:CGRectMake(4, 4, (pw - 8) / 4.0, 28)];
    self.segIndicator.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.82];
    self.segIndicator.layer.cornerRadius = 14;
    self.segIndicator.layer.cornerCurve = kCACornerCurveContinuous;
    self.segIndicator.userInteractionEnabled = NO;
    [self.segWrap addSubview:self.segIndicator];

    NSArray *names = @[ @"坐标", @"海拔", @"历史", @"收藏" ];
    NSMutableArray *btns = [NSMutableArray array];
    for (int i = 0; i < 4; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(4 + i * ((pw - 8) / 4.0), 4, (pw - 8) / 4.0, 28);
        [b setTitle:names[i] forState:UIControlStateNormal];
        [b setTitleColor:[UIColor labelColor] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
        bhv_textShadow(b.titleLabel);
        b.tag = 200 + i;
        [b addTarget:self action:@selector(segTapped:) forControlEvents:UIControlEventTouchUpInside];
        [b addTarget:self action:@selector(btnDown:) forControlEvents:UIControlEventTouchDown];
        [b addTarget:self action:@selector(btnUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
        [self.segWrap addSubview:b];
        [btns addObject:b];
    }
    self.segButtons = btns;

    // ── 地图（高 140、圆角 26、不透明）
    self.map = [[MKMapView alloc] initWithFrame:CGRectMake(16, 104, pw, 140)];
    self.map.layer.cornerRadius = 26;
    self.map.layer.cornerCurve = kCACornerCurveContinuous;
    self.map.clipsToBounds = YES;
    self.map.opaque = YES;
    self.map.delegate = self;
    [self.card addSubview:self.map];
    UILongPressGestureRecognizer *lp =
        [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(mapLongPress:)];
    lp.minimumPressDuration = 0.35;
    [self.map addGestureRecognizer:lp];

    // ── 076ALBUMCITY77 §5：地图右下放大图标键（只要图标，无文字）
    UIButton *expBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    expBtn.tag = 1005;
    expBtn.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.92];
    expBtn.layer.cornerRadius = 20;
    expBtn.layer.cornerCurve = kCACornerCurveContinuous;
    expBtn.layer.shadowColor = [UIColor blackColor].CGColor;
    expBtn.layer.shadowOpacity = 0.22;
    expBtn.layer.shadowOffset = CGSizeMake(0, 6);
    expBtn.layer.shadowRadius = 9;
    UIImage *eimg = [UIImage systemImageNamed:@"arrow.up.right.and.arrow.down.left"];
    if (!eimg) eimg = [UIImage systemImageNamed:@"arrow.up.left.and.arrow.down.right"];
    if (eimg) [expBtn setImage:eimg forState:UIControlStateNormal];
    expBtn.tintColor = [UIColor colorWithWhite:0.14 alpha:1];
    [expBtn addTarget:self action:@selector(expandTapped) forControlEvents:UIControlEventTouchUpInside];
    [expBtn addTarget:self action:@selector(btnDown:) forControlEvents:UIControlEventTouchDown];
    [expBtn addTarget:self action:@selector(btnUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [self.card addSubview:expBtn];

    // ── 信息行：地址 / 坐标·海拔 + 收藏星
    self.addrLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 252, pw - 46, 22)];
    self.addrLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    self.addrLabel.textColor = [UIColor labelColor];
    self.addrLabel.text = @"-";
    bhv_textShadow(self.addrLabel);
    [self.card addSubview:self.addrLabel];

    self.coordLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 274, pw - 20, 18)];
    self.coordLabel.font = [UIFont systemFontOfSize:12];
    self.coordLabel.textColor = [UIColor secondaryLabelColor];
    self.coordLabel.text = @"-";
    bhv_textShadow(self.coordLabel);
    [self.card addSubview:self.coordLabel];

    UIButton *fav = [self roundIconBtn:@"star" tag:1004 action:@selector(favTapped)];
    fav.frame = CGRectMake(332 - 16 - 34, 250, 34, 34);
    [fav setTitleColor:[UIColor colorWithWhite:0.22 alpha:1] forState:UIControlStateNormal];
    [self.card addSubview:fav];

    // ── 开关行：位置模拟 / 海拔模拟（exp20-detail-switch）
    UILabel *l1 = [[UILabel alloc] initWithFrame:CGRectMake(16, 300, 80, 28)];
    l1.text = @"位置模拟";
    l1.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    bhv_textShadow(l1);
    [self.card addSubview:l1];
    self.locSwitch = [[BHVGlassSwitch alloc] initWithFrame:CGRectMake(100, 300, 54, 32)];
    self.locSwitch.on = BHSwitchEnabled(BHKeyVirtualLocation);
    __weak typeof(self) ws = self;
    self.locSwitch.onTouchDown = ^{
        [ws hitLog:@"locSwitch"];
        [ws rippleAt:ws.locSwitch.center at:@"switch" rings:4];
    };
    self.locSwitch.onChange = ^(BOOL on) {
        [ws hitLog:@"locSwitch"];
        BHSetSwitch(BHKeyVirtualLocation, on);
        UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
        [g impactOccurred];
        BHLog(@"[BHVLoc] v30 locSwitch=%d", on ? 1 : 0);
        [ws updateInfo];
    };
    [self.card addSubview:self.locSwitch];

    UILabel *l2 = [[UILabel alloc] initWithFrame:CGRectMake(332 - 16 - 54 - 6 - 80, 300, 80, 28)];
    l2.text = @"海拔模拟";
    l2.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    bhv_textShadow(l2);
    [self.card addSubview:l2];
    self.altSwitch = [[BHVGlassSwitch alloc] initWithFrame:CGRectMake(332 - 16 - 54, 300, 54, 32)];
    self.altSwitch.on = BHVLocAltitudeSim();
    self.altSwitch.onTouchDown = ^{
        [ws hitLog:@"altSwitch"];
        [ws rippleAt:ws.altSwitch.center at:@"switch" rings:4];
    };
    self.altSwitch.onChange = ^(BOOL on) {
        [ws hitLog:@"altSwitch"];
        BHVLocSetAltitudeSim(on);
        UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
        [g impactOccurred];
        BHLog(@"[BHVLoc] v30 altSwitch=%d", on ? 1 : 0);
        [ws updateInfo];
    };
    [self.card addSubview:self.altSwitch];

    // ── 确认键（exp20-detail-confirm）
    self.confirmBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.confirmBtn.tag = 1006;
    self.confirmBtn.frame = CGRectMake(16, 348, pw, 46);
    [self.confirmBtn setTitle:@"确认位置" forState:UIControlStateNormal];
    [self.confirmBtn setTitleColor:[UIColor colorWithWhite:0.16 alpha:1] forState:UIControlStateNormal];
    self.confirmBtn.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightHeavy];
    bhv_textShadow(self.confirmBtn.titleLabel);
    self.confirmBtn.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.42];
    self.confirmBtn.layer.cornerRadius = 23;
    self.confirmBtn.layer.cornerCurve = kCACornerCurveContinuous;
    self.confirmBtn.layer.borderWidth = 1.5;
    self.confirmBtn.layer.borderColor = [UIColor colorWithWhite:0.45 alpha:0.45].CGColor;
    [self.confirmBtn addTarget:self action:@selector(confirmTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.confirmBtn addTarget:self action:@selector(btnDown:) forControlEvents:UIControlEventTouchDown];
    [self.confirmBtn addTarget:self action:@selector(btnUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [self.card addSubview:self.confirmBtn];

    // 初始地图位置
    CLLocationCoordinate2D c = CLLocationCoordinate2DMake(31.2304, 121.4737);
    if (BHVLocHasTarget()) {
        double la = 0, ln = 0;
        BHVLocGetTarget(&la, &ln);
        c = CLLocationCoordinate2DMake(la, ln);
        [self dropPin:c];
    }
    [self.map setRegion:MKCoordinateRegionMakeWithDistance(c, 4000, 4000) animated:NO];
}

- (UIButton *)roundIconBtn:(NSString *)symbol tag:(NSInteger)tag action:(SEL)action {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.tag = tag;
    b.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.22];
    b.layer.cornerRadius = 17;
    b.layer.cornerCurve = kCACornerCurveContinuous;
    b.layer.borderWidth = 1.0;
    b.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.85].CGColor;
    UIImage *img = [UIImage systemImageNamed:symbol];
    if (img) [b setImage:img forState:UIControlStateNormal];
    b.tintColor = [UIColor labelColor];
    [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [b addTarget:self action:@selector(btnDown:) forControlEvents:UIControlEventTouchDown];
    [b addTarget:self action:@selector(btnUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    return b;
}

#pragma mark 布局

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutCardForce:NO];
}

- (void)layoutCardForce:(BOOL)force {
    CGSize sz = self.view.bounds.size;
    if (!force && sz.width < 2) return;

    CGFloat W = sz.width, H = sz.height;
    CGFloat topInset = 20, botInset = 0;
    if ([self.view respondsToSelector:NSSelectorFromString(@"safeAreaInsets")]) {
        topInset = self.view.safeAreaInsets.top;
        botInset = self.view.safeAreaInsets.bottom;
    }
    UIWindow *w0 = self.view.window ?: [UIApplication sharedApplication].keyWindow;
    if (!w0) { for (UIWindow *w in [UIApplication sharedApplication].windows) { if (w.isKeyWindow) { w0 = w; break; } } }
    if (topInset < 20 && w0) topInset = MAX(topInset, w0.safeAreaInsets.top);
    if (botInset < 1 && w0) botInset = w0.safeAreaInsets.bottom;
    if (botInset < 1 && H >= 812) botInset = 34;

    CGFloat cardW = 332;
    if (cardW > W - 32) cardW = W - 32;
    CGFloat cardH = 410;                        // 内容自然高（标题44+分段48+地图144+信息56+开关40+确认46+间距）
    CGFloat cardX = (W - cardW) / 2.0;
    CGFloat cardY = (H - cardH) / 2.0;
    if (cardY < topInset + 24) cardY = topInset + 24;
    if (cardY + cardH > H - botInset - 20) cardY = H - botInset - 20 - cardH;

    self.card.frame = CGRectMake(cardX, cardY, cardW, cardH);
    self.dim.frame = self.view.bounds;
    if (self.glassWrap) self.glassWrap.frame = self.card.bounds;
    for (UIView *v in self.card.subviews) {
        if (v.tag >= 9000 && v.tag <= 9002) v.frame = self.card.bounds;   // 色散环 + 白内高光
    }
    // 076ALBUMCITY77：清透层里的对角反射渐变跟随卡片尺寸
    for (CALayer *l in self.glassWrap.layer.sublayers) {
        if ([l.name isEqualToString:@"bhvReflect"] || [l.name isEqualToString:@"bhvTintGrad"])
            l.frame = self.glassWrap.bounds;
    }
    if (self.water) self.water.frame = self.card.bounds;

    // 内容按 cardW 重排（宽度可能被钳过）
    CGFloat pw = cardW - 32;
    for (UIView *v in self.card.subviews) {
        if (v.tag == 1001) v.frame = CGRectMake(16, 14, 160, 28);
        if (v.tag == 1002) v.frame = CGRectMake(cardW - 16 - 34 - 8 - 34, 12, 34, 34);
        if (v.tag == 1003) v.frame = CGRectMake(cardW - 16 - 34, 12, 34, 34);
        if (v.tag == 1004) v.frame = CGRectMake(cardW - 16 - 34, 250, 34, 34);
    }
    self.searchField.frame = CGRectMake(16, 48, pw, self.searchOpen ? 42 : 0);
    self.segWrap.frame = CGRectMake(16, self.searchOpen ? 96 : 56, pw, 36);
    CGFloat cw = pw / 4.0;
    self.segIndicator.frame = CGRectMake(4 + self.segIndex * (cw - 2), 4, cw - 2, 28);
    for (int i = 0; i < 4; i++) self.segButtons[i].frame = CGRectMake(4 + i * cw, 4, cw, 28);

    CGFloat mapY = self.searchOpen ? 144 : 104;
    self.map.frame = CGRectMake(16, mapY, pw, 140);
    for (UIView *v in self.card.subviews) {
        if (v.tag == 1005) v.frame = CGRectMake(16 + pw - 40 - 10, mapY + 140 - 40 - 10, 40, 40);
    }
    self.addrLabel.frame = CGRectMake(16, mapY + 148, pw - 46, 22);
    self.coordLabel.frame = CGRectMake(16, mapY + 170, pw - 8, 18);
    for (UIView *v in self.card.subviews) {
        if (v.tag == 1004) v.frame = CGRectMake(cardW - 16 - 34, mapY + 146, 34, 34);
    }
    CGFloat swY = mapY + 196;
    for (UIView *v in self.card.subviews) {
        if ([v isKindOfClass:[UILabel class]]) {
            CGFloat y = v.frame.origin.y;
            if (y > 290 && y < 340) {   // 两个开关标题
                if (v.frame.origin.x < 60) v.frame = CGRectMake(16, swY, 80, 28);
                else v.frame = CGRectMake(cardW - 16 - 54 - 6 - 80, swY, 80, 28);
            }
        }
    }
    self.locSwitch.frame = CGRectMake(100, swY, 54, 32);
    self.altSwitch.frame = CGRectMake(cardW - 16 - 54, swY, 54, 32);
    self.confirmBtn.frame = CGRectMake(16, swY + 48, pw, 46);

    static unsigned long sLog = 0;
    if (++sLog <= 3) {
        BHLog(@"[BHVLoc] v30 card=({%.0f},{%.0f},{%.0f},{%.0f}) top=%.0f bot=%.0f dimAlpha=%.1f glass=%@ water=%@",
              cardX, cardY, cardW, cardH, topInset, botInset, self.dim.alpha,
              self.glassMode ?: @"?", self.water.route ?: @"cpu");
    }
}

#pragma mark 动效（§3）

#pragma mark - 076ALBUMCITY77 子卡浮层

//  形态照 reference/exp25-subcard/*.svg：332 宽 / 圆角 38 / 清透层 white 0.05 /
//  标题 18 Bold 左 + ✕ 玻璃圆钮右 / 输入框与按钮玻璃胶囊 / 列表项玻璃胶囊。
//  主面板退后 scale .955 alpha .38；子卡 translateY 26→0 + scale .92→1 弹簧。
- (void)openSubCard:(BHVSubKind)kind {
    //  076ALBUMCITY77 §2：气泡宽 252、圆角 24、内边距 12；标题 14 / 正文 12 / 副文 9.5 /
    //  按钮 12.5 / 关闭键 26；高度按内容收紧（列表最多 5 行滚动）。
    if (self.subCard) {
        if (self.subWater) { [self.subWater stopAll]; self.subWater = nil; }
        [self.subCard removeFromSuperview];
        self.subCard = nil;
    }
    self.card.alpha = 1.0;
    self.card.transform = CGAffineTransformIdentity;
    self.subKind = kind;
    CGSize vs = self.view.bounds.size;
    CGFloat W = vs.width, H = vs.height;
    CGFloat bw = 252.0;
    if (bw > W - 24.0) bw = W - 24.0;

    NSString *key = (kind == BHVSubHist) ? kHistKey : kFavKey;
    if (kind == BHVSubSearch) self.subItems = [NSMutableArray array];
    else if (kind == BHVSubHist || kind == BHVSubFav) self.subItems = [bhv_list(key) mutableCopy];

    CGFloat contentY = 42.0, pad = 12.0, btnH = 34.0;
    CGFloat tableH = 0.0;
    NSInteger rowCount = (NSInteger)self.subItems.count;
    NSInteger vis = MIN(MAX(rowCount, 1), 5);
    CGFloat bh = 0.0;
    if (kind == BHVSubCoord) {
        bh = 212.0;
    } else if (kind == BHVSubAlt) {
        bh = 152.0;
    } else if (kind == BHVSubHist || kind == BHVSubFav) {
        tableH = vis * 46.0;
        bh = contentY + tableH + 10.0 + btnH + pad;
    } else {
        tableH = vis * 46.0;
        bh = contentY + 36.0 + 4.0 + tableH + pad;
    }
    if (bh > 340.0) bh = 340.0;
    if (bh > self.card.bounds.size.height) bh = self.card.bounds.size.height;

    CGPoint anchor = CGPointZero;
    if (kind == BHVSubSearch) {
        UIView *sb = [self.card viewWithTag:1002];
        anchor = sb ? [sb.superview convertPoint:sb.center toView:self.view]
                    : CGPointMake(CGRectGetMidX(self.card.frame), CGRectGetMinY(self.card.frame) + 30);
    } else {
        NSInteger idx = (NSInteger)kind;
        if (idx < 0 || idx > 3) idx = 0;
        UIButton *b = self.segButtons[(NSUInteger)idx];
        anchor = [b.superview convertPoint:b.center toView:self.view];
    }
    CGFloat segBottom = CGRectGetMaxY([self.segWrap convertRect:self.segWrap.bounds toView:self.view]);
    CGFloat bx = anchor.x - bw / 2.0;
    if (bx < 10.0) bx = 10.0;
    if (bx + bw > W - 10.0) bx = W - 10.0 - bw;
    if (bx < 10.0) bx = 10.0;
    CGFloat by = segBottom + 12.0;
    if (by + bh > H - 40.0) by = MAX(40.0, H - 40.0 - bh);
    CGFloat arrowLocal = anchor.x - bx;
    if (arrowLocal < 15.0) arrowLocal = 15.0;
    if (arrowLocal > bw - 15.0) arrowLocal = bw - 15.0;
    CGFloat arrowX = bx + arrowLocal;
    self.subAnchor = anchor;

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(bx, by, bw, bh)];
    card.backgroundColor = [UIColor clearColor];
    card.layer.cornerRadius = 24;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.shadowColor = [UIColor colorWithRed:0.06 green:0.12 blue:0.27 alpha:1].CGColor;
    card.layer.shadowOpacity = 0.30;
    card.layer.shadowOffset = CGSizeMake(0, 14);
    card.layer.shadowRadius = 26;
    self.subCard = card;
    [self.view addSubview:card];
    [self.view bringSubviewToFront:card];

    // 箭头 15×15
    UIView *arrow = [[UIView alloc] initWithFrame:CGRectMake(arrowLocal - 7.5, -7.5, 15, 15)];
    arrow.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.55];
    arrow.layer.cornerRadius = 3;
    arrow.transform = CGAffineTransformMakeRotation(M_PI / 4.0);
    arrow.userInteractionEnabled = NO;
    [card addSubview:arrow];
    self.subArrow = arrow;

    // 子卡玻璃：与主卡同款微透折射（ultraThin 0.72 + 白渐变 0.42/0.24/0.34 + 斜向反射 + 色散边）
    UIView *glass = [[UIView alloc] initWithFrame:card.bounds];
    glass.tag = 8820;
    glass.backgroundColor = [UIColor clearColor];
    glass.layer.cornerRadius = 24;
    glass.layer.cornerCurve = kCACornerCurveContinuous;
    glass.clipsToBounds = YES;
    glass.userInteractionEnabled = NO;
    glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [card addSubview:glass];
    BOOL blurOK = NO;
    @try {
        UIBlurEffect *be = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight];
        UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:be];
        blur.frame = glass.bounds;
        blur.userInteractionEnabled = NO;
        blur.alpha = 0.72;
        blur.layer.cornerRadius = 24;
        blur.layer.cornerCurve = kCACornerCurveContinuous;
        blur.clipsToBounds = YES;
        blur.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [glass addSubview:blur];
        blurOK = YES;
    } @catch (__unused NSException *e) { blurOK = NO; }
    @try {
        CAGradientLayer *tg = [CAGradientLayer layer];
        tg.frame = glass.bounds;
        tg.cornerRadius = 24;
        tg.colors = @[ (id)[[UIColor whiteColor] colorWithAlphaComponent:0.42].CGColor,
                       (id)[[UIColor whiteColor] colorWithAlphaComponent:0.24].CGColor,
                       (id)[[UIColor whiteColor] colorWithAlphaComponent:0.34].CGColor ];
        tg.locations = @[ @0.0, @0.5, @1.0 ];
        tg.startPoint = CGPointMake(0.0, 0.0);
        tg.endPoint = CGPointMake(0.75, 1.0);
        tg.name = @"bhvBubbleTint";
        [glass.layer addSublayer:tg];
    } @catch (__unused NSException *e) {}
    @try {
        CAGradientLayer *rf = [CAGradientLayer layer];
        rf.frame = glass.bounds;
        rf.cornerRadius = 24;
        rf.colors = @[ (id)[[UIColor whiteColor] colorWithAlphaComponent:0.22].CGColor,
                       (id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor,
                       (id)[[UIColor whiteColor] colorWithAlphaComponent:0.12].CGColor ];
        rf.locations = @[ @0.0, @0.55, @1.0 ];
        rf.startPoint = CGPointMake(0.0, 0.0);
        rf.endPoint = CGPointMake(1.0, 1.0);
        rf.name = @"bhvBubbleReflect";
        [glass.layer addSublayer:rf];
    } @catch (__unused NSException *e) {}
    bhv_applyEdgeFringe(card, 24);
    BHLog(@"[BHVLoc] v30 bubble glass route=%@ blur=%@ tint=0.34 alpha=0.72 grad=0.42/0.24/0.34",
          blurOK ? @"blur-ultraThin" : @"gradient",
          blurOK ? @"ultraThin" : @"none");

    NSArray *titles = @[ @"手动输入位置", @"手动输入海拔", @"已保存的位置", @"坐标收藏夹", @"搜索地址或地点" ];
    UILabel *t = [[UILabel alloc] initWithFrame:CGRectMake(12, 10, bw - 12 - 26 - 8, 22)];
    t.font = [UIFont systemFontOfSize:14 weight:UIFontWeightHeavy];
    t.textColor = [UIColor labelColor];
    t.layer.shadowColor = [UIColor whiteColor].CGColor;
    t.layer.shadowOpacity = 0.9;
    t.layer.shadowRadius = 4;
    t.layer.shadowOffset = CGSizeMake(0, 1);
    t.text = titles[kind];
    [card addSubview:t];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(bw - 12 - 26, 9, 26, 26);
    closeBtn.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.5];
    closeBtn.layer.cornerRadius = 13;
    closeBtn.layer.borderWidth = 1.0;
    closeBtn.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.85].CGColor;
    UIImage *xi = [UIImage systemImageNamed:@"xmark"];
    if (xi) [closeBtn setImage:xi forState:UIControlStateNormal];
    closeBtn.tintColor = [UIColor labelColor];
    [closeBtn addTarget:self action:@selector(subCloseTapped) forControlEvents:UIControlEventTouchUpInside];
    [closeBtn addTarget:self action:@selector(pressDown:) forControlEvents:UIControlEventTouchDown];
    [closeBtn addTarget:self action:@selector(pressUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [card addSubview:closeBtn];

    if (kind == BHVSubCoord || kind == BHVSubAlt) {
        double la = 0, ln = 0;
        BHVLocGetTarget(&la, &ln);
        UILabel *l1 = [[UILabel alloc] initWithFrame:CGRectMake(12, contentY, bw - 24, 14)];
        l1.text = (kind == BHVSubCoord) ? @"纬度" : @"海拔（米）";
        l1.font = [UIFont systemFontOfSize:10];
        l1.textColor = [UIColor secondaryLabelColor];
        [card addSubview:l1];
        self.subField1 = [self subField:CGRectMake(12, contentY + 16, bw - 24, 36)
                                   hint:(kind == BHVSubCoord) ? @"纬度 (-90 ~ 90)" : @"海拔（米）"];
        self.subField1.text = (kind == BHVSubCoord) ? [NSString stringWithFormat:@"%.6f", la]
                                                    : [NSString stringWithFormat:@"%.2f", BHVLocAltitude()];
        [card addSubview:self.subField1];
        if (kind == BHVSubCoord) {
            UILabel *l2 = [[UILabel alloc] initWithFrame:CGRectMake(12, contentY + 60, bw - 24, 14)];
            l2.text = @"经度";
            l2.font = [UIFont systemFontOfSize:10];
            l2.textColor = [UIColor secondaryLabelColor];
            [card addSubview:l2];
            self.subField2 = [self subField:CGRectMake(12, contentY + 76, bw - 24, 36)
                                       hint:@"经度 (-180 ~ 180)"];
            self.subField2.text = [NSString stringWithFormat:@"%.6f", ln];
            [card addSubview:self.subField2];
        }
        CGFloat bw2 = (bw - 24 - 8) / 2.0;
        CGFloat btnY = bh - pad - btnH;
        UIButton *cancel = [self subCapsule:@"取消" frame:CGRectMake(12, btnY, bw2, btnH) blue:NO];
        cancel.tag = 8810;
        [cancel addTarget:self action:@selector(subCloseTapped) forControlEvents:UIControlEventTouchUpInside];
        UIButton *ok = [self subCapsule:@"确认" frame:CGRectMake(12 + bw2 + 8, btnY, bw2, btnH) blue:YES];
        ok.tag = 8811;
        [ok addTarget:self action:@selector(subConfirmTapped) forControlEvents:UIControlEventTouchUpInside];
        [card addSubview:cancel];
        [card addSubview:ok];
    } else {
        if (kind == BHVSubSearch) {
            self.subSearch = [[UISearchBar alloc] initWithFrame:CGRectMake(12, contentY, bw - 24, 36)];
            self.subSearch.placeholder = @"搜索地址或地点";
            self.subSearch.delegate = (id)self;
            self.subSearch.backgroundImage = [[UIImage alloc] init];
            self.subSearch.tintColor = [UIColor colorWithWhite:0.25 alpha:1];
            @try {
                if ([self.subSearch respondsToSelector:NSSelectorFromString(@"searchTextField")]) {
                    UITextField *tf = [self.subSearch valueForKey:@"searchTextField"];
                    tf.font = [UIFont systemFontOfSize:12];
                }
            } @catch (__unused NSException *e) {}
            [card addSubview:self.subSearch];
        }
        CGFloat ty = (kind == BHVSubSearch) ? contentY + 40.0 : contentY;
        self.subTable = [[UITableView alloc] initWithFrame:CGRectMake(12, ty, bw - 24, tableH)
                                                      style:UITableViewStylePlain];
        self.subTable.backgroundColor = [UIColor clearColor];
        self.subTable.separatorStyle = UITableViewCellSeparatorStyleNone;
        self.subTable.dataSource = (id)self;
        self.subTable.delegate = (id)self;
        self.subTable.showsVerticalScrollIndicator = NO;
        [card addSubview:self.subTable];
        if (kind == BHVSubHist || kind == BHVSubFav) {
            UILongPressGestureRecognizer *lp =
                [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(subCellLongPress:)];
            lp.minimumPressDuration = 0.45;
            [self.subTable addGestureRecognizer:lp];
            CGFloat bw2 = (bw - 24 - 8) / 2.0;
            CGFloat btnY = contentY + tableH + 10.0;
            UIButton *back = [self subCapsule:@"返回" frame:CGRectMake(12, btnY, bw2, btnH) blue:NO];
            back.tag = 8810;
            [back addTarget:self action:@selector(subCloseTapped) forControlEvents:UIControlEventTouchUpInside];
            UIButton *clr = [self subCapsule:@"清除" frame:CGRectMake(12 + bw2 + 8, btnY, bw2, btnH) blue:NO];
            clr.tag = 8811;
            [clr addTarget:self action:@selector(subClearTapped) forControlEvents:UIControlEventTouchUpInside];
            [card addSubview:back];
            [card addSubview:clr];
        }
        if (rowCount == 0) {
            UILabel *empty = [[UILabel alloc] initWithFrame:CGRectMake(12, ty, bw - 24, tableH)];
            empty.tag = 8812;
            empty.text = @"暂无记录";
            empty.textAlignment = NSTextAlignmentCenter;
            empty.font = [UIFont systemFontOfSize:11];
            empty.textColor = [UIColor secondaryLabelColor];
            [card addSubview:empty];
        }
    }

    // 子卡水波：复用 BHVWaterView 同一套绘制/参数（不改波纹本体），只新增子卡触发面
    BHVWaterView *bwWater = [[BHVWaterView alloc] initWithFrame:card.bounds];
    bwWater.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    bwWater.layer.cornerRadius = 24;
    bwWater.layer.cornerCurve = kCACornerCurveContinuous;
    bwWater.clipsToBounds = YES;
    bwWater.userInteractionEnabled = NO;
    [card addSubview:bwWater];
    self.subWater = bwWater;
    UITapGestureRecognizer *btap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(bubbleTapped:)];
    btap.cancelsTouchesInView = NO;
    btap.delaysTouchesBegan = NO;
    btap.delaysTouchesEnded = NO;
    [card addGestureRecognizer:btap];

    // 从选项中心长出来
    CGFloat axRel = arrowLocal / bw;
    card.layer.anchorPoint = CGPointMake(axRel, 0.0);
    card.layer.position = CGPointMake(bx + axRel * bw, by);
    card.alpha = 0.0;
    card.transform = CGAffineTransformMakeScale(0.25, 0.25);
    [UIView animateWithDuration:0.40 delay:0 usingSpringWithDamping:0.74 initialSpringVelocity:0.45
                        options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        card.alpha = 1.0;
        card.transform = CGAffineTransformIdentity;
    } completion:nil];

    BOOL inHier = (card.superview != nil);
    BHLog(@"[BHVLoc] v30 bubble open kind=%@ w=%.0f h=%.0f anchorX=%.1f arrowX=%.1f inHierarchy=%d",
          bhv_subKindName(kind), bw, bh, anchor.x, arrowX, inHier ? 1 : 0);

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(subKbChange:)
                                                 name:UIKeyboardWillChangeFrameNotification
                                               object:nil];
}

- (void)bubbleTapped:(UITapGestureRecognizer *)g {
    if (!self.subWater || !self.subCard) return;
    CGPoint p = [g locationInView:self.subWater];
    [self.subWater rippleAt:p rings:4];
    BHLog(@"[BHVLoc] v30 ripple at=bubble rings=4");
}

- (void)relayoutBubbleTable {
    if (!self.subCard || !self.subTable) return;
    BOOL searchKind = (self.subKind == BHVSubSearch);
    BOOL listKind = (self.subKind == BHVSubHist || self.subKind == BHVSubFav);
    if (!searchKind && !listKind) return;
    NSInteger rows = (NSInteger)self.subItems.count;
    NSInteger vis = MIN(MAX(rows, 1), 5);
    CGFloat tableH = vis * 46.0;
    CGFloat contentY = 42.0, pad = 12.0, btnH = 34.0;
    CGFloat bh = searchKind ? (contentY + 36.0 + 4.0 + tableH + pad)
                            : (contentY + tableH + 10.0 + btnH + pad);
    if (bh > 340.0) bh = 340.0;
    if (bh > self.card.bounds.size.height) bh = self.card.bounds.size.height;
    CGFloat ty = searchKind ? contentY + 40.0 : contentY;
    CGFloat bwNow = self.subCard.bounds.size.width;
    self.subTable.frame = CGRectMake(12, ty, bwNow - 24, tableH);
    CGRect b = self.subCard.bounds;
    b.size.height = bh;
    self.subCard.bounds = b;
    for (UIView *v in self.subCard.subviews) {
        if (v.tag == 8810 || v.tag == 8811) {
            CGRect f = v.frame;
            f.origin.y = bh - pad - btnH;
            v.frame = f;
        } else if (v.tag == 8812) {
            v.frame = CGRectMake(12, ty, bwNow - 24, tableH);
            v.hidden = (rows > 0);
        } else if (v.tag == 8820) {
            for (CALayer *l in v.layer.sublayers) {
                if ([l.name isEqualToString:@"bhvBubbleTint"] || [l.name isEqualToString:@"bhvBubbleReflect"])
                    l.frame = v.bounds;
            }
        }
    }
}

- (UITextField *)subField:(CGRect)f hint:(NSString *)hint {
    UITextField *t = [[UITextField alloc] initWithFrame:f];
    t.placeholder = hint;
    t.font = [UIFont systemFontOfSize:14];
    t.textColor = [UIColor labelColor];
    t.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
    t.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.58];
    t.layer.cornerRadius = 18;
    t.layer.cornerCurve = kCACornerCurveContinuous;
    t.layer.borderWidth = 1.0;
    t.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.7].CGColor;
    t.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 1)];
    t.leftViewMode = UITextFieldViewModeAlways;
    t.returnKeyType = UIReturnKeyDone;
    t.delegate = (id)self;
    return t;
}

- (UIButton *)subCapsule:(NSString *)title frame:(CGRect)f blue:(BOOL)blue {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = f;
    [b setTitle:title forState:UIControlStateNormal];
    // 076ALBUMCITY77 §4：一点蓝不要 —— 确认/取消都用深灰字 + 透明玻璃胶囊
    [b setTitleColor:blue ? [UIColor colorWithWhite:0.14 alpha:1] : [UIColor colorWithWhite:0.35 alpha:1]
            forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:blue ? UIFontWeightBold : UIFontWeightMedium];
    b.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:blue ? 0.56 : 0.46];
    b.layer.cornerRadius = f.size.height / 2.0;
    b.layer.cornerCurve = kCACornerCurveContinuous;
    b.layer.borderWidth = 1.2;
    b.layer.borderColor = [UIColor colorWithWhite:0.45 alpha:0.38].CGColor;
    [b addTarget:self action:@selector(pressDown:) forControlEvents:UIControlEventTouchDown];
    [b addTarget:self action:@selector(pressUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    return b;
}

- (void)closeSubCard {
    UIView *card = self.subCard;
    if (!card) return;
    self.subCard = nil;
    BHVSubKind kind = self.subKind;
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillChangeFrameNotification object:nil];
    __weak typeof(self) ws = self;
    [UIView animateWithDuration:0.24 delay:0 options:UIViewAnimationOptionCurveEaseIn | UIViewAnimationOptionBeginFromCurrentState animations:^{
        card.transform = CGAffineTransformMakeScale(0.25, 0.25);
        card.alpha = 0.0;
    } completion:^(BOOL f) {
        if (ws.subWater) {
            BHLog(@"[BHVLoc] v30 water stop (calm)");
            [ws.subWater stopAll];
            ws.subWater = nil;
        }
        [card removeFromSuperview];
        ws.card.alpha = 1.0;
        ws.card.transform = CGAffineTransformIdentity;
        BHLog(@"[BHVLoc] v30 bubble close kind=%@", bhv_subKindName(kind));
        BHLog(@"[BHVLoc] v30 bubble returned hostAlpha=1.0");
    }];
}

- (void)subCloseTapped {
    [self closeSubCard];
}

- (void)subClearTapped {
    NSString *key = (self.subKind == BHVSubHist) ? kHistKey : kFavKey;
    bhv_save(key, @[]);
    self.subItems = [NSMutableArray array];
    [self.subTable reloadData];
    [self relayoutBubbleTable];
    BHLog(@"[BHVLoc] v30 bubble cleared key=%@", key);
}

- (void)subConfirmTapped {
    if (self.subKind == BHVSubCoord) {
        double la = self.subField1.text.doubleValue, ln = self.subField2.text.doubleValue;
        if (fabs(la) > 90.0 || fabs(ln) > 180.0 || (fabs(la) < 1e-6 && fabs(ln) < 1e-6)) {
            BHLog(@"[BHVLoc] v30 bubble coord reject lat=%.6f lng=%.6f", la, ln);
            return;
        }
        BHLog(@"[BHVLoc] v30 bubble coord ok lat=%.6f lng=%.6f", la, ln);
        [self applyCoord:la lng:ln name:nil];
    } else {
        double alt = self.subField1.text.doubleValue;
        BHVLocSetAltitude(alt);
        BHLog(@"[BHVLoc] v30 bubble alt ok alt=%.2f", alt);
        [self applyAltitude:alt];
    }
    BHLog(@"[BHVLoc] v30 confirm check");
    [self closeSubCard];
}

- (void)subKbChange:(NSNotification *)n {
    if (!self.subCard) return;
    CGRect kb = [n.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    UIWindow *win = self.view.window;
    if (!win) return;
    CGRect cv = win.bounds;
    CGFloat overlap = CGRectGetMaxY(cv) - kb.origin.y;
    CGFloat dy = 0;
    if (overlap > 0) {
        CGFloat need = CGRectGetMaxY(self.subCard.frame) - (CGRectGetMaxY(cv) - overlap) + 12;
        if (need > 0) dy = need;
    }
    [UIView animateWithDuration:0.25 animations:^{
        self.subCard.transform = dy > 0 ? CGAffineTransformMakeTranslation(0, -dy)
                                        : CGAffineTransformIdentity;
    }];
    BHLog(@"[BHVLoc] v30 keyboard shift=%.0f", dy);
}

- (void)applyCoord:(double)lat lng:(double)lng name:(NSString *)name {
    BHVLocSetTarget(lat, lng);
    [self dropPin:CLLocationCoordinate2DMake(lat, lng)];
    [self.map setRegion:MKCoordinateRegionMakeWithDistance(CLLocationCoordinate2DMake(lat, lng), 1200, 1200)
               animated:YES];
    [self updateInfo];
    CGPoint mpc = [self.map convertPoint:CGPointMake(CGRectGetMidX(self.map.bounds), CGRectGetMidY(self.map.bounds)) toView:self.card];
    [self rippleAt:mpc at:@"tap" rings:4];
    BHLog(@"[BHVLoc] v30 apply coord lat=%.6f lng=%.6f name=%@", lat, lng, name ?: @"-");
    //  076ALBUMCITY77 §2：设点后立即让 bar 反地理回写地址（单一入口）
    extern void BHVLocBarSetVirtualAddr(double lat, double lng, NSString *src);
    BHVLocBarSetVirtualAddr(lat, lng, @"confirm");
}

- (void)applyAltitude:(double)alt {
    [self updateInfo];
    BHLog(@"[BHVLoc] v30 apply alt=%.2f", alt);
}

- (void)stopWaterAndClear {
    if (!self.water) return;
    BHLog(@"[BHVLoc] v30 water stop (calm)");   // stopAll 内部已打 frames
    [self.water stopAll];
}

#pragma mark 子卡列表

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s {
    return (tv == self.subTable) ? (NSInteger)self.subItems.count : 0;
}

- (CGFloat)tableView:(UITableView *)tv heightForRowAtIndexPath:(NSIndexPath *)ip {
    return (tv == self.subTable) ? 46 : 0;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    static NSString *cid = @"v25sub";
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:cid];
    if (!c) {
        c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid];
        c.backgroundColor = [UIColor clearColor];
        c.selectionStyle = UITableViewCellSelectionStyleNone;
        UIView *bg = [[UIView alloc] init];
        bg.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.52];
        bg.layer.cornerRadius = 15;
        bg.layer.cornerCurve = kCACornerCurveContinuous;
        bg.tag = 8801;
        [c.contentView addSubview:bg];
        c.textLabel.textColor = [UIColor labelColor];
        c.textLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightBold];
        c.detailTextLabel.textColor = [UIColor secondaryLabelColor];
        c.detailTextLabel.font = [UIFont systemFontOfSize:9.5];
    }
    UIView *bg = [c.contentView viewWithTag:8801];
    bg.frame = CGRectMake(0, 2, tv.bounds.size.width, 42);
    if (ip.row < (NSInteger)self.subItems.count) {
        NSDictionary *d = self.subItems[ip.row];
        NSString *note = d[@"note"], *addr = d[@"addr"];
        if (![note isKindOfClass:[NSString class]]) note = @"";
        if (![addr isKindOfClass:[NSString class]]) addr = @"";
        NSString *coord = [NSString stringWithFormat:@"%.5f, %.5f",
                           [d[@"lat"] doubleValue], [d[@"lng"] doubleValue]];
        c.textLabel.text = note.length ? note : (addr.length ? addr : coord);
        c.detailTextLabel.text = addr.length ? [NSString stringWithFormat:@"%@  %@", coord, addr] : coord;
    }
    return c;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    if (tv != self.subTable || ip.row >= (NSInteger)self.subItems.count) return;
    NSDictionary *d = self.subItems[ip.row];
    NSString *nm = d[@"note"];
    if (![nm isKindOfClass:[NSString class]] || !nm.length) nm = d[@"addr"];
    BHLog(@"[BHVLoc] v30 bubble pick kind=%@", bhv_subKindName(self.subKind));
    [self applyCoord:[d[@"lat"] doubleValue] lng:[d[@"lng"] doubleValue] name:nm];
    [self closeSubCard];
}

- (void)subCellLongPress:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) return;
    CGPoint pt = [g locationInView:self.subTable];
    NSIndexPath *ip = [self.subTable indexPathForRowAtPoint:pt];
    if (!ip || ip.row >= (NSInteger)self.subItems.count) return;
    NSMutableDictionary *d = [self.subItems[ip.row] mutableCopy];
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"备注名称"
                                                               message:@"留空则清除备注"
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"例如：公司 / 家";
        NSString *n = d[@"note"];
        if ([n isKindOfClass:[NSString class]]) tf.text = n;
    }];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) ws = self;
    NSUInteger row = (NSUInteger)ip.row;
    [ac addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        d[@"note"] = ac.textFields.firstObject.text ?: @"";
        NSString *key = (ws.subKind == BHVSubHist) ? kHistKey : kFavKey;
        NSMutableArray *arr = [bhv_list(key) mutableCopy];
        if (row < arr.count) {
            arr[row] = d;
            bhv_save(key, arr);
            ws.subItems = arr;
            [ws.subTable reloadData];
            BHLog(@"[BHVLoc] v30 bubble note saved row=%lu", (unsigned long)row);
        }
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}


- (BOOL)textFieldShouldReturn:(UITextField *)tf { [tf resignFirstResponder]; return YES; }

- (void)playEnter {
    //  076ALBUMCITY77 §2：单条动画、从 presentation 值接续、终态 identity + 定版 frame；
    //  reduceMotion 照打但效果照做。
    CFAbsoluteTime t0 = CFAbsoluteTimeGetCurrent();
    BHLog(@"[BHVLoc] v30 entrance start reduceMotion=%d", bhv_reduceMotion() ? 1 : 0);
    CGRect f = self.card.frame;
    if (self.card.alpha <= 0.01) {
        self.card.transform = CGAffineTransformMakeScale(0.94, 0.94);
        self.card.alpha = 0.0;
    }
    [UIView animateWithDuration:0.42 delay:0 usingSpringWithDamping:0.88 initialSpringVelocity:0.25
                        options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        self.card.transform = CGAffineTransformIdentity;
        self.card.alpha = 1.0;
    } completion:^(BOOL fin) {
        self.card.transform = CGAffineTransformIdentity;
        self.card.alpha = 1.0;
        long ms = (long)((CFAbsoluteTimeGetCurrent() - t0) * 1000.0);
        BHLog(@"[BHVLoc] v30 entrance landed dur=%ldms frame=({%.0f},{%.0f},{%.0f},{%.0f})",
              ms, f.origin.x, f.origin.y, f.size.width, f.size.height);
        [self sweepOnce];
    }];
}

- (void)sweepOnce {
    UIView *hl = [[UIView alloc] initWithFrame:CGRectMake(-self.card.bounds.size.width * 0.5, 0,
                                                          self.card.bounds.size.width * 0.5,
                                                          self.card.bounds.size.height)];
    hl.userInteractionEnabled = NO;
    hl.tag = 9102;
    CAGradientLayer *g = [CAGradientLayer layer];
    g.frame = hl.bounds;
    g.startPoint = CGPointMake(0, 0);
    g.endPoint = CGPointMake(1, 0.3);
    g.colors = @[ (id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor,
                  (id)[[UIColor whiteColor] colorWithAlphaComponent:0.16].CGColor,
                  (id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor ];
    [hl.layer addSublayer:g];
    [self.card addSubview:hl];
    [UIView animateWithDuration:0.5 animations:^{
        hl.frame = CGRectMake(self.card.bounds.size.width, 0,
                              self.card.bounds.size.width * 0.5, self.card.bounds.size.height);
    } completion:^(BOOL f2) {
        [hl removeFromSuperview];
        BHLog(@"[BHVLoc] v30 spec sweep done");
    }];
}

- (void)playExit:(void (^)(void))done {
    //  076ALBUMCITY77 §2：反向 alpha→0、scale→0.94，0.35s，从当前 presentation 值接续，结束才 dismiss。
    CFAbsoluteTime t0 = CFAbsoluteTimeGetCurrent();
    [self stopWaterAndClear];
    [self.card.layer removeAllAnimations];
    [UIView animateWithDuration:0.35 delay:0 options:UIViewAnimationOptionCurveEaseIn | UIViewAnimationOptionBeginFromCurrentState animations:^{
        self.card.transform = CGAffineTransformMakeScale(0.94, 0.94);
        self.card.alpha = 0.0;
    } completion:^(BOOL f) {
        long ms = (long)((CFAbsoluteTimeGetCurrent() - t0) * 1000.0);
        BHLog(@"[BHVLoc] v30 exit done dur=%ldms", ms);
        self.card.transform = CGAffineTransformIdentity;
        if (done) done();
    }];
}

- (void)pressDown:(UIButton *)b {
    [UIView animateWithDuration:0.10 animations:^{
        b.transform = CGAffineTransformMakeScale(0.97, 0.97);
        b.alpha = 0.85;
    }];
}
- (void)pressUp:(UIButton *)b {
    [UIView animateWithDuration:0.20 delay:0 usingSpringWithDamping:0.6 initialSpringVelocity:0.5
                        options:UIViewAnimationOptionCurveEaseOut animations:^{
        b.transform = CGAffineTransformIdentity;
        b.alpha = 1.0;
    } completion:nil];
}

#pragma mark 水面交互（§4 / §6）

- (CGPoint)waterPointFromView:(UIView *)v point:(CGPoint)p {
    return [v convertPoint:p toView:self.water];
}

- (void)splashOnSwitch:(BHVGlassSwitch *)sw {
    if (!self.water) return;
    [self rippleAt:sw.center at:@"switch" rings:4];
    UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [g impactOccurred];
}

- (void)cardTapped:(UITapGestureRecognizer *)g {
    if (!self.water) return;
    CGPoint p = [g locationInView:self.card];
    [self rippleAt:p at:@"tap" rings:3];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceiveTouch:(UITouch *)t {
    UIView *v = t.view;
    if ([g.view isEqual:self.dim]) {
        // 点空白关闭：只接受 card 之外的触摸
        return ![v isDescendantOfView:self.card];
    }
    // card 波纹手势：落在任何 UIControl / 搜索框 / 地图上就不触发，绝不抢触摸
    UIView *p = v;
    while (p && p != self.card) {
        if ([p isKindOfClass:[UIControl class]]) return NO;
        if ([p isKindOfClass:[UISearchBar class]]) return NO;
        if ([p isKindOfClass:[MKMapView class]]) return NO;
        p = p.superview;
    }
    return YES;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    if (g == self.bigMapTap || other == self.bigMapTap) return YES;
    return NO;
}

#pragma mark 交互

- (void)hitLog:(NSString *)name { BHLog(@"[BHVLoc] v30 hit %@ t=%.3f", name, CFAbsoluteTimeGetCurrent()); }

- (NSString *)hitNameForTag:(NSInteger)tag {
    if (tag == 1002) return @"search";
    if (tag == 1003) return @"close";
    if (tag == 1004) return @"fav";
    if (tag == 1005) return @"mapExpand";
    if (tag == 1006) return @"confirm";
    if (tag >= 200 && tag < 204) return [NSString stringWithFormat:@"seg%ld", (long)(tag - 200)];
    return [NSString stringWithFormat:@"tag%ld", (long)tag];
}

- (void)btnDown:(UIButton *)b {
    [self hitLog:[self hitNameForTag:b.tag]];
    [UIView animateWithDuration:0.08 animations:^{
        b.transform = CGAffineTransformMakeScale(0.94, 0.94);
        b.alpha = 0.86;
    }];
    if (b.tag == 1005) {
        [self rippleAt:[b.superview convertPoint:b.center toView:self.card] at:@"tap" rings:3];
    } else if (b.tag >= 200 && b.tag < 204) {
        [self rippleAt:[b.superview convertPoint:b.center toView:self.card] at:@"tap" rings:3];
    } else if (b.tag == 1006) {
        [self rippleAt:b.center at:@"confirm" rings:4];
    }
}

- (void)btnUp:(UIButton *)b {
    [UIView animateWithDuration:0.20 delay:0 usingSpringWithDamping:0.6 initialSpringVelocity:0.5
                        options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState animations:^{
        b.transform = CGAffineTransformIdentity;
        b.alpha = 1.0;
    } completion:nil];
}

- (void)rippleAt:(CGPoint)p at:(NSString *)src rings:(int)n {
    if (!self.water) return;
    [self.water rippleAt:p rings:n];
    BHLog(@"[BHVLoc] v30 ripple at=%@ rings=%d", src ?: @"tap", n);
}

- (void)segTapped:(UIButton *)b {
    NSInteger i = b.tag - 200;
    if (i < 0) i = 0;
    if (i > 3) i = 3;
    if (self.segIndicator && self.segIndicator.superview) {
        CGFloat pw = self.segIndicator.superview.bounds.size.width;
        CGFloat w = (pw - 8) / 4.0;
        [UIView animateWithDuration:0.26 delay:0 usingSpringWithDamping:0.8 initialSpringVelocity:0.4
                            options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState animations:^{
            self.segIndicator.frame = CGRectMake(4 + w * i, 4, w, 28);
        } completion:nil];
    }
    BHVSubKind k = (BHVSubKind)i;
    if (self.subCard) {
        // 同一时刻只开一个：旧气泡先缩回选项，再从新选项冒出
        [self closeSubCard];
        __weak typeof(self) ws = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.27 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            if (!ws.subCard) [ws openSubCard:k];
        });
        return;
    }
    [self openSubCard:k];
}

- (void)searchTapped {
    [self hitLog:@"search"];
    if (self.subCard && self.subKind == BHVSubSearch) {
        [self closeSubCard];
        return;
    }
    if (self.subCard) {
        [self closeSubCard];
        __weak typeof(self) ws = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.27 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            if (!ws.subCard) [ws openSubCard:BHVSubSearch];
        });
        return;
    }
    [self openSubCard:BHVSubSearch];
    BHLog(@"[BHVLoc] v30 searchOpen=1");
}

- (void)showList:(NSString *)key title:(NSString *)t {
    BHVLocListVC *vc = [[BHVLocListVC alloc] initWithStyle:UITableViewStylePlain];
    vc.storeKey = key;
    vc.titleText = t;
    __weak typeof(self) ws = self;
    vc.onPick = ^(double lat, double lng, NSString *name) {
        CLLocationCoordinate2D c = CLLocationCoordinate2DMake(lat, lng);
        [ws.map setRegion:MKCoordinateRegionMakeWithDistance(c, 2000, 2000) animated:YES];
        [ws dropPin:c];
        BHLog(@"[BHVLoc] picked from %@ lat=%.6f lng=%.6f", key, lat, lng);
    };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    [self presentViewController:nav animated:YES completion:nil];
    if (self.water) [self.water disturbAt:CGPointMake(self.card.bounds.size.width / 2, 60) radius:7 strength:3.5f];
}

- (void)askManualLocation {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"手动输入位置"
                                                               message:@"请输入纬度和经度（例如: 39.9042, 116.4074）"
                                                        preferredStyle:UIAlertControllerStyleAlert];
    double la = 0, ln = 0;
    BHVLocGetTarget(&la, &ln);
    if (!BHVLocHasTarget()) { la = self.pickCoord.latitude; ln = self.pickCoord.longitude; }
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"纬度 (-90 ~ 90)";
        tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
        tf.text = [NSString stringWithFormat:@"%.6f", la];
    }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"经度 (-180 ~ 180)";
        tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
        tf.text = [NSString stringWithFormat:@"%.6f", ln];
    }];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) ws = self;
    [ac addAction:[UIAlertAction actionWithTitle:@"确认" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        double vla = ac.textFields.firstObject.text.doubleValue;
        double vln = ac.textFields.lastObject.text.doubleValue;
        if (fabs(vla) > 90.0 || fabs(vln) > 180.0) {
            BHLog(@"[BHVLoc] manual reject lat=%.6f lng=%.6f", vla, vln);
            return;
        }
        CLLocationCoordinate2D c = CLLocationCoordinate2DMake(vla, vln);
        [ws.map setRegion:MKCoordinateRegionMakeWithDistance(c, 2000, 2000) animated:YES];
        [ws dropPin:c];
        BHLog(@"[BHVLoc] manual set lat=%.6f lng=%.6f", vla, vln);
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)askManualAltitude {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"手动输入海拔"
                                                               message:@"请输入海拔高度（单位: 米）"
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"海拔（米）";
        tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
        tf.text = [NSString stringWithFormat:@"%.2f", BHVLocAltitude()];
    }];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) ws = self;
    [ac addAction:[UIAlertAction actionWithTitle:@"确认" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        double v = ac.textFields.firstObject.text.doubleValue;
        BHVLocSetAltitude(v);
        [ws updateInfo];
        BHLog(@"[BHVLoc] altitude set %.2f", v);
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)favTapped {
    [self hitLog:@"fav"];
    if (!self.hasPick) { [self toast:@"请先在地图上选点"]; return; }
    bhv_add(kFavKey, self.pickCoord.latitude, self.pickCoord.longitude,
            self.pickName ?: self.pickAddr, self.pickAddr);
    [self toast:@"已加入收藏夹"];
    UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [g impactOccurred];
    BHLog(@"[BHVLoc] favorite added lat=%.6f lng=%.6f", self.pickCoord.latitude, self.pickCoord.longitude);
}

- (void)closeTapped {
    [self hitLog:@"close"];
    [self playExit:^{ [self dismissViewControllerAnimated:NO completion:nil]; }];
}

- (void)confirmTapped {
    [self hitLog:@"confirm"];
    if (!self.hasPick) { [self toast:@"请先在地图上选点"]; return; }
    double lat = self.pickCoord.latitude, lng = self.pickCoord.longitude;
    BHVLocSetTarget(lat, lng);
    bhv_add(kHistKey, lat, lng, self.pickName ?: self.pickAddr, self.pickAddr);
    if (!BHSwitchEnabled(BHKeyVirtualLocation)) BHSetSwitch(BHKeyVirtualLocation, YES);

    // §6.2：按下水面起波 + 文字变对勾 + 吸回灵动岛
    [self rippleAt:self.confirmBtn.center at:@"confirm" rings:4];
    UIImpactFeedbackGenerator *gv = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy];
    [gv impactOccurred];
    [self.confirmBtn setTitle:@"✓" forState:UIControlStateNormal];
    BHLog(@"[BHVLoc] v30 confirm check (btn -> ✓)");
    BHLog(@"[BHVLoc] confirm lat=%.6f lng=%.6f", lat, lng);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.32 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self playExit:^{
            [self dismissViewControllerAnimated:NO completion:^{ BHVLocBarRefresh(); }];
        }];
    });
}

#pragma mark - 076ALBUMCITY77 地图放大键 → 地图选址放大悬浮卡（复用 self.map）

- (void)expandTapped {
    [self hitLog:@"mapExpand"];
    [self openBigMap];
}

- (UIView *)glassCapsuleWithFrame:(CGRect)f radius:(CGFloat)r {
    UIView *v = [[UIView alloc] initWithFrame:f];
    v.backgroundColor = [UIColor clearColor];
    v.layer.cornerRadius = r;
    v.layer.cornerCurve = kCACornerCurveContinuous;
    v.layer.shadowColor = [UIColor colorWithRed:0.06 green:0.12 blue:0.27 alpha:1].CGColor;
    v.layer.shadowOpacity = 0.22;
    v.layer.shadowOffset = CGSizeMake(0, 10);
    v.layer.shadowRadius = 22;
    v.clipsToBounds = NO;
    @try {
        UIBlurEffect *be = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThickMaterialLight];
        UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:be];
        blur.frame = v.bounds;
        blur.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        blur.userInteractionEnabled = NO;
        blur.layer.cornerRadius = r;
        blur.layer.cornerCurve = kCACornerCurveContinuous;
        blur.clipsToBounds = YES;
        [v addSubview:blur];
        UIView *tint = [[UIView alloc] initWithFrame:blur.bounds];
        tint.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.42];
        tint.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        tint.userInteractionEnabled = NO;
        [blur.contentView addSubview:tint];
    } @catch (NSException *e) {
        v.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.62];
    }
    UIView *hl = [[UIView alloc] initWithFrame:v.bounds];
    hl.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    hl.userInteractionEnabled = NO;
    hl.backgroundColor = [UIColor clearColor];
    hl.layer.cornerRadius = r;
    hl.layer.cornerCurve = kCACornerCurveContinuous;
    hl.layer.borderWidth = 1.4;
    hl.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.9].CGColor;
    [v addSubview:hl];
    return v;
}

- (UIView *)capsuleButton:(NSString *)title frame:(CGRect)f action:(SEL)sel {
    UIView *c = [self glassCapsuleWithFrame:f radius:f.size.height / 2.0];
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = c.bounds;
    b.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    b.backgroundColor = [UIColor clearColor];
    [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:[UIColor colorWithWhite:0.15 alpha:1] forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightBold];
    [b addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
    [b addTarget:self action:@selector(capBtnDown:) forControlEvents:UIControlEventTouchDown];
    [b addTarget:self action:@selector(capBtnUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [c addSubview:b];
    return c;
}

- (void)capBtnDown:(UIButton *)b {
    [UIView animateWithDuration:0.08 animations:^{ b.transform = CGAffineTransformMakeScale(0.94, 0.94); b.alpha = 0.86; }];
}
- (void)capBtnUp:(UIButton *)b {
    [UIView animateWithDuration:0.2 delay:0 usingSpringWithDamping:0.6 initialSpringVelocity:0.5
                        options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{ b.transform = CGAffineTransformIdentity; b.alpha = 1.0; } completion:nil];
}

// 地图选址放大悬浮卡玻璃：与主面板同款微透折射（ultraThin 0.62 + 白渐变 0.30/0.10/0.20 + 反射 + 色散边）
- (UIView *)microGlassCardWithFrame:(CGRect)f radius:(CGFloat)r {
    UIView *card = [[UIView alloc] initWithFrame:f];
    card.backgroundColor = [UIColor clearColor];
    card.layer.cornerRadius = r;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.shadowColor = [UIColor colorWithRed:0.06 green:0.12 blue:0.27 alpha:1].CGColor;
    card.layer.shadowOpacity = 0.32;
    card.layer.shadowOffset = CGSizeMake(0, 22);
    card.layer.shadowRadius = 44;

    UIView *glass = [[UIView alloc] initWithFrame:card.bounds];
    glass.backgroundColor = [UIColor clearColor];
    glass.layer.cornerRadius = r;
    glass.layer.cornerCurve = kCACornerCurveContinuous;
    glass.clipsToBounds = YES;
    glass.userInteractionEnabled = NO;
    glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [card addSubview:glass];

    BOOL blurOK = NO;
    @try {
        UIBlurEffect *be = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight];
        UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:be];
        blur.frame = glass.bounds;
        blur.userInteractionEnabled = NO;
        blur.alpha = 0.62;
        blur.layer.cornerRadius = r;
        blur.layer.cornerCurve = kCACornerCurveContinuous;
        blur.clipsToBounds = YES;
        blur.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [glass addSubview:blur];
        blurOK = YES;
    } @catch (__unused NSException *e) { blurOK = NO; }
    @try {
        CAGradientLayer *tg = [CAGradientLayer layer];
        tg.frame = glass.bounds;
        tg.cornerRadius = r;
        tg.colors = @[ (id)[[UIColor whiteColor] colorWithAlphaComponent:0.30].CGColor,
                       (id)[[UIColor whiteColor] colorWithAlphaComponent:0.10].CGColor,
                       (id)[[UIColor whiteColor] colorWithAlphaComponent:0.20].CGColor ];
        tg.locations = @[ @0.0, @0.45, @1.0 ];
        tg.startPoint = CGPointMake(0.0, 0.0);
        tg.endPoint = CGPointMake(0.75, 1.0);
        tg.name = @"bhvBigTint";
        [glass.layer addSublayer:tg];
    } @catch (__unused NSException *e) {}
    @try {
        CAGradientLayer *rf = [CAGradientLayer layer];
        rf.frame = glass.bounds;
        rf.cornerRadius = r;
        rf.colors = @[ (id)[[UIColor whiteColor] colorWithAlphaComponent:0.28].CGColor,
                       (id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor,
                       (id)[[UIColor whiteColor] colorWithAlphaComponent:0.14].CGColor ];
        rf.locations = @[ @0.0, @0.55, @1.0 ];
        rf.startPoint = CGPointMake(0.0, 0.0);
        rf.endPoint = CGPointMake(1.0, 1.0);
        rf.name = @"bhvBigReflect";
        [glass.layer addSublayer:rf];
    } @catch (__unused NSException *e) {}
    bhv_applyEdgeFringe(card, r);
    BHLog(@"[BHVLoc] v30 mapbig glass route=%@ blur=%@ tint=0.20 alpha=0.62",
          blurOK ? @"blur-ultraThin" : @"gradient",
          blurOK ? @"ultraThin" : @"none");
    return card;
}

- (void)openBigMap {
    if (self.bigOverlay) return;
    if (self.subCard) [self closeSubCard];
    CGSize vs = self.view.bounds.size;
    CGFloat W = vs.width, H = vs.height;
    CGFloat topInset = 20, botInset = 0;
    if ([self.view respondsToSelector:@selector(safeAreaInsets)]) {
        topInset = self.view.safeAreaInsets.top;
        botInset = self.view.safeAreaInsets.bottom;
    }
    UIWindow *w0 = self.view.window;
    if (w0) {
        topInset = MAX(topInset, w0.safeAreaInsets.top);
        botInset = MAX(botInset, w0.safeAreaInsets.bottom);
    }
    if (botInset < 1 && H >= 812) botInset = 34;

    double la = 31.2304, ln = 121.4737;
    if (self.hasPick) {
        la = self.pickCoord.latitude;
        ln = self.pickCoord.longitude;
    } else if (BHVLocHasTarget()) {
        BHVLocGetTarget(&la, &ln);
    }
    BHLog(@"[BHVLoc] v30 mapbig open lat=%.6f lng=%.6f", la, ln);

    self.bigOrigCoord = self.hasPick ? self.pickCoord : CLLocationCoordinate2DMake(la, ln);
    self.bigOrigHasPick = self.hasPick;
    self.bigOrigName = self.pickName;
    self.bigOrigAddr = self.pickAddr;

    self.card.hidden = YES;
    UIView *ov = [[UIView alloc] initWithFrame:self.view.bounds];
    ov.backgroundColor = [UIColor clearColor];
    ov.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:ov];
    self.bigOverlay = ov;

    CGFloat CW = MIN(340.0, W - 24.0);
    CGFloat cardX = (W - CW) / 2.0;
    CGFloat cardY = topInset + 30.0;
    CGFloat fixedH = 54.0 + 12.0 + 46.0 + 10.0 + 36.0 + 14.0;
    CGFloat maxCardH = H - cardY - 20.0;
    CGFloat mapH = 380.0;
    if (fixedH + mapH > maxCardH) mapH = MAX(180.0, maxCardH - fixedH);
    CGFloat cardH = fixedH + mapH;
    UIView *bigCard = [self microGlassCardWithFrame:CGRectMake(cardX, cardY, CW, cardH) radius:34.0];
    [ov addSubview:bigCard];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(14, 12, CW - 70, 26)];
    title.text = @"地图选址";
    title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightHeavy];
    title.textColor = [UIColor labelColor];
    bhv_textShadow(title);
    [bigCard addSubview:title];

    UIButton *collapse = [UIButton buttonWithType:UIButtonTypeSystem];
    collapse.frame = CGRectMake(CW - 14 - 34, 10, 34, 34);
    collapse.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.5];
    collapse.layer.cornerRadius = 17;
    collapse.layer.borderWidth = 1.0;
    collapse.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.85].CGColor;
    UIImage *cimg = [UIImage systemImageNamed:@"arrow.down.right.and.arrow.up.left"];
    if (!cimg) cimg = [UIImage systemImageNamed:@"arrow.up.left.and.arrow.down.right"];
    if (!cimg) cimg = [UIImage systemImageNamed:@"xmark"];
    if (cimg) [collapse setImage:cimg forState:UIControlStateNormal];
    collapse.tintColor = [UIColor labelColor];
    [collapse addTarget:self action:@selector(bigMapCancelTapped) forControlEvents:UIControlEventTouchUpInside];
    [collapse addTarget:self action:@selector(capBtnDown:) forControlEvents:UIControlEventTouchDown];
    [collapse addTarget:self action:@selector(capBtnUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [bigCard addSubview:collapse];

    UIView *mapBox = [[UIView alloc] initWithFrame:CGRectMake(14, 54, CW - 28, mapH)];
    mapBox.backgroundColor = [UIColor clearColor];
    mapBox.layer.cornerRadius = 26;
    mapBox.layer.cornerCurve = kCACornerCurveContinuous;
    mapBox.clipsToBounds = YES;
    [bigCard addSubview:mapBox];
    self.bigMapBox = mapBox;

    // 复用主面板同一地图视图 self.map（同源坐标/图钉/代理/逆地理）
    self.bigMapIndex = [self.card.subviews indexOfObject:self.map];
    if (self.bigMapIndex == NSNotFound || self.bigMapIndex < 0) self.bigMapIndex = 0;
    [self.map removeFromSuperview];
    self.map.frame = mapBox.bounds;
    self.map.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.map.layer.cornerRadius = 26;
    self.map.layer.cornerCurve = kCACornerCurveContinuous;
    self.map.clipsToBounds = YES;
    [mapBox addSubview:self.map];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(bigMapTapped:)];
    tap.cancelsTouchesInView = NO;
    tap.delegate = self;
    [self.map addGestureRecognizer:tap];
    self.bigMapTap = tap;

    UIView *tagBg = [self glassCapsuleWithFrame:CGRectMake(10, mapH - 34, 186, 24) radius:12];
    UILabel *tagL = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 186, 24)];
    tagL.text = @"拖动平移 · 双指缩放 · 点按选址";
    tagL.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightBold];
    tagL.textColor = [UIColor colorWithWhite:0.2 alpha:1];
    tagL.textAlignment = NSTextAlignmentCenter;
    [tagBg addSubview:tagL];
    [mapBox addSubview:tagBg];

    NSString *addrText = @"已选位置";
    if (self.hasPick) {
        addrText = self.pickAddr.length ? self.pickAddr : (self.pickName.length ? self.pickName : @"已选位置");
    } else if (BHVLocHasTarget()) {
        addrText = @"当前选点";
    }
    NSString *coordText = [NSString stringWithFormat:@"%.6f, %.6f", la, ln];
    CGFloat addrW = [addrText sizeWithAttributes:@{ NSFontAttributeName: [UIFont systemFontOfSize:12.5 weight:UIFontWeightBold] }].width;
    CGFloat coordW = [coordText sizeWithAttributes:@{ NSFontAttributeName: [UIFont systemFontOfSize:10] }].width;
    CGFloat infoW = MAX(addrW, coordW) + 34.0;
    if (infoW < 150.0) infoW = 150.0;
    if (infoW > CW - 40.0) infoW = CW - 40.0;
    CGFloat infoH = 46.0;
    CGFloat infoY = 54.0 + mapH + 12.0;
    UIView *info = [self glassCapsuleWithFrame:CGRectMake((CW - infoW) / 2.0, infoY, infoW, infoH)
                                        radius:infoH / 2.0];
    self.bigAddrLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, 6, infoW - 24, 18)];
    self.bigAddrLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightBold];
    self.bigAddrLabel.textColor = [UIColor labelColor];
    self.bigAddrLabel.textAlignment = NSTextAlignmentCenter;
    self.bigAddrLabel.adjustsFontSizeToFitWidth = YES;
    self.bigAddrLabel.minimumScaleFactor = 0.78;
    self.bigAddrLabel.text = addrText;
    [info addSubview:self.bigAddrLabel];
    self.bigCoordLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, 24, infoW - 24, 14)];
    self.bigCoordLabel.font = [UIFont systemFontOfSize:10];
    self.bigCoordLabel.textColor = [UIColor secondaryLabelColor];
    self.bigCoordLabel.textAlignment = NSTextAlignmentCenter;
    self.bigCoordLabel.text = coordText;
    [info addSubview:self.bigCoordLabel];
    [bigCard addSubview:info];

    CGFloat btnY = infoY + infoH + 10.0;
    CGFloat bwid = 78.0, bhgt = 36.0, bgap = 10.0;
    [bigCard addSubview:[self capsuleButton:@"取消"
                                      frame:CGRectMake(CW / 2.0 - bwid - bgap / 2.0, btnY, bwid, bhgt)
                                     action:@selector(bigMapCancelTapped)]];
    [bigCard addSubview:[self capsuleButton:@"确认"
                                      frame:CGRectMake(CW / 2.0 + bgap / 2.0, btnY, bwid, bhgt)
                                     action:@selector(bigMapConfirmTapped)]];
}

- (void)updateBigLabels {
    if (!self.bigOverlay) return;
    if (!self.hasPick) return;
    self.bigCoordLabel.text = [NSString stringWithFormat:@"%.6f, %.6f",
                               self.pickCoord.latitude, self.pickCoord.longitude];
    NSString *a = self.pickAddr.length ? self.pickAddr
                  : (self.pickName.length ? self.pickName : @"已选位置");
    self.bigAddrLabel.text = a;
}

- (void)bigMapTapped:(UITapGestureRecognizer *)g {
    if (!self.map) return;
    CGPoint p = [g locationInView:self.map];
    CLLocationCoordinate2D c = [self.map convertPoint:p toCoordinateFromView:self.map];
    self.pickAddr = @"";
    [self dropPin:c];
    BHLog(@"[BHVLoc] v30 mapbig pick lat=%.6f lng=%.6f", c.latitude, c.longitude);
}

- (void)restoreBigMapSnapshot {
    if (self.pickAnno) { [self.map removeAnnotation:self.pickAnno]; self.pickAnno = nil; }
    self.pickCoord = self.bigOrigCoord;
    self.hasPick = self.bigOrigHasPick;
    self.pickName = self.bigOrigName;
    self.pickAddr = self.bigOrigAddr;
    if (self.bigOrigHasPick) {
        MKPointAnnotation *a = [[MKPointAnnotation alloc] init];
        a.coordinate = self.bigOrigCoord;
        self.pickAnno = a;
        [self.map addAnnotation:a];
    }
    [self updateInfo];
}

- (void)dismissBigMap {
    UIView *ov = self.bigOverlay;
    if (!ov) return;
    self.bigOverlay = nil;
    if (self.bigMapTap) {
        [self.map removeGestureRecognizer:self.bigMapTap];
        self.bigMapTap = nil;
    }
    [self.map removeFromSuperview];
    self.map.autoresizingMask = UIViewAutoresizingNone;
    self.map.layer.cornerRadius = 26;
    self.map.layer.cornerCurve = kCACornerCurveContinuous;
    self.map.clipsToBounds = YES;
    NSInteger idx = self.bigMapIndex;
    if (idx < 0) idx = 0;
    if (idx > (NSInteger)self.card.subviews.count) idx = (NSInteger)self.card.subviews.count;
    [self.card insertSubview:self.map atIndex:(NSUInteger)idx];
    [self layoutCardForce:YES];
    self.card.hidden = NO;
    self.card.alpha = 1.0;
    self.card.transform = CGAffineTransformIdentity;
    [ov removeFromSuperview];
    self.bigMapBox = nil;
    self.bigAddrLabel = nil;
    self.bigCoordLabel = nil;
    BHLog(@"[BHVLoc] v30 mapbig close");
}

- (void)bigMapCancelTapped {
    BHLog(@"[BHVLoc] v30 mapbig cancel");
    [self restoreBigMapSnapshot];
    [self dismissBigMap];
}

- (void)bigMapConfirmTapped {
    double lat = self.hasPick ? self.pickCoord.latitude : self.bigOrigCoord.latitude;
    double lng = self.hasPick ? self.pickCoord.longitude : self.bigOrigCoord.longitude;
    BHLog(@"[BHVLoc] v30 mapbig confirm lat=%.6f lng=%.6f", lat, lng);
    BHVLocSetTarget(lat, lng);
    if (!self.hasPick) {
        self.pickCoord = CLLocationCoordinate2DMake(lat, lng);
        self.hasPick = YES;
    }
    [self updateInfo];
    extern void BHVLocBarSetVirtualAddr(double lat, double lng, NSString *src);
    BHVLocBarSetVirtualAddr(lat, lng, @"mapbig");
    [self dismissBigMap];
}

- (void)toast:(NSString *)m {
    BHLog(@"[BHVLoc] toast %@", m);
    UILabel *t = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, self.card.bounds.size.width - 60, 38)];
    t.text = m;
    t.textAlignment = NSTextAlignmentCenter;
    t.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    t.textColor = [UIColor whiteColor];
    t.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.72];
    t.layer.cornerRadius = 19;
    t.clipsToBounds = YES;
    t.center = CGPointMake(self.card.bounds.size.width / 2.0, self.card.bounds.size.height - 96);
    t.alpha = 0.0;
    [self.card addSubview:t];
    t.transform = CGAffineTransformMakeTranslation(0, 12);
    [UIView animateWithDuration:0.22 animations:^{
        t.alpha = 1.0; t.transform = CGAffineTransformIdentity;
    } completion:^(BOOL f) {
        [UIView animateWithDuration:0.22 delay:1.3 options:0 animations:^{ t.alpha = 0.0; }
                         completion:^(BOOL f2) { [t removeFromSuperview]; }];
    }];
}

#pragma mark 搜索

- (void)searchBarSearchButtonClicked:(UISearchBar *)sb {
    [sb resignFirstResponder];
    NSString *q = sb.text;
    if (!q.length) return;
    if (sb == self.subSearch) {
        BHLog(@"[BHVLoc] v30 subcard search q=%@", q);
        __weak typeof(self) ws = self;
        [self.geocoder geocodeAddressString:q completionHandler:^(NSArray<CLPlacemark *> *marks, NSError *e) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!ws.subTable) return;
                NSMutableArray *arr = [NSMutableArray array];
                for (CLPlacemark *p in marks) {
                    CLLocationCoordinate2D c = p.location.coordinate;
                    NSMutableArray *parts = [NSMutableArray array];
                    if (p.locality.length) [parts addObject:p.locality];
                    if (p.subLocality.length) [parts addObject:p.subLocality];
                    if (p.thoroughfare.length) [parts addObject:p.thoroughfare];
                    if (!parts.count && p.name.length) [parts addObject:p.name];
                    NSString *a = [parts componentsJoinedByString:@" "];
                    if (!a.length) a = q;
                    [arr addObject:@{ @"lat": @(c.latitude), @"lng": @(c.longitude),
                                      @"addr": a, @"name": p.name ?: q }];
                }
                ws.subItems = arr;
                [ws.subTable reloadData];
                [ws relayoutBubbleTable];
                BHLog(@"[BHVLoc] v30 subcard search results=%lu", (unsigned long)arr.count);
            });
        }];
        return;
    }
    BHLog(@"[BHVLoc] geocode search %@", q);
    __weak typeof(self) ws = self;
    [self.geocoder geocodeAddressString:q completionHandler:^(NSArray<CLPlacemark *> *marks, NSError *e) {
        if (!marks.count) {
            dispatch_async(dispatch_get_main_queue(), ^{ [ws toast:@"没找到这个地址"]; });
            return;
        }
        CLPlacemark *p = marks.firstObject;
        CLLocationCoordinate2D c = p.location.coordinate;
        dispatch_async(dispatch_get_main_queue(), ^{
            [ws.map setRegion:MKCoordinateRegionMakeWithDistance(c, 2000, 2000) animated:YES];
            [ws dropPin:c];
            ws.pickName = q;
            [ws updateInfo];
        });
    }];
}

#pragma mark 地图

- (void)dropPin:(CLLocationCoordinate2D)c {
    if (self.pickAnno) [self.map removeAnnotation:self.pickAnno];
    self.pickAnno = [[MKPointAnnotation alloc] init];
    self.pickAnno.coordinate = c;
    [self.map addAnnotation:self.pickAnno];
    self.pickCoord = c;
    self.hasPick = YES;
    [self updateInfo];
    [self updateBigLabels];

    CLLocation *loc = [[CLLocation alloc] initWithLatitude:c.latitude longitude:c.longitude];
    __weak typeof(self) ws = self;
    [self.geocoder reverseGeocodeLocation:loc completionHandler:^(NSArray<CLPlacemark *> *marks, NSError *err) {
        NSString *a = @"";
        if (marks.count) {
            CLPlacemark *p = marks.firstObject;
            NSMutableArray *parts = [NSMutableArray array];
            if (p.locality.length) [parts addObject:p.locality];
            if (p.subLocality.length) [parts addObject:p.subLocality];
            if (p.thoroughfare.length) [parts addObject:p.thoroughfare];
            if (!parts.count && p.name.length) [parts addObject:p.name];
            a = [parts componentsJoinedByString:@" "];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            ws.pickAddr = a;
            [ws updateInfo];
            [ws updateBigLabels];
            BHLog(@"[BHVLoc] reverse geocode lat=%.6f lng=%.6f addr=%@", c.latitude, c.longitude, a);
        });
    }];
}

- (void)updateInfo {
    double alt = BHVLocAltitude();
    if (self.hasPick) {
        // §5：坐标滚动更新（数字变化有过渡）
        self.coordLabel.text = [NSString stringWithFormat:@"%.6f, %.6f · %.2f 米",
                                self.pickCoord.latitude, self.pickCoord.longitude, alt];
        self.addrLabel.text = self.pickAddr.length ? self.pickAddr
                              : (self.pickName.length ? self.pickName : @"选点中…");
    } else {
        self.coordLabel.text = [NSString stringWithFormat:@"- · %.2f 米", alt];
        self.addrLabel.text = @"-";
    }
    self.coordLabel.alpha = 0.35;
    [UIView animateWithDuration:0.22 animations:^{ self.coordLabel.alpha = 1.0; }];
}

- (void)mapLongPress:(UILongPressGestureRecognizer *)g {
    if (g.state == UIGestureRecognizerStateBegan) [self hitLog:@"map"];
    if (g.state != UIGestureRecognizerStateBegan) return;
    CGPoint p = [g locationInView:self.map];
    CLLocationCoordinate2D c = [self.map convertPoint:p toCoordinateFromView:self.map];
    // §5：点地图位置也要起波
    if (self.water) [self.water disturbAt:[self.map convertPoint:p toView:self.card] radius:7 strength:5.5f];
    [self dropPin:c];
    BHLog(@"[BHVLoc] v30 map long-press lat=%.6f lng=%.6f", c.latitude, c.longitude);
}

// §5：图钉弧线跳 + 落地压扁回弹 + 双圈涟漪
- (void)mapView:(MKMapView *)mv didAddAnnotationViews:(NSArray<MKAnnotationView *> *)views {
    for (MKAnnotationView *v in views) {
        if (![v.annotation isKindOfClass:[MKPointAnnotation class]]) continue;
        v.transform = CGAffineTransformMakeTranslation(0, -60);
        v.alpha = 0.0;
        [UIView animateWithDuration:0.32 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
            v.transform = CGAffineTransformMakeScale(1.06, 0.94);
            v.alpha = 1.0;
        } completion:^(BOOL f) {
            [UIView animateWithDuration:0.26 delay:0 usingSpringWithDamping:0.55 initialSpringVelocity:0.8
                                options:UIViewAnimationOptionCurveEaseOut animations:^{
                v.transform = CGAffineTransformIdentity;
            } completion:nil];
        }];
    }
}

- (MKAnnotationView *)mapView:(MKMapView *)mv viewForAnnotation:(id<MKAnnotation>)anno {
    if (![anno isKindOfClass:[MKPointAnnotation class]]) return nil;
    static NSString *rid = @"bhvpin20";
    MKAnnotationView *v = [mv dequeueReusableAnnotationViewWithIdentifier:rid];
    if (!v) {
        v = [[MKAnnotationView alloc] initWithAnnotation:anno reuseIdentifier:rid];
        v.canShowCallout = NO;
        CGFloat w = 24, h = 34;
        UIView *pin = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, h)];
        UIView *body = [[UIView alloc] initWithFrame:CGRectMake(6, 0, 12, 12)];
        body.backgroundColor = [UIColor colorWithRed:0.85 green:0.05 blue:0.03 alpha:1];
        body.layer.cornerRadius = 6;
        [pin addSubview:body];
        UIView *hi = [[UIView alloc] initWithFrame:CGRectMake(9, 3, 5, 4)];
        hi.backgroundColor = [UIColor whiteColor];
        hi.alpha = 0.85;
        hi.layer.cornerRadius = 2.5;
        [pin addSubview:hi];
        UIView *tip = [[UIView alloc] initWithFrame:CGRectMake(8, 21, 8, 8)];
        tip.backgroundColor = [UIColor colorWithRed:0.85 green:0.05 blue:0.03 alpha:1];
        tip.transform = CGAffineTransformMakeRotation(M_PI / 4);
        [pin addSubview:tip];
        UIView *stem = [[UIView alloc] initWithFrame:CGRectMake(11, 11, 2, 12)];
        stem.backgroundColor = [UIColor colorWithRed:0.85 green:0.05 blue:0.03 alpha:1];
        [pin addSubview:stem];
        UIGraphicsBeginImageContextWithOptions(pin.bounds.size, NO, 0);
        [pin.layer renderInContext:UIGraphicsGetCurrentContext()];
        UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
        v.image = img;
        v.centerOffset = CGPointMake(0, -17);
    }
    v.annotation = anno;
    return v;
}

@end

#pragma mark - 对外

void BHVLocPanelShow(void) {
    UIWindow *kw = [UIApplication sharedApplication].keyWindow;
    if (!kw) { for (UIWindow *w in [UIApplication sharedApplication].windows) { if (w.isKeyWindow) { kw = w; break; } } }
    if (!kw) kw = [UIApplication sharedApplication].windows.firstObject;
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
    if (!top) { BHLog(@"[BHVLoc] v30 panel no top VC"); return; }
    if (top.presentedViewController) {
        BHLog(@"[BHVLoc] v30 dismiss existing %@", NSStringFromClass([top.presentedViewController class]));
        [top dismissViewControllerAnimated:NO completion:nil];
    }
    BHVLocPanelVC *vc = [[BHVLocPanelVC alloc] init];
    // 076ALBUMCITY77 §2.1.4：glassMode 不许在 present 之后立刻读（那时 viewDidLoad 可能还没跑完，
    //  EXP22 就是这样把 "?"/"none" 当成结果打出去的）。结果统一在 completion 里打。
    [top presentViewController:vc animated:NO completion:^{
        BHLog(@"[BHVLoc] v30 panel present ok=1 topVC=%@ glass=%@",
              NSStringFromClass([top class]), vc.glassMode ?: @"pending");
    }];
    BHLog(@"[BHVLoc] v21 water route=%@", vc.water.route ?: @"cpu");
}

void BHVLocPanelInstall(void) {
    BHLog(@"[BHVLoc] v30 panel install build=076ALBUMCITY77 hasTarget=%d target=%@",
          (int)BHVLocHasTarget(), BHVLocTargetText());
}
// EXP67: 导出虚拟面板水面/高光扫本体，供痒面板原样复用（算法参数一字不改）
UIView *BHVLocMakeWaterView(CGRect frame, CGFloat radius){
    BHVWaterView *w = [[BHVWaterView alloc] initWithFrame:frame];
    w.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    w.layer.cornerRadius = radius;
    w.layer.cornerCurve = kCACornerCurveContinuous;
    w.clipsToBounds = YES;
    w.userInteractionEnabled = NO;
    return w;
}
void BHVLocWaterRipple(UIView *water, CGPoint pt, int rings){
    if ([water isKindOfClass:[BHVWaterView class]]) [(BHVWaterView *)water rippleAt:pt rings:rings];
}
void BHVLocWaterStop(UIView *water){
    if ([water isKindOfClass:[BHVWaterView class]]) [(BHVWaterView *)water stopAll];
}
void BHVLocApplyTextShadow(UILabel *l){ bhv_textShadow(l); }
UIControl *BHVLocMakeGlassSwitch(BOOL on, void (^onChange)(BOOL), void (^onTouchDown)(void)){
    BHVGlassSwitch *sw=[[BHVGlassSwitch alloc] initWithFrame:CGRectMake(0,0,54,32)];
    sw.on=on; sw.onChange=onChange; sw.onTouchDown=onTouchDown;
    return sw;
}
void BHVLocSweepOnce(UIView *card){
    if (!card) return;
    UIView *hl = [[UIView alloc] initWithFrame:CGRectMake(-card.bounds.size.width * 0.5, 0,
                                                          card.bounds.size.width * 0.5,
                                                          card.bounds.size.height)];
    hl.userInteractionEnabled = NO;
    hl.tag = 9102;
    hl.layer.cornerRadius = card.layer.cornerRadius;
    hl.clipsToBounds = YES;
    CAGradientLayer *g = [CAGradientLayer layer];
    g.frame = hl.bounds;
    g.startPoint = CGPointMake(0, 0);
    g.endPoint = CGPointMake(1, 0.3);
    g.colors = @[ (id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor,
                  (id)[[UIColor whiteColor] colorWithAlphaComponent:0.16].CGColor,
                  (id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor ];
    [hl.layer addSublayer:g];
    // 裁剪容器：高光只扫面板内
    UIView *clip = [[UIView alloc] initWithFrame:card.bounds];
    clip.userInteractionEnabled = NO;
    clip.backgroundColor = [UIColor clearColor];
    clip.layer.cornerRadius = card.layer.cornerRadius;
    clip.layer.cornerCurve = kCACornerCurveContinuous;
    clip.clipsToBounds = YES;
    clip.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [clip addSubview:hl];
    [card addSubview:clip];
    [UIView animateWithDuration:0.5 animations:^{
        hl.frame = CGRectMake(card.bounds.size.width, 0,
                              card.bounds.size.width * 0.5, card.bounds.size.height);
    } completion:^(BOOL f2) {
        [clip removeFromSuperview];
        BHLog(@"[BHVLoc] v67 spec sweep done (target panel)");
    }];
}

#pragma mark - 076ALBUMCITY116 追踪面板（空壳）
// 规格：v6 定版预览。布局为追踪自己的（标题+未接入徽标+状态副文+底部四行开关）；
// 材质/面板动效/触摸动效与虚拟定位面板同源：玻璃 bhv_makeGlass、边缘色散
// bhv_applyEdgeFringe、水面 BHVWaterView、玻璃开关 BHVGlassSwitch、高光 BHVLocSweepOnce。
// 开关只存本地偏好并提示未接入；三模式互斥，fold 独立默认关。

static NSString *const kBHTrackModeKeys[3] = {
    @"BHTrackModeLocation", @"BHTrackModePhysical", @"BHTrackModeInstant"
};
static NSString *const kBHTrackFoldKey = @"BHTrackFoldCoord";
static void bh_track_home_refresh_all(void); // EXP82：开关变化后刷新主页单按钮

@interface BHTrackPanelController : NSObject <UIGestureRecognizerDelegate>
@property (nonatomic, strong) UIView *overlay;
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UIView *water;
@property (nonatomic, strong) UILabel *toast;
@property (nonatomic, strong) NSMutableArray<BHVGlassSwitch *> *switches;
@property (nonatomic, assign) BOOL closing;
@property (nonatomic, copy) NSString *trackUID;
@property (nonatomic, assign) double startDistance;
@property (nonatomic, assign) double resultLat, resultLng, resultResidual, resultRealDist;
@property (nonatomic, assign) NSInteger resultProbes;
@property (nonatomic, assign) NSTimeInterval resultElapsed;
@property (nonatomic, assign) BOOL resultValid;
@property (nonatomic, strong) UILabel *statLabel;
@property (nonatomic, strong) UILabel *coordLabel;
@property (nonatomic, strong) UIButton *locateBtn;
- (void)show;
- (void)close;
@end

@implementation BHTrackPanelController

- (UIWindow *)keyWindow {
    UIWindow *kw = [UIApplication sharedApplication].keyWindow;
    if (!kw) {
        for (UIWindow *w in [UIApplication sharedApplication].windows) {
            if (w.isKeyWindow) { kw = w; break; }
        }
    }
    if (!kw) kw = [UIApplication sharedApplication].windows.firstObject;
    return kw;
}

- (void)showToast:(NSString *)text {
    self.toast.text = text;
    [self.toast sizeToFit];
    CGRect f = self.toast.frame;
    f.size.width += 32;
    f.size.height = 32;
    f.origin.x = (self.overlay.bounds.size.width - f.size.width) / 2.0;
    f.origin.y = self.overlay.bounds.size.height - 76 - 32;
    self.toast.frame = f;
    [UIView animateWithDuration:0.22 animations:^{ self.toast.alpha = 1.0; } completion:^(BOOL fin) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.3 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [UIView animateWithDuration:0.22 animations:^{ self.toast.alpha = 0.0; }];
        });
    }];
}

- (void)persistSwitchAtIndex:(NSInteger)idx on:(BOOL)on {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if (idx < 3) {
        for (NSInteger i = 0; i < 3; i++) {
            BOOL v = (i == idx) ? on : NO;
            if (on || i == idx) [d setBool:v forKey:kBHTrackModeKeys[i]];
        }
    } else {
        [d setBool:on forKey:kBHTrackFoldKey];
    }
    [d synchronize];
}

- (void)switchChangedAtIndex:(NSInteger)idx on:(BOOL)on {
    BHLog(@"[BHTrack] 入口 switch idx=%ld on=%d", (long)idx, on ? 1 : 0);
    NSArray<NSString *> *names = @[@"位置追踪", @"物理追踪", @"快速定位", @"fold 精确坐标"];
    if (idx < 3 && on) {
        for (NSInteger i = 0; i < 3; i++) {
            if (i != idx && self.switches[i].on) [self.switches[i] setOn:NO animated:YES];
        }
    }
    [self persistSwitchAtIndex:idx on:on];
    bh_track_home_refresh_all(); // EXP82：主页只出现开启模式的按钮
    [self showToast:on ? [NSString stringWithFormat:@"已切换「%@」 · 去主页点追踪按钮", names[idx]]
                     : [NSString stringWithFormat:@"已关闭「%@」", names[idx]]];
}

- (void)close {
    BHLog(@"[BHTrack] 入口 close");
    if (self.closing || !self.overlay) return;
    self.closing = YES;
    BHVLocWaterStop(self.water);
    [self.card.layer removeAllAnimations];
    __weak typeof(self) ws = self;
    [UIView animateWithDuration:0.35 delay:0
                        options:UIViewAnimationOptionCurveEaseIn | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        ws.card.transform = CGAffineTransformMakeScale(0.94, 0.94);
        ws.card.alpha = 0.0;
    } completion:^(BOOL fin) {
        [ws.overlay removeFromSuperview];
        ws.overlay = nil;
        ws.card = nil;
        ws.water = nil;
        ws.toast = nil;
        [ws.switches removeAllObjects];
        ws.closing = NO;
    }];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceiveTouch:(UITouch *)t {
    if (g.view == self.overlay) {
        return ![t.view isDescendantOfView:self.card];
    }
    UIView *p = t.view;
    while (p && p != self.card) {
        if ([p isKindOfClass:[UIControl class]]) return NO;
        p = p.superview;
    }
    return YES;
}

- (void)overlayTapped:(UITapGestureRecognizer *)g {
    BHLog(@"[BHTrack] 入口 overlayTap");
    [self close];
}

- (void)cardTapped:(UITapGestureRecognizer *)g {
    BHLog(@"[BHTrack] 入口 cardTap");
    CGPoint p = [g locationInView:self.card];
    BHVLocWaterRipple(self.water, p, 3);
}

- (void)closeTapped:(UIButton *)b {
    BHLog(@"[BHTrack] 入口 closeBtn");
    [self close];
}

- (void)btnDown:(UIButton *)b {
    [UIView animateWithDuration:0.08 animations:^{
        b.transform = CGAffineTransformMakeScale(0.94, 0.94);
        b.alpha = 0.86;
    }];
}

- (void)btnUp:(UIButton *)b {
    [UIView animateWithDuration:0.20 delay:0 usingSpringWithDamping:0.6 initialSpringVelocity:0.5
                        options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        b.transform = CGAffineTransformIdentity;
        b.alpha = 1.0;
    } completion:nil];
}

- (void)show {
    BHLog(@"[BHTrack] 入口 show build=076ALBUMCITY116");
    BHLog(@"[BHTrack] build=076ALBUMCITY116");
    if (self.overlay) return;
    UIWindow *kw = [self keyWindow];
    if (!kw) { BHLog(@"[BHTrack] show fail noWindow=1"); return; }

    self.switches = [NSMutableArray array];
    self.overlay = [[UIView alloc] initWithFrame:kw.bounds];
    self.overlay.backgroundColor = [UIColor clearColor];
    self.overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    UITapGestureRecognizer *blankTap = [[UITapGestureRecognizer alloc]
        initWithTarget:self action:@selector(overlayTapped:)];
    blankTap.delegate = self;
    [self.overlay addGestureRecognizer:blankTap];
    [kw addSubview:self.overlay];

    CGFloat cardW = MIN(300.0, kw.bounds.size.width - 20.0);
    CGFloat cardH = 275.0;
    CGFloat cardX = (kw.bounds.size.width - cardW) / 2.0;
    CGFloat cardY = (kw.bounds.size.height - cardH) / 2.0;
    self.card = [[UIView alloc] initWithFrame:CGRectMake(cardX, cardY, cardW, cardH)];
    self.card.backgroundColor = [UIColor clearColor];
    self.card.layer.cornerRadius = 38;
    self.card.layer.cornerCurve = kCACornerCurveContinuous;
    self.card.clipsToBounds = NO;
    self.card.layer.shadowColor = [UIColor colorWithRed:0.06 green:0.12 blue:0.27 alpha:1].CGColor;
    self.card.layer.shadowOpacity = 0.32;
    self.card.layer.shadowOffset = CGSizeMake(0, 22);
    self.card.layer.shadowRadius = 44;
    [self.overlay addSubview:self.card];

    NSString *glassMode = nil;
    UIView *glass = BHVLocMakeGlass(38, &glassMode);
    glass.frame = self.card.bounds;
    glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    for (CALayer *sl in glass.layer.sublayers) sl.frame = glass.bounds;
    [self.card addSubview:glass];
    BHVLocApplyEdgeFringe(self.card, 38);

    self.water = BHVLocMakeWaterView(self.card.bounds, 38);
    [self.card addSubview:self.water];

    UITapGestureRecognizer *cardTap = [[UITapGestureRecognizer alloc]
        initWithTarget:self action:@selector(cardTapped:)];
    cardTap.delegate = self;
    [self.card addGestureRecognizer:cardTap];

    CGFloat pad = 16.0;
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(pad, pad, 90, 34)];
    title.text = @"追踪";
    title.font = [UIFont boldSystemFontOfSize:17];
    title.textColor = [UIColor colorWithWhite:0.07 alpha:1];
    bhv_textShadow(title);
    [self.card addSubview:title];

    UILabel *badge = [[UILabel alloc] initWithFrame:CGRectMake(pad + 52, pad + 6, 52, 22)];
    badge.text = @"已接入";
    badge.font = [UIFont boldSystemFontOfSize:10.5];
    badge.textAlignment = NSTextAlignmentCenter;
    badge.textColor = [UIColor colorWithRed:0.10 green:0.45 blue:0.20 alpha:1];
    badge.backgroundColor = [UIColor colorWithRed:0.45 green:0.85 blue:0.55 alpha:0.35];
    badge.layer.cornerRadius = 11;
    badge.layer.cornerCurve = kCACornerCurveContinuous;
    badge.clipsToBounds = YES;
    [self.card addSubview:badge];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    closeBtn.frame = CGRectMake(cardW - pad - 34, pad, 34, 34);
    [closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    [closeBtn setTitleColor:[UIColor colorWithWhite:0.2 alpha:1] forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont systemFontOfSize:15];
    closeBtn.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.45];
    closeBtn.layer.cornerRadius = 17;
    closeBtn.layer.cornerCurve = kCACornerCurveContinuous;
    [closeBtn addTarget:self action:@selector(closeTapped:) forControlEvents:UIControlEventTouchUpInside];
    [closeBtn addTarget:self action:@selector(btnDown:) forControlEvents:UIControlEventTouchDown];
    [closeBtn addTarget:self action:@selector(btnUp:)
       forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [self.card addSubview:closeBtn];

    UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(pad, pad + 39, cardW - pad * 2, 16)];
    sub.text = @"选择一种模式 · 进他人主页点「追踪」按钮开始解算";
    sub.font = [UIFont systemFontOfSize:11.5];
    sub.textColor = [UIColor colorWithWhite:0.27 alpha:1];
    bhv_textShadow(sub);
    [self.card addSubview:sub];

    NSArray<NSString *> *names = @[@"位置追踪", @"物理追踪", @"快速定位", @"fold 精确坐标（试验）"];
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    CGFloat rowY = pad + 39 + 16 + 10;
    for (NSInteger i = 0; i < 4; i++) {
        UILabel *lab = [[UILabel alloc] initWithFrame:CGRectMake(pad, rowY, cardW - pad * 2 - 64, 44)];
        lab.text = names[i];
        lab.font = [UIFont boldSystemFontOfSize:13];
        lab.textColor = [UIColor colorWithWhite:0.07 alpha:1];
        bhv_textShadow(lab);
        [self.card addSubview:lab];

        BHVGlassSwitch *sw = [[BHVGlassSwitch alloc]
            initWithFrame:CGRectMake(cardW - pad - 56, rowY + 5.5, 56, 33)];
        BOOL on = (i < 3) ? [d boolForKey:kBHTrackModeKeys[i]]
                          : [d boolForKey:kBHTrackFoldKey];
        [sw setOn:on animated:NO];
        __weak typeof(self) ws = self;
        __weak BHVGlassSwitch *wsw = sw;
        sw.onTouchDown = ^{
            CGPoint c = [wsw.superview convertPoint:wsw.center toView:ws.card];
            BHVLocWaterRipple(ws.water, c, 4);
            UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc]
                initWithStyle:UIImpactFeedbackStyleLight];
            [g impactOccurred];
        };
        sw.onChange = ^(BOOL now) { [ws switchChangedAtIndex:i on:now]; };
        [self.card addSubview:sw];
        [self.switches addObject:sw];
        rowY += 44;
    }

    self.toast = [[UILabel alloc] initWithFrame:CGRectZero];
    self.toast.font = [UIFont boldSystemFontOfSize:12];
    self.toast.textColor = [UIColor whiteColor];
    self.toast.textAlignment = NSTextAlignmentCenter;
    self.toast.backgroundColor = [UIColor colorWithRed:0.08 green:0.09 blue:0.11 alpha:0.88];
    self.toast.layer.cornerRadius = 16;
    self.toast.layer.cornerCurve = kCACornerCurveContinuous;
    self.toast.clipsToBounds = YES;
    self.toast.alpha = 0.0;
    self.toast.userInteractionEnabled = NO;
    [self.overlay addSubview:self.toast];

    self.card.transform = CGAffineTransformMakeScale(0.94, 0.94);
    self.card.alpha = 0.0;
    __weak typeof(self) ws = self;
    [UIView animateWithDuration:0.42 delay:0 usingSpringWithDamping:0.88 initialSpringVelocity:0.25
                        options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        ws.card.transform = CGAffineTransformIdentity;
        ws.card.alpha = 1.0;
    } completion:^(BOOL fin) {
        ws.card.transform = CGAffineTransformIdentity;
        ws.card.alpha = 1.0;
        BHVLocSweepOnce(ws.card);
    }];
    BHLog(@"[BHTrack] show ok glass=%@ card=%.0fx%.0f", glassMode ?: @"none", cardW, cardH);
}

@end

void BHTrackPanelShow(void) {
    BHLog(@"[BHTrack] 入口 BHTrackPanelShow build=076ALBUMCITY116");
    static BHTrackPanelController *ctrl = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ ctrl = [[BHTrackPanelController alloc] init]; });
    dispatch_async(dispatch_get_main_queue(), ^{ [ctrl show]; });
}

#pragma mark - 076ALBUMCITY116 追踪两面板（小悬浮窗 + 结果悬浮面板，空壳占位）
// 规格：track-result-preview 定版。主页只出现开启模式那一项的按钮（三模式互斥，
// 读 EXP81 追踪面板偏好 kBHTrackModeKeys；无开启则无按钮），位置在关注/聊天按钮行、
// 关注按钮左侧。点按钮 → 小悬浮窗（标题=模式名/隐藏距离处理 · UID ——/菊花/
// 正在验证候选位置…/取消）约 1.6s → 结果悬浮面板（四边留边玻璃卡：标题
// ◎ 对方位置 · 模式名 + 关闭、地图占位区、状态/坐标胶囊占位、底部三按钮
// 定位到此/空降地图/重新解算 toast 未接入）。果冻落钉 + 落地推水见 playPinDrop。
// 材质/动效/触摸与虚拟定位面板同源函数；纯 UI 壳占位，不发请求不算坐标。

static NSString *const kBHTrackModeNames[3] = { @"位置追踪", @"物理追踪", @"快速定位" };

static NSInteger bh_track_enabled_mode(void) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    for (NSInteger i = 0; i < 3; i++) {
        if ([d boolForKey:kBHTrackModeKeys[i]]) return i;
    }
    return -1;
}


// ===== EXP83 追踪解算引擎（距离探针 + 三圆定位 + 一次精修）=====
static double bh_track_find_distance(id obj, int depth) {
    if (!obj || depth > 4) return -1;
    @try {
        if ([obj isKindOfClass:[NSDictionary class]]) {
            NSDictionary *d = obj;
            for (NSString *k in @[@"distance", @"dist", @"distanceText"]) {
                id v = d[k];
                if ([v respondsToSelector:@selector(doubleValue)]) {
                    double x = [v doubleValue];
                    if (x >= 0 && x < 1000) return x;
                }
            }
            for (id v in d.allValues) { double x = bh_track_find_distance(v, depth+1); if (x >= 0) return x; }
        } else if ([obj isKindOfClass:[NSArray class]]) {
            for (id v in (NSArray *)obj) { double x = bh_track_find_distance(v, depth+1); if (x >= 0) return x; }
        } else {
            for (NSString *k in @[@"distance", @"dist"]) {
                if ([obj respondsToSelector:NSSelectorFromString(k)]) {
                    id v = [obj valueForKey:k];
                    if ([v respondsToSelector:@selector(doubleValue)]) return [v doubleValue];
                }
            }
        }
    } @catch (NSException *e) {}
    return -1;
}


__attribute__((unused)) static double bh_track_uid_distance(id obj, NSString *uidStr, int depth) {
    if (!obj || depth > 6) return -1;
    @try {
        if ([obj isKindOfClass:[NSDictionary class]]) {
            NSDictionary *d = obj;
            id u = nil;
            for (NSString *k in @[@"target_uid",@"uid",@"user_id"]) { if (d[k]) { u = d[k]; break; } }
            if (u && [[u description] isEqualToString:uidStr]) {
                for (NSString *k in @[@"distance",@"dist"]) {
                    id v = d[k];
                    if ([v respondsToSelector:@selector(doubleValue)]) return [v doubleValue];
                }
            }
            for (id v in d.allValues) { double x = bh_track_uid_distance(v, uidStr, depth+1); if (x >= 0) return x; }
        } else if ([obj isKindOfClass:[NSArray class]]) {
            for (id v in (NSArray *)obj) { double x = bh_track_uid_distance(v, uidStr, depth+1); if (x >= 0) return x; }
        } else {
            id u = nil;
            for (NSString *k in @[@"target_uid",@"uid",@"user_id"]) {
                if ([obj respondsToSelector:NSSelectorFromString(k)]) { u = [obj valueForKey:k]; if (u) break; }
            }
            if (u && [[u description] isEqualToString:uidStr]) {
                for (NSString *k in @[@"distance",@"dist"]) {
                    if ([obj respondsToSelector:NSSelectorFromString(k)]) {
                        id v = [obj valueForKey:k];
                        if ([v respondsToSelector:@selector(doubleValue)]) return [v doubleValue];
                    }
                }
            }
        }
    } @catch (NSException *e) {}
    return -1;
}

static void bh_track_set_location(double lat, double lng) {
    BHVLocSetTarget(lat, lng);
    BHVLocPrimeHost();
    Class lc = objc_getClass("BDLocationService");
    id svc = lc && [lc respondsToSelector:@selector(sharedInstance)] ? ((id(*)(id,SEL))objc_msgSend)(lc, @selector(sharedInstance)) : nil;
    SEL ss = NSSelectorFromString(@"startLocationWithCompletion:");
    if (svc && [svc respondsToSelector:ss]) { @try { ((void(*)(id,SEL,id))objc_msgSend)(svc, ss, nil); } @catch (NSException *e) {} }
}

static UIViewController *bh_find_vc_of_class(UIViewController *root, Class cls);
static UIViewController *bh_find_home_vc(void);
static UIViewController *bh_find_nearby_subpage(void);

static double bh_track_read_host_distance(void) {
    @try {
        UIViewController *home = bh_find_home_vc();
        id ui = nil;
        if (home && [home respondsToSelector:@selector(userInfo)]) ui = [home valueForKey:@"userInfo"];
        if (!ui && home) {
            UIView *v = home.view;
            Class hc = objc_getClass("BDHomePageHeaderView");
            NSMutableArray *stack = [NSMutableArray arrayWithObject:v];
            while (stack.count && !ui) {
                UIView *x = [stack lastObject]; [stack removeLastObject];
                if (hc && [x isKindOfClass:hc]) ui = [x valueForKey:@"userInfo"];
                for (UIView *s in x.subviews) [stack addObject:s];
            }
        }
        if (ui) {
            id d = [ui valueForKey:@"distance"];
            if ([d respondsToSelector:@selector(doubleValue)]) return [d doubleValue];
        }
    } @catch (NSException *e) {}
    return -1;
}
static void bh_track_probe(NSString *uid, double lat, double lng, void (^cb)(BOOL ok, double dist, NSString *err)) {
    bh_track_set_location(lat, lng);
    // 原版每次探针约 1s：给宿主把虚拟位置同步到服务端的时间，再请求 /users/.../basic
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.90]];
    __block BOOL doneP = NO;
    void (^finP)(BOOL,double,NSString*) = ^(BOOL ok, double d, NSString *e) {
        if (doneP) return; doneP = YES; cb(ok, d, e);
    };
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.85 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        double ld0 = BHFindTargetDistanceForUID(uid);
        if (ld0 >= 0) { BHLog(@"[BHTrack] probe list ok uidLen=%lu dist=%.3f", (unsigned long)uid.length, ld0); finP(YES, ld0, nil); return; }
    NSDictionary *hdrs = BHCapturedHTTPHeaders();
    NSString *auth = hdrs[@"Authorization"];
    if (auth.length > 0) {
        NSString *u = [NSString stringWithFormat:@"https://social.irisgw.cn/users?sort_by=nearby&latitude=%.8f&longitude=%.8f&limit=1", lat, lng];
        NSMutableURLRequest *rq = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:u]];
        rq.timeoutInterval = 6.0;
        [hdrs enumerateKeysAndObjectsUsingBlock:^(id k,id v,BOOL *stop){ if([k isKindOfClass:[NSString class]] && [v isKindOfClass:[NSString class]]) [rq setValue:v forHTTPHeaderField:k]; }];
        [[NSURLSession sharedSession] dataTaskWithRequest:rq completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
            NSInteger code = [resp isKindOfClass:[NSHTTPURLResponse class]] ? ((NSHTTPURLResponse*)resp).statusCode : -1;
            id json = nil;
            if (data.length) json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            double d = json ? bh_track_find_distance(json, 0) : -1;
            BHLog(@"[BHTrack] probe raw code=%ld len=%lu dist=%.3f", (long)code, (unsigned long)data.length, d);
            dispatch_async(dispatch_get_main_queue(), ^{
                if (d >= 0) finP(YES, d, nil); else finP(NO, -1, @"raw no distance");
            });
        }];
        BHLog(@"[BHTrack] probe raw route=nearby limit=1 headers=%lu", (unsigned long)hdrs.count);
        return;
    }
    Class ucls = objc_getClass("UserHTTPRequest");
    id ureq = ucls && [ucls respondsToSelector:@selector(sharedInstance)] ? ((id(*)(id,SEL))objc_msgSend)(ucls, @selector(sharedInstance)) : nil;
    SEL basicsel = NSSelectorFromString(@"getUserBasicWithUID:success:failure:");
    SEL basicfromsel = NSSelectorFromString(@"getUserBasicWithUID:from:success:failure:");
    void (^succ)(id) = ^(id resp) {
        static NSInteger sShape4=0;
        if (++sShape4<=3) {
            NSString *shape=NSStringFromClass([resp class]);
            if ([resp isKindOfClass:[NSDictionary class]]) shape=[NSString stringWithFormat:@"%@ keys=%@",shape,[[(NSDictionary*)resp allKeys] componentsJoinedByString:@","]];
            BHLog(@"[BHTrack] probe basic resp %@", shape);
        }
        double d = bh_track_find_distance(resp, 0);
        BHLog(@"[BHTrack] probe basic ok uidLen=%lu dist=%.3f", (unsigned long)uid.length, d);
        if (d >= 0) finP(YES, d, nil); else finP(NO, -1, @"basic no distance");
    };
    void (^fail)(id) = ^(id err) { BHLog(@"[BHTrack] probe basic fail uidLen=%lu", (unsigned long)uid.length); finP(NO, -1, @"basic fail"); };
    @try {
        if (ureq && [ureq respondsToSelector:basicfromsel]) {
            ((void(*)(id,SEL,id,id,id,id))objc_msgSend)(ureq, basicfromsel, uid, @"nearby", succ, fail);
            BHLog(@"[BHTrack] probe basic route=from");
        } else if (ureq && [ureq respondsToSelector:basicsel]) {
            ((void(*)(id,SEL,id,id,id))objc_msgSend)(ureq, basicsel, uid, succ, fail);
            BHLog(@"[BHTrack] probe basic route=plain");
        } else {
            BHLog(@"[BHTrack] probe basic unavailable req=%d sel=%d", ureq?1:0, ureq&&[ureq respondsToSelector:basicsel]?1:0);
        }
    } @catch (NSException *e) { BHLog(@"[BHTrack] probe basic err=%@", e.reason); }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (doneP) return;
        double ld = BHFindTargetDistanceForUID(uid);
        if (ld >= 0) { BHLog(@"[BHTrack] probe list ok uidLen=%lu dist=%.3f", (unsigned long)uid.length, ld); finP(YES, ld, nil); return; }
        double hd = bh_track_read_host_distance();
        if (hd >= 0) { BHLog(@"[BHTrack] probe host ok uidLen=%lu dist=%.3f", (unsigned long)uid.length, hd); finP(YES, hd, nil); return; }
    Class uc = objc_getClass("UserHTTPRequest");
    id req = uc && [uc respondsToSelector:@selector(sharedInstance)] ? ((id(*)(id,SEL))objc_msgSend)(uc, @selector(sharedInstance)) : nil;
    SEL sel = NSSelectorFromString(@"getUserInformationWithUID:success:failure:");
    if (!req || ![req respondsToSelector:sel]) { finP(NO, -1, @"detail api unavailable"); return; }
    __block BOOL done = NO;
    void (^fin)(BOOL,double,NSString*) = ^(BOOL ok, double d, NSString *e) {
        if (done) return; done = YES; finP(ok, d, e);
    };
    @try {
        ((void(*)(id,SEL,id,id,id))objc_msgSend)(req, sel, uid,
            ^(id resp) {
                double d = bh_track_find_distance(resp, 0);
                BHLog(@"[BHTrack] probe ok uidLen=%lu dist=%.3f", (unsigned long)uid.length, d);
                if (d >= 0) fin(YES, d, nil); else fin(NO, -1, @"no distance field");
            },
            ^(id err) { BHLog(@"[BHTrack] probe fail uidLen=%lu", (unsigned long)uid.length); fin(NO, -1, @"request fail"); });
    } @catch (NSException *e) { fin(NO, -1, e.reason); }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (!done) { BHLog(@"[BHTrack] probe timeout"); fin(NO, -1, @"timeout"); }
    });
        });
    });
}

static UIViewController *bh_find_vc_of_class(UIViewController *root, Class cls) {
    if (!root || !cls) return nil;
    if ([root isKindOfClass:cls]) return root;
    for (UIViewController *c in root.childViewControllers) {
        UIViewController *r = bh_find_vc_of_class(c, cls);
        if (r) return r;
    }
    if (root.presentedViewController) return bh_find_vc_of_class(root.presentedViewController, cls);
    return nil;
}
static UIViewController *bh_find_nearby_subpage(void) {
    Class cls = objc_getClass("BDNearbyMakeFriendsSubPageController");
    UIViewController *root = [UIApplication sharedApplication].keyWindow.rootViewController;
    UIViewController *vc = bh_find_vc_of_class(root, cls);
    if (vc) return vc;
    Class mgr = objc_getClass("BDNearybyMakeFriendsManager");
    id m = mgr && [mgr respondsToSelector:@selector(sharedInstance)] ? ((id(*)(id,SEL))objc_msgSend)(mgr, @selector(sharedInstance)) : nil;
    if (m && [m respondsToSelector:@selector(contentVC)]) {
        id c = [m valueForKey:@"contentVC"];
        if (c && [c isKindOfClass:[UIViewController class]]) return c;
    }
    return nil;
}

static UIViewController *bh_find_home_vc(void) {
    Class cls = objc_getClass("BDHomeViewController");
    UIViewController *root = [UIApplication sharedApplication].keyWindow.rootViewController;
    UIViewController *vc = bh_find_vc_of_class(root, cls);
    if (vc) return vc;
    // 从 presented/nav/tab 深一层再找
    UIViewController *top = root;
    while (top.presentedViewController) top = top.presentedViewController;
    return bh_find_vc_of_class(top, cls);
}

static id bh_argo_get(NSString *url, NSString *token, double timeout);
static void bh_track_apply_location(double lat, double lng) {
    BHVLocSetTarget(lat, lng);
    BHVLocPrimeHost();
    extern void BHVLocBarSetVirtualAddr(double lat, double lng, NSString *src);
    BHVLocBarSetVirtualAddr(lat, lng, @"track");
    Class lc = objc_getClass("BDLocationService");
    id svc = lc && [lc respondsToSelector:@selector(sharedInstance)] ? ((id(*)(id,SEL))objc_msgSend)(lc, @selector(sharedInstance)) : nil;
    SEL ss = NSSelectorFromString(@"startLocationWithCompletion:");
    if (svc && [svc respondsToSelector:ss]) { @try { ((void(*)(id,SEL,id))objc_msgSend)(svc, ss, nil); } @catch (NSException *e) {} }
    SEL ps = NSSelectorFromString(@"p_startLocation");
    if (svc && [svc respondsToSelector:ps]) { @try { ((void(*)(id,SEL))objc_msgSend)(svc, ps); } @catch (NSException *e) {} }
    UIViewController *home = bh_find_home_vc();
    SEL ls = NSSelectorFromString(@"loadUserInfoData");
    if (home && [home respondsToSelector:ls]) { @try { ((void(*)(id,SEL))objc_msgSend)(home, ls); BHLog(@"[BHTrack] locate home refresh ok=1"); } @catch (NSException *e) {} }
    UIViewController *sub = bh_find_nearby_subpage();
    SEL rs = NSSelectorFromString(@"p_headerRefreshWithCallbackApi");
    if (sub && [sub respondsToSelector:rs]) {
        @try { ((void(*)(id,SEL))objc_msgSend)(sub, rs); BHLog(@"[BHTrack] locate host refresh ok=1 cls=%@", NSStringFromClass([sub class])); }
        @catch (NSException *e) { BHLog(@"[BHTrack] locate host refresh err=%@", e.reason); }
    } else {
        BHLog(@"[BHTrack] locate host refresh unavailable sub=%d", sub ? 1 : 0);
    }
    NSString *tk = BHCapturedHTTPHeaders()[@"Authorization"] ?: BHCapturedHTTPHeaders()[@"authorization"];
    if (tk.length) {
        NSString *u=[NSString stringWithFormat:@"https://argo.blued.cn/users?sort_by=nearby&latitude=%.6f&longitude=%.6f&limit=1&llhook_ignore=1", lat, lng];
        bh_argo_get(u, tk, 5.0);
        BHLog(@"[BHTrack] locate sync server target");
    }
    BHLog(@"[BHTrack] locate applied lat=%.6f lng=%.6f", lat, lng);
}


__attribute__((unused)) static double bh_track_uid_coord(id obj, NSString *uidStr, BOOL wantLat, int depth) {
    if (!obj || depth > 7) return -999;
    @try {
        if ([obj isKindOfClass:[NSDictionary class]]) {
            NSDictionary *d=(NSDictionary*)obj;
            id u=nil; for(NSString *k in @[@"target_uid",@"uid",@"user_id",@"id"]){ if(d[k]){u=d[k];break;} }
            if (u && [[u description] isEqualToString:uidStr]) {
                for (NSString *k in (wantLat?@[@"lat",@"latitude"]:@[@"lng",@"lon",@"longitude"])) {
                    id v=d[k]; if([v respondsToSelector:@selector(doubleValue)]) return [v doubleValue];
                }
            }
            for(id v in d.allValues){ double x=bh_track_uid_coord(v,uidStr,wantLat,depth+1); if(x!=-999) return x; }
        } else if ([obj isKindOfClass:[NSArray class]]) {
            for(id v in (NSArray*)obj){ double x=bh_track_uid_coord(v,uidStr,wantLat,depth+1); if(x!=-999) return x; }
        } else {
            id u=nil; for(NSString *k in @[@"target_uid",@"uid",@"user_id"]){ if([obj respondsToSelector:NSSelectorFromString(k)]){u=[obj valueForKey:k]; if(u)break;} }
            if(u && [[u description] isEqualToString:uidStr]){
                for(NSString *k in (wantLat?@[@"lat",@"latitude"]:@[@"lng",@"lon",@"longitude"])){
                    if([obj respondsToSelector:NSSelectorFromString(k)]){ id v=[obj valueForKey:k]; if([v respondsToSelector:@selector(doubleValue)]) return [v doubleValue]; }
                }
            }
        }
    } @catch(NSException *e){}
    return -999;
}


static double bh_track_sub_coord(id obj, BOOL wantLat, int depth) {
    if(!obj||depth>6) return -999;
    @try{
        if([obj isKindOfClass:[NSDictionary class]]){
            NSDictionary *d=obj;
            for(NSString *k in (wantLat?@[@"lat",@"latitude"]:@[@"lng",@"lon",@"longitude"])){
                id v=d[k]; if([v respondsToSelector:@selector(doubleValue)]) return [v doubleValue];
            }
            for(id v in d.allValues){ double x=bh_track_sub_coord(v,wantLat,depth+1); if(x!=-999) return x; }
        } else if([obj isKindOfClass:[NSArray class]]){
            for(id v in (NSArray*)obj){ double x=bh_track_sub_coord(v,wantLat,depth+1); if(x!=-999) return x; }
        } else {
            for(NSString *k in (wantLat?@[@"lat",@"latitude"]:@[@"lng",@"lon",@"longitude"])){
                if([obj respondsToSelector:NSSelectorFromString(k)]){ id v=[obj valueForKey:k]; if([v respondsToSelector:@selector(doubleValue)]) return [v doubleValue]; }
            }
        }
    }@catch(NSException *e){}
    return -999;
}
static void bh_track_uid_subtree_coord(id obj, NSString *uidStr, double *la, double *ln, int depth) {
    if(!obj||depth>7||(*la!=-999&&*ln!=-999)) return;
    @try{
        if([obj isKindOfClass:[NSDictionary class]]){
            NSDictionary *d=obj; id u=nil;
            for(NSString *k in @[@"target_uid",@"uid",@"user_id",@"id"]){ if(d[k]){u=d[k];break;} }
            if(u && [[u description] isEqualToString:uidStr]){
                double a=bh_track_sub_coord(d,YES,0), b=bh_track_sub_coord(d,NO,0);
                if(a!=-999&&b!=-999){ *la=a; *ln=b; return; }
            }
            for(id v in d.allValues) bh_track_uid_subtree_coord(v,uidStr,la,ln,depth+1);
        } else if([obj isKindOfClass:[NSArray class]]){
            for(id v in (NSArray*)obj) bh_track_uid_subtree_coord(v,uidStr,la,ln,depth+1);
        } else {
            id u=nil; for(NSString *k in @[@"target_uid",@"uid",@"user_id"]){ if([obj respondsToSelector:NSSelectorFromString(k)]){u=[obj valueForKey:k]; if(u)break;} }
            if(u && [[u description] isEqualToString:uidStr]){
                double a=bh_track_sub_coord(obj,YES,0), b=bh_track_sub_coord(obj,NO,0);
                if(a!=-999&&b!=-999){ *la=a; *ln=b; return; }
            }
        }
    }@catch(NSException *e){}
}

static void bh_track_fold_raw(NSString *uid, void (^cb)(BOOL ok, double lat, double lng)) {
    NSDictionary *hdrs = BHCapturedHTTPHeaders();
    NSString *auth=BHCapturedHeader(@"Authorization"); if(![auth length]){ static NSInteger sn=0; if(++sn<=3) BHLog(@"[BHTrack] fold raw no auth keys=%lu",(unsigned long)hdrs.count); cb(NO,0,0); return; }
    NSMutableURLRequest * (^mk)(NSString *, NSString *, NSData *) = ^NSMutableURLRequest *(NSString *url, NSString *method, NSData *body){
        NSMutableURLRequest *r=[NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
        r.HTTPMethod=method; r.timeoutInterval=8.0;
        NSDictionary *hc = [hdrs copy]; [hc enumerateKeysAndObjectsUsingBlock:^(id k,id v,BOOL *stop){ if([k isKindOfClass:[NSString class]]&&[v isKindOfClass:[NSString class]]) [r setValue:v forHTTPHeaderField:k]; }];
        if(body){ [r setValue:@"application/json" forHTTPHeaderField:@"Content-Type"]; r.HTTPBody=body; }
        return r;
    };
    NSData *body=[NSJSONSerialization dataWithJSONObject:@{@"target_uid":uid} options:0 error:nil];
    NSURLSession *ss=[NSURLSession sharedSession];
    BHLog(@"[BHTrack] fold raw add uidLen=%lu",(unsigned long)uid.length);
    [[ss dataTaskWithRequest:mk(@"https://social.irisgw.cn/users/private/add_fold_chat",@"POST",body) completionHandler:^(NSData *d1,NSURLResponse *r1,NSError *e1){
        NSInteger c1=[r1 isKindOfClass:[NSHTTPURLResponse class]]?((NSHTTPURLResponse*)r1).statusCode:-1;
        BHLog(@"[BHTrack] fold raw add code=%ld",(long)c1);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.5*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
            [[ss dataTaskWithRequest:mk(@"https://social.irisgw.cn/users/private/fold_list?is_info=1",@"GET",nil) completionHandler:^(NSData *d2,NSURLResponse *r2,NSError *e2){
                NSInteger c2=[r2 isKindOfClass:[NSHTTPURLResponse class]]?((NSHTTPURLResponse*)r2).statusCode:-1;
                id json=d2.length?[NSJSONSerialization JSONObjectWithData:d2 options:0 error:nil]:nil;
                double la=-999,ln=-999; if(json) bh_track_uid_subtree_coord(json,uid,&la,&ln,0);
                BHLog(@"[BHTrack] fold raw list code=%ld len=%lu lat=%.6f lng=%.6f",(long)c2,(unsigned long)d2.length,la,ln);
                [[ss dataTaskWithRequest:mk(@"https://social.irisgw.cn/users/private/del_fold_chat",@"POST",body) completionHandler:^(NSData *d3,NSURLResponse *r3,NSError *e3){
                    NSInteger c3=[r3 isKindOfClass:[NSHTTPURLResponse class]]?((NSHTTPURLResponse*)r3).statusCode:-1;
                    BHLog(@"[BHTrack] fold raw del code=%ld",(long)c3);
                    dispatch_async(dispatch_get_main_queue(),^{ if(la!=-999&&ln!=-999) cb(YES,la,ln); else cb(NO,0,0); });
                }] resume];
            }] resume];
        });
    }] resume];
}
static void bh_track_fold_try(NSString *uid, void (^cb)(BOOL ok, double lat, double lng), NSTimeInterval timeout) {
    if ([BHCapturedHTTPHeaders()[@"Authorization"] length]) {
        BHLog(@"[BHTrack] fold route=raw");
        bh_track_fold_raw(uid, ^(BOOL ok, double la, double ln){
            if (ok) cb(YES,la,ln);
            else { BHLog(@"[BHTrack] fold raw miss -> cb(NO) continue argo"); cb(NO,0,0); }
        });
        return;
    }
    Class ucls=objc_getClass("UserHTTPRequest");
    id req=ucls&&[ucls respondsToSelector:@selector(sharedInstance)]?((id(*)(id,SEL))objc_msgSend)(ucls,@selector(sharedInstance)):nil;
    NSDictionary *hdrs=BHCapturedHTTPHeaders();
    NSString *myUid=hdrs[@"__uid"] ?: hdrs[@"uid"];
    SEL addSel=NSSelectorFromString(@"addQuietlyFollowWithUID:fromSourse:success:failure:");
    SEL listSel=NSSelectorFromString(@"getQuietlyFollowListWithUserID:pageNumber:success:failure:");
    SEL delSel=NSSelectorFromString(@"removeFollowedWithUID:success:failure:");
    __block BOOL done=NO;
    void (^fin)(BOOL,double,double)=^(BOOL ok,double la,double ln){ if(done)return; done=YES; cb(ok,la,ln); };
    if(!req||!myUid.length||![req respondsToSelector:addSel]||![req respondsToSelector:listSel]){ BHLog(@"[BHTrack] fold unavailable req=%d myUid=%lu add=%d list=%d",req?1:0,(unsigned long)myUid.length,req&&[req respondsToSelector:addSel]?1:0,req&&[req respondsToSelector:listSel]?1:0); fin(NO,0,0); return; }
    BHLog(@"[BHTrack] fold start uidLen=%lu myUidLen=%lu",(unsigned long)uid.length,(unsigned long)myUid.length);
    @try {
        ((void(*)(id,SEL,id,id,id,id))objc_msgSend)(req,addSel,uid,@"nearby",^(id r){
            BHLog(@"[BHTrack] fold add ok");
            SEL genSel=NSSelectorFromString(@"getFriendsWithURL:withParameters:success:failure:");
            if([req respondsToSelector:genSel]){
                NSDictionary *params=@{@"is_info":@"1"};
                @try {
                    ((void(*)(id,SEL,id,id,id,id))objc_msgSend)(req,genSel,@"https://social.irisgw.cn/users/private/fold_list",params,^(id list){
                        double la=-999, ln=-999; bh_track_uid_subtree_coord(list,uid,&la,&ln,0);
                        BHLog(@"[BHTrack] fold url lat=%.6f lng=%.6f",la,ln);
                        if([req respondsToSelector:delSel]) { ((void(*)(id,SEL,id,id,id))objc_msgSend)(req,delSel,uid,nil,nil); }
                        if(la!=-999&&ln!=-999) fin(YES,la,ln); else fin(NO,0,0);
                    },^(id e){ BHLog(@"[BHTrack] fold url fail"); fin(NO,0,0); });
                    return;
                } @catch(NSException *e){ BHLog(@"[BHTrack] fold url err=%@",e.reason); }
            }
            ((void(*)(id,SEL,id,int64_t,id,id))objc_msgSend)(req,listSel,myUid,(int64_t)1,^(id list){
                double la=-999, ln=-999; bh_track_uid_subtree_coord(list,uid,&la,&ln,0);
                BHLog(@"[BHTrack] fold list lat=%.6f lng=%.6f",la,ln);
                if([req respondsToSelector:delSel]) { ((void(*)(id,SEL,id,id,id))objc_msgSend)(req,delSel,uid,nil,nil); }
                if(la!=-999&&ln!=-999) fin(YES,la,ln); else fin(NO,0,0);
            },^(id e){ BHLog(@"[BHTrack] fold list fail"); fin(NO,0,0); });
        },^(id e){ BHLog(@"[BHTrack] fold add fail"); fin(NO,0,0); });
    } @catch(NSException *e){ BHLog(@"[BHTrack] fold err=%@",e.reason); fin(NO,0,0); }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(timeout*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ if(!done){BHLog(@"[BHTrack] fold timeout"); fin(NO,0,0);} });
}

// ===== 076ALBUMCITY116：照抄安卓 PhysicalTrackerHook/CircleIntersectionLocator =====
static NSString *bh_argo_token(void) {
    NSDictionary *h = BHCapturedHTTPHeaders();
    NSString *a = h[@"Authorization"] ?: h[@"authorization"];
    return a.length ? a : nil;
}
static id bh_argo_get(NSString *url, NSString *token, double timeout) {
    __block NSData *out = nil;
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);
    NSMutableURLRequest *r = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    r.timeoutInterval = timeout;
    [r setValue:token forHTTPHeaderField:@"authorization"];
    [r setValue:@"Mozilla/5.0 (Linux; U; Android 13) app/1" forHTTPHeaderField:@"user-agent"];
    [[[NSURLSession sharedSession] dataTaskWithRequest:r completionHandler:^(NSData *d, NSURLResponse *resp, NSError *e){
        out = d; dispatch_semaphore_signal(sem);
    }] resume];
    dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(timeout*NSEC_PER_SEC)));
    if (!out.length) return nil;
    return [NSJSONSerialization JSONObjectWithData:out options:0 error:nil];
}
static double bh_argo_distanance_once(NSString *uid, double lat, double lng, NSString *token) {
    NSString *u = [NSString stringWithFormat:@"https://argo.blued.cn/users?sort_by=nearby&latitude=%.6f&longitude=%.6f&limit=1&llhook_ignore=1", lat, lng];
    bh_argo_get(u, token, 4.0);
    usleep(200*1000);
    id j = bh_argo_get([NSString stringWithFormat:@"https://argo.blued.cn/users/%@/basic?llhook_ignore=1", uid], token, 4.0);
    @try {
        NSArray *data = [j valueForKey:@"data"];
        if ([data isKindOfClass:[NSArray class]] && data.count) {
            id first = data[0];
            NSInteger hidden = [[first valueForKey:@"is_hide_distance"] integerValue];
            double d = [[first valueForKey:@"distance"] doubleValue];
            if (hidden == 0 && d > 0.001) return d;
        }
    } @catch (NSException *e){}
    id list = bh_argo_get([NSString stringWithFormat:@"https://argo.blued.cn/users?sort_by=nearby&latitude=%.6f&longitude=%.6f&limit=100&llhook_ignore=1", lat, lng], token, 5.0);
    @try {
        NSArray *arr = nil;
        if ([list isKindOfClass:[NSDictionary class]]) arr = [list valueForKey:@"data"];
        if ([arr isKindOfClass:[NSArray class]]) {
            for (id u2 in arr) {
                if ([[[u2 valueForKey:@"uid"] description] isEqualToString:uid] || [[[u2 valueForKey:@"target_uid"] description] isEqualToString:uid]) {
                    double d = [[u2 valueForKey:@"distance"] doubleValue];
                    if (d > 0.001) return d;
                }
            }
        }
    } @catch (NSException *e){}
    return -1;
}
static void bh_track_run_argo(NSInteger mode, NSString *uid, void (^done)(BOOL,double,double,double,double,NSInteger,NSString*)) {
    NSString *token = bh_argo_token();
    if (!token.length) { BHLog(@"[BHTrack] argo no token"); done(NO,0,0,0,0,0,@"no token"); return; }
    double lat0=0,lng0=0; if(!BHVLocHasTarget()){ done(NO,0,0,0,0,0,@"no target"); return; }
    BHVLocGetTarget(&lat0,&lng0);
    BHLog(@"[BHTrack] argo start mode=%ld uidLen=%lu at=%.6f,%.6f",(long)mode,(unsigned long)uid.length,lat0,lng0);
    dispatch_async(dispatch_get_global_queue(0,0),^{
        double r0 = bh_argo_distanance_once(uid, lat0, lng0, token);
        if (r0 < 0) { BHLog(@"[BHTrack] argo base fail"); dispatch_async(dispatch_get_main_queue(),^{ done(NO,0,0,0,0,0,@"base fail"); }); return; }
        BHLog(@"[BHTrack] argo base r0=%.4f km", r0);
        double lat=lat0, lng=lng0, r=r0; NSInteger probes=1;
        int maxIter = (mode == 1) ? 3 : 2; // 物理=3轮+精修；位置/快速=2轮提速
        for (int i=0; i<maxIter && r>=0.001; i++) {
            double step = r>100?50:(r>20?10:(r>5?2:(r>0.01?0.6*r:0.005)));
            double dLat = step/111.32;
            double dLng = step/(111.32*cos(lat*M_PI/180.0));
            double rN = bh_argo_distanance_once(uid, lat+dLat, lng, token); probes++;
            if (rN < 0) { BHLog(@"[BHTrack] argo north fail"); break; }
            double rE = bh_argo_distanance_once(uid, lat, lng+dLng, token); probes++;
            if (rE < 0) { BHLog(@"[BHTrack] argo east fail"); break; }
            double d = r*r, off2=step*step, denom=2*step;
            double xE = ((d - rE*rE) + off2)/denom;
            double yN = ((d - rN*rN) + off2)/denom;
            double nLat = lat + yN/111.32;
            double nLng = lng + xE/(111.32*cos(lat*M_PI/180.0));
            double r2 = bh_argo_distanance_once(uid, nLat, nLng, token); probes++;
            BHLog(@"[BHTrack] argo iter=%d step=%.3f rN=%.3f rE=%.3f cand=%.6f,%.6f r2=%.4f", i+1, step, rN, rE, nLat, nLng, r2);
            if (r2 < 0) break;
            lat=nLat; lng=nLng; r=r2;
            if (r2 < 0.001) break;
        }
        if (r > 0.001 && r < 0.05) {
            // 物理追踪精修一轮：步长 0.4r，压到 5m 内
            double step = MAX(0.002, r * 0.4);
            double dLat = step/111.32, dLng = step/(111.32*cos(lat*M_PI/180.0));
            double rN = bh_argo_distanance_once(uid, lat+dLat, lng, token);
            double rE = bh_argo_distanance_once(uid, lat, lng+dLng, token);
            probes += 2;
            if (rN > 0 && rE > 0) {
                double d = r*r, off2=step*step, den=2*step;
                double xE=((d-rE*rE)+off2)/den, yN=((d-rN*rN)+off2)/den;
                double nLat=lat+yN/111.32, nLng=lng+xE/(111.32*cos(lat*M_PI/180.0));
                double r2=bh_argo_distanance_once(uid, nLat, nLng, token); probes++;
                if (r2 >= 0 && r2 < r) { lat=nLat; lng=nLng; r=r2; }
                BHLog(@"[BHTrack] argo fine step=%.3f r2=%.4f", step, r);
            }
        }
        // 最终再压一轮，争取服务端四舍五入到 0.00
        for (int k=0; k<2 && r > 0.004 && r < 0.05 && mode != 1; k++) {
            double step = MAX(0.002, r*0.3);
            double dLat=step/111.32, dLng=step/(111.32*cos(lat*M_PI/180.0));
            double rN=bh_argo_distanance_once(uid, lat+dLat, lng, token); probes++;
            double rE=bh_argo_distanance_once(uid, lat, lng+dLng, token); probes++;
            if (rN>0 && rE>0) {
                double d=r*r, off2=step*step, den=2*step;
                double xE=((d-rE*rE)+off2)/den, yN=((d-rN*rN)+off2)/den;
                double nLat=lat+yN/111.32, nLng=lng+xE/(111.32*cos(lat*M_PI/180.0));
                double r2=bh_argo_distanance_once(uid,nLat,nLng,token); probes++;
                if (r2>=0 && r2<r){ lat=nLat; lng=nLng; r=r2; }
                BHLog(@"[BHTrack] argo fine2 step=%.3f r2=%.4f", step, r);
            }
        }
        BOOL ok = (r >= 0 && r < 0.02);
        BHLog(@"[BHTrack] argo done ok=%d residual=%.4f probes=%ld", ok?1:0, r, (long)probes);
        dispatch_async(dispatch_get_main_queue(),^{ done(ok, lat, lng, r, r, probes, ok?nil:@"not converged"); });
    });
}

static NSInteger gTrackToken=0;
static BOOL gNoFold=NO;
static void bh_track_run(NSInteger mode, NSString *uid, double startDist,
                         void (^done)(BOOL ok, double lat, double lng, double residual, double realDist, NSInteger probes, NSString *err)) {
    NSInteger myToken = ++gTrackToken;
    double lat0 = 0, lng0 = 0;
    if (!BHVLocHasTarget() || !uid.length) { done(NO,0,0,0,0,0,uid.length?@"no virtual target":@"no uid"); return; }
    BHVLocGetTarget(&lat0, &lng0);
    double origLat = lat0, origLng = lng0;
    BHLog(@"[BHTrack] solve start mode=%ld uidLen=%lu startDist=%.2f", (long)mode, (unsigned long)uid.length, startDist);
    NSString *argoTok = BHCapturedHeader(@"Authorization");
    if (argoTok.length && !gNoFold) {
        BHLog(@"[BHTrack] route=fold-raw-first");
        bh_track_fold_try(uid, ^(BOOL ok, double fla, double fln) {
            if (myToken != gTrackToken) return;
            if (ok) {
                BHLog(@"[BHTrack] fold hit exact %.6f,%.6f", fla, fln);
                bh_track_apply_location(fla, fln);
                done(YES, fla, fln, 0, 0, 0, nil);
            } else {
                gNoFold = YES;
                BHLog(@"[BHTrack] fold miss -> argo once");
                bh_track_run(mode, uid, -1, done);
            }
        }, 3.0);
        return;
    }
    if (argoTok.length) {
        BHLog(@"[BHTrack] route=argo");
        bh_track_run_argo(mode, uid, done);
        return;
    }
    BOOL foldOn = !gNoFold;
    if (foldOn) {
        bh_track_fold_try(uid, ^(BOOL ok, double fla, double fln) {
            if (myToken != gTrackToken) return;
            if (ok) {
                BHLog(@"[BHTrack] fold hit ★ lat=%.6f lng=%.6f", fla, fln);
                bh_track_apply_location(fla, fln);
                done(YES, fla, fln, 0, 0, 0, nil);
            } else {
                BHLog(@"[BHTrack] fold miss -> distance probes");
                gNoFold = YES;
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1*NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ if (myToken == gTrackToken) bh_track_run(mode, uid, -1, done); });
            }
        }, 3.0);
        return;
    }
    __block NSInteger attempts = 0;
    __block void (^stepFinish)(BOOL,double,double,double,double,NSInteger,NSString*);
    stepFinish = ^(BOOL ok, double lat, double lng, double residual, double realDist, NSInteger probes, NSString *err) {
        if (myToken != gTrackToken) return;
        if ((!ok || residual > 0.12) && attempts < 1) {
            attempts++;
            BHLog(@"[BHTrack] solve retry attempt=2");
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.30 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                bh_track_run(mode, uid, -1, done);
            });
            return;
        }
        if (myToken != gTrackToken) return;
        if (ok) {
            BHLog(@"[BHTrack] solve auto-apply target %.6f,%.6f (0 distance)", lat, lng);
            bh_track_apply_location(lat, lng);
        } else {
            BHVLocSetTarget(origLat, origLng);
            BHLog(@"[BHTrack] solve restore origin %.6f,%.6f", origLat, origLng);
        }
        done(ok, lat, lng, residual, realDist, probes, err);
    };
    dispatch_async(dispatch_get_main_queue(), ^{
        void (^afterBase)(BOOL ok, double r0, NSString *e0) = ^(BOOL ok, double r0, NSString *e0) {
            if (!ok) { stepFinish(NO,0,0,0,0,0,e0); return; }
            double dkm = MAX(0.2, MIN(2000.0, r0 * 0.8));
            double dlat = dkm / 111.0;
            double dlng = dkm / (111.0 * MAX(0.2, cos(lat0 * M_PI / 180.0)));
            double eLat = lat0, eLng = lng0 + dlng;
            double nLat = lat0 + dlat, nLng = lng0;
            double sLat = lat0 - dlat, sLng = lng0;
            __block NSInteger probes = 1;
            bh_track_probe(uid, eLat, eLng, ^(BOOL ok1, double r1, NSString *e1) {
                if (!ok1) { stepFinish(NO,0,0,0,0,probes,e1); return; }
                probes++;
                bh_track_probe(uid, nLat, nLng, ^(BOOL ok2, double r2, NSString *e2) {
                    if (!ok2) { stepFinish(NO,0,0,0,0,probes,e2); return; }
                    probes++;
                    bh_track_probe(uid, sLat, sLng, ^(BOOL ok3, double r3, NSString *e3) {
                        if (!ok3) { stepFinish(NO,0,0,0,0,probes,e3); return; }
                        probes++;
                        // 三圆：以起点为原点，东向 x km、北向 y km
                        double dx = dlng * 111.0 * cos(lat0 * M_PI / 180.0);
                        double a = (r0*r0 - r1*r1 + dx*dx) / (2.0 * dx);
                        double h2 = r0*r0 - a*a;
                        double h = h2 > 0 ? sqrt(h2) : 0;
                        // 北/南候选残差选择
                        double targetLng = lng0 + a / (111.0 * MAX(0.2, cos(lat0 * M_PI / 180.0)));
                        double candNLat = lat0 + h / 111.0;
                        double candSLat = lat0 - h / 111.0;
                        double pnLat = sqrt(pow((candNLat - nLat) * 111.0, 2) + pow((targetLng - nLng) * 111.0 * cos(lat0*M_PI/180.0), 2));
                        double psLat = sqrt(pow((candSLat - sLat) * 111.0, 2) + pow((targetLng - sLng) * 111.0 * cos(lat0*M_PI/180.0), 2));
                        double dN = fabs(pnLat - r2);
                        double dS = fabs(psLat - r3);
                        double targetLat = (dN <= dS) ? candNLat : candSLat;
                        BHLog(@"[BHTrack] cand pick N=%.3f(e%.3f) S=%.3f(e%.3f) -> %.6f", pnLat, dN, psLat, dS, targetLat);
                        BHLog(@"[BHTrack] solve est lat=%.6f lng=%.6f a=%.3f h=%.3f candN=%.3f candS=%.3f", targetLat, targetLng, a, h, dN, dS);
                        bh_track_probe(uid, targetLat, targetLng, ^(BOOL ok4, double r4, NSString *e4) {
                            if (!ok4) { stepFinish(NO,0,0,0,0,probes,e4); return; }
                            probes++;
                            if (r4 <= 0.05 || dkm < 0.06) {
                                BHLog(@"[BHTrack] solve success residual=%.4f probes=%ld", r4, (long)probes);
                                stepFinish(YES, targetLat, targetLng, r4, r4, probes, nil);
                                return;
                            }
                            double d2 = MAX(0.05, MIN(500.0, r4 * 0.6));
                            double dlng2 = d2 / (111.0 * MAX(0.2, cos(targetLat * M_PI / 180.0)));
                            bh_track_probe(uid, targetLat, targetLng + dlng2, ^(BOOL ok5, double r5, NSString *e5) {
                                if (!ok5) { stepFinish(NO,0,0,0,0,probes,e5); return; }
                                probes++;
                                double bx = dlng2 * 111.0 * cos(targetLat * M_PI / 180.0);
                                double aa = (r4*r4 - r5*r5 + bx*bx) / (2.0 * bx);
                                double lngF = targetLng + aa / (111.0 * MAX(0.2, cos(targetLat * M_PI / 180.0)));
                                double latF = targetLat;
                                bh_track_probe(uid, latF, lngF, ^(BOOL ok6, double r6, NSString *e6) {
                                    if (!ok6) { stepFinish(NO,0,0,0,0,probes,e6); return; }
                                    probes++;
                                    BHLog(@"[BHTrack] solve refine residual=%.4f probes=%ld", r6, (long)probes);
                                    stepFinish(r6 <= 0.10, latF, lngF, r6, r6, probes, (r6 <= 0.10 ? nil : @"residual too high"));
                                });
                            });
                        });
                    });
                });
            });
        };
        bh_track_probe(uid, lat0, lng0, afterBase);
    });
}

@interface BHTrackFlowController : NSObject <UIGestureRecognizerDelegate>
@property (nonatomic, strong) UIView *overlay;
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UIView *water;
@property (nonatomic, strong) UIView *mapView;
@property (nonatomic, strong) UIView *mapInner;
@property (nonatomic, strong) UIView *pinBody;
@property (nonatomic, strong) UIView *pinShadow;
@property (nonatomic, strong) UILabel *toast;
@property (nonatomic, assign) NSInteger modeIdx;
@property (nonatomic, assign) NSInteger generation;
@property (nonatomic, assign) BOOL closing;
@property (nonatomic, copy) NSString *trackUID;
@property (nonatomic, strong) UIImage *trackAvatar; // EXP118 pin avatar (UI only)
@property (nonatomic, assign) double startDistance;
@property (nonatomic, assign) double resultLat, resultLng, resultResidual, resultRealDist;
@property (nonatomic, assign) NSInteger resultProbes;
@property (nonatomic, assign) NSTimeInterval resultElapsed;
@property (nonatomic, assign) BOOL resultValid;
@property (nonatomic, strong) UILabel *statLabel;
@property (nonatomic, strong) UILabel *coordLabel;
@property (nonatomic, strong) UIButton *locateBtn;
- (void)showLoadingForMode:(NSInteger)idx;
- (void)close;
@end

static BHTrackFlowController *bh_track_flow(void) {
    static BHTrackFlowController *ctrl = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ ctrl = [[BHTrackFlowController alloc] init]; });
    return ctrl;
}

@implementation BHTrackFlowController

- (UIWindow *)keyWindow {
    UIWindow *kw = [UIApplication sharedApplication].keyWindow;
    if (!kw) {
        for (UIWindow *w in [UIApplication sharedApplication].windows) {
            if (w.isKeyWindow) { kw = w; break; }
        }
    }
    if (!kw) kw = [UIApplication sharedApplication].windows.firstObject;
    return kw;
}

- (void)showToast:(NSString *)text {
    self.toast.text = text;
    [self.toast sizeToFit];
    CGRect f = self.toast.frame;
    f.size.width += 32;
    f.size.height = 32;
    f.origin.x = (self.overlay.bounds.size.width - f.size.width) / 2.0;
    f.origin.y = self.overlay.bounds.size.height - 76 - 32;
    self.toast.frame = f;
    [UIView animateWithDuration:0.22 animations:^{ self.toast.alpha = 1.0; } completion:^(BOOL fin) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.3 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [UIView animateWithDuration:0.22 animations:^{ self.toast.alpha = 0.0; }];
        });
    }];
}

- (UIButton *)capsuleButton:(NSString *)title frame:(CGRect)frame blue:(BOOL)blue {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    b.frame = frame;
    [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:blue ? [UIColor colorWithRed:0.11 green:0.44 blue:0.88 alpha:1]
                          : [UIColor colorWithWhite:0.07 alpha:1]
            forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    b.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.6];
    b.layer.cornerRadius = frame.size.height / 2.0;
    b.layer.cornerCurve = kCACornerCurveContinuous;
    b.layer.borderWidth = 1.0;
    b.layer.borderColor = [UIColor colorWithRed:0.35 green:0.63 blue:1.0 alpha:0.5].CGColor;
    [b addTarget:self action:@selector(btnDown:) forControlEvents:UIControlEventTouchDown];
    [b addTarget:self action:@selector(btnUp:)
        forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    return b;
}

- (void)btnDown:(UIButton *)b {
    BHLog(@"[BHTrack] 入口 flowBtnDown title=%@", b.currentTitle);
    [UIView animateWithDuration:0.08 animations:^{
        b.transform = CGAffineTransformMakeScale(0.94, 0.94);
        b.alpha = 0.86;
    }];
}

- (void)btnUp:(UIButton *)b {
    [UIView animateWithDuration:0.20 delay:0 usingSpringWithDamping:0.6 initialSpringVelocity:0.5
                        options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        b.transform = CGAffineTransformIdentity;
        b.alpha = 1.0;
    } completion:nil];
}

- (void)actionToast:(UIButton *)b {
    BHLog(@"[BHTrack] 入口 flowAction title=%@", b.currentTitle);
    [self showToast:b.currentTitle];
}

- (void)redoTapped:(UIButton *)b {
    BHLog(@"[BHTrack] 入口 flowRedo real=1");
    if (!self.trackUID.length) { [self showToast:@"无目标 UID"]; return; }
    [self showToast:@"重新解算中…"];
    NSInteger gen = self.generation;
    bh_track_run(self.modeIdx, self.trackUID, self.startDistance, ^(BOOL ok, double lat, double lng, double residual, double realDist, NSInteger probes, NSString *err) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (gen != self.generation) return;
            [self applyResultOk:ok lat:lat lng:lng residual:residual realDist:realDist probes:probes err:err];
            if (self.statLabel) self.statLabel.text = ok ? [NSString stringWithFormat:@"✓ 精确收敛 · 残余%ld米 · 探测%ld次",(long)round(residual*1000),(long)probes] : @"✕ 未收敛 · 请重试";
            if (self.coordLabel) self.coordLabel.text = ok ? [NSString stringWithFormat:@"%.6f, %.6f",lat,lng] : @"——, ——";
            if (ok && self.pinBody) [self playPinDrop];
            [self showToast:ok?@"重新解算完成":@"重新解算失败"];
        });
    });
}

- (void)locateTapped:(UIButton *)b {
    BHLog(@"[BHTrack] 入口 flowLocate real=1 valid=%d", self.resultValid?1:0);
    if (!self.resultValid) { [self showToast:@"当前没有有效坐标"]; return; }
    bh_track_apply_location(self.resultLat, self.resultLng);
    [self showToast:@"已定位到此 · 距离列表刷新中"];
}

- (void)mapTapped:(UIButton *)b {
    BHLog(@"[BHTrack] 入口 flowMap real=1 valid=%d", self.resultValid?1:0);
    if (!self.resultValid) { [self showToast:@"当前没有有效坐标"]; return; }
    NSString *u = [NSString stringWithFormat:@"maps://?ll=%.6f,%.6f&q=目标位置", self.resultLat, self.resultLng];
    NSURL *url = [NSURL URLWithString:u];
    if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    [self showToast:@"已打开系统地图"];
}

- (void)cancelTapped:(UIButton *)b {
    BHLog(@"[BHTrack] 入口 flowCancel");
    [self close];
}

- (void)closeTapped:(UIButton *)b {
    BHLog(@"[BHTrack] 入口 flowClose");
    [self close];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceiveTouch:(UITouch *)t {
    if (g.view == self.overlay) {
        return ![t.view isDescendantOfView:self.card];
    }
    UIView *p = t.view;
    while (p && p != self.card) {
        if ([p isKindOfClass:[UIControl class]]) return NO;
        p = p.superview;
    }
    return YES;
}

- (void)overlayTapped:(UITapGestureRecognizer *)g {
    BHLog(@"[BHTrack] 入口 flowOverlayTap");
    [self close];
}

- (void)cardTapped:(UITapGestureRecognizer *)g {
    BHLog(@"[BHTrack] 入口 flowCardTap");
    CGPoint p = [g locationInView:self.card];
    BHVLocWaterRipple(self.water, p, 3);
}

- (void)close {
    BHLog(@"[BHTrack] 入口 flowCloseAll");
    if (self.closing || !self.overlay) return;
    self.closing = YES;
    self.generation++;
    BHVLocWaterStop(self.water);
    [self.card.layer removeAllAnimations];
    __weak typeof(self) ws = self;
    [UIView animateWithDuration:0.35 delay:0
                        options:UIViewAnimationOptionCurveEaseIn | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        ws.card.transform = CGAffineTransformMakeScale(0.94, 0.94);
        ws.card.alpha = 0.0;
    } completion:^(BOOL fin) {
        [ws.overlay removeFromSuperview];
        ws.overlay = nil;
        ws.card = nil;
        ws.water = nil;
        ws.mapView = nil;
        ws.mapInner = nil;
        ws.pinBody = nil;
        ws.pinShadow = nil;
        ws.toast = nil;
        ws.closing = NO;
    }];
}

// 建玻璃卡（材质同虚拟定位面板）：返回 card，water 挂好，触摸涟漪手势装好
- (UIView *)makeCardWithFrame:(CGRect)frame {
    UIView *card = [[UIView alloc] initWithFrame:frame];
    card.backgroundColor = [UIColor clearColor];
    card.layer.cornerRadius = 38;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.clipsToBounds = NO;
    card.layer.shadowColor = [UIColor colorWithRed:0.06 green:0.12 blue:0.27 alpha:1].CGColor;
    card.layer.shadowOpacity = 0.32;
    card.layer.shadowOffset = CGSizeMake(0, 22);
    card.layer.shadowRadius = 44;
    [self.overlay addSubview:card];

    NSString *glassMode = nil;
    UIView *glass = BHVLocMakeGlass(38, &glassMode);
    glass.frame = card.bounds;
    glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    for (CALayer *sl in glass.layer.sublayers) sl.frame = glass.bounds;
    [card addSubview:glass];
    BHVLocApplyEdgeFringe(card, 38);

    self.water = BHVLocMakeWaterView(card.bounds, 38);
    [card addSubview:self.water];

    UITapGestureRecognizer *cardTap = [[UITapGestureRecognizer alloc]
        initWithTarget:self action:@selector(cardTapped:)];
    cardTap.delegate = self;
    [card addGestureRecognizer:cardTap];
    BHLog(@"[BHTrack] flow card glass=%@ %.0fx%.0f", glassMode ?: @"none",
          frame.size.width, frame.size.height);
    return card;
}

- (void)enterCard:(UIView *)card {
    card.transform = CGAffineTransformMakeScale(0.94, 0.94);
    card.alpha = 0.0;
    [UIView animateWithDuration:0.42 delay:0 usingSpringWithDamping:0.88 initialSpringVelocity:0.25
                        options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        card.transform = CGAffineTransformIdentity;
        card.alpha = 1.0;
    } completion:^(BOOL fin) {
        card.transform = CGAffineTransformIdentity;
        card.alpha = 1.0;
        BHVLocSweepOnce(card);
    }];
}

- (UILabel *)label:(NSString *)text frame:(CGRect)frame size:(CGFloat)size
              bold:(BOOL)bold color:(UIColor *)color align:(NSTextAlignment)align {
    UILabel *l = [[UILabel alloc] initWithFrame:frame];
    l.text = text;
    l.font = bold ? [UIFont boldSystemFontOfSize:size] : [UIFont systemFontOfSize:size];
    l.textColor = color;
    l.textAlignment = align;
    bhv_textShadow(l);
    return l;
}

- (void)homeBtnTapped:(UIButton *)b {
    BHLog(@"[BHTrack] 入口 homeBtnTapped title=%@", b.currentTitle);
    NSInteger mode = bh_track_enabled_mode();
    if (mode < 0) { bh_track_home_refresh_all(); return; }
    NSString *uid = nil; double dist = -1;
    Class headerCls = objc_getClass("BDHomePageHeaderView");
    UIView *header = nil;
    @try {
        UIView *v = b;
        while (v && !(headerCls && [v isKindOfClass:headerCls])) v = v.superview;
        header = v;
        if (!header && headerCls) {
            NSMutableArray *stack = [NSMutableArray arrayWithObject:[UIApplication sharedApplication].keyWindow.rootViewController.view];
            while (stack.count && !header) {
                UIView *x = [stack lastObject]; [stack removeLastObject];
                if ([x isKindOfClass:headerCls]) { header = x; break; }
                for (UIView *sub in x.subviews) [stack addObject:sub];
            }
        }
        if (header) {
            for (NSString *k in @[@"realUserId",@"userId"]) {
                id x = [header valueForKey:k];
                if (x && [x description].length && ![[x description] isEqualToString:@"0"]) { uid = [x description]; break; }
            }
            id ui = [header valueForKey:@"userInfo"];
            if (ui) {
                if (!uid.length) for (NSString *k in @[@"target_uid",@"uid",@"user_id"]) { id x=[ui valueForKey:k]; if (x && [x description].length) { uid=[x description]; break; } }
                for (NSString *k in @[@"distance",@"dist"]) { id x=[ui valueForKey:k]; if ([x respondsToSelector:@selector(doubleValue)]) { dist=[x doubleValue]; break; } }
            }
        }
    } @catch (NSException *e) { BHLog(@"[BHTrack] home uid read err=%@", e.reason); }
    // EXP118: capture homepage avatar image for result pin (UI only)
    self.trackAvatar = nil;
    @try{ UIView *root = [UIApplication sharedApplication].keyWindow ?: header;
        // EXP119: avatar lives in homepage VC view (top-left circle), not
        // in header subtree; grey empty pin = placeholder captured. Search
        // whole window, require circular, top area, real image >=80px.
        NSMutableArray *stack=[NSMutableArray arrayWithObject:root]; UIImageView *best=nil; CGFloat bestA=0; int guard=0;
        while(stack.count && guard++<800){ UIView *x=[stack lastObject]; [stack removeLastObject];
            if([x isKindOfClass:[UIImageView class]] && x.window){ UIImageView *iv=(UIImageView*)x; CGFloat w=iv.frame.size.width,h=iv.frame.size.height;
                CGRect wf=[iv convertRect:iv.bounds toView:nil];
                if(iv.image && iv.image.size.width>=80 && w>=56 && w<=160 && fabs(w-h)<6 && iv.layer.cornerRadius>=w/3.0 && wf.origin.y<420 && wf.origin.x<240 && w*h>bestA){ best=iv; bestA=w*h; } }
            for(UIView *sub in x.subviews) [stack addObject:sub]; }
        if(best) self.trackAvatar = best.image;
        BHLog(@"[BHTrack] v119 avatar capture ok=%d size=%.0fx%.0f tag=076ALBUMCITY120", self.trackAvatar?1:0, self.trackAvatar?self.trackAvatar.size.width:0, self.trackAvatar?self.trackAvatar.size.height:0);
    }@catch(__unused NSException *e){}
    self.trackUID = uid ?: @"";
    self.startDistance = dist;
    BHLog(@"[BHTrack] home start mode=%ld header=%d uidLen=%lu dist=%.2f", (long)mode, header?1:0, (unsigned long)self.trackUID.length, dist);
    // 总是打开加载窗，避免“点了没反应”；无 uid 时 1.6s 后显示未收敛
    [self showLoadingForMode:mode];
}

- (void)showLoadingForMode:(NSInteger)idx {
    BHLog(@"[BHTrack] 入口 flowShowLoading mode=%ld build=076ALBUMCITY116", (long)idx);
    if (self.overlay || idx < 0 || idx > 2) return;
    UIWindow *kw = [self keyWindow];
    if (!kw) { BHLog(@"[BHTrack] flow show fail noWindow=1"); return; }
    self.modeIdx = idx;
    NSInteger gen = ++self.generation;

    self.overlay = [[UIView alloc] initWithFrame:kw.bounds];
    self.overlay.backgroundColor = [UIColor clearColor];
    self.overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    UITapGestureRecognizer *blankTap = [[UITapGestureRecognizer alloc]
        initWithTarget:self action:@selector(overlayTapped:)];
    blankTap.delegate = self;
    [self.overlay addGestureRecognizer:blankTap];
    [kw addSubview:self.overlay];

    CGFloat cardW = MIN(300.0, kw.bounds.size.width - 24.0);
    CGFloat cardH = 246.0;
    CGFloat cardX = (kw.bounds.size.width - cardW) / 2.0;
    CGFloat cardY = (kw.bounds.size.height - cardH) / 2.0;
    self.card = [self makeCardWithFrame:CGRectMake(cardX, cardY, cardW, cardH)];

    CGFloat pad = 18.0;
    [self.card addSubview:[self label:kBHTrackModeNames[idx]
                                 frame:CGRectMake(pad, pad, cardW - pad * 2, 26)
                                  size:19 bold:YES
                                 color:[UIColor colorWithWhite:0.07 alpha:1]
                                 align:NSTextAlignmentCenter]];
    [self.card addSubview:[self label:@"隐藏距离处理 · UID ——"
                                 frame:CGRectMake(pad, pad + 33, cardW - pad * 2, 16)
                                  size:12 bold:NO
                                 color:[UIColor colorWithWhite:0.33 alpha:1]
                                 align:NSTextAlignmentCenter]];
    UIActivityIndicatorView *spin = [[UIActivityIndicatorView alloc]
        initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
    spin.frame = CGRectMake((cardW - 34) / 2.0, pad + 33 + 16 + 22, 34, 34);
    [spin startAnimating];
    [self.card addSubview:spin];
    [self.card addSubview:[self label:@"正在验证候选位置…"
                                 frame:CGRectMake(pad, pad + 33 + 16 + 22 + 34 + 14, cardW - pad * 2, 20)
                                  size:14 bold:NO
                                 color:[UIColor colorWithWhite:0.13 alpha:1]
                                 align:NSTextAlignmentCenter]];
    UIButton *cancel = [self capsuleButton:@"取消"
                                     frame:CGRectMake(pad, cardH - pad - 48, cardW - pad * 2, 48)
                                      blue:NO];
    cancel.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [cancel addTarget:self action:@selector(cancelTapped:) forControlEvents:UIControlEventTouchUpInside];
    [self.card addSubview:cancel];

    [self makeToast];
    [self enterCard:self.card];
    BHLog(@"[BHTrack] flow loading ok mode=%@", kBHTrackModeNames[idx]);

    CFAbsoluteTime t0 = CFAbsoluteTimeGetCurrent();
    gNoFold = NO;
    bh_track_run(idx, self.trackUID ?: @"", self.startDistance, ^(BOOL ok, double lat, double lng, double residual, double realDist, NSInteger probes, NSString *err) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (gen != self.generation || !self.overlay) return;
            [self applyResultOk:ok lat:lat lng:lng residual:residual realDist:realDist probes:probes err:err];
            double dt = CFAbsoluteTimeGetCurrent() - t0;
            if (dt < 1.6) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((1.6 - dt) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    if (gen != self.generation || !self.overlay) return;
                    [self showResult];
                });
            } else {
                [self showResult];
            }
        });
    });
}

- (void)makeToast {
    self.toast = [[UILabel alloc] initWithFrame:CGRectZero];
    self.toast.font = [UIFont boldSystemFontOfSize:12];
    self.toast.textColor = [UIColor whiteColor];
    self.toast.textAlignment = NSTextAlignmentCenter;
    self.toast.backgroundColor = [UIColor colorWithRed:0.08 green:0.09 blue:0.11 alpha:0.88];
    self.toast.layer.cornerRadius = 16;
    self.toast.layer.cornerCurve = kCACornerCurveContinuous;
    self.toast.clipsToBounds = YES;
    self.toast.alpha = 0.0;
    self.toast.userInteractionEnabled = NO;
    [self.overlay addSubview:self.toast];
}

// 地图占位区：示意路网（色块 + 白路 + 河），无真实地名坐标
- (UIView *)makeMapWithFrame:(CGRect)frame {
    UIView *map = [[UIView alloc] initWithFrame:frame];
    map.backgroundColor = [UIColor colorWithRed:0.91 green:0.94 blue:0.89 alpha:1];
    map.layer.cornerRadius = 26;
    map.layer.cornerCurve = kCACornerCurveContinuous;
    map.clipsToBounds = YES;

    UIView *inner = [[UIView alloc] initWithFrame:map.bounds];
    inner.userInteractionEnabled = NO;
    [map addSubview:inner];
    self.mapInner = inner;
    CGFloat W = frame.size.width, H = frame.size.height;
    CGFloat sx = W / 320.0, sy = H / 300.0;
    NSArray<NSArray<NSNumber *> *> *blocks = @[
        @[@18, @18, @70, @52, @0], @[@104, @14, @58, @44, @1],
        @[@196, @22, @86, @58, @0], @[@24, @96, @52, @70, @1],
        @[@216, @104, @70, @64, @2], @[@36, @196, @84, @62, @0],
        @[@196, @198, @92, @66, @1],
    ];
    NSArray<UIColor *> *fills = @[
        [UIColor colorWithRed:0.95 green:0.91 blue:0.81 alpha:1],
        [UIColor colorWithRed:0.89 green:0.93 blue:0.85 alpha:1],
        [UIColor colorWithRed:0.94 green:0.89 blue:0.78 alpha:1],
    ];
    for (NSArray<NSNumber *> *b in blocks) {
        UIView *v = [[UIView alloc] initWithFrame:CGRectMake(
            b[0].doubleValue * sx, b[1].doubleValue * sy,
            b[2].doubleValue * sx, b[3].doubleValue * sy)];
        v.backgroundColor = fills[b[4].integerValue];
        v.layer.cornerRadius = 6;
        [inner addSubview:v];
    }
    // 河
    CAShapeLayer *river = [CAShapeLayer layer];
    UIBezierPath *rp = [UIBezierPath bezierPath];
    [rp moveToPoint:CGPointMake(0, 262 * sy)];
    [rp addCurveToPoint:CGPointMake(W, 252 * sy)
          controlPoint1:CGPointMake(90 * sx, 240 * sy)
          controlPoint2:CGPointMake(210 * sx, 286 * sy)];
    river.path = rp.CGPath;
    river.strokeColor = [UIColor colorWithRed:0.74 green:0.84 blue:0.95 alpha:1].CGColor;
    river.fillColor = [UIColor clearColor].CGColor;
    river.lineWidth = 15 * sy;
    [inner.layer addSublayer:river];
    // 路
    CAShapeLayer *roads = [CAShapeLayer layer];
    UIBezierPath *p = [UIBezierPath bezierPath];
    for (NSNumber *y in @[@84, @182]) {
        [p moveToPoint:CGPointMake(0, y.doubleValue * sy)];
        [p addLineToPoint:CGPointMake(W, y.doubleValue * sy)];
    }
    for (NSNumber *x in @[@92, @182, @262]) {
        [p moveToPoint:CGPointMake(x.doubleValue * sx, 0)];
        [p addLineToPoint:CGPointMake(x.doubleValue * sx, H)];
    }
    roads.path = p.CGPath;
    roads.strokeColor = [UIColor whiteColor].CGColor;
    roads.lineWidth = 13 * MIN(sx, sy);
    [inner.layer addSublayer:roads];
    CAShapeLayer *dash = [CAShapeLayer layer];
    dash.path = p.CGPath;
    dash.strokeColor = [UIColor colorWithRed:0.85 green:0.82 blue:0.74 alpha:1].CGColor;
    dash.lineWidth = 1.4;
    dash.lineDashPattern = @[@7, @6];
    dash.fillColor = [UIColor clearColor].CGColor;
    [inner.layer addSublayer:dash];
    return map;
}

- (UILabel *)pill:(NSString *)text frame:(CGRect)frame {
    UILabel *l = [[UILabel alloc] initWithFrame:frame];
    l.text = text;
    l.font = [UIFont boldSystemFontOfSize:12];
    l.textColor = [UIColor colorWithWhite:0.13 alpha:1];
    l.textAlignment = NSTextAlignmentCenter;
    l.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.88];
    l.layer.cornerRadius = frame.size.height / 2.0;
    l.layer.cornerCurve = kCACornerCurveContinuous;
    l.layer.borderWidth = 1.0;
    l.layer.borderColor = [UIColor colorWithRed:0.35 green:0.63 blue:1.0 alpha:0.4].CGColor;
    l.clipsToBounds = YES;
    return l;
}

- (void)applyResultOk:(BOOL)ok lat:(double)lat lng:(double)lng residual:(double)residual realDist:(double)realDist probes:(NSInteger)probes err:(NSString *)err {
    self.resultValid = ok;
    self.resultLat = lat; self.resultLng = lng; self.resultResidual = residual;
    self.resultRealDist = realDist; self.resultProbes = probes;
    BHLog(@"[BHTrack] flow solve ok=%d residual=%.4f probes=%ld err=%@", ok?1:0, residual, (long)probes, err ?: @"-");
}

- (void)showResult {
    BHLog(@"[BHTrack] 入口 flowShowResult mode=%@", kBHTrackModeNames[self.modeIdx]);
    UIView *old = self.card;
    BHVLocWaterStop(self.water);
    UIWindow *kw = [self keyWindow];
    CGFloat cardW = MIN(348.0, kw.bounds.size.width - 20.0);
    CGFloat mapH = 300.0;
    CGFloat cardH = 16 + 34 + 14 + mapH + 14 + 46 + 16;
    CGFloat cardX = (kw.bounds.size.width - cardW) / 2.0;
    CGFloat cardY = MAX(40.0, (kw.bounds.size.height - cardH) / 2.0);
    self.card = [self makeCardWithFrame:CGRectMake(cardX, cardY, cardW, cardH)];
    [UIView animateWithDuration:0.35 delay:0
                        options:UIViewAnimationOptionCurveEaseIn
                     animations:^{
        old.transform = CGAffineTransformMakeScale(0.94, 0.94);
        old.alpha = 0.0;
    } completion:^(BOOL fin) { [old removeFromSuperview]; }];

    CGFloat pad = 16.0;
    NSString *title = [NSString stringWithFormat:@"◎ 对方位置 · %@", kBHTrackModeNames[self.modeIdx]];
    UILabel *t = [self label:title frame:CGRectMake(pad, pad, cardW - pad * 2 - 92, 34)
                        size:17 bold:YES color:[UIColor colorWithWhite:0.07 alpha:1]
                       align:NSTextAlignmentLeft];
    t.adjustsFontSizeToFitWidth = YES;
    t.minimumScaleFactor = 0.8;
    [self.card addSubview:t];
    UIButton *closeBtn = [self capsuleButton:@"关闭"
                                       frame:CGRectMake(cardW - pad - 84, pad + 1, 84, 32)
                                        blue:NO];
    [closeBtn addTarget:self action:@selector(closeTapped:) forControlEvents:UIControlEventTouchUpInside];
    [self.card addSubview:closeBtn];

    self.mapView = [self makeMapWithFrame:CGRectMake(pad, pad + 34 + 14, cardW - pad * 2, mapH)];
    [self.card addSubview:self.mapView];
    CGFloat mapW = cardW - pad * 2;

    NSString *statText = self.resultValid
        ? [NSString stringWithFormat:@"✓ 精确收敛 · 残余%ld米 · 探测%ld次", (long)round(self.resultResidual*1000), (long)self.resultProbes]
        : @"✕ 未收敛 · 请重试";
    UILabel *stat = [self pill:statText frame:CGRectMake(10, 10, 260, 28)];
    [self.mapView addSubview:stat];
    self.statLabel = stat;
    NSString *coordText = self.resultValid
        ? [NSString stringWithFormat:@"%.6f, %.6f", self.resultLat, self.resultLng]
        : @"——, ——";
    UILabel *coord = [self pill:coordText frame:CGRectMake(10, mapH - 70, 168, 28)];
    [self.mapView addSubview:coord];
    self.coordLabel = coord;


    // 图钉：阴影 + 果冻本体（钉尖为变换原点）
    CGFloat pinCX = mapW / 2.0;
    CGFloat pinTipY = mapH * 0.46 + 34;
    self.pinShadow = [[UIView alloc] initWithFrame:CGRectMake(pinCX - 23, pinTipY + 2, 46, 13)];
    self.pinShadow.backgroundColor = [UIColor colorWithRed:0.12 green:0.16 blue:0.24 alpha:0.42];
    self.pinShadow.layer.cornerRadius = 6.5;
    self.pinShadow.userInteractionEnabled = NO;
    [self.mapView addSubview:self.pinShadow];

    UIView *pinBody = [[UIView alloc] initWithFrame:CGRectMake(pinCX - 30, pinTipY - 58, 60, 58)];
    pinBody.userInteractionEnabled = NO;
    pinBody.layer.anchorPoint = CGPointMake(0.5, 1.0);
    pinBody.layer.position = CGPointMake(pinCX, pinTipY);
    UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(13, 0, 34, 38)];
    dot.backgroundColor = [UIColor clearColor];
    CAShapeLayer *pinShape = [CAShapeLayer layer];
    UIBezierPath *pp = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(0, 0, 34, 34)];
    UIBezierPath *tail = [UIBezierPath bezierPath];
    [tail moveToPoint:CGPointMake(9, 26)];
    [tail addLineToPoint:CGPointMake(25, 26)];
    [tail addLineToPoint:CGPointMake(17, 38)];
    [tail closePath];
    [pp appendPath:tail];
    pinShape.path = pp.CGPath;
    pinShape.fillColor = [UIColor colorWithRed:0.90 green:0.28 blue:0.30 alpha:1].CGColor;
    pinShape.strokeColor = [UIColor whiteColor].CGColor;
    pinShape.lineWidth = 3;
    pinShape.lineJoin = kCALineJoinRound;
    [dot.layer addSublayer:pinShape];
    [pinBody addSubview:dot];
    if (self.trackAvatar) { // EXP118 avatar pin: circular avatar + white border, red tail kept
        UIImageView *av = [[UIImageView alloc] initWithFrame:CGRectMake(13, 0, 34, 34)];
        av.image = self.trackAvatar; av.contentMode = UIViewContentModeScaleAspectFill;
        av.layer.cornerRadius = 17; av.layer.masksToBounds = YES;
        av.layer.borderColor = [UIColor whiteColor].CGColor; av.layer.borderWidth = 3;
        [pinBody addSubview:av];
    } else {
        UIView *hole = [[UIView alloc] initWithFrame:CGRectMake(24, 11, 12, 12)];
        hole.backgroundColor = [UIColor whiteColor];
        hole.layer.cornerRadius = 6;
        [pinBody addSubview:hole];
    }
    UILabel *pinLab = [self label:@"找到你了！" frame:CGRectMake(-10, 38, 80, 18) size:12 bold:YES
                            color:[UIColor colorWithWhite:0.2 alpha:1] align:NSTextAlignmentCenter];
    [pinBody addSubview:pinLab];
    pinBody.alpha = 0.0;
    [self.mapView addSubview:pinBody];
    self.pinBody = pinBody;

    NSArray<NSString *> *acts = @[@"定位到此", @"空降地图", @"重新解算"];
    CGFloat gap = 8.0;
    CGFloat bw = (cardW - pad * 2 - gap * 2) / 3.0;
    for (NSInteger i = 0; i < 3; i++) {
        UIButton *b = [self capsuleButton:acts[i]
                                    frame:CGRectMake(pad + i * (bw + gap), cardH - 16 - 46, bw, 46)
                                     blue:(i == 0)];
        if (i == 0) {
            [b addTarget:self action:@selector(locateTapped:) forControlEvents:UIControlEventTouchUpInside];
            self.locateBtn = b;
        } else if (i == 1) {
            [b addTarget:self action:@selector(mapTapped:) forControlEvents:UIControlEventTouchUpInside];
        } else {
            [b addTarget:self action:@selector(redoTapped:) forControlEvents:UIControlEventTouchUpInside];
        }
        [self.card addSubview:b];
    }

    [self.overlay bringSubviewToFront:self.toast];
    [self enterCard:self.card];
    NSInteger gen = self.generation;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.30 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (gen == self.generation && self.pinBody) [self playPinDrop];
    });
    BHLog(@"[BHTrack] flow result ok mode=%@", kBHTrackModeNames[self.modeIdx]);
}

// 果冻落钉 + 落地推水（参数同定版预览）
- (void)playPinDrop {
    BHLog(@"[BHTrack] 入口 flowPinDrop");
    if (!self.pinBody || !self.mapView) return;
    NSInteger gen = self.generation;
    [self.pinBody.layer removeAllAnimations];
    [self.pinShadow.layer removeAllAnimations];

    NSArray<NSNumber *> *times = @[@0, @0.14, @0.24, @0.36, @0.46, @0.54, @0.66, @0.76, @0.86, @0.93, @1];
    CGFloat ty[] = {-196, -196, -158, -84, 0, 3, -17, 0, -6, 0, 0};
    CGFloat sxv[] = {0.92, 0.92, 0.93, 0.94, 0.94, 1.18, 0.96, 1.08, 0.99, 1.03, 1.0};
    CGFloat syv[] = {1.12, 1.12, 1.11, 1.10, 1.10, 0.72, 1.06, 0.88, 1.02, 0.96, 1.0};
    NSMutableArray *vals = [NSMutableArray array];
    for (NSInteger i = 0; i < 11; i++) {
        CATransform3D tr = CATransform3DMakeTranslation(0, ty[i], 0);
        tr = CATransform3DScale(tr, sxv[i], syv[i], 1);
        [vals addObject:[NSValue valueWithCATransform3D:tr]];
    }
    CAKeyframeAnimation *drop = [CAKeyframeAnimation animationWithKeyPath:@"transform"];
    drop.values = vals;
    drop.keyTimes = times;
    drop.duration = 1.15;
    drop.fillMode = kCAFillModeBoth;
    drop.removedOnCompletion = NO;
    [self.pinBody.layer addAnimation:drop forKey:@"bhJellyDrop"];

    CAKeyframeAnimation *op = [CAKeyframeAnimation animationWithKeyPath:@"opacity"];
    op.values = @[@0, @1, @1, @1, @1, @1, @1, @1, @1, @1, @1];
    op.keyTimes = times;
    op.duration = 1.15;
    op.fillMode = kCAFillModeBoth;
    op.removedOnCompletion = NO;
    [self.pinBody.layer addAnimation:op forKey:@"bhJellyOpacity"];
    self.pinBody.alpha = 1.0;

    CAKeyframeAnimation *sh = [CAKeyframeAnimation animationWithKeyPath:@"transform"];
    sh.values = @[
        [NSValue valueWithCATransform3D:CATransform3DMakeScale(0.35, 0.35, 1)],
        [NSValue valueWithCATransform3D:CATransform3DMakeScale(0.55, 0.55, 1)],
        [NSValue valueWithCATransform3D:CATransform3DMakeScale(0.92, 0.92, 1)],
        [NSValue valueWithCATransform3D:CATransform3DMakeScale(1.25, 1.25, 1)],
        [NSValue valueWithCATransform3D:CATransform3DMakeScale(0.80, 0.80, 1)],
        [NSValue valueWithCATransform3D:CATransform3DMakeScale(1.08, 1.08, 1)],
        [NSValue valueWithCATransform3D:CATransform3DMakeScale(0.94, 0.94, 1)],
        [NSValue valueWithCATransform3D:CATransform3DMakeScale(1.0, 1.0, 1)],
    ];
    sh.keyTimes = @[@0, @0.36, @0.46, @0.54, @0.66, @0.76, @0.86, @1];
    sh.duration = 1.15;
    sh.fillMode = kCAFillModeBoth;
    sh.removedOnCompletion = NO;
    [self.pinShadow.layer addAnimation:sh forKey:@"bhPinShadow"];

    // 落地帧 = 1.15 * 46% ≈ 529ms：推水
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.529 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (gen != self.generation || !self.mapView) return;
        [self landPush];
    });
}

- (void)landPush {
    BHLog(@"[BHTrack] 入口 flowLandPush");
    CGPoint center = CGPointMake(self.mapView.bounds.size.width / 2.0,
                                 self.mapView.bounds.size.height * 0.46 + 34);
    // 地图内 4 圈涟漪（逐环参数同面板水波纹）
    for (NSInteger i = 0; i < 4; i++) {
        CGFloat d0 = 26 + i * 6, d1 = 148 + i * 34;
        UIView *ring = [[UIView alloc] initWithFrame:CGRectMake(center.x - d0 / 2, center.y - d0 / 2, d0, d0)];
        ring.userInteractionEnabled = NO;
        ring.layer.cornerRadius = d0 / 2;
        ring.layer.borderWidth = 3;
        ring.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.9].CGColor;
        ring.layer.shadowColor = [UIColor colorWithRed:0.31 green:0.59 blue:0.94 alpha:1].CGColor;
        ring.layer.shadowOpacity = 0.35;
        ring.layer.shadowRadius = 2;
        ring.layer.shadowOffset = CGSizeZero;
        ring.alpha = 0.95 - i * 0.12;
        [self.mapView addSubview:ring];
        [UIView animateWithDuration:0.72 + i * 0.12 delay:i * 0.06
                            options:UIViewAnimationOptionCurveEaseOut
                         animations:^{
            ring.frame = CGRectMake(center.x - d1 / 2, center.y - d1 / 2, d1, d1);
            ring.layer.cornerRadius = d1 / 2;
            ring.alpha = 0.0;
        } completion:^(BOOL fin) { [ring removeFromSuperview]; }];
    }
    // 面板水被推动：水面涟漪 + 高光环扩散 + 高光扫过
    CGPoint inCard = [self.mapView convertPoint:center toView:self.card];
    BHVLocWaterRipple(self.water, inCard, 4);
    UIView *push = [[UIView alloc] initWithFrame:CGRectMake(inCard.x - 30, inCard.y - 30, 60, 60)];
    push.userInteractionEnabled = NO;
    push.layer.cornerRadius = 30;
    push.layer.borderWidth = 10;
    push.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.5].CGColor;
    push.alpha = 0.9;
    UIView *clip = [[UIView alloc] initWithFrame:self.card.bounds];
    clip.userInteractionEnabled = NO;
    clip.layer.cornerRadius = 38;
    clip.layer.cornerCurve = kCACornerCurveContinuous;
    clip.clipsToBounds = YES;
    [clip addSubview:push];
    [self.card addSubview:clip];
    [UIView animateWithDuration:0.95 delay:0 options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        push.frame = CGRectMake(inCard.x - 310, inCard.y - 310, 620, 620);
        push.layer.cornerRadius = 310;
        push.alpha = 0.0;
    } completion:^(BOOL fin) { [clip removeFromSuperview]; }];
    BHVLocSweepOnce(self.card);
    // 地图轻晃衰减（面板不动）
    CAKeyframeAnimation *wob = [CAKeyframeAnimation animationWithKeyPath:@"transform"];
    wob.values = @[
        [NSValue valueWithCATransform3D:CATransform3DIdentity],
        [NSValue valueWithCATransform3D:CATransform3DScale(CATransform3DMakeTranslation(0, 2.5, 0), 1.006, 1.006, 1)],
        [NSValue valueWithCATransform3D:CATransform3DScale(CATransform3DMakeTranslation(0, -1.6, 0), 1.003, 1.003, 1)],
        [NSValue valueWithCATransform3D:CATransform3DScale(CATransform3DMakeTranslation(0, 1.0, 0), 1.001, 1.001, 1)],
        [NSValue valueWithCATransform3D:CATransform3DIdentity],
    ];
    wob.keyTimes = @[@0, @0.22, @0.45, @0.68, @1];
    wob.duration = 0.85;
    [self.mapInner.layer addAnimation:wob forKey:@"bhMapWobble"];
}

@end

#pragma mark - 主页单按钮（BDHomePageHeaderView layoutSubviews）

static IMP origHomeHeaderLayout = NULL;
static NSInteger bh_home_layout_logs = 0;

static UIButton *bh_find_follow_button(UIView *v, int depth) {
    if (!v || depth > 5) return nil;
    if ([v isKindOfClass:[UIButton class]]) {
        UIButton *b = (UIButton *)v;
        NSString *t = b.currentTitle ?: b.titleLabel.text;
        if (t && ([t containsString:@"关注"] || [t containsString:@"已关注"])) return b;
    }
    for (UIView *sub in v.subviews) {
        UIButton *b = bh_find_follow_button(sub, depth + 1);
        if (b) return b;
    }
    return nil;
}

static void bh_track_home_layout(UIView *header) {
    NSInteger mode = bh_track_enabled_mode();
    UIButton *btn = (UIButton *)[header viewWithTag:82082];
    if (mode < 0) {
        if (btn) {
            [btn removeFromSuperview];
            BHLog(@"[BHTrack] home btn removed mode=none");
        }
        return;
    }
    UIView *follow = nil;
    UIView *chat = nil;
    @try {
        follow = [header valueForKey:@"followBtn"];
        chat = [header valueForKey:@"chatBtn"];
    } @catch (NSException *e) {
        BHLog(@"[BHTrack] home btn kvc exception=%@", e.reason);
    }
    if (![follow isKindOfClass:[UIView class]]) {
        follow = bh_find_follow_button(header, 0);
    }
    if (![follow isKindOfClass:[UIView class]] || !follow.superview) {
        if (bh_home_layout_logs < 8) {
            BHLog(@"[BHTrack] home btn wait follow=%@ chat=%@ mode=%@",
                  follow ? NSStringFromClass([follow class]) : @"nil",
                  chat ? NSStringFromClass([chat class]) : @"nil",
                  kBHTrackModeNames[mode]);
        }
        return;
    }
    UIView *btnHost = follow.superview;
    if (!btn) {
        btn = [UIButton buttonWithType:UIButtonTypeCustom];
        btn.tag = 82082;
        btn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
        [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        btn.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.28];
        btn.layer.cornerCurve = kCACornerCurveContinuous;
        [btn addTarget:bh_track_flow() action:@selector(homeBtnTapped:)
              forControlEvents:UIControlEventTouchUpInside];
        [btn addTarget:bh_track_flow() action:@selector(btnDown:)
              forControlEvents:UIControlEventTouchDown];
        [btn addTarget:bh_track_flow() action:@selector(btnUp:)
              forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
        [btnHost addSubview:btn];
        BHLog(@"[BHTrack] home btn created mode=%@ host=%@", kBHTrackModeNames[mode], NSStringFromClass([btnHost class]));
    }
    if (![btn.currentTitle isEqualToString:kBHTrackModeNames[mode]]) {
        [btn setTitle:kBHTrackModeNames[mode] forState:UIControlStateNormal];
        BHLog(@"[BHTrack] home btn title=%@", kBHTrackModeNames[mode]);
    }
    CGFloat h = follow.frame.size.height > 20 ? follow.frame.size.height : 36;
    CGFloat w = MAX(84.0, [kBHTrackModeNames[mode] sizeWithAttributes:
        @{NSFontAttributeName: [UIFont boldSystemFontOfSize:14]}].width + 28);
    CGFloat x = follow.frame.origin.x - w - 8;
    if (x < 12) x = 12;
    if (btn.superview != btnHost) { [btn removeFromSuperview]; [btnHost addSubview:btn]; }
    btn.frame = CGRectMake(x, follow.frame.origin.y, w, h);
    btn.layer.cornerRadius = h / 2.0;
    [btnHost bringSubviewToFront:btn];
}

static void bh_home_header_layout(id self, SEL _cmd) {
    if (bh_home_layout_logs < 3) {
        bh_home_layout_logs++;
        BHLog(@"[BHTrack] 入口 BDHomePageHeaderView.layoutSubviews build=076ALBUMCITY116");
    }
    if (origHomeHeaderLayout) ((void (*)(id, SEL))origHomeHeaderLayout)(self, _cmd);
    bh_track_home_layout((UIView *)self);
}

static void bh_track_home_refresh_in(UIView *v) {
    Class cls = objc_getClass("BDHomePageHeaderView");
    if (cls && [v isKindOfClass:cls]) bh_track_home_layout(v);
    for (UIView *s in v.subviews) bh_track_home_refresh_in(s);
}

static void bh_track_home_refresh_all(void) {
    BHLog(@"[BHTrack] 入口 homeRefreshAll");
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        bh_track_home_refresh_in(w);
    }
}

void BHTrackResultInstall(void) {
    BHLog(@"[BHTrack] 入口 BHTrackResultInstall build=076ALBUMCITY116");
    static BOOL installed = NO;
    if (installed) return;
    installed = YES;
    Class cls = objc_getClass("BDHomePageHeaderView");
    SEL sel = NSSelectorFromString(@"layoutSubviews");
    Method m = cls ? class_getInstanceMethod(cls, sel) : NULL;
    BHLog(@"[BHTrack] home hook probe class=%d method=%d enc=%s mode=%ld",
          cls ? 1 : 0, m ? 1 : 0, m ? method_getTypeEncoding(m) : "-",
          (long)bh_track_enabled_mode());
    if (!m) return;
    IMP old = method_setImplementation(m, (IMP)bh_home_header_layout);
    origHomeHeaderLayout = old;
    BHLog(@"[BHTrack] home hook layoutSubviews ok=1 impChanged=%d",
          method_getImplementation(m) == (IMP)bh_home_header_layout ? 1 : 0);
}
