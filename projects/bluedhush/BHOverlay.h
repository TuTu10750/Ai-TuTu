// BHOverlay.h — 悬浮球入口 + 水晶球面板
#import <UIKit/UIKit.h>

@interface BHOverlay : NSObject
/// 在主队列调用；内部自己找前台 windowScene，失败则退回 keyWindow。
+ (void)install;
@end
