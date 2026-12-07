// BHRemove.h — 073 去广三页（按真机 BHViewDump 类名）
// 只做“隐藏 + 归零尺寸 + 让父容器重排”，全部挂在已有开关上，默认开，不新增 key。
#import <UIKit/UIKit.h>

@interface BHRemove : NSObject
+ (void)install;
@end