// BHSettings.m — 12 个功能开关 + 1 个轨迹开关的存储实现
#import "BHSettings.h"
#import "BHSettingsKeys.h"

static NSString *const kBHPrefix = @"BHSwitch_";

static NSArray<NSString *> *BHAllKeys(void) {
    return @[
        BHKeyMsgRecall, BHKeyMsgLabel,
        BHKeyNoSplash, BHKeyNoNearbyAd, BHKeyNoDatingBanner, BHKeyNoCarousel,
        BHKeyNoNearbyListAd, BHKeyNoVisitorAd, BHKeyCleanTabbar,
        BHKeyLocalSVIP, BHKeyPrivilegeAll, BHKeyAlbumSave,
        BHKeyTouchTrail,
        BHKeyNoMineVip, BHKeyNoMineService,
        BHKeyNoCallModule, BHKeyNoSessionCallCard, BHKeyNoChatHeart,   // REV13 §1.6
        BHKeyNoOfficialAcct,                                           // REV16 §1.2
        BHKeyNoSameCityAd, BHKeyPrivacyAlbum, BHKeySaveNoWatermark, BHKeyScreenshotOff, BHKeyPhotoIndexFix, BHKeyPhotoSwipeFix, BHKeyHiQuality, BHKeyChatScreenshotOff, BHKeyLocalCache, BHKeyVirtualLocation, @"BHSwitch_182_delegate_sniff", @"BHSwitch_184_tag_tight", @"BHSwitch_185_row_uniform", @"BHSwitch_186_inline_attr", @"BHSwitch_189_declared_reserve",       // 075CITYALBUM1 / 076ALBUMCITY10

    ];
}

__attribute__((constructor))
static void BHRegisterSwitchDefaults(void) {
    NSMutableDictionary *defaults = [NSMutableDictionary dictionary];
    for (NSString *key in BHAllKeys()) {
        defaults[key] = @YES;
    }
    [[NSUserDefaults standardUserDefaults] registerDefaults:defaults];

    // REV22：FLEX 调试开关单独注册为 @NO。BHAllKeys() 里每一个 key 都是 @YES，
    // 且 BHSwitchEnabled 在取不到值时返回 YES；所以这个 key 绝不能进 BHAllKeys()。
    [[NSUserDefaults standardUserDefaults] registerDefaults:@{ BHKeyFlexDebug: @NO }];

    // 076ALBUMCITY31：悄悄看两个开关照原版默认关（原版 defaults_pairs 32/33 均为 0）
    [[NSUserDefaults standardUserDefaults] registerDefaults:@{
        BHKeyReadReceipt: @NO,
        BHKeySecretViewAll: @NO,
        BHKeyFindTarget: @NO,
        BHKeyTrackPanel: @NO,   // 076ALBUMCITY116
        BHKeySpyDetect: @NO, BHKeyStalk: @NO, BHKeyShowAttr: @NO, BHKeyNearbyAlbum: @NO,   // EXP127 原版默认全关
        BHKeyFlashFree: @NO,
        BHKeyRevealPrivacy: @NO,
        BHKeyForceVerify: @NO,
        BHKeyListAlbum: @NO,
        @"BHSwitch_167_album_dual": @NO,
        @"BHSwitch_attr_right": @NO,   // EXP232 属性位置: 关=左上(保留), 开=右侧约束(试验)
        @"BHSwitch_attr_left": @NO,    // EXP232 显式左上(默认)   // EXP178 双源默认关（原版列表相册=photowall+上锁徽章），面板可开 A/B
    }];

    // EXP178 一次性迁移：旧版双源默认开且面板可能已落盘 YES，registerDefaults 压不过落盘值；
    // 首次启动置关一次，之后面板手动开/关照常持久化，不再干预。
    if (![[NSUserDefaults standardUserDefaults] boolForKey:@"BH178DualDefaultOffApplied"]) {
        [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"BHSwitch_167_album_dual"];
        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"BH178DualDefaultOffApplied"];
    }

    // REV22 §1④：启动时强制关掉 FLEX 的网络监听（防止历史设置把它打开）
    [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"flex_networkObserverEnabled"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

BOOL BHSwitchEnabled(NSString *key) {
    if (key.length == 0 || ![key hasPrefix:kBHPrefix]) {
        return YES;
    }
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    id value = [defaults objectForKey:key];
    if (value == nil) {
        return YES;
    }
    return [defaults boolForKey:key];
}

void BHSetSwitch(NSString *key, BOOL on) {
    if (key.length == 0 || ![key hasPrefix:kBHPrefix]) {
        return;
    }
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setBool:on forKey:key];
    [defaults synchronize];
}
