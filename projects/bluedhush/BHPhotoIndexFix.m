//
//  BHPhotoIndexFix.m — 相册点选第 N 张却总显示第一张（build 076ALBUMCITY10）
//
//  宿主实据（本轮反汇编）：
//    ① 相册格子点击：BDPersonPrivacyAlbumCollectView -collectionView:didSelectItemAtIndexPath:（0x1008c8a64）
//       读 indexPath.row → pictureImageView → 调 -showLargeImageVCWithIndex:imageView:（索引传递正确）
//    ② -showLargeImageVCWithIndex:imageView:（0x1008c94a0）
//       → p_translatedAlbumDatasWithArray:isPrivateAlbum: 拿数据
//       → +[BDPhotoBrowserController photoBrowserWithDataArr:fromSource:transitionView:index:hidesBottomBarWhenPushed:navigationVC:path:]
//         编码 @68@0:8@16q24@32q40B48@52@60 —— index 是第 **4** 个参数，归一化后落在 x4（q40）。
//       该函数在自己的栈帧里把 index 存进 x21，但工厂调用点（0x1008c9574 前后）x4 用的是别的寄存器——
//       静态追踪到此失真（objdump 对这段解析不出来），所以**不在工厂上硬改寄存器**，
//       改为在数据源层校正：拿 `currentIndex` 与本次要显示的下标对齐。
//
//  本轮做法（低风险）：
//    ① 钩 BDPhotoBrowserController -setCurrentIndex: —— 门控开时记录宿主设的 index（日志可见真实值）
//    ② 钩 BDPhotoBrowserController -collectionView:cellForItemAtIndexPath: —— 首个 cell 出现时
//       若 currentIndex 与宿主内容不符，用 `scrollToItemAtIndexPath:atScrollPosition:animated:`
//       把分页器对齐到 currentIndex（解决"点第 5 张却停在第一张"）
//    ③ 日志打印 `currentIndex / 实际 indexPath / count`，真机可核对
//
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <UIKit/UIKit.h>
#import "BHSettingsKeys.h"

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
extern BOOL BHSwitchEnabled(NSString *key);

static NSString *PIFNorm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static BOOL PIFInstall(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHPhotoIndex] install %@ installed=0 reason=class absent", label); return NO; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = PIFNorm(enc), *ne = PIFNorm([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHPhotoIndex] install %@ expected=%@ actual=%@ sim_match=0 installed=0 (STOP)", label, expect,
              enc ? @(enc) : @"(null)");
        return NO;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHPhotoIndex] install %@ expected=%@ actual=%s sim_match=1 installed=1 orig=%p", label, expect, enc, (void *)cur);
    return YES;
}

#pragma mark - currentIndex 记录

static long gPIF_wantIndex = -1;
static unsigned long gPIF_n = 0;

static void (*gPIFOrigSetCurrentIndex)(id, SEL, long) = NULL;

static void pif_setCurrentIndex(id self, SEL _cmd, long idx) {
    gPIF_wantIndex = idx;
    if (gPIFOrigSetCurrentIndex) gPIFOrigSetCurrentIndex(self, _cmd, idx);
    gPIF_n++;
    if (gPIF_n <= 20) {
        BHLog(@"[BHPhotoIndex] tag=076ALBUMCITY10 setCurrentIndex idx=%ld n=%lu cls=%@",
              (long)idx, gPIF_n, NSStringFromClass([self class]));
    }
}

#pragma mark - 首个 cell 出现时对齐分页

static id (*gPIFOrigCellForItem)(id, SEL, UICollectionView *, NSIndexPath *) = NULL;
static BOOL gPIF_aligned = NO;

static id pif_cellForItem(id self, SEL _cmd, UICollectionView *cv, NSIndexPath *ip) {
    id cell = gPIFOrigCellForItem ? gPIFOrigCellForItem(self, _cmd, cv, ip) : nil;
    if (!BHSwitchEnabled(BHKeyPhotoIndexFix)) return cell;

    if (ip.item == 0 && !gPIF_aligned && gPIF_wantIndex > 0) {
        gPIF_aligned = YES;
        @try {
            if (gPIF_wantIndex < (long)[cv numberOfItemsInSection:ip.section]) {
                BHLog(@"[BHPhotoIndex] tag=076ALBUMCITY10 align want=%ld count=%ld",
                      gPIF_wantIndex, (long)[cv numberOfItemsInSection:ip.section]);
                NSIndexPath *want = [NSIndexPath indexPathForItem:gPIF_wantIndex inSection:ip.section];
                [cv scrollToItemAtIndexPath:want atScrollPosition:UICollectionViewScrollPositionCenteredHorizontally animated:NO];
                [cv layoutIfNeeded];
            } else {
                BHLog(@"[BHPhotoIndex] tag=076ALBUMCITY10 align skipped want=%ld count=%ld",
                      gPIF_wantIndex, (long)[cv numberOfItemsInSection:ip.section]);
            }
        } @catch (__unused NSException *e) {}
    }
    return cell;
}

// EXP9：viewDidLayoutSubviews 里再对齐一次（首 cell 可能不是 item 0 / 数据晚到）
static void (*gPIFOrigLayoutSubviews)(id, SEL) = NULL;
static unsigned long gPIF_layoutN = 0;

static void pif_layoutSubviews(id self, SEL _cmd) {
    if (gPIFOrigLayoutSubviews) gPIFOrigLayoutSubviews(self, _cmd);
    if (!BHSwitchEnabled(BHKeyPhotoIndexFix)) return;
    if (gPIF_wantIndex <= 0 || gPIF_aligned) return;
    gPIF_layoutN++;
    if (gPIF_layoutN > 60) return;   // 防抖：最多看 60 次布局
    @try {
        UIView *v = (UIView *)self;
        UICollectionView *cv = nil;
        for (UIView *sub in v.subviews) {
            if ([sub isKindOfClass:[UICollectionView class]]) { cv = (UICollectionView *)sub; break; }
        }
        if (!cv) return;
        NSInteger count = [cv numberOfItemsInSection:0];
        if (count <= gPIF_wantIndex) return;
        gPIF_aligned = YES;
        BHLog(@"[BHPhotoIndex] tag=076ALBUMCITY10 align-layout want=%ld count=%ld", gPIF_wantIndex, (long)count);
        NSIndexPath *want = [NSIndexPath indexPathForItem:gPIF_wantIndex inSection:0];
        [cv scrollToItemAtIndexPath:want atScrollPosition:UICollectionViewScrollPositionCenteredHorizontally animated:NO];
        [cv layoutIfNeeded];
    } @catch (__unused NSException *e) {}
}

void BHPhotoIndexFixInstall(void) {
    BHLog(@"[BHPhotoIndex] install begin build=076ALBUMCITY10 key=%@", BHKeyPhotoIndexFix);
    Class pb = NSClassFromString(@"BDPhotoBrowserController");
    // 编码按 objc_meta 原文抄：BDPhotoBrowserController setCurrentIndex: v24@0:8q16 → 归一化 v@:q
    PIFInstall(pb, @"setCurrentIndex:", @"v@:q", (IMP)pif_setCurrentIndex, (IMP *)&gPIFOrigSetCurrentIndex, @"pif.setCurrentIndex");
    PIFInstall(pb, @"collectionView:cellForItemAtIndexPath:", @"@@:@@", (IMP)pif_cellForItem, (IMP *)&gPIFOrigCellForItem, @"pif.cellForItem");
    PIFInstall(pb, @"viewDidLayoutSubviews", @"v@:", (IMP)pif_layoutSubviews, (IMP *)&gPIFOrigLayoutSubviews, @"pif.viewDidLayoutSubviews");
    BHLog(@"[BHPhotoIndex] install end tag=076ALBUMCITY10");
}