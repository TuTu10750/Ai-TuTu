// HushSettingsPanel.m — 设置面板（R2：九组主面板 + 子面板导航）
// 主面板 = 9 组入口（NavigationRow），点组进入 HushModuleDetailController；
// 行表见 HushSettingsRows.inc（group, segment, key, title, subtitle, type, keybound）。
#import "HushFloatBall.h"
#import "HushSettingsPanel.h"
#import "HushSettingsModels.h"
#import "HushConfig.h"
#import "HushKeys.h"
#import "HushLicense.h"
#import "HushLogger.h"

// 行类型：0=SwitchRow 1=ActionRow 2=SelectorRow 3=InfoRow
typedef struct {
    NSString *group; NSString *segment; NSString *key;
    NSString *title; NSString *subtitle;
    int type; BOOL keybound;
} HushRowDef;

static const HushRowDef kHushRows[] = {
#include "HushSettingsRows.inc"
};

static NSArray<NSString *> *HushGroupOrder(void) {
    return @[@"净化中心", @"聊天增强", @"隐私与特权", @"定位与追踪", @"自动化与筛选",
             @"视奸与访问", @"照片与相册", @"入口与手势", @"风控与设备"];
}

static NSDictionary<NSString *, NSString *> *HushGroupSubtitles(void) {
    return @{
        @"净化中心": @"广告 / 界面 / 入口 / 网络拦截",
        @"聊天增强": @"消息 / 已读 / 发送 / 备份",
        @"隐私与特权": @"看别人的 / 解限制 / 标记名单",
        @"定位与追踪": @"虚拟定位 / 追踪 / 地图",
        @"自动化与筛选": @"批量访问 / 列表筛选 / 访客分析",
        @"视奸与访问": @"视奸名单 / 访问记录",
        @"照片与相册": @"保存归档 / Eric 大佬插件数据 / 迁移",
        @"入口与手势": @"悬浮球 / 底栏长按",
        @"风控与设备": @"设备指纹 / 检测绕过 / 诊断",
    };
}

static HushSettingsPanel *sPanel = nil;

NSArray *HushSettingsPanelSectionsForModule(NSString *moduleTitle) {
    if (moduleTitle.length == 0) return nil;
    HushSettingsPanel *panel = [HushSettingsPanel sharedPanel];
    for (HushModuleEntry *entry in panel.modules) {
        if ([entry.title isEqualToString:moduleTitle]) return entry.items;
    }
    return nil;
}

@implementation HushSettingsPanel

+ (instancetype)sharedPanel {
    static dispatch_once_t t;
    dispatch_once(&t, ^{
        sPanel = [[HushSettingsPanel alloc] init];
    });
    return sPanel;
}

+ (void)open {
    HushSettingsPanel *panel = [self sharedPanel];
    UIViewController *root = [UIApplication sharedApplication].keyWindow.rootViewController;
    if (!root) return;
    [HushFloatBall setPanelVisible:NO];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:panel];
    [root presentViewController:nav animated:YES completion:nil];
}

+ (void)hushOpenAttempt:(NSInteger)attempt {
    (void)attempt;
    [self open];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"BluedHush";
    self.table = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleGrouped];
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.table registerClass:[HushSwitchCell class] forCellReuseIdentifier:@"HushSwitchCell"];
    [self.view addSubview:self.table];
    [self buildModel];
    [self rebuildSearchIndex];
    [[NSNotificationCenter defaultCenter] addObserver:self
        selector:@selector(hushActivationDidChange)
            name:@"HushActivationDidChange" object:nil];
    UIBarButtonItem *close = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                           target:self action:@selector(hushCloseModal)];
    self.navigationItem.rightBarButtonItem = close;
    UIBarButtonItem *leftClose = [[UIBarButtonItem alloc] initWithTitle:@"关闭" style:UIBarButtonItemStylePlain
                                                                 target:self action:@selector(hushCloseModal)];
    self.navigationItem.leftBarButtonItem = leftClose;
    UISwipeGestureRecognizer *swipe = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(hushCloseModal)];
    swipe.direction = UISwipeGestureRecognizerDirectionDown;
    [self.view addGestureRecognizer:swipe];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)hushActivationDidChange {
    [self.table reloadData];
}

- (BOOL)hushRowOn:(const HushRowDef *)r {
    if (r->type != 0 || !r->keybound || r->key.length == 0) return NO;
    return [[HushConfig shared] isEnabled:r->key];
}

- (NSArray<HushModuleSection *> *)hushSectionsForGroup:(NSString *)group {
    NSMutableArray *order = [NSMutableArray array];
    NSMutableDictionary *bySeg = [NSMutableDictionary dictionary];
    for (NSUInteger i = 0; i < sizeof(kHushRows) / sizeof(kHushRows[0]); i++) {
        const HushRowDef *r = &kHushRows[i];
        if (![r->group isEqualToString:group]) continue;
        NSString *seg = r->segment.length ? r->segment : @"通用";
        if (!bySeg[seg]) { bySeg[seg] = [NSMutableArray array]; [order addObject:seg]; }
        HushSwitchItem *it = [HushSwitchItem key:r->key title:r->title subtitle:r->subtitle icon:nil effect:0];
        it.rowType = r->type;
        it.keybound = r->keybound;
        [bySeg[seg] addObject:it];
    }
    NSMutableArray *sections = [NSMutableArray array];
    for (NSString *seg in order) {
        [sections addObject:[HushModuleSection title:seg icon:nil subtitle:nil items:bySeg[seg]]];
    }
    return sections;
}

- (NSString *)hushCountTextForGroup:(NSString *)group {
    NSInteger on = 0, total = 0;
    for (NSUInteger i = 0; i < sizeof(kHushRows) / sizeof(kHushRows[0]); i++) {
        const HushRowDef *r = &kHushRows[i];
        if (![r->group isEqualToString:group]) continue;
        if (r->type == 0 && r->keybound) { total++; if ([self hushRowOn:r]) on++; }
    }
    return [NSString stringWithFormat:@"已开 %ld/%ld", (long)on, (long)total];
}

- (void)buildModel {
    NSMutableArray<HushModuleEntry *> *entries = [NSMutableArray array];
    for (NSString *g in HushGroupOrder()) {
        HushModuleEntry *e = [[HushModuleEntry alloc] init];
        e.title = g;
        e.subtitle = HushGroupSubtitles()[g];
        e.footer = [self hushCountTextForGroup:g];
        e.sections = [self hushSectionsForGroup:g];
        NSMutableArray *flat = [NSMutableArray array];
        for (HushModuleSection *s in e.sections) [flat addObjectsFromArray:s.items];
        e.items = flat;
        [entries addObject:e];
    }
    self.modules = entries;
}

- (void)rebuildSearchIndex {
    NSMutableArray *idx = [NSMutableArray array];
    for (HushModuleEntry *e in self.modules) {
        for (HushSwitchItem *it in e.items) {
            [idx addObject:@{@"key": it.key ?: @"", @"title": it.title ?: @"",
                            @"subtitle": it.subtitle ?: @"", @"group": e.title ?: @""}];
        }
    }
    self.searchIndex = idx;
}

- (void)hushApplySearchQuery:(NSString *)query {
    if (query.length == 0) { self.searchResults = nil; [self.table reloadData]; return; }
    NSPredicate *p = [NSPredicate predicateWithFormat:@"title CONTAINS[cd] %@ OR subtitle CONTAINS[cd] %@ OR key CONTAINS[cd] %@",
                      query, query, query];
    self.searchResults = [self.searchIndex filteredArrayUsingPredicate:p];
    [self.table reloadData];
}

- (NSString *)hushSearchQuery {
    return self.searchCtl.searchBar.text ?: @"";
}

- (void)updateSearchResultsForSearchController:(UISearchController *)searchController {
    [self hushApplySearchQuery:searchController.searchBar.text];
}
- (void)hushUpdateSearchBarPlacement {}
- (void)hushGlassifySearchBar:(UISearchBar *)bar { (void)bar; }
- (UIView *)hushMakeTopSearchHeader { return nil; }

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    [self hushApplySearchQuery:searchText];
}
- (void)searchBarTextDidBeginEditing:(UISearchBar *)searchBar { (void)searchBar; }
- (void)searchBarTextDidEndEditing:(UISearchBar *)searchBar { (void)searchBar; }
- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar { (void)searchBar; }
- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar { (void)searchBar; }

- (void)openModule:(id)module {
    HushModuleEntry *e = (HushModuleEntry *)module;
    if (![e isKindOfClass:[HushModuleEntry class]]) return;
    HushModuleDetailController *vc = [[HushModuleDetailController alloc] initWithTitle:e.title
                                                                             sections:e.sections
                                                                               footer:e.footer];
    [self.navigationController pushViewController:vc animated:YES];
    [HushLogger log:@"[Panel] 打开子面板 %@", e.title];
}

- (void)showLog {
    // 日志页：本轮以只读文本页占位（不新增 hook）
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"运行日志"
                                                               message:@"日志查看入口（R2 占位）"
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

- (BOOL)searching {
    return self.searchCtl.isActive && self.searchCtl.searchBar.text.length > 0;
}

- (void)hushCloseModal {
    [HushFloatBall setPanelVisible:YES];
    UIViewController *presenter = self.presentingViewController ?: self.navigationController.presentingViewController;
    if (presenter) {
        [presenter dismissViewControllerAnimated:YES completion:nil];
    } else {
        [self dismissViewControllerAnimated:YES completion:nil];
    }
    [HushLogger log:@"[Panel] 关闭面板 presenter=%p", presenter];
}

- (void)viewWillAppear:(BOOL)animated { [super viewWillAppear:animated]; }
- (void)viewDidAppear:(BOOL)animated { [super viewDidAppear:animated]; }
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.table.frame = self.view.bounds;
}

#pragma mark - 开关切换（子面板内调用）

- (void)switchChanged:(UISwitch *)sw forKey:(NSString *)key to:(BOOL)on {
    if (on && HushKeyNeedsActivation(key) && ![HushLicense isActivated]) {
        [sw setOn:NO animated:YES];
        [HushLogger log:@"[Panel] %@ 需激活，已弹激活界面", key];
        return;
    }
    [[HushConfig shared] setEnabled:on forKey:key];
    if (on && HushKeyHasExclusivePeer(key)) {
        for (NSString *peer in HushExclusivePeerGroup()) {
            if (![peer isEqualToString:key])
                [[HushConfig shared] setEnabled:NO forKey:peer];
        }
    }
    [HushLogger log:@"[Panel] %@ -> %@", key, on ? @"ON" : @"OFF"];
    [self.table reloadData];
}

#pragma mark - UITableViewDataSource / Delegate

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    (void)tableView;
    return [self searching] ? 1 : (NSInteger)self.modules.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    (void)tableView;
    if ([self searching]) return (NSInteger)self.searchResults.count;
    return 1;  // 主面板每组仅一行入口
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    (void)tableView;
    if ([self searching]) return @"搜索结果";
    return ((HushModuleEntry *)self.modules[section]).title;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cid = @"HushGroupCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cid];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid];
    if ([self searching]) {
        NSDictionary *r = self.searchResults[indexPath.row];
        cell.textLabel.text = r[@"title"];
        cell.detailTextLabel.text = r[@"group"];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    HushModuleEntry *e = self.modules[indexPath.section];
    if (indexPath.row == 0) {
        cell.textLabel.text = e.title;
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", e.subtitle ?: @"", e.footer ?: @""];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    // 组内其他行不再出现在主面板（主面板每组仅一行入口）
    cell.textLabel.text = e.title;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if ([self searching]) {
        NSString *g = self.searchResults[indexPath.row][@"group"];
        for (HushModuleEntry *e in self.modules) {
            if ([e.title isEqualToString:g]) { [self openModule:e]; break; }
        }
        return;
    }
    HushModuleEntry *e = self.modules[indexPath.section];
    [self openModule:e];
}

- (NSString *)hushFooterText {
    return @"BluedHush 复刻版（课程作业）· 仅供学习";
}
- (CGFloat)hushFooterInsetForTable:(UITableView *)table { (void)table; return 16; }
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    (void)tableView; (void)section; return nil;
}
- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
    (void)tableView; (void)section; return nil;
}
- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    (void)tableView; (void)section; return 0.01;
}
- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    (void)tableView; (void)section; return 28;
}
- (void)hushFinishNavigateCell:(UITableViewCell *)cell style:(UITableViewCellStyle)style {
    (void)cell; (void)style;
}

@end