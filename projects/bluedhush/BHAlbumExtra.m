//
//  BHAlbumExtra.m — 相册解锁角标 + 全局保存去水印（build 076ALBUMCITY2）
//
//  ① 相册解锁角标（开关随 BHSwitch_privacy_album）
//     原版（Hush 5.19.4 面板功能「解锁隐私相册」= switch_private_photo）在主页照片行下方
//     显示「隐私相册 🔓」蓝色小角标；无锁相册不显示。**不是全屏弹窗**。
//     挂点：BDHomePageAlbumCell -setUserAlbum:isSelf: 之后，在封面下方加 UILable 小标签，
//     由 cell 的 album 模型 privacy_photos_has_locked 决定显示/隐藏。
//     （EXP1 的底部胶囊 toast 已删除）
//
//  ② 全局保存去水印（开关 BHSwitch_save_no_watermark，默认开，app 内所有保存路径）
//     静态核查（Blued 7.50.3，__text 全扫）：
//       UIImageWriteToSavedPhotosAlbum 共 13 处调用点；其中会先做水印合成的只有
//       BDPhotoBrowserBasicCell -p_savePhoto（0x10040c768，水印文字取自 BDPhotoBrowserController.waterMarkText）
//       与 _TtC5Blued21BDVirtualSnapShotView -layoutSubviews（0x10162c190，同样走 bd_imageWithWaterImage…）。
//       其余路径（BDWebViewController p_downImageWithUrl:、BDPartnerDynamicImageSharePreviewController
//       p_saveImageToAlbum、BDPersonBgChangeView saveBtnClick:）传的是已下载/已渲染的图，不经过水印合成。
//     做法：钩 +[UIImage bd_imageWithWaterImage:waterText:position:waterRatio:]，
//       门控开时直接返回原图 —— 覆盖**全部**走水印合成的保存路径（不是只隐私相册）。
//       保存资格闸门（Hook12 的 is_open_pic_ban_save / album_ban_save / feed_pic_ban_save）不动。
//
#import "BHAlbumExtra.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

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

static void ABInstallClassMethod(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHAlbumExtra] install %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getClassMethod(cls, sel);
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

#pragma mark - ① 相册角标（照片行下方「隐私相册 🔓」）

#define AB_BADGE_TAG 0x7E31002

static unsigned long gAB_badgeN = 0;

// 模型是否「有锁」：BDHomePrivacyAlbumModel/BDOpenedPrivacyAlbum 都有 privacy_photos_has_locked / status
static BOOL ABModelLocked(id model) {
    if (!model) return NO;
    @try {
        SEL s = NSSelectorFromString(@"privacy_photos_has_locked");
        if ([model respondsToSelector:s]) {
            int v = ((int (*)(id, SEL))objc_msgSend)(model, s);
            if (v != 0) return YES;
        }
        SEL s2 = NSSelectorFromString(@"status");
        if ([model respondsToSelector:s2]) {
            long v2 = ((long (*)(id, SEL))objc_msgSend)(model, s2);
            if (v2 != 0) return YES;
        }
    } @catch (__unused NSException *e) {}
    return NO;
}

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
        badge.textColor = [UIColor whiteColor];                     // 蓝底白字
        badge.backgroundColor = [UIColor colorWithRed:0.16 green:0.47 blue:0.94 alpha:1.0];
        badge.textAlignment = NSTextAlignmentCenter;
        badge.layer.cornerRadius = 6.0;
        badge.layer.masksToBounds = YES;
        badge.userInteractionEnabled = NO;
        [cell addSubview:badge];
    }
    badge.hidden = NO;
    [cell bringSubviewToFront:badge];

    // 位置：贴着封面下沿、左对齐 6pt，高度 14
    UIView *cover = nil;
    @try {
        SEL c = NSSelectorFromString(@"pictureImageView");
        if ([cell respondsToSelector:c]) cover = ((id (*)(id, SEL))objc_msgSend)(cell, c);
    } @catch (__unused NSException *e) {}
    CGFloat y, x = 6.0, w = 84.0, h = 14.0;
    if (cover) {
        CGRect f = cover.frame;
        y = CGRectGetMaxY(f) + 2.0;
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
    BOOL locked = ABModelLocked(album);
    ABUpdateBadge((UIView *)self, locked);
    gAB_badgeN++;
    if (gAB_badgeN <= 20 || (gAB_badgeN % 60) == 0) {
        BHLog(@"[BHAlbumExtra] badge tag=076ALBUMCITY2 n=%lu locked=%d album=%@ self=%d",
              gAB_badgeN, locked ? 1 : 0, album ? NSStringFromClass([album class]) : @"(nil)", isSelf ? 1 : 0);
    }
}

#pragma mark - ② 全局保存去水印

// +[UIImage bd_imageWithWaterImage:waterText:position:waterRatio:]  编码 @48@0:8@16@24Q32d40
static id (*gABOrigWaterImage)(id, SEL, id, id, unsigned long, double) = NULL;
static unsigned long gAB_wmN = 0;

static id ab_waterImage(id self, SEL _cmd, id image, id text, unsigned long position, double ratio) {
    if (BHSwitchEnabled(BHKeySaveNoWatermark)) {
        gAB_wmN++;
        if (gAB_wmN <= 10 || (gAB_wmN % 60) == 0) {
            BHLog(@"[BHAlbumExtra] watermark tag=076ALBUMCITY2 n=%lu bypass text=%@ pos=%lu ratio=%.2f",
                  gAB_wmN, text ?: @"(nil)", (unsigned long)position, ratio);
        }
        return image ?: (gABOrigWaterImage ? gABOrigWaterImage(self, _cmd, image, text, position, ratio) : nil);
    }
    return gABOrigWaterImage ? gABOrigWaterImage(self, _cmd, image, text, position, ratio) : image;
}

#pragma mark - 安装

void BHAlbumExtraInstall(void) {
    BHLog(@"[BHAlbumExtra] install begin build=076ALBUMCITY2 albumKey=%@ wmKey=%@",
          BHKeyPrivacyAlbum, BHKeySaveNoWatermark);

    Class cell = NSClassFromString(@"BDHomePageAlbumCell");
    ABInstall(cell, @"setUserAlbum:isSelf:", @"v@:@B",
              (IMP)ab_homeAlbumSetUserAlbum, (IMP *)&gABOrigSetUserAlbum, @"album.badge.homePageAlbumCell");

    Class img = objc_getClass("UIImage");
    ABInstallClassMethod(img, @"bd_imageWithWaterImage:waterText:position:waterRatio:", @"@@:@@Qd",
                         (IMP)ab_waterImage, (IMP *)&gABOrigWaterImage, @"save.watermark.strip");

    BHLog(@"[BHAlbumExtra] install end tag=076ALBUMCITY2");
}