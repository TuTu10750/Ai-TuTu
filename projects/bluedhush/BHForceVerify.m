//  BHForceVerify.m — EXP286：头像"本人认证"强行通过（客户端层尝试）
//  ── 机制（objc_meta 实测 7.50.3）──────────────────────────────────────────
//    宿主用腾讯 WB 人脸 SDK：WBFaceVerifyCustomerService startFaceVerifyWithAuthInfo:
//    → 回调 wbfaceVerifyCustomerServiceDidFinishedWithFaceVerifyResult:(WBFaceVerifyResult*)
//    → App 读 result.isSuccess / liveRate / error 判定是否通过 → postVertifyResultInfo 上报服务端。
//    WBFaceVerifyResult: isSuccess(B) liveRate(@NSString) similarity(@) error(@) orderNo/sign(@)
//  本模块：开关开时把 isSuccess→YES、liveRate→@"100"、error→nil，让客户端认为活体通过。
//  ⚠ 服务端若拿 orderNo/sign 再向 WB 复核，则只能骗本地UI；是否真"认证成功"需真机验证。
//  ── 开关 ── BHKeyForceVerify「强认证」（默认关，面板「增强」组）。关=完全透传。

#import <objc/runtime.h>
#import <objc/message.h>
#import <Foundation/Foundation.h>
#import "BHForceVerify.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
static BOOL gInstalled=NO; static int gHit=0;
static BOOL FVOn(void){ return BHSwitchEnabled(BHKeyForceVerify); }

static void bh_hook(const char *cls,const char *sel,IMP imp,IMP *slot){
    Class c=objc_getClass(cls);
    if(!c){BHLog(@"[BHVerify] missing-class %s",cls);return;}
    Method m=class_getInstanceMethod(c,NSSelectorFromString([NSString stringWithUTF8String:sel]));
    if(!m){BHLog(@"[BHVerify] missing %s.%s",cls,sel);return;}
    IMP old=method_setImplementation(m,imp); if(slot)*slot=old;
    BHLog(@"[BHVerify] hook %s.%s ok=1",cls,sel);
}

static BOOL (*o_isSuccess)(id,SEL);
static BOOL f_isSuccess(id s,SEL c){
    if(FVOn()){ if(gHit<12){gHit++;BHLog(@"[BHVerify] WBFaceVerifyResult.isSuccess -> YES");} return YES; }
    return o_isSuccess?o_isSuccess(s,c):NO;
}
static id (*o_liveRate)(id,SEL);
static id f_liveRate(id s,SEL c){
    if(FVOn()) return @"100";
    return o_liveRate?o_liveRate(s,c):nil;
}
static id (*o_error)(id,SEL);
static id f_error(id s,SEL c){
    if(FVOn()) return nil;
    return o_error?o_error(s,c):nil;
}

// 头像"照片认证"有效性：BEFaceVerifyAlgorithmResult.valid
static BOOL (*o_befValid)(id,SEL);
static BOOL f_befValid(id s,SEL c){
    if(FVOn()){ if(gHit<16){gHit++;BHLog(@"[BHVerify] BEFaceVerifyAlgorithmResult.valid -> YES");} return YES; }
    return o_befValid?o_befValid(s,c):NO;
}

// 本地"已认证"标点亮：UserInformation.avatar_audited(i16) / BDActivityDetailUserInfo.avatarAudited(q)
static short (*o_ui_audited)(id,SEL);
static short f_ui_audited(id s,SEL c){ if(FVOn()){ if(gHit<16){gHit++;BHLog(@"[BHVerify] UserInformation.avatar_audited -> 1");} return 1;} return o_ui_audited?o_ui_audited(s,c):0; }
static long long (*o_ac_audited)(id,SEL);
static long long f_ac_audited(id s,SEL c){ if(FVOn()) return 1; return o_ac_audited?o_ac_audited(s,c):0; }

void BHForceVerifyInstall(void){
    if(gInstalled) return; gInstalled=YES;
    bh_hook("WBFaceVerifyResult","isSuccess",(IMP)f_isSuccess,(IMP*)&o_isSuccess);
    bh_hook("WBFaceVerifyResult","liveRate",(IMP)f_liveRate,(IMP*)&o_liveRate);
    bh_hook("WBFaceVerifyResult","error",(IMP)f_error,(IMP*)&o_error);
    bh_hook("BEFaceVerifyAlgorithmResult","valid",(IMP)f_befValid,(IMP*)&o_befValid);
    bh_hook("UserInformation","avatar_audited",(IMP)f_ui_audited,(IMP*)&o_ui_audited);
    bh_hook("BDActivityDetailUserInfo","avatarAudited",(IMP)f_ac_audited,(IMP*)&o_ac_audited);
    BHLog(@"[BHVerify] install done (v3 +avatar_audited) gateOn=%d",FVOn()?1:0);
}
