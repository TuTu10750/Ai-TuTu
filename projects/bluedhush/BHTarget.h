#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#ifdef __cplusplus
extern "C" {
#endif

void BHTargetInstall(void);        // 入口/引擎/钩子安装
void BHTargetRefreshEntry(void);   // 页面切换时刷新入口可见性
void BHTargetPanelShow(void);      // 打开「痒了么？」面板
void BHTargetClearTask(void);      // 长按入口：清除任务

#ifdef __cplusplus
}
#endif