//
//  FLEXI18N.h — FLEX 界面汉化（调用侧运行时替换，不改 FLEX 源码）
//  只改系统控件的显示文字；不改 frame/约束/firstResponder，不动 FLEX 对象属性。
//
#import <UIKit/UIKit.h>

#ifdef __cplusplus
extern "C" {
#endif

// 开始汉化：以 explorerWindow 为根全量扫一次，之后每 0.5 秒复扫（主线程）
void FLEXI18NStart(UIWindow *explorerWindow);

// 停止汉化：invalidate 定时器（hide 时调用）
void FLEXI18NStop(void);

#ifdef __cplusplus
}
#endif