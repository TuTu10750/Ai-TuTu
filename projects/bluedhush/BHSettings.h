// BHSettings.h — BluedHush 开关存储（对外只有两个函数）
#import <Foundation/Foundation.h>

#ifdef __cplusplus
extern "C" {
#endif

/// 读开关。未登记的 key 一律返回 YES（默认全开，保持 v1 行为）。
BOOL BHSwitchEnabled(NSString *key);

/// 写开关。只接受 BHSwitch_ 前缀的 key。
void BHSetSwitch(NSString *key, BOOL on);

#ifdef __cplusplus
}
#endif
