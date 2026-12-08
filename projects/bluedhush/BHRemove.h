// BHRemove.h — 074 REV3
#import <UIKit/UIKit.h>

typedef NS_ENUM(NSUInteger, BHGroupMask);
typedef NSUInteger BHGroupType;

@interface BHRemoveSweep : NSObject
+ (void)install;
+ (void)sweepNow;
+ (void)sweepThrottled;
@end

// REV8 §1.3：安装日志统一读这里，避免连续几轮写死旧 tag 文案
NSString *BHCurrentBuildTag(void);
void BHChatKickHeaderRelayout(void);

@interface BHRemove : NSObject
+ (void)install;

+ (void)handleTableCell:(UITableViewCell *)cell indexPath:(NSIndexPath *)ip container:(UITableView *)tv;
+ (void)handleCollectionCell:(UICollectionViewCell *)cell indexPath:(NSIndexPath *)ip container:(UICollectionView *)cv;
+ (void)handleSupplementary:(UICollectionReusableView *)view
                       kind:(NSString *)kind
                 indexPath:(NSIndexPath *)ip
                 container:(UICollectionView *)cv;
+ (BOOL)isTargetIndexPath:(NSIndexPath *)ip container:(UIView *)container;

+ (void)markTarget:(UIView *)cell group:(BHGroupType)group container:(UIView *)container indexPath:(NSIndexPath *)ip;
+ (void)purgeIfDirty:(NSIndexPath *)ip container:(UIView *)container;
+ (void)resetCache;
+ (BOOL)isDelegatePatched:(Class)cls;   // REV15 §1.3
+ (NSInteger)purgeResidual:(UIView *)container;   // REV15 §1.6

+ (void)noteDelegatePatched:(Class)cls;
+ (void)noteSkipped:(NSString *)clsName sel:(NSString *)selName;
@end