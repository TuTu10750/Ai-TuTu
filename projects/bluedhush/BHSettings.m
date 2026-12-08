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
        BHKeyNoOfficialAcct                                            // REV16 §1.2

    ];
}

__attribute__((constructor))
static void BHRegisterSwitchDefaults(void) {
    NSMutableDictionary *defaults = [NSMutableDictionary dictionary];
    for (NSString *key in BHAllKeys()) {
        defaults[key] = @YES;
    }
    [[NSUserDefaults standardUserDefaults] registerDefaults:defaults];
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
