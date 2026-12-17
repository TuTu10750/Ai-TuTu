#import <Foundation/Foundation.h>

#ifdef __cplusplus
extern "C" {
#endif

void BHVirtualLocationInstall(void);

// 坐标存取（供面板 UI 用）
BOOL BHVLocHasTarget(void);
void BHVLocGetTarget(double *lat, double *lng);
void BHVLocSetTarget(double lat, double lng);
void BHVLocClearTarget(void);
NSString *BHVLocTargetText(void);
void BHVLocPrimeHost(void);

#ifdef __cplusplus
}
#endif
