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