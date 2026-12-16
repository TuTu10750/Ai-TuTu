//
//  BHVLocPanel.m — 076ALBUMCITY14 虚拟定位原版面板
//
//  任务书（Arue 2026-12-16 00:38 截图定版）：
//    · 身边页顶部显示位置信息：开 = 虚拟定位开 + 虚拟地址；关 = 虚拟定位关 + 真实实时地址
//    · 开关切换弹窗提示（关弹窗含「自动刷新距离列表」选项，开弹窗「位置已更新」）
//    · 长按位置信息 → 地图面板：标题「选择位置」、左「收藏」右「取消」、搜索地址、
//      四钮（输入位置 / 输入海拔 / 历史记录 / 收藏夹）、地图长按选址红针、
//      左上信息卡（位置 / 坐标 / 海拔 / 地址）、底部「位置模拟」「海拔模拟」两个开关、
//      「确认位置」大按钮生效并存历史
//    · 收藏夹页 / 已保存位置页 / 手动输入位置弹窗 / 手动输入海拔弹窗
//
//  实现约束（沿用 §K 裁决点 3：应用层）：
//    · 只用 MapKit / CoreLocation 做**展示与选点**，不 hook 任何系统定位 API；
//    · 选点结果写我们自己的 NSUserDefaults（BHVLocLat / BHVLocLng / BHVLocAlt），
//      由 BHVirtualLocation 的 BDLocationService hook 生效；
//    · 全程独立 UIViewController，不往宿主视图树里塞东西。
//
#import <objc/message.h>
#import <MapKit/MapKit.h>
#import <CoreLocation/CoreLocation.h>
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
static NSUInteger gQuickIdx = 0;   // 076ALBUMCITY19：四控件最近点击索引（指示条位置）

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
double BHVLocAltitude(void) {
    return [[NSUserDefaults standardUserDefaults] doubleForKey:kAltKey];
}
void BHVLocSetAltitude(double alt) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setDouble:alt forKey:kAltKey];
    [d synchronize];
}
BOOL BHVLocAltitudeSim(void) {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kAltSim];
}
void BHVLocSetAltitudeSim(BOOL on) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setBool:on forKey:kAltSim];
    [d synchronize];
}

// ========== 076ALBUMCITY19 §5：液态玻璃（动态取类，不硬链接新符号）==========
//  编译 SDK 是 16.5，没有 UIGlassEffect 头文件/符号 → 必须 NSClassFromString + 动态调用；
//  取不到就按序降级：UIGlassEffect → UIVisualEffectView(material) → 半透明 tint。
//  M-001：玻璃层 userInteractionEnabled = NO，不吃点击/长按；圆角加在自身 layer 上。
static BOOL bhv_reduceMotion(void) {
    if (NSClassFromString(@"UIAccessibility")) {
        return UIAccessibilityIsReduceMotionEnabled();
    }
    return NO;
}

static UIView *bhv_makeGlass(CGFloat radius, NSString **modeOut) {
    // ① 尝试 UIGlassEffect
    Class glassCls = NSClassFromString(@"UIGlassEffect");
    if (glassCls) {
        id eff = nil;
        @try {
            SEL s0 = NSSelectorFromString(@"effect");
            SEL s1 = NSSelectorFromString(@"effectWithStyle:");
            if ([glassCls respondsToSelector:s0]) {
                eff = ((id (*)(id, SEL))objc_msgSend)(glassCls, s0);
            } else if ([glassCls respondsToSelector:s1]) {
                eff = ((id (*)(id, SEL, long))objc_msgSend)(glassCls, s1, 0);
            }
        } @catch (__unused NSException *e) {}
        if (eff) {
            Class vCls = NSClassFromString(@"UIVisualEffectView");
            if (vCls) {
                id v = ((id (*)(id, SEL, id))objc_msgSend)([vCls alloc],
                                                           NSSelectorFromString(@"initWithEffect:"), eff);
                if (v) {
                    ((UIView *)v).userInteractionEnabled = NO;
                    ((UIView *)v).layer.cornerRadius = radius;
                    ((UIView *)v).layer.cornerCurve = kCACornerCurveContinuous;
                    ((UIView *)v).clipsToBounds = YES;
                    if (modeOut) *modeOut = @"UIGlassEffect";
                    return (UIView *)v;
                }
            }
        }
    }

    // ② 降级：系统材质
    Class blurCls = NSClassFromString(@"UIBlurEffect");
    Class vCls = NSClassFromString(@"UIVisualEffectView");
    if (blurCls && vCls) {
        UIBlurEffect *b = [blurCls effectWithStyle:UIBlurEffectStyleSystemMaterial];
        if (b) {
            UIVisualEffectView *v = [[UIVisualEffectView alloc] initWithEffect:b];
            v.userInteractionEnabled = NO;
            v.layer.cornerRadius = radius;
            v.layer.cornerCurve = kCACornerCurveContinuous;
            v.clipsToBounds = YES;
            if (modeOut) *modeOut = @"UIVisualEffectView-material";
            return v;
        }
    }

    // ③ 再降级：半透明 tint
    UIView *tint = [[UIView alloc] init];
    tint.backgroundColor = [[UIColor systemBackgroundColor] colorWithAlphaComponent:0.86];
    tint.userInteractionEnabled = NO;
    tint.layer.cornerRadius = radius;
    tint.layer.cornerCurve = kCACornerCurveContinuous;
    tint.clipsToBounds = YES;
    if (modeOut) *modeOut = @"tint";
    return tint;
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
                            @"name": name ?: @"",
                            @"addr": addr ?: @"",
                            @"t": @([[NSDate date] timeIntervalSince1970]) };
    [a insertObject:item atIndex:0];
    if (a.count > 50) [a removeObjectsInRange:NSMakeRange(50, a.count - 50)];
    bhv_save(key, a);
}

#pragma mark - 地理编码

static NSString *bhv_short_addr(NSArray<CLPlacemark *> *marks) {
    if (!marks.count) return @"";
    CLPlacemark *p = marks.firstObject;
    NSMutableArray *parts = [NSMutableArray array];
    if (p.locality.length) [parts addObject:p.locality];
    if (p.subLocality.length) [parts addObject:p.subLocality];
    if (p.thoroughfare.length) [parts addObject:p.thoroughfare];
    if (parts.count == 0 && p.name.length) [parts addObject:p.name];
    return [parts componentsJoinedByString:@" "];
}

#pragma mark - 列表页（历史 / 收藏通用）

@interface BHVLocListVC : UITableViewController
@property (nonatomic, copy) NSString *storeKey;
@property (nonatomic, copy) NSString *titleText;
@property (nonatomic, copy) void (^onPick)(double lat, double lng, NSString *name);
@end

@implementation BHVLocListVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = self.titleText;
    // 076ALBUMCITY15：照截图——左「选择位置」（返回）、右「清除」
    self.navigationItem.leftBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"选择位置" style:UIBarButtonItemStylePlain
                                        target:self action:@selector(closeTapped)];
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"清除" style:UIBarButtonItemStylePlain
                                        target:self action:@selector(clearTapped)];
    self.tableView.tableFooterView = [UIView new];
    self.tableView.separatorInset = UIEdgeInsetsMake(0, 16, 0, 16);
}
- (void)closeTapped {
    // 列表页是独立导航栈，直接关
    [self dismissViewControllerAnimated:YES completion:nil];
}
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
        NSString *name = d[@"name"];
        if (!name.length) name = [NSString stringWithFormat:@"%.5f, %.5f",
                                   [d[@"lat"] doubleValue], [d[@"lng"] doubleValue]];
        c.textLabel.text = name;
        NSString *addr = d[@"addr"];
        c.detailTextLabel.text = addr.length ? addr : [NSString stringWithFormat:@"%.5f, %.5f",
                                 [d[@"lat"] doubleValue], [d[@"lng"] doubleValue]];
        c.detailTextLabel.textColor = [UIColor secondaryLabelColor];
    }
    return c;
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSArray *a = bhv_list(self.storeKey);
    if (ip.row >= (NSInteger)a.count) return;
    NSDictionary *d = a[ip.row];
    if (self.onPick) self.onPick([d[@"lat"] doubleValue], [d[@"lng"] doubleValue], d[@"name"]);
    [self dismissViewControllerAnimated:YES completion:nil];
}
@end

#pragma mark - 地图面板

@interface BHVLocPanelVC : UIViewController <MKMapViewDelegate, UISearchBarDelegate>
@property (nonatomic, strong) MKMapView *map;
@property (nonatomic, strong) UISearchBar *search;
@property (nonatomic, strong) UIView *infoCard;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *coordLabel;
@property (nonatomic, strong) UILabel *altLabel;
@property (nonatomic, strong) UILabel *addrLabel;
@property (nonatomic, strong) UISwitch *locSwitch;
@property (nonatomic, strong) UISwitch *altSwitch;
@property (nonatomic, strong) MKPointAnnotation *pickAnno;
@property (nonatomic, assign) CLLocationCoordinate2D pickCoord;
@property (nonatomic, assign) BOOL hasPick;
@property (nonatomic, copy) NSString *pickName;
@property (nonatomic, copy) NSString *pickAddr;
@property (nonatomic, strong) CLGeocoder *geocoder;
@property (nonatomic, strong) MKLocalSearch *search2;   // 不用，保留占位
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UIView *titleBar;
@property (nonatomic, strong) UIView *pill;
@property (nonatomic, strong) UILabel *hintLabel;
@property (nonatomic, strong) UIButton *confirmBtn;
@property (nonatomic, strong) UILabel *locTitle;
@property (nonatomic, strong) UILabel *altTitle;
@property (nonatomic, assign) CGSize lastLayoutSize;
@property (nonatomic, strong) UIView *dim;
@property (nonatomic, strong) UIView *glassWrap;      // 玻璃容器（不接收触摸）
@property (nonatomic, copy) NSString *glassMode;
@property (nonatomic, strong) UIView *indicator;   // 四控件选中滑动指示
- (void)bhv_pressDownWrap:(UIButton *)b;
- (void)bhv_pressUpWrap:(UIButton *)b;
- (void)moveIndicatorTo:(NSUInteger)idx animated:(BOOL)animated;
@end

@implementation BHVLocPanelVC

- (instancetype)init {
    if (self = [super initWithNibName:nil bundle:nil]) {
        _geocoder = [CLGeocoder new];
        // 076ALBUMCITY16：原版是居中悬浮卡，不是全屏页 → OverFullScreen + 透明背景
        self.modalPresentationStyle = UIModalPresentationOverFullScreen;
        self.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    // 076ALBUMCITY19 §4：遮罩单独一层，便于与卡片同起同落淡入淡出
    self.dim = [[UIView alloc] initWithFrame:self.view.bounds];
    self.dim.backgroundColor = [UIColor blackColor];
    self.dim.alpha = 0.0;
    self.dim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.dim];
    self.view.backgroundColor = [UIColor clearColor];

    CGFloat W = self.view.bounds.size.width;
    CGFloat H = self.view.bounds.size.height;
    CGFloat topInset = 20, botInset = 0;
    if ([self.view respondsToSelector:NSSelectorFromString(@"safeAreaInsets")]) {
        topInset = self.view.safeAreaInsets.top;
        botInset = self.view.safeAreaInsets.bottom;
    }

    // ===== 卡片（四周留边，见底）=====
    CGFloat cardX = 10, cardY = topInset + 8;
    CGFloat cardW = W - cardX * 2;
    CGFloat cardH = H - cardY - botInset - 14;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(cardX, cardY, cardW, cardH)];
    /* frame 由 layoutCardForce 统一设置 */
    card.backgroundColor = [UIColor systemBackgroundColor];
    // 076ALBUMCITY19 §5：连续圆角 28 + 发丝高光边 + 柔和阴影；圆角加在自身 layer，不用 clipsToBounds 裁祖先
    card.layer.cornerRadius = 28;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.shadowColor = [UIColor blackColor].CGColor;
    card.layer.shadowOpacity = 0.28;
    card.layer.shadowOffset = CGSizeMake(0, 8);
    card.layer.shadowRadius = 24;
    card.backgroundColor = [UIColor clearColor];
    [self.view addSubview:card];

    // 玻璃垫在最底层：可读性靠上面的 tint 底 + 文字，玻璃本身不吃触摸
    NSString *gm = nil;
    UIView *glass = bhv_makeGlass(28, &gm);
    self.glassMode = gm ?: @"none";
    self.glassWrap = glass;
    glass.frame = card.bounds;
    glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [card addSubview:glass];

    // 内容底：保证玻璃上的文字可读（半透明，不盖住玻璃观感）
    UIView *contentBg = [[UIView alloc] initWithFrame:card.bounds];
    contentBg.backgroundColor = [[UIColor systemBackgroundColor] colorWithAlphaComponent:0.42];
    contentBg.userInteractionEnabled = NO;
    contentBg.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [card addSubview:contentBg];

    // 发丝高光边
    UIView *hair = [[UIView alloc] initWithFrame:card.bounds];
    hair.layer.cornerRadius = 28;
    hair.layer.cornerCurve = kCACornerCurveContinuous;
    hair.layer.borderWidth = 0.6;
    hair.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.28].CGColor;
    hair.userInteractionEnabled = NO;
    hair.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [card addSubview:hair];
    _card = card;

    CGFloat cw = card.bounds.size.width;
    CGFloat ch = card.bounds.size.height;
    CGFloat y = 0;

    // ===== 标题栏 44 =====
    UIView *titleBar = [[UIView alloc] initWithFrame:CGRectMake(0, y, cw, 44)];
    self.titleBar = titleBar;
    [card addSubview:titleBar];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, cw, 44)];
    title.text = @"选择位置";
    title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    title.textAlignment = NSTextAlignmentCenter;
    title.userInteractionEnabled = NO;
    [titleBar addSubview:title];

    UIButton *fav = [UIButton buttonWithType:UIButtonTypeSystem];
    fav.frame = CGRectMake(8, 0, 64, 44);
    [fav setTitle:@"收藏" forState:UIControlStateNormal];
    fav.titleLabel.font = [UIFont systemFontOfSize:16];
    fav.tag = 7001;
    [fav addTarget:self action:@selector(favTapped) forControlEvents:UIControlEventTouchUpInside];
    [titleBar addSubview:fav];

    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    cancel.frame = CGRectMake(cw - 72, 0, 64, 44);
    [cancel setTitle:@"取消" forState:UIControlStateNormal];
    cancel.titleLabel.font = [UIFont systemFontOfSize:16];
    cancel.tag = 7002;
    [cancel addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [titleBar addSubview:cancel];

    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(0, 43.5, cw, 0.5)];
    line.tag = 7003;
    line.backgroundColor = [UIColor separatorColor];
    [titleBar addSubview:line];
    y += 44;

    // ===== 搜索框 42 =====
    self.search = [[UISearchBar alloc] initWithFrame:CGRectMake(0, y, cw, 42)];
    self.search.placeholder = @"搜索地址或地点";
    self.search.delegate = self;
    self.search.backgroundImage = [[UIImage alloc] init];
    for (UIView *v in self.search.subviews) { v.backgroundColor = [UIColor clearColor]; }
    [card addSubview:self.search];
    y += 42;

    // ===== 四钮胶囊 36 =====
    UIView *pill = [[UIView alloc] initWithFrame:CGRectMake(10, y + 2, cw - 20, 34)];
    pill.layer.cornerRadius = 17;
    pill.layer.borderWidth = 1.0;
    pill.layer.borderColor = [[UIColor systemBlueColor] colorWithAlphaComponent:0.35].CGColor;
    pill.backgroundColor = [[UIColor systemBlueColor] colorWithAlphaComponent:0.06];
    self.pill = pill;
    [card addSubview:pill];

    // 四控件选中滑动指示（放最底层，按钮在上面）
    UIView *ind = [[UIView alloc] initWithFrame:CGRectMake(2, 2, (cw - 20) / 4.0 - 4, 30)];
    ind.backgroundColor = [[UIColor systemBlueColor] colorWithAlphaComponent:0.16];
    ind.layer.cornerRadius = 13;
    ind.layer.cornerCurve = kCACornerCurveContinuous;
    ind.userInteractionEnabled = NO;
    [pill insertSubview:ind atIndex:0];
    self.indicator = ind;
    CGFloat bw = (cw - 20) / 4.0;
    NSArray *titles = @[ @"输入位置", @"输入海拔", @"历史记录", @"收藏夹" ];
    for (int i = 0; i < 4; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(i * bw, 2, bw, 30);
        [b setTitle:titles[i] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
        b.tag = 100 + i;
        [b addTarget:self action:@selector(bhv_pressDownWrap:) forControlEvents:UIControlEventTouchDown];
        [b addTarget:self action:@selector(bhv_pressUpWrap:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
        [b addTarget:self action:@selector(quickTapped:) forControlEvents:UIControlEventTouchUpInside];
        [pill addSubview:b];
    }
    y += 40;

    // ===== 底部区（先算，地图占中间剩余）=====
    CGFloat bottomH = 92;   // 两开关 34 + 确认 48 + 间距
    CGFloat mapY = y + 4;
    CGFloat mapH = ch - mapY - bottomH - 30;   // 30 留给地图下方提示
    if (mapH < 180) mapH = 180;

    self.map = [[MKMapView alloc] initWithFrame:CGRectMake(0, mapY, cw, mapH)];
    self.map.delegate = self;
    self.map.layer.cornerRadius = 6;
    self.map.clipsToBounds = YES;
    self.map.opaque = YES;   // 地图保持不透明可读，不盖玻璃
    [card addSubview:self.map];
    UILongPressGestureRecognizer *lp =
        [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(mapLongPress:)];
    lp.minimumPressDuration = 0.35;
    [self.map addGestureRecognizer:lp];

    // ===== 信息卡（贴地图左上，卡内）=====
    self.infoCard = [[UIView alloc] initWithFrame:CGRectMake(10, mapY + 8, cw - 20, 78)];
    self.infoCard.backgroundColor = [[UIColor systemBackgroundColor] colorWithAlphaComponent:0.94];
    self.infoCard.layer.cornerRadius = 8;
    self.infoCard.layer.borderWidth = 1.0;
    self.infoCard.layer.borderColor = [[UIColor systemBlueColor] colorWithAlphaComponent:0.35].CGColor;
    self.infoCard.userInteractionEnabled = NO;
    [card addSubview:self.infoCard];

    self.nameLabel = [self labelIn:self.infoCard y:4 size:16 bold:YES dark:YES];
    self.altLabel  = [self labelIn:self.infoCard y:26 size:11.5 bold:NO dark:NO];
    self.addrLabel = [self labelIn:self.infoCard y:46 size:11.5 bold:NO dark:NO];
    self.coordLabel = nil;
    self.nameLabel.text = @"位置: -";
    self.altLabel.text  = @"海拔: 0.00 米";
    self.addrLabel.text = @"-";

    // ===== 地图下方提示 =====
    UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(8, mapY + mapH + 2, cw - 16, 26)];
    hint.text = @"长按地图选定位置(蓝点=所选点，打开「位置模拟」即按它生效)，点「确认位置」存进历史";
    hint.font = [UIFont systemFontOfSize:9.5];
    hint.textColor = [UIColor secondaryLabelColor];
    hint.numberOfLines = 2;
    hint.textAlignment = NSTextAlignmentCenter;
    self.hintLabel = hint;
    [card addSubview:hint];

    // ===== 底部两开关 + 确认按钮 =====
    CGFloat by = ch - bottomH + 2;
    UILabel *l1 = [[UILabel alloc] initWithFrame:CGRectMake(14, by, 78, 32)];
    self.locTitle = l1;
    l1.text = @"位置模拟";
    l1.font = [UIFont systemFontOfSize:15];
    [card addSubview:l1];
    self.locSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(94, by + 1, 51, 31)];
    self.locSwitch.on = BHSwitchEnabled(BHKeyVirtualLocation);
    [self.locSwitch addTarget:self action:@selector(locSwitchChanged:) forControlEvents:UIControlEventValueChanged];
    [card addSubview:self.locSwitch];

    UILabel *l2 = [[UILabel alloc] initWithFrame:CGRectMake(cw - 14 - 51 - 6 - 74, by, 74, 32)];
    self.altTitle = l2;
    l2.text = @"海拔模拟";
    l2.font = [UIFont systemFontOfSize:15];
    l2.textAlignment = NSTextAlignmentRight;
    [card addSubview:l2];
    self.altSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(cw - 14 - 51, by + 1, 51, 31)];
    self.altSwitch.on = BHVLocAltitudeSim();
    [self.altSwitch addTarget:self action:@selector(altSwitchChanged:) forControlEvents:UIControlEventValueChanged];
    [card addSubview:self.altSwitch];

    UIButton *confirm = [UIButton buttonWithType:UIButtonTypeSystem];
    confirm.frame = CGRectMake(14, by + 40, cw - 28, 44);
    [confirm setTitle:@"确认位置" forState:UIControlStateNormal];
    [confirm setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    confirm.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    confirm.backgroundColor = [UIColor systemBlueColor];
    confirm.layer.cornerRadius = 10;
    [confirm addTarget:self action:@selector(confirmTapped) forControlEvents:UIControlEventTouchUpInside];
    [confirm addTarget:self action:@selector(bhv_pressDownWrap:) forControlEvents:UIControlEventTouchDown];
    [confirm addTarget:self action:@selector(bhv_pressUpWrap:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    self.confirmBtn = confirm;
    [card addSubview:confirm];

    // ===== 初始地图位置 =====
    CLLocationCoordinate2D c = CLLocationCoordinate2DMake(31.2304, 121.4737);
    if (BHVLocHasTarget()) {
        double la = 0, ln = 0;
        BHVLocGetTarget(&la, &ln);
        c = CLLocationCoordinate2DMake(la, ln);
        [self dropPin:c];
    }
    [self.map setRegion:MKCoordinateRegionMakeWithDistance(c, 4000, 4000) animated:NO];

    // viewDidLoad 阶段 safeAreaInsets 还是 0（真机日志实证 v17 card y=8 h=934 → 顶到状态栏、几乎全屏），
    // 所以这里先按 window 的安全区兜一次，真正的排版放到 viewDidLayoutSubviews。
    [self layoutCardForce:YES];
}

// 076ALBUMCITY18：把排版从 viewDidLoad 挪到布局阶段
#pragma mark - 076ALBUMCITY19 §4 动效

// 入场：scale 0.92→1 / alpha 0→1 / translateY 12→0，0.38s 弹簧（带轻微超调）
- (void)playEnter {
    BOOL reduce = bhv_reduceMotion();
    self.dim.alpha = 0.0;
    if (reduce) {
        self.card.transform = CGAffineTransformIdentity;
        self.card.alpha = 0.0;
        [UIView animateWithDuration:0.24 animations:^{
            self.dim.alpha = 1.0;
            self.card.alpha = 1.0;
        }];
        return;
    }
    CGAffineTransform t = CGAffineTransformMakeScale(0.92, 0.92);
    t = CGAffineTransformTranslate(t, 0, 12);
    self.card.transform = t;
    self.card.alpha = 0.0;
    [UIView animateWithDuration:0.38 delay:0 usingSpringWithDamping:0.78 initialSpringVelocity:0.7
                        options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.dim.alpha = 1.0;
        self.card.transform = CGAffineTransformIdentity;
        self.card.alpha = 1.0;
    } completion:nil];
}

// 出场：0.22s 反向收回，遮罩同步淡出，完成后 dismiss
- (void)playExit:(void (^)(void))done {
    BOOL reduce = bhv_reduceMotion();
    void (^finish)(BOOL) = ^(BOOL f) { if (done) done(); };
    if (reduce) {
        [UIView animateWithDuration:0.18 animations:^{
            self.dim.alpha = 0.0;
            self.card.alpha = 0.0;
        } completion:finish];
        return;
    }
    CGAffineTransform t = CGAffineTransformMakeScale(0.92, 0.92);
    t = CGAffineTransformTranslate(t, 0, 12);
    [UIView animateWithDuration:0.22 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
        self.dim.alpha = 0.0;
        self.card.transform = t;
        self.card.alpha = 0.0;
    } completion:finish];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self playEnter];
}

#pragma mark 按钮按压反馈（scale 0.97 + 高亮）

- (void)bhv_pressDown:(UIButton *)b {
    if (bhv_reduceMotion()) return;
    [UIView animateWithDuration:0.10 animations:^{
        b.transform = CGAffineTransformMakeScale(0.97, 0.97);
        b.alpha = 0.86;
    }];
}
- (void)bhv_pressUp:(UIButton *)b {
    if (bhv_reduceMotion()) return;
    [UIView animateWithDuration:0.18 delay:0 usingSpringWithDamping:0.6 initialSpringVelocity:0.5
                        options:UIViewAnimationOptionCurveEaseOut animations:^{
        b.transform = CGAffineTransformIdentity;
        b.alpha = 1.0;
    } completion:nil];
}

// 四控件选中指示：平滑滑过去，不硬跳
- (void)moveIndicatorTo:(NSUInteger)idx animated:(BOOL)animated {
    if (!self.indicator || !self.pill) return;
    CGFloat bw = (self.pill.bounds.size.width) / 4.0;
    CGRect target = CGRectMake(idx * bw + 2, 2, bw - 4, self.pill.bounds.size.height - 4);
    if (bhv_reduceMotion() || !animated) {
        self.indicator.frame = target;
        return;
    }
    [UIView animateWithDuration:0.26 delay:0 usingSpringWithDamping:0.82 initialSpringVelocity:0.4
                        options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.indicator.frame = target;
    } completion:nil];
}

// toast：淡入 + 上滑（替代硬切）
- (void)bhv_toastText:(NSString *)msg {
    UILabel *t = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, self.card.bounds.size.width - 60, 40)];
    t.text = msg;
    t.textAlignment = NSTextAlignmentCenter;
    t.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    t.textColor = [UIColor whiteColor];
    t.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.8];
    t.layer.cornerRadius = 20;
    t.clipsToBounds = YES;
    t.center = CGPointMake(self.card.bounds.size.width / 2.0, self.card.bounds.size.height - 110);
    t.alpha = 0.0;
    [self.card addSubview:t];
    if (!bhv_reduceMotion()) {
        t.transform = CGAffineTransformMakeTranslation(0, 14);
        [UIView animateWithDuration:0.24 animations:^{
            t.alpha = 1.0;
            t.transform = CGAffineTransformIdentity;
        } completion:^(BOOL f) {
            [UIView animateWithDuration:0.24 delay:1.4 options:0 animations:^{ t.alpha = 0.0; }
                             completion:^(BOOL f2) { [t removeFromSuperview]; }];
        }];
    } else {
        [UIView animateWithDuration:0.18 animations:^{ t.alpha = 1.0; }
                         completion:^(BOOL f) {
            [UIView animateWithDuration:0.18 delay:1.4 options:0 animations:^{ t.alpha = 0.0; }
                             completion:^(BOOL f2) { [t removeFromSuperview]; }];
        }];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutCardForce:NO];
}

- (void)layoutCardForce:(BOOL)force {
    CGSize sz = self.view.bounds.size;
    if (!force && CGSizeEqualToSize(sz, self.lastLayoutSize)) return;
    self.lastLayoutSize = sz;

    CGFloat W = sz.width, H = sz.height;

    // 076ALBUMCITY19 §3：安全区三级兜底，bot 不允许是 0
    CGFloat topInset = 20, botInset = 0;
    if ([self.view respondsToSelector:NSSelectorFromString(@"safeAreaInsets")]) {
        topInset = self.view.safeAreaInsets.top;
        botInset = self.view.safeAreaInsets.bottom;
    }
    UIWindow *w0 = self.view.window ?: [UIApplication sharedApplication].keyWindow;
    if (!w0) {
        for (UIWindow *w in [UIApplication sharedApplication].windows) {
            if (w.isKeyWindow) { w0 = w; break; }
        }
    }
    if (topInset < 20 && [w0 respondsToSelector:NSSelectorFromString(@"safeAreaInsets")]) {
        topInset = MAX(topInset, w0.safeAreaInsets.top);
    }
    if (botInset < 1 && [w0 respondsToSelector:NSSelectorFromString(@"safeAreaInsets")]) {
        botInset = w0.safeAreaInsets.bottom;
    }
    if (botInset < 1 && w0.rootViewController && [w0.rootViewController.view respondsToSelector:NSSelectorFromString(@"safeAreaInsets")]) {
        botInset = w0.rootViewController.view.safeAreaInsets.bottom;
    }
    if (botInset < 1 && H >= 812) {
        // 全面屏机型兜底（有 home indicator）
        botInset = 34;
    }

    // ===== 中等悬浮卡：不顶状态栏、四周留边、高度不超过 620 =====
    // 076ALBUMCITY19 §3：水平 + 垂直双居中；上下各留 ≥24；高 ≤620 且 ≤ 安全高-48
    CGFloat cardX = 20;
    CGFloat cardW = W - cardX * 2;
    CGFloat safeH = H - topInset - botInset;
    CGFloat cardH = MIN(620.0, safeH - 48.0);
    if (cardH < 460) cardH = 460;
    CGFloat cardY = (H - cardH) / 2.0;                       // 垂直居中
    if (cardY < topInset + 24) cardY = topInset + 24;        // 不顶状态栏
    if (cardY + cardH > H - botInset - 24) cardY = H - botInset - 24 - cardH;

    self.card.frame = CGRectMake(cardX, cardY, cardW, cardH);
    self.dim.frame = self.view.bounds;
    if (self.glassWrap) self.glassWrap.frame = self.card.bounds;
    for (UIView *v in self.card.subviews) {
        if (v != self.glassWrap && v.frame.size.width >= cardW - 0.5 && v.frame.origin.x <= 0.5 &&
            v.frame.size.height >= cardH - 0.5) {
            v.frame = self.card.bounds;   // contentBg / hair 这类铺满层
        }
    }

    CGFloat cw = cardW, ch = cardH, y = 0;

    self.titleBar.frame = CGRectMake(0, y, cw, 44);
    for (UIView *v in self.titleBar.subviews) {
        if ([v isKindOfClass:[UILabel class]] && v.tag != 7001) {
            v.frame = CGRectMake(0, 0, cw, 44);
        } else if (v.tag == 7001) {          // 收藏
            v.frame = CGRectMake(8, 0, 64, 44);
        } else if (v.tag == 7002) {          // 取消
            v.frame = CGRectMake(cw - 72, 0, 64, 44);
        } else if (v.tag == 7003) {          // 分隔线
            v.frame = CGRectMake(0, 43.5, cw, 0.5);
        }
    }
    y += 44;

    self.search.frame = CGRectMake(0, y, cw, 42);
    y += 42;

    self.pill.frame = CGRectMake(10, y + 2, cw - 20, 34);
    CGFloat bw = (cw - 20) / 4.0;
    NSInteger idx = 0;
    for (UIView *b in self.pill.subviews) {
        if ([b isKindOfClass:[UIButton class]]) {
            b.frame = CGRectMake(idx * bw, 2, bw, 30);
            idx++;
        }
    }
    if (self.indicator) {
        CGFloat ibw = (cw - 20) / 4.0;
        self.indicator.frame = CGRectMake(gQuickIdx * ibw + 2, 2, ibw - 4, 30);
    }
    y += 40;

    // 底部：两开关 34 + 确认 44 + 间距
    CGFloat bottomH = 96;
    CGFloat mapY = y + 4;
    CGFloat mapH = ch - mapY - bottomH - 28;
    if (mapH < 170) mapH = 170;

    self.map.frame = CGRectMake(0, mapY, cw, mapH);
    self.infoCard.frame = CGRectMake(10, mapY + 8, cw - 20, 74);
    for (UIView *v in self.infoCard.subviews) v.frame = CGRectMake(10, v.frame.origin.y, cw - 40, v.frame.size.height);

    self.hintLabel.frame = CGRectMake(8, mapY + mapH + 2, cw - 16, 24);

    CGFloat by = ch - bottomH + 2;
    self.locTitle.frame = CGRectMake(14, by, 78, 32);
    self.locSwitch.frame = CGRectMake(94, by + 1, 51, 31);
    // 076ALBUMCITY18：海拔模拟文字必须完整——把文字左移、switch 贴右边，两者不再重叠
    self.altSwitch.frame = CGRectMake(cw - 14 - 51, by + 1, 51, 31);
    self.altTitle.frame = CGRectMake(cw - 14 - 51 - 6 - 74, by, 74, 32);
    self.confirmBtn.frame = CGRectMake(14, by + 40, cw - 28, 44);

    static unsigned long sCardLog = 0;
    if (++sCardLog <= 4) {
        BHLog(@"[BHVLoc] v19 card=({%.0f},{%.0f},{%.0f},{%.0f}) map=({%.0f},{%.0f}) top=%.0f bot=%.0f style=%ld glass=%@",
              cardX, cardY, cardW, cardH, mapY, mapH, topInset, botInset, (long)self.modalPresentationStyle,
              self.glassMode ?: @"none");
    }
}

- (UILabel *)labelIn:(UIView *)host y:(CGFloat)y size:(CGFloat)size bold:(BOOL)bold dark:(BOOL)dark {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(10, y, host.bounds.size.width - 20, 20)];
    l.font = bold ? [UIFont systemFontOfSize:size weight:UIFontWeightSemibold]
                  : [UIFont systemFontOfSize:size];
    l.textColor = dark ? [UIColor labelColor] : [UIColor secondaryLabelColor];
    l.numberOfLines = 1;
    l.lineBreakMode = NSLineBreakByTruncatingTail;
    [host addSubview:l];
    return l;
}

#pragma mark 选点

- (void)dropPin:(CLLocationCoordinate2D)c {
    if (self.pickAnno) [self.map removeAnnotation:self.pickAnno];
    self.pickAnno = [[MKPointAnnotation alloc] init];
    self.pickAnno.coordinate = c;
    [self.map addAnnotation:self.pickAnno];
    self.pickCoord = c;
    self.hasPick = YES;

    self.nameLabel.text = [NSString stringWithFormat:@"位置: %.6f, %.6f", c.latitude, c.longitude];
    double alt = BHVLocAltitude();
    self.altLabel.text = [NSString stringWithFormat:@"海拔: %.2f 米", alt];

    CLLocation *loc = [[CLLocation alloc] initWithLatitude:c.latitude longitude:c.longitude];
    __weak typeof(self) ws = self;
    [self.geocoder reverseGeocodeLocation:loc completionHandler:^(NSArray<CLPlacemark *> *marks, NSError *err) {
        NSString *a = bhv_short_addr(marks);
        dispatch_async(dispatch_get_main_queue(), ^{
            ws.pickAddr = a;
            ws.addrLabel.text = a.length ? a : @"-";
            BHLog(@"[BHVLoc] reverse geocode lat=%.6f lng=%.6f addr=%@", c.latitude, c.longitude, a);
        });
    }];
}

- (void)mapLongPress:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) return;
    CGPoint p = [g locationInView:self.map];
    CLLocationCoordinate2D c = [self.map convertPoint:p toCoordinateFromView:self.map];
    BHLog(@"[BHVLoc] map long-press lat=%.6f lng=%.6f", c.latitude, c.longitude);
    [self dropPin:c];
}

#pragma mark 按钮

- (void)bhv_pressDownWrap:(UIButton *)b { [self bhv_pressDown:b]; }
- (void)bhv_pressUpWrap:(UIButton *)b { [self bhv_pressUp:b]; }

- (void)quickTapped:(UIButton *)b {
    NSInteger i = b.tag - 100;
    if (i >= 0 && i < 4) gQuickIdx = (NSUInteger)i;
    [self moveIndicatorTo:gQuickIdx animated:YES];
    if (i == 0) [self askManualLocation];
    else if (i == 1) [self askManualAltitude];
    else if (i == 2) [self showList:kHistKey title:@"已保存的位置"];
    else [self showList:kFavKey title:@"坐标收藏夹"];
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
        ws.altLabel.text = [NSString stringWithFormat:@"海拔: %.2f 米", v];
        BHLog(@"[BHVLoc] altitude set %.1f", v);
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)favTapped {
    if (!self.hasPick) {
        [self toast:@"请先在地图上选点"];
        return;
    }
    bhv_add(kFavKey, self.pickCoord.latitude, self.pickCoord.longitude,
            self.pickName ?: self.pickAddr, self.pickAddr);
    [self toast:@"已加入收藏夹"];
    BHLog(@"[BHVLoc] favorite added lat=%.6f lng=%.6f", self.pickCoord.latitude, self.pickCoord.longitude);
}

- (void)closeTapped {
    [self playExit:^{ [self dismissViewControllerAnimated:NO completion:nil]; }];
}

- (void)locSwitchChanged:(UISwitch *)sw {
    BHSetSwitch(BHKeyVirtualLocation, sw.on);
    BHLog(@"[BHVLoc] panel locSwitch=%d", sw.on ? 1 : 0);
}

- (void)altSwitchChanged:(UISwitch *)sw {
    BHVLocSetAltitudeSim(sw.on);
    BHLog(@"[BHVLoc] panel altSwitch=%d", sw.on ? 1 : 0);
}

- (void)confirmTapped {
    if (!self.hasPick) { [self toast:@"请先在地图上选点"]; return; }
    double lat = self.pickCoord.latitude, lng = self.pickCoord.longitude;
    BHVLocSetTarget(lat, lng);
    bhv_add(kHistKey, lat, lng, self.pickName ?: self.pickAddr, self.pickAddr);
    if (!BHSwitchEnabled(BHKeyVirtualLocation)) { BHSetSwitch(BHKeyVirtualLocation, YES); }
    BHLog(@"[BHVLoc] confirm lat=%.6f lng=%.6f addr=%@", lat, lng, self.pickAddr ?: @"");
    [self playExit:^{
        [self dismissViewControllerAnimated:NO completion:^{ BHVLocBarRefresh(); }];
    }];
}

- (void)toast:(NSString *)m {
    BHLog(@"[BHVLoc] toast %@", m);
    [self bhv_toastText:m];
}

#pragma mark 搜索

- (void)searchBarSearchButtonClicked:(UISearchBar *)sb {
    [sb resignFirstResponder];
    NSString *q = sb.text;
    if (!q.length) return;
    BHLog(@"[BHVLoc] geocode search %@", q);
    __weak typeof(self) ws = self;
    [self.geocoder geocodeAddressString:q completionHandler:^(NSArray<CLPlacemark *> *marks, NSError *err) {
        if (!marks.count) {
            dispatch_async(dispatch_get_main_queue(), ^{ [ws toast:@"没找到这个地址"]; });
            return;
        }
        CLPlacemark *p = marks.firstObject;
        CLLocationCoordinate2D c = p.location.coordinate;
        NSString *a = bhv_short_addr(marks);
        dispatch_async(dispatch_get_main_queue(), ^{
            [ws.map setRegion:MKCoordinateRegionMakeWithDistance(c, 2000, 2000) animated:YES];
            [ws dropPin:c];
            ws.pickName = q;
            ws.pickAddr = a;
            ws.addrLabel.text = a.length ? a : q;
        });
    }];
}

#pragma mark MKMapViewDelegate

// 076ALBUMCITY19 §4：针落下回弹（不要瞬间出现）
- (void)mapView:(MKMapView *)mv didAddAnnotationViews:(NSArray<MKAnnotationView *> *)views {
    if (bhv_reduceMotion()) return;
    for (MKAnnotationView *v in views) {
        if (![v.annotation isKindOfClass:[MKPointAnnotation class]]) continue;
        v.transform = CGAffineTransformMakeScale(0.55, 0.55);
        v.alpha = 0.4;
        [UIView animateWithDuration:0.42 delay:0.02 usingSpringWithDamping:0.58 initialSpringVelocity:0.9
                            options:UIViewAnimationOptionCurveEaseOut animations:^{
            v.transform = CGAffineTransformIdentity;
            v.alpha = 1.0;
        } completion:nil];
    }
}

- (MKAnnotationView *)mapView:(MKMapView *)mv viewForAnnotation:(id<MKAnnotation>)anno {
    if (![anno isKindOfClass:[MKPointAnnotation class]]) return nil;
    static NSString *rid = @"bhvpin";
    MKAnnotationView *v = [mv dequeueReusableAnnotationViewWithIdentifier:rid];
    if (!v) {
        v = [[MKAnnotationView alloc] initWithAnnotation:anno reuseIdentifier:rid];
        v.canShowCallout = NO;
        // 自绘红针（不依赖 MapKit 内置 pin 资源）
        UIView *pin = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 22, 30)];
        UIView *head = [[UIView alloc] initWithFrame:CGRectMake(4, 0, 14, 14)];
        head.backgroundColor = [UIColor systemRedColor];
        head.layer.cornerRadius = 7;
        [pin addSubview:head];
        UIView *stem = [[UIView alloc] initWithFrame:CGRectMake(10, 13, 2, 12)];
        stem.backgroundColor = [UIColor systemRedColor];
        [pin addSubview:stem];
        UIView *tip = [[UIView alloc] initWithFrame:CGRectMake(8, 24, 6, 6)];
        tip.backgroundColor = [UIColor systemRedColor];
        tip.transform = CGAffineTransformMakeRotation(M_PI / 4);
        [pin addSubview:tip];
        UIGraphicsBeginImageContextWithOptions(pin.bounds.size, NO, 0);
        [pin.layer renderInContext:UIGraphicsGetCurrentContext()];
        UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
        v.image = img;
        v.centerOffset = CGPointMake(0, -15);
    }
    v.annotation = anno;
    return v;
}

@end

#pragma mark - 对外

void BHVLocPanelShow(void) {
    UIWindow *kw = [UIApplication sharedApplication].keyWindow;
    if (!kw) {
        for (UIWindow *w in [UIApplication sharedApplication].windows) {
            if (w.isKeyWindow) { kw = w; break; }
        }
    }
    if (!kw) kw = [UIApplication sharedApplication].windows.firstObject;
    // 076ALBUMCITY16：顶层 VC 必须钻到最深处（tabbar/nav 都要下钻），
    // 否则可能停在 tabbar 根上导致「卡片不出现」。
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
    if (!top) { BHLog(@"[BHVLoc] panel no top VC"); return; }

    // 076ALBUMCITY17：如果这一层已经挂着别的弹窗，直接 present 会被系统吞掉（"面板不出现"），
    // 先把它收掉再弹自己的卡片。
    if (top.presentedViewController) {
        BHLog(@"[BHVLoc] panel dismiss existing presented=%@",
              NSStringFromClass([top.presentedViewController class]));
        [top dismissViewControllerAnimated:NO completion:nil];
    }

    BHVLocPanelVC *vc = [[BHVLocPanelVC alloc] init];
    // 不包 UINavigationController —— 卡片自带标题栏，包了就会和系统导航栏重叠（EXP15 真机现象）
    // 076ALBUMCITY19 §4：present 不带动画，入场动画由 VC 的 playEnter 负责（弹簧 + 遮罩同步）
    [top presentViewController:vc animated:NO completion:nil];
    BHLog(@"[BHVLoc] panel shown v19 glass=%@", vc.glassMode ?: @"?");
    BHLog(@"[BHVLoc] v19 glass mode=%@", vc.glassMode ?: @"none");
}

void BHVLocPanelInstall(void) {
    BHLog(@"[BHVLoc] panel install build=076ALBUMCITY14 hasTarget=%d target=%@",
          (int)BHVLocHasTarget(), BHVLocTargetText());
}