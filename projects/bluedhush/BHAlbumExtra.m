//
//  BHAlbumExtra.m — 相册解锁角标 + 全局保存去水印（build 076ALBUMCITY3）
//
//  EXP2 真机两处问题（Arue 日志实证）：
//    ① badge 全程 locked=0 —— 角标判定读的是我们自己 hook 改写后的值（恒 1 / 恒 0 链），不是宿主原始锁状态。
//       本轮改：直接读 updatePrivateAlbum 的**原始入参** islock，在 EXP3 的 album hook 里缓存下来，
//       角标只看这个缓存（解锁改写前拿到的原值），不再调 getter。
//    ② save.watermark.strip install sim_match=0 installed=0 —— 编码写错，hook 根本没装上。
//       真实签名（宿主 __objc_data 方法表实读）：@48@0:8@16@24Q32d40  → 归一化 "@:@@Qd" ≠ 我写的 "@@:@@Qd"。
//       本轮改成 "v@:@@Qd"?? 不对：返回 id → 归一化后是 "@:@@Qd"。校验写法见 ABInstallClassMethod。
//
//  ① 角标（开关随 BHSwitch_privacy_album）：主页照片行下方「隐私相册 🔓」蓝色小标签，
//     只在宿主原始 islock != 0 时显示（无锁不显示）；不再有全屏弹窗。
//  ② 全局保存去水印（BHSwitch_save_no_watermark）：钩 +[UIImage bd_imageWithWaterImage:waterText:position:waterRatio:]，
//     开关开直接返回原图 → 覆盖所有走水印合成的保存路径。
//
#import "BHAlbumExtra.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

// 宿主原始 islock 缓存（由 BHCityAlbum.m 的 album hook 写入，解锁改写之前取到的原值）
void BHAlbumBadgeRecordRawLock(NSString *uidTail, int rawIslock, int rawAccess, int picNums);
BOOL  BHAlbumBadgeRawLocked(void);

static NSInteger gABRawLock = -1;      // -1 = 未采到
static NSString *gABRawUidTail = nil;

void BHAlbumBadgeRecordRawLock(NSString *uidTail, int rawIslock, int rawAccess, int picNums) {
    gABRawLock = rawIslock;
    gABRawUidTail = [uidTail copy];
    (void)rawAccess; (void)picNums;
}

BOOL BHAlbumBadgeRawLocked(void) {
    return gABRawLock > 0;
}

static NSString *ABNorm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static void ABInstall(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHAlbumExtra] install %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = ABNorm(enc), *ne = ABNorm([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHAlbumExtra] install %@ expected=%@ actual=%@ sim_match=0 installed=0 (STOP)", label, expect,
              enc ? @(enc) : @"(null)");
        return;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHAlbumExtra] install %@ expected=%@ actual=%s sim_match=1 installed=1 orig=%p", label, expect, enc, (void *)cur);
}

// 类方法安装：签名归一化后再比
static void ABInstallClassMethod(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHAlbumExtra] install %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getClassMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = ABNorm(enc), *ne = ABNorm([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    BHLog(@"[BHAlbumExtra] probe %@ classmethod=%d enc=%@ norm=%@ expectNorm=%@ sim=%d",
          label, m ? 1 : 0, enc ? @(enc) : @"(null)", na ?: @"(null)", ne ?: @"(null)", sim ? 1 : 0);
    if (!m || !sim) {
        // 类方法找不到时退回实例方法（宿主可能把它声明成实例方法）
        Method mi = class_getInstanceMethod(cls, sel);
        const char *enci = mi ? method_getTypeEncoding(mi) : NULL;
        NSString *nai = ABNorm(enci);
        BOOL simi = (nai && ne && [nai isEqualToString:ne]);
        BHLog(@"[BHAlbumExtra] probe %@ instanceMethod=%d enc=%@ norm=%@ sim=%d",
              label, mi ? 1 : 0, enci ? @(enci) : @"(null)", nai ?: @"(null)", simi ? 1 : 0);
        if (mi && simi) {
            IMP cur = method_getImplementation(mi);
            if (orig && *orig == NULL) *orig = cur;
            method_setImplementation(mi, repl);
            BHLog(@"[BHAlbumExtra] install %@ (instance) actual=%s installed=1 orig=%p", label, enci, (void *)cur);
            return;
        }
        BHLog(@"[BHAlbumExtra] install %@ installed=0 (signature mismatch, see probe lines)", label);
        return;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHAlbumExtra] install %@ expected=%@ actual=%s sim_match=1 installed=1 orig=%p", label, expect, enc, (void *)cur);
}

#pragma mark - ① 相册角标

#define AB_BADGE_TAG 0x7E31002

static unsigned long gAB_badgeN = 0;

static void ABUpdateBadge(UIView *cell, BOOL locked) {
    UILabel *badge = (UILabel *)[cell viewWithTag:AB_BADGE_TAG];
    if (!locked) {
        if (badge) badge.hidden = YES;
        return;
    }
    if (!badge) {
        badge = [[UILabel alloc] initWithFrame:CGRectZero];
        badge.tag = AB_BADGE_TAG;
        badge.text = @"隐私相册 🔓";
        badge.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightMedium];
        badge.textColor = [UIColor whiteColor];
        badge.backgroundColor = [UIColor colorWithRed:0.16 green:0.47 blue:0.94 alpha:1.0];
        badge.textAlignment = NSTextAlignmentCenter;
        badge.layer.cornerRadius = 6.0;
        badge.layer.masksToBounds = YES;
        badge.userInteractionEnabled = NO;
        [cell addSubview:badge];
    }
    badge.hidden = NO;
    [cell bringSubviewToFront:badge];

    UIView *cover = nil;
    @try {
        SEL c = NSSelectorFromString(@"pictureImageView");
        if ([cell respondsToSelector:c]) cover = ((id (*)(id, SEL))objc_msgSend)(cell, c);
    } @catch (__unused NSException *e) {}
    CGFloat x = 6.0, w = 84.0, h = 14.0, y;
    if (cover) {
        y = CGRectGetMaxY(cover.frame) + 2.0;
        if (cell.bounds.size.height > 0 && y + h > cell.bounds.size.height) y = cell.bounds.size.height - h - 1.0;
    } else {
        y = cell.bounds.size.height - h - 2.0;
    }
    badge.frame = CGRectMake(x, y, w, h);
}

static void (*gABOrigSetUserAlbum)(id, SEL, id, BOOL) = NULL;

static void ab_homeAlbumSetUserAlbum(id self, SEL _cmd, id album, BOOL isSelf) {
    if (gABOrigSetUserAlbum) gABOrigSetUserAlbum(self, _cmd, album, isSelf);
    if (!BHSwitchEnabled(BHKeyPrivacyAlbum)) {
        UILabel *badge = (UILabel *)[(UIView *)self viewWithTag:AB_BADGE_TAG];
        if (badge) badge.hidden = YES;
        return;
    }
    // EXP3 §1：只看宿主原始 islock（updatePrivateAlbum 改写前的原值），不读被我们改过的 getter
    BOOL locked = BHAlbumBadgeRawLocked();
    ABUpdateBadge((UIView *)self, locked);
    gAB_badgeN++;
    if (gAB_badgeN <= 20 || (gAB_badgeN % 60) == 0) {
        BHLog(@"[BHAlbumExtra] badge tag=076ALBUMCITY3 n=%lu rawLock=%ld locked=%d album=%@",
              gAB_badgeN, (long)gABRawLock, locked ? 1 : 0,
              album ? NSStringFromClass([album class]) : @"(nil)");
    }
}

#pragma mark - ② 全局去水印

// +[UIImage bd_imageWithWaterImage:waterText:position:waterRatio:]  编码 @48@0:8@16@24Q32d40
static id (*gABOrigWaterImage)(id, SEL, id, id, unsigned long, double) = NULL;
static unsigned long gAB_wmN = 0;

static id ab_waterImage(id self, SEL _cmd, id image, id text, unsigned long position, double ratio) {
    if (BHSwitchEnabled(BHKeySaveNoWatermark)) {
        gAB_wmN++;
        BHLog(@"[BHAlbumExtra] watermark tag=076ALBUMCITY3 n=%lu bypass text=%@ pos=%lu ratio=%.2f",
              gAB_wmN, text ?: @"(nil)", (unsigned long)position, ratio);
        return image ?: (gABOrigWaterImage ? gABOrigWaterImage(self, _cmd, image, text, position, ratio) : nil);
    }
    return gABOrigWaterImage ? gABOrigWaterImage(self, _cmd, image, text, position, ratio) : image;
}

#pragma mark - 安装

void BHAlbumExtraInstall(void) {
    BHLog(@"[BHAlbumExtra] install begin build=076ALBUMCITY3 albumKey=%@ wmKey=%@",
          BHKeyPrivacyAlbum, BHKeySaveNoWatermark);

    Class cell = NSClassFromString(@"BDHomePageAlbumCell");
    ABInstall(cell, @"setUserAlbum:isSelf:", @"v@:@B",
              (IMP)ab_homeAlbumSetUserAlbum, (IMP *)&gABOrigSetUserAlbum, @"album.badge.homePageAlbumCell");

    Class img = objc_getClass("UIImage");
    ABInstallClassMethod(img, @"bd_imageWithWaterImage:waterText:position:waterRatio:", @"@:@@Qd",
                         (IMP)ab_waterImage, (IMP *)&gABOrigWaterImage, @"save.watermark.strip");

    BHLog(@"[BHAlbumExtra] install end tag=076ALBUMCITY3");
}