//
//  BHProbeRev28P4.h — REV28-4 刷新持久性只读探针（build 074R28-4）
//  只采不修：生产链/写值采样 + 操作分段标记 + 宿主侧调用栈 + 10s 心跳（生成/写入/落盘三序号分离）
//
#import <UIKit/UIKit.h>
#ifdef __cplusplus
extern "C" {
#endif
void BHProbeRev28P4Install(void);
#ifdef __cplusplus
}
#endif