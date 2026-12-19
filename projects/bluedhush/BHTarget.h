#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#ifdef __cplusplus
extern "C" {
#endif

void BHTargetInstall(void);        // 入口/引擎/钩子安装
void BHTargetRefreshEntry(void);   // 页面切换时刷新入口可见性
void BHTargetPanelShow(void);      // 打开「痒了么？」面板
void BHTargetClearTask(void);      // 长按入口：清除任务
double BHFindTargetDistanceForUID(NSString *uidString);  // 身边列表模型距离（无则 -1）
NSDictionary *BHTargetProbeTemplate(void);
NSDictionary *BHCapturedHTTPHeaders(void);
NSString *BHCapturedHeader(NSString *name);   // 大小写不敏感取头                // 最近一次宿主 /users 请求头（只含头名值，内存）              // 捕获的身边列表请求参数（sort/source/condition/scroll/exclude）
BOOL BHFindTargetHasUser(NSString *uidString);

#ifdef __cplusplus
}
#endif