//
//  BHProbeP1.h — 074 REV21-P1 探针（只读）
//  只记录、不改值：每个 replacement 先调 orig，原样返回原返回值。
//
#import <UIKit/UIKit.h>

#ifdef __cplusplus
extern "C" {
#endif

// 安装全部探针（Tweak.xm %ctor 里调用一次）
void BHProbeP1Install(void);

// 身边页 sweep 进入点（BHSweepFixNearbyHeader 内唯一调用点）：
//   每次调用记 contentSize/headerH；按 3 秒间隔判定"新一次进入"，打印上一次进入的汇总 + 约束清单 + 切换器
void BHProbeP1OnNearbySweep(UIView *header);

#ifdef __cplusplus
}
#endif
