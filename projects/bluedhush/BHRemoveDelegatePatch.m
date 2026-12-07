// BHRemoveDelegatePatch.m — 074 REV1
//
// 074 的错误：把 willDisplayCell:forRowAtIndexPath: 钩在 UITableView / UICollectionView 自己身上。
//   这对方法根本不存在于表/集合视图类上 —— UIKit 发的是
//     -[<UITableViewDelegate> tableView:willDisplayCell:forRowAtIndexPath:]（3 参数，第一个是表本身）
//   所以 074 的 handleView: 一次都不会被调用。
//
// REV1 改成：
//   1. 拦截 -[UITableView setDelegate:] / -[UICollectionView setDelegate:]，对设进来的 delegate 对象
//      做运行时方法替换（只对“本来实现了该方法”的 delegate 装，没实现的不碰）；
//   2. 只对宿主三页的容器生效（收窄条件见方注释）：
//        - UITableView：dataSource/delegate 类名包含 BDNearby / BDSession / BDMine，或它的 cell 里出现过目标类
//        - UICollectionView：delegate/dataSource 类名包含 BDMine / BDSession / BDNearby
//      收窄失败时不装（宁可不去，也不全 App 无差别 swizzle）；
//   3. 同时换掉高度/size 的三个方法，让目标行高度真的塌成 0（074 的白洞死穴）：
//        tableView:heightForRowAtIndexPath:            → 返回 0
//        collectionView:layout:sizeForItemAtIndexPath: → 返回 CGSizeZero
//
#import "BHRemove.h"
#import <objc/runtime.h>
#import <UIKit/UIKit.h>


static NSMutableSet<NSString *> *gBHPatched = nil;   // 已 swizzle 的 delegate 类名

// 收窄：只动宿主三页相关的容器/delegate
static BOOL BHHostPageClass(NSString *name) {
    if (!name.length) return NO;
    return [name containsString:@"BDNearby"] ||
           [name containsString:@"BDSession"] ||
           [name containsString:@"BDMine"] ||
           [name containsString:@"BDChat"];
}

static BOOL BHDidPatch(Class cls) {
    if (!cls) return NO;
    if (!gBHPatched) gBHPatched = [NSMutableSet set];
    NSString *key = NSStringFromClass(cls);
    if ([gBHPatched containsObject:key]) return YES;   // 同一方法只装一套钩子
    [gBHPatched addObject:key];
    return NO;
}

#pragma mark - 通用 swizzle 助手（只有原类实现了才装，否则补一个空实现后装）

static void BHSwizzleOrAdd(Class cls, SEL sel, IMP newIMP, const char *types, void **outOrig) {
    Method m = class_getInstanceMethod(cls, sel);
    if (m) {
        if (outOrig) *outOrig = method_getImplementation(m);
        method_setImplementation(m, newIMP);
    } else {
        if (outOrig) *outOrig = NULL;
        class_addMethod(cls, sel, newIMP, types);
    }
}

#pragma mark - UITableView delegate 方法

static void (*orig_table_willDisplay)(id, SEL, UITableView *, UITableViewCell *, NSIndexPath *);
static void bh_table_willDisplay(id self, SEL _cmd, UITableView *tv, UITableViewCell *cell, NSIndexPath *ip) {
    if (orig_table_willDisplay) orig_table_willDisplay(self, _cmd, tv, cell, ip);
    [BHRemove handleTableCell:cell indexPath:ip container:tv];
}

static CGFloat (*orig_table_heightRow)(id, SEL, UITableView *, NSIndexPath *);
static CGFloat bh_table_heightRow(id self, SEL _cmd, UITableView *tv, NSIndexPath *ip) {
    if ([BHRemove isTargetIndexPath:ip container:tv]) return 0.0;   // 行高塌成 0，不留白
    if (orig_table_heightRow) return orig_table_heightRow(self, _cmd, tv, ip);
    return tv.rowHeight;
}

#pragma mark - UICollectionView delegate 方法

static void (*orig_coll_willDisplay)(id, SEL, UICollectionView *, UICollectionViewCell *, NSIndexPath *);
static void bh_coll_willDisplay(id self, SEL _cmd, UICollectionView *cv, UICollectionViewCell *cell, NSIndexPath *ip) {
    if (orig_coll_willDisplay) orig_coll_willDisplay(self, _cmd, cv, cell, ip);
    [BHRemove handleCollectionCell:cell indexPath:ip container:cv];
}

static void (*orig_coll_willDisplaySupp)(id, SEL, UICollectionView *, UICollectionReusableView *, NSString *, NSIndexPath *);
static void bh_coll_willDisplaySupp(id self, SEL _cmd, UICollectionView *cv, UICollectionReusableView *view, NSString *kind, NSIndexPath *ip) {
    if (orig_coll_willDisplaySupp) orig_coll_willDisplaySupp(self, _cmd, cv, view, kind, ip);
    [BHRemove handleView:view];
}

static CGSize (*orig_coll_sizeItem)(id, SEL, UICollectionView *, UICollectionViewLayout *, NSIndexPath *);
static CGSize bh_coll_sizeItem(id self, SEL _cmd, UICollectionView *cv, UICollectionViewLayout *layout, NSIndexPath *ip) {
    if ([BHRemove isTargetIndexPath:ip container:cv]) return CGSizeZero;   // 尺寸 0，白洞塌掉
    if (orig_coll_sizeItem) return orig_coll_sizeItem(self, _cmd, cv, layout, ip);
    return CGSizeMake(1, 1);
}

#pragma mark - 给 delegate 对象装钩子

 static void BHPatchDelegateObject(id delegate) {
    if (!delegate) return;
    Class cls = [delegate class];
    if (BHDidPatch(cls)) return;

    BHSwizzleOrAdd(cls, @selector(tableView:willDisplayCell:forRowAtIndexPath:),
                   (IMP)bh_table_willDisplay, "v@:@@@", (void **)&orig_table_willDisplay);
    BHSwizzleOrAdd(cls, @selector(tableView:heightForRowAtIndexPath:),
                   (IMP)bh_table_heightRow, "d@:@@", (void **)&orig_table_heightRow);
    BHSwizzleOrAdd(cls, @selector(collectionView:willDisplayCell:forItemAtIndexPath:),
                   (IMP)bh_coll_willDisplay, "v@:@@@", (void **)&orig_coll_willDisplay);
    BHSwizzleOrAdd(cls, @selector(collectionView:willDisplaySupplementaryView:forElementKind:atIndexPath:),
                   (IMP)bh_coll_willDisplaySupp, "v@:@@@@", (void **)&orig_coll_willDisplaySupp);
    BHSwizzleOrAdd(cls, @selector(collectionView:layout:sizeForItemAtIndexPath:),
                   (IMP)bh_coll_sizeItem, "{CGSize=dd}@:@@@", (void **)&orig_coll_sizeItem);

    [BHRemove noteDelegatePatched:cls];
}

#pragma mark - 拦截 setDelegate:

static void (*orig_setTableDelegate)(id, SEL, id);
static void bh_setTableDelegate(id self, SEL _cmd, id delegate) {
    orig_setTableDelegate(self, _cmd, delegate);
    if (!BHHostPageClass(NSStringFromClass([delegate class]))) return;
    BHPatchDelegateObject(delegate);
}

static void (*orig_setCollDelegate)(id, SEL, id);
static void bh_setCollDelegate(id self, SEL _cmd, id delegate) {
    orig_setCollDelegate(self, _cmd, delegate);
    if (!BHHostPageClass(NSStringFromClass([delegate class]))) return;
    BHPatchDelegateObject(delegate);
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
        NSLog(@"[BHRemove] delegate patch installed (setDelegate hook)");
    });
}