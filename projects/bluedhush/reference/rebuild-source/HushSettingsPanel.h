// HushSettingsPanel.h — 设置面板（反编译报告 §5）
// 分组表（UITableView，section = 模块，row = HushSwitchItem），cell 带 UISwitch；
// buildModel 在面板创建时一次性建好全部行；分组按标题字符串精确匹配。
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// 原插件导出函数：按模块标题拿该分组的行数组；标题不存在返回 nil。
extern NSArray *HushSettingsPanelSectionsForModule(NSString *moduleTitle);

@interface HushSettingsPanel : UIViewController <UITableViewDataSource, UITableViewDelegate,
                                                 UISearchResultsUpdating, UISearchBarDelegate>

@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray *modules;
@property (nonatomic, strong) UISearchController *searchCtl;
@property (nonatomic, strong) NSArray *searchIndex;
@property (nonatomic, strong) NSArray *searchResults;
@property (nonatomic, strong) UISearchBar *hushTopSearchBar;
@property (nonatomic) CGFloat hushFooterInsetX;
@property (nonatomic) BOOL pendingScrollTop;

+ (instancetype)sharedPanel;
+ (void)open;
+ (void)hushOpenAttempt:(NSInteger)attempt;

- (void)buildModel;
- (void)rebuildSearchIndex;
- (void)hushCloseModal;
- (void)hushActivationDidChange;
- (void)openModule:(id)module;
- (void)showLog;

// 面板层开关切换：激活门禁 + 互斥开一关四（反编译报告 §5.3）。
// 激活门禁与互斥在面板层，不在 HushConfig.setEnabled: 里。
- (void)switchChanged:(UISwitch *)sw forKey:(NSString *)key to:(BOOL)on;

@end

NS_ASSUME_NONNULL_END
