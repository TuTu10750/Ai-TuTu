// Tweak.x — BluedHush 复刻工程入口
// 原插件用 __init_offsets（28 个初始化函数）由 dyld 加载时依次调用各模块安装块；
// Theos 工程里等价物是 %ctor：进程启动时按顺序调各模块的安装函数。
// 安装 thunk 模式（见深挖报告 §3.2）：已装标志位 → 类存在检查 → HushPatch 注册
// → 写回标志位 → HushLogger 打日志。HushInstall* 内部就是这个模式。

#import <Foundation/Foundation.h>
#import "HushConfig.h"
#import "HushLogger.h"
#import "HushLicense.h"
#import "HushModuleInstall.h"
#import "HushFloatBall.h"

extern void HushInstallAntiRecallSnapshot(void);

// 宿主 bundle id（深挖报告附录）：com.danlan.xiaolan
static NSString * const kHushHostBundleID = @"com.danlan.xiaolan";

%ctor {
    @autoreleasepool {
        NSString *bid = [[NSBundle mainBundle] bundleIdentifier];
        if (![bid isEqualToString:kHushHostBundleID]) {
            return;  // 只在 Blued 宿主进程里装载
        }
        // 配置中心先行：注册 136 项默认值，预热开关缓存
        [HushConfig shared];
        [HushLogger log:@"[Hush] BluedHush 5.19.4 (rebuild) loaded"];

        // 授权状态自检（本地校验，不联网；远程复核由 HushLicense 内部异步做）
        if ([HushLicense isActivated]) {
            [HushLogger log:@"[License] 已激活"];
            [HushLicense startExpiryMonitor];
        } else {
            [HushLogger log:@"[License] 未激活，受限功能保持关闭"];
        }

        // 各模块安装（顺序与原插件 init_offsets 的模块顺序一致，见深挖报告 §3.1）
        HushInstallAntiRecall();
        HushInstallAntiRecallSnapshot();
        // HushInstallGallery();  // 临时禁用，二分定位
        // HushInstallLocation();  // 临时禁用，二分定位
        // HushInstallStalk();  // 临时禁用，二分定位
        // HushInstallSpy();  // 临时禁用，二分定位
        // HushInstallNearby();  // 临时禁用，二分定位
        HushInstallPurify();
        HushInstallUnlock();
        // HushInstallPrivacy();  // 临时禁用，二分定位
        // HushInstallBackup();  // 临时禁用，二分定位
        // HushInstallRisk();  // 临时禁用，二分定位

        // 悬浮球注入（点球开设置面板；位置持久化在 runtime_ball_center）
        [HushLogger log:@"[FloatBall] ctor calling inject"];
        [HushFloatBall inject];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [HushFloatBall inject];
        });
        [[NSNotificationCenter defaultCenter] addObserverForName:UIWindowDidBecomeKeyNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *note) {
            [HushFloatBall inject];
        }];
    }
}
