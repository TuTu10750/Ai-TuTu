//  BHTarget.m — 076ALBUMCITY77「痒了么？」寻找目标 + 自动点赞（探针版）
#import <objc/runtime.h>
#import <objc/message.h>
#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIKit.h>
#import "BHTarget.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import "BHVLocPanel.h"
#import "BHVirtualLocation.h"
extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
extern BOOL BHSwitchEnabled(NSString *key);
extern void BHSetSwitch(NSString *key, BOOL on);
extern void BHVLocBarEnsureVisible(NSString *src);
extern void BHVLocBarShowInWindow(UIWindow *kw,NSString *src);
extern void BHVLocBarAnimateTop(UIViewController *vc,BOOL show,NSString *src);

static NSString *const kLimit=@"BHFindLimit", *const kInterval=@"BHFindInterval";
static NSString *const kSkipVal=@"BHFindSkipVisitedValue", *const kSkipUnit=@"BHFindSkipVisitedUnit";
static NSString *const kSkipManual=@"BHFindSkipManual", *const kSilent=@"BHFindSilent";
static NSString *const kOnlineVal=@"BHFindOnlineValue", *const kOnlineUnit=@"BHFindOnlineUnit";
static NSString *const kLikeOn=@"BHFindLikeEnabled", *const kLikeVal=@"BHFindLikeValue", *const kLikeUnit=@"BHFindLikeUnit";
static NSString *const kSkipList=@"BHFindSkipList", *const kVisitedAuto=@"BHFindVisitedAuto";
static NSString *const kVisitedManual=@"BHFindVisitedManual", *const kLikeTimes=@"BHFindLikeTimes";
static NSString *const kSkipVisitedOn=@"BHFindSkipVisitedOn", *const kSkipShadowOn=@"BHFindSkipShadowOn";
static NSString *const kOnlineOn=@"BHFindOnlineOn";

static double TGUnitSec(NSInteger u){ return u==0?60.0:(u==1?3600.0:86400.0); }
static NSArray *TGSkipUnits(void){ return @[@"分",@"时",@"天"]; }
static NSArray *TGLikeUnits(void){ return @[@"时",@"天"]; }
static id TGD(NSString *k){ id v=[[NSUserDefaults standardUserDefaults] objectForKey:k]; return [v isKindOfClass:[NSDictionary class]]?[v mutableCopy]:[NSMutableDictionary dictionary]; }
static void TGSD(NSString *k,id v){ [[NSUserDefaults standardUserDefaults] setObject:v forKey:k]; [[NSUserDefaults standardUserDefaults] synchronize]; }
static id TGA(NSString *k){ id v=[[NSUserDefaults standardUserDefaults] objectForKey:k]; return [v isKindOfClass:[NSArray class]]?[v mutableCopy]:[NSMutableArray array]; }
static NSInteger TGI(NSString *k,NSInteger d){ id v=[[NSUserDefaults standardUserDefaults] objectForKey:k]; return v?[[NSUserDefaults standardUserDefaults] integerForKey:k]:d; }
static double TGF(NSString *k,double d){ id v=[[NSUserDefaults standardUserDefaults] objectForKey:k]; return v?[[NSUserDefaults standardUserDefaults] doubleForKey:k]:d; }
static BOOL TGB(NSString *k,BOOL d){ id v=[[NSUserDefaults standardUserDefaults] objectForKey:k]; return v?[[NSUserDefaults standardUserDefaults] boolForKey:k]:d; }
static void TGSI(NSString *k,NSInteger v){ [[NSUserDefaults standardUserDefaults] setInteger:v forKey:k]; [[NSUserDefaults standardUserDefaults] synchronize]; }

static UIWindow *TGWindow(void){
    UIWindow *kw=[UIApplication sharedApplication].keyWindow;
    if(kw&&kw.bounds.size.width>=300&&kw.bounds.size.height>=500) return kw;
    UIWindow *best=nil;
    for(UIScene *sc in [UIApplication sharedApplication].connectedScenes){
        if(![sc isKindOfClass:[UIWindowScene class]]) continue;
        for(UIWindow *w in ((UIWindowScene*)sc).windows){
            if(w.isKeyWindow&&w.bounds.size.width>=300&&w.bounds.size.height>=500) return w;
            if(!best&&!w.hidden&&w.bounds.size.width>=300&&w.bounds.size.height>=500&&w.rootViewController) best=w;
        }
    }
    if(best) return best;
    for(UIWindow *w in [UIApplication sharedApplication].windows) if(!w.hidden&&w.bounds.size.width>=300&&w.bounds.size.height>=500&&w.rootViewController) return w;
    return kw;
}
static UIViewController *TGTopVC(void){
    UIWindow *kw=TGWindow();
    UIViewController *vc=kw.rootViewController;
    for(int i=0;i<20&&vc;i++){
        if([vc isKindOfClass:[UITabBarController class]]){ UIViewController *s=((UITabBarController*)vc).selectedViewController; if(s&&s!=vc){vc=s;continue;} }
        if([vc isKindOfClass:[UINavigationController class]]){ UIViewController *t=((UINavigationController*)vc).topViewController; if(t&&t!=vc){vc=t;continue;} }
        if(vc.presentedViewController){vc=vc.presentedViewController;continue;}
        break;
    }
    return vc;
}
static BOOL TGIsNearby(UIViewController *vc){ if(!vc)return NO; NSString *c=NSStringFromClass([vc class]); return [c containsString:@"Nearby"]||[c containsString:@"MakeFriends"]; }
static UIViewController *TGNearbyVC(void){
    UIWindow *kw=TGWindow(); if(!kw)return nil;
    UIViewController *root=kw.rootViewController; UITabBarController *tb=nil;
    if([root isKindOfClass:[UITabBarController class]]) tb=(UITabBarController*)root;
    if(!tb)return nil;
    UIViewController *s=tb.selectedViewController;
    if([s isKindOfClass:[UINavigationController class]]) s=((UINavigationController*)s).topViewController;
    return TGIsNearby(s)?s:nil;
}
static UITableView *TGFindTable(UIView *v,int d){
    if(!v||d>8)return nil; if([v isKindOfClass:[UITableView class]])return (UITableView*)v;
    for(UIView *s in v.subviews){ UITableView *t=TGFindTable(s,d+1); if(t)return t; }
    return nil;
}
static NSString *TGStr(id o,NSArray *keys){ for(NSString *k in keys){@try{id v=[o valueForKey:k]; if([v isKindOfClass:[NSString class]]&&[v length])return v; if([v respondsToSelector:@selector(stringValue)]){NSString *s=[v stringValue]; if(s.length)return s;}}@catch(NSException*e){}} return nil; }
static double TGNum(id o,NSArray *keys,double d){ for(NSString *k in keys){@try{id v=[o valueForKey:k]; if([v respondsToSelector:@selector(doubleValue)])return [v doubleValue];}@catch(NSException*e){}} return d; }
static NSInteger TGInt(id o,NSArray *keys,NSInteger d){ for(NSString *k in keys){@try{id v=[o valueForKey:k]; if([v respondsToSelector:@selector(integerValue)])return [v integerValue];}@catch(NSException*e){}} return d; }

static void TGEntryState(void);
static void TGStep(void);
void TGTap(void);
static BOOL gInstalled=NO; static NSInteger gState=0,gDone=0,gLimit=0,gRow=0; static BOOL gStepBusy=NO,gPending=NO,__attribute__((unused)) gTGPageOpened=NO,gWaitingCand=NO; static NSMutableSet *gRunVisited=nil; static NSMutableSet *gSessionVisited=nil; static __weak id gAdapter=nil; static NSInteger gFillTries=0; static BOOL gMerging=NO; static NSInteger gHitPop=0,gHitDismiss=0,gHitTabSel=0;
static NSInteger gLikeOK=0; static NSInteger gHitList=0,gHitLong=0,gHitNear=0,gHitSetList=0,gHitFeed=0; static UITableView *gTable=nil; static NSInteger gRows=0;
static void TGStep(void); static NSArray *gListArray=nil; static NSMutableArray *gUsers=nil; static NSMutableDictionary *gUserDist=nil; static NSDictionary *gHTTPHeaders=nil; static NSInteger gHitSetUser=0; static id gTplSort=nil; static id gTplSource=nil; static id gTplCondition=nil; static id gTplExclude=nil; static BOOL gTplCaptured=NO;

// ---- entry ----
@interface TGEntry : UIView @property(nonatomic,strong)UILabel *title,*sub; @end
@implementation TGEntry
- (instancetype)initWithFrame:(CGRect)f{ if(self=[super initWithFrame:f]){ self.backgroundColor=[UIColor clearColor];
    _title=[[UILabel alloc] initWithFrame:CGRectMake(0,0,f.size.width,20)]; _title.text=@"痒了么？"; _title.font=[UIFont systemFontOfSize:13 weight:UIFontWeightBold]; _title.textAlignment=NSTextAlignmentCenter; _title.textColor=[UIColor labelColor]; _title.layer.shadowColor=[UIColor whiteColor].CGColor; _title.layer.shadowOpacity=.85; _title.layer.shadowRadius=4; [self addSubview:_title];
    _sub=[[UILabel alloc] initWithFrame:CGRectMake(-40,19,f.size.width+80,12)]; _sub.font=[UIFont systemFontOfSize:9]; _sub.textAlignment=NSTextAlignmentCenter; _sub.textColor=[UIColor secondaryLabelColor]; _sub.text=@""; _sub.lineBreakMode=NSLineBreakByTruncatingTail; [self addSubview:_sub];
    [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tap)]]; UILongPressGestureRecognizer *lp=[[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(lp)]; lp.minimumPressDuration=.55; [self addGestureRecognizer:lp]; } return self; }
- (void)tap{ TGTap(); } - (void)lp{ BHTargetClearTask(); } @end
static TGEntry *gEntry=nil; static NSTimer *gTimer=nil; static UIWindow *gHost=nil;
void TGTap(void){ if(gState==0) BHTargetPanelShow(); else if(gState==1){gState=2; TGEntryState(); BHLog(@"[BHTarget] v48 pause done=%ld",(long)gDone);} else {gState=1; TGEntryState(); BHLog(@"[BHTarget] v48 resume"); TGStep();} }
static void TGEntryState(void){ if(!gEntry)return; if(gState==0){gEntry.title.text=@"痒了么？"; gEntry.sub.text=@"";} else if(gState==1) gEntry.title.text=@"好痒啊！"; else gEntry.title.text=@"好痒啊！(暂停)"; }
void BHTargetClearTask(void){ gState=0; gDone=0; gRow=0; [gSessionVisited removeAllObjects]; gPending=NO; gStepBusy=NO; TGEntryState(); BHLog(@"[BHTarget] v48 cleared"); }
static UIView *TGFindSortBar(UIView *v,int d){
    if(!v||d>10)return nil;
    for(UIView *s in v.subviews){
        if([s isKindOfClass:[UILabel class]]){ NSString *t=((UILabel*)s).text; if([t isEqualToString:@"距离"]||[t isEqualToString:@"在线"]) return s.superview?:s; }
        UIView *r=TGFindSortBar(s,d+1); if(r)return r;
    }
    return nil;
}
static BOOL gTopAnim=NO; // EXP126 transition owns entry alpha/hidden/transform
static void TGRefreshEntryIn(UIWindow *kw,UIViewController *nv,BOOL forceShow){
    if(gTopAnim) return;
    if(!gEntry)return; if(!kw)kw=TGWindow(); if(!kw)return;
    if(gEntry.superview!=kw){[gEntry removeFromSuperview]; gHost=kw; [kw addSubview:gEntry];}
    UIViewController *topVC=TGTopVC();
    // EXP122: entry flickered out on panel open/scroll: topVC becomes the
    // panel (not Nearby) and sort-bar frame moves with scroll. Show whenever
    // nearby tab is selected underneath; position clamped below.
    // EXP125: during push/pop transition nearby is already nav top / nv exists
    // underneath, so the EXP122 underneath-show re-showed entry over homepage.
    // Hide while a transition coordinator is active; viewDidAppear re-shows.
    BOOL inTransition=(nv&&nv.transitionCoordinator!=nil);
    BOOL show=BHSwitchEnabled(BHKeyFindTarget)&&!inTransition&&(forceShow||TGIsNearby(topVC)||(nv&&TGIsNearby(nv)));
    if(inTransition){ static NSUInteger sTransLog=0; if(sTransLog<8){sTransLog++; BHLog(@"[BHTarget] v125 entry hide reason=transition topVC=%@",topVC?NSStringFromClass([topVC class]):@"-");} }
    CGRect sf=CGRectZero; UIView *sort=nv?TGFindSortBar(nv.view,0):nil;
    if(sort){ sf=[sort convertRect:sort.bounds toView:kw]; }
    CGFloat W=kw.bounds.size.width, top=44; if([kw respondsToSelector:@selector(safeAreaInsets)]) top=kw.safeAreaInsets.top+2;
    CGFloat x=W/2-48, y=top+56;
    if(sf.size.height>4 && sf.origin.y>80 && sf.origin.y<180){ x=MIN(MAX(W/2-48,sf.origin.x+8),W-104); y=sf.origin.y+sf.size.height/2-16; }
    y=MIN(MAX(y,top+44),top+84); // EXP122 clamp: never follow sort bar off-screen
    gEntry.frame=CGRectMake(x,y,96,32); gEntry.hidden=!show; gEntry.alpha=show?1:0; if(show)gEntry.transform=CGAffineTransformIdentity; if(show)[kw bringSubviewToFront:gEntry];
    static NSUInteger sLog=0; if(show&&sLog<8){sLog++; BHLog(@"[BHTarget] v64 entry show frame={%.0f,%.0f,96,32} sort={%.0f,%.0f,%.0f,%.0f} force=%d topVC=%@",x,y,sf.origin.x,sf.origin.y,sf.size.width,sf.size.height,forceShow?1:0,topVC?NSStringFromClass([topVC class]):@"-");}
    if(!show&&sLog<14){sLog++; BHLog(@"[BHTarget] v64 entry hide reason=not-nearby-or-off topVC=%@ nearbyVC=%d switch=%d",topVC?NSStringFromClass([topVC class]):@"-",nv?1:0,BHSwitchEnabled(BHKeyFindTarget)?1:0);}
}
void BHTargetRefreshEntry(void){ TGRefreshEntryIn(nil,TGNearbyVC(),NO);
    // EXP122 keep-alive: host layout/panel can cover or hide entry between
    // events; re-assert visibility+z-order twice a second while nearby.
    if(!gTimer){ gTimer=[NSTimer scheduledTimerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *t){
        if(!gEntry) return; UIViewController *nv=TGNearbyVC();
        if(nv && BHSwitchEnabled(BHKeyFindTarget)) TGRefreshEntryIn(nil,nv,NO);
    }]; } }
__attribute__((unused)) static void TGTick(void){ UIViewController *t=TGTopVC(); NSString *cn=t?NSStringFromClass([t class]):@""; if(!([cn containsString:@"Nearby"]||[cn containsString:@"MakeFriends"])){ if(gEntry&&!gEntry.hidden){ gEntry.hidden=YES; } return; } BHTargetRefreshEntry(); }

// ---- skip helpers ----
static BOOL TGSkipHas(NSString *uid){ if(!uid.length)return NO; for(NSDictionary *d in TGA(kSkipList)) if([[d[@"uid"] description] isEqualToString:uid])return YES; return NO; }
static void TGSkipAdd(NSString *uid,NSString *name){ if(!uid.length)return; NSMutableArray *a=TGA(kSkipList); for(NSDictionary *d in a)if([[d[@"uid"] description] isEqualToString:uid])return; [a addObject:@{@"uid":uid,@"name":name?:@""}]; TGSD(kSkipList,a); BHLog(@"[BHTarget] v48 skip add hash=%04lx total=%lu",(unsigned long)(uid.hash&0xffff),(unsigned long)a.count); }
static void TGSkipDel(NSString *uid){ NSMutableArray *a=TGA(kSkipList),*o=[NSMutableArray array]; for(NSDictionary *d in a)if(![[d[@"uid"] description] isEqualToString:uid])[o addObject:d]; TGSD(kSkipList,o); }
static NSInteger TGCountAuto(void){ double w=TGF(kSkipVal,24)*TGUnitSec(TGI(kSkipUnit,1)),now=[[NSDate date] timeIntervalSince1970]; NSInteger n=0; NSDictionary *d=TGD(kVisitedAuto); for(id k in d)if(now-[d[k] doubleValue]<=w)n++; return n; }
static NSInteger TGCountManual(void){ return (NSInteger)[TGD(kVisitedManual) count]; }
static NSInteger TGCountSkip(void){ return (NSInteger)[TGA(kSkipList) count]; }
static NSInteger TGCountLikeCool(void){ double w=TGF(kLikeVal,1)*TGUnitSec(TGI(kLikeUnit,1)==0?1:2),now=[[NSDate date] timeIntervalSince1970]; NSInteger n=0; NSDictionary *d=TGD(kLikeTimes); for(id k in d)if(now-[d[k] doubleValue]<=w)n++; return n; }

// ---- engine ----
typedef struct{ NSInteger uid; double dist; NSInteger online; double last; BOOL shadow; } TGCand;
static id TGUserFromCell(UITableViewCell *c){ for(NSString *k in @[@"user",@"userModel",@"model",@"basic",@"userInfo"]){@try{id v=[c valueForKey:k]; if(v)return v;}@catch(NSException*e){}} return nil; }
__attribute__((unused)) static BOOL TGCandAt(UITableView *tv,NSInteger row,TGCand *o){ if(!tv||row<0)return NO; UITableViewCell *c=nil; @try{c=[tv.dataSource tableView:tv cellForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0]];}@catch(NSException*e){} if(!c)return NO; id u=TGUserFromCell(c); if(!u)return NO; NSInteger uid=TGInt(u,@[@"target_uid",@"uid",@"user_id"],0); if(uid<=0)return NO; o->uid=uid; o->dist=TGNum(u,@[@"distance"],-1); o->online=TGInt(u,@[@"online_state"],0); o->last=TGNum(u,@[@"last_operate"],0); o->shadow=TGInt(u,@[@"is_shadow",@"is_stealth"],0)!=0; return YES; }
__attribute__((unused)) static NSString *TGNameAt(UITableView *tv,NSInteger row){ @try{UITableViewCell *c=[tv.dataSource tableView:tv cellForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0]]; id u=TGUserFromCell(c); NSString *n=TGStr(u,@[@"name",@"nickname"]); if(n.length)return n; UILabel *l=[c valueForKey:@"nameLabel"]; if([l isKindOfClass:[UILabel class]]&&l.text.length)return l.text;}@catch(NSException*e){} return [NSString stringWithFormat:@"USER%ld",(long)row]; }
__attribute__((unused)) static BOOL TGCandFromArray(NSInteger row,TGCand *o){ if(row<0||row>=(NSInteger)gListArray.count)return NO; id u=gListArray[row]; if(!u)return NO; if([u isKindOfClass:[NSDictionary class]]){ NSDictionary *d=u; NSInteger uid=[[d[@"target_uid"] ?: d[@"uid"] ?: d[@"user_id"] description] integerValue]; if(uid<=0)return NO; o->uid=uid; o->dist=[[d[@"distance"] description] doubleValue]; o->online=[[d[@"online_state"] description] integerValue]; o->last=[[d[@"last_operate"] description] doubleValue]; return YES; } NSInteger uid=TGInt(u,@[@"target_uid",@"uid",@"user_id"],0); if(uid<=0)return NO; o->uid=uid; o->dist=TGNum(u,@[@"distance"],-1); o->online=TGInt(u,@[@"online_state"],0); o->last=TGNum(u,@[@"last_operate"],0); o->shadow=TGInt(u,@[@"is_shadow",@"is_stealth"],0)!=0; return YES; }
__attribute__((unused)) static NSString *TGNameFromArray(NSInteger row){ if(row<0||row>=(NSInteger)gListArray.count)return [NSString stringWithFormat:@"USER%ld",(long)row]; id u=gListArray[row]; NSString *n=TGStr(u,@[@"name",@"nickname"]); return n.length?n:[NSString stringWithFormat:@"USER%ld",(long)row]; }
static void TGAddUser(id u){ if(!u)return; if(!gUsers) gUsers=[NSMutableArray array]; if(!gUserDist) gUserDist=[NSMutableDictionary dictionary]; NSInteger uid=TGInt(u,@[@"target_uid",@"uid",@"user_id"],0); if(uid<=0)return; double d0=TGNum(u,@[@"distance"],-1); if(d0>=0) gUserDist[@(uid)]=@(d0); for(id x in gUsers) if(TGInt(x,@[@"target_uid",@"uid",@"user_id"],0)==uid) return; [gUsers addObject:u]; if(gWaitingCand&&gState==1&&!gMerging&&![gRunVisited containsObject:@(uid)]&&![gSessionVisited containsObject:@(uid)]){ gWaitingCand=NO; BHLog(@"[BHTarget] v58 candidate wake users=%lu",(unsigned long)gUsers.count); TGStep(); } }
static NSInteger TGMergeAdapter(void){ if(!gAdapter)return 0; NSInteger before=(NSInteger)gUsers.count; gMerging=YES;
    for(NSString *k in @[@"listArray",@"gridArray"]){ id arr=nil; @try{ arr=[gAdapter valueForKey:k]; }@catch(NSException*e){}
      if([arr isKindOfClass:[NSArray class]]) for(id u in arr) TGAddUser(u); }
    gMerging=NO; NSInteger added=(NSInteger)gUsers.count-before;
    if(added>0) BHLog(@"[BHTarget] v60 adapter merge +%ld users=%lu",(long)added,(unsigned long)gUsers.count);
    if(gWaitingCand&&gState==1&&added>0){ gWaitingCand=NO; TGStep(); } return added; }
static BOOL TGCandFromUsers(NSInteger row,TGCand *o){ if(!gUsers||row<0||row>=(NSInteger)gUsers.count)return NO; id u=gUsers[row]; NSInteger uid=TGInt(u,@[@"target_uid",@"uid",@"user_id"],0); if(uid<=0)return NO; o->uid=uid; o->dist=TGNum(u,@[@"distance"],-1); o->online=TGInt(u,@[@"online_state"],0); o->last=TGNum(u,@[@"last_operate"],0); o->shadow=0; return YES; }
static NSString *TGNameFromUsers(NSInteger row){ if(!gUsers||row<0||row>=(NSInteger)gUsers.count)return [NSString stringWithFormat:@"USER%ld",(long)row]; NSString *n=TGStr(gUsers[row],@[@"name",@"nickname"]); return n.length?n:[NSString stringWithFormat:@"USER%ld",(long)row]; }
static BOOL TGSkip(TGCand *c){ NSString *uid=[NSString stringWithFormat:@"%ld",(long)c->uid]; if(TGSkipHas(uid)){BHLog(@"[BHTarget] v48 skip block %04lx",(unsigned long)(c->uid&0xffff));return YES;}
    NSDictionary *a=TGD(kVisitedAuto); double now=[[NSDate date] timeIntervalSince1970]; double w=TGF(kSkipVal,24)*TGUnitSec(TGI(kSkipUnit,1));
    if(TGB(kSkipVisitedOn,YES)){ double t=[a[uid] doubleValue]; if(t>0&&now-t<=w){BHLog(@"[BHTarget] v48 skip visited %04lx",(unsigned long)(c->uid&0xffff));return YES;} }
    if(TGB(kSkipManual,NO)&&[TGD(kVisitedManual)[uid] doubleValue]>0){BHLog(@"[BHTarget] v48 skip manual %04lx",(unsigned long)(c->uid&0xffff));return YES;}
    if(TGB(kSkipShadowOn,NO)&&c->shadow){BHLog(@"[BHTarget] v48 skip shadow %04lx",(unsigned long)(c->uid&0xffff));return YES;}
    if(TGB(kOnlineOn,NO)){ double ow=TGF(kOnlineVal,30)*TGUnitSec(TGI(kOnlineUnit,0)); if(c->online==0&&c->last>0&&now-c->last>ow){BHLog(@"[BHTarget] v48 skip offline %04lx",(unsigned long)(c->uid&0xffff));return YES;} }
    return NO; }
static void TGRecordVisit(NSInteger uid){ NSMutableDictionary *d=TGD(kVisitedAuto); d[[NSString stringWithFormat:@"%ld",(long)uid]]=@([[NSDate date] timeIntervalSince1970]); TGSD(kVisitedAuto,d); }
__attribute__((unused)) static void TGPop(void){ UIViewController *t=TGTopVC(); if(!t)return; if(t.presentedViewController){[t dismissViewControllerAnimated:NO completion:nil];return;} UINavigationController *n=t.navigationController; if(n&&n.viewControllers.count>1)[n popViewControllerAnimated:NO]; }
void TGEntryProgress(NSString *s); void TGEntryProgress(NSString *s){ if(!gEntry)return; if(gState==0){gEntry.sub.text=@"";return;} gEntry.sub.text=s?:@""; }
static BOOL gLikeToastShown=NO;
static void TGLikeToast(void){ if(gLikeToastShown)return; gLikeToastShown=YES; dispatch_async(dispatch_get_main_queue(),^{ UIWindow *kw=[UIApplication sharedApplication].keyWindow; if(!kw)return; UILabel *l=[[UILabel alloc] initWithFrame:CGRectMake(kw.bounds.size.width/2-90,kw.safeAreaInsets.top+96,180,34)]; l.text=@"自动点赞已生效"; l.textAlignment=NSTextAlignmentCenter; l.font=[UIFont systemFontOfSize:13 weight:UIFontWeightBold]; l.textColor=[UIColor whiteColor]; l.backgroundColor=[[UIColor blackColor] colorWithAlphaComponent:.72]; l.layer.cornerRadius=17; l.clipsToBounds=YES; [kw addSubview:l]; [UIView animateWithDuration:.4 delay:1.6 options:0 animations:^{l.alpha=0;} completion:^(BOOL f){[l removeFromSuperview];}]; }); }
static void TGCollectDynamics(id resp,int depth,NSMutableArray *out){
    if(!resp||depth>6)return;
    if([resp isKindOfClass:[NSArray class]]){ for(id x in resp) TGCollectDynamics(x,depth+1,out); return; }
    if([resp isKindOfClass:[NSDictionary class]]){ for(id k in resp) TGCollectDynamics(resp[k],depth+1,out); return; }
    NSString *fid=TGStr(resp,@[@"feed_id",@"dynamic_id",@"tt_id"]);
    BOOL likeable=[resp respondsToSelector:NSSelectorFromString(@"iliked")]||[resp respondsToSelector:NSSelectorFromString(@"liked")];
    if(fid.length&&likeable){ if(![out containsObject:resp])[out addObject:resp]; return; }
    // v57: DynamicModel wrapper - walk all object properties, not just guessed keys
    Class c=[resp class]; while(c&&c!=[NSObject class]){ unsigned int n=0; objc_property_t *ps=class_copyPropertyList(c,&n);
      for(unsigned int i=0;i<n;i++){ NSString *k=[NSString stringWithUTF8String:property_getName(ps[i])]; id v=nil; @try{ v=[resp valueForKey:k]; }@catch(NSException*e){}
        if(v&&![v isKindOfClass:[NSString class]]&&![v isKindOfClass:[NSNumber class]]&&![v isKindOfClass:[NSDate class]]) TGCollectDynamics(v,depth+1,out); }
      if(ps)free(ps); c=class_getSuperclass(c); }
}
static NSString *TGRespProps(id resp){ if(!resp)return @"-"; NSMutableArray *a=[NSMutableArray array]; unsigned int n=0; objc_property_t *ps=class_copyPropertyList([resp class],&n);
  for(unsigned int i=0;i<n&&a.count<24;i++){ NSString *k=[NSString stringWithUTF8String:property_getName(ps[i])]; id v=nil; @try{ v=[resp valueForKey:k]; }@catch(NSException*e){}
    [a addObject:[NSString stringWithFormat:@"%@:%@%@",k,v?NSStringFromClass([v class]):@"nil",[v respondsToSelector:@selector(count)]?[NSString stringWithFormat:@"(%lu)",(unsigned long)[v count]]:@""]]; }
  if(ps)free(ps); return [a componentsJoinedByString:@","]; }
// Arue spec: multiple dynamics -> topmost latest. List head may be pinned (is_top) older post; pick max feed_timestamp.
static id TGLatestDynamic(id resp,NSInteger *countOut,NSInteger *idxOut){
    NSMutableArray *all=[NSMutableArray array]; TGCollectDynamics(resp,0,all);
    if(countOut)*countOut=(NSInteger)all.count;
    id best=nil; double bestTs=-1; NSInteger bestIdx=-1;
    for(NSInteger i=0;i<(NSInteger)all.count;i++){ id d=all[i]; double ts=TGNum(d,@[@"feed_timestamp",@"timestamp"],0); if(ts>bestTs){bestTs=ts;best=d;bestIdx=i;} }
    if(idxOut)*idxOut=bestIdx;
    return best;
}
static id TGFindFeed(id resp,NSString *fid,int depth){
    if(!resp||depth>6)return nil;
    if([resp isKindOfClass:[NSArray class]]){ for(id x in resp){ id r=TGFindFeed(x,fid,depth+1); if(r)return r; } return nil; }
    NSString *f=TGStr(resp,@[@"feed_id",@"dynamic_id",@"tt_id",@"id"]);
    if(f.length&&[f isEqualToString:fid])return resp;
    for(NSString *k in @[@"data",@"list",@"items",@"result",@"dynamics",@"feeds"]){ id v=nil; @try{ v=[resp valueForKey:k]; }@catch(NSException*e){} id r=TGFindFeed(v,fid,depth+1); if(r)return r; }
    return nil;
}
static NSInteger TGRespCode(id r){ if(!r)return -999; for(NSString *k in @[@"code",@"status",@"errno",@"ret"]){ id v=nil; @try{ v=[r valueForKey:k]; }@catch(NSException*e){} if(v&&([v isKindOfClass:[NSNumber class]]||[v isKindOfClass:[NSString class]]))return [v integerValue]; } return -999; }
static void TGLike(NSInteger uid,NSString *name,NSInteger dynHint){
    if(!TGB(kLikeOn,YES)||uid<=0)return;
    NSMutableDictionary *d=TGD(kLikeTimes); double now=[[NSDate date] timeIntervalSince1970],w=TGF(kLikeVal,1)*TGUnitSec(TGI(kLikeUnit,1)==0?1:2);
    double t=[d[[NSString stringWithFormat:@"%ld",(long)uid]] doubleValue];
    if(t>0&&now-t<=w){ BHLog(@"[BHTarget] v60 like cooldown uid=%04lx",(unsigned long)(uid&0xffff)); TGEntryProgress([NSString stringWithFormat:@"♥ 冷却中不重复点 %@（%ld/%ld）",name?:@"",(long)gDone,(long)gLimit]); return; }
    Class dc=objc_getClass("BDDynamicHttpRequest"); if(!dc){ BHLog(@"[BHTarget] v60 like unconfirmed reason=no-class"); TGEntryProgress(@"♥ 未确认（无点赞类）"); return; }
    id req=[dc respondsToSelector:NSSelectorFromString(@"sharedInstance")]?((id(*)(id,SEL))objc_msgSend)(dc,NSSelectorFromString(@"sharedInstance")):nil; if(!req)req=[[dc alloc] init]; BHLog(@"[BHTarget] v60 like req shared=%d",req?1:0); SEL listSel=NSSelectorFromString(@"getMyDynamicListWithID:pageNumber:success:failure:");
    if(![req respondsToSelector:listSel]){ BHLog(@"[BHTarget] v60 like unconfirmed reason=no-list-sel"); TGEntryProgress(@"♥ 未确认（无动态列表）"); return; }
    BHLog(@"[BHTarget] v60 like list request uid=%04lx dynHint=%ld",(unsigned long)(uid&0xffff),(long)dynHint);
    NSString *uidStr=[NSString stringWithFormat:@"%ld",(long)uid]; NSString *nm=name?:@"";
    NSArray *attempts=@[@[uidStr,@0],@[uidStr,@1],@[ @(uid), @0 ],@[ @(uid), @1 ]];
    __block void (^tryFetch)(NSInteger)=nil;
    void (^handleResp)(id,NSInteger)=^(id resp,NSInteger att){ dispatch_async(dispatch_get_main_queue(),^{
        NSInteger dynCount=0,dynIdx=-1; id dyn=TGLatestDynamic(resp,&dynCount,&dynIdx);
        if(!dyn){ BHLog(@"[BHTarget] v60 like no-dynamic uid=%04lx att=%ld dynHint=%ld respCls=%@ props=%@",(unsigned long)(uid&0xffff),(long)att,(long)dynHint,resp?NSStringFromClass([resp class]):@"-",TGRespProps(resp));
          if(att+1<(NSInteger)attempts.count){ tryFetch(att+1); return; }
          TGEntryProgress([NSString stringWithFormat:@"无动态跳过 %@（%ld/%ld）",nm,(long)gDone,(long)gLimit]); return; }
        NSString *fid=TGStr(dyn,@[@"feed_id",@"dynamic_id",@"tt_id",@"id"]); NSInteger iliked=TGInt(dyn,@[@"iliked",@"is_liked",@"hasLiked"],0);
        unsigned long long tp=(unsigned long long)TGInt(dyn,@[@"type"],0); NSInteger likedBefore=TGInt(dyn,@[@"liked",@"like_count",@"liked_count",@"zan_count",@"praise_count"],-999); double feedTs=TGNum(dyn,@[@"feed_timestamp",@"timestamp"],0); BHLog(@"[BHTarget] v60 like latest uid=%04lx count=%ld idx=%ld is_top=%ld likedBefore=%ld tsAge=%.0f",(unsigned long)(uid&0xffff),(long)dynCount,(long)dynIdx,(long)TGInt(dyn,@[@"is_top",@"from_top"],0),(long)likedBefore,feedTs>0?[[NSDate date] timeIntervalSince1970]-feedTs:-1);
        BHLog(@"[BHTarget] v60 like dynamic uid=%04lx feed=%04lx iliked=%ld type=%llu dynCls=%@ feedCls=%@",(unsigned long)(uid&0xffff),(unsigned long)(fid.hash&0xffff),(long)iliked,tp,NSStringFromClass([dyn class]),fid?NSStringFromClass([fid class]):@"-");
        SEL likeSel=NSSelectorFromString(@"markLikedForDynamicWithID:type:isFromCircle:img_id:success:failure:");
        if(![req respondsToSelector:likeSel]){ BHLog(@"[BHTarget] v60 like unconfirmed reason=no-like-sel"); TGEntryProgress(@"♥ 未确认（无点赞方法）"); return; }
        @try{ ((void(*)(id,SEL,id,unsigned long long,BOOL,id,id,id))objc_msgSend)(req,likeSel,fid,tp,NO,nil,
          ^(id r){ dispatch_async(dispatch_get_main_queue(),^{ NSInteger rc=TGRespCode(r); BHLog(@"[BHTarget] v60 like resp uid=%04lx respCls=%@ code=%ld",(unsigned long)(uid&0xffff),r?NSStringFromClass([r class]):@"-",(long)rc); if(rc!=200&&rc!=0){ BHLog(@"[BHTarget] v60 like unconfirmed reason=resp-code code=%ld",(long)rc); TGEntryProgress([NSString stringWithFormat:@"♥ 未确认（响应码%ld）%@（%ld/%ld）",(long)rc,nm,(long)gDone,(long)gLimit]); return; } @try{ ((void(*)(id,SEL,id,unsigned long long,id,id))objc_msgSend)(req,listSel,attempts[att][0],(unsigned long long)[attempts[att][1] unsignedLongLongValue],^(id resp2){ dispatch_async(dispatch_get_main_queue(),^{ id dyn2=TGFindFeed(resp2,fid,0); NSInteger il2=dyn2?TGInt(dyn2,@[@"iliked",@"is_liked",@"hasLiked"],0):-1; NSInteger likedAfter=dyn2?TGInt(dyn2,@[@"liked",@"like_count",@"liked_count",@"zan_count",@"praise_count"],-999):-999; BHLog(@"[BHTarget] v60 like verify uid=%04lx att=%ld page=%@ found=%d iliked=%ld liked=%ld->%ld",(unsigned long)(uid&0xffff),(long)att,attempts[att][1],dyn2?1:0,(long)il2,(long)likedBefore,(long)likedAfter); if(il2==1&&(iliked==1||iliked==0||(likedBefore>=0&&likedAfter>likedBefore))){ gLikeOK++; NSMutableDictionary *dd=TGD(kLikeTimes); dd[uidStr]=@([[NSDate date] timeIntervalSince1970]); TGSD(kLikeTimes,dd); BHLog(@"[BHTarget] v60 like success uid=%04lx iliked=%ld ok=%ld",(unsigned long)(uid&0xffff),(long)iliked,(long)gLikeOK); TGEntryProgress([NSString stringWithFormat:@"%@ %@（%ld/%ld）",iliked?@"♥ 已赞再点一次":@"♥ 点赞成功",nm,(long)gDone,(long)gLimit]); TGLikeToast(); } else { BHLog(@"[BHTarget] v60 like unconfirmed reason=verify-not-liked iliked=%ld",(long)il2); TGEntryProgress([NSString stringWithFormat:@"♥ 未确认（回查未点上）%@（%ld/%ld）",nm,(long)gDone,(long)gLimit]); } }); },^(id e2){ dispatch_async(dispatch_get_main_queue(),^{ BHLog(@"[BHTarget] v60 like unconfirmed reason=verify-failure"); TGEntryProgress([NSString stringWithFormat:@"♥ 未确认（回查失败）%@（%ld/%ld）",nm,(long)gDone,(long)gLimit]); }); }); }@catch(NSException*e){ BHLog(@"[BHTarget] v60 like unconfirmed reason=verify-exception=%@",e.reason); } }); },
          ^(id e){ dispatch_async(dispatch_get_main_queue(),^{ BHLog(@"[BHTarget] v60 like failure-callback uid=%04lx ilikedBefore=%ld verify-state",(unsigned long)(uid&0xffff),(long)iliked);
            // v60: host failure callback when already liked (log: iliked=1 8/8 failure, iliked=0 8/8 success; homepage still liked). Re-fetch same attempt/page and judge by server state, not callback.
            @try{ ((void(*)(id,SEL,id,unsigned long long,id,id))objc_msgSend)(req,listSel,attempts[att][0],(unsigned long long)[attempts[att][1] unsignedLongLongValue],^(id resp2){ dispatch_async(dispatch_get_main_queue(),^{ id dyn2=TGFindFeed(resp2,fid,0); NSInteger il2=dyn2?TGInt(dyn2,@[@"iliked",@"is_liked",@"hasLiked"],0):-1; BHLog(@"[BHTarget] v60 like failure-verify uid=%04lx att=%ld page=%@ found=%d iliked=%ld",(unsigned long)(uid&0xffff),(long)att,attempts[att][1],dyn2?1:0,(long)il2);
              if(il2==1){ gLikeOK++; NSMutableDictionary *dd=TGD(kLikeTimes); dd[uidStr]=@([[NSDate date] timeIntervalSince1970]); TGSD(kLikeTimes,dd); BHLog(@"[BHTarget] v60 like success uid=%04lx iliked=%ld via=failure-verify ok=%ld",(unsigned long)(uid&0xffff),(long)iliked,(long)gLikeOK); TGEntryProgress([NSString stringWithFormat:@"%@ %@（%ld/%ld）",iliked?@"♥ 已赞再点一次":@"♥ 点赞成功",nm,(long)gDone,(long)gLimit]); TGLikeToast(); }
              else { BHLog(@"[BHTarget] v60 like failure uid=%04lx iliked=%ld",(unsigned long)(uid&0xffff),(long)il2); TGEntryProgress([NSString stringWithFormat:@"♥ 点赞失败 %@（%ld/%ld）",nm,(long)gDone,(long)gLimit]); } }); },^(id e2){ dispatch_async(dispatch_get_main_queue(),^{ BHLog(@"[BHTarget] v60 like unconfirmed reason=failure-verify-failure uid=%04lx",(unsigned long)(uid&0xffff)); TGEntryProgress([NSString stringWithFormat:@"♥ 未确认（回查失败）%@（%ld/%ld）",nm,(long)gDone,(long)gLimit]); }); }); }@catch(NSException*e){ BHLog(@"[BHTarget] v60 like unconfirmed reason=failure-verify-exception=%@",e.reason); TGEntryProgress(@"♥ 未确认（回查异常）"); }
          }); });
        }@catch(NSException*e){ BHLog(@"[BHTarget] v60 like exception=%@",e.reason); TGEntryProgress(@"♥ 未确认（点赞异常）"); }
      }); };
    __weak __block void (^weakFetch)(NSInteger)=nil; tryFetch=^(NSInteger att){ NSArray *a=attempts[att]; BHLog(@"[BHTarget] v60 like fetch uid=%04lx att=%ld idCls=%@ page=%@",(unsigned long)(uid&0xffff),(long)att,NSStringFromClass([a[0] class]),a[1]);
      @try{ ((void(*)(id,SEL,id,unsigned long long,id,id))objc_msgSend)(req,listSel,a[0],(unsigned long long)[a[1] unsignedLongLongValue],
        ^(id resp){ handleResp(resp,att); },
        ^(id e){ dispatch_async(dispatch_get_main_queue(),^{ BHLog(@"[BHTarget] v60 like list failure uid=%04lx att=%ld",(unsigned long)(uid&0xffff),(long)att);
          if(att+1<(NSInteger)attempts.count){ weakFetch(att+1); return; }
          TGEntryProgress([NSString stringWithFormat:@"♥ 未确认（动态列表失败）%@（%ld/%ld）",nm,(long)gDone,(long)gLimit]); }); });
      }@catch(NSException*e){ BHLog(@"[BHTarget] v60 like list exception=%@ att=%ld",e.reason,(long)att);
        if(att+1<(NSInteger)attempts.count) weakFetch(att+1); else TGEntryProgress(@"♥ 未确认（动态列表异常）"); } };
    weakFetch=tryFetch; tryFetch(0);
}
static void TGFooter(void){ if(!gTable||!gTable.window){ UIViewController *nv=TGNearbyVC(); if(nv) gTable=TGFindTable(nv.view,0); }
  if(!gTable){ BHLog(@"[BHTarget] v60 footer no-table users=%lu",(unsigned long)gUsers.count); return; }
  @try{ NSInteger rows=[gTable numberOfRowsInSection:0]; if(rows>0)[gTable scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:rows-1 inSection:0] atScrollPosition:UITableViewScrollPositionBottom animated:NO];
    id f=[gTable valueForKey:@"mj_footer"]; if(f&&[f respondsToSelector:@selector(beginRefreshing)]){((void(*)(id,SEL))objc_msgSend)(f,NSSelectorFromString(@"beginRefreshing"));}
    BHLog(@"[BHTarget] v60 footer fill rows=%ld users=%lu",(long)rows,(unsigned long)gUsers.count); }@catch(NSException*e){BHLog(@"[BHTarget] v60 footer exception=%@",e.reason);} }
static void TGStep(void){
    if(gState!=1||gStepBusy)return; gStepBusy=YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.5*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        gStepBusy=NO; if(gState!=1)return;
        if(gLimit>0&&gDone>=gLimit){gState=0;TGEntryState();TGEntryProgress([NSString stringWithFormat:@"已到上限 %ld",(long)gDone]);BHLog(@"[BHTarget] v48 stop limit");return;}
        TGMergeAdapter();
        if(gUsers.count==0&&(!gTable||!gTable.window)){ UIViewController *nv=TGNearbyVC(); gTable=TGFindTable(nv.view,0); gRows=gTable?[gTable numberOfRowsInSection:0]:0; if(gRows==0){BHLog(@"[BHTarget] v48 capture missing table=0 list=0 tpl=%d",gTplCaptured?1:0); gState=2;TGEntryState();TGEntryProgress(gTplCaptured?@"模板已捕获，列表为空":@"等待身边列表捕获");return;} }
        // v58: scan-select first candidate not visited this run/session (row cursor caused repeats after pool growth/reorder)
        TGCand c; BOOL ok=NO; NSString *name=nil; NSInteger dynHint=-1;
        for(NSInteger i=0;i<(NSInteger)gUsers.count&&!ok;i++){ TGCand t; if(!TGCandFromUsers(i,&t))continue;
            if([gRunVisited containsObject:@(t.uid)]||[gSessionVisited containsObject:@(t.uid)])continue;
            [gRunVisited addObject:@(t.uid)]; [gSessionVisited addObject:@(t.uid)];
            if(TGSkip(&t))continue;
            c=t; ok=YES; name=TGNameFromUsers(i);
            dynHint=TGInt(gUsers[i],@[@"dynamic_count",@"dynamics_count",@"feed_count",@"ticktock_count",@"dynamic_num",@"feed_num"],-1); }
        if(!ok){ if(gPending){TGEntryProgress([NSString stringWithFormat:@"无新人-自动翻页中（%ld/%ld）",(long)gDone,(long)gLimit]);return;} gPending=YES; NSInteger before=(NSInteger)gUsers.count; TGEntryProgress([NSString stringWithFormat:@"无新人-自动翻页（%ld/%ld）",(long)gDone,(long)gLimit]); BHLog(@"[BHTarget] v60 pagefill start users=%ld done=%ld",(long)before,(long)gDone); TGFooter();
          dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(2.5*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ gPending=NO; if(gState!=1)return;
            TGMergeAdapter(); BOOL fresh=NO; for(id u in gUsers){ NSInteger uu=TGInt(u,@[@"target_uid",@"uid",@"user_id"],0); if(uu>0&&![gRunVisited containsObject:@(uu)]&&![gSessionVisited containsObject:@(uu)]){fresh=YES;break;} }
            gFillTries++; BHLog(@"[BHTarget] v60 pagefill users=%ld->%lu fresh=%d tries=%ld",(long)before,(unsigned long)gUsers.count,fresh?1:0,(long)gFillTries);
            if(fresh){ gFillTries=0; TGEntryProgress([NSString stringWithFormat:@"自动翻页补到新人（%ld/%ld）",(long)gDone,(long)gLimit]); TGStep(); }
            else if(gFillTries<8){ TGEntryProgress([NSString stringWithFormat:@"无新人-自动翻页 第%ld次（%ld/%ld）",(long)gFillTries,(long)gDone,(long)gLimit]); TGStep(); }
            else { gWaitingCand=YES; TGEntryProgress([NSString stringWithFormat:@"无新人-等待新候选（%ld/%ld）",(long)gDone,(long)gLimit]); BHLog(@"[BHTarget] v60 pagefill waiting tries=%ld",(long)gFillTries); } }); return; }
        gFillTries=0;
        Class ucls=objc_getClass("UserHTTPRequest"); id req=ucls?((id(*)(id,SEL))objc_msgSend)(ucls,NSSelectorFromString(@"sharedInstance")):nil; SEL usel=NSSelectorFromString(@"getUserInformationWithUID:success:failure:");
        if(req&&[req respondsToSelector:usel]){
            TGRecordVisit(c.uid); BHLog(@"[BHTarget] v60 visit request uid=%04lx recorded-cooldown",(unsigned long)(c.uid&0xffff));
            NSString *nm=name; NSInteger uid=c.uid; NSInteger dh=dynHint; NSString *dst=(c.dist>=0?[NSString stringWithFormat:@"%.2f",c.dist]:@"?");
            @try{((void(*)(id,SEL,id,id,id))objc_msgSend)(req,usel,[NSString stringWithFormat:@"%ld",(long)uid],^(id resp){ dispatch_async(dispatch_get_main_queue(),^{ gDone++; TGRecordVisit(uid); TGEntryProgress([NSString stringWithFormat:@"访问 %@ 成功-%@ km（%ld/%ld）",nm,dst,(long)gDone,(long)gLimit]); BHLog(@"[BHTarget] v48 visit success done=%ld",(long)gDone); TGLike(uid,nm,dh); }); },^(id err){ dispatch_async(dispatch_get_main_queue(),^{ TGEntryProgress([NSString stringWithFormat:@"访问 %@ 失败（%ld/%ld）",nm,(long)gDone,(long)gLimit]); BHLog(@"[BHTarget] v48 visit failure", nil); }); });}@catch(NSException*e){BHLog(@"[BHTarget] v48 visit exception=%@",e.reason);}
        } else { BHLog(@"[BHTarget] v48 visit unavailable uid=%04lx",(unsigned long)(c.uid&0xffff)); }
        NSString *dist=c.dist>=0?[NSString stringWithFormat:@"%.2f",c.dist]:@"?";
        BHLog(@"[BHTarget] v48 visit %04lx name=%@ dist=%@ done=%ld/%ld dynHint=%ld",(unsigned long)(c.uid&0xffff),name,dist,(long)gDone,(long)gLimit,(long)dynHint);
        NSInteger iv=TGI(kInterval,1500); if(iv<500)iv=500;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(iv/1000.0*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ BHLog(@"[BHTarget] v48 no auto-pop silent visit"); TGStep(); });
    });
}

#pragma mark - panel
@interface TGCell : UIView
@property(nonatomic,strong) UILabel *title,*sub,*pill; @property(nonatomic,strong) UIView *dot; @property(nonatomic,strong) UITextField *field; @property(nonatomic,strong) UIButton *unit;
@property(nonatomic,assign) BOOL on,isToggle; @property(nonatomic,assign) int kind; @property(nonatomic,copy) void(^onUnit)(void); @property(nonatomic,copy) void(^onToggle)(BOOL);
@end

// EXP67: 效果全跟虚拟定位面板一样——水面本体 BHVWaterView(heightfield+ripple rings) + sweepOnce 高光扫，
// 只留痒面板文字排版。点击 rings=3、开关/开始 rings=4（同虚拟面板 cardTapped/splashOnSwitch/confirm）。
static UIView *gTGWater=nil;
static void TGKoiUpdate(void);
static void TGRippleAt(UIView *host, CGPoint pt){
    if(!host||!gTGWater) return;
    BHVLocWaterRipple(gTGWater, pt, 3);
    BHLog(@"[BHTarget] v67 water ripple rings=3 at={%.0f,%.0f} sameAsVLoc=1 reduceMotion=%d gated=0",pt.x,pt.y,UIAccessibilityIsReduceMotionEnabled()?1:0);
}
static void TGSplashAt(UIView *host, CGPoint pt){
    if(!host||!gTGWater) return;
    BHVLocWaterRipple(gTGWater, pt, 4);
    UIImpactFeedbackGenerator *g=[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight]; [g impactOccurred];
    BHLog(@"[BHTarget] v67 water splash rings=4 at={%.0f,%.0f} sameAsVLoc=1 gated=0",pt.x,pt.y);
}
@implementation TGCell
- (instancetype)initWithFrame:(CGRect)f{ if(self=[super initWithFrame:f]){ self.layer.cornerRadius=14; self.layer.cornerCurve=kCACornerCurveContinuous; self.layer.borderWidth=1; self.clipsToBounds=YES;
    // EXP69 两列小卡居中:圆点左上 开/关牌右下 内容居中 文字改小
    _dot=[[UIView alloc] initWithFrame:CGRectMake(6,6,7,7)]; _dot.layer.cornerRadius=3.5; [self addSubview:_dot];
    _title=[[UILabel alloc] initWithFrame:CGRectMake(4,6,f.size.width-8,15)]; _title.font=[UIFont systemFontOfSize:11 weight:UIFontWeightMedium]; _title.textAlignment=NSTextAlignmentCenter; [self addSubview:_title];
    _sub=[[UILabel alloc] initWithFrame:CGRectMake(4,24,f.size.width-8,13)]; _sub.font=[UIFont systemFontOfSize:8.5]; _sub.textAlignment=NSTextAlignmentCenter; [self addSubview:_sub];
    _field=[[UITextField alloc] initWithFrame:CGRectMake((f.size.width-70)/2,22,70,18)]; _field.font=[UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium]; _field.borderStyle=UITextBorderStyleNone; _field.backgroundColor=[UIColor clearColor]; _field.keyboardType=UIKeyboardTypeNumberPad; _field.textAlignment=NSTextAlignmentCenter; _field.hidden=YES; [self addSubview:_field];
    _unit=[UIButton buttonWithType:UIButtonTypeSystem]; _unit.frame=CGRectMake(0,0,22,18); _unit.titleLabel.font=[UIFont systemFontOfSize:10 weight:UIFontWeightRegular]; _unit.hidden=YES; [_unit addTarget:self action:@selector(unitTap) forControlEvents:UIControlEventTouchUpInside]; [self addSubview:_unit];
    _pill=[[UILabel alloc] initWithFrame:CGRectMake(f.size.width-29,f.size.height-16,24,12)]; _pill.font=[UIFont systemFontOfSize:8 weight:UIFontWeightBold]; _pill.textAlignment=NSTextAlignmentCenter; _pill.layer.cornerRadius=6; _pill.clipsToBounds=YES; [self addSubview:_pill];
    [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tap:)]]; [self style]; } return self; }
- (void)layoutKind{ CGFloat W=self.bounds.size.width;
  if(self.kind==2){ // 标题+值+单位一行居中,副文案第二行
    self.title.frame=CGRectMake(8,6,52,15); self.title.textAlignment=NSTextAlignmentRight;
    self.field.frame=CGRectMake(62,5,30,18); self.unit.frame=CGRectMake(92,5,20,18);
    self.sub.frame=CGRectMake(4,24,W-8,13); }
  else if(self.kind==3){ // 自动点赞宽卡一行居中
    self.title.frame=CGRectMake(52,12,52,16); self.title.textAlignment=NSTextAlignmentRight;
    self.field.frame=CGRectMake(106,11,26,18); self.unit.frame=CGRectMake(132,11,20,18);
    self.sub.frame=CGRectMake(154,13,86,14); self.sub.textAlignment=NSTextAlignmentLeft; }
}
- (void)style{ UIColor *b=[UIColor colorWithRed:.04 green:.24 blue:.6 alpha:1];
 if(self.on){self.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.30]; self.layer.borderColor=[[UIColor colorWithWhite:1 alpha:.9] CGColor]; self.layer.borderWidth=1;
  self.dot.backgroundColor=[UIColor colorWithRed:.1 green:.75 blue:.35 alpha:1]; self.dot.layer.borderWidth=0;
  self.pill.text=@"开"; self.pill.backgroundColor=b; self.pill.textColor=[UIColor whiteColor];
  self.title.textColor=b; self.sub.textColor=[b colorWithAlphaComponent:.65]; self.field.textColor=b; [self.unit setTitleColor:b forState:UIControlStateNormal];}
 else {self.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.12]; self.layer.borderColor=[[UIColor colorWithWhite:1 alpha:.45] CGColor]; self.layer.borderWidth=.7;
  self.dot.backgroundColor=[UIColor clearColor]; self.dot.layer.borderWidth=1.2; self.dot.layer.borderColor=[[UIColor colorWithWhite:.55 alpha:1] CGColor];
  self.pill.text=@"关"; self.pill.backgroundColor=[UIColor colorWithWhite:.55 alpha:.35]; self.pill.textColor=[UIColor colorWithWhite:.3 alpha:1];
  self.title.textColor=[UIColor colorWithWhite:.42 alpha:1]; self.sub.textColor=[UIColor colorWithWhite:.5 alpha:1]; self.field.textColor=[UIColor colorWithWhite:.42 alpha:1]; [self.unit setTitleColor:[UIColor colorWithWhite:.42 alpha:1] forState:UIControlStateNormal];}
 self.pill.hidden=!self.isToggle; }
- (void)tap:(UITapGestureRecognizer*)g{ CGPoint pt=[g locationInView:self]; UIView *panel=self.superview; CGPoint pp=[g locationInView:panel]; if(self.isToggle) TGSplashAt(panel,pp); else TGRippleAt(panel,pp);
 if((!self.field.hidden&&CGRectContainsPoint(CGRectInset(self.field.frame,-6,-6),pt))||(!self.unit.hidden&&CGRectContainsPoint(CGRectInset(self.unit.frame,-6,-6),pt))){ BHLog(@"[BHTarget] v65 card tap on field/unit ripple only, toggle ignored"); return; }
 if(self.isToggle){ self.on=!self.on; [self style]; if(self.onToggle)self.onToggle(self.on); TGKoiUpdate(); BHLog(@"[BHTarget] v69 card toggle on=%d koiSync=1",self.on?1:0); } }
- (void)unitTap{ if(self.onUnit)self.onUnit(); }
- (void)touchesBegan:(NSSet*)t withEvent:(UIEvent*)e{ [super touchesBegan:t withEvent:e]; [UIView animateWithDuration:0.08 animations:^{ self.transform=CGAffineTransformMakeScale(0.94,0.94); self.alpha=0.86; }]; BHLog(@"[BHTarget] v67 press down sameAsVLoc=1"); }
- (void)touchesEnded:(NSSet*)t withEvent:(UIEvent*)e{ [super touchesEnded:t withEvent:e]; [UIView animateWithDuration:0.20 delay:0 usingSpringWithDamping:0.6 initialSpringVelocity:0.5 options:UIViewAnimationOptionCurveEaseOut|UIViewAnimationOptionBeginFromCurrentState animations:^{ self.transform=CGAffineTransformIdentity; self.alpha=1; } completion:nil]; }
- (void)touchesCancelled:(NSSet*)t withEvent:(UIEvent*)e{ [super touchesCancelled:t withEvent:e]; [UIView animateWithDuration:0.20 delay:0 usingSpringWithDamping:0.6 initialSpringVelocity:0.5 options:UIViewAnimationOptionCurveEaseOut|UIViewAnimationOptionBeginFromCurrentState animations:^{ self.transform=CGAffineTransformIdentity; self.alpha=1; } completion:nil]; }
- (void)addSweepVisible{ CAGradientLayer *g=[CAGradientLayer layer]; g.frame=CGRectMake(0,0,self.bounds.size.width,self.bounds.size.height); g.colors=@[(id)[UIColor colorWithWhite:1 alpha:0].CGColor,(id)[UIColor colorWithWhite:1 alpha:.55].CGColor,(id)[UIColor colorWithWhite:1 alpha:0].CGColor]; g.startPoint=CGPointMake(0,0); g.endPoint=CGPointMake(1,1); [self.layer addSublayer:g]; CABasicAnimation *a=[CABasicAnimation animationWithKeyPath:@"position.x"]; a.fromValue=@(-self.bounds.size.width); a.toValue=@(self.bounds.size.width*2); a.duration=.45; [g addAnimation:a forKey:@"sweep"]; dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(.5*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ [g removeFromSuperlayer]; }); }
@end

static UIView *gOverlay=nil,*gPanel=nil; static TGCell *gCell[8],*gLike=nil; static UILabel *gSubVisited,*gSubManual,*gSubSkip,*gSubLike=nil;

// EXP69 水墨锦鲤定版(v12):1号红白+2号墨色拉直混合随机小小只,开一功能多一条最多7
// 整身柔软灵动:脊柱波贯穿头身尾,摆幅/左右/偏向/波数/尾向/速度全随机(OU噪声),无阴影
static NSString *TGKoiB64_1(void){ return 
@"iVBORw0KGgoAAAANSUhEUgAAAPAAAADFCAYAAABq4n+MAACdXElEQVR42uz9d5hk13Ufiq4dTj6nclVX5zA9eTCYwQAgAgNAUiTF"
@"oERRlvxkvWvpWrJ9dZ2kd3X9vu9SIzlHWffJSZala1vBIimJGcwAGECEGWBy6pnOobor18lh7/3+mBlw2KjUQyra/X2NQXdXnTpn"
@"773Sb631Wwj+B/kSQuB7fwQAdOffe792/w7d8/q9fN39LN7jusN8oS73JYa4R7TrvdDlvcPcD979GgRIiMGP0e3+xIDX3e/6dHtO"
@"tOuZh72WGOJ3GCHE/iyda/w/iPCiLhuPBhyM3UKDuqxdv/W7+z7c43DAgN+JHvcl7lzzDfeEEBL33LPYdYhRn2v3uv973r+pLi0v"
@"KQhjMcT7hlFK965jv/0YVuDu/Xx+H0pg97nopiS5EALtOk//U4D/BC3vvQvP+2jzbgdf9Djg3Q4C3yUA3RQIHtKyiHsOJepy/dff"
@"c/dZEUIcIcSHEORvWxeEkLgroHfe//o9XL7cTGLHGb/y4hfydxTFsMKxWxDwHq0lGnB2RY/1uF9Ljoaxzn9WhBj9BRde1GWThhHO"
@"XhvMe6zfXavIhzzQYsAeiAEWs999owHCgHrcJ4blZQlUlVRgG8plGgMcZbddRgRCcHT27FnNpP5DCSVXjh17otHnEKMBlhn1cOnR"
@"gOftJvioy3OLe4ScD+HGdwstBoUbCADEkMrsfwrwH4PwDnvYoM+Goj4xdbfYFLocENzlM8WQAjlwT9fW1pTJyUkGAPE9bva966RU"
@"lq+NIgKWqhAPQEW209IhQYhhTgRPfBx6lenjb20CCFi6dKmciPaD1Bx7fmZmJrzP2BYNUEqoj5LbLXC9rsWHXLt++z9Iwf+pCzH6"
@"Cyq8uEvs2k9AugFFg4RpGA096P33HrRBFkbsUZkAAIjl5WUlk8moSZKwJEm4ZNuEqip1wrZBFJZmIbYAAJRMeqVQmKoDAAMAtLDw"
@"DFaUCR3HpCBYMhoR0YhjZeXQoUP+0pWzpyLhS4eOvfXrQnA0xHoM8goGuc+oj/JFuywuG7AX/Tyq+43B0a6Q438K8HcovL2EFg8Q"
@"UtTldcNYjV7WYVhQp5/y6CcQQ1mI2/+7rKytuXoUJTSrGoobuGkeJbKWz2+WSjNVhBC747W8fk2EkBBCkFarZSWN7f0+4rqk6auq"
@"mm421hfeIiFyderYqZtCCNIHH4Ae6zloTcSQ3lMvhH53uID6CDDqoyT2JNR/0tYY/QUU3n7u0LCxLvSIp0QXgdn9ezSE5ewX3+3F"
@"ivd6Dd5l2cVu9xmh23/inPdDXqU71+EANb221T4Y+YlKJb2SsBZ1mu1HdZL6ysTx4xu7QoFBXspeUkv94nboo4j7eTSoh0eGhsAf"
@"BoHC/E9SiP+HSCPBG1MF/YSWdzkEaBcKDLu0uOgBpAxSGN2Ev1vcjnooGzSkp/A6LnD3+8Mf/jDmnJM+17j33ihAIVAxWlN0OQ79"
@"5pjT8UsYk52Au4+vXbtwDAB0AOBw+jQAALnzfrTrMKM9Yg/dBA8P4Vp3ywCILn/rl4q6X2uM/yQR6r8QFni36wf3X5CBBsTOuy3K"
@"/YBNGN6YEuqXxhoWTLkfF76XK4q7CA4FAFRZuV4WMs23t3ZGA7dTxgRJhBBMMF2dLBZeNmaObt95v3T7uwYAhehObMowxuKO1d+L"
@"0uV9nhXg/gptxB48nkFeV9fr/0nExX9RBbiXSzbIpb4rXHiASzZImIdFZlGfQyJ6ADX3g+ruRXh3fx65q2QWFhbI/igSzZw+6sfx"
@"VLO2Pu82WtMAJEEEcOS7eio/8uLk9L5zGSXdhGw2ajab8t0Pijc3WalaDfDb3570EOJeeyIGgHZ7UaDDKvBBmQgYsB933Wn+PwW4"
@"v+AOApNgCIG9F7ziQ7ivYogYCQ0AncR97tGwiDfuEQ70e5/o4hlId6zn7dc+95yAp56C7e3VKRJ7U816Pe85TimJozSPIxkoSRRN"
@"3xwbm7pkprMNN4lC22au67peWZZVpqKSV1+vzZ58unWP4h1GWPpZ4u9EKKELgNnvc9CA9+/eA/jjLL9Ef86Ft5uQ9ssLDgKC+h3w"
@"YRHifhaul9AMY226IarDHNzdLl+3A9nPjccAIAOsQa3m0jC0ZMsCQCiFwnq90PYqswCAYt/LxH6ci2PfAISkhPNEoupWdmxyVZE1"
@"mzEWYyVukkALI+hMt9tOeOzkmy/0cKnRkAKCBvx9L4I+jED3ui/eZ+3JHXf6j0WI8V8A4e1VuA9DWjsM3euHRQ9XFu1REYo+wIno"
@"chBED3ea7xEZ7fY53Z6tH9Bz9/cJwGRcKBxKVFWNbRsgarUUMM0OErTu2U5ZVsxOOp3aFoCUOIlVCROJKpLS2d7a125VxtIpKzKl"
@"tBJwZzxxPDXx7TedffYP3sX5hzH+9vpq1GOdeA8lKqB//fP9glHDhiz9zsfrwi2EoH8c4Bb6CyDAwzybGMLVxr1coB5uZj8NPMhV"
@"RUO+D/qEAv1i4345UBgQWuAe8fC9riw+XzkvTUgTJJ/PRy99+VPvCfzOExNT088Kzswo4SlF1Zq6qnkCS27g2ilJ0ezUyMh6GCKv"
@"tb6Yjbifc1u1JxiHpeKs+an9+783GtLd7QdQ3q+1vV+ZEX2whN3vIXd+z76baSb851h4e7mq/QCs3QuPe7ibeNdm9It/hokz8Xdg"
@"FcQAyyr6WKZBMXu3bhze+zM+CmtraxIA4BOjJ1xCCIZ6XX7TOz7wRYHRjdWVpUdrrc5WJlf64tj4wbMCqTbnnOiZYtVz7WxrY2U2"
@"leLq+MG55rGHn74wNf/gpwPPftvaje3vw5h0u69ee727g2mQ8A5KH+7VmIke99grHQd3cAQB3+U0E/pzKLz9YptuzQX9QKBuCCzs"
@"ukY/dHiYwhA+4F6HcYvvt192rx5Kr9fQb63nMt7crOOxsVP+2bNnaVqXHvBaVTj++DsuXjn/4kPV9aX3dDpNuTw9/3uPPPEWe2dz"
@"azIMGSGCszh00qlcdi3BSiALxkCZalx86Q+fCuz6B/KliX/50Nved0Xczk1Dn3WDPa7nXsAu6PN53cped+MHfAgP8O73d8USoz/H"
@"wosGbDTu416KLu5iLw+F97DoqM/fdlv4Qe1yvWqivxMBvt/z0A24EwBAFxYW8P79+6O7r0UI8esXXp67cuHln8yPTH796ENvvhx0"
@"qkZ9a+OB2s7qScXQbx489sTlMHSpJKm+oIRxu55HslLlNM3SstzebG7h1ctnf5YQsvm29//4f4Q7TRe7vJu9rkO3MIB/B0qvlzLG"
@"PXCMoT7nuyHA+M+R8KIh0cdhCtWHaVsb5B7zLm5UPyuA+twD/y6ALverkNEAb+Tu/yd3hPf1EEOILePAA4+sYCp/2mtW39XcuPFA"
@"6HsjMzOTl6cOHfsMS3hme+PGNKVExACgIvAUM1eN/CirJ0nEIEqPjo4k6Xzpj5xO4+T5F545fE+seC9xQS/hQgOAq26VczCEOw09"
@"vDTUAwQUe9iD159DCPEdu9P4z4nwwh6Q5UH51m7x76B4qNt18BACJOCNpZa4j6YXQ+zVMPE/dDm4qI+lhT7AVVfv4vRpEAAKrdVW"
@"R0ZGx/V0KuNX1tcPGimj3bbbM5aloUee+t5PalRtu/VaQZIkaAeRmmA1lDQ1CEKnKBHk+76bnjxwqmpY2fONZuMhAJABgNxDSNAv"
@"hh2kOPuFTP3WC8NwDCm9ztqwDDCii3f5F0eA+zzYMA3x/Z63G0fUMBoZddG8vVgveqU79qKte7n8wzyv6AO8wADLJaA3nZAAAHH6"
@"NECrhVBnp7UvcN15hBG3smmnUW1mM4WJVZEgtbmzlSkfOHyNybTj17bzMgLEeagamtwRKuFNu10QIecpBdCRY2/6iiJpxvqtK6MA"
@"Tf1Oh5PoIRz9cunDrEuvvemFc4g+CnRYgwH9PIIejTh/7i1wN224u5Cfw7cXzffTrN34pLrFncOAEb3KLEUfi4iGEN5BXVGDhG8v"
@"lVt7CS3ekG6Sk0SnKlMLpREXEbqpGeYNjiEJw5ATyWzKGJOg3kwXyhPLmCidJIhMneAoTgjVVaNFRKIA4mYUIZwanWqnSoVr1crG"
@"fhdk7Y4lhj6CO4xCRH3WZVBYBn1Q/UHr1e/sQg8Lj7u0Zf75FeAu1reb6/m6Fe3havdCI7vFMMMI125F0G1z8RD3gfpYxUEdMnjI"
@"OGsY1sZhlAqH7qkRBAAgSXrLyha2C8XxVRazVK6Ub+iKZcuU2AIZLSybHgCgXH5kg2OWuHYrDSAB56BhXa8moW+hxKO2XZfnZx+8"
@"KakKqy4vZd2dnfRHu+fhoY8wdtsH6LHvfA/KDnVR7sNgFRy6d47xXij5Xt1p9GdceLsdNt7FsvIBbme31+0ugsB9LN790NqIPvc5"
@"TP5yr0UJw/S59ovfhn0mcs/PStBulxqtyigwhpOEKbJObE0yq5zRRNU0BMLjnhBCx4SESMNurTKKUIJkPRUSjCPmNGWhqgwAAGMp"
@"iOMER3GiZtKW4yVkvVwue9CfyaRXUcv9FNvsDlXup1EFelj8YT2bN/Ru/7mywPcgzqiP+wHQv4RODIhdd28MHoAq9gNQeqHivQ7V"
@"sO71bs9gGGUroH8vLAyhOKA/OPgcAFQUuN3kEKrp9I6km9UEAJBEIioIj8M4F4sol/BAjxImUyorXscxhPC5rFm1OOFq4HasOHRT"
@"RDEiiJKUhBBKWJzWM2pkKUoSAYAUdzJdDnKvTi7excoOG6agPus4FBDVJ3bu9jfcxzMYhP/82RXgXW6w6OPKoQHxbjckmPcBdHrR"
@"w/bbiH5uHR5wb/3c+l4HRAwA2sQQ4cOgw9iLJ/me7+c4QDmy7S2jXq9rABDIslkjirqtEcWNBeVEQaGmyIHgnMW2lw3tlgmyDCTh"
@"ClIUJ18sbYdRrNpOx4oZNwFiEcRhBjGGWRDrEqUMJ1ySVH03mNUPc+i2/xzeSMmL+lyrX8oI7UHR9TtfsMt7EF3k8C5NMBkkyH+W"
@"QaxeOck3WNcurA+9AI9+aGQ/sGJQ7W23e+6mWXtZd7RHd/1+c8V7JQ3o8rvTCACSs2evN4NgR2q311IIOSidLrU0tbyhSnqN6hqL"
@"YoQoFh7OWtuhG8m+3bLixKMa5xxk2DF1sxm6nXynuVMSWE6iwLHC2Eu5zdpYBAAIAQoj34R63eixTqILLjJsqyUMcRagi8t+PxmE"
@"foZiEOf4wD3+MyHAu9juUR/XoqvAdbHcw04P2N1SJ/qANwC9a3DRACuO+wg5362FEUJ3q3TQrp/f4H3s+tuwCrFfeIHv+e4J+D31"
@"1FNifPxwKx0qEUIpHIYtWeiOkFM0khjyEYpxTGUFIYQmx2dWVSPVctpOxg7rBdMsM1VXa4pseNX6xgEvdDI8IjEPuem7bjnsVHOS"
@"JInQS5SKbed6KB28xxAA+oCXg3qS91KG2S9V142MfpD32LfgA/8ZEF48RJyJh9Smw5KR7b5OP8I0DN/OEcWhe5qJDGEdu/XlEgDA"
@"Z8+exQALMgDIW1tbRrV61YJazQCoW9Vq1drY2NBhc1OrQEXb2bls3EmzSEIIeubMGemjH/0o7sM/BT0Q8F7IKYdv0bPiHvE8LC8v"
@"S1Aq+ZZtu7JMQhOZCAAgjDBRMKa+H6gYU6mVOLqa1prF4tRq7Pu5xSsvHUlbhVAyM6sUa2F1c/1AIkBicagEXiDXttYPyYxJMmIY"
@"8TAFb8x/96IFhgEx6iAOaNHDW9rLOJleeeVBo3rEkNf/s4NC3yO8g1rIhuFivh8mwX5sC71iIujhDmHoPeID9QBF7tL3oIWFBZLN"
@"ZmVCOhhn8wTbLgbbAm5wlhZCQCaTtNtrcpIgHWNCwjBEhKAQIYQ0TROe54EaS7EN4I2NjUXQm2xvL+FL/1rxs2cpnDol7ezsYNmT"
@"KcraOLJRXrY4gxBhBRQIIRAgFME5Z9n0aNyOt9W1y+cfjRlLjhw5cXljY/XoxurSg1baXFXNjKsqkre9unJkam7uHMdqC0kkYPjw"
@"1akp5HdpI+1HK7tbae6e1tAPTf5uhH69Pv9+6t2/7Qx+G7vonzJgtZfKor3c8/1Opes16mOYze43WqXXoUIAmwqAJu3stDVCCEEI"
@"Y95xDKqq4XZ1yxKAJF2SkK7rgmMlwVgJZUliYdgBIYSwjFwYxY6kahp14oQYRPPVjJyAzYKFSsU+cOBAeM9a8yFjxH4jR3a/T/I8"
@"Lx87jiZkziO3k6aEJAljVDEzjpQ2fb/uI0kShgKCBz5nKo7J5asXjsdJbMzOze9sb1WmqzsbU6VSedGyMttOp1YkhEq50fErsmo4"
@"IGeWs9lsa1eY1Y1uZxhuMNzHJed72FMYQiBhiPsZVnF8m7K6K8ToT1F4e8UxYgiNxodwqdF3aIEGgSKDvAPUBziiGxsbKUVhiqrm"
@"EjMMA5ACqR4LDSGEcJTQhBphp7NNcSIMKsmySjjlWElklGCEMQEAQbAcgRAc4gQnCiax07H8TrOMieJqGasmpUstjLWWaTouQDmA"
@"N+ZO74cA8I2hTgvMBt+wNNDABx80hFCcSGrHreVCzzZkNbWTzRpg25HMAodKuuqrVsa5efHVBwnmxUw6a1fWt6cJ4SidKy0pmmy3"
@"KuuH5FTp+tjYWMV2eGXywIH1HjjJXj0sAYPH3uz2kobN6PA9nqNh21G77hFCiNM/AygzQO8hVd0WfxDp3LCKoJ8VhgGWuBv5WT9U"
@"GwGAOHv2LD01N6dXOx3dojRKFaYaABCDacoALZyHTPNO7MkXFgCNjrJM7EbpOE4AeIh0ifJIkISLWAMA4BGAJCcYES6BH4KsGR7x"
@"XdsNnHy74pTp5pok66n1aHxuWXjr7fzERA0AwiEO2e7RqKLfc256EI0p4+06rFmqmmOawRPmuEFBGo2qcTLdaW4/ELtqW8sUdwQg"
@"pb69NZrxwvr+449cufHq155uVivjpWJ+p1arTCexbxTKY2t+q+bUqysHUpYZyKrUHMJr6nUGcI+UE/QIl/bqxcGu1FCvdRJ9wqm9"
@"1HLfYwcF/hO3wF3coGHduN0C040Abi9zb/oRo/er9EHDCOtuAVleXpYty5Lzth3BzEx85zXSPc/Fdl2HQKtldOK4iFBMIhRjFCPE"
@"RawyLuQEYlAF4YxxIoQQmAuKRCITiUYq0ZMgdEnY3B6LnMZ8GIaJOXnkJTU31kCKsnaPO9rPQg1ax9dfu7a2pqTTab3VWkkriWwK"
@"XemYpuaHIZUIiSnzQ73VqJUD38tlUpmWEJxvri/NZbOF7XS+2Lh+4aX3WVZqRyIyDkJf3v/Ag8/Hrm1cOHfmHfl8+eKBN731RVVN"
@"L8Fw/dXDKuxB0yJ39/uKLlhHr3M4DMYCsDcK266vwX9KwtsLuRu0Gb1cqG5WehASK3qkirol/ntNuOfQu9Dj9b7ZtbU1RVVVks/n"
@"fTQ7GwCAeO655+4O4ooQQuE910ILCwtSrVZTQQiRKha3rcLYlqrqTZBJh2EUCY5sRUk1BJbbBLQWlmiQUOyBbrQ6bTu1VV+ftd3O"
@"KM2Xqpn5E8+qZmbNqSyeaDU3ZhO/Pt/Z2Cj0SI8Ni1R/m9WanJwMoyiKUqmiwJYUUC6rdr2Tj71WhgeRwcNISelaklJ1+9rV1564"
@"fuPyXKE0ulWtbU1Gvi+PjM9e8Fy3mLBQAYJwo1ZNS7Jipw1FxF5zHntt7bnnvg3l75WyQQOs6jCvG4Q+73ZpeR9gs19KapjcNfTI"
@"zLz+eehPUHgx7H38Zi/3WgyIZ+53Et5e5vV0s/xvsNqXL18mR48elQAgusfKDkMo8G1Wv9VqGQDtLEIIJQkKMaYUHD8VIUCSEJxT"
@"UDzb1XESWbbTKoahn5MwQel0btnKj6/xuKO0HCef+KFpWpk11SwsZ8fGNjHGyYc//GF8+vTpvUwUhB7PLtVWVwtmSpaFwnkUEZp0"
@"2oXIC/JchBLjQt3ZWptZvLXwMENk+/iDD59JYqZTQn0sYtqqbR2Tda0jgO4cPHLwwvbSjUcqa+sHp489+oepiYMvZzKZRg9mlmFd"
@"0mGxjr246f3ShXtd034AKXQLOdGfguUF2PvQq0Fu7/1C/HvZZDQgjupV4kegOy1qL76sbo34am11NRVRt0wiUGTNdIQQHLNAigQI"
@"QlAcuEE6dP286zXTjCOEBJN5HGYpAp1SapfG9l2WTcVvbm+PxqGX0wujq6qmrvvr6q3xh8e9e/pR73d97r5P8ZubpcANs8A9K4ij"
@"FOKCeK6fbrdbKdM0W1gk1plXXnq37Xny/kPHvlnM552Es4QIhO12dRYRqT01v++VsFGd2bi18KbC/oc+XZ7YfzY9MrIMvYe4iSFD"
@"M/gunZth0z57BVn3NLYW/ykI73ciXL3c3n6ND8PQy3a7DurzucPwPN+9RgJvnFkroHdt9hvqeRFCTmFqalvTlFuCyXYouKOrsuch"
@"OWCcS37bLckyobqhO9ni+IZpWjVMpFAQ2WWMhe3tzaMrV17+no3FG/NGOt1kXASL5195tLK8fFKbCh+ury9M7orxelYTnT59GvVR"
@"agQAksSP9DjpjEaRnxcCM0RUXzfMVuC5ymuvvvSBrc3NyaNHj35zbnp24drl829fvrU0jgUYTAieK45fS5uZhtOys0IAoRAbSade"
@"2txZnVxYWJAQwsP0ZA8jvN2GpfV0VQe4xmgIYd8rieEguqDbSPSfMGD1nTIHDmsJBoEd/VIE/VImok/c1M/12suI0d456GWQ2mRN"
@"b9hVKy2rtxsEVDkARQWceDJmQo6CyPJDT4vDMMU4R5xzHDm2FTrNsXp9+0DH7uRVPbVKiBxsbyw9ns3mv/mmp977tdL+g2cB1HWE"
@"ELszF7hfKIQRQsnuvb58G5SDuetnH/VZMO6Efq7daozJWnqTakoznSnurCwtTDWrO29ynM6Yrlk1AE7PXTj/5rHy1JceeuSR15rt"
@"lm4q2HIdR7dS6Z3mzfPfT4zsYmiWXnr7+3/0NxFCYR+Prp/nNChPe++6K8vLy2JmZiaC+2O37DctROzB4g6aIPLHFwN3iVV2d10I"
@"GFzts1et9YbX3DmMqI9rg/qkGwbxKfUCrwbNqYUeOcNeo02+LVXhb25OuKhTlEDGCWMEMYYb25sTnEIiBOYUqyFSlJgijgPXzsdB"
@"kENEYp1OPd2oVA5zFuZkSfGA4qSyeOMJSlBjbHL2pYm5Q8+Nn3jTy/Z2HHacHcnzfR0U7nKXC8dvZ25cu1LIpKwwVcxnVEVzDGI2"
@"nNBOZO7GsmY6dG3LsjqrXJs8gJXJ2Qw6sK8dri3t4xylfd/JdDqddBJ6secnvNVuPhCHcVHVVD+OYrhx6+b+ffvmPx9H0QNY8CR2"
@"GoeLo1MvC7sxwQXTbCl96Xt++IO/kM3Otga4+70EbdD+3vk6S6vVqYLrus2ZmZkQhiPT69bBhGG4WcnDuuRdjQH9YxTee9M+e8nX"
@"wh5c3l65PDEg/oYeqQQ0RD5QDJH7hSGEGEF/8vme65MAeCziGYRcHEYcx06zyIFpYRAhxFgGKYnPk8BhVLZlRQ+4IB4XkZIpTuwA"
@"keXtlWsjnU6jrBqZbdVMb+6sLz+ys7l+Yn115c35hevPbTeaaawYcsJEirMEfM+1fN8vhYGXt9OpCl1ftm27nSKYUIIBgxAIGAuN"
@"6nZubvEKMSXa5preksvTn19887vOG6osz5bLjpEqtF23mUucailhnDfbTdVe6+zP5wuVUw+denFteeWEH3qjgdMp6xIiltuapIR2"
@"QjfIYRzOf/Pzzx0CgBeHAA/7tWv2ahMUCCFx48b5ETmpsdkjR4IewGs/4oBemRU0RMw7CITrOoOa/jEKLwxI++y1pKyXO9ENnh8G"
@"7Nqd5xRDKJBuQ77fMIYTes/NET3udZiRla+/xxobs0mdX+84riTLIofMFCKqgYwoIBCxStoyPaGbgdtoymsri+P1Rm3UsZ0yY0xP"
@"kihT397c5/theqwIoFnW1tThBz7FoyAraXpHkmmJUmlM1/V1x25LsWAGJUQt5nPbCU83EAY0WhxdaDtOPvLdtN2qzYRtO5tmTJGS"
@"kLQVDcsbayO+hMGqbD6qJ3GnPjK20ymPX/cDT/OCUFYlpckgSV+7eu1Ntu0qlrFyOAxC4/CRI2evX71crLleQdWlyGtV51Qju1xt"
@"t8hEOsNdp/M2IcRL0L9xXww4Z72sIbp15kwqcHn63InD1+6c42EKLIZtXhlkpHCfdGVPGUF/TALcbXj1ANdlqDgU+ggxH8blgN4T"
@"B4dF/nCf54I+Ajxs2V/f8r07IQEFAFwDUAoAqeTlZ491rl95YpNA2VFUr95oZJP1lZG23dnXYmiMa4pbmjv01TAIjGyusBJFvqXK"
@"SpTO5GtBEMmuZ+clCXMMjMiy5rRtzzJk2d1p7EwiTIAlCc3mC5sAgtV2dvYpqhJQIoWaZTTrtxYfdjZWpkfdjoG21kDyPDAcF4I4"
@"AlklkBYI2Nh02/6rf/MTdqeVadbqUwiBiJNYabfbqfX1zYLnuWocxlFxpLA9NTZaQcAmWBipceSrqqKwKAy9kw8//IUQKYluFP7h"
@"23/wRxdhcGcRwB4GniOExAvPf+khJMPG44+/c7sH+DpoHzH0ZwTpNVCgXzzed1gB/S4L76B4dlBHSD/XuB8IIQYABbs/Ew2IY/sp"
@"At7DVe4VGw27+YNa19A9w6I5AGTj5z/3lsbZF34gWL755srS9alGqRy0ZcPzmtvZjKJS5nqQyRabytz8K3OHjr60vHD9wVJ5ZAU4"
@"p816a9JxHVMgnMiaWQXOZAGhEXGBgHOytr01DwB8rJxbJVjyOMfS9tbmTBD6KqEkxgRjxATKlYs3ORYIeWFEt9aPxjsNGhAAHIXA"
@"kQqeYQDa3EynP/Wxx+HJt14rHjr8/M7O9j7fdXIjVqo6NzV1ww0Dc219Y7LTbqU6dkcydJW32620qighpZJXLIxWtje3Z4uTU4tr"
@"6zd+DBPyDwXnd7ijMHDOMAwemi76KcVPfvKTerW2k0/lwiv3nONuirvXeQIY3GOMoDsNlBjyLLwBN0HfReEluz6kn7UbBt6HIWMN"
@"6JNKGBbsGrawYlCF1zAEBHsZD8LvFdxLv/aLZW1x8WFiWlmP8+PuwrUfgM31+a2dbYggBnTwVAKz+yKydFkvbtfBmJi86fzk//4x"
@"RqnLPZ8CCCuTy61JsuZWa9VpTKWQIcQjPzQsQ20HgZsVCAvftlP1ZnMmk86sjJcnVoBA5DqtUuAHerVWmzh06OBLlVqjrAJgzW+N"
@"04WrJ7jjJY0bl/eLeovglS3QsAAQBLCpQxRHkOYxhE88uR7+xE9+XObIu3ThwlPFfLaqaWZHM1Tbdju5JGBKrlDYbDXrI067malU"
@"Nqc7jpMNoghkAoZpGHa2VLpuZAo/d+PyFSRUPVCxzEZLs2t/7ed+rgEIwZ3ZSmLIs/D6vn30v/yHMSJLp37ox/Z9FuApBoOnP+62"
@"qNDDgODvwPscmHmh3wXBRXsQimHQNwHDDe3+1t8++tHbP33oQ/c23QuMsRBC9MtFD0oN9GIm7EVa15WJ8i4SfqcFTOxat9dbw3aR"
@"e98RXsyFELmFj//Wk8HF898f7Gz8sHqtZhDXocR2IRIAWUkCVRDoXL5Iyc0lTJstGClbIE2MKoqlO81IuFWvMXVwfv8VzhMkaWqn"
@"PD56hXGEdiqVGQI8Ms1UXZFlX1ApstIZSVG0wEqlqlSiLpWkIJPPr8dRoOdz2U2Zqo5M5M7UzMy1pu9NikvnpuWLLz+S6rggCAKf"
@"yMDrHhBggJwYJE0GhhHoOzu6EsVSRtFqm8XiC5phWYosu5wLRIjqJDgA3w8l1w91zczY8/Ppq5ubq7N+GGBZM+phGGajkKXdzcov"
@"PHDi5HOyrIx7dqfUam5Y/+Dn/pdPaGbuMwih2u21/EV8+jTA6dOnBwmJQBiLZz72XznRpfC55wCeeqprlgQG5IV7eZ68X9wNwxEO"
@"9sR7vhuFHLtZAbu5Ad95JcxHP/otyhmMxR0qmdvsER/6EEc/9pfZc3cW/M6WaZVKxdzY2NDvWDFxpwhhL0wLg4RbDOFBUCGEAgCy"
@"EEITQhjb29smQM0EABUAtNXVVU0IId0BwtDdZwQA/LVnP/Pm5z7/Bz+91e58aKu+84NbVNG2U1lqW2nQTAMkSiBJYthseZCSAIrt"
@"Ks4SIZKTD3qbsmYqC5cOW4YeTpvERWs35j3f1SQCiUo1z9SN1uT42I3xifHrnMdI09WmbhpNKwzoaD69mlO1Tc3QdhQZ+4qkdHyO"
@"uGykg1ocG50kjqYfeuJccvVyCc69djjcqAAPfNDLRVAmR8HkCDDHICcI5CiBUsmCsmen0wsLkTw5v2EZ6SUWBzA5M/NazBkwJigT"
@"TNra2Z4eHZ9+xXVcGSHSyRZK63PzRy+PlCeampmCy1evH6nWmstvf+d7NnKZjChkLK1cLpuFQuEXFCo+/au//Lf+wT/6+z/9NMBp"
@"/Eu/9Et81/DwXlYIjj92uJ228h3rxo1elMYYejOHdiPNG4Zati9VVA+l822/p9+h9cV93FcxBAo4lLuLEGJ3LZgQArd++7czKM0O"
@"MM/Z1/7or82SMMn4//rnCfqNf7xWG5ve/mkru7L5lrdch1LJi1euj1y58I2JGxfPbEqmvYEQCu64Wr0mGu6FP7gXTxW7szYZx9mW"
@"wjCWJAk0t93KqMA1BBJqbyGHYz9ioaukJF20t26htu1qVJFcu+Mn3/ziJ8af/eR/Hwt8+4RuZm1Q9QYfnzxvHX9kGyLfYn/w396L"
@"4gipCABxDkqYgC5HoFIBsa5ytrLGU1evmtrqxR9Szn3tcTc7ErGRmc3U1NxvM45QGHmaDArCiuwRIDIVIlItM2pV6xmjXpVSk+Or"
@"SRBYITDQr7xyJPrmc99POEIyQo1cruhpCfc3R0o1+9KFJ9jNVU1OfKBpC5KdNoiVJiCEQAUBIAAsjAAnHFaWaiRaXj5O16/ZE/P7"
@"zi7fWphvN5tZAljOZNKrVnZmc+nmrVM8YapkpBotuzMuECRmmropo3BzdX19XxwlrLpTn2i1W2ajunXQd52RIBa8ZdtZKpIxw7LG"
@"DEX+y//ml/7WC//yF//ev7+x5byCEIp/8Rd/8d56b9HFiwyWrj1jwYHxPABs7yEcGgQG96o54NCbuHGQEUHfcSFHDzqcbrSZw7Ak"
@"vPGpMRaCc7y2tqbkWytH+PVrT/J2Q2EycVAQPSAQHEIskiVClwlBTLTbZbK6+AjTTY+pmgjLU1+LHnzkv/nzhy+Hna0Y6s4MUWVD"
@"V9Ir6r4jlcLlyyEcPZrAdz7GE9/zzHQN1mjWkaz22uq+JLDHgUcKB6zzhBtBHGvAOaWy6kqK0vaDkDq2mwLEY10zPUmzHM91Uu12"
@"awoRhFPp4gZKZ72Qh5ht7xS1bN4nSzdQ6vnP/JXw6oUTzG4DYQxwzQFUSwARAQwhSBSAiDPQSinIHRgHM29Bxyh/I/ybH/73YcA8"
@"AADDMjuMMcRFIoWul0qNlm/GfqgjBCiVK2x6lWZWqFRmxamY/ZP/7X+1Xv7SX01qDeo4IbiyBgkAyIeP1lurGxmoN4jgCSDLBPtq"
@"HYwEQJExpCiGJGEgEQQ7BINiaTH8H3/zq+XttcMa1c6uPP6uFyMKPo9xmITe6NjU9PXa9s6+MPAtomqdwLPz66srh9Mps5HP5XYa"
@"nXbxtVfPPfjKK2dn//pf+4l/ny/kzIUb157e2Nwpdzq2mTHleHJm7lUUB5k4jnMCEccO2Bc4of/x5z/8r1/rURfwOpD13Bc/ezKI"
@"vLn3vO+H/2BXscgg8vZur0EDLO6gDMUwfer3Z4HvEd5+1lTsUaMgAIDLAOQorJHtixfTlRdeKOjYMbjdfgwwTohMLzKALTYx9xpJ"
@"mYFo1Bv2VLkOAOBNPUKz/+hn/3N2Y/WDIRMQ2+5TcibnUsYnSDZ3CxfHV3Xgq23fnuOLV8rtiYnLzeVlb1e53F7YHV+Pcc6ePUtn"
@"ZmYMrOOMYvu5+o2X3imwRIVqbSRIkQLHURIhOBLITxjIKPHldqU6G4VBLmacBp6bZhywriueRSVArZ1p4TtpENyTK2sOmTx4Vr52"
@"6U3o5o1pL0l0z1RHGXDgXgDIDgG1Y2AMgETotuaMAFImBQwJkNAFCDBowc2Txn/9Zz/L3/dT/6ZWnqypiu4KwRkXsRLHCXXbfkqz"
@"1IB5vhk2W6aW+HEcm0z6f/7x99LIOQGpnG9xYYVBQ7CmjTQDIDx3Np/NZQGXMyCAQmW1fXsMvYRAAgAGCCjBEAgEZWDgJQmCL3/x"
@"WK1VKc6o5vuLuVLLf9cPfHysWFh94dkvv6/ZbpQMw6ilTK1pWFajWgUQ4xMXjj388LPN7crk6Pi4FHoevnjpyvQnP/nZH/yH//j0"
@"v6g26plmy31rs9k2iGQ2dDPVbG118pJg0ejE2ELLi052fP8//Jdf+wfPUmz8OkJoUYhfxHfocfm9Z/q55567KLNw7rnPfvwkQui1"
@"HsIuhrGMezAI/eq5MQyouaf3Ibx7HR8xTPx8dwI8GMvLaj3umJ7bSIgdBmChnbiUvqQ+8j0SymRQFiBEGHvwLXCKIISTZwWn6dmD"
@"Nz0QFUyJoaSsgLVqJZ4pIVQatRuN2vEQsDdSmjxba1YPO831KVXNL1QqFa1cfp1upp8lxtC9kQJOnToltdtr1GtRFC/feJDK2qo6"
@"un+ZcU4TxEnINorMDUqqlvKoCIz69vZkZWvrSJQkesI4KhQKS1qSpLU4zBnAXJzKrNEb54+bre0sq2xA8sxn3pWEDMDzwSQYGJVB"
@"RAyQx4D7HDhDEDEADgIMAWABABEIFBGB3toBlrgQW2k9C+Fj0daNx4wn3/2rRqsFoRpi0o4M0BOQFcOxXVf2PSdjFYxtZW66LYIA"
@"xKEHn8WauoQ2V35D1nXIZTlSlACUDIetSgRJkoCCEnC2bci5MfhpAb7HIZtQCHkCioQBcQSJQCALjtNXr4/YlEGYQ6CsLT0SRP4L"
@"cRA11paXHxEJu3rw+MlnFq5eetvRQnHNtNJrBNHsubOvHSpmMkwzDeeRRx99rlwaufibv/27P/xvfu03H/qZn/7JTzlOWAqjGHuB"
@"r4SR4LqV3dIRM0DgZLSUvyk7dskLk6cY949/8qO/8W8AfurLCCG22yI//fTTyWvP/tGXOxH6/s998mM+QmhQQUcvwLMfGQIaQpiH"
@"Sive6/7tVXh3A1dDNyPc083y+vfly5fvXiuZmZlx8lKqNvPoU9uT7373rfIT72qp0wekRmNN8SuVCAACwTkWQtBmczG1CSCvfvFj"
@"jzz4u//up6WMlQkOHf+yO3PweTS17zUCPI0Ce1aqt9JlSdpAiTvS9NpTmdHiCiZSKo6d0XK5zGq1mg69B2kBvLH1b/dXkE5PxiiK"
@"MB2ZfTbz6FNfM9PZVhj4cX1jbUp43gxBSKlsro1tbu6UvYjrjudmHccZGSmPXz36wEMvGqaxoylKRxOCm+XJC0YmU1dAcIRByBKA"
@"HMegIgxJCCA1QzB2Ekg5HLRIgBkJyDAAAwMQBYGQECAEEAOBDicQIwC/6UBCFY5V2igDtFSEOmlmenISUAMjF7WrBQJISafTq2o+"
@"20K2I/Eg1MXbf2BFevjNN9TZ2R3Ip5liUVAkCh1XQCYDkEcOyNs2mE4EWY2DanBwdARIAbBkBLIlARUctjwB2AtxNgnACjgomg6m"
@"KnfMielzFy9cyqdMszM9OX7Js+tjvtueAgGiPDF51Q0cKmMhpzKpioRRJGnFlceffvtXTv/b3/jJ1a0t/lv/9bffP3Pk6DPz8/te"
@"3jc7e4MQoLbnlWzbVU2ZcFO3qoqeXi2XJ19AQMTmWuXnT//Cz/7Ovzr9c/+fj/3WfzxECLmbBRBCCHTy6R9qSZbyKVlGpz77iY8e"
@"v5efewhBFAOKkNAAFLtfDURXEBXdhwAPq0Fumy2M7zS2iF7XeqO7gRCAEPc+IF1bW8OTk5NibW0Nuaur9NC+fRzKZep8+r9NhoH/"
@"dhp5xyXfHcdmuiok2ceERsxzihxjkozPvEjSuVssYTTMltdT6cKWF3SMmHELKNoul2d21tZATE5C2Kdyq582pZVKRbp27Vr41FNP"
@"Qa1W0/z2xrTfbh3AmFEhCL12/caDjuuVeZLoiio5pp6qAQYia0ZVkeVEVjXPBA4iDjPk8tmj7KUv/ZglIdADD5LVVaAxB38zgHYj"
@"As1AgAMOcoxBEgISDlAzMKQ4AIkFCAxATQwiB0DyJtB8gVFFIubREy8k3/+3/6ry4KMtAFvARkf1t6+9jefHrgjXyWEMOlLMthDE"
@"t2UReETOuvVafnr60DX15c99D3rxc79MdlZT7pkz0G60QTYJbLYx5DoCZE1AIgk4LyHwfYDDDQwqABCCwfYZ0ARBRgJIjQKwbFrg"
@"A0eR/L4f+vuVv/y//2rjmT9458Sjj25bGIVRBOLMK998Uja0xYcef2RhY3FltlycaG6uLc0iShNVN9pWHMrKrev7eG2LLnz9698H"
@"tpNVf/bnPmI3t6fIxXNvayzd2tcklM6eevCMPDpxRcqWr4WC8OWVtdkXz579vus3FqaWl5dB1rSb3/++D3z47//SP/nv9zS9IIQQ"
@"f/HFz6ZEQN9p6Nq544++ZfE+hnAPQxaAv9MsDb0P69sL1n5Dxw8CEIJz9ZlnnhFauK3FVC5KkiQyaSu5df68Z4yMuPV6PT569Oi9"
@"ubIEIxB8lzsyOalLazdfLTXbnUJx7uAWlMt+69VnH4jbzXdTSRKRYi5BrTEtqSLGc3PnQda2wfdiVN04SJxWmWv6llyauSkCV3P8"
@"Tl42tA7yAydOwnJ7Z5VMTk6trQEok9/q3x12ygMCAFYul1m5XEYAIDjnQgLYmdz/0HYoQ+HLn/74OxqtViqTTkeEyI5gScwFo7Mz"
@"R766vLp4HLFIy1jpdbNUboQ3Xn2YJ+GUKtFWSpUspprL2IsRSeJZ7leRqSHAlgJeyIDXQ7BjANA4KESA5ALEGIAjBKqMQAEBdN88"
@"Z48+9XIcJGF8/OF/5Dz46JayuZmFrCpCNTZxJttGRErjJBwHwYSTHatKkauuL67tz575/A+PbK8cYKbpxjweQc26lSg6cM0UJm+j"
@"Wk2AxwRkiQCRCOAqghQApBkCRXCQBQacCMgIBAkBwAqAAAJmOYcSQ4ka5195m3L+//XOBzAac1du/or313/hi51rr+YVTaukUqNX"
@"VVX3lVSmdu3mtYPFXH4zO1as8aptSa98/m/gy+c+gDu2dLS5Fe0srCno1/5VsXjikEDbmxMj60skdANQJLIPpva/ELBQThSzdfjo"
@"sVcQktZ0TXm37fg48ZpPXL987l/99m/8qvzZz372jxBCnTt1AxgA7IWXXvoS0eSD586d2wYAb0iwsxeBezdAt98c6qE68eiQwtur"
@"FatbocPdf6Xlq2dz39xafUt7+dpjbYJKpplqIUX2pUx6gVK3Ednr7Yypums3ziVcQVWElFDXC/bKygsJ3KagEQDAL1++LI4ePRoH"
@"8/md4o1LEj3zzMx2x8/4sjRu6Na1MJPbpnZnis/v/wqMz18CQqIEc8LkFCJzh7+Aa1tYBJ2JOE6ASDSMG7ViBGlAsuYKX4iksXVy"
@"58rZUWvm5CWYmcHwLSFm9xRZDDOTlwMAjIyMOK3WivT81z73cGV7++2uax9OpVKNOE4YxjQ2Dc1XNc0mBCCbTW+amh4SSXLNTK6i"
@"3bjwthBzzn7kZ/6uuHWl2FRT08kpZBUXz+NC5uaM22lB7AeQarYATAxOCKAoHHgCUMkiCD2AUiSAKgyYIQGzMgjK01esH/rf/oME"
@"4KkAWRgbI3Dz/AHkdXJ86dopgUknCXyLO23hT+6Y7XTZTkfNDJV0z5k6/IJeHDmrvvzFv0GSYMpPIk6yaRQuVyAVCEgxADmDIfQZ"
@"KB7AfowgtgWoKgKsCmANBB5D0CYcYgWARwykwAdRXZVzlbX3SOMTAFQFsnTpZ+kzvx2l5h+4oD/42JWCjtj60tbYytLCWwmCl6cO"
@"zq8CGKFdvw5kc3Ve9m3NbzfB2azRoNYC9NprU2kDQ1CtgKg3gSQ+GKEPUnnm6/HE5EY+jnjd8XKnHn+4cfLBQ6sf+oEfzLz62tlv"
@"rq6uPuIH0Qf9+srsMx/93Y8ihC4DQkLwr9ADjz3duXr+5U4YhjMAcOU+Sn9hQDVXv4EB4rtigXsMzu7VUofW1tZkRWFpEfJiGPgj"
@"WCarqeKIh+Lg3aap2wC0trhw5YFUOlvTVN2hihKaVqquCku2SsXVoLM9SUNLNJvNzWw2GwIATKtqqvH533so1e7MiFr1FIIwQCHP"
@"6CMjYRL5SNpcGZEidyp55O2/6pcnqxgiD6t5F8dNCcWhEapqrMVJHEUuZdm0g522GrXtPLUIQ5R6hAAQt/3D8Zd+50dWpg6+7D72"
@"tpeOpIqrAEDF1hZZDgIG8FyC0NPJ3bUXgu/WrHdjZH7m+WdGv/yJz/6g02m9H1GJz87Ov1oojGycP/vCU5ZhrPthrKmqGdutRhrF"
@"IsA6CWRZ3xJhkLTKUy+qU/PrfmZ8NX/qyfPyC8+9UyxdeQsvFt1o7sgvm+2dx9D60rtqt5agFq1ASwoBA0DAAVAsAHkAOyBgO6bg"
@"4xQA11CyVjng/qdf+VEqY66b1pKEsFTeuvn+PIEUc508Dv2c5Lmad+2KknhBhyhGB5l6zSVqS1Albu8/vIMefde/1hJvnMfRo/HF"
@"l94sXb6Vxx0GWADQBECWKYQehyQUQBECRAAwEhBTARghwBIGFAugCUCw1AC6TwGUMiDs2IJIEUKN5nF85mu/orVr/0T50b/z6261"
@"qndaW+O5dPqVtFm8BcBEe3Uhm1CWTirbkhzFQDQdbIeBywAkx4fqV1+EyE+gHcTAZAH8ylVr9NqZg/jEE5eQXZdTOzWWpNOuNDbV"
@"jGvbtSfe8c7l7OWFqt9pjE6OliLXtv/aMx/9za9WHPRZhJ4OEELQbjUj23YPPfPMMzff+973hj1ALQTDTbDsZVHvm9CC7tFtHuj3"
@"p9NYxzgr1hvry4dOvvnG2bNniaZEj0uW9U0Qcew5zkTgucWUaWxxRpea1Xbseb5PpHYxWriR0zPFS9MHju9ks1kG1Wq2Wl2cD5qN"
@"E4TSIh2dqEhjE6/Q0ck10FWEXFsWHduS2tUir9fHkyhKQRRxhDHmQUdnAnOu621dUomwbaE2K4eZhK7xbK4lhSC7rmsKRfGQWdhS"
@"cqVrtFr9gPnyV34EXX311asPnPzvxts/8PV0udzKASBwCmRj4xpXlEIUhst3LTQHOAsAp+6OSNG+9Du/9jYvYt+np/NhGCcOxiAI"
@"pp4qS3a5NLqh6no4d+jYN9utZv7ZL3/pfaW0sfrAQw+/5oSeWpTKTqUwtzFdHD83baYaccJl7cn3P1s4dPKbiAiqzp9Yr/3nXz7E"
@"XjsLTVkTzr5Z8FttlHghMBwDFwhCi0CSskAr5EEaG99ZNzMkibiMWPNpz7PHZEn2Pdc2n128VRy3DLAgBDl0wIsFbC9VxL7lrcyY"
@"Imc8hKYYcMBJDEj+/LuTVGo9a2Yu2e2wVK/W03GQgEQoSHEC2GaANAoGopAOEtAEAsnnIBQAzAXIEoCFAYzk9s9xNYIEbQPOp4Aa"
@"GooMDbBlgtyuWpE3TQDArtSWJ1NGfmPiwLENAAjD6q0ysRsPo7PfeAuJg/nQCyBqdoBTCby2AEvF4LoxAAeIBYGYC2CNuha/9tL/"
@"ijO/144/+7H3ySw+oUxObYuxmU+Tp973jUTR2o88+tDXU/mRpF3fsbZvXHys3ay+O5bCuU984iN/8P3f/yNL4DpxkASmHyUqvJFT"
@"+7v5dT9EjL0BqR4sFmhAuuVuydldWhZ69uxZlCSJNjIyEs3MzAio1WQoFAwA8G7HHK3srcuXTwYRywFPlMRxy0jEHQI0Ibou3Hb1"
@"cBwz2SqMnaOKFmDBqCnRkDEGQqKMEi2UDSWKttdHoxhAG51fEjhMZIm4nBMmgyzAbhYR8xQiEZdSVfi5VB23A1k2DPCCUO64nTzn"
@"guqdpqa89rXvpas3P5gAkCRTfM2enHu+nS6eT+VHLxebi00Y2QeBkqMklaIhjjAAQjiOSW1tcaxS2ToVtBtHpXS+jiWVIQRREsdS"
@"zGI0O73vapxEcowxFA4/eEW5cS7LF64+ZM8c/MTY/OGwUWvkkSTC5vbO4bmDh8+kjFwAmsaqawv7Lrz2zZOtejMtUSqVNm59b/va"
@"xYesUinGfoDiOAbfD21KJdFOpZiVylUPjpVXYk1fg5mDL3tRJEupfFxvbJd3qpV5gpWO1+mUQqc5LxgHBkBSiNHU9tpkurKSzlTW"
@"YmwH2HETstqOeMKZiBWFlNIaAI8hiBOIWn6cRBi5VEa+JIn1KKEuwTAlEdDrLuTCBEogYIIKyEsAXCIA5A5eIziwBAPVEMSmBIEh"
@"gSnJoE2PgFwqgpg68HLz2BN/48v15vFTDz/xtcn5fVxlkd9OFJ1fPXuMfOljvyJH/pRotnG8tIp5EsPGuRUQbgyMC8ACAQYBXEag"
@"jBDIH54UVNMd+8aSJWcLiZwvUX12xuMjoxf5I0/+prf/wVvqzWsFLrjqz8211/7gv/yUn/A8O/LE7yYe+73NzRuHJTM9Zof40z/9"
@"0z/tfwflxmIAkLWn5ou+AtyDDue+zfy9tDYIISF+UWA4DeLmzcv7hNd8NIyjNEZYIJZgHkeI8dvPlQiGCcGumkq5CqZhHCcEUyQL"
@"RJlKlJogIDntRplFMUUYCGcsMXOlDdVIBYwxxDlKUqrqYR7JolmbYoGbYbGwsaZV5al9G2hnY4JRBZjXyXlRLPu6xbmixUZlWTXO"
@"vPC41th8ky/Y4VAxYqpp67KkXGFm/mZoWY04lavhsfFVJnDYadZnY45MP4pSQGURRoFaqWzsMzStM1KeuJbJpquCI2YW83X52U8d"
@"oV5HT7KlHfPKS/9MHH30/whnD9Xk3NhapOuciERvBE7HbzRL3/zG196UBM7bWRKM6FahknAgZuDlRxXS0SZmvq7EcUBjX0Slcdzy"
@"vAmayi7k8yPXSuWxnWR0aq0MwNZuXR1t16pjMec84iwcKZZtLMBkja05J4w5Qygay2SSwvrFh9nO5uG2oFeSdo2boS0tidSRCodC"
@"BxGVuk0/dJybdGwi8LZrY97iraOstl2mqoYCJjra2o62L3atMmJgIAKdbOlcLKlJrtWZNOu1EU1jIAhAGKPbbraGwGEElBSAGgNo"
@"c3mA0VGQVR28Aw/94+cfee/Hj5SLtfLouAxRhJTCWHX7N//VB8216/+OYPCQH+q4ViHerVtQW66A3+IAPgbBBDAAwBgBqAzUNANd"
@"BUhsAqGDQCvpUHz8JEjlEeCp9EaULrwqVm4+CQjC6AM//n91eIDjrfVHg/LM8ka9uX7t0vkH0sXRl3+q6nzsI0ePog996EN8WOt4"
@"H0j1XuYkdZ+NtGtuEd+jVhm6mGNl4bXDjCWHeZxgTrFnyFqgSHJb1i0bAUJ+ECqYEEoITlzP12SZU0EIYyEjcRwqkAgBgFAc+mYS"
@"e2aUhJlmdXvCt51cOp1fSRUKy6qZbymy5smynogkUH2vkYJmY0YKXEvBksPbOwcVResgSQ7DzaVDQce2HNNy/fzETXnf/BmNyLG6"
@"eK1MI1+VMWZETzWElgq5Ige+ZoYxMKlTrc75XEipYnHFbdulam1nVqLED8JQyaVza47bGZs/9ejzkm1junyjrHz01/8lhL7lFcs3"
@"M6ZqxGNTa1CeXDKOP/Zvl2KQzn71Cz8ha4a3vrp+xHXb4/v2H/piEnHFDbyDiAucLxaeffwt7/wKk+TI920FIaTubG1oRiq9tX9i"
@"YkPPT7gAwMDZ1paXq7m2V2ESzYVHHjoQgItw1WtZQpaYCIQzMjKSfKs211OCIFZrmxWj3WqPOXE0FsZ+Spjmhl1pV9WL52izsn7Y"
@"XrjwoRlnZ/9Y1MmawBSDR8AnZ25yTwF98fosjlxEDBknB/afDSuhgmx3Fmo7BhoxI+z4hAhO4oABoQBxgoHKCJAsQCmnARVHAagM"
@"UByribe++33SD/71a2F1oywkEnE5lbClCzPJ7/7G/60RdgwJLvDWmuwuXAHf74DbFhBXKBAhgCUAIRcAQoCk3DmMoQDVJEBSCHIn"
@"DoJSGgEUJ+BWqxC7NiiUQPz40x+jT77tgrS6eCqemFl8se07i4tLxwDRM9mpsV//8R//6zXOOf4OCpfut42wV/nmtwtwl4mBfW7u"
@"NELol/ju9987+rBbDI0QEp3ORsGtdx6I45gTonCqYAaIIcExwwKUyA8kRHHAMU4QAArdkAnCeRyDwERQwZDPCPJVJjRCKVWyemia"
@"OWQHjtqubI/6jepIHLojjHMq4kjilAZWurhqmNkOISADRgFptzLR2tJjtLlzQFEkF2EsoLJ5MLIb456khp5iNELdXGHZ0aupkckl"
@"K2M1RadthF6z4HqxSXLFbQZAEKVhNl9ajOJAabfbExhj8L0grlXrc4cOHnjRZ7E+vnx5DL/y1R/GhvEaXln+YOS5GcwTkBXdTk6c"
@"qAQxS62MzHzmcqs5C4hAy3Y65ZHRlQP7D+/YrpOOwlBTNGWzPDpx6dgjjy/fOPvN+Y2NjQO5XL5qptOVfHHmSoQjIsuC7yxuqcXZ"
@"KVdRFC5czmzmqe3aTiGn5VpGZtQTquBCCIaDgLaceiphwkgXjPbqrdVMdWP9AU0zTT2XrcpUWU411oJb/+7/9+ZMrfITemQfNQyi"
@"Z3QATZcAhIAo4YB8B5hqBok1VoGtzSJAgOlWU8OJAHstgYhjkDIAJKVxrWgiigVitSYgGQEGDFwIYIwDIyqo09MAhgYkk4Nw5shP"
@"BT/3z/9QaTSsiBBXZo6h5cbl+kd//XuViy//U4VwFdYXSbJxDSK/DU6TQb2CQMMEaITBDREkMQMECIAgIBQgk8IgGxSkYgqoaQAP"
@"Q4h9H8IgBBFywFMztjZeTqDVyUrf844X/Qee+M3XWi4OHMcUcaAeeuDB3z104rGlO73v30n+9lsWtDvp4p5NeLd0UdcPvdsRdBku"
@"09Q3O2Ty8cfF6upFTbhUVbIy02I5CRUlqlZL0dGjt2f+7E7FVKsb+0UcluLAVYFxFSNIhKTaOlXcCCLwOwF27XoWJBUxzizGGNU1"
@"xfX9mMsy5ogTlYeh0nbbuvBdk2Aay5piW+lMQzay9ZGxabvhtsz21vJM4LXLnLHYc72RhAORJSVQTaNlpHJ1wWKZNGqTYmfzAI7D"
@"jCQrAYmcHO/YWcFiOUqY4sq6J7KlBWls6jUsK50w9DJRnMiMyJFhpXbSprXJuSBhEqZc108hwUihUFrZqmyaOJXlBy9/7bDy4lf+"
@"z6TZ1jBnQAgRbhijxHVBxDGw/Qd3zs0dv7EQxFachNz3I+3Uo49+fHpqZqO2XU0lSZwpj4+/plnpdSuTds+99OK869izI6PlSspK"
@"R7bTqiFg6ekDD67K2NhKuK+Y+Yy3tbVjgMdSQtPaqVTKKZVKAdRquk8IBSGE43lqHLZKbcfL1lv1UhAGGdnQt1O+v0HPv/Cg2NzK"
@"WK3GqUSWyaRoF2nadEh18xGGBMS+p6NGAwuWAJEAQMKJaMUJq7kqU7BIQoQEAohbCFyGwAAOuoVBOzkF7o06yNgFqaDfPlWyDI3l"
@"NmAtA+n5SUAEAymMQDi+7/9Sfv5f/kvbtk3LsiKAjuQ3XTNut8akF77wI5LbPImuv/YIX72hM78J3nYd6m0MEidAQwrMB0gEh4hx"
@"wBIGKmMwVAxEw8AFAJIEIEwAxQQSLiD2YwDDAKLJwIMQjHc/VSM/8OO/EBZLO6trVX1je31mfHyikRrd95EDBw507gPgHQaDGsSB"
@"9Yaf0S7Ly3u083EhBIJ63ar62yOuHRR4FBZ4wjR0Z9wlVjQfUTlSJMXRVNnzRMQVJAWcSg1CEjfrSNEaACgiGOMimmYMYYwgUilu"
@"xopa1YUmau1qjgohtZxGHjOMjVTWBwmQIkCSKAkYxlQkkcrjRMIajTGjcSw4Y4wT7vs0jHyFIoS0XMaWqOkDpYKFIZU0CSWhY1Ur"
@"1WLgusCRwAhjGRGCAKgUB14KwlBXeSIrWFCCgSiK1sIsFkHMZZtj4gNAHMcKl+QgDHwzncktzszsP0NVxW3VKnNJFOuyrnZ4LAjR"
@"lLalmqEr69T84m//v+kXP/0TgW0TP+agCQZuEEKbJXx8ajy49ei7vraaJHEq8EqbXlBI7Tvyh6ceffwb68vXC267PTs+OXtes3K1"
@"TruZre9sjbudxuTUzMwVzlnGadayvmcX5w48cMYoll9TZD3stKujjVotnSmMr2QsvRa4LIiFMBQVq5qaiiSTJjhOaKW6XSaGybcX"
@"lzJk4ULOWVsrka2VMWV8EgpjYwsiNyJSlpkiE9NNVNsO6dLlN/HG9mFkdzT60ldOYbshE+AAigREISA6ISSdEGJGIGQceEKARxgS"
@"BmBIHPQcBREg4G4MSpEAzskAigLIyEACKmAtBVRRgEmyE88c+az60JO/Dk//wDcAQLmTlwewbR0wpm3DCOWP/9f3SWe+8Ou4vqom"
@"O+sQV9fBDxFEHgGwKQhf3D7pMgdCMSCKAQQCRBAIwkFgBBAjAKBAZAw8EsAJBaxRIFEMcPLkZfjJn/nPUmXpwWT6gT/41Kuvjh05"
@"+kBnpDR6bebIg+fg/sjk+/WOd+sFHti1RHf98fU+xdOnT8Mv//Ivc865vL10Kbe2eGlSBpzmiMWyRNSYEWGY6XqYeGbkuWke+RKO"
@"GGJyAg6LiKBCMEwMFHhFhiU71NSOmSRhQjVMY2nT0lE7kTNhOp1GAJDY9pasBlLQaLax5/pyYWTUNXQ99uJA9aLIwLGXjWNBhGA0"
@"DP1MVI1MigSP4kSJE0ZQEnMtnarrkuxXKztpRWt7mmw6WJYSGkMgE3NnpEwbvtPR/ZCbzWatHPqBJQTXo9AzPd/PxUFkJXFgMd+z"
@"OBOYpMztjh/rhqJ6hdLIkiwrHgCj6Xx+rVAaWVAUOUncakFTNJfLaoiJbGs500sQCqzypM1+6199kCxffSsqZh3caKQRE2AnMWgY"
@"wJycrW2cfGzl5tLiiSPclphqCnn/g78z/7Z3fOz6hfMFiH3l4LETn85PTGx0OjZJZTOdTqs22mm12zdvLbjzs3OXSlMzXFfNdKvR"
@"mKxdu/JEbmSk6rXbJPLbtXpzZ2w95geZoiRzs/M3OLN8PZu1sRHJKMig5MyLjvfVz52AxYXHSb4EqYlZW3v8rW7q1GMXo2J5g0Ye"
@"9W0/a7CE0tbWu6jbejsDZriV9XxWCJnqZhil86uIRZPUa6lCIKAjFmBKIF5rgRAcIkBAMQKiIEBcAOIMqHbbtaVM3Ck+x0BLI4AF"
@"hUTVb4Sjh/5u/Yd/5JtCyJnp2+cyvpOyo2DxBMDy0wC+U9vKYkRlQQ3gfgiSSgAhAMIwxIkAwTGIRACmBDBBAASAcwEsAkAU3ZYc"
@"hEFgAMbY6yg5IgSISIC3minrhc/97aRQuoUnJxl/+SX1wrmz2vd96C8tLy8vK7Ozs0EX1/d+XGoxoB2xL9EivScx/W3g1enTp8lf"
@"/19+dGr11sW8JCMsYewpslFT0inmNNr5MKgXVzZWJly7PR3Y9licBOk44RQJjhRV7ai6VZcUtaPJ1DdT2R1HkTqCU9/IZyoqlkNM"
@"ZZlGEbhuFcAVEuORFgLPyipOjckjOEiiXK26JcUhUxkBCQOAJNEwigLND0I9ikNJJojLqt5gKCREkoEljDhhe4pgmmBZWg1jmwRO"
@"QpoMhKabHYKoTw2rMZI31kcny4tb2y01DF3Nd/206tsFL/At13YkoagKJrKFKJgxa02rmrydTWdvGplUS5OInU1nmqqcCb3Nm+MQ"
@"t8eN7NgKSFaLKHJc3Vi1KPMlbXv1qKhvP1B7+Wv7AoFFSgDc2mpApW7DqaIFyvRse4VoFyenp77RUfXZDpaisf0HrlQ2Vq0gam08"
@"9pYPPFcul5PNzU0ihCKHAprv+L4fvXb27Nnw1KlTCQAg6HSyjc3rB/NzU+sMq3bo7IxD03mQBfZTeiq3PVEorsiZwqYupUh6al+l"
@"A0C+9hv/6VBo1x/MCo7U8oSqvfk9l+SpaVvRVFc1raq/tT4arK3MWWZ6XVI0hxiW01lfvqyZmbISxSdk3RD+4Te9KKbmPwKdjm5c"
@"ef7/yyUZsJUA6AjC5Q5IgEEyCUQIQKYcMEVAFAEoJQHWNABCACkIRJgAsgNAVgKhbqx0qPmp0i/8s8+Kv/cPtOXW8t2ZwDEAiGaz"
@"qWazwN2rZy1D0ceIRmcxIQJ3bEiaNRCGAMIpyEQCLDGIkABQb9diw53SegIIkCIAYwDOATBCwEFAwjgIJoAoFFAEENoRyDevT1IV"
@"gDz5lu0QIazIslyt7UypxHyhVdkwASDYQw6338SO3VYYD8kag+AOL/RuvmK0unoxIzN+AAnFy2r5FWtszK/X1zJ22821arVCq7Wz"
@"v95sjcqynMRRWDAtq8HAcDhjSAjE05a5KiuqjwUWsYiVOArN0PMtPwgMub1zWJZkX1f0aq40fkswkggRijBKVBGDolEjdNyW6nba"
@"aRYnkpHWbcvKNiVQIsZjDXgoK5rSAE0BJpgi4kiVFRRRLPkJ4zRMkM95IicsMjRJAyJLOEY45uAbLIZUZ7s+3a5KcSqfrlMeCNvz"
@"sggjTFWDGJLKyqMTOzzmcsj8jCYrrqQqL1npTNtAqq2xEEu6TFgQ5VqXnz2Ck0hTD594ETsdAzQeiLX1XCYIJpPVxZOu3T4RrVwe"
@"CUwTRBAjt9OGDMFQSJt+a2r/qvfYez5/5C3f8/GNV7/69obrCSWVeWHfzL4zlKu3Hn/zOzsAgJaXlyXOuTQ3N+fecSPRqVOnoLW8"
@"nE7ALmMJsgzjLHNdQ1KSNGXMTOWL2+XZI2dBpx5NKLiuk9vcuX7kyvmvPRxurR7TbftofmLuG6WH3/6s63WQvbV5cOfKpVNmKrNj"
@"pDMZniTYbjenJCxRYdFNRQiefvSprznVnQVx+aWniaS+D+nWWnLu7NP6+vW3R4jpVFKAYA6i4QBEHLBEAasIUjIDhgE4A/BcAD1v"
@"cTY11SCqruMk1nnH9qP05FI8Pv97wcjk8/Gl8yfEZ/6zAQDhTMZl1y++eqigWsu0VKJhGFKAsiffuviXohuXf1oKPRPaNR5DJIQu"
@"YeaGmMUMkjgGHiEACQAhdFt4AQAJdPvfBAAwAoIxQCJuV5JhAgLdEYREgOAAScQhqjaEDIIaLAmVXK5mBN5hP3a9RGV0SCRZDGCj"
@"Afh23q1eJIo9P4feiw5vbJzRHcfKFs08IRlxM5OZrHPOaWX52gRj0T7OhYYx02RFSTLp3E2qSEQi2I/j0CwVxm8iBIlEiR/ECVFk"
@"NUZYYOIHeswAUllzYyZVakQi5G4UCVVRYs0yosDxrHYQ6jhmJk6Y7MYRA0LC4sjYiq6nokj4Co9imvi+FsW+JSESSIpeJTr1EiZU"
@"iOMsVXCkSJYNFKDZaBRc284KRJ04EgxRhCnjWLUyERacp1Pcx0hNmOCRbmWRrqfqCccelqUoSXyUIBFpRGOUguIzTGjYyep+aCn1"
@"haNQq83uNOup2HVnU+MTL5HDx7+K2q0MatRUlkt5IgrLkqzhaPnqB8L1pREAAUVMoV3fBFoauyA/dOhmc2T6YufQgzoAqlO3DgFL"
@"5pgQlx544MQfFaYOrd6LSs7MzCR3ZgeLO5QwANDJEiUqScyUIyocMNSAMmEKxDBw7BQKk62YUhYHHStJEhL6jiTiWC9nrBQ296+a"
@"ufFnlfLsDVM2V2Hfwc5mdPYFybSKIg5SiiWbYURyWX20FnFhoCjOun5Hsm9VRkltc1rPltbkOHwWadoGmpxPhWs336wiMJCWBpIa"
@"gzBcBqFEgLEAhDkgjIBzAXU7ATVGoBJFJOnRiyKdWyGpbMcHejUemxX2D/30Z+cBOgDwcnXlao42Fz17OzQoYvP5iYl2rVFR8fjs"
@"BgBIvFU7qVTXD7NmE+KtRWB+XaCIA2Ic4phAlHAQggAGBBQIgLhtcQEJAESAYAFCIADBQSAEiGCAGABhDJKpQdxJABAHSZcB5veF"
@"iawozqvfeCxtpneaQqCAxY4sZ9mQ1VRoQDvq7k43NKCF8A0xN737w9LSUiYI3BRCqJUdGwsAIOacq5VbV+eDxJuHOMYx55hzjhRF"
@"9XVZFYwDF3LIDUPbSVtWLUkiCVESq6oiiYRJYcxkXZaTRCCOKMZYp07JtHwAhNodm4YAmKlKoAEIhj2CNDWWsekAUPDa9ZF6ZyVL"
@"VcXFQAQIIVKp3Ha9tmUBUSWIkWGlLCdMREVXlUCmOAJdB9ePOl7AsoETYRc7smamgiQM0jSVbeiyEYAUA+c4wUISPEmwqhIsKGG6"
@"JvuKlI9cHoecM4YQxlqlXpAa608Ha2tHdpYWH4x8vwxRmJXGxj+tnXrL50WzmqP50k2/NG7z0FEiYmjhM7/z4biyPpJwIeSVNcSd"
@"NkvNH/zV5Q/+tWc7ZjobtGqaBeHM2OjEpaWla49qpnUpVzr4H+eOPdy40+d87yaxOz/f1tDtdsZh/ihSNcQ5jTVGwlAKgIuERQkz"
@"iERREnASQ8cghHBGgFNVd/LprKvK6iLKFJZSqeIaAEQYY845x7/+qU8Fp0+fvldxaO12W21vbamdxC8yNx4L3U4GFD32zJytFUa/"
@"GnCBBZL3F3ZW6lZ9LYssCxKKgI1PgGSZEK+tQJhg4IYJhiJBQhhkTAkk3STQrr0N+3a1lshf8R56x6+hB09m5FsXS21TkSob27MC"
@"Y27EI2tThx5yP/G7v3H45Ze+8f4TJ970a7M3rzzilkcVsrOZY54HweYyYLcGOAgQ8xhEwuCxJzDiCAhCQAgAlhhwjkAQAgjfLuPk"
@"DAFwDgRhQJQARwCxy0DKKEBkAr7vAVExYJlCQilChAZElajb7BR1zdyaKRzyN9pX+XcY4w5TJ42GqOR6fbQKkWU5GhubWb97gdby"
@"ctoDKDvt+gHf7cwAAsVIZ65m8mO3UqbWCeIgw8NYMTKZRUEw44Gf4QzyMiIxV4RDMfGprAPjEU7pOsOS4icskOutmBi6FiqqilzP"
@"kxgHhXEueb5nJlEkG1YaIAkUCUuEYeTGfqDXqpsHWs2m1Wm1RkbHxzdHJ+dfyuYKy2bKauUpckAvuHfavfDMAeICZJfuxE5Jq9XS"
@"1xcuWCwMkZ9JJXIiKWlN5oJJsa4miesF2CiVsOd54NUcxCcnmQVA4nZtIrjy9b/SvnH53c52ZYJ1OgYqlHxzZt/L+vTBm/zqq99D"
@"StPPhmYmjEXiRSvV4/Grz/9dsrl8ijLOxeXLWMEkivcd/uXR3/vGv7j0kV//Meq1EpNIRFP1iuf7bU6QUm+3/+uP/dBPNgakJQQA"
@"4ACCbGBvlxImNMXIr0oK4oGdmDxoZyWZUMGE1onqBQQ4AgqQJLEMPFGYoDuSblw2MyObd2l2+W1SP3GHdhWJb/VfB+l0Okyn000A"
@"2AKAG3DykZfOnXvpcae6c9htVS3udjI6T1roiXd8Irjx6lvx0tWHBSOIIAq+H0GiWRBiDUojWWBRAoZCwC2PnQlm5r+ILLMtbG8c"
@"OPHH3v/BwFu/gZ0wTrUTrlFFFkjT65Nz8/WNjZsmoVjCsrowETQm8a3X/k9+7qsp2NqaTaIEkKoBRCaIkAFPAEKPAo8EaEhAQgQw"
@"CreBM4IAywiYiG9bXIkAMASA8G3giiOgFgWsSxC7ESRhCFpBBpAACGdBlM5cJ9nRi7y+diibL1wBE4A42eA7KMzoNb1BdGmOgUGs"
@"N6/HwGO3rS4AgKiurJQ5jrSd1YXjLBH7UqnUjVQmc8MozW2bYAKYNtdAawMgVKnUJLCDAiUkLRlaW5JVR1KMDjKzVSOO/TpjXGNu"
@"Eakasd2OxaNQ7TDhYM4lNw7ToeenKKWxhDEyC9kKAIV2u1KqVLYOCYR42so0ABBlQmQjzitjk/NfN9LpyloY6cniCmRkKo2NIMRj"
@"RTHLZgcgG7UBVAnq2R3I12cymSDzyFt9AEgwoYyzRO8AaNSra2GTZYTdGvNXF0eJrLeQ2xxDV79aakeJzdcX3xo2qk87zWaBIJyQ"
@"0akNbmbrGiBOlq+cSg6d+t26IrtyvWnGoXOAbt36gNLanMKrixAtrGJN1wR++OF/Ufi3n/2n18+ezeZGJquaIddqlZ2ncrni+UZ1"
@"c1bTU7/1nh/6mbUeHV+vA4rPPfccefjw4bwT14ssigwAAK9dG3EwHpNEKAWur4ce7mjpQg1LhLQb25NJYBc1M72askrnSvNH1wEg"
@"5N9i4oR+FXSnT5++lzklBIB4bGz2+apknq2uXJ3gSD6SPfKgZwd+1rj40jvyioISjCH2ophHXKrHFLLTZSAyhnqzycPAR5BhMf27"
@"//xzku+FlcUb04qibiuNtXRte2s6jgUeHZ9ajBKZcCTI4vXX5iFh6IGHHv1CeXKqRl975dGkVS/C5sa+eKcKvLEFyPcAxRwgUUAg"
@"AirhmBsImM8hiQQQgSDBGLACwHEMjCZAtNs12SjCIBJ0O+5VJCCqBEhwYFEMck4CxaAgRQnETkew4vSX+cmnrsqL/+3oSLl8w7a3"
@"+MbGZjTEQPReqaVeI4CgR199v2EDr1vg1y+6uHh2UiOqWVm7tT+O+aShGZfL5fkX0hOTtfV1pptjgACs+O4HcO5SIIHKgEZUcMox"
@"T0wrVwNdbwBAnAdAAPkYHMdq2FtlzpMMkiOdxZywMDAlSmIEiZQwQfxmsxx4QSoJXUsimIg4ShEctfTSyIVYUm498eM/+/W43TYr"
@"v/Wr7yVbSylanvyj/X/3l6+Et64eTRZe/dFYM1YFFp4ShjrRDGMGoS3P7hRQHGSlTP4S/+Yn/Phzv3NS4YmHs/lvRvMPrMFIvh4R"
@"RSYvfu77YevWe4OEZaPA10kYSlHCAHkOICtrSwgpsl0dx8gLxZFT//e6lavLnpvlikjMlatPos2l4+HZl0vJhWugygpohw9+rP3T"
@"f+efIIxZq9lk5o621ezUSkePPfByvd1KsIxefNu7fmytzwweAADeXrucPX5ocsz1GyZGnMiSWQtFLN2WboQih/N2q0PVlC6B1yw7"
@"HY9wlPjm+Nxzc3PHlxDCDkBPcvuuiuMe+tXXCQtGRkZchJAjhKisCnHZ2djQ9criPDPMpKPOXwoUdSnmgON6+3tpRmP42LGmG0Q4"
@"8pYYH7e45tqT7gvPTsj791e9WmWuEUYj46Xiy7KhtTUsMZWoyc3Fa9NUgAJIaPmR8kXCsddoVFMGEpjYdg6SBJhnQ+J2QIQh4BCA"
@"EBlIzgAMHBDGEK42ge9EQPMUkIwgCTkwxoBYBIR0O6WEGAYeAlBNAqprQBGGOE4gESEoCgU6M78lVN2NZw9+QX/7D375zBc+8YhI"
@"gvqhgydW4kSOXs8C7C1t1KvOYlD6qV/jw7di4Ds0rkSSSk5t/dIsxXQ0PVb8Klbci9bYWMg50wAgvMvRfBf4OnPmjCiX00JhiQ8x"
@"9vMTxRsAurMLXQs9HOZAQij2YiNxQwVT2SeS4iOM6craymSn05jO54sbpdLI9WJ+fjHY2ayF1c0ZudHI08CXPYZ2kn/9939Q9xpP"
@"7A/8x1jQyiS3dn5i++c/dL710Js/oZmmThubPxpfvXQyWV9X6excBU3PbtJWc5T5dgEyuU1GJE+062NY1W2cLbxP2Vy6xTpNXWxt"
@"HQ9Wlw7Zq+tqyABAoWCZKqTSKR+n03EsQA2dFsJTU6+yk2/9w2qqGBgURXEsc3LplR+WG2tv86+cn0iu3JApxwDTY9eaDz358+Mn"
@"3u0KIfC5c+eEV9uiI8VcHAu8pOemdw6deIvfpWnk3n+xbW9lGKgjvtNJqVhOBKUx082OAQAJ43IYeZqUzjh5RQ8Dv5MOE7BHp+c3"
@"86MzNQBwACC8p295Ly1sbygqEN9OcRTC+Dhz0nTZDt7+N7ziflJXFEN7/g+/L8gXIvHok1+JH3z0RXuzkna18iwZyUfcD4QHRI02"
@"qwVFVmxV1tHW2vJ0fmRq0bNbmht3VEvVO5pp8K215ePry0tv1g2rRZtKrZ4wY7I0epb4/juQbiApyEKUOMAgBCmTAVrMAqEYZDMF"
@"arkNcHURIAkBCQRxkwEXCIQAwICBpgqADASJxoAaukCTs02Wy22zS+dmoNPSyMEjTvLDP/770cGT561C6czyxYvEd9ql/QePfwEh"
@"hBYXF71Tp04NosrpVb/cj5Gjl0CLfsJ+14UG8eEPo+eeew5lJP9hxNGIlcn+0dzBR6r3CGIMAHy3Jp+YyOZIgvRCqnATMplOt0C9"
@"3W5nFGAaVTQ7jERLRjSOQt9kOKEby6sTG2srbx0ZG32tkC3ezJrGKiGoIXHJw0jSGVHNpHLz3XJ1cwQDOwzp1HmkaReC0ui61G6N"
@"mptLJ+NXn3sUMmPPhyff9AVirStsklJhpAIsK22BoCDqO2q4szUj5woOYrEpOs1S1KhOAKVPsoTJIghp7NiQeDaApIFaHAV9bLQT"
@"CoiCynZKzRZuGcdPXQrKU8sNpF/NpQyPM4hbm7dOZRAzo8DFpLoppRQJRDFTR48+/rcKf+efr4pnn6UAwDxvI+0B3y7MHLr5hS98"
@"ofMjP/IjbED9q+Q4TpoxpCm5ch3b1E24UBRFQVEUSVjFRLBEI0SNOGeJkZLCdHl0izk0zI5iBwDa9yra72Kx/d0vGexNE0eMmodO"
@"eCwEdT6f3fAL5ee8g8dmk/f8yG/6TqD4GTYXHrdiZKSrCWdmp9OaIXFS0Qw9AMGUwA3y18+/MqOomlcYHb01MjrmYEpD27UXTdWI"
@"UvlcaFgj9aBT6exsLL9Cby48ki+NpOV8MUQdW8GeCygOAakq4FzB9coTn6ECZDOVfm+ysS7zKARkdoChBGRTBooxyMURSArjTGu3"
@"SAKEJR/4S/8i0vUOuXH5n5GjR33xA3/5d5Px+VdxceLcZrsjIeruO/rAw99MlScbm5WKferUKdZHcHu13vYb09JrPM8w/FqAvsXx"
@"fBbfvBg8nMThIU1Lf27myMNb/UiwEULQ3tgoJsLXsmNzFYRQtPv1GGOxvLycTStKNuG+wnms+m6QD/wgFcWhWa/XirXa5gOlkcnz"
@"B48cfUVJ6GY6nNpAB1DYOHMmzTqbD+M42BdZqXNKtRLE7foJ2TAOyFjI3Myu+evro3Tjxtskt3MyXlyRAjtc9jV1Wy3my2oSZZBl"
@"ujyMaNKxs25lWwu9kDFTE0hXCBgGUlNpQFEo7J0qYCQQiiIQqgqmaQoLCYaIxIzjj/whft+Pfsr1O1InjDZSM/O12HWhslOdyfrt"
@"48qtC2+nS9cfVM+8lBVNWzgnH/y58n/68q8Ixu6dWkFeLwfsrlXxt1ykTqqzUS+ALASjaoAQxhgzmflC5ZTEuq66wmUJAIBe0LHn"
@"AWeMxUmSRO1sNpwBCDHGoke8O3SjeFf3rd1OBUE7yy0jBN+DOBEKAWx6oZvigZNGnp2liMtcS287nfqEX69NR0Fg6tmRVSQRpxMk"
@"ituxR2VNdUBSbCKY1G40xnPjE9dUJPBOtWYiiYazU1NbjXpVuXTu3OyNawsHJFUxxiYnNmcNrXJSJ3lMqY5dV6Hrtz4oGg2q8kQN"
@"Dxz/iv+z/+BvoahJ8B/9/vvkC1//+zQMKHSagCJfBLJRjW0vxONT2/SRN18glfUR8P0x/thbfi88d2ZOatYfjp54+2f8/ccuB5HY"
@"qtYrI+mUFU/v239Fd/JtKEGwKxXEe5RFDiuEwxC6D6yFvhsDi+3tbE6jLWBK6vmXzl/buVcYd3VMgBBCWVu7UXBRWyqPHlq7Z5SI"
@"uFd42+12QYgg6/uhFjl+FmNB2e3pcVDbro54vjNZLo2slsfLK6X0yC0wjJ079J4EIdy+dOni16Ybq9WcXr4F3/duBgAr0cuffz92"
@"2vsRITmsk1kw0gWiG9tBtT4dLSzOk7Y9H+gKeBgD4zzPZBUgVwBsZSDhbdJc2QKqUUgbGjhMgIgTJMIA5HQKqIRBDwPQWYSSo6cW"
@"+IMPfwO97d1/ZPtxDXKjG2krJRPf1pqub5imJcmVWwjXd47IgWdh2wc4eOBrI//hC/8efh3vdp3iHoQI934RALAaDVvPZUodsO0O"
@"FCnudGQZuS7GesJCH4Walk1A+1Y8pOuQIIQSAYCyd1JQ9whvP/qXQXW791YIyc3mZin2opyaBDrB3BeMxAQlGCIQMlU9jgMj1tJ2"
@"jDmLfT/t+YFsZvNbJpUjTPW6krG2pVZj0pKwbrfqhditp62RmQWP4tKtCy9/f7FQXFLMTKNt2/yTn/zDfVcvXvqriYDW+OjY1pHj"
@"x196x/ve/3FiWGHbbcjJTjttpS0nPPNcU8SMwpWLT4ncyPMUOknQakvJ29/7dUzpL3BKQoSFKfzI5w8/uekb+YhoxMGqGVDZ4Nhr"
@"y1F9WxOFiRsVxfict7mVbly9phnZgqsCnBudfMzTdXCRgeIeo3MHDebrF7KI7+A13wZiIQCQaCxLyujc1Uzmljt14EP3ahpx79S8"
@"zc3NnCQFOU1wp1B+XXjfUDLGOUf1+poivDjjOZ2sQFxBMceIkrhjt82E+aV0OrVtajRUBArAMGr3XutO7BYjdOyCs3NlVFm8eAxQ"
@"rAmr6EOu9Bppbs9IuuEn2fQm1CoHDMuMk0xW9vwQqCyBhwBEgoD5HqD1FaCKDAqVoSghgDACmTPwwgSIqgHNZiBlqWAqCKA0ktgT"
@"+6+hpz74H7WpyRdDlrTl4lTL85oWjWLccBwAgjKZkcJG8/nVvzIa2MW40QpFJsWt73nvryOEgl/8xV/sRQLYrXAdLyws0FwOlHw+"
@"HeZy420AEGAYHAAglbr7H4BM5lvUp/fGV31c5W5IqBjCEt9rTWTX3cngiNAwjGSkagHlOAEUI4hAhLGveX4Mkd0BjAThSWyGrp/H"
@"wGilujoFhARmtiSxneVDtY31o0ng5EeKpQ1JcLFy63JmZ2cr12q1joyMTbym6uaVGBBvNpr/0MxY5Mm3PP1HBw4duqJKku3VahJq"
@"d9TIa+W2K1tTGysJpZlyVZdkJz2x76w+Or3KVzbzQCnwOKCVk0/enJ7btymD3LEBzJe++Mlj00UbDMvUMW7IvuCs06zrmNLq+Mzk"
@"pbVPPkeduP2kks0iqd1wnnzvBzfvnvt7RucCDB6VAkMQ2t0vGUDXZgbUbre1/MRE43Z956luQ53w7dfuUD2KkszY3BpCyEcI7UY3"
@"xS6rvVOPVtI8iSYACGBZDlqNxgQRiZbO5HYoRVySaJIIvokQinsweZBOpxMlzLtJovo4Eu4YqlfneGN7H69V9omdrSPctlM0DOXM"
@"WAlwxoCAJUB8HyLHBQICdIyAShJEUQSKLgFjGBSZAlUIEImCVUgJZaQcetmRejx/5FU6PXdJKpauhKrRkiQzYs2mlHA7hSTdZ567"
@"L1ueWWlurk5hCWtYktrCaaXRkaO34OjjL92D4vYa+LY7TqL79+8nAODf42Z3taA9pmLczzgYBIOHuL2e9jAM4lVqjqZphAkuBOWc"
@"gYS5j0EVkhAKJlTNpBwWM3Bb1ZQQ3JclOZDKU61Wdfvg8o1zP+w2G5Ox76YK+dLldGH8vJbN1poXXn1v5Hv7jp14+KNTcwe/NnP0"
@"0Zdf+9rXSDZd+D+PHDqQN0yzc2txKa0ROoeY92bEYj3wg5ztulnPj3CqULg5PrnvgjE6WW85rkwUIvHAx0nElWq1lvvcH/3hY9cu"
@"XoR0Nj2jmYahPP30b86XygsJkxzOmBzClv/wibe1hRD43T/xE/wj/+1XrxfyuYlsebTXyM9+Qoe7VFUN4wb3834GFoxQAIAwDONd"
@"hF3dpq4xgFKSmbk9jaFPWuJeq4AgFEIAETxJNMdrWzevX/qebCpdyY2M3jRT5qIkq7dmkLXYjQBAiBsKAOipdlu0odOWqjsltHrt"
@"XSj0SiA4RYIriEqRSGKa8BgSzCFKWUBUFaQwgrjRADWKgSMEbhAAJSGoKgXN1EHWdcAYA0qlWLzv0FprbPaVaPzAl8zy6CpCwoXS"
@"yJqCIpzYLr9x87X5ffsPNptBu2AWSmtCBIzmJlrZuYNfCjaWThDDQLDvyHPw0FMr98xM70cZei9xQnznG/ZILTo0d3Afy4F3xXW7"
@"LTZuNpsaQJhWNZEO7CAtMGYRghASwgVjRAZFUAVHlChJx+2Q3MjEJiCEq2tLk1tL1x9njGUkSXFSqfQtvVgIDN1sEgoksndmSuNT"
@"F8Zm5y8YpZGrljF+9uzZs/apt7yFPfTWt/4BAMCZM0I6dQrgM5/5XdNud4oyE+nQdUa9wNeLk/vXSuXyDpJMxfdYgNQI5VCxHSgB"
@"1iyaLFxbVALX+Uv1+vb3IgTnZw8c+p359NiL4+P7vLtnbXZ29q53iQGAnzxxwvYiNaA2c+4MPRA9mg9EnxbAYQSw/7zr7iN8unpK"
@"9OzZs+jUqVMhfPuM092WgsPeBjXdMaAo2lq66nOcaF7oK4LHNwzdXJY03U9nM5+bO/zoQhfeZQRwGgBOI7DNlFtfmAAhuGrbY2Lx"
@"4k8h3ykyp1MilEZJHOP2Tk1B21XMO20IWy0Ikgj0fOF2G1sSAzZNYeayCOt6QiUSIgAJKI6EKvvctIK6mq3WC1PPWQ8+9onU6Gwt"
@"9tqUWlpd8wEJFSfLqxdGs6m8Ut1an06lcpVSeXx7dfvmPpJLu6jTziFEdDQ2EYjixGcQQvEudLnfZEa2B64kGNJF3mu66F4Ardtr"
@"WK1WC0qlElEUKqtKthP4Ta4IISJCKJFlpgIgVU7F9XY1JWIQEWEJ8/0soTLOlcZv1RpVM2WYlfFchtqOXWguX3uLLWKa2n/iGdPA"
@"CiZ0e2x+/zcQyjTvrt09a5jcOR/NO9/9H3IXIwwA/Os73wD/z++/gSXmblyLEEq+9IlPjNiOeECW6Y25Uw91vlXROnAcSr/hfbiH"
@"94UHdCcNavz/Vgx86tSpboXUu6eioUFMHd0e4M4Cbey88nxLAEtOveW9L3DGrm9tLZmjo7PrvWh3AE7jNQBpElOKHUdjtVtzwmk+"
@"gv1OOQpjM1aNihcxYftuXtZTS+Lo6Gs48E2xvXGAtFsZoBRoJhWXPFcRUYCkUsmB+YNnEpkGMlUcJslxIKn2mhvylpa+vu/Y4y9x"
@"wpP62lKeEhzMjUz4wLelnXrHTBvGCMeIqVppU8tP1re314thKPQx13UFwjkcRzHN5a+rT77r3ACtPLC3E3rPpBUDFKgY0MbWr9IH"
@"erS2IQAg+/fvF5cvX3aOHj3qAQANRJO2Ay0ulyhubkbZRGPpdm1L8b2WxRDCzBNq7Hm6oumNwsTYq+PxsbC1s3i8E3iTBooxyaXW"
@"hDXyous6xdzY1DV538mXEELNXnH8vb8/ffo0On37f3rGn90IGU+fPo1Of/t7ACEkPvKRj+DRUT391S99dhJjsZ9ycfnoQw/d6rI2"
@"9xJe8D5C1k1wuzUy8C61zmiAQkC9XOjdOapeo0LFXrU7QkisXn9tlFKKsuW5rwvOASFUB4B6j1Etdx9Cyl958Thz2sdhe+M4Ddr7"
@"CKKJ7Udx2/aeceYf+pg6PjqTJGFWTWWSTqM+7rmdjB7GZ4qxkzCnMyd0DTHbJpHnmlF+9Eo0MrYWp/N1CQnc6ThRRLXlwrG59ohC"
@"qN/xQXixJkuhbciliuNsS50dV4mC1gHZStlblfXM/vKELamCe1yYkqZ0pNaGACvbDgV0RLp4FsozG3tgYOBDruOgpm48xLW6ufGD"
@"FLIC9TqBfJ4DQFAul/W1m5dLAvFMGEUUKO6Y5lhdlqQ4CsJOBBJJ5TNtAAWYiHXhmy0i0zBBDLerm0dACDWnayGLoIWs7EZte2N6"
@"fGruDJYLFzIINYbNV++qEBs6bLj3fXct9AsvfGmcCLSPCFD1olYrju3/QrFYtO/hu+rn+u72XHYT3fE+hq1XsQYawluCXowcuz9U"
@"3GfwDbvQa+nq+effRCXl6tTUlD9MwT4AoO2zz88rYXDEX776ThYGNnLbVssN19wk/ocff/KDr/7S008nQohrNti6t7w974dJBzgv"
@"+xLB8on3vezdOj/v2Z2S/ND+a0oq60Scx4QFBMKISJjWRmd0W+KKZjt1LASNsCJ0UJA/NfVIrb26UIwaseo0KwfS+XxlY/nmfCpX"
@"WogxoRJowERsSEZuhde3JoTbsUi+2JEnD3wdIRyL2+hzr7GkvQQX9RFuPiQzg7gP5FN0UQB39z6CfB4AQGwtXRm34zCjMHXHpPIO"
@"MjE1zTFmmtkITEgMKFIAkDyvbiWNlh4GdtZ1g5ymajuSJiErbXZEMywyjm0HxV594fJj5fmjL2bG5s/801/5d1tDjqxBXVruhgk3"
@"3qDgPvKRj5C5idyDsqIqKrUW9x8/XkUIhUII1IesrlsWod+MI7RHnAJ1+YyhQKxeKYjd1ngvkPfrPFq3bl0Y8dvtd8Qo+ezJk0+3"
@"htkst3p1pLXRGOGvfeNv2xtLT0mENhBVv/wVd//pn/mln/GWli6V7VrzARGHdSOdsxHjBxRZCxJI4OKrL78nly8uHz315lc6kSek"
@"xEdUqAxJkocU7ihKJnaSuu5X2rKppTtaXuW27alqAK1MOi2qSXNETqi1s3T9uCwpHZJOr+9sbMyMHT60pChqxW/buue2Z8aOHrso"
@"vv78e9j1s3+VStTVH37076Gj77i8Oxd+HxVOgzZ5GK4k3OOwoz7WuSu6vbCwIBMSZObmRlxoK1IHOZhSReFcTRhjCXZdjFIYUwq6"
@"50UGShgNgpASAQoCEUiEpb1me0wQHLerm6Pcru+XTKuVmj7xxdHZw99ACCV9zkSve8c9CimgB37z+jVOnz4N3/vOJx9VLTk8ceKp"
@"13qHcG/Yl7vChKH7QLI9kbEP+dqh3kP7uAh7mUTe1V9HiKiGkXlt5sCxTg+y+N3XxH7dHjevvfaXm5vLHzQ07Zw0c+gZnsp/7Gfe"
@"9SFPfOQjZHm52gpockvLyLGZMsedVku5du3ck7Xqzr44ComRzr6YgG1nAMCaHK2125ylAUQbOqjRaGgqikk6VfATSoVhyFHDKLXL"
@"nY7uduoTesJwbWvxkEKxUsznt3fimI7Mzq76tquVy3NefePMHJblBq1sZeMkKNJc6Sqh2AeS3u6RF0Q9QA3RB4zqpbUHzd5BA6x6"
@"t1SI6HponnuOXC4W8VEAsSA65q0L7kOGngmITtsIYk9IASOMyxEGwInsklgITTM7seOpusRTkR8SJkQm9rx0LFAIdnMkrm09ki6N"
@"XVFHxs/H1Lw4QHh7uZuoi7fY7XneIAAIIX7phWfnEyTEgw++7dyAUtZu4STu83nDYhrdLHSv/RzKeNI9uGa9NJPoAT6Q5eXl7ZkD"
@"M/GAWOB1q+G/8sqoXlv4QbtZO5EamfgmGp34qiDKq0vf88FlITgGADGLUPD1q1+vzuRnRpevXpo+/+qLf6nd7jyAWJw58eiTP/f0"
@"m99/sVnbCKx83nHdQOkkTbntJhkWxCYhOIFUtkNV08talg8A2Gw2Sy2/k6eek4sDz6AgrLSmOW4kJKrKLSKIrClSrdls6gwnWo6T"
@"iK8vv5kkkZWY6cssDgPl4KnWkNU0w8RwqI+1RD1AENElFkNDuuAAAPxOTh8WF8+mjLm5fEkT/lanM4Y6MCGrSkvBRoPGlElpLRSc"
@"JxF3WAwAFpMSTVWTaqOV4iJSFSxEghhmSaJSSmIcxrrnOON6YeICSeVXy6NHXkKpVGOAQu/3Mx8y1fZtZ+zMmTMSliDludGFu/UF"
@"Pdzifkq3H1tGP6Hsla673yq5nhZYDKjigR7xRzeNhWZmZqJhCwucc18/gmor38ta1WkuGCL7j/1nkitdMx947HIBIcaFwJcvX6aX"
@"zr4wlZJ01bIMN2Wmr84fOPwMFuLzWxsrjxmG2fYlHkRGQpfXl6YEFmmOOQHGFVnV64aS2ckVx20AIOBWrSBmCueBprqtAkoSDVMk"
@"W4occaq2JFl2A0qZ3WoW98/v215c3ShDLISsxpqIIhN7djoxckuCsm2EcS9rsteCgEGN3v2AqjcUYAy4Jrp8+TLNZrPUMJi6cuGC"
@"WLryakowVmxHa1qjVRs3TUPOjUy+jFWdcsF5QGksAYgQYyJbhYAKwXWEcBB1VEkGo93o6A3P0Q3TAE1THBYJyphdIEZ2icgQWCPF"
@"F8Gyml1CDdED+RX3Y5V2rwVCWKxcOG+CitqHj58K7qkc3K34+o3NHVYuUA+PYS/VWMOmB7ta4G7xFR7iJnu54v0OGQAAWgOQsr5/"
@"NKYSAKHtVC5TrY8c+PrUoUN3yysJAPAMzljqtCnn9ZRdc1oakWludt+hRZUg78CxYwuCY7Z58/wxwRIDI8oVw9gUlAok1I3x2dka"
@"QD2u19csEnNZlswYhB9pjl8mGBM/YRL2mqMuF4mkGkRTUBx12iOIEtf3fdGpb08bmewOQtzEwElsty3JLEaMQw2E2EvcMygm7ZXI"
@"HzYvPKi3FAEALC8v08nJjIFchJEvITWjpQI3zoRuZzpkbEbRtZqeSV8xTVNEADEXWMicM1e2YyYUFjkRpGSuVjqRYZoI1bZ3MjyO"
@"NZmqEHkxVxWdg4gFSeWXcNAuyQpdzY0dWf793/998qEPfaifdUNDhCL9wo0u6yQg1nVJitv+3cEEPc7uoJTbsDng+52ZNEhJv4Fq"
@"hw5ARqELRN7Lh0d9Hpj3i9UmAQKvMPICCv081nTOUqP/burQoco9FV8CAEhmSpIw1t3FtZURxFgmCt10s1YZVxUaECxHQeBmUlam"
@"Kml6Q8mWVixLqRmGErZaQgB0iFcHS9dN4rp2KKlcSHaUY1xIvu9pJHaKDtA4inxDdToGS6VkjOH/396XxciRXdnd92LLjIjcKrNW"
@"FvetW91iS021pqXheFozAwxsQ2PDgmZs+MeAYRvwv3+tHgP+85/t+TEMeBnYcLcMC/AG28BIM2hNq1uitibV7C42WQtrz6zcY4/3"
@"/NFVVDIYb4nMLLJIRvyQVZWZERnxzr3n3nfvuaqum71Ot28GYWAtzlTaUas5p8ehQhUcBSQo6NX5exLGSyZxhROxqqy3YfWdshYA"
@"BgA4d+4c6XRWY8Wu47jTiUIcYlo0nKXSxVtUVX5WKZfiXhjpKAgVnZLYo4QQHUXxwIhVVdU07FlDN8S2bUB/2C2qqkIDCihE4NQq"
@"JS+OsR7SUNWJHsea6i/YZz6ilCaHg1EBA5FhH8DYznlkb3hl5WfUVx6W61IQK2GkgVVUcAESFFmG/suAXAWAWOXsFaZ9MZmUOsi6"
@"fxiZDzO888NFjQanqVX60H7r2yv0O/8UH27YPywqsJCiNtvdogak0O52lkgYaeVqdZO4fmXQa58zivaBYVn7VqW8YZSMlmXpXq+H"
@"FD3uFRzHRAh5qN+PNc2PKhr2KOg2kP3Vkur0Fnsk1sIQR6rnFLRTy/vdfn+WghKUbau9t7V2vj6/sOL1uzYNvbJJEcG1xseKjrt2"
@"aaE9RuYxWVIpEyuDYEsobUsi7VnEh5M2cLV6rt8EMBulElQAVuHz6jAdAHBz8/4yImEl0k2vgHRHUQKf0gLSNE+nNKSRYrpKhDEl"
@"xCjopkcI1RQcEN0sBtQPzH6/WbEKpV1Ce/Oqov4CnTrlpIQZrMKhZAyatSTxse9eKi06QRDogjU+ClzWnq/MXnuWjDSSDIlG/64d"
@"5i2IekgpstwQMkJD0jwt5uxhPla8gRAi+x+/V4Khu0Bnl/7SAu0Xh51Ij9ysLdhSdAfsyBks7u/sXTEKxX55bnY3opEWOY5hVauf"
@"VmYXb9fsuV2z0egDAHacphVFWAnBJOrgwBg4w5KmVUEtFjw3UkO099kXVLd/vu04Ni3aHeR0qlZj/o6HDRLHHsIFdeD5wyIgbMzO"
@"nLrXbq5f0QAAuUMLF6u3oKB8hl59NWA0dMhuLaTelwwFNJSxV8q2miOtcY3PmygoAOjNZtPQNE0Fr1ujxJ2HmCgo1HwdW4GmKOAj"
@"D8WxHjUMI4QSQm4bCgj3wyiONF0tuBSQGXlOpd91yqDhAMBtIEVpzV95Y1UkHSSxpSKaTZ2W3Hv4ms3NzeDChQsqQ8tKNBqFtx+b"
@"detQJpfBSyorhxiMHtLjkfpRVtbzkUznCHgJJ5YQJQEevrVA6BnQ7C2tWt6AV9/YSdtTrgyDst9rLW/tbJy3rfKD2eXT6wAxkDBS"
@"dMteO3Xli+9XGmc2Q01znVar7LQc2zQbnq6HgUY92/VQoV5c7BUMze35PvUH+4t02D+z2e7XgIQF0txf0u3yrjK3tDuIQg2pNNBM"
@"+6Db6Z4xLbsFKMCGoYMVhYjEoeoZxUEYVj4Zc68XS8SuSOJ9o+8ngkVAU7ZkHhrdVqulNRoNMMCf8X13qdfp1psH3VIcBDoyfewC"
@"UEoL1DQBBsjBTqujA7jgGTrBBdtVqRq7kV/wHdcoVMstQ0MYSGRYC6duI4RIxpidF6aNtd96/fr1qFarBe+++y6vR5py9sUhhTXJ"
@"5B1Y3xdJstTHrvMIvI8siBEQI4n4I0tRAd8ZfPqJEVFdi+vVNV2pJ9sKf93Z5CDUae4t23apXVpa2FMwCgtG0bXLlb3lKy9/pKrI"
@"ARsg1mMbmSZ2wUX7Dz6rY6yq5capdqFsOy23Wx72BmWFqBpt7Zzb7w9mtZnaOvJCVYtjo3Fq6UE3CFRCqIJse3vQbM3SOLYMs9R2"
@"3GFFi0JDGfTrgaLshhS6jd/8TVeyEAAYxpB1j2hKIgsJvEBavIZSXpNqmOv1erh775752d27Z7cfbJ4PQ4KtWqljmEXH8zxQwlAr"
@"IoRd8DBCCNGCEQMgBB4ACkLcD7rlMKSqXm7sE98txd6wHGuNn1Yqyy3JUknEMTbjbsklf/ZHEmiyIQ1lPBuZrR4eSCnneyPWs0II"
@"xcxtpASdFlk9KsHVhZ+zZfWU6kx136xf6fBuxEGr2+g09y8unL7w0wLWfdcblgDjOBo6lud5EIY+NQbELpb1KAj6mkZCBVftLqUE"
@"/+Lme1cKBRUsc75fNFBE2puvtIZBQ6k0PoJhd1azK91qrbbeRGpAcKiUq6Xd4dC1vX73pYXlpduaqoShE9pGFGuxOzRDq7wZ6+bG"
@"SDGCKAZKi/XSihJkqRdiLKiHn7O6uqqbpqn6vh+fPn06TmFFamd1tdhFbhH5UbG22OhvNjcumKpqz56a+wxABQ9pQRTFqqVrFRLT"
@"gBrDvhqWHKsCMNzzdSgVaHjgaL7TmwESgW0XO16/uxQGg4ppzf5s+fLlewLwZplEgCC7DJBsToJV3yBqJsHArwgTJSKphCFDI56X"
@"goiSpbxIFIcRzs0VNkQsLc1Rs37l4JAWPCbEhhAizWbTimL/fKlc3Qncft3tNRcQiRUEiksxjosIYU3TdUopGQycgu7EUXn21L7v"
@"B+rO3Xsv24ZNq43lnhoPZ4bNzStOEEel+sxKsLl+VYmCRml25n7bLu37PsG6bvf7+y2zs9e8aJXtpq5ixyVBoQAAeNCqxYj0FXvu"
@"g8XXv/6AoeeMEvvjrO8vW03Fyl5Sxv1FAIB+/OMfhxsbG/4heGFlZQWPeGFla2tLUeq6aqpGSS+XCIANl84vN2fmltYcLyhHoV/S"
@"UYz9IDR84seKHvXiruKrqqo7rchUdL3Y6fTsABxLK5ccrWh7/YPm6SBwjJm5cz9avvLqrQm3UICTSB3noBLApYmdABnHJON5Zc7N"
@"S16lglcm2YEkYlzEodK8vbOj16iH2c/0C0SI7q+tLfmBc44it+r2BzPDQb+CqNo6c+ULv/JDp4iR7pfMSrsf9lWd6LGmKL4XdWpO"
@"z7eKpZk+QACdg+5ZFLuWrZtbVFFpd+POW2WghXJ1dq1tV3d9FCPLML3eQbOws7P9hbMXr35Mo4hUK7XtEEJU2du+5rS2zitaYctX"
@"Z//z7I0byc4VlEKtWHWtWOB5kUTYwtqXT3oFnh6x1oWuXYFK3N/e1rt+52LsBybGOMYIhVhXA9MwD1BR6ZbLZTwcYtWyLOp1dgpD"
@"1ysio4AhGMCw59Qd11m0rMKeUandmf3XZ3fRHyMyMnea9ex5ni7rrN3MseQYvx/nmng7ArziFZ5TTafQaW8c2YdNszAoJYkCHFCn"
@"fbmYd0Mopai/tRVg3er5AQR21bq/1+kZGoRfKhZ0xwuGRugNzKhgBBpFSqTGQRQO65FHVduyPDfs1x3X1UqV8la1sOT13VZ5sHb/"
@"N2aMgqeZ5l4faw7R1LCslcLm/nr9/sqnN85cuPpBGEWqqRoHkaG55t7ORTrsLCGs+HHR/LChFI6qeUT0l9fVlaW/FwQ5ByqRxU5V"
@"WXGh4iuDHas3aJ+isVuhSEVB6KGCVerWytVmEMWGTrWae9DzXTcwOw/ay0hTg4JZPej320Y46M9pBSOo2JXbCxdfXgeAPrwNQN+m"
@"rLJP0X4pnRC4Mj3XyfwDBXZDSNr1oQkyybw+bJq2S8P7sqrwbqBHhNRERffJdL6IIkjtn5WWljqdTic6aPWcd195KfoHrlVb279d"
@"brc7mlEoOkqxWOwf7C4TBCHGehQQomKClSD0S6qq+HN2YxMVsDI42Kv1WlvXLLMYhprRGRiFoY5xbKkavvvpR5c+/tWtPzh/6cpf"
@"FvQioNBXiouNjt0elKnnzIfDzjxWtTul2vmP4fLliLPgkkmINO9HgF90AYIFKKJmNJG0SitdxBsbG2pVVc0gcuYojRcxBRxGERRN"
@"s2MahS2XUqpQoN7AKTlu92IUuFU/DGwcqkMnjCwSo6hWbdybPXVhGwCGh/vLiFNbgBhMBTIauHGAm7bmqIRBAYEzSkva8mrQRck5"
@"mdp1eQAzkltEQJNFJXAko5Ul1Wq1W61W4ZW330a33367T1r3P/I8Moegt/Dgs/tXwzgu1xfmNghxMQIIrWp13bBmDozPq7Fxt3Ow"
@"4PcPzoJuRD0FISAEmRQTZziofvTzn722u797eX7x1J2FxcVNo2xtK1gfmDEOiH9wye/1GzFon3VLi98rX7niJ/YSeY3bwImlaAYL"
@"jjgLiSUMnny/2m63tSiKTCUIVFqgVFFie7e1t4hVYitUp0apuG/TUksxTTcGF6lhaMR+ZOy0N19SwtDGWPEpYAc0dd+uVHYRsvdn"
@"5+dbR8m8RIkiZawhmSYEkPRoMuBL0yETAUTU0M9iFUSCXSBJo0N41DkTgEceAGbQkLSfsaS34CnbP5KsOZJB+UOMg+//z+/OHZDe"
@"b8UkbPiRZ5TLtQf+wClZpdJmpVZr6ljv0gBgGPdLvufOB8P+bBj4JYoQKeDCQNVVsrW1+tLW5uYXQ4Jbr772lf+hF1VSrtTWC1qx"
@"W7QXu7i9chaauy+Dgrbx0qvfO3/tWpsRUvCAxdJBYlFj2YYH1hZF8lwUAOKVlRW4fPly3G4DxKhpAXXAUoqBq6j7fadvV0vqvYXl"
@"pa2DzWEpdjsmKhSw44W2N+zXEUUDggthsWQNTKN0YFrV7d2Z3v45mPcxxjRFLfOx0kNB+14WIMs0umcZ5ckrO+WFKeP0fUsZDxFt"
@"lk5iCZJbowtT1FydNePIVb//b//hX1VpHP+jemN2VjP0LqHIoyS0Ti2f/9HS5au/CgZDHQZOzYn8gjMc1AMaF/zhoKxpKjUUzfOD"
@"WNne3bnkBY5Wqc1+ePHSF3eHTrtiFu12sWZ2MS4NzYN7y7C5/lthHB/EC2ffKb/0lWaGLRGeV5bpJ+XFTswGfE4GdPTnQn9rqwgl"
@"AEptihBCvu/rajQ0EEZYMfV+7OCSFwysMPSKQRBqgBCqlGZbAXhDXS+36/X6ENgKGRgkpuqlgAcJ8gZSChUCp5I8P4ZshRgiAzCV"
@"Bn8Zz5vZA/PorSA+yxrPpJUXHgXz9NatW3rgDP9JySqdj2Oy12/tnw3doPjSa6//ab2xuLu/sXEG61pIoqgUh4HlxaFJotjQjGKg"
@"Kjja3t65MOz35oql8i+++rt/889RFKnNVrtenWlsKQUc4kFgWAc/WwqaO38F1ML75m//rf+LMfYp/Q4GfmEFK7GRVMjIEu+lVQil"
@"JVhEvcGjgPGHGAMMwbLBgSFCqFCAgufGFtVwH7fDMsIhpiruLZeXN7uUkiiK4nq/H8C584GEZyKCGDgteZTGWB6bCJIBTITBhNLW"
@"2aTg5XXoZaLoWYA7kQdO2WZK8xKQEtxTSSr9mEVdXV3V7t69a2le6zeCYe9bqqYHn6zceRMDha9+7ca/PXvp2s9JHAXtg73zMQBo"
@"Kor9oW8FsV+MwqjgO4Oa57kVQy/szZ86d3N++eLGIOjTOKY6QFQsoxgXfR/HK7e/ScLhbGyW/13pd/7oPQ5IeJ6SlZ1OekeSwYuM"
@"s12RvBacALe+sdEtNGxSOnBaxLIa/SAIorm5ueDdd9+NU4awoQkXPWJsnXAX9ehkEBA3ESDBfZkWYHl4QpytO+bnPnEAM0DM6x+W"
@"8TaPWTKEENnevju3dvvn39zffnADIWyvra69PHTd2Te/9vU/eeXalz7odQYFCkgjJFL0guFFQaz1Bv1ysajFw16/0T5onZ2pz/zy"
@"1Kkrd1QIqUJIHCG1H+2vXzXcwUv4YPsVQBBRo/jLKFb/d/1v/L3bGShzkpIlNbXTwEkyWncYg6qxznc0cA0BgLK7u1uen59vIoRi"
@"hBCkDEaTEZaT7c7BAuaWJXSQ2RdPq0OYBnUeJ56GadDmqVLoFAuZtPpI8CV5X/pIDsXcX737Wuy5F9fX1t5SFaUZRaFdn5m59YUv"
@"f/V9EvghUlVFJZGqm+UNAA36vZ2rEMVW+2BgOIPBbKNev2dapR6Ohy0ljuKipti0tfeVqNu8YAw7X/SiaOCV5v9j/a/9nT8bERHg"
@"eUrKCCewwCOmZTFF5adUsDcpMgBp109u3ryJFxcX0Q9/+MNmwtvKbl8lgT3a08z6DNbWUtZtHcphBbxuIpzBm2bd2ss6LWMi8AKI"
@"mw1kQUwkElIocfOQ5ENE16+fVZxh78zKJ7d/v9/rzfVdz6rOzPx4dqa6oRFPozSIdVUfYKSEhln0Hd8p+0GAH2ytv7K9+eCNom44"
@"RrH8IcHae/XLX14pv/TGp8hxatjtX0Gt3dcHjtePFy79s8Zf/7v/Dx4d5iYaFSlT7ogEMbJIPkXUcjcOu6IAQK5fvx4vLS153/72"
@"t0liC4jVWMCL80fXFEr5P2LEpLyQC4BfR558P5IAEIH0wiPEMRC85w5ZATt6zknAO60k1kMQM8TaCcdQYAa1fuSBrK7eCvd2dspa"
@"obDXmJ8/AKzsAQWjWCwGBAJXrdZWnc32Nd8bVjyC4vZBu7K2+umbrjs8s7Rw5ifVhfN/fvVL1z88HH2i+qsfXYWCUSQk6BIaDQdG"
@"6Z8vv/XNlXfeeUcBuT1qKgHI5L+Es+VDYPyeUsRhA7JbK1m8Bm87hNWvywIezzOzEpuiGUVIgiLLbgnJ9GKPHX1OCt6peeAUKoAS"
@"Vo5wMn8oQT8fi1k++WDj6vKZS/+nNn/2u3apun1q4cy/GQ7dA6Nc/7Nqcf5T5GOMrVIP1GJ/fX3tK+vrn/3VzkHzWtEq3X/59d/8"
@"T4Vq/f2RuUXEGw72goXlHw27rcgtV//F8h/+40++853v4BG5F8y4PwiyzcZJe9/RAkuLBYHBUGSeHwb23jDK4DVEhkum7FEkTyyr"
@"7IjGyNdkbcXMylwQwzPL3vepeN6pe+BETMx7+GkzYtIU6REA0B8A4OVXT3927drvDb777//lm37grVx+4xu/CgH9l1ff/KOf9Nof"
@"zxeLpjrU9f5ep/V6b9A5tb5+9/Vyqbx36eUv/OnS2bO3KKWPJNsqr3yt3b753mlSmfvRn3zjWzcp/YfJayAp15e2sEQav6wFSSQW"
@"jGw5H5XIDtMMizZLyx5rG4x37QTERRmsiqlxZYcmBQtLG0vEiOgxZMKPzwOPgvjQwiDOg5E63gKIX331G4Mf/OD7sySO58vV2vcs"
@"y4Jv/u2/f7NWaxKsGQYtGm5v58G5oN9fvvvJr25Eflg/c/bsf792/bd/lATvEegUgormzOLKH6fH71jgJajAI4mE77NQZJBIHvFi"
@"dcwxFixNLpnrQwLPI/LySIKaUsl1iiTjX1kvOw5LkWkNRAghMi3ve2wAZiw4yoiJpIQBhq21l3RNxb/7O9/aAYBhq9UiAAjZpy+s"
@"7feHlj8cnt3Z3rhAIr9SqVTvL5++9BcY4zD1mn7wA6xh6tpq4AiookjAD8HjPaRojIctQytZMe4oLWcVK2CGAWBNPpC9Bla3E824"
@"PoBz3eOocspm52HC6xQZn0cMS5YSyRMB4ERMPBpXYla8m3az3nmHKgqmC/X67H8NdN0HAFhdXXUB6s7GxvuhGsUzfXdQHvTa5+bn"
@"Fz4BTJRBvxeneN/Pz7O/T4vXb2zCK285KT3PLG+GJRcpZWTgESd7K5JeQQIazctS88BJgC0KkMUT04zrSaZF9ej6kteIOfeVSN5P"
@"2dwAjPFaBOLy1mcDwCN0Ok552MmHk0qDEEL0yy//eMm2rOjrv/+tu77f1GF3F954440QAMjp01+DXq9lbm+uvW4Wi716ff7T08vn"
@"Pmx3mwrzoj7XRSKSlDe5YGSzusymDMZikmnBRAIPSCWfedYFRSWSa1mSR1lH2KatV5ThfbJJubT7nvU8yWdyNEScHAe+VHhCx5EW"
@"McOjpC5GhBDd3t62fvnB//oDBOoHCOGIUnIASwCEkIezbbbu338tDqNCozH7qVowmoqiELfre5LWH0nQ32SyRTRJPa0KCwO7wEVm"
@"Vg6v8ohyLD/LC1MJQ5SWDJJpyMCccIOXiANgbzdRTg5gHMo7TpIOZTSYR22B5Lhw9cQAnADx6IJm7qkevtb7iRd3PM8LEHr04WCM"
@"ydqdH9YAR/O1av292tzcfhTGla2t9ddijP2M2V2WJ6YgXxqXBpTRye48+inbn8oyQKyiEVl9JwBxRRSAvKIIrzBCJqucdatu2rkb"
@"FouSjaXRcXrepwJgjidmNv8jhOKbN29+v6pp8UiNLjoEOBBjRi8WrValYnxkVmb7a/c//cZw0G8sz5/2xnhYFNIlWlmJONa8WAD+"
@"NotsbCgqISQgr9AhA06Z4VsyRQw80Mn2UouYwLhJKRnJHQBxXzYRJdaOG7xPJAZmgTglyZOaBKCU4lIJhZQQmhCgp5RShG0UVOsL"
@"H1Wrc3c2H2wN/eFwlsZRZRD0ZzI8UNYik1WB4FVlpW01YRAP1hJdY9JwYMH7RMkbJPF5oqSY6LpFcT1OJNeyCP6Ns50l+1o65hqH"
@"5xLAI1+QV9CA4HCquuGpUSeK0ko1lZIyN6w25j8rztXaZVNXCVAXY6RDTOcl11my15YyAEIlHjAVJOXStkWw4CKRZCZz1DCMVnql"
@"ZcPTFj2VSEhhicSaDFhYMToBcQMDTxA9K81OFpSksQAi+V2fOHifKoAPvyjlxJkAAPTtt9+G9W4X1GhYwhg/Rp2iKIoVqh0cHLQV"
@"e7ZKrVJlDQOmAFCXv+XMRSDT7sYyPjIJJsSJXfEYC5JKJMKkKaDkYs92l+WAJ7oeNMH5ZRnUOELsMM0ijRMP4CNrdfilKaRPqEM3"
@"btzomzOLrWQMDADgum40pLRdLDbc5cXz7U6nWQ8Cp2ZoSuGQhGdZpLLF/jJ0DDMysmkgSqpIsmg4yph4o8CvQ5eZ35zGVI4zoSRT"
@"UzxJDJx2Dt5QONFePX1a4D0RAJbwJBQAaKVSITdv3kyOQ6WnT5+Ozp07F5XLASk1lpphEHq+F9gFo+hPuGhYSaA0ekwFMTCkxHYk"
@"5fsSkOstZY7fGDM+RRkovQzYJ332wKD/kNF4IMkkFi88EZWrPjXwnigAi25At9sNC4XCURfHY8oQqrqgAAzw1Zdf+wuzbN8beo6S"
@"4fNpRhBT4E8UTBuAJaq0kppzmzg/a0okFSR8eNdBQCwwgCSBLmsMRRRblC/JEoPzZinT41i7x3mocIKOoxuRUPgAACCXL18ODv+W"
@"etOr1aqzsbHhX7/xez9dXbn9fhRHcwj9+jkzhktn8Soy+3680ZUgSBpBRgOSpLWjvddkzLhUJNxPgC2XlDV3INJxzgLMccewTGP7"
@"6akeJ5JCj2TxqAAQo5YZ753eiwDAK5Urt8xSGRNCMMM6stoBx2nJSxsvc5QFpiOLnqfXxMo0i5IrNOXcLKORBlKcIZkjKguVpcEY"
@"+Fs/ANn7gEUytiKazLtmDOlddOhpe98T54GTIE5pA+QC+TpcpwBQNEyDmqb9MWQbWzlOskVUVCASe5eNWZGE10tLyKRJ0bKSaDxP"
@"Nk7MKxrMLRKyYw2Qz3L+aci+0mSi6oghPm3wnuQkVlpsIbLKIUIo2t6+3yjZ1WCmPHsHHp0IwPruWfSBkSCuZTX1p1VMIeCPRgFg"
@"N+vLGB6e7Awk2AIPHFiQQMvaR8zaghLJ1oo0xkRAFNWyY3i8WeIxZjQCXnISMHKiAZwAMau66SEQKKWotX7/qm6Z3YtffnM9A83L"
@"EiOywIME3iRr9lOWuvPOLxNnymZxeVMOJ4k1WXOdRNlfOuF1kBTmQjjP76FBPCngfSYAPAJiyrmxv1byx8iPw3iIEPIlYibEiGWQ"
@"wDOxhMkRI1ZMix2T2VXEiIt5yTLZzhgqADnigJYnVgCS4M/ymiyxKu+7ydxH3vlGn89DY3ISaPMzEQOngTihtZWy8BAUVHPfwSga"
@"eY+UhU68TraoHwuocxZd4TRNMJAAnMhLj5vVFZUyit6T5byiPuushiNrfkG0S/DEmhOeSw88CuKEN0aPYpAgrVZxZmYWm4fjLmXo"
@"qSyFFBU7jNYgyxZVpHk2wmABiENpRaWPMkOnIXHtKAUQNCVmZFFqLLm+UEriSnaUjYwnFimEUhnGdRLB+0x54BRvnDo8y7YbrUaj"
@"4WX5OJBT/k9T0ySSdFQ0ZoRXv5z2cxYZ2CxxYpaxLYRhLHg62DKefZwcxehnkwzfMS3ZNxrr0hOPBXiGj5G+4tFDkXiQWcZV8hQ8"
@"eMPNZXpOWdcjUoDIMsYyCyhk+pfTJiRMSwHjaa3/E1ci+VxS6JSbmwbAmGP9ZR6mbMWWrCwOL95kZah5GtMirWOZsSOsfl/ZZv2p"
@"22LJ8CWrCN0koEbPggd+pgHMsZCibOtorXKa92TNcWLpWcmIsyFOoiQtrh/tTsITGAhWAopkWOisdkjR3iwaAzxY0iDJelWUEQf0"
@"GA1VTqE5dBoJaC9kpM3AiZNkE14kC12D9FGladI9k1BElnzNuPdl2hR4nNrqJ+UYcgA/QRCzLG1WICS9H+Z4IZlRHogBJN7QrnF7"
@"XukEQJ+IfoKcdpVI1E8k9zvpsPFU4/asgPe5AzDDE8OYiaA0ry1qDxxnFs9oAutJeJppnyOr5CorUZZm2HhdYRgmF7h7Zj3vcwvg"
@"ERBjATXkSa+K9IBFtDPLFPppU9BpgDSL/rHMtSebKVj3m/WZyWeJQE7dkj7P4H1uATwCZCyw5DzPJ/IUovh4XBChDHG3yMNlPX9a"
@"iDGObGuW8/JmNGXVr04+U6mcx7MI3KRley6Pw20mKlg0yd+xKqAwiCV0ZObi8IaRwQQUPHktrMFjaUZI1GGFQVztNW4IkdahRCXC"
@"FJYDIonPBYnrhhzAJxfEMuqCFMSDvdIqdsbZ0pFVU0SSC43XPM/bP0US8ftoqCAjT8MyiDJGCDMAlpbTGE0kppWvSjOVZ9n7PvcU"
@"mpPcYlEuyqDWIgMgGx+OJmCyeNvkXKUnFUtP+vnj0GmA8avPZBtIjpoT4twDP7ueOG0LiLWdw5vTI6tWyaPnAPLKiLIef9Lnm0W0"
@"DoHcMHEksRZZdd4ysjlZjAt5Hta1Ci/QkRDNS85DAmBPwUtmREUziETUOZlkGmd/WpTIAUmvLfL4st6NVRc+es9Y2z9p9yQtuSWz"
@"9yv8vs+D533hPLAgUcQbIE0FyY9xprfzfi8T94qkWJP/yggEiMIq0TWKtoKy6FBBCpVGgucmExqeSGXJPAYePy7G8Ph+rygGkx3V"
@"KeM1MYgrsACmW200rXgVIH06owyLGbfIY6IKtWc9YfXCU+gMnlFWpUGmCggBX7FjUjUNkEz4TKrfzLp/LHHAJLh5W22js6JZ586i"
@"RPJCeN8X3gMfemGeYgUGtkqkbFaUB9YnVTo5aY01EtDpaTQ1sMKTrImr1O2s5ynuzWPgx2kVS5sJOJSatbgwJ8HDAi/OuMhZv2OB"
@"gDdSlDU2NOktJ91Sk6XuBNiaVkl5HwoSBSbPK3hzD5weE6eBdpw4kldbnQSIbCsfT40ScRgEzwPzmgdk95/HjbmnISAPwK6vhpOq"
@"ZZV74OPxxoQBEMq5Z7ym+TQvOOqpRXXWWSVWeX9PNt6nyd9iQcx/HPkHnrGSzZ6z1Ezoc79mc9gy4+JxYsqs9z7pfVn7wVlGq4wT"
@"28p69GlRZVlPLapYYyYOn3fPm3tgcVw8ieGTHfuRNh1gGsaWSnpzWTnaSZ0BSmEnIonbtHgYIHt9eA7gHMSPCZxlmc43LbpJgJ0k"
@"Ey3utGoy1vCwJHgyUWJOyeok61NmjhTACZkYmFPok0unn5T2E8uTZtm+opLnSav/RlM0SFk+a9xilueisygH8PECGYNY/lQk0E4z"
@"xJ6yxRhZ6qh53VGyWl70mA3WOOfHcIKnJxznoebQzEYRMyzoNLV/nvpE8jyyi1mUUONllbOAkk75/gGIM/Bp9+OFKtTIPfDx0Gk0"
@"JsVlTfibRkmgjITsJH3Mk3hIWd2srJ1GR7F8/CLSZ4A8iZXN2rEXCeIAOXmMZlbHWXQ0JbHDTeoI4l+ZDqtxBqBndRYySbO0v7+w"
@"4M098OQxcdIzUAkwTBo/ZvGkMtKrrPib1zGVRVFyGh469e8vMnBzDzy5NyYc7zFOgwDPg6WNwJT5bF7jvEho4OhzCOe9APzGfNFr"
@"Ze6XTPLrxV2H+S2YWlw8jkdFYwL+uLPFsgPUZBJ4x1HRRXPvmwP4SYGYBzzemBaA6RX7y9LzSQ1AmqD9pMYkp845gJ84kNMmESQX"
@"Okn8XzQNYtIRIuNI3kxDWB5Abi9cJmzJgZvHwE/kYClRjP6b7EZi/QucmDhL3TIVPHcq+TtZlpHMtLPi8Sy0Pj9yD/zEPLFsxnZS"
@"OszyrNPst5UBFznGNZrHvLkHfmoGktc9IxoGLmUvGD9n6aiapLsqk5j6OPYwB2/ugZ92TDzuwp/G+5JjUnkT7HnSQllUJWVpNs+D"
@"554398BP2TomWhIhe/2xjMdlGWJRlVYaC2BJwI5S8qy0HHHi96PPJPlqyT3wsxITyyzuacul8so806ZO0Ke9Jl/EzqLcA59sT0w5"
@"3k9WoSKL1wUQV2TJxuRZY+I0+i4aUToa8+bgzQH8TNBpGW8pC6g078mTZmXFogjkx55mofuyI0pzVphT6GeSTo/z7GQotyixlFYw"
@"Ijv6ZFoCfyxDlx85gE8skEfnMk1rH1VUgikzxQAkY2rZqjEpY5IDNwfwswriJJ1EGQA0Seh0HKICotcwDUQO4BzAzzKlZi1ymYFp"
@"06qTBphsX3psJpGDdzJLnB8nz5Cm9d2KJhEk35vFSE+ydTSaEMsirody8OYe+Hn1xFn7hFled1LPPC3qnlTOxIfgjfMnn3vg58OS"
@"Pi4cn8XYpimCjFMLfRzbOGkUX4G8+ir3wM+pJx5tM5xqI7zk64+zGgvB51LGUV6skXvg59UTE5ieEN44ayHt/GhKa0WBz1Ukc/Dm"
@"HviFiolFz2+c7iDWGqBjnEfmvHncm3vgFzYmFoGF13OMxngPSIA6y+uPWgNz8OYe+IWOi4mA+maZCzwNzyzNEPLtouM58tlIzwiG"
@"GQBM690d5/Om4XWZn5ODN/fA+QFja1CPE8eOU9ucNreI5ODNY+D8yB4Xs4CbpmaJU2JjVl8xy0sjRsybgzcHcH4wQIyAPZKTVZDB"
@"muHEkoUFkJsYmPTEuaJGTqHzIwOdHney/aRUe5pMIT9yAL+QQB7tK5Zt3M/aCigEdQ7anELnx3jejkgYZ9nZwTxanQM098D58YQo"
@"taznzKVwcg+cHyfUMMvoOIuMOMrBm3vg/Hg6njjLHKRxVTyO9nrzjHPugfPjGKhsct7wtIz5UU9vvl2UAzg/jhnEohgYIFuSalSk"
@"PW9OeMpHXgv9HLNpEG8HjTPyFAEARggF+S3OY+D8eLJxsQigMrFwXuN8go7/D5nptjMQyekwAAAAAElFTkSuQmCC"; }
static NSString *TGKoiB64_2(void){ return 
@"iVBORw0KGgoAAAANSUhEUgAAAPAAAACJCAYAAAASeLWbAACmLElEQVR42uz9eYxdWZofiH1nu/u9b489gkEyyWQurKwq1tZV1d1Z"
@"1d3V6pbkhiRXwbJkyDYGY9keGQYEzB8GPJmNEeyxYWjQgi1bM/DIYw1kqzgjQ1bPSN3qJXurrqou5s5MksElGOuLt7+737P6D5JZ"
@"kZERjAiSWdXyzAUCZLx4y33nnG//fb8PwZ+TyxiDAQD9JD9y3+eZh/+in/YyHPgdHfO8g/eNTvD+J3mNOeVa7H9Pc8LXHHwuegZr"
@"Z06xFk+yL/u/Jzpm7/b/jg/+7erVq+jb3/72wXXWB+7/2HOJ/5wI75EH9erVq3CKQ3HijX799dfh9ddf/+h9EUKPPutZCJ455fOP"
@"OizmMYcfPdw//JgDpff9HHb40L7PeVJhOqnSOc1z9Cn3fL/wohPuwWku9PrrrwNC6HH3jg65l6PkC337298++F7mEOWGjlsr9OdE"
@"eNER92RO+EVOakE/er+HGlDvW+SDC6gfo20PO3DogNY0JzjEn+b6H2eln+SAo6cU5Mc952PK9JBzcZxH8TivwjzBWpvHCJg5IJz6"
@"EMEzjxFg8xgLjk5zzz9tAUbGmEeewFHCap7hfR78DHOEBkVPeCCfej2e8fd83Hs/axfTnEIpHeXumhO61qe1+s9CgA8+rg+cW3iM"
@"AB4UZnNEOGGO8Yr1wTX+qbnQxphHwouewirpJxSSj7mQV69eRUdswHFCepi3YE4o2OaImNQ8hRDpE7qfB91rfcj9m1N8J7TPlT+J"
@"gkNHuP7oFGHGafIW6ARhyUmV6WFWHh04W+gYjwydwEiYp7nJn5TrjI9IgpxEI59mA59EA+tjrJY5YfLmuETUs3CrzVMkiMwR3w09"
@"Y+/nNBb5sHj2cWuPnvCz0FPeLz7ODd4XDhw83/pZJBLRT1F4j3Kd9QHv4ChB1afwIswxgoSOOdgnef2fl0z2kybPfpLu/nFrbuD0"
@"3qE55r2fdVh2mjNxVHyLHiVSX3/9dXQCt/2nL8AHtNFRvv+z0vzmBHHUSQ6L+RQP87PwFv5tvY7yEvRThFMfO1evv/76IyF5knDx"
@"Se7juHN43Jk0+wzbnz8LfES990nqjqdJluBTuJ3ohEmh/deTKgD0GLf3z4uAoZ+CkjnN/h5naZ/Eov8kvCp99epV/LCcBE8avuCf"
@"gvCaA4mWZ13OeFwC46h405zA9UKP+TnqQB0n+Af/bg5JKv003Wr0DNb/03LPTyK86BBP76Sf/7Rx8rEK4iGQ46ProaeAjsi//NQt"
@"MDqktncSwXkWruZxlsQ8JsZGCKGPFvRh5vxRUR/2P/aJL4DQicshh4QWPwmX+6ftrj+rWPQoEMfTJqngUxbio0KHEyuxn8jm7RNc"
@"9ASJIvMESYijivDolAmq03gI6Alec1ql+iSop//u+uSZMKcInQCOryQ8qxj5tHur6U/K+j7GyppjFhudUFieBKl1kngDnVCATlK2"
@"MU8oqEf9/ScJ1vjzIoBPWuJCj7HYP61Q4aAcnAbIZAAA4Z/gzT3uIJsTHmLzhNoKHaNUHpe4OgxHfFQocBzwAcHJYKGHxcYned8j"
@"v8PD+OrP68/BHMBR50U/DGcOAk/0CRXeSffgpHmMJ1HCp9nDY/HwPwkNg7773e8elm07TUxzUkv6NPEHHBUDnyIx9iyTMk/rkpsD"
@"8fiRsfozcPfNE74GHWEd8SkE4rh1NifEVpsn+PtJXOynyWcc+/pP04V+lLQyp4zhHpdselauzkk36tNysU4CwH/az/nYa7773e9+"
@"2l7Wk7rDR62LeYwyO1WDySGQ3cd5iugZ74GBkzconDoE+lRc6EcZ1ddff/1ZJHVOs3jmFK7LTzOOPK0b99TXKTygJ4nJn2Y/HxeS"
@"HCa0+JRrfNqasjnFc09r1dGzXn/8KQkvMsbAr//6rx+FQHmaVrsn7bU9DXDe/KQF7L+F1/6GBrOvN/soQT5tv/KTeGXPes+fRYOK"
@"+Ym60A/jjUfCfNRN4WewKKcV/NO+33+b4IzoGQvDaXMQB4ET5gSe0Enu25ziuc9iPY4qX5rHGI2T3teh4I5nujGHMGs8C42m4WjE"
@"E3qKA6vhdA3X/931bOrbjwtxHtcXfphVQj8BZfM052P/veInOFuHEUV8DFX2TF3ohx0VT4LvPQ7O96xAEqft133WB/pg6UPD0dQ3"
@"T/IZ5pDPOc3PYT3C+hChwXD9OoW1NfbQi6Nra2sMrl+n169fp3D9On3w+HX66IwhjBVCSGGMNcZYI4QelYQ+5ibvy5scB6w4DLn2"
@"k4KfolOe3WcRBx/8zhieZRnpQIvgYe7LaV2Yo0jnjks6HQVEP6x/F59Qyz6tRf5Y/Hbt2jV85coVAAC0vr6OhRDmwoULp6lrwgnd"
@"zEOvN954A7366qtw7do1dOXKFVhbW8OMMWQNh7hPKZJyw3DeNlVVkcXFRTwejxlCyAPOPaW17fsMlFTYsi1UlhoDAFCqjSZEAwAg"
@"IRFYDJCUSHABSmudJqWwLaukvl85jsM7nY5GCKGqqgghGY+XIX0JXhJH7M+D73rtGoYrVwxcvWrgxzjiT4ON4zRnFODZQDifqHEE"
@"PWPhRc/goD+uDrgf6G3gcD6rkwjmp5GkOjzOef11gAdWBQMA7vV61nA4tAHAopQSQgguyxJZlqUZY5LzkQQIKsdxxPLy8keCvL6+"
@"jgghiJAeApiH8XiMLcvCjDHMGCNlOSCE1HBZlphzjjHGCHOOOcYIoU8qapmmWEiJS1MS4IhSaog2hlBKjVaY22FY2PU6DwgRQggl"
@"paTleNfKtEWiyDKWFZmynDKEsIUQQkzTyvewLMsSXBehvHRYWZau0nkACNfKnPuIIi44V6PxZCVP4hVCGJ+fnbvbmIm6WpGYYDsh"
@"jnPv5ZdfTo/gSiPQ7bK7eU6jc1y3gfCrV9+Wh7A7fpoCfVwIdtjjp3G5T6UMnskBfu211/BD9/kkWupxAnWaeOlxjRE/Da38CWFG"
@"CGkDgHa2f+SKqVebcO54nic459JxHO26rk6SBAAAgiAwaYoQxhkipMSU1kiSJNS2bWOMMUop7ThKK+VorbUBAPB932TZg+f7/gwU"
@"RfHRd/I8D/I8h6IokOu6Jsuyj91glmVgS6kzAOCca9uutBpJU9q2ppSq1dVVmWWZfumllzQczpSJ4PEskAgA8ObmJinLkrXbBGHM"
@"yI0bO153/faF/mjw5TwrPkMIclqd9p826u2hY+GAEHstbAfXXnnlqwOMsdZak08mca4RgHk2HrtsMBiYCxcuFAghccCQwGMU/klz"
@"LZ+mcj+tMD/7hv599V60X4Bff/31R7HMYQwbn7i5R107+7SuhqOL9+bBa7BBCEBr/TiOosdtFv4JaGrY2dlxLCuuT6fap5RIKWlG"
@"COGrq6sSYEcDLHzMve52u4hSihljNMu6xBhtgiAwxihtjDZKcS1lpefmXlFHCNZR/37iwhjrh+t+2L6iE8Z7xyroA0goDAD6X167"
@"5oyu/cm87fnnme23J6PeFxjQRq0R9bzA3yTU/8CL7M3Fxfmc1kM+z62qK7bU3NwrEgDEw89lAGC/d/c9L+tlEIbh+OWXX+b7es73"
@"e3T6cWcQnrxn+FkL73FMHx8LJZ9WgPEBgUP7BAT2LdxR7vVH2nEf1A8hhPQBziwNAOTGjRtuvV53k6RnScmKvb297FUACa++qjDG"
@"Rmt9EnJ4c4KSxbMqNVAAwIPBgLTbbQAAvbOzYzjnenV1VQNcMwBXToKzNQDXEMCVoxI1T4oRf5ozcCqWkrW1NXrhwgV97do1uHLl"
@"ClkDMBcAOMLY7O7s+O+888P5SW/w1bKofs6L/KwR1bsEk0wZkxKGp5Zr7dRqjV7LjuL5CxfS69evq5deegk+/PDD0LIs0u12Q5Fl"
@"bibE9l/6S39p/PBswgFLjJ9wL5+V231So/I49/xja4ueUnjhMW7yxzTcQ3cIwY/7az/S9g9CNGQevc0hFkADAFy7do2urq66Gxtr"
@"s0ijJWqE0YiVlVbpdJpv/uIv/mICp2fnf9LNMY8pkyAAoOvr624YhrrVaunhcIiVUnpmZoZfvXpVHWzmfoJM50+jzPX0B/nqVbT5"
@"la9Yy8vL1u7urjU/70kAqSYTgjmPW++9ff3F0WB4zrJZGEVh4jIWK9CUUqopoIRQ3Kv7rW640Egnk4prPSgZm8VVVdHB9nbr/vb9"
@"i+lktPbv/p2/e/MxJZjjuppO0zWGjvn9uKz6aR7/RC0YPYHgPrKMx8WuH1m5a9eu4bt379Kgqlj9/HlhkiSs1eu4ohTHcTzqdDoa"
@"AAKMsV2vUzkabRet1iUzNzdXHpLNNgCvo2vX/nIIZdkOfbuVibLFNYwB9J7WrPszP/Mz5SH39BM98Jubm9ZwqOy5OUc8yNJS3G63"
@"xT73D06wuT8NYX3W+YGj8M1sOBw6rRZjyW6GU0gBYztEQoVxkpBud/tyPE4Wq6piluflke+VlkW00AghgIrZZEqIM62HbJtDMFxY"
@"WKju37/vvfOj7y8SRpZWl89f/yq8ehteBQWPb4w5Kp8Cx+RkjlIMT7KOR732qEoKfpYCfPALIYSQ+f3f/33S6XSwlLJe9Hq1/mRS"
@"cZF5q89f3s2yvlejkaooVV/60pcyAGC7ux80dzcnzzUb9ZFX83bjWDJKabK6upoCgDpYosIYa2MMGGPwrffeW+U8P2OMobziqBLl"
@"TmdRrV28+KvVAVf8J3WhXq/nWJZF6/V6tU9oT0Nf8+cVTHJUI8Jx3+UwAXhQJx4OrUxrPytLPy3ipjEQGJBWPB7X43Hc4UoEecYj"
@"BKDDRjBwHa8oyjysCu6FvnsvqDc3KEHjYRxzkZeBRCYXWXFusdF59/Pf/OYGnLxc+JNwnU/ymIHDCR/NU7nQj6GD/egpb7zxBun3"
@"+7jRaISu6/J6vW76/T4AQPnqq6/qR6701atX8Xe+8x31MIONAQDdvXvX8zzPVkrZhAiiFEuCINC1Wi9H6GJ1RNkKAADu3HmnPR2m"
@"K0qoM5LzQIAc1Ozozz77ta/1HsMI8kSp+5Ns2ubmpmXbNpmZmSkfKqDHcTWjP2cCepRQ7o/BMADg9fV1TAj52P0TQlAcx2TWsnC3"
@"GlA9UaZ19myVJImM41hfuXJF7UtuWQBgj8djzKrKHpTTpizFvFLcdmwv5kKwMk8ak2kyn2d5zSCNEELaZjYXQnpSSuK77tCihAup"
@"EzcMNrnRPI6LPHBoo9aavX758uUJPB51d9we6CNyJidhmHyaqog5rtKCTiG8+7XAYWANfO3aNTuKIsUYQ+vr6/LVV1997JSAh+VJ"
@"AwDwx3/8x+FkMvHn6nXfqdfFtL/lCWU6jaAhLI+JqiwriU0hBFFhGA5efvnlFCH0KAuNAMBcv36d+QDNlE+X80xcsIk1CoPgrXOX"
@"L/cfJsaOS3KZEz7vNJuhD2Rh/22AaCIAwNevXwcAgLIszZUrVz5GbHD9+nUSRRGJ45g8EuB2uw3j8RiVZUm01owx5fI0DyxNOarV"
@"0vF418KYWGVpzHTat6jEZej7xdLFRV1jddpaXi4AgBY7O06/iDtpPJklGGuM3cJ1GUrSrDEY9eZ2tnYuVaIMo6g+YORBBaPRbN3A"
@"ChkuKt9ynXvdwQh8J7jHRe6dv3T51qVLl1I4vD57XGfRQarX02Sr9WPcd/QUivXH1ZhTZpuP0lwaAMja2hq5cOGCOETQP5F1flh6"
@"whvvvRd2J5OORmqBl9UixmCqMmsoA5ZW2iXUikEDxQwAFDZcCBeQHhGEN71GZ2NhYWHr3Llz8cMs9KN7ZNffeuu5qsougdIMXPu2"
@"bQfvXb58mR+Tqf40aESP09J/3gT60b4dZHLUD5WuOaLcBA8Hxn3056twFcFVIN8+d87AlSv4xo0blhAelZP79P5w2zElD0oOTuR5"
@"ls1MO2h1prVWo/fCC6+Mi/HY3d5bXxKlmC2r3MEYa8bsShqgw9FwcbS3d74qeWjZLLccN7ctOmk22zfyrJw1RhaS81wT3cfg98NW"
@"qL785Z+9CUej/PYLKMCnN5sL4AmHmB1pcE4R8544+N5XB/6Y+7Wv3ot7vZ5XjkaRtKpgMsnmZCVaIq9qXBR+nMRtSllFgKkkjztZ"
@"li0FfjhgFquKsvR4UTW0MRCGQdcL/DXqeh/MRs07M2fOjOfn57OHn8HW16+3Jt3xJS71GUTwthc13r98+XL3BOWmfxumLHwaSa/H"
@"zQ82BwT1xJzM+/ad7Ozs2NKX9kptpQQA+c4771jdbtcu436n5NUsILJAtPFmF5fufPHzX9oqysRPJtOIl1VQSOFIyV2jtMurIuj1"
@"esvjyWSJWay0bScJwtrGzPzCB4Pu9jmtVKWUsupR/Yfg+e7CwmfeXV2tT/fdHz7CEAE8myaXJ+lAOrUwo1NYXgMnA3E/ElYwxgDG"
@"2OwHCnz3u9+1Op1gxpPMq5Cgpeae4lCXUnk8z4mQPMQYG1nxhgGoZWW2igxqOK47pYyVSnBXK0MMMsiipJISmEFG+763yQjdZcz7"
@"gAbkbqOxsPuFL3xBGGPsN9/84WVRFS9ig7nn+D966fOfX4fD27N+kuWap2WYPC0/1rNIvsAJyySHno2rV6+ic+fO4dXVyN29O6lN"
@"qio9c+ZMads26ed5ICZdZ23ttjfs7n7JsZyLLzx/8YfRbHvDtr205taplAUZTyZWNp2cq6pyQUjpFEURTuJ4VkvF6lGj50fR7XrL"
@"vz/ujV4oinIGW9b1qNV6d9wfnTlzvvHG5cvfTB8qcIBPlyLnpJnlg4bvIPDk9FjoIxoTTjQT9WG8hwHAXPtP/hN6t9FoJcPurAYI"
@"CCWzSZw8b6Rcti0LIUwcyrBBQGUlShtp8KuKNxyHpVLKACEATGhBCBWMWpVtWzmzrSnFZCSNCo0BT2tFhJCeltIihCgDRtuOs2NT"
@"+x3Lpm+aF4P1X7nwK/Dee29e5kX+EigNmtJ3s4y/9zBGf1yS4OBin2Ye03GCe5QAP8sGCvQpP/847jJzxHqZa9euhb7v+57nFUII"
@"liQJV2pCR92sI6sqsD1r3vddC2NwJJcGMI1nG531+QvL08HG9uz9zZ0XBc8XGWOqKEt/OhnNC61pzY/6c3Oz36eWMx0OelcqKaAZ"
@"hP/19mD4Vb/uv/nLv/xXru0bMHCS+PTT4K7+RJ4EAPAhCMZjGSrRIYKLTlLaOPhhj9yk3/iN37CbjtNkNe8MxfTcaDD4gpa8HQZB"
@"IY2x4sl0AQMgjTTFCEuMCVdSWMYAwhgrIYUV+dGe7Vg5AsDMphMDJAejLcuytOcHoyAMB0pwkNogatG9vd5gnifZ5ymjuCorR2tN"
@"mUUrZJGJ5/jv+5b/1ty52R0Av5nFg5eMgrAW1H7vhc99bt0YQx5z8D7RqrY/DHgCa22e8GCcRKiflffwtETx8Jg1/NhzNzc3bUpp"
@"MBgkIedJceXKlf7du3f9OzfffyEeD79MbZs0642e53lcchEUZWk7tjWO/HAAWvvdfu9FDYZaFiuzPGsM+r1zjNnZ7NzCm1EU3h8N"
@"Bi8BQnazMfvbe/GI8Cx9Yfnc8//0ypUr5adYOnrWcfKpLDA6gItFJzk8CCH1o3/0j9ifpOMrGJNvBL7f8QMfM+ZyLSuMCDaCcy9P"
@"00aeZg1tNJNCOsxmuTFIaS2JZTkll8K1KKta7dbtKAi7lNHCD8OYUZJyLlzbtipssCEYc4G1UlzWCEFxmleTPI6xQWaRl+WLSZIt"
@"CyFshBF2mJ0hinPHd2/OzS78IJjrDIq93kvYYCJY/jtf/sqvJGA+BmF7XInnkQAfxXJ4ErrY04Q0TzMd4Kcdx5+ItP/GjRs+pUnd"
@"GG0me9haOLswZUywt/70z74VJ9MvITAYjMkdxx26QagdZgkphdIgwaaeKHlZI5gp26ZyNOzPDYajs14QDNvt2XfyIm0XaXbWsq2t"
@"ucWVf7l59+4Xke/+zl/7a//DW/uaJOAnrOSeRBEeCUai+/+wT3gxHN2BAgct0u///u/Xt0f9r1hl8jcooZHjWD1CSZznqSfL0pNa"
@"ukYDVZzbgJBBBrTrej0/9CdgENJKMWOkhTGAZdspRshIyT3LtnWeFi0hymZW5A2jDQqDcFJv1NaZ42VWYHHLGAqA5jEYwijqG2i8"
@"a3vTyWQ0PqO09oTgdplVi0kcz8uCn5nX4rc6rYW1cTx+GanaZ8HAn8An5+gcKQgnoCd9rHC+/vrrj8j+zIFy2kePHUJFdNpZyD/p"
@"eP44ZXQkbdGlS5eK27dv16mSfq2WiNHe5mLUmu9/4fNf+d07m/fW4/HepfFwdGk6nbyUpXler9e2LMpS5lCFKTYqkZYmCmFs5Y16"
@"va8BSJIkHW1EYFtuf5h0PzOdqs+XQm44rjsxhpzRWq89pRAehunHn8LaPYqN4QjOMEAGDHr9tdfR3/gbf4NduHDhUYeL2X/QHiak"
@"Ptas8MiV/P3f/805LOnXhsPBK3meL4EGRSjjaZmEWZrNgtLge/6ebdsaYwClJMVARFCLRsYYlKd5ixIQXCpbScUUNogRIrTWlkVZ"
@"SSxaaGVIPJ10CKaGMJq7rh0LLrHlsKnvBndnZubuGdANBuAIrVmc5x4FSIAQsrm59aVkOl1CCAzSBjPXGc7NLvzRTLvZVUa3jMX+"
@"+Otf/+aNIzLTz9KKPVJ4h+Uc4KiM7xHx8U/bQjyVZdmXJwEAMN0uuCTrL+A6LjbX3qNpWj43MzPD63NLOw5K0ObOYHk86F3o7/Vf"
@"Mlo6BNEqThOvWWvddz1XTNN4zg+CSeh5k7zIo2k8mTUY406z8/7uzs5Lo+HwZWZbtxYXV38vywv6ha//3D9bXV2t4Mn7dn9Sns7j"
@"xsE8sMBrt4bhq9uv5lLKYH19PTt79mz5yNLs6xD6qCXs0eL3+/3g3s13F+Jp/LPTbPp8WeVhniQ1zKigUnDXdqaBG4yNloxQKwej"
@"AmQ0lQgZjEjJqBUDBqWlHtqeZWjF/Xg6bUvO69KAshz3BiJkbLQJirJcRgiXQnK/qMpGmmUtrTSzKeUTEl/q9wYj26JlVKt1PT9I"
@"iAGGCFEYCK+HtV0tuFtxERhs0GQyPZOl2fxo0ni/Ua/152fmPvfWW2+NEEK9QzpYnjYW/AR96qP1PC6UOUGW1xxSEoEDbuvTWOBP"
@"K4m2f2L9o5KUHN+lvUpUNrGiZl6MLt669eFsZzy6U280txt+a+x77ju2ZWdFkc2XaVmbxHEjq7LZoFW/FaCgV+RFR/HKsWw7o9Tm"
@"/d7eeSMV98NaL55O8rIsz8dJvIExHd69fm327Nmz980nXZ1PoyvtSa+DVv3QPaWWNVqanZ3dc103Y4z59+/fd3+wshJjjNUj984Y"
@"Y+3s7FAAEMYY/IMf/NH5ZDT+olRiFqTxgWBdZGWQVVU4E0b3/MAf1KL6WCrBsjytV0VZM1obx3O3a6531/PcpBa2Yj+ySgPEpHE6"
@"u7vbfU4IUdO5MRiTcnFx8Xd+5i/+2odrb35/fuPe5svI8Ha3u/elsoiXpFQUIwxcEEQxdjjlbpwaOonTlTD0+lFU33VtRoTULmGG"
@"1JqNXV5wX8rKw8igSZx0drZ3vxInaS/Li8b5c5SP7tz5HYTQ9Clc5NNs8EnbGJ+G7P1p59s+7Ro8dpzNQ1oh9NnPfhZNp1NPcSW3"
@"x9vjuQtzClB1/faHN89urN/9mTSdbkV+tOOH/jjwG7nnBlsyrEa1Zn1YlKWzvbFxwQvC4Wy7s77d3bqY5kXoOFYFAGY0HF1YXHTf"
@"ZLYVx3FyIY7jM62ZTn93MDkHCN2Hp59A+GkOdj8us/8ASrm5eWsJIeIVRaGLoqprLlsYmUGpxFhlUmtZNJjDWl7QHgieio3NrS9y"
@"WZ31HG9qWXahpGpmadqZJnHLC/xuu9nu264zcS2WllVlZUnWtCgpgkbzQ7/mlhQYCKkCKblfZpkVT5N5qUxQZGmUlVkbA1EWJRW1"
@"7a42ekgsCxmlO2VVNDECCKJoN01TqoQqEMGBqioqlMLT8fgSr/is41ic2U7OKM0RxbwWRmOXWrnQilVlEWR51k6yvFHk3EdGG0SQ"
@"nJmZvbe8sPQvm4sr/+Zzn/vc5IRQysdNEfi0a8f//8SYye7ceSdiyg2cer03MzMjdnbeO3v/5vbP9weD5wAMjqLGpu87MTHYOJ6b"
@"CS3tvMhryBg8GUyj8WS4ZLv+Rmeus7tx787PW5bNq6oKsziZqbca90ADdPe6L9uWO+rMz39PStj4/Ff+1j+7eBEd1ezyJA3+py21"
@"PUlu4xN4emTef9+6SWlkGdNKsumMFLLBFXeLsqqDkA4hgJRGNsaoxAjxJEstz/eu27ZP48n4swghpsHElFBRq4Ujx7V3mWunHvMQ"
@"VpqkRVEnhBjbdYYbWxsrksuWqHiwsb11nnPe8F1vInkVKTCgtLYsyy49apXMt3NsENKAjO0FAwBhGKaJUdqaZOmyQ1nqMJYz182R"
@"QbripZ8k06isqlZZVkGaJB1AhvluENsOS30vGAMAFrzy8jyvc8698SSeEYI7CCHww2Dgu+EPw7D2j/5H/86/c/MxCLSTzug5ruvk"
@"JLN4jiLzQ6e05Cf9vNNalsdhiY8b8frRY93uO+6way4QYzwN0K/PemPD1XISZ8tZnARcKg9AuoQQRCmpACGOAQvDlc1Bu+PRsP3O"
@"e+99nRFr8+UXX7g7Hg/PYYxVd2/vgu8He6EfDLZ3tj+nAUi7M/OO4/obUbv+T37lV/7K/jLip9GVZODjjCT4MTmOk3YufexxZIxB"
@"D3HEZG1tjYZhTvM+DtI0XdRY10opwzIrmkYpEjXrt7woGAe2je6u3/+irMp5zws+cH1v2/d9HLjOVDOmqTF2UZRkOBosFFlRW1xa"
@"vrO5sdHe2+t+dXt757LW0i3yaoYRXJw5f+4HoDWhzC48z50gZIyW2sIESYSp8VwndrygjwgulNJoOuyvxGk2D2Bcx7ZTAKwwRRUl"
@"OAVMiOQScSX8PMlmizxrIoSxUoIaBYgyLDzXTRDGuijKcDgYrkyTpKWUcozRxHW8zHLdt3zf/3+//Nkrv/eNb34zNUfDLs0Jyz9P"
@"YkkPBa4f445/9JqHOPPTsFY+DkL5qV1Xr179aOTL9o0bzyWcP69BiTCobblRNOScR0gWwWQ0mJ2MRucAKRcTwhm2CmrRBGmMK8UD"
@"Xpa1u+v3lq5/8OHPNuuN7uUXXnhLgGbD/t7KcDg5F9bC3STNZqosb/hh7U5rprPuOe7v/tW//rf+BXy8U+zTYOZ4GkqdYz8PHSgh"
@"PfrdhjGw9Z3rrnIekKg1m1BlmR0Md3ZeEryY0aAZsehoYWbmhlMLMimFlBJqVSVqjNGiKArCedVMhtP5ve5O64MbN34liScvUUrz"
@"Tnvmluf7mWfZSaPT2g78YGxhlhlsjAEgBCOBMTNcCYcxJi3HnjqONwEJMJ6OOoqXdaGUywgpNMEpaI2Y5XYZJYVECPEimyXChKUW"
@"juQiSLOknSX5fFakDQwgXdcbWZTKNMub/eHorJDcFrxylNbUcb2SIJLX6rV/M7O0ePUrX/nZD1ZWVopDuon0o4zygeFZp4k9TzpY"
@"+nGN5I/iSbWf6WRfyQtO6Ar+tNxzAgBmMBg4w+FwEWu+LKRkgefuMUoKWWrfIOWkSdIqsrittHalUhgwFY5tFZRinWd5bTQez29u"
@"bixsbW5+bWXlzJvnzp57P06ns+v37n0BY6wAgxn0R6uMstHK6rk/iRqt937hZz7z/6otvzQ+RehzUgE+rqx0Umt/MgE+UMbAAICv"
@"wTVzBa48aqR33nnnh0vZOPkMSBk5vtN36zM3Pa+dYFxWSikLY9lKJ6MWQwwZGybZtPCn4/HFJJuufPD+zV8UsgzCWu1Gq9EeNeph"
@"WgvqA8+3R5Yf9LAxlFFHSiVBSkmpTaUupaOQtsyD9j5tAeZaY5ylcUcjzbTUCBFSUYtySkgplCkopVIpKRXnyBggVhhwipA0Wut+"
@"b++5eDy+mKT5AiVEGaQQAYCSC2/YH57pj4aLZVkFjm2nYRhNXM9NarXo7vz8/L+qz7R/gPHS7te+dik9YWLpJDHUkRb8oWX6WOve"
@"Sy+9hAAAb2xsOAghhGs1FGUZBghgqrp2HA9dkWLEAlo1WJgP7FI6laOctwfi+9/e4t9B31GPIav7tLOuR2bT19bW2IULF8h4PGaD"
@"gTYI7S3LLDtnAJhSFSiFmIUxNxhrISWlWlt5WYVcCZ8xVjq2lRsuyW5v78JgMFhOsriRTZKFheWla525md07a7e/MBgMz7uuOymL"
@"slaUpddst9+bac/eWVhYuXrhL37mz5ZhuXoGiSlzAgX+sfZbOD0e/pMN/ftLQ/uf8OixrbV358dldb4cp21lpAlrnbvtKNqNp0q7"
@"AdjDPGc8G/vN2eVqMtx5fv3e+pWqKG1CCXYdJ1NGo1F/PLMwP7e1dGZ5K5mOI6WkUwvru2Ez2EHgVEorwly3xBIJXqa1XFR1pZSF"
@"jSFCGEwsxm0KMs9Lr8irhhCFD1IjwuwKsDFlVXnGGIwRNoQSwQhJNECGMS2UgtL1/bTVbOZcCH/a77cynnXyNDmTJUmbcx7mRRne"
@"39x6JUnilpQSB0EwatUbe4gSDQhEq9V+89KLL/9e5Ec3Xjl3bgNarfQRo+O+FkaAx4/BPK5B4LDnHoY3x9evXwfLshBjDAEAeJ5H"
@"x+Oxg3HlaG0YFgSDjWxqDKsqQyWSMrJoYlM/swDKxrlzBQDIfXOs0BH386zLIke9N8myrDXa3fUl50IiOS+kmENaY1NJyoXwuKgY"
@"YcyAEqARUUppR4GiyBhECcuVqJytrc3P8qry4jRzp9Pp6sryypsYaXrr9t2vEUJSy2J6MBidoZTGfhBO5uYX//O/+j//m/+POtTj"
@"J4z/n2ZeEzpBOfBYz4zuc7U+hvP9/ve/H9y48e58FU/PYkSl327caDT8npm/kM0C6Ft/9EdhndZFs9nMe1KWRVHUBdeKUHZX4wrP"
@"1Fuy0Zr5cGtno7Zy5kzj+UsX72dZxuqzixaRklGLTYwy3CCJKMYSccMrKepVVQVS8EhrrYbj0Xye5XUNyABGiBGsCWOFqgQGYwwS"
@"KrBsViilsFLSqrhkDGNhOTbCBLkIMOG88oejgb27vTH1HHeALMIN4LzVnvuQ2tZsOklmqGXXmlnmcFF9FgviCCGCOEmMBjDGaFbm"
@"Rb0oypXQ9zfurt34wKtF1//wD//wztLSUgwP6HI0AOg1WIPtN7bVN77xDfmw/Gb2kQ4cl7Q4ahLfozq8Nsbgq1fBfPvbLyFYA9J1"
@"uiTPtykhwthFIVeXlqbQbsN0OqUIIUz5xO5PsjmloSOVWiqrMRgNxejGm1Ml2HgymYwBIAcACUczXe6n+sVPYaXxYxKAyveTeGSD"
@"r8pqEWPjGiM0ZX5KGQATPMeChrwsIi21lfGcGQMGkKZKaY9g6vm+O56Zmbl388atLyCCK9dxJzu7W585u3r2h7Pzszfvr2+8aMCf"
@"AIBIkrSBEUHSSLcOdQOnZyd9HOb7OH5pdAqQznF5CfRxeODaGtvk3NdS1iqXRLKoHErsEgB4FUXdyysrk4cxFwUAuHLlCtwY3HDI"
@"mNQ4z9rj8SSgSuzVw1aGg8BxXXeyvByoeDun0SIqABbwg40co/X1qZuMekvIVHNKI6vMy3ollYfBmKLMg8konimKbKasypqQ2rJt"
@"O200o40gqG+kWdbUWvgYYeTY1oRgVnClMAFcODaNbdfPXNeVCIhUorTSMm/lBa8pJTCvqrAsyyZoXXq+H+dF5kZhOLJsp9jd2lrd"
@"3t79phAiNGAM59zBmEjbZlVelaFFraLRaOx6nt93PWfHtqz1KIo2mO0MnMDrf/7zn+n7fqcE2CzfeOMOmUwmtF6vp9/4xjfkvrgU"
@"H5LM+VgjPHyy++nRAXs0awjDcMg2uzk1YeZwrjwAGzAWGEvtWRhjXlUaE0Kp62pCsFSqoqJQjtLGK6vc18YQjaAI/WCnU+t0A2NS"
@"mJvjD4UZHXIwnyVo4VDrtb6+bgVB0IyH3cWsiBeRRiqqR2MkERagrCxJQyWkLyX38yQJB4PhXJblfqMRTSi1ELVJmSQ5+/DDD14N"
@"o9oojqerYRitr66eufPDH/7wW5PJtBEFoSqL0vECr+jMzf1/fu4XfvU//NznPjc6Yex5GBGeeQzY4jQD0DA8vgXx8D6EO+++OyuA"
@"N3gmLGrbDYWQZIQkShOS8QkNcGOrNl+bLiwslI+SJB815JdllOcDSJKyaYyhrhvdv3z5cgoAbGdnBxYWFsS+G/tIg1+/fh10VV0y"
@"unwpiZN2msTNvKwCKSrLc4ORBk3KLIuyvGohhhTBlBNCqsCP7jWbjftS65wXnHk+c6ltY4qoFFpoLTRTQjAuuSWFcA1ChlJb+GGQ"
@"Uso0gOayKshef3huOhmvaqU9yTm1mDXGFpueP3f+vf6gNz/Y678SJ/FqUeSRxawcCDZVWfiVEL5WhiKEtGOx3PW8xPP8sWWxse26"
@"fcHFpmX7b802Z4vmbNOMBntL/X7fkkrcBVbe/Jt/83+V7ltDBA+Iyc0+d/ZJiAbQ5iaw5WVgadp18lxEWGCCRIYTkdQqTj2EkHSM"
@"0YiSijGEFMaEC2nl6aQjufYwZbHrBRu+Ew61ZaWLi4vx66+D2sfJ8Kzj5cdQzWzak8myPdh5e1EIfhYBQoxRCQZXEilkNHimquhk"
@"NFwcTabz/UG/Ph5PZputRmKMdhv1+v3d3d2zw+HkHGVUx3E8/9KLL/034+lk5kfX3vxWu1HPjAFNKTH1Zuu9z375S3/nL/yFX1s7"
@"oERPXMY5ZdnsseU0OLq19ciGBvTOOz+67FJKy1Jhy2fCGDZwHCfXWpt+v2+KosgP9M3itbU17BM+S/yQcl5Wo92Jj123f/ny5SkA"
@"4DfeeANeffVVc4hWs4fDIUuShFMh2kk8emVvNFwu0ywEioFiCkopnOVZx2iFjTGo1uqsBzVvbFMvazVq95jngZQSI4mwlKUjlXaQ"
@"UkgphRRSqMwqKpVyNNJYC42kUTZoQIxSrbRGhDFBCBGC8ypNktAoUZ+mWWM6nay0Wu1up925iwitNtfvfbFIsyXqsExrxUCDznnh"
@"J9N4WWmDRVUGjuNmBGMplbEQwSqexkFeFPHC/MK7nZmZD8Igqoo8nQVtWFoWU9917tU6c+9RSke1Wq36+te/LofDIWq1lF5fz+V+"
@"GOtpaqrr6+vW6mrJxuNZHMexF0WMmUqGWV54ioug5EUoK+4qUMAw08ZIoxGRjDKFjHTzoooMYqXr23uR4w0A6cHa1qD/jW98ozyC"
@"1OEkNWV0ijjwIf0woCtX1gnAqjXc3AyToojKPJnDBDwpjVGaWwhhhwDwtChYd3P7ecd3YTIdhd2trRUu1SxGyJpfXLixtbW9lKTp"
@"gtE6ZLa18fzF59994w/+6K8kcdJsNeulUgYFQXDjq9/8xt8K//Jfu/3q46dCPk3iDh0TmhxMbMEpasWGRlFrzbKG2Id5WFjYFQCX"
@"P3Khzp07tz/V/0hzmnabOGlqW1WuBOdB9cqXLvb2aVX96quvHpasQFevXuVf+coSMFb3h7EAValeLYiqouBn8iRdrNfDKWCMCKG5"
@"5XrVTLuzbrtBbIykBGNdlFVNa5MjhJDWnAJQjbGSaVrUyzL3AQDyNHXzIm8AYVrrBx5oVRQOQchQi1WAiSXL0mPUGrlhMAyate2F"
@"sys3VMWvjadZQ1RVQ+OiZlmk1I4ztjx7wpiVIGM8Nehd2InjiAthCSE9PZ5EVclNkmWhUopkeQ5aSWxAz+3u7f4iQaRktrUXRMFO"
@"q9G8X2s2Zo3iM93ebmd3+x66c+fG3szM7Iezs4sTBgDf/8PfKQpFRgCQAkCBEPoIzvrwuxx00R6BBCoA4I0GwKDRKGmSRGk8Cggh"
@"SjPBjcTaYGw0GMqVoMhgUhZZlCVpANhIv1YbUwROkVfLZV7UmG11Ftq15ocffnj34b2gx+Fxn0CID+USv3IFyHAYWrbcc3MA1/c8"
@"SRkbIVVVklEQRWoVWTqTFVWnzHMvrAUxYbSKIEK+d2nt/v31fHdr+4vaqM94vr+XJGmZ50VLpdnFyXh823VofO/uYJ5RaqRSBGHs"
@"gdSN85ubDJaXS/gk9vi4pBw6QWx7ZOn2gPv8uNfro6w2OsBO8GOEx4/ZGR8JsAYA0+v1vDiOG1ank+rxuNjHPnmi+thv/dZvNXzf"
@"r0+Lvm1VTC4uLkI/Hl/gaeE0m+E6tZyO0rIhOXcsi0khBHI8N/FYEFsuSyklCklFDCVaYUxkmbkSKBAjjBFGa4tJkApRQ3SlOWUM"
@"ISEEy4uCSAFG8soty8riQvjGGMMc4vvMr5hNUo0wwcbY/e7e8g/+7Id/CWFwOjNzd13XHfqeV969e+dza2u3L2d54SOM8XQ6Rb3+"
@"AAwYCIIAGKGAMNJhGBRZlttBEKjVs2cnaZowi9rrn/3sZ95M02Rmd3f3PMI4f/7SpevtduuelrjIssS1bVtTi+ZlWWSay9Ekno5s"
@"Yt/5H//tv90HAA4/ntv7qFRwkFzg0R44vd56WE4Sr1J8pirEQpVmzSRPG0VWek7gpjZhhQEgVVX6CoxxLad8iM3DlmNnrlfbJdTe"
@"Rpa19uKLLyb7aGg+Dav00d83NjZqxlTzSGIXY0W1AUuU0tJIYQIAXHGstXEm49HspNdfEUZhhHHh2a7BiNAPPnj3pThNz1uUguN5"
@"u/fW11e1UrOMWcMwDMq33nrneam0hTBWoR9MvviVL7/2q7/23/8vLly4kOwDwOCnVFBwwtDBnEJZHEYQCRQ+OTj44Zn4OOHd+vo6"
@"81Y9alkWnU6nw7vPPVd9u1bTq6urj2O1P0ipgtrtdgIAiZQN841vfUMZY3CyszOOebac8YxpDhw0ypHtFlwI7IV2FUT1rm35pQHh"
@"FbIkhGCppZTEjaRiOHGpVoT4DHhlUl5V1LGYyATysIWH47hDbHABGLUsVEbNcKw1VoQQTcGYwXBwhijt2bZXVlXuDvb6nYpz12FO"
@"4UfeQHDuJUncqoXRcDQazwEgx3FsKMsKKsEBIQCMMAjOQSEBrudDkmR+r9/Tq7bD97pd9/7GhquNeUkp0aSMkRs3bzV83886ndm9"
@"KivsW3funqcU81de+dyfDLe35rvd7kuzM3OTIPDG0zSRv/H3/483Lr300p+urJwbaK3LZrNZEEIKY0yxL/P50WFYX19XdYDSnq1V"
@"YgpljBOKjaEII40RKZTStjTc18YYz/emUiFsjLBExe2sKCKL0matbkxUq0swjN+/f/8OAJRwsrGtcIQreKLD3u/303q9PiBENrXk"
@"DWEAC1laSmibEMSMNKYUle17QewtOR+Op+PW9vb2pX7Zr1FGYXlxpRsnSbHT3fzMdDI5e/bs6q3tnS7sbm+vMGZ16/XmZO327dlO"
@"u6GM0fV+t/cz27du/fOLFy/GAAC//uu/Dg9ra49jqjwO1XYS63sa4AY+6jH6GGl/ZJEJALAwDGkFlZypz8RXrlwxV46mjD0s7f3R"
@"Ijwi9X5IdocAwIQLC5PJ5qbNlHxOMW0bTKY29lLHCNuybYpAc8+2E04IJ5oJ27ZkkmT2aDShzBg2lcmMrKoZUUqLUiIRQhhjxgWj"
@"JcLC1YICQRprIJJzTVhg9+W0pAKVjTzNZo1SuElpRTGxKLWMhRC/9OILPyqVcMeD4aLWmsVJPFuWVd0P/IJiqsbTSViPaizwAoMA"
@"dFWVqKwqbDGGirIwWmnEBYf1jQ233+uxeq1mut29OUSxipPYpZTZP/jhn/28bVmFMZq22u3N9z94/4vj4WgxTZI5JeXts2dXyziO"
@"myWvzrE7t5/HWt/KyxJlcYoXV+fXbt60t6MoyJaXF6ZN40yh1coxxlLrP8PT6XMoy7JQQh66Hq2MsofUYmnUaGmlhJ1nWW06mTYn"
@"47hlAAhjlDPGuIFSj0fjjlbCYAKAqrJWFCOnfP/99y78yq9wOPlY1ydpZ3x0PkYA42r91jaSSVXDNkLIsxVI7gthUFGWjhLCtyzC"
@"Hc/RZ5aX1u+t3/vM9tbWK10E1dz8wgdRrXnv3Xff/zkhdMowMQgT2Nze6niuy7VRpihLy/M8JJVYzRGPAKD76DzCjyeM6EOQdscJ"
@"7eOE8ajf9RHx7rFrRuHwNiZ94EZkq9US8OMRJ4cN9D4JdMw8wuo+ik8f/X15ebk7nU6LajptaCESFAQoy8YzlRKy3a6NhpMhmw6H"
@"c6ZUHtfSNgCO5MpFBCFAmkmpsDEaI0WUAjCYGl7xolFVpScqaUvJKRcSSS0JISymFjW6kh6vqjphNPPDYKiVwBYhXCthsGdPoESq"
@"FtT2PMdOe/3BXFgLe77rZUYpqsAsIUzqhGBVr0V9ikk1mkwak2ncwBiBu7KswzA0hBDVajYZaK03NjctyphZWVlJeVWgjY11d2Zm"
@"xhgN+s69e89HUSQW5hdSzjm5u37/3CiO3eefO//DpTPLCQjwhqPR4s2bt14EhIzl2h1KWTbc3ZXvvvm23Wx3NmfarRvvv//+zvXr"
@"Jmk0snhhYaGaTqdJPhpFlmPKqjKMEBNkeVpLyyqwHIczZk+LIveFkLaUwrZtiyPfnZQV99I0bmk1nbN9t0nbMwkA3IbHzwo+Dqxw"
@"0rhSA6Tcq8+MKUkkIsovpPakUgh0NVMl8WxRiVDoCtnMEgxTaNbqwzIvNvZ6vRfvr69/JQyCrXo96m3tbj8HGmyCCN7e23XCKHQc"
@"xzNaKWzAgJaimU/TxmH3/dprr6ED9MjHIfCeJMRADzPg+kleT48pLD8SSgk/ZubAp/yQgwG4+fVf/3X9cJzKx9zter0+AoRGRmsK"
@"47E/qLxhN94j6bAfpEX+iijlGUZIhYjBWgIyxmiKWAUYCzAa80o2OXAouXKmk1G7Koo6FyIEZZABAIQRUEal43kxKwgXFbeUUSUV"
@"xLpza60mlfKxMZYf+LHnBeNmo7nth0EvS5NZzjmhjAFGSOVZ1vRdZ4IxQgiBrtfqu57v5kVV+gigaDTqmjKrCHw3GQxGM0rrKi+S"
@"TGnlM2ByaWHh7b29bkPI7urCwsKfUmbRXq/3JYdSWJifW499z+xu757Z3t5e4GX5JcdxxdzcTL/Vao610U6r3hyMB8OZVrvV2+vu"
@"zUohsGU5QTKdPO/7vUmtHm6n6WjY3VpPLObGlFJdqop4npNYhGIgRhgpdVaUNamUgwjSymgmsrKujNCWxUoAYOPxZAkM0g7nrs2C"
@"z2ze2kyXLy53D3hpJ8XynnLU6TKfmVmfbNis8mW98DgnqU2ZrCQPQt9VJsXZJFmdDkdtZMBgjKpms7lFKFHD/vBMUVZ1xhh1bFuO"
@"xlOPc06LssJl+SDsMQqgqjjESdrZ3t582RhzDSEkH0GLHwFxngKVtj9ufexExG9/+9vw27/92963vvWt6hBrfKwAH7boGADQG2+8"
@"YfaNR0GvvfbaYc89DvOJDmriQ2YbfTR+ZO1frVlvv/22ixBaYoz5SGFfIuwHls+1j2/ISnlGGlsx7mOEcFrmYZ4XQZokzXQ6ncvy"
@"LKLM5lVVRcpoRgGU0YgARdLCtNJGV0mWLSuhbMFLRyrp1qNajzJa2ZadMotNao3GnuW4sev4E0dzlyJUaKFNWK9Go+FwKR3k9bws"
@"64Hv9aMwHBBMeVUJBqCRH3iTvKysKPD7gDDGCBFAOJelZIvz80RpQNPx9BwXMnIdxxtPJsvLi4vJhQvPZRghizG896Uvfuntt9g7"
@"P/uDH/zwK3u7exdcz6X37q+ni/MLg5WVpU2pNdnpdpfDejjwPH9s2Szb63XP84rXfT/ojcdesywr3pltp5bFVOiFE8JIVqRZXnFu"
@"O4yJoN7YpizN+nu9S2mWzRgAY9tWlWZ5R024SwkVlmNlSgrPKDmugrQTF73nd272qsVLXxjsO9wnyTAfdBMfBzHdd8hX5UoNkrU1"
@"yJvNoQ1ShjOd+Y2p5xYIts9zUUZScKcqi6goeCvNkhahFreYlY8mvcWScwBlEKNYj8cZIEA6y3MMYDAjBMxoAo7ttvb2+r/wxrVr"
@"/wIABvtyQEeBLU56ocegrT4hL2VZzly9enX67W9/e3wKiKahR/jcBgAeCe9H1xEZuqN8/cfFQB/hfB+S4tEffPCD2rU//d0zqOU2"
@"kDS24/iFQUUhFPcty6oAA2CQHlBkGUIUlqra2+0v7XR3L6VpOiN4FSEE2gACY6DkFfelFLagWBmpiQFkJhX3lJaEMiofpnGF69q5"
@"lIIho40dhtMoqvfyLAuyNA1ja1objsaznmWXYS1MklThMKoPzjLne9MsbbuOUwAYe2dz64Lj+tPlpTPvl1XpyV7vPICxm83Gfamk"
@"NR1NojAMq8V6fWoMkKqq2oHnWYsLC2CEfH5vd6+khGgAZfp7g88paXwuysDzHTMcD0iWZ8hKnHA4GPrTOLba7dbEdxyZxkl7b68/"
@"PzPTvnXu/Lm3siSNNADZ2Ni6MI2nqwD6g1q9vmeMwY5le1IqppRigjGBJkhLJLAAzaTkNC+LepZho6SwCaXCtezcSEAIMK8q4SV5"
@"1qLjycWcYPWjH/3oew+9ssedA3QMWP9xFL4fMxAXLgC/evX35Lc/++2qX7/frGLuUNu2ms1mrx7WhnmR1ePJZDbN8lpZFb4yyuz2"
@"9tpFUVLf9bVSxqrKCmGMlOe7iFcCEMFGSIkQGFwWmZ0VhdoX78IhNdrTJuROjKhCCOn/7D/7v1KM6RJCaPTd7373UTMLOokAm0Nw"
@"nEfhVw/VQA85oo/DeO5fEP3Aj7llje+N3aHa6WRZOY8sb5Zz4VWlcEDp2BhiJOdBQQsFCqgxmAhRUV6WQZzGtelospwXWVMo6QEh"
@"WhuNQBvEhXS5lK6oKpcngmJEQIrKBQTGduzcsWhOiVWVvLR4XgSKCt917Wk8nc4N+8NVraVba9Y3HM+LOS/qWkmtjZ4IKa1kkjTq"
@"jahbb9biIitrSqmq0Wxu+443bnXau1wrEEJgSimd6bTXjTZqYXauQBiLvMwXyqIKxqMRdSwLjAFHKkmVlhITQhCmTllVOImTF6aT"
@"uBYGvhX6AeRZDkYrk+cVdLtd32hT9EF1ev1+q1ZrCGpb6dLKmU0ltTMajefBqGiu1doihBWqUhCLrGkCk1OL5pSSUmkgUlR+VuSh"
@"73tTf95br/LSj5OkppWmhBGFMdVaCuYHjS6mWOU5D1ynygijZy0tejvXrt2/lSQ6DEP1cPDZUQkYjTEyWpv9rJz7m9w/kQRFCO3v"
@"nDIA8ChG5Nm6GfNpdSuLq57tWPOKqrOMCWp7gaMx5kJqIWTm+K7XTdN8JS8LBgYZP/AhLwtiERuUMqC0MpHvgzGApJSr22+9NQsA"
@"4308cI+minzEBbfPg8RHGL399fnDyAoPa1QBYwz6J//kn+wURfEz/+Af/IOz3/nOd+49rP3jA6HsQSWC0SHE5qdhd9CHsA2cpA5o"
@"7dy8GQTzgZESvMFgukCMDHhaukojq6zyACGEldZMSs6EkE5R5n6aZfXJeNIp0qxTShFVRREgjA3CWFNCKtu2c0BYV0URTcbjmSRL"
@"IgAQURhmruMUrucMMSJGCREKpQgCMIRgk5dlKKWgtmVXFmVlo9HYaM/OrFuukxPAUBSFy6UhWkosFFee7U4ANMnyckErbWEKEmOS"
@"L8wu3p1mib+9sf553w/jxcXlW3fX77xQ8aqNEJbdvf65Wi0cWJaVSalgb693FlOKRFV6nIsQYyRrYdjP8ty9tXZ7sbvXBS6kPrO8"
@"ohzXlSWvRHe369m2pRr1ejWZxg4AwPmzZ++98rnP/rARBWJvr3/RdZ3pufMX3hqPRrWbt25+c2Fh/u2FhYXtJJm2ms32HjFIlkq4"
@"Qgga+P6IEKI5l66S3FJGUcbsymiFtJKWbXkxtXBVFDKwbZoyRjlgXLYazVtO4I8sYDyXBQbL8MBqFj5CVdUgPIII8jwnQkxZnucQ"
@"oTnuzXIZxxgRkmFSWkS7rrbtjLdaoQKYUwCgu90um5t78H+ATTIeB1bRaIgFgOpghvhHP9r2HLjb5pWaBaM6pVTBzk73/PrttV+s"
@"ZOVPJtPOZDqdnUymnlIaFWUBQigoigLiJIXA92FhbhZa7UZ+5tz5/+B/87/9D38DISQf9Xn/p//pfxRGUZNdvvx1QQriZCgTc3NI"
@"zM29Uj4C2XzscO9TOg8Ffn+v/aF13IfyQzDG6p/+n//vy2Odfc1ovZGORuv//uuvdzFGWmtDjvJ20AFKkdMW6PVjMLwfyzw/BIYg"
@"AGDT6dRPVRpkg0mLGOPLSkRclCFCSFFFoJSFUylwijyLRr3e4nA8XkyyaWc6SRaqsgot2+IASGuj5cxs545j2wUXyuNl4Y3Hk3aS"
@"xg1jQDcajUHkB7mQwlVaIQBQBCOKMAaCkdDa4CzLmlprVK/Xd+q1erfWqG0HUe0+QmRCGM3AqD1dQoIYq7TWxomsbNa3kr2sZMm4"
@"WkmKxHUokFoY1IVU5zY2tl4RXIjz58/e4lw6t2/ffhEwQmGtvpuMJ2e9wJ9gQkTNC6bjOK47vjfJ4mQui9OFrMwjmxE5HE0aN27e"
@"WN7r9enMzGx15syZvOIFjqepFaepa4wGZln5eDh2pvEU+X7QPXf27HpUC+q1KEpa7c5uq1bb5kq6G+sbP/PiSy/+tmUx3d3bXT6z"
@"+tw7w97uBcvzkpnOzLYSFQPAaNjrn9GgmOt6U8/3psoYRBCRlmXlyghWVcJHhhrbxiUhjLuWnQb1cLfMShRn+Wy70RgbjCqtVEkp"
@"KTwvKozhhmsZGWmoFoZwVTBelI42xnUcu2ReOKn5ViqMrlRuHNvzCqAARgimVIUpAGhDKLXYNM9jJhW26qHfZYGbWZbjTAaj1njY"
@"nS+SsmE7vuruba/s9ra/yIuqjRGRCAHs7OyeG4zGdd91s529njcYjX2MES6LCgwYaDZbyvc9qZS5ef7c2f/4m7/8q2+PdneT/t72"
@"ArHJtwIvILVa1I2zbEVxZbRRvBJyFLj+rfbiyv2zs7MDI2W1OZmU3/rWt4pHg+cPE+pDcgCfCDP/8T/+x4vJZPjlzY3t5+I8TTyP"
@"/avf+I3/292jiOjREaNFjpsNYx4T93ys/e3RQO+1tbWQlKUbzkV4uDtop0l5DlMUYYoqUA9UqpSSCFn4VcFdobVdJGlrNB4vp0UW"
@"FEXly6ryKKWSUlxRZseO7aRBFKRFWYb3bt95ZTyZLGCMsla73m822hMlpD2NpzMYIUUYkaAUNWAIIVQAIIUJK+u1qBf4/iSs1++7"
@"rnfTdpwPsYDNhYsX49XVVYkwlvBJonU4wMYBe++/H6z1dy4l08ls1GyXWRKfG+7tvUIc514YeIIQlhit9d3bd39Bg7bPrp5/s6wK"
@"x3G8andn+2VtDNnZ3b7YatR3CGFmMhq3d3u95bwsmpxLrLUkaZrS0WiCHNfRrVY7nUymDhciy7OUA0auazukVotUGAbFTKdzb2Zu"
@"7g7SYIIoGNu2zcqy8JbOrPwOL6tFo7QPxnhaK0cZg0BrsCxWhr4/MhjjqpKWb7FcYWyqqnArLn2QGruekyglsUXtKmpEQymR5qK0"
@"MNZECEXStIjq9fooDNxJVXBvZ3d7YXZu4b4fhWVZ5MHm/fWLnh+kM61md5LENQzG1JrNUZWVoUagZtozG9pIO52M5zGlghKWuZZT"
@"5lVWU1JTxEhGmbM502mPeVlF08loZTjsXVBSsaoq7eFotFBkRVNJwYSW9nQSzwmpUKNZ38OYVBsb2wt37q0vTOMYd1pNvTi/MJmZ"
@"m9uqypKGYTBeWjn7o6Is7iFiJFHmq6Ph4CVtjImTuCOUsSjBGgxQx3GHfhBsGG26Qgk5nk5tTOjdRqO5azN2nxFri/l+f3FxcfKr"
@"v/qrlTEG/4t/8S/8X/u1X5OWZRVSPkghHES4Pao9/91/7987Wxr5q6EXfsGz7f/Tf/D3/t711157DR/MQ6FjOmAOBdEfMV7k4OBv"
@"AwCw/vbbNUX0+UESL1NKWVUVjqpUQyvNHN+eUMsuFNdMa40MKCIED6ui8rIiC3e6e+ds2y5cx0uLPK9pJW0A0JHvjQBjPRgOFqbj"
@"uBYncUcZ4waeN200GwNktFXkRVRWZYAJVsyyc6OFhQBpSqiwXSd1HDcJg2BUqzfeo4S92WxG9zrLF3orZ84UYAwcIDoA+Pj0uI++"
@"9xtvvIH2NW48+u7W937v9+Z4lS0H9brp97uXonojdZk9vXnrxs9Tzxu//MLLH0xG/db6+sbFne3NV9ozc9+rirJeq4faYnZRldXc"
@"1tbm5e3u3vkiLyJtFNnb67E0TREgBFobRAgxGBOhtcyZbRPXto3rOAXnwo2T2GIWHZ9bPb9uu470HBd1ZtrXV1bO/On2zubzRoFv"
@"22yn3WwiXvEVrU05M9vZTrO0lZVF5FhObji3lTFGI4ORBmoQMq7jTrTWRBtFtcHGGK0JIVUQ+dM8zgKttdVsNkaAsZwOB+2N+9uf"
@"W1xZ+f6ZMyvreZH5f/ajP/sLrcbM/cufefmHSTIKd7d3X2jNzG4wTGAcTzu+5U4azXAy7A/mdvt7Z+dmZu40W+0BRhZP0mkNwFBj"
@"kLZdexC1mr10POmM93YvFaWIWs3WLqZkokGrIknPf3jrxpU0SWba7foAI1oqhKw0zmqjybQheIUxJqJWj4a+68s4y2o7O9sztVrt"
@"N771F//KP86Tvc9t39/6X3R3u5/BBIuiqJzhcNguqxITTAxCGMIwrAgmZJpOrTRJcS2ql8srKxvGQIUpHrc77etSqVv37t0vhdCt"
@"3d2dFyaTkes47vW/+Cvf+tc//5kr77706qvZfljsQSPxv/97f+9/lmbJwmc++/n/6Nvf/nZ5sKxFT1mgRgCgD/BnmSMsM7l/8+Zy"
@"Qchclier08nkOdAAlBFhABvHtmOtAcqy8JRStlQIa8lZmReOBG2leVYvsoJihJQxMlRC+hRTLpSkwiC0t7u7cGvt1pcJInx1deVu"
@"rVZLqqIMszSbUUra2Gjj++4EYSLBGGx7YWw7XswIUX4YjCm1B67nv9duBH/8hZ/9pY1HyQnzY1fF7PMk0EMBPoieeSS8B3tmxdd+"
@"4RfuA8B9Ywx9880/uceAzqd5urI4v7w+v7x41yGksmYXiu7ObjgzNzv+4he++vsU8Wh9c+MSr2RYloV2HCdbWpi/mWZlI8niplAq"
@"sm3LGYyGVl6WZq7TAYQJTtM0mownWAW+7nQ6GhlUYIwLQgnf7W5fjJMsIhSXnuPNLiwsLDqOvdxqNnPLaf9XV6585d/cuHH9hfW7"
@"t7+FkEZKadswIi1qF5Np0izLsu7Xwh6htBJV5VcVDxHGyihJAQDiLGlKLigmC3eEFJ5ju9ON+5vn3MBNfdfNiYUrLrmfZklgDNYX"
@"n7v0A0yRxNQu793deGU8GZ+rNZtDyqDodXtzjVpEao1ohJk9LcvKKYUIp5NE2547zMrMCf2gEkJb00m8GrpBWlXcEkBGrZnGhlGy"
@"IURl90dD33ZcKIvCB2OgUW/t2q4Tb293V7MscxdmO9sAQDmv2HiS1rUBcX9zc35jfb1erzdav/RLvxT/1//lfxEpwesIjBmMhk2k"
@"EdiWZeLphAzGEyhLDoHvk2ajDkmaoGmSwCRObKXNfKvZqLzA87I0oyUXn7Mt5k8mfb29szXb3d2bc1z3V/71b/3uf+/uvfXvOb/9"
@"34ya7fbv/uZv/uaHa2vvNzZub1IOsPMP/+E/HBoDMNzdDaZ5enn7+nUbfec7xUPD+ZHRpUe0igEcTQlzLOrk2rVrtNXyF6WQ85gI"
@"VykBrm3fE1x2BOeREIqOJ6M6RUS6vltyrokEoXSpbKW0hwggSux4eWVpczqNnyvysglSG7vuT1Rp8Ic3PjhXVWVneXHxTqPRmiKj"
@"6XQync2zrGW0IWHgDaIw3MuKIrRsKqKwNrJtK8eEKERI4tnB+15Q+6P2wsL9l19+mR8Ap+xPPuBjantHdubsaxLRX/jCz+5orbvX"
@"r1+/CW7ZVMLUMpW3hFTh6nPnNgEAxvHg0t725qXxcHze8/xRPYxGGNA6JqDG46QjtqvPLCzMZ2XWYAjQoucUxA8CPjvTji1qp3fW"
@"786mWRooIUFq7VGCaS2qSS74dDQe+7s7w5BQEvYH/UXbcdBz587tEEp+5va92/eXVpY2tdJvYkpxnIxb9SjMLObxPMsCDYAJpRW1"
@"WCGNonmeNizLjT3Hyi3byQzBoqrK6AHkFsGde7dfyfO8eenSi9/DlJogDEej4ejsdDJect1g9/nnn7tVisrhIvMNwnZ7pvNhrd7o"
@"pVkWBGHQs32/yMuqVkkezM/ObhJAaDodLZqx7iRZXoueC6/H48FsVpRNZpFxrz+qJ2kanTt3/o9G/X7IlXDee/edX47CSM7Ozu6M"
@"x+P6JEmsJmbs3r1754VSdGFuZqcoSyakMVs727OtTjsbDUdWnheYc/U3/s7f/nfR17/65TXbsXsWo/M8L+1JPHEwEFNyDgY0TJMY"
@"9np9NJpE0Om0AWMC0yRBZnsrqHjFlleW00BojLQBi1I+12kLz/3cWF6WUz8Md0ej0cLNW7f+p1EUagD0iz8c/EE2mkzm+v1BSyn1"
@"9t/9X/+d/+fK2dXNWx/c+lnfde9+7Zd+afafnlt+jtY7QwDYecgEg+gRwIxHM3zMQXzoUYf5YeqfdLtdx3GcFk+LGli026gv5cPB"
@"1On2+5e11jM2YxII5r7nFEEQToqKO8PB7rksy53Q95M0K2cAGaWU0oC0gzHTjm2nmcqjtTtrl0b9QScI/eLC+fO3ARAZTSYLvKwC"
@"JYRlQKNGvXm/1Wp0Cy5Z4JJh1KhNmGMVlLGCUbrZas38aPHyc7cWo8XRIUkGcwwYAY6od5vHJCbMI0qdy5cvp8aY1Bhj3b59fQVz"
@"paTJA4cxMh2PG6CM7Xn+iCCC0zRp2TYtBeesLPMwdO1kdn7hupJAI99/WSihPD+YUopsQiwutWJlVZWT8bhGES7nF+Z30iTraKVa"
@"L77wUm/dWQ93uju1aZxQuyzl+9evL+31+80kyejlF194b3nlzCYhpJxORnNpktb2unfnw1o9jSJ/sNvtnnF8Pw3DWk8yRTivgrIq"
@"gkYDbUWuP+kXZVRllev5Xmy0wYSxSkrhT6ZlUORlFCfxguDcJXi8mJfpnJKKrZ47+97MTHuPUZpLzjEvK7/e6gzzNG7d37o/r6TG"
@"kecUQhmLWKySQvKsKFmcZK7U2hCEi15v8ML9uxsvIIq7hajq1KbSo14xPzN/13IcWFo8c/vNd97/Vdux5n7lWxffD0N/aLTBCJNx"
@"nMZL43HayvLC8suKM9vWQmkzScczv/vG7/8v1zfuvf/5V17JG7Vo2Gq1QqWFMxwNUVlUgBCAbTFQSoFBAK7jAKNMCWUwoxTt7Ow6"
@"xGINRlnpeX4625nZllr2/KzAjTDUZVXNB4E/cB2LWZT5eZo8N51Oa1VZUcU5aGN+eXtj44u7OzsJZYycXT17c2dv66vDafILJMmy"
@"3/qt3/rPf/mXf/lNAOAUDmd834+W0gdqUQd7GeFh5o0OBgNXKWXpqqrfXb/zlZwXM3GcV1kSv6i0PNvotG4Hfridl7k/HU3mRv3J"
@"QlWVQb8/WO7u7j43M9tZ86JaGk/jWWQ0CaNg6NreYLfXXd7Z3jqLEFSrq2fuNJuNOE7iTpbmjbIo6wRjGUXRTlSv7zFGuAakGo3G"
@"wMZYW75d2MweEZvcmplffOvFFz/fe6S9DhHUJxlH8gnq132lNbq5uUnLstQXLlx41NMLm5ubbZ6X81pUNQpgeKWE7zl9EQQ1Wolq"
@"PB6v8iqvUcYyrZGSSnu1qNazGRNJlTTOPnf2jbmZuZubW5uvJPFktRLCr9cbu41mo3t/Y/15ghC4jleUZRV5oZfWgiiRUgTKKNTd"
@"3cNKGYMJzZIkqW6v3b58//79C51O5/352dlqYWFuMh0nViV46EkOZYlommYzFedhs9HZsCI7v79x5wu8KEPKWKk9lTHGuOCVm6bS"
@"CvwgdRy7q0FDUZS1MAqHlm0VeZbXy6IId7a3P9tot28xjEEBUGlk7cMPP5wBBEGr2ZiOxpPZ8WS8QDAdd9rPX0tH48Xtbu8Ms1nf"
@"Zk6xs7P9ktamvPTiCz9IppMzCBlz/fr1n+e88s6tnrk3v7Sw/soXvvi9PMtrmxubZ5XStWmc+L3hoPXln/nav3r77fe+eOP23edb"
@"jVoe1SLZLnldSIUpIXYYBKrigkynU/bm2+99bre7N/ral754Y3l+6a2yKp7jVbWCCSaVUGAAg+/7IIQEqcy405lVVVUFxhjbYhTx"
@"oowGwyGtS9UTVUWDyHds2077o5Hve75YnJ3dcSybbW5sNnr9nWCv36ee64DjODAcjgBj1IyCsEkIBmbRvyS1aCEgf6iU/LnNja1/"
@"f+PevX/8nb/+1/+QPuw2+siCHKA0NfuYCz8m4A+L3GCMQVprOhwOvaqy2MbGey8Ptro/O51OLg3HwyUhhYsx5QgRKbmkO7tbq/3e"
@"4IKsqhogrA1oQIArajE+jqdnhdFjz/LiIPAn0ySu93p3XwJtzNLC4gez8zMDRizd7w9XxtPJIsFYu547abZa96IwHCltiNGKOK6d"
@"WhRry2WF6wd3G/Xm236tfe/ChQvDJ+gYOcn1KG5W+2B4BgDANaZRVFXt1q33wTaqjMdFPr+wYJQd9JVl5VVe1MFABIhaBgAJXkW8"
@"ykNRVX7JuZPmpcPLqlbmOJhMkk7BK/nSyy//S8/3J4sLCzdHjpMIIeYmcdxGxpCF+YUdqbg9GU3qWZ47aZJ6o8Eo0gAWIxSFYYCz"
@"LHOGw6EdBP5IcEEoIfPr9zeej0IvW15eub20sHDtlcuX39rr7V02iMh2p7NWFlVojMZaa0sJRbXWNB5PFtIES9u1UkaoGI+ns1Jq"
@"5jtuXFXC4WXpu8yZ1uu1oWW71XDYQ4GOUOSF+TSedpTULI6TxmQynbFtCiNjwskormNKhJbKtSkt7o2Hzs7uzqXZ2Vkn8HGSJJkr"
@"lQqSJJ3p9QeNVrvZD8Lg3PUPP/zlIs9ullX17uzs/G3Ps8ow8Kaua2OPeNlut/eclBorbey9fv88r6p4eWl5G6FR+uGHH67Ozc6Y"
@"8+fPjw2s+7Zt2UVZyd1ur/Ev//W/eWV19cz3vvyFz//91bD2hfF4/M0kyyKhDKuqSmdZNvSDiGsE1LIttygKQBgDwhjyPHMqzheV"
@"kEuu4zxnew4vy8KTQmnLsnJCKeR5FpRFSY1SEMepSdIckjRDZVkapQy0mw3U6w9e7A9GlxhlL7card8tyuKv3N/Y+I+73e7/Dhlj"
@"rEcHeW1tDZVl6S0vLxszGpl33n0X9YWQnU5HAgCEYYgdx8G+78uz586VD7O1ON6OG8rLgus3ry8Pdgbf4Fk1B6DVNB4vFkVVS7O0"
@"TgnjtmNle73++SzPWo5tJ2VROnmR257rJvWoPvLDcBgF4cC2rGIwGiwkad6qN2vri/MLm8YYyithx+m0k06TGWU0tSya1aJG17Zo"
@"pQ0iGCHlOW5MCFGOx0rX99Zr7frvheHC9oULF9IT8hA9qRBjgHUCsEqHa2u4deGCBBjSjY2MIIQ8leeh4jzgsmoYAJbz1KtS7lgM"
@"C4MxAa0RF7zOeelOp2ln2OufH41HzyVJ3OaVcLngjm058cLKmd9uNps9hBWe7cytT6cxS7Jsqbu391XPseOwFg2rogr6/cHSYDRc"
@"Gg4GPgCWrufaZVlIbYyIwnC9yHN3NJ4GvUHfNVrarh8mFGPk2g4njPAzq2e2ZmZmxZkzK+8uzM7tpFlWe+A93H+ZMVq4jptNx9MF"
@"rYxluTQHg/VwOFimjJXzc3N3AGExGg/na1FtFPp+XJTC2ulunzdgHlAcOaz0LDuNk6yutTaYEMKr0lUKSBD6IwxG8apC3V5/ptFo"
@"ZFEUlUWR1waDYZAVRf6Vr3zlBxjRfDruXdzd3X3ZGEhmZzqbeVE5eVG4y8vLHyil2M2bN740mcZ1xuyw0a5vUUSH16+///kgCGSr"
@"1Rxce+vd2mQ6iRYXF0FpLaqSQ6PREK5jjba2tmv94SDyPD8LAv/Pfu6rX/sBJfjrO93uZaU0dl03RxhleV7WEQaVp2mtLApWCQ5V"
@"JaBRi8BmzJScIwQGtDaaMAaAAAvOgRCmCcaoLAskhATLtgwXygwnEzPo90mjXodmow5SaxiPp0AwhrmZmd3ObOdOb2/vFdd2cvrQ"
@"RSYPMKcXFADka2trtsM5tWdD95wlNEDIyiSZybJpNB3vzVVZpv+r//Kf9YhG2f/3n1+NmOWyZDLqJFn8BanUnG3ZMbOY0ICRMhpT"
@"TJQ2Bpcl9ymhhee6I0qo1FKBwZ7sNNs77XZns9mqbyJDzNb21nMGQL7wwvN/GIVRvDfoL+Z51jRCWYAA1Ru1Pdt2psxipa60LZVm"
@"FqOV47KUYqI9202twLkfBtGffP7zP78OD1A88Aws7eOQagpgVQKAHAGQFgDJMuVRreu2bePCR6FGxmKIYY01yFSHghezRaEcLRXF"
@"FFVgkBFculor1w+DCbPojSB02+P+cDUXONAKoXgyeoVRcnd5efn7GozDAleEABM8v/AjBIZKXkVVnocWxWqu1dpuhhGJ6rWN7l7v"
@"YnevWvIc2/Fdb8ZzHD43NzdZzc9M9/q9YDIahsPR2EaNRm++NTcs0rTZkwo7jA3BaI0xsQjCqB42txr1aFTKyh9PpwugDYqn8Yw2"
@"CNI8jxDBYa2s7YmqIrt73YvDwZhjjHpGaekGPu319lYtZlfNZqOLXS/OysLf6/bOuK6VCyGiMud2vV7vLS4vrRU8NcPxOGy2WhUi"
@"JMuLch5hSvIsX7l186acn5/vKqmY5/m9M2fPvL+1uX1pY2vz/GSadjTgGi8LtLW9s5jmmR1FNWq79izBmGmDZLfXd7u9wRImBAeB"
@"ryilosxy8sEHH7K5uVl44cUXHKk1YEzkyy++VFo2e3l9c3NFCxlkeWbvdLu0024HURRBkiSAEAIlFSRp8rDXHdDuXg+BMcjzPPA8"
@"B5RUmJcVIACYjMeACQHGLKiqEsqqAs/zkVQSjYZjI5UCgjEIwaGsBMRJAlopCINgrqlU2ajX13u9/gv0kdv3kP2fAAC+cOECBwC9"
@"DB0OMGOSJHGn02l3NBol8bhPiIdDS4vIYZRWCgVZktT2ut2/XGTpCrFYVlBa8z03FoJbZV7aYRhuBWHQ9x2vJBZRezt754bj0Ypj"
@"28Nmq70dhsEQAIxSiiop6eLCwh3f8/K8rJydnZ0LZVnUlFYUIyyiqN7zbScBSkScxB2MDCKYSOZYmQGNsMNKx3XuN1udP/DOPr+z"
@"L9590r7OkwrxR3jyixcvKmMM+P4M931IkiRxp/2JtLWFjI8dpXnQbHW4DPxRVZZ+Ueb1B1hhgpilCsdzY9AASiuWl0nbtp1YKyBF"
@"kQdJks0IXjqu5yJRlTYy2vLDYKKVbIZhOCzyKqGUZsgYywDQIi8iLqUzPz+7EYRBF2MkwBinKqoIMVJaFnWoRUgtDHEYRjCZTGfH"
@"wwk0mrVhxTnSGxutzc3N57Ikbka1WvfFl178oRssZtO9pD0c9Oeb7fYe1bQcDSYrFqVVrVnfGQxHSxgj47lePByMljzHkb7vp5QQ"
@"WXLBJpO44ThuSijNszhtasWdXm/sGY1sx/YkGEM2N+5f9HzvbpEX6MatmyvnV89JKaUxAKTdbheT0XhpY/P+SrPRFnML8/c2NrbO"
@"j8fjZV7xUGkNk/G47Thu1Ww0RVGWjuO6WS2s7Y3j2CeUYCGFrEouwyiyMAKuNRSdzoycWxgH0/HEvXVrrY4QruI41e9dfy8kmFDL"
@"ctrGAEglzHA0AiEEOK5rtDYwGPQR5xLiJEaNWg1sx0ZJlsJoNAFCMERRCIwy4FyAlBzSLDOO7eAgCB7E0ZJDPE3AAIKyKhDGBNI0"
@"B8exwWIMKMIwzhLY2t1Bnu+unFle+RAMDNCB1r794GkCMGbTjQTHCCHH0bbneQCZMUlRuHE67iilpBuF+t7tu4sfvn/9f2IzJpuN"
@"5noleEgp1gTjkjnuKAy9DDSiaZHVjUIYMKhBv7fQ3dubi4Ig9zyPI0QMJUhE9doewVQMev3lrMgaAIYBYK2EZMyiRbvd3CLMKfM0"
@"aVZc+JiCtpidUkKUbVEehtFGfXbud+fnz9y+ceNG9bBO+yxYBp/0+lgGf3193SrLkllCeLbrWuC6oLKMaZFHiFBvkqRzoDhTxJKK"
@"K1rkSYPzyiUYV8TCKo4Lwcs8arebUFbCJUAKL/L6G/c3Pu86jqaMVRbB5SQezxPCVFVyN0vTpgFDGs3G7mync5va7nBra3e5u7vz"
@"GULJ+N7de1/kQjQMaF9I0x2NBv5oPF7I8wIJzgWjBBuj3STLVbvV3F1cWlq7dPGFHpf8/NL87I4yCPW73bMVLy3CLJ6medt13Wkt"
@"ivYGg8FyrRZOhsPRXBxPI2WQLvM8rDfqset5MQGEJvHE39zcqnueD41GoyKU5BhhggDUxuamPxyP2PLSctJo1MVwOKxHYcSZxdK1"
@"tdu1Fy9dypjtpAgMeJ5bdPf2FuI49rUB7Xkeb7db/e2tHRdT7AVBkN+/v1GbjCdWFAWlMah48623a2VV4Xq9Li+98EIyjaf2zQ9v"
@"ug/on1qCMkv19vZsYwxqNBpg2zaUVQGCc4iiCBzHBUYpSCmh4pUhhCDP9kApCdM0gdFoAlIKUEYDAgyOY4HnOg8QfAY9GB2gDQIw"
@"8ICsHiFCMBgDoLSCMAzhQa05hd3dPdBawerqCjx37nzuujYQAMCvvvrqwThQPWgXc2V3PNZnzpypdnb6JkAWVY7DbU8JTMNpENmZ"
@"MYAoYzE2ZOJGnvIDL/Ncb1xrNO40Ws3tWqMel4Vw4zielUrarm1lju2mfhhM6mGUeZ4XO7aTM4tVQRCMDCAzHk9nOC99N/BShpmg"
@"DHPLtgvP9aeWzcoyrwKppE0ZEY7tJgRTCQiBZdmx79Xfbc007t29e27y6qur6pRloacRUnQEe+DH/l+v11Wn06l+Y2amiP7qX82i"
@"KEpqrda4PjM3qLdnukKbHeL4G2FUv7O4snLHDaK7nXrzw7NLK2/P1FrvLV964YNzFy69oxDddnxrigzCmCAHI5QhjIhtsUxrbfOS"
@"+5bFhOd5KbFJyRjNGaMVMkh1Zmd23cCe+q43BsBur9d9HmE0tWynJ6qiEYbh1LGtTdu2Sy/wu45t9xmj/ThNrV6/P7e1vb16++7t"
@"1SzOELOsXJS8rpR0/TCcpkneLqsiUEo4k/G0MZqMA6UNzoqshgATYww2YJSW2pZSMsu2q93uXm00npBGrT5tNOt9KYXt+36xsbHR"
@"vHP3HgOE5fz84rQsS384GtrjSUyNAdTr9QFh7FVlUeecW1meuwghxphVbWxuWWmWWhazsO/58Z07d+u9Xj/c6/WJ0gBVxRHGmG/t"
@"7NhlUUJVcZLEqQMGWFEUiFIKnuchwTnKi4I8TNhCWZZQFCUgjIxt28hoA0IIQAgBIhjZlgWObQPCYJI0Qx9BJpUGrRVoowEBAoQQ"
@"UIJBa42kVCC1Bv1AogEBAg0alFKgpAQDGhBGAAag5A/AWJ7j0KhW3/vYdMKrV6/ih+TW5jGHlK6traGH8TK9e/eufe7cuaLX6zW3"
@"79/6XJ5kqwYhjY0RleROUZa1Ii86RhvqeOG4FjhTZYDblhNXvIwwwxIrsONp3E7yIiqKNNRSW14YTAAM4aVwEEIIYYUIoRw0AOfC"
@"pZRVlkUrY5DBBCmL2ZJgcv3ciy//EaW0e+HCheSEPEVPK7QfQ2sd0w96lCuuD4HRmQOAkI8y/z8u861Za2tFRyVyTiNVz/K0hoE4"
@"03i8HMfTOQpIuUEwZQ6LbeYmGBvT7e4879phUlWFZ1nOdJomsHbz1l9YPnPmjy88d37r5s1bZ8bjsV9vNL9vBW4mc8mCmlPZtq3e"
@"evO9V//0e9/7H4xGw4U8T2mSZoAx4WEUqoW5ueTMyopglNak1phZVpEmqbe9ve1GUVS1251cKuEoqYHzSiRp6lqU4vbMTD6ZTNz7"
@"m5vUd92sMzMzJQQFvueZtbU74e27dzEA0ssry6per9HxYIQQJsbzPb2xeR+Dwej5ixd1FAWiPxjYnudPalFt9O57760aMHhudlYt"
@"LM4PNje3oizL3d3dLiCEIQx8Qygttra37V6vT6SUYNs2RFEEeZ6DUgqCIDAIIciyB4Jo2/aDZIdSgBACy7LAdR2jtUG2ZQOj5BG+"
@"GTDFUHEOvBIgpQTOOSitACEMjBKwmAXMpqCkAqMNGAOgjQZtFCCDAFMKCBBghEBICYwxCMMAyqICzis4f/YsfOGLn3+DvPbaa/gP"
@"/uAP4PXXX4eXXnrpML6rT/AdtVot9YgJsdFoyJ2dHQYADGlEiiJtVEVZi9N0IZ7GyxhRzSgVjuPmYBQp8yJAGOswDGJMsDZC23lR"
@"BGWRO5hYklAECCGitWaEYEUx1kopC2EMRmuqhGYWowJhpBFCChNQjuOWtstu1WrR989ffKG7sLCQHlLbRfBsBmF/QtYe9kLjIz4D"
@"PYZ1Ao5a64d9s/sfw6+99hp6yJTyMOvdUq3WbNqenx+XUvcdPxp6ttvPeZYTRFGr3d62KMsxYeDYlNvMKabTpJ0VaZswVoR+MK7X"
@"Gjuu68aXP/uZd2zbzcMgFJ7vYi/y+Wde+cz9+dnFUVEKCyHZWlleGjfqjWGrWc88x+VCSa/kldsfDNj9zW1va2c3zIucMUKVbVvG"
@"spgRUhGlFLZtG+dZamVZzsqqtIuy0M1Wo8KEoDRJCRhDMEJWlqUh58JSQtpJHOMkSyEIfVSVJUGAjJTaYIJwnucYIYQm0wkURaGb"
@"zWZZldx2Xfea7/uDJEnOZ2kGAAZXJbcc20b1Wk0lSUKM1iaKolxqraVUVlmWSEoJruuC1g8s38OZ2QYAMELIcM4RpVRTSg3GGAkh"
@"oChKqKoKSSlBKvmRYGsAMEYD0gbUw9o/xtgQTBBBGCxKgBAKBOOHrrQGQpBBCCGlFIAxQAkBggk8qAMzAIPA93wIPBc4FxBFNZid"
@"nf0BMsYwhJA4ZJasOYKAWiOEza1bN+3ZWS8ghLHhcOozZtlbWzsL/d2tV4q0WHQdL7NdK3UdP5WSM601VUYXSirfc60KMJVlUdiU"
@"UIEQVgUXQVUUtSyJ54TkDkFEMcvKpFKWAYm1AaqkdGzLntq2nUmlLMZQxiwbXNe9M7e89Jsvv/zF4RtvvMFfffVVdYTlfdYDnI8b"
@"HwInIPw7ziVHJ+wGe8QgSiBJwjs7d57npWpURV5P0klTg6aBEw0rUQVaawQYC1XwmuPZOaYWNxoqKRUZDPfOGWlsQKDn5ufuTJKp"
@"BRqhyXQaVFVhR7XWFpfc29vdufjW2299a2Nza6nb3bOncYwrLkErBX7g61arpWY7bWMzm2CC0NzsbEYpVd3dvVpe5qjZbHLXdVWW"
@"JdZ4PCVFUUJWFmAxBq5tg23Z0B30oShKiKIApNTgeX6VJKmZxGNHSQVhEMCZldU8SRLFBfeNMbhWq11fWlgc7/W6X9vZ6SIAgJmZ"
@"Dp+bm6/ieGJnWcqUhkFRVlWapJEQIkjSBBVliTzXBQAEWZaBZVlaCKGVUtiyLJOmKaaUKmMM4pwTYx64zgAAhBBgjIHjOGDbNti2"
@"BZQQgIcutxASpJZgDHogyAQQgAGKCPiAoYY1DDWY0hhUVhyUVoYSApZjP7DszAIuJHieD75nQxJn0G63zXPnz/4mHY/H3kO/TD+M"
@"fflhiKuHgA7zp3961bl27Y8a2XRw9sZALVgY58IYEk9GM3mWLhoDTuD7qW05OcJGclFaRhuGKEksbEmhyjBLi7oGMBajUyfwx8k4"
@"nk3T6XyRZQ1QhmDA2hiD8qKoP9AcighVOZ7tp67njTHBgmosmGWVlFnTZiP6k5df/uLw2rVr4hvf+IY8MCr1NIL3pCisI+rCR96D"
@"eYx1hhNwBx81HU8BgIIwHFse+xAZvAhgA4Km0Ehgo8BxGStpEI5Gvb3lvCqCOJ20XN9Peru9FaGkhwCJeq2+lRd5+6033/5FrTVe"
@"XFm+WWs0pgSa25USutmY2a63Gj0/CNLJeLLw4YcfnL139+5ns6KCoixwlufeYDjAk8kEtDYQeJ7BCOFaLcTmwYE3SkpS8QoDYGRZ"
@"limKEsAYYMxCVcVhOJ4AVxJc14GKC5BSgW1bNEsz1OsNoF6vgWVZxmhFDIKHllCZNM1e8Fx323Gdke3YLV5xqCpO0jSlWzs7pCor"
@"s7iwMOwPhvXxaBz5gf9AMILAaK3Rg1hVg2VZSGuNi6LACCETBAHKsowqpYz+sVUFrTUYY0BKCVIKYISAIhgsyzIWJUibB1YZuAFt"
@"NDCMEDIaSinBRwqetwgsIwQ3EaAYAPoEYKoBcamAAcCDhJY2GGNkjAJCKXieA77voiD0bBr3es2d4ZAgnoX1eq0Iw9YgDMMYIcQf"
@"xVq93nV/89Y79ffff98O3aW5PC0WlTSRViCxRUzBRd0A6tQbzZGF2cQQY4TSygJCK1G1iIULrQ1L4ulsniVNjUB5dtBLdRH01yer"
@"WZa2GaGaUlohC2vNuSOE9AxCSmtJsyxt+Z4b16L6puvZQ601KGNbnutk9WbtrZnnz+3A2pq6cuWKNMbgh+4nHEE0fhyX10mGWZ1U"
@"0I+0nPsoV9ARAq2PaRw56r0BAMzKyssjY8x0e/vDndFecta23HkCJsGYKa21arU7W1HIp3t73RWQGoIw2NXGsEa9uddqtbv3N9bP"
@"5nlF5+dmdrmUsLOz8+Ls7Oxa4Hk71MaWb1z7zJkzWyuLC5PZ2Zl8ZWnR3uv1lyfxBE1HU5kkqVtUnCVZAmVVoK3tLXc88ZXtOHGS"
@"pHZvMHA6raZutzvSsiyDEab1ep0IIUDbFowmE6CUQBgGsNvtgRTcBK7DCUHUaMCubQMAQjfW1mzHcWBpcQGqsgIpBbItNi4rca8s"
@"yq9bjOGyLMidu3fcza0tyPPccCEbD1hWBFBembKskBACGWPAcRzIsgyUUuXMzExBKa1zzh+h7ChCCFFKjdYaKaXAGPMRRFbwBxVL"
@"ZQwEvo8QwWBbNlCMASEArRRYCAEzCITg8Aoh5peRRC7n8LIGmBgEv4sI7Lm2SRFCxLIgCkJQ2iClBFCCwaLUpDxFhGBoNOpv0V48"
@"WglD975BSOxubl4a0V5BfWfnvR/+cGLbtplububYDR1MJG61kEwSs0vsel/lucK6igToJZ+iaeiEOz7xEsf3cy6KMEmzmirLmiiF"
@"VebCGk+ns2mWt3zPmhLLqnZ6uxeLLJu3mMUZwYr5bMgorSrBfaMkpbY1MMiYyTi+YDOLtxqdt/zQ3yzyYgljAD/0xpbt32vNzqwt"
@"TFQGFy48moQI+9r+zCmt7Elpck/jjh+qKB4yfKIjstb6EW3MAd6o44QX78OyEwAwS0svDo0x8dra2n0bIBKlqjMmIwt708xIurK6"
@"fNNoWipdWlIqhzGbWwSLZqe9G0RRAUL6+WjUToeDs+lkvNxuz7zZnm3dNgbcdmP2A+SyUVaUn1uYX0BFWdGyrOatGWvELNocDEek"
@"rCiWUsJoPDbD0Zi4tkO4FJDlOYxHI3zv/gbxfV8bAFIPI220Rl4QyOefu6CzLKG2baPEcXGiFBJC2UHoo1arbjDCSAgOSZpClmVQ"
@"D0OIaiE4VghCVM91u3t8MBzBxQvPmeFwiHb29kAICfVG3Uym01ZZlIhzDnmeI601YIyBUvog2aQUxHFsO45DOp2OmU6nWgjBXdc1"
@"RVEwSikSQoAQAjDGPyZ3AAClJAiBIM1zcLQNNqVAmAUEE8AAYCOAKk/hPAL4Zc3R1wsBRhtQ0kCBEASEQIoMAseBH1oU0iiESilI"
@"ktjU6jW1sLggqqpypVQcAOV0MhytxCPROHvm3B1Ka93S5M1kOHyx4qKOc2ySfDxwmL3dac9vjBOMLSusbNtWhV1zx93bC5RhiOqN"
@"zYduuDUa7p4bj+IFLqpaEifNIk/rRVGGXMoAIVBpGtfLsopEVfm2bZeB6+66nj11faeHEUEIGWlHtfv94cAbjQY/bzMbtWY6/7rZ"
@"af9JnuafQwgR1w8mLnV2Iy+8trx8cXQIQ+JxnFynjWfRMa83j2k3PDQDfgxhOD5AmHCU24yPu5/XXnsNI4QEAPSNMYOdnR1XqXwh"
@"ncQdjFkDA1LUdYp4UhHHclOtDbm/s3G+2Wj1sWslGzs7l6TSlFosGwz7FzEhPE4mF1uN+r35udl7q8+dS9LRqOfY9vcbzfb7t+/e"
@"fl5UvE0Job1RH+1s7Z6rinLJspjZG/Sj7l4/KLIclJKQpJkRYkq43CVKa7AoQ5ZlAaVU1WuhCoMATJLiSRzjJMshSTPcrNehHkXa"
@"cWwkhIAo8CFNM9jt7kGWF7AwP2sIpV6jUfe0MsZ1LMRsC5SUgBE2tmVDmuaYUAq6LIFzDoQQsG3bWJalOedYa40QQrgoCgtjDHEc"
@"Y6UUdl1XEEIopRRVVfVR0z0hBDDGDxXng4UvywqEEEBrEdiWBVIqaNgU2kYCBg1fBQnLBTdca2QDAAUEFgC8KgWAFHAfFKyHAUgw"
@"IAkGx3FRu9lGzXqzsi7ZlpJyABrNov/L3/8//HPfD6bLq8vvBl60VZYldhxHI4yDMk3rGiFNLFw0gtptSZmleOGHjhdLhJCpKq8U"
@"Ja6UdrMk/f+V92Y/cmXpfeB3trvfG/uSkZlkcknWQlZXqVndKk1r0CxJsDCCYQwktTCABvCDARmwHvwwmBcDVtUfIGAwAz3oaYCZ"
@"AQbjLsGALY3s8UhWwZKl7q5md1d3sarI5JbMzMjI2CPuvpxz/MBMdlZUrJnJtmwFQJCMvJFx7znn237f7/u+xnDQr7jeuM5TboAA"
@"6flhIYp8R0pJuZQ4jVNGGM7yucIhwyTTdd1TNW1kWNpAM3TXMp0eJTC6/9lnt3r9/jcUTR2vra39i3yu+KM4zt7QNaVMKZZcolBl"
@"xl++881vPplR6nhRQJW8YJd6WSst5/x81hiPyY4osxQMAgBo3r2r+hreSsN4CxBSOE9ZlnDGVMNtHj69pRuGjxCJDw8OXilWKs96"
@"g67daR2+5dj5/v7u3ls333jtP/hRFHpeGL315tufJiLiRGLZd4d5kaWVYqHgarYzOniyu91qNt9K48Q86naqDx/tXGm3O0oQBuHI"
@"9dTDo47th8/phYxQkWZccskxoxhURZWcc5TyDKUJf56ewQgMXQfDMEAIDpQ8L6gjhApdU2VjvQFJnBJMcBaFAdre3h5yIfHOw4f5"
@"TreLnserHJIkFVmWCikhStNUk1JS0zS5EAL7vo80TYNSqSTTNEWj0Qg459K27UwIgbMsI0mSPKdPcg6UUmCMQZZlQCkFjDGkWfac"
@"u1wpQaVclsJz0RYk0Ag9+WocoRueD9RLgQh4nhcGCRQDIIIh0CgcGRr8oFSCR9UNiDQDusMR5PN5fv3a9WaapZbj5P6XSqWW0Xar"
@"9TqmNO10Ow0nn+sYqsq5hNQyzaM0SnJEI4HKjKRz1L4GHPDY84oyS5BmaB7FhA9Hrp3EiR6Efi2KkwrGWAJGWRAEDk8yylQW2LbV"
@"06kaUYdkpmF4VKEJgMSaovmaqfUsK39QyuWP/ChQnjx58laS8Vfra+v36rXKv6aqMYzD5LaqqTmFKV6WJdJ2zO+O3/nmE4RQtmJH"
@"zFW77KMl30dnEFhYMLUAzXGxpzUcn+YlyIkyULmzs0MBPAcc1VGljCgnj5CSrElJlTQjDCOU1dY2HxAgiWLSkBESJEJo+VyhG3pB"
@"uVKsttyx7wgAONg7fAdTPMhEenj3b773dpimolar73CR0k8//exSJrIjxzB5liQ255w6thW+duPGYb1Sz4dRmPYGQ2D0Ie4Ph5xS"
@"qhumEff7QxoGoYYJkXESYyEEgISTWJOrmp6lnGM/CASlFKmqShuNxmhr6/KOZVq4P+huffrJ5+UkTWilUs4qlYp3cHCoEESgUMjD"
@"eOzKwA+RH/i4WCwN19fXj3Z2dq74vk89zyOqqgJjTCKEZLlcbnc6HZsQbEopEcYY6bouXNcllNLn5I1jC3z8b4kxRifgFiEEpERA"
@"EaCSzmAtS+VXhYK2gYMOKkgqgYccsuR5HhgwAGAJKs/kRhKikABk1XLUUwzEEVYMQ/c0VYl5ljrrjYZn2bkH9CtvvPmvDo+a271B"
@"f0sKno8UFnEuaK8Dr1KMJRc4owzHUkqGAMkoikyRZTphJGaUpEmc6WESGVESqypVQ8UwxkxjrqaqXU1VA9MwAkIIRxKwpmsj07Ra"
@"VKUBxTTQTMOzHHuYRZE8bD67MhiPX0UYlHpt4zuVeu0ulkKMRuOvU5VRivFISNlqNC5/cv3WraNjF5MsYSlnzV89L4HjPJ+/KEYY"
@"gtVm8IKu6xWcyCvDYb/RHfQrmqqMAQCIpgYK0+Lx2C8KJHgcpmUrNdwwTdVup7teX288WFvfuG9oOr7x+is/tDV9QLDapwxnBwf7"
@"Vwaj/ttBEGkKIUVAMjzcP3zd88eXDF2jqqZGmmaM1mu1++sbjY863e7lXq/XIAq5pKgs8vzQ9wPXOWp38xghlRIMgAApjAHGCDRN"
@"E4qixoaht/P5onQ9t8DTVLm0tRmv19cTQ9MyM5fTeZq5/f6Aq5oGuVwOTNPEn9z7pB5FESkWc6Ld6WJd12E89qRhGFGtVg/csbvF"
@"OVePmz/HCCGay+XoMetKJEmKpQRgjMpSqYgRQs+ZWAh9KQY+bswIlFLQFOW5Kx3HkKQp0HJR5khR0E4beQrDma6AFlJQkAcYOEgB"
@"gBiAxAgIIOClorBuvNqpXN9uST/JB0lWFzzlhZy9B5xH93fuf2Pj8rU/otde2f7h2kZjrz8cNDzPLyRhaArBWZqkupCCZEmqcwCK"
@"CZKUkIQqTsDTVEeSYy44tSyza4AJmJAME5IRBFLVNZ9IzLngCoCklNLY0I1eqVTcs3JOGxEIHcN0KaVyf79Z7/W615KU13Td8DXD"
@"+J7l5FuYYMI5L9g5LRACRyDhx9s333paLpeTUzlWuWSBwXlc5S8xpCam1S0j0GKF+1lmdM2iZ54VuxOEUJikcQcTkicEoXanezOI"
@"AkthSmhaZg8B4Uma6gTjmFsaxwDUtpxewc55uZwTRkFgEUZTjLHc2Gjse6HvEEzkK6+8/r1CsdBM4xjvPHq4ZVj657m8/WzsBo6u"
@"GlJRidnudyudfldz/aA6Ho3X/MDXwzD0EUIUY4xsw3SZoowpImm+kO8SgnNSgmisrR2ats0wwYHrjmo84Wa327UrpTJiFCM/8p2j"
@"bmet1TqSjDJwHBsQxtA8PMRJkqi/8PW3fduxRZpx8/CwJdM0JdVqeS+fzw12nz5dT5Lk+ZRM2x7pum5QSu0oilCz2VxTFDXK5XKB"
@"aRra+npDPH78hAjx3J0XQpzMUHpOjaQUuOCA0XN4QkoJjBBZrVazSt5CJHSJst6QaRiIZDzEKaWgMgWolQASAoShA5YShJTo6PqN"
@"4OnVV3sJU2NKU19kKdd0VaFMGV+5duN/+9GPf/QPjnZ379B6qf4XY2NUQki57DjRhjscbwie6ZKgjAiEsjTWMyFIJjIsM6FyKWjG"
@"OSHPx5ggTAhHGHFGSUIJiRDCSSYEEKL4ikJihglSNX2ombYHIjN8zy8BF7T57MCK4tAQQlqUUmFaZsc27PuKqXZjP6hhlYWG5XQo"
@"Rp8V7GJbaJpbLpf5MZwvprCszmvJlhKqybnJS9IlJwdbyTkEjYt4nikuelN99vk474eDbVVROMaII0Q4ZjTRpOYBSDQcDtc1xRhi"
@"TDimNKaAOKVUcAjsdru1iRAS+UK+pzAtkVlChRBo1B2Ucvlc33aytqaqoWVbLnn08Hrgj38+SlLhjz17L4rMXD73rFYuPyKMhioz"
@"PqzX8zmqwro39jaFEMi2c0cYEzWM/KoUIN78yht3KcOy3W5fxojxzx48uBEHYcPSLaTnNR9jZPi+rwdBqMZRhA4ODwETgpBhyn6/"
@"DyPXA9fzYPvKZTAMQ2KJRCGXy5IkGw1G43ylXLEKjiMQkhKkBEpp6jgOwxgbJ3ldKQHpugq1Wi3CmGju2CP9/gDSNAOMn7vPxzlj"
@"UFQVQEqQQgBgBBQjsAyDb1+5Emw01lI19GzVMsKgWvGM/lBFmJhepcpHUaQCSFCkBMaYoOVyMyoU+w8zlHvaH1WYHxTTlIOuq+Ov"
@"3Hrjr4qlyl9uvfLan//g43t9juA3aO3q1XYNYFjs9fZT1y12BoeX0yCqI8YIJJwKIThhWkAYitM40aM4zGGENMEhy5AQAgSojKYM"
@"oQQJ3BIKFhnHRYqEghDCYRTnpQTmB+MyT1I9Cn1TAiacZxohTJi60tYt+6muqWNNM7IkjYu5Un6PYrO7fqXSt6x6MhwOIZ/Pw3Fp"
@"oJiB9ooFqCy6AFd1lZ5Z88ZvolOWfBp9ddZ4zkVx86x7YMOhoRBlZKlCEaMgchLX3Uyz1EAAXNPVcRiEtj/282M+qhBC0mKpvJsm"
@"kS2lxCpjaZImNpYIp3EWSRkTO2e3As/PmflcO1+tHI53PefwqPlquVR48s5/8873TcuE1tGhQRtkHKepjQjBr9+89aFCqWy2Dq8B"
@"QEHXtayvD6TMMmI7BTwcDdYODvqvUKYkrXbbtQx9EPpR8cmz+2sHzcP1K1tXDgxdjyUXuqppUa8/MDBCIk3TLAgjZls2fvj4CTo6"
@"akM+54j1tZpfKpcIJRQzRYkxITIKvbxjGYAQKgKCnKZqyAtCZJqmrFarQ8/zrOFwSBBCUtNUFEUR9TzfYoxhz/NBSgmqqgChFKIw"
@"BAAATVWBUAKSC2AaA8YUUBgD09BlvV7lhmkkSNePUN4cgm0NA90sQrWmpULisN9dE4omDMEzzhQPXb76EJVK7VKcCOYFuud5axyE"
@"drNW+39+8fYv/MuiYRzUbt3y/qd/+k9jABhRAMDN5l2SJARrmh1s1OtPAwGtyI3tOA3zkGVACUk0k/mRS4lqmQM/8OpJ4Bd4mpI0"
@"TSESGUJUEYQqzCS2CwlnkcwYohJHnu+kgkvDNAdZnBYCL6gjSmLTsoaOaXYRphFhFAdRZKuO9Uw3cgeVynq/VCqF3W43taIuBEnC"
@"8/l8MjHlAa9woJfhI8/73DLWcZo1ncnGmph+N6l85nW/nJwej2D69Dx0ikGX5fP5KB63sxQpGU9GOSAYEKIxTlNdCol816skaZxH"
@"UoiMc911R1XAiFuWNVCJFhiaOmaqFiBAEVGYz1RjQILQKBULbUpIUsmV95MwtjkXDGOZXtrcvH/rjdeDyAsNIQT0hv3LBIkrGMss"
@"CoO3wjCwcaHclBwUSpVkOOitN1uHV11vbFXr9aPRoH/Z99jaQbNZ6nV6zubmxkhTVRRHUU5kXG+3O0azdYga9brIFwuJ3ulSjDEo"
@"TIHt69egWMjheq2aVMuVw4zzS17oa8PxiAiQyDC0TFUVrKpU2rYFI8+FNEtJEARUChEIIVJN00z+PP9K4zhBOceBE+IGIQTkMQNL"
@"1zQwDA2eMzUkKAqThUIOVUolSZkCmFJk2Fa7YOc6IFJ1IAC6mumBhkIMKKP50l7OdvZ1TfNCkOo4iq3BYatSyOWOSpVy18nlxppp"
@"/PXXv3HnX1y+fHlw4gX+83/2z9YQQt+lAEB83+HH1TsYoB0kj49MDAwMonJuUBK5MaaIJRxLhqQcEKwFKosdSU1SzBM3hYwKmWlM"
@"M8NKpTjo7rVtL4irPCNZvlJtSpnKNIw3Y4KEblo9RWEJZSxKJcZMckEQG1HH7JfL1oFl5QPPS2E8HqNyUubQgLjxZQskpyCssKKA"
@"LRtXvpjU/u1vf3uyWmsRlRLmFDfgKaSQWaHBtNmys+LqL1jsTz75RHn27JmpCJGLktSJhSBMM+LxUcdoNQ9ejePQwQBCUZSwXK99"
@"4g/Glebh3nYQeaxSWXtGiOKZhtZjVEkUxz5yTHPXKq61hRCinLcP0xgK7V6vajjOeB3zT1Wq9zKU5RzbIlkGIhNcyTu23x8PUp5l"
@"ZpZlIo1jhQBkSRJZUnLmBaE9HA4rlCmHtp3zJRd2GEWcpmmWxomuapqXpQLvPnt2zdD1RAqJeJpqGmOQpSlllKqWaUKacbFWr8LV"
@"q1spkoCFEDkOoh0EfhSFUUlXVXT1yrX+UfvIj5Nkw3U9rGkMCvkchFFEjtqthmlZY8pYFAaBmSQJpGmGnse3BITIgNHnrdTjJAFF"
@"USBXyIGmKJClKUgEEMUx8jwPSsWSLBYKwratQGFKlCSxlmZcT5LEJMCxY9sdI5dvqpbdc5xCk/OU9VuHNw4Oj264Y7cWJ5l2VTc/"
@"KtrOv/m1X/na/4/Kl8fHSLj8/d///QpVVbtarf4J3dnZyem6ru7v78NgMEg3N+0YWTWfdjopoRR7PFFJKi1v4JsMcTXmXEEo0zFW"
@"USol8cMoxxGgnF3oagyHh3vtgjsalAijIYDMuIhycRjXRoPRFZ7GuqIbHaZoPqbgWYZ1WC7kntUbtcFwNEKm2fAtyw673adZvV7P"
@"wPmC1ZNTei4vEtJlWVNz3eFTrXXhNBFjyentsIAOOauOeN64znmxPwYAOhg8VrtdbitK4oRup+inWY6nUo3j0EYYkzSLbF1XXU1n"
@"Q0YJlwihg72DDZ6kZqFQ3HcKxSPDMI/KhcKh7tgjN4jHahJ9vn7rduekiwtAIWy1Wj6WUtEd84gQuY5ATS2GWh4dj313XCaUSkSV"
@"YRpzhSo4klyiRqOx02ofvRIEoQOAks5RZy1fLBzW6/WHu/t7r6VxbEZhYBq67jOFSY6EFvmujgEwQQhhjYZ5J89NQ0dRkhq6pqVb"
@"ly+Hh0ctzbadpFFfG/ieax62WgXX9a5ZphkWS8U2plR6Y68Q+mHOCwNMCJZcCGRoGmCE0NhzqRAijwBDkqSSc45UVYVCPgeNtTqE"
@"YQjd/gDSJIUsS6GQd0SpmEdSSMQzBjzjALE8oU8iz/NoFEUFf+wZuZwzNk1jhEHKnG23c8XCfuuwX4yPOrVavcZUVRt5bogw4LFp"
@"25Gqm3etXOl//7Vf//V7p9KlcFyXXFdVdfef/JPfHdDYG25DlokgdPM8iXKPP+sHqqL5iCMksijkQEPDccap75tBFld5Gtko40oQ"
@"RrkgCteeA9808t1RD3iGkjipJVmmm5Z+gDGDLENZFnFNUdhIzdlP7Zx9pKlsbFvFLtVVL8/w2O+woK4Z6Yd376Z37twRW1tbaMYB"
@"FlMqpubV3y6aZSwX5IfllJJKOSefuwrSffr/+JQbLedUI83yOr7gSjebTez7XCkWpfR9K3aDvhIHfi1LhClkhomKU9PUgiwTCIMg"
@"jFHpuaOcY5kxxjQplPPNQqn0TNeMQCRyzLj5abFS3D9utXT6frI//MM/7P7O7/yOxwcDjVHTBRU7OOOVNM0slWgxKAQNeoM81Vgv"
@"8Ebbpuk0dUXxKSMxYCTTOGEISaqrjGdpatumEbVdj0VJrKVpRhCALDi5wPM8E1HMrZzVJoikCmVqrpAftNvdy0ma6JZtRvkol5iW"
@"OVYUZdwLY93zfFmrVtNCoRgFgadGQYgIwVCtlgQbUq5QRlRFlWEYo5OifJASc5GBEBwQAlBUJmu1qqxUihwJ3K3Xamw4HBLOM7NY"
@"LGJCMBqPx9h2LG5qphQiIwgQIlSFOIlwlqYKAeAIO1IAINs0+1hRxw+e7F1zx241Xyg88vyo89nnO3L/YB9Xi+XO9o3rf1FZK/+x"
@"VSw+A4DTo1bhvffeQ7ZtI4uQxwASKDOcB7aqWpKQURCMbYVzNUzSsuTc5mmmZyjBcT8YS8xIJjI9GLvFNE2IAJQxpDSpyjxE0fM6"
@"SSQSy3Z2EKXc1jU/ApmiTLo0j+NyqZgQQ08Igdj3BxFmVrKz8yi9c+cON6uAAEpwZ3NzGnkBzSnLmzU1fR67adk00zza5aT1lUvG"
@"4fMEGcPsebPT3HJ29+5dfvv27UkhFusbG8Gjhz3Wau0QxzEHimFCmopYV5BBCYU08cpRlli2YfhUZ2GWZkxNOFaYnmiaHth555mj"
@"FZ5KJg5SRWtvv3FrOKEQxalaaACAEBqN8H2A4ftPnyp7IimZll1DklcG+3s/RymL1mq1x12EpCSI+q7bIIBBSk6opvqVcuHoed8z"
@"iYUAZJjWyDD00WA4tB3HcavV2n7rqJWBkFAuV/Z5lqqDHt+IwigvOYcwCKk7di1VUUSlXA6jINTa3Y5hGqa4cvXqT5Isde99eu8b"
@"aZoajUYjJExJfc9jCACKhQJEUSxG4zEwyrBtWeC6PpgmAYUqkC/k0Fq9KlWmjhWmPrhaq/oIoyRLks1et/fGyB1RhAgSXEC5WPA0"
@"TY0wxhHnQIM4MjSmhOVKuenkrCPLsntZJpT9g+YV1/dLAuTe3R/8SG23O7+JMVIVlY1MTf/AAPJvfvu3/9Hj9957b7JbDhSLRRZF"
@"EQqECAAA0Le/Lcm3vgWk2+2qjDGKEMKtVkszhbDcILBSyBRC1AiY8ADCZDhMdB0jTonB1VwOMMaplJGCkgRhPe8ahuHV63X+9OlT"
@"2NraSk8Na54EVl5MLlwxZ3tWgsRZCBTTqIzi/fffRxMDzcUZan4n49V5oJScogTwhx9+CFtbW9QwDFqtMtJ61Fcj4ia+z3BeVc04"
@"y/JJFtoyjBgxWCgBKUJgPYrDHI/iHFXwmBAlCwOvLARimBCfaayJOXv4ZqPRgs3NaEp5JJpB9cQT3UlYs3nf2XvSekMn1HYs0+12"
@"+/V7O/f+QRz6pSiMLSkFLlcqjxEAHB62bgzHXhkhnBFGUyklioJIB4SQpWvDke9rtXrtieTSAISE5/v50A9KnXanGqcJisIQrlzZ"
@"ajuO4+4dHJR7vX5hbW1tvL65edcy9e7nn39+e9AbXMEE80dPnqLReMxq1YpYa6y19/cP5cNHD0t5J8fy+bzs9fu4XMqDrumgaiqk"
@"aSZ63YGMoii1bTOrlcspJhiPXc9JkgSFcQoqo/LtN28eNtbXj4Iwdp5X/AJSmRrkHKe71qh/XigUD54dNC81m63XgygYPnzw2Ol0"
@"Ogww/LDRWP/hK9vbn7zzi7/x47/3994M52Qw4E/+5E/qlmWN3n33XQ9NzgU61VYHnzpAfMKFBTieq3Tv3j0RRZG8ffs2X8ARRkug"
@"uT8rhtOyDe7kHFIEOkesPTX3+8EHH6DjtV+l4um0J8J2dnYU0zSVZDy2KBNsPBquhXG0YSjaGKmGJ9NUApWJqrAsSTMmM2yF/qAA"
@"SDlEuv3Zzz182Ee/9Vv8OMeJFoB/YlKAp3gR+PHju1axeA39+O53rrYPm79JMLB2p/uG4FwtV8qPDd1wPXdsPHry5E3PDzYxUUJT"
@"V8cYE5HGka1qykA17X3f9UsII1atVZ/FcSqPWq2rSZoRLoQ2HAzqG+uNJkIIffr555eklMaN7VcelIuF3U6/u94+OtqSMlNDP5LP"
@"DpqqwhRcr6+Fhmm0vvf975dHo5FZq1ZQpVJBYRSJcqnwOOc4+53eYPvo6GjN83zMeQqObYNjmoAJgjhJYewFkCYprNWq6e233nxY"
@"KpW63X5vI44SU9M0r1DK7+fz+UdOLnevWq1/p93uQLvd1gcDN2z3+/72+nrrzv/8a/2vkK8kx3RRdCqkmuZ5yr29PTWKIra9ve2h"
@"U/71ovI7PEUgxTlIERfdn2pVTvIy14sp7vxFUiGXzVXLFRQNAAC6e/cuvn37NvR6O3oYguO6GTcMgF4vzKtqphKi8cT3QcflFlgQ"
@"bx8cBPDTTibTlC5aci9PW+HTY2bg3r17jLG0kvhp48nDnVtJGheKTqln5JxRnET5nc8/++XWUettRliYzzndYqmw67qexQWX26++"
@"/m/39g42FJUW84XidwgQ6od+XSH48WG3+412q/u1wB+XFcZGTFWP4jiy1mr1dr1SbR12OtX2YfMGpTRQKEsf7+7e5FmWL+QKQz8O"
@"6P0HD6qDwYhUKiXvjTduPlKZOlA046FEkjzb3f3m/t7Blu+7OE1TyOUcsAxd6qoiwzRDXhBAzsoF169dedJYq++DQHjkjeuEKONi"
@"ofDAyeV/4FTs/2ikbPe//ft/fzA1tnquLDHMb+Tw4nVqpO2L+cByATnhLC1Zlzl053VnL7rKaJU4GF3Qc700oT9pjHdCGuk+eODs"
@"+X4RIEzr9SvDer0eIYSWsbarVl8JmN7OSGCM5UdCsNvHHt5wOFRHo6PCxz/4yc/5o+F1xpSx5JmJKQnq9caulJLEcUAam+uDbqfX"
@"IIyFhm4093d3f8H1wnXK2MFw2PsKF9wcdHobhmU8zTnFj2++euPzw07njTAKCu54lFMow1mW6ZRSkSSx1h/2L3cO21c4CCVLUyXL"
@"ZLK5sfGnhVKp+Wz32SuAYc3z/cr+/v5ap90lispQIV+QqqICSC5VVRVCApiG4W+srx80NjZ+UqoWP8KS+MPhMHN0536+XD7IKG2+"
@"++670QSLb5LIg5egzU4FaumMPOJFvGbRB8962BcRNs5bZSSn5F7PUh54HgGeVz4o5+SUpz7XBNMLAYBbwXh8XO8qpZT4VEHIWe5f"
@"ziGwTE1/HX93KqVECGMJUoZSSr/VGvaeZfIvf/HGjYBtbBAAgD4AWP1EdRqE9A6Ghtqw+5lICrs7939BptmmqtC00+1+rXV48BXf"
@"d3VKFex7nk6Z8meY6Um/27uxd7D7muu56q0br30cBoGl68Zg49LlT0WaySNoXWNUScqlyl6xWPp+pV79fq/d5aqhXTs8OLjV6fYU"
@"3w9AOW6urjAFaaoCAFzouhabpuPn88VmznH+g6pq/y/T9c9ef/12d3NzMzlRjFPYdsdbI9EMTAGWlBN0YoHJS7YQU0n6JwfoJbmj"
@"53XDz9Mza1Xrjhakwxbd0zSlK6coUDwjtv5C+uoYoFslHFqFFCOnpAVfXDMJah674vT+/Y83IU3KcSw0kvFar9+5HoSRHqUJfP+7"
@"H/33j58+veWHLqoUKrFTKLSdnPNxEAY0jaNrlNCCYZq9gpN7Sijx4yRlqsakbVnD4XC8btnGZ1uXt79bqpQ++ej7379tqNqVvcOD"
@"m+N+7wqhWoZBmn4Q5qMk0ixD93RNjTRN7Rum+YQL1DVM469s1f7z3/7H/7h7ysqiKd7Q5CjbeUYTLev9ngjwRcR1qxzcecXrq9yD"
@"mONBLOrkeBGzkc4r0LPy2mgObXKZ3z2rokmuwFyDGRTNac+Az3g25AxPDQCAttv31IwVillneDnw3VqaJVoSJpobuhaj2rDXOap9"
@"/PGP/oenz/Zvuu6YSSklpUzatoUJJiBBgqqqQT6X7zFFiYPAU7KEq+VS4cgpFFr5cvnP3n7n9p8C0HEcu37rSU8fuYM3Bm4/X7QK"
@"h2uX1pWjw+bGqO9aURyGjJI+U2g/FdhHirFn+qb3rd/9VnCieE73OTtm76EJyixaQTEuJUt0BTR21QZui1DTaZZnVaHCc37fvPs8"
@"q/DOc5fFnJz0WdcMnePzcobCwUsosXmCLhfk5hfdp5xxkF+UPAKAvtvaLSOfFOOkXWISkyzLSBTHRpTEZpZwczhoXRr1+huWZcXF"
@"fGGcZlFecMBBECApRcKe1+OS3Wf7mqIoZV1XszCK2OZ6o23bmz1KCGRpxuP4rZ2bN5/Pz7p1C/WllIcAd8mH4Mp34M4LEBNjzCeE"
@"ERAC+NbvSiyEIPDTsbInhnEai25Rh5WV8ZVlO1nIC4qNJ1lNs5rHz7sPMXFPp9+fRNTFFOR8UX+reT9DU9BpNOESnlUhTKL78gzo"
@"Ppx2PyfWQh7nruUKAieWBDjljGeXS66rRAjJDz74AA0ePzafPn2wIb3wcsZFASGK4jhRpOQUIyoET5U4TY0sycw4isyx5+cJwZxS"
@"NRyNPTn2Ajjq9tijJ8+UBw+fkP3DQ7y7t6+PRi4YqhakCScj16ulWeoDRg9v3nzRT+1UOHmb/xL+pQwhJBBCAmPMhRDoBDM4+VsI"
@"SWB2e6MXDfkn/r5I7EbSJbXBRdWpnsc9lzNcr9Oo3rRiALTAE4AZGwBzDu5F5bAvApCbvmBfzO+/mPYAF9NSaJlYd5FS/sLnpJRs"
@"PB7brtsrEz+rZAhJXVOHWcSNMfi2kAIDADDGOAhX9Xy30Or0Lo/GbmE0GhhRFDPAGAgmKI5iwIAgE0IiwCiXz4WbGxtHT3d3y2mW"
@"lWv1apjLFf7of/yHv/PH8GUWnDwG2zDMThuuwry70H2dvIdJatwsLYnhbEwjcUqLiyW0/zzLh6dosxd/TvXGOs0vXgZdn1Zvi6YU"
@"Kiwz5XBW6R8sqTBWdfMlLN8m9yz9wBa52JOWZtE6z8Qmut2u6rq9MqS8yDFKAQDiILQG4241TTNV0YzB2B0Z3U5nbTAYrHuuW/J8"
@"33bHYxMBkowxSOIIRXEE5VIB8jkHkjRF5VIx/vpXv/oszVIjjqK8k8+jQr747/67X//VP50Sl6IlQEUB81s0rbJ35/VmgU7U1p4l"
@"vbMsAr0ofYNhOYLHrJYxaMn7WOZQoxlc52mgzqJnw7BameMqYJKcE6fOAvlgCYRTLhA+tKTSWAT6CQAgzWYzjxAyIQGQaRQgAWaW"
@"xVoYx3oQjK3R0LU7R4dfR5IgqtCMKaqXZHwNYUkLeTsMgljtHR1RxhSo1dbcNIn1hPvR5UubaK1eT6WU1nA4qpaKJahXq4+qG41/"
@"t7X1lnsMOokJ5TPrngXMb+ywCE1+KdaYzhGAWQjvWdlO81zgRS47WkFRoAUW6iK6c8z7PjQDZJsldItQ3rmKBpbLIy5CqOehpALm"
@"j4mBBQpy1n5LAKCj0chGCKF+v9+7WalAM1OLqdeHVGKWCqm6Xsw4YOnYxS4iAqUZt5r7B2tHrfY1VVUjRnDQ6fc3VEUdXd7YiDLJ"
@"jShie5cuXRpEYXQpjmO13enWTMOEtbX6T26+8ZX/88Zrr/wAAE43zZcLLLBY8gz9LMNNiRD6AgotFwA8ckUBmIZ+whKHX8LqXOVF"
@"EwsWlQMuoy1nfWYVhH5eq5zzulPTUPBlm94tc+/LKIVFFVen3yPNZpPRBk3WcmvB2toaaj5+vJ5l0eVBp1dAVCqYUp6znGeSIn3U"
@"6bJet/NWmkR2EHiNfD7XF1KQ0Whk1arVj3KOI/vD0SuhF7lXL1/6QX8w+Llur2fYjhURgpVypfijn3/nnf978/r1/2gYhSNY3NFT"
@"zhHM82YPVsUUZhotfIwAyWPU8vRNfqHX8ElXClit/G5e/IcWHHAMy6VJpqHl4pTSwDPcZnH83HKKizzPlZRLPN88IZirOD744IPT"
@"mIRcgGwv6sclF2QRFmUBlk3PoSW9lNPfQxqNRlKFaug27xefPXz46mDYfT2KY1XR9NjQHK9WWdszTSMd9no3u732VwBJVK5XHm1s"
@"bH5CCPZVTXl649VX/v07P//OR1yIqsg4v3H9tX/l+eGlZ/vNLVVVYl3VEttyRpcvX/lusVL8xHU7T2/evJlOrK9cQtEto3TPW1G3"
@"sms9Sb2bRSOUc6zdItLAKkIvz7EQ89zuZZlVi37HWRZZnsGCz/MQ5IL/wwQwOavO+CJHrYoZFnhR7M+fPn2q8si95YdRRQoRm6YZ"
@"qYQwL8uUcbedcwf97W6vt53GYS5fKOwhTIUfeAomJMzb+bB5cHht5A4uRaGv27nKH8dJcv3HP/n4N7KMy1ql4mKCvVK59sNr16//"
@"0db2+p/fvn2nNyMkWHZtlmkCcdYzsqoLLegXnuCnU+HnuVtoiYB/0XXTFu28M3zRApccLXEAYU68h2D+KJR5ZZSrKpZVizXmNQhY"
@"lMdd1hLMK6M8S4YCNwGUAsZqD1hMFN4zVZXwONH7rpcf9jpbcRhUkyxhpmn2meP0AKGMcxk21i934siveZ5fVjXmG6neWqvVvxck"
@"vPj48eN3EcJ8Y2PtKEtSq1wqf/+VW7f+rapbd2/fvtOH+Rz9ZUMKdM51uwhAS54GsZZFexcJzCxtNq/t6zwCxFnbqa6qDdEKh3xa"
@"O51p7BoMi2cfLXtglnHPF81PehmvyYZ8eInDLO/evUu3trY0W1EULkSmq2Ice1l97MYGkVhKKYllmS3Lzh1xERtJEpuIS4QJSoGo"
@"keRc5WnKKtXyfYEApVGStpvtwv7e7q/5vluqlEodnmaGrmk/vvnGm/86b9g//sav/urDGTxlgPMV2Sxz/Uvbg6ma89gSzxMq+f77"
@"70+yok7naqfFo/MEFU+JM8QFAT3LxoBLgQYwu1ppGvq8yKrDnPh7llsn5yDI8gxgIyyxzos8hWlVNTPX/Xq1amtCmEIMOCoU8NhP"
@"NrjIbCQEVhQc2abRK9WrTcM0h4JDpjDV4wjJkevWsyxROOdKoVx7qir6KBxHTuj5laNu+5u+65UKhXxbSs7SJHavXd/+v776ztc+"
@"Vkulx3Ni9WVSYWKJ/Vv1ZzDlO07/kWcW4AUbOwt8mqQ4TgNI0IwDKGfA+csImFwiJXKemFrCdN7zshTTWW4sgtXyhouGlcMcd1bO"
@"ARnlEt01lynlXNTP7OT7WEApcTkft9v3At7xTNUy/Fyx8qBYKj0xbNNTCZHROHQ4EipjTCZxqnGeKY7lNHVF44Zh9AlVA8/3q1EU"
@"Od3B4BU/8CqqYYw1RffiOGWXr2z9H+/+8p0fdjqj7te+9rXgmOuwCp12WSGaFwuvkrHBE3+WOq9zL5oDal2ERbyoHlgwY0NWFZBp"
@"GziZ4MdzXOBFyf2zjh4967VyiXWYNclwmf3DS6zf5B7T4/c5AOC9vT2HMe4gpIdCRCXOhS3DSIviWI3jREnSyPQ9v2jqumvoWhgE"
@"QY6oLM2yTCRxUsk4VwbdbqXZbF0dDgdbTs7pdTvdS4DI3/zGb/3m/8oIGjd7/rM7zzuNoDOeg5fVgeW850AghOTcTTiVZjmzgB2n"
@"RVZxKZb9vkXMIQmLqYaL0PB5nseyCmKVMsuzrM8sC7qMe4iWsK6zeOjz1mrWNSezreS9e/fw5iaLERJhFI1LQkj1aLeZ29/br+0+"
@"268HkZ+TUspSqdJUdC0M49ikuhIlKYfeoH9JSIld1zelBAEgcKlcPIjjJKebxuNf+uVf+ZdZirJQKEfvvvtudjI9EGanHpd9jr8t"
@"r592W1nq6i8P9MJLPqw4WbyJYuZZQrhI2NCS1vysKZ+zWP9FaPBZNa5YYZ0XWYzz3MusWHeRxV9mcDn57LPPyuNxrzro9q+JLCmV"
@"ioWOaVuB5MI0bc1NQkH8wK9TSiJKKR+PhnUkJR55fp7Hie6FnhMEYUEIqQaBb2xvb/9/a9XN+yljH7399tvd51NDf1qnOwNwfOlg"
@"0zn2carndMLLWAr+P2WF56UMpgX+kzOA5AzE9CyCOKlNxQRgtoqLvkyxxTwQbBERZCEouCDeXIQbTLsvccr7QWcEYWAFpThtCuO8"
@"NcGff/65lozHWhAElEgcbV25+rhaKYcUYVXRjJBzhDOemkggrmumF4S+nsYpzZIMYwDEmBIhBMjUjT4lbLx56fJ31ta27gvp//jt"
@"t9/uPj+6XxDeWYKDVvSCFq3dKiWbi2LruU0nV9I4Ex0sF1nOaWmVRTHFeeD7We1apqV7ZlmIiyj0n5YnnfY+nmHVlum8MculXYWn"
@"DSteuyzFDy0AGUm73dY+/fTTukaIoZjmqKbrnlGvm+1nT15PkyRHVSWUQnJCCARJaGKJBUKID0e9DYWw2PVGVdO0RoEfOEkcmoDw"
@"WAqEGhuNzzRW+d5rt19rIoTg937v9/CMEsqLco3FFI/0ZXYtfaGMV7LAEzHxrGJztASwMy/mkGewCGhOrIthfrudZRqJLaORF3Vu"
@"XHZ4ODpDPLwKrfW8167q7k3G6AQAGEBLHY1GumEQrFrW4Ve/+tWOYoDSO9i9ynmSQxRxChyAAkqEwEkS6VEcWlHg5VWqhEIirBnm"
@"QFVUL0kSVdeNNsM0rq/X719dv3Lv1XGrDcfN844bGJy1LneZ9cewfGpqlbO9NKZxZi0xkRRHc+KgedD6WRDbWXW5523zOm+e73kQ"
@"yi9Y1g8++AC+9a1viTlrNwspljC77G1W7+6zxrNnjeemVh3t7OwobqdTLxUKCcvlRo1GI31+zR7rdmWBh1kp9HyLyywvhCBEgkyE"
@"wBjTcOSO1rI4MaihB8ABkMgUTGkc+r6FAaQQgmNFCS5dvvyZahUelstlb0oDObjA/VwUViyL0p8nZhYnYe2Zv+TEGh9b5NPx57Sc"
@"8DTAaZb1PEtssOxMIgGzW/K8uHaFqYOnD+ws4skXCBbHkxfQAu9h2vNOdtjAp/ZiGQsrz3BgVs0IvLiHvb/5G/Xjjz/WAUDL5XKM"
@"MyaeHB2FjUYjBIAM4C4C2CRloY01hx2YZecpU/VOEKaqG6VWnCSG53v1NEhsrCoBcIAsSwwhBAojn6ZZQoEAUlRlUF9rPMIp7Fer"
@"VRcA0HvvvYfmZCMu4nlnGY5lO5Gs0qZKHgusOPVv+VJRtxXaxV50vLAM53nSUi0S+kVhwYvfewowwQs2b5p1WJSSkjOs8qIYflVL"
@"uyzfe6b1/eCDD9DaWmG9UFjzlJuKvw3b2ZRnpc1mkzYaDdFut6nvd0vRKHwljOMaFplI4ljPJFIIw5HCWCgxS5BIFT8IjTSNKZbI"
@"UnSlW2lsPlAUcnTp0o0nM4DF80zTWNU7ETOEexmgctlwS750AT4lxC+zJnKeBsVzDtkq7pSE2UUc04aRwaLvPzV2BC8QkkX86Yt0"
@"Ded19lhU4zuVPHP37l1y+/ZtMUNxnawRbbVaeDAYrEMw3h4Mutf8KLYYUwJNVX2qkpinkpmmvW+qivTi2PCD0OKhu4Y1vVkplg+o"
@"xYZbW/ApwM0UlmdFvaxzL2YoVLFCnLzQXT9V2ju3mOFcr1MHFZ0BBTxvz2Y5R/ut0jd6Wkw/L3WEFwBms/LhMMMNk2cUyFlKa9Xm"
@"A/M8hrltdSaEd+qh7e3ssFjJTAVl9sPdJ7dcz72uqLqbqZlvO/m2opAQGPIsx3aDwXAzCDwNSakD4Mw2nREXgqjEeYbQpWSKwZjE"
@"GSS8XFbVLPf5PIPvFgJhL02AT+Jk+OkYiUUCep6EulxgmRaxqGZ17phntb/wfRNjNOa5tqcbCa7SW2taC9tFNcLLpsmWKfWcfE/A"
@"cv2MpyrSVqulkHzePPj00/pg0H47y9IKo0ooRMYAqZlKaWTqetN0nMgdD8qxTBPBM4dgFuuFwhgoRYah7l66dKk/5XxNO0v4gs/c"
@"MmHXRTK50M9cgCcEeZoFOmucsuhgzvqZXPIAoymWZ1YTdzRFSS1q9TNrg5ep+AFYzISaZr3PMjljcgjXtGc6XWU2D339wjqqqkr/"
@"8i/+7M3QHf5ioVge2bbTjbNMoYhExVr1mW7oQ8UwksjzWMDjLInCHCEUWZbVUSydC0xa7dHN3RlruQw99GXgMQKmDEG/aHE6ff8/"
@"EwGeFOZTJ2JWCuU8LvZ5ecdnzXfCcYrorJ7DvFreZdH5i8IYzsJGWpaYQx4/flz6yY8++pVgPH4rl8vv2zk9ximQfK7Yz5WcI0W3"
@"RkIQniE0Uhn2hT+6IdKsRHXjmZK3hhpmHta8hzduQAbLzbKaFTLhFYV5FTLMyWynZUOdM70w/Gd4nUo/TVoNfIZ4YZYwTqutXKZs"
@"8YWlOF2IMTHw60vdJo+Hc4slYthFlhImLNqswzgv3p/VPG+ZEZaTYCTAfMLCMvfxwlv5wV//+/Wdez+8o2Bsbl269BPbcXZVZj7d"
@"uHTprzevbPx1ubD2qZErPza2ck9U9XI7IqkBqdzQTWu/WK/fL5j28AjY7vr628Gp+0MLwMB56zcvHSmXOHcntfFf8vyO4/JFYO6Z"
@"wayXikKfAbVeppZ0kTDMuva8xHV5alD1ZGyIFwAnq/S7mgfILXTx3n///ZPDhE6h3nLBVLxF6Sz5wQcf4AnPYpELP3kd/oM/+APn"
@"tWubtTQVb6ZpRvPF3ANDN1jQH7evvfVWv9FoeAAQn6DTAEA978hqH7S2kyg2y+v1n5TLTtDttnil8pp7CslfxTs4Dx10Wowrzogs"
@"i2Xi2xnGVvxM0kgXKNDncZmXqZ6Z587CAlT5opHFeXnXZdDMedTVLxWyv//++6fHrYhZuAVMTNk7pRRgBrD2heKXnZ0d43t/9eG7"
@"dj5n1KvrO34wNhPBhxsbVx7dunXLO1EwH374Ib5z54YyPrD0VIw0lwd2GiY1pew8uFy53D3+vfzUPazCN5BLKNdZaz+L9rtMffgs"
@"Bb3K8PgvDEn/L0KAzyDMF+F2L6tJxRlQ63l5XQHz+yqfNVaalpeUpw4CSCnhHDXfMz2ou3fvEtd1ZaVSwYQQNY77uqJQXkFO8knr"
@"kWnb9d7t27dPYljY2dlh29vbrN1uQ5qmahYMa5zgTNNwv9F4ZQhfHrS2SlMIOcdbWsoALPBkpk1tmMcuFCt4mV84lwgh/jNHoS8S"
@"xZ7UbDMQ0mWQvEXFC4sOyLx01DIg3apgxkrVW8fu9KzPvdDip4rdL2qPpJQSPX78WBy73RkAZBhjVwiB4f334c7773sTWALe3t6W"
@"cBfi1EidSI6KSNM9jHG70diKYTrHe9WWNWiB2zptv18opffeew/mCC2aY93RCtjTypvxX4QFPoMVOCs4tywyLZdwiyY3cFoJ4bLu"
@"1lli5UlXT8IEDe9ntB+LuMIn60aazaaCfN9Eth18/nk9vnMH+Bx396In/clTbvlZpzIuct/PXTRymoX1X50ALwDEFuVRv4zwzWeT"
@"TbW0J2j18d+LqlImc8vLTEiYBUa9eO9UbPvis5Mb/59hT2atA3n69ClJ01Rub29nE88rFii683LtvxDGnOqLjuFss7TmEWqWGSC4"
@"KC7/kgL+r1KA51iBs7RZXRXYOmuTgGU29PSgMQTwIvcsZrj1ckoI8rdlLwAA0L1798jNmzf5qZwpwPRmBwCrzcJaRoAFzE/nnaX5"
@"HcDyzQ5nfQYtY33/TgjwlMOzagH+PE0spiCRckacvGxhwjxP4Uvfd8pqfCne/tsiuHP2A59YvmnCPcMDWWRRL+JMv6zih7POmvq7"
@"a4EXCPKyXSUX5ZvRHLcPYLm0xTzLsWgw+OlmZwAXN/XwZxLqnCrAX1RNdqLEAFYfPbtq1dZZmgOuOk/qhaJdIiX2d9sCTzs8k9ps"
@"Srpqksk0ayjWvOHPyw4fhxnx8LwGAV+y2H+bre4ZvKRVBeOiK39e5ktMqRHAq3wGAOA/AY/C+NW9QQ4VAAAAAElFTkSuQmCC"; }
typedef struct{ int type,show,mode,beats; double x,y,heading,tx,ty,len,phase,freq,env,modeT,hover,scan,alpha,breath;
 double ampN,ampT,ampTmr,asymL,asymLT,asymR,asymRT,asymTmr,bias,biasT,biasTmr,kN,kT,harm,harmT,harmPh,kTmr,freqT;
 double tailDir,tailDirT,tailDirTmr,tailKick,tailKickTmr,spdN,spdT,spdTmr,cruise,cruiseTmr,speed,dart,pause,eventTmr; } TGFish;
static double TGR(double a,double b){ return a+((double)arc4random()/4294967296.0)*(b-a); }
static double TGClamp(double v,double a,double b){ return v<a?a:(v>b?b:v); }
static double TGAngDiff(double a,double b){ double d=a-b; while(d>M_PI)d-=2*M_PI; while(d<-M_PI)d+=2*M_PI; return d; }
@interface TGKoiView : UIView { TGFish _f[7]; CADisplayLink *_link; double _last; UIImage *_img[2]; BOOL _started; }
- (void)setCount:(int)n; - (void)stop;
@end
@implementation TGKoiView
- (instancetype)initWithFrame:(CGRect)fr{ if(self=[super initWithFrame:fr]){ self.backgroundColor=[UIColor clearColor]; self.userInteractionEnabled=NO; self.clipsToBounds=YES; self.layer.cornerRadius=26;
  _img[0]=[UIImage imageWithData:[[NSData alloc] initWithBase64EncodedString:TGKoiB64_1() options:0]];
  _img[1]=[UIImage imageWithData:[[NSData alloc] initWithBase64EncodedString:TGKoiB64_2() options:0]];
  for(int i=0;i<7;i++){ TGFish *f=&_f[i]; memset(f,0,sizeof(*f)); f->type=arc4random()%2; f->len=TGR(64,78); f->x=TGR(50,fr.size.width-50); f->y=TGR(60,fr.size.height-50);
   f->tx=f->x; f->ty=f->y; f->heading=TGR(0,6.28); f->freq=TGR(.62,.88); f->freqT=f->freq; f->env=.8; f->cruise=TGR(11,22); f->spdN=TGR(.8,1.5); f->spdT=f->spdN; f->speed=f->cruise;
   f->ampN=1;f->ampT=1;f->asymL=1;f->asymLT=1;f->asymR=1;f->asymRT=1;f->kN=3.6;f->kT=3.6;f->harm=.5;f->harmT=.5; f->phase=TGR(0,6.28); }
  _link=[CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)]; [_link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
 } return self; }
- (void)stop{ [_link invalidate]; _link=nil; }
- (void)respawn:(TGFish*)f{ f->type=arc4random()%2; f->len=TGR(64,78); double W=self.bounds.size.width,H=self.bounds.size.height; int sd=arc4random()%4;
  if(sd==0){f->x=-30;f->y=TGR(80,H-80);}else if(sd==1){f->x=W+30;f->y=TGR(80,H-80);}else if(sd==2){f->x=TGR(60,W-60);f->y=-30;}else{f->x=TGR(60,W-60);f->y=H+30;}
  f->tx=TGR(46,W-46); f->ty=TGR(64,H-46); f->heading=atan2(f->ty-f->y,f->tx-f->x); f->mode=1; f->beats=2; f->modeT=0; f->hover=0; f->cruise=TGR(11,22); f->spdN=TGR(.8,1.5); f->speed=f->cruise*f->spdN; f->dart=0; f->pause=0; }
- (void)setCount:(int)n{ int c1=0,vis=0; for(int i=0;i<7;i++){ BOOL on=i<n; if(on&&!_f[i].show){ if(!_started)_f[i].alpha=1; else [self respawn:&_f[i]]; } _f[i].show=on; if(on){vis++; if(_f[i].type==0)c1++;} }
  if(vis>1&&(c1==0||c1==vis)) _f[vis-1].type=1-_f[0].type;
  _started=YES; BHLog(@"[BHTarget] v69 koi count=%d red=%d ink=%d randomMix=1 small=1 noShadow=1",n,c1,vis-c1); }
- (void)tick:(CADisplayLink*)l{ double now=l.timestamp; double dt=_last?MIN(.05,now-_last):.016; _last=now; double W=self.bounds.size.width,H=self.bounds.size.height;
  for(int i=0;i<7;i++){ TGFish *f=&_f[i];
   f->alpha+=((f->show?1:0)-f->alpha)*MIN(1,dt*1.7); if(f->alpha<.01&&!f->show)continue;
   if(f->hover>0){ f->hover-=dt; f->scan+=dt*.8; if(f->hover<=0){f->mode=1;f->beats=2;f->modeT=0;f->tx=TGR(46,W-46);f->ty=TGR(64,H-46);} }
   double want=atan2(f->ty-f->y,f->tx-f->x); if(f->hover>0)want=f->heading+sin(f->scan)*.01;
   for(int j=0;j<7;j++){ if(j==i||_f[j].alpha<.3)continue; double dx=f->x-_f[j].x,dy=f->y-_f[j].y,d=hypot(dx,dy); if(d>.1&&d<50)want+=TGAngDiff(atan2(dy,dx),want)*(1-d/50)*.5; }
   double m=34; if(f->x<m)want+=TGAngDiff(0,want)*.55; if(f->x>W-m)want+=TGAngDiff(M_PI,want)*.55;
   if(f->y<m+16)want+=TGAngDiff(M_PI/2,want)*.55; if(f->y>H-m)want+=TGAngDiff(-M_PI/2,want)*.55;
   double maxTurn=(f->hover>0?.14:.30+.14*TGClamp(f->speed/24,0,1.6))*dt;
   f->heading+=TGClamp(TGAngDiff(want,f->heading),-maxTurn,maxTurn);
   if(f->hover<=0&&hypot(f->tx-f->x,f->ty-f->y)<36){ if(TGR(0,1)<.35)f->hover=TGR(2,3.8); else{f->tx=TGR(46,W-46);f->ty=TGR(64,H-46);} }
   f->modeT-=dt; if(f->hover>0)f->mode=0;
   else if(f->mode==0&&f->modeT<0){f->mode=1;f->beats=TGR(0,1)<.5?1:2;f->freq=TGR(.62,.88);f->modeT=f->beats/f->freq;}
   else if(f->mode==1&&f->modeT<0){f->mode=0;f->modeT=TGR(1.4,2.8);}
   double envT=f->mode==1?1:.55; f->env+=(envT-f->env)*MIN(1,dt*(f->mode==1?2.2:1.1));
   #define OU(v,tg,tau,sig) ((v)+((tg)-(v))*MIN(1,dt/(tau))+(TGR(0,1)+TGR(0,1)+TGR(0,1)-1.5)*(sig)*sqrt(dt))
   f->ampTmr-=dt; if(f->ampTmr<0){f->ampTmr=TGR(.5,1.8); double r=TGR(0,1); f->ampT=r<.15?TGR(1.15,1.45):(r<.37?TGR(.3,.55):TGR(.6,1.15));}
   f->ampN=TGClamp(OU(f->ampN,f->ampT,.55,.34),.25,1.5);
   f->asymTmr-=dt; if(f->asymTmr<0){f->asymTmr=TGR(.8,2.4);f->asymLT=TGR(.55,1.45);f->asymRT=TGR(.55,1.45);}
   f->asymL=TGClamp(OU(f->asymL,f->asymLT,.8,.22),.45,1.55); f->asymR=TGClamp(OU(f->asymR,f->asymRT,.8,.22),.45,1.55);
   f->biasTmr-=dt; if(f->biasTmr<0){f->biasTmr=TGR(1.2,3.2);f->biasT=TGR(-1,1);}
   f->bias=TGClamp(OU(f->bias,f->biasT,1.1,.3),-1,1);
   f->kTmr-=dt; if(f->kTmr<0){f->kTmr=TGR(1.5,3.5);f->kT=TGR(2.7,4.5);f->harmT=TGR(.1,1);}
   f->kN=TGClamp(OU(f->kN,f->kT,1.4,.16),2.5,4.7); f->harm=TGClamp(OU(f->harm,f->harmT,1.4,.2),0,1.1); f->harmPh+=dt*TGR(.2,.5);
   f->freq=TGClamp(OU(f->freq,f->freqT,.9,.1),.42,1.1);
   f->tailDirTmr-=dt; if(f->tailDirTmr<0){f->tailDirTmr=TGR(.6,2.0); f->tailDirT=TGR(0,1)<.25?TGR(-.15,.15):TGR(-1,1);}
   f->tailDir=TGClamp(OU(f->tailDir,f->tailDirT,.7,.35),-1.15,1.15);
   f->tailKickTmr-=dt; if(f->tailKickTmr<0){f->tailKickTmr=TGR(1.2,3.6); if(TGR(0,1)<.55)f->tailKick=(TGR(0,1)<.5?-1:1)*TGR(.5,1.1);}
   f->tailKick*=exp(-dt*2.6);
   f->spdTmr-=dt; if(f->spdTmr<0){f->spdTmr=TGR(.8,2.4); double r=TGR(0,1); f->spdT=r<.18?TGR(.25,.5):(r<.38?TGR(1.5,2.0):TGR(.6,1.4));}
   f->spdN=TGClamp(OU(f->spdN,f->spdT,1.0,.28),.15,2.3);
   f->cruiseTmr-=dt; if(f->cruiseTmr<0){f->cruiseTmr=TGR(4,9);f->cruise=TGR(11,22);}
   f->eventTmr-=dt; if(f->eventTmr<0&&f->hover<=0){f->eventTmr=TGR(3,7.5); double r=TGR(0,1);
     if(r<.30){f->dart=TGR(.35,.85);f->mode=1;f->beats=2;f->modeT=f->dart+.3;f->tailKick=(TGR(0,1)<.5?-1:1)*TGR(.7,1.2);}
     else if(r<.52)f->pause=TGR(.8,2.2);}
   if(f->dart>0)f->dart-=dt; if(f->pause>0)f->pause-=dt;
   f->phase+=dt*6.2832*f->freq*(.42+.58*f->env); f->breath+=dt*6.2832*.7;
   double target=f->hover>0?TGR(1.2,3.2):(f->mode==1?f->cruise*1.25:f->cruise*.58)*f->spdN;
   if(f->dart>0)target=f->cruise*TGR(2.1,2.9); if(f->pause>0)target=TGR(.4,1.6);
   double accel=f->dart>0?3.2:(f->pause>0?1.6:.85);
   f->speed+=(target-f->speed)*MIN(1,dt*accel);
   f->x+=cos(f->heading)*f->speed*dt; f->y+=sin(f->heading)*f->speed*dt;
  }
  [self setNeedsDisplay]; }
- (void)drawRect:(CGRect)r{ CGContextRef ctx=UIGraphicsGetCurrentContext();
  for(int i=0;i<7;i++){ TGFish *f=&_f[i]; UIImage *im=_img[f->type]; if(f->alpha<.01||!im)continue;
   double L=f->len,Hh=L*im.size.height/im.size.width;
   CGContextSaveGState(ctx); CGContextTranslateCTM(ctx,f->x,f->y);
   CGContextRotateCTM(ctx,f->heading+.035*f->ampN*sin(f->phase-.6+f->bias*.5)*f->env);
   double br=1+.008*sin(f->breath); CGContextScaleCTM(ctx,2-br,br);
   int N=36; double sw=im.size.width/N,dw=L/N;
   for(int pass=0;pass<2;pass++){ CGContextSetAlpha(ctx,pass?f->alpha*.38:f->alpha);
    for(int k=0;k<N;k++){ double u=(k+.5)/N;
     // spineY(u):u0尾尖 u1头 q=1-u
     #define SY(uu) ({ double q=1-(uu); double swv=sin(f->phase-f->kN*q); double asym=swv>=0?f->asymL:f->asymR; \
       double yy=L*(.028+.052*pow(q,1.15))*f->env*f->ampN*asym*swv + L*.006*f->env*f->harm*sin(f->phase*1.7-5.2*q+f->harmPh) + L*.010*f->bias*pow(q,1.6); \
       double tq=TGClamp((q-.55)/.45,0,1); yy+=L*.055*(f->tailDir+f->tailKick)*tq*tq; yy; })
     double x=-L/2+u*L,y=SY(u),du=.02,slope=(SY(MIN(1,u+du))-SY(MAX(0,u-du)))/(2*du*L);
     CGContextSaveGState(ctx); CGContextTranslateCTM(ctx,x,y); CGContextRotateCTM(ctx,atan(slope));
     CGImageRef sub=CGImageCreateWithImageInRect(im.CGImage,CGRectMake(k*sw*im.scale,0,(sw+1)*im.scale,im.size.height*im.scale));
     if(sub){ UIImage *si=[UIImage imageWithCGImage:sub scale:im.scale orientation:UIImageOrientationUp]; [si drawInRect:CGRectMake(-dw*.62,-Hh/2,dw*1.24,Hh)]; CGImageRelease(sub); }
     CGContextRestoreGState(ctx); } }
   CGContextRestoreGState(ctx); } }
@end
static TGKoiView *gKoiView=nil;
static void TGKoiUpdate(void){ if(!gKoiView)return; int n=0; for(int i=2;i<8;i++)if(gCell[i]&&gCell[i].on)n++; if(gLike&&gLike.on)n++; if(n>7)n=7; [gKoiView setCount:n]; }

static void TGCounts(void){ if(gSubVisited)gSubVisited.text=[NSString stringWithFormat:@"已访 %ld人",(long)TGCountAuto()]; if(gSubManual)gSubManual.text=[NSString stringWithFormat:@"手动访 %ld人",(long)TGCountManual()]; if(gSubSkip)gSubSkip.text=[NSString stringWithFormat:@"标记 %ld人",(long)TGCountSkip()]; if(gSubLike)gSubLike.text=[NSString stringWithFormat:@"已点赞 %ld · 冷却中 %ld",(long)gLikeOK,(long)TGCountLikeCool()]; }
void TGSkipManager(void);
void TGSkipManager(void){
    NSArray *list=TGA(kSkipList); UIAlertController *ac=[UIAlertController alertControllerWithTitle:@"跳过名单管理" message:[NSString stringWithFormat:@"共 %lu 人 · 点一行移除",(unsigned long)list.count] preferredStyle:UIAlertControllerStyleActionSheet];
    NSInteger n=0; for(NSDictionary *d in list){ if(n++>=8)break; NSString *uid=[d[@"uid"] description]?:@""; NSString *nm=[d[@"name"] description]?:@""; if(!nm.length)nm=[NSString stringWithFormat:@"ID: %@",uid];
        [ac addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"移除 %@",nm] style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a){ TGSkipDel(uid); TGCounts(); }]]; }
    [ac addAction:[UIAlertAction actionWithTitle:@"导入" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){ UIViewController *t=TGTopVC(); UIAlertController *in=[UIAlertController alertControllerWithTitle:@"导入跳过名单" message:@"一行一个：ID,昵称" preferredStyle:UIAlertControllerStyleAlert]; [in addTextFieldWithConfigurationHandler:^(UITextField*tf){tf.placeholder=@"123456,昵称";}]; [in addAction:[UIAlertAction actionWithTitle:@"导入" style:UIAlertActionStyleDefault handler:^(UIAlertAction*x){ NSString *txt=in.textFields.firstObject.text?:@""; for(NSString *ln in [txt componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]){ NSArray *p=[ln componentsSeparatedByString:@","]; NSString *u=[p[0] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]; if(u.length)TGSkipAdd(u,p.count>1?p[1]:@""); } TGCounts(); }]]; [in addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]]; [t presentViewController:in animated:YES completion:nil]; }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"导出" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){ NSMutableString *s=[NSMutableString string]; for(NSDictionary *d in TGA(kSkipList))[s appendFormat:@"%@,%@\n",[d[@"uid"] description]?:@"",[d[@"name"] description]?:@""]; [UIPasteboard generalPasteboard].string=s; }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"清空" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a){ TGSD(kSkipList,@[]); TGCounts(); }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
    [TGTopVC() presentViewController:ac animated:YES completion:nil];
}
void TGClosePanel(void);
void TGClosePanel(void){ if(!gOverlay)return; UIView *o=gOverlay; UIView *pn=gPanel; gOverlay=nil; BHVLocWaterStop(gTGWater); gTGWater=nil; [gKoiView stop]; gKoiView=nil; [pn.layer removeAllAnimations]; [UIView animateWithDuration:0.35 delay:0 options:UIViewAnimationOptionCurveEaseIn|UIViewAnimationOptionBeginFromCurrentState animations:^{ pn.transform=CGAffineTransformMakeScale(0.94,0.94); pn.alpha=0; } completion:^(BOOL f){[o removeFromSuperview]; if(gPanel==pn)gPanel=nil;}]; BHLog(@"[BHTarget] v67 panel exit sameAsVLoc=1 dur=350ms scale=0.94"); }
static void TGSkipVisitedMigrate(void){ if(![[NSUserDefaults standardUserDefaults] objectForKey:@"BHFindSkipVisitedMigrated60"]){ TGSI(kSkipVisitedOn,1); TGSI(@"BHFindSkipVisitedMigrated60",1); BHLog(@"[BHTarget] v60 skip-visited migrated default-on (original skip_recently=true)"); } }
static void TGSavePanel(void){
    NSInteger lim=[gCell[0].field.text integerValue],iv=[gCell[1].field.text integerValue],sv=[gCell[2].field.text integerValue],ov=[gCell[7].field.text integerValue],lv=[gLike.field.text integerValue];
    TGSI(kLimit,lim>0?lim:100000); TGSI(kInterval,iv>0?iv:1500); TGSI(kSkipVal,sv>0?sv:24); TGSI(kOnlineVal,ov>0?ov:30); TGSI(kLikeVal,lv>0?lv:1);
    TGSI(kSkipManual,gCell[4].on?1:0); TGSI(kSkipVisitedOn,gCell[2].on?1:0); TGSI(kSkipShadowOn,gCell[6].on?1:0); TGSI(kOnlineOn,gCell[7].on?1:0); TGSI(kSilent,gCell[5].on?1:0); TGSI(kLikeOn,gLike.on?1:0);
    BHLog(@"[BHTarget] v48 panel save limit=%ld interval=%ld",(long)lim,(long)iv); }
void TGStart(void); void TGStart(void){ TGSkipVisitedMigrate(); TGSavePanel(); TGClosePanel(); gLimit=TGI(kLimit,100000); gDone=0; gRow=0; gPending=NO; gWaitingCand=NO; gRunVisited=[NSMutableSet set]; if(!gSessionVisited)gSessionVisited=[NSMutableSet set];
    { NSMutableDictionary *va=TGD(kVisitedAuto); double now=[[NSDate date] timeIntervalSince1970],w=TGF(kSkipVal,24)*TGUnitSec(TGI(kSkipUnit,1)); NSInteger seeded=0,pruned=0; NSMutableDictionary *keep=[NSMutableDictionary dictionary];
      for(id k in va){ double t=[va[k] doubleValue]; if(t>0&&now-t<=2592000.0){ keep[k]=va[k]; if(TGB(kSkipVisitedOn,YES)&&now-t<=w){ [gSessionVisited addObject:@([k integerValue])]; seeded++; } } else pruned++; }
      if(pruned>0)TGSD(kVisitedAuto,keep);
      BHLog(@"[BHTarget] v60 visited-cooldown persisted=%lu seeded=%ld pruned=%ld window=%.0fs skipOn=%d",(unsigned long)keep.count,(long)seeded,(long)pruned,w,TGB(kSkipVisitedOn,YES)?1:0); } gFillTries=0; gState=1; TGMergeAdapter(); BHLog(@"[BHTarget] v60 start skipOn=%d skipVal=%.0f skipUnit=%ld sessionVisited=%lu users=%lu",TGB(kSkipVisitedOn,YES)?1:0,TGF(kSkipVal,24),(long)TGI(kSkipUnit,1),(unsigned long)gSessionVisited.count,(unsigned long)gUsers.count); TGEntryState(); UIViewController *nv=TGNearbyVC(); gTable=TGFindTable(nv.view,0); gRows=gTable?[gTable numberOfRowsInSection:0]:0; BHLog(@"[BHTarget] v48 start done=0 skipVisited=%ld limit=%ld rows=%ld list=%lu tpl=%d probeCounts list=%ld long=%ld near=%ld setList=%ld feed=%ld setUser=%ld users=%lu",(long)[TGD(kVisitedAuto) count],(long)gLimit,(long)gRows,(unsigned long)gListArray.count,gTplCaptured?1:0,(long)gHitList,(long)gHitLong,(long)gHitNear,(long)gHitSetList,(long)gHitFeed,(long)gHitSetUser,(unsigned long)gUsers.count); if(!gTable&&gListArray.count==0){TGEntryProgress(gTplCaptured?@"模板已捕获，等待列表数据":@"未捕获身边列表（先打开身边页）");gState=2;TGEntryState();return;} TGStep(); }

void BHTargetPanelShow(void){
    TGSkipVisitedMigrate();
    if(gOverlay)return; UIViewController *top=TGTopVC(); UIView *host=top.view; if(!host)return; CGRect b=host.bounds;
    gOverlay=[[UIView alloc] initWithFrame:b]; gOverlay.backgroundColor=[UIColor clearColor]; gOverlay.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; [host addSubview:gOverlay];
    CGFloat W=278,H=332,x=(b.size.width-W)/2,y=(b.size.height-H)/2-10; if(y<70)y=70;
    gPanel=[[UIView alloc] initWithFrame:CGRectMake(x,y,W,H)]; gPanel.layer.cornerRadius=26; gPanel.layer.cornerCurve=kCACornerCurveContinuous; gPanel.clipsToBounds=NO; gPanel.backgroundColor=[UIColor clearColor]; gPanel.layer.shadowColor=[UIColor colorWithRed:0.06 green:0.12 blue:0.27 alpha:1].CGColor; gPanel.layer.shadowOpacity=0.42; gPanel.layer.shadowOffset=CGSizeMake(0,22); gPanel.layer.shadowRadius=44; [gOverlay addSubview:gPanel];
    // EXP66: 与虚拟定位面板同一材质函数 bhv_makeGlass（ultraThin alpha0.62+渐变0.30/0.10/0.20+反射0.28/0/0.14），
    // 禁 UIGlassEffect：旧SDK宿主渲染纯白（BHVLocPanel.m 判定注释+EXP65真机白板证明）
    { NSString *gm=nil; UIView *glass=BHVLocMakeGlass(26,&gm); glass.frame=gPanel.bounds; glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; for(CALayer *sl in glass.layer.sublayers) sl.frame=glass.bounds; [gPanel addSubview:glass]; BHVLocApplyEdgeFringe(gPanel,26); BHLog(@"[BHTarget] v66 panel material=%@ sameAsVLoc=1",gm?:@"none"); }
    gKoiView=[[TGKoiView alloc] initWithFrame:gPanel.bounds]; [gPanel addSubview:gKoiView];
    UILabel *ti=[[UILabel alloc] initWithFrame:CGRectMake(0,8,W,18)]; ti.text=@"痒了么？"; ti.font=[UIFont systemFontOfSize:13 weight:UIFontWeightMedium]; ti.textColor=[UIColor colorWithWhite:.1 alpha:1]; ti.textAlignment=NSTextAlignmentCenter; ti.layer.shadowColor=[UIColor whiteColor].CGColor; ti.layer.shadowOpacity=.35; ti.layer.shadowRadius=4; [gPanel addSubview:ti];
    NSArray *titles=@[@"人数上限",@"间隔毫秒",@"跳过已访",@"跳过 🚫",@"跳过手动访",@"静默运行",@"跳过影子人",@"仅在线"],*subs=@[@"",@"",@"该时段内已访 0人",@"标记的人 · 0人",@"手动访问过 · 0人",@"关则每100人弹窗",@"分身定位",@"内上线过"];
    BOOL onf[8]={YES,YES,TGB(kSkipVisitedOn,YES),YES,TGB(kSkipManual,NO),TGB(kSilent,YES),TGB(kSkipShadowOn,NO),TGB(kOnlineOn,NO)};
    NSInteger vals[8]={TGI(kLimit,100000),TGI(kInterval,1500),TGI(kSkipVal,24),0,0,0,0,TGI(kOnlineVal,30)};
    CGFloat gx=16,gy=30,cw=(W-32-10)/2,ch=46,gapY=6;
    for(int i=0;i<8;i++){ TGCell *c=[[TGCell alloc] initWithFrame:CGRectMake(gx+(i%2)*(cw+10),gy+(i/2)*(ch+gapY),cw,ch)]; c.title.text=titles[i]; c.sub.text=subs[i]; c.on=onf[i];
        BOOL has=(i==0||i==1||i==2||i==7); c.isToggle=!has; if(has){ c.field.hidden=NO; c.field.text=[NSString stringWithFormat:@"%ld",(long)vals[i]]; c.unit.hidden=(i==0||i==1);
            if(i==2){ TGCell *wc=c; c.kind=2; [c layoutKind]; [c.unit setTitle:TGSkipUnits()[TGI(kSkipUnit,1)] forState:UIControlStateNormal]; c.onUnit=^{ NSInteger u=(TGI(kSkipUnit,1)+1)%3; TGSI(kSkipUnit,u); UIButton *ub=wc.unit; [ub setTitle:TGSkipUnits()[u] forState:UIControlStateNormal]; TGCounts(); }; c.onToggle=^(BOOL o){TGSI(kSkipVisitedOn,o?1:0);}; c.isToggle=YES; }
            if(i==7){ TGCell *wc7=c; c.kind=2; [c layoutKind]; [c.unit setTitle:TGSkipUnits()[TGI(kOnlineUnit,0)] forState:UIControlStateNormal]; c.onUnit=^{ NSInteger u=(TGI(kOnlineUnit,0)+1)%3; TGSI(kOnlineUnit,u); UIButton *ub=wc7.unit; [ub setTitle:TGSkipUnits()[u] forState:UIControlStateNormal]; }; c.onToggle=^(BOOL o){TGSI(kOnlineOn,o?1:0);}; c.isToggle=YES; }
        } else if(i==3){ UILongPressGestureRecognizer *lp=[[UILongPressGestureRecognizer alloc] initWithTarget:nil action:nil]; (void)lp; }
        if(i==4)c.onToggle=^(BOOL o){TGSI(kSkipManual,o?1:0);}; if(i==5)c.onToggle=^(BOOL o){TGSI(kSilent,o?1:0);}; if(i==6)c.onToggle=^(BOOL o){TGSI(kSkipShadowOn,o?1:0);};
        c.sub.hidden=(i==0||i==1); [gPanel addSubview:c]; gCell[i]=c; if(i==2)gSubVisited=c.sub; if(i==4)gSubManual=c.sub; if(i==3){gSubSkip=c.sub; [c addGestureRecognizer:[[UILongPressGestureRecognizer alloc] initWithTarget:c action:@selector(skipLP)]];}
    }
    for(int i=0;i<8;i++)[gCell[i] style];
    gLike=[[TGCell alloc] initWithFrame:CGRectMake(gx,gy+4*(ch+gapY),W-2*gx,40)]; gLike.kind=3; gLike.title.text=@"自动点赞"; gLike.on=TGB(kLikeOn,YES); gLike.isToggle=YES; gLike.sub.text=@"已点赞 0 · 冷却中 0"; gLike.sub.font=[UIFont monospacedDigitSystemFontOfSize:8.5 weight:UIFontWeightRegular]; gLike.field.hidden=NO; [gLike layoutKind]; gLike.field.text=[NSString stringWithFormat:@"%ld",(long)TGI(kLikeVal,1)]; gLike.unit.hidden=NO; [gLike style]; [gLike.unit setTitle:TGLikeUnits()[TGI(kLikeUnit,1)] forState:UIControlStateNormal]; gLike.onUnit=^{ NSInteger u=(TGI(kLikeUnit,1)+1)%2; TGSI(kLikeUnit,u); [gLike.unit setTitle:TGLikeUnits()[u] forState:UIControlStateNormal]; }; gLike.onToggle=^(BOOL o){TGSI(kLikeOn,o?1:0);}; [gPanel addSubview:gLike]; BHLog(@"[BHTarget] v60 like card frozen=0 unit=%ld interaction=enabled",(long)TGI(kLikeUnit,1)); gSubLike=gLike.sub;
    UIButton *cancel=[UIButton buttonWithType:UIButtonTypeSystem]; cancel.frame=CGRectMake(gx,286,(W-2*gx-8)/2,32); [cancel setTitle:@"取消" forState:UIControlStateNormal];  [cancel setTitleColor:[UIColor colorWithWhite:.16 alpha:1] forState:UIControlStateNormal]; cancel.titleLabel.font=[UIFont systemFontOfSize:12]; cancel.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.46]; cancel.layer.cornerRadius=17; cancel.layer.borderWidth=1; cancel.layer.borderColor=[[UIColor colorWithWhite:.45 alpha:.42] CGColor]; [cancel addTarget:gOverlay action:@selector(tgCancel) forControlEvents:UIControlEventTouchUpInside]; [gPanel addSubview:cancel];
    UIButton *go=[UIButton buttonWithType:UIButtonTypeSystem]; go.frame=CGRectMake(gx+(W-2*gx-8)/2+8,286,(W-2*gx-8)/2,32); [go setTitle:@"开始" forState:UIControlStateNormal]; [go setTitleColor:[UIColor colorWithRed:.04 green:.24 blue:.6 alpha:1] forState:UIControlStateNormal]; go.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightMedium]; go.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.58]; go.layer.cornerRadius=17; [go addTarget:gOverlay action:@selector(tgStart) forControlEvents:UIControlEventTouchUpInside]; [gPanel addSubview:go];
    gTGWater=BHVLocMakeWaterView(gPanel.bounds,26); [gPanel addSubview:gTGWater];
    UITapGestureRecognizer *wtap=[[UITapGestureRecognizer alloc] initWithTarget:gOverlay action:@selector(tgWaterTap:)]; wtap.cancelsTouchesInView=NO; wtap.delaysTouchesBegan=NO; wtap.delaysTouchesEnded=NO; [gPanel addGestureRecognizer:wtap];
    TGCounts(); TGKoiUpdate(); gPanel.transform=CGAffineTransformMakeScale(0.94,0.94); gPanel.alpha=0; [UIView animateWithDuration:0.42 delay:0 usingSpringWithDamping:0.88 initialSpringVelocity:0.25 options:UIViewAnimationOptionCurveEaseOut|UIViewAnimationOptionBeginFromCurrentState animations:^{ gPanel.transform=CGAffineTransformIdentity; gPanel.alpha=1; } completion:^(BOOL fin){ gPanel.transform=CGAffineTransformIdentity; gPanel.alpha=1; BHVLocSweepOnce(gPanel); }]; BHLog(@"[BHTarget] v67 panel enter sameAsVLoc=1 dur=420ms spring=0.88 water=heightfield");
    BHLog(@"[BHTarget] v69 panel open twoCol=1 centered=1 smallText=1 longCardTwoLine=1 koiInk=1 randomSwim=1 frame={%.0f,%.0f,%.0f,%.0f} material=vloc-glass cards=118x46",x,y,W,H);
    BHLog(@"[BHTarget] v48 panel fx open dur=550ms");
    BHLog(@"[BHTarget] v67 panel effects=vloc-water+sweep+glass reduceMotion=%d gated=0",UIAccessibilityIsReduceMotionEnabled()?1:0);
}

// TGCell 长按管理 / overlay 动作
@interface TGCell (TGAct) - (void)skipLP; @end
@implementation TGCell (TGAct) - (void)skipLP{ TGSkipManager(); } @end
@interface UIView (TGOverlayAct) - (void)tgCancel; - (void)tgStart; - (void)tgWaterTap:(UITapGestureRecognizer*)g; @end
@implementation UIView (TGOverlayAct) - (void)tgWaterTap:(UITapGestureRecognizer*)g{ if(gPanel) TGRippleAt(gPanel,[g locationInView:gPanel]); } - (void)tgCancel{ if(gPanel)TGSplashAt(gPanel,CGPointMake(gPanel.bounds.size.width*0.28,302)); TGClosePanel(); } - (void)tgStart{ if(gPanel)TGSplashAt(gPanel,CGPointMake(gPanel.bounds.size.width*0.72,302)); TGStart(); } @end

#pragma mark - hooks + install
// EXP55: like probe hook removed entirely. Manual like path zero intervention; auto-like calls host method directly and verifies iliked before counting.
static void (*origBlock)(id,SEL,id);
static void TGBlock(id self,SEL _cmd,id snd){
    NSString *uid=TGStr(self,@[@"uid",@"targetUid"]); if(!uid.length){@try{id u=[self valueForKey:@"userInfo"]; uid=TGStr(u,@[@"target_uid",@"uid"]);}@catch(NSException*e){}}
    BHLog(@"[BHTarget] v48 block entry uid=%@",uid.length?[NSString stringWithFormat:@"%04lx",(unsigned long)(uid.hash&0xffff)]:@"-"); if(uid.length)TGSkipAdd(uid,nil); if(origBlock)((void(*)(id,SEL,id))origBlock)(self,_cmd,snd);
}
static IMP origNearAppear=NULL, origSetList=NULL, origFeed=NULL;
extern void BHVLocBarEnsureVisible(NSString *src);
extern void BHVLocBarHide(NSString *src);
static BOOL gBuilderAligned=NO, gAutoRefreshed=NO;
static void TGHideTop(NSString *src){ if(gTopAnim) return; if(gEntry&&!gEntry.hidden){ gEntry.hidden=YES; BHLog(@"[BHTarget] v50 entry hide src=%@ reason=leave-nearby topVC=%@",src,TGTopVC()?NSStringFromClass([TGTopVC() class]):@"-"); } BHVLocBarHide(src); }
// EXP126: fade+shrink synced to nav transition (interactive swipe scrubs
// it, cancel restores). Replaces EXP125 hard hide-until-didAppear, which
// vanished too early on push and popped in late on pop.
static void TGAnimateTop(UIViewController *vc,BOOL show,NSString *src){
    BHVLocBarAnimateTop(vc,show,src);
    BOOL entryOn=gEntry&&(show?BHSwitchEnabled(BHKeyFindTarget):(!gEntry.hidden||gEntry.alpha>0.01));
    id<UIViewControllerTransitionCoordinator> coord=vc.transitionCoordinator;
    gTopAnim=YES;
    if(entryOn&&show){ gEntry.hidden=NO; gEntry.alpha=0; gEntry.transform=CGAffineTransformConcat(CGAffineTransformMakeScale(0.92,0.92),CGAffineTransformMakeTranslation(0,-8)); if(gEntry.superview)[gEntry.superview bringSubviewToFront:gEntry]; }
    BHLog(@"[BHTarget] v126 entry anim %@ src=%@ coord=%d interactive=%d entry=%d reduceMotion=%d",show?@"fade-in":@"fade-out",src?:@"-",coord?1:0,(coord&&coord.isInteractive)?1:0,entryOn?1:0,UIAccessibilityIsReduceMotionEnabled()?1:0);
    void (^anim)(void)=^{ if(entryOn){ gEntry.alpha=show?1:0; gEntry.transform=show?CGAffineTransformIdentity:CGAffineTransformConcat(CGAffineTransformMakeScale(0.92,0.92),CGAffineTransformMakeTranslation(0,-8)); } };
    void (^done)(BOOL)=^(BOOL cancelled){
        gTopAnim=NO;
        if(entryOn){
            if(cancelled){ if(show){ gEntry.hidden=YES; gEntry.alpha=0; } else { gEntry.hidden=NO; gEntry.alpha=1; gEntry.transform=CGAffineTransformIdentity; } }
            else if(show){ gEntry.hidden=NO; gEntry.alpha=1; gEntry.transform=CGAffineTransformIdentity; }
            else { gEntry.hidden=YES; gEntry.alpha=0; }
        }
        BHLog(@"[BHTarget] v126 entry anim done show=%d cancelled=%d",show?1:0,cancelled?1:0);
        if(show&&!cancelled) BHTargetRefreshEntry(); // settle frame/z-order
    };
    BOOL ok=NO;
    if(coord) ok=[coord animateAlongsideTransition:^(id<UIViewControllerTransitionCoordinatorContext> ctx){ anim(); }
                                        completion:^(id<UIViewControllerTransitionCoordinatorContext> ctx){ done(ctx.isCancelled); }];
    if(!ok){ [UIView animateWithDuration:0.35 delay:0 options:UIViewAnimationOptionCurveEaseInOut|UIViewAnimationOptionAllowUserInteraction animations:anim completion:^(BOOL f){ done(NO); }]; }
}
static void TGFirstScreen(NSString *src){
    if(!TGIsNearby(TGTopVC())&&!TGNearbyVC()){ TGHideTop(src); return; }
    BHTargetRefreshEntry(); BHVLocBarEnsureVisible(src);
}
static void TGFirstScreenVC(id vc,NSString *src){
    // v63: cold start keyWindow/rootVC may still be nil at load/willAppear (log topVC=-);
    // nearby VC's own view.window is authoritative, show synchronously in that window.
    UIWindow *kw=((UIViewController*)vc).view.window?:TGWindow();
    BHLog(@"[BHTarget] v64 top show src=%@ cls=%@ window=%d",src,NSStringFromClass([vc class]),kw?1:0);
    TGRefreshEntryIn(kw,(UIViewController*)vc,YES);
    BHVLocBarShowInWindow(kw,src);
}
static void TGAutoRefreshOnce(id vc){
    if(gAutoRefreshed||gBuilderAligned) return;
    if(!BHSwitchEnabled(BHKeyVirtualLocation)||!BHVLocHasTarget()) return;
    gAutoRefreshed=YES;
    @try{
        UITableView *tv=TGFindTable(((UIViewController*)vc).view,0);
        id hdr=tv?[tv valueForKey:@"mj_header"]:nil;
        if(hdr&&[hdr respondsToSelector:NSSelectorFromString(@"beginRefreshing")]){
            BHLog(@"[BHTarget] v50 auto-refresh once reason=builder-not-aligned table=%d header=%@",tv?1:0,NSStringFromClass([hdr class]));
            ((void(*)(id,SEL))objc_msgSend)(hdr,NSSelectorFromString(@"beginRefreshing"));
        } else BHLog(@"[BHTarget] v50 auto-refresh skipped table=%d header=%@",tv?1:0,hdr?NSStringFromClass([hdr class]):@"-");
    }@catch(NSException*e){ BHLog(@"[BHTarget] v50 auto-refresh exception=%@",e.reason); }
}
static void TGNearAppear(id self,SEL _cmd,BOOL animated){ gHitNear++; if(origNearAppear)((void(*)(id,SEL,BOOL))origNearAppear)(self,_cmd,animated); BHLog(@"[BHTarget] v50 nav appear cls=%@ topVC=%@",NSStringFromClass([self class]),TGTopVC()?NSStringFromClass([TGTopVC() class]):@"-"); TGFirstScreenVC(self,@"appear"); TGAutoRefreshOnce(self); Class sw=objc_getClass("BHRemoveSweep"); SEL ss=NSSelectorFromString(@"sweepNow"); if(sw&&[sw respondsToSelector:ss]) ((void(*)(id,SEL))objc_msgSend)(sw,ss); }
static IMP origNearLoad=NULL,origNearWill=NULL,origNearLayout=NULL;
static void TGNearLoad(id self,SEL _cmd){ if(origNearLoad)((void(*)(id,SEL))origNearLoad)(self,_cmd); BHLog(@"[BHTarget] v50 nav load cls=%@",NSStringFromClass([self class])); TGFirstScreenVC(self,@"load"); }
static void TGNearWill(id self,SEL _cmd,BOOL a){ if(origNearWill)((void(*)(id,SEL,BOOL))origNearWill)(self,_cmd,a); BHLog(@"[BHTarget] v50 nav willAppear cls=%@",NSStringFromClass([self class])); if(a){ TGAnimateTop((UIViewController*)self,YES,@"willAppear-pop"); return; } TGFirstScreenVC(self,@"willAppear"); }
static void TGNearLayout(id self,SEL _cmd){ if(origNearLayout)((void(*)(id,SEL))origNearLayout)(self,_cmd); TGFirstScreen(@"layout"); }
// generic page appear log (mine/chat/home/visitor): log only, no UI action
static NSMutableDictionary *gOrigAppear=nil;
static void TGPageAppear(id self,SEL _cmd,BOOL a){ NSString *cn=NSStringFromClass([self class]); BHLog(@"[BHTarget] v50 nav appear cls=%@",cn); IMP o=gOrigAppear[cn]?[gOrigAppear[cn] pointerValue]:NULL; if(o)((void(*)(id,SEL,BOOL))o)(self,_cmd,a); if(!TGIsNearby(self)&&!gTopAnim) TGHideTop(@"pageAppear"); }
static IMP origNearWillDis=NULL, origNearDidDis=NULL;
static void TGNearWillDis(id self,SEL _cmd,BOOL a){ if(TGIsNearby(self)){ BHLog(@"[BHTarget] v50 nav willDisappear cls=%@ animated=%d",NSStringFromClass([self class]),a?1:0); if(a) TGAnimateTop((UIViewController*)self,NO,@"willDisappear-push"); else TGHideTop(@"willDisappear"); } if(origNearWillDis)((void(*)(id,SEL,BOOL))origNearWillDis)(self,_cmd,a); }
static void TGNearDidDis(id self,SEL _cmd,BOOL a){ if(!gTopAnim) TGHideTop(@"didDisappear"); if(origNearDidDis)((void(*)(id,SEL,BOOL))origNearDidDis)(self,_cmd,a); }
static NSMutableDictionary *gOrigWillAppear=nil;
static void TGPageWillAppear(id self,SEL _cmd,BOOL a){ NSString *cn=NSStringFromClass([self class]); if(!TGIsNearby(self)){ BHLog(@"[BHTarget] v50 nav willAppear cls=%@",cn); if(!a&&!gTopAnim) TGHideTop(@"pageWillAppear"); } IMP o=gOrigWillAppear[cn]?[gOrigWillAppear[cn] pointerValue]:NULL; if(o)((void(*)(id,SEL,BOOL))o)(self,_cmd,a); }
static Method TGOwnMethod(Class c,SEL sel){ unsigned n=0; Method *ms=class_copyMethodList(c,&n); Method found=NULL; for(unsigned i=0;i<n;i++){ if(method_getName(ms[i])==sel){ found=ms[i]; break; } } if(ms) free(ms); return found; }
static void TGSetList(id self,SEL _cmd,id arr){ if([arr isKindOfClass:[NSArray class]]){ gListArray=[arr copy]; gHitSetList++; BHLog(@"[BHTarget] v48 capture listArray hit=%ld count=%lu",(long)gHitSetList,(unsigned long)gListArray.count); if(gListArray.count&&gState==1) TGStep(); } if(origSetList)((void(*)(id,SEL,id))origSetList)(self,_cmd,arr); @try{ id la=[self valueForKey:@"listArray"]; id ga=[self valueForKey:@"gridArray"]; NSInteger n1=[la respondsToSelector:@selector(count)]?[la count]:-1; NSInteger n2=[ga respondsToSelector:@selector(count)]?[ga count]:-1; BHLog(@"[BHTarget] v48 adapter list=%ld grid=%ld equal=%d",(long)n1,(long)n2,n1==n2?1:0);}@catch(NSException*e){} }
static void TGFeed(id self,SEL _cmd,id url,id params,id info,id sender,id cb){ static int once=0; if(once<3){ once++; NSArray *keys=[params isKindOfClass:[NSDictionary class]]?[(NSDictionary*)params allKeys]:@[]; gHitFeed++; BHLog(@"[BHTarget] v48 template feed hit=%ld paramKeys=%@",(long)gHitFeed,[keys componentsJoinedByString:@","]); gTplCaptured=YES; } if(origFeed)((void(*)(id,SEL,id,id,id,id,id))origFeed)(self,_cmd,url,params,info,sender,cb); }
static void TGParseUsers(id resp){ if(!resp)return; id arr=nil; if([resp isKindOfClass:[NSArray class]]) arr=resp; else if([resp isKindOfClass:[NSDictionary class]]){ for(NSString *k in @[@"data",@"list",@"users",@"result",@"items"]){ id v=((NSDictionary*)resp)[k]; if([v isKindOfClass:[NSArray class]]){arr=v;break;} if([v isKindOfClass:[NSDictionary class]]){ id vv=((NSDictionary*)v)[@"list"]; if([vv isKindOfClass:[NSArray class]]){arr=vv;break;} } } }
    if([arr isKindOfClass:[NSArray class]]){ gListArray=[arr copy]; BHLog(@"[BHTarget] v48 capture request response list=%lu",(unsigned long)gListArray.count); if(gListArray.count&&gState==1) TGStep(); }
    else BHLog(@"[BHTarget] v48 capture request response unparsed cls=%@",NSStringFromClass([resp class]));
}
static IMP origListReq=NULL;
static void TGListReq(id self,SEL _cmd,id sort,long long off,unsigned long long batch,id excl,int scroll,id src,id cond,id ok,id bad){
    gHitList++; if(gHitList==1||gHitList%5==0) BHLog(@"[BHTarget] v48 request chain hit=%ld sort=%@ offset=%lld batch=%llu scroll=%d condCls=%@",(long)gHitList,sort,off,batch,scroll,cond?NSStringFromClass([cond class]):@"-");
    gTplSort=sort; gTplSource=src; gTplCondition=cond; gTplExclude=excl; gTplCaptured=YES;
    id okb=[^(id r){ dispatch_async(dispatch_get_main_queue(),^{ TGParseUsers(r); }); if(ok)((void(^)(id))ok)(r); } copy];
    if(origListReq)((void(*)(id,SEL,id,long long,unsigned long long,id,int,id,id,id,id))origListReq)(self,_cmd,sort,off,batch,excl,scroll,src,cond,okb,bad);
}
static IMP origListLong=NULL;
static void TGListLong(id self,SEL _cmd,id sort,unsigned long long style,long long off,unsigned long long batch,id excl,int scroll,id src,id cond,id lat,id lon,id reqid,id ok,id bad){
    gHitLong++; if(gHitLong==1||gHitLong%5==0) BHLog(@"[BHTarget] v48 request long hit=%ld sort=%@ off=%lld condCls=%@",(long)gHitLong,sort,off,cond?NSStringFromClass([cond class]):@"-");
    gTplSort=sort; gTplSource=src; gTplCondition=cond; gTplExclude=excl; gTplCaptured=YES;
    id okb=[^(id r){ dispatch_async(dispatch_get_main_queue(),^{ TGParseUsers(r); }); if(ok)((void(^)(id))ok)(r); } copy];
    if(origListLong)((void(*)(id,SEL,id,unsigned long long,long long,unsigned long long,id,int,id,id,id,id,id,id,id))origListLong)(self,_cmd,sort,style,off,batch,excl,scroll,src,cond,lat,lon,reqid,okb,bad);
}
static void TGDumpAdapter(id ad){ if(![NSStringFromClass([ad class]) containsString:@"BDNearbyDataAdapter"]) return; @try{ id la=[ad valueForKey:@"listArray"]; id ga=[ad valueForKey:@"gridArray"]; NSInteger n1=[la respondsToSelector:@selector(count)]?[la count]:-1; NSInteger n2=[ga respondsToSelector:@selector(count)]?[ga count]:-1; BHLog(@"[BHTarget] v48 adapter list=%ld grid=%ld equal=%d",(long)n1,(long)n2,(n1==n2)?1:0);}@catch(NSException*e){ BHLog(@"[BHTarget] v48 adapter count exception=%@",e.reason); } }
static BOOL TGValidObj(id o){ uintptr_t p=(uintptr_t)o; return p>0x10000 && (p%8)==0; }
static IMP origSetUser=NULL, origInsertUser=NULL;
static void TGSetUser(id self,SEL _cmd,id user){
    TGDumpAdapter(self);
    if(!TGValidObj(user)){ static NSInteger sBad=0; if(++sBad<=5) BHLog(@"[BHTarget] v48 setUser skip invalid ptr=%d",(int)(uintptr_t)user); if(origSetUser)((void(*)(id,SEL,id))origSetUser)(self,_cmd,user); return; }
    gHitSetUser++; if(gHitSetUser==1||gHitSetUser%10==0) BHLog(@"[BHTarget] v48 setUser hit=%ld modelCls=%@",(long)gHitSetUser,NSStringFromClass([user class]));
    TGAddUser(user);
    if(origSetUser)((void(*)(id,SEL,id))origSetUser)(self,_cmd,user);
}
static void TGInsertUser(id self,SEL _cmd,id model,id sortType,BOOL hasMore){
    gAdapter=self; TGDumpAdapter(self); TGMergeAdapter();
    if(!TGValidObj(model)){ static NSInteger sBad2=0; if(++sBad2<=5) BHLog(@"[BHTarget] v48 insertUser skip invalid ptr=%d",(int)(uintptr_t)model); if(origInsertUser)((void(*)(id,SEL,id,id,BOOL))origInsertUser)(self,_cmd,model,sortType,hasMore); return; }
    BHLog(@"[BHTarget] v48 insertUser modelCls=%@ keyCount=%ld",NSStringFromClass([model class]),(long)([model isKindOfClass:[NSDictionary class]]?[(NSDictionary*)model count]:0));
    if(origInsertUser)((void(*)(id,SEL,id,id,BOOL))origInsertUser)(self,_cmd,model,sortType,hasMore);
}
static IMP origParamBuilder=NULL;
static id TGParamBuilder(id self,SEL _cmd,id sort,long long off,unsigned long long batch,id excl,int scroll,id src,id cond,BOOL special,id lat,id lon,id reqid){
    double tla=0,tln=0; BHVLocHasTarget()?BHVLocGetTarget(&tla,&tln):(void)0;
    double rla=[lat respondsToSelector:@selector(doubleValue)]?[lat doubleValue]:-999;
    double rln=[lon respondsToSelector:@selector(doubleValue)]?[lon doubleValue]:-999;
    BOOL match=(fabs(rla-tla)<0.01&&fabs(rln-tln)<0.01);
    BHLog(@"[BHTarget] v51 locate builder offset=%lld latMatch=%d lngMatch=%d hasTarget=%d latCls=%@ lonCls=%@",off,(fabs(rla-tla)<0.01)?1:0,(fabs(rln-tln)<0.01)?1:0,BHVLocHasTarget()?1:0,lat?NSStringFromClass([lat class]):@"nil",lon?NSStringFromClass([lon class]):@"nil");
    // EXP51: EXP50 replaced lat/lon with NSNumber even when already aligned;
    // host builder sends -isValid to the original (string-typed) value and
    // crashed on refresh (-[__NSCFNumber isValid]). Only rewrite on mismatch
    // and preserve the original type; unknown/nil types pass through untouched
    // (prime host cache already carries the virtual coordinate).
    if(BHSwitchEnabled(BHKeyVirtualLocation)&&BHVLocHasTarget()){
        if(match){ gBuilderAligned=YES; }
        else{
            id nlat=lat, nlon=lon; BOOL okLat=NO, okLon=NO;
            if([lat isKindOfClass:[NSString class]]){ nlat=[NSString stringWithFormat:@"%.6f",tla]; okLat=YES; }
            else if([lat isKindOfClass:[NSNumber class]]){ nlat=@(tla); okLat=YES; }
            if([lon isKindOfClass:[NSString class]]){ nlon=[NSString stringWithFormat:@"%.6f",tln]; okLon=YES; }
            else if([lon isKindOfClass:[NSNumber class]]){ nlon=@(tln); okLon=YES; }
            if(okLat&&okLon){ lat=nlat; lon=nlon; gBuilderAligned=YES; BHLog(@"[BHTarget] v51 builder forced virtual lat/lon offset=%lld type-preserved=1",off); }
            else BHLog(@"[BHTarget] v51 builder skip-force unknown lat/lon type offset=%lld okLat=%d okLon=%d",off,okLat?1:0,okLon?1:0);
        }
    } else if(match) gBuilderAligned=YES;
    id r=origParamBuilder?((id(*)(id,SEL,id,long long,unsigned long long,id,int,id,id,BOOL,id,id,id))origParamBuilder)(self,_cmd,sort,off,batch,excl,scroll,src,cond,special,lat,lon,reqid):nil;
    if([r isKindOfClass:[NSDictionary class]]&&TGB(@"BHFindHookLocate",YES)){ NSDictionary *d=r; BOOL latk=NO,lonk=NO; for(NSString *k in d){ if([k.lowercaseString containsString:@"lat"]) latk=YES; if([k.lowercaseString containsString:@"lon"]) lonk=YES; } BHLog(@"[BHTarget] v48 locate params latKey=%d lngKey=%d keys=%lu",latk?1:0,lonk?1:0,(unsigned long)d.count); }
    return r;
}
static IMP origPop=NULL,origDismiss=NULL,origTabSel=NULL;
static void TGPopProbe(id self,SEL _cmd,BOOL a){ gHitPop++; NSString *before=@""; if([self isKindOfClass:[UINavigationController class]]){ UIViewController *t=((UINavigationController*)self).topViewController; if(t) before=NSStringFromClass([t class]); } NSString *st=[[NSThread callStackSymbols] description]; NSInteger our=0; NSString *ourFirst=@""; for(NSString *ln in [st componentsSeparatedByString:@"\n"]) if([ln rangeOfString:@"BluedHush"].location!=NSNotFound){ our++; if(!ourFirst.length) ourFirst=ln; } BHLog(@"[BHTarget] v48 nav pop hit=%ld ourFrames=%ld topBefore=%@",(long)gHitPop,(long)our,before); if(origPop)((void(*)(id,SEL,BOOL))origPop)(self,_cmd,a); }
static void TGDismissProbe(id self,SEL _cmd,BOOL a,id c){ gHitDismiss++; if(gHitDismiss==1||gHitDismiss%5==0) BHLog(@"[BHTarget] v48 nav dismiss hit=%ld",(long)gHitDismiss); if(origDismiss)((void(*)(id,SEL,BOOL,id))origDismiss)(self,_cmd,a,c); dispatch_async(dispatch_get_main_queue(),^{ BHTargetRefreshEntry(); BHVLocBarEnsureVisible(@"dismiss"); BHLog(@"[BHTarget] v56 top restore src=dismiss"); }); }
__attribute__((unused)) static void TGTabSelProbe(id self,SEL _cmd,id v){ gHitTabSel++; NSString *before=@""; if([self isKindOfClass:[UITabBarController class]]){ UIViewController *s=((UITabBarController*)self).selectedViewController; if(s) before=NSStringFromClass([s class]); } BHLog(@"[BHTarget] v48 nav tabselect hit=%ld idx=%@ topBefore=%@",(long)gHitTabSel,[v description],before); if(origTabSel)((void(*)(id,SEL,id))origTabSel)(self,_cmd,v); }
static void TGProbe(const char *c,const char *s,BOOL cls){ Class k=objc_getClass(c); SEL x=NSSelectorFromString([NSString stringWithUTF8String:s]); Method m=k?(cls?class_getClassMethod(k,x):class_getInstanceMethod(k,x)):NULL; BHLog(@"[BHTarget] v48 probe %s.%s class=%d exists=%d enc=%s",c,s,cls?1:0,m?1:0,m?method_getTypeEncoding(m):"-"); }
static void TGExceptionHandler(NSException *e){ @try{ BHLog(@"[BHTarget] v49 crash exception name=%@ reason=%@",e.name,e.reason); NSArray *st=[NSThread callStackSymbols]; for(NSUInteger i=0;i<st.count&&i<24;i++) BHLog(@"[BHTarget] v49 crash frame %@",st[i]); }@catch(NSException *x){} }
#import <execinfo.h>
#include <fcntl.h>
#include <unistd.h>
static char gTGLogPath[1024]={0};
static void TGSignalHandler(int sig){ int fd=gTGLogPath[0]?open(gTGLogPath,O_WRONLY|O_CREAT|O_APPEND,0644):-1; if(fd>=0){ char b[64]; int n=snprintf(b,sizeof b,"[BHTarget] v49 crash signal=%d\n",sig); write(fd,b,n); void *bt[32]; int c=backtrace(bt,32); backtrace_symbols_fd(bt,c,fd); fsync(fd); close(fd);} signal(sig,SIG_DFL); raise(sig); }
NSDictionary *BHTargetProbeTemplate(void){
    NSMutableDictionary *d=[NSMutableDictionary dictionary];
    if(gTplSort) d[@"sort"]=gTplSort;
    if(gTplSource) d[@"source"]=gTplSource;
    if(gTplCondition) d[@"condition"]=gTplCondition;
    if(gTplExclude) d[@"exclude"]=gTplExclude;
    d[@"captured"]=@(gTplCaptured);
    return d;
}

static IMP origSetHeader=NULL, origSetAllHeaders=NULL;
static void TGSetHeader(id self,SEL _cmd,NSString *v,NSString *field){
    @try{
        if([field isKindOfClass:[NSString class]] && [v isKindOfClass:[NSString class]]){
            if(![gHTTPHeaders isKindOfClass:[NSMutableDictionary class]]) gHTTPHeaders=[gHTTPHeaders mutableCopy] ?: [NSMutableDictionary dictionary];
            [(NSMutableDictionary*)gHTTPHeaders setObject:v forKey:field];
            if([field isEqualToString:@"Authorization"]||[field isEqualToString:@"__uid"]){ static int hn174=0; if(hn174++<3) BHLog(@"[BHTarget] v103 header %@ len=%lu",field,(unsigned long)v.length); } // EXP174 throttle header log flood (104 lines/4s in crash log)
        }
    }@catch(NSException *e){}
    if(origSetHeader) ((void(*)(id,SEL,NSString*,NSString*))origSetHeader)(self,_cmd,v,field);
}
static void TGSetAllHeaders(id self,SEL _cmd,NSDictionary *h){
    @try{ if([h isKindOfClass:[NSDictionary class]] && h.count){ gHTTPHeaders=[h mutableCopy]; BHLog(@"[BHTarget] v103 headers all n=%lu",(unsigned long)h.count);} }@catch(NSException *e){}
    if(origSetAllHeaders) ((void(*)(id,SEL,NSDictionary*))origSetAllHeaders)(self,_cmd,h);
}
static IMP origDataTask=NULL;
static id TGDataTask(id self,SEL _cmd,NSURLRequest *req,id handler){
    @try {
        NSString *u=req.URL.absoluteString ?: @"";
        if ([u containsString:@"irisgw.cn"] && [u containsString:@"/users"]) {
            NSDictionary *h=req.allHTTPHeaderFields;
            if (h.count>0) gHTTPHeaders=h;
            static NSInteger sHdr=0; if(++sHdr<=3) BHLog(@"[BHTarget] v97 capture headers n=%lu url=%@",(unsigned long)h.count,u.length>80?[u substringToIndex:80]:u);
        }
    } @catch(NSException *e){}
    if(origDataTask) return ((id(*)(id,SEL,NSURLRequest*,id))origDataTask)(self,_cmd,req,handler);
    return nil;
}
NSDictionary *BHCapturedHTTPHeaders(void){ return gHTTPHeaders; }
NSString *BHCapturedHeader(NSString *name){
    if(!gHTTPHeaders) return nil;
    id v=gHTTPHeaders[name]; if([v isKindOfClass:[NSString class]]&&[v length]) return v;
    for(NSString *k in gHTTPHeaders){ if([k caseInsensitiveCompare:name]==NSOrderedSame){ id x=gHTTPHeaders[k]; if([x isKindOfClass:[NSString class]]&&[x length]) return x; } }
    return nil;
}
double BHFindTargetDistanceForUID(NSString *uidString){
    NSInteger target=[uidString integerValue];
    if(target<=0||!gUserDist) return -1;
    NSNumber *n=gUserDist[@(target)];
    return n?[n doubleValue]:-1;
}
BOOL BHFindTargetHasUser(NSString *uidString){
    NSInteger target=[uidString integerValue];
    if(target<=0||!gUsers) return NO;
    for(id u in gUsers){ if(TGInt(u,@[@"target_uid",@"uid",@"user_id"],0)==target) return YES; }
    return NO;
}

void BHTargetInstall(void){
    if(!origSetHeader){ Class rc=objc_getClass("NSMutableURLRequest"); SEL s1=NSSelectorFromString(@"setValue:forHTTPHeaderField:"); Method m1=rc?class_getInstanceMethod(rc,s1):NULL; if(m1){ origSetHeader=(IMP)method_setImplementation(m1,(IMP)TGSetHeader); BHLog(@"[BHTarget] v103 hook setHeader ok=1"); } SEL s2=NSSelectorFromString(@"setAllHTTPHeaderFields:"); Method m2=rc?class_getInstanceMethod(rc,s2):NULL; if(m2){ origSetAllHeaders=(IMP)method_setImplementation(m2,(IMP)TGSetAllHeaders); BHLog(@"[BHTarget] v103 hook setAllHeaders ok=1"); } }
    if(!origDataTask){ Class sc=objc_getClass("NSURLSession"); SEL ds=NSSelectorFromString(@"dataTaskWithRequest:completionHandler:"); Method dm=sc?class_getInstanceMethod(sc,ds):NULL; if(dm){ origDataTask=(IMP)method_setImplementation(dm,(IMP)TGDataTask); BHLog(@"[BHTarget] v97 hook dataTask ok=1"); } }
    if(gInstalled)return; gInstalled=YES; NSSetUncaughtExceptionHandler(&TGExceptionHandler); signal(SIGSEGV,TGSignalHandler); signal(SIGABRT,TGSignalHandler); signal(SIGBUS,TGSignalHandler); BHLog(@"[BHTarget] v52 install build=076ALBUMCITY77");
    [[NSUserDefaults standardUserDefaults] registerDefaults:@{kLimit:@100000,kInterval:@1500,kSkipVal:@24,kSkipUnit:@1,kSkipManual:@NO,kSilent:@YES,kOnlineVal:@30,kOnlineUnit:@0,kLikeOn:@YES,kLikeVal:@1,kLikeUnit:@1,kSkipList:@[],kVisitedAuto:@{},kVisitedManual:@{},kLikeTimes:@{},kSkipVisitedOn:@YES,kSkipShadowOn:@NO,kOnlineOn:@NO}];
    TGProbe("BDNearbyBViewController","viewDidAppear:",NO); TGProbe("BDNearbyDataAdapter","setListArray:",NO); TGProbe("URPNearbyFeedService","handleUrl:params:otherInfo:sender:callback:",NO); TGProbe("UserHTTPRequest","getUserInformationWithUID:success:failure:",NO); TGProbe("UserHTTPRequest","ng_getUserDataWithSortType:offset:batchSize:excludeId:scrollType:source:condition:success:failure:",NO); TGProbe("UserHTTPRequest","ng_getUserDataWithSortType:style:offset:batchSize:excludeId:scrollType:source:condition:selectedLat:selectedLon:req_id:success:failure:",NO); TGProbe("UserHTTPRequest","ng_getUserParametersBySorttype:offset:batchSize:excludeId:scrollType:source:condition:special:selectedLat:selectedLon:req_id:",YES); TGProbe("BDNearbyListTableViewCell","setUser:",NO); TGProbe("BDNearbyDataAdapter","insertNewUerListWithModel:sortType:hasMore:",NO);
    TGProbe("BDDynamicHttpRequest","markLikedForDynamicWithID:type:isFromCircle:img_id:success:failure:",NO);
    TGProbe("BDDynamicCell","zanPressed:isDouble:",NO); TGProbe("BDHomePageBlockController","onBlock:",NO);
    Class uc=objc_getClass("UserHTTPRequest"); SEL us=NSSelectorFromString(@"ng_getUserDataWithSortType:offset:batchSize:excludeId:scrollType:source:condition:success:failure:"); Method um=TGB(@"BHFindHookList",NO)?(uc?class_getInstanceMethod(uc,us):NULL):NULL; if(um){origListReq=(void*)method_setImplementation(um,(IMP)TGListReq); BHLog(@"[BHTarget] v48 hook list request instance ok=1");} SEL us2=NSSelectorFromString(@"ng_getUserDataWithSortType:style:offset:batchSize:excludeId:scrollType:source:condition:selectedLat:selectedLon:req_id:success:failure:"); Method um2=TGB(@"BHFindHookList",NO)?(uc?class_getInstanceMethod(uc,us2):NULL):NULL; if(um2){origListLong=(void*)method_setImplementation(um2,(IMP)TGListLong); BHLog(@"[BHTarget] v48 hook list request long ok=1");}
    Class nc=objc_getClass("BDNearbyBViewController"); Method nm=nc?class_getInstanceMethod(nc,NSSelectorFromString(@"viewDidAppear:")):NULL; if(nm){origNearAppear=(void*)method_setImplementation(nm,(IMP)TGNearAppear); BHLog(@"[BHTarget] v50 hook nearby appear ok=1");}
    { struct{const char *sel; IMP imp; IMP *orig;} lh[]={{"viewDidLoad",(IMP)TGNearLoad,&origNearLoad},{"viewWillAppear:",(IMP)TGNearWill,&origNearWill},{"viewDidLayoutSubviews",(IMP)TGNearLayout,&origNearLayout}};
      for(int i=0;i<3;i++){ Method m=nc?class_getInstanceMethod(nc,NSSelectorFromString([NSString stringWithUTF8String:lh[i].sel])):NULL; BHLog(@"[BHTarget] v50 probe nearby %s exists=%d enc=%s",lh[i].sel,m?1:0,m?method_getTypeEncoding(m):"-"); if(m){ *lh[i].orig=(IMP)method_setImplementation(m,lh[i].imp); } } }
    { struct{const char *sel; IMP imp; IMP *orig;} dh[]={{"viewWillDisappear:",(IMP)TGNearWillDis,&origNearWillDis},{"viewDidDisappear:",(IMP)TGNearDidDis,&origNearDidDis}};
      for(int i=0;i<2;i++){ Method m=nc?TGOwnMethod(nc,NSSelectorFromString([NSString stringWithUTF8String:dh[i].sel])):NULL; BHLog(@"[BHTarget] v50 probe nearby %s own=%d enc=%s",dh[i].sel,m?1:0,m?method_getTypeEncoding(m):"-"); if(m){ *dh[i].orig=(IMP)method_setImplementation(m,dh[i].imp); } }
      // Nearby may not override disappear; then hook UIViewController disappear gated by class check in handler path via TGPageWillAppear classes below.
      if(!origNearWillDis){ Class vc=objc_getClass("UIViewController"); Method m=vc?TGOwnMethod(vc,@selector(viewWillDisappear:)):NULL; if(m){ origNearWillDis=(IMP)method_setImplementation(m,(IMP)TGNearWillDis); BHLog(@"[BHTarget] v50 hook UIViewController willDisappear fallback=1"); } }
    }
    { gOrigWillAppear=[NSMutableDictionary dictionary];
      for(NSString *cn in @[@"BDMineViewController",@"BDMineViewController2",@"BDMineViewController3",@"BDSessionPageController",@"BDSessionListViewController",@"BDHomeViewController",@"BDRecentlyVisitorViewController",@"BDVisitorViewController"]){
        Class c=objc_getClass([cn UTF8String]); Method m=c?TGOwnMethod(c,@selector(viewWillAppear:)):NULL;
        BHLog(@"[BHTarget] v50 probe page %@ viewWillAppear: own=%d enc=%s",cn,m?1:0,m?method_getTypeEncoding(m):"-");
        if(c&&m&&!gOrigWillAppear[cn]){ IMP o=method_setImplementation(m,(IMP)TGPageWillAppear); gOrigWillAppear[cn]=[NSValue valueWithPointer:(void*)o]; }
      } }
    { gOrigAppear=[NSMutableDictionary dictionary];
      for(NSString *cn in @[@"BDMineViewController",@"BDSessionListViewController",@"BDHomeViewController",@"BDRecentlyVisitorViewController",@"BDVisitorViewController"]){
        Class c=objc_getClass([cn UTF8String]); Method m=c?class_getInstanceMethod(c,NSSelectorFromString(@"viewDidAppear:")):NULL;
        BHLog(@"[BHTarget] v50 probe page %@ viewDidAppear: exists=%d enc=%s",cn,m?1:0,m?method_getTypeEncoding(m):"-");
        if(c&&m&&!gOrigAppear[cn]){ IMP o=method_setImplementation(m,(IMP)TGPageAppear); gOrigAppear[cn]=[NSValue valueWithPointer:(void*)o]; }
      } }
    { NSArray *docs=NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,NSUserDomainMask,YES); NSString *lp=[docs.firstObject stringByAppendingPathComponent:@"BHOverlay.log"]; strncpy(gTGLogPath,[lp UTF8String],sizeof(gTGLogPath)-1); }
    Class ad=objc_getClass("BDNearbyDataAdapter"); Method am=TGB(@"BHFindHookSetList",NO)?(ad?class_getInstanceMethod(ad,NSSelectorFromString(@"setListArray:")):NULL):NULL; if(am){origSetList=(void*)method_setImplementation(am,(IMP)TGSetList); BHLog(@"[BHTarget] v48 hook listArray ok=1");}
    Class fs=objc_getClass("URPNearbyFeedService"); Method fm=TGB(@"BHFindHookFeed",NO)?(fs?class_getInstanceMethod(fs,NSSelectorFromString(@"handleUrl:params:otherInfo:sender:callback:")):NULL):NULL; if(fm){origFeed=(void*)method_setImplementation(fm,(IMP)TGFeed); BHLog(@"[BHTarget] v48 hook feed template ok=1");}
    Class lc=objc_getClass("BDNearbyListTableViewCell"); Method lm=lc?class_getInstanceMethod(lc,NSSelectorFromString(@"setUser:")):NULL; if(lm&&TGB(@"BHFindHookSetUser",YES)){origSetUser=(void*)method_setImplementation(lm,(IMP)TGSetUser); BHLog(@"[BHTarget] v48 hook setUser ok=1");}
    Class da=objc_getClass("BDNearbyDataAdapter"); Method im=da?class_getInstanceMethod(da,NSSelectorFromString(@"insertNewUerListWithModel:sortType:hasMore:")):NULL; if(im&&TGB(@"BHFindHookInsert",YES)){origInsertUser=(void*)method_setImplementation(im,(IMP)TGInsertUser); BHLog(@"[BHTarget] v48 hook insertUser ok=1");}
    if(TGB(@"BHFindHookNav",YES)){ Class nc2=objc_getClass("UINavigationController"); Method pm2=nc2?class_getInstanceMethod(nc2,NSSelectorFromString(@"popViewControllerAnimated:")):NULL; if(pm2){origPop=(void*)method_setImplementation(pm2,(IMP)TGPopProbe); BHLog(@"[BHTarget] v48 hook nav pop ok=1");} Class vc3=objc_getClass("UIViewController"); Method dm=vc3?class_getInstanceMethod(vc3,NSSelectorFromString(@"dismissViewControllerAnimated:completion:")):NULL; if(dm){origDismiss=(void*)method_setImplementation(dm,(IMP)TGDismissProbe); BHLog(@"[BHTarget] v48 hook nav dismiss ok=1");} /* 076ALBUMCITY49：tabselect 三轮 0 命中，删盲探针 */ }
    Class pc=objc_getClass("UserHTTPRequest"); SEL ps=NSSelectorFromString(@"ng_getUserParametersBySorttype:offset:batchSize:excludeId:scrollType:source:condition:special:selectedLat:selectedLon:req_id:"); Method pm=pc?class_getClassMethod(pc,ps):NULL; if(pm&&TGB(@"BHFindHookLocate",YES)){origParamBuilder=(void*)method_setImplementation(pm,(IMP)TGParamBuilder); BHLog(@"[BHTarget] v48 hook paramBuilder ok=1");}
    BHLog(@"[BHTarget] v60 like probe hook removed manual-path untouched");
    Class bc=objc_getClass("BDHomePageBlockController"); SEL bs=NSSelectorFromString(@"onBlock:"); if(bc){Method m=class_getInstanceMethod(bc,bs); if(m){origBlock=(void*)method_setImplementation(m,(IMP)TGBlock); BHLog(@"[BHTarget] v48 hook block ok=1");}}
    gEntry=[[TGEntry alloc] initWithFrame:CGRectMake(0,0,96,32)]; UIWindow *kw=TGWindow(); if(kw){gHost=kw;[kw addSubview:gEntry];} gEntry.hidden=YES;
    // 076ALBUMCITY49：入口周期 timer 删除，改通知事件刷新
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n){ BHTargetRefreshEntry(); BHVLocBarEnsureVisible(@"active"); BHLog(@"[BHTarget] v64 top ensure src=active"); }];
    [[NSNotificationCenter defaultCenter] addObserverForName:UIWindowDidBecomeKeyNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n){ BHTargetRefreshEntry(); BHVLocBarEnsureVisible(@"window-key"); BHLog(@"[BHTarget] v64 top ensure src=window-key"); }];
    [[NSNotificationCenter defaultCenter] addObserverForName:UISceneDidActivateNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n){ BHTargetRefreshEntry(); BHVLocBarEnsureVisible(@"scene-active"); BHLog(@"[BHTarget] v64 top ensure src=scene-active"); }];
    BHVLocPrimeHost(); BHTargetRefreshEntry(); BHVLocBarEnsureVisible(@"install");
    dispatch_async(dispatch_get_main_queue(), ^{ BHTargetRefreshEntry(); BHVLocBarEnsureVisible(@"ctor-async"); BHLog(@"[BHTarget] v64 top ensure src=ctor-async"); }); BHLog(@"[BHTarget] v48 hooksw setUser=%d list=%d insert=%d setList=%d feed=%d nearby=%d like=%d block=%d actual=%d%d%d%d%d%d%d%d",TGB(@"BHFindHookSetUser",YES)?1:0,TGB(@"BHFindHookList",NO)?1:0,TGB(@"BHFindHookInsert",YES)?1:0,TGB(@"BHFindHookSetList",NO)?1:0,TGB(@"BHFindHookFeed",NO)?1:0,TGB(@"BHFindHookNearby",YES)?1:0,0,TGB(@"BHFindHookBlock",YES)?1:0,(origListReq?1:0),(origListLong?1:0),(origSetUser?1:0),(origInsertUser?1:0),(origSetList?1:0),(origFeed?1:0),0,(origBlock?1:0)); { NSArray *ks=@[BHKeyMsgRecall,BHKeyMsgLabel,BHKeyNoSplash,BHKeyNoNearbyAd,BHKeyNoDatingBanner,BHKeyNoCarousel,BHKeyNoNearbyListAd,BHKeyNoVisitorAd,BHKeyCleanTabbar,BHKeyLocalSVIP,BHKeyPrivilegeAll,BHKeyAlbumSave,BHKeyTouchTrail,BHKeyNoMineVip,BHKeyNoMineService,BHKeyNoCallModule,BHKeyNoSessionCallCard,BHKeyNoChatHeart,BHKeyNoOfficialAcct,BHKeyNoSameCityAd,BHKeyPrivacyAlbum,BHKeySaveNoWatermark,BHKeyScreenshotOff,BHKeyPhotoIndexFix,BHKeyPhotoSwipeFix,BHKeyHiQuality,BHKeyChatScreenshotOff,BHKeyLocalCache,BHKeyVirtualLocation,BHKeyFlexDebug,BHKeyFindTarget,BHKeyReadReceipt,BHKeySecretViewAll];
      for(NSString *k in ks) BHLog(@"[BHTarget] v50 switch %@=%d",k,BHSwitchEnabled(k)?1:0); }
    BHLog(@"[BHTarget] v48 install done");
}