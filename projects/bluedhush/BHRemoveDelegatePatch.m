// BHRemoveDelegatePatch.m — 074 REV3
//
// REV2 三个残留缺陷的修法：
//   ① 子类实例原实现丢了：patch 落点改为「定义方类」，orig 按定义方类存；
//      查找改为沿 superclass 链走（BHOrigIMPForInstance），子类实例也能查到基类存的那份。
//      子类继承已 patch 父类 → 仍 skip 不重复 patch，但运行时能查到 orig，不再 NULL。
//   ② 单开关关闭恢复不了：缓存在 BHRemove.m，逐行带开关类别（见那边）。
//   ③ 缓存脏条目：BHRemove.m 的 willDisplay 里做自我清理。
//   ④ 首屏触发器滚动中不消耗：BHRemove.m 的 BHKickRelayoutIfNeeded 里，滚动中直接 return 且不更新计数。
//
#import "BHRemove.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>
#import <UIKit/UIKit.h>
extern void BHLog(NSString *fmt, ...);

// 原实现：key 为 "定义方类名::selector"
static NSMapTable<NSString *, NSValue *> *gBHOrigIMPs = nil;
static NSMutableSet<NSString *> *gBHPatchedClasses = nil;

static NSString *BHOrigKey(Class defCls, SEL sel) {
    return [NSString stringWithFormat:@"%@::%@", NSStringFromClass(defCls), NSStringFromSelector(sel)];
}

// 找真正定义这个方法（拥有 class_getInstanceMethod 且不在父类出现重复 IMP 的最具体类）的类
static Class BHDefiningClass(Class cls, SEL sel) {
    Class def = cls;
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return Nil;
    IMP target = method_getImplementation(m);
    // 沿 superclass 走到第一个方法表里直接拥有该 sel 的类
    for (Class k = cls; k && k != [NSObject class]; k = class_getSuperclass(k)) {
        unsigned int n = 0;
        Method *ms = class_copyMethodList(k, &n);
        BOOL owns = NO;
        for (unsigned int i = 0; i < n; i++) {
            if (method_getName(ms[i]) == sel) { owns = YES; break; }
        }
        if (ms) free(ms);
        if (owns) { def = k; break; }
    }
    (void)target;
    return def;
}

// 运行时查找 orig：先按定义方类找，再沿 superclass 链找（子类实例走这条）
static IMP BHOrigIMPForInstance(id obj, SEL sel) {
    if (!gBHOrigIMPs) return NULL;
    Class k = [obj class];
    for (; k && k != [NSObject class]; k = class_getSuperclass(k)) {
        NSValue *v = [gBHOrigIMPs objectForKey:BHOrigKey(k, sel)];
        if (v) return [v pointerValue];
    }
    return NULL;
}

static void BHStoreOrig(Class defCls, SEL sel, IMP imp) {
    if (!gBHOrigIMPs) gBHOrigIMPs = [NSMapTable strongToStrongObjectsMapTable];
    [gBHOrigIMPs setObject:[NSValue valueWithPointer:imp] forKey:BHOrigKey(defCls, sel)];
}

static BOOL BHHostPageClass(NSString *name) {
    if (!name.length) return NO;
    return [name containsString:@"BDNearby"] ||
           [name containsString:@"BDSession"] ||
           [name containsString:@"BDMine"] ||
           [name containsString:@"BDChat"];
}

#pragma mark - UITableView delegate

// §3.2 比 willDisplay 更早介入：cellForRowAtIndexPath 里先把目标行 hidden（不等 willDisplay）
// REV7 §1.1：与其它 5 个 handler 一致，取 orig 走 BHOrigIMPForInstance（按定义方类存、沿父类链查）。
// 不再用文件级全局指针（那是 REV1 缺陷 #1 的翻版，恒为 NULL → 返回 nil cell → UIKit 抛异常）。
static BOOL gIn_cellForRow = NO;
static id bh_table_cellForRow(id self, SEL _cmd, UITableView *tv, NSIndexPath *ip) {
    if (gIn_cellForRow) { BHLog(@"[BHRemove] reentrancy blocked tableView:cellForRowAtIndexPath:"); return nil; }
    gIn_cellForRow = YES;
    IMP o = BHOrigIMPForInstance(self, _cmd);
    id cell = nil;
    @try {
        if (!o) {
            BHLog(@"[BHRemove] cellForRow: no orig on %@", NSStringFromClass([self class]));
        } else {
            cell = ((id (*)(id, SEL, UITableView *, NSIndexPath *))o)(self, _cmd, tv, ip);
            if (cell) [BHRemove handleTableCell:cell indexPath:ip container:tv];
        }
    } @finally { gIn_cellForRow = NO; }
    return cell;
}

static BOOL gIn_willDisplay = NO;
static void bh_table_willDisplay(id self, SEL _cmd, UITableView *tv, UITableViewCell *cell, NSIndexPath *ip) {
    if (gIn_willDisplay) { BHLog(@"[BHRemove] reentrancy blocked tableView:willDisplayCell:"); return; }
    gIn_willDisplay = YES;
    IMP o = BHOrigIMPForInstance(self, _cmd);
    @try {
        if (o) ((void (*)(id, SEL, UITableView *, UITableViewCell *, NSIndexPath *))o)(self, _cmd, tv, cell, ip);
        [BHRemove handleTableCell:cell indexPath:ip container:tv];
    } @finally { gIn_willDisplay = NO; }
}

static BOOL gIn_heightRow = NO;
static CGFloat bh_table_heightRow(id self, SEL _cmd, UITableView *tv, NSIndexPath *ip) {
    if (gIn_heightRow) { BHLog(@"[BHRemove] reentrancy blocked tableView:heightForRowAtIndexPath:"); return 0.0; }
    gIn_heightRow = YES;
    IMP o = BHOrigIMPForInstance(self, _cmd);
    CGFloat r = 0.0;
    @try {
        if ([BHRemove isTargetIndexPath:ip container:tv]) {
            r = 0.0;
        } else {
            r = o ? ((CGFloat (*)(id, SEL, UITableView *, NSIndexPath *))o)(self, _cmd, tv, ip)
                  : tv.rowHeight;
        }
    } @finally { gIn_heightRow = NO; }
    return r;
}

#pragma mark - UICollectionView delegate

static BOOL gIn_collWillDisplay = NO;
static void bh_coll_willDisplay(id self, SEL _cmd, UICollectionView *cv, UICollectionViewCell *cell, NSIndexPath *ip) {
    if (gIn_collWillDisplay) { BHLog(@"[BHRemove] reentrancy blocked collectionView:willDisplayCell:"); return; }
    gIn_collWillDisplay = YES;
    @try {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    if (o) ((void (*)(id, SEL, UICollectionView *, UICollectionViewCell *, NSIndexPath *))o)(self, _cmd, cv, cell, ip);
    [BHRemove handleCollectionCell:cell indexPath:ip container:cv];
    } @finally { gIn_collWillDisplay = NO; }
}

static BOOL gIn_collWillDisplaySupp = NO;
static void bh_coll_willDisplaySupp(id self, SEL _cmd, UICollectionView *cv, UICollectionReusableView *view, NSString *kind, NSIndexPath *ip) {
    if (gIn_collWillDisplaySupp) { BHLog(@"[BHRemove] reentrancy blocked collectionView:willDisplaySupplementaryView:"); return; }
    gIn_collWillDisplaySupp = YES;
    @try {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    if (o) ((void (*)(id, SEL, UICollectionView *, UICollectionReusableView *, NSString *, NSIndexPath *))o)(self, _cmd, cv, view, kind, ip);
    [BHRemove handleSupplementary:view kind:kind indexPath:ip container:cv];
    } @finally { gIn_collWillDisplaySupp = NO; }
}

static BOOL gIn_sizeItem = NO;
static CGSize bh_coll_sizeItem(id self, SEL _cmd, UICollectionView *cv, UICollectionViewLayout *layout, NSIndexPath *ip) {
    if (gIn_sizeItem) { BHLog(@"[BHRemove] reentrancy blocked collectionView:sizeForItemAtIndexPath:"); return CGSizeMake(1.0, 1.0); }
    gIn_sizeItem = YES;
    IMP o = BHOrigIMPForInstance(self, _cmd);
    // REV11 §1.2：REV9 遗留的 CGSizeZero 已删；目标项按 orig 尺寸走（扣减缓存见 M-3，本轮未实现）
    CGSize sz = CGSizeMake(1, 1);
    @try {
        sz = o ? ((CGSize (*)(id, SEL, UICollectionView *, UICollectionViewLayout *, NSIndexPath *))o)(self, _cmd, cv, layout, ip)
               : CGSizeMake(1, 1);
    } @finally { gIn_sizeItem = NO; }
    return sz;
}

#pragma mark - 单个类的 patch（落点是定义方类，不改继承来的方法表）

static void BHPatchClass(Class cls) {
    if (!cls) return;
    if (!gBHPatchedClasses) gBHPatchedClasses = [NSMutableSet set];
    NSString *key = NSStringFromClass(cls);
    if ([gBHPatchedClasses containsObject:key]) return;
    [gBHPatchedClasses addObject:key];

    struct { SEL sel; IMP imp; const char *types; } specs[] = {
        { @selector(tableView:willDisplayCell:forRowAtIndexPath:), (IMP)bh_table_willDisplay, "v@:@@@" },
        { @selector(tableView:heightForRowAtIndexPath:), (IMP)bh_table_heightRow, "d@:@@" },
        { @selector(tableView:cellForRowAtIndexPath:), (IMP)bh_table_cellForRow, "@@:@@" },   // REV7：未实现时不补（见下）
        { @selector(collectionView:willDisplayCell:forItemAtIndexPath:), (IMP)bh_coll_willDisplay, "v@:@@@" },
        { @selector(collectionView:willDisplaySupplementaryView:forElementKind:atIndexPath:), (IMP)bh_coll_willDisplaySupp, "v@:@@@@" },
        { @selector(collectionView:layout:sizeForItemAtIndexPath:), (IMP)bh_coll_sizeItem, "{CGSize=dd}@:@@@" },
    };

    for (size_t i = 0; i < sizeof(specs) / sizeof(specs[0]); i++) {
        SEL sel = specs[i].sel;
        Method m = class_getInstanceMethod(cls, sel);
        if (!m) {
            // REV7 §1.1：cellForRow 没实现时**不补**——给它补一个实现会把「宿主本来由 dataSource 提供的 cell」
            // 换成我们的 nil，UIKit 直接抛 NSInternalInconsistencyException。只补纯通知型（willDisplay 类）。
            // REV11 §1.1 第4步：height / sizeForItem / numberOfItems 一律不补（崩溃放大器：宿主本来用默认行高）
            if (sel == @selector(tableView:heightForRowAtIndexPath:) ||
                sel == @selector(collectionView:layout:sizeForItemAtIndexPath:) ||
                sel == @selector(collectionView:numberOfItemsInSection:)) {
                BHLog(@"[BHRemove] skip addMissing %@ on %@", NSStringFromSelector(sel), key);
                continue;
            }
            if (sel == @selector(tableView:cellForRowAtIndexPath:)) {
                BHLog(@"[BHRemove] skip addMissing cellForRow on %@", key);
                continue;
            }
            // REV4 1.3：没实现也补一个再 patch（BDSessionCallLiveItemCell 的 delegate 就属于这种），
            // 否则 willDisplay 永远不开火。补的时候没有原实现，orig 为 NULL，回退逻辑已内置。
            BHStoreOrig(cls, sel, NULL);
            class_addMethod(cls, sel, specs[i].imp, specs[i].types);
            BHLog(@"[BHRemove] added missing %@ on %@", NSStringFromSelector(sel), key);
            continue;
        }

        IMP cur = method_getImplementation(m);
        if (cur == specs[i].imp) {
            // 继承的是父类已 patch 的实现：不重复 patch；orig 会沿 superclass 链查到父类存的那份
            [BHRemove noteSkipped:key sel:NSStringFromSelector(sel)];
            continue;
        }

        Class defCls = BHDefiningClass(cls, sel);
        BHStoreOrig(defCls, sel, cur);   // 原实现记在定义方类名下

        if (defCls == cls) {
            method_setImplementation(m, specs[i].imp);
        } else {
            // 方法定义在父类：只在子类上新增一份实现，**不改父类方法表**（避免影响兄弟子类）
            const char *types = method_getTypeEncoding(m);
            class_addMethod(cls, sel, specs[i].imp, types ? types : specs[i].types);
        }
    }
    [BHRemove noteDelegatePatched:cls];
}

#pragma mark - 拦截 setDelegate:

static void (*orig_setTableDelegate)(id, SEL, id);
static void bh_setTableDelegate(id self, SEL _cmd, id delegate) {
    if (orig_setTableDelegate) orig_setTableDelegate(self, _cmd, delegate);
    if (!BHHostPageClass(NSStringFromClass([delegate class]))) return;
    BHPatchClass([delegate class]);
}

static void (*orig_setCollDelegate)(id, SEL, id);
static void bh_setCollDelegate(id self, SEL _cmd, id delegate) {
    if (orig_setCollDelegate) orig_setCollDelegate(self, _cmd, delegate);
    if (!BHHostPageClass(NSStringFromClass([delegate class]))) return;
    BHPatchClass([delegate class]);
}

// §2.3 REV7：聊天 header 高度 —— 带开关、可恢复、按定义方类替换、不丢参数。
//   - 开关全开时才可能归零；关掉 no_dating_banner 立即走原实现（不重启 App 即恢复）
//   - orig 按「定义方类」存进 gBHOrigIMPs，可沿父类链查回
//   - p_callListHeaderHeightWithTip: 的签名保留第一个参数（tip），不丢

// REV9 §1.3：判据改成“header 内除菜单/提示外只剩目标卡” —— 不依赖卡片瞬时 hidden（宿主会重建、hidden 会翻转）。
// 只要 header 存在、且它的直接子视图里除 BDTipViewContainer / BDSessionListMenuView 之外，
// 剩下的可见内容全部属于目标卡类（BDSessionCallLiveCardView / ItemCell），就算“内容为空”。
BOOL BHChatHeaderContentEmpty(void) {
    UIWindow *host = nil;
    for (UIScene *sc in [UIApplication sharedApplication].connectedScenes) {
        if (![sc isKindOfClass:[UIWindowScene class]] ||
            sc.activationState != UISceneActivationStateForegroundActive) continue;
        for (UIWindow *w in ((UIWindowScene *)sc).windows) { if (w.isKeyWindow) { host = w; break; } }
        if (host) break;
    }
    if (!host) return NO;
    UIView *header = nil;
    NSMutableArray *stack = [NSMutableArray arrayWithObject:host];
    while (stack.count) {
        UIView *v = [stack lastObject];
        [stack removeLastObject];
        if ([NSStringFromClass([v class]) isEqualToString:@"BDSessionCallLiveHeader"]) { header = v; break; }
        for (UIView *s in v.subviews) [stack addObject:s];
    }
    if (!header) return NO;
    // 遍历 header 全部后代，找“非菜单/非提示/非目标卡”的可见内容
    BOOL hasOtherVisible = NO;
    NSMutableArray *st2 = [NSMutableArray arrayWithObject:header];
    while (st2.count) {
        UIView *v = [st2 lastObject];
        [st2 removeLastObject];
        if (v.hidden || v.alpha < 0.01) continue;
        NSString *cls = NSStringFromClass([v class]);
        BOOL isMenu = [cls containsString:@"MenuView"] || [cls containsString:@"BDTipViewContainer"];
        BOOL isTarget = [cls containsString:@"BDSessionCallLiveCardView"] ||
                        [cls containsString:@"BDSessionCallLiveItemCell"] ||
                        [cls isEqualToString:@"BDSessionCallLiveHeader"] ||
                        [cls isEqualToString:@"UICollectionView"] ||
                        [cls isEqualToString:@"UIView"] ||
                        [cls isEqualToString:@"UIImageView"] ||
                        [cls isEqualToString:@"UILabel"] ||
                        [cls isEqualToString:@"UIButton"] ||
                        [cls isEqualToString:@"UIButtonLabel"] ||
                        [cls isEqualToString:@"BDPagView"] ||
                        [cls isEqualToString:@"PAGView"];
        if (!isMenu && !isTarget) hasOtherVisible = YES;
        for (UIView *s in v.subviews) [st2 addObject:s];
    }
    return !hasOtherVisible;
}

static BOOL gIn_chatHeaderHeight = NO;
static CGFloat bh_chatHeaderHeight(id self, SEL _cmd) {
    if (gIn_chatHeaderHeight) { BHLog(@"[BHRemove] reentrancy blocked BDSessionListHeader1 p_baseHeaderHeight"); return 0.0; }
    gIn_chatHeaderHeight = YES;
    IMP o = BHOrigIMPForInstance(self, _cmd);
    CGFloat r = 0.0;
    @try {
        if (!BHSwitchEnabled(BHKeyNoDatingBanner)) {
            r = o ? ((CGFloat (*)(id, SEL))o)(self, _cmd) : 0.0;
        } else if (BHChatHeaderContentEmpty()) {
            r = 0.0;
        } else {
            r = o ? ((CGFloat (*)(id, SEL))o)(self, _cmd) : 0.0;
        }
    } @finally { gIn_chatHeaderHeight = NO; }
    return r;
}

// REV9 §1.3：藏卡后主动让外层表重算 header 高（重设 tableHeaderView —— 一次、非滚动、幂等）。
// 高度一旦定下就粘住，所以藏完卡必须主动触发一次重查，否则表按原高预留 241pt。
void BHChatKickHeaderRelayout(void) {
    UIWindow *host = nil;
    for (UIScene *sc in [UIApplication sharedApplication].connectedScenes) {
        if (![sc isKindOfClass:[UIWindowScene class]] ||
            sc.activationState != UISceneActivationStateForegroundActive) continue;
        for (UIWindow *w in ((UIWindowScene *)sc).windows) { if (w.isKeyWindow) { host = w; break; } }
        if (host) break;
    }
    if (!host) return;
    NSMutableArray *stack = [NSMutableArray arrayWithObject:host];
    while (stack.count) {
        UIView *v = [stack lastObject];
        [stack removeLastObject];
        if ([v isKindOfClass:[UITableView class]]) {
            UITableView *tv = (UITableView *)v;
            UIView *h = tv.tableHeaderView;
            if (h && [NSStringFromClass([h class]) isEqualToString:@"BDSessionCallLiveHeader"]) {
                if (tv.isTracking || tv.isDragging || tv.isDecelerating) return;
                CGRect f = h.frame;
                if (f.size.height < 1.0) return;   // 已归零，不重复写
                f.size.height = 0.0;
                h.frame = f;
                tv.tableHeaderView = h;
                BHLog(@"[BHRemove] chat header relayout: headerH -> 0");
                return;
            }
        }
        for (UIView *s in v.subviews) [stack addObject:s];
    }
}

static BOOL gIn_chatHeaderHeightWithTip = NO;
static CGFloat bh_chatHeaderHeightWithTip(id self, SEL _cmd, id tip) {
    if (gIn_chatHeaderHeightWithTip) { BHLog(@"[BHRemove] reentrancy blocked BDSessionListHeader1 p_callListHeaderHeightWithTip:"); return 0.0; }
    gIn_chatHeaderHeightWithTip = YES;
    IMP o = BHOrigIMPForInstance(self, _cmd);
    CGFloat r = 0.0;
    @try {
        if (!BHSwitchEnabled(BHKeyNoDatingBanner)) {
            r = o ? ((CGFloat (*)(id, SEL, id))o)(self, _cmd, tip) : 0.0;
        } else if (BHChatHeaderContentEmpty()) {
            r = 0.0;
        } else {
            r = o ? ((CGFloat (*)(id, SEL, id))o)(self, _cmd, tip) : 0.0;
        }
    } @finally { gIn_chatHeaderHeightWithTip = NO; }
    return r;
}

static void BHProbeChatHeader(void) {
    Class c = NSClassFromString(@"BDSessionListHeader1");
    if (!c) { BHLog(@"[BHRemove] chat header: BDSessionListHeader1 absent"); return; }
    // §1.4 REV8：p_updateHeaderHeight 不 patch，只记存在性（旧料里有，7.50.3 未必还在）
    {
        SEL s3 = NSSelectorFromString(@"p_updateHeaderHeight");
        Method m3 = class_getInstanceMethod(c, s3);
        BHLog(@"[BHRemove] chat header method p_updateHeaderHeight: %@ (probe only)", m3 ? @"exists" : @"absent");
    }
    struct { NSString *name; IMP imp; const char *types; } specs[] = {
        { @"p_baseHeaderHeight", (IMP)bh_chatHeaderHeight, "d@:" },
        { @"p_callListHeaderHeightWithTip:", (IMP)bh_chatHeaderHeightWithTip, "d@:@" },
    };
    for (size_t i = 0; i < sizeof(specs)/sizeof(specs[0]); i++) {
        SEL sel = NSSelectorFromString(specs[i].name);
        Method m = class_getInstanceMethod(c, sel);
        BHLog(@"[BHRemove] chat header method %@: %@", specs[i].name, m ? @"exists" : @"absent");
        if (!m) continue;
        IMP cur = method_getImplementation(m);
        if (cur == specs[i].imp) { continue; }   // 已 patch
        // 定义方类：不是自己就直接 patch 自己（class_addMethod 只影响该类），不碰父类方法表
        const char *types = method_getTypeEncoding(m);
        Class defCls = BHDefiningClass(c, sel);
        // REV8 §1.1：算出定义方类后立刻把原实现存进 gBHOrigIMPs ——
        // 否则 BHOrigIMPForInstance 恒返 NULL，两个高度 handler 的“开关直通 / 内容未清直通”全成死代码。
        BHStoreOrig(defCls, sel, cur);
        if (defCls == c) {
            method_setImplementation(m, specs[i].imp);
        } else {
            class_addMethod(c, sel, specs[i].imp, types ? types : specs[i].types);
        }
        BHLog(@"[BHRemove] chat header patched %@ (def=%@)", specs[i].name, NSStringFromClass(defCls));
    }
}
__attribute__((constructor))
static void BHRemoveDelegateInstall(void) {
    BHProbeChatHeader();   // REV7：带开关与恢复
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        SEL ts = @selector(setDelegate:);
        Method mt = class_getInstanceMethod([UITableView class], ts);
        if (mt) {
            orig_setTableDelegate = (void (*)(id, SEL, id))method_getImplementation(mt);
            method_setImplementation(mt, (IMP)bh_setTableDelegate);
        }
        Method mc = class_getInstanceMethod([UICollectionView class], ts);
        if (mc) {
            orig_setCollDelegate = (void (*)(id, SEL, id))method_getImplementation(mc);
            method_setImplementation(mc, (IMP)bh_setCollDelegate);
        }
        BHLog(@"[BHRemove] delegate patch installed (%@)", BHCurrentBuildTag());
    });
}


// ===================== REV12 M-2/M-4/M-5/M-6（我们自己的安装模式，不抄 F 轴 replacement 体）=====================

// ---------- §1.2 M-2：BDMineHeaderView3 的 VIP 卡区（行为目标：vipCardHeight 返 0 / updateVipCardHidden 强制 YES / updateVipCard 与 layoutSubviews 藏 vipHeaderView）----------
// 目标数字：implementation 后 +vipCardHeight 实测应为 0（基线 147.4），header 高度收到 247–252pt。
static BOOL gR12MineVipOn(void) { return BHSwitchEnabled(BHKeyNoMineVip); }
static BOOL gIn_r12ClassVip = NO;
static CGFloat r12_classVipCardHeight(id self, SEL _cmd) {
    if (gIn_r12ClassVip) { BHLog(@"[BHRemove] reentrancy blocked M-2 +vipCardHeight"); return 0.0; }
    gIn_r12ClassVip = YES;

    if (!gR12MineVipOn()) return 0.0;
    IMP o = BHOrigIMPForInstance((id)[self class], _cmd);
    if (!o) o = BHOrigIMPForInstance(self, _cmd);
    CGFloat v = o ? ((CGFloat (*)(id, SEL))o)(self, _cmd) : 0.0;
    BHLog(@"[BHRemove] M-2 entry: +[BDMineHeaderView3 vipCardHeight] orig=%.1f -> 0.0", v);
    return 0.0;
}
static BOOL gIn_r12InstVip = NO;
static CGFloat r12_instVipCardHeight(id self, SEL _cmd) {
    if (gIn_r12InstVip) { BHLog(@"[BHRemove] reentrancy blocked M-2 -vipCardHeight"); return 0.0; }
    gIn_r12InstVip = YES;

    IMP o = BHOrigIMPForInstance(self, _cmd);
    if (!gR12MineVipOn()) return o ? ((CGFloat (*)(id, SEL))o)(self, _cmd) : 0.0;
    CGFloat v = o ? ((CGFloat (*)(id, SEL))o)(self, _cmd) : 0.0;
    BHLog(@"[BHRemove] M-2 entry: -[BDMineHeaderView3 vipCardHeight] orig=%.1f -> 0.0", v);
    return 0.0;
}
static BOOL gIn_r12UpdHidden = NO;
static void r12_updateVipCardHidden(id self, SEL _cmd, BOOL hidden) {
    if (gIn_r12UpdHidden) { BHLog(@"[BHRemove] reentrancy blocked M-2 -updateVipCardHidden:"); return; }
    gIn_r12UpdHidden = YES;
    @try {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    BOOL arg = gR12MineVipOn() ? YES : hidden;
    BHLog(@"[BHRemove] M-2 entry: -updateVipCardHidden: arg=%d -> %d", hidden, arg);
    if (o) ((void (*)(id, SEL, BOOL))o)(self, _cmd, arg);
    } @finally { gIn_r12UpdHidden = NO; }
}

static BOOL gIn_r12UpdCard = NO;
static void r12_updateVipCard(id self, SEL _cmd) {
    if (gIn_r12UpdCard) { BHLog(@"[BHRemove] reentrancy blocked M-2 -updateVipCard"); return; }
    gIn_r12UpdCard = YES;
    @try {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    if (o) ((void (*)(id, SEL))o)(self, _cmd);
    if (!gR12MineVipOn()) return;
    UIView *vipHeaderView = nil;
    @try { vipHeaderView = [self valueForKey:@"vipHeaderView"]; } @catch (__unused NSException *e) {}
    if ([vipHeaderView isKindOfClass:[UIView class]]) {
        BHLog(@"[BHRemove] M-2 entry: -updateVipCard hidden(before)=%d", vipHeaderView.hidden);
        vipHeaderView.hidden = YES;
    }
    } @finally { gIn_r12UpdCard = NO; }
}

static BOOL gIn_r12Layout = NO;
static void r12_layoutSubviews(id self, SEL _cmd) {
    if (gIn_r12Layout) { BHLog(@"[BHRemove] reentrancy blocked M-2 -layoutSubviews"); return; }
    gIn_r12Layout = YES;
    @try {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    if (o) ((void (*)(id, SEL))o)(self, _cmd);
    if (!gR12MineVipOn()) return;
    UIView *vipHeaderView = nil;
    @try { vipHeaderView = [self valueForKey:@"vipHeaderView"]; } @catch (__unused NSException *e) {}
    if ([vipHeaderView isKindOfClass:[UIView class]] && !vipHeaderView.hidden) {
        vipHeaderView.hidden = YES;
        BHLog(@"[BHRemove] M-2 entry: -layoutSubviews hid vipHeaderView");
    }
    } @finally { gIn_r12Layout = NO; }
}
// ---------- §1.5 M-4：身边通话模块两个 BOOL（行为目标：开关开返 NO）----------
static BOOL gIn_r12Call = NO;
static BOOL r12_shouldDisplayCallModule(id self, SEL _cmd) {
    if (gIn_r12Call) { BHLog(@"[BHRemove] reentrancy blocked M-4 -shouldDisplayCallModule"); return NO; }
    gIn_r12Call = YES;
    @try {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    BOOL orig = o ? ((BOOL (*)(id, SEL))o)(self, _cmd) : NO;
    BOOL hit = BHSwitchEnabled(BHKeyNoDatingBanner);
    BHLog(@"[BHRemove] M-4 entry: -%@ orig=%d -> %d", NSStringFromSelector(_cmd), orig, hit ? 0 : orig);
    return hit ? NO : orig;
    } @finally { gIn_r12Call = NO; }
}
// ---------- §1.5 M-6：SuperCall banner showNsnofyView 直接吞掉（行为目标：开关开不调 orig）----------
static BOOL gIn_r12Nsnofy = NO;
static void r12_showNsnofyView(id self, SEL _cmd) {
    if (gIn_r12Nsnofy) { BHLog(@"[BHRemove] reentrancy blocked M-6 -showNsnofyView"); return; }
    gIn_r12Nsnofy = YES;
    @try {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    BOOL hit = BHSwitchEnabled(BHKeyNoDatingBanner);
    BHLog(@"[BHRemove] M-6 entry: -[%@ showNsnofyView] swallowed=%d", NSStringFromClass([self class]), hit);
    if (!hit && o) ((void (*)(id, SEL))o)(self, _cmd);
    } @finally { gIn_r12Nsnofy = NO; }
}
// ---------- §1.8 M-5：p_sessionCallLiveHeaderIfNeeded 返 nil（最强杠杆）----------
static BOOL gIn_r12SessHdr = NO;
static id r12_sessionCallLiveHeaderIfNeeded(id self, SEL _cmd) {
    if (gIn_r12SessHdr) { BHLog(@"[BHRemove] reentrancy blocked M-5 -p_sessionCallLiveHeaderIfNeeded"); return nil; }
    gIn_r12SessHdr = YES;
    @try {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    BOOL hit = BHSwitchEnabled(BHKeyNoDatingBanner);
    id v = hit ? nil : (o ? ((id (*)(id, SEL))o)(self, _cmd) : nil);
    BHLog(@"[BHRemove] M-5 entry: -p_sessionCallLiveHeaderIfNeeded hit=%d -> %@", hit, v ? @"view" : @"nil");
    return v;
    } @finally { gIn_r12SessHdr = NO; }
}
// 通用安装：方法存在才 patch；orig 按定义方类存；定义方类是自己就 setImplementation，父类就 class_addMethod。
static void BHInstallOne(Class c, NSString *selName, IMP imp, const char *types) {
    if (!c) { BHLog(@"[BHRemove] install %@: class absent", selName); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(c, sel);
    if (!m) { BHLog(@"[BHRemove] install %@: absent，不做", selName); return; }
    if (method_getImplementation(m) == imp) { BHLog(@"[BHRemove] install %@: already patched", selName); return; }
    const char *enc = method_getTypeEncoding(m);
    Class defCls = BHDefiningClass(c, sel);
    BHStoreOrig(defCls, sel, method_getImplementation(m));
    if (defCls == c) {
        method_setImplementation(m, imp);
    } else {
        class_addMethod(c, sel, imp, enc ? enc : types);
    }
    BHLog(@"[BHRemove] install %@ on %@ (def=%@)", selName, NSStringFromClass(c), NSStringFromClass(defCls));
}

static void BHInstallClassMethodOne(Class c, NSString *selName, IMP imp, const char *types) {
    if (!c) { BHLog(@"[BHRemove] install +%@: class absent", selName); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getClassMethod(c, sel);
    if (!m) { BHLog(@"[BHRemove] install +%@: absent，不做", selName); return; }
    Class meta = object_getClass((id)c);
    const char *enc = method_getTypeEncoding(m);
    Class defCls = BHDefiningClass(meta, sel);
    BHStoreOrig(defCls, sel, method_getImplementation(m));
    if (defCls == meta) method_setImplementation(m, imp);
    else class_addMethod(meta, sel, imp, enc ? enc : types);
    BHLog(@"[BHRemove] install +%@ on %@ (def=%@)", selName, NSStringFromClass(c), NSStringFromClass(defCls));
}

static void BHInstallREV12MineService(void);

__attribute__((constructor))
static void BHInstallREV12Targets(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.4 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        // M-2
        Class mineHeader = NSClassFromString(@"BDMineHeaderView3");
        BHInstallClassMethodOne(mineHeader, @"vipCardHeight", (IMP)r12_classVipCardHeight, "d@:");
        BHInstallOne(mineHeader, @"vipCardHeight", (IMP)r12_instVipCardHeight, "d@:");
        BHInstallOne(mineHeader, @"updateVipCardHidden:", (IMP)r12_updateVipCardHidden, "v@:B");
        BHInstallOne(mineHeader, @"updateVipCard", (IMP)r12_updateVipCard, "v@:");
        BHInstallOne(mineHeader, @"layoutSubviews", (IMP)r12_layoutSubviews, "v@:");

        // M-4（两方法共用同一 replacement 语义：开关开返 NO）
        Class topFix = NSClassFromString(@"BDNearbyTopFixView");
        BHInstallOne(topFix, @"p_shouldDisplayCallModule", (IMP)r12_shouldDisplayCallModule, "B@:");
        BHInstallOne(topFix, @"p_shouldShowCallModule", (IMP)r12_shouldDisplayCallModule, "B@:");

        // M-6
        Class v4 = NSClassFromString(@"BDSuperCallBannerView4");
        BHInstallOne(v4, @"showNsnofyView", (IMP)r12_showNsnofyView, "v@:");
        Class v3 = NSClassFromString(@"_TtC5Blued22BDSuperCallBannerView3");
        BHInstallOne(v3, @"showNsnofyView", (IMP)r12_showNsnofyView, "v@:");

        // M-5
        Class svc = NSClassFromString(@"BDSessionViewController");
        BHInstallOne(svc, @"p_sessionCallLiveHeaderIfNeeded", (IMP)r12_sessionCallLiveHeaderIfNeeded, "@@:");

        // §1.3 M-3（必须在 BHInstallOne 定义之后调用，故放这里）
        BHInstallREV12MineService();
    });
}


// ===================== REV12 M-3：我的页服务 cell 数据层去除 =====================
// 机制：numberOfItems 按「section→类名表」查，命中隐藏类返 0（不调 orig）；cellForItem 先调 orig 再登记 +
//      把命中隐藏类的 cell 藏掉，并触发一次【唯一例外】的 reloadData（主队列 async + 一次性标志 + 只在命中隐藏类后）。
//       sizeForItem 先调 orig，仅 section 0 且 VIP 高度缓存 > 0 时扣减缓存（宽度不变）——不许返 CGSizeZero。
static NSMutableDictionary<NSNumber *, NSString *> *gR12SecClass = nil;   // section -> 最后一次见过的 cell 类名
static CGFloat gR12VipSavedHeight = 0.0;                                  // VC2 约束手术省下的高度（0.5pt 取整）
static BOOL gR12ReloadArmed = YES;                                        // 一次性标志（可重新武装）

static BOOL gR12MineServiceOn(void) { return BHSwitchEnabled(BHKeyNoMineService); }

// 11 类名 -> 我方开关：本轮真机已确认的 8 个类名走 no_mine_service；其余 3 个同语义
static BOOL gR12IsHiddenServiceClass(NSString *cls) {
    if (!cls.length) return NO;
    static NSArray *names = nil;
    if (!names) names = @[@"BDMineServiceCollectionCell", @"BDMineServiceCollectionCell3",
                          @"BDHealthServiceCollectionCell", @"BDMenHealthCareCenterCollectionViewCell",
                          @"BDOtherServiceCollectionCell",
                          @"BDLiveServiceCollectionCell", @"BDLiveServiceCollectionCell3",
                          @"BDMineBannerCell", @"BDMineBannerTwoImageCollectionViewCell",
                          @"BDMineWalletCollectionCell", @"BDMineWalletCollectionCell3"];
    return [names containsObject:cls];
}

// 只在命中隐藏类 cell 后触发一次 reloadData（三护栏：主队列 async / 一次性标志 / 命中隐藏类后）
static void gR12ScheduleOneShotReload(UICollectionView *cv) {
    if (!cv || !gR12ReloadArmed) return;
    gR12ReloadArmed = NO;
    UICollectionView *target = cv;
    dispatch_async(dispatch_get_main_queue(), ^{
        BHLog(@"[BHRemove] M-3 reloadData (one-shot, hidden-class cell hit)");
        [target reloadData];
        gR12ReloadArmed = YES;   // 调完重新武装
    });
}

static BOOL gIn_r12Num = NO;
static NSInteger r12_numberOfItems(id self, SEL _cmd, UICollectionView *cv, NSInteger section) {
    if (gIn_r12Num) { BHLog(@"[BHRemove] reentrancy blocked M-3 -numberOfItemsInSection:"); return 0; }
    gIn_r12Num = YES;
    @try {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    if (gR12MineServiceOn()) {
        NSString *cls = gR12SecClass[@(section)];
        if (cls && gR12IsHiddenServiceClass(cls)) {
            BHLog(@"[BHRemove] M-3 entry: numberOfItemsInSection:%ld -> 0 (cls=%@)", (long)section, cls);
            return 0;
        }
    }
    return o ? ((NSInteger (*)(id, SEL, UICollectionView *, NSInteger))o)(self, _cmd, cv, section) : 0;
    } @finally { gIn_r12Num = NO; }
}
static BOOL gIn_r12Cell = NO;
static id r12_cellForItem(id self, SEL _cmd, UICollectionView *cv, NSIndexPath *ip) {
    if (gIn_r12Cell) { BHLog(@"[BHRemove] reentrancy blocked M-3 -cellForItemAtIndexPath:"); return nil; }
    gIn_r12Cell = YES;
    @try {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    id cell = o ? ((id (*)(id, SEL, UICollectionView *, NSIndexPath *))o)(self, _cmd, cv, ip) : nil;
    if (cell && ip) {
        NSString *cls = NSStringFromClass([cell class]);
        if (!gR12SecClass) gR12SecClass = [NSMutableDictionary dictionary];
        if (!gR12SecClass[@(ip.section)]) gR12SecClass[@(ip.section)] = cls;   // 只登记首次见到的类名
        if (gR12MineServiceOn() && gR12IsHiddenServiceClass(cls)) {
            [cell setHidden:YES];
            BHLog(@"[BHRemove] M-3 entry: cellForItem hid %@ at %ld/%ld", cls, (long)ip.section, (long)ip.item);
            gR12ScheduleOneShotReload(cv);
        }
    }
    return cell;
    } @finally { gIn_r12Cell = NO; }
}
static BOOL gIn_r12Size = NO;
static CGSize r12_sizeForItem(id self, SEL _cmd, UICollectionView *cv, UICollectionViewLayout *lay, NSIndexPath *ip) {
    if (gIn_r12Size) { BHLog(@"[BHRemove] reentrancy blocked M-3 -sizeForItemAtIndexPath:"); return CGSizeMake(1.0, 1.0); }
    gIn_r12Size = YES;
    @try {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    CGSize sz = o ? ((CGSize (*)(id, SEL, UICollectionView *, UICollectionViewLayout *, NSIndexPath *))o)(self, _cmd, cv, lay, ip)
                  : CGSizeMake(1.0, 1.0);
    // 仅 section 0、VIP 开关开、缓存 > 0 时高度减缓存值；宽度不变。不许返 CGSizeZero。
    if (ip && ip.section == 0 && BHSwitchEnabled(BHKeyNoMineVip) && gR12VipSavedHeight > 0.0) {
        CGFloat nh = sz.height - gR12VipSavedHeight;
        if (nh < 1.0) nh = 1.0;
        BHLog(@"[BHRemove] M-3 entry: sizeForItem sec0 %.1f -> %.1f", sz.height, nh);
        sz.height = nh;
    }
    return sz;
    } @finally { gIn_r12Size = NO; }
}
static void BHInstallREV12MineService(void) {
    NSArray *classes = @[@"BDMineViewController2", @"BDMineViewController3"];
    for (NSString *n in classes) {
        Class c = NSClassFromString(n);
        BHInstallOne(c, @"collectionView:numberOfItemsInSection:", (IMP)r12_numberOfItems, "q@:@q");
        BHInstallOne(c, @"collectionView:cellForItemAtIndexPath:", (IMP)r12_cellForItem, "@@:@@");
        BHInstallOne(c, @"collectionView:layout:sizeForItemAtIndexPath:", (IMP)r12_sizeForItem, "{CGSize=dd}@:@@@");
    }
}
