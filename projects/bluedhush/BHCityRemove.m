//
//  BHCityRemove.m — 同城页去除（build 076ALBUMCITY10）
//
//  EXP3 真机：能进不去、但启动时城市入口先显示几秒再消失（晚补丁可见）。
//
//  EXP4 找到真正的源头（静态实据）：
//    BDNearbyBViewController -p_initData（0x10001ec38）里：
//      ① setLocalIndexTab:(indexing_top_bar 的副本)
//      ② 读 +[BDConfig… ABTest_SameCityMoveToDiscoveryExperiment] → **cbz 直接跳过**
//      ③ 调用 -p_removeSameCityFromLocalIndexTab（0x10001ecdc）
//      → 即「同城 tab 摘除」本来就是在**建页最开始**跑的，只要 AB 开关为真。
//  EXP3 之所以是先显示后消失：它的兜底（switchToSubpage 拦 + scrollView 手势/偏移）是事后补丁，
//  但源头 p_removeSameCityFromLocalIndexTab 我们也没在 initData 阶段抢到时机。
//
//  本轮做法：hook -p_initData，在 orig **之后立刻**调一次 p_removeSameCityFromLocalIndexTab，
//  与宿主自己的调用点同一阶段（还在建页，没上屏）→ 入口从一开始就不出现，不闪。
//  另外保留 EXP3 的三道兜底（手势 / 偏移 / 点击入口 / 死方法钩）。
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

#pragma mark - ⓪ 建页阶段就摘掉同城 tab（本轮新增，治"先显示后消失"）

static void (*gCROrigInitData)(id, SEL) = NULL;
static unsigned long gCR_initN = 0;

static void cr_initData(id self, SEL _cmd) {
    if (gCROrigInitData) gCROrigInitData(self, _cmd);
    if (!BHSwitchEnabled(BHKeyNoSameCityAd)) return;
    SEL rm = NSSelectorFromString(@"p_removeSameCityFromLocalIndexTab");
    if (![self respondsToSelector:rm]) {
        if (gCR_initN < 3) BHLog(@"[BHCityRemove] samecity v49 initData: method absent");
        return;
    }
    // 与宿主自己的调用点同一阶段（还在建页，没上屏）
    @try {
        ((void (*)(id, SEL))objc_msgSend)(self, rm);
        gCR_initN++;
        if (gCR_initN <= 5) {
            BHLog(@"[BHCityRemove] samecity v49 initData early-remove n=%lu", gCR_initN);
        }
    } @catch (__unused NSException *e) {}
}

static void cr_hideCityViewsInstall(UIView *self, const char *where);   // 前置声明（EXP9）

#pragma mark - ⓪b 更早时机：viewDidLoad / p_initUI 也摘一次（EXP8）

static void (*gCROrigViewDidLoad)(id, SEL) = NULL;
static void (*gCROrigInitUI)(id, SEL) = NULL;
static unsigned long gCR_earlyN = 0;

static void cr_tryRemove(id self, const char *where) {
    if (!BHSwitchEnabled(BHKeyNoSameCityAd)) return;
    SEL rm = NSSelectorFromString(@"p_removeSameCityFromLocalIndexTab");
    if (![self respondsToSelector:rm]) return;
    @try {
        ((void (*)(id, SEL))objc_msgSend)(self, rm);
        gCR_earlyN++;
        if (gCR_earlyN <= 6) {
            BHLog(@"[BHCityRemove] samecity v49 early-remove@%s n=%lu", where, gCR_earlyN);
        }
    } @catch (__unused NSException *e) {}
}

static void cr_viewDidLoad(id self, SEL _cmd) {
    if (gCROrigViewDidLoad) gCROrigViewDidLoad(self, _cmd);
    cr_tryRemove(self, "viewDidLoad");
    cr_hideCityViewsInstall((UIView *)self, "viewDidLoad");
}

static void (*gCROrigWillAppear)(id, SEL, BOOL) = NULL;
static void (*gCROrigLayout)(id, SEL) = NULL;
static void cr_willAppear(id self, SEL _cmd, BOOL a) {
    if (gCROrigWillAppear) gCROrigWillAppear(self, _cmd, a);
    BHLog(@"[BHCityRemove] samecity v49 hit hook=viewWillAppear switch=%d action=remove+hide", BHSwitchEnabled(BHKeyNoSameCityAd)?1:0);
    cr_tryRemove(self, "viewWillAppear");
    cr_hideCityViewsInstall((UIView *)self, "viewWillAppear");
}
static void cr_layout(id self, SEL _cmd) {
    if (gCROrigLayout) gCROrigLayout(self, _cmd);
    static unsigned long sN=0; if(++sN<=3) BHLog(@"[BHCityRemove] samecity v49 hit hook=viewDidLayoutSubviews switch=%d action=remove+hide n=%lu", BHSwitchEnabled(BHKeyNoSameCityAd)?1:0, sN);
    cr_tryRemove(self, "viewDidLayoutSubviews");
    cr_hideCityViewsInstall((UIView *)self, "viewDidLayoutSubviews");
}
static void cr_initUI(id self, SEL _cmd) {
    if (gCROrigInitUI) gCROrigInitUI(self, _cmd);
    cr_tryRemove(self, "p_initUI");
    cr_hideCityViewsInstall((UIView *)self, "p_initUI");
}

#pragma mark - ⓪c 视图层兜底：同城入口视图一出现就隐藏（EXP9）

// EXP8 真机：同城页"进去一直显示，点一下/滑一下才消失"→ 说明 tab 视图挂着，要到交互才被宿主清掉。
// 这里在视图层再兜一层：类名含 SameCity/City 的 tab 文案/按钮，门控开时直接 hidden。
static void cr_hideCityViews(UIView *root, int depth) {
    if (!root || depth > 6) return;
    for (UIView *v in root.subviews) {
        @try {
            NSString *cn = NSStringFromClass([v class]);
            BOOL hit = NO;
            if ([cn containsString:@"SameCity"] || [cn containsString:@"CityTab"] ||
                [cn containsString:@"CitySwitch"]) hit = YES;
            if (!hit && [v isKindOfClass:[UILabel class]]) {
                NSString *t = ((UILabel *)v).text;
                if (t.length && [t containsString:@"同城"]) hit = YES;
            }
            if (!hit && [v isKindOfClass:[UIButton class]]) {
                NSString *t = ((UIButton *)v).currentTitle ?: ((UIButton *)v).titleLabel.text;
                if (t.length && [t containsString:@"同城"]) hit = YES;
            }
            if (hit && !v.hidden) {
                v.hidden = YES;
                BHLog(@"[BHCityRemove] v60 samecity hide-view cls=%@ where=nav-or-view", cn);
            }
        } @catch (__unused NSException *e) {}
        cr_hideCityViews(v, depth + 1);
    }
}

static void cr_hideCityViewsInstall(UIView *self, const char *where) {
    if (!BHSwitchEnabled(BHKeyNoSameCityAd)) return;
    @try {
        UIView *header = nil;
        SEL hs = NSSelectorFromString(@"emptyHeader");
        if ([self respondsToSelector:hs]) header = ((id (*)(id, SEL))objc_msgSend)(self, hs);
        if (header) cr_hideCityViews(header, 0);
        cr_hideCityViews(self, 0);
        // EXP59: same-city tab lives in navigationItem.titleView (BDNewNavigationTitleView),
        // outside VC.view subtree; previous hide scan missed it and it hung on first screen.
        if ([self isKindOfClass:[UIViewController class]]) {
            UIViewController *vc = (UIViewController *)self;
            if (vc.navigationItem.titleView) cr_hideCityViews(vc.navigationItem.titleView, 0);
            if (vc.navigationController.navigationBar) cr_hideCityViews(vc.navigationController.navigationBar, 0);
            // Hide the second tab button in the nearby title view (city tab next to 交友).
            UIView *tv = vc.navigationItem.titleView;
            if (tv && [NSStringFromClass([tv class]) containsString:@"BDNewNavigationTitleView"]) {
                NSMutableArray *btns=[NSMutableArray array];
                NSMutableArray *stack=[NSMutableArray arrayWithObject:tv];
                while(stack.count){ UIView *v=[stack lastObject]; [stack removeLastObject];
                    if([v isKindOfClass:[UIButton class]] && v!=tv) [btns addObject:v];
                    for(UIView *sv in v.subviews)[stack addObject:sv]; }
                [btns sortUsingComparator:^NSComparisonResult(UIView *a, UIView *b){
                    CGRect fa=[a convertRect:a.bounds toView:tv], fb=[b convertRect:b.bounds toView:tv];
                    return fa.origin.x<fb.origin.x?NSOrderedAscending:(fa.origin.x>fb.origin.x?NSOrderedDescending:NSOrderedSame); }];
                if(btns.count>=2){ UIView *cityBtn=btns[1]; if(!cityBtn.hidden){ cityBtn.hidden=YES;
                    BHLog(@"[BHCityRemove] v60 samecity title-tab hidden btns=%lu frame=%@",(unsigned long)btns.count,NSStringFromCGRect(cityBtn.frame)); } }
            }
        }
    } @catch (__unused NSException *e) {}
}

#pragma mark - ① 手势：自家 pan 手势返 NO

static BOOL (*gCROrigGestureBegin)(id, SEL, UIGestureRecognizer *) = NULL;
static unsigned long gCR_gestN = 0;

static BOOL cr_gestureShouldBegin(id self, SEL _cmd, UIGestureRecognizer *g) {
    // 076ALBUMCITY10 §2：照片左右滑同为横向 UIScrollView pan，任务书要求「原版做法」，
    // 这里把拦横向 pan 这件事改成只有「滑动」开关关掉时才做（默认关 → 完全不拦）。
    if (BHSwitchEnabled(BHKeyNoSameCityAd) && !BHSwitchEnabled(BHKeyPhotoSwipeFix)) {
        @try {
            UIScrollView *sv = (UIScrollView *)self;
            if ([g isKindOfClass:[UIPanGestureRecognizer class]] && g == sv.panGestureRecognizer) {
                gCR_gestN++;
                if (gCR_gestN <= 10 || (gCR_gestN % 60) == 0) {
                    BHLog(@"[BHCityRemove] samecity v49 gesture blocked n=%lu", gCR_gestN);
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
        BHLog(@"[BHCityRemove] samecity v49 offset x=%.1f->0 n=%lu", p.x, gCR_offN);
    }
    return CGPointMake(0.0, p.y);
}

static void cr_setContentOffset(id self, SEL _cmd, CGPoint p) {
    CGPoint out = (BHSwitchEnabled(BHKeyNoSameCityAd) && !BHSwitchEnabled(BHKeyPhotoSwipeFix)) ? cr_clamp(p) : p;
    if (gCROrigSetOffset) gCROrigSetOffset(self, _cmd, out);
}

static void cr_setContentOffsetAnimated(id self, SEL _cmd, CGPoint p, BOOL a) {
    CGPoint out = (BHSwitchEnabled(BHKeyNoSameCityAd) && !BHSwitchEnabled(BHKeyPhotoSwipeFix)) ? cr_clamp(p) : p;
    if (gCROrigSetOffsetAnim) gCROrigSetOffsetAnim(self, _cmd, out, a);
}

#pragma mark - ③ 点击入口拦

static void (*gCROrigSwitchSub)(id, SEL, id) = NULL;

static void cr_switchToSubpage(id self, SEL _cmd, id sender) {
    if (BHSwitchEnabled(BHKeyNoSameCityAd)) {
        BHLog(@"[BHCityRemove] samecity v49 switchToSubpage blocked cls=%@", NSStringFromClass([self class]));
        return;
    }
    if (gCROrigSwitchSub) gCROrigSwitchSub(self, _cmd, sender);
}

#pragma mark - ④ 宿主自带移除方法（被 ⓪ 主动调用）

static void (*gCROrigRemove)(id, SEL) = NULL;
static unsigned long gCR_removeN = 0;

static void cr_removeSameCity(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyNoSameCityAd)) {
        gCR_removeN++;
        if (gCR_removeN <= 20 || (gCR_removeN % 60) == 0) {
            BHLog(@"[BHCityRemove] samecity v49 remove n=%lu cls=%@",
                  gCR_removeN, NSStringFromClass([self class]));
        }
    }
    if (gCROrigRemove) gCROrigRemove(self, _cmd);
}

static void (*gCROrigRefreshUI)(id, SEL) = NULL;

static void cr_refreshUI(id self, SEL _cmd) {
    if (gCROrigRefreshUI) gCROrigRefreshUI(self, _cmd);
    cr_hideCityViewsInstall((UIView *)self, "refreshUI");
}


#pragma mark - EXP56 呼唤欢迎浮层 + 同城源头
// Evidence: screenshot WKCompositingView full-screen H5 (欢迎来到/用呼唤/立即体验+20%曝光);
// host BDIndexPageCoversManager showFloatingLayerAfterNearbyPageShown (B@:) is the nearby-page
// floating-layer entry (original Purify hooks it + p_showFloatingLayerAds:); blocking here keeps
// top bar/entry from being covered/hidden behind the presented web layer.
static BOOL (*gCROrigFloatAfter)(id, SEL) = NULL;
static BOOL cr_floatAfter(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyNoNearbyAd)) {
        BHLog(@"[BHCityRemove] v60 welcome floating blocked hook=showFloatingLayerAfterNearbyPageShown");
        return NO;
    }
    return gCROrigFloatAfter ? gCROrigFloatAfter(self, _cmd) : NO;
}
static void (*gCROrigFloatAds)(id, SEL, id, id, id) = NULL;
static void cr_floatAds(id self, SEL _cmd, id model, id image, id finished) {
    if (BHSwitchEnabled(BHKeyNoNearbyAd)) {
        BHLog(@"[BHCityRemove] v60 welcome floating blocked hook=p_showFloatingLayerAds modelCls=%@", model?NSStringFromClass([model class]):@"-");
        if (finished) { void (^fin)(void) = finished; fin(); }
        return;
    }
    if (gCROrigFloatAds) gCROrigFloatAds(self, _cmd, model, image, finished);
}
static void (*gCROrigFloatALink)(id, SEL, id, id, id, id) = NULL;
static void cr_floatALink(id self, SEL _cmd, id model, id image, id extro, id finished) {
    if (BHSwitchEnabled(BHKeyNoNearbyAd)) {
        BHLog(@"[BHCityRemove] v60 welcome floating blocked hook=p_showALinkFloatingLayerAds modelCls=%@", model?NSStringFromClass([model class]):@"-");
        if (finished) { void (^fin)(void) = finished; fin(); }
        return;
    }
    if (gCROrigFloatALink) gCROrigFloatALink(self, _cmd, model, image, extro, finished);
}
// Same-city source: BDNewFindListViewController p_sameCityShow (B@:) decides city tab visibility.
// EXP59 source: host p_initData reads +[BDABTestManager ABTest_SameCityMoveToDiscoveryExperiment];
// true -> host itself calls p_removeSameCityFromLocalIndexTab during page construction.
static BOOL (*gCROrigSameCityAB)(id, SEL) = NULL;
static BOOL cr_sameCityAB(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyNoSameCityAd)) {
        static unsigned long sN=0; if(++sN<=5) BHLog(@"[BHCityRemove] v60 samecity AB forced=1 n=%lu", sN);
        return YES;
    }
    return gCROrigSameCityAB ? gCROrigSameCityAB(self, _cmd) : NO;
}
static BOOL (*gCROrigSameCityShow)(id, SEL) = NULL;
static BOOL cr_sameCityShow(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyNoSameCityAd)) {
        static unsigned long sN=0; if(++sN<=5) BHLog(@"[BHCityRemove] v60 samecity source blocked hook=p_sameCityShow n=%lu", sN);
        return NO;
    }
    return gCROrigSameCityShow ? gCROrigSameCityShow(self, _cmd) : NO;
}
// v60 source: same-city dynamic page must never join nearby tabs (original: never appears at launch).
// Evidence: BDNearbyDynamicPageViewController (same-city dynamic, _light) + BDNearbyBViewController
// p_addChildViewControllers / dynamicIndex / localIndexTab (class table). EXP59 hooks installed
// 1.5s after ctor, host had already built the page (initData/viewDidLoad hits=0, only layout).
static void (*gCROrigAddChild)(id, SEL, id) = NULL;
static void cr_addChild(id self, SEL _cmd, id child) {
    NSString *cn = child ? NSStringFromClass([child class]) : @"-";
    if (BHSwitchEnabled(BHKeyNoSameCityAd) && [cn isEqualToString:@"BDNearbyDynamicPageViewController"]) {
        BHLog(@"[BHCityRemove] v60 samecity child blocked cls=%@ parent=%@", cn, NSStringFromClass([self class]));
        return;
    }
    if (gCROrigAddChild) gCROrigAddChild(self, _cmd, child);
}
static void cr_purgeDynamicChild(id self, const char *where) {
    if (!BHSwitchEnabled(BHKeyNoSameCityAd) || ![self isKindOfClass:[UIViewController class]]) return;
    @try {
        for (UIViewController *ch in [((UIViewController *)self).childViewControllers copy]) {
            if ([NSStringFromClass([ch class]) isEqualToString:@"BDNearbyDynamicPageViewController"]) {
                [ch willMoveToParentViewController:nil];
                [ch.view removeFromSuperview];
                [ch removeFromParentViewController];
                BHLog(@"[BHCityRemove] v60 samecity child purged where=%s", where);
            }
        }
    } @catch (__unused NSException *e) {}
}
static void (*gCROrigAddChildren)(id, SEL) = NULL;
static void cr_addChildren(id self, SEL _cmd) {
    if (gCROrigAddChildren) gCROrigAddChildren(self, _cmd);
    cr_purgeDynamicChild(self, "p_addChildViewControllers");
    cr_tryRemove(self, "p_addChildViewControllers");
    BHLog(@"[BHCityRemove] v60 samecity addChildren done children=%lu", (unsigned long)((UIViewController *)self).childViewControllers.count);
}
static void (*gCROrigSetLocalTab)(id, SEL, id) = NULL;
static void cr_setLocalIndexTab(id self, SEL _cmd, id tab) {
    id useTab = tab;
    if (BHSwitchEnabled(BHKeyNoSameCityAd) && [tab isKindOfClass:[NSArray class]]) {
        NSMutableArray *keep = [NSMutableArray array];
        for (id e in tab) {
            NSString *desc = [e description] ?: @"";
            BOOL city = [desc containsString:@"同城"] || [desc containsString:@"SameCity"] || [desc containsString:@"BDNearbyDynamicPage"];
            BHLog(@"[BHCityRemove] v60 samecity localIndexTab entry cls=%@ city=%d", NSStringFromClass([e class]), city?1:0);
            if (!city) [keep addObject:e];
        }
        if (keep.count != ((NSArray *)tab).count) {
            BHLog(@"[BHCityRemove] v60 samecity localIndexTab filtered %lu->%lu", (unsigned long)((NSArray *)tab).count, (unsigned long)keep.count);
            useTab = keep;
        }
    }
    if (gCROrigSetLocalTab) gCROrigSetLocalTab(self, _cmd, useTab);
    cr_tryRemove(self, "setLocalIndexTab");
    cr_hideCityViewsInstall((UIView *)self, "setLocalIndexTab");
}

#pragma mark - 安装

void BHCityRemoveInstall(void) {
    static BOOL sInstalled = NO;
    if (sInstalled) { BHLog(@"[BHCityRemove] v60 install skipped already-installed"); return; }
    sInstalled = YES;
    BHLog(@"[BHCityRemove] install begin build=076ALBUMCITY65 cityKey=%@", BHKeyNoSameCityAd);

    CRInstall(@"BDNearbyBViewController", @"viewDidLoad", @"v@:", (IMP)cr_viewDidLoad, (IMP *)&gCROrigViewDidLoad, @"city.viewDidLoad(early remove)");
    CRInstall(@"BDNearbyBViewController", @"viewWillAppear:", @"v@:B", (IMP)cr_willAppear, (IMP *)&gCROrigWillAppear, @"city.viewWillAppear(early remove)");
    CRInstall(@"BDNearbyBViewController", @"viewDidLayoutSubviews", @"v@:", (IMP)cr_layout, (IMP *)&gCROrigLayout, @"city.viewDidLayoutSubviews(early remove)");
    CRInstall(@"BDNearbyBViewController", @"p_initUI", @"v@:", (IMP)cr_initUI, (IMP *)&gCROrigInitUI, @"city.p_initUI(early remove)");
    CRInstall(@"BDNearbyBViewController", @"p_initData", @"v@:", (IMP)cr_initData, (IMP *)&gCROrigInitData, @"city.p_initData(early remove)");
    CRInstall(@"BDNearbyBViewController", @"p_removeSameCityFromLocalIndexTab", @"v@:",
              (IMP)cr_removeSameCity, (IMP *)&gCROrigRemove, @"city.p_removeSameCityFromLocalIndexTab");
    CRInstall(@"BDNearbyScrollView", @"gestureRecognizerShouldBegin:", @"B@:@",
              (IMP)cr_gestureShouldBegin, (IMP *)&gCROrigGestureBegin, @"city.gestureRecognizerShouldBegin");
    CRInstall(@"BDNearbyScrollView", @"setContentOffset:", @"v@:{CGPoint=dd}",
              (IMP)cr_setContentOffset, (IMP *)&gCROrigSetOffset, @"city.setContentOffset(clamp)");
    CRInstall(@"BDNearbyScrollView", @"setContentOffset:animated:", @"v@:{CGPoint=dd}B",
              (IMP)cr_setContentOffsetAnimated, (IMP *)&gCROrigSetOffsetAnim, @"city.setContentOffset:animated(clamp)");
    Class topFix = NSClassFromString(@"BDNearbyTopFixView");
    CRInstall(topFix, @"refreshUI", @"v@:", (IMP)cr_refreshUI, (IMP *)&gCROrigRefreshUI, @"city.refreshUI(hide-view)");
    CRInstall(@"BDNearbyMakeFriendsController", @"switchToSubpage:", @"v@:@",
              (IMP)cr_switchToSubpage, (IMP *)&gCROrigSwitchSub, @"city.switchToSubpage(guard)");

    CRInstall(@"BDIndexPageCoversManager", @"showFloatingLayerAfterNearbyPageShown", @"B@:", (IMP)cr_floatAfter, (IMP *)&gCROrigFloatAfter, @"welcome.showFloatingLayerAfterNearbyPageShown");
    CRInstall(@"BDIndexPageCoversManager", @"p_showFloatingLayerAds:image:finished:", @"v@:@@@?", (IMP)cr_floatAds, (IMP *)&gCROrigFloatAds, @"welcome.p_showFloatingLayerAds");
    CRInstall(@"BDIndexPageCoversManager", @"p_showALinkFloatingLayerAds:image:extroInfo:finished:", @"v@:@@@@?", (IMP)cr_floatALink, (IMP *)&gCROrigFloatALink, @"welcome.p_showALinkFloatingLayerAds");
    { Class abCls=NSClassFromString(@"BDABTestManager"); SEL abSel=NSSelectorFromString(@"ABTest_SameCityMoveToDiscoveryExperiment");
      Method abM=abCls?class_getClassMethod(abCls,abSel):NULL;
      if(abM){ gCROrigSameCityAB=(BOOL(*)(id,SEL))method_getImplementation(abM); method_setImplementation(abM,(IMP)cr_sameCityAB);
        BHLog(@"[BHCityRemove] install city.ABTest_SameCityMoveToDiscoveryExperiment installed=1"); }
      else BHLog(@"[BHCityRemove] install city.ABTest_SameCityMoveToDiscoveryExperiment installed=0"); }
    CRInstall(@"BDNewFindListViewController", @"p_sameCityShow", @"B@:", (IMP)cr_sameCityShow, (IMP *)&gCROrigSameCityShow, @"city.p_sameCityShow(source)");
    CRInstall(@"BDNearbyBViewController", @"setLocalIndexTab:", @"v@:@", (IMP)cr_setLocalIndexTab, (IMP *)&gCROrigSetLocalTab, @"city.setLocalIndexTab(early remove)");
    CRInstall(@"BDNearbyBViewController", @"p_addChildViewControllers", @"v@:", (IMP)cr_addChildren, (IMP *)&gCROrigAddChildren, @"city.p_addChildViewControllers(source)");
    { // subclass-only override of addChildViewController: (class_addMethod, never touch UIViewController)
      Class bc = NSClassFromString(@"BDNearbyBViewController"); SEL ac = NSSelectorFromString(@"addChildViewController:");
      Method sup = bc ? class_getInstanceMethod([UIViewController class], ac) : NULL;
      if (bc && sup) { gCROrigAddChild = (void (*)(id, SEL, id))method_getImplementation(sup);
        BOOL added = class_addMethod(bc, ac, (IMP)cr_addChild, method_getTypeEncoding(sup));
        BHLog(@"[BHCityRemove] install city.addChildViewController(source) added=%d", added?1:0); }
      else BHLog(@"[BHCityRemove] install city.addChildViewController(source) added=0"); }
    BHLog(@"[BHCityRemove] install end tag=076ALBUMCITY65");
}