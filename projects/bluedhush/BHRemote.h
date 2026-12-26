#import <Foundation/Foundation.h>

#ifdef __cplusplus
extern "C" {
#endif

// EXP289: local/LAN remote control for on-device frame/tree verification.
// Switch: BHSwitch_remote_control (default OFF). Token: NSUserDefaults BHRemoteToken
// (never hard-coded in this repo). Default port: BHRemotePort (18080).
void BHRemoteStart(void);

#ifdef __cplusplus
}
#endif
