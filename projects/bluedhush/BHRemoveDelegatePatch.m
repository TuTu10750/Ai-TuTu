// BHRemoveDelegatePatch.m — 074 REV2
//
// REV1 的四个缺陷（父侧核查结论）逐条修：
//   ① orig_* 是文件级全局，每 patch 一个 delegate 类就覆盖一次；子类继承已 patch 的父类时
//      class_getInstanceMethod 拿到的是 bh_* 自己，再 setImplementation 一次 → bh_* 调 orig_* 等于调自己 → 栈溢出。
//      改为：原实现按「类 + selector」存在 NSMapTable 里；patch 前先判当前 IMP 是不是 bh_* 自身（子类已继承），是就跳过。
//   ② 高度/size 方法里不查开关、缓存不清 → 关掉开关也塌。改为：方法入口先查开关，关了直接走原实现。
//   ③ 补充视图把整个容器标成目标 → 整页 cell 全变 0。改为：只缓存 (容器, elementKind, indexPath)，
//      isTargetIndexPath 只认缓存的 indexPath，其余一律原实现。
//   ④ 首屏第一帧塌不掉：首次缓存后对容器做一次有界重查（非滚动时一次 beginUpdates/endUpdates）。
//
#import "BHRemove.h"
#import <objc/runtime.h>
#import <UIKit/UIKit.h>

// 原实现：key 为 "类名::selector"，value 为 IMP 的 NSValue
static NSMapTable<NSString *, NSValue *> *gBHOrigIMPs = nil;
static NSMutableSet<NSString *> *gBHPatchedClasses = nil;

static NSString *BHOrigKey(Class cls, SEL sel) {
    return [NSString stringWithFormat:@"%@::%@", NSStringFromClass(cls), NSStringFromSelector(sel)];
}

static IMP BHOrigIMP(Class cls, SEL sel) {
    if (!gBHOrigIMPs) return NULL;
    NSValue *v = [gBHOrigIMPs objectForKey:BHOrigKey(cls, sel)];
    return v ? [v pointerValue] : NULL;
}

static void BHStoreOrig(Class cls, SEL sel, IMP imp) {
    if (!gBHOrigIMPs) gBHOrigIMPs = [NSMapTable strongToStrongObjectsMapTable];
    [gBHOrigIMPs setObject:[NSValue valueWithPointer:imp] forKey:BHOrigKey(cls, sel)];
}

// 是否为“已 patch 过的同类实现”（子类继承了父类的 patch → 当前 IMP 就是我们的 bh_*）

// 收窄：只动宿主三页相关的 delegate
static BOOL BHHostPageClass(NSString *name) {
    if (!name.length) return NO;
    return [name containsString:@"BDNearby"] ||
           [name containsString:@"BDSession"] ||
           [name containsString:@"BDMine"] ||
           [name containsString:@"BDChat"];
}

#pragma mark - UITableView delegate

static void bh_table_willDisplay(id self, SEL _cmd, UITableView *tv, UITableViewCell *cell, NSIndexPath *ip) {
    IMP o = BHOrigIMP([self class], _cmd);
    if (o) ((void (*)(id, SEL, UITableView *, UITableViewCell *, NSIndexPath *))o)(self, _cmd, tv, cell, ip);
    [BHRemove handleTableCell:cell indexPath:ip container:tv];
}

static CGFloat bh_table_heightRow(id self, SEL _cmd, UITableView *tv, NSIndexPath *ip) {
    IMP o = BHOrigIMP([self class], _cmd);
    if ([BHRemove isTargetIndexPath:ip container:tv]) return 0.0;
    if (o) return ((CGFloat (*)(id, SEL, UITableView *, NSIndexPath *))o)(self, _cmd, tv, ip);
    return tv.rowHeight;
}

#pragma mark - UICollectionView delegate

static void bh_coll_willDisplay(id self, SEL _cmd, UICollectionView *cv, UICollectionViewCell *cell, NSIndexPath *ip) {
    IMP o = BHOrigIMP([self class], _cmd);
    if (o) ((void (*)(id, SEL, UICollectionView *, UICollectionViewCell *, NSIndexPath *))o)(self, _cmd, cv, cell, ip);
    [BHRemove handleCollectionCell:cell indexPath:ip container:cv];
}

static void bh_coll_willDisplaySupp(id self, SEL _cmd, UICollectionView *cv, UICollectionReusableView *view, NSString *kind, NSIndexPath *ip) {
    IMP o = BHOrigIMP([self class], _cmd);
    if (o) ((void (*)(id, SEL, UICollectionView *, UICollectionReusableView *, NSString *, NSIndexPath *))o)(self, _cmd, cv, view, kind, ip);
    [BHRemove handleSupplementary:view kind:kind indexPath:ip container:cv];
}

static CGSize bh_coll_sizeItem(id self, SEL _cmd, UICollectionView *cv, UICollectionViewLayout *layout, NSIndexPath *ip) {
    IMP o = BHOrigIMP([self class], _cmd);
    if ([BHRemove isTargetIndexPath:ip container:cv]) return CGSizeZero;
    if (o) return ((CGSize (*)(id, SEL, UICollectionView *, UICollectionViewLayout *, NSIndexPath *))o)(self, _cmd, cv, layout, ip);
    return CGSizeMake(1, 1);
}

#pragma mark - 单个类的 patch（每类只装一次，绝不与已 patch 的实现叠加）

static void BHPatchClass(Class cls) {
    if (!cls) return;
    if (!gBHPatchedClasses) gBHPatchedClasses = [NSMutableSet set];
    NSString *key = NSStringFromClass(cls);
    if ([gBHPatchedClasses containsObject:key]) return;   // 同一类只装一套
    [gBHPatchedClasses addObject:key];

    struct { SEL sel; IMP imp; const char *types; IMP ours; } specs[] = {
        { @selector(tableView:willDisplayCell:forRowAtIndexPath:), (IMP)bh_table_willDisplay, "v@:@@@", (IMP)bh_table_willDisplay },
        { @selector(tableView:heightForRowAtIndexPath:), (IMP)bh_table_heightRow, "d@:@@", (IMP)bh_table_heightRow },
        { @selector(collectionView:willDisplayCell:forItemAtIndexPath:), (IMP)bh_coll_willDisplay, "v@:@@@", (IMP)bh_coll_willDisplay },
        { @selector(collectionView:willDisplaySupplementaryView:forElementKind:atIndexPath:), (IMP)bh_coll_willDisplaySupp, "v@:@@@@", (IMP)bh_coll_willDisplaySupp },
        { @selector(collectionView:layout:sizeForItemAtIndexPath:), (IMP)bh_coll_sizeItem, "{CGSize=dd}@:@@@", (IMP)bh_coll_sizeItem },
    };

    for (size_t i = 0; i < sizeof(specs) / sizeof(specs[0]); i++) {
        SEL sel = specs[i].sel;
        Method m = class_getInstanceMethod(cls, sel);
        if (!m) {
            // 类上没实现这个方法（继承或没写）：不补空实现，保持“没实现就不碰”
            continue;
        }
        IMP cur = method_getImplementation(m);
        if (cur == specs[i].ours) {
            // 子类继承的是父类已 patch 的实现 → 跳过，避免 orig 指向自己
            [BHRemove noteSkipped:key sel:NSStringFromSelector(sel)];
            continue;
        }
        BHStoreOrig(cls, sel, cur);
        method_setImplementation(m, specs[i].imp);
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

__attribute__((constructor))
static void BHRemoveDelegateInstall(void) {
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
        NSLog(@"[BHRemove] delegate patch installed (074R2)");
    });
}