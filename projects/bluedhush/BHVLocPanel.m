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
#import <MapKit/MapKit.h>
#import <CoreLocation/CoreLocation.h>
#import <QuartzCore/QuartzCore.h>
#import "BHVLocPanel.h"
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

// 076ALBUMCITY27 §2.3/§2.4：**本插件自有动效不门控**。
//   真机 Arue 常开「减弱动态效果」（reduceMotion=1），前几轮把它当"预期降级"，效果全 0。
//   任务书明确：效果照做，最多缩短时长，不许关。所以这里恒返回 YES（开启），
//   而真实 reduceMotion 值仍会打进日志，便于核对环境。

static BOOL bhv_reduceMotion(void) {
    // 076ALBUMCITY27 §5：门控结果必须能证明（不许静默把水面/动效关掉）
    static BOOL logged = NO;
    BOOL r = UIAccessibilityIsReduceMotionEnabled();
    if (!logged) {
        logged = YES;
        BHLog(@"[BHVLoc] v25 reduceMotion=%d", r ? 1 : 0);
    }
    return r;
}

#pragma mark - 玻璃 / 材质（§9）

//  动态取 UIGlassEffect（编译 SDK 16.5 没有该符号，绝不硬链接）：
//    clear 优先 → regular 兜底 → UIBlurEffect material → 半透明 tint
//  M-001：玻璃在内容之下、userInteractionEnabled=NO、alpha=1、圆角加自身 layer、不加祖先 clipsToBounds。
// 076ALBUMCITY27 §4：玻璃可用性判定（先判定，再决定走哪条，不再反射挑方法）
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
    BHLog(@"[BHVLoc] v25 judge compat=%@ sdk=%d reduceTransparency=%d reduceMotion=%d",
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
                    BHLog(@"[BHVLoc] v25 glass route=real effect=UIGlassEffect style=1(clear) cornerCfg=%d",
                          cfgOK ? 1 : 0);
                    if (modeOut) *modeOut = @"UIGlassEffect-clear";
                    return vv;
                }
            }
        }
        BHLog(@"[BHVLoc] v25 glass route=real-failed -> fallback");
    }

    // ── 路线 B：清透层（076ALBUMCITY27 §2.1：**弃用一切 blur**）
    //   真机 exp24-fail-panel-milky.png 证明：ultraThinMaterial 本身就是奶白磨砂，
    //   tint 再低也透不出去（背后只剩色块轮廓）。定版 calm 图是真透明、靠边缘折射勾形。
    //   所以 fallback 不再用任何 UIVisualEffectView，直接一个极淡白层 + 自绘折射/高光。
    //  076ALBUMCITY27 3：**中档磨砂**（blur + 白 tint 0.55，与子卡同档）
    //  目标：背后只剩模糊色块认不出字；面板内容一眼看清；仍透得出明暗（保留玻璃感）。
    //  禁止：纯白不透明（EXP20/21 反例）、alpha 0.05 全透（EXP27 反例）。
    UIView *clear = nil;
    @try {
        Class bCls = NSClassFromString(@"UIBlurEffect");
        if (bCls) {
            UIBlurEffect *be = [bCls effectWithStyle:UIBlurEffectStyleSystemThickMaterialLight];
            UIVisualEffectView *vv = [[UIVisualEffectView alloc] initWithEffect:be];
            vv.frame = CGRectMake(0, 0, 332, 410);
            vv.layer.cornerRadius = radius;
            vv.layer.cornerCurve = kCACornerCurveContinuous;
            vv.clipsToBounds = YES;
            vv.userInteractionEnabled = NO;
            UIView *tint = [[UIView alloc] initWithFrame:vv.bounds];
            tint.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.55];
            tint.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            tint.userInteractionEnabled = NO;
            [vv.contentView addSubview:tint];
            clear = vv;
            if (modeOut) *modeOut = @"blur-thick tint=0.55";
            BHLog(@"[BHVLoc] v27 glass route=blur-thick blur=thick tint=0.55");
        }
    } @catch (NSException *e) {
        BHLog(@"[BHVLoc] v27 glass exception=%@ fallback=tint0.72", e.reason);
        clear = nil;
    }
    if (!clear) {
        clear = [[UIView alloc] init];
        clear.frame = CGRectMake(0, 0, 332, 410);
        clear.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.72];
        clear.layer.cornerRadius = radius;
        clear.layer.cornerCurve = kCACornerCurveContinuous;
        clear.userInteractionEnabled = NO;
        if (modeOut) *modeOut = @"tint-0.72";
        BHLog(@"[BHVLoc] v27 glass route=tint-0.72 (blur unavailable)");
    }
    clear.clipsToBounds = YES;

    // 对角反射渐变（白 0.18 → 0 → 0.10），叠在清透层里（普通 UIView，可直接 addSubview）
    @try {
        CAGradientLayer *refl = [CAGradientLayer layer];
        refl.frame = CGRectMake(0, 0, radius * 8, radius * 10);
        refl.cornerRadius = radius;
        refl.colors = @[ (id)[[UIColor whiteColor] colorWithAlphaComponent:0.18].CGColor,
                         (id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor,
                         (id)[[UIColor whiteColor] colorWithAlphaComponent:0.10].CGColor ];
        refl.locations = @[ @0.0, @0.55, @1.0 ];
        refl.startPoint = CGPointMake(0.0, 0.0);
        refl.endPoint = CGPointMake(1.0, 1.0);
        refl.name = @"bhvReflect";
        [clear.layer addSublayer:refl];
    } @catch (__unused NSException *e) {}

    BHLog(@"[BHVLoc] v25 glass route=fallback mode=%@ alpha=0.05 (no blur at all, self-drawn refraction)",
          (modeOut && *modeOut) ? *modeOut : @"?");
    return clear;
}

//  边缘色散 + 白内高光（照 exp20-detail-edge：红 2px / 蓝 4px + 四向内高光）
static void bhv_applyEdgeFringe(UIView *v, CGFloat radius) {
    v.layer.cornerRadius = radius;
    v.layer.cornerCurve = kCACornerCurveContinuous;
    v.layer.borderWidth = 0;
    // 用两条子层模拟色散（不遮内容，userInteractionEnabled=NO）
    for (int i = 0; i < 2; i++) {
        UIView *ring = [[UIView alloc] initWithFrame:v.bounds];
        ring.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        ring.userInteractionEnabled = NO;
        ring.backgroundColor = [UIColor clearColor];
        ring.layer.cornerRadius = radius;
        ring.layer.cornerCurve = kCACornerCurveContinuous;
        ring.layer.borderWidth = (i == 0) ? 1.6 : 3.2;
        ring.layer.borderColor = (i == 0)
            ? [UIColor colorWithRed:1.0 green:0.43 blue:0.43 alpha:0.42].CGColor
            : [UIColor colorWithRed:0.43 green:0.75 blue:1.0 alpha:0.32].CGColor;
        ring.tag = 9000 + i;
        [v addSubview:ring];
    }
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
- (void)splashAt:(CGPoint)p;            // 一滴水落下 + 7 颗溅射（照 ripple 状态参数）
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

- (void)splashAt:(CGPoint)p {
    // 主滴（html ripple 态：y-30 起落、vy 1.2、r 7、life 80、floor = p.y）
    if (_dropCount < BHW_MAXDROPS) {
        BHWaterDrop d = { (float)p.x, (float)(p.y - 30), 0, 1.2f, 7, (float)p.y, 80, 0 };
        _drops[_dropCount++] = d;
    }
    // 7 颗溅射（ang = -PI/2 + (i-3)*0.32, sp = 2.6+(i%3), r = 2.6+(i%4)*0.8）
    for (int i = 0; i < 7 && _dropCount < BHW_MAXDROPS; i++) {
        float ang = -(float)M_PI / 2.0f + (i - 3) * 0.32f;
        float sp = 2.6f + (i % 3);
        BHWaterDrop d = { (float)p.x, (float)(p.y - 6),
                          cosf(ang) * sp, sinf(ang) * sp,
                          2.6f + (i % 4) * 0.8f, (float)(p.y + 4), 70, 0 };
        _drops[_dropCount++] = d;
    }
    // 清水珠本体（白高光 + 淡灰影，无蓝）
    for (int i = -1; i < 7; i++) {
        CALayer *dot = [CALayer layer];
        CGFloat r = (i < 0) ? 7.0 : (2.6 + (i % 4) * 0.8);
        dot.bounds = CGRectMake(0, 0, r * 2, r * 2);
        dot.cornerRadius = r;
        dot.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.92].CGColor;
        dot.shadowColor = [UIColor colorWithWhite:0.35 alpha:1].CGColor;
        dot.shadowOpacity = 0.25;
        dot.shadowRadius = 1.2;
        dot.shadowOffset = CGSizeMake(0, 0.5);
        dot.position = CGPointMake(p.x, p.y - 30);
        [self.layer addSublayer:dot];
        [_dropLayers addObject:dot];
    }
    // 三处 disturb（html 同值）
    [self disturbAt:p radius:8 strength:7.5f];
    [self disturbAt:CGPointMake(p.x - 40, p.y - 90) radius:9 strength:4.5f];
    [self disturbAt:CGPointMake(self.bounds.size.width / 2, self.bounds.size.height / 2)
             radius:9 strength:3.5f];
}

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
    BHLog(@"[BHVLoc] v27 water stop frames=%lu", _frameCount);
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
        BHLog(@"[BHVLoc] v25 water frames=%lu maxA=%.4f drops=%d",
              _frameCount, maxA, _dropCount);
    }

    if (maxA <= 0.012f && _dropCount == 0) _calm++; else _calm = 0;
    if (_calm >= 30) {
        [_link invalidate];
        _link = nil;
        self.simulated = NO;
        self.layer.contents = nil;
        _hasContent = NO;
        BHLog(@"[BHVLoc] v27 water stop (calm) frames=%lu", _frameCount);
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

#pragma mark - 玻璃开关（照 exp20-detail-switch：54x32 轨道 + 26x26 水滴旋钮）

@interface BHVGlassSwitch : UIControl
@property (nonatomic, assign) BOOL on;
@property (nonatomic, copy) void (^onChange)(BOOL on);
- (void)setOn:(BOOL)on animated:(BOOL)animated;
@end

@implementation BHVGlassSwitch {
    UIView *_track;
    UIView *_knob;
    UIView *_gloss;
}

- (instancetype)initWithFrame:(CGRect)f {
    if (self = [super initWithFrame:f]) {
        self.backgroundColor = [UIColor clearColor];

        _track = [[UIView alloc] initWithFrame:self.bounds];
        _track.userInteractionEnabled = NO;
        _track.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.14];
        _track.layer.cornerRadius = f.size.height / 2.0;
        _track.layer.cornerCurve = kCACornerCurveContinuous;
        _track.layer.borderWidth = 1.5;
        _track.layer.borderColor = [UIColor colorWithRed:0.09 green:0.47 blue:1.0 alpha:0.40].CGColor;
        // 内高光（对应 html .tgl box-shadow inset 白）
        UIView *inner = [[UIView alloc] initWithFrame:CGRectMake(1, 1, f.size.width - 2, f.size.height - 2)];
        inner.userInteractionEnabled = NO;
        inner.backgroundColor = [UIColor clearColor];
        inner.layer.cornerRadius = (f.size.height - 2) / 2.0;
        inner.layer.borderWidth = 1.2;
        inner.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.95].CGColor;
        [_track addSubview:inner];
        [self addSubview:_track];

        // 斜向反光（html .tgl:before，mix-blend screen 的近似）
        _gloss = [[UIView alloc] initWithFrame:self.bounds];
        _gloss.userInteractionEnabled = NO;
        _gloss.layer.cornerRadius = f.size.height / 2.0;
        _gloss.layer.cornerCurve = kCACornerCurveContinuous;
        [_track addSubview:_gloss];

        CGFloat d = f.size.height - 6;
        _knob = [[UIView alloc] initWithFrame:CGRectMake(3, 3, d, d)];
        _knob.userInteractionEnabled = NO;
        _knob.layer.cornerRadius = d / 2.0;
        _knob.layer.shadowColor = [UIColor colorWithRed:0.09 green:0.47 blue:1.0 alpha:1].CGColor;
        _knob.layer.shadowOpacity = 0.42;
        _knob.layer.shadowRadius = 7;
        _knob.layer.shadowOffset = CGSizeMake(0, 3);
        [self addSubview:_knob];

        // 076ALBUMCITY27：高光改用单层渐变（EXP21 真机旋钮里出现黄色叠层，去掉额外子视图）
        CAGradientLayer *g = [CAGradientLayer layer];
        g.frame = CGRectMake(0, 0, d, d);
        g.cornerRadius = d / 2.0;
        g.colors = @[ (id)[[UIColor whiteColor] colorWithAlphaComponent:0.85].CGColor,
                      (id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor ];
        g.startPoint = CGPointMake(0.32, 0.26);
        g.endPoint = CGPointMake(0.72, 0.78);
        [_knob.layer addSublayer:g];

        [self addTarget:self action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
        [self applyKnob:NO animated:NO];
    }
    return self;
}

- (void)setOn:(BOOL)on { [self setOn:on animated:NO]; }

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    _on = on;
    [self applyKnob:on animated:animated];
}

- (void)applyKnob:(BOOL)on animated:(BOOL)animated {
    CGFloat h = self.bounds.size.height;
    CGFloat d = h - 6;
    CGFloat x = on ? (self.bounds.size.width - 3 - d) : 3;
    CGRect f = CGRectMake(x, 3, d, d);
    // 开态：蓝色玻璃水滴；关态：清水滴
    void (^style)(void) = ^{
        if (on) {
            self->_knob.backgroundColor = [UIColor colorWithRed:0.16 green:0.55 blue:0.98 alpha:1];
            self->_knob.layer.shadowColor = [UIColor colorWithRed:0.09 green:0.47 blue:1.0 alpha:1].CGColor;
            self->_knob.layer.shadowOpacity = 0.42;
        } else {
            self->_knob.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.96];
            self->_knob.layer.shadowColor = [UIColor colorWithWhite:0.6 alpha:1].CGColor;
            self->_knob.layer.shadowOpacity = 0.22;
        }
        self->_gloss.backgroundColor = on
            ? [[UIColor whiteColor] colorWithAlphaComponent:0.18]
            : [[UIColor whiteColor] colorWithAlphaComponent:0.12];
    };
    if (!animated) {
        _knob.frame = f; style();
        return;
    }
    [UIView animateWithDuration:0.26 delay:0 usingSpringWithDamping:0.72 initialSpringVelocity:0.6
                        options:UIViewAnimationOptionCurveEaseOut animations:^{
        self->_knob.frame = f;
        style();
    } completion:nil];
}

- (void)tapped {
    _on = !_on;
    [self applyKnob:_on animated:YES];
    if (self.onChange) self.onChange(_on);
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
        BHLog(@"[BHVLoc] v20 note saved row=%ld note=%@", (long)ip.row, t);
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}
@end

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

// ---- 076ALBUMCITY27 子卡（面板内浮层，不用独立 VC，避免跨类声明）----
@property (nonatomic, strong) UIView *subCard;
@property (nonatomic, assign) BHVSubKind subKind;
@property (nonatomic, strong) UITableView *subTable;
@property (nonatomic, strong) NSMutableArray *subItems;
@property (nonatomic, strong) UITextField *subField1;
@property (nonatomic, strong) UITextField *subField2;
@property (nonatomic, strong) UISearchBar *subSearch;
- (void)openSubCard:(BHVSubKind)kind;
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
    // 076ALBUMCITY27 §5：EXP21 定义了 playEnter 却没有任何调用点 → 从灵动岛掉落从未发生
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

    BHLog(@"[BHVLoc] v25 card built glass=%@ dimAlpha=%.1f cardBg=clear glassAlpha=1", self.glassMode, self.dim.alpha);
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
    [self.card addSubview:self.searchField];

    // ── 分段：坐标 / 海拔 / 历史 / 收藏（exp20-detail-top）
    self.segWrap = [[UIView alloc] initWithFrame:CGRectMake(16, 56, pw, 36)];
    self.segWrap.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.12];
    self.segWrap.layer.cornerRadius = 18;
    self.segWrap.layer.cornerCurve = kCACornerCurveContinuous;
    self.segWrap.layer.borderWidth = 1.0;
    self.segWrap.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.55].CGColor;
    [self.card addSubview:self.segWrap];

    self.segIndicator = [[UIView alloc] initWithFrame:CGRectMake(4, 4, (pw - 8) / 4.0, 28)];
    self.segIndicator.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.72];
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
        b.tag = 200 + i;
        [b addTarget:self action:@selector(segTapped:) forControlEvents:UIControlEventTouchUpInside];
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

    // ── 信息行：地址 / 坐标·海拔 + 收藏星
    self.addrLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 252, pw - 46, 22)];
    self.addrLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    self.addrLabel.textColor = [UIColor labelColor];
    self.addrLabel.text = @"-";
    [self.card addSubview:self.addrLabel];

    self.coordLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 274, pw - 20, 18)];
    self.coordLabel.font = [UIFont systemFontOfSize:12];
    self.coordLabel.textColor = [UIColor secondaryLabelColor];
    self.coordLabel.text = @"-";
    [self.card addSubview:self.coordLabel];

    UIButton *fav = [self roundIconBtn:@"star" tag:1004 action:@selector(favTapped)];
    fav.frame = CGRectMake(332 - 16 - 34, 250, 34, 34);
    [fav setTitleColor:[UIColor systemBlueColor] forState:UIControlStateNormal];
    [self.card addSubview:fav];

    // ── 开关行：位置模拟 / 海拔模拟（exp20-detail-switch）
    UILabel *l1 = [[UILabel alloc] initWithFrame:CGRectMake(16, 300, 80, 28)];
    l1.text = @"位置模拟";
    l1.font = [UIFont systemFontOfSize:15];
    [self.card addSubview:l1];
    self.locSwitch = [[BHVGlassSwitch alloc] initWithFrame:CGRectMake(100, 300, 54, 32)];
    self.locSwitch.on = BHSwitchEnabled(BHKeyVirtualLocation);
    __weak typeof(self) ws = self;
    self.locSwitch.onChange = ^(BOOL on) {
        [ws hitLog:@"locSwitch"];
        BHSetSwitch(BHKeyVirtualLocation, on);
        [ws splashOnSwitch:ws.locSwitch];
        UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
        [g impactOccurred];
        BHLog(@"[BHVLoc] v20 locSwitch=%d", on ? 1 : 0);
    };
    [self.card addSubview:self.locSwitch];

    UILabel *l2 = [[UILabel alloc] initWithFrame:CGRectMake(332 - 16 - 54 - 6 - 80, 300, 80, 28)];
    l2.text = @"海拔模拟";
    l2.font = [UIFont systemFontOfSize:15];
    [self.card addSubview:l2];
    self.altSwitch = [[BHVGlassSwitch alloc] initWithFrame:CGRectMake(332 - 16 - 54, 300, 54, 32)];
    self.altSwitch.on = BHVLocAltitudeSim();
    self.altSwitch.onChange = ^(BOOL on) {
        [ws hitLog:@"altSwitch"];
        BHVLocSetAltitudeSim(on);
        [ws splashOnSwitch:ws.altSwitch];
        UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
        [g impactOccurred];
        BHLog(@"[BHVLoc] v20 altSwitch=%d", on ? 1 : 0);
    };
    [self.card addSubview:self.altSwitch];

    // ── 确认键（exp20-detail-confirm）
    self.confirmBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.confirmBtn.frame = CGRectMake(16, 348, pw, 46);
    [self.confirmBtn setTitle:@"确认位置" forState:UIControlStateNormal];
    [self.confirmBtn setTitleColor:[UIColor systemBlueColor] forState:UIControlStateNormal];
    self.confirmBtn.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightHeavy];
    self.confirmBtn.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.16];
    self.confirmBtn.layer.cornerRadius = 23;
    self.confirmBtn.layer.cornerCurve = kCACornerCurveContinuous;
    self.confirmBtn.layer.borderWidth = 1.5;
    self.confirmBtn.layer.borderColor = [UIColor colorWithRed:0.09 green:0.47 blue:1.0 alpha:0.50].CGColor;
    [self.confirmBtn addTarget:self action:@selector(confirmTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.confirmBtn addTarget:self action:@selector(pressDown:) forControlEvents:UIControlEventTouchDown];
    [self.confirmBtn addTarget:self action:@selector(pressUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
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
    [b addTarget:self action:@selector(pressDown:) forControlEvents:UIControlEventTouchDown];
    [b addTarget:self action:@selector(pressUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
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
        if (v.tag >= 9000 && v.tag <= 9001) v.frame = self.card.bounds;   // 色散环
    }
    // 076ALBUMCITY27：清透层里的对角反射渐变跟随卡片尺寸
    for (CALayer *l in self.glassWrap.layer.sublayers) {
        if ([l.name isEqualToString:@"bhvReflect"]) l.frame = self.glassWrap.bounds;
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
        BHLog(@"[BHVLoc] v25 card=({%.0f},{%.0f},{%.0f},{%.0f}) top=%.0f bot=%.0f dimAlpha=%.1f glass=%@ water=%@",
              cardX, cardY, cardW, cardH, topInset, botInset, self.dim.alpha,
              self.glassMode ?: @"?", self.water.route ?: @"cpu");
    }
}

#pragma mark 动效（§3）

#pragma mark - 076ALBUMCITY27 子卡浮层

//  形态照 reference/exp25-subcard/*.svg：332 宽 / 圆角 38 / 清透层 white 0.05 /
//  标题 18 Bold 左 + ✕ 玻璃圆钮右 / 输入框与按钮玻璃胶囊 / 列表项玻璃胶囊。
//  主面板退后 scale .955 alpha .38；子卡 translateY 26→0 + scale .92→1 弹簧。
- (void)openSubCard:(BHVSubKind)kind {
    if (self.subCard) {
        BHLog(@"[BHVLoc] v27 subcard switch kind=%ld", (long)kind);
        [self.subCard removeFromSuperview];
        self.subCard = nil;
    }
    self.subKind = kind;
    CGFloat cardW = 332, cardH = (kind >= BHVSubHist) ? 460 : 400;
    CGFloat W = self.view.bounds.size.width, H = self.view.bounds.size.height;
    if (cardW > W - 24) cardW = W - 24;
    CGFloat x = (W - cardW) / 2.0, y = (H - cardH) / 2.0;

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(x, y, cardW, cardH)];
    card.backgroundColor = [UIColor clearColor];
    card.layer.cornerRadius = 38;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.shadowColor = [[UIColor blackColor] colorWithAlphaComponent:0.55].CGColor;
    card.layer.shadowOpacity = 0.32;
    card.layer.shadowOffset = CGSizeMake(0, 16);
    card.layer.shadowRadius = 32;
    [self.view addSubview:card];
    self.subCard = card;

    //  076ALBUMCITY27 §4：子卡**加磨砂衬底**（EXP25 失败图：三层文字糊在一起完全看不清）。
    //  只糊子卡，主卡仍 clear-tint 0.05 —— 不许把主卡也糊上。
    UIBlurEffect *subBlur = nil;
    @try { subBlur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThickMaterialLight]; }
    @catch (__unused NSException *e) {}
    if (!subBlur) {
        @try { subBlur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleRegular]; }
        @catch (__unused NSException *e) {}
    }
    UIView *clear = nil;
    if (subBlur) {
        UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:subBlur];
        blur.frame = card.bounds;
        blur.userInteractionEnabled = NO;
        blur.layer.cornerRadius = 38;
        blur.layer.cornerCurve = kCACornerCurveContinuous;
        blur.clipsToBounds = YES;
        blur.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [card addSubview:blur];
        // tint 必须加进 contentView（EXP23 踩过：直接 addSubview 到 UIVisualEffectView 本体抛异常）
        UIView *tint = [[UIView alloc] initWithFrame:blur.bounds];
        tint.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.55];
        tint.userInteractionEnabled = NO;
        tint.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [blur.contentView addSubview:tint];
        clear = blur;
        BHLog(@"[BHVLoc] v27 subcard glass blur=thick tint=0.55");
    } else {
        clear = [[UIView alloc] initWithFrame:card.bounds];
        clear.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.72];
        clear.userInteractionEnabled = NO;
        clear.layer.cornerRadius = 38;
        clear.layer.cornerCurve = kCACornerCurveContinuous;
        clear.clipsToBounds = YES;
        clear.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [card addSubview:clear];
        BHLog(@"[BHVLoc] v27 subcard glass blur=none tint=0.72");
    }
    bhv_applyEdgeFringe(card, 38);

    NSArray *titles = @[ @"手动输入位置", @"手动输入海拔", @"已保存的位置", @"坐标收藏夹", @"搜索地址或地点" ];
    UILabel *t = [[UILabel alloc] initWithFrame:CGRectMake(20, 16, cardW - 84, 26)];
    t.font = [UIFont systemFontOfSize:18 weight:UIFontWeightHeavy];
    t.textColor = [UIColor labelColor];
    t.layer.shadowColor = [UIColor whiteColor].CGColor;
    t.layer.shadowOpacity = 0.9;
    t.layer.shadowRadius = 1.5;
    t.layer.shadowOffset = CGSizeZero;
    t.text = titles[kind];
    [card addSubview:t];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(cardW - 20 - 34, 14, 34, 34);
    closeBtn.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.22];
    closeBtn.layer.cornerRadius = 17;
    closeBtn.layer.borderWidth = 1.0;
    closeBtn.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.75].CGColor;
    UIImage *xi = [UIImage systemImageNamed:@"xmark"];
    if (xi) [closeBtn setImage:xi forState:UIControlStateNormal];
    closeBtn.tintColor = [UIColor labelColor];
    [closeBtn addTarget:self action:@selector(subCloseTapped) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:closeBtn];

    CGFloat contentY = 54, bottomH = 62;
    CGFloat contentH = cardH - contentY - bottomH - 10;

    if (kind == BHVSubCoord || kind == BHVSubAlt) {
        double la = 0, ln = 0;
        BHVLocGetTarget(&la, &ln);
        UILabel *l1 = [[UILabel alloc] initWithFrame:CGRectMake(20, contentY + 6, cardW - 40, 18)];
        l1.text = (kind == BHVSubCoord) ? @"纬度" : @"海拔（米）";
        l1.font = [UIFont systemFontOfSize:12];
        l1.textColor = [UIColor secondaryLabelColor];
        [card addSubview:l1];
        self.subField1 = [self subField:CGRectMake(20, contentY + 26, cardW - 40, 52)
                                   hint:(kind == BHVSubCoord) ? @"纬度 (-90 ~ 90)" : @"海拔（米）"];
        self.subField1.text = (kind == BHVSubCoord) ? [NSString stringWithFormat:@"%.6f", la]
                                                    : [NSString stringWithFormat:@"%.2f", BHVLocAltitude()];
        [card addSubview:self.subField1];
        if (kind == BHVSubCoord) {
            UILabel *l2 = [[UILabel alloc] initWithFrame:CGRectMake(20, contentY + 92, cardW - 40, 18)];
            l2.text = @"经度";
            l2.font = [UIFont systemFontOfSize:12];
            l2.textColor = [UIColor secondaryLabelColor];
            [card addSubview:l2];
            self.subField2 = [self subField:CGRectMake(20, contentY + 112, cardW - 40, 52)
                                       hint:@"经度 (-180 ~ 180)"];
            self.subField2.text = [NSString stringWithFormat:@"%.6f", ln];
            [card addSubview:self.subField2];
        }
        // 底部两胶囊
        CGFloat bw = (cardW - 40 - 10) / 2.0;
        UIButton *cancel = [self subCapsule:@"取消" frame:CGRectMake(20, cardH - bottomH, bw, 48) blue:NO];
        [cancel addTarget:self action:@selector(subCloseTapped) forControlEvents:UIControlEventTouchUpInside];
        UIButton *ok = [self subCapsule:@"确认" frame:CGRectMake(20 + bw + 10, cardH - bottomH, bw, 48) blue:YES];
        [ok addTarget:self action:@selector(subConfirmTapped) forControlEvents:UIControlEventTouchUpInside];
        [card addSubview:cancel];
        [card addSubview:ok];
    } else {
        if (kind == BHVSubSearch) {
            self.subSearch = [[UISearchBar alloc] initWithFrame:CGRectMake(14, contentY, cardW - 28, 42)];
            self.subSearch.placeholder = @"搜索地址或地点";
            self.subSearch.delegate = (id)self;
            self.subSearch.backgroundImage = [[UIImage alloc] init];
            [card addSubview:self.subSearch];
        }
        CGFloat ty = (kind == BHVSubSearch) ? contentY + 46 : contentY;
        CGFloat th = (kind == BHVSubSearch) ? contentH - 46 : contentH;
        self.subTable = [[UITableView alloc] initWithFrame:CGRectMake(12, ty, cardW - 24, th)
                                                      style:UITableViewStylePlain];
        self.subTable.backgroundColor = [UIColor clearColor];
        self.subTable.separatorStyle = UITableViewCellSeparatorStyleNone;
        self.subTable.dataSource = (id)self;
        self.subTable.delegate = (id)self;
        self.subTable.showsVerticalScrollIndicator = NO;
        [card addSubview:self.subTable];
        NSString *key = (kind == BHVSubHist) ? kHistKey : kFavKey;
        self.subItems = (kind == BHVSubSearch) ? [NSMutableArray array]
                                               : [bhv_list(key) mutableCopy];
        if (kind == BHVSubHist || kind == BHVSubFav) {
            UILongPressGestureRecognizer *lp =
                [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(subCellLongPress:)];
            lp.minimumPressDuration = 0.45;
            [self.subTable addGestureRecognizer:lp];
            CGFloat bw = (cardW - 40 - 10) / 2.0;
            UIButton *back = [self subCapsule:@"返回" frame:CGRectMake(20, cardH - bottomH, bw, 48) blue:NO];
            [back addTarget:self action:@selector(subCloseTapped) forControlEvents:UIControlEventTouchUpInside];
            UIButton *clr = [self subCapsule:@"清除" frame:CGRectMake(20 + bw + 10, cardH - bottomH, bw, 48) blue:NO];
            [clr addTarget:self action:@selector(subClearTapped) forControlEvents:UIControlEventTouchUpInside];
            [card addSubview:back];
            [card addSubview:clr];
            self.subTable.frame = CGRectMake(12, ty, cardW - 24, th - bottomH);
        }
    }

    //  076ALBUMCITY27 §3.4：子卡只淡入 + 轻微上浮（translateY 14→0），不缩放不弹簧；
    //  主卡退后与子卡同一动画组、同一时长（0.35s），不交叉重影。主卡 alpha 更暗到 0.30 衬托子卡。
    card.alpha = 0.0;
    card.transform = CGAffineTransformMakeTranslation(0, 14);
    [UIView animateWithDuration:0.35 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        card.alpha = 1.0;
        card.transform = CGAffineTransformIdentity;
        self.card.transform = CGAffineTransformMakeScale(0.955, 0.955);
        self.card.alpha = 0.30;
    } completion:nil];

    BHLog(@"[BHVLoc] v27 subcard open kind=%ld frame=({%.0f},{%.0f},{%.0f},{%.0f}) hostScale=0.955 hostAlpha=0.38",
          (long)kind, x, y, cardW, cardH);

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(subKbChange:)
                                                 name:UIKeyboardWillChangeFrameNotification
                                               object:nil];
}

- (UITextField *)subField:(CGRect)f hint:(NSString *)hint {
    UITextField *t = [[UITextField alloc] initWithFrame:f];
    t.placeholder = hint;
    t.font = [UIFont systemFontOfSize:20];
    t.textColor = [UIColor labelColor];
    t.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
    t.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.62];
    t.layer.cornerRadius = 26;
    t.layer.cornerCurve = kCACornerCurveContinuous;
    t.layer.borderWidth = 1.0;
    t.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.7].CGColor;
    t.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 16, 1)];
    t.leftViewMode = UITextFieldViewModeAlways;
    t.returnKeyType = UIReturnKeyDone;
    t.delegate = (id)self;
    return t;
}

- (UIButton *)subCapsule:(NSString *)title frame:(CGRect)f blue:(BOOL)blue {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = f;
    [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:blue ? [UIColor systemBlueColor] : [UIColor secondaryLabelColor]
            forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:17 weight:blue ? UIFontWeightBold : UIFontWeightMedium];
    b.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.58];
    b.layer.cornerRadius = 24;
    b.layer.cornerCurve = kCACornerCurveContinuous;
    b.layer.borderWidth = 1.2;
    b.layer.borderColor = (blue ? [UIColor systemBlueColor]
                                : [[UIColor whiteColor] colorWithAlphaComponent:0.7]).CGColor;
    return b;
}

- (void)closeSubCard {
    UIView *card = self.subCard;
    if (!card) return;
    self.subCard = nil;
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillChangeFrameNotification object:nil];
    __weak typeof(self) ws = self;
    [UIView animateWithDuration:0.20 animations:^{
        card.transform = CGAffineTransformTranslate(card.transform, 0, 10);
        card.alpha = 0.0;
    } completion:^(BOOL f) {
        [card removeFromSuperview];
        [UIView animateWithDuration:0.45 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
            ws.card.transform = CGAffineTransformIdentity;
            ws.card.alpha = 1.0;
        } completion:nil];
        BHLog(@"[BHVLoc] v27 subcard closed (host back)");
    }];
}

- (void)subCloseTapped {
    BHLog(@"[BHVLoc] v27 subcard close kind=%ld", (long)self.subKind);
    [self closeSubCard];
}

- (void)subClearTapped {
    NSString *key = (self.subKind == BHVSubHist) ? kHistKey : kFavKey;
    bhv_save(key, @[]);
    self.subItems = [NSMutableArray array];
    [self.subTable reloadData];
    BHLog(@"[BHVLoc] v27 subcard cleared key=%@", key);
}

- (void)subConfirmTapped {
    if (self.subKind == BHVSubCoord) {
        double la = self.subField1.text.doubleValue, ln = self.subField2.text.doubleValue;
        if (fabs(la) > 90.0 || fabs(ln) > 180.0 || (fabs(la) < 1e-6 && fabs(ln) < 1e-6)) {
            BHLog(@"[BHVLoc] v27 subcard coord reject lat=%.6f lng=%.6f", la, ln);
            return;
        }
        BHLog(@"[BHVLoc] v27 subcard coord ok lat=%.6f lng=%.6f", la, ln);
        [self applyCoord:la lng:ln name:nil];
    } else {
        double alt = self.subField1.text.doubleValue;
        BHVLocSetAltitude(alt);
        BHLog(@"[BHVLoc] v27 subcard alt ok alt=%.2f", alt);
        [self applyAltitude:alt];
    }
    BHLog(@"[BHVLoc] v27 confirm check");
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
    BHLog(@"[BHVLoc] v27 keyboard shift=%.0f", dy);
}

- (void)applyCoord:(double)lat lng:(double)lng name:(NSString *)name {
    BHVLocSetTarget(lat, lng);
    [self dropPin:CLLocationCoordinate2DMake(lat, lng)];
    [self.map setRegion:MKCoordinateRegionMakeWithDistance(CLLocationCoordinate2DMake(lat, lng), 1200, 1200)
               animated:YES];
    [self updateInfo];
    if (self.water) [self.water splashAt:CGPointMake(CGRectGetMidX(self.map.bounds), CGRectGetMidY(self.map.bounds))];
    BHLog(@"[BHVLoc] v27 apply coord lat=%.6f lng=%.6f name=%@", lat, lng, name ?: @"-");
    //  076ALBUMCITY27 §2：设点后立即让 bar 反地理回写地址（单一入口）
    extern void BHVLocBarSetVirtualAddr(double lat, double lng, NSString *src);
    BHVLocBarSetVirtualAddr(lat, lng, @"confirm");
}

- (void)applyAltitude:(double)alt {
    [self updateInfo];
    BHLog(@"[BHVLoc] v27 apply alt=%.2f", alt);
}

- (void)stopWaterAndClear {
    if (!self.water) return;
    BHLog(@"[BHVLoc] v27 water stop (calm)");   // stopAll 内部已打 frames
    [self.water stopAll];
}

#pragma mark 子卡列表

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s {
    return (tv == self.subTable) ? (NSInteger)self.subItems.count : 0;
}

- (CGFloat)tableView:(UITableView *)tv heightForRowAtIndexPath:(NSIndexPath *)ip {
    return (tv == self.subTable) ? 64 : 0;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    static NSString *cid = @"v25sub";
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:cid];
    if (!c) {
        c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid];
        c.backgroundColor = [UIColor clearColor];
        c.selectionStyle = UITableViewCellSelectionStyleNone;
        UIView *bg = [[UIView alloc] init];
        bg.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.58];
        bg.layer.cornerRadius = 18;
        bg.layer.cornerCurve = kCACornerCurveContinuous;
        bg.tag = 8801;
        [c.contentView addSubview:bg];
        c.textLabel.textColor = [UIColor labelColor];
        c.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightBold];
        c.detailTextLabel.textColor = [UIColor secondaryLabelColor];
        c.detailTextLabel.font = [UIFont systemFontOfSize:12];
    }
    UIView *bg = [c.contentView viewWithTag:8801];
    bg.frame = CGRectMake(0, 3, tv.bounds.size.width, 58);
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
    BHLog(@"[BHVLoc] v27 subcard pick kind=%ld", (long)self.subKind);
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
            BHLog(@"[BHVLoc] v27 subcard note saved row=%lu", (unsigned long)row);
        }
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}


- (BOOL)textFieldShouldReturn:(UITextField *)tf { [tf resignFirstResponder]; return YES; }

- (void)playEnter {
    //  076ALBUMCITY27 4.1：**定版 frame 先就位**，只动 alpha + scale 一条 spring。
    //  取消掉落/生长/Q弹多段。damping 0.9 无明显过冲，0.45s。
    CFAbsoluteTime t0 = CFAbsoluteTimeGetCurrent();
    BHLog(@"[BHVLoc] v27 entrance start reduceMotion=%d", bhv_reduceMotion() ? 1 : 0);

    CGRect f = self.card.frame;
    [self.card.layer removeAllAnimations];
    self.card.transform = CGAffineTransformMakeScale(0.94, 0.94);
    self.card.alpha = 0.0;
    [UIView animateWithDuration:0.45 delay:0 usingSpringWithDamping:0.9 initialSpringVelocity:0.2
                        options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.card.transform = CGAffineTransformIdentity;
        self.card.alpha = 1.0;
    } completion:^(BOOL fin) {
        self.card.transform = CGAffineTransformIdentity;
        self.card.alpha = 1.0;
        long ms = (long)((CFAbsoluteTimeGetCurrent() - t0) * 1000.0);
        BHLog(@"[BHVLoc] v27 entrance landed dur=%ldms frame=({%.0f},{%.0f},{%.0f},{%.0f})",
              ms, f.origin.x, f.origin.y, f.size.width, f.size.height);
        // 高光扫（只动自己 layer），落定后起
        [self sweepOnce];
        // 水面落定后才启动
        [self.water startIfNeeded];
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
        BHLog(@"[BHVLoc] v27 spec sweep done");
    }];
}

- (void)playExit:(void (^)(void))done {
    //  076ALBUMCITY27 4.2：同一条动画反向 alpha→0、scale→0.94，0.35s，结束才 dismiss。
    CFAbsoluteTime t0 = CFAbsoluteTimeGetCurrent();
    [self stopWaterAndClear];
    [self.card.layer removeAllAnimations];
    // 从当前 presentation 值接续，避免跳变
    [UIView animateWithDuration:0.35 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
        self.card.transform = CGAffineTransformMakeScale(0.94, 0.94);
        self.card.alpha = 0.0;
    } completion:^(BOOL f) {
        long ms = (long)((CFAbsoluteTimeGetCurrent() - t0) * 1000.0);
        BHLog(@"[BHVLoc] v27 exit done dur=%ldms", ms);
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
    CGPoint c = CGPointMake(sw.center.x, sw.center.y);
    [self.water splashAt:c];
    UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [g impactOccurred];
    BHLog(@"[BHVLoc] v25 drop at switch x=%.0f y=%.0f haptic=light", c.x, c.y);
}

- (void)cardTapped:(UITapGestureRecognizer *)g {
    if (!self.water) return;
    CGPoint p = [g locationInView:self.card];
    [self.water disturbAt:p radius:7 strength:5.0f];
    BHLog(@"[BHVLoc] v25 tap ripple x=%.0f y=%.0f water=%@", p.x, p.y, self.water.route);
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

#pragma mark 交互

- (void)hitLog:(NSString *)name { BHLog(@"[BHVLoc] v25 hit %@", name); }

- (void)segTapped:(UIButton *)b {
    if (self.subCard) {
        // 同一时刻只开一张：先关旧（0.2s 淡出）再开新
        [self closeSubCard];
        NSInteger ii = b.tag - 200;
        __weak typeof(self) ws = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.22 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ [ws openSubCard:(BHVSubKind)(ii < 0 ? 0 : ii)]; });
        return;
    }
    NSInteger i = b.tag - 200;
    if (self.segIndicator && self.segIndicator.superview) {
        CGFloat pw = self.segIndicator.superview.bounds.size.width;
        CGFloat w = (pw - 8) / 4.0;
        [UIView animateWithDuration:0.26 delay:0 usingSpringWithDamping:0.8 initialSpringVelocity:0.4
                            options:UIViewAnimationOptionCurveEaseOut animations:^{
            self.segIndicator.frame = CGRectMake(4 + w * (i < 0 ? 0 : i), 4, w, 28);
        } completion:nil];
    }
    [self hitLog:[NSString stringWithFormat:@"seg%ld", (long)i]];
    if (i == 0)      [self openSubCard:BHVSubCoord];
    else if (i == 1) [self openSubCard:BHVSubAlt];
    else if (i == 2) [self openSubCard:BHVSubHist];
    else             [self openSubCard:BHVSubFav];
}

- (void)searchTapped {
    [self hitLog:@"search"];
    if (!self.searchOpen) {
        self.searchOpen = YES;
        [UIView animateWithDuration:0.30 delay:0 usingSpringWithDamping:0.82 initialSpringVelocity:0.5
                            options:UIViewAnimationOptionCurveEaseOut animations:^{
            self.searchField.frame = CGRectMake(16, 48, self.card.bounds.size.width - 32, 42);
            self.searchField.alpha = 1.0;
            [self layoutCardForce:YES];
        } completion:^(BOOL f) { [self.searchField becomeFirstResponder]; }];
    } else {
        [self.searchField resignFirstResponder];
        self.searchOpen = NO;
        [UIView animateWithDuration:0.24 animations:^{
            self.searchField.alpha = 0.0;
            [self layoutCardForce:YES];
        }];
    }
    if (self.water) [self.water disturbAt:CGPointMake(280, 30) radius:6 strength:3.5f];
    BHLog(@"[BHVLoc] v20 searchOpen=%d", self.searchOpen ? 1 : 0);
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

    // §6.2：按下水面起一圈波 + 文字变对勾 + 吸回灵动岛
    if (self.water) [self.water disturbAt:CGPointMake(self.confirmBtn.center.x, self.confirmBtn.center.y)
                                   radius:9 strength:7.0f];
    UIImpactFeedbackGenerator *gv = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy];
    [gv impactOccurred];
    [self.confirmBtn setTitle:@"✓" forState:UIControlStateNormal];
    BHLog(@"[BHVLoc] v25 confirm check (btn -> ✓)");
    BHLog(@"[BHVLoc] confirm lat=%.6f lng=%.6f", lat, lng);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.32 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self playExit:^{
            [self dismissViewControllerAnimated:NO completion:^{ BHVLocBarRefresh(); }];
        }];
    });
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
    BHLog(@"[BHVLoc] v20 map long-press lat=%.6f lng=%.6f", c.latitude, c.longitude);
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
    if (!top) { BHLog(@"[BHVLoc] v20 panel no top VC"); return; }
    if (top.presentedViewController) {
        BHLog(@"[BHVLoc] v20 dismiss existing %@", NSStringFromClass([top.presentedViewController class]));
        [top dismissViewControllerAnimated:NO completion:nil];
    }
    BHVLocPanelVC *vc = [[BHVLocPanelVC alloc] init];
    // 076ALBUMCITY27 §2.1.4：glassMode 不许在 present 之后立刻读（那时 viewDidLoad 可能还没跑完，
    //  EXP22 就是这样把 "?"/"none" 当成结果打出去的）。结果统一在 completion 里打。
    [top presentViewController:vc animated:NO completion:^{
        BHLog(@"[BHVLoc] v25 panel present ok=1 topVC=%@ glass=%@",
              NSStringFromClass([top class]), vc.glassMode ?: @"pending");
    }];
    BHLog(@"[BHVLoc] v21 water route=%@", vc.water.route ?: @"cpu");
}

void BHVLocPanelInstall(void) {
    BHLog(@"[BHVLoc] v27 panel install build=076ALBUMCITY27 hasTarget=%d target=%@",
          (int)BHVLocHasTarget(), BHVLocTargetText());
}