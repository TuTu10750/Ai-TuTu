//
//  BHAlbumExtra.m — 相册解锁角标 + 全局保存去水印（build 076ALBUMCITY10）
//
//  EXP2 真机两处问题（Arue 日志实证）：
//    ① badge 全程 locked=0 —— 角标判定读的是我们自己 hook 改写后的值（恒 1 / 恒 0 链），不是宿主原始锁状态。
//       本轮改：直接读 updatePrivateAlbum 的**原始入参** islock，在 EXP3 的 album hook 里缓存下来，
//       角标只看这个缓存（解锁改写前拿到的原值），不再调 getter。
//    ② save.watermark.strip install sim_match=0 installed=0 —— 编码写错，hook 根本没装上。
//       真实签名（宿主 __objc_data 方法表实读）：@48@0:8@16@24Q32d40  → 归一化 "@:@@Qd" ≠ 我写的 "@@:@@Qd"。
//       EXP4 干脆弃掉这条路线，改走原版保存三闸门（见 ②）。
//
//  ① 角标（开关随 BHSwitch_privacy_album）：照片行下方**单个**居中「隐私相册 🔓」蓝色小标签（EXP4：不再每张一个），
//     只在宿主原始 islock != 0 时显示（无锁不显示）；不再有全屏弹窗。
//  ② 全局保存去水印（BHSwitch_save_no_watermark）：走原版保存三闸门（is_open_pic_ban_save / album_ban_save / feed_pic_ban_save），开时恒返 0/NO。
//     开关开直接返回原图 → 覆盖所有走水印合成的保存路径。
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

#pragma mark - ① 相册角标

#define AB_BADGE_TAG 0x7E31002

static unsigned long gAB_badgeN = 0;

// EXP4 §1：只保留**一个**角标 —— 挂在照片行容器（cell 的父视图）居中下方，
// 不再给每张照片 cell 各挂一个。
static UIView *gABBadgeHost = nil;

static void ABUpdateBadge(UIView *cell, BOOL locked) {
    UIView *host = cell.superview ?: cell;
    UILabel *badge = (UILabel *)[host viewWithTag:AB_BADGE_TAG];
    if (host != gABBadgeHost) {
        // 换了容器：把旧的摘掉，保证全局只有一个
        if (gABBadgeHost) {
            UIView *old = [gABBadgeHost viewWithTag:AB_BADGE_TAG];
            if (old) [old removeFromSuperview];
        }
        if (badge) [badge removeFromSuperview];
        badge = nil;
        gABBadgeHost = host;
    }
    if (!locked) {
        if (badge) badge.hidden = YES;
        return;
    }
    if (!badge) {
        badge = [[UILabel alloc] initWithFrame:CGRectZero];
        badge.tag = AB_BADGE_TAG;
        badge.text = @"隐私相册 🔓";
        badge.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightMedium];
        // 076ALBUMCITY10 §3：去掉底色，只留文字 + 🔓 图标
        badge.textColor = [UIColor colorWithRed:0.16 green:0.47 blue:0.94 alpha:1.0];   // 蓝字
        badge.backgroundColor = [UIColor clearColor];
        badge.textAlignment = NSTextAlignmentCenter;
        badge.userInteractionEnabled = NO;
        [host addSubview:badge];
    }
    badge.hidden = NO;
    [host bringSubviewToFront:badge];

    // 居中放在照片行容器底部
    UIView *cover = nil;
    @try {
        SEL c = NSSelectorFromString(@"pictureImageView");
        if ([cell respondsToSelector:c]) cover = ((id (*)(id, SEL))objc_msgSend)(cell, c);
    } @catch (__unused NSException *e) {}
    CGFloat w = 84.0, h = 14.0;
    CGFloat y;
    if (cover && cover.superview == host) {
        y = CGRectGetMaxY(cover.frame) + 2.0;
    } else if (cover) {
        CGRect f = [cover convertRect:cover.bounds toView:host];
        y = CGRectGetMaxY(f) + 2.0;
    } else {
        y = host.bounds.size.height - h - 2.0;
    }
    if (host.bounds.size.height > 0 && y + h > host.bounds.size.height) y = host.bounds.size.height - h - 1.0;
    badge.frame = CGRectMake((host.bounds.size.width - w) / 2.0, y, w, h);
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
        BHLog(@"[BHAlbumExtra] badge tag=076ALBUMCITY10 n=%lu rawLock=%ld locked=%d album=%@",
              gAB_badgeN, (long)gABRawLock, locked ? 1 : 0,
              album ? NSStringFromClass([album class]) : @"(nil)");
    }
}

#pragma mark - ② 全局保存去水印（原版三闸门路线）

// EXP4 §2：删掉 bd_imageWithWaterImage 猜 selector 路线，改走原版保存三闸门：
//   BDGlobalConfig  -is_open_pic_ban_save        （0x10011bd50，原版读 switch_watermark）
//   BDPhotoBrowserBasicCell -album_ban_save      （0x10040f40c）
//   BDPhotoBrowserBasicCell -feed_pic_ban_save   （0x10040f42c）
// 原版行为（results/task-048-img-d.md，DIRECT 级）：闸门开 → 恒返 0 / NO，保存直接放行。
// 本工程把闸门挂到「去水印」开关（BHSwitch_save_no_watermark）上。

static long   (*gABOrigOpenBan)(id, SEL) = NULL;
static int    (*gABOrigAlbumBan)(id, SEL) = NULL;
static int    (*gABOrigFeedBan)(id, SEL) = NULL;
static unsigned long gAB_gateN = 0;

static void ABLogGate(const char *which, long origVal, long newVal) {
    gAB_gateN++;
    BHLog(@"[BHAlbumExtra] watermark tag=076ALBUMCITY10 gate=%s n=%lu orig=%ld -> %ld",
          which, gAB_gateN, origVal, newVal);
}

static long ab_isOpenPicBanSave(id self, SEL _cmd) {
    long orig = gABOrigOpenBan ? gABOrigOpenBan(self, _cmd) : 0;
    if (BHSwitchEnabled(BHKeySaveNoWatermark)) {
        ABLogGate("is_open_pic_ban_save", orig, 0);
        return 0;
    }
    return orig;
}

static int ab_albumBanSave(id self, SEL _cmd) {
    int orig = gABOrigAlbumBan ? gABOrigAlbumBan(self, _cmd) : 0;
    if (BHSwitchEnabled(BHKeySaveNoWatermark)) {
        ABLogGate("album_ban_save", orig, 0);
        return 0;
    }
    return orig;
}

static int ab_feedPicBanSave(id self, SEL _cmd) {
    int orig = gABOrigFeedBan ? gABOrigFeedBan(self, _cmd) : 0;
    if (BHSwitchEnabled(BHKeySaveNoWatermark)) {
        ABLogGate("feed_pic_ban_save", orig, 0);
        return 0;
    }
    return orig;
}

#pragma mark - ④ 照片浏览器显示时水印文字清空（EXP8 新证据）

// 静态实据（本轮）：BDPhotoBrowserBasicCell -p_savePhoto（0x10040c768）里
//   targetVC（= BDPhotoBrowserController）→ -waterMarkText → -bd_isValid → 合成水印。
// 即：保存的图之所以带水印，是因为**控制器上的 waterMarkText 本身就有值**。
// 做法：门控开时把 -waterMarkText 恒返 nil，合成条件（bd_isValid）直接不成立。
static id (*gABOrigWaterText)(id, SEL) = NULL;
static unsigned long gAB_wtN = 0;

static id ab_waterMarkText(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeySaveNoWatermark)) {
        id orig = gABOrigWaterText ? gABOrigWaterText(self, _cmd) : nil;
        gAB_wtN++;
        if (gAB_wtN <= 10 || (gAB_wtN % 60) == 0) {
            BHLog(@"[BHAlbumExtra] watermark tag=076ALBUMCITY10 waterMarkText nil n=%lu orig=%@",
                  gAB_wtN, orig ? @"(has)" : @"(nil)");
        }
        return nil;
    }
    return gABOrigWaterText ? gABOrigWaterText(self, _cmd) : nil;
}

#pragma mark - 安装

void BHAlbumExtraInstall(void) {
    BHLog(@"[BHAlbumExtra] install begin build=076ALBUMCITY10 albumKey=%@ wmKey=%@",
          BHKeyPrivacyAlbum, BHKeySaveNoWatermark);

    Class cell = NSClassFromString(@"BDHomePageAlbumCell");
    ABInstall(cell, @"setUserAlbum:isSelf:", @"v@:@B",
              (IMP)ab_homeAlbumSetUserAlbum, (IMP *)&gABOrigSetUserAlbum, @"album.badge.homePageAlbumCell");

    // EXP4 §2：原版三闸门（类名/编码按 objc_meta 实读）
    Class cfg = NSClassFromString(@"BDGlobalConfig");
    // objc_meta 原文：BDGlobalConfig is_open_pic_ban_save q16@0:8 → 归一化 q@:
    ABInstall(cfg, @"is_open_pic_ban_save", @"q@:", (IMP)ab_isOpenPicBanSave, (IMP *)&gABOrigOpenBan, @"save.gate.is_open_pic_ban_save");
    Class pbCell = NSClassFromString(@"BDPhotoBrowserBasicCell");
    ABInstall(pbCell, @"album_ban_save", @"i16@0:8", (IMP)ab_albumBanSave, (IMP *)&gABOrigAlbumBan, @"save.gate.album_ban_save");
    ABInstall(pbCell, @"feed_pic_ban_save", @"i16@0:8", (IMP)ab_feedPicBanSave, (IMP *)&gABOrigFeedBan, @"save.gate.feed_pic_ban_save");

    // EXP8：照片浏览器控制器上的水印文字（编码按 objc_meta 原文 @16@0:8）
    Class pbVC = NSClassFromString(@"BDPhotoBrowserController");
    ABInstall(pbVC, @"waterMarkText", @"@16@0:8", (IMP)ab_waterMarkText, (IMP *)&gABOrigWaterText, @"save.waterMarkText(nil)");

    BHLog(@"[BHAlbumExtra] install end tag=076ALBUMCITY10");
}