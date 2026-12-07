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
static id (*orig_table_cellForRow)(id, SEL, UITableView *, NSIndexPath *);
static id bh_table_cellForRow(id self, SEL _cmd, UITableView *tv, NSIndexPath *ip) {
    id cell = orig_table_cellForRow ? orig_table_cellForRow(self, _cmd, tv, ip) : nil;
    if (cell) [BHRemove handleTableCell:cell indexPath:ip container:tv];
    return cell;
}

static void bh_table_willDisplay(id self, SEL _cmd, UITableView *tv, UITableViewCell *cell, NSIndexPath *ip) {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    if (o) ((void (*)(id, SEL, UITableView *, UITableViewCell *, NSIndexPath *))o)(self, _cmd, tv, cell, ip);
    [BHRemove handleTableCell:cell indexPath:ip container:tv];
}

static CGFloat bh_table_heightRow(id self, SEL _cmd, UITableView *tv, NSIndexPath *ip) {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    if ([BHRemove isTargetIndexPath:ip container:tv]) return 0.0;
    if (o) return ((CGFloat (*)(id, SEL, UITableView *, NSIndexPath *))o)(self, _cmd, tv, ip);
    return tv.rowHeight;   // 回退值：宿主没实现该方法时，等价于表默认行高
}

#pragma mark - UICollectionView delegate

static void bh_coll_willDisplay(id self, SEL _cmd, UICollectionView *cv, UICollectionViewCell *cell, NSIndexPath *ip) {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    if (o) ((void (*)(id, SEL, UICollectionView *, UICollectionViewCell *, NSIndexPath *))o)(self, _cmd, cv, cell, ip);
    [BHRemove handleCollectionCell:cell indexPath:ip container:cv];
}

static void bh_coll_willDisplaySupp(id self, SEL _cmd, UICollectionView *cv, UICollectionReusableView *view, NSString *kind, NSIndexPath *ip) {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    if (o) ((void (*)(id, SEL, UICollectionView *, UICollectionReusableView *, NSString *, NSIndexPath *))o)(self, _cmd, cv, view, kind, ip);
    [BHRemove handleSupplementary:view kind:kind indexPath:ip container:cv];
}

static CGSize bh_coll_sizeItem(id self, SEL _cmd, UICollectionView *cv, UICollectionViewLayout *layout, NSIndexPath *ip) {
    IMP o = BHOrigIMPForInstance(self, _cmd);
    if ([BHRemove isTargetIndexPath:ip container:cv]) return CGSizeZero;
    if (o) return ((CGSize (*)(id, SEL, UICollectionView *, UICollectionViewLayout *, NSIndexPath *))o)(self, _cmd, cv, layout, ip);
    return CGSizeMake(1, 1);   // 回退值：宿主没实现时的默认 1×1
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
        { @selector(tableView:cellForRowAtIndexPath:), (IMP)bh_table_cellForRow, "@@:@@" },
        { @selector(collectionView:willDisplayCell:forItemAtIndexPath:), (IMP)bh_coll_willDisplay, "v@:@@@" },
        { @selector(collectionView:willDisplaySupplementaryView:forElementKind:atIndexPath:), (IMP)bh_coll_willDisplaySupp, "v@:@@@@" },
        { @selector(collectionView:layout:sizeForItemAtIndexPath:), (IMP)bh_coll_sizeItem, "{CGSize=dd}@:@@@" },
    };

    for (size_t i = 0; i < sizeof(specs) / sizeof(specs[0]); i++) {
        SEL sel = specs[i].sel;
        Method m = class_getInstanceMethod(cls, sel);
        if (!m) {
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

// §2.3 聊天 header 高度归零：旧料里 BDSessionListHeader1 有 p_baseHeaderHeight / p_callListHeaderHeightWithTip: /
// p_updateHeaderHeight。先用 class_getInstanceMethod 验存在性，存在才钩；不存在就跳过（delegate 高度路兜底）。
static BOOL gBHChatHeaderProbed = NO;
static void BHProbeChatHeader(void) {
    if (gBHChatHeaderProbed) return;
    gBHChatHeaderProbed = YES;
    Class c = NSClassFromString(@"BDSessionListHeader1");
    if (!c) { BHLog(@"[BHRemove] chat header: BDSessionListHeader1 absent"); return; }
    NSArray *sels = @[@"p_baseHeaderHeight", @"p_callListHeaderHeightWithTip:", @"p_updateHeaderHeight"];
    for (NSString *n in sels) {
        SEL s = NSSelectorFromString(n);
        Method m = class_getInstanceMethod(c, s);
        BHLog(@"[BHRemove] chat header method %@: %@", n, m ? @"exists" : @"absent");
        if (m) {
            IMP o = method_getImplementation(m);
            if ([n isEqualToString:@"p_baseHeaderHeight"] || [n hasPrefix:@"p_callListHeaderHeightWithTip"]) {
                IMP ni = imp_implementationWithBlock(^CGFloat(id self_) {
                    // 内容全清（目标卡全 hidden）时返回 0
                    return 0.0;
                });
                method_setImplementation(m, ni);
                (void)o;
            }
        }
    }
}

__attribute__((constructor))
static void BHRemoveDelegateInstall(void) {
    BHProbeChatHeader();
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
        NSLog(@"[BHRemove] delegate patch installed (074R6)");
    });
}