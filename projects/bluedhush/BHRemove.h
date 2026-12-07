// BHRemove.h — 074 REV1 去广三页（delegate 层 willDisplay + 行高/size 塌零）
#import <UIKit/UIKit.h>

@interface BHRemove : NSObject
+ (void)install;

// delegate swizzle 的回调入口
+ (void)handleView:(UIView *)view;
+ (void)handleTableCell:(UITableViewCell *)cell indexPath:(NSIndexPath *)ip container:(UITableView *)tv;
+ (void)handleCollectionCell:(UICollectionViewCell *)cell indexPath:(NSIndexPath *)ip container:(UICollectionView *)cv;
+ (BOOL)isTargetIndexPath:(NSIndexPath *)ip container:(UIView *)container;
+ (void)noteDelegatePatched:(Class)cls;
@end