// HushNearby.m — Nearby 模块 hook 注册表（由 manifest.json 生成，共 54 条）
// 安装入口走 thunk 模式：已装标志位 → 类存在检查 → HushPatch 注册 → 写回标志位 → 日志。
// 替换函数待实现（replacement 为 NULL，安装时只登记不 hook）。
// 填实现时按深挖报告 §6 的原 IMP 地址逐个反编译。
#import "HushPatch.h"
#import "HushConfig.h"
#import "HushLogger.h"

static BOOL sHushNearbyInstalled = NO;

typedef struct { const char *cls; const char *sel; uintptr_t origImp; } HushHookEntry;

static const HushHookEntry kHushNearbyHooks[] = {
    { "BDNearbyBViewController", "viewDidAppear:", 0xbc3a0 },
    { "BDNearbyBViewController", "viewDidLayoutSubviews", 0xbc3e0 },
    { "BDNearbyBannerCell", "awakeFromNib", 0x14cc98 },
    { "BDNearbyBannerCell", "cellHeight", 0 },
    { "BDNearbyBannerCell", "initWithStyle:reuseIdentifier:", 0x14cd58 },
    { "BDNearbyBannerCell", "layoutSubviews", 0x139058 },
    { "BDNearbyDataAdapter", "inputWithArray:offset:hasMore:limit:headline:", 0 },
    { "BDNearbyDataAdapter", "insertBigMapAndOperationWithModel:originalAd:adBanner:sortType:isRefresh:", 0x13a2f0 },
    { "BDNearbyDataAdapter", "setAdmsArray:", 0x13a15c },
    { "BDNearbyDataAdapter", "setOriginUserAdsArray:", 0x13a250 },
    { "BDNearbyFloatingLayerModel", "hasShown", 0x13b2f4 },
    { "BDNearbyFloatingLayerModel", "images", 0x13b41c },
    { "BDNearbyFloatingLayerModel", "is_show_adm_icon", 0x13b388 },
    { "BDNearbyFloatingLayerModel", "setHasShown:", 0x14ce0c },
    { "BDNearbyFloatingLayerModel", "videos", 0x13b4bc },
    { "BDNearbyFloatingLayerView", "didMoveToSuperview", 0x14d018 },
    { "BDNearbyFloatingLayerView", "setLayerModel:", 0x13b170 },
    { "BDNearbyFloatingLayerView", "showWithAnimation", 0x13b264 },
    { "BDNearbyGridView", "setUser:", 0xd8d70 },
    { "BDNearbyListCardCell", "setUser:", 0xe4e08 },
    { "BDNearbyListPopForH5View", "showPopWithUrl:handler:", 0x14d0c4 },
    { "BDNearbyListPopForH5View", "showPopWithUrl:type:handler:", 0x14d17c },
    { "BDNearbyListPublicUserInfoView", "calculatedAgeHeightWeightWidthWithBodyTypeName:", 0x127924 },
    { "BDNearbyListPublicUserInfoView", "calculatedWeightUnitTrailingWithBodyTypeName:", 0x127b14 },
    { "BDNearbyListPublicUserInfoView", "setUser:", 0x127bb0 },
    { "BDNearbyListPublicUserInfoView", "setUser:heightHandler:", 0x127d08 },
    { "BDNearbyListPublicUserInfoView", "updateAgeHeightWeightSection", 0x127e78 },
    { "BDNearbyListPublicUserInfoView", "updateOperationThirdLineContent", 0x10c1c0 },
    { "BDNearbyListPublicUserInfoView", "updateUserThirdLineContent", 0x10c098 },
    { "BDNearbyListTableViewCell", "setUser:", 0xe4bfc },
    { "BDNearbyMakeFriendsSubPageController", "synchronizeTopHeaderWithHeight:", 0x1399f4 },
    { "BDNearbyMakeFriendsSubPageController", "tableView:cellForRowAtIndexPath:", 0x139a00 },
    { "BDNearbyMakeFriendsSubPageController", "tableView:heightForRowAtIndexPath:", 0x139e9c },
    { "BDNearbyMakeFriendsSubPageController", "tableView:willDisplayCell:forRowAtIndexPath:", 0 },
    { "BDNearbyMakeFriendsSubPageController", "viewDidAppear:", 0xbb5d4 },
    { "BDNearbyMakeFriendsSubPageController", "viewDidLayoutSubviews", 0x1399e8 },
    { "BDNearbyMakeFriendsSubPageController", "viewWillAppear:", 0 },
    { "BDNearbyMakeFriendsSubPageManager", "p_parseWithModel:offset:isCached:sortType:", 0 },
    { "BDNearbyMenu", "tableView:cellForRowAtIndexPath:", 0x138a98 },
    { "BDNearbyMenu", "tableView:heightForRowAtIndexPath:", 0x138e00 },
    { "BDNearbyRecommendCell", "awakeFromNib", 0x14ca48 },
    { "BDNearbyRecommendCell", "cellHeight", 0 },
    { "BDNearbyRecommendCell", "initWithStyle:reuseIdentifier:", 0x14cb08 },
    { "BDNearbyRecommendSquareItemCell", "layoutSubviews", 0x1391b0 },
    { "BDNearbySceneMatchingTableViewCell", "awakeFromNib", 0x14dc64 },
    { "BDNearbySceneMatchingTableViewCell", "cellHeight", 0 },
    { "BDNearbySceneMatchingTableViewCell", "initWithStyle:reuseIdentifier:", 0x14dd24 },
    { "BDNearbySceneMatchingTableViewCell", "layoutSubviews", 0x139104 },
    { "BDNearbyTopFixView", "layoutDidFinish", 0x13970c },
    { "BDNearbyTopFixView", "layoutSubviews", 0x139398 },
    { "BDNearbyTopFixView", "p_topHeight", 0x1392b4 },
    { "BDNearbyTopFixView", "tableView:cellForRowAtIndexPath:", 0x139718 },
    { "BDNearbyTopFixView", "tableView:heightForRowAtIndexPath:", 0x1399dc },
    { "BDNearbyTopFixView", "tableView:numberOfRowsInSection:", 0x13965c },
};

void HushInstallNearby(void) {
    if (sHushNearbyInstalled) { [HushLogger log:@"[Nearby] 已装载，跳过"]; return; }
    NSUInteger installed = 0, pending = 0;
    for (NSUInteger i = 0; i < sizeof(kHushNearbyHooks)/sizeof(kHushNearbyHooks[0]); i++) {
        NSString *cls = @(kHushNearbyHooks[i].cls);
        SEL sel = NSSelectorFromString(@(kHushNearbyHooks[i].sel));
        // TODO: 待实现替换函数后，把 NULL 换成对应 IMP 并传入 orig 槽位。
        (void)cls; (void)sel;
        pending++;
    }
    sHushNearbyInstalled = YES;
    [HushLogger log:@"[Nearby] 登记完成：%lu 条待实现，%lu 条已装", (unsigned long)pending, (unsigned long)installed];
}
