// HushActivationUI.h — 激活码输入 / 更换 UI（只调用既有 HushLicense 校验入口，不写授权状态）
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface HushActivationUI : NSObject

// editing = NO：未激活时的首次激活入口；editing = YES：已激活后的「更换激活码」入口。
// completion 只在调用既有校验入口后回调，activated 为 +[HushLicense activateWithCode:error:] 的真实结果。
+ (void)presentFromViewController:(UIViewController *)viewController
                          editing:(BOOL)editing
                       completion:(nullable void (^)(BOOL activated))completion;

// 「已激活」行显示的到期文案（到期时间来自 HushLicense expiryTimestamp，不写授权状态）。
+ (NSString *)expiryText;

@end

NS_ASSUME_NONNULL_END