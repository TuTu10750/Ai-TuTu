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
- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }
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
    self.view.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.35];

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
    card.layer.cornerRadius = 16;
    card.clipsToBounds = YES;
    card.layer.shadowColor = [UIColor blackColor].CGColor;
    card.layer.shadowOpacity = 0.25;
    card.layer.shadowOffset = CGSizeMake(0, 4);
    card.layer.shadowRadius = 14;
    [self.view addSubview:card];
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
    CGFloat bw = (cw - 20) / 4.0;
    NSArray *titles = @[ @"输入位置", @"输入海拔", @"历史记录", @"收藏夹" ];
    for (int i = 0; i < 4; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(i * bw, 2, bw, 30);
        [b setTitle:titles[i] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
        b.tag = 100 + i;
        if (i == 0) {
            b.backgroundColor = [[UIColor systemBlueColor] colorWithAlphaComponent:0.12];
            b.layer.cornerRadius = 13;
        }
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
    self.map.layer.cornerRadius = 4;
    self.map.clipsToBounds = YES;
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
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutCardForce:NO];
}

- (void)layoutCardForce:(BOOL)force {
    CGSize sz = self.view.bounds.size;
    if (!force && CGSizeEqualToSize(sz, self.lastLayoutSize)) return;
    self.lastLayoutSize = sz;

    CGFloat W = sz.width, H = sz.height;
    CGFloat topInset = 20, botInset = 0;
    if ([self.view respondsToSelector:NSSelectorFromString(@"safeAreaInsets")]) {
        topInset = self.view.safeAreaInsets.top;
        botInset = self.view.safeAreaInsets.bottom;
    }
    if (topInset < 20) {   // 仍未拿到就用状态栏高度兜底
        UIWindow *kw = [UIApplication sharedApplication].keyWindow ?: [UIApplication sharedApplication].windows.firstObject;
        if ([kw respondsToSelector:NSSelectorFromString(@"safeAreaInsets")]) {
            topInset = kw.safeAreaInsets.top;
        }
    }

    // ===== 中等悬浮卡：不顶状态栏、四周留边、高度不超过 620 =====
    CGFloat cardX = 20;
    CGFloat cardW = W - cardX * 2;
    CGFloat cardH = H - topInset - botInset - 60;   // 上下各留 ~30
    CGFloat maxH = 620;
    if (cardH > maxH) cardH = maxH;
    if (cardH < 460) cardH = 460;
    CGFloat cardY = topInset + 24;
    if (cardY + cardH > H - botInset - 16) cardY = H - botInset - 16 - cardH;
    if (cardY < topInset + 12) cardY = topInset + 12;

    self.card.frame = CGRectMake(cardX, cardY, cardW, cardH);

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
        BHLog(@"[BHVLoc] v18 card=({%.0f},{%.0f},{%.0f},{%.0f}) map=({%.0f},{%.0f}) top=%.0f bot=%.0f style=%ld",
              cardX, cardY, cardW, cardH, mapY, mapH, topInset, botInset, (long)self.modalPresentationStyle);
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

- (void)quickTapped:(UIButton *)b {
    NSInteger i = b.tag - 100;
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

- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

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
    [self dismissViewControllerAnimated:YES completion:^{
        BHVLocBarRefresh();
    }];
}

- (void)toast:(NSString *)m {
    BHLog(@"[BHVLoc] toast %@", m);
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:nil message:m
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [ac addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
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
    [top presentViewController:vc animated:YES completion:nil];
    BHLog(@"[BHVLoc] panel shown v17 card mode");
}

void BHVLocPanelInstall(void) {
    BHLog(@"[BHVLoc] panel install build=076ALBUMCITY14 hasTarget=%d target=%@",
          (int)BHVLocHasTarget(), BHVLocTargetText());
}