//
//  BHFlex.h — FLEX 融合入口（074 REV22）
//
#import <UIKit/UIKit.h>

#ifdef __cplusplus
extern "C" {
#endif

// 面板开关切换时调用：on=YES 建 FLEX 悬浮球；NO 收 FLEX + 停汉化 + 撤球
void BHFlexSetEnabled(BOOL on);

// 启动时按持久化开关恢复（只建球，不 dlopen）
void BHFlexRestoreIfEnabled(void);

// FLEX 当前是否已打开（toggle 语义以实际状态为准）
BOOL BHFlexIsShown(void);

// 收起 FLEX（主入口球在 FLEX 打开时点一下就收起）
void BHFlexHide(void);

// 面板"点空白收起"的同一条路径，由 BHOverlay 注册进来
void BHFlexSetPanelCollapseFunction(void (*fn)(void));

#ifdef __cplusplus
}
#endif
