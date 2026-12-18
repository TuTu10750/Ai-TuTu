//  BHTarget.m — 076ALBUMCITY68「痒了么？」寻找目标 + 自动点赞（探针版）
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
static void TGStep(void); static NSArray *gListArray=nil; static NSMutableArray *gUsers=nil; static NSInteger gHitSetUser=0; static id gTplSort=nil; static id gTplSource=nil; static id gTplCondition=nil; static id gTplExclude=nil; static BOOL gTplCaptured=NO;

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
static void TGRefreshEntryIn(UIWindow *kw,UIViewController *nv,BOOL forceShow){
    if(!gEntry)return; if(!kw)kw=TGWindow(); if(!kw)return;
    if(gEntry.superview!=kw){[gEntry removeFromSuperview]; gHost=kw; [kw addSubview:gEntry];}
    UIViewController *topVC=TGTopVC();
    BOOL show=BHSwitchEnabled(BHKeyFindTarget)&&(forceShow||TGIsNearby(topVC)||(nv&&TGIsNearby(nv)&&(!topVC||TGIsNearby(topVC))));
    CGRect sf=CGRectZero; UIView *sort=nv?TGFindSortBar(nv.view,0):nil;
    if(sort){ sf=[sort convertRect:sort.bounds toView:kw]; }
    CGFloat W=kw.bounds.size.width, top=44; if([kw respondsToSelector:@selector(safeAreaInsets)]) top=kw.safeAreaInsets.top+2;
    CGFloat x=W/2-48, y=top+56;
    if(sf.size.height>4){ x=MIN(MAX(W/2-48,sf.origin.x+8),W-104); y=sf.origin.y+sf.size.height/2-16; }
    gEntry.frame=CGRectMake(x,y,96,32); gEntry.hidden=!show; gEntry.alpha=show?1:0; if(show)[kw bringSubviewToFront:gEntry];
    static NSUInteger sLog=0; if(show&&sLog<8){sLog++; BHLog(@"[BHTarget] v64 entry show frame={%.0f,%.0f,96,32} sort={%.0f,%.0f,%.0f,%.0f} force=%d topVC=%@",x,y,sf.origin.x,sf.origin.y,sf.size.width,sf.size.height,forceShow?1:0,topVC?NSStringFromClass([topVC class]):@"-");}
    if(!show&&sLog<14){sLog++; BHLog(@"[BHTarget] v64 entry hide reason=not-nearby-or-off topVC=%@ nearbyVC=%d switch=%d",topVC?NSStringFromClass([topVC class]):@"-",nv?1:0,BHSwitchEnabled(BHKeyFindTarget)?1:0);}
}
void BHTargetRefreshEntry(void){ TGRefreshEntryIn(nil,TGNearbyVC(),NO); }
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
static void TGAddUser(id u){ if(!u)return; if(!gUsers) gUsers=[NSMutableArray array]; NSInteger uid=TGInt(u,@[@"target_uid",@"uid",@"user_id"],0); if(uid<=0)return; for(id x in gUsers) if(TGInt(x,@[@"target_uid",@"uid",@"user_id"],0)==uid) return; [gUsers addObject:u]; if(gWaitingCand&&gState==1&&!gMerging&&![gRunVisited containsObject:@(uid)]&&![gSessionVisited containsObject:@(uid)]){ gWaitingCand=NO; BHLog(@"[BHTarget] v58 candidate wake users=%lu",(unsigned long)gUsers.count); TGStep(); } }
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
@property(nonatomic,assign) BOOL on,isToggle; @property(nonatomic,copy) void(^onUnit)(void); @property(nonatomic,copy) void(^onToggle)(BOOL);
@end

// EXP67: 效果全跟虚拟定位面板一样——水面本体 BHVWaterView(heightfield+ripple rings) + sweepOnce 高光扫，
// 只留痒面板文字排版。点击 rings=3、开关/开始 rings=4（同虚拟面板 cardTapped/splashOnSwitch/confirm）。
static UIView *gTGWater=nil; static UIView *gKoiBox=nil;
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
- (instancetype)initWithFrame:(CGRect)f{ if(self=[super initWithFrame:f]){ self.layer.cornerRadius=15; self.layer.cornerCurve=kCACornerCurveContinuous; self.layer.borderWidth=1; self.clipsToBounds=YES;
    // EXP68 一行制小卡：圆点+标题+值/副文案+开/关牌同行，文字缩小
    _dot=[[UIView alloc] initWithFrame:CGRectMake(10,(f.size.height-8)/2,8,8)]; _dot.layer.cornerRadius=4; [self addSubview:_dot];
    _title=[[UILabel alloc] initWithFrame:CGRectMake(24,7,72,16)]; _title.font=[UIFont systemFontOfSize:11 weight:UIFontWeightMedium]; [self addSubview:_title];
    _sub=[[UILabel alloc] initWithFrame:CGRectMake(100,8,f.size.width-140,14)]; _sub.font=[UIFont systemFontOfSize:8.5]; [self addSubview:_sub];
    _field=[[UITextField alloc] initWithFrame:CGRectMake(100,6,64,18)]; _field.font=[UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium]; _field.borderStyle=UITextBorderStyleNone; _field.backgroundColor=[UIColor clearColor]; _field.keyboardType=UIKeyboardTypeNumberPad; _field.hidden=YES; [self addSubview:_field];
    _unit=[UIButton buttonWithType:UIButtonTypeSystem]; _unit.frame=CGRectMake(136,6,22,18); _unit.titleLabel.font=[UIFont systemFontOfSize:10 weight:UIFontWeightRegular]; _unit.hidden=YES; [_unit addTarget:self action:@selector(unitTap) forControlEvents:UIControlEventTouchUpInside]; [self addSubview:_unit];
    _pill=[[UILabel alloc] initWithFrame:CGRectMake(f.size.width-36,(f.size.height-18)/2,28,18)]; _pill.font=[UIFont systemFontOfSize:10 weight:UIFontWeightSemibold]; _pill.textAlignment=NSTextAlignmentCenter; _pill.layer.cornerRadius=9; _pill.clipsToBounds=YES; [self addSubview:_pill];
    [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tap:)]]; [self style]; } return self; }
- (void)style{ UIColor *b=[UIColor colorWithRed:.04 green:.24 blue:.6 alpha:1];
 if(self.on){self.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.66]; self.layer.borderColor=[[UIColor colorWithWhite:1 alpha:.9] CGColor]; self.layer.borderWidth=1;
  self.dot.backgroundColor=[UIColor colorWithRed:.1 green:.75 blue:.35 alpha:1]; self.dot.layer.borderWidth=0;
  self.pill.text=@"开"; self.pill.backgroundColor=b; self.pill.textColor=[UIColor whiteColor];
  self.title.textColor=b; self.sub.textColor=[b colorWithAlphaComponent:.65]; self.field.textColor=b; [self.unit setTitleColor:b forState:UIControlStateNormal];}
 else {self.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.14]; self.layer.borderColor=[[UIColor colorWithWhite:1 alpha:.45] CGColor]; self.layer.borderWidth=.7;
  self.dot.backgroundColor=[UIColor clearColor]; self.dot.layer.borderWidth=1.2; self.dot.layer.borderColor=[[UIColor colorWithWhite:.55 alpha:1] CGColor];
  self.pill.text=@"关"; self.pill.backgroundColor=[UIColor colorWithWhite:.55 alpha:.35]; self.pill.textColor=[UIColor colorWithWhite:.3 alpha:1];
  self.title.textColor=[UIColor colorWithWhite:.42 alpha:1]; self.sub.textColor=[UIColor colorWithWhite:.5 alpha:1]; self.field.textColor=[UIColor colorWithWhite:.42 alpha:1]; [self.unit setTitleColor:[UIColor colorWithWhite:.42 alpha:1] forState:UIControlStateNormal];}
 self.pill.hidden=!self.isToggle; }
- (void)tap:(UITapGestureRecognizer*)g{ CGPoint pt=[g locationInView:self]; UIView *panel=self.superview; CGPoint pp=[g locationInView:panel]; if(self.isToggle) TGSplashAt(panel,pp); else TGRippleAt(panel,pp);
 if((!self.field.hidden&&CGRectContainsPoint(CGRectInset(self.field.frame,-6,-6),pt))||(!self.unit.hidden&&CGRectContainsPoint(CGRectInset(self.unit.frame,-6,-6),pt))){ BHLog(@"[BHTarget] v65 card tap on field/unit ripple only, toggle ignored"); return; }
 if(self.isToggle){ self.on=!self.on; [self style]; if(self.onToggle)self.onToggle(self.on); TGKoiUpdate(); BHLog(@"[BHTarget] v68 card toggle on=%d koiSync=1",self.on?1:0); } }
- (void)unitTap{ if(self.onUnit)self.onUnit(); }
- (void)touchesBegan:(NSSet*)t withEvent:(UIEvent*)e{ [super touchesBegan:t withEvent:e]; [UIView animateWithDuration:0.08 animations:^{ self.transform=CGAffineTransformMakeScale(0.94,0.94); self.alpha=0.86; }]; BHLog(@"[BHTarget] v67 press down sameAsVLoc=1"); }
- (void)touchesEnded:(NSSet*)t withEvent:(UIEvent*)e{ [super touchesEnded:t withEvent:e]; [UIView animateWithDuration:0.20 delay:0 usingSpringWithDamping:0.6 initialSpringVelocity:0.5 options:UIViewAnimationOptionCurveEaseOut|UIViewAnimationOptionBeginFromCurrentState animations:^{ self.transform=CGAffineTransformIdentity; self.alpha=1; } completion:nil]; }
- (void)touchesCancelled:(NSSet*)t withEvent:(UIEvent*)e{ [super touchesCancelled:t withEvent:e]; [UIView animateWithDuration:0.20 delay:0 usingSpringWithDamping:0.6 initialSpringVelocity:0.5 options:UIViewAnimationOptionCurveEaseOut|UIViewAnimationOptionBeginFromCurrentState animations:^{ self.transform=CGAffineTransformIdentity; self.alpha=1; } completion:nil]; }
- (void)addSweepVisible{ CAGradientLayer *g=[CAGradientLayer layer]; g.frame=CGRectMake(0,0,self.bounds.size.width,self.bounds.size.height); g.colors=@[(id)[UIColor colorWithWhite:1 alpha:0].CGColor,(id)[UIColor colorWithWhite:1 alpha:.55].CGColor,(id)[UIColor colorWithWhite:1 alpha:0].CGColor]; g.startPoint=CGPointMake(0,0); g.endPoint=CGPointMake(1,1); [self.layer addSublayer:g]; CABasicAnimation *a=[CABasicAnimation animationWithKeyPath:@"position.x"]; a.fromValue=@(-self.bounds.size.width); a.toValue=@(self.bounds.size.width*2); a.duration=.45; [g addAnimation:a forKey:@"sweep"]; dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(.5*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ [g removeFromSuperlayer]; }); }
@end

static UIView *gOverlay=nil,*gPanel=nil; static TGCell *gCell[8],*gLike=nil; static UILabel *gSubVisited,*gSubManual,*gSubSkip,*gSubLike=nil;
// EXP68 锦鲤：每开启一个功能背景水里多一条，关闭少一条；鱼在玻璃与卡片之间的水层游动
static UIView *TGKoiMake(int i){
    UIView *fish=[[UIView alloc] initWithFrame:CGRectMake(0,0,42,16)]; fish.userInteractionEnabled=NO; fish.alpha=.92;
    NSArray *cols=@[[UIColor colorWithRed:.95 green:.45 blue:.12 alpha:1],[UIColor colorWithRed:.85 green:.16 blue:.16 alpha:1],[UIColor colorWithRed:.98 green:.75 blue:.2 alpha:1],[UIColor colorWithWhite:.97 alpha:1],[UIColor colorWithRed:.95 green:.55 blue:.1 alpha:1],[UIColor colorWithRed:.9 green:.25 blue:.3 alpha:1],[UIColor colorWithRed:.98 green:.85 blue:.35 alpha:1]];
    UIColor *c=cols[i%7];
    CAShapeLayer *tail=[CAShapeLayer layer]; UIBezierPath *tp=[UIBezierPath bezierPath]; [tp moveToPoint:CGPointMake(0,1)]; [tp addLineToPoint:CGPointMake(13,8)]; [tp addLineToPoint:CGPointMake(0,15)]; [tp addQuadCurveToPoint:CGPointMake(0,1) controlPoint:CGPointMake(5,8)]; tail.path=tp.CGPath; tail.fillColor=[c colorWithAlphaComponent:.75].CGColor; [fish.layer addSublayer:tail];
    CAShapeLayer *body=[CAShapeLayer layer]; UIBezierPath *bp=[UIBezierPath bezierPath]; [bp moveToPoint:CGPointMake(10,8)]; [bp addQuadCurveToPoint:CGPointMake(40,8) controlPoint:CGPointMake(24,-3)]; [bp addQuadCurveToPoint:CGPointMake(10,8) controlPoint:CGPointMake(24,19)]; body.path=bp.CGPath; body.fillColor=c.CGColor; body.shadowColor=[UIColor colorWithWhite:.2 alpha:1].CGColor; body.shadowOpacity=.25; body.shadowRadius=3; body.shadowOffset=CGSizeMake(0,2); [fish.layer addSublayer:body];
    CAShapeLayer *spot=[CAShapeLayer layer]; spot.path=[UIBezierPath bezierPathWithOvalInRect:CGRectMake(18+(i%3)*4,4,7,5)].CGPath; spot.fillColor=[[UIColor whiteColor] colorWithAlphaComponent:.85].CGColor; [fish.layer addSublayer:spot];
    CAShapeLayer *eye=[CAShapeLayer layer]; eye.path=[UIBezierPath bezierPathWithOvalInRect:CGRectMake(34,6,2.4,2.4)].CGPath; eye.fillColor=[UIColor colorWithWhite:.1 alpha:1].CGColor; [fish.layer addSublayer:eye];
    return fish;
}
static void TGKoiUpdate(void){
    if(!gKoiBox) return;
    int n=0; for(int i=2;i<8;i++) if(gCell[i]&&gCell[i].on)n++; if(gLike&&gLike.on)n++;
    for(UIView *v in [gKoiBox.subviews copy]) [v removeFromSuperview];
    CGRect b=gKoiBox.bounds;
    for(int i=0;i<n;i++){
        UIView *fish=TGKoiMake(i); [gKoiBox addSubview:fish];
        CGFloat insetX=44, topY=52+i*((b.size.height-110)/MAX(1,n)), amp=14+(i%3)*7;
        UIBezierPath *path=[UIBezierPath bezierPath];
        if(i%2==0){ [path moveToPoint:CGPointMake(insetX,topY)]; [path addCurveToPoint:CGPointMake(b.size.width-insetX,topY+amp) controlPoint1:CGPointMake(b.size.width*.35,topY-amp) controlPoint2:CGPointMake(b.size.width*.65,topY+amp*1.6)];
                    [path addCurveToPoint:CGPointMake(insetX,topY) controlPoint1:CGPointMake(b.size.width*.65,topY+amp*2.2) controlPoint2:CGPointMake(b.size.width*.35,topY+amp*.4)]; }
        else { [path moveToPoint:CGPointMake(b.size.width-insetX,topY)]; [path addCurveToPoint:CGPointMake(insetX,topY+amp) controlPoint1:CGPointMake(b.size.width*.65,topY-amp) controlPoint2:CGPointMake(b.size.width*.35,topY+amp*1.6)];
                    [path addCurveToPoint:CGPointMake(b.size.width-insetX,topY) controlPoint1:CGPointMake(b.size.width*.35,topY+amp*2.2) controlPoint2:CGPointMake(b.size.width*.65,topY+amp*.4)]; }
        CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:@"position"]; a.path=path.CGPath; a.duration=10.0+i*1.6; a.repeatCount=HUGE_VALF; a.rotationMode=kCAAnimationRotateAuto; a.calculationMode=kCAAnimationPaced; a.timeOffset=-(i*1.7);
        [fish.layer addAnimation:a forKey:@"koiSwim"];
        CABasicAnimation *wig=[CABasicAnimation animationWithKeyPath:@"transform.scale.y"]; wig.fromValue=@0.92; wig.toValue=@1.08; wig.duration=.45+(i%3)*.12; wig.autoreverses=YES; wig.repeatCount=HUGE_VALF; [fish.layer addAnimation:wig forKey:@"koiWiggle"];
    }
    BHLog(@"[BHTarget] v68 koi count=%d onePerEnabledFeature=1",n);
}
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
void TGClosePanel(void){ if(!gOverlay)return; UIView *o=gOverlay; UIView *pn=gPanel; gOverlay=nil; BHVLocWaterStop(gTGWater); gTGWater=nil; gKoiBox=nil; [pn.layer removeAllAnimations]; [UIView animateWithDuration:0.35 delay:0 options:UIViewAnimationOptionCurveEaseIn|UIViewAnimationOptionBeginFromCurrentState animations:^{ pn.transform=CGAffineTransformMakeScale(0.94,0.94); pn.alpha=0; } completion:^(BOOL f){[o removeFromSuperview]; if(gPanel==pn)gPanel=nil;}]; BHLog(@"[BHTarget] v67 panel exit sameAsVLoc=1 dur=350ms scale=0.94"); }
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
    CGFloat W=278,H=396,x=(b.size.width-W)/2,y=(b.size.height-H)/2-10; if(y<70)y=70;
    gPanel=[[UIView alloc] initWithFrame:CGRectMake(x,y,W,H)]; gPanel.layer.cornerRadius=26; gPanel.layer.cornerCurve=kCACornerCurveContinuous; gPanel.clipsToBounds=NO; gPanel.backgroundColor=[UIColor clearColor]; gPanel.layer.shadowColor=[UIColor colorWithRed:0.06 green:0.12 blue:0.27 alpha:1].CGColor; gPanel.layer.shadowOpacity=0.42; gPanel.layer.shadowOffset=CGSizeMake(0,22); gPanel.layer.shadowRadius=44; [gOverlay addSubview:gPanel];
    // EXP66: 与虚拟定位面板同一材质函数 bhv_makeGlass（ultraThin alpha0.62+渐变0.30/0.10/0.20+反射0.28/0/0.14），
    // 禁 UIGlassEffect：旧SDK宿主渲染纯白（BHVLocPanel.m 判定注释+EXP65真机白板证明）
    { NSString *gm=nil; UIView *glass=BHVLocMakeGlass(26,&gm); glass.frame=gPanel.bounds; glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; for(CALayer *sl in glass.layer.sublayers) sl.frame=glass.bounds; [gPanel addSubview:glass]; BHVLocApplyEdgeFringe(gPanel,26); BHLog(@"[BHTarget] v66 panel material=%@ sameAsVLoc=1",gm?:@"none"); }
    gKoiBox=[[UIView alloc] initWithFrame:gPanel.bounds]; gKoiBox.clipsToBounds=YES; gKoiBox.layer.cornerRadius=26; gKoiBox.userInteractionEnabled=NO; [gPanel addSubview:gKoiBox];
    UILabel *ti=[[UILabel alloc] initWithFrame:CGRectMake(0,8,W,18)]; ti.text=@"痒了么？"; ti.font=[UIFont systemFontOfSize:13 weight:UIFontWeightMedium]; ti.textColor=[UIColor colorWithWhite:.1 alpha:1]; ti.textAlignment=NSTextAlignmentCenter; ti.layer.shadowColor=[UIColor whiteColor].CGColor; ti.layer.shadowOpacity=.35; ti.layer.shadowRadius=4; [gPanel addSubview:ti];
    NSArray *titles=@[@"人数上限",@"间隔毫秒",@"跳过已访",@"跳过 🚫",@"跳过手动访",@"静默运行",@"跳过影子人",@"仅在线"],*subs=@[@"",@"",@"该时段内已访 0人",@"标记的人 · 0人",@"手动访问过 · 0人",@"关则每100人弹窗",@"分身定位",@"内上线过"];
    BOOL onf[8]={YES,YES,TGB(kSkipVisitedOn,YES),YES,TGB(kSkipManual,NO),TGB(kSilent,YES),TGB(kSkipShadowOn,NO),TGB(kOnlineOn,NO)};
    NSInteger vals[8]={TGI(kLimit,100000),TGI(kInterval,1500),TGI(kSkipVal,24),0,0,0,0,TGI(kOnlineVal,30)};
    CGFloat gx=16,gy=34,cw=W-32,ch=30,gapY=5;
    for(int i=0;i<8;i++){ TGCell *c=[[TGCell alloc] initWithFrame:CGRectMake(gx,gy+i*(ch+gapY),cw,ch)]; c.title.text=titles[i]; c.sub.text=subs[i]; c.on=onf[i];
        BOOL has=(i==0||i==1||i==2||i==7); c.isToggle=!has; if(has){ c.field.hidden=NO; c.field.text=[NSString stringWithFormat:@"%ld",(long)vals[i]]; c.unit.hidden=(i==0||i==1);
            if(i==2){ TGCell *wc=c; c.field.frame=CGRectMake(100,6,32,18); c.field.font=[UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium]; c.field.textAlignment=NSTextAlignmentRight; c.unit.frame=CGRectMake(134,6,22,18); c.sub.frame=CGRectMake(160,8,44,14); [c.unit setTitle:TGSkipUnits()[TGI(kSkipUnit,1)] forState:UIControlStateNormal]; c.onUnit=^{ NSInteger u=(TGI(kSkipUnit,1)+1)%3; TGSI(kSkipUnit,u); UIButton *ub=wc.unit; [ub setTitle:TGSkipUnits()[u] forState:UIControlStateNormal]; TGCounts(); }; c.onToggle=^(BOOL o){TGSI(kSkipVisitedOn,o?1:0);}; c.isToggle=YES; }
            if(i==7){ TGCell *wc7=c; c.field.frame=CGRectMake(100,6,32,18); c.field.font=[UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium]; c.field.textAlignment=NSTextAlignmentRight; c.unit.frame=CGRectMake(134,6,22,18); c.sub.frame=CGRectMake(160,8,44,14); [c.unit setTitle:TGSkipUnits()[TGI(kOnlineUnit,0)] forState:UIControlStateNormal]; c.onUnit=^{ NSInteger u=(TGI(kOnlineUnit,0)+1)%3; TGSI(kOnlineUnit,u); UIButton *ub=wc7.unit; [ub setTitle:TGSkipUnits()[u] forState:UIControlStateNormal]; }; c.onToggle=^(BOOL o){TGSI(kOnlineOn,o?1:0);}; c.isToggle=YES; }
        } else if(i==3){ UILongPressGestureRecognizer *lp=[[UILongPressGestureRecognizer alloc] initWithTarget:nil action:nil]; (void)lp; }
        if(i==4)c.onToggle=^(BOOL o){TGSI(kSkipManual,o?1:0);}; if(i==5)c.onToggle=^(BOOL o){TGSI(kSilent,o?1:0);}; if(i==6)c.onToggle=^(BOOL o){TGSI(kSkipShadowOn,o?1:0);};
        c.sub.hidden=(i==0||i==1); [gPanel addSubview:c]; gCell[i]=c; if(i==2)gSubVisited=c.sub; if(i==4)gSubManual=c.sub; if(i==3){gSubSkip=c.sub; [c addGestureRecognizer:[[UILongPressGestureRecognizer alloc] initWithTarget:c action:@selector(skipLP)]];}
    }
    for(int i=0;i<8;i++)[gCell[i] style];
    gLike=[[TGCell alloc] initWithFrame:CGRectMake(gx,gy+8*(ch+gapY),W-2*gx,30)]; gLike.title.text=@"自动点赞"; gLike.on=TGB(kLikeOn,YES); gLike.isToggle=YES; gLike.sub.text=@"已点赞 0 · 冷却中 0"; gLike.title.frame=CGRectMake(24,7,56,16); gLike.sub.frame=CGRectMake(132,8,72,14); gLike.sub.textAlignment=NSTextAlignmentRight; gLike.sub.font=[UIFont monospacedDigitSystemFontOfSize:8.5 weight:UIFontWeightRegular]; gLike.field.hidden=NO; gLike.field.frame=CGRectMake(84,6,24,18); gLike.field.font=[UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium]; gLike.field.textAlignment=NSTextAlignmentCenter; gLike.field.text=[NSString stringWithFormat:@"%ld",(long)TGI(kLikeVal,1)]; gLike.unit.hidden=NO; gLike.unit.frame=CGRectMake(108,6,22,18); [gLike style]; [gLike.unit setTitle:TGLikeUnits()[TGI(kLikeUnit,1)] forState:UIControlStateNormal]; gLike.onUnit=^{ NSInteger u=(TGI(kLikeUnit,1)+1)%2; TGSI(kLikeUnit,u); [gLike.unit setTitle:TGLikeUnits()[u] forState:UIControlStateNormal]; }; gLike.onToggle=^(BOOL o){TGSI(kLikeOn,o?1:0);}; [gPanel addSubview:gLike]; BHLog(@"[BHTarget] v60 like card frozen=0 unit=%ld interaction=enabled",(long)TGI(kLikeUnit,1)); gSubLike=gLike.sub;
    UIButton *cancel=[UIButton buttonWithType:UIButtonTypeSystem]; cancel.frame=CGRectMake(gx,352,(W-2*gx-8)/2,32); [cancel setTitle:@"取消" forState:UIControlStateNormal];  [cancel setTitleColor:[UIColor colorWithWhite:.16 alpha:1] forState:UIControlStateNormal]; cancel.titleLabel.font=[UIFont systemFontOfSize:12]; cancel.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.46]; cancel.layer.cornerRadius=17; cancel.layer.borderWidth=1; cancel.layer.borderColor=[[UIColor colorWithWhite:.45 alpha:.42] CGColor]; [cancel addTarget:gOverlay action:@selector(tgCancel) forControlEvents:UIControlEventTouchUpInside]; [gPanel addSubview:cancel];
    UIButton *go=[UIButton buttonWithType:UIButtonTypeSystem]; go.frame=CGRectMake(gx+(W-2*gx-8)/2+8,352,(W-2*gx-8)/2,32); [go setTitle:@"开始" forState:UIControlStateNormal]; [go setTitleColor:[UIColor colorWithRed:.04 green:.24 blue:.6 alpha:1] forState:UIControlStateNormal]; go.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightMedium]; go.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.58]; go.layer.cornerRadius=17; [go addTarget:gOverlay action:@selector(tgStart) forControlEvents:UIControlEventTouchUpInside]; [gPanel addSubview:go];
    gTGWater=BHVLocMakeWaterView(gPanel.bounds,26); [gPanel addSubview:gTGWater];
    UITapGestureRecognizer *wtap=[[UITapGestureRecognizer alloc] initWithTarget:gOverlay action:@selector(tgWaterTap:)]; wtap.cancelsTouchesInView=NO; wtap.delaysTouchesBegan=NO; wtap.delaysTouchesEnded=NO; [gPanel addGestureRecognizer:wtap];
    TGCounts(); TGKoiUpdate(); gPanel.transform=CGAffineTransformMakeScale(0.94,0.94); gPanel.alpha=0; [UIView animateWithDuration:0.42 delay:0 usingSpringWithDamping:0.88 initialSpringVelocity:0.25 options:UIViewAnimationOptionCurveEaseOut|UIViewAnimationOptionBeginFromCurrentState animations:^{ gPanel.transform=CGAffineTransformIdentity; gPanel.alpha=1; } completion:^(BOOL fin){ gPanel.transform=CGAffineTransformIdentity; gPanel.alpha=1; BHVLocSweepOnce(gPanel); }]; BHLog(@"[BHTarget] v67 panel enter sameAsVLoc=1 dur=420ms spring=0.88 water=heightfield");
    BHLog(@"[BHTarget] v68 panel open oneLineRows=1 smallText=1 koiPerFeature=1 statePill=1 frame={%.0f,%.0f,%.0f,%.0f} material=vloc-glass rows=246x30 darkText=1 grad=0.20/0.06/0.14",x,y,W,H);
    BHLog(@"[BHTarget] v48 panel fx open dur=550ms");
    BHLog(@"[BHTarget] v67 panel effects=vloc-water+sweep+glass reduceMotion=%d gated=0",UIAccessibilityIsReduceMotionEnabled()?1:0);
}

// TGCell 长按管理 / overlay 动作
@interface TGCell (TGAct) - (void)skipLP; @end
@implementation TGCell (TGAct) - (void)skipLP{ TGSkipManager(); } @end
@interface UIView (TGOverlayAct) - (void)tgCancel; - (void)tgStart; - (void)tgWaterTap:(UITapGestureRecognizer*)g; @end
@implementation UIView (TGOverlayAct) - (void)tgWaterTap:(UITapGestureRecognizer*)g{ if(gPanel) TGRippleAt(gPanel,[g locationInView:gPanel]); } - (void)tgCancel{ if(gPanel)TGSplashAt(gPanel,CGPointMake(gPanel.bounds.size.width*0.28,368)); TGClosePanel(); } - (void)tgStart{ if(gPanel)TGSplashAt(gPanel,CGPointMake(gPanel.bounds.size.width*0.72,368)); TGStart(); } @end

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
static void TGHideTop(NSString *src){ if(gEntry&&!gEntry.hidden){ gEntry.hidden=YES; BHLog(@"[BHTarget] v50 entry hide src=%@ reason=leave-nearby topVC=%@",src,TGTopVC()?NSStringFromClass([TGTopVC() class]):@"-"); } BHVLocBarHide(src); }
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
static void TGNearWill(id self,SEL _cmd,BOOL a){ if(origNearWill)((void(*)(id,SEL,BOOL))origNearWill)(self,_cmd,a); BHLog(@"[BHTarget] v50 nav willAppear cls=%@",NSStringFromClass([self class])); TGFirstScreenVC(self,@"willAppear"); }
static void TGNearLayout(id self,SEL _cmd){ if(origNearLayout)((void(*)(id,SEL))origNearLayout)(self,_cmd); TGFirstScreen(@"layout"); }
// generic page appear log (mine/chat/home/visitor): log only, no UI action
static NSMutableDictionary *gOrigAppear=nil;
static void TGPageAppear(id self,SEL _cmd,BOOL a){ NSString *cn=NSStringFromClass([self class]); BHLog(@"[BHTarget] v50 nav appear cls=%@",cn); IMP o=gOrigAppear[cn]?[gOrigAppear[cn] pointerValue]:NULL; if(o)((void(*)(id,SEL,BOOL))o)(self,_cmd,a); if(!TGIsNearby(self)) TGHideTop(@"pageAppear"); }
static IMP origNearWillDis=NULL, origNearDidDis=NULL;
static void TGNearWillDis(id self,SEL _cmd,BOOL a){ if(TGIsNearby(self)){ BHLog(@"[BHTarget] v50 nav willDisappear cls=%@",NSStringFromClass([self class])); TGHideTop(@"willDisappear"); } if(origNearWillDis)((void(*)(id,SEL,BOOL))origNearWillDis)(self,_cmd,a); }
static void TGNearDidDis(id self,SEL _cmd,BOOL a){ TGHideTop(@"didDisappear"); if(origNearDidDis)((void(*)(id,SEL,BOOL))origNearDidDis)(self,_cmd,a); }
static NSMutableDictionary *gOrigWillAppear=nil;
static void TGPageWillAppear(id self,SEL _cmd,BOOL a){ NSString *cn=NSStringFromClass([self class]); if(!TGIsNearby(self)){ BHLog(@"[BHTarget] v50 nav willAppear cls=%@",cn); TGHideTop(@"pageWillAppear"); } IMP o=gOrigWillAppear[cn]?[gOrigWillAppear[cn] pointerValue]:NULL; if(o)((void(*)(id,SEL,BOOL))o)(self,_cmd,a); }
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
void BHTargetInstall(void){
    if(gInstalled)return; gInstalled=YES; NSSetUncaughtExceptionHandler(&TGExceptionHandler); signal(SIGSEGV,TGSignalHandler); signal(SIGABRT,TGSignalHandler); signal(SIGBUS,TGSignalHandler); BHLog(@"[BHTarget] v52 install build=076ALBUMCITY68");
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