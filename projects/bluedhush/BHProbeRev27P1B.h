//
//  BHProbeRev27P1B.h — REV27-P1-B 定点只读补证（build 074R27P1B）
//  只采 §3.1 范围内的量：同刻成组的 p_totalHeight 输入 + bd_statusBar_H + refreshUI 写值 + 6 条待证实调用边。
//  只读：不改返回值、不改调用顺序、不改布局、不写 ivar、不写死 109。
//
#import <UIKit/UIKit.h>
#ifdef __cplusplus
extern "C" {
#endif
void BHProbeRev27P1BInstall(void);
#ifdef __cplusplus
}
#endif