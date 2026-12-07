// BHRemove.h — 074 REV2
#import <UIKit/UIKit.h>

@interface BHRemove : NSObject
+ (void)install;

+ (void)handleTableCell:(UITableViewCell *)cell indexPath:(NSIndexPath *)ip container:(UITableView *)tv;
+ (void)handleCollectionCell:(UICollectionViewCell *)cell indexPath:(NSIndexPath *)ip container:(UICollectionView *)cv;
+ (void)handleSupplementary:(UICollectionReusableView *)view
                       kind:(NSString *)kind
                 indexPath:(NSIndexPath *)ip
                 container:(UICollectionView *)cv;
+ (BOOL)isTargetIndexPath:(NSIndexPath *)ip container:(UIView *)container;

+ (void)noteDelegatePatched:(Class)cls;
+ (void)noteSkipped:(NSString *)clsName sel:(NSString *)selName;
+ (void)resetCache;   // 开关变化时清缓存（由高度/size 方法里查开关的路径调用）
@end