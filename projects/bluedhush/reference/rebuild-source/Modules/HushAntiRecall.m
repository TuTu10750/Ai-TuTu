// HushAntiRecall.m — AntiRecall 模块 hook 注册表（由 manifest.json 生成，共 118 条）
// 7.50.3 宿主核对：127 条清单 − 17 条已死 + 8 条改名新增（见生成器 ANTIRECALL_RENAMES）。
// 18 条已确认行为（开关门禁/拦截/日志，见 ANTIRECALL_IMPL），其余 100 条透传 + TODO。
// 安装入口：已装标志位 → 逐条 HushPatch 注册 → 写回标志位 → 日志。
#import "HushAntiRecallSnapshot.h"
#import "HushPatch.h"
#import "HushConfig.h"
#import "HushLogger.h"

#import "HushLicense.h"
#import <UIKit/UIKit.h>

// 桩头文件（syntaxcheck/）未声明、真 iOS SDK 里有的方法，前向声明以便语法检查。
// 签名与真 SDK 一致，实机编译时只是重复声明，无影响。
@interface NSObject (HushAntiRecallDecls)
- (IMP)methodForSelector:(SEL)aSelector;
@end
@interface NSNumber (HushAntiRecallDecls)
- (unsigned long long)unsignedLongLongValue;
@end
@interface UIView (HushAntiRecallDecls)
- (NSArray *)subviews;
@end

// ---- 辅助：_HushKeyValue（反编译报告 §1.9）----
// 动态 getter 解析链：字典直取 → 依次试 get<Key>/is<Key>/_<key>/<key>（与原链同序）
// → 取不到返回 nil。原链还有 ivar 回退（sub_0x3b630，未展开，见报告 §11 第 2 项），此处暂不做。
static id HushAntiRecallKeyValue(id target, NSString *key) {
    if (!target || key.length == 0) return nil;
    if ([target isKindOfClass:[NSDictionary class]]) return [target objectForKey:key];
    NSString *cap = key.length > 1
        ? [[[key substringToIndex:1] uppercaseString] stringByAppendingString:[key substringFromIndex:1]]
        : [key uppercaseString];
    NSArray<NSString *> *cands = @[
        [@"get" stringByAppendingString:cap],
        [@"is" stringByAppendingString:cap],
        [@"_" stringByAppendingString:key],
        key,
    ];
    for (NSString *cand in cands) {
        SEL sel = NSSelectorFromString(cand);
        if ([target respondsToSelector:sel]) return [target performSelector:sel];
    }
    return nil;
}

// 在视图树里找第一张非空图片（闪照抢救 countDown 用）。
static UIImage *HushAntiRecallFindImageInView(id view) {
    if (!view) return nil;
    if ([view isKindOfClass:[UIImageView class]]) {
        UIImage *img = ((UIImageView *)view).image;
        if (img) return img;
    }
    for (id sub in [view subviews]) {
        UIImage *img = HushAntiRecallFindImageInView(sub);
        if (img) return img;
    }
    return nil;
}

// BDAutoDestoryImageViewController bluedxTipDoneAction — 透传 + TODO
static void (*orig_BDAutoDestoryImageViewController_bluedxTipDoneAction)(id, SEL);
static void HushRepl_BDAutoDestoryImageViewController_bluedxTipDoneAction(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDAutoDestoryImageViewController_bluedxTipDoneAction"];
    // TODO: 阅后即焚页生命周期/按钮；原替换行为未逐行确认，先透传。
    orig_BDAutoDestoryImageViewController_bluedxTipDoneAction(self, _cmd);
}

// BDAutoDestoryImageViewController countDown — 已确认行为
static void (*orig_BDAutoDestoryImageViewController_countDown)(id, SEL);
static void HushRepl_BDAutoDestoryImageViewController_countDown(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDAutoDestoryImageViewController_countDown"];
    // 闪照抢救：倒计时页（反编译报告 §3.2）。switch_flash_photo 开时先抓图再放行原实现；
    // 抓图：contentImage 优先，取不到扫子视图找 UIImageView（最多 4 次尝试）。
    if ([[HushConfig shared] isEnabled:@"switch_flash_photo"]) {
        UIImage *img = nil;
        for (int attempt = 0; attempt < 4 && !img; attempt++) {
            id cand = HushAntiRecallKeyValue(self, @"contentImage");
            if ([cand isKindOfClass:[UIImage class]]) img = cand;
            if (!img) {
                id view = HushAntiRecallKeyValue(self, @"view");
                if ([view isKindOfClass:[UIView class]]) img = HushAntiRecallFindImageInView(view);
            }
            // TODO: 每次尝试间短暂等待（原实现延时重试；此处不睡主线程，待异步化）。
        }
        if (img) {
            // TODO: 归档抓到的图（闪照归档基础设施未实现）。
        }
    }
    orig_BDAutoDestoryImageViewController_countDown(self, _cmd);
}

// BDAutoDestoryImageViewController destoryChatAddTimeAction — 透传 + TODO
static void (*orig_BDAutoDestoryImageViewController_destoryChatAddTimeAction)(id, SEL);
static void HushRepl_BDAutoDestoryImageViewController_destoryChatAddTimeAction(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDAutoDestoryImageViewController_destoryChatAddTimeAction"];
    // TODO: 阅后即焚页生命周期/按钮；原替换行为未逐行确认，先透传。
    orig_BDAutoDestoryImageViewController_destoryChatAddTimeAction(self, _cmd);
}

// BDAutoDestoryImageViewController exitAction — 透传 + TODO
static void (*orig_BDAutoDestoryImageViewController_exitAction)(id, SEL);
static void HushRepl_BDAutoDestoryImageViewController_exitAction(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDAutoDestoryImageViewController_exitAction"];
    // TODO: 阅后即焚页生命周期/按钮；原替换行为未逐行确认，先透传。
    orig_BDAutoDestoryImageViewController_exitAction(self, _cmd);
}

// BDAutoDestoryImageViewController finishReview — 已确认行为
static void (*orig_BDAutoDestoryImageViewController_finishReview)(id, SEL);
static void HushRepl_BDAutoDestoryImageViewController_finishReview(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDAutoDestoryImageViewController_finishReview"];
    // 闪照看完点“完成”：拦截销毁流程，先抢救再放行（反编译报告 §3.3）。
    if ([[HushConfig shared] isEnabled:@"switch_flash_photo"]) {
        [HushLogger log:@"[Chat] 已拦截闪照自动销毁 finishReview"];
        // TODO: 销毁前抢救当前图（与 countDown 同源：抓 contentImage/子视图后归档）。
    }
    orig_BDAutoDestoryImageViewController_finishReview(self, _cmd);
}

// BDAutoDestoryImageViewController initBluexTipView — 透传 + TODO
static void (*orig_BDAutoDestoryImageViewController_initBluexTipView)(id, SEL);
static void HushRepl_BDAutoDestoryImageViewController_initBluexTipView(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDAutoDestoryImageViewController_initBluexTipView"];
    // TODO: 阅后即焚页生命周期/按钮；原替换行为未逐行确认，先透传。
    orig_BDAutoDestoryImageViewController_initBluexTipView(self, _cmd);
}

// BDAutoDestoryImageViewController isVertify — 透传 + TODO
static BOOL (*orig_BDAutoDestoryImageViewController_isVertify)(id, SEL);
static BOOL HushRepl_BDAutoDestoryImageViewController_isVertify(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDAutoDestoryImageViewController_isVertify"];
    // TODO: 阅后即焚页生命周期/按钮；原替换行为未逐行确认，先透传。
    return orig_BDAutoDestoryImageViewController_isVertify(self, _cmd);
}

// BDAutoDestoryImageViewController popBack — 透传 + TODO
static void (*orig_BDAutoDestoryImageViewController_popBack)(id, SEL);
static void HushRepl_BDAutoDestoryImageViewController_popBack(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDAutoDestoryImageViewController_popBack"];
    // TODO: 阅后即焚页生命周期/按钮；原替换行为未逐行确认，先透传。
    orig_BDAutoDestoryImageViewController_popBack(self, _cmd);
}

// BDAutoDestoryImageViewController setTakeScreenBlock: — 透传 + TODO
static void (*orig_BDAutoDestoryImageViewController_setTakeScreenBlock_)(id, SEL, id);
static void HushRepl_BDAutoDestoryImageViewController_setTakeScreenBlock_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] BDAutoDestoryImageViewController_setTakeScreenBlock_"];
    // TODO: 阅后即焚页生命周期/按钮；原替换行为未逐行确认，先透传。
    orig_BDAutoDestoryImageViewController_setTakeScreenBlock_(self, _cmd, a0);
}

// BDAutoDestoryImageViewController viewDidLoad — 透传 + TODO
static void (*orig_BDAutoDestoryImageViewController_viewDidLoad)(id, SEL);
static void HushRepl_BDAutoDestoryImageViewController_viewDidLoad(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDAutoDestoryImageViewController_viewDidLoad"];
    // TODO: 阅后即焚页生命周期/按钮；原替换行为未逐行确认，先透传。
    orig_BDAutoDestoryImageViewController_viewDidLoad(self, _cmd);
}

// BDAutoDestoryImageViewController viewWillAppear: — 透传 + TODO
static void (*orig_BDAutoDestoryImageViewController_viewWillAppear_)(id, SEL, BOOL);
static void HushRepl_BDAutoDestoryImageViewController_viewWillAppear_(id self, SEL _cmd, BOOL animated) {
    [HushLogger log:@"[Call] BDAutoDestoryImageViewController_viewWillAppear_"];
    // TODO: 阅后即焚页生命周期/按钮；原替换行为未逐行确认，先透传。
    orig_BDAutoDestoryImageViewController_viewWillAppear_(self, _cmd, animated);
}

// BDChatBasicCell setLimitMessageState — 透传 + TODO
static void (*orig_BDChatBasicCell_setLimitMessageState)(id, SEL);
static void HushRepl_BDChatBasicCell_setLimitMessageState(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDChatBasicCell_setLimitMessageState"];
    // TODO: 聊天消息 Cell 布局/数据；原替换行为未逐行确认，先透传。
    orig_BDChatBasicCell_setLimitMessageState(self, _cmd);
}

// BDChatBasicCell setupData — 透传 + TODO
static void (*orig_BDChatBasicCell_setupData)(id, SEL);
static void HushRepl_BDChatBasicCell_setupData(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDChatBasicCell_setupData"];
    // TODO: 聊天消息 Cell 布局/数据；原替换行为未逐行确认，先透传。
    orig_BDChatBasicCell_setupData(self, _cmd);
    HushSnapApplyBadge(self);
}

// BDChatBasicCell tipsHeight — 透传 + TODO
static double (*orig_BDChatBasicCell_tipsHeight)(id, SEL);
static double HushRepl_BDChatBasicCell_tipsHeight(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDChatBasicCell_tipsHeight"];
    // TODO: 聊天消息 Cell 布局/数据；原替换行为未逐行确认，先透传。
    return orig_BDChatBasicCell_tipsHeight(self, _cmd);
}

// BDChatHeartSoulmateCell layoutSubviews — 透传 + TODO
static void (*orig_BDChatHeartSoulmateCell_layoutSubviews)(id, SEL);
static void HushRepl_BDChatHeartSoulmateCell_layoutSubviews(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDChatHeartSoulmateCell_layoutSubviews"];
    // TODO: 聊天消息 Cell 布局/数据；原替换行为未逐行确认，先透传。
    orig_BDChatHeartSoulmateCell_layoutSubviews(self, _cmd);
}

// BDChatImageCell setupData — 透传 + TODO
static void (*orig_BDChatImageCell_setupData)(id, SEL);
static void HushRepl_BDChatImageCell_setupData(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDChatImageCell_setupData"];
    // TODO: 聊天消息 Cell 布局/数据；原替换行为未逐行确认，先透传。
    orig_BDChatImageCell_setupData(self, _cmd);
}

// BDChatProtectionManager is_prohibit_chat_screenshot — 已确认行为
static long long (*orig_BDChatProtectionManager_is_prohibit_chat_screenshot)(id, SEL);
static long long HushRepl_BDChatProtectionManager_is_prohibit_chat_screenshot(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDChatProtectionManager_is_prohibit_chat_screenshot"];
    // 与 BDMessageViewController 版同名同义，按已确认行为对称实现（待真机验证）：
    // switch_screenshot 开时返回 NO（允许截屏），关时走原实现。
    if ([[HushConfig shared] isEnabled:@"switch_screenshot"]) return NO;
    return orig_BDChatProtectionManager_is_prohibit_chat_screenshot(self, _cmd);
}

// BDChatProtectionModel is_prohibit_chat_screenshot — 已确认行为
static long long (*orig_BDChatProtectionModel_is_prohibit_chat_screenshot)(id, SEL);
static long long HushRepl_BDChatProtectionModel_is_prohibit_chat_screenshot(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDChatProtectionModel_is_prohibit_chat_screenshot"];
    // 与 BDMessageViewController 版同名同义，按已确认行为对称实现（待真机验证）：
    // switch_screenshot 开时返回 NO（允许截屏），关时走原实现。
    if ([[HushConfig shared] isEnabled:@"switch_screenshot"]) return NO;
    return orig_BDChatProtectionModel_is_prohibit_chat_screenshot(self, _cmd);
}

// BDChatSafeTipCell setupData — 透传 + TODO
static void (*orig_BDChatSafeTipCell_setupData)(id, SEL);
static void HushRepl_BDChatSafeTipCell_setupData(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDChatSafeTipCell_setupData"];
    // TODO: 聊天消息 Cell 布局/数据；原替换行为未逐行确认，先透传。
    orig_BDChatSafeTipCell_setupData(self, _cmd);
}

// BDChatSafeTipCell systemLayoutSizeFittingSize: — 透传 + TODO
static CGSize (*orig_BDChatSafeTipCell_systemLayoutSizeFittingSize_)(id, SEL, CGSize);
static CGSize HushRepl_BDChatSafeTipCell_systemLayoutSizeFittingSize_(id self, SEL _cmd, CGSize size) {
    [HushLogger log:@"[Call] BDChatSafeTipCell_systemLayoutSizeFittingSize_"];
    // TODO: 聊天消息 Cell 布局/数据；原替换行为未逐行确认，先透传。
    return orig_BDChatSafeTipCell_systemLayoutSizeFittingSize_(self, _cmd, size);
}

// BDChatSafeTipCell systemLayoutSizeFittingSize:withHorizontalFittingPriority:verticalFittingPriority: — 透传 + TODO
static CGSize (*orig_BDChatSafeTipCell_systemLayoutSizeFittingSize_withHorizontalFittingPriority_verticalFittingPriority_)(id, SEL, CGSize, float, float);
static CGSize HushRepl_BDChatSafeTipCell_systemLayoutSizeFittingSize_withHorizontalFittingPriority_verticalFittingPriority_(id self, SEL _cmd, CGSize size, float hPriority, float vPriority) {
    [HushLogger log:@"[Call] BDChatSafeTipCell_systemLayoutSizeFittingSize_withHorizontalFittingPriority_verticalFittingPriority_"];
    // TODO: 聊天消息 Cell 布局/数据；原替换行为未逐行确认，先透传。
    return orig_BDChatSafeTipCell_systemLayoutSizeFittingSize_withHorizontalFittingPriority_verticalFittingPriority_(self, _cmd, size, hPriority, vPriority);
}

// BDChatTextAndFaceCell layoutSubviews — 透传 + TODO
static void (*orig_BDChatTextAndFaceCell_layoutSubviews)(id, SEL);
static void HushRepl_BDChatTextAndFaceCell_layoutSubviews(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDChatTextAndFaceCell_layoutSubviews"];
    // TODO: 聊天消息 Cell 布局/数据；原替换行为未逐行确认，先透传。
    orig_BDChatTextAndFaceCell_layoutSubviews(self, _cmd);
}

// BDChatTextAndFaceCell setupData — 透传 + TODO
static void (*orig_BDChatTextAndFaceCell_setupData)(id, SEL);
static void HushRepl_BDChatTextAndFaceCell_setupData(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDChatTextAndFaceCell_setupData"];
    // TODO: 聊天消息 Cell 布局/数据；原替换行为未逐行确认，先透传。
    orig_BDChatTextAndFaceCell_setupData(self, _cmd);
}

// BDChatTextAndFaceCellPrivateOther setupData — 透传 + TODO
static void (*orig_BDChatTextAndFaceCellPrivateOther_setupData)(id, SEL);
static void HushRepl_BDChatTextAndFaceCellPrivateOther_setupData(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDChatTextAndFaceCellPrivateOther_setupData"];
    // TODO: 聊天消息 Cell 布局/数据；原替换行为未逐行确认，先透传。
    orig_BDChatTextAndFaceCellPrivateOther_setupData(self, _cmd);
}

// BDChatTextAndFaceCellSelf setupData — 透传 + TODO
static void (*orig_BDChatTextAndFaceCellSelf_setupData)(id, SEL);
static void HushRepl_BDChatTextAndFaceCellSelf_setupData(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDChatTextAndFaceCellSelf_setupData"];
    // TODO: 聊天消息 Cell 布局/数据；原替换行为未逐行确认，先透传。
    orig_BDChatTextAndFaceCellSelf_setupData(self, _cmd);
}

// BDChatVideoCell setupData — 透传 + TODO
static void (*orig_BDChatVideoCell_setupData)(id, SEL);
static void HushRepl_BDChatVideoCell_setupData(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDChatVideoCell_setupData"];
    // TODO: 聊天消息 Cell 布局/数据；原替换行为未逐行确认，先透传。
    orig_BDChatVideoCell_setupData(self, _cmd);
}

// BDDestoryChatCell prepareForReuse — 透传 + TODO
static void (*orig_BDDestoryChatCell_prepareForReuse)(id, SEL);
static void HushRepl_BDDestoryChatCell_prepareForReuse(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDDestoryChatCell_prepareForReuse"];
    // TODO: 原替换行为未逐行确认（反编译报告未覆盖）；先透传，需按原 IMP 地址反编译后填。
    orig_BDDestoryChatCell_prepareForReuse(self, _cmd);
}

// BDDestoryChatCell setImageURL: — 透传 + TODO
static void (*orig_BDDestoryChatCell_setImageURL_)(id, SEL, id);
static void HushRepl_BDDestoryChatCell_setImageURL_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] BDDestoryChatCell_setImageURL_"];
    // TODO: 原替换行为未逐行确认（反编译报告未覆盖）；先透传，需按原 IMP 地址反编译后填。
    orig_BDDestoryChatCell_setImageURL_(self, _cmd, a0);
}

// BDDestoryChatCell setVideoURL: — 透传 + TODO
static void (*orig_BDDestoryChatCell_setVideoURL_)(id, SEL, id);
static void HushRepl_BDDestoryChatCell_setVideoURL_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] BDDestoryChatCell_setVideoURL_"];
    // TODO: 原替换行为未逐行确认（反编译报告未覆盖）；先透传，需按原 IMP 地址反编译后填。
    orig_BDDestoryChatCell_setVideoURL_(self, _cmd, a0);
}

// BDDestoryChatCell setupData — 透传 + TODO
static void (*orig_BDDestoryChatCell_setupData)(id, SEL);
static void HushRepl_BDDestoryChatCell_setupData(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDDestoryChatCell_setupData"];
    // TODO: 原替换行为未逐行确认（反编译报告未覆盖）；先透传，需按原 IMP 地址反编译后填。
    orig_BDDestoryChatCell_setupData(self, _cmd);
}

// BDMessageViewController chatKeyBoardWillChangeFrameWithNewFrame:animationTime:keyBoardState: — 透传 + TODO
static void (*orig_BDMessageViewController_chatKeyBoardWillChangeFrameWithNewFrame_animationTime_keyBoardState_)(id, SEL, CGRect, double, int);
static void HushRepl_BDMessageViewController_chatKeyBoardWillChangeFrameWithNewFrame_animationTime_keyBoardState_(id self, SEL _cmd, CGRect newFrame, double animationTime, int keyBoardState) {
    [HushLogger log:@"[Call] BDMessageViewController_chatKeyBoardWillChangeFrameWithNewFrame_animationTime_keyBoardState_"];
    // TODO: 聊天页生命周期/消息处理；原替换行为未逐行确认，先透传。
    orig_BDMessageViewController_chatKeyBoardWillChangeFrameWithNewFrame_animationTime_keyBoardState_(self, _cmd, newFrame, animationTime, keyBoardState);
}

// BDMessageViewController checkSendScreenshotTip — 已确认行为
static void (*orig_BDMessageViewController_checkSendScreenshotTip)(id, SEL);
static void HushRepl_BDMessageViewController_checkSendScreenshotTip(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDMessageViewController_checkSendScreenshotTip"];
    // 截屏提示拦截（反编译报告 §8.2）：switch_screenshot 开时记日志、不调原实现。
    if ([[HushConfig shared] isEnabled:@"switch_screenshot"]) {
        [HushLogger log:@"[Chat] 已拦截截屏提示"];
        return;
    }
    orig_BDMessageViewController_checkSendScreenshotTip(self, _cmd);
}

// BDMessageViewController didReceivePhotoLook: — 已确认行为
static void (*orig_BDMessageViewController_didReceivePhotoLook_)(id, SEL, id);
static void HushRepl_BDMessageViewController_didReceivePhotoLook_(id self, SEL _cmd, id receipt) {
    [HushLogger log:@"[Call] BDMessageViewController_didReceivePhotoLook_"];
    // 原实现先跑（回执处理），再走后悔药门禁（反编译报告 §3.7）。
    orig_BDMessageViewController_didReceivePhotoLook_(self, _cmd, receipt);
    if (![[HushConfig shared] isEnabled:@"switch_regret_auto"]) return;
    // 回执里的 msgId/sid 由原插件的提取辅助取（sub_0x5d470/sub_0x5d580，字段名未确认）；
    // 此处先按常见字段名试取，取不到只记通用日志，不影响调度 TODO。
    id msgId = HushAntiRecallKeyValue(receipt, @"msgId");
    id sid = HushAntiRecallKeyValue(receipt, @"sid");
    if (!sid) sid = HushAntiRecallKeyValue(receipt, @"sessionId");
    if (msgId && sid &&
        [msgId respondsToSelector:@selector(unsignedLongLongValue)] &&
        [sid respondsToSelector:@selector(unsignedLongLongValue)]) {
        [HushLogger log:@"[Chat][后悔药·自动] 收到照片已阅回执 msgId=%llu sid=%llu",
            (unsigned long long)[msgId unsignedLongLongValue],
            (unsigned long long)[sid unsignedLongLongValue]];
    } else {
        [HushLogger log:@"[Chat][后悔药·自动] 收到照片已阅回执（msgId/sid 未取到）"];
    }
    // TODO: 后悔药自动撤回调度（反编译报告 §3.7）：按 regret_auto_read_delay
    // （默认 10 秒，限 1–100 秒）在 110 秒可撤窗口内自动撤回，超窗放弃。
}

// BDMessageViewController didReceivePhotoRevoke: — 已确认行为
static void (*orig_BDMessageViewController_didReceivePhotoRevoke_)(id, SEL, id);
static void HushRepl_BDMessageViewController_didReceivePhotoRevoke_(id self, SEL _cmd, id receipt) {
    [HushLogger log:@"[Call] BDMessageViewController_didReceivePhotoRevoke_"];
    // 原实现先跑（回执处理），再走后悔药门禁（反编译报告 §3.7）。
    orig_BDMessageViewController_didReceivePhotoRevoke_(self, _cmd, receipt);
    if (![[HushConfig shared] isEnabled:@"switch_regret_auto"]) return;
    // 回执里的 msgId/sid 由原插件的提取辅助取（sub_0x5d470/sub_0x5d580，字段名未确认）；
    // 此处先按常见字段名试取，取不到只记通用日志，不影响调度 TODO。
    id msgId = HushAntiRecallKeyValue(receipt, @"msgId");
    id sid = HushAntiRecallKeyValue(receipt, @"sid");
    if (!sid) sid = HushAntiRecallKeyValue(receipt, @"sessionId");
    if (msgId && sid &&
        [msgId respondsToSelector:@selector(unsignedLongLongValue)] &&
        [sid respondsToSelector:@selector(unsignedLongLongValue)]) {
        [HushLogger log:@"[Chat][后悔药·自动] 收到照片已阅回执 msgId=%llu sid=%llu",
            (unsigned long long)[msgId unsignedLongLongValue],
            (unsigned long long)[sid unsignedLongLongValue]];
    } else {
        [HushLogger log:@"[Chat][后悔药·自动] 收到照片已阅回执（msgId/sid 未取到）"];
    }
    // TODO: 后悔药自动撤回调度（反编译报告 §3.7）：按 regret_auto_read_delay
    // （默认 10 秒，限 1–100 秒）在 110 秒可撤窗口内自动撤回，超窗放弃。
}

// BDMessageViewController is_prohibit_chat_screenshot — 已确认行为
static long long (*orig_BDMessageViewController_is_prohibit_chat_screenshot)(id, SEL);
static long long HushRepl_BDMessageViewController_is_prohibit_chat_screenshot(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDMessageViewController_is_prohibit_chat_screenshot"];
    // 原替换（0x5728c，已反汇编复核）：switch_screenshot 开时返回 NO（允许截屏），关时走原实现。
    // TODO: 原实现每次调 _HushInstallSensitiveCoverHooks/_HushInstallSensitiveCellHooks
    // （敏感遮罩安装，属另一模块/待实现）；本替换只做返回值门禁。
    if ([[HushConfig shared] isEnabled:@"switch_screenshot"]) return NO;
    return orig_BDMessageViewController_is_prohibit_chat_screenshot(self, _cmd);
}

// BDMessageViewController p_screenshotTip — 已确认行为
static void (*orig_BDMessageViewController_p_screenshotTip)(id, SEL);
static void HushRepl_BDMessageViewController_p_screenshotTip(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDMessageViewController_p_screenshotTip"];
    // 截屏提示拦截（反编译报告 §8.2）：switch_screenshot 开时记日志、不调原实现。
    if ([[HushConfig shared] isEnabled:@"switch_screenshot"]) {
        [HushLogger log:@"[Chat] 已拦截截屏提示"];
        return;
    }
    orig_BDMessageViewController_p_screenshotTip(self, _cmd);
}

// BDMessageViewController p_screenshotWarning — 已确认行为
static void (*orig_BDMessageViewController_p_screenshotWarning)(id, SEL);
static void HushRepl_BDMessageViewController_p_screenshotWarning(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDMessageViewController_p_screenshotWarning"];
    // 截屏提示拦截（反编译报告 §8.2）：switch_screenshot 开时记日志、不调原实现。
    if ([[HushConfig shared] isEnabled:@"switch_screenshot"]) {
        [HushLogger log:@"[Chat] 已拦截截屏提示"];
        return;
    }
    orig_BDMessageViewController_p_screenshotWarning(self, _cmd);
}

// BDMessageViewController p_showDestoryTip: — 透传 + TODO
static void (*orig_BDMessageViewController_p_showDestoryTip_)(id, SEL, id);
static void HushRepl_BDMessageViewController_p_showDestoryTip_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] BDMessageViewController_p_showDestoryTip_"];
    // TODO: 聊天页生命周期/消息处理；原替换行为未逐行确认，先透传。
    orig_BDMessageViewController_p_showDestoryTip_(self, _cmd, a0);
}

// BDMessageViewController receiveNewMessage: — 透传 + TODO
static void (*orig_BDMessageViewController_receiveNewMessage_)(id, SEL, id);
static void HushRepl_BDMessageViewController_receiveNewMessage_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] BDMessageViewController_receiveNewMessage_"];
    // TODO: 聊天页生命周期/消息处理；原替换行为未逐行确认，先透传。
    orig_BDMessageViewController_receiveNewMessage_(self, _cmd, a0);
    if ([[HushConfig shared] isEnabled:@"switch_anti_recall"]) {
        [HushLogger log:@"[Snap] 将调 capture receiveNewMessage:"];
        id _sidNum = HushSnapKV(self, @"sessionId");
        NSString *_sid = nil;
        if ([_sidNum respondsToSelector:@selector(longLongValue)]) {
            long long _v = [_sidNum longLongValue];
            if (_v != 0) _sid = [NSString stringWithFormat:@"%lld", _v];
        }
        HushSnapSetCurrentSid(_sid);
        HushSnapDiagArrayAsync("receiveNewMessage:", a0, _sid);
    }
}

// BDMessageViewController setMessages: — 透传 + TODO
static void (*orig_BDMessageViewController_setMessages_)(id, SEL, id);
static void HushRepl_BDMessageViewController_setMessages_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] BDMessageViewController_setMessages_"];
    // TODO: 聊天页生命周期/消息处理；原替换行为未逐行确认，先透传。
    orig_BDMessageViewController_setMessages_(self, _cmd, a0);
}

// BDMessageViewController setUserModel: — 透传 + TODO
static void (*orig_BDMessageViewController_setUserModel_)(id, SEL, id);
static void HushRepl_BDMessageViewController_setUserModel_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] BDMessageViewController_setUserModel_"];
    // TODO: 聊天页生命周期/消息处理；原替换行为未逐行确认，先透传。
    orig_BDMessageViewController_setUserModel_(self, _cmd, a0);
}

// BDMessageViewController updateMessages:updateType: — 透传 + TODO
static void (*orig_BDMessageViewController_updateMessages_updateType_)(id, SEL, id, unsigned long long);
static void HushRepl_BDMessageViewController_updateMessages_updateType_(id self, SEL _cmd, id a0, unsigned long long a1) {
    [HushLogger log:@"[Call] BDMessageViewController_updateMessages_updateType_"];
    // TODO: 聊天页生命周期/消息处理；原替换行为未逐行确认，先透传。
    orig_BDMessageViewController_updateMessages_updateType_(self, _cmd, a0, a1);
    if ([[HushConfig shared] isEnabled:@"switch_anti_recall"]) {
        [HushLogger log:@"[Snap] 将调 capture updateMessages:updateType:"];
        id _sidNum = HushSnapKV(self, @"sessionId");
        NSString *_sid = nil;
        if ([_sidNum respondsToSelector:@selector(longLongValue)]) {
            long long _v = [_sidNum longLongValue];
            if (_v != 0) _sid = [NSString stringWithFormat:@"%lld", _v];
        }
        HushSnapSetCurrentSid(_sid);
        HushSnapCaptureArrayAsync(a0, _sid);
    }
}

// BDMessageViewController viewDidAppear: — 透传 + TODO
static void (*orig_BDMessageViewController_viewDidAppear_)(id, SEL, BOOL);
static void HushRepl_BDMessageViewController_viewDidAppear_(id self, SEL _cmd, BOOL animated) {
    [HushLogger log:@"[Call] BDMessageViewController_viewDidAppear_"];
    // TODO: 聊天页生命周期/消息处理；原替换行为未逐行确认，先透传。
    orig_BDMessageViewController_viewDidAppear_(self, _cmd, animated);
}

// BDMessageViewController viewDidLoad — 透传 + TODO
static void (*orig_BDMessageViewController_viewDidLoad)(id, SEL);
static void HushRepl_BDMessageViewController_viewDidLoad(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDMessageViewController_viewDidLoad"];
    // TODO: 聊天页生命周期/消息处理；原替换行为未逐行确认，先透传。
    orig_BDMessageViewController_viewDidLoad(self, _cmd);
}

// BDMessageViewController viewWillAppear: — 透传 + TODO
static void (*orig_BDMessageViewController_viewWillAppear_)(id, SEL, BOOL);
static void HushRepl_BDMessageViewController_viewWillAppear_(id self, SEL _cmd, BOOL animated) {
    [HushLogger log:@"[Call] BDMessageViewController_viewWillAppear_"];
    // TODO: 聊天页生命周期/消息处理；原替换行为未逐行确认，先透传。
    orig_BDMessageViewController_viewWillAppear_(self, _cmd, animated);
}

// BDMessageViewController viewWillDisappear: — 透传 + TODO
static void (*orig_BDMessageViewController_viewWillDisappear_)(id, SEL, BOOL);
static void HushRepl_BDMessageViewController_viewWillDisappear_(id self, SEL _cmd, BOOL animated) {
    [HushLogger log:@"[Call] BDMessageViewController_viewWillDisappear_"];
    // TODO: 聊天页生命周期/消息处理；原替换行为未逐行确认，先透传。
    orig_BDMessageViewController_viewWillDisappear_(self, _cmd, animated);
}

// BDPhotoBrowserBasicCell album_ban_save — 透传 + TODO
static int (*orig_BDPhotoBrowserBasicCell_album_ban_save)(id, SEL);
static int HushRepl_BDPhotoBrowserBasicCell_album_ban_save(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDPhotoBrowserBasicCell_album_ban_save"];
    // TODO: 原替换疑似按开关改返回值（禁存/水印/私密照片），开关映射未逐行确认；先透传。
    return orig_BDPhotoBrowserBasicCell_album_ban_save(self, _cmd);
}

// BDPhotoBrowserBasicCell feed_pic_ban_save — 透传 + TODO
static int (*orig_BDPhotoBrowserBasicCell_feed_pic_ban_save)(id, SEL);
static int HushRepl_BDPhotoBrowserBasicCell_feed_pic_ban_save(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDPhotoBrowserBasicCell_feed_pic_ban_save"];
    // TODO: 原替换疑似按开关改返回值（禁存/水印/私密照片），开关映射未逐行确认；先透传。
    return orig_BDPhotoBrowserBasicCell_feed_pic_ban_save(self, _cmd);
}

// BDPhotoBrowserBasicCell setAlbum_ban_save: — 透传 + TODO
static void (*orig_BDPhotoBrowserBasicCell_setAlbum_ban_save_)(id, SEL, int);
static void HushRepl_BDPhotoBrowserBasicCell_setAlbum_ban_save_(id self, SEL _cmd, int a0) {
    [HushLogger log:@"[Call] BDPhotoBrowserBasicCell_setAlbum_ban_save_"];
    // TODO: 原替换疑似按开关改返回值（禁存/水印/私密照片），开关映射未逐行确认；先透传。
    orig_BDPhotoBrowserBasicCell_setAlbum_ban_save_(self, _cmd, a0);
}

// BDPhotoBrowserBasicCell setFeed_pic_ban_save: — 透传 + TODO
static void (*orig_BDPhotoBrowserBasicCell_setFeed_pic_ban_save_)(id, SEL, int);
static void HushRepl_BDPhotoBrowserBasicCell_setFeed_pic_ban_save_(id self, SEL _cmd, int a0) {
    [HushLogger log:@"[Call] BDPhotoBrowserBasicCell_setFeed_pic_ban_save_"];
    // TODO: 原替换疑似按开关改返回值（禁存/水印/私密照片），开关映射未逐行确认；先透传。
    orig_BDPhotoBrowserBasicCell_setFeed_pic_ban_save_(self, _cmd, a0);
}

// BDPhotoBrowserController isChatProtection — 透传 + TODO
static BOOL (*orig_BDPhotoBrowserController_isChatProtection)(id, SEL);
static BOOL HushRepl_BDPhotoBrowserController_isChatProtection(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDPhotoBrowserController_isChatProtection"];
    // TODO: 原替换疑似按开关改返回值（禁存/水印/私密照片），开关映射未逐行确认；先透传。
    return orig_BDPhotoBrowserController_isChatProtection(self, _cmd);
}

// BDPhotoBrowserController isSecurity — 透传 + TODO
static BOOL (*orig_BDPhotoBrowserController_isSecurity)(id, SEL);
static BOOL HushRepl_BDPhotoBrowserController_isSecurity(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDPhotoBrowserController_isSecurity"];
    // TODO: 原替换疑似按开关改返回值（禁存/水印/私密照片），开关映射未逐行确认；先透传。
    return orig_BDPhotoBrowserController_isSecurity(self, _cmd);
}

// BDPhotoBrowserController privatePhoto — 透传 + TODO
static BOOL (*orig_BDPhotoBrowserController_privatePhoto)(id, SEL);
static BOOL HushRepl_BDPhotoBrowserController_privatePhoto(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDPhotoBrowserController_privatePhoto"];
    // TODO: 原替换疑似按开关改返回值（禁存/水印/私密照片），开关映射未逐行确认；先透传。
    return orig_BDPhotoBrowserController_privatePhoto(self, _cmd);
}

// BDPhotoBrowserController privatePhotoOn — 透传 + TODO
static BOOL (*orig_BDPhotoBrowserController_privatePhotoOn)(id, SEL);
static BOOL HushRepl_BDPhotoBrowserController_privatePhotoOn(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDPhotoBrowserController_privatePhotoOn"];
    // TODO: 原替换疑似按开关改返回值（禁存/水印/私密照片），开关映射未逐行确认；先透传。
    return orig_BDPhotoBrowserController_privatePhotoOn(self, _cmd);
}

// BDPhotoBrowserController setIsChatProtection: — 透传 + TODO
static void (*orig_BDPhotoBrowserController_setIsChatProtection_)(id, SEL, BOOL);
static void HushRepl_BDPhotoBrowserController_setIsChatProtection_(id self, SEL _cmd, BOOL a0) {
    [HushLogger log:@"[Call] BDPhotoBrowserController_setIsChatProtection_"];
    // TODO: 原替换疑似按开关改返回值（禁存/水印/私密照片），开关映射未逐行确认；先透传。
    orig_BDPhotoBrowserController_setIsChatProtection_(self, _cmd, a0);
}

// BDPhotoBrowserController setIsSecurity: — 透传 + TODO
static void (*orig_BDPhotoBrowserController_setIsSecurity_)(id, SEL, BOOL);
static void HushRepl_BDPhotoBrowserController_setIsSecurity_(id self, SEL _cmd, BOOL a0) {
    [HushLogger log:@"[Call] BDPhotoBrowserController_setIsSecurity_"];
    // TODO: 原替换疑似按开关改返回值（禁存/水印/私密照片），开关映射未逐行确认；先透传。
    orig_BDPhotoBrowserController_setIsSecurity_(self, _cmd, a0);
}

// BDPhotoBrowserController setPrivatePhoto: — 透传 + TODO
static void (*orig_BDPhotoBrowserController_setPrivatePhoto_)(id, SEL, BOOL);
static void HushRepl_BDPhotoBrowserController_setPrivatePhoto_(id self, SEL _cmd, BOOL a0) {
    [HushLogger log:@"[Call] BDPhotoBrowserController_setPrivatePhoto_"];
    // TODO: 原替换疑似按开关改返回值（禁存/水印/私密照片），开关映射未逐行确认；先透传。
    orig_BDPhotoBrowserController_setPrivatePhoto_(self, _cmd, a0);
}

// BDPhotoBrowserController setPrivatePhotoOn: — 透传 + TODO
static void (*orig_BDPhotoBrowserController_setPrivatePhotoOn_)(id, SEL, BOOL);
static void HushRepl_BDPhotoBrowserController_setPrivatePhotoOn_(id self, SEL _cmd, BOOL a0) {
    [HushLogger log:@"[Call] BDPhotoBrowserController_setPrivatePhotoOn_"];
    // TODO: 原替换疑似按开关改返回值（禁存/水印/私密照片），开关映射未逐行确认；先透传。
    orig_BDPhotoBrowserController_setPrivatePhotoOn_(self, _cmd, a0);
}

// BDPhotoBrowserController setWaterMarkText: — 透传 + TODO
static void (*orig_BDPhotoBrowserController_setWaterMarkText_)(id, SEL, id);
static void HushRepl_BDPhotoBrowserController_setWaterMarkText_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] BDPhotoBrowserController_setWaterMarkText_"];
    // TODO: 原替换疑似按开关改返回值（禁存/水印/私密照片），开关映射未逐行确认；先透传。
    orig_BDPhotoBrowserController_setWaterMarkText_(self, _cmd, a0);
}

// BDPhotoBrowserController waterMarkText — 透传 + TODO
static id (*orig_BDPhotoBrowserController_waterMarkText)(id, SEL);
static id HushRepl_BDPhotoBrowserController_waterMarkText(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDPhotoBrowserController_waterMarkText"];
    // TODO: 原替换疑似按开关改返回值（禁存/水印/私密照片），开关映射未逐行确认；先透传。
    return orig_BDPhotoBrowserController_waterMarkText(self, _cmd);
}

// BDSessionCell configureSubviewsWithData:inSearchResultController: — 透传 + TODO
static void (*orig_BDSessionCell_configureSubviewsWithData_inSearchResultController_)(id, SEL, id, BOOL);
static void HushRepl_BDSessionCell_configureSubviewsWithData_inSearchResultController_(id self, SEL _cmd, id a0, BOOL a1) {
    [HushLogger log:@"[Call] BDSessionCell_configureSubviewsWithData_inSearchResultController_"];
    // TODO: 会话列表/通话 UI；原替换行为未逐行确认，先透传。
    orig_BDSessionCell_configureSubviewsWithData_inSearchResultController_(self, _cmd, a0, a1);
}

// BDSessionCell layoutSubviews — 透传 + TODO
static void (*orig_BDSessionCell_layoutSubviews)(id, SEL);
static void HushRepl_BDSessionCell_layoutSubviews(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDSessionCell_layoutSubviews"];
    // TODO: 会话列表/通话 UI；原替换行为未逐行确认，先透传。
    orig_BDSessionCell_layoutSubviews(self, _cmd);
}

// BDSessionCell setStatusIconImageView: — 透传 + TODO
static void (*orig_BDSessionCell_setStatusIconImageView_)(id, SEL, id);
static void HushRepl_BDSessionCell_setStatusIconImageView_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] BDSessionCell_setStatusIconImageView_"];
    // TODO: 会话列表/通话 UI；原替换行为未逐行确认，先透传。
    orig_BDSessionCell_setStatusIconImageView_(self, _cmd, a0);
}

// BDSessionGuestCallView initWithFrame: — 透传 + TODO
static id (*orig_BDSessionGuestCallView_initWithFrame_)(id, SEL, CGRect);
static id HushRepl_BDSessionGuestCallView_initWithFrame_(id self, SEL _cmd, CGRect frame) {
    [HushLogger log:@"[Call] BDSessionGuestCallView_initWithFrame_"];
    // TODO: 会话列表/通话 UI；原替换行为未逐行确认，先透传。
    return orig_BDSessionGuestCallView_initWithFrame_(self, _cmd, frame);
}

// BDSessionGuestCallView updateWithCallModel: — 透传 + TODO
static void (*orig_BDSessionGuestCallView_updateWithCallModel_)(id, SEL, id);
static void HushRepl_BDSessionGuestCallView_updateWithCallModel_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] BDSessionGuestCallView_updateWithCallModel_"];
    // TODO: 会话列表/通话 UI；原替换行为未逐行确认，先透传。
    orig_BDSessionGuestCallView_updateWithCallModel_(self, _cmd, a0);
}

// BDSessionGuestCallView updateWithCallState: — 透传 + TODO
static void (*orig_BDSessionGuestCallView_updateWithCallState_)(id, SEL, id);
static void HushRepl_BDSessionGuestCallView_updateWithCallState_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] BDSessionGuestCallView_updateWithCallState_"];
    // TODO: 会话列表/通话 UI；原替换行为未逐行确认，先透传。
    orig_BDSessionGuestCallView_updateWithCallState_(self, _cmd, a0);
}

// BDSessionPageController updateMessagesUnreadCount:unreadNotiCount:showWeakBadge:roomType: — 透传 + TODO
static void (*orig_BDSessionPageController_updateMessagesUnreadCount_unreadNotiCount_showWeakBadge_roomType_)(id, SEL, unsigned long long, long long, BOOL, unsigned long long);
static void HushRepl_BDSessionPageController_updateMessagesUnreadCount_unreadNotiCount_showWeakBadge_roomType_(id self, SEL _cmd, unsigned long long a0, long long a1, BOOL a2, unsigned long long a3) {
    [HushLogger log:@"[Call] BDSessionPageController_updateMessagesUnreadCount_unreadNotiCount_showWeakBadge_roomType_"];
    // TODO: 会话列表/通话 UI；原替换行为未逐行确认，先透传。
    orig_BDSessionPageController_updateMessagesUnreadCount_unreadNotiCount_showWeakBadge_roomType_(self, _cmd, a0, a1, a2, a3);
}

// BDSessionPageController viewDidAppear: — 透传 + TODO
static void (*orig_BDSessionPageController_viewDidAppear_)(id, SEL, BOOL);
static void HushRepl_BDSessionPageController_viewDidAppear_(id self, SEL _cmd, BOOL animated) {
    [HushLogger log:@"[Call] BDSessionPageController_viewDidAppear_"];
    // TODO: 会话列表/通话 UI；原替换行为未逐行确认，先透传。
    orig_BDSessionPageController_viewDidAppear_(self, _cmd, animated);
}

// BDSessionPageController viewWillAppear: — 透传 + TODO
static void (*orig_BDSessionPageController_viewWillAppear_)(id, SEL, BOOL);
static void HushRepl_BDSessionPageController_viewWillAppear_(id self, SEL _cmd, BOOL animated) {
    [HushLogger log:@"[Call] BDSessionPageController_viewWillAppear_"];
    // TODO: 会话列表/通话 UI；原替换行为未逐行确认，先透传。
    orig_BDSessionPageController_viewWillAppear_(self, _cmd, animated);
}

// BDSessionViewController dealWithSessionsSort:oldSessions: — 透传 + TODO
static id (*orig_BDSessionViewController_dealWithSessionsSort_oldSessions_)(id, SEL, id, id);
static id HushRepl_BDSessionViewController_dealWithSessionsSort_oldSessions_(id self, SEL _cmd, id a0, id a1) {
    [HushLogger log:@"[Call] BDSessionViewController_dealWithSessionsSort_oldSessions_"];
    // TODO: 会话列表维护；原替换行为未逐行确认，先透传。
    return orig_BDSessionViewController_dealWithSessionsSort_oldSessions_(self, _cmd, a0, a1);
}

// BDSessionViewController p_insertRecommendUserModelsIfNeeded — 透传 + TODO
static void (*orig_BDSessionViewController_p_insertRecommendUserModelsIfNeeded)(id, SEL);
static void HushRepl_BDSessionViewController_p_insertRecommendUserModelsIfNeeded(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDSessionViewController_p_insertRecommendUserModelsIfNeeded"];
    // TODO: 会话列表维护；原替换行为未逐行确认，先透传。
    orig_BDSessionViewController_p_insertRecommendUserModelsIfNeeded(self, _cmd);
}

// BDSessionViewController removeRecommendSessionWithUid: — 透传 + TODO
static void (*orig_BDSessionViewController_removeRecommendSessionWithUid_)(id, SEL, long long);
static void HushRepl_BDSessionViewController_removeRecommendSessionWithUid_(id self, SEL _cmd, long long a0) {
    [HushLogger log:@"[Call] BDSessionViewController_removeRecommendSessionWithUid_"];
    // TODO: 会话列表维护；原替换行为未逐行确认，先透传。
    orig_BDSessionViewController_removeRecommendSessionWithUid_(self, _cmd, a0);
}

// BDSessionViewController saveRecommendSessions — 透传 + TODO
static void (*orig_BDSessionViewController_saveRecommendSessions)(id, SEL);
static void HushRepl_BDSessionViewController_saveRecommendSessions(id self, SEL _cmd) {
    [HushLogger log:@"[Call] BDSessionViewController_saveRecommendSessions"];
    // TODO: 会话列表维护；原替换行为未逐行确认，先透传。
    orig_BDSessionViewController_saveRecommendSessions(self, _cmd);
}

// BDSessionViewController setAllSessions: — 透传 + TODO
static void (*orig_BDSessionViewController_setAllSessions_)(id, SEL, id);
static void HushRepl_BDSessionViewController_setAllSessions_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] BDSessionViewController_setAllSessions_"];
    // TODO: 会话列表维护；原替换行为未逐行确认，先透传。
    orig_BDSessionViewController_setAllSessions_(self, _cmd, a0);
}

// BDSessionViewController setSessions: — 透传 + TODO
static void (*orig_BDSessionViewController_setSessions_)(id, SEL, id);
static void HushRepl_BDSessionViewController_setSessions_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] BDSessionViewController_setSessions_"];
    // TODO: 会话列表维护；原替换行为未逐行确认，先透传。
    orig_BDSessionViewController_setSessions_(self, _cmd, a0);
}

// GJIMChatSessionModel distance — 透传 + TODO
static id (*orig_GJIMChatSessionModel_distance)(id, SEL);
static id HushRepl_GJIMChatSessionModel_distance(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMChatSessionModel_distance"];
    // TODO: 原替换在某隐藏开关开时返 1.0（double，疑似隐藏距离）；开关未确认，先透传。
    return orig_GJIMChatSessionModel_distance(self, _cmd);
}

// GJIMChatSessionModel is_hide_last_operate — 透传 + TODO
static BOOL (*orig_GJIMChatSessionModel_is_hide_last_operate)(id, SEL);
static BOOL HushRepl_GJIMChatSessionModel_is_hide_last_operate(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMChatSessionModel_is_hide_last_operate"];
    // TODO: 原替换疑似按开关改返回值；开关未确认，先透传。
    return orig_GJIMChatSessionModel_is_hide_last_operate(self, _cmd);
}

// GJIMChatSessionModel soulmate_enable — 透传 + TODO
static int (*orig_GJIMChatSessionModel_soulmate_enable)(id, SEL);
static int HushRepl_GJIMChatSessionModel_soulmate_enable(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMChatSessionModel_soulmate_enable"];
    // TODO: 原替换行为未逐行确认；先透传。
    return orig_GJIMChatSessionModel_soulmate_enable(self, _cmd);
}

// GJIMChatSessionModel soulmate_stage1 — 透传 + TODO
static int (*orig_GJIMChatSessionModel_soulmate_stage1)(id, SEL);
static int HushRepl_GJIMChatSessionModel_soulmate_stage1(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMChatSessionModel_soulmate_stage1"];
    // TODO: 原替换行为未逐行确认；先透传。
    return orig_GJIMChatSessionModel_soulmate_stage1(self, _cmd);
}

// GJIMChatSessionModel soulmate_stage2 — 透传 + TODO
static int (*orig_GJIMChatSessionModel_soulmate_stage2)(id, SEL);
static int HushRepl_GJIMChatSessionModel_soulmate_stage2(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMChatSessionModel_soulmate_stage2"];
    // TODO: 原替换行为未逐行确认；先透传。
    return orig_GJIMChatSessionModel_soulmate_stage2(self, _cmd);
}

// GJIMDBService p_deleteSessionWithToken: — 透传 + TODO
static void (*orig_GJIMDBService_p_deleteSessionWithToken_)(id, SEL, id);
static void HushRepl_GJIMDBService_p_deleteSessionWithToken_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] GJIMDBService_p_deleteSessionWithToken_"];
    // TODO: DB 层方法（原 gji_ 改名）；防撤回的删除拦截在 GJIMMessageService deleteMessage: 层已做，本层先透传。
    orig_GJIMDBService_p_deleteSessionWithToken_(self, _cmd, a0);
}

// GJIMDBService p_updateMessage: — 透传 + TODO
static void (*orig_GJIMDBService_p_updateMessage_)(id, SEL, id);
static void HushRepl_GJIMDBService_p_updateMessage_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] GJIMDBService_p_updateMessage_"];
    // TODO: DB 层方法（原 gji_ 改名）；防撤回的删除拦截在 GJIMMessageService deleteMessage: 层已做，本层先透传。
    orig_GJIMDBService_p_updateMessage_(self, _cmd, a0);
}

// GJIMEngine gji_requestDeletePackage:completion: — 透传 + TODO
static void (*orig_GJIMEngine_gji_requestDeletePackage_completion_)(id, SEL, id, id);
static void HushRepl_GJIMEngine_gji_requestDeletePackage_completion_(id self, SEL _cmd, id a0, id a1) {
    [HushLogger log:@"[Call] GJIMEngine_gji_requestDeletePackage_completion_"];
    // TODO: 消息分发/删除请求；原替换行为未逐行确认，先透传。
    orig_GJIMEngine_gji_requestDeletePackage_completion_(self, _cmd, a0, a1);
}

// GJIMEngine handleingGRPCPrivatePackage: — 透传 + TODO
static void (*orig_GJIMEngine_handleingGRPCPrivatePackage_)(id, SEL, id);
static void HushRepl_GJIMEngine_handleingGRPCPrivatePackage_(id self, SEL _cmd, id a0) {
    // task-035 第三个诊断点：type=55 时序时间线（只读、只对 messageType==55 打日志控体量、不阻断）
    id mt = nil;
    @try { mt = [a0 valueForKey:@"messageType"]; } @catch (__unused NSException *e) {}
    NSInteger mtv = [mt respondsToSelector:@selector(integerValue)] ? [mt integerValue] : -1;
    if (mtv == 55) {
        id frm = nil, mid = nil, sid = nil;
        @try { frm = [a0 valueForKey:@"from"]; } @catch (__unused NSException *e) {}
        @try { mid = [a0 valueForKey:@"messageId"]; } @catch (__unused NSException *e) {}
        @try { sid = [a0 valueForKey:@"sessionId"]; } @catch (__unused NSException *e) {}
        [HushLogger log:@"[Diag] type55到达 messageType=%@ from=%@ messageId=%@ sessionId=%@ 类=%@ 时间戳=%.3f",
            mt, frm ?: @"nil", mid ?: @"nil", sid ?: @"nil", NSStringFromClass([a0 class]),
            [[NSDate date] timeIntervalSince1970]];
    }
    orig_GJIMEngine_handleingGRPCPrivatePackage_(self, _cmd, a0);
}

// GJIMEngine p_handleAMessageWithData: — 透传 + TODO
static void (*orig_GJIMEngine_p_handleAMessageWithData_)(id, SEL, id);
static void HushRepl_GJIMEngine_p_handleAMessageWithData_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] GJIMEngine_p_handleAMessageWithData_"];
    // TODO: 消息分发/删除请求；原替换行为未逐行确认，先透传。
    orig_GJIMEngine_p_handleAMessageWithData_(self, _cmd, a0);
}

// GJIMMessageModel autoDestroy — 透传 + TODO
static BOOL (*orig_GJIMMessageModel_autoDestroy)(id, SEL);
static BOOL HushRepl_GJIMMessageModel_autoDestroy(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMMessageModel_autoDestroy"];
    // TODO: 消息属性存取；原替换行为未逐行确认，先透传。
    return orig_GJIMMessageModel_autoDestroy(self, _cmd);
}

// GJIMMessageModel destroyUrl — 透传 + TODO
static id (*orig_GJIMMessageModel_destroyUrl)(id, SEL);
static id HushRepl_GJIMMessageModel_destroyUrl(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMMessageModel_destroyUrl"];
    // TODO: 消息属性存取；原替换行为未逐行确认，先透传。
    return orig_GJIMMessageModel_destroyUrl(self, _cmd);
}

// GJIMMessageModel gji_msgExtraStr — 透传 + TODO
static id (*orig_GJIMMessageModel_gji_msgExtraStr)(id, SEL);
static id HushRepl_GJIMMessageModel_gji_msgExtraStr(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMMessageModel_gji_msgExtraStr"];
    // TODO: 消息属性存取；原替换行为未逐行确认，先透传。
    return orig_GJIMMessageModel_gji_msgExtraStr(self, _cmd);
}

// GJIMMessageModel initWithPushPackage: — 已确认行为
static id (*orig_GJIMMessageModel_initWithPushPackage_)(id, SEL, id);
static id HushRepl_GJIMMessageModel_initWithPushPackage_(id self, SEL _cmd, id package) {
    [HushLogger log:@"[Call] GJIMMessageModel_initWithPushPackage_"];
    id ret = orig_GJIMMessageModel_initWithPushPackage_(self, _cmd, package);
    // 闪字消息转存（反编译报告 §3.1）：switch_flash_text 开时走 sub_0x6b9cc(ret, package)。
    if ([[HushConfig shared] isEnabled:@"switch_flash_text"]) {
        // TODO: 闪字消息转存 sub_0x6b9cc（闪字归档基础设施未实现）。
    }
    // 闪照模型入库（反编译报告 §3.1）：switch_flash_photo 开时走 sub_0x61408(ret, @"模型入库（第二入口）")。
    if ([[HushConfig shared] isEnabled:@"switch_flash_photo"]) {
        // TODO: 闪照模型入库 sub_0x61408（闪照归档基础设施未实现）。
    }
    return ret;
}

// GJIMMessageModel isExchangeOvertime — 透传 + TODO
static BOOL (*orig_GJIMMessageModel_isExchangeOvertime)(id, SEL);
static BOOL HushRepl_GJIMMessageModel_isExchangeOvertime(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMMessageModel_isExchangeOvertime"];
    // TODO: 消息属性存取；原替换行为未逐行确认，先透传。
    return orig_GJIMMessageModel_isExchangeOvertime(self, _cmd);
}

// GJIMMessageModel isExchangeSuccess — 透传 + TODO
static BOOL (*orig_GJIMMessageModel_isExchangeSuccess)(id, SEL);
static BOOL HushRepl_GJIMMessageModel_isExchangeSuccess(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMMessageModel_isExchangeSuccess"];
    // TODO: 消息属性存取；原替换行为未逐行确认，先透传。
    return orig_GJIMMessageModel_isExchangeSuccess(self, _cmd);
}

// GJIMMessageModel isIdentifyYellow — 透传 + TODO
static int (*orig_GJIMMessageModel_isIdentifyYellow)(id, SEL);
static int HushRepl_GJIMMessageModel_isIdentifyYellow(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMMessageModel_isIdentifyYellow"];
    // TODO: 消息属性存取；原替换行为未逐行确认，先透传。
    return orig_GJIMMessageModel_isIdentifyYellow(self, _cmd);
}

// GJIMMessageModel isShowTime — 透传 + TODO
static BOOL (*orig_GJIMMessageModel_isShowTime)(id, SEL);
static BOOL HushRepl_GJIMMessageModel_isShowTime(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMMessageModel_isShowTime"];
    // TODO: 消息属性存取；原替换行为未逐行确认，先透传。
    return orig_GJIMMessageModel_isShowTime(self, _cmd);
}

// GJIMMessageModel isSuperRecallTip — 已确认行为
static BOOL (*orig_GJIMMessageModel_isSuperRecallTip)(id, SEL);
static BOOL HushRepl_GJIMMessageModel_isSuperRecallTip(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMMessageModel_isSuperRecallTip"];
    BOOL anti = [[HushConfig shared] isEnabled:@"switch_anti_recall"];
    BOOL explicit = [[[HushConfig shared] performSelector:@selector(defaults)] objectForKey:@"hush_explicit_switch_anti_recall"] != nil;
    [HushLogger log:@"[AntiRecall] isSuperRecallTip called, switch_anti_recall=%d explicit=%d", anti?1:0, explicit?1:0];
    if (anti) { [HushLogger log:@"[AntiRecall] blocked, skip orig"]; return NO; }
    [HushLogger log:@"[AntiRecall] pass, call orig"];
    return orig_GJIMMessageModel_isSuperRecallTip(self, _cmd);
}

// GJIMMessageModel is_prohibit_chat_screenshot — 已确认行为
static BOOL (*orig_GJIMMessageModel_is_prohibit_chat_screenshot)(id, SEL);
static BOOL HushRepl_GJIMMessageModel_is_prohibit_chat_screenshot(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMMessageModel_is_prohibit_chat_screenshot"];
    // 与 BDMessageViewController 版同名同义，按已确认行为对称实现（待真机验证）：
    // switch_screenshot 开时返回 NO（允许截屏），关时走原实现。
    if ([[HushConfig shared] isEnabled:@"switch_screenshot"]) return NO;
    return orig_GJIMMessageModel_is_prohibit_chat_screenshot(self, _cmd);
}

// GJIMMessageModel msgExtra — 透传 + TODO
static id (*orig_GJIMMessageModel_msgExtra)(id, SEL);
static id HushRepl_GJIMMessageModel_msgExtra(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMMessageModel_msgExtra"];
    // TODO: 消息属性存取；原替换行为未逐行确认，先透传。
    return orig_GJIMMessageModel_msgExtra(self, _cmd);
}

// GJIMMessageModel recallType — 已确认行为
static int (*orig_GJIMMessageModel_recallType)(id, SEL);
static int HushRepl_GJIMMessageModel_recallType(id self, SEL _cmd) {
    [HushLogger log:@"[Call] GJIMMessageModel_recallType"];
    BOOL anti = [[HushConfig shared] isEnabled:@"switch_anti_recall"];
    BOOL explicit = [[[HushConfig shared] performSelector:@selector(defaults)] objectForKey:@"hush_explicit_switch_anti_recall"] != nil;
    [HushLogger log:@"[AntiRecall] recallType called, switch_anti_recall=%d explicit=%d", anti?1:0, explicit?1:0];
    if (anti) { [HushLogger log:@"[AntiRecall] blocked, skip orig"]; return 0; }
    [HushLogger log:@"[AntiRecall] pass, call orig"];
    return orig_GJIMMessageModel_recallType(self, _cmd);
}

// GJIMMessageModel setContent: — 新增删线拦截点
static void (*orig_GJIMMessageModel_setContent_)(id, SEL, id);
static void HushRepl_GJIMMessageModel_setContent_(id self, SEL _cmd, id value) {
    [HushLogger log:@"[Call] GJIMMessageModel_setContent_"];
    BOOL anti = [[HushConfig shared] isEnabled:@"switch_anti_recall"];
    BOOL explicit = [[[HushConfig shared] performSelector:@selector(defaults)] objectForKey:@"hush_explicit_switch_anti_recall"] != nil;
    [HushLogger log:@"[AntiRecall] setContent called, switch_anti_recall=%d explicit=%d", anti?1:0, explicit?1:0];
    BOOL empty = (value == nil);
    if ([value isKindOfClass:[NSString class]]) empty = ([value length] == 0);
    if (anti && empty) {
        [HushLogger log:@"[AntiRecall] blocked, skip orig (setContent empty)"];
        return;
    }
    [HushLogger log:@"[AntiRecall] pass, call orig"];
    orig_GJIMMessageModel_setContent_(self, _cmd, value);
}

// GJIMMessageModel setAutoDestroy: — 透传 + TODO
static void (*orig_GJIMMessageModel_setAutoDestroy_)(id, SEL, BOOL);
static void HushRepl_GJIMMessageModel_setAutoDestroy_(id self, SEL _cmd, BOOL a0) {
    [HushLogger log:@"[Call] GJIMMessageModel_setAutoDestroy_"];
    // TODO: 消息属性存取；原替换行为未逐行确认，先透传。
    orig_GJIMMessageModel_setAutoDestroy_(self, _cmd, a0);
}

// GJIMMessageModel setIsSuperRecallTip: — 已确认行为
static void (*orig_GJIMMessageModel_setIsSuperRecallTip_)(id, SEL, BOOL);
static void HushRepl_GJIMMessageModel_setIsSuperRecallTip_(id self, SEL _cmd, BOOL value) {
    [HushLogger log:@"[Call] GJIMMessageModel_setIsSuperRecallTip_"];
    BOOL anti = [[HushConfig shared] isEnabled:@"switch_anti_recall"];
    BOOL explicit = [[[HushConfig shared] performSelector:@selector(defaults)] objectForKey:@"hush_explicit_switch_anti_recall"] != nil;
    [HushLogger log:@"[AntiRecall] setIsSuperRecallTip called, switch_anti_recall=%d explicit=%d", anti?1:0, explicit?1:0];
    if (anti) { [HushLogger log:@"[AntiRecall] blocked, force value=NO"]; value = NO; }
    [HushLogger log:@"[AntiRecall] pass, call orig"];
    orig_GJIMMessageModel_setIsSuperRecallTip_(self, _cmd, value);
}

// GJIMMessageModel setRecallType: — 已确认行为
static void (*orig_GJIMMessageModel_setRecallType_)(id, SEL, int);
static void HushRepl_GJIMMessageModel_setRecallType_(id self, SEL _cmd, int value) {
    [HushLogger log:@"[Call] GJIMMessageModel_setRecallType_"];
    BOOL anti = [[HushConfig shared] isEnabled:@"switch_anti_recall"];
    BOOL explicit = [[[HushConfig shared] performSelector:@selector(defaults)] objectForKey:@"hush_explicit_switch_anti_recall"] != nil;
    [HushLogger log:@"[AntiRecall] setRecallType called, switch_anti_recall=%d explicit=%d", anti?1:0, explicit?1:0];
    if (anti && value != 0) {
        [HushLogger log:@"[AntiRecall] blocked, skip orig (recallType=%ld)", (long)value];
        [HushLogger log:@"[Chat] 已拦截撤回标记写入 recallType=%ld（防撤回）", (long)value];
        // task-030：拦截前记录撤回事件（sid:msgId），复检读它判撤回，不依赖被拦截的 getter
        id _midObj = nil;
        @try { _midObj = [self valueForKey:@"msgId"]; } @catch (__unused NSException *e) {}
        NSString *_mid = nil;
        if ([_midObj isKindOfClass:[NSString class]]) _mid = _midObj;
        else if ([_midObj respondsToSelector:@selector(stringValue)]) _mid = [_midObj stringValue];
        HushSnapRecordRecallEvent(HushSnapCurrentSid(), _mid, value);
        return;
    }
    [HushLogger log:@"[AntiRecall] pass, call orig"];
    orig_GJIMMessageModel_setRecallType_(self, _cmd, value);
}

// GJIMMessageService addMessage: — 透传 + TODO
static void (*orig_GJIMMessageService_addMessage_)(id, SEL, id);
static void HushRepl_GJIMMessageService_addMessage_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] GJIMMessageService_addMessage_"];
    // TODO: 消息收发；原替换行为未逐行确认，先透传。
    orig_GJIMMessageService_addMessage_(self, _cmd, a0);
}

// GJIMMessageService deleteMessage: — 已确认行为
static void (*orig_GJIMMessageService_deleteMessage_)(id, SEL, id);
static void HushRepl_GJIMMessageService_deleteMessage_(id self, SEL _cmd, id message) {
    [HushLogger log:@"[Call] GJIMMessageService_deleteMessage_"];
    BOOL anti = [[HushConfig shared] isEnabled:@"switch_anti_recall"];
    BOOL explicit = [[[HushConfig shared] performSelector:@selector(defaults)] objectForKey:@"hush_explicit_switch_anti_recall"] != nil;
    [HushLogger log:@"[AntiRecall] deleteMessage called, switch_anti_recall=%d explicit=%d", anti?1:0, explicit?1:0];
    // 原替换（0x530a8）：防撤回开时按 msgId/messageId 查本地消息；查到 → 记日志并拒绝删除
    // （不调原实现）；查不到 → 原样删除。查不到本地消息时也放行（原实现同此）。
    if (anti) {
        id msgId = HushAntiRecallKeyValue(message, @"msgId");
        if (!msgId) msgId = HushAntiRecallKeyValue(message, @"messageId");
        if (msgId && [msgId respondsToSelector:@selector(unsignedLongLongValue)]) {
            SEL lookup = NSSelectorFromString(@"messageWithMessageId:");
            if ([self respondsToSelector:lookup]) {
                id (*lookupFn)(id, SEL, unsigned long long) =
                    (id (*)(id, SEL, unsigned long long))[self methodForSelector:lookup];
                if (lookupFn(self, lookup, [msgId unsignedLongLongValue])) {
                    [HushLogger log:@"[AntiRecall] blocked, skip orig (deleteMessage)"];
                    [HushLogger log:@"[Chat] 已拦截撤回（拒绝删除原消息） msgId=%llu",
                        (unsigned long long)[msgId unsignedLongLongValue]];
                    return;
                }
            }
        }
    }
    [HushLogger log:@"[AntiRecall] pass, call orig"];
    orig_GJIMMessageService_deleteMessage_(self, _cmd, message);
}

// GJIMMessageService updateMessage: — 透传 + TODO
static void (*orig_GJIMMessageService_updateMessage_)(id, SEL, id);
static void HushRepl_GJIMMessageService_updateMessage_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] GJIMMessageService_updateMessage_"];
    // TODO: 消息收发；原替换行为未逐行确认，先透传。
    orig_GJIMMessageService_updateMessage_(self, _cmd, a0);
}

// GJIMSessionService addMessage: — 透传 + TODO
static void (*orig_GJIMSessionService_addMessage_)(id, SEL, id);
static void HushRepl_GJIMSessionService_addMessage_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] GJIMSessionService_addMessage_"];
    // TODO: 会话消息收发；原替换行为未逐行确认，先透传。
    orig_GJIMSessionService_addMessage_(self, _cmd, a0);
}

// GJIMSessionService addMessages: — 透传 + TODO
static void (*orig_GJIMSessionService_addMessages_)(id, SEL, id);
static void HushRepl_GJIMSessionService_addMessages_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] GJIMSessionService_addMessages_"];
    // TODO: 会话消息收发；原替换行为未逐行确认，先透传。
    orig_GJIMSessionService_addMessages_(self, _cmd, a0);
    if ([[HushConfig shared] isEnabled:@"switch_anti_recall"]) {
        [HushLogger log:@"[Snap] 将调 capture addMessages:"];
        HushSnapDiagArrayAsync("addMessages:", a0, HushSnapCurrentSid());
    }
}

// ===== task-034 只读诊断包（只打日志，绝不阻断、不改行为、不改状态）=====
// GJIMSessionService deleteMessage: (types v24@0:8@16) 入口诊断
static void (*orig_GJIMSessionService_deleteMessage_)(id, SEL, id);
static void HushRepl_GJIMSessionService_deleteMessage_(id self, SEL _cmd, id a0) {
    id mid = nil, lid = nil, arr = nil;
    @try { mid = [a0 valueForKey:@"msgId"]; } @catch (__unused NSException *e) {}
    @try { lid = [a0 valueForKey:@"localId"]; } @catch (__unused NSException *e) {}
    @try { arr = [self valueForKey:@"messageArr"]; } @catch (__unused NSException *e) {}
    [HushLogger log:@"[Diag] SessionService.deleteMessage 入参类=%@ msgId=%@ localId=%@ 数组条数=%@ 线程=%@",
        a0 ? NSStringFromClass([a0 class]) : @"nil", mid ?: @"nil", lid ?: @"nil",
        [arr isKindOfClass:[NSArray class]] ? [NSString stringWithFormat:@"%lu",(unsigned long)[(NSArray*)arr count]] : @"?",
        [NSThread isMainThread] ? @"main" : @"bg"];
    [HushLogger log:@"[Diag][栈] %@", [[NSThread callStackSymbols] componentsJoinedByString:@" <- "]];
    orig_GJIMSessionService_deleteMessage_(self, _cmd, a0);
}
// GJIMMessageModel setDeleteStatus: (types v20@0:8C16) 诊断
static void (*orig_GJIMMessageModel_setDeleteStatus_)(id, SEL, unsigned char);
static void HushRepl_GJIMMessageModel_setDeleteStatus_(id self, SEL _cmd, unsigned char v) {
    id mid = nil, lid = nil;
    @try { mid = [self valueForKey:@"msgId"]; } @catch (__unused NSException *e) {}
    @try { lid = [self valueForKey:@"localId"]; } @catch (__unused NSException *e) {}
    [HushLogger log:@"[Diag] setDeleteStatus 值=%d 消息类=%@ msgId=%@ localId=%@ 线程=%@ 栈=%@",
        (int)v, NSStringFromClass([self class]), mid ?: @"nil", lid ?: @"nil",
        [NSThread isMainThread] ? @"main" : @"bg",
        [[NSThread callStackSymbols] componentsJoinedByString:@" <- "]];
    orig_GJIMMessageModel_setDeleteStatus_(self, _cmd, v);
}

// GJIMSessionService deleteSessionWithToken: — 透传 + TODO
static void (*orig_GJIMSessionService_deleteSessionWithToken_)(id, SEL, id);
static void HushRepl_GJIMSessionService_deleteSessionWithToken_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] GJIMSessionService_deleteSessionWithToken_"];
    // TODO: 会话消息收发；原替换行为未逐行确认，先透传。
    orig_GJIMSessionService_deleteSessionWithToken_(self, _cmd, a0);
}

// GJIMSessionService p_fetchSyncMessagesWithType:syncLocalId: — 透传 + TODO
static void (*orig_GJIMSessionService_p_fetchSyncMessagesWithType_syncLocalId_)(id, SEL, unsigned long long, unsigned int);
static void HushRepl_GJIMSessionService_p_fetchSyncMessagesWithType_syncLocalId_(id self, SEL _cmd, unsigned long long a0, unsigned int a1) {
    [HushLogger log:@"[Call] GJIMSessionService_p_fetchSyncMessagesWithType_syncLocalId_"];
    // TODO: 会话消息收发；原替换行为未逐行确认，先透传。
    orig_GJIMSessionService_p_fetchSyncMessagesWithType_syncLocalId_(self, _cmd, a0, a1);
}

// GJIMSessionService p_handlePushPackage: — 已确认行为
static id (*orig_GJIMSessionService_p_handlePushPackage_)(id, SEL, id);
static id HushRepl_GJIMSessionService_p_handlePushPackage_(id self, SEL _cmd, id package) {
    [HushLogger log:@"[Call] GJIMSessionService_p_handlePushPackage_"];
    // 闪照抢救第一入口（反编译报告 §3.1）：原实现照常跑，hook 只做“转存”。
    // switch_flash_photo 开且 msgExtra 含 BLUEDHOOK_IS_DESTROYED_VIDEO / BLUEDHOOK_IS_SNAPIMG
    // 时转存；自己发的跳过（当前 uid 访问器未实现，取不到时只记警告、不跳过，仍转存）。
    if ([[HushConfig shared] isEnabled:@"switch_flash_photo"]) {
        id extra = HushAntiRecallKeyValue(package, @"msgExtra");
        if ([extra isKindOfClass:[NSDictionary class]] &&
            ([extra objectForKey:@"BLUEDHOOK_IS_DESTROYED_VIDEO"] ||
             [extra objectForKey:@"BLUEDHOOK_IS_SNAPIMG"])) {
            [HushLogger log:@"[Chat][转照片] ⚠️ 取不到当前 uid，无法跳过自己的消息，继续转存"];
            // TODO: 闪照转存（反编译报告 §3.4）：Cache.db 挖掘 + 归档写入
            // （sub_0x45890 / sub_0x61408，闪照归档基础设施未实现）。
        }
    }
    return orig_GJIMSessionService_p_handlePushPackage_(self, _cmd, package);
}

// GJIMSessionService setSoulmate_enable:soulmate_stage1:soulmate_stage2:soulmate_type:byToken: — 透传 + TODO
static void (*orig_GJIMSessionService_setSoulmate_enable_soulmate_stage1_soulmate_stage2_soulmate_type_byToken_)(id, SEL, int, int, int, int, id);
static void HushRepl_GJIMSessionService_setSoulmate_enable_soulmate_stage1_soulmate_stage2_soulmate_type_byToken_(id self, SEL _cmd, int a0, int a1, int a2, int a3, id a4) {
    [HushLogger log:@"[Call] GJIMSessionService_setSoulmate_enable_soulmate_stage1_soulmate_stage2_soulmate_type_byToken_"];
    // TODO: 会话消息收发；原替换行为未逐行确认，先透传。
    orig_GJIMSessionService_setSoulmate_enable_soulmate_stage1_soulmate_stage2_soulmate_type_byToken_(self, _cmd, a0, a1, a2, a3, a4);
}

// GJIMSessionService updateMessage: — 透传 + TODO
static void (*orig_GJIMSessionService_updateMessage_)(id, SEL, id);
static void HushRepl_GJIMSessionService_updateMessage_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] GJIMSessionService_updateMessage_"];
    // TODO: 会话消息收发；原替换行为未逐行确认，先透传。
    orig_GJIMSessionService_updateMessage_(self, _cmd, a0);
}

// BDChatMessageManager didReceiveGRPCStreamMessage: — 透传 + TODO
static void (*orig_BDChatMessageManager_didReceiveGRPCStreamMessage_)(id, SEL, id);
static void HushRepl_BDChatMessageManager_didReceiveGRPCStreamMessage_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] BDChatMessageManager_didReceiveGRPCStreamMessage_"];
    // TODO: 旧 parseChatgRPCMsgPack:/parseSyncgRPCMsgPack: 的总入口（涉防撤回/闪照/时间戳/后悔药/截屏多路处理）；新入口的行为映射待逐行反编译确认。
    orig_BDChatMessageManager_didReceiveGRPCStreamMessage_(self, _cmd, a0);
}

// GJIMDBService p_deleteMessageForSession:msgId:msgLocalId: — 透传 + TODO
static void (*orig_GJIMDBService_p_deleteMessageForSession_msgId_msgLocalId_)(id, SEL, id, unsigned long long, unsigned int);
static void HushRepl_GJIMDBService_p_deleteMessageForSession_msgId_msgLocalId_(id self, SEL _cmd, id a0, unsigned long long a1, unsigned int a2) {
    [HushLogger log:@"[Call] GJIMDBService_p_deleteMessageForSession_msgId_msgLocalId_"];
    HushSnapSetDbInstance(self);   // task-021：补充缓存点（撤回删线时也缓存）
    BOOL anti = [[HushConfig shared] isEnabled:@"switch_anti_recall"];
    [HushLogger log:@"[AntiRecall] p_deleteMessageForSession_msgId_msgLocalId_ called, switch_anti_recall=%d", anti?1:0];
    [HushLogger log:@"[AntiRecall] pass, call orig"];
    // TODO: DB 层方法（原 gji_ 改名）；防撤回的删除拦截在 GJIMMessageService deleteMessage: 层已做，本层先透传。
    orig_GJIMDBService_p_deleteMessageForSession_msgId_msgLocalId_(self, _cmd, a0, a1, a2);
}

// GJIMDBService p_deleteTempMessageForSession:msgId:msgLocalId: — 透传 + TODO
static void (*orig_GJIMDBService_p_deleteTempMessageForSession_msgId_msgLocalId_)(id, SEL, id, unsigned long long, unsigned int);
static void HushRepl_GJIMDBService_p_deleteTempMessageForSession_msgId_msgLocalId_(id self, SEL _cmd, id a0, unsigned long long a1, unsigned int a2) {
    [HushLogger log:@"[Call] GJIMDBService_p_deleteTempMessageForSession_msgId_msgLocalId_"];
    BOOL anti = [[HushConfig shared] isEnabled:@"switch_anti_recall"];
    [HushLogger log:@"[AntiRecall] p_deleteTempMessageForSession_msgId_msgLocalId_ called, switch_anti_recall=%d", anti?1:0];
    [HushLogger log:@"[AntiRecall] pass, call orig"];
    // TODO: DB 层方法（原 gji_ 改名）；防撤回的删除拦截在 GJIMMessageService deleteMessage: 层已做，本层先透传。
    orig_GJIMDBService_p_deleteTempMessageForSession_msgId_msgLocalId_(self, _cmd, a0, a1, a2);
}

// GJIMDBService p_insertForMessages: — 透传 + TODO
static void (*orig_GJIMDBService_p_insertForMessages_)(id, SEL, id);
static void HushRepl_GJIMDBService_p_insertForMessages_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] GJIMDBService_p_insertForMessages_"];
    HushSnapSetDbInstance(self);   // task-021：补充缓存点
    // TODO: DB 层方法（原 gji_ 改名）；防撤回的删除拦截在 GJIMMessageService deleteMessage: 层已做，本层先透传。
    orig_GJIMDBService_p_insertForMessages_(self, _cmd, a0);
    if ([[HushConfig shared] isEnabled:@"switch_anti_recall"]) {
        [HushLogger log:@"[Snap] 将调 capture insertForMessages:"];
        HushSnapDiagArrayAsync("insertForMessages:", a0, HushSnapCurrentSid());
    }
}

// GJIMDBService p_insertForMessages:complete: — 透传 + TODO
static void (*orig_GJIMDBService_p_insertForMessages_complete_)(id, SEL, id, id);
static void HushRepl_GJIMDBService_p_insertForMessages_complete_(id self, SEL _cmd, id a0, id a1) {
    [HushLogger log:@"[Call] GJIMDBService_p_insertForMessages_complete_"];
    // TODO: DB 层方法（原 gji_ 改名）；防撤回的删除拦截在 GJIMMessageService deleteMessage: 层已做，本层先透传。
    orig_GJIMDBService_p_insertForMessages_complete_(self, _cmd, a0, a1);
}

// GJIMDBService p_messageWithToken:msgId: — 透传 + TODO
static id (*orig_GJIMDBService_p_messageWithToken_msgId_)(id, SEL, id, unsigned long long);
static id HushRepl_GJIMDBService_p_messageWithToken_msgId_(id self, SEL _cmd, id token, unsigned long long msgId) {
    [HushLogger log:@"[Call] GJIMDBService_p_messageWithToken_msgId_"];
    HushSnapSetDbInstance(self);   // task-021：缓存活DB实例（当前消息库查询，self 即当前消息库服务）
    HushSnapCacheToken(token);     // task-022：缓存宿主真实 token（会话对象，响应 sessionId），复检逐条查库用
    // TODO: DB 层方法（原 gji_ 改名）；防撤回的删除拦截在 GJIMMessageService deleteMessage: 层已做，本层先透传。
    return orig_GJIMDBService_p_messageWithToken_msgId_(self, _cmd, token, msgId);
}

// GJIMDBService p_updateAllMessageFromId:fromAvatar: — 透传 + TODO
static void (*orig_GJIMDBService_p_updateAllMessageFromId_fromAvatar_)(id, SEL, unsigned long long, id);
static void HushRepl_GJIMDBService_p_updateAllMessageFromId_fromAvatar_(id self, SEL _cmd, unsigned long long a0, id a1) {
    [HushLogger log:@"[Call] GJIMDBService_p_updateAllMessageFromId_fromAvatar_"];
    // TODO: DB 层方法（原 gji_ 改名）；防撤回的删除拦截在 GJIMMessageService deleteMessage: 层已做，本层先透传。
    orig_GJIMDBService_p_updateAllMessageFromId_fromAvatar_(self, _cmd, a0, a1);
}

// GJIMDBService p_updateMessageReadedFromMaxMessage: — 透传 + TODO
static void (*orig_GJIMDBService_p_updateMessageReadedFromMaxMessage_)(id, SEL, id);
static void HushRepl_GJIMDBService_p_updateMessageReadedFromMaxMessage_(id self, SEL _cmd, id a0) {
    [HushLogger log:@"[Call] GJIMDBService_p_updateMessageReadedFromMaxMessage_"];
    // TODO: DB 层方法（原 gji_ 改名）；防撤回的删除拦截在 GJIMMessageService deleteMessage: 层已做，本层先透传。
    orig_GJIMDBService_p_updateMessageReadedFromMaxMessage_(self, _cmd, a0);
}

static BOOL sHushAntiRecallInstalled = NO;

typedef struct { const char *cls; const char *sel; uintptr_t origImp; } HushHookEntry;

static const HushHookEntry kHushAntiRecallHooks[] = {
    { "BDAutoDestoryImageViewController", "bluedxTipDoneAction", 0x59d04 },
    { "BDAutoDestoryImageViewController", "countDown", 0x57328 },
    { "BDAutoDestoryImageViewController", "destoryChatAddTimeAction", 0x59d94 },
    { "BDAutoDestoryImageViewController", "exitAction", 0x5910c },
    { "BDAutoDestoryImageViewController", "finishReview", 0x59028 },
    { "BDAutoDestoryImageViewController", "initBluexTipView", 0x59c20 },
    { "BDAutoDestoryImageViewController", "isVertify", 0x76f28 },
    { "BDAutoDestoryImageViewController", "popBack", 0x59118 },
    { "BDAutoDestoryImageViewController", "setTakeScreenBlock:", 0x59124 },
    { "BDAutoDestoryImageViewController", "viewDidLoad", 0x76fbc },
    { "BDAutoDestoryImageViewController", "viewWillAppear:", 0x76fe8 },
    { "BDChatBasicCell", "setLimitMessageState", 0x5348c },
    { "BDChatBasicCell", "setupData", 0x55cc0 },
    { "BDChatBasicCell", "tipsHeight", 0x14d888 },
    { "BDChatHeartSoulmateCell", "layoutSubviews", 0x14e150 },
    { "BDChatImageCell", "setupData", 0x568e0 },
    { "BDChatProtectionManager", "is_prohibit_chat_screenshot", 0x11c20c },
    { "BDChatProtectionModel", "is_prohibit_chat_screenshot", 0x11c2b0 },
    { "BDChatSafeTipCell", "setupData", 0x13b7c4 },
    { "BDChatSafeTipCell", "systemLayoutSizeFittingSize:", 0x14c554 },
    { "BDChatSafeTipCell", "systemLayoutSizeFittingSize:withHorizontalFittingPriority:verticalFittingPriority:", 0x14c61c },
    { "BDChatTextAndFaceCell", "layoutSubviews", 0x56c40 },
    { "BDChatTextAndFaceCell", "setupData", 0x56b58 },
    { "BDChatTextAndFaceCellPrivateOther", "setupData", 0x56e24 },
    { "BDChatTextAndFaceCellSelf", "setupData", 0x56d3c },
    { "BDChatVideoCell", "setupData", 0x56a1c },
    { "BDDestoryChatCell", "prepareForReuse", 0x599a8 },
    { "BDDestoryChatCell", "setImageURL:", 0x599b4 },
    { "BDDestoryChatCell", "setVideoURL:", 0x59b18 },
    { "BDDestoryChatCell", "setupData", 0x5986c },
    { "BDMessageViewController", "chatKeyBoardWillChangeFrameWithNewFrame:animationTime:keyBoardState:", 0x152930 },
    { "BDMessageViewController", "checkSendScreenshotTip", 0x571fc },
    { "BDMessageViewController", "didReceivePhotoLook:", 0x55710 },
    { "BDMessageViewController", "didReceivePhotoRevoke:", 0x55634 },
    { "BDMessageViewController", "is_prohibit_chat_screenshot", 0x5728c },
    { "BDMessageViewController", "p_screenshotTip", 0x57118 },
    { "BDMessageViewController", "p_screenshotWarning", 0x57034 },
    { "BDMessageViewController", "p_showDestoryTip:", 0x53a94 },
    { "BDMessageViewController", "receiveNewMessage:", 0x5527c },
    { "BDMessageViewController", "setMessages:", 0x535a8 },
    { "BDMessageViewController", "setUserModel:", 0x127ecc },
    { "BDMessageViewController", "updateMessages:updateType:", 0x55358 },
    { "BDMessageViewController", "viewDidAppear:", 0x591c4 },
    { "BDMessageViewController", "viewDidLoad", 0x81ab8 },
    { "BDMessageViewController", "viewWillAppear:", 0x81b00 },
    { "BDMessageViewController", "viewWillDisappear:", 0x81bc4 },
    { "BDPhotoBrowserBasicCell", "album_ban_save", 0x11bb08 },
    { "BDPhotoBrowserBasicCell", "feed_pic_ban_save", 0x11bb9c },
    { "BDPhotoBrowserBasicCell", "setAlbum_ban_save:", 0x11bc30 },
    { "BDPhotoBrowserBasicCell", "setFeed_pic_ban_save:", 0x11bcc0 },
    { "BDPhotoBrowserController", "isChatProtection", 0x11b750 },
    { "BDPhotoBrowserController", "isSecurity", 0x11b580 },
    { "BDPhotoBrowserController", "privatePhoto", 0x11b340 },
    { "BDPhotoBrowserController", "privatePhotoOn", 0x11b460 },
    { "BDPhotoBrowserController", "setIsChatProtection:", 0x11b83c },
    { "BDPhotoBrowserController", "setIsSecurity:", 0x11b66c },
    { "BDPhotoBrowserController", "setPrivatePhoto:", 0x11b3d4 },
    { "BDPhotoBrowserController", "setPrivatePhotoOn:", 0x11b4f4 },
    { "BDPhotoBrowserController", "setWaterMarkText:", 0x11b20c },
    { "BDPhotoBrowserController", "waterMarkText", 0x11b2ac },
    { "BDSessionCell", "configureSubviewsWithData:inSearchResultController:", 0 },
    { "BDSessionCell", "layoutSubviews", 0 },
    { "BDSessionCell", "setStatusIconImageView:", 0x5aa60 },
    { "BDSessionGuestCallView", "initWithFrame:", 0x13e1d4 },
    { "BDSessionGuestCallView", "updateWithCallModel:", 0x13e040 },
    { "BDSessionGuestCallView", "updateWithCallState:", 0x13e134 },
    { "BDSessionPageController", "updateMessagesUnreadCount:unreadNotiCount:showWeakBadge:roomType:", 0x13db00 },
    { "BDSessionPageController", "viewDidAppear:", 0 },
    { "BDSessionPageController", "viewWillAppear:", 0 },
    { "BDSessionViewController", "dealWithSessionsSort:oldSessions:", 0x13e6b4 },
    { "BDSessionViewController", "p_insertRecommendUserModelsIfNeeded", 0x13dbc8 },
    { "BDSessionViewController", "removeRecommendSessionWithUid:", 0x13dd90 },
    { "BDSessionViewController", "saveRecommendSessions", 0x13dcac },
    { "BDSessionViewController", "setAllSessions:", 0x13df80 },
    { "BDSessionViewController", "setSessions:", 0x13dfe0 },
    { "GJIMChatSessionModel", "distance", 0x117d38 },
    { "GJIMChatSessionModel", "is_hide_last_operate", 0x117cf0 },
    { "GJIMChatSessionModel", "soulmate_enable", 0x14ddd8 },
    { "GJIMChatSessionModel", "soulmate_stage1", 0x14de6c },
    { "GJIMChatSessionModel", "soulmate_stage2", 0x14df00 },
    { "GJIMDBService", "p_deleteSessionWithToken:", 0 },
    { "GJIMDBService", "p_updateMessage:", 0x54c90 },
    { "GJIMEngine", "gji_requestDeletePackage:completion:", 0 },
    { "GJIMEngine", "handleingGRPCPrivatePackage:", 0x53b10 },
    { "GJIMEngine", "p_handleAMessageWithData:", 0x532e4 },
    { "GJIMMessageModel", "autoDestroy", 0x56f0c },
    { "GJIMMessageModel", "destroyUrl", 0x597d4 },
    { "GJIMMessageModel", "gji_msgExtraStr", 0x77200 },
    { "GJIMMessageModel", "initWithPushPackage:", 0x59e78 },
    { "GJIMMessageModel", "isExchangeOvertime", 0 },
    { "GJIMMessageModel", "isExchangeSuccess", 0x77278 },
    { "GJIMMessageModel", "isIdentifyYellow", 0x11bdf4 },
    { "GJIMMessageModel", "isShowTime", 0x5684c },
    { "GJIMMessageModel", "setContent:", 0 },
    { "GJIMMessageModel", "isSuperRecallTip", 0x52d80 },
    { "GJIMMessageModel", "is_prohibit_chat_screenshot", 0x56fa0 },
    { "GJIMMessageModel", "msgExtra", 0x11be88 },
    { "GJIMMessageModel", "recallType", 0x52c90 },
    { "GJIMMessageModel", "setAutoDestroy:", 0x597e0 },
    { "GJIMMessageModel", "setIsSuperRecallTip:", 0x5301c },
    { "GJIMMessageModel", "setRecallType:", 0x52e14 },
    { "GJIMMessageService", "addMessage:", 0x5419c },
    { "GJIMMessageService", "deleteMessage:", 0x530a8 },
    { "GJIMMessageService", "updateMessage:", 0x54284 },
    { "GJIMSessionService", "addMessage:", 0x53bec },
    { "GJIMSessionService", "addMessages:", 0x53cd4 },
    { "GJIMSessionService", "deleteSessionWithToken:", 0 },
    { "GJIMSessionService", "p_fetchSyncMessagesWithType:syncLocalId:", 0x540dc },
    { "GJIMSessionService", "p_handlePushPackage:", 0x51228 },
    { "GJIMSessionService", "setSoulmate_enable:soulmate_stage1:soulmate_stage2:soulmate_type:byToken:", 0x14e3d0 },
    { "GJIMSessionService", "updateMessage:", 0x53ff4 },
    { "BDChatMessageManager", "didReceiveGRPCStreamMessage:", 0 },
    { "GJIMDBService", "p_deleteMessageForSession:msgId:msgLocalId:", 0 },
    { "GJIMDBService", "p_deleteTempMessageForSession:msgId:msgLocalId:", 0 },
    { "GJIMDBService", "p_insertForMessages:", 0 },
    { "GJIMDBService", "p_insertForMessages:complete:", 0 },
    { "GJIMDBService", "p_messageWithToken:msgId:", 0 },
    { "GJIMDBService", "p_updateAllMessageFromId:fromAvatar:", 0 },
    { "GJIMDBService", "p_updateMessageReadedFromMaxMessage:", 0 },
};

void HushInstallAntiRecall(void) {
    if (sHushAntiRecallInstalled) { [HushLogger log:@"[AntiRecall] 已装载，跳过"]; return; }
    NSUInteger installed = 0;
    if ([HushPatch hookClass:@"BDAutoDestoryImageViewController" selector:@selector(bluedxTipDoneAction)
                 replacement:(IMP)HushRepl_BDAutoDestoryImageViewController_bluedxTipDoneAction original:(IMP *)&orig_BDAutoDestoryImageViewController_bluedxTipDoneAction]) installed++;
    if ([HushPatch hookClass:@"BDAutoDestoryImageViewController" selector:@selector(countDown)
                 replacement:(IMP)HushRepl_BDAutoDestoryImageViewController_countDown original:(IMP *)&orig_BDAutoDestoryImageViewController_countDown]) installed++;
    if ([HushPatch hookClass:@"BDAutoDestoryImageViewController" selector:@selector(destoryChatAddTimeAction)
                 replacement:(IMP)HushRepl_BDAutoDestoryImageViewController_destoryChatAddTimeAction original:(IMP *)&orig_BDAutoDestoryImageViewController_destoryChatAddTimeAction]) installed++;
    if ([HushPatch hookClass:@"BDAutoDestoryImageViewController" selector:@selector(exitAction)
                 replacement:(IMP)HushRepl_BDAutoDestoryImageViewController_exitAction original:(IMP *)&orig_BDAutoDestoryImageViewController_exitAction]) installed++;
    if ([HushPatch hookClass:@"BDAutoDestoryImageViewController" selector:@selector(finishReview)
                 replacement:(IMP)HushRepl_BDAutoDestoryImageViewController_finishReview original:(IMP *)&orig_BDAutoDestoryImageViewController_finishReview]) installed++;
    if ([HushPatch hookClass:@"BDAutoDestoryImageViewController" selector:@selector(initBluexTipView)
                 replacement:(IMP)HushRepl_BDAutoDestoryImageViewController_initBluexTipView original:(IMP *)&orig_BDAutoDestoryImageViewController_initBluexTipView]) installed++;
    if ([HushPatch hookClass:@"BDAutoDestoryImageViewController" selector:@selector(isVertify)
                 replacement:(IMP)HushRepl_BDAutoDestoryImageViewController_isVertify original:(IMP *)&orig_BDAutoDestoryImageViewController_isVertify]) installed++;
    if ([HushPatch hookClass:@"BDAutoDestoryImageViewController" selector:@selector(popBack)
                 replacement:(IMP)HushRepl_BDAutoDestoryImageViewController_popBack original:(IMP *)&orig_BDAutoDestoryImageViewController_popBack]) installed++;
    if ([HushPatch hookClass:@"BDAutoDestoryImageViewController" selector:@selector(setTakeScreenBlock:)
                 replacement:(IMP)HushRepl_BDAutoDestoryImageViewController_setTakeScreenBlock_ original:(IMP *)&orig_BDAutoDestoryImageViewController_setTakeScreenBlock_]) installed++;
    if ([HushPatch hookClass:@"BDAutoDestoryImageViewController" selector:@selector(viewDidLoad)
                 replacement:(IMP)HushRepl_BDAutoDestoryImageViewController_viewDidLoad original:(IMP *)&orig_BDAutoDestoryImageViewController_viewDidLoad]) installed++;
    if ([HushPatch hookClass:@"BDAutoDestoryImageViewController" selector:@selector(viewWillAppear:)
                 replacement:(IMP)HushRepl_BDAutoDestoryImageViewController_viewWillAppear_ original:(IMP *)&orig_BDAutoDestoryImageViewController_viewWillAppear_]) installed++;
    if ([HushPatch hookClass:@"BDChatBasicCell" selector:@selector(setLimitMessageState)
                 replacement:(IMP)HushRepl_BDChatBasicCell_setLimitMessageState original:(IMP *)&orig_BDChatBasicCell_setLimitMessageState]) installed++;
    if ([HushPatch hookClass:@"BDChatBasicCell" selector:@selector(setupData)
                 replacement:(IMP)HushRepl_BDChatBasicCell_setupData original:(IMP *)&orig_BDChatBasicCell_setupData]) installed++;
    if ([HushPatch hookClass:@"BDChatBasicCell" selector:@selector(tipsHeight)
                 replacement:(IMP)HushRepl_BDChatBasicCell_tipsHeight original:(IMP *)&orig_BDChatBasicCell_tipsHeight]) installed++;
    if ([HushPatch hookClass:@"BDChatHeartSoulmateCell" selector:@selector(layoutSubviews)
                 replacement:(IMP)HushRepl_BDChatHeartSoulmateCell_layoutSubviews original:(IMP *)&orig_BDChatHeartSoulmateCell_layoutSubviews]) installed++;
    if ([HushPatch hookClass:@"BDChatImageCell" selector:@selector(setupData)
                 replacement:(IMP)HushRepl_BDChatImageCell_setupData original:(IMP *)&orig_BDChatImageCell_setupData]) installed++;
    if ([HushPatch hookClass:@"BDChatProtectionManager" selector:@selector(is_prohibit_chat_screenshot)
                 replacement:(IMP)HushRepl_BDChatProtectionManager_is_prohibit_chat_screenshot original:(IMP *)&orig_BDChatProtectionManager_is_prohibit_chat_screenshot]) installed++;
    if ([HushPatch hookClass:@"BDChatProtectionModel" selector:@selector(is_prohibit_chat_screenshot)
                 replacement:(IMP)HushRepl_BDChatProtectionModel_is_prohibit_chat_screenshot original:(IMP *)&orig_BDChatProtectionModel_is_prohibit_chat_screenshot]) installed++;
    if ([HushPatch hookClass:@"BDChatSafeTipCell" selector:@selector(setupData)
                 replacement:(IMP)HushRepl_BDChatSafeTipCell_setupData original:(IMP *)&orig_BDChatSafeTipCell_setupData]) installed++;
    if ([HushPatch hookClass:@"BDChatSafeTipCell" selector:@selector(systemLayoutSizeFittingSize:)
                 replacement:(IMP)HushRepl_BDChatSafeTipCell_systemLayoutSizeFittingSize_ original:(IMP *)&orig_BDChatSafeTipCell_systemLayoutSizeFittingSize_]) installed++;
    if ([HushPatch hookClass:@"BDChatSafeTipCell" selector:@selector(systemLayoutSizeFittingSize:withHorizontalFittingPriority:verticalFittingPriority:)
                 replacement:(IMP)HushRepl_BDChatSafeTipCell_systemLayoutSizeFittingSize_withHorizontalFittingPriority_verticalFittingPriority_ original:(IMP *)&orig_BDChatSafeTipCell_systemLayoutSizeFittingSize_withHorizontalFittingPriority_verticalFittingPriority_]) installed++;
    if ([HushPatch hookClass:@"BDChatTextAndFaceCell" selector:@selector(layoutSubviews)
                 replacement:(IMP)HushRepl_BDChatTextAndFaceCell_layoutSubviews original:(IMP *)&orig_BDChatTextAndFaceCell_layoutSubviews]) installed++;
    if ([HushPatch hookClass:@"BDChatTextAndFaceCell" selector:@selector(setupData)
                 replacement:(IMP)HushRepl_BDChatTextAndFaceCell_setupData original:(IMP *)&orig_BDChatTextAndFaceCell_setupData]) installed++;
    if ([HushPatch hookClass:@"BDChatTextAndFaceCellPrivateOther" selector:@selector(setupData)
                 replacement:(IMP)HushRepl_BDChatTextAndFaceCellPrivateOther_setupData original:(IMP *)&orig_BDChatTextAndFaceCellPrivateOther_setupData]) installed++;
    if ([HushPatch hookClass:@"BDChatTextAndFaceCellSelf" selector:@selector(setupData)
                 replacement:(IMP)HushRepl_BDChatTextAndFaceCellSelf_setupData original:(IMP *)&orig_BDChatTextAndFaceCellSelf_setupData]) installed++;
    if ([HushPatch hookClass:@"BDChatVideoCell" selector:@selector(setupData)
                 replacement:(IMP)HushRepl_BDChatVideoCell_setupData original:(IMP *)&orig_BDChatVideoCell_setupData]) installed++;
    if ([HushPatch hookClass:@"BDDestoryChatCell" selector:@selector(prepareForReuse)
                 replacement:(IMP)HushRepl_BDDestoryChatCell_prepareForReuse original:(IMP *)&orig_BDDestoryChatCell_prepareForReuse]) installed++;
    if ([HushPatch hookClass:@"BDDestoryChatCell" selector:@selector(setImageURL:)
                 replacement:(IMP)HushRepl_BDDestoryChatCell_setImageURL_ original:(IMP *)&orig_BDDestoryChatCell_setImageURL_]) installed++;
    if ([HushPatch hookClass:@"BDDestoryChatCell" selector:@selector(setVideoURL:)
                 replacement:(IMP)HushRepl_BDDestoryChatCell_setVideoURL_ original:(IMP *)&orig_BDDestoryChatCell_setVideoURL_]) installed++;
    if ([HushPatch hookClass:@"BDDestoryChatCell" selector:@selector(setupData)
                 replacement:(IMP)HushRepl_BDDestoryChatCell_setupData original:(IMP *)&orig_BDDestoryChatCell_setupData]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(chatKeyBoardWillChangeFrameWithNewFrame:animationTime:keyBoardState:)
                 replacement:(IMP)HushRepl_BDMessageViewController_chatKeyBoardWillChangeFrameWithNewFrame_animationTime_keyBoardState_ original:(IMP *)&orig_BDMessageViewController_chatKeyBoardWillChangeFrameWithNewFrame_animationTime_keyBoardState_]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(checkSendScreenshotTip)
                 replacement:(IMP)HushRepl_BDMessageViewController_checkSendScreenshotTip original:(IMP *)&orig_BDMessageViewController_checkSendScreenshotTip]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(didReceivePhotoLook:)
                 replacement:(IMP)HushRepl_BDMessageViewController_didReceivePhotoLook_ original:(IMP *)&orig_BDMessageViewController_didReceivePhotoLook_]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(didReceivePhotoRevoke:)
                 replacement:(IMP)HushRepl_BDMessageViewController_didReceivePhotoRevoke_ original:(IMP *)&orig_BDMessageViewController_didReceivePhotoRevoke_]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(is_prohibit_chat_screenshot)
                 replacement:(IMP)HushRepl_BDMessageViewController_is_prohibit_chat_screenshot original:(IMP *)&orig_BDMessageViewController_is_prohibit_chat_screenshot]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(p_screenshotTip)
                 replacement:(IMP)HushRepl_BDMessageViewController_p_screenshotTip original:(IMP *)&orig_BDMessageViewController_p_screenshotTip]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(p_screenshotWarning)
                 replacement:(IMP)HushRepl_BDMessageViewController_p_screenshotWarning original:(IMP *)&orig_BDMessageViewController_p_screenshotWarning]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(p_showDestoryTip:)
                 replacement:(IMP)HushRepl_BDMessageViewController_p_showDestoryTip_ original:(IMP *)&orig_BDMessageViewController_p_showDestoryTip_]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(receiveNewMessage:)
                 replacement:(IMP)HushRepl_BDMessageViewController_receiveNewMessage_ original:(IMP *)&orig_BDMessageViewController_receiveNewMessage_]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(setMessages:)
                 replacement:(IMP)HushRepl_BDMessageViewController_setMessages_ original:(IMP *)&orig_BDMessageViewController_setMessages_]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(setUserModel:)
                 replacement:(IMP)HushRepl_BDMessageViewController_setUserModel_ original:(IMP *)&orig_BDMessageViewController_setUserModel_]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(updateMessages:updateType:)
                 replacement:(IMP)HushRepl_BDMessageViewController_updateMessages_updateType_ original:(IMP *)&orig_BDMessageViewController_updateMessages_updateType_]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(viewDidAppear:)
                 replacement:(IMP)HushRepl_BDMessageViewController_viewDidAppear_ original:(IMP *)&orig_BDMessageViewController_viewDidAppear_]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(viewDidLoad)
                 replacement:(IMP)HushRepl_BDMessageViewController_viewDidLoad original:(IMP *)&orig_BDMessageViewController_viewDidLoad]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(viewWillAppear:)
                 replacement:(IMP)HushRepl_BDMessageViewController_viewWillAppear_ original:(IMP *)&orig_BDMessageViewController_viewWillAppear_]) installed++;
    if ([HushPatch hookClass:@"BDMessageViewController" selector:@selector(viewWillDisappear:)
                 replacement:(IMP)HushRepl_BDMessageViewController_viewWillDisappear_ original:(IMP *)&orig_BDMessageViewController_viewWillDisappear_]) installed++;
    if ([HushPatch hookClass:@"BDPhotoBrowserBasicCell" selector:@selector(album_ban_save)
                 replacement:(IMP)HushRepl_BDPhotoBrowserBasicCell_album_ban_save original:(IMP *)&orig_BDPhotoBrowserBasicCell_album_ban_save]) installed++;
    if ([HushPatch hookClass:@"BDPhotoBrowserBasicCell" selector:@selector(feed_pic_ban_save)
                 replacement:(IMP)HushRepl_BDPhotoBrowserBasicCell_feed_pic_ban_save original:(IMP *)&orig_BDPhotoBrowserBasicCell_feed_pic_ban_save]) installed++;
    if ([HushPatch hookClass:@"BDPhotoBrowserBasicCell" selector:@selector(setAlbum_ban_save:)
                 replacement:(IMP)HushRepl_BDPhotoBrowserBasicCell_setAlbum_ban_save_ original:(IMP *)&orig_BDPhotoBrowserBasicCell_setAlbum_ban_save_]) installed++;
    if ([HushPatch hookClass:@"BDPhotoBrowserBasicCell" selector:@selector(setFeed_pic_ban_save:)
                 replacement:(IMP)HushRepl_BDPhotoBrowserBasicCell_setFeed_pic_ban_save_ original:(IMP *)&orig_BDPhotoBrowserBasicCell_setFeed_pic_ban_save_]) installed++;
    if ([HushPatch hookClass:@"BDPhotoBrowserController" selector:@selector(isChatProtection)
                 replacement:(IMP)HushRepl_BDPhotoBrowserController_isChatProtection original:(IMP *)&orig_BDPhotoBrowserController_isChatProtection]) installed++;
    if ([HushPatch hookClass:@"BDPhotoBrowserController" selector:@selector(isSecurity)
                 replacement:(IMP)HushRepl_BDPhotoBrowserController_isSecurity original:(IMP *)&orig_BDPhotoBrowserController_isSecurity]) installed++;
    if ([HushPatch hookClass:@"BDPhotoBrowserController" selector:@selector(privatePhoto)
                 replacement:(IMP)HushRepl_BDPhotoBrowserController_privatePhoto original:(IMP *)&orig_BDPhotoBrowserController_privatePhoto]) installed++;
    if ([HushPatch hookClass:@"BDPhotoBrowserController" selector:@selector(privatePhotoOn)
                 replacement:(IMP)HushRepl_BDPhotoBrowserController_privatePhotoOn original:(IMP *)&orig_BDPhotoBrowserController_privatePhotoOn]) installed++;
    if ([HushPatch hookClass:@"BDPhotoBrowserController" selector:@selector(setIsChatProtection:)
                 replacement:(IMP)HushRepl_BDPhotoBrowserController_setIsChatProtection_ original:(IMP *)&orig_BDPhotoBrowserController_setIsChatProtection_]) installed++;
    if ([HushPatch hookClass:@"BDPhotoBrowserController" selector:@selector(setIsSecurity:)
                 replacement:(IMP)HushRepl_BDPhotoBrowserController_setIsSecurity_ original:(IMP *)&orig_BDPhotoBrowserController_setIsSecurity_]) installed++;
    if ([HushPatch hookClass:@"BDPhotoBrowserController" selector:@selector(setPrivatePhoto:)
                 replacement:(IMP)HushRepl_BDPhotoBrowserController_setPrivatePhoto_ original:(IMP *)&orig_BDPhotoBrowserController_setPrivatePhoto_]) installed++;
    if ([HushPatch hookClass:@"BDPhotoBrowserController" selector:@selector(setPrivatePhotoOn:)
                 replacement:(IMP)HushRepl_BDPhotoBrowserController_setPrivatePhotoOn_ original:(IMP *)&orig_BDPhotoBrowserController_setPrivatePhotoOn_]) installed++;
    if ([HushPatch hookClass:@"BDPhotoBrowserController" selector:@selector(setWaterMarkText:)
                 replacement:(IMP)HushRepl_BDPhotoBrowserController_setWaterMarkText_ original:(IMP *)&orig_BDPhotoBrowserController_setWaterMarkText_]) installed++;
    if ([HushPatch hookClass:@"BDPhotoBrowserController" selector:@selector(waterMarkText)
                 replacement:(IMP)HushRepl_BDPhotoBrowserController_waterMarkText original:(IMP *)&orig_BDPhotoBrowserController_waterMarkText]) installed++;
    if ([HushPatch hookClass:@"BDSessionCell" selector:@selector(configureSubviewsWithData:inSearchResultController:)
                 replacement:(IMP)HushRepl_BDSessionCell_configureSubviewsWithData_inSearchResultController_ original:(IMP *)&orig_BDSessionCell_configureSubviewsWithData_inSearchResultController_]) installed++;
    if ([HushPatch hookClass:@"BDSessionCell" selector:@selector(layoutSubviews)
                 replacement:(IMP)HushRepl_BDSessionCell_layoutSubviews original:(IMP *)&orig_BDSessionCell_layoutSubviews]) installed++;
    if ([HushPatch hookClass:@"BDSessionCell" selector:@selector(setStatusIconImageView:)
                 replacement:(IMP)HushRepl_BDSessionCell_setStatusIconImageView_ original:(IMP *)&orig_BDSessionCell_setStatusIconImageView_]) installed++;
    if ([HushPatch hookClass:@"BDSessionGuestCallView" selector:@selector(initWithFrame:)
                 replacement:(IMP)HushRepl_BDSessionGuestCallView_initWithFrame_ original:(IMP *)&orig_BDSessionGuestCallView_initWithFrame_]) installed++;
    if ([HushPatch hookClass:@"BDSessionGuestCallView" selector:@selector(updateWithCallModel:)
                 replacement:(IMP)HushRepl_BDSessionGuestCallView_updateWithCallModel_ original:(IMP *)&orig_BDSessionGuestCallView_updateWithCallModel_]) installed++;
    if ([HushPatch hookClass:@"BDSessionGuestCallView" selector:@selector(updateWithCallState:)
                 replacement:(IMP)HushRepl_BDSessionGuestCallView_updateWithCallState_ original:(IMP *)&orig_BDSessionGuestCallView_updateWithCallState_]) installed++;
    if ([HushPatch hookClass:@"BDSessionPageController" selector:@selector(updateMessagesUnreadCount:unreadNotiCount:showWeakBadge:roomType:)
                 replacement:(IMP)HushRepl_BDSessionPageController_updateMessagesUnreadCount_unreadNotiCount_showWeakBadge_roomType_ original:(IMP *)&orig_BDSessionPageController_updateMessagesUnreadCount_unreadNotiCount_showWeakBadge_roomType_]) installed++;
    if ([HushPatch hookClass:@"BDSessionPageController" selector:@selector(viewDidAppear:)
                 replacement:(IMP)HushRepl_BDSessionPageController_viewDidAppear_ original:(IMP *)&orig_BDSessionPageController_viewDidAppear_]) installed++;
    if ([HushPatch hookClass:@"BDSessionPageController" selector:@selector(viewWillAppear:)
                 replacement:(IMP)HushRepl_BDSessionPageController_viewWillAppear_ original:(IMP *)&orig_BDSessionPageController_viewWillAppear_]) installed++;
    if ([HushPatch hookClass:@"BDSessionViewController" selector:@selector(dealWithSessionsSort:oldSessions:)
                 replacement:(IMP)HushRepl_BDSessionViewController_dealWithSessionsSort_oldSessions_ original:(IMP *)&orig_BDSessionViewController_dealWithSessionsSort_oldSessions_]) installed++;
    if ([HushPatch hookClass:@"BDSessionViewController" selector:@selector(p_insertRecommendUserModelsIfNeeded)
                 replacement:(IMP)HushRepl_BDSessionViewController_p_insertRecommendUserModelsIfNeeded original:(IMP *)&orig_BDSessionViewController_p_insertRecommendUserModelsIfNeeded]) installed++;
    if ([HushPatch hookClass:@"BDSessionViewController" selector:@selector(removeRecommendSessionWithUid:)
                 replacement:(IMP)HushRepl_BDSessionViewController_removeRecommendSessionWithUid_ original:(IMP *)&orig_BDSessionViewController_removeRecommendSessionWithUid_]) installed++;
    if ([HushPatch hookClass:@"BDSessionViewController" selector:@selector(saveRecommendSessions)
                 replacement:(IMP)HushRepl_BDSessionViewController_saveRecommendSessions original:(IMP *)&orig_BDSessionViewController_saveRecommendSessions]) installed++;
    if ([HushPatch hookClass:@"BDSessionViewController" selector:@selector(setAllSessions:)
                 replacement:(IMP)HushRepl_BDSessionViewController_setAllSessions_ original:(IMP *)&orig_BDSessionViewController_setAllSessions_]) installed++;
    if ([HushPatch hookClass:@"BDSessionViewController" selector:@selector(setSessions:)
                 replacement:(IMP)HushRepl_BDSessionViewController_setSessions_ original:(IMP *)&orig_BDSessionViewController_setSessions_]) installed++;
    if ([HushPatch hookClass:@"GJIMChatSessionModel" selector:@selector(distance)
                 replacement:(IMP)HushRepl_GJIMChatSessionModel_distance original:(IMP *)&orig_GJIMChatSessionModel_distance]) installed++;
    if ([HushPatch hookClass:@"GJIMChatSessionModel" selector:@selector(is_hide_last_operate)
                 replacement:(IMP)HushRepl_GJIMChatSessionModel_is_hide_last_operate original:(IMP *)&orig_GJIMChatSessionModel_is_hide_last_operate]) installed++;
    if ([HushPatch hookClass:@"GJIMChatSessionModel" selector:@selector(soulmate_enable)
                 replacement:(IMP)HushRepl_GJIMChatSessionModel_soulmate_enable original:(IMP *)&orig_GJIMChatSessionModel_soulmate_enable]) installed++;
    if ([HushPatch hookClass:@"GJIMChatSessionModel" selector:@selector(soulmate_stage1)
                 replacement:(IMP)HushRepl_GJIMChatSessionModel_soulmate_stage1 original:(IMP *)&orig_GJIMChatSessionModel_soulmate_stage1]) installed++;
    if ([HushPatch hookClass:@"GJIMChatSessionModel" selector:@selector(soulmate_stage2)
                 replacement:(IMP)HushRepl_GJIMChatSessionModel_soulmate_stage2 original:(IMP *)&orig_GJIMChatSessionModel_soulmate_stage2]) installed++;
    if ([HushPatch hookClass:@"GJIMDBService" selector:@selector(p_deleteSessionWithToken:)
                 replacement:(IMP)HushRepl_GJIMDBService_p_deleteSessionWithToken_ original:(IMP *)&orig_GJIMDBService_p_deleteSessionWithToken_]) installed++;
    if ([HushPatch hookClass:@"GJIMDBService" selector:@selector(p_updateMessage:)
                 replacement:(IMP)HushRepl_GJIMDBService_p_updateMessage_ original:(IMP *)&orig_GJIMDBService_p_updateMessage_]) installed++;
    if ([HushPatch hookClass:@"GJIMEngine" selector:@selector(gji_requestDeletePackage:completion:)
                 replacement:(IMP)HushRepl_GJIMEngine_gji_requestDeletePackage_completion_ original:(IMP *)&orig_GJIMEngine_gji_requestDeletePackage_completion_]) installed++;
    if ([HushPatch hookClass:@"GJIMEngine" selector:@selector(handleingGRPCPrivatePackage:)
                 replacement:(IMP)HushRepl_GJIMEngine_handleingGRPCPrivatePackage_ original:(IMP *)&orig_GJIMEngine_handleingGRPCPrivatePackage_]) installed++;
    if ([HushPatch hookClass:@"GJIMEngine" selector:@selector(p_handleAMessageWithData:)
                 replacement:(IMP)HushRepl_GJIMEngine_p_handleAMessageWithData_ original:(IMP *)&orig_GJIMEngine_p_handleAMessageWithData_]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(autoDestroy)
                 replacement:(IMP)HushRepl_GJIMMessageModel_autoDestroy original:(IMP *)&orig_GJIMMessageModel_autoDestroy]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(destroyUrl)
                 replacement:(IMP)HushRepl_GJIMMessageModel_destroyUrl original:(IMP *)&orig_GJIMMessageModel_destroyUrl]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(gji_msgExtraStr)
                 replacement:(IMP)HushRepl_GJIMMessageModel_gji_msgExtraStr original:(IMP *)&orig_GJIMMessageModel_gji_msgExtraStr]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(initWithPushPackage:)
                 replacement:(IMP)HushRepl_GJIMMessageModel_initWithPushPackage_ original:(IMP *)&orig_GJIMMessageModel_initWithPushPackage_]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(isExchangeOvertime)
                 replacement:(IMP)HushRepl_GJIMMessageModel_isExchangeOvertime original:(IMP *)&orig_GJIMMessageModel_isExchangeOvertime]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(isExchangeSuccess)
                 replacement:(IMP)HushRepl_GJIMMessageModel_isExchangeSuccess original:(IMP *)&orig_GJIMMessageModel_isExchangeSuccess]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(isIdentifyYellow)
                 replacement:(IMP)HushRepl_GJIMMessageModel_isIdentifyYellow original:(IMP *)&orig_GJIMMessageModel_isIdentifyYellow]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(isShowTime)
                 replacement:(IMP)HushRepl_GJIMMessageModel_isShowTime original:(IMP *)&orig_GJIMMessageModel_isShowTime]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(isSuperRecallTip)
                 replacement:(IMP)HushRepl_GJIMMessageModel_isSuperRecallTip original:(IMP *)&orig_GJIMMessageModel_isSuperRecallTip]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(is_prohibit_chat_screenshot)
                 replacement:(IMP)HushRepl_GJIMMessageModel_is_prohibit_chat_screenshot original:(IMP *)&orig_GJIMMessageModel_is_prohibit_chat_screenshot]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(msgExtra)
                 replacement:(IMP)HushRepl_GJIMMessageModel_msgExtra original:(IMP *)&orig_GJIMMessageModel_msgExtra]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(recallType)
                 replacement:(IMP)HushRepl_GJIMMessageModel_recallType original:(IMP *)&orig_GJIMMessageModel_recallType]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(setContent:)
                 replacement:(IMP)HushRepl_GJIMMessageModel_setContent_ original:(IMP *)&orig_GJIMMessageModel_setContent_]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(setAutoDestroy:)
                 replacement:(IMP)HushRepl_GJIMMessageModel_setAutoDestroy_ original:(IMP *)&orig_GJIMMessageModel_setAutoDestroy_]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(setIsSuperRecallTip:)
                 replacement:(IMP)HushRepl_GJIMMessageModel_setIsSuperRecallTip_ original:(IMP *)&orig_GJIMMessageModel_setIsSuperRecallTip_]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(setRecallType:)
                 replacement:(IMP)HushRepl_GJIMMessageModel_setRecallType_ original:(IMP *)&orig_GJIMMessageModel_setRecallType_]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageService" selector:@selector(addMessage:)
                 replacement:(IMP)HushRepl_GJIMMessageService_addMessage_ original:(IMP *)&orig_GJIMMessageService_addMessage_]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageService" selector:@selector(deleteMessage:)
                 replacement:(IMP)HushRepl_GJIMMessageService_deleteMessage_ original:(IMP *)&orig_GJIMMessageService_deleteMessage_]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageService" selector:@selector(updateMessage:)
                 replacement:(IMP)HushRepl_GJIMMessageService_updateMessage_ original:(IMP *)&orig_GJIMMessageService_updateMessage_]) installed++;
    if ([HushPatch hookClass:@"GJIMSessionService" selector:@selector(addMessage:)
                 replacement:(IMP)HushRepl_GJIMSessionService_addMessage_ original:(IMP *)&orig_GJIMSessionService_addMessage_]) installed++;
    if ([HushPatch hookClass:@"GJIMSessionService" selector:@selector(addMessages:)
                 replacement:(IMP)HushRepl_GJIMSessionService_addMessages_ original:(IMP *)&orig_GJIMSessionService_addMessages_]) installed++;
    if ([HushPatch hookClass:@"GJIMSessionService" selector:@selector(deleteSessionWithToken:)
                 replacement:(IMP)HushRepl_GJIMSessionService_deleteSessionWithToken_ original:(IMP *)&orig_GJIMSessionService_deleteSessionWithToken_]) installed++;
    // task-034 只读诊断：注册 deleteMessage + setDeleteStatus 诊断 hook（只打日志，不阻断）
    if ([HushPatch hookClass:@"GJIMSessionService" selector:@selector(deleteMessage:)
                 replacement:(IMP)HushRepl_GJIMSessionService_deleteMessage_ original:(IMP *)&orig_GJIMSessionService_deleteMessage_]) installed++;
    if ([HushPatch hookClass:@"GJIMMessageModel" selector:@selector(setDeleteStatus:)
                 replacement:(IMP)HushRepl_GJIMMessageModel_setDeleteStatus_ original:(IMP *)&orig_GJIMMessageModel_setDeleteStatus_]) installed++;
    if ([HushPatch hookClass:@"GJIMSessionService" selector:@selector(p_fetchSyncMessagesWithType:syncLocalId:)
                 replacement:(IMP)HushRepl_GJIMSessionService_p_fetchSyncMessagesWithType_syncLocalId_ original:(IMP *)&orig_GJIMSessionService_p_fetchSyncMessagesWithType_syncLocalId_]) installed++;
    if ([HushPatch hookClass:@"GJIMSessionService" selector:@selector(p_handlePushPackage:)
                 replacement:(IMP)HushRepl_GJIMSessionService_p_handlePushPackage_ original:(IMP *)&orig_GJIMSessionService_p_handlePushPackage_]) installed++;
    if ([HushPatch hookClass:@"GJIMSessionService" selector:@selector(setSoulmate_enable:soulmate_stage1:soulmate_stage2:soulmate_type:byToken:)
                 replacement:(IMP)HushRepl_GJIMSessionService_setSoulmate_enable_soulmate_stage1_soulmate_stage2_soulmate_type_byToken_ original:(IMP *)&orig_GJIMSessionService_setSoulmate_enable_soulmate_stage1_soulmate_stage2_soulmate_type_byToken_]) installed++;
    if ([HushPatch hookClass:@"GJIMSessionService" selector:@selector(updateMessage:)
                 replacement:(IMP)HushRepl_GJIMSessionService_updateMessage_ original:(IMP *)&orig_GJIMSessionService_updateMessage_]) installed++;
    if ([HushPatch hookClass:@"BDChatMessageManager" selector:@selector(didReceiveGRPCStreamMessage:)
                 replacement:(IMP)HushRepl_BDChatMessageManager_didReceiveGRPCStreamMessage_ original:(IMP *)&orig_BDChatMessageManager_didReceiveGRPCStreamMessage_]) installed++;
    if ([HushPatch hookClass:@"GJIMDBService" selector:@selector(p_deleteMessageForSession:msgId:msgLocalId:)
                 replacement:(IMP)HushRepl_GJIMDBService_p_deleteMessageForSession_msgId_msgLocalId_ original:(IMP *)&orig_GJIMDBService_p_deleteMessageForSession_msgId_msgLocalId_]) installed++;
    if ([HushPatch hookClass:@"GJIMDBService" selector:@selector(p_deleteTempMessageForSession:msgId:msgLocalId:)
                 replacement:(IMP)HushRepl_GJIMDBService_p_deleteTempMessageForSession_msgId_msgLocalId_ original:(IMP *)&orig_GJIMDBService_p_deleteTempMessageForSession_msgId_msgLocalId_]) installed++;
    if ([HushPatch hookClass:@"GJIMDBService" selector:@selector(p_insertForMessages:)
                 replacement:(IMP)HushRepl_GJIMDBService_p_insertForMessages_ original:(IMP *)&orig_GJIMDBService_p_insertForMessages_]) installed++;
    if ([HushPatch hookClass:@"GJIMDBService" selector:@selector(p_insertForMessages:complete:)
                 replacement:(IMP)HushRepl_GJIMDBService_p_insertForMessages_complete_ original:(IMP *)&orig_GJIMDBService_p_insertForMessages_complete_]) installed++;
    if ([HushPatch hookClass:@"GJIMDBService" selector:@selector(p_messageWithToken:msgId:)
                 replacement:(IMP)HushRepl_GJIMDBService_p_messageWithToken_msgId_ original:(IMP *)&orig_GJIMDBService_p_messageWithToken_msgId_]) installed++;
    if ([HushPatch hookClass:@"GJIMDBService" selector:@selector(p_updateAllMessageFromId:fromAvatar:)
                 replacement:(IMP)HushRepl_GJIMDBService_p_updateAllMessageFromId_fromAvatar_ original:(IMP *)&orig_GJIMDBService_p_updateAllMessageFromId_fromAvatar_]) installed++;
    if ([HushPatch hookClass:@"GJIMDBService" selector:@selector(p_updateMessageReadedFromMaxMessage:)
                 replacement:(IMP)HushRepl_GJIMDBService_p_updateMessageReadedFromMaxMessage_ original:(IMP *)&orig_GJIMDBService_p_updateMessageReadedFromMaxMessage_]) installed++;
    sHushAntiRecallInstalled = YES;
    [HushLogger log:@"[AntiRecall] 安装完成：%lu/%lu 条", (unsigned long)installed, (unsigned long)(sizeof(kHushAntiRecallHooks)/sizeof(kHushAntiRecallHooks[0]))];
}
