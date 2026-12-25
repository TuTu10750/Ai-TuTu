//  BHPrivacyReveal.m — EXP285b：破"位置(距离)保密"（客户端显示层，收窄干净版）
//  ── 证据（沙盒缓存实测）──────────────────────────────────────────────
//    「天天都训练」is_hide_distance=1 但 distance=5.98（真实距离服务器照发）；
//    「活力素质中年」is_hide_distance=1 且 distance=99999（哨兵值，恢复不了）。
//    → 距离真实值多数照发，客户端按 is_hide_distance/stealth 标记隐藏显示。强制标记=0 即显示真实。
//  ── 本版只动"距离/位置"相关，绝不碰在线/最后活跃/认证（那些会露出服务器假值 30天前 或 认证标签）──
//    SearchUsersData / BDProfile(i16) / BDActivityDetailUserInfo(q)
//  ── 开关 ── BHKeyRevealPrivacy「破保密」（默认关，面板「增强」组）。关=完全透传。

#import <objc/runtime.h>
#import <objc/message.h>
#import <Foundation/Foundation.h>
#import "BHPrivacyReveal.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
static BOOL gInstalled = NO; static int gHit = 0;
static BOOL BHOn(void){ return BHSwitchEnabled(BHKeyRevealPrivacy); }

static void bh_hook(const char *cls,const char *sel,IMP imp,IMP *slot){
    Class c=objc_getClass(cls);
    if(!c){BHLog(@"[BHPriv] missing-class %s",cls);return;}
    Method m=class_getInstanceMethod(c,NSSelectorFromString([NSString stringWithUTF8String:sel]));
    if(!m){BHLog(@"[BHPriv] missing %s.%s",cls,sel);return;}
    IMP old=method_setImplementation(m,imp); if(slot)*slot=old;
    BHLog(@"[BHPriv] hook %s.%s ok=1",cls,sel);
}

#define IH(SYM,KLS,SELNM) \
    static short (*o_##SYM)(id,SEL); \
    static short f_##SYM(id s,SEL c){ if(BHOn()){ if(gHit<12){gHit++;BHLog(@"[BHPriv] " #KLS "." #SELNM " -> 0");} return 0;} return o_##SYM?o_##SYM(s,c):0; }
#define QH(SYM,KLS,SELNM) \
    static long long (*o_##SYM)(id,SEL); \
    static long long f_##SYM(id s,SEL c){ if(BHOn()){ return 0;} return o_##SYM?o_##SYM(s,c):0; }

// 允许访问关注/粉丝（隐藏粉丝关注 + 强行看列表）→ 强制 1
#define IH1(SYM,KLS,SELNM) \
    static short (*o_##SYM)(id,SEL); \
    static short f_##SYM(id s,SEL c){ if(BHOn()){ return 1;} return o_##SYM?o_##SYM(s,c):0; }
IH1(SU_accessFol, SearchUsersData, is_access_followers)
IH1(PF_accessFol, BDProfile, is_access_followers)

// 仅距离/位置相关
IH(SU_hideDist, SearchUsersData, is_hide_distance)
IH(SU_hideCity, SearchUsersData, is_hide_city_settled)
IH(PF_hideDist, BDProfile, is_hide_distance)
IH(PF_hideCity, BDProfile, is_hide_city_settled)
IH(PF_stealth,  BDProfile, is_stealth_distance)
IH(PF_cStealth, BDProfile, is_custom_stealth_distance)
QH(AC_hideDist, BDActivityDetailUserInfo, isHideDistance)
QH(AC_hideCity, BDActivityDetailUserInfo, isHideCitySettled)
QH(AC_stealth,  BDActivityDetailUserInfo, isStealthDistance)

void BHPrivacyRevealInstall(void){
    if(gInstalled) return; gInstalled=YES;
    bh_hook("SearchUsersData","is_hide_distance",(IMP)f_SU_hideDist,(IMP*)&o_SU_hideDist);
    bh_hook("SearchUsersData","is_access_followers",(IMP)f_SU_accessFol,(IMP*)&o_SU_accessFol);
    bh_hook("BDProfile","is_access_followers",(IMP)f_PF_accessFol,(IMP*)&o_PF_accessFol);
    bh_hook("SearchUsersData","is_hide_city_settled",(IMP)f_SU_hideCity,(IMP*)&o_SU_hideCity);
    bh_hook("BDProfile","is_hide_distance",(IMP)f_PF_hideDist,(IMP*)&o_PF_hideDist);
    bh_hook("BDProfile","is_hide_city_settled",(IMP)f_PF_hideCity,(IMP*)&o_PF_hideCity);
    bh_hook("BDProfile","is_stealth_distance",(IMP)f_PF_stealth,(IMP*)&o_PF_stealth);
    bh_hook("BDProfile","is_custom_stealth_distance",(IMP)f_PF_cStealth,(IMP*)&o_PF_cStealth);
    bh_hook("BDActivityDetailUserInfo","isHideDistance",(IMP)f_AC_hideDist,(IMP*)&o_AC_hideDist);
    bh_hook("BDActivityDetailUserInfo","isHideCitySettled",(IMP)f_AC_hideCity,(IMP*)&o_AC_hideCity);
    bh_hook("BDActivityDetailUserInfo","isStealthDistance",(IMP)f_AC_stealth,(IMP*)&o_AC_stealth);
    BHLog(@"[BHPriv] install done (v2 distance-only) gateOn=%d",BHOn()?1:0);
}
