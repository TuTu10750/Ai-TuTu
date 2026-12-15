//
//  BHAlbumExtra.m — 相册解锁提醒 + 保存去水印（build 076ALBUMCITY1）
//
//  ① 相册解锁提醒（开关随 BHSwitch_privacy_album）
//     BDPersonPrivacyAlbumCollectView -updatePrivateAlbumWithUid:photos:hasMore:islock:isAccessOpen:picNums:
//     调用成功（方法被调到）即说明解锁机制生效 → 弹一次提示。
//     同一主页一次：以 privacyAlbumArray 的地址+条数做去重键，另加 30 秒最短间隔。
//     样式参照原版（HushPrivacy 面板 + 系统 toast 方向）：底部胶囊 + 中文文案，2 秒淡出。
//
//  ② 保存去水印（开关 BHSwitch_save_no_watermark，默认开）
//     宿主保存路径实据（BDPhotoBrowserBasicCell p_savePhoto，0x10040c768）：
//       读 waterMarkText（BDPhotoBrowserController 属性）→ bd_isValid 判定
//       → +[UIImage bd_imageWithWaterImage:waterText:position:waterRatio:]（imp 0x101925f28）
//       返回带水印的图 → UIImageWriteToSavedPhotosAlbum。
//     我们在分类方法上出手：门控开时直接返回原图（不合成水印），保存仍走宿主原路径。
//     注意：宿主「水印」函数在当前包内查不到调用点（0 命中），若无调用则本开关自然无副作用。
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

#pragma mark - ① 相册解锁提醒

static void (*gABOrigAlbumUpdate)(id, SEL, id, id, BOOL, int, int, int) = NULL;
static NSTimeInterval gAB_lastToast = 0;
static NSString *gAB_lastKey = nil;
static unsigned long gAB_toastN = 0;

// 底部胶囊 toast：黑底白字白边，2 秒淡出（原版提示方向的朴素实现）
static void ABShowToast(NSString *text) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *win = nil;
        for (UIWindow *w in [UIApplication sharedApplication].windows) {
            if (w.isKeyWindow) { win = w; break; }
        }
        if (!win) win = [UIApplication sharedApplication].windows.firstObject;
        if (!win) return;

        UILabel *label = [[UILabel alloc] init];
        label.text = text;
        label.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightMedium];
        label.textColor = [UIColor whiteColor];
        label.textAlignment = NSTextAlignmentCenter;
        label.numberOfLines = 2;
        label.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.82];
        label.layer.cornerRadius = 16.0;
        label.layer.masksToBounds = YES;
        label.userInteractionEnabled = NO;

        CGSize maxSize = CGSizeMake(win.bounds.size.width - 80.0, CGFLOAT_MAX);
        CGRect r = [text boundingRectWithSize:maxSize
                                      options:NSStringDrawingUsesLineFragmentOrigin
                                   attributes:@{ NSFontAttributeName: label.font }
                                      context:nil];
        CGFloat w = ceil(r.size.width) + 40.0;
        CGFloat h = ceil(r.size.height) + 22.0;
        label.frame = CGRectMake(0, 0, w, MAX(44.0, h));
        label.center = CGPointMake(win.bounds.size.width / 2.0, win.bounds.size.height - 140.0);
        label.alpha = 0.0;
        [win addSubview:label];

        [UIView animateWithDuration:0.18 animations:^{ label.alpha = 1.0; }
                         completion:^(BOOL f) {
            [UIView animateWithDuration:0.45 delay:1.6 options:0 animations:^{ label.alpha = 0.0; }
                             completion:^(BOOL f2) { [label removeFromSuperview]; }];
        }];
    });
}

static void ab_updatePrivateAlbum(id self, SEL _cmd, id uid, id photos, BOOL hasMore, int islock, int isAccessOpen, int picNums) {
    if (gABOrigAlbumUpdate) gABOrigAlbumUpdate(self, _cmd, uid, photos, hasMore, islock, isAccessOpen, picNums);
    if (!BHSwitchEnabled(BHKeyPrivacyAlbum)) return;

    // 同一主页一次：privacyAlbumArray 地址 + 条数 做去重键
    NSString *key = [NSString stringWithFormat:@"%p-%lu", (__bridge void *)self, (unsigned long)([photos isKindOfClass:[NSArray class]] ? [photos count] : 0)];
    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
    if (gAB_lastKey && [gAB_lastKey isEqualToString:key]) return;
    if (now - gAB_lastToast < 30.0) return;   // 30 秒最短间隔，防刷屏
    gAB_lastKey = key;
    gAB_lastToast = now;

    gAB_toastN++;
    BHLog(@"[BHAlbumExtra] toast tag=076ALBUMCITY1 n=%lu key=%@ islock=%d isAccessOpen=%d pics=%lu",
          gAB_toastN, key, islock, isAccessOpen,
          (unsigned long)([photos isKindOfClass:[NSArray class]] ? [photos count] : 0));
    ABShowToast(@"隐私相册已解锁");
}

#pragma mark - ② 保存去水印

// +[UIImage bd_imageWithWaterImage:waterText:position:waterRatio:]  编码 @48@0:8@16@24Q32d40
static id (*gABOrigWaterImage)(id, SEL, id, id, unsigned long, double) = NULL;
static unsigned long gAB_wmN = 0;

static id ab_waterImage(id self, SEL _cmd, id image, id text, unsigned long position, double ratio) {
    if (BHSwitchEnabled(BHKeySaveNoWatermark)) {
        gAB_wmN++;
        if (gAB_wmN <= 10 || (gAB_wmN % 60) == 0) {
            BHLog(@"[BHAlbumExtra] watermark tag=076ALBUMCITY1 n=%lu bypass text=%@ pos=%lu ratio=%.2f",
                  gAB_wmN, text ?: @"(nil)", (unsigned long)position, ratio);
        }
        // 门控开：直接返回原图，不合成水印
        return image ?: (gABOrigWaterImage ? gABOrigWaterImage(self, _cmd, image, text, position, ratio) : nil);
    }
    return gABOrigWaterImage ? gABOrigWaterImage(self, _cmd, image, text, position, ratio) : image;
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

#pragma mark - 安装

void BHAlbumExtraInstall(void) {
    BHLog(@"[BHAlbumExtra] install begin build=076ALBUMCITY1 albumKey=%@ wmKey=%@",
          BHKeyPrivacyAlbum, BHKeySaveNoWatermark);

    Class album = NSClassFromString(@"BDPersonPrivacyAlbumCollectView");
    ABInstall(album, @"updatePrivateAlbumWithUid:photos:hasMore:islock:isAccessOpen:picNums:", @"v@:@@Biii",
              (IMP)ab_updatePrivateAlbum, (IMP *)&gABOrigAlbumUpdate, @"album.toast.updatePrivateAlbum");

    Class img = objc_getClass("UIImage");
    ABInstallClassMethod(img, @"bd_imageWithWaterImage:waterText:position:waterRatio:", @"@@:@@Qd",
                         (IMP)ab_waterImage, (IMP *)&gABOrigWaterImage, @"save.watermark.strip");

    BHLog(@"[BHAlbumExtra] install end tag=076ALBUMCITY1");
}