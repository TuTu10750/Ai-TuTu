// HushActivationUI.m — 激活码输入 / 更换 UI
// 纪律：UI 只调用既有 +[HushLicense activateWithCode:error:]，按其真实返回值刷新界面；
// 不写 g_hushActivated / 不写任何持久化授权键 / 不清除旧激活 / 不记录输入码。
#import "HushActivationUI.h"
#import "HushLicense.h"
#import "HushLogger.h"

@implementation HushActivationUI

+ (NSString *)expiryText {
    NSTimeInterval ts = [HushLicense expiryTimestamp];
    if (ts <= 0) return @"—";
    NSDateFormatter *f = [[NSDateFormatter alloc] init];
    f.dateFormat = @"yyyy-MM-dd HH:mm";
    return [f stringFromDate:[NSDate dateWithTimeIntervalSince1970:ts]];
}

+ (void)presentFromViewController:(UIViewController *)viewController
                          editing:(BOOL)editing
                       completion:(void (^)(BOOL))completion {
    if (!viewController) return;
    BOOL activated = [HushLicense isActivated];
    NSString *title = editing ? @"更换激活码" : @"激活";
    NSString *message = activated ? @"输入新的激活码后确认；校验失败时原激活状态保持不变。"
                                  : @"请输入激活码后确认。";
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                  message:message
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"激活码";
        tf.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
        tf.autocorrectionType = UITextAutocorrectionTypeNo;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:^(UIAlertAction *a) {
        (void)a;
        [HushLogger log:@"[Activation] 用户取消输入（editing=%d）", editing ? 1 : 0];
    }]];
    __weak UIAlertController *weakAlert = alert;
    [alert addAction:[UIAlertAction actionWithTitle:@"确认" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        (void)a;
        NSString *code = weakAlert.textFields.firstObject.text ?: @"";
        code = [code stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (code.length == 0) {
            [HushLogger log:@"[Activation] 输入为空，未调用校验"];
            UIAlertController *tip = [UIAlertController alertControllerWithTitle:@"请输入激活码"
                                                                        message:nil
                                                                 preferredStyle:UIAlertControllerStyleAlert];
            [tip addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
            [viewController presentViewController:tip animated:YES completion:nil];
            if (completion) completion(NO);
            return;
        }
        NSError *error = nil;
        BOOL ok = [HushLicense activateWithCode:code error:&error];
        // 只记录状态与失败原因，绝不记录输入码或任何可还原激活码的内容
        [HushLogger log:@"[Activation] 校验结果=%@（editing=%d）",
            ok ? @"成功" : @"失败", editing ? 1 : 0];
        if (!ok) {
            NSString *reason = error.localizedDescription ?: @"激活码校验失败";
            UIAlertController *fail = [UIAlertController alertControllerWithTitle:@"激活失败"
                                                                         message:reason
                                                                  preferredStyle:UIAlertControllerStyleAlert];
            [fail addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
            [viewController presentViewController:fail animated:YES completion:nil];
            if (completion) completion(NO);
            return;
        }
        UIAlertController *done = [UIAlertController alertControllerWithTitle:@"激活成功"
                                                                     message:editing ? @"新的激活码已生效。" : @"激活完成，受限开关现在可以打开。"
                                                              preferredStyle:UIAlertControllerStyleAlert];
        [done addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
        [viewController presentViewController:done animated:YES completion:nil];
        if (completion) completion(YES);
    }]];
    [viewController presentViewController:alert animated:YES completion:nil];
}

@end