//
//  BHCityAlbum.m — 同城去广 + 隐私相册（build 075CITYALBUM1）
//
//  同城去广（门控 BHSwitch_no_samecity_ad，默认开）：
//    BDNearbyDynamicPageViewController 同城页
//      collectCityAdsFromExtra:  服务器 extra 里的城市广告收集 → 门控开时不收集
//      flushPendingCityAds       把收集到的广告插进列表 → 门控开时不插
//      insertExtraDynamic        插入商务/推广 feed → 门控开时不插
//      tableView:willDisplayCell:forRowAtIndexPath: 兜底：ADX 广告 cell 直接 hidden
//    数据层不插广告 → 列表高度自然回收，不是只藏视图留白。
//
//  隐私相册（门控 BHSwitch_privacy_album，默认开）：
//    BDPersonPrivacyAlbumCollectView
//      updatePrivateAlbumWithUid:photos:hasMore:islock:isAccessOpen:picNums:
//      强制 islock=0、isAccessOpen=1；日志记 uid 尾号 + islock 原值/改后值。
//
#import "BHCityAlbum.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <UIKit/UIKit.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

static NSString *CANorm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static void CAInstall(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHCityAlbum] install %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = CANorm(enc), *ne = CANorm([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHCityAlbum] install %@ expected=%@ actual=%@ sim_match=0 installed=0 (STOP)", label, expect,
              enc ? @(enc) : @"(null)");
        return;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHCityAlbum] install %@ expected=%@ actual=%s sim_match=1 installed=1 orig=%p", label, expect, enc, (void *)cur);
}

#pragma mark - 同城去广

static void (*gOrigCollect)(id, SEL, id) = NULL;
static unsigned long gCA_collect = 0;

static void ca_collectCityAds(id self, SEL _cmd, id extra) {
    if (BHSwitchEnabled(BHKeyNoSameCityAd)) {
        gCA_collect++;
        if (gCA_collect <= 10) {
            BHLog(@"[BHCityAlbum] cityad tag=075CITYALBUM1 collect dropped n=%lu cls=%@", gCA_collect, NSStringFromClass([self class]));
        }
        return;
    }
    if (gOrigCollect) gOrigCollect(self, _cmd, extra);
}

static void (*gOrigFlush)(id, SEL) = NULL;
static unsigned long gCA_flush = 0;

static void ca_flushPendingCityAds(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyNoSameCityAd)) {
        gCA_flush++;
        if (gCA_flush <= 10) {
            BHLog(@"[BHCityAlbum] cityad tag=075CITYALBUM1 flush skipped n=%lu", gCA_flush);
        }
        return;
    }
    if (gOrigFlush) gOrigFlush(self, _cmd);
}

static void (*gOrigInsertExtra)(id, SEL) = NULL;
static unsigned long gCA_extra = 0;

static void ca_insertExtraDynamic(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyNoSameCityAd)) {
        gCA_extra++;
        if (gCA_extra <= 10) {
            BHLog(@"[BHCityAlbum] cityad tag=075CITYALBUM1 extra dropped n=%lu", gCA_extra);
        }
        return;
    }
    if (gOrigInsertExtra) gOrigInsertExtra(self, _cmd);
}

static void (*gOrigWillDisplay)(id, SEL, UITableView *, UITableViewCell *, NSIndexPath *) = NULL;
static unsigned long gCA_hide = 0;

static void ca_willDisplayCell(id self, SEL _cmd, UITableView *tv, UITableViewCell *cell, NSIndexPath *ip) {
    if (gOrigWillDisplay) gOrigWillDisplay(self, _cmd, tv, cell, ip);
    if (!BHSwitchEnabled(BHKeyNoSameCityAd)) return;
    if (!cell) return;
    NSString *cn = NSStringFromClass([cell class]);
    if ([cn containsString:@"ADX"]) {
        if (!cell.hidden) {
            cell.hidden = YES;
            gCA_hide++;
            if (gCA_hide <= 10) {
                BHLog(@"[BHCityAlbum] cityad tag=075CITYALBUM1 hide cell=%@ n=%lu", cn, gCA_hide);
            }
        }
    }
}

#pragma mark - 隐私相册

static void (*gOrigAlbum)(id, SEL, id, id, BOOL, int, int, int) = NULL;
static unsigned long gCA_album = 0;

static void ca_updatePrivateAlbum(id self, SEL _cmd, id uid, id photos, BOOL hasMore, int islock, int isAccessOpen, int picNums) {
    if (!BHSwitchEnabled(BHKeyPrivacyAlbum)) {
        if (gOrigAlbum) gOrigAlbum(self, _cmd, uid, photos, hasMore, islock, isAccessOpen, picNums);
        return;
    }
    NSString *us = nil;
    if ([uid isKindOfClass:[NSString class]]) us = (NSString *)uid;
    else if (uid) us = [uid description];
    NSString *tail = @"?";
    if (us.length > 4) tail = [us substringFromIndex:us.length - 4];
    else if (us.length > 0) tail = us;
    gCA_album++;
    if (gCA_album <= 20 || (gCA_album % 60) == 0) {
        BHLog(@"[BHCityAlbum] album tag=075CITYALBUM1 n=%lu uid=***%@ islock=%d->0 isAccessOpen=%d->1 picNums=%d",
              gCA_album, tail, islock, isAccessOpen, picNums);
    }
    if (gOrigAlbum) gOrigAlbum(self, _cmd, uid, photos, hasMore, 0, 1, picNums);
}

#pragma mark - 安装

void BHCityAlbumInstall(void) {
    BHLog(@"[BHCityAlbum] install begin build=075CITYALBUM1 cityKey=%@ albumKey=%@",
          BHKeyNoSameCityAd, BHKeyPrivacyAlbum);
    Class dpv = NSClassFromString(@"BDNearbyDynamicPageViewController");
    CAInstall(dpv, @"collectCityAdsFromExtra:", @"v@:@", (IMP)ca_collectCityAds, (IMP *)&gOrigCollect, @"city.collectCityAdsFromExtra");
    CAInstall(dpv, @"flushPendingCityAds", @"v@:", (IMP)ca_flushPendingCityAds, (IMP *)&gOrigFlush, @"city.flushPendingCityAds");
    CAInstall(dpv, @"insertExtraDynamic", @"v@:", (IMP)ca_insertExtraDynamic, (IMP *)&gOrigInsertExtra, @"city.insertExtraDynamic");
    CAInstall(dpv, @"tableView:willDisplayCell:forRowAtIndexPath:", @"v@:@@@", (IMP)ca_willDisplayCell, (IMP *)&gOrigWillDisplay, @"city.willDisplayCell");
    Class album = NSClassFromString(@"BDPersonPrivacyAlbumCollectView");
    CAInstall(album, @"updatePrivateAlbumWithUid:photos:hasMore:islock:isAccessOpen:picNums:", @"v@:@@Biii",
              (IMP)ca_updatePrivateAlbum, (IMP *)&gOrigAlbum, @"album.updatePrivateAlbum");
    BHLog(@"[BHCityAlbum] install end tag=075CITYALBUM1");
}
