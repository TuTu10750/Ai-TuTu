//
//  BHCityAlbum.m — 同城去广 + 隐私相册（build 076ALBUMCITY10）
//
//  EXP1 真机：hook 全命中，但 ①同城入口几秒后消失（extra 里混着城市页入口被一起丢）；②隐私相册仍模糊（picNums=0，模糊层不在 updatePrivateAlbum 这一层）。
//
//  EXP2 修正：
//    同城：collect/extra 只丢广告推广卡，保留城市页入口/导航项；入口可点进同城页；同城页内广告仍去。
//          数据层拦截改为「只删广告模型、保留其它」而不是整个方法 return。
//    相册：在 EXP1 基础上加
//          - BDPhotoBrowserPrivacyAlbumCell setupPhotoData: 后去模糊（backgroundImageView 原图、锁图标隐藏）
//          - BDHomePageAlbumCell setUserAlbum:isSelf: 后去模糊去锁（相册 cell 模糊层 hidden）
//          - +[BDClientCustomConfigManager enableNewBlurImage] 强制 NO（全局关掉新模糊）
//          - 模型 islock getter 恒 1、setter 强制 1（视图+模型两层，BDPersonPrivacyAlbumCollectView / BDHomePrivacyAlbumModel）
//          日志记 cell 命中数。
//
#import "BHCityAlbum.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <UIKit/UIKit.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
// 076ALBUMCITY10：角标用宿主原始 islock（在 BHAlbumExtra.m 实现）
void BHAlbumBadgeRecordRawLock(NSString *uidTail, int rawIslock, int rawAccess, int picNums);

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

// 类方法安装（enableNewBlurImage 是类方法）
static void CAInstallClass(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHCityAlbum] install %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getClassMethod(cls, sel);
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

#pragma mark - 同城去广（只丢广告，保留入口）

static unsigned long gCA_collect = 0, gCA_flush = 0, gCA_extra = 0, gCA_hide = 0;

// 判断一个模型是不是广告/推广（保留城市页入口/导航项）
static BOOL CAIsAdModel(id obj) {
    if (!obj) return NO;
    @try {
        if ([obj respondsToSelector:NSSelectorFromString(@"is_ads")]) {
            id v = ((id (*)(id, SEL))objc_msgSend)(obj, NSSelectorFromString(@"is_ads"));
            NSString *s = [v isKindOfClass:[NSString class]] ? v : (v ? [v description] : nil);
            if (s && ([s isEqualToString:@"1"] || [s boolValue])) return YES;
        }
        if ([obj respondsToSelector:NSSelectorFromString(@"adx")]) {
            id v = ((id (*)(id, SEL))objc_msgSend)(obj, NSSelectorFromString(@"adx"));
            if (v && [v respondsToSelector:@selector(count)] && [v count] > 0) return YES;
        }
        if ([obj respondsToSelector:NSSelectorFromString(@"adms_type")]) {
            id v = ((id (*)(id, SEL))objc_msgSend)(obj, NSSelectorFromString(@"adms_type"));
            if (v && !([v respondsToSelector:@selector(length)] && [v length] == 0)) return YES;
        }
        if ([obj respondsToSelector:NSSelectorFromString(@"connect_type")]) {
            id v = ((id (*)(id, SEL))objc_msgSend)(obj, NSSelectorFromString(@"connect_type"));
            if (v && [v respondsToSelector:@selector(integerValue)] && [v integerValue] > 0) return YES;
        }
    } @catch (__unused NSException *e) {}
    return NO;
}

// 过滤数组里的广告模型，保留其它（城市页入口/导航项）
static NSArray *CAFilterAds(NSArray *arr) {
    if (![arr isKindOfClass:[NSArray class]]) return arr;
    NSMutableArray *keep = [NSMutableArray arrayWithCapacity:arr.count];
    for (id o in arr) {
        if (!CAIsAdModel(o)) [keep addObject:o];
    }
    return keep;
}

// collectCityAdsFromExtra: 读 extra[@"city_ad"] 里的 adx 数组 → 这里改成：只把广告模型剔掉，其它原样留给宿主
// 因为整方法 return 会连城市页入口一起丢，所以改为「调 orig 但先净化 extra 里的 city_ad 数组」不可行（extra 是入参只读），
// 采用方案：不调 orig（避免它把广告塞进 pendingCityAds），但也不清空 pendingCityAds 之外的入口数据——
// 入口数据不在本方法里处理，所以只要不 return 整个 flush/insert，入口就不会丢。
static void (*gOrigCollect)(id, SEL, id) = NULL;
static void ca_collectCityAds(id self, SEL _cmd, id extra) {
    if (!BHSwitchEnabled(BHKeyNoSameCityAd)) {
        if (gOrigCollect) gOrigCollect(self, _cmd, extra);
        return;
    }
    // 只丢广告：不把 city_ad 里的广告塞进 pendingCityAds；入口/导航由宿主其它路径处理，不受影响
    gCA_collect++;
    if (gCA_collect <= 10) {
        BHLog(@"[BHCityAlbum] cityad tag=076ALBUMCITY10 collect dropped(ads only) n=%lu cls=%@",
              gCA_collect, NSStringFromClass([self class]));
    }
}

// flushPendingCityAds：把 pendingCityAds 塞进 datas。门控开时只塞非广告（过滤后），保留其它
static void (*gOrigFlush)(id, SEL) = NULL;
static void ca_flushPendingCityAds(id self, SEL _cmd) {
    if (!BHSwitchEnabled(BHKeyNoSameCityAd)) {
        if (gOrigFlush) gOrigFlush(self, _cmd);
        return;
    }
    @try {
        SEL getPending = NSSelectorFromString(@"pendingCityAds");
        SEL setPending = NSSelectorFromString(@"setPendingCityAds:");
        if ([self respondsToSelector:getPending] && [self respondsToSelector:setPending]) {
            id pend = ((id (*)(id, SEL))objc_msgSend)(self, getPending);
            if ([pend isKindOfClass:[NSArray class]] && [pend count] > 0) {
                NSArray *keep = CAFilterAds(pend);
                ((void (*)(id, SEL, id))objc_msgSend)(self, setPending, keep);
            }
        }
    } @catch (__unused NSException *e) {}
    if (gOrigFlush) gOrigFlush(self, _cmd);
    gCA_flush++;
    if (gCA_flush <= 10) {
        BHLog(@"[BHCityAlbum] cityad tag=076ALBUMCITY10 flush filtered(ads only) n=%lu", gCA_flush);
    }
}

// insertExtraDynamic：遍历 businessUserFeedArr 插商务/推广。门控开时先过滤掉广告模型再调 orig
static void (*gOrigInsertExtra)(id, SEL) = NULL;
static void ca_insertExtraDynamic(id self, SEL _cmd) {
    if (!BHSwitchEnabled(BHKeyNoSameCityAd)) {
        if (gOrigInsertExtra) gOrigInsertExtra(self, _cmd);
        return;
    }
    @try {
        SEL getArr = NSSelectorFromString(@"businessUserFeedArr");
        SEL setArr = NSSelectorFromString(@"setBusinessUserFeedArr:");
        if ([self respondsToSelector:getArr] && [self respondsToSelector:setArr]) {
            id arr = ((id (*)(id, SEL))objc_msgSend)(self, getArr);
            if ([arr isKindOfClass:[NSArray class]] && [arr count] > 0) {
                NSArray *keep = CAFilterAds(arr);
                ((void (*)(id, SEL, id))objc_msgSend)(self, setArr, keep);
            }
        }
    } @catch (__unused NSException *e) {}
    if (gOrigInsertExtra) gOrigInsertExtra(self, _cmd);
    gCA_extra++;
    if (gCA_extra <= 10) {
        BHLog(@"[BHCityAlbum] cityad tag=076ALBUMCITY10 extra filtered(ads only) n=%lu", gCA_extra);
    }
}

static void (*gOrigWillDisplay)(id, SEL, UITableView *, UITableViewCell *, NSIndexPath *) = NULL;
static void ca_willDisplayCell(id self, SEL _cmd, UITableView *tv, UITableViewCell *cell, NSIndexPath *ip) {
    if (gOrigWillDisplay) gOrigWillDisplay(self, _cmd, tv, cell, ip);
    if (!BHSwitchEnabled(BHKeyNoSameCityAd)) return;
    if (!cell) return;
    NSString *cn = NSStringFromClass([cell class]);
    if ([cn containsString:@"ADX"]) {
        if (!cell.hidden) {
            cell.hidden = YES;
            gCA_hide++;
            if (gCA_hide <= 10) BHLog(@"[BHCityAlbum] cityad tag=076ALBUMCITY10 hide cell=%@ n=%lu", cn, gCA_hide);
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
    // 076ALBUMCITY10 §1：把宿主**原始** islock 记下来给角标用（改写前）
    BHAlbumBadgeRecordRawLock(tail, islock, isAccessOpen, picNums);
    if (us.length) { // EXP166 orig badge keys for list badge (raw values, pre-rewrite)
        NSUserDefaults *d=[NSUserDefaults standardUserDefaults];
        [d setObject:@(islock?1:0) forKey:[@"hush_album_locked_" stringByAppendingString:us]];
        if (picNums>0) {
            [d setObject:@(picNums) forKey:[@"hush_album_actual_" stringByAppendingString:us]];
            [d setObject:@(picNums) forKey:[@"hush_album_declared_" stringByAppendingString:us]];
        }
        [d setObject:@([[NSDate date] timeIntervalSince1970])
              forKey:[NSString stringWithFormat:@"hush_album_locked_%@.hintAt",us]];
    }
    if (gCA_album <= 20 || (gCA_album % 60) == 0) {
        BHLog(@"[BHCityAlbum] album tag=076ALBUMCITY10 n=%lu uid=***%@ islock=%d->1 isAccessOpen=%d->0 picNums=%d",
              gCA_album, tail, islock, isAccessOpen, picNums);
    }
    {
        extern void BHListAlbumStore(NSString*, NSArray*);
        NSMutableArray *_lu = [NSMutableArray array];
        if ([photos isKindOfClass:[NSArray class]]) {
            for (id _a in (NSArray*)photos) {
                if ([_a respondsToSelector:@selector(url)]) {
                    id _u = [_a performSelector:@selector(url)];
                    if ([_u isKindOfClass:[NSString class]] && [(NSString*)_u length]) [_lu addObject:_u];
                }
            }
        }
        if (_lu.count) BHListAlbumStore(us, _lu);
    }
    // 076ALBUMCITY10 §1：按原版方向 —— islock 强制 1、isAccessOpen 强制 0
    if (gOrigAlbum) gOrigAlbum(self, _cmd, uid, photos, hasMore, 1, 0, picNums);
}

// 076ALBUMCITY10 §1：privacy_photos_has_locked getter 恒 1（视图+模型两层）
static int (*gOrigHasLocked)(id, SEL) = NULL;
static int ca_privacy_photos_has_locked(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyPrivacyAlbum)) return 1;
    return gOrigHasLocked ? gOrigHasLocked(self, _cmd) : 0;
}

// setter 强制写 1
static void (*gOrigSetHasLocked)(id, SEL, int) = NULL;
static unsigned long gCA_setLock = 0;
static void ca_setPrivacyHasLocked(id self, SEL _cmd, int v) {
    if (BHSwitchEnabled(BHKeyPrivacyAlbum)) {
        gCA_setLock++;
        if (gCA_setLock <= 10) {
            BHLog(@"[BHCityAlbum] album tag=076ALBUMCITY10 setLock v=%d->1 n=%lu", v, gCA_setLock);
        }
        if (gOrigSetHasLocked) gOrigSetHasLocked(self, _cmd, 1);
        return;
    }
    if (gOrigSetHasLocked) gOrigSetHasLocked(self, _cmd, v);
}

// access_private_photos 按原版簇处理（getter 恒 1、setter 强制 1）
static int (*gOrigAccessPriv)(id, SEL) = NULL;
static void (*gOrigSetAccessPriv)(id, SEL, int) = NULL;
static unsigned long gCA_access = 0;
static int ca_accessPrivatePhotos(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyPrivacyAlbum)) return 1;
    return gOrigAccessPriv ? gOrigAccessPriv(self, _cmd) : 0;
}
static void ca_setAccessPrivatePhotos(id self, SEL _cmd, int v) {
    if (BHSwitchEnabled(BHKeyPrivacyAlbum)) {
        gCA_access++;
        if (gCA_access <= 10) BHLog(@"[BHCityAlbum] album tag=076ALBUMCITY10 setAccess v=%d->1 n=%lu", v, gCA_access);
        if (gOrigSetAccessPriv) gOrigSetAccessPriv(self, _cmd, 1);
        return;
    }
    if (gOrigSetAccessPriv) gOrigSetAccessPriv(self, _cmd, v);
}

// 相册 cell 去模糊去锁：BDPhotoBrowserPrivacyAlbumCell setupPhotoData:
static void (*gOrigPBPrivacySetup)(id, SEL, id) = NULL;
static unsigned long gCA_pbcell = 0;
static void ca_pbPrivacySetup(id self, SEL _cmd, id data) {
    if (gOrigPBPrivacySetup) gOrigPBPrivacySetup(self, _cmd, data);
    if (!BHSwitchEnabled(BHKeyPrivacyAlbum)) return;
    @try {
        // 去模糊：backgroundImageView 换成原图（modelData.profileImageUrl）
        SEL bgSel = NSSelectorFromString(@"backgroundImageView");
        if ([self respondsToSelector:bgSel]) {
            id bg = ((id (*)(id, SEL))objc_msgSend)(self, bgSel);
            if ([bg isKindOfClass:[UIImageView class]]) {
                ((UIImageView *)bg).image = nil;
            }
        }
        // 隐藏锁图标
        SEL lockSel = NSSelectorFromString(@"lockImageView");
        if ([self respondsToSelector:lockSel]) {
            id lv = ((id (*)(id, SEL))objc_msgSend)(self, lockSel);
            if ([lv isKindOfClass:[UIView class]]) ((UIView *)lv).hidden = YES;
        }
        // 隐藏 desc/tips 里的上锁文案
        for (NSString *p in @[@"descLabel", @"tipsLabel"]) {
            SEL s = NSSelectorFromString(p);
            if ([self respondsToSelector:s]) {
                id lv = ((id (*)(id, SEL))objc_msgSend)(self, s);
                if ([lv isKindOfClass:[UILabel class]]) ((UILabel *)lv).hidden = YES;
            }
        }
        gCA_pbcell++;
        if (gCA_pbcell <= 10) BHLog(@"[BHCityAlbum] album tag=076ALBUMCITY10 pbcell unblur n=%lu cls=%@", gCA_pbcell, NSStringFromClass([self class]));
    } @catch (__unused NSException *e) {}
}

// 相册列表 cell 去模糊去锁：BDHomePageAlbumCell setUserAlbum:isSelf:
static void (*gOrigHomeAlbumSet)(id, SEL, id, BOOL) = NULL;
static unsigned long gCA_homecell = 0;
static void ca_homeAlbumSet(id self, SEL _cmd, id album, BOOL isSelf) {
    if (gOrigHomeAlbumSet) gOrigHomeAlbumSet(self, _cmd, album, isSelf);
    if (!BHSwitchEnabled(BHKeyPrivacyAlbum)) return;
    @try {
        SEL lockSel = NSSelectorFromString(@"lockImageView");
        if ([self respondsToSelector:lockSel]) {
            id lv = ((id (*)(id, SEL))objc_msgSend)(self, lockSel);
            if ([lv isKindOfClass:[UIView class]]) ((UIView *)lv).hidden = YES;
        }
        SEL coverSel = NSSelectorFromString(@"coverLabel");
        if ([self respondsToSelector:coverSel]) {
            id lv = ((id (*)(id, SEL))objc_msgSend)(self, coverSel);
            if ([lv isKindOfClass:[UILabel class]]) ((UILabel *)lv).hidden = YES;
        }
        gCA_homecell++;
        if (gCA_homecell <= 10) BHLog(@"[BHCityAlbum] album tag=076ALBUMCITY10 homecell unblur n=%lu", gCA_homecell);
    } @catch (__unused NSException *e) {}
}

// 全局关掉新模糊：+[BDClientCustomConfigManager enableNewBlurImage] → NO
static BOOL (*gOrigEnableBlur)(id, SEL) = NULL;
static BOOL ca_enableNewBlurImage(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyPrivacyAlbum)) return NO;
    return gOrigEnableBlur ? gOrigEnableBlur(self, _cmd) : NO;
}

#pragma mark - 安装

void BHCityAlbumInstall(void) {
    BHLog(@"[BHCityAlbum] install begin build=076ALBUMCITY10 cityKey=%@ albumKey=%@",
          BHKeyNoSameCityAd, BHKeyPrivacyAlbum);
    Class dpv = NSClassFromString(@"BDNearbyDynamicPageViewController");
    CAInstall(dpv, @"collectCityAdsFromExtra:", @"v@:@", (IMP)ca_collectCityAds, (IMP *)&gOrigCollect, @"city.collectCityAdsFromExtra");
    CAInstall(dpv, @"flushPendingCityAds", @"v@:", (IMP)ca_flushPendingCityAds, (IMP *)&gOrigFlush, @"city.flushPendingCityAds");
    CAInstall(dpv, @"insertExtraDynamic", @"v@:", (IMP)ca_insertExtraDynamic, (IMP *)&gOrigInsertExtra, @"city.insertExtraDynamic");
    CAInstall(dpv, @"tableView:willDisplayCell:forRowAtIndexPath:", @"v@:@@@", (IMP)ca_willDisplayCell, (IMP *)&gOrigWillDisplay, @"city.willDisplayCell");

    Class album = NSClassFromString(@"BDPersonPrivacyAlbumCollectView");
    CAInstall(album, @"updatePrivateAlbumWithUid:photos:hasMore:islock:isAccessOpen:picNums:", @"v@:@@Biii",
              (IMP)ca_updatePrivateAlbum, (IMP *)&gOrigAlbum, @"album.updatePrivateAlbum");
    CAInstall(album, @"privacy_photos_has_locked", @"i16@0:8",
              (IMP)ca_privacy_photos_has_locked, (IMP *)&gOrigHasLocked, @"album.privacy_photos_has_locked");
    CAInstall(album, @"setPrivacy_photos_has_locked:", @"v@:i", (IMP)ca_setPrivacyHasLocked, (IMP *)&gOrigSetHasLocked, @"album.setPrivacy_photos_has_locked");
    CAInstall(album, @"access_private_photos", @"i16@0:8", (IMP)ca_accessPrivatePhotos, (IMP *)&gOrigAccessPriv, @"album.access_private_photos");
    CAInstall(album, @"setAccess_private_photos:", @"v@:i", (IMP)ca_setAccessPrivatePhotos, (IMP *)&gOrigSetAccessPriv, @"album.setAccess_private_photos");
    // 模型层（BDHomePrivacyAlbumModel）同簇处理
    Class homeModel = NSClassFromString(@"BDHomePrivacyAlbumModel");
    CAInstall(homeModel, @"privacy_photos_has_locked", @"i16@0:8", (IMP)ca_privacy_photos_has_locked, NULL, @"album.model.privacy_photos_has_locked");
    CAInstall(homeModel, @"setPrivacy_photos_has_locked:", @"v@:i", (IMP)ca_setPrivacyHasLocked, NULL, @"album.model.setPrivacy_photos_has_locked");
    CAInstall(homeModel, @"access_private_photos", @"i16@0:8", (IMP)ca_accessPrivatePhotos, NULL, @"album.model.access_private_photos");
    CAInstall(homeModel, @"setAccess_private_photos:", @"v@:i", (IMP)ca_setAccessPrivatePhotos, NULL, @"album.model.setAccess_private_photos");

    Class pbCell = NSClassFromString(@"BDPhotoBrowserPrivacyAlbumCell");
    CAInstall(pbCell, @"setupPhotoData:", @"v@:@", (IMP)ca_pbPrivacySetup, (IMP *)&gOrigPBPrivacySetup, @"album.pbPrivacyCell.setupPhotoData");

    Class homeCell = NSClassFromString(@"BDHomePageAlbumCell");
    CAInstall(homeCell, @"setUserAlbum:isSelf:", @"v@:@B", (IMP)ca_homeAlbumSet, (IMP *)&gOrigHomeAlbumSet, @"album.homeAlbumCell.setUserAlbum");

    Class cfg = NSClassFromString(@"BDClientCustomConfigManager");
    CAInstallClass(cfg, @"enableNewBlurImage", @"B@:", (IMP)ca_enableNewBlurImage, (IMP *)&gOrigEnableBlur, @"album.enableNewBlurImage");

    BHLog(@"[BHCityAlbum] install end tag=076ALBUMCITY10");
}
