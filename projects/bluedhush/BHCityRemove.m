//
//  BHCityRemove.m — 同城页去除（build 076ALBUMCITY1）
//
//  宿主实据（静态反汇编 7.50.3）：
//    BDNearbyBViewController -p_removeSameCityFromLocalIndexTab（0x100ae0a48）
//      遍历 localIndexTab（BDNearbyIndexTab 数组）→ 读 default_show.integerValue
//      → cmp #0x2 → type==2 的项 **跳过不加** → setLocalIndexTab:copy（即去掉同城 tab）
//      → setSort:/setDefault_show: 取第一个 → scrollView setContentOffset:animated: 归位
//    严格单 hook：只调这个方法，不额外连 setContentOffset / 手势，减少误伤。
//
//  另加两道兜底：
//    ① BDNearbyMakeFriendsController -switchToSubpage: 门控开时不切页（防入口点击漏网）
//    ② BDNearbyScrollView -setContentOffset: 门控开时把 x 钳回 0（防左滑/程序化切页）
//  以上两道只在开关开时生效，关时全部原样透传。原版（Hush 5.19.4）此三处均 0 命中，
//  行为参照 BluedEnhancer 2.20.3 的双保险做法（手势 + 偏移钳制），本实现以宿主自带方法为主。
//
#import "BHCityAlbum.h"
#import "BHSettingsKeys.h"
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <UIKit/UIKit.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
extern BOOL BHSwitchEnabled(NSString *key);

static NSString *CRNormalize(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static BOOL CRInstall(id clsOrName, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    Class cls = [clsOrName isKindOfClass:[NSString class]] ? NSClassFromString(clsOrName) : (Class)clsOrName;
    if (!cls) { BHLog(@"[BHCityRemove] install %@ installed=0 reason=class absent", label); return NO; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = CRNormalize(enc), *ne = CRNormalize([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHCityRemove] install %@ expected=%@ actual=%@ sim_match=0 installed=0 (STOP)", label, expect,
              enc ? @(enc) : @"(null)");
        return NO;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHCityRemove] install %@ expected=%@ actual=%s sim_match=1 installed=1 orig=%p", label, expect, enc, (void *)cur);
    return YES;
}

#pragma mark - ① 主路径：调宿主自带移除方法

static void (*gCROrigRemove)(id, SEL) = NULL;
static unsigned long gCR_removeN = 0;

static void cr_removeSameCity(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyNoSameCityAd)) {
        gCR_removeN++;
        if (gCR_removeN <= 20 || (gCR_removeN % 60) == 0) {
            BHLog(@"[BHCityRemove] samecity tag=076ALBUMCITY1 remove n=%lu cls=%@",
                  gCR_removeN, NSStringFromClass([self class]));
        }
    }
    // 无论门控开关，都调宿主原实现（关时它自己又不生效也无害）
    if (gCROrigRemove) gCROrigRemove(self, _cmd);
}

#pragma mark - ② 兜底：不切子页

static void (*gCROrigSwitchSub)(id, SEL, id) = NULL;

static void cr_switchToSubpage(id self, SEL _cmd, id sender) {
    if (BHSwitchEnabled(BHKeyNoSameCityAd)) {
        BHLog(@"[BHCityRemove] samecity tag=076ALBUMCITY1 switchToSubpage blocked cls=%@", NSStringFromClass([self class]));
        return;
    }
    if (gCROrigSwitchSub) gCROrigSwitchSub(self, _cmd, sender);
}

#pragma mark - ③ 兜底：偏移 x 钳 0

static void (*gCROrigSetOffset)(id, SEL, CGPoint) = NULL;
static void (*gCROrigSetOffsetAnim)(id, SEL, CGPoint, BOOL) = NULL;
static unsigned long gCR_offN = 0;

static CGPoint cr_clamp(CGPoint p) {
    gCR_offN++;
    if (gCR_offN <= 10 || (gCR_offN % 120) == 0) {
        BHLog(@"[BHCityRemove] samecity tag=076ALBUMCITY1 offset x=%.1f->0 n=%lu", p.x, gCR_offN);
    }
    return CGPointMake(0.0, p.y);
}

static void cr_setContentOffset(id self, SEL _cmd, CGPoint p) {
    CGPoint out = BHSwitchEnabled(BHKeyNoSameCityAd) ? cr_clamp(p) : p;
    if (gCROrigSetOffset) gCROrigSetOffset(self, _cmd, out);
}

static void cr_setContentOffsetAnimated(id self, SEL _cmd, CGPoint p, BOOL a) {
    CGPoint out = BHSwitchEnabled(BHKeyNoSameCityAd) ? cr_clamp(p) : p;
    if (gCROrigSetOffsetAnim) gCROrigSetOffsetAnim(self, _cmd, out, a);
}

#pragma mark - 安装

void BHCityRemoveInstall(void) {
    BHLog(@"[BHCityRemove] install begin build=076ALBUMCITY1 cityKey=%@", BHKeyNoSameCityAd);

    CRInstall(@"BDNearbyBViewController", @"p_removeSameCityFromLocalIndexTab", @"v@:",
              (IMP)cr_removeSameCity, (IMP *)&gCROrigRemove, @"city.p_removeSameCityFromLocalIndexTab");
    CRInstall(@"BDNearbyMakeFriendsController", @"switchToSubpage:", @"v@:@",
              (IMP)cr_switchToSubpage, (IMP *)&gCROrigSwitchSub, @"city.switchToSubpage(guard)");
    CRInstall(@"BDNearbyScrollView", @"setContentOffset:", @"v@:{CGPoint=dd}",
              (IMP)cr_setContentOffset, (IMP *)&gCROrigSetOffset, @"city.setContentOffset(clamp)");
    CRInstall(@"BDNearbyScrollView", @"setContentOffset:animated:", @"v@:{CGPoint=dd}B",
              (IMP)cr_setContentOffsetAnimated, (IMP *)&gCROrigSetOffsetAnim, @"city.setContentOffset:animated(clamp)");

    BHLog(@"[BHCityRemove] install end tag=076ALBUMCITY1");
}
