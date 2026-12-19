#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#ifdef __cplusplus
extern "C" {
#endif

void BHVLocPanelInstall(void);
void BHVirtualLocationInstall(void);     // 安装（初始化）
void BHVLocPanelShow(void);        // 弹出「选择位置」地图面板
void BHTrackPanelShow(void);       // 076ALBUMCITY81：弹出追踪面板（空壳）
void BHTrackResultInstall(void);   // 076ALBUMCITY82：主页单按钮 + 追踪两面板（空壳）
UIView *BHVLocMakeGlass(CGFloat radius, NSString **modeOut); // EXP66: 虚拟面板同款玻璃材质，供痒面板复用
void BHVLocApplyEdgeFringe(UIView *v, CGFloat radius);
UIView *BHVLocMakeWaterView(CGRect frame, CGFloat radius); // EXP67: 虚拟面板水面本体(heightfield)供痒面板复用
void BHVLocWaterRipple(UIView *water, CGPoint pt, int rings);
void BHVLocWaterStop(UIView *water);
void BHVLocSweepOnce(UIView *card); // EXP67: 虚拟面板高光扫 sweepOnce 同款
void BHVLocApplyTextShadow(UILabel *l); // EXP130: bhv_textShadow 同款导出
UIControl *BHVLocMakeGlassSwitch(BOOL on, void (^onChange)(BOOL), void (^onTouchDown)(void)); // EXP130: BHVGlassSwitch 同款导出
void BHVLocBarInstall(void);       // 身边页顶部位置信息条
void BHVLocBarRefresh(void);       // 刷新条上的文字
void BHVLocBarToggle(BOOL on);     // 开/关虚拟定位（带弹窗提示）

BOOL   BHVLocHasTarget(void);
void   BHVLocGetTarget(double *lat, double *lng);
void   BHVLocSetTarget(double lat, double lng);
void   BHVLocClearTarget(void);
NSString *BHVLocTargetText(void);
double BHVLocAltitude(void);
void   BHVLocSetAltitude(double alt);
BOOL   BHVLocAltitudeSim(void);
void   BHVLocSetAltitudeSim(BOOL on);

#ifdef __cplusplus
}
#endif
