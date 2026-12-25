// BHSettingsKeys.h — 内部 key 常量（不对外导出）
#import <Foundation/Foundation.h>

#define BHKeyMsgRecall        @"BHSwitch_msg_recall"
#define BHKeyMsgLabel         @"BHSwitch_msg_label"
#define BHKeyNoSplash         @"BHSwitch_no_splash"
#define BHKeyNoNearbyAd       @"BHSwitch_no_nearby_ad"
#define BHKeyNoDatingBanner   @"BHSwitch_no_dating_banner"
#define BHKeyNoCarousel       @"BHSwitch_no_carousel"
#define BHKeyNoNearbyListAd   @"BHSwitch_no_nearby_list_ad"
#define BHKeyNoVisitorAd      @"BHSwitch_no_visitor_ad"
#define BHKeyCleanTabbar      @"BHSwitch_clean_tabbar"
#define BHKeyLocalSVIP        @"BHSwitch_local_svip"
#define BHKeyPrivilegeAll     @"BHSwitch_privilege_all"
#define BHKeyAlbumSave        @"BHSwitch_album_save"
#define BHKeyTouchTrail       @"BHSwitch_touch_trail"
#define BHKeyNoMineVip        @"BHSwitch_no_mine_vip"     // REV13 §1.1 F-1：我的页 VIP 蓝卡
#define BHKeyNoMineService    @"BHSwitch_no_mine_service" // REV13 §1.1 F-1：我的页服务 cell
#define BHKeyNoCallModule      @"BHSwitch_no_call_module"     // REV13 §1.6：身边通话模块
#define BHKeyNoSessionCallCard @"BHSwitch_no_session_call_card" // REV13 §1.6：聊天会话卡/SuperCall/M-5
#define BHKeyNoChatHeart       @"BHSwitch_no_chat_heart"      // REV13 §1.6：聊天窗口爱心
#define BHKeyNoOfficialAcct    @"BHSwitch_no_official_acct"
#define BHKeyNoSameCityAd      @"BHSwitch_no_samecity_ad"     // 076ALBUMCITY9：同城页去除（语义扩展）
#define BHKeyPrivacyAlbum      @"BHSwitch_privacy_album"      // 075CITYALBUM3：隐私相册解锁
#define BHKeySaveNoWatermark   @"BHSwitch_save_no_watermark"
#define BHKeyScreenshotOff     @"BHSwitch_screenshot_off"
#define BHKeyPhotoIndexFix     @"BHSwitch_photo_index_fix"   // 076ALBUMCITY9：相册点选索引对齐
#define BHKeyPhotoSwipeFix     @"BHSwitch_photo_swipe_fix"    // 076ALBUMCITY10：照片左右滑 / 浏览器全屏露动态图
#define BHKeyHiQuality         @"BHSwitch_hi_quality"       // 076ALBUMCITY11：照片/视频最高画质
#define BHKeyChatScreenshotOff   @"BHSwitch_chat_screenshot_off" // 076ALBUMCITY12：私聊禁截图/禁录像解禁
#define BHKeyLocalCache        @"BHSwitch_local_cache"        // 076ALBUMCITY12i：收到的媒体本地永久缓存
#define BHKeyVirtualLocation   @"BHSwitch_virtual_location"  // 076ALBUMCITY13：虚拟定位（应用层）
#define BHKeyFlexDebug         @"BHSwitch_flex_debug"         // REV22：FLEX 调试球（默认关，不进 BHAllKeys）
#define BHKeyFindTarget        @"BHSwitch_find_target"      // 076ALBUMCITY33：寻找目标入口（筛选球）
#define BHKeyReadReceipt       @"BHSwitch_read_receipt"      // 076ALBUMCITY31：悄悄查看（原版 switch_read_receipt）
#define BHKeySecretViewAll    @"BHSwitch_secret_view_all"  // 076ALBUMCITY31：悄悄看全部（原版 switch_secret_view_all）
#define BHKeyTrackPanel        @"BHSwitch_track_panel"      // 076ALBUMCITY116：追踪面板入口（点开面板，不作功能开关）
#define BHKeySpyDetect         @"BHSwitch_spy_detect"       // EXP127 你瞅啥？（原版 switch_spy_detect，默认关）
#define BHKeyStalk             @"BHSwitch_stalk"            // EXP127 瞅你咋滴！名单壳（原版 switch_stalk，默认关）
#define BHKeyShowAttr          @"BHSwitch_show_attr"        // EXP127 显示对方属性（原版 switch_spoof_lite，默认关）
#define BHKeyNearbyAlbum       @"BHSwitch_nearby_album"     // EXP127 身边列表显示相册（原版 switch_nearby_album，默认关）
#define BHKeyRevealPrivacy    @"BHSwitch_reveal_privacy"   // EXP285 破在线/位置保密(默认关)
#define BHKeyForceVerify      @"BHSwitch_force_verify"     // EXP286 头像本人认证强行通过(默认关)
#define BHKeyListAlbum        @"BHSwitch_list_album"       // EXP287 列表相册(上锁相册缓存填列表,默认关)
#define BHKeyFlashFree        @"BHSwitch_flash_free"    // EXP284 闪照次数解锁(默认关)
