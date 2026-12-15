//
//  BHCityRemove.m — 同城页去除（build 076ALBUMCITY2）
//
//  EXP1 没生效的原因（本轮静态核实，已闭合）：
//    ① 宿主自带 BDNearbyBViewController -p_removeSameCityFromLocalIndexTab（0x100ae0a48）在 7.50.3 里
//       **没有任何调用方**（bl 扫描 0 命中、selref 引用 0 命中）——它是死代码，钩它永远不会触发。
//       它就算被调用也只改 localIndexTab 模型（default_show==2 的项跳过），不动页容器/宽 880/手势。
//    ② 左滑进同城走的是分页器 BDNearbyScrollView 的 pan 手势 + setContentOffset，
//       不经过 switchToSubpage（那是点击入口的路径），所以 EXP1 只拦 switchToSubpage 也拦不住滑。
//
//  本轮做法（参考 BluedEnhancer 2.20.3 的双保险，但门控换成我们的开关）：
//    ① BDNearbyScrollView -gestureRecognizerShouldBegin: 门控开时对**自家 pan 手势**返回 NO（禁左滑/右滑切页）
//    ② BDNearbyScrollView -setContentOffset:/setContentOffset:animated: 门控开时把 x 钳回 0（挡程序化切页）
//    ③ BDNearbyMakeFriendsController -switchToSubpage: 拦点击入口（保留 EXP1 兜底）
//    ④ p_removeSameCityFromLocalIndexTab 仍钩（若宿主将来在别的版本里调用，一样生效）
//  开关沿用 BHSwitch_no_samecity_ad（「去广」球里的「同城」）；关时四条全部原样透传。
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

#pragma mark - ① 手势：自家 pan 手势返 NO

static BOOL (*gCROrigGestureBegin)(id, SEL, UIGestureRecognizer *) = NULL;
static unsigned long gCR_gestN = 0;

static BOOL cr_gestureShouldBegin(id self, SEL _cmd, UIGestureRecognizer *g) {
    if (BHSwitchEnabled(BHKeyNoSameCityAd)) {
        @try {
            UIScrollView *sv = (UIScrollView *)self;
            if ([g isKindOfClass:[UIPanGestureRecognizer class]] && g == sv.panGestureRecognizer) {
                gCR_gestN++;
                if (gCR_gestN <= 10 || (gCR_gestN % 60) == 0) {
                    BHLog(@"[BHCityRemove] samecity tag=076ALBUMCITY2 gesture blocked n=%lu", gCR_gestN);
                }
                return NO;
            }
        } @catch (__unused NSException *e) {}
    }
    return gCROrigGestureBegin ? gCROrigGestureBegin(self, _cmd, g) : YES;
}

#pragma mark - ② 偏移 x 钳 0

static void (*gCROrigSetOffset)(id, SEL, CGPoint) = NULL;
static void (*gCROrigSetOffsetAnim)(id, SEL, CGPoint, BOOL) = NULL;
static unsigned long gCR_offN = 0;

static CGPoint cr_clamp(CGPoint p) {
    gCR_offN++;
    if (gCR_offN <= 10 || (gCR_offN % 120) == 0) {
        BHLog(@"[BHCityRemove] samecity tag=076ALBUMCITY2 offset x=%.1f->0 n=%lu", p.x, gCR_offN);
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

#pragma mark - ③ 点击入口拦

static void (*gCROrigSwitchSub)(id, SEL, id) = NULL;

static void cr_switchToSubpage(id self, SEL _cmd, id sender) {
    if (BHSwitchEnabled(BHKeyNoSameCityAd)) {
        BHLog(@"[BHCityRemove] samecity tag=076ALBUMCITY2 switchToSubpage blocked cls=%@", NSStringFromClass([self class]));
        return;
    }
    if (gCROrigSwitchSub) gCROrigSwitchSub(self, _cmd, sender);
}

#pragma mark - ④ 宿主自带移除方法（7.50.3 无调用方，留着备用）

static void (*gCROrigRemove)(id, SEL) = NULL;
static unsigned long gCR_removeN = 0;

static void cr_removeSameCity(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyNoSameCityAd)) {
        gCR_removeN++;
        if (gCR_removeN <= 20 || (gCR_removeN % 60) == 0) {
            BHLog(@"[BHCityRemove] samecity tag=076ALBUMCITY2 remove n=%lu cls=%@",
                  gCR_removeN, NSStringFromClass([self class]));
        }
    }
    if (gCROrigRemove) gCROrigRemove(self, _cmd);
}

#pragma mark - 安装

void BHCityRemoveInstall(void) {
    BHLog(@"[BHCityRemove] install begin build=076ALBUMCITY2 cityKey=%@", BHKeyNoSameCityAd);

    CRInstall(@"BDNearbyScrollView", @"gestureRecognizerShouldBegin:", @"B@:@",
              (IMP)cr_gestureShouldBegin, (IMP *)&gCROrigGestureBegin, @"city.gestureRecognizerShouldBegin");
    CRInstall(@"BDNearbyScrollView", @"setContentOffset:", @"v@:{CGPoint=dd}",
              (IMP)cr_setContentOffset, (IMP *)&gCROrigSetOffset, @"city.setContentOffset(clamp)");
    CRInstall(@"BDNearbyScrollView", @"setContentOffset:animated:", @"v@:{CGPoint=dd}B",
              (IMP)cr_setContentOffsetAnimated, (IMP *)&gCROrigSetOffsetAnim, @"city.setContentOffset:animated(clamp)");
    CRInstall(@"BDNearbyMakeFriendsController", @"switchToSubpage:", @"v@:@",
              (IMP)cr_switchToSubpage, (IMP *)&gCROrigSwitchSub, @"city.switchToSubpage(guard)");
    CRInstall(@"BDNearbyBViewController", @"p_removeSameCityFromLocalIndexTab", @"v@:",
              (IMP)cr_removeSameCity, (IMP *)&gCROrigRemove, @"city.p_removeSameCityFromLocalIndexTab");

    BHLog(@"[BHCityRemove] install end tag=076ALBUMCITY2");
}