// BHOverlay.h — 悬浮球入口 + 水晶球面板
#import <UIKit/UIKit.h>

@interface BHOverlay : NSObject
/// 在主队列调用；内部自己找前台 windowScene，失败则退回 keyWindow。
+ (void)install;
/// REV15 §1.4：防抖判定——present 后 0.5 秒内的任何关闭动作返回 YES（调用方直接丢弃并已记日志）。
+ (BOOL)dropCloseShouldSkip:(NSString *)where;
@end
