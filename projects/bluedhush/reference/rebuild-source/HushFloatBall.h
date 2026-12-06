// HushFloatBall.h — 悬浮球（反编译报告 §6）
// 透明底 + 黑色阴影的圆形图片按钮；点球开设置面板；拖动松手才写 runtime_ball_center。
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface HushFloatBall : UIView

@property (nonatomic, strong) UIImageView *iconView;

- (instancetype)initWithFrame:(CGRect)frame;
- (void)refreshIcon;
- (void)onTap;
- (void)onPan:(UIPanGestureRecognizer *)g;

// 复刻工程新增：把球挂到 keyWindow 上（原插件注入位置见反编译报告 §6.3，
// 此处用 keyWindow 兜底；宿主窗口结构确认后按原位置改）。
+ (void)inject;
// 面板打开/关闭时隐藏/恢复悬浮球，避免球盖住面板按钮吃掉触摸
+ (void)setPanelVisible:(BOOL)visible;

@end

NS_ASSUME_NONNULL_END
