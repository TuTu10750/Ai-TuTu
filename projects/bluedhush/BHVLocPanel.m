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
    self.navigationItem.leftBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"取消" style:UIBarButtonItemStylePlain
                                        target:self action:@selector(closeTapped)];
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"清空" style:UIBarButtonItemStylePlain
                                        target:self action:@selector(clearTapped)];
    self.tableView.tableFooterView = [UIView new];
}
- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)clearTapped {
    bhv_save(self.storeKey, @[]);
    [self.tableView reloadData];
    BHLog(@"[BHVLoc] list cleared key=%@", self.storeKey);
}
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s {
    return bhv_list(self.storeKey).count;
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
@end

@implementation BHVLocPanelVC

- (instancetype)init {
    if (self = [super initWithNibName:nil bundle:nil]) {
        _geocoder = [CLGeocoder new];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    self.title = @"选择位置";

    self.navigationItem.leftBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"收藏" style:UIBarButtonItemStylePlain
                                        target:self action:@selector(favTapped)];
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"取消" style:UIBarButtonItemStylePlain
                                        target:self action:@selector(closeTapped)];

    CGFloat W = self.view.bounds.size.width;
    CGFloat H = self.view.bounds.size.height;
    CGFloat topPad = 0;
    if ([self.view respondsToSelector:NSSelectorFromString(@"safeAreaInsets")]) {
        topPad = self.view.safeAreaInsets.top;
    }

    // 搜索框
    self.search = [[UISearchBar alloc] initWithFrame:CGRectMake(8, topPad + 6, W - 16, 44)];
    self.search.placeholder = @"搜索地址";
    self.search.delegate = self;
    [self.view addSubview:self.search];

    // 四钮
    CGFloat y0 = topPad + 54;
    CGFloat bw = (W - 8 * 5) / 4.0;
    NSArray *titles = @[ @"输入位置", @"输入海拔", @"历史记录", @"收藏夹" ];
    for (int i = 0; i < 4; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(8 + i * (bw + 8), y0, bw, 34);
        [b setTitle:titles[i] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        b.backgroundColor = [UIColor secondarySystemBackgroundColor];
        b.layer.cornerRadius = 8;
        b.tag = 100 + i;
        [b addTarget:self action:@selector(quickTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.view addSubview:b];
    }

    // 地图
    CGFloat mapY = y0 + 42;
    CGFloat bottomH = 150;
    self.map = [[MKMapView alloc] initWithFrame:CGRectMake(0, mapY, W, H - mapY - bottomH)];
    self.map.delegate = self;
    [self.view addSubview:self.map];

    UILongPressGestureRecognizer *lp =
        [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(mapLongPress:)];
    lp.minimumPressDuration = 0.35;
    [self.map addGestureRecognizer:lp];

    // 信息卡（左上浮层）
    self.infoCard = [[UIView alloc] initWithFrame:CGRectMake(10, mapY + 10, W - 20, 96)];
    self.infoCard.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.62];
    self.infoCard.layer.cornerRadius = 10;
    self.infoCard.userInteractionEnabled = NO;
    [self.view addSubview:self.infoCard];

    self.nameLabel  = [self labelIn:self.infoCard y:8  size:14 bold:YES];
    self.coordLabel = [self labelIn:self.infoCard y:28 size:12 bold:NO];
    self.altLabel   = [self labelIn:self.infoCard y:48 size:12 bold:NO];
    self.addrLabel  = [self labelIn:self.infoCard y:68 size:12 bold:NO];
    self.nameLabel.text  = @"位置：未选择";
    self.coordLabel.text = @"坐标：-";
    self.altLabel.text   = @"海拔：-";
    self.addrLabel.text  = @"地址：-";

    // 底部：两个开关 + 确认按钮
    CGFloat by = H - bottomH;
    UILabel *l1 = [[UILabel alloc] initWithFrame:CGRectMake(16, by + 12, 96, 30)];
    l1.text = @"位置模拟";
    l1.font = [UIFont systemFontOfSize:14];
    [self.view addSubview:l1];
    self.locSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(112, by + 12, 52, 31)];
    self.locSwitch.on = BHSwitchEnabled(BHKeyVirtualLocation);
    [self.locSwitch addTarget:self action:@selector(locSwitchChanged:) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:self.locSwitch];

    UILabel *l2 = [[UILabel alloc] initWithFrame:CGRectMake(W - 16 - 96 - 8 - 52, by + 12, 96, 30)];
    l2.text = @"海拔模拟";
    l2.font = [UIFont systemFontOfSize:14];
    l2.textAlignment = NSTextAlignmentRight;
    [self.view addSubview:l2];
    self.altSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(W - 16 - 52, by + 12, 52, 31)];
    self.altSwitch.on = BHVLocAltitudeSim();
    [self.altSwitch addTarget:self action:@selector(altSwitchChanged:) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:self.altSwitch];

    UIButton *confirm = [UIButton buttonWithType:UIButtonTypeSystem];
    confirm.frame = CGRectMake(16, by + 58, W - 32, 48);
    [confirm setTitle:@"确认位置" forState:UIControlStateNormal];
    [confirm setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    confirm.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    confirm.backgroundColor = [UIColor systemBlueColor];
    confirm.layer.cornerRadius = 12;
    [confirm addTarget:self action:@selector(confirmTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:confirm];

    // 初始地图位置：已设点 → 那里；否则默认（上海）
    CLLocationCoordinate2D c = CLLocationCoordinate2DMake(31.2304, 121.4737);
    if (BHVLocHasTarget()) {
        double la = 0, ln = 0;
        BHVLocGetTarget(&la, &ln);
        c = CLLocationCoordinate2DMake(la, ln);
        [self dropPin:c];
    }
    [self.map setRegion:MKCoordinateRegionMakeWithDistance(c, 4000, 4000) animated:NO];
}

- (UILabel *)labelIn:(UIView *)host y:(CGFloat)y size:(CGFloat)size bold:(BOOL)bold {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(10, y, host.bounds.size.width - 20, 18)];
    l.font = bold ? [UIFont systemFontOfSize:size weight:UIFontWeightSemibold]
                  : [UIFont systemFontOfSize:size];
    l.textColor = [UIColor whiteColor];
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

    self.coordLabel.text = [NSString stringWithFormat:@"坐标：%.6f, %.6f", c.latitude, c.longitude];
    double alt = BHVLocAltitude();
    self.altLabel.text = [NSString stringWithFormat:@"海拔：%.1f m", alt];
    self.nameLabel.text = @"位置：选点中…";

    CLLocation *loc = [[CLLocation alloc] initWithLatitude:c.latitude longitude:c.longitude];
    __weak typeof(self) ws = self;
    [self.geocoder reverseGeocodeLocation:loc completionHandler:^(NSArray<CLPlacemark *> *marks, NSError *err) {
        NSString *a = bhv_short_addr(marks);
        dispatch_async(dispatch_get_main_queue(), ^{
            ws.pickAddr = a;
            ws.addrLabel.text = [NSString stringWithFormat:@"地址：%@", a.length ? a : @"-"];
            ws.nameLabel.text = [NSString stringWithFormat:@"位置：%@", a.length ? a : @"自定义点"];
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
    else if (i == 2) [self showList:kHistKey title:@"历史记录"];
    else [self showList:kFavKey title:@"收藏夹"];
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
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"输入位置"
                                                               message:@"填写纬度 / 经度"
                                                        preferredStyle:UIAlertControllerStyleAlert];
    double la = 0, ln = 0;
    BHVLocGetTarget(&la, &ln);
    if (!BHVLocHasTarget()) { la = self.pickCoord.latitude; ln = self.pickCoord.longitude; }
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"纬度 -90 ~ 90";
        tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
        tf.text = [NSString stringWithFormat:@"%.6f", la];
    }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"经度 -180 ~ 180";
        tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
        tf.text = [NSString stringWithFormat:@"%.6f", ln];
    }];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) ws = self;
    [ac addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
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
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"输入海拔"
                                                               message:@"单位：米"
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"海拔（米）";
        tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
        tf.text = [NSString stringWithFormat:@"%.1f", BHVLocAltitude()];
    }];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) ws = self;
    [ac addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        double v = ac.textFields.firstObject.text.doubleValue;
        BHVLocSetAltitude(v);
        ws.altLabel.text = [NSString stringWithFormat:@"海拔：%.1f m", v];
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
            ws.nameLabel.text = [NSString stringWithFormat:@"位置：%@", q];
            ws.addrLabel.text = [NSString stringWithFormat:@"地址：%@", a];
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
    UIViewController *top = kw.rootViewController;
    while (top.presentedViewController) top = top.presentedViewController;
    if (!top) { BHLog(@"[BHVLoc] panel no top VC"); return; }

    BHVLocPanelVC *vc = [[BHVLocPanelVC alloc] init];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [top presentViewController:nav animated:YES completion:nil];
    BHLog(@"[BHVLoc] panel shown");
}

void BHVLocPanelInstall(void) {
    BHLog(@"[BHVLoc] panel install build=076ALBUMCITY14 hasTarget=%d target=%@",
          (int)BHVLocHasTarget(), BHVLocTargetText());
}