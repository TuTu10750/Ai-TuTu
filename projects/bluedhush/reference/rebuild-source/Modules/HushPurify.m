// HushPurify.m — Purify 模块 hook 注册表（由 manifest.json 生成，共 260 条）
// 安装入口走 thunk 模式：已装标志位 → 类存在检查 → HushPatch 注册 → 写回标志位 → 日志。
// 替换函数待实现（replacement 为 NULL，安装时只登记不 hook）。
// 表第三字段为原版 dylib 内 replacement 函数地址（P3 安装器表 repl 列），不是 orig IMP；
// orig 由安装时 MSHookMessageEx 经 origOut 回填。
#import "HushPatch.h"
#import <objc/message.h>
#import <objc/runtime.h>
#import <string.h>
#import "HushConfig.h"
#import "HushKeys.h"
#import "HushLogger.h"

static BOOL sHushPurifyInstalled = NO;


// ===== 054-IMPL2：4 条 CLOSED SVGA hook（响应链 helper + replacement + orig 指针）=====
// #97 门控 purify_svg_ad；#119/#120/#121 门控 purify_chat_emoji（原版实际消费关系，SVGA §2）
static id (*orig_BDMineSVGAFloatView_initWithFrame_)(id, SEL, CGRect);
static void (*orig_BDSVGAAnimationView_playWithResource_bundle_completion_)(id, SEL, id, id, id);
static void (*orig_BDSVGAAnimationView_playWithURLString_completion_)(id, SEL, id, id);
static void (*orig_BDSVGAAnimationView_startAnimation)(id, SEL);

@interface NSObject (HushPurifyNextResponder)
- (id)nextResponder;
@end

// 复刻原版 helper 0x14e884：从 nextResponder 起逐级走，object_getClass + class_getName + strncmp
// 比对 BDMessageViewController(23) / PrivateChatViewController(25)，命中 YES，走完链 NO。
static BOOL HushPurifySVGAChainHasChatViewController(id self) {
    id responder = [self nextResponder];
    while (responder) {
        Class cls = object_getClass(responder);
        const char *name = cls ? class_getName(cls) : NULL;
        if (name && (strncmp(name, "BDMessageViewController", 23) == 0 ||
                     strncmp(name, "PrivateChatViewController", 25) == 0)) {
            return YES;
        }
        responder = [responder nextResponder];
    }
    return NO;
}

static id HushRepl_BDMineSVGAFloatView_initWithFrame_(id self, SEL _cmd, CGRect frame) {
    [HushLogger log:@"[Purify] 入口 BDMineSVGAFloatView initWithFrame:"];
    if ([[HushConfig shared] isEnabled:HushKeyPurifySVGAd]) {
        [HushLogger log:@"[Purify] 已拦截 BDmineSVGAFloatView initWithFrame:"];
        return nil;
    }
    if (!orig_BDMineSVGAFloatView_initWithFrame_) { [HushLogger log:@"[Purify] orig 未回填，跳过 initWithFrame:"]; return nil; }
    return orig_BDMineSVGAFloatView_initWithFrame_(self, _cmd, frame);
}

static void HushRepl_BDSVGAAnimationView_playWithResource_bundle_completion_(id self, SEL _cmd, id resource, id bundle, id completion) {
    [HushLogger log:@"[Purify] 入口 BDSVGAAnimationView playWithResource:bundle:completion:"];
    BOOL enabled = [[HushConfig shared] isEnabled:HushKeyPurifyChatEmoji];
    if (enabled && HushPurifySVGAChainHasChatViewController(self)) {
        [HushLogger log:@"[Purify] 已拦截 playWithResource:bundle:completion:"];
        return;
    }
    if (!orig_BDSVGAAnimationView_playWithResource_bundle_completion_) { [HushLogger log:@"[Purify] orig 未回填，跳过 playWithResource:"]; return; }
    orig_BDSVGAAnimationView_playWithResource_bundle_completion_(self, _cmd, resource, bundle, completion);
}

static void HushRepl_BDSVGAAnimationView_playWithURLString_completion_(id self, SEL _cmd, id urlString, id completion) {
    [HushLogger log:@"[Purify] 入口 BDSVGAAnimationView playWithURLString:completion:"];
    BOOL enabled = [[HushConfig shared] isEnabled:HushKeyPurifyChatEmoji];
    if (enabled && HushPurifySVGAChainHasChatViewController(self)) {
        [HushLogger log:@"[Purify] 已拦截 playWithURLString:completion:"];
        return;
    }
    if (!orig_BDSVGAAnimationView_playWithURLString_completion_) { [HushLogger log:@"[Purify] orig 未回填，跳过 playWithURLString:"]; return; }
    orig_BDSVGAAnimationView_playWithURLString_completion_(self, _cmd, urlString, completion);
}

static void HushRepl_BDSVGAAnimationView_startAnimation(id self, SEL _cmd) {
    [HushLogger log:@"[Purify] 入口 BDSVGAAnimationView startAnimation"];
    BOOL enabled = [[HushConfig shared] isEnabled:HushKeyPurifyChatEmoji];
    if (enabled && HushPurifySVGAChainHasChatViewController(self)) {
        SEL stopSel = NSSelectorFromString(@"stopAnimation");
        if ([self respondsToSelector:stopSel]) {
            [HushLogger log:@"[Purify] 已拦截 startAnimation（调 stopAnimation）"];
            ((void (*)(id, SEL))objc_msgSend)(self, stopSel);
            return;
        }
        // 不响应 stopAnimation：按原版回落到 orig
    }
    if (!orig_BDSVGAAnimationView_startAnimation) { [HushLogger log:@"[Purify] orig 未回填，跳过 startAnimation"]; return; }
    orig_BDSVGAAnimationView_startAnimation(self, _cmd);
}
typedef struct { const char *cls; const char *sel; uintptr_t origImp; } HushHookEntry;

// ===== 054-IMPL1：7 条 CLOSED splash hook（replacement 实现 + orig 指针）=====
// 门控 key：purify_splash_ad（HushKeyPurifySplashAd，注册默认值 0）；开关开=过滤，开=走 OFF 原样调 orig。
static BOOL (*orig_AppDelegateModel_isNeedShowSplashAd)(id, SEL);
static id   (*orig_BDADXBaseSplashAdManager_assembleSplashContainerView_needRemoveHandler_)(id, SEL, id, id);
static void (*orig_BDGDTSplashAdManager_showGDTSplash)(id, SEL);
static void (*orig_BDKSSplashAdManager_showKSSplash)(id, SEL);
static void (*orig_BDPangleSplashAdManager_showPangleSplash)(id, SEL);
static void (*orig_BDADX_Blued_Splash_Image_ViewController_presentBluedSplashImageViewController)(id, SEL);
static void (*orig_BDSplashImageAdViewController_presentInViewController_)(id, SEL, id);

static BOOL HushRepl_AppDelegateModel_isNeedShowSplashAd(id self, SEL _cmd) {
    [HushLogger log:@"[Purify] 入口 AppDelegateModel isNeedShowSplashAd"];
    if ([[HushConfig shared] isEnabled:HushKeyPurifySplashAd]) {
        [HushLogger log:@"[Purify] 已过滤 isNeedShowSplashAd（返回 NO 抑制开屏）"];
        return NO;
    }
    if (!orig_AppDelegateModel_isNeedShowSplashAd) return NO;
    return orig_AppDelegateModel_isNeedShowSplashAd(self, _cmd);
}

static id HushRepl_BDADXBaseSplashAdManager_assembleSplashContainerView_needRemoveHandler_(id self, SEL _cmd, id container, id needRemoveHandler) {
    [HushLogger log:@"[Purify] 入口 BDADXBaseSplashAdManager assembleSplashContainerView:needRemoveHandler:"];
    if ([[HushConfig shared] isEnabled:HushKeyPurifySplashAd]) {
        [HushLogger log:@"[Purify] 已过滤 assembleSplashContainerView（返回 nil）"];
        return nil;
    }
    if (!orig_BDADXBaseSplashAdManager_assembleSplashContainerView_needRemoveHandler_) return nil;
    return orig_BDADXBaseSplashAdManager_assembleSplashContainerView_needRemoveHandler_(self, _cmd, container, needRemoveHandler);
}

static void HushRepl_BDGDTSplashAdManager_showGDTSplash(id self, SEL _cmd) {
    [HushLogger log:@"[Purify] 入口 BDGDTSplashAdManager showGDTSplash"];
    if ([[HushConfig shared] isEnabled:HushKeyPurifySplashAd]) {
        [HushLogger log:@"[Purify] 已过滤 showGDTSplash"];
        return;
    }
    if (orig_BDGDTSplashAdManager_showGDTSplash) orig_BDGDTSplashAdManager_showGDTSplash(self, _cmd);
}

static void HushRepl_BDKSSplashAdManager_showKSSplash(id self, SEL _cmd) {
    [HushLogger log:@"[Purify] 入口 BDKSSplashAdManager showKSSplash"];
    if ([[HushConfig shared] isEnabled:HushKeyPurifySplashAd]) {
        [HushLogger log:@"[Purify] 已过滤 showKSSplash"];
        return;
    }
    if (orig_BDKSSplashAdManager_showKSSplash) orig_BDKSSplashAdManager_showKSSplash(self, _cmd);
}

static void HushRepl_BDPangleSplashAdManager_showPangleSplash(id self, SEL _cmd) {
    [HushLogger log:@"[Purify] 入口 BDPangleSplashAdManager showPangleSplash"];
    if ([[HushConfig shared] isEnabled:HushKeyPurifySplashAd]) {
        [HushLogger log:@"[Purify] 已过滤 showPangleSplash"];
        return;
    }
    if (orig_BDPangleSplashAdManager_showPangleSplash) orig_BDPangleSplashAdManager_showPangleSplash(self, _cmd);
}

static void HushRepl_BDADX_Blued_Splash_Image_ViewController_presentBluedSplashImageViewController(id self, SEL _cmd) {
    [HushLogger log:@"[Purify] 入口 BDADX_Blued_Splash_Image_ViewController presentBluedSplashImageViewController"];
    if ([[HushConfig shared] isEnabled:HushKeyPurifySplashAd]) {
        [HushLogger log:@"[Purify] 已过滤 presentBluedSplashImageViewController（不 present）"];
        return;
    }
    if (orig_BDADX_Blued_Splash_Image_ViewController_presentBluedSplashImageViewController) orig_BDADX_Blued_Splash_Image_ViewController_presentBluedSplashImageViewController(self, _cmd);
}

static void HushRepl_BDSplashImageAdViewController_presentInViewController_(id self, SEL _cmd, id viewController) {
    [HushLogger log:@"[Purify] 入口 BDSplashImageAdViewController presentInViewController:"];
    if ([[HushConfig shared] isEnabled:HushKeyPurifySplashAd]) {
        [HushLogger log:@"[Purify] 已过滤 presentInViewController:（不 present）"];
        return;
    }
    if (orig_BDSplashImageAdViewController_presentInViewController_) orig_BDSplashImageAdViewController_presentInViewController_(self, _cmd, viewController);
}

static const HushHookEntry kHushPurifyHooks[] = {
    { "ABUNativeAdsManager", "loadAdData", 0x13f6d4 },
    { "ABUNativeAdsManager", "loadAdDataWithCount:", 0x13f7b8 },
    { "AppDelegate", "application:didFinishLaunchingWithOptions:", 0x791f4 },
    { "AppDelegateModel", "getSplashAdForColdLaunch", 0x13786c },
    { "AppDelegateModel", "isNeedShowSplashAd", 0x1364e4 }, // orig slot 0x298d18, inst 0x133f7c
    { "AppDelegateModel", "p_getSplashAdvertisementForColdLaunch", 0x1378f4 },
    { "AppDelegateModel", "removeAllSplashAdViews:", 0x13797c },
    { "AppDelegateModel", "showSplashAd:", 0x13637c },
    { "AppDelegateModel", "updateMessagesUnreadCount:showWeakBadge:roomType:", 0x13da4c },
    { "AppGlobalVariable", "legal_comply", 0x10bea8 },
    { "AppGlobalVariable", "legal_comply_album", 0x10bef0 },
    { "BDADXBaseSplashAdManager", "assembleSplashContainerView:needRemoveHandler:", 0x13749c }, // orig slot 0x298d38, inst 0x13401c
    { "BDADX_Blued_Splash_Image_ViewController", "presentBluedSplashImageViewController", 0x137a18 }, // orig slot 0x298d70, inst 0x134140
    { "BDADX_Blued_Splash_Image_ViewController", "removeBluedSplashImageViewController", 0x137b58 },
    { "BDADX_Blued_Splash_Video_ViewController", "viewDidLoad", 0x137b64 },
    { "BDAnimatedImageView", "setImage:", 0x14d39c },
    { "BDAudioServiceCollectionViewCell", "awakeFromNib", 0x13c4b0 },
    { "BDAudioServiceCollectionViewCell", "layoutSubviews", 0x13c4dc },
    { "BDAvatarAnnotationView", "setImage:", 0xd876c },
    { "BDAvatarAnnotationView", "setMapFriendUid:", 0xd85dc },
    { "BDAvatarLocationModel", "is_hide_distance", 0x117ac8 },
    { "BDAvatarSurroundingRequest", "requestArgument", 0xd7ce8 },
    { "BDAvatarSurroundingRequest", "use_pay_map", 0xd7bf0 },
    { "BDBluedSplashAdHotLimitView", "layoutSubviews", 0x138888 },
    { "BDBottomTabLiveRequest", "requestUrl", 0x13e93c },
    { "BDBurnAfterReadManager", "exchangeCount", 0x770a8 },
    { "BDCanOpenSuperCallRequest", "requestUrl", 0x141334 },
    { "BDColdLaunchLoadingView", "shouldShowColdLaunchLoadingForIdentifier:", 0x138920 },
    { "BDDataCollectManager", "sharedInstance", 0x13fc74 },
    { "BDDirectCallingStateView", "countdown", 0x13e2f4 },
    { "BDEmotionChatCell", "prepareForReuse", 0x14d2f0 },
    { "BDEmotionChatCell", "setupData", 0x14d244 },
    { "BDGDTSplashAdManager", "showGDTSplash", 0x1375c0 }, // orig slot 0x298d40, inst 0x134044
    { "BDGlobalBannerView", "showNsnofyView", 0x13b08c },
    { "BDGlobalConfig", "ban_applestore_review", 0x10bdd0 },
    { "BDGlobalConfig", "is_open_pic_ban_save", 0x11bd50 },
    { "BDGlobalConfig", "is_vip", 0x118554 },
    { "BDGlobalConfig", "legal_comply", 0x10be18 },
    { "BDGlobalConfig", "legal_comply_album", 0x10be60 },
    { "BDGlobalConfig", "private_chat_auth_limit", 0x77014 },
    { "BDGlobalConfig", "vip_expire_days", 0x118648 },
    { "BDGlobalConfig", "vip_status", 0x1184d0 },
    { "BDGlobalConfig", "vip_type", 0x118448 },
    { "BDHealthServiceCollectionCell", "layoutSubviews", 0x13c268 },
    { "BDHomeDynamicAlbumModel", "is_hide_distance", 0x117b24 },
    { "BDHomeDynamicController", "fromSourse", 0xd8078 },
    { "BDHomePageAlbumCell", "applyPrivacyAlbumStatus:", 0x1197e8 },
    { "BDHomePageAlbumCell", "awakeFromNib", 0x119b2c },
    { "BDHomePageAlbumCell", "blurImage:withRadius:", 0x119714 },
    { "BDHomePageAlbumCell", "configurePrivacyAlbumStatus:isSelf:", 0x119984 },
    { "BDHomePageAlbumCell", "setUserAlbum:isSelf:", 0x119ca8 },
    { "BDHomePageBlockController", "p_changeBlockStatus:", 0x11c548 },
    { "BDHomePageBlockController", "reloadDataForChangeRelationship", 0x11c750 },
    { "BDHomePageBlockController", "setBlockTip:", 0x11c65c },
    { "BDHomePageBlockController", "updateWithUserInfo:", 0x11c7e0 },
    { "BDHomePageBlockController", "viewDidAppear:", 0x11c870 },
    { "BDHomePageBlockController", "viewDidLayoutSubviews", 0x11c928 },
    { "BDHomePageHeaderView", "layoutSubviews", 0x17ac14 },
    { "BDHomePageHeaderView", "setInfoTagView:", 0x11abec },
    { "BDHomePageHeaderView", "setProtectLockState:", 0x11a924 },
    { "BDHomePageHeaderView", "setUserInfo:", 0x11aac4 },
    { "BDHomePageHeaderView", "updatePrivateAlbum", 0x11a9e0 },
    { "BDHomePageHeaderView", "updateWithUserInfo:isCacheData:", 0x11ab58 },
    { "BDHomePhotoModel", "audit_status", 0x11ac80 },
    { "BDHomePhotoModel", "setAudit_status:", 0x11ad14 },
    { "BDHomeViewController", "fromSourse", 0xd7fe0 },
    { "BDHomeViewController", "isUnlockPrivateAlbum", 0x11a68c },
    { "BDHomeViewController", "p_presentFollowSomeoneSecretlyVCWithType:", 0x14e538 },
    { "BDHomeViewController", "p_scheduleFollowSomeoneSecretlyVC", 0x14e4a8 },
    { "BDHomeViewController", "p_updatePrivatePhoto", 0x11a7ac },
    { "BDHomeViewController", "setIsUnlockPrivateAlbum:", 0x11a720 },
    { "BDHomeViewController", "viewDidAppear:", 0x117700 },
    { "BDHomeViewController", "viewDidDisappear:", 0xbb3fc },
    { "BDHomeViewController", "viewWillAppear:", 0xbb45c },
    { "BDIndexPageCoversManager", "p_showBluedImageSplash:currentWinAdModel:isColdLaunch:finished:", 0x138108 },
    { "BDIndexPageCoversManager", "p_showBluedVideoSplash:currentWinAdModel:isColdLaunch:finished:", 0x138260 },
    { "BDIndexPageCoversManager", "p_showFloatingLayerAds:image:finished:", 0x14cf2c },
    { "BDIndexPageCoversManager", "p_showGDTSplash:isColdLaunch:finished:", 0x138638 },
    { "BDIndexPageCoversManager", "p_showKSSplash:isColdLaunch:finished:", 0x1384f8 },
    { "BDIndexPageCoversManager", "p_showPangleSplash:isColdLaunch:finished:", 0x1383b8 },
    { "BDIndexPageCoversManager", "showCoverWithType:currentShowAdModel:currentWinAdModel:extroInfo:isColdLaunch:finished:", 0x137d34 },
    { "BDIndexPageCoversManager", "showFloatingLayerAfterNearbyPageShown", 0x14ce98 },
    { "BDIndexPageCoversManager", "showSplashAd:currentWinAdModel:isColdLaunch:finished:", 0x137398 },
    { "BDIndexPageCoversManager", "showSplashAd_Adx:currentWinAdModel:isColdLaunch:finished:", 0x137e58 },
    { "BDIndexPageCoversManager", "showSplashAd_Normal:isColdLaunch:finished:", 0x137fbc },
    { "BDKSSplashAdManager", "showKSSplash", 0x1376a4 }, // orig slot 0x298d48, inst 0x13406c
    { "BDLivePullLiveRequest", "requestUrl", 0x13ea20 },
    { "BDLiveServiceCollectionCell", "awakeFromNib", 0x13c528 },
    { "BDMenHealthCareCenterCollectionViewCell", "layoutSubviews", 0x140200 },
    { "BDMessageRecentSendPhotoModel", "isPorn", 0x14d754 },
    { "BDMessageRecentSendPhotoModel", "vertifyStatus", 0x76d18 },
    { "BDMessageSafetyTipView", "getSafetyTipViewHeight", 0x13b69c },
    { "BDMessageSafetyTipView", "initWithFrame:info:", 0x13b55c },
    { "BDMineBannerCell", "layoutSubviews", 0x13fd54 },
    { "BDMineBannerTwoImageCollectionViewCell", "layoutSubviews", 0x13fee4 },
    { "BDMineHeaderView2", "layoutSubviews", 0x140758 },
    { "BDMineSVGAFloatView", "initWithFrame:", 0x13c6a4 }, // orig slot 0x298fd0, inst 0x134eb4
    { "BDMineServiceCollectionCell", "layoutSubviews", 0x140074 },
    { "BDMineViewController2", "collectionView:cellForItemAtIndexPath:", 0x140f6c },
    { "BDMineViewController2", "collectionView:numberOfItemsInSection:", 0x140dd8 },
    { "BDMineVipOperateView", "layoutSubviews", 0x1404c4 },
    { "BDMineWalletCollectionCell", "layoutSubviews", 0x14038c },
    { "BDMsgSafetyTipView", "getSafetyTipViewHeight", 0x13b730 },
    { "BDMsgSessionDeletedTipView", "showIfNeed", 0 },
    { "BDNetworkAgent", "sessionTaskForRequest:error:", 0xbb65c },
    { "BDNewNavigationTitleViewTagView", "layoutSubviews", 0x13b87c },
    { "BDNewNavigationTitleViewTagView", "updatetext:", 0x1428c4 },
    { "BDNewNavigationTitleViewTagView", "updatetext:colors:", 0x142920 },
    { "BDNormalCallingStateView", "countdown", 0x13e388 },
    { "BDOtherServiceCollectionCell", "awakeFromNib", 0x13c38c },
    { "BDPangleSplashAdManager", "showPangleSplash", 0x137788 }, // orig slot 0x298d50, inst 0x134094
    { "BDPhotoBrowserDynamic", "is_hide_distance", 0x117b80 },
    { "BDPhotoBrowserPrivacyAlbumCell", "setupPhotoData:", 0x11b920 },
    { "BDPrivacyAlbumCell", "showMaskViewOrNot:", 0x11a294 },
    { "BDPrivateChatSetingController", "heartSwitchClick:", 0x14e2e8 },
    { "BDPrivateChatSetingController", "viewDidAppear:", 0x14e1fc },
    { "BDProgressHUD", "showWithStatus:", 0 },
    { "BDSMeiIDManager", "getShumeiDeviceId", 0x154afc },
    { "BDSVGAAnimationView", "playWithResource:bundle:completion:", 0x14d594 }, // orig slot 0x299530, inst 0x14c060
    { "BDSVGAAnimationView", "playWithURLString:completion:", 0x14d684 }, // orig slot 0x299538, inst 0x14c080
    { "BDSVGAAnimationView", "startAnimation", 0x14d4b0 }, // orig slot 0x299528, inst 0x14c040
    { "BDSecurityView", "secure_updateSecure:", 0x11c014 },
    { "BDSecurityView", "setup", 0x11c0a0 },
    { "BDSessionCallRequest", "requestUrl", 0x14116c },
    { "BDSessionListHeader", "setCallListView:", 0x13bf6c },
    { "BDSessionListHeader1", "layoutSubviews", 0x14d91c },
    { "BDSessionListHeader1", "p_baseHeaderHeight", 0x14da5c },
    { "BDSessionListHeader1", "p_callListHeaderHeightWithTip:", 0x13bec4 },
    { "BDSessionListHeader1", "p_callNewGuestHeaderHeightWithTip:", 0x14d9b4 },
    { "BDSessionListHeader1", "p_updateHeaderHeight", 0x14daf0 },
    { "BDSessionListHeader1", "setCallListView:", 0x13bdd0 },
    { "BDSettingShadowRequest", "uploadShadowLocation:longitude:latitude:isOpen:shadowId:success:failed:", 0xbad34 },
    { "BDSettingViewController", "tableView:cellForRowAtIndexPath:", 0x142404 },
    { "BDSettingViewController", "tableView:heightForRowAtIndexPath:", 0x14266c },
    { "BDSettingViewController", "viewDidAppear:", 0x161aa0 },
    { "BDSettingViewController", "viewDidDisappear:", 0x16203c },
    { "BDSettingViewController", "viewDidLoad", 0x141418 },
    { "BDSettingViewController", "viewWillAppear:", 0x161a74 },
    { "BDSplashImageAdViewController", "presentInViewController:", 0x137bec }, // orig slot 0x298d88, inst 0x1341ac
    { "BDSplashImageAdViewController", "viewDidLoad", 0x138778 },
    { "BDSplashVideoAdViewController", "viewDidLoad", 0x138800 },
    { "BDSuperCallCardCell", "layoutSubviews", 0x13e608 },
    { "BDSuperCallingCardConfigView", "collectionView:numberOfItemsInSection:", 0x13e4b4 },
    { "BDSuperCallingCardFriendView", "layoutSubviews", 0x13e570 },
    { "BDSuperCallingCardTopView", "layoutSubviews", 0x13e41c },
    { "BDTabBarConfig", "animationImages_dark", 0x13d1f8 },
    { "BDTabBarConfig", "animationImages_light", 0x13d1ac },
    { "BDTabBarConfig", "normalImages", 0x13d160 },
    { "BDTabBarConfig", "selectedImages", 0x13d244 },
    { "BDTabBarConfig", "titles", 0x13d114 },
    { "BDTabBarItem", "layoutSubviews", 0 },
    { "BDTabSwitchView", "scrollToTabAtIndex:animated:", 0x13eb04 },
    { "BDVideoFileManager", "deleteAllVideos", 0x5a2e4 },
    { "BDVideoFileManager", "deleteVideoPath:", 0x5a3bc },
    { "BDVisitBottomView", "initWithFrame:", 0x13aed4 },
    { "BELicenseHelper", "checkLicenseResult:", 0x11cb78 },
    { "BLYSDKManager", "startWithAppInfo:delegate:", 0x159848 },
    { "BUNativeAdsManager", "loadAdData", 0x13f8b4 },
    { "BUNativeAdsManager", "loadAdDataWithCount:", 0x13f998 },
    { "BUNativeExpressAdManager", "loadAdData", 0x13fa94 },
    { "BUNativeExpressAdManager", "loadAdDataWithCount:", 0x13fb78 },
    { "BaseModel", "is_hide_distance", 0x116e04 },
    { "BaseModel", "is_hide_last_operate", 0x116e60 },
    { "BluedFileCache", "clearAllCache", 0x5a20c },
    { "BluedFileCache", "deleteFlashListFromFile", 0x5a134 },
    { "BluedTabBar", "p_showFindBubble", 0x13d290 },
    { "BluedTabBar", "releaseAllAtItemIndex:", 0x13d8c0 },
    { "BluedTabBar", "releaseForKey:atItemIndex:", 0x13d85c },
    { "BluedTabBar", "requestLiveTabItemConfig", 0x13d90c },
    { "BluedTabBar", "retainForKey:atItemIndex:", 0x13d7f8 },
    { "BluedTabBar", "setBadgeValue:atItemIndex:", 0x13d29c },
    { "BluedTabBar", "setCustomImage:atItemIndex:", 0x13d734 },
    { "BluedTabBar", "setEntryBadgeText:atItemIndex:", 0x13d3e0 },
    { "BluedTabBar", "setFocusBadgeValue:tItemIndex:", 0x13d4e8 },
    { "BluedTabBar", "setWaringHidden:atItemIndex:", 0x13d5f0 },
    { "BluedTabBar", "updateTabBarLiveItemWithConfig:", 0x13d9a0 },
    { "CSJNativeAdsManager", "loadAdDataWithCount:", 0x13ec38 },
    { "CSJNativeAdsManager", "loadAdDataWithCount:invokeByPublisher:", 0x13ed34 },
    { "CSJNativeExpressAdManager", "loadAdData", 0x13ee38 },
    { "CSJNativeExpressAdManager", "loadAdDataWithCount:", 0x13ef1c },
    { "CSJNativeExpressAdManager", "loadAdDataWithCount:invokeByPublisher:", 0x13f018 },
    { "CSJSplashAd", "loadAdData", 0x13f11c },
    { "ChatKeyBoardModel", "showGiftView", 0x152790 },
    { "DynamicRepostModel", "is_hide_distance", 0x117bdc },
    { "GJPHPickerController", "p_updateAlbumSelected:", 0 },
    { "GMNativeAdsManager", "loadAdDataWithCount:", 0x13f200 },
    { "GMNativeAdsManager", "loadAdDataWithMediaSlotConfigIDs:sign:", 0x13f2fc },
    { "GMNativeExpressAdManager", "loadAdDataWithCount:", 0x13f3f8 },
    { "GMSplashAd", "loadAdData", 0x13f4f4 },
    { "GMSplashAd", "loadAdDataWithMediaSlotConfigIDs:sign:", 0x13f5d8 },
    { "GXWatchdog", "checkConnectOrHeart", 0x53424 },
    { "GtkDbStore", "cleanExpireData", 0x59f68 },
    { "GtkDbStore", "cleanExpireDataInPaylodMsg:", 0x5a040 },
    { "HPGrowingTextView", "becomeFirstResponder", 0xa0418 },
    { "HomeDataProvider", "fromSourse", 0xd802c },
    { "LiveVideoAnchor", "is_hide_distance", 0x117c38 },
    { "LivingUserCardUser", "is_hide_distance", 0x117c94 },
    { "LoginData", "device_safe", 0x153fa0 },
    { "LoginData", "vbadge", 0x1189f8 },
    { "MKUserLocation", "coordinate", 0xb9d20 },
    { "NSFileManager", "fileExistsAtPath:", 0x15a310 },
    { "NSFileManager", "fileExistsAtPath:isDirectory:", 0x15a3e8 },
    { "NSFileManager", "isExecutableFileAtPath:", 0x15a540 },
    { "NSFileManager", "isReadableFileAtPath:", 0x15a4d0 },
    { "NSJSONSerialization", "JSONObjectWithData:options:error:", 0x11d854 },
    { "NSMutableURLRequest", "setURL:", 0x136578 },
    { "NSURLCache", "removeAllCachedResponses", 0x5a62c },
    { "NSURLCache", "removeCachedResponsesSinceDate:", 0x5a664 },
    { "NSURLSession", "dataTaskWithRequest:completionHandler:", 0x136f88 },
    { "NetworkWatchdog", "checkConnectOrHeart", 0x53458 },
    { "NewKeyBoard", "p_configBtnStatus:", 0x11cb20 },
    { "NewKeyBoard", "p_showKeyboardStateRecentPhoto", 0x53a48 },
    { "NewKeyBoard", "setGiftButton:", 0x1526b4 },
    { "NewKeyBoard", "sinaFaceBoardPressed:", 0x11cb4c },
    { "NewKeyBoardPhotoView", "actionDes:", 0x5387c },
    { "NewKeyBoardPhotoView", "p_systemPhotoVertify:", 0x76e78 },
    { "NewKeyBoardPhotoView", "p_vertifyItem", 0x76dd8 },
    { "NewKeyBoardPhotoView", "resetLoadData", 0x53850 },
    { "PrivateChatViewController", "p_ifShowMatchEmojiView", 0x14c848 },
    { "PrivateChatViewController", "tableView:cellForRowAtIndexPath:", 0x14c754 },
    { "SDWebImageManager", "loadImageWithURL:options:context:progress:completed:", 0xd88c0 },
    { "SDWebImageManager", "loadImageWithURL:options:progress:completed:", 0xd8a08 },
    { "SVProgressHUD", "showErrorWithStatus:", 0x11d38c },
    { "SVProgressHUD", "showImage:status:", 0x11d710 },
    { "SVProgressHUD", "showInfoWithStatus:", 0x11d134 },
    { "SVProgressHUD", "showNetwork02WithStatus:", 0x11d5e4 },
    { "SVProgressHUD", "showNetworkWithStatus:", 0x11d4b8 },
    { "SVProgressHUD", "showSuccessWithStatus:", 0x11d260 },
    { "SVProgressHUD", "showWithStatus:", 0 },
    { "SceneDelegate", "scene:willConnectToSession:options:", 0x7917c },
    { "SceneDelegate", "sceneDidBecomeActive:", 0x791b8 },
    { "SearchUsersData", "distance", 0x116f4c },
    { "SearchUsersData", "is_hide_distance", 0x116ea8 },
    { "SearchUsersData", "is_hide_last_operate", 0x116f04 },
    { "SearchUsersData", "last_operate", 0x117040 },
    { "TXVodLicenseCheckManager", "checkValid:", 0x11cc7c },
    { "TXVodLicenseCheckManager", "checkValidForPlayerMonet", 0x11cd24 },
    { "UICollectionViewCell", "layoutSubviews", 0 },
    { "UITabBarController", "setViewControllers:animated:", 0x13c7c4 },
    { "UITableView", "layoutSubviews", 0x117528 },
    { "UITableView", "setDataSource:", 0 },
    { "UITableView", "setDelegate:", 0 },
    { "UITableViewCell", "contentView", 0x56458 },
    { "UITableViewCell", "layoutSubviews", 0 },
    { "UIViewController", "addChildViewController:", 0xbca08 },
    { "UIViewController", "presentViewController:animated:completion:", 0xbc884 },
    { "UIViewController", "viewDidAppear:", 0 },
    { "UIWindow", "makeKeyAndVisible", 0 },
    { "UserAlbum", "audit_status", 0x119fb8 },
    { "UserAlbum", "isBlank", 0x11a0dc },
    { "UserAlbum", "setAudit_status:", 0x11a04c },
    { "UserAvatar", "audit_status", 0x11a170 },
    { "UserAvatar", "setAudit_status:", 0x11a204 },
    { "UserSetting", "is_global_view_secretly", 0x1171c0 },
    { "UserSetting", "is_prohibit_chat_screenshot", 0x11c354 },
    { "UserSetting", "is_traceless_access", 0x11711c },
    { "UserSettingModel", "is_traceless_access", 0x117484 },
    { "ZOAUHandler", "loginPre:type:apiKey:RL:", 0x157d84 },
    { "ZOAUHandler", "loginPre:type:apiKey:RL:ifDebug:", 0x157b0c },
    { "ZOAUHandler", "loginPre:ua:type:apiKey:RL:ifDebug:ifGM:", 0x157810 },
};

// 单条安装：区分 首次OK / OK(已装载) / SKIP，installed 只计首次成功
static void HushPurifyInstallOne(NSString *cls, SEL sel, IMP repl, IMP *orig,
                                 NSUInteger *installed, NSUInteger *skipped, NSUInteger *already) {
    BOOL pre = [HushPatch isHookedClass:cls selector:sel classMethod:NO];
    BOOL ok = [HushPatch hookClass:cls selector:sel replacement:repl original:orig];
    if (!ok) { (*skipped)++; }
    else if (pre) { (*already)++; }
    else { (*installed)++; }
}

void HushInstallPurify(void) {
    if (sHushPurifyInstalled) { [HushLogger log:@"[Purify] 已装载，跳过"]; return; }
    NSUInteger installed = 0, skipped = 0;

    // 7 条 CLOSED splash hook 接线（054-IMPL1）；SKIP 各计 skipped、不中断其余；OK(已装载) 不计入 installed
    NSUInteger already = 0;
    HushPurifyInstallOne(@"AppDelegateModel", @selector(isNeedShowSplashAd), (IMP)HushRepl_AppDelegateModel_isNeedShowSplashAd, (IMP *)&orig_AppDelegateModel_isNeedShowSplashAd, &installed, &skipped, &already);
    HushPurifyInstallOne(@"BDADXBaseSplashAdManager", @selector(assembleSplashContainerView:needRemoveHandler:), (IMP)HushRepl_BDADXBaseSplashAdManager_assembleSplashContainerView_needRemoveHandler_, (IMP *)&orig_BDADXBaseSplashAdManager_assembleSplashContainerView_needRemoveHandler_, &installed, &skipped, &already);
    HushPurifyInstallOne(@"BDGDTSplashAdManager", @selector(showGDTSplash), (IMP)HushRepl_BDGDTSplashAdManager_showGDTSplash, (IMP *)&orig_BDGDTSplashAdManager_showGDTSplash, &installed, &skipped, &already);
    HushPurifyInstallOne(@"BDKSSplashAdManager", @selector(showKSSplash), (IMP)HushRepl_BDKSSplashAdManager_showKSSplash, (IMP *)&orig_BDKSSplashAdManager_showKSSplash, &installed, &skipped, &already);
    HushPurifyInstallOne(@"BDPangleSplashAdManager", @selector(showPangleSplash), (IMP)HushRepl_BDPangleSplashAdManager_showPangleSplash, (IMP *)&orig_BDPangleSplashAdManager_showPangleSplash, &installed, &skipped, &already);
    HushPurifyInstallOne(@"BDADX_Blued_Splash_Image_ViewController", @selector(presentBluedSplashImageViewController), (IMP)HushRepl_BDADX_Blued_Splash_Image_ViewController_presentBluedSplashImageViewController, (IMP *)&orig_BDADX_Blued_Splash_Image_ViewController_presentBluedSplashImageViewController, &installed, &skipped, &already);
    HushPurifyInstallOne(@"BDSplashImageAdViewController", @selector(presentInViewController:), (IMP)HushRepl_BDSplashImageAdViewController_presentInViewController_, (IMP *)&orig_BDSplashImageAdViewController_presentInViewController_, &installed, &skipped, &already);
    // 4 条 CLOSED SVGA hook（054-IMPL2）
    HushPurifyInstallOne(@"BDMineSVGAFloatView", @selector(initWithFrame:), (IMP)HushRepl_BDMineSVGAFloatView_initWithFrame_, (IMP *)&orig_BDMineSVGAFloatView_initWithFrame_, &installed, &skipped, &already);
    HushPurifyInstallOne(@"BDSVGAAnimationView", @selector(playWithResource:bundle:completion:), (IMP)HushRepl_BDSVGAAnimationView_playWithResource_bundle_completion_, (IMP *)&orig_BDSVGAAnimationView_playWithResource_bundle_completion_, &installed, &skipped, &already);
    HushPurifyInstallOne(@"BDSVGAAnimationView", @selector(playWithURLString:completion:), (IMP)HushRepl_BDSVGAAnimationView_playWithURLString_completion_, (IMP *)&orig_BDSVGAAnimationView_playWithURLString_completion_, &installed, &skipped, &already);
    HushPurifyInstallOne(@"BDSVGAAnimationView", @selector(startAnimation), (IMP)HushRepl_BDSVGAAnimationView_startAnimation, (IMP *)&orig_BDSVGAAnimationView_startAnimation, &installed, &skipped, &already);

    // 其余 249 条继续计数 pending（7 条 splash + 4 条 SVGA 已在上方接线）
    NSArray<NSString *> *implKeys = @[
        @"AppDelegateModel|isNeedShowSplashAd",
        @"BDADXBaseSplashAdManager|assembleSplashContainerView:needRemoveHandler:",
        @"BDGDTSplashAdManager|showGDTSplash",
        @"BDKSSplashAdManager|showKSSplash",
        @"BDPangleSplashAdManager|showPangleSplash",
        @"BDADX_Blued_Splash_Image_ViewController|presentBluedSplashImageViewController",
        @"BDSplashImageAdViewController|presentInViewController:",
        @"BDMineSVGAFloatView|initWithFrame:",
        @"BDSVGAAnimationView|playWithResource:bundle:completion:",
        @"BDSVGAAnimationView|playWithURLString:completion:",
        @"BDSVGAAnimationView|startAnimation",
    ];
    NSUInteger pending = 0;
    for (NSUInteger i = 0; i < sizeof(kHushPurifyHooks)/sizeof(kHushPurifyHooks[0]); i++) {
        NSString *cls = @(kHushPurifyHooks[i].cls);
        NSString *selStr = @(kHushPurifyHooks[i].sel);
        NSString *k = [NSString stringWithFormat:@"%@|%@", cls, selStr];
        if ([implKeys containsObject:k]) continue;
        pending++;
    }
    sHushPurifyInstalled = YES;
    [HushLogger log:@"[Purify] 登记完成：%lu 条待实现，%lu 条已装，%lu 条跳过，%lu 条已装载", (unsigned long)pending, (unsigned long)installed, (unsigned long)skipped, (unsigned long)already];
}
