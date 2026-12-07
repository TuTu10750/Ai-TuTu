// BHRemoveHooks.xm — 074 去广三页的“展示时机”钩子（Logos）
//
// 为什么用 willDisplay 而不是 numberOfRows/cellForRow：
//   dump 6 份里没有任何数据源的类/方法名（只有视图类名 + frame），073 就是因此用不了路线 A；
//   再深一层，宿主表/集合的数据源在运行时才是最终答案，写死猜测方法名会踩 hook 纪律。
//   这里只挂 UIKit 自己在展示前必调的两个方法（willDisplayCell / willDisplaySupplementaryView），
//   它们属于我们自己的“观察位”，不改宿主数据源语义；命中目标就 hidden=YES 并让 BHRemove
//   在 CATransaction 结束后 reloadData 一次，行高由 UIKit 依内容重新算。
//
// 纪律：入口先判开关，开关全关直接 %orig 返回；只 hidden，不碰 frame、不调重排、不动 contentOffset。

#import "BHRemove.h"

@interface UITableView (BHRemoveHook)
@end

@interface UICollectionView (BHRemoveHook)
@end

%hook UITableView

- (void)willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    %orig;
    [BHRemove handleView:cell];
}

%end

%hook UICollectionView

- (void)willDisplayCell:(UICollectionViewCell *)cell forItemAtIndexPath:(NSIndexPath *)indexPath {
    %orig;
    [BHRemove handleView:cell];
}

- (void)willDisplaySupplementaryView:(UICollectionReusableView *)view
                  forElementKind:(NSString *)kind
                     atIndexPath:(NSIndexPath *)indexPath {
    %orig;
    [BHRemove handleView:view];
}

%end