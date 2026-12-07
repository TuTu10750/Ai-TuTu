// BHRemove.h — 074 去广三页（路线 A：展示时机 hidden + reloadData 让行高塌陷）
#import <UIKit/UIKit.h>

@interface BHRemove : NSObject
+ (void)install;
+ (void)handleView:(UIView *)view;
@end