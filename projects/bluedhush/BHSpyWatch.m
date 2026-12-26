// BHSpyWatch.m — EXP131 你瞅啥？/瞅你咋滴！双面板 + 显示对方属性 + 身边列表相册
// Evidence: four-features-evidence.md + v13 preview. Field names unknown ->
// runtime ivar dump probe (log first) + value-shape scan, never guessed keys
// for attribute/album. Watch = panel shell + local list only (no monitoring).
#import <objc/runtime.h>
#import <objc/message.h>
#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIKit.h>
#import <ImageIO/ImageIO.h> // EXP172 thumbnail decode
#import "BHSpyWatch.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import "BHVLocPanel.h"
#import "BHTarget.h" // EXP165 captured headers for photowall silent fetch
extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1,2);
#define SWTAG @"076ALBUMCITY296"
static void SWLog(NSString *w){ static int n=0; int c=n++; if(c<120||(c%20)==0) BHLog(@"[BHSpy] v140 %@ tag=%@",w,SWTAG); } // EXP176 log sampling
static void SWLog179(NSString *w){ BHLog(@"[BHSpy] v179 %@ tag=076ALBUMCITY179",w); } // EXP179 step logs bypass EXP176 sampling (178 log: 7 triggers, 1 completion visible)
static void SWLog180(NSString *w){ BHLog(@"[BHSpy] v180 %@ tag=076ALBUMCITY180",w); } // EXP180 unsampled step logs
static void SWLog284(NSString *w){ BHLog(@"[BHSpy] v296 %@ tag=076ALBUMCITY296",w); } // EXP296 probes
// ===== EXP283 (TB-20261225-01): list album strip fix =====
static NSString * const SWTag283 = @"076ALBUMCITY283";
// ===== EXP284 (TB-20261225-02): native strip + fast thumb + glass tags + role dedup =====
static NSString * const SWTag284 = @"076ALBUMCITY284";
static BOOL SW284NativeOn(void){ return BHSwitchEnabled(@"BHSwitch_284_native_strip"); }
static BOOL SW284FastOn(void){ return BHSwitchEnabled(@"BHSwitch_284_fast_fetch"); }
static BOOL SW284GlassOn(void){ return BHSwitchEnabled(@"BHSwitch_284_glass_tag"); }
static BOOL SW284RoleFixOn(void){ return BHSwitchEnabled(@"BHSwitch_284_tag_fix"); }
static BOOL SW285AttrMergeOn(void){ return BHSwitchEnabled(@"BHSwitch_285_attr_merge"); }
static NSMutableDictionary *g283ReadyCount=nil;   // uid -> number of thumbnails actually ready (no placeholder)
static NSMutableDictionary *g283ContentBottom=nil; // uid -> measured host content bottom (points)
static NSMutableDictionary *g284ThumbImage=nil;   // thumb URL -> UIImage (only successfully loaded)
static NSMutableSet *g284ThumbBusy=nil;           // thumb URL in flight
static NSMutableDictionary *g284ThumbFail=nil;    // thumb URL -> failures
static NSUInteger g284ThumbLoaded=0,g284ThumbSkipped=0;
static NSUInteger g285GlassSkin=0,g285GlassMiss=0,g285Sweep=0;
static void SW284SkinInfo(UIView *root);
static void SW284LayoutStrip(UIView *cell);
static void __attribute__((unused)) SW284EnsureThumb(long long uid,NSString *url);
static UIImage *SW284CachedImage(NSString *url);
static void SW283AttachStripLegacy(UIView *cell,long long uid,NSArray *urls);
#define SW283_THUMB 54.0
#define SW283_TOP 5.0
#define SW283_GAP 6.0
#define SW283_STEP 60.0
#define SW283_RADIUS 8.0
#define SW283_STRIP_H 64.0   // OriginalHush HushNAStripView own height (54 + top5 + bottom5, binary 0x4050 fmov 64.0)
#define SW283_BASE_H 80.0    // host nearby base row height observed in device logs
static NSUInteger g283FetchReq=0,g283FetchOk=0,g283FetchFail=0,g283FetchEmpty=0,g283CacheHit=0,g283StripShow=0,g283StripSkip=0;
static NSMutableDictionary *g283CacheSrc=nil; // uid -> pics_v2|model|sniff|album194...
static NSMutableSet *g283StripFail=nil; // uid -> strip build failed while room existed (reserve rollback)
static NSMutableDictionary *g283StripFailTime=nil; // EXP285: no-room fail timestamp, self-heals after 2s
static NSMutableDictionary *g285NoRoomRefreshAt=nil; // EXP286: no-room active refresh throttle
static NSMutableDictionary *g288NeedTotal=nil; // EXP288: exact row height needed after no-room measured stripTop+64
static NSMutableSet *g283RefreshAsked=nil; // uid -> already asked one coalesced height refresh
static NSString *SW283Hash(long long uid){ return [NSString stringWithFormat:@"%04llx",(unsigned long long)(uid&0xffff)]; }
static NSString *SW283Src(long long uid){ return g283CacheSrc[@(uid)]?:@"unknown"; }
static void SW283ResetPageCounters(void){ g283FetchReq=0; g283FetchOk=0; g283FetchFail=0; g283FetchEmpty=0; g283CacheHit=0; g283StripShow=0; g283StripSkip=0; g284ThumbLoaded=0; g285GlassSkin=0; g285GlassMiss=0; g285Sweep=0; if(g283RefreshAsked) [g283RefreshAsked removeAllObjects]; if(g283StripFail) [g283StripFail removeAllObjects]; if(g283StripFailTime) [g283StripFailTime removeAllObjects]; if(g285NoRoomRefreshAt) [g285NoRoomRefreshAt removeAllObjects]; if(g288NeedTotal) [g288NeedTotal removeAllObjects]; }
static void SW283Summary(void);
static void SW283AttachStrip(UIView *cell,long long uid,NSArray *urls);
static void SW194FetchAlbumPriority(long long uid,BOOL front);
static void SW180CaptureReq(NSURLRequest *req); // EXP180 host photowall template
static NSMutableURLRequest *SW180CloneReq(long long uid); // EXP180
static CGFloat SW180StripY(UIView *cell,long long uid); // EXP180 signature-aware strip Y
static void SW180RecordSig(UIView *cell,long long uid); // EXP180
static BOOL SW180SigKnown(long long uid); static BOOL SW180HasSig(long long uid); // EXP180
static void SW180ScheduleRetry(long long uid); // EXP180 err retry cap
static BOOL SWHook(Class cls,NSString *selName,IMP repl,IMP *orig,NSString *label);

// ---------- defaults helpers ----------
static id SWD(NSString *k){ id v=[[NSUserDefaults standardUserDefaults] objectForKey:k]; return v; }
static void SWSD(NSString *k,id v){ [[NSUserDefaults standardUserDefaults] setObject:v forKey:k]; [[NSUserDefaults standardUserDefaults] synchronize]; }
static NSInteger SWI(NSString *k,NSInteger d){ id v=SWD(k); return v?[[NSUserDefaults standardUserDefaults] integerForKey:k]:d; }
// EXP163 A/B switches inside album feature (panel 相册 group, default ON:
// BHSwitchEnabled nil->YES). fetch/strip/rowHeight separately killable.
static BOOL SW163FetchOn(void){ return BHSwitchEnabled(@"BHSwitch_163_album_fetch"); }
static BOOL SW163StripOn(void){ return BHSwitchEnabled(@"BHSwitch_163_album_strip"); }
static BOOL SW163HeightOn(void){ return BHSwitchEnabled(@"BHSwitch_163_album_height"); }
static BOOL SW167DualOn(void){ return BHSwitchEnabled(@"BHSwitch_167_album_dual"); } // EXP178: dual default OFF (BHSettings register+migrate), panel A/B; orig list=photowall+badge only
static NSTimeInterval g164Win=0; static int g164Cnt=0;
static BOOL SW164BudgetPeek(void){ NSTimeInterval now=[[NSDate date] timeIntervalSince1970];
    if(now-g164Win>60) return YES; return g164Cnt<60; } // EXP176 budget60 (was EXP173 180)
static BOOL SW163FetchBudgetOK(void){ // EXP163 cap; EXP164 shared state so drain can peek/defer not drop
    NSTimeInterval now=[[NSDate date] timeIntervalSince1970];
    if(now-g164Win>60){ g164Win=now; g164Cnt=0; }
    if(g164Cnt>=60){ static int ln=0; if(ln++<3) SWLog(@"v164 album fetch budget defer queue tag=076ALBUMCITY164"); return NO; } // EXP176 budget60/min
    g164Cnt++; return YES;
}
static NSMutableSet *g164TrueEmpty=nil; // EXP164 only truly-empty both pages persisted as negative
static void SW164MarkTrueEmpty(long long uid){ if(!g164TrueEmpty) g164TrueEmpty=[NSMutableSet set]; [g164TrueEmpty addObject:@(uid)]; }
static void SW163PersistIfChanged(void); static void SW163LoadPersisted(void); static void SW163MarkDirty(void);
static BOOL SW165PhotowallFetch(long long uid); static void SW165CaptureBase(NSURL *url);
static void SW165Strip(UIView *cell,long long uid); // EXP165
static void SW171ProactiveVisible(void); // EXP171
static NSString *g165Base; // EXP171 fwd (defined EXP165 section below)
static void SW171CollapseBlank(UIView *seg,UIView *content); // EXP171
// EXP166 dual-source album: public photowall + privacy (opened) merge
static void SWAlbumStore160(long long uid,NSArray *urls,NSString *src);
static BOOL SW166PwDone(long long uid); static BOOL SW166PvDone(long long uid);
static void SW166MarkPw(long long uid,BOOL empty); static void SW166MarkPv(long long uid,BOOL empty);
static BOOL SW166Locked(long long uid); static void SW166Badge(UIView *cell,long long uid);
static void SW166RecordOpened(long long uid,NSUInteger n);
static double SWUnitSec(NSInteger u){ return u==0?60.0:(u==1?3600.0:86400.0); }
static NSArray *SWUnits(void){ return @[@"分",@"时",@"天"]; }
static UIWindow *SWWindow(void){
    for(UIScene *sc in [UIApplication sharedApplication].connectedScenes){
        if(![sc isKindOfClass:[UIWindowScene class]]) continue;
        for(UIWindow *w in ((UIWindowScene*)sc).windows)
            if(w.isKeyWindow&&w.bounds.size.width>=300&&w.bounds.size.height>=500) return w;
    }
    UIWindow *kw=[UIApplication sharedApplication].keyWindow;
    return kw;
}
static UIViewController *SWTopVC(void){
    UIViewController *vc=SWWindow().rootViewController;
    for(int i=0;i<20&&vc;i++){
        if([vc isKindOfClass:[UITabBarController class]]){ UIViewController *s=((UITabBarController*)vc).selectedViewController; if(s&&s!=vc){vc=s;continue;} }
        if([vc isKindOfClass:[UINavigationController class]]){ UIViewController *t=((UINavigationController*)vc).topViewController; if(t&&t!=vc){vc=t;continue;} }
        if(vc.presentedViewController){vc=vc.presentedViewController;continue;}
        break;
    }
    return vc;
}

// ---------- model scan (evidence-first) ----------
static NSString *SWStr(id o,NSArray *keys){
    for(NSString *k in keys){ @try{ id v=[o valueForKey:k];
        if([v isKindOfClass:[NSString class]]&&[v length]) return v;
        if([v respondsToSelector:@selector(stringValue)]){ NSString *s=[v stringValue]; if(s.length) return s; }
    }@catch(NSException *e){} }
    return nil;
}
static NSMutableDictionary *gRoleByUid259=nil;
static NSMutableDictionary *gInfoByUid266=nil; // uid -> {age,height,weight}
static long long SWUid(id o){ NSString *s=SWStr(o,@[@"uid",@"target_uid",@"user_id"]); return s?[s longLongValue]:0; }
static NSDictionary *SWIvars(id o){
    NSMutableDictionary *d=[NSMutableDictionary dictionary];
    for(Class c=[o class]; c&&c!=[NSObject class]; c=class_getSuperclass(c)){
        unsigned int n=0; Ivar *list=class_copyIvarList(c,&n);
        for(unsigned int i=0;i<n;i++){
            const char *nm=ivar_getName(list[i]); if(!nm) continue;
            const char *tp=ivar_getTypeEncoding(list[i]); if(!tp||tp[0]!='@') continue; // EXP140 scalar/struct ivars via KVC = bad-pointer risk
            NSString *name=@(nm); if(d[name]) continue;
            @try{ id v=[o valueForKey:name]; if(v) d[name]=v; }@catch(NSException *e){}
        }
        if(list) free(list);
    }
    return d;
}
static void SWDumpOnce(id o,NSString *what){
    static NSMutableSet *done=nil; if(!done) done=[NSMutableSet set];
    NSString *cls=NSStringFromClass([o class]);
    if([done containsObject:cls]) return; [done addObject:cls];
    NSDictionary *iv=SWIvars(o);
    NSMutableArray *parts=[NSMutableArray array];
    for(NSString *k in [[iv allKeys] sortedArrayUsingSelector:@selector(compare:)]){
        id v=iv[k]; NSString *desc;
        if([v isKindOfClass:[NSString class]]) desc=[NSString stringWithFormat:@"str%lu",(unsigned long)[v length]];
        else if([v isKindOfClass:[NSNumber class]]) desc=[NSString stringWithFormat:@"num%@",v];
        else if([v isKindOfClass:[NSArray class]]) desc=[NSString stringWithFormat:@"arr%lu",(unsigned long)[v count]];
        else if([v isKindOfClass:[NSDictionary class]]) desc=[NSString stringWithFormat:@"dict%lu",(unsigned long)[v count]];
        else desc=NSStringFromClass([v class]);
        [parts addObject:[NSString stringWithFormat:@"%@=%@",k,desc]];
    }
    SWLog([NSString stringWithFormat:@"probe dump %@ cls=%@ ivars=%@",what,cls,[parts componentsJoinedByString:@","]]);
}
// attribute value: known host-hidden set (dad evidence), found by value shape
static NSString *SWAttrOf(id user){
    // EXP129 evidence: probe dump SearchUsersData _role=str1 (host-hidden attr);
    // _adm_type_source=0 was a false hit. _role/role is the only source.
    NSSet *known=[NSSet setWithObjects:@"其他",@"1",@"0",@"0.5",@"side",@"偏1",@"偏0",@"偏0.5",@"Side",@"SIDE",nil];
    for(NSString *k in @[@"_role",@"role"]){
        @try{ id v=[user valueForKey:k];
            if([v isKindOfClass:[NSString class]]&&[v length]&&[v length]<=6){
                static int n=0; if(n++<10) SWLog([NSString stringWithFormat:@"attr hit key=%@ val=%@",k,v]);
                if([v hasPrefix:@"-"]) return @"其他"; // EXP129 -1/-2 = unfilled, never bare
                return v; }
        }@catch(NSException *e){}
    }
    NSDictionary *iv=SWIvars(user);
    for(NSString *k in iv){
        NSString *lk=[k lowercaseString];
        if(!([lk containsString:@"role"]||[lk containsString:@"attr"])) continue;
        id v=iv[k]; NSString *s=nil;
        if([v isKindOfClass:[NSString class]]) s=v;
        else if([v isKindOfClass:[NSNumber class]]) s=[v stringValue];
        if(s&&[known containsObject:s]){ static int n=0; if(n++<10) SWLog([NSString stringWithFormat:@"attr hit key=%@ val=%@",k,s]); return s; }
    }
    return nil;
}
static NSMutableDictionary *gAlbumCache=nil; // uid -> [url]
static NSMutableSet *gAlbumEmpty=nil; // uid -> true empty (negative cache); declared early for EXP283 SW194 queue
static NSMutableSet *g186StripOk=nil;
static NSMutableSet *g188Declared=nil;
static NSMutableSet *g190Reclaimed=nil; // EXP190: 有图但超时无条 -> 回收行高(治误预留空白) // EXP188: 模型已声明有相册(预判信号, 提前预留) // EXP186: 条真上过的 uid（行高只认这个，防误判撑高）
static BOOL SWIsURLStr(NSString *v);
static void SWExtractURLs(id o,NSMutableArray *out,int depth);
static void SWDumpOnce(id o,NSString *what);
static NSArray *SWAlbumURLs(id user){
    long long uid=SWUid(user);
    if(uid&&gAlbumCache[@(uid)]) return gAlbumCache[@(uid)];
    // EXP142: model carries album array (_listSuper_call_album=arr1 in
    // 21:50 dump); original NearbyAlbum silent-fetch入库+visible refresh.
    // Prefer model data over host fetch (fetch恒空 page0/1, urls=0).
    for(NSString *k in @[@"personal_card_album",@"_personal_card_album",@"super_call_album",@"_super_call_album",@"listSuper_call_album",@"_listSuper_call_album",@"pics"]){
        @try{ id v=[user valueForKey:k];
            if([v isKindOfClass:[NSArray class]]&&[(NSArray*)v count]){
                if(uid){ if(!g188Declared) g188Declared=[NSMutableSet set]; [g188Declared addObject:@(uid)]; } // EXP188 声明信号
                id e0=[(NSArray*)v firstObject];
                if(e0&&![e0 isKindOfClass:[NSString class]]&&![e0 isKindOfClass:[NSDictionary class]]&&![e0 isKindOfClass:[NSNumber class]])
                    SWDumpOnce(e0,@"albumElem");
                NSMutableArray *urls=[NSMutableArray array];
                SWExtractURLs(v,urls,0);
                NSMutableArray *uniq=[NSMutableArray array];
                for(NSString *u in urls) if(![uniq containsObject:u]) [uniq addObject:u];
                static int mn=0; if(mn++<10) SWLog([NSString stringWithFormat:@"album model key=%@ n=%lu urls=%lu",k,(unsigned long)[(NSArray*)v count],(unsigned long)uniq.count]);
                if(uniq.count){ if(uid){ if(!gAlbumCache) gAlbumCache=[NSMutableDictionary dictionary]; gAlbumCache[@(uid)]=uniq; if(!g283CacheSrc) g283CacheSrc=[NSMutableDictionary dictionary]; g283CacheSrc[@(uid)]=@"model"; } return uniq; }
            }
        }@catch(NSException *e){}
    }
    NSDictionary *iv=SWIvars(user);
    NSMutableArray *best=nil;
    for(NSString *k in iv){
        id v=iv[k]; if(![v isKindOfClass:[NSArray class]]||![v count]) continue;
        NSMutableArray *urls=[NSMutableArray array];
        for(id e in (NSArray*)v){
            NSString *u=nil;
            if([e isKindOfClass:[NSString class]]&&[e hasPrefix:@"http"]) u=e;
            else if([e isKindOfClass:[NSDictionary class]]){
                for(NSString *dk in @[@"url",@"thumb",@"thumbnail",@"image_url",@"photo_url",@"src"]){
                    id dv=e[dk]; if([dv isKindOfClass:[NSString class]]&&[dv hasPrefix:@"http"]){ u=dv; break; }
                }
            } else if(![e isKindOfClass:[NSNumber class]]){
                u=SWStr(e,@[@"url",@"thumb",@"thumbnail",@"image_url",@"photo_url"]);
                if(u&&![u hasPrefix:@"http"]) u=nil;
            }
            if(u) [urls addObject:u];
        }
        if(urls.count&&(!best||urls.count>best.count)){ best=urls;
            static int n=0; if(n++<10) SWLog([NSString stringWithFormat:@"album hit key=%@ n=%lu",k,(unsigned long)urls.count]); }
    }
    return best;
}
static NSString *SWNameOf(id o){
    NSString *n=SWStr(o,@[@"name",@"nickname",@"nick_name",@"user_name"]);
    if(n) return n;
    NSDictionary *iv=SWIvars(o);
    for(NSString *k in iv){ NSString *lk=[k lowercaseString];
        if([lk containsString:@"name"]&&[iv[k] isKindOfClass:[NSString class]]&&[iv[k] length]) return iv[k]; }
    return @"";
}
static NSString *SWAvatarOf(id o){
    NSDictionary *iv=SWIvars(o);
    for(NSString *k in iv){ NSString *lk=[k lowercaseString];
        if(([lk containsString:@"avatar"]||[lk containsString:@"head"]||[lk containsString:@"photo"])&&
           [iv[k] isKindOfClass:[NSString class]]&&[iv[k] hasPrefix:@"http"]) return iv[k]; }
    return @"";
}
// uid -> profile cache for chat card (attr/age/height/weight/name)
static NSMutableDictionary *gProfile=nil;
static void SWCacheProfile(id user){
    long long uid=SWUid(user); if(!uid) return;
    if(!gProfile) gProfile=[NSMutableDictionary dictionary];
    NSMutableDictionary *p=[NSMutableDictionary dictionary];
    p[@"name"]=SWNameOf(user); NSString *av=SWAvatarOf(user); if(av.length) p[@"avatar"]=av;
    NSString *at=SWAttrOf(user); if(at) p[@"attr"]=at;
    NSString *age=SWStr(user,@[@"age"]); if(age) p[@"age"]=age;
    NSString *h=SWStr(user,@[@"height"]); if(h) p[@"height"]=h;
    NSString *w=SWStr(user,@[@"weight"]); if(w) p[@"weight"]=w;
    gProfile[@(uid)]=p;
}

// ---------- spy ledger ----------
static NSString *SWLedgerPath(void){
    NSString *dir=[NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,NSUserDomainMask,YES) firstObject];
    return [dir stringByAppendingPathComponent:@"BHSpyLedger127.plist"];
}
static NSMutableDictionary *SWLedger(void){
    id d=[NSDictionary dictionaryWithContentsOfFile:SWLedgerPath()];
    return [d isKindOfClass:[NSDictionary class]]?[d mutableCopy]:[NSMutableDictionary dictionary];
}
static void SWSaveLedger(NSDictionary *d){ [d writeToFile:SWLedgerPath() atomically:YES]; }
static NSTimeInterval gSpyLastRecord=0;
static NSString *SWVisitKey(id it){
    NSString *vk=nil; @try{ vk=SWStr(it,@[@"visitors_time",@"visit_time"]); }@catch(NSException*e){}
    return vk;
}
static void SWIngestVisitors(NSArray *arr,NSString *src){
    if(!BHSwitchEnabled(BHKeySpyDetect)) return;
    if(![arr isKindOfClass:[NSArray class]]||!arr.count) return;
    SWDumpOnce(arr.firstObject,@"visitor");
    NSMutableDictionary *led=SWLedger(); NSInteger added=0;
    NSTimeInterval now=[[NSDate date] timeIntervalSince1970];
    for(id it in arr){
        long long uid=SWUid(it); if(!uid) continue;
        NSString *key=[NSString stringWithFormat:@"%lld",uid];
        NSMutableDictionary *row=[led[key] mutableCopy]?:[NSMutableDictionary dictionary];
        NSMutableArray *times=[row[@"times"] mutableCopy]?:[NSMutableArray array];
        NSString *vk=SWVisitKey(it); NSString *oldvk=row[@"visitKey"]; BOOL isNew=NO;
        if(vk){ isNew = !(oldvk && [vk isEqualToString:oldvk]); }
        else { isNew = (times.count==0); }
        if(isNew){ [times addObject:@(now)]; if(times.count>200) [times removeObjectsInRange:NSMakeRange(0,times.count-200)];
            if(vk) row[@"visitKey"]=vk; added++; }
        row[@"times"]=times; row[@"name"]=SWNameOf(it); row[@"avatar"]=SWAvatarOf(it);
        led[key]=row;
    }
    if(led.count>500){
        NSArray *keys=[led.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *a,NSString *b){
            double ta=[led[a][@"times"] lastObject]?[[led[a][@"times"] lastObject] doubleValue]:0;
            double tb=[led[b][@"times"] lastObject]?[[led[b][@"times"] lastObject] doubleValue]:0;
            return ta<tb?NSOrderedAscending:NSOrderedDescending; }];
        for(NSInteger i=0;i<(NSInteger)led.count-500;i++) [led removeObjectForKey:keys[i]];
    }
    SWSaveLedger(led);
    SWLog([NSString stringWithFormat:@"spy ingest src=%@ +%ld total=%lu",src,(long)added,(unsigned long)led.count]);
}
static void SWRecordVisitors(id vc){
    if(!BHSwitchEnabled(BHKeySpyDetect)) return;
    NSTimeInterval now=[[NSDate date] timeIntervalSince1970];
    if(now-gSpyLastRecord<20) return;
    NSArray *arr=nil; @try{ arr=[vc valueForKey:@"visitorArray"]; }@catch(NSException *e){}
    if(![arr isKindOfClass:[NSArray class]]||!arr.count){ SWLog(@"spy record skip empty"); return; }
    gSpyLastRecord=now;
    SWIngestVisitors(arr,@"page");
}
static NSArray *SWSpyRows(void){ // filtered by window/threshold, count desc
    double win=SWI(@"BHSpyWinVal",30)*SWUnitSec(SWI(@"BHSpyWinUnit",2));
    NSInteger thr=MAX(1,SWI(@"BHSpyThreshold",3));
    double now=[[NSDate date] timeIntervalSince1970];
    NSDictionary *led=SWLedger();
    NSMutableArray *rows=[NSMutableArray array];
    for(NSString *key in led){
        NSDictionary *r=led[key]; NSInteger cnt=0; double last=0;
        for(NSNumber *t in r[@"times"]){ if(now-[t doubleValue]<=win){ cnt++; last=MAX(last,[t doubleValue]); } }
        if(cnt>=thr) [rows addObject:@{@"uid":key,@"name":r[@"name"]?:@"",@"avatar":r[@"avatar"]?:@"",
                                        @"count":@(cnt),@"last":@(last),@"total":@(led.count)}];
    }
    [rows sortUsingComparator:^NSComparisonResult(NSDictionary *a,NSDictionary *b){
        return [b[@"count"] compare:a[@"count"]]; }];
    return rows;
}

// ---------- watch list (shell only) ----------
static NSMutableArray *SWWatchList(void){
    id v=SWD(@"BHWatchList127");
    return [v isKindOfClass:[NSArray class]]?[v mutableCopy]:[NSMutableArray array];
}
static BOOL SWWatchHas(NSString *uid){ for(NSDictionary *d in SWWatchList()) if([d[@"uid"] isEqualToString:uid]) return YES; return NO; }
static void SWWatchAdd(NSString *uid,NSString *name,NSString *avatar){
    if(!uid.length||SWWatchHas(uid)) return;
    NSMutableArray *a=SWWatchList();
    [a addObject:@{@"uid":uid,@"name":name?:@"",@"avatar":avatar?:@""}];
    SWSD(@"BHWatchList127",a);
    SWLog([NSString stringWithFormat:@"watch add total=%lu",(unsigned long)a.count]);
}

// ---------- toast ----------
static void SWToast(NSString *msg){
    UIWindow *kw=SWWindow(); if(!kw) return;
    UILabel *l=[[UILabel alloc] initWithFrame:CGRectMake(40,kw.bounds.size.height-180,kw.bounds.size.width-80,36)];
    l.text=msg; l.textAlignment=NSTextAlignmentCenter; l.font=[UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    l.textColor=[UIColor whiteColor]; l.backgroundColor=[[UIColor blackColor] colorWithAlphaComponent:.75];
    l.layer.cornerRadius=18; l.clipsToBounds=YES; l.alpha=0; [kw addSubview:l];
    [UIView animateWithDuration:.22 animations:^{ l.alpha=1; } completion:^(BOOL f){
        [UIView animateWithDuration:.3 delay:1.3 options:0 animations:^{ l.alpha=0; }
                         completion:^(BOOL f2){ [l removeFromSuperview]; }]; }];
}

// ---------- image load ----------
static NSString *SWOrigURL173(NSString *u){ // EXP173 !Head.jpg is lowest thumb; orig server original
    if([u containsString:@"!Head"]) return [[u componentsSeparatedByString:@"!Head"] firstObject];
    return u; }
// EXP174 crash guard (log BHOverlay-d3a6d8db: boot->4s, inflight=8
// saturated, header flood, no exception, no viewer): 173 strip loads
// full originals with NO concurrency cap (album inflight only counts
// JSON fetches) -> dozens of original downloads+decodes at list load
// = jetsam/watchdog. Cap image loads at 4, dedupe same url, never
// full-decode a big original as thumbnail fallback.
static id SW174Lock(void){ static id l=nil; static dispatch_once_t o; dispatch_once(&o,^{ l=[NSObject new]; }); return l; }
static NSMutableArray *g174ImgQ=nil; static NSMutableDictionary *g174ImgWait=nil; static int g174ImgActive=0;
static void SW174ImgPump(void);
static void SWLoadImageQ(UIImageView *iv,NSString *url,NSInteger maxPx){
    if(!url.length) return;
    static NSCache *cache=nil; if(!cache){ cache=[[NSCache alloc] init]; cache.totalCostLimit=32*1024*1024; cache.countLimit=240; } // EXP172 cap
    NSString *ck=[NSString stringWithFormat:@"%@|%ld",url,(long)maxPx]; UIImage *img=[cache objectForKey:ck];
    if(img){ iv.image=img; return; }
    NSURL *u=[NSURL URLWithString:url]; if(!u) return;
    __weak UIImageView *wiv=iv;
    void (^setter)(UIImage*)=^(UIImage *im){ if(!im) return; dispatch_async(dispatch_get_main_queue(),^{
        NSString *cur=objc_getAssociatedObject(wiv,@"swURL");
        if(wiv&&(!cur||[cur isEqualToString:url]||[SWOrigURL173(cur) isEqualToString:SWOrigURL173(url)])) wiv.image=im; }); }; // EXP177 thumb+orig same photo // EXP173 reuse guard; EXP174 no swURL (avatar) still sets
    @synchronized(SW174Lock()){
        if(!g174ImgQ){ g174ImgQ=[NSMutableArray array]; g174ImgWait=[NSMutableDictionary dictionary]; }
        NSMutableArray *waiters=g174ImgWait[ck];
        if(waiters){ [waiters addObject:setter]; return; } // EXP174 dedupe in-flight
        g174ImgWait[ck]=[NSMutableArray arrayWithObject:setter];
        [g174ImgQ addObject:^{
            [[[NSURLSession sharedSession] dataTaskWithURL:u completionHandler:^(NSData *data,NSURLResponse *r,NSError *e){
                UIImage *im=nil;
                if(data){ @try{ CGImageSourceRef src172=CGImageSourceCreateWithData((__bridge CFDataRef)data,NULL);
                    if(src172){ NSDictionary *o172=@{(id)kCGImageSourceCreateThumbnailFromImageAlways:@YES,
                        (id)kCGImageSourceThumbnailMaxPixelSize:@(maxPx),(id)kCGImageSourceCreateThumbnailWithTransform:@YES};
                        CGImageRef cg172=CGImageSourceCreateThumbnailAtIndex(src172,0,(__bridge CFDictionaryRef)o172);
                        if(cg172){ im=[UIImage imageWithCGImage:cg172]; CGImageRelease(cg172); } CFRelease(src172); } }@catch(NSException *e172){}
                    if(!im&&data.length<2*1024*1024) im=[UIImage imageWithData:data]; } // EXP174 big original: no full decode fallback
                if(im) [cache setObject:im forKey:ck cost:(NSUInteger)(im.size.width*im.size.height*4)];
                NSArray *ws=nil; @synchronized(SW174Lock()){ ws=g174ImgWait[ck]; [g174ImgWait removeObjectForKey:ck]; g174ImgActive--; }
                for(void (^w)(UIImage*) in ws) w(im);
                SW174ImgPump();
            }] resume];
        }];
    }
    SW174ImgPump();
}
static void SW174ImgPump(void){
    NSMutableArray *jobs175=[NSMutableArray array]; // EXP175 run jobs outside lock
    @synchronized(SW174Lock()){
        while(g174ImgActive<4 /*EXP177 img gate4 restored, 176 gate2 starved*/&&g174ImgQ.count){ [jobs175 addObject:g174ImgQ.firstObject]; [g174ImgQ removeObjectAtIndex:0]; g174ImgActive++; }
    }
    for(void (^job)(void) in jobs175) job();
}

static void SWLoadImage(UIImageView *iv,NSString *url){ SWLoadImageQ(iv,url,168); }
static void SWLoadStrip173(UIImageView *iv,NSString *url){ SWLoadImageQ(iv,url,224); SWLoadImageQ(iv,SWOrigURL173(url),224); } // EXP177 thumb-first (orig pics !Head form) + orig upgrade; 176 orig-only grey placeholders
// ---------- open profile (route probe) ----------
static void __attribute__((unused)) SWOpenProfile(NSString *uid,NSString *name){
    SWLog([NSString stringWithFormat:@"open profile uidHash=%04lx",(unsigned long)(uid.hash&0xffff)]);
    UIViewController *top=SWTopVC();
    // try common host routes by selector shape; log result, never crash
    NSArray *classes=@[@"BDUserHomePageViewController",@"BDHomePageViewController",@"BDUserProfileViewController"];
    for(NSString *cn in classes){
        Class c=NSClassFromString(cn); if(!c) continue;
        @try{
            id vc=[[c alloc] init];
            for(NSString *k in @[@"uid",@"userId",@"targetUid",@"user_id"]){
                @try{ [vc setValue:uid forKey:k]; }@catch(NSException *e){}
            }
            if([vc isKindOfClass:[UIViewController class]]&&top.navigationController){
                [top.navigationController pushViewController:vc animated:YES];
                SWLog([NSString stringWithFormat:@"open profile via %@",cn]); return;
            }
        }@catch(NSException *e){}
    }
    SWToast([NSString stringWithFormat:@"%@（主页路由待探针）",name?:@""]);
    SWLog(@"open profile no route");
}

// ---------- panels ----------
@interface BHSpyPanel : UIView <UITableViewDataSource,UITableViewDelegate,UITextFieldDelegate>
@property(nonatomic,strong)UITableView *spyTable,*watchTable;
@property(nonatomic,strong)UILabel *spyBadge;
@property(nonatomic,strong)UITextField *winField,*thrField,*gapField;
@property(nonatomic,strong)UIButton *winUnitBtn,*gapUnitBtn;
@property(nonatomic,strong)UILabel *watchBadge;
- (void)refreshWatchTable;
@end
static BHSpyPanel *gPanel=nil;
static BOOL gPanelWanted=NO;
static UILabel *SWLabel(NSString *t,CGFloat size,BOOL bold,UIColor *color){
    UILabel *l=[[UILabel alloc] init]; l.text=t;
    l.font=bold?[UIFont systemFontOfSize:size weight:UIFontWeightHeavy]:[UIFont systemFontOfSize:size];
    l.textColor=color?:[UIColor labelColor]; return l;
}
// ================= 瞅你咋滴 监控引擎 (EXP134) =================
// Evidence(objc_meta 7.50.3):
//  HomeDataProvider -getUserInformationWithUID:success:failure:  (instance, +init)
//  UserProfileData{name, online_state, last_operate, latitude, longitude, status, note}
//  身边 cell user(SearchUsersData/UserBasic){distance, online_state, name}
// 口径: 名字含「已注销」->注销(次+1) / 含「已封禁」->封禁 / 否则变了->改名;
//  位置: 身边 distance -> 主页 lat,lng (一处值变即记, 以面板周期为准);
//  在线态翻转 -> 上下线时间点。仅 BHKeyStalk 开时跑; 关=暂停留名单。
static NSString *SWStalkPath(void){
    NSString *dir=[NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,NSUserDomainMask,YES) firstObject];
    return [dir stringByAppendingPathComponent:@"BHStalkData.plist"];
}
static NSMutableDictionary *SWStalkAll(void){ id d=[NSDictionary dictionaryWithContentsOfFile:SWStalkPath()];
    return [d isKindOfClass:[NSDictionary class]]?[d mutableCopy]:[NSMutableDictionary dictionary]; }
static void SWStalkSave(NSDictionary *d){ [d writeToFile:SWStalkPath() atomically:YES]; }
static NSMutableDictionary *SWStalkRow(NSString *uid){ NSDictionary *all=SWStalkAll(); NSDictionary *r=all[uid];
    return [r isKindOfClass:[NSDictionary class]]?[r mutableCopy]:[NSMutableDictionary dictionary]; }
static void SWStalkSetRow(NSString *uid,NSDictionary *row){ NSMutableDictionary *all=SWStalkAll(); all[uid]=row; SWStalkSave(all); }
static NSString * __attribute__((unused)) SWNumStr(id v){ if([v isKindOfClass:[NSNumber class]]) return [v stringValue]; if([v isKindOfClass:[NSString class]]) return v; return nil; }
static BOOL SWHas(NSString *s,NSString *kw){ return s.length&&[s rangeOfString:kw].location!=NSNotFound; }
static NSTimeInterval SWIntervalSec(void){ NSInteger v=SWI(@"BHWatchGapVal",30),u=SWI(@"BHWatchGapUnit",0);
    NSTimeInterval s=(double)v*SWUnitSec(u); return s<60?60:s; }
static NSString *SWFmtTime(double ts){ if(ts<=0) return @"--";
    NSDateFormatter *df=[[NSDateFormatter alloc] init]; df.dateFormat=@"MM-dd HH:mm";
    return [df stringFromDate:[NSDate dateWithTimeIntervalSince1970:ts]]; }
static void SWStalkPush(NSMutableDictionary *row,NSString *type,NSString *desc){
    NSMutableArray *ev=[row[@"events"] mutableCopy]?:[NSMutableArray array];
    [ev addObject:@{@"t":@([[NSDate date] timeIntervalSince1970]),@"type":type,@"desc":desc?:@""}];
    if(ev.count>200) [ev removeObjectsInRange:NSMakeRange(0,ev.count-200)];
    row[@"events"]=ev; row[@"lastEvent"]=desc?:type; row[@"lastEventTs"]=@([[NSDate date] timeIntervalSince1970]);
}
static NSString *SWStalkStatusText(NSString *uid){
    NSDictionary *r=SWStalkRow(uid); NSString *st=r[@"state"];
    if([st isEqual:@"ban"]) return @"已封禁";
    if([st isEqual:@"cancel"]){ NSInteger c=[r[@"cancelCount"] integerValue]; return c>1?[NSString stringWithFormat:@"已注销×%ld",(long)c]:@"已注销"; }
    id on=r[@"online"]; if(on){ return [on integerValue]==1?@"在线":@"离线"; }
    return @"监控中";
}
static NSString *SWStalkSubText(NSString *uid){
    NSDictionary *r=SWStalkRow(uid); NSString *e=r[@"lastEvent"];
    if(e.length) return [NSString stringWithFormat:@"%@ · %@",e,SWFmtTime([r[@"lastEventTs"] doubleValue])];
    return @"暂无变动";
}
// live capture cache filled from nearby cell / homepage; consumed by cycle
static NSMutableDictionary *gWatchLive=nil;
static void SWLiveNote(NSString *uid,NSDictionary *info){
    if(!uid.length||info.count==0||!BHSwitchEnabled(BHKeyStalk)) return;
    if(!gWatchLive) gWatchLive=[NSMutableDictionary dictionary];
    NSMutableDictionary *cur=[gWatchLive[uid] mutableCopy]?:[NSMutableDictionary dictionary];
    for(NSString *k in info){ id v=info[k]; if(v) cur[k]=v; }
    cur[@"ts"]=@([[NSDate date] timeIntervalSince1970]); gWatchLive[uid]=cur;
}
static void SWProcessSnap(NSString *uid,NSString *wname,NSDictionary *s);
static void SWCaptureUser(id user,NSString *src){
    if(!user||!BHSwitchEnabled(BHKeyStalk)) return;
    long long u=SWUid(user); if(!u) return; NSString *uid=[NSString stringWithFormat:@"%lld",u];
    if(!SWWatchHas(uid)) return;
    NSMutableDictionary *i=[NSMutableDictionary dictionary]; NSString *nm=SWNameOf(user); if(nm.length) i[@"name"]=nm;
    id on=nil; @try{ on=[user valueForKey:@"online_state"]; }@catch(NSException*e){}
    if(on) i[@"online"]=on;
    i[@"src"]=src;
    SWLiveNote(uid,i);
    @try{ SWProcessSnap(uid,nil,i); }@catch(NSException*e){} // 实时: 在线/改名即记; 位置由资料周期取
}
static id SWHomeProvider(void){ static id p=nil; if(p) return p; Class c=objc_getClass("HomeDataProvider"); if(!c) return nil;
    @try{ SEL ss=NSSelectorFromString(@"sharedInstance"); if([c respondsToSelector:ss]) p=((id(*)(id,SEL))objc_msgSend)(c,ss); }@catch(NSException*e){}
    if(!p){ @try{ p=[[c alloc] init]; }@catch(NSException*e){} } return p; }
static void SWFetchProfile(NSString *uid,void(^cb)(id)){
    id p=SWHomeProvider(); SEL s=NSSelectorFromString(@"getUserInformationWithUID:success:failure:");
    if(!p||![p respondsToSelector:s]){ cb(nil); return; }
    id ok=^(id obj){ SWDumpOnce(obj,@"profileFetch"); dispatch_async(dispatch_get_main_queue(),^{ cb(obj); }); };
    id no=^(id err){ SWLog([NSString stringWithFormat:@"stalk profile fail uidHash=%04lx",(unsigned long)(uid.hash&0xffff)]); dispatch_async(dispatch_get_main_queue(),^{ cb(nil); }); };
    @try{ ((void(*)(id,SEL,id,id,id))objc_msgSend)(p,s,uid,ok,no); }
    @catch(NSException*e){ SWLog([NSString stringWithFormat:@"stalk profile exc %@",e.name]); cb(nil); }
}
static void SW193WalkAlbum(id o,int depth,NSMutableArray *out);
// ===== EXP194: 走宿主「用户详情」接口取 album（原版"相册接口"同源）=====
// 证据(hooo 原版日志): [AlbumSniff] URL=https://.../users/<uid>?is_living=false&from=online&is_call=0&is_live_flow=1... key=album(dict pid,url,audit_status)
// 对应宿主方法: UserHTTPRequest -getUserInfoWithUserid:fromSourse:isLiving:isVip:success:failure: (v56@0:8@16@24B32i36@?40@?48)
// 而 HomeDataProvider getUserInformationWithUID 返回 UserInformation(_album=arr0) 不含相册 -> 不可用(193 实测 empty)。
static int g194Inflight=0;
static NSMutableSet *g194Probing=nil;
static NSMutableArray *g194Queue=nil;      // EXP283: waiting uids, never drop
static NSMutableSet *g194Queued=nil;       // EXP283: dedupe queue
static NSMutableDictionary *g194Retry=nil; // EXP283: uid -> attempts (max 3, 4s*attempt backoff)
static void SW194Pump(void);
static void SW194Finish(long long uid){
    if(![NSThread isMainThread]){ dispatch_async(dispatch_get_main_queue(), ^{ SW194Finish(uid); }); return; }
    g194Inflight=MAX(0,g194Inflight-1);
    if(g194Probing) [g194Probing removeObject:@(uid)];
    SW194Pump();
}
static void SW194FetchAlbumPriority(long long uid,BOOL front){
    if(!uid) return;
    if(!BHSwitchEnabled(BHKeyNearbyAlbum)||!SW163FetchOn()) return;
    if([(NSArray*)(gAlbumCache[@(uid)]?:@[]) count]>0) return;
    if(gAlbumEmpty&&[gAlbumEmpty containsObject:@(uid)]) return;
    if(!g194Probing) g194Probing=[NSMutableSet set];
    if([g194Probing containsObject:@(uid)]) return;
    if(!g194Queue) g194Queue=[NSMutableArray array];
    if(!g194Queued) g194Queued=[NSMutableSet set];
    if([g194Queued containsObject:@(uid)]){
        if(front){ // visible row jumps the queue
            for(NSUInteger qi=0;qi<g194Queue.count;qi++) if([g194Queue[qi] longLongValue]==uid){ id it=g194Queue[qi]; [g194Queue removeObjectAtIndex:qi]; [g194Queue insertObject:it atIndex:0]; break; }
        }
        return;
    }
    if(g194Inflight>=(SW284FastOn()?4:2)){
        if(front){ [g194Queue insertObject:@(uid) atIndex:0]; }
        else { [g194Queue addObject:@(uid)]; }
        [g194Queued addObject:@(uid)];
        SWLog([NSString stringWithFormat:@"[Album283] fetch-req n=%lu uidHash=%@ src=album194 state=queue queue=%lu inflight=%d",(unsigned long)g283FetchReq,SW283Hash(uid),(unsigned long)g194Queue.count,g194Inflight]);
        return;
    }
    Class c=objc_getClass("UserHTTPRequest");
    id req=c?((id(*)(id,SEL))objc_msgSend)(c,NSSelectorFromString(@"sharedInstance")):nil;
    SEL sel=NSSelectorFromString(@"getUserInfoWithUserid:fromSourse:isLiving:isVip:success:failure:");
    if(!req||![req respondsToSelector:sel]){
        g283FetchFail++;
        static int nn=0; if(nn++<3) SWLog(@"v194 album-api no selector");
        SWLog([NSString stringWithFormat:@"[Album283] fetch-resp n=%lu uidHash=%@ urls=0 empty=- failCls=no-selector",(unsigned long)g283FetchFail,SW283Hash(uid)]);
        return;
    }
    g194Inflight++; [g194Probing addObject:@(uid)];
    g283FetchReq++;
    SWLog([NSString stringWithFormat:@"[Album283] fetch-req n=%lu uidHash=%@ src=album194 queue=%lu inflight=%d",(unsigned long)g283FetchReq,SW283Hash(uid),(unsigned long)g194Queue.count,g194Inflight]);
    id ok=^(id obj){
        @try{
            NSMutableArray *u=[NSMutableArray array]; if(obj) SW193WalkAlbum(obj,0,u);
            NSMutableArray *uniq=[NSMutableArray array];
            for(NSString *x in u) if(![uniq containsObject:x]) [uniq addObject:x];
            g283FetchOk++;
            SWLog([NSString stringWithFormat:@"[Album283] fetch-resp n=%lu uidHash=%@ urls=%lu empty=%d failCls=-",(unsigned long)g283FetchOk,SW283Hash(uid),(unsigned long)uniq.count,(int)(uniq.count==0)]);
            if(uniq.count){ SWAlbumStore160(uid,uniq,@"album194");
                SWLog([NSString stringWithFormat:@"v194 album-api uidHash=%04llx urls=%lu cls=%@ tag=076ALBUMCITY194",(uid&0xffff),(unsigned long)uniq.count,NSStringFromClass([obj class])]); }
            else { // truly empty from host detail API -> negative cache (open profile later merges & clears)
                g283FetchEmpty++;
                if(!gAlbumEmpty) gAlbumEmpty=[NSMutableSet set];
                [gAlbumEmpty addObject:@(uid)]; SW164MarkTrueEmpty(uid); SW163MarkDirty();
                static int ne=0; if(ne++<8) SWLog([NSString stringWithFormat:@"v194 album-api empty uidHash=%04llx cls=%@ tag=076ALBUMCITY194",(uid&0xffff),obj?NSStringFromClass([obj class]):@"nil"]); }
            if(g194Retry) [g194Retry removeObjectForKey:@(uid)];
        }@catch(NSException *e){ g283FetchFail++; }
        SW194Finish(uid);
    };
    id no=^(id err){
        g283FetchFail++;
        NSString *fc=err?NSStringFromClass([err class]):@"nil";
        SWLog([NSString stringWithFormat:@"[Album283] fetch-resp n=%lu uidHash=%@ urls=0 empty=- failCls=%@",(unsigned long)g283FetchFail,SW283Hash(uid),fc]);
        static int nf=0; if(nf++<5) SWLog([NSString stringWithFormat:@"v194 album-api fail cls=%@ tag=076ALBUMCITY194",fc]);
        if(!g194Retry) g194Retry=[NSMutableDictionary dictionary];
        int n=[[g194Retry objectForKey:@(uid)] intValue]+1; g194Retry[@(uid)]=@(n);
        if(n<=3){
            SWLog([NSString stringWithFormat:@"[Album283] fetch-retry n=%d uidHash=%@ delay=%d",n,SW283Hash(uid),4*n]);
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(4.0*n*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ SW194FetchAlbumPriority(uid,NO); });
        }
        SW194Finish(uid);
    };
    @try{ ((void(*)(id,SEL,id,id,BOOL,int,id,id))objc_msgSend)(req,sel,[NSString stringWithFormat:@"%lld",uid],@"online",NO,0,ok,no); }
    @catch(NSException *e){ g283FetchFail++; SWLog([NSString stringWithFormat:@"[Album283] fetch-resp n=%lu uidHash=%@ urls=0 empty=- failCls=exc-%@",(unsigned long)g283FetchFail,SW283Hash(uid),e.name]); SW194Finish(uid); }
}
static void SW194FetchAlbum(long long uid){ SW194FetchAlbumPriority(uid,NO); }
static void SW194Pump(void){
    int maxN=SW284FastOn()?4:2;
    if(!g194Queue||!g194Queue.count||g194Inflight>=maxN) return;
    NSMutableArray *jobs=[NSMutableArray array];
    while(g194Queue.count&&g194Inflight<maxN){
        NSNumber *n=g194Queue.firstObject; [g194Queue removeObjectAtIndex:0];
        if(g194Queued) [g194Queued removeObject:n];
        [jobs addObject:n];
        g194Inflight++; // reserve slot; actual function may fail early, then finish
    }
    for(NSNumber *n in jobs){
        g194Inflight--; // hand slot to SW194FetchAlbumPriority; it increments if it sends
        SW194FetchAlbumPriority([n longLongValue],NO);
    }
}

// ===== EXP193: 后台逐个"访问用户"取相册(走宿主签名接口, 修 -1005) =====
// 证据: 原版 AlbumSniff 第三类 = profile 回包 key=album(dict: pid,url,audit_status)。
// 我们自建 photowall 请求因缺签名 -> 84/84 http=0 (-1005/-999)。改用 EXP134 已验证的
// HomeDataProvider -getUserInformationWithUID:success:failure: (宿主签名) 取 profile album。
static int g193Inflight=0;
static NSMutableSet *g193Probing=nil;
static void SW193WalkAlbum(id o,int depth,NSMutableArray *out){
    if(!o||depth>6) return;
    if([o isKindOfClass:[NSDictionary class]]){
        NSDictionary *d=o; id a=d[@"album"];
        if([a isKindOfClass:[NSArray class]]){
            for(id e in (NSArray*)a){ if([e isKindOfClass:[NSDictionary class]]&&[e[@"url"] isKindOfClass:[NSString class]]&&[((NSString*)e[@"url"]) hasPrefix:@"http"]) [out addObject:e[@"url"]]; }
        }
        for(id k in d) SW193WalkAlbum(d[k],depth+1,out);
    } else if([o isKindOfClass:[NSArray class]]){
        for(id e in (NSArray*)o) SW193WalkAlbum(e,depth+1,out);
    }
}
static void __attribute__((unused)) SW193FetchProfileAlbum(long long uid){
    if(!uid) return;
    if(!BHSwitchEnabled(BHKeyNearbyAlbum)||!SW163FetchOn()) return;
    if([(NSArray*)(gAlbumCache[@(uid)]?:@[]) count]>0) return;
    if(!g193Probing) g193Probing=[NSMutableSet set];
    if([g193Probing containsObject:@(uid)]) return;
    if(g193Inflight>=2) return;
    g193Inflight++; [g193Probing addObject:@(uid)];
    SWFetchProfile([NSString stringWithFormat:@"%lld",uid], ^(id obj){
        @try{
            NSMutableArray *u=[NSMutableArray array];
            if(obj) SW193WalkAlbum(obj,0,u);
            NSMutableArray *uniq=[NSMutableArray array];
            for(NSString *x in u) if(![uniq containsObject:x]) [uniq addObject:x];
            if(uniq.count){ SWAlbumStore160(uid,uniq,@"profile193");
                SWLog([NSString stringWithFormat:@"v193 profile-album uidHash=%04llx urls=%lu tag=076ALBUMCITY193",(uid&0xffff),(unsigned long)uniq.count]); }
            else { static int ne=0; if(ne++<8) SWLog([NSString stringWithFormat:@"v193 profile-album empty uidHash=%04llx obj=%d tag=076ALBUMCITY193",(uid&0xffff),obj?1:0]); }
        }@catch(NSException *e){}
        g193Inflight=MAX(0,g193Inflight-1); [g193Probing removeObject:@(uid)];
    });
}
static NSDictionary *SWSnapFromLive(NSString *uid,NSString *fallbackName){
    NSDictionary *live=gWatchLive[uid]; if(!live) return nil;
    if(!live[@"pos"]) return nil;
    double now=[[NSDate date] timeIntervalSince1970];
    if(now-[live[@"ts"] doubleValue] > MAX(SWIntervalSec()*2,300)) return nil;
    NSMutableDictionary *s=[NSMutableDictionary dictionary];
    s[@"name"]=live[@"name"]?:fallbackName?:@""; s[@"online"]=live[@"online"]?:@(-1);
    s[@"pos"]=live[@"pos"]; s[@"src"]=live[@"src"]?:@"nearby"; return s;
}
static void SWProcessSnap(NSString *uid,NSString *wname,NSDictionary *s){
    if(!s) return; NSMutableDictionary *row=SWStalkRow(uid); BOOL dirty=NO;
    NSString *nn=s[@"name"]?:@""; if(!nn.length) nn=wname?:@"";
    NSString *on=row[@"name"]; NSString *stat=s[@"status"];
    if(SWHas(nn,@"已注销")||SWHas(stat,@"已注销")){
        if(!(SWHas(on,@"已注销")||[row[@"state"] isEqual:@"cancel"])){ NSInteger c=[row[@"cancelCount"] integerValue]+1;
            row[@"cancelCount"]=@(c); row[@"state"]=@"cancel"; SWStalkPush(row,@"cancel",[NSString stringWithFormat:@"注销（第%ld次）",(long)c]); dirty=YES; }
    } else if(SWHas(nn,@"已封禁")||SWHas(stat,@"已封禁")){
        if(!(SWHas(on,@"已封禁")||[row[@"state"] isEqual:@"ban"])){ row[@"state"]=@"ban"; SWStalkPush(row,@"ban",@"已封禁"); dirty=YES; }
    } else if(on.length&&nn.length&&![nn isEqualToString:on]){
        SWStalkPush(row,@"rename",[NSString stringWithFormat:@"改名:%@→%@",on,nn]); dirty=YES;
    }
    if(nn.length && ![nn isEqualToString:(row[@"name"]?:@"")]){ row[@"name"]=nn; dirty=YES; }
    NSInteger no=[s[@"online"] integerValue];
    if(no>=0){
        if(!row[@"online"]){ row[@"online"]=@(no); dirty=YES; }
        else if(no!=[row[@"online"] integerValue]){ SWStalkPush(row,no==1?@"online":@"offline",no==1?@"上线":@"下线"); row[@"online"]=@(no); dirty=YES; }
    }
    NSString *np=s[@"pos"],*op=row[@"pos"];
    if(np.length){
        if(op.length && ![np isEqualToString:op]){ NSString *h=s[@"posHuman"]?:np; SWStalkPush(row,@"move",[NSString stringWithFormat:@"位置:%@",h]); dirty=YES; }
        if(![np isEqualToString:(op?:@"")]){ row[@"pos"]=np; row[@"posHuman"]=s[@"posHuman"]?:@""; row[@"posSrc"]=s[@"src"]?:@""; dirty=YES; }
    }
    if(dirty){ row[@"uid"]=uid; row[@"lastCheck"]=@([[NSDate date] timeIntervalSince1970]); SWStalkSetRow(uid,row);
        SWLog([NSString stringWithFormat:@"stalk uidHash=%04lx nm=%@ ev=%lu pos=%@ src=%@",(unsigned long)(uid.hash&0xffff),nn,(unsigned long)[(NSArray*)(row[@"events"]?:@[]) count],row[@"pos"]?:@"-",s[@"src"]?:@"-"]); }
}
static NSString *SWCoordStr(id la,id lo){ if(!la||!lo) return nil; double a=[la doubleValue],b=[lo doubleValue]; if(a==0&&b==0) return nil; return [NSString stringWithFormat:@"c:%.5f,%.5f",a,b]; }
static NSString *SWFindCoordsD(id o,int depth){
    if(!o||depth>5) return nil;
    if([o isKindOfClass:[NSDictionary class]]){ NSDictionary *d=(NSDictionary*)o;
        NSString *c=SWCoordStr(d[@"latitude"]?:d[@"lat"], d[@"longitude"]?:d[@"lng"]?:d[@"lon"]); if(c) return c;
        for(id v in [d allValues]){ NSString *r=SWFindCoordsD(v,depth+1); if(r) return r; } return nil; }
    id la=nil,lo=nil; @try{ la=[o valueForKey:@"latitude"]; lo=[o valueForKey:@"longitude"]; }@catch(NSException*e){}
    NSString *c=SWCoordStr(la,lo); if(c) return c;
    @try{ for(Class cl=[o class]; cl&&cl!=[NSObject class]; cl=class_getSuperclass(cl)){
        unsigned int n=0; Ivar *list=class_copyIvarList(cl,&n); if(!list) continue;
        for(unsigned int i=0;i<n;i++){ const char *te=ivar_getTypeEncoding(list[i]); if(!te||te[0]!='@') continue;
            id v=nil; @try{ v=object_getIvar(o,list[i]); }@catch(NSException*e){}
            if(!v||[v isKindOfClass:[NSString class]]||[v isKindOfClass:[NSNumber class]]) continue;
            NSString *r=SWFindCoordsD(v,depth+1); if(r){ free(list); return r; } }
        free(list); } }@catch(NSException*e){}
    return nil;
}
static NSString *SWFindCoords(id o){ return SWFindCoordsD(o,0); }
static id SWHTTPShared(void){ static id p=nil; if(p) return p; Class c=objc_getClass("UserHTTPRequest");
    @try{ SEL ss=NSSelectorFromString(@"sharedInstance"); if([c respondsToSelector:ss]) p=((id(*)(id,SEL))objc_msgSend)(c,ss); }@catch(NSException*e){} return p; }
static NSArray *SWFindVisitorArrayD(id o,int depth){
    if(!o||depth>6) return nil;
    if([o isKindOfClass:[NSArray class]]){ NSArray *a=(NSArray*)o;
        if(a.count){ long long u=0; @try{ u=SWUid(a.firstObject); }@catch(NSException*e){} if(u>0) return a; } return nil; }
    if([o isKindOfClass:[NSDictionary class]]){ NSDictionary *d=(NSDictionary*)o;
        for(NSString *k in @[@"visitors",@"list",@"data",@"items",@"users",@"array",@"visitorArray"]){ NSArray *r=SWFindVisitorArrayD(d[k],depth+1); if(r) return r; }
        for(id v in [d allValues]){ NSArray *r=SWFindVisitorArrayD(v,depth+1); if(r) return r; } return nil; }
    @try{ for(Class c=[o class]; c&&c!=[NSObject class]; c=class_getSuperclass(c)){
        unsigned int n=0; Ivar *list=class_copyIvarList(c,&n); if(!list) continue;
        for(unsigned int i=0;i<n;i++){ const char *te=ivar_getTypeEncoding(list[i]); if(!te||te[0]!='@') continue;
            id v=nil; @try{ v=object_getIvar(o,list[i]); }@catch(NSException*e){}
            if(!v) continue; NSArray *r=SWFindVisitorArrayD(v,depth+1); if(r){ free(list); return r; } }
        free(list); } }@catch(NSException*e){}
    return nil;
}
static double gLastVisitorPoll=0;
static void SWFetchVisitorsBG(void){
    if(!BHSwitchEnabled(BHKeySpyDetect)) return;
    double now=[[NSDate date] timeIntervalSince1970];
    if(gLastVisitorPoll>0 && now-gLastVisitorPoll<30) return;
    gLastVisitorPoll=now;
    id p=SWHTTPShared(); if(!p) return;
    SEL s=NSSelectorFromString(@"getMyVisitorsByPage:success:failure:");
    if(![p respondsToSelector:s]){ SWLog(@"spy bg no api"); return; }
    for(unsigned long page=0; page<2; page++){
        id ok=^(id resp){ NSArray *arr=SWFindVisitorArrayD(resp,0);
            if(arr.count){ dispatch_async(dispatch_get_main_queue(),^{ SWIngestVisitors(arr,@"bg"); }); }
            else { SWDumpOnce(resp,@"visitorResp"); } };
        id no=^(id err){ SWLog([NSString stringWithFormat:@"spy bg fail page=%lu",(unsigned long)page]); };
        @try{ ((void(*)(id,SEL,unsigned long,id,id))objc_msgSend)(p,s,page,ok,no); }
        @catch(NSException*e){ SWLog([NSString stringWithFormat:@"spy bg exc %@",e.name]); break; }
    }
}
static double SWParseKm(NSString *s,BOOL *ok){
    if(ok)*ok=NO;
    if(![s isKindOfClass:[NSString class]]||!s.length) return 0;
    NSString *t=[[s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] lowercaseString];
    NSRange kr=[t rangeOfString:@"km"];
    if(kr.location!=NSNotFound){ NSString *num=[t substringToIndex:kr.location]; num=[num stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]; if(ok)*ok=YES; return [num doubleValue]; }
    NSCharacterSet *nz=[NSCharacterSet characterSetWithCharactersInString:@"0123456789."];
    if([[t stringByTrimmingCharactersInSet:nz] length]==0){ if(ok)*ok=YES; return [t doubleValue]; }
    return 0;
}
static NSString *SWPosFromProfile(id obj,NSString **human){
    NSString *coord=SWFindCoords(obj);
    if(coord){ if(human)*human=coord; return coord; }
    id ploc=nil,pip=nil; @try{ ploc=[obj valueForKey:@"location"]; }@catch(NSException*e){}
    @try{ pip=[obj valueForKey:@"ip_location"]; }@catch(NSException*e){}
    NSString *locStr=[ploc isKindOfClass:[NSString class]]?ploc:@"";
    NSString *ipStr=[pip isKindOfClass:[NSString class]]?pip:@"";
    BOOL kok=NO; double km=SWParseKm(locStr,&kok);
    if(kok){ if(human)*human=[NSString stringWithFormat:@"%.2fkm %@",km,ipStr]; return [NSString stringWithFormat:@"k%.1f|%@",km,ipStr]; }
    if(locStr.length){ if(human)*human=[NSString stringWithFormat:@"%@ %@",locStr,ipStr]; return [NSString stringWithFormat:@"p:%@|%@",locStr,ipStr]; }
    if(ipStr.length){ if(human)*human=ipStr; return [NSString stringWithFormat:@"ip:%@",ipStr]; }
    return nil;
}
static void SWProcessUid(NSString *uid,NSString *wname){
    NSDictionary *live=SWSnapFromLive(uid,wname);
    if(live){ SWProcessSnap(uid,wname,live); return; }
    SWFetchProfile(uid,^(id obj){
        if(!obj){ return; }
        NSMutableDictionary *s=[NSMutableDictionary dictionary];
        NSString *nm=SWStr(obj,@[@"name",@"nick_name",@"nickname"]); if(!nm.length) nm=SWNameOf(obj);
        s[@"name"]=nm?:wname?:@"";
        id on=nil,st=nil; @try{ on=[obj valueForKey:@"online_state"]; }@catch(NSException*e){}
        @try{ st=[obj valueForKey:@"status"]; }@catch(NSException*e){}
        if(on) s[@"online"]=on;
        if([st isKindOfClass:[NSString class]]&&[st length]) s[@"status"]=st;
        NSString *human=nil; NSString *pose=SWPosFromProfile(obj,&human);
        if(pose){ s[@"pos"]=pose; s[@"posHuman"]=human?:@""; }
        SWLog([NSString stringWithFormat:@"stalk profile uidHash=%04lx pos=%@ human=%@",(unsigned long)(uid.hash&0xffff),pose?:@"-",human?:@"-"]);
        s[@"src"]=@"home";
        SWProcessSnap(uid,wname,s);
    });
}
static double gLastCycle=0;
static void SWWatchTick(void){
    if(!BHSwitchEnabled(BHKeyStalk)) return;
    double now=[[NSDate date] timeIntervalSince1970];
    if(gLastCycle>0 && now-gLastCycle<SWIntervalSec()) return;
    NSArray *list=SWWatchList(); if(!list.count) return;
    gLastCycle=now;
    SWLog([NSString stringWithFormat:@"stalk cycle start n=%lu gap=%.0f",(unsigned long)list.count,SWIntervalSec()]);
    for(NSDictionary *it in list){ NSString *uid=it[@"uid"]; if(uid.length) SWProcessUid(uid,it[@"name"]); }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(1.2*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ if(gPanel) [gPanel refreshWatchTable]; });
}
// history floating window (glass, same material as panel); only from tapping a watch row
static void SWOpenUserHome(NSString *uid,NSString *name){
    if(!uid.length) return;
    Class c=objc_getClass("BDHomeViewController"); SEL sel=NSSelectorFromString(@"homeViewControllerWithUserId:userInfo:");
    UIViewController *top=SWTopVC();
    @try{
        if(c && [c respondsToSelector:sel]){
            id vc=((id(*)(id,SEL,id,id))objc_msgSend)(c,sel,uid,nil);
            if(![vc isKindOfClass:[UIViewController class]]){ id vc2=((id(*)(id,SEL,id,id))objc_msgSend)(c,sel,@([uid longLongValue]),nil); if([vc2 isKindOfClass:[UIViewController class]]) vc=vc2; }
            if([vc isKindOfClass:[UIViewController class]]){
                UINavigationController *nav=top.navigationController;
                if(nav){ [nav pushViewController:(UIViewController*)vc animated:YES]; SWLog([NSString stringWithFormat:@"open home pushed uidHash=%04lx",(unsigned long)(uid.hash&0xffff)]); return; }
                if(top){ [top presentViewController:(UIViewController*)vc animated:YES completion:nil]; SWLog(@"open home presented"); return; }
            }
        }
    }@catch(NSException*e){ SWLog([NSString stringWithFormat:@"open home exc %@",e.name]); }
    SWToast(@"主页打开失败"); SWLog(@"open home fail");
}
@interface SWWatchHist : NSObject @end
@implementation SWWatchHist
+ (void)close:(UIButton*)b{ UIView *ov=objc_getAssociatedObject(b,@"swOv");
    [UIView animateWithDuration:.22 animations:^{ ov.alpha=0; } completion:^(BOOL f){ [ov removeFromSuperview]; }]; }
+ (void)bgTap:(UITapGestureRecognizer*)g{ UIView *ov=g.view; UIView *card=objc_getAssociatedObject(ov,@"swCard");
    if(card&&CGRectContainsPoint(card.frame,[g locationInView:ov])) return;
    [UIView animateWithDuration:.22 animations:^{ ov.alpha=0; } completion:^(BOOL f){ [ov removeFromSuperview]; }]; }
+ (void)titleTap:(UITapGestureRecognizer*)g{ NSString *uid=objc_getAssociatedObject(g.view,@"swHuid"); NSString *nm=objc_getAssociatedObject(g.view,@"swHName"); UIView *ov=objc_getAssociatedObject(g.view,@"swOv");
    if(ov){ [UIView animateWithDuration:.15 animations:^{ ov.alpha=0; } completion:^(BOOL f){ [ov removeFromSuperview]; }]; }
    if(gPanel){ [gPanel removeFromSuperview]; gPanel=nil; } // 进主页前收起面板
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(.16*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ SWOpenUserHome(uid,nm); }); }
@end
static void SWShowGlassTimeline(NSString *title,NSString *subtitle,NSArray *lines,NSString *uid){
    UIWindow *kw=SWWindow(); if(!kw) return;
    for(UIView *v in kw.subviews) if(v.tag==13401) [v removeFromSuperview];
    CGFloat cw=MIN(320.0,kw.bounds.size.width-32), ch=MIN(460.0,kw.bounds.size.height-120);
    UIView *ov=[[UIView alloc] initWithFrame:kw.bounds]; ov.backgroundColor=[UIColor clearColor]; ov.tag=13401;
    UIView *card=[[UIView alloc] initWithFrame:CGRectMake((kw.bounds.size.width-cw)/2,(kw.bounds.size.height-ch)/2,cw,ch)];
    card.backgroundColor=[UIColor clearColor]; card.layer.cornerRadius=38; card.layer.cornerCurve=kCACornerCurveContinuous;
    card.layer.shadowColor=[UIColor colorWithRed:0.06 green:0.12 blue:0.27 alpha:1].CGColor; card.layer.shadowOpacity=.42; card.layer.shadowOffset=CGSizeMake(0,22); card.layer.shadowRadius=44;
    NSString *gm=nil; UIView *glass=BHVLocMakeGlass(38,&gm); glass.frame=card.bounds; glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; glass.userInteractionEnabled=NO; [card addSubview:glass];
    for(CALayer *l in glass.layer.sublayers) if([l.name isEqualToString:@"bhvReflect"]||[l.name isEqualToString:@"bhvTintGrad"]) l.frame=glass.bounds;
    BHVLocApplyEdgeFringe(card,38);
    UILabel *t=SWLabel(uid.length?[NSString stringWithFormat:@"%@  ›",title?:@""]:(title?:@""),17,YES,nil); t.font=[UIFont systemFontOfSize:17 weight:UIFontWeightBold]; t.frame=CGRectMake(18,16,cw-70,26); BHVLocApplyTextShadow(t); [card addSubview:t];
    if(uid.length){ t.userInteractionEnabled=YES; objc_setAssociatedObject(t,@"swHuid",uid,OBJC_ASSOCIATION_RETAIN_NONATOMIC); objc_setAssociatedObject(t,@"swHName",title?:@"",OBJC_ASSOCIATION_RETAIN_NONATOMIC); objc_setAssociatedObject(t,@"swOv",ov,OBJC_ASSOCIATION_RETAIN_NONATOMIC); [t addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[SWWatchHist class] action:@selector(titleTap:)]]; }
    UILabel *st=SWLabel(subtitle?:@"",11,YES,[UIColor secondaryLabelColor]); st.frame=CGRectMake(18,42,cw-36,16); BHVLocApplyTextShadow(st); [card addSubview:st];
    UIButton *x=[UIButton buttonWithType:UIButtonTypeSystem]; x.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.22]; x.layer.cornerRadius=17; x.layer.cornerCurve=kCACornerCurveContinuous; x.layer.borderWidth=1; x.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:.85].CGColor; UIImage *xi=[UIImage systemImageNamed:@"xmark"]; if(xi)[x setImage:xi forState:UIControlStateNormal]; else [x setTitle:@"✕" forState:UIControlStateNormal]; x.tintColor=[UIColor labelColor]; x.frame=CGRectMake(cw-16-34,12,34,34); objc_setAssociatedObject(x,@"swOv",ov,OBJC_ASSOCIATION_RETAIN_NONATOMIC); [x addTarget:[SWWatchHist class] action:@selector(close:) forControlEvents:UIControlEventTouchUpInside]; [card addSubview:x];
    UIScrollView *sv=[[UIScrollView alloc] initWithFrame:CGRectMake(14,66,cw-28,ch-66-14)]; sv.showsVerticalScrollIndicator=YES; [card addSubview:sv];
    if(!lines.count){ UILabel *e=SWLabel(@"暂无记录",11,NO,[UIColor secondaryLabelColor]); e.frame=CGRectMake(0,20,cw-28,20); e.textAlignment=NSTextAlignmentCenter; [sv addSubview:e]; }
    CGFloat y=0;
    for(NSString *ln in lines){ UILabel *row=SWLabel(ln,12,NO,nil); row.numberOfLines=2; row.frame=CGRectMake(2,y,cw-32,20); BHVLocApplyTextShadow(row); [sv addSubview:row]; y+=24; }
    sv.contentSize=CGSizeMake(cw-28,MAX(y,40));
    [ov addSubview:card];
    UITapGestureRecognizer *bg=[[UITapGestureRecognizer alloc] initWithTarget:[SWWatchHist class] action:@selector(bgTap:)];
    bg.cancelsTouchesInView=NO; [ov addGestureRecognizer:bg]; objc_setAssociatedObject(ov,@"swCard",card,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [kw addSubview:ov];
    card.transform=CGAffineTransformMakeScale(.94,.94); card.alpha=0;
    [UIView animateWithDuration:.42 delay:0 usingSpringWithDamping:.88 initialSpringVelocity:.25 options:UIViewAnimationOptionCurveEaseOut|UIViewAnimationOptionBeginFromCurrentState animations:^{ card.transform=CGAffineTransformIdentity; card.alpha=1; } completion:^(BOOL f){ BHVLocSweepOnce(card); }];
}
static void SWShowWatchHistory(NSString *uid,NSString *name){
    NSDictionary *r=SWStalkRow(uid); NSArray *ev=[r[@"events"] isKindOfClass:[NSArray class]]?r[@"events"]:@[];
    NSMutableArray *lines=[NSMutableArray array];
    for(NSInteger i=(NSInteger)ev.count-1;i>=0;i--){ NSDictionary *e=ev[i];
        [lines addObject:[NSString stringWithFormat:@"%@  %@",SWFmtTime([e[@"t"] doubleValue]),e[@"desc"]?:e[@"type"]?:@""]]; }
    SWShowGlassTimeline(name?:@"用户",SWStalkStatusText(uid),lines,uid);
    SWLog([NSString stringWithFormat:@"stalk history open uidHash=%04lx ev=%lu",(unsigned long)(uid.hash&0xffff),(unsigned long)ev.count]);
}
static void SWShowSpyHistory(NSString *uid,NSString *name){
    NSDictionary *led=SWLedger(); NSDictionary *r=[led[uid] isKindOfClass:[NSDictionary class]]?led[uid]:nil;
    NSArray *times=[r[@"times"] isKindOfClass:[NSArray class]]?r[@"times"]:@[];
    NSMutableArray *lines=[NSMutableArray array]; NSInteger n=times.count;
    for(NSInteger i=n-1;i>=0;i--){ double ts=[times[i] doubleValue];
        [lines addObject:[NSString stringWithFormat:@"第%ld次访问 · %@",(long)(i+1),SWFmtTime(ts)]]; }
    NSString *sub=[NSString stringWithFormat:@"共访问 %ld 次",(long)n];
    SWShowGlassTimeline(name?:@"用户",sub,lines,uid);
    SWLog([NSString stringWithFormat:@"spy history open uidHash=%04lx n=%ld",(unsigned long)(uid.hash&0xffff),(long)n]);
}

@implementation BHSpyPanel
- (instancetype)initWithFrame:(CGRect)f{
    if(self=[super initWithFrame:f]){
        self.backgroundColor=[UIColor clearColor]; // EXP129 dim alpha0 like virtual panel
        UITapGestureRecognizer *tap=[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(bgTap:)];
        [self addGestureRecognizer:tap];
        CGFloat W=f.size.width, cardW=332; if(cardW>W-32) cardW=W-32; // EXP130 = virtual cardW
        CGFloat x=(W-cardW)/2;
        CGFloat spyRows=MIN((NSInteger)3,(NSInteger)SWSpyRows().count);
        CGFloat watchRows=MIN((NSInteger)3,(NSInteger)SWWatchList().count);
        CGFloat spyTableH=spyRows?spyRows*38:56, watchTableH=watchRows?watchRows*38:56;
        CGFloat spyH=116+spyTableH+72, watchH=116+watchTableH+72; // EXP131 switch in title row, no dup row
        CGFloat top=MAX(60,(f.size.height-spyH-watchH-12)/2);
        UIView *spy=[self card:CGRectMake(x,top,cardW,spyH) title:@"你瞅啥？" badge:@""
                        switchOn:BHSwitchEnabled(BHKeySpyDetect) sel:@selector(spySwitch:)];
        UIView *watch=[self card:CGRectMake(x,top+spyH+12,cardW,watchH) title:@"瞅你咋滴！" badge:(BHSwitchEnabled(BHKeyStalk)?@"监控中":@"未开启")
                        switchOn:BHSwitchEnabled(BHKeyStalk) sel:@selector(watchSwitch:)];
        // spy controls
        _spyBadge=(UILabel*)[spy viewWithTag:900];
        _watchBadge=(UILabel*)[watch viewWithTag:900];
        UILabel *sub=SWLabel(@"高频访问你的人进名单 · 次数降序",11,NO,[UIColor secondaryLabelColor]);
        sub.frame=CGRectMake(16,46,cardW-32,16); [spy addSubview:sub];
        [self settingRow:spy y:70 text:@"统计窗口" field:&_winField val:SWI(@"BHSpyWinVal",30)
                    unitBtn:&_winUnitBtn unit:SWI(@"BHSpyWinUnit",2) unitSel:@selector(winUnitTap)
                    tail:@"内访问 ≥" field2:&_thrField val2:SWI(@"BHSpyThreshold",3) tail2:@"次才算"];
        _spyTable=[self table:CGRectMake(8,116,cardW-16,spyTableH)]; if(!spyRows)[spy addSubview:[self emptyLabel:128 width:cardW text:@"暂无可疑名单"]]; [spy addSubview:_spyTable];
        UIButton *clear=[self bottomBtn:CGRectMake(16,116+spyTableH+10,cardW-32,46) title:@"一键清空" sel:@selector(clearSpy)];
        [spy addSubview:clear];
        // watch controls
        UILabel *wsub=SWLabel(@"名单监控 · 轮询 位置/上下线/改名注销",11,NO,[UIColor secondaryLabelColor]);
        wsub.frame=CGRectMake(16,46,cardW-32,16); [watch addSubview:wsub];
        [self settingRow:watch y:70 text:@"访问间隔" field:&_gapField val:SWI(@"BHWatchGapVal",30)
                    unitBtn:&_gapUnitBtn unit:SWI(@"BHWatchGapUnit",0) unitSel:@selector(gapUnitTap)
                    tail:@"" field2:NULL val2:0 tail2:nil];
        _watchTable=[self table:CGRectMake(8,116,cardW-16,watchTableH)]; if(!watchRows)[watch addSubview:[self emptyLabel:128 width:cardW text:@"名单为空 · 长按头像添加"]]; [watch addSubview:_watchTable];
        UIButton *add=[self bottomBtn:CGRectMake(16,116+watchTableH+10,cardW-32,46) title:@"＋ 长按头像添加用户" sel:@selector(addHint)];
        [watch addSubview:add];
        [self enter:spy delay:0]; [self enter:watch delay:.09];
        [self refreshBadge];
    }
    return self;
}
- (UILabel*)emptyLabel:(CGFloat)y width:(CGFloat)w text:(NSString*)t{
    UILabel *l=SWLabel(t,11,NO,[UIColor secondaryLabelColor]);
    l.textAlignment=NSTextAlignmentCenter; l.frame=CGRectMake(16,y,w-32,22); return l;
}
- (UIView*)card:(CGRect)fr title:(NSString*)title badge:(NSString*)badge switchOn:(BOOL)on sel:(SEL)sel{
    // EXP129 same structure as virtual panel: clear card, glass subview
    // (frame=bounds, autoresizing), fringe on card, water on top.
    UIView *card=[[UIView alloc] initWithFrame:fr];
    card.backgroundColor=[UIColor clearColor];
    card.layer.cornerRadius=38; card.layer.cornerCurve=kCACornerCurveContinuous; // EXP130 = virtual radius
    card.layer.shadowColor=[UIColor colorWithRed:0.06 green:0.12 blue:0.27 alpha:1].CGColor;
    card.layer.shadowOpacity=0.42; card.layer.shadowOffset=CGSizeMake(0,22); card.layer.shadowRadius=44;
    NSString *gm=nil; UIView *glass=BHVLocMakeGlass(38,&gm);
    glass.frame=card.bounds;
    glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    glass.userInteractionEnabled=NO;
    [card addSubview:glass];
    // EXP130 root cause: glass gradient layers are born 332x410; virtual
    // layoutCard resizes bhvTintGrad/bhvReflect to bounds, spy never did.
    for(CALayer *l in glass.layer.sublayers)
        if([l.name isEqualToString:@"bhvReflect"]||[l.name isEqualToString:@"bhvTintGrad"])
            l.frame=glass.bounds;
    BHVLocApplyEdgeFringe(card,38);
    SWLog([NSString stringWithFormat:@"panel card glass=%@",gm?:@"none"]);
    UILabel *t=SWLabel(title,18,YES,nil); // EXP130 virtual title 18 Bold @16,14 h28
    t.font=[UIFont systemFontOfSize:18 weight:UIFontWeightBold];
    CGFloat tw=[title sizeWithAttributes:@{NSFontAttributeName:t.font}].width+4;
    t.frame=CGRectMake(16,14,tw,28); BHVLocApplyTextShadow(t); [card addSubview:t];
    // EXP131 switch right of title (dad), no duplicate name row below
    __weak typeof(self) ws=self;
    UIControl *tsw=BHVLocMakeGlassSwitch(on,^(BOOL v){
        UISwitch *fake=[[UISwitch alloc] init]; fake.on=v;
        ((void(*)(id,SEL,id))objc_msgSend)(ws,sel,fake);
    },^{ UIView *w=[card viewWithTag:13001];
         if(w) BHVLocWaterRipple(w,CGPointMake(16+tw+8+27,28),4); });
    tsw.frame=CGRectMake(16+tw+8,12,54,32); [card addSubview:tsw];
    UILabel *b=SWLabel(badge,11,YES,[UIColor secondaryLabelColor]);
    b.tag=900; b.textAlignment=NSTextAlignmentRight;
    b.frame=CGRectMake(fr.size.width-16-34-104,19,100,18); BHVLocApplyTextShadow(b); [card addSubview:b];
    UIButton *x=[UIButton buttonWithType:UIButtonTypeSystem]; // virtual roundIconBtn exact
    x.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:0.22];
    x.layer.cornerRadius=17; x.layer.cornerCurve=kCACornerCurveContinuous;
    x.layer.borderWidth=1.0;
    x.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.85].CGColor;
    UIImage *xi=[UIImage systemImageNamed:@"xmark"];
    if(xi) [x setImage:xi forState:UIControlStateNormal]; else [x setTitle:@"✕" forState:UIControlStateNormal];
    x.tintColor=[UIColor labelColor];
    x.frame=CGRectMake(fr.size.width-16-34,12,34,34);
    [x addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
    [x addTarget:self action:@selector(btnDown:) forControlEvents:UIControlEventTouchDown];
    [x addTarget:self action:@selector(btnUp:) forControlEvents:UIControlEventTouchUpInside|UIControlEventTouchUpOutside|UIControlEventTouchCancel];
    [card addSubview:x];
    UIView *water=BHVLocMakeWaterView(card.bounds,38);
    water.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    water.layer.cornerRadius=38; water.layer.cornerCurve=kCACornerCurveContinuous;
    water.clipsToBounds=YES; water.userInteractionEnabled=NO;
    water.tag=13001;
    [card addSubview:water];
    // virtual card tap -> water ripple 3 rings, never cancels control touches
    UITapGestureRecognizer *wtap=[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(cardTapped:)];
    wtap.cancelsTouchesInView=NO; wtap.delaysTouchesBegan=NO; wtap.delaysTouchesEnded=NO;
    [card addGestureRecognizer:wtap];
    [self addSubview:card];
    return card;
}
- (void)enter:(UIView*)v delay:(NSTimeInterval)d{ // virtual playEnter exact + sweep on land
    v.transform=CGAffineTransformMakeScale(0.94,0.94); v.alpha=0.0;
    [UIView animateWithDuration:0.42 delay:d usingSpringWithDamping:0.88 initialSpringVelocity:0.25
        options:UIViewAnimationOptionCurveEaseOut|UIViewAnimationOptionBeginFromCurrentState
        animations:^{ v.transform=CGAffineTransformIdentity; v.alpha=1.0; }
        completion:^(BOOL fin){ v.transform=CGAffineTransformIdentity; v.alpha=1.0; BHVLocSweepOnce(v); }];
}
- (void)cardTapped:(UITapGestureRecognizer*)g{
    UIView *card=g.view; UIView *water=[card viewWithTag:13001];
    if(water) BHVLocWaterRipple(water,[g locationInView:water],3);
}
- (void)btnDown:(UIButton*)b{ [UIView animateWithDuration:0.10 animations:^{
    b.transform=CGAffineTransformMakeScale(0.97,0.97); b.alpha=0.85; }]; }
- (void)btnUp:(UIButton*)b{ [UIView animateWithDuration:0.20 delay:0 usingSpringWithDamping:0.6
    initialSpringVelocity:0.5 options:UIViewAnimationOptionCurveEaseOut animations:^{
    b.transform=CGAffineTransformIdentity; b.alpha=1.0; } completion:nil]; }
- (void)settingRow:(UIView*)card y:(CGFloat)y text:(NSString*)text field:(UITextField* __strong*)field val:(NSInteger)val
           unitBtn:(UIButton* __strong*)unitBtn unit:(NSInteger)unit unitSel:(SEL)unitSel
              tail:(NSString*)tail field2:(UITextField* __strong*)field2 val2:(NSInteger)val2 tail2:(NSString*)tail2{
    UIView *seg=[[UIView alloc] initWithFrame:CGRectMake(16,y,card.bounds.size.width-32,36)]; // virtual segWrap exact
    seg.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:0.34];
    seg.layer.cornerRadius=18; seg.layer.cornerCurve=kCACornerCurveContinuous;
    seg.layer.borderWidth=1.0;
    seg.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.55].CGColor;
    [card addSubview:seg];
    CGFloat x=12;
    UILabel *l=SWLabel(text,13,NO,nil); l.frame=CGRectMake(x,6,54,24); BHVLocApplyTextShadow(l); [seg addSubview:l]; x+=56;
    *field=[self numField:CGRectMake(x,6,40,24) val:val]; [seg addSubview:*field]; x+=44;
    UIButton *ub=[UIButton buttonWithType:UIButtonTypeSystem];
    [ub setTitle:SWUnits()[MIN(2,MAX(0,unit))] forState:UIControlStateNormal];
    ub.titleLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightBold];
    ub.frame=CGRectMake(x,6,32,24); ub.layer.cornerRadius=12; ub.layer.cornerCurve=kCACornerCurveContinuous;
    ub.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:0.42];
    [ub addTarget:self action:unitSel forControlEvents:UIControlEventTouchUpInside];
    [ub addTarget:self action:@selector(btnDown:) forControlEvents:UIControlEventTouchDown];
    [ub addTarget:self action:@selector(btnUp:) forControlEvents:UIControlEventTouchUpInside|UIControlEventTouchUpOutside|UIControlEventTouchCancel];
    [seg addSubview:ub]; *unitBtn=ub; x+=36;
    UILabel *t=SWLabel(tail,13,NO,nil); t.frame=CGRectMake(x,6,58,24); BHVLocApplyTextShadow(t); [seg addSubview:t]; x+=60;
    if(field2){ *field2=[self numField:CGRectMake(x,6,34,24) val:val2]; [seg addSubview:*field2]; x+=38;
        UILabel *t2=SWLabel(tail2,13,NO,nil); t2.frame=CGRectMake(x,6,44,24); BHVLocApplyTextShadow(t2); [seg addSubview:t2]; }
}
- (UITextField*)numField:(CGRect)fr val:(NSInteger)val{
    UITextField *tf=[[UITextField alloc] initWithFrame:fr];
    tf.text=[NSString stringWithFormat:@"%ld",(long)val];
    tf.keyboardType=UIKeyboardTypeNumberPad; tf.textAlignment=NSTextAlignmentCenter;
    tf.font=[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    tf.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:0.42];
    tf.layer.cornerRadius=12; tf.layer.cornerCurve=kCACornerCurveContinuous; tf.delegate=self;
    return tf;
}
- (void)switchRow:(UIView*)card y:(CGFloat)y text:(NSString*)text on:(BOOL)on sel:(SEL)sel{
    UILabel *l=SWLabel(text,15,NO,nil); // virtual switch label 15 Medium + glass switch 54x32
    l.font=[UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    l.frame=CGRectMake(16,y+2,180,28); BHVLocApplyTextShadow(l); [card addSubview:l];
    __weak typeof(self) ws=self;
    UIControl *s=BHVLocMakeGlassSwitch(on,^(BOOL v){
        UISwitch *fake=[[UISwitch alloc] init]; fake.on=v;
        ((void(*)(id,SEL,id))objc_msgSend)(ws,sel,fake);
    },^{ UIView *w=[card viewWithTag:13001];
         if(w) BHVLocWaterRipple(w,CGPointMake(card.bounds.size.width-16-27,y+16),4); });
    s.frame=CGRectMake(card.bounds.size.width-16-54,y,54,32); [card addSubview:s];
}
- (UITableView*)table:(CGRect)fr{
    UITableView *t=[[UITableView alloc] initWithFrame:fr style:UITableViewStylePlain];
    t.backgroundColor=[UIColor clearColor]; t.separatorStyle=UITableViewCellSeparatorStyleNone;
    t.dataSource=self; t.delegate=self; t.rowHeight=38; t.showsVerticalScrollIndicator=NO;
    return t;
}
- (UIButton*)bottomBtn:(CGRect)fr title:(NSString*)title sel:(SEL)sel{
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:title forState:UIControlStateNormal];
    b.titleLabel.font=[UIFont systemFontOfSize:15 weight:UIFontWeightHeavy]; // virtual confirmBtn exact
    [b setTitleColor:[UIColor colorWithWhite:0.16 alpha:1] forState:UIControlStateNormal];
    BHVLocApplyTextShadow(b.titleLabel);
    b.frame=fr; b.layer.cornerRadius=23; b.layer.cornerCurve=kCACornerCurveContinuous;
    b.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:0.42];
    b.layer.borderWidth=1.5;
    b.layer.borderColor=[UIColor colorWithWhite:0.45 alpha:0.45].CGColor;
    [b addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
    [b addTarget:self action:@selector(btnDown:) forControlEvents:UIControlEventTouchDown];
    [b addTarget:self action:@selector(btnUp:) forControlEvents:UIControlEventTouchUpInside|UIControlEventTouchUpOutside|UIControlEventTouchCancel];
    return b;
}
- (void)refreshBadge{
    NSArray *rows=SWSpyRows();
    NSInteger total=rows.count?[[rows.firstObject objectForKey:@"total"] integerValue]:(NSInteger)SWLedger().count;
    _spyBadge.text=[NSString stringWithFormat:@"可疑 %lu / 共 %ld",(unsigned long)rows.count,(long)total];
}
- (void)refreshWatchTable{ [self refreshBadge]; _watchBadge.text=(BHSwitchEnabled(BHKeyStalk)?@"监控中":@"未开启"); [_watchTable reloadData]; }
- (void)saveSettings{
    SWSD(@"BHSpyWinVal",@([_winField.text integerValue]?:30));
    SWSD(@"BHSpyThreshold",@([_thrField.text integerValue]?:3));
    SWSD(@"BHWatchGapVal",@([_gapField.text integerValue]?:30));
    [self refreshBadge]; [_spyTable reloadData];
}
- (void)textFieldDidEndEditing:(UITextField*)tf{ [self saveSettings]; }
- (void)winUnitTap{ NSInteger u=(SWI(@"BHSpyWinUnit",2)+1)%3; SWSD(@"BHSpyWinUnit",@(u));
    [_winUnitBtn setTitle:SWUnits()[u] forState:UIControlStateNormal]; [self saveSettings]; }
- (void)gapUnitTap{ NSInteger u=(SWI(@"BHWatchGapUnit",0)+1)%3; SWSD(@"BHWatchGapUnit",@(u));
    [_gapUnitBtn setTitle:SWUnits()[u] forState:UIControlStateNormal]; [self saveSettings]; }
- (void)spySwitch:(UISwitch*)s{ BHSetSwitch(BHKeySpyDetect,s.on); if(s.on) gLastVisitorPoll=0; SWToast(s.on?@"你瞅啥？开（后台累计）":@"你瞅啥？关"); }
- (void)watchSwitch:(UISwitch*)s{ BHSetSwitch(BHKeyStalk,s.on); if(s.on) gLastCycle=0; _watchBadge.text=(s.on?@"监控中":@"未开启"); SWLog([NSString stringWithFormat:@"watch switch=%d",s.on?1:0]); SWToast(s.on?@"瞅你咋滴！开（监控中）":@"瞅你咋滴！关（暂停·名单保留）"); }
- (void)clearSpy{ SWSaveLedger(@{}); [self refreshBadge]; [_spyTable reloadData]; SWToast(@"可疑名单已清空"); }
- (void)addHint{ SWToast(@"在身边列表或主页长按头像加入"); [self close]; }
- (void)bgTap:(UITapGestureRecognizer*)g{
    CGPoint p=[g locationInView:self];
    for(UIView *s in self.subviews) if(CGRectContainsPoint(s.frame,p)) return;
    [self close];
}
- (void)close{
    gPanelWanted=NO;
    [self endEditing:YES]; [self saveSettings];
    for(UIView *c in self.subviews){ UIView *w=[c viewWithTag:13001]; if(w) BHVLocWaterStop(w); }
    [UIView animateWithDuration:0.35 delay:0 options:UIViewAnimationOptionCurveEaseIn|UIViewAnimationOptionBeginFromCurrentState
        animations:^{ for(UIView *c in self.subviews){ c.transform=CGAffineTransformMakeScale(0.94,0.94); c.alpha=0.0; } }
        completion:^(BOOL f){ [self removeFromSuperview]; gPanel=nil; }]; // virtual playExit exact
}
- (NSInteger)tableView:(UITableView*)t numberOfRowsInSection:(NSInteger)s{
    return t==_spyTable?(NSInteger)SWSpyRows().count:(NSInteger)SWWatchList().count;
}
- (UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)ip{
    UITableViewCell *c=[t dequeueReusableCellWithIdentifier:@"sw"];
    if(!c) c=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"sw"];
    c.backgroundColor=[UIColor clearColor]; c.selectionStyle=UITableViewCellSelectionStyleNone;
    for(UIView *v in [c.contentView.subviews copy]) [v removeFromSuperview];
    NSDictionary *row=nil; NSString *right=nil; NSString *subText=nil;
    if(t==_spyTable){ NSArray *rows=SWSpyRows(); if(ip.row<(NSInteger)rows.count) row=rows[ip.row];
        right=row?[NSString stringWithFormat:@"%@ 次",row[@"count"]]:@""; }
    else { NSArray *rows=SWWatchList(); if(ip.row<(NSInteger)rows.count) row=rows[ip.row];
        right=row?SWStalkStatusText(row[@"uid"]):@""; subText=row?SWStalkSubText(row[@"uid"]):@""; }
    UIImageView *av=[[UIImageView alloc] initWithFrame:CGRectMake(6,4,30,30)];
    av.layer.cornerRadius=15; av.clipsToBounds=YES; av.contentMode=UIViewContentModeScaleAspectFill;
    av.backgroundColor=[[UIColor labelColor] colorWithAlphaComponent:.12];
    SWLoadImage(av,row[@"avatar"]); [c.contentView addSubview:av];
    UILabel *n=SWLabel(row[@"name"]?:@"",14,YES,nil); n.frame=CGRectMake(44,3,170,18); BHVLocApplyTextShadow(n); [c.contentView addSubview:n];
    UILabel *s=SWLabel(t==_spyTable?@"高频访问你":(subText?:@"监控中"),10,NO,[UIColor secondaryLabelColor]);
    s.frame=CGRectMake(44,21,170,13); [c.contentView addSubview:s];
    UILabel *r=SWLabel(right,12,YES,[UIColor secondaryLabelColor]);
    r.textAlignment=NSTextAlignmentRight;
    r.frame=CGRectMake(c.contentView.bounds.size.width-86,6,78,18);
    r.autoresizingMask=UIViewAutoresizingFlexibleLeftMargin; [c.contentView addSubview:r];
    return c;
}
- (void)tableView:(UITableView*)t didSelectRowAtIndexPath:(NSIndexPath*)ip{
    NSDictionary *row=nil;
    if(t==_spyTable){ NSArray *rows=SWSpyRows(); if(ip.row<(NSInteger)rows.count) row=rows[ip.row]; }
    else { NSArray *rows=SWWatchList(); if(ip.row<(NSInteger)rows.count) row=rows[ip.row]; }
    if(!row) return;
    if(t==_watchTable){ SWShowWatchHistory(row[@"uid"],row[@"name"]); return; } // 名单用户->监控历史浮窗
    if(t==_spyTable){ SWShowSpyHistory(row[@"uid"],row[@"name"]); return; }     // 你瞅啥用户->访问时间浮窗
}
- (BOOL)tableView:(UITableView*)t canEditRowAtIndexPath:(NSIndexPath*)ip{ return YES; }
- (void)tableView:(UITableView*)t commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath*)ip{
    if(style!=UITableViewCellEditingStyleDelete) return;
    if(t==_spyTable){ NSArray *rows=SWSpyRows(); if(ip.row>=(NSInteger)rows.count) return;
        NSMutableDictionary *led=SWLedger(); [led removeObjectForKey:rows[ip.row][@"uid"]]; SWSaveLedger(led);
        [self refreshBadge];
    } else { NSMutableArray *a=SWWatchList(); if(ip.row<(NSInteger)a.count) [a removeObjectAtIndex:ip.row];
        SWSD(@"BHWatchList127",a); }
    [t reloadData];
}
@end
void BHSpyWatchPanelShow(void){
    SWLog(@"entry panel show");
    UIWindow *kw=SWWindow(); if(!kw) return;
    if(gPanel){ [gPanel removeFromSuperview]; gPanel=nil; }
    gPanel=[[BHSpyPanel alloc] initWithFrame:kw.bounds];
    [kw addSubview:gPanel];
    gPanelWanted=YES;
}
static void SWPanelHideKeepWanted(void){ if(gPanel){ [gPanel removeFromSuperview]; gPanel=nil; } }

// ---------- police entry icon ----------
@interface SWEntryBtn : UIButton @end
@implementation SWEntryBtn
- (void)drawRect:(CGRect)r{
    CGContextRef ctx=UIGraphicsGetCurrentContext();
    UIColor *ink=[UIColor labelColor];
    [ink setStroke]; CGContextSetLineWidth(ctx,1.7); CGContextSetLineCap(ctx,kCGLineCapRound);
    CGFloat cx=r.size.width/2;
    // cap
    CGContextMoveToPoint(ctx,cx-8,10); CGContextAddQuadCurveToPoint(ctx,cx,2,cx+8,10);
    CGContextMoveToPoint(ctx,cx-9,12); CGContextAddQuadCurveToPoint(ctx,cx,15,cx+9,12);
    // face
    CGContextAddArc(ctx,cx,16,5.5,0,M_PI*2,0);
    // shoulders
    CGContextMoveToPoint(ctx,cx-9,28); CGContextAddQuadCurveToPoint(ctx,cx-8,22,cx-3,21.5);
    CGContextMoveToPoint(ctx,cx+9,28); CGContextAddQuadCurveToPoint(ctx,cx+8,22,cx+3,21.5);
    // tie
    CGContextMoveToPoint(ctx,cx,21.5); CGContextAddLineToPoint(ctx,cx,27);
    CGContextStrokePath(ctx);
    [[UIColor systemBlueColor] setFill];
    CGContextFillEllipseInRect(ctx,CGRectMake(cx-1.6,5.4,3.2,3.2)); // cap badge
    [ink setFill];
    CGContextFillEllipseInRect(ctx,CGRectMake(cx-3.4,14.6,1.7,1.7));
    CGContextFillEllipseInRect(ctx,CGRectMake(cx+1.7,14.6,1.7,1.7));
}
@end
static SWEntryBtn *gEntryBtn=nil;
static __weak UIViewController *gNearbyVC=nil;
static __weak UIView *gHomeHeader293=nil; // EXP293 home tree/capsule probe
// EXP129 root cause: willAppear never fired in log, TopVC gate failed until
// scroll/click (icon created 4s after install). Fix: button lives in the
// nearby VC's own view (not window, not scrollview) -> present with page,
// gone when pushed away, no TopVC guessing.
static void SWEnsureEntryIn(UIViewController *vc,NSString *src){
    if(!vc||!vc.view) return;
    gNearbyVC=vc;
    if(!gEntryBtn){
        gEntryBtn=[[SWEntryBtn alloc] initWithFrame:CGRectMake(88,54,30,30)];
        gEntryBtn.backgroundColor=[UIColor clearColor];
        [gEntryBtn addTarget:[BHSpyPanel class] action:@selector(swEntryTap) forControlEvents:UIControlEventTouchUpInside];
        SWLog([NSString stringWithFormat:@"entry police icon created src=%@",src]);
    }
    if(gEntryBtn.superview!=vc.view){ [gEntryBtn removeFromSuperview]; [vc.view addSubview:gEntryBtn]; }
    CGFloat topInset=vc.view.safeAreaInsets.top;
    gEntryBtn.frame=CGRectMake(88,topInset+4,30,30);
    gEntryBtn.hidden=NO;
    [vc.view bringSubviewToFront:gEntryBtn];
}
static void SWEnsureEntry(void){ // timer fallback only
    if(gNearbyVC) SWEnsureEntryIn(gNearbyVC,@"timer");
}
@implementation BHSpyPanel (Entry)
+ (void)swEntryTap{ BHSpyWatchPanelShow(); }
@end

// ---------- long-press menu ----------
static UIView *gMenu=nil;
static UIView *gMenuBackdrop=nil;
static __weak UITableView *gSuppressedTable=nil;
static void SWRestoreSelection(void){
    if(gSuppressedTable){ gSuppressedTable.allowsSelection=YES; gSuppressedTable.userInteractionEnabled=YES; gSuppressedTable=nil; }
}
static void SWCloseMenu(void){
    [gMenu removeFromSuperview]; gMenu=nil;
    [gMenuBackdrop removeFromSuperview]; gMenuBackdrop=nil;
    SWRestoreSelection();
}
static void SWShowMenu(NSString *uid,NSString *name,NSString *avatar,CGPoint anchor){
    UIWindow *kw=SWWindow(); if(!kw||!uid.length) return;
    [gMenu removeFromSuperview];
    UIView *menu=[[UIView alloc] initWithFrame:CGRectMake(MIN(anchor.x,kw.bounds.size.width-190),anchor.y,180,88)];
    menu.backgroundColor=[UIColor clearColor]; menu.layer.cornerRadius=16;
    menu.layer.cornerCurve=kCACornerCurveContinuous;
    UIView *mglass=BHVLocMakeGlass(16,NULL); mglass.frame=menu.bounds;
    mglass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    mglass.userInteractionEnabled=NO; [menu addSubview:mglass];
    BHVLocApplyEdgeFringe(menu,16);
    NSArray *titles=@[SWWatchHas(uid)?@"已在名单中":@"瞅他（加入名单）",@"瞅你咋滴列表"];
    for(NSInteger i=0;i<2;i++){
        UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];
        [b setTitle:titles[i] forState:UIControlStateNormal];
        b.titleLabel.font=[UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
        b.tintColor=[UIColor labelColor]; b.contentHorizontalAlignment=UIControlContentHorizontalAlignmentLeft;
        b.frame=CGRectMake(16,6+i*40,150,36); b.tag=i;
        objc_setAssociatedObject(b,@"swUid",uid,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(b,@"swName",name?:@"",OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(b,@"swAvatar",avatar?:@"",OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [b addTarget:[BHSpyPanel class] action:@selector(swMenuTap:) forControlEvents:UIControlEventTouchUpInside];
        [menu addSubview:b];
    }
    // EXP132: backdrop captures outside taps; release after long-press must
    // not fall through to the cell (host selection -> homepage).
    UIView *bd=[[UIView alloc] initWithFrame:kw.bounds];
    bd.backgroundColor=[UIColor clearColor];
    [bd addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[BHSpyPanel class] action:@selector(swMenuBackdropTap:)]];
    gMenuBackdrop=bd; [kw addSubview:bd];
    gMenu=menu; [kw addSubview:menu];
    CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:@"transform"];
    a.values=@[[NSValue valueWithCATransform3D:CATransform3DMakeScale(.85,.85,1)],
               [NSValue valueWithCATransform3D:CATransform3DMakeScale(1.04,1.04,1)],
               [NSValue valueWithCATransform3D:CATransform3DIdentity]];
    a.duration=.4; [menu.layer addAnimation:a forKey:@"swMenuBounce"];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(4*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        if(gMenu==menu){ SWCloseMenu(); } });
    SWLog(@"entry longpress menu show");
}
@implementation BHSpyPanel (Menu)
+ (void)swMenuBackdropTap:(UITapGestureRecognizer*)g{ SWLog(@"entry longpress menu backdrop close"); SWCloseMenu(); }
+ (void)swMenuTap:(UIButton*)b{
    NSString *uid=objc_getAssociatedObject(b,@"swUid");
    NSString *name=objc_getAssociatedObject(b,@"swName");
    NSString *avatar=objc_getAssociatedObject(b,@"swAvatar");
    SWCloseMenu();
    if(b.tag==0){
        if(SWWatchHas(uid)) SWToast(@"已在瞅你咋滴名单");
        else { SWWatchAdd(uid,name,avatar); SWToast(@"已加入瞅你咋滴名单"); }
    } else BHSpyWatchPanelShow();
}
@end
@interface SWLongPress : UILongPressGestureRecognizer
@property(nonatomic,copy)NSString *uid,*swName,*avatar,*src;
@property(nonatomic,assign)CGRect zone; // touch must start inside (view coords); zero = anywhere
@end
@implementation SWLongPress @end
// EXP131: log had zero longpress lines - gesture on avatar image view was
// swallowed (host cell/table gestures) and attach/handler had no entry log.
// Fix: attach to cell contentView / header view, simultaneous delegate,
// zone-gated to avatar area, entry logs at attach + handler.
@interface SWGestureHelper : NSObject <UIGestureRecognizerDelegate> @end
@implementation SWGestureHelper
+ (instancetype)shared{ static SWGestureHelper *h=nil; static dispatch_once_t o;
    dispatch_once(&o,^{ h=[[SWGestureHelper alloc] init]; }); return h; }
- (BOOL)gestureRecognizer:(UIGestureRecognizer*)g shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer*)o{
    // EXP132: simultaneous=YES let the host cell receive touch-ended and
    // select -> homepage on release. Only allow simultaneous with scroll pan
    // failure handling via movement; other recognizers must wait/fail.
    if([o isKindOfClass:[UIPanGestureRecognizer class]]) return YES;
    return NO; }
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer*)g{
    if([g isKindOfClass:[SWLongPress class]]){
        SWLongPress *lp=(SWLongPress*)g;
        if(!CGRectIsEmpty(lp.zone)){
            CGPoint p=[g locationInView:g.view];
            if(!CGRectContainsPoint(lp.zone,p)) return NO;
        }
    }
    return YES;
}
@end
static void SWAttachLongPressZone(UIView *view,NSString *uid,NSString *name,NSString *avatar,CGRect zone,NSString *src){
    if(!view||!uid.length){ static int n=0; if(n++<5) SWLog([NSString stringWithFormat:@"longpress attach skip src=%@ uid=%d view=%d",src,uid.length>0,view!=nil]); return; }
    for(UIGestureRecognizer *g in view.gestureRecognizers)
        if([g isKindOfClass:[SWLongPress class]]){
            SWLongPress *lp=(SWLongPress*)g; lp.uid=uid; lp.swName=name; lp.avatar=avatar; lp.zone=zone; lp.src=src; return; }
    SWLongPress *lp=[[SWLongPress alloc] initWithTarget:[BHSpyPanel class] action:@selector(swLongPress:)];
    lp.minimumPressDuration=.45; lp.allowableMovement=24;
    lp.cancelsTouchesInView=YES; lp.delaysTouchesBegan=NO; lp.delaysTouchesEnded=YES;
    lp.delegate=[SWGestureHelper shared];
    lp.uid=uid; lp.swName=name; lp.avatar=avatar; lp.zone=zone; lp.src=src;
    view.userInteractionEnabled=YES;
    [view addGestureRecognizer:lp];
    static NSMutableDictionary *counts=nil; if(!counts) counts=[NSMutableDictionary dictionary];
    int cn=[counts[src?:@"?"] intValue]; counts[src?:@"?"]=@(cn+1);
    if(cn<5) SWLog([NSString stringWithFormat:@"longpress attached src=%@ view=%@ zone=%@",src,NSStringFromClass([view class]),NSStringFromCGRect(zone)]);
}
static void SWAttachLongPress(UIView *view,NSString *uid,NSString *name,NSString *avatar){
    SWAttachLongPressZone(view,uid,name,avatar,CGRectZero,@"avatar");
}
@implementation BHSpyPanel (LongPress)
+ (void)swLongPress:(SWLongPress*)lp{
    SWLog([NSString stringWithFormat:@"entry longpress src=%@ state=%ld",lp.src?:@"?",(long)lp.state]);
    if(lp.state!=UIGestureRecognizerStateBegan) return;
    // EXP132: freeze host table selection/interaction until menu closes so
    // finger release cannot select the cell and push homepage.
    for(UIView *v=lp.view; v; v=v.superview) if([v isKindOfClass:[UITableView class]]){
        gSuppressedTable=(UITableView*)v;
        gSuppressedTable.allowsSelection=NO;
        gSuppressedTable.userInteractionEnabled=NO;
        SWLog(@"longpress suppress table selection");
        break; }
    UIWindow *kw=SWWindow();
    CGPoint p=[lp locationInView:kw];
    SWShowMenu(lp.uid,lp.swName,lp.avatar,CGPointMake(p.x+8,p.y+8));
}
@end


// EXP129 album data: nearby model carries no photo URLs (dump evidence:
// _photos_count=0, no url arrays). Host fetch path from objc_meta:
// +[BDHomeAlbumManager fecthAllPhotosWithPage:userId:success:failure:]
// (host typo fecth). Fetch per visible user, throttled, cache +/-.
static NSMutableSet *gAlbumPending=nil;
static NSInteger gAlbumInflight=0;
static BOOL SWIsURLStr(NSString *v){
    if(![v isKindOfClass:[NSString class]]||v.length<8) return NO;
    if([v hasPrefix:@"http://"]||[v hasPrefix:@"https://"]) return YES;
    if([v hasPrefix:@"//"]) return YES;
    NSString *l=[v lowercaseString];
    return ([l containsString:@".jpg"]||[l containsString:@".jpeg"]||[l containsString:@".png"]||[l containsString:@".webp"])&&![l containsString:@" "];
}
static void SWExtractURLs(id o,NSMutableArray *out,int depth){
    // EXP139: never full-ivar-scan response models (bad-pointer risk, EXP135
    // precedent). Only URL-shaped ivar names via KVC, depth capped.
    if(!o||depth>4||out.count>=12) return;
    if([o isKindOfClass:[NSString class]]){ if(SWIsURLStr(o)) [out addObject:[o hasPrefix:@"//"]?[@"https:" stringByAppendingString:o]:o]; return; }
    if([o isKindOfClass:[NSArray class]]){ @try{ for(id e in [(NSArray*)o copy]) SWExtractURLs(e,out,depth+1); }@catch(NSException *e178){} return; } // EXP178 guard+copy
    if([o isKindOfClass:[NSDictionary class]]){ @try{ for(id k in [(NSDictionary*)o copy]) SWExtractURLs(o[k],out,depth+1); }@catch(NSException *e178){} return; } // EXP178 guard+copy
    if([o isKindOfClass:[NSNumber class]]||[o isKindOfClass:[NSDate class]]) return;
    for(NSString *k in @[@"url",@"thumb",@"thumbnail",@"image_url",@"photo_url",@"src",@"pic",@"image",@"cover",@"_url",@"_thumb",@"_photo_url",@"_image_url"]){
        @try{ id v=[o valueForKey:k]; if(v&&v!=o) SWExtractURLs(v,out,depth+1); }@catch(NSException *e){}
        if(out.count>=12) return;
    }
    // ivar names only (no values) matching url-shape, then KVC those
    for(Class c=[o class]; c&&c!=[NSObject class]; c=class_getSuperclass(c)){
        unsigned int n=0; Ivar *list=class_copyIvarList(c,&n);
        for(unsigned int i=0;i<n;i++){
            const char *nm=ivar_getName(list[i]); if(!nm) continue;
            NSString *name=@(nm); NSString *ln=[name lowercaseString];
            if(!([ln containsString:@"url"]||[ln containsString:@"thumb"]||[ln containsString:@"photo"]||[ln containsString:@"pic"])) continue;
            @try{ id v=[o valueForKey:name]; if(v&&v!=o) SWExtractURLs(v,out,depth+1); }@catch(NSException *e){}
            if(out.count>=12){ if(list) free(list); return; }
        }
        if(list) free(list);
    }
}
static void __attribute__((unused)) SWReloadNearby(void){
    static NSTimeInterval last=0; NSTimeInterval now=[[NSDate date] timeIntervalSince1970];
    if(now-last<1.0) return; last=now;
    if(!gNearbyVC) return;
    NSMutableArray *stack=[NSMutableArray arrayWithObject:gNearbyVC.view];
    while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
        if([v isKindOfClass:[UITableView class]]) [(UITableView*)v reloadData];
        [stack addObjectsFromArray:v.subviews]; }
}
// EXP162 loop-fix decls (orig NearbyAlbum: photos updated refreshes only
// matching uid visible row, 0 if none; no 1s full refresh; fetch once/uid)
static NSMutableSet *gAlbumReq162=nil; // uid ever fetch-triggered (incl. empty negative cache)
static NSMutableArray *gAlbumQueue162=nil; // [uid,page] waiting for inflight slot
static NSMutableSet *gAlbumQueueSet162=nil;
static void SWAlbumEnqueue162(long long uid,int page);
static void SWAlbumDrain162(void);
static void SWRefreshUid162(long long uid); static void SWRefreshUid167Now(long long uid); // EXP167
static void __attribute__((unused)) SWFetchAlbumPage(long long uid,int page);
static void __attribute__((unused)) SWFetchAlbum(long long uid){ SWFetchAlbumPage(uid,1); }
static void __attribute__((unused)) SWFetchAlbumPage(long long uid,int page){
    if(!uid||!BHSwitchEnabled(BHKeyNearbyAlbum)||!SW163FetchOn()) return; // EXP163 fetch switch
    if(!SW167DualOn()){ // EXP178 orig 1:1: list album = photowall public source only, no BDHomeAlbumManager privacy chain
        if(page!=1||SW166PwDone(uid)) return;
        if(SW165PhotowallFetch(uid)) return;
        SW194FetchAlbumPriority(uid,NO); // EXP283: photowall dead/no-template must fall through to host signed user-detail API (main line), not dead-end
        return;
    }
    if(page==1&&SW167DualOn()&&!SW166PwDone(uid)){
        if(SW165PhotowallFetch(uid)) return; // EXP167 dual A/B
        SW166MarkPw(uid,NO); // EXP167 base not captured (log930a3efe base=0): public unknown, not empty; Decide must still complete
    } // EXP166 public first, privacy chained on pw completion
    if(page==1&&SW166PvDone(uid)) return; // EXP166 privacy source already done this session
    if(!SW164BudgetPeek()){ SWAlbumEnqueue162(uid,page); return; } // EXP164 defer, log163 budget cap x3 dropped users forever (Req162 already marked)
    if(!SW163FetchBudgetOK()){ SWAlbumEnqueue162(uid,page); return; }
    if(!gAlbumCache) gAlbumCache=[NSMutableDictionary dictionary];
    if(!gAlbumPending) gAlbumPending=[NSMutableSet set];
    if(!gAlbumEmpty) gAlbumEmpty=[NSMutableSet set];
    if([gAlbumPending containsObject:@(uid)]||[gAlbumEmpty containsObject:@(uid)]) return; // EXP166 cache hit still merges privacy source
    if(gAlbumInflight>=4 /*EXP177 inflight4 restored*/){ SWAlbumEnqueue162(uid,page); return; } // EXP162: queue once, drain on completion (no setUser retrigger loop)
    Class mgr=objc_getClass("BDHomeAlbumManager");
    SEL sel=NSSelectorFromString(@"fecthAllPhotosWithPage:userId:success:failure:");
    if(!mgr||![mgr respondsToSelector:sel]){
        static int n=0; if(n++<3) SWLog(@"album fetch no manager/selector"); return; }
    [gAlbumPending addObject:@(uid)]; gAlbumInflight++;
    { static int fn176=0; int fc176=fn176++; if(fc176<20||(fc176%20)==0) SWLog([NSString stringWithFormat:@"album fetch uidHash=%04llx page=%d inflight=%ld",(uid&0xffff),page,(long)gAlbumInflight]); } // EXP176 sampled
    void (^ok)(id)=^(id resp){
        dispatch_async(dispatch_get_main_queue(),^{
            gAlbumInflight=MAX(0,gAlbumInflight-1); /*EXP172 clamp*/ [gAlbumPending removeObject:@(uid)]; SWAlbumDrain162();
            static int dn=0;
            if(dn++<3) SWLog([NSString stringWithFormat:@"album fetch ok cls=%@ descLen=%lu",
                NSStringFromClass([resp class]),(unsigned long)[[resp description] length]]);
            if(resp&&![resp isKindOfClass:[NSArray class]]&&![resp isKindOfClass:[NSDictionary class]]&&![resp isKindOfClass:[NSString class]])
                SWDumpOnce(resp,@"albumResp");
            NSMutableArray *urls=[NSMutableArray array];
            SWExtractURLs(resp,urls,0);
            // dedupe keep order
            NSMutableArray *uniq=[NSMutableArray array];
            for(NSString *u in urls) if(![uniq containsObject:u]) [uniq addObject:u];
            SWLog([NSString stringWithFormat:@"album fetch urls=%lu",(unsigned long)uniq.count]);
            if(uniq.count){ SWAlbumStore160(uid,uniq,@"privacy166"); SW166RecordOpened(uid,uniq.count); SW166MarkPv(uid,NO); SWLog(@"v166 privacy opened merged tag=076ALBUMCITY166"); }
            else if([resp isKindOfClass:[NSArray class]]&&[(NSArray*)resp count]==0){
                if(page==1){ SWLog(@"album fetch empty page1 -> page0 probe"); SWFetchAlbumPage(uid,0); }
                else { SWLog(@"v166 privacy empty both pages tag=076ALBUMCITY166"); SW166MarkPv(uid,YES); } }
            else { // EXP139 nonempty but unparsed: mark empty, no retry storm
                static int un=0; if(un++<5&&[resp isKindOfClass:[NSArray class]]&&[(NSArray*)resp count])
                    SWLog([NSString stringWithFormat:@"album unparsed elemCls=%@",NSStringFromClass([[(NSArray*)resp firstObject] class])]);
                /* EXP166 nonempty unparsed: privacy album exists, extraction miss != empty: no negative */ SW166MarkPv(uid,NO); [gAlbumReq162 removeObject:@(uid)]; }
        });
    };
    void (^fail)(id)=^(id err){
        dispatch_async(dispatch_get_main_queue(),^{
            gAlbumInflight=MAX(0,gAlbumInflight-1); /*EXP172 clamp*/ [gAlbumPending removeObject:@(uid)]; [gAlbumReq162 removeObject:@(uid)]; SWAlbumDrain162(); // EXP166 fail: source unknown, no negative
            static int fn=0; if(fn++<5) SWLog([NSString stringWithFormat:@"album fetch fail cls=%@",NSStringFromClass([err class])]);
        });
    };
    @try{
        ((void(*)(id,SEL,int,id,id,id))objc_msgSend)(mgr,sel,page,[NSString stringWithFormat:@"%lld",uid],ok,fail);
    }@catch(NSException *e){
        gAlbumInflight=MAX(0,gAlbumInflight-1); /*EXP172 clamp*/ [gAlbumPending removeObject:@(uid)]; SWAlbumDrain162();
        SWLog([NSString stringWithFormat:@"album fetch exception %@",e.name]);
    }
}


// EXP160 additions only (baseline EXP159 albumcity159 233f16ec untouched):
// list album original sniff + silent fetch trigger + row height.
// Evidence: orig log hooo AlbumSniff pics photowall + NearbyAlbum
// silent-fetch record/refresh visible/rowHeight +64. Chat small text
// stays confirmed v5 in baseline; v7 unconfirmed, not added.
static NSString * const SWTag160 = @"076ALBUMCITY160";
static NSMutableDictionary *gRowUid160=nil;
static void __attribute__((unused)) SWRefreshVisible160(void){ // EXP162: superseded by SWRefreshUid162 (orig matching-row only), kept undeleted
    if(!BHSwitchEnabled(BHKeyNearbyAlbum)||!gNearbyVC) return;
    NSMutableArray *stack=[NSMutableArray arrayWithObject:gNearbyVC.view]; int refreshed=0;
    while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
        if([v isKindOfClass:[UITableView class]]){
            UITableView *tv=(UITableView*)v;
            NSArray *vis=[tv indexPathsForVisibleRows];
            if(vis.count){ [tv reloadRowsAtIndexPaths:vis withRowAnimation:UITableViewRowAnimationNone]; refreshed+=(int)vis.count; }
        }
        [stack addObjectsFromArray:v.subviews]; }
    SWLog([NSString stringWithFormat:@"NearbyAlbum photos updated refreshVisible=%d tag=%@",refreshed,SWTag160]);
}
// ===== EXP181: hush_album_pics_v2 持久化(证据: 原版 hush_album_pics_v2 {f,t,u}, 300 上限, u=[]负缓存) =====
static NSMutableDictionary *gPicsV2=nil; // uid(str) -> {f,t,u:[urls]}
static NSString *SWPicsV2Path(void){
    NSString *dir=[NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,NSUserDomainMask,YES) firstObject];
    return [dir stringByAppendingPathComponent:@"hush_album_pics_v2.json"];
}
static void SWPicsV2Save(void){
    if(!gPicsV2) return;
    @try{ NSData *d=[NSJSONSerialization dataWithJSONObject:gPicsV2 options:0 error:nil];
        if(d) [d writeToFile:SWPicsV2Path() atomically:YES]; }@catch(NSException*e){}
}
static void SWPicsV2Load(void){
    @try{
        NSData *d=[NSData dataWithContentsOfFile:SWPicsV2Path()];
        if(!d) return;
        id j=[NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
        if(![j isKindOfClass:[NSDictionary class]]) return;
        gPicsV2=[j mutableCopy];
        if(!gAlbumCache) gAlbumCache=[NSMutableDictionary dictionary];
        if(!gAlbumEmpty) gAlbumEmpty=[NSMutableSet set];
        NSInteger pos=0,neg=0;
        for(NSString *k in gPicsV2){
            NSDictionary *r=gPicsV2[k];
            NSArray *u=[r isKindOfClass:[NSDictionary class]]?r[@"u"]:nil;
            long long uid=[k longLongValue];
            if([u isKindOfClass:[NSArray class]]&&u.count){ gAlbumCache[@(uid)]=u; pos++; }
            else if(uid){ [gAlbumEmpty addObject:@(uid)]; neg++; }
        }
        SWLog([NSString stringWithFormat:@"v181 pics_v2 load total=%lu pos=%ld neg=%ld tag=076ALBUMCITY181",(unsigned long)gPicsV2.count,(long)pos,(long)neg]);
    }@catch(NSException*e){}
}
static void SWPicsV2Put(long long uid,NSArray *urls){
    if(!uid) return;
    if(!gPicsV2) gPicsV2=[NSMutableDictionary dictionary];
    NSString *k=[NSString stringWithFormat:@"%lld",uid];
    NSDictionary *old=[gPicsV2[k] isKindOfClass:[NSDictionary class]]?gPicsV2[k]:nil;
    NSMutableDictionary *r=old?[old mutableCopy]:[NSMutableDictionary dictionary];
    double now=[[NSDate date] timeIntervalSince1970];
    if(!r[@"f"]) r[@"f"]=@(now);
    r[@"t"]=@(now);
    NSMutableArray *uu=[NSMutableArray array];
    for(id u in urls) if([u isKindOfClass:[NSString class]]&&[u hasPrefix:@"http"]&&![uu containsObject:u]) [uu addObject:u];
    r[@"u"]=uu; // 空数组=负缓存
    gPicsV2[k]=r;
    if(gPicsV2.count>300){ // 300 上限按 t 淘汰最旧
        NSArray *ks=[gPicsV2.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString*a,NSString*b){
            double ta=[gPicsV2[a][@"t"] doubleValue],tb=[gPicsV2[b][@"t"] doubleValue];
            return ta<tb?NSOrderedAscending:NSOrderedDescending; }];
        for(NSInteger i=0;i<(NSInteger)gPicsV2.count-300;i++) [gPicsV2 removeObjectForKey:ks[i]];
    }
    SWPicsV2Save();
}

static void SWAlbumStore160(long long uid,NSArray *urls,NSString *src){
    if(!uid||!urls.count) return;
    if(![NSThread isMainThread]){ // EXP163: sniff/fetch161 callbacks may be off-main; cache dict main-only
        NSArray *u=[urls copy]; NSString *sr=[src copy];
        dispatch_async(dispatch_get_main_queue(),^{ SWAlbumStore160(uid,u,sr); }); return; }
    if(!gAlbumCache) gAlbumCache=[NSMutableDictionary dictionary];
    NSMutableArray *uniq=[NSMutableArray array];
    for(id u in urls) if([u isKindOfClass:[NSString class]]&&[u hasPrefix:@"http"]&&![uniq containsObject:u]) [uniq addObject:u];
    if(!uniq.count) return;
    NSMutableArray *merged=[NSMutableArray arrayWithArray:gAlbumCache[@(uid)]?:@[]]; // EXP166 two sources merge dedupe
    for(NSString *u in uniq) if(![merged containsObject:u]) [merged addObject:u];
    if(merged.count>6) merged=[[merged subarrayWithRange:NSMakeRange(0,6)] mutableCopy]; // EXP165 orig u<=6
    if([gAlbumCache[@(uid)] isEqualToArray:merged]) return; // EXP162: same photos re-sniffed, no churn
    BOOL isNew=!gAlbumCache[@(uid)];
    uniq=merged;
    gAlbumCache[@(uid)]=uniq; SWPicsV2Put(uid,uniq); SW163MarkDirty(); // EXP163/EXP181 persist
    if(g283ReadyCount) [g283ReadyCount removeObjectForKey:@(uid)];
    if(g288NeedTotal) [g288NeedTotal removeObjectForKey:@(uid)]; // EXP289 recalc when URL set changes
    if(!g283CacheSrc) g283CacheSrc=[NSMutableDictionary dictionary];
    g283CacheSrc[@(uid)]=src?:@"unknown";
    if(g283StripFail) [g283StripFail removeObject:@(uid)];
    [gAlbumEmpty removeObject:@(uid)]; if(g164TrueEmpty) [g164TrueEmpty removeObject:@(uid)]; // EXP166 pics exist: not empty
    SWLog([NSString stringWithFormat:@"AlbumPics record uidHash=%04llx photos=%lu src=%@",(uid&0xffff),(unsigned long)uniq.count,src]);
    (void)isNew; dispatch_async(dispatch_get_main_queue(),^{ SWRefreshUid162(uid); }); // EXP166 refresh on merge change too
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(4*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ // EXP190 4s 内未上条则回收预留
        @try{ if(g186StripOk&&[g186StripOk containsObject:@(uid)]) return;
            if([(NSArray*)(gAlbumCache[@(uid)]?:@[]) count]==0) return;
            if(!g190Reclaimed) g190Reclaimed=[NSMutableSet set];
            if(![g190Reclaimed containsObject:@(uid)]){ [g190Reclaimed addObject:@(uid)];
                SWLog([NSString stringWithFormat:@"v190 reclaim-reserve uidHash=%04llx n=%lu tag=076ALBUMCITY190",(uid&0xffff),(unsigned long)g190Reclaimed.count]);
                SWRefreshUid162(uid); } }@catch(NSException*e){} });
}
static void SWSniffWalk160(id o,long long urlUid,int depth){
    if(!o||depth>8) return;
    if([o isKindOfClass:[NSDictionary class]]){
        NSDictionary *d=o;
        id pca=d[@"personal_card_album"];
        if([pca isKindOfClass:[NSArray class]]&&[(NSArray*)pca count]){
            long long uid=0;
            for(NSString *k in @[@"uid",@"id",@"user_id"]) if([d[k] respondsToSelector:@selector(longLongValue)]){ uid=[d[k] longLongValue]; if(uid) break; }
            SWLog([NSString stringWithFormat:@"AlbumSniff hit key=personal_card_album n=%lu",(unsigned long)[(NSArray*)pca count]]);
            SWAlbumStore160(uid?:urlUid,pca,@"personal_card_album");
        }
        id pics=d[@"pics"];
        if([pics isKindOfClass:[NSArray class]]&&[(NSArray*)pics count]){
            NSMutableArray *urls=[NSMutableArray array];
            for(id e in (NSArray*)pics) if([e isKindOfClass:[NSDictionary class]]&&[e[@"url"] isKindOfClass:[NSString class]]) [urls addObject:e[@"url"]];
            if(urls.count){ SWLog([NSString stringWithFormat:@"AlbumSniff hit key=pics n=%lu",(unsigned long)urls.count]);
                SWAlbumStore160(urlUid,urls,@"pics"); }
        }
        long long duid=0;
        for(NSString *kk in @[@"uid",@"id",@"user_id",@"target_uid"]) if([d[kk] respondsToSelector:@selector(longLongValue)]){ duid=[d[kk] longLongValue]; if(duid) break; }
        long long suid=duid?:urlUid;
        id fp=d[@"feed_pics"]; // EXP181 原版 photowall/timeline 公开图 URL(str 数组)
        if([fp isKindOfClass:[NSArray class]]){
            NSMutableArray *urls=[NSMutableArray array];
            for(id e in (NSArray*)fp) if([e isKindOfClass:[NSString class]]&&[e hasPrefix:@"http"]&&![urls containsObject:e]) [urls addObject:e];
            if(urls.count){ SWLog([NSString stringWithFormat:@"AlbumSniff hit key=feed_pics n=%lu tag=076ALBUMCITY181",(unsigned long)urls.count]);
                SWAlbumStore160(suid,urls,@"feed_pics"); }
            else if(suid){ SWLog([NSString stringWithFormat:@"AlbumSniff feed_pics empty uidHash=%04llx -> neg tag=076ALBUMCITY181",(suid&0xffff)]);
                SWPicsV2Put(suid,@[]); [gAlbumEmpty addObject:@(suid)]; }
        }
        id alb=d[@"album"]; // EXP181 原版 profile album(dict: pid,url,audit_status)
        if([alb isKindOfClass:[NSArray class]]){
            NSMutableArray *urls=[NSMutableArray array];
            for(id e in (NSArray*)alb) if([e isKindOfClass:[NSDictionary class]]&&[e[@"url"] isKindOfClass:[NSString class]]) [urls addObject:e[@"url"]];
            if(urls.count){ SWLog([NSString stringWithFormat:@"AlbumSniff hit key=album n=%lu tag=076ALBUMCITY181",(unsigned long)urls.count]);
                SWAlbumStore160(suid,urls,@"album"); }
        }
        id fpw=d[@"feed_pics_width"];
        if([fpw isKindOfClass:[NSArray class]]){
            static int fwn=0; if(fwn++<8) SWLog([NSString stringWithFormat:@"AlbumSniff hit key=feed_pics_width n=%lu tag=076ALBUMCITY181",(unsigned long)[(NSArray*)fpw count]]);
        }
        for(id k in d) SWSniffWalk160(d[k],urlUid,depth+1);
    } else if([o isKindOfClass:[NSArray class]]){
        for(id e in (NSArray*)o) SWSniffWalk160(e,urlUid,depth+1);
    }
}
static void SWSniffData160(NSData *data,NSURL *url){
    if(!data.length||data.length>8000000) return;
    static NSData *k1=nil,*k2=nil,*k3=nil,*k4=nil,*k5=nil;
    if(!k1){ k1=[@"personal_card_album" dataUsingEncoding:NSUTF8StringEncoding];
             k2=[@"\"pics\"" dataUsingEncoding:NSUTF8StringEncoding];
             k3=[@"feed_pics" dataUsingEncoding:NSUTF8StringEncoding];
             k4=[@"\"album\"" dataUsingEncoding:NSUTF8StringEncoding];
             k5=[@"feed_pics_width" dataUsingEncoding:NSUTF8StringEncoding]; }
    NSRange R=NSMakeRange(0,data.length);
    BOOL hit=([data rangeOfData:k1 options:0 range:R].location!=NSNotFound)||
             ([data rangeOfData:k2 options:0 range:R].location!=NSNotFound)||
             ([data rangeOfData:k3 options:0 range:R].location!=NSNotFound)||
             ([data rangeOfData:k4 options:0 range:R].location!=NSNotFound)||
             ([data rangeOfData:k5 options:0 range:R].location!=NSNotFound);
    if(!hit) return;
    long long urlUid=0;
    NSArray *parts=[url.path componentsSeparatedByString:@"/"];
    for(NSUInteger i=0;i+1<parts.count;i++)
        if([parts[i] isEqualToString:@"users"]) urlUid=[parts[i+1] longLongValue];
    id json=[NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if(json){
        static int cen=0; if(cen++<12){ @try{ if([json isKindOfClass:[NSDictionary class]]){
            NSMutableArray *parts=[NSMutableArray array]; NSDictionary *dd=(NSDictionary*)json;
            for(NSString *k in dd){ id v=dd[k]; NSString *ty=[v isKindOfClass:[NSArray class]]?[NSString stringWithFormat:@"arr%lu",(unsigned long)[(NSArray*)v count]]:([v isKindOfClass:[NSDictionary class]]?[NSString stringWithFormat:@"dict%lu",(unsigned long)[(NSDictionary*)v count]]:([v isKindOfClass:[NSString class]]?[NSString stringWithFormat:@"str%lu",(unsigned long)[(NSString*)v length]]:[v isKindOfClass:[NSNumber class]]?@"num":NSStringFromClass([v class])));
                if([k rangeOfString:@"album" options:NSCaseInsensitiveSearch].location!=NSNotFound||[k rangeOfString:@"pic" options:NSCaseInsensitiveSearch].location!=NSNotFound||[k rangeOfString:@"feed" options:NSCaseInsensitiveSearch].location!=NSNotFound)
                    [parts addObject:[NSString stringWithFormat:@"%@=%@",k,ty]]; }
            if(parts.count){ NSString *pl=url.path?:@""; SWLog([NSString stringWithFormat:@"AlbumCensus62 path=%@ fields=%@ tag=076ALBUMCITY182",pl,[parts componentsJoinedByString:@","]]); }
        } }@catch(NSException *e){} }
        SWSniffWalk160(json,urlUid,0);
    }
}
typedef void (^SWSniffCompletion160)(NSData*,NSURLResponse*,NSError*);
static id (*gOrigDataTaskReq160)(id,SEL,id,id)=NULL;
static id sw_dataTaskReq160(id self,SEL _cmd,id req,id completion){
    static int n=0; if(n++<5) SWLog(@"entry NSURLSession.dataTaskWithRequest:completionHandler:");
    @try{ SW165CaptureBase([(NSURLRequest*)req URL]); SW180CaptureReq((NSURLRequest*)req); }@catch(NSException *e){} // EXP165+180 template
    SWSniffCompletion160 orig=completion;
    SWSniffCompletion160 wrapped=^(NSData *d,NSURLResponse *r,NSError *e){
        @try{ SWSniffData160(d,r.URL); }@catch(NSException *ex){}
        if(orig) orig(d,r,e);
    };
    return gOrigDataTaskReq160(self,_cmd,req,completion?wrapped:nil);
}
static id (*gOrigDataTaskURL160)(id,SEL,id,id)=NULL;
static id sw_dataTaskURL160(id self,SEL _cmd,id url,id completion){
    static int n=0; if(n++<5) SWLog(@"entry NSURLSession.dataTaskWithURL:completionHandler:");
    @try{ SW165CaptureBase((NSURL*)url); }@catch(NSException *e){} // EXP165
    SWSniffCompletion160 orig=completion;
    SWSniffCompletion160 wrapped=^(NSData *d,NSURLResponse *r,NSError *e){
        @try{ SWSniffData160(d,r.URL); }@catch(NSException *ex){}
        if(orig) orig(d,r,e);
    };
    return gOrigDataTaskURL160(self,_cmd,url,completion?wrapped:nil);
}
// Row height: EXP147 SWHookOwn skipped (not own method on nearby VC).
// Evidence fix: class_addMethod override on the delegate class itself;
// inherited IMP kept as orig, superclass untouched (EXP70 precedent).
static NSMutableDictionary *gOrigRowHeight160=nil; // className -> NSValue IMP
static double sw_rowHeight160(id self,SEL _cmd,id tv,id ip){
    NSValue *v=gOrigRowHeight160[NSStringFromClass([self class])];
    double (*orig)(id,SEL,id,id)=v?(double(*)(id,SEL,id,id))[v pointerValue]:NULL;
    double h=orig?orig(self,_cmd,tv,ip):80;
    @try{
        if(BHSwitchEnabled(BHKeyNearbyAlbum)&&SW163HeightOn()&&SW163StripOn()&&gRowUid160){ // EXP163 height switch (EXP283: strip must be on or no reserve)
            NSNumber *uid=gRowUid160[@(((NSIndexPath*)ip).row)];
            // EXP167 align orig row-height rule (dad-confirmed orig log
            // 12:09:41): orig height 80, add height ONLY on cache-cell
            //判定 hit. Verify the visible cell at this row really is
            // that uid (stale row->uid map after reuse = wrong-row +88).
            // EXP168: log22a963fd died right after dual done, no refresh
            // log. 167 heightForRow called cellForRowAtIndexPath during
            // begin/endUpdates height recalc -> host cellForRow/setUser
            // reentry. Never query cells from heightForRow; row->uid map
            // only (refresh revalidates visible cell uid before strip).
            // EXP175 dad correction + orig ref img: no-album rows keep
            // original compact height; ONLY cache-hit (pics) or locked
            // rows reserve +88 for the strip under the signature.
            // (EXP173 uniform +88 superseded, code kept in history.)
            // EXP283 (TB-20261225-01): restore the correct half of EXP195 —
            // ONLY rows with real cached pics reserve the strip height. No pics,
            // not fetched yet, or negative cache => original compact height.
            // EXP196 crash root: rows with cache did not build a strip yet still
            // reserved. This round reserves and builds under the same condition;
            // if strip build fails (strip-skip) the uid is added to g283StripFail
            // and the next height query returns base height again (rollback).
            long long u=[uid longLongValue];
            BOOL hasPics=uid && [(NSArray*)(gAlbumCache[@(u)]?:@[]) count]>0;
            BOOL failed=g283StripFail&&[g283StripFail containsObject:@(u)];
            if(failed){
                double t=[[g283StripFailTime objectForKey:@(u)] doubleValue];
                double now=[[NSDate date] timeIntervalSince1970];
                if(!t||now-t>2.0){ [g283StripFail removeObject:@(u)]; if(g283StripFailTime) [g283StripFailTime removeObjectForKey:@(u)]; failed=NO; } // EXP285: no-room may only block 2s, self-heal
            }
            BOOL native=SW284NativeOn();
            NSInteger ready=native?([g283ReadyCount[@(u)] integerValue]):(hasPics?1:0);
            BOOL show=hasPics; // EXP285: URL presence drives row height; ready gate removed (was self-lock)
            if(show&&!failed){
                CGFloat extra=SW283_STRIP_H;
                if(native){
                    CGFloat bottom=[[g283ContentBottom objectForKey:@(u)] doubleValue];
                    if(bottom<=0) bottom=SW283_BASE_H;
                    CGFloat need=MAX(SW283_BASE_H,bottom)+SW283_STRIP_H;
                    CGFloat needTotal=[[g288NeedTotal objectForKey:@(u)] doubleValue];
                    if(needTotal>need) need=needTotal;
                    extra=MAX(0.0,need-h);
                }
                if(extra>0){
                    h+=extra;
                    static int n283=0; if(n283++<20) SWLog284([NSString stringWithFormat:@"height row=%ld uid=%@ base=%.0f add=%.0f ready=%ld native=%d",(long)((NSIndexPath*)ip).row,SW283Hash(u),h-extra,extra,(long)ready,native?1:0]);
                }
            }
        }
    }@catch(NSException *e){}
    return h;
}
static void SWInstallRowHeight160(Class cls){
    if(!cls) return;
    if(!gOrigRowHeight160) gOrigRowHeight160=[NSMutableDictionary dictionary];
    NSString *name=NSStringFromClass(cls);
    if(gOrigRowHeight160[name]) return;
    SEL sel=@selector(tableView:heightForRowAtIndexPath:);
    Method m=class_getInstanceMethod(cls,sel);
    if(!m){ SWLog([NSString stringWithFormat:@"hook nearby.heightForRow no-method cls=%@",name]); return; }
    IMP orig=method_getImplementation(m);
    const char *enc=method_getTypeEncoding(m);
    gOrigRowHeight160[name]=[NSValue valueWithPointer:(void*)orig];
    BOOL added=class_addMethod(cls,sel,(IMP)sw_rowHeight160,enc);
    if(!added){ // own method exists: replace on this class only
        method_setImplementation(m,(IMP)sw_rowHeight160);
    }
    SWLog([NSString stringWithFormat:@"hook nearby.heightForRow ok cls=%@ added=%d enc=%s",name,added,enc?:"?"]);
}
static void SW170InstallCellForRow(Class cls); // EXP170
static void SWAlbumCell160(UIView *cell,long long uid){
    { static int h205=0; if(h205++<8){ NSMutableArray *hid=[NSMutableArray array];
        NSMutableArray *st=[NSMutableArray arrayWithObject:(UIView*)cell];
        while(st.count){ UIView *v=st.lastObject; [st removeLastObject];
            if(v.hidden&&v!=cell){ CGRect r=[v convertRect:v.bounds toView:(UIView*)cell];
                if(r.origin.y>20&&r.origin.y<70&&r.size.height<40){
                    NSString *tx=[v isKindOfClass:[UILabel class]]?((UILabel*)v).text:@"";
                    [hid addObject:[NSString stringWithFormat:@"%@/%@/%.0f,%.0f/%.0fx%.0f",NSStringFromClass([v class]),tx?:@"-",r.origin.x,r.origin.y,r.size.width,r.size.height]]; } }
            [st addObjectsFromArray:v.subviews]; }
        SWLog([NSString stringWithFormat:@"v205 hidden-row uid=%lld n=%lu %@ tag=076ALBUMCITY205",uid,(unsigned long)hid.count,[hid componentsJoinedByString:@" ; "]]); } }
    { static int d196=0; if(d196++<10) SWLog([NSString stringWithFormat:@"v196 decorate uid=%lld cls=%@ cellH=%.0f tag=076ALBUMCITY196",uid,NSStringFromClass([cell class]),((UIView*)cell).bounds.size.height]); }
    { static int d199=0; if(d199++<6){ // EXP199: dump tag-row labels + live window presence
        NSMutableArray *st=[NSMutableArray arrayWithObject:cell]; NSMutableArray *labs=[NSMutableArray array];
        BOOL live=NO; NSString *liveCls=nil;
        while(st.count){ UIView *v=st.lastObject; [st removeLastObject];
            NSString *cn=NSStringFromClass([v class]);
            if([cn rangeOfString:@"Live" options:NSCaseInsensitiveSearch].location!=NSNotFound){ live=YES; liveCls=cn; }
            if([v isKindOfClass:[UILabel class]]){ UILabel *l=(UILabel*)v; if(l.text.length){ CGRect r=[l convertRect:l.bounds toView:cell]; if(r.origin.y>=14&&r.origin.y<=90) [labs addObject:[NSString stringWithFormat:@"%@%@(%.0f,%.0f)",l.hidden?@"[H]":@"",l.text,r.origin.x,r.origin.y]]; } }
            [st addObjectsFromArray:v.subviews]; }
        SWLog([NSString stringWithFormat:@"v199 cell uid=%lld h=%.0f live=%d liveCls=%@ labels=%@ tag=076ALBUMCITY199",uid,((UIView*)cell).bounds.size.height,live?1:0,liveCls?:@"-",[labs componentsJoinedByString:@"|"]]);
    } }
    @try{
        if(uid) objc_setAssociatedObject(cell,@"swUid163",@(uid),OBJC_ASSOCIATION_RETAIN_NONATOMIC); // EXP163 visible-match fallback
        if(uid && ![(NSArray*)(gAlbumCache[@(uid)]?:@[]) count]){ @try{ SW194FetchAlbum(uid); }@catch(NSException*e){} } // EXP195 每行无图即取(宿主详情接口)
        __weak UIView *wc163=cell; long long u163=uid;
        dispatch_async(dispatch_get_main_queue(),^{ // EXP163: at setUser cell may not be in table yet, rowUid was never recorded (162 refreshVisible=0)
            UIView *c=wc163; if(!c||!u163) return;
            UIView *sup=c.superview; while(sup&&![sup isKindOfClass:[UITableView class]]) sup=sup.superview;
            if(sup){ NSIndexPath *ip=[(UITableView*)sup indexPathForCell:(UITableViewCell*)c];
                if(ip){ if(!gRowUid160) gRowUid160=[NSMutableDictionary dictionary]; gRowUid160[@(ip.row)]=@(u163); } }
        });
        UIView *sup=cell.superview; while(sup&&![sup isKindOfClass:[UITableView class]]) sup=sup.superview;
        if(sup){
            UITableView *tv=(UITableView*)sup;
            NSString *dn=tv.delegate?NSStringFromClass([tv.delegate class]):nil;
            if(dn&&[dn containsString:@"Nearby"]&&![dn containsString:@"Menu"]&&![dn containsString:@"TopFix"]){
                SWInstallRowHeight160([tv.delegate class]); SW170InstallCellForRow([tv.delegate class]); } // EXP283: only the real nearby list table, never BDNearbyMenu / TopFix header table
            NSIndexPath *ip=[tv indexPathForCell:(UITableViewCell*)cell];
            if(ip&&uid){ if(!gRowUid160) gRowUid160=[NSMutableDictionary dictionary]; gRowUid160[@(ip.row)]=@(uid); }
        }
        if(uid&&![gAlbumReq162 containsObject:@(uid)]&&(!gAlbumCache[@(uid)]||!SW166PvDone(uid))){
            if(!gAlbumReq162) gAlbumReq162=[NSMutableSet set];
            [gAlbumReq162 addObject:@(uid)];
            { static int tn171=0; if(tn171++<12) SWLog([NSString stringWithFormat:
                @"v171 fetch trigger uidHash=%04llx cache=%lu pw=%d pv=%d base=%d inflight=%ld tag=076ALBUMCITY171",
                (uid&0xffff),(unsigned long)[(NSArray*)(gAlbumCache[@(uid)]?:@[]) count],
                SW166PwDone(uid),SW166PvDone(uid),g165Base?1:0,(long)gAlbumInflight]); }
            // EXP171 log3b0da50f: fetch=0 with no log line at all. Req162 was
            // marked before dispatch and any throw (e.g. captured-headers
            // dict mutated by host while enumerated) was swallowed by this
            // function's @try, so the uid was never retried. Log + unmark.
            @try{ SW194FetchAlbum(uid); }@catch(NSException *e171){
                [gAlbumReq162 removeObject:@(uid)];
                SWLog([NSString stringWithFormat:@"v171 fetch trigger exception %@ uidHash=%04llx tag=076ALBUMCITY171",e171.name,(uid&0xffff)]); }
        } // EXP166 cached public still fetches privacy once
    }@catch(NSException *e){}
}
__attribute__((constructor)) static void SWAlbum160Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWHook([NSURLSession class],@"dataTaskWithRequest:completionHandler:",(IMP)sw_dataTaskReq160,(IMP*)&gOrigDataTaskReq160,@"urlsession.dataTaskReq160");
        SWHook([NSURLSession class],@"dataTaskWithURL:completionHandler:",(IMP)sw_dataTaskURL160,(IMP*)&gOrigDataTaskURL160,@"urlsession.dataTaskURL160");
        SWInstallRowHeight160(objc_getClass("BDNearbyBViewController"));
        Class mf283=objc_getClass("BDNearbyMakeFriendsSubPageController"); // EXP283: original nearby list delegate (HushNearby hook registry 0x139e9c)
        SWInstallRowHeight160(mf283);
        SW170InstallCellForRow(mf283);
        SWLog(@"[Album283] install done (TB-20261225-01 rowheight+queue+probe) target=BDNearbyMakeFriendsSubPageController");
        SWLog284([NSString stringWithFormat:@"install done TB-20261225-02 native=%d fast=%d glass=%d tagfix=%d",SW284NativeOn()?1:0,SW284FastOn()?1:0,SW284GlassOn()?1:0,SW284RoleFixOn()?1:0]);
        __block NSUInteger lastCount=0;
        [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:YES block:^(NSTimer *t){
            NSUInteger c=gAlbumCache.count;
            if(c!=lastCount){ lastCount=c; } SWAlbumDrain162(); SW163PersistIfChanged(); SW171ProactiveVisible(); // EXP171 proactive visible fetch // EXP163 orig-format persist // EXP162: 1s tick no longer full-refreshes (orig has none)
        }];
    });
}

// ---------- nearby cell decoration ----------
// EXP184: 标签行收紧（最小实验，开关 BHSwitch_184_tag_tight 默认开）。
// 目标: 收掉 age/height/weight 条右侧"空灰尾巴(分隔细线 | | |)"，后颗标签与信息条同行紧贴。
// 证据缺口: 原版数值未挖出；此为实现层最小实验(仅隐藏末尾分隔细线,不硬改宿主 frame)。
static NSInteger SW184TightenTrailing(UIView *content, CGRect pillR){
    return 0; // EXP192: stop (could hide sibling small tags)
    if(!BHSwitchEnabled(@"BHSwitch_184_tag_tight")) return 0;
    NSInteger hid=0;
    NSMutableArray *stack=[NSMutableArray arrayWithObject:content];
    CGFloat cutoff=CGRectGetMaxX(pillR)-2;
    while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
        if(v.tag==12901){ continue; }
        CGRect r=[v convertRect:v.bounds toView:content];
        BOOL sameRow=(fabs(r.origin.y-pillR.origin.y)<pillR.size.height*0.6+4)&&(r.origin.y<pillR.origin.y+pillR.size.height+6);
        BOOL sep=NO;
        if([v isKindOfClass:[UILabel class]]){ NSString *t=[((UILabel*)v).text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]; if(!t.length||[t isEqualToString:@"|"]||[t isEqualToString:@"/"]||[t isEqualToString:@"·"]) sep=YES; }
        if(r.size.width>0&&r.size.width<=2&&r.size.height<20) sep=YES; // divider
        if(sep&&sameRow&&r.origin.x>cutoff&&!v.hidden){ v.hidden=YES; hid++; }
        [stack addObjectsFromArray:v.subviews];
    }
    return hid;
}
static void SWAnchorChip(UIView *cell,UIView *content,NSArray *labels,NSString *attr,NSSet *body){
    if(1) return; // EXP235: attr 统一走 roleLab 约束, 旧 chip 停画
    // EXP218: 改走"同一图层"内联(把属性并进宿主信息行的文本), 不再画浮动 chip, 从根本上消除错位/重叠。
    if([content viewWithTag:12901]) [[content viewWithTag:12901] removeFromSuperview];
    return;

    UIFont *chipFontOverride=nil; CGFloat chipHOverride=0, chipCornerOverride=0; (void)chipHOverride; // EXP217
    UILabel *oldChip162=(UILabel*)[content viewWithTag:12901]; // EXP162: keep until anchor known, reuse if same
    UILabel *best=nil; CGRect bestR=CGRectZero;
    for(UILabel *l in labels){
        NSString *base=[[l.text componentsSeparatedByString:@" / "] firstObject];
        if(!base||![body containsObject:base]) continue;
        if(!BHSwitchEnabled(@"BHSwitch_186_inline_attr") && ![l.text isEqualToString:base]) l.text=base; // EXP187: inline 模式绝不截断(截断吞掉身材/属性段)
        UIView *pill=l.superview?:l;
        CGRect pr=[pill convertRect:pill.bounds toView:content];
        // sanity: tag pill sits right of avatar on tag row; log had chipX=104 (nickname row) = bad anchor
        if(pr.origin.x<70||CGRectGetMaxX(pr)<170||pr.origin.y<38||pr.origin.y>68||pr.size.height<12||pr.size.height>28){ // EXP180 y34=nickname row (179 screenshot pill above row), tag row y>=38 (log chip y42 ok)
            static int bn=0; if(bn++<10) SWLog([NSString stringWithFormat:@"attr anchor rejected pill=%.0f,%.0f,%.0f,%.0f",pr.origin.x,pr.origin.y,pr.size.width,pr.size.height]);
            continue;
        }
        if(!best||pr.origin.y<bestR.origin.y){ best=l; bestR=pr; }
    }
    if(!best){ // EXP214: 无身材标签时, 用信息行 KG 作锚 -> 属性占身材位(对齐)
        for(UILabel *l in labels){
            NSString *t=l.text; if(!t.length||t.length>8) continue;
            if([t rangeOfString:@"KG" options:NSCaseInsensitiveSearch].location==NSNotFound) continue;
            CGRect r=[l convertRect:l.bounds toView:content];
            if(r.origin.y<26||r.origin.y>52) continue;
            best=l; bestR=r; break;
        }
    }
    if(!best){ // retry once after next layout pass
        __weak UIView *wc=cell;
        dispatch_async(dispatch_get_main_queue(),^{
            if(!wc) return;
            NSString *a=objc_getAssociatedObject(wc,@"swAttr"); if(!a) return;
            if([wc viewWithTag:12901]) return;
            [wc layoutIfNeeded];
            NSMutableArray *ls=[NSMutableArray array]; NSMutableArray *st=[NSMutableArray arrayWithObject:wc];
            while(st.count){ UIView *v=st.lastObject; [st removeLastObject];
                if([v isKindOfClass:[UILabel class]]) [ls addObject:v]; [st addObjectsFromArray:v.subviews]; }
            UIView *ct=[wc respondsToSelector:@selector(contentView)]?[(UITableViewCell*)wc contentView]:wc;
            // second pass without retry: inline anchor via recursion guard tag
            if(objc_getAssociatedObject(wc,@"swChipRetry")) return;
            objc_setAssociatedObject(wc,@"swChipRetry",@1,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            SWAnchorChip(wc,ct,ls,a,body);
            objc_setAssociatedObject(wc,@"swChipRetry",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        });
        return;
    }
    if(0){ // EXP191: 停用内联合并(曾隐藏宿主小标签导致空白/串位), 保留宿主原生标签
        if(oldChip162) [oldChip162 removeFromSuperview];
        NSString *orig189=objc_getAssociatedObject(best,@"sw189orig");
        if(!orig189){ orig189=best.text?:@""; objc_setAssociatedObject(best,@"sw189orig",orig189,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
        CGRect ir=[best convertRect:best.bounds toView:content];
        NSMutableString *merged=[orig189 mutableCopy];
        NSMutableArray *hide189=[NSMutableArray array];
        NSMutableArray *stack=[NSMutableArray arrayWithObject:content];
        while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
            [stack addObjectsFromArray:v.subviews];
            if(![v isKindOfClass:[UILabel class]]) continue;
            UILabel *lb2=(UILabel*)v; if(lb2==best) continue;
            NSString *tt=lb2.text; if(!tt.length||tt.length>6) continue;
            BOOL hasCJK=NO; for(NSUInteger ci=0;ci<tt.length;ci++){ unichar ch=[tt characterAtIndex:ci]; if(ch>=0x4E00&&ch<=0x9FFF){hasCJK=YES;break;} }
            // 只并 CJK 或 纯数字(角色数字)且未被并入
            BOOL num=YES; for(NSUInteger ci=0;ci<tt.length;ci++){ unichar ch=[tt characterAtIndex:ci]; if(!((ch>='0'&&ch<='9')||ch=='.')){num=NO;break;} }
            if(!hasCJK&&!num) continue;
            if([tt containsString:@"cm"]||[tt containsString:@"CM"]||[tt containsString:@"kg"]||[tt containsString:@"KG"]||[tt containsString:@"条动态"]||[tt containsString:@"新资料"]||[tt containsString:@"有照片"]||[tt containsString:@"新动态"]) continue;
            if([merged containsString:tt]) continue;
            CGRect lr=[lb2 convertRect:lb2.bounds toView:content];
            if(lr.size.height<8||lr.size.height>30) continue;
            // 仅取信息行附近那一带(±40px)，避免并入签名/昵称
            if(lr.origin.y < ir.origin.y-40 || lr.origin.y > ir.origin.y+ir.size.height+80) continue; // EXP190 放宽到下一行小标签
            [merged appendFormat:@"/%@",tt];
            UIView *pill=lb2.superview?:lb2; [hide189 addObject:pill];
        }
        if(![merged isEqualToString:best.text]){ best.text=merged; }
        for(UIView *hv in hide189){ if(!hv.hidden){ hv.hidden=YES; objc_setAssociatedObject(hv,@"sw189hid",@1,OBJC_ASSOCIATION_RETAIN_NONATOMIC);} }
        static int in189=0; if(in189++<10) SWLog([NSString stringWithFormat:@"v189 inline-merge text=%@ hid=%lu tag=076ALBUMCITY189",best.text?:@"",(unsigned long)hide189.count]);
        return;
    }
    // EXP216: 样式/几何全部克隆宿主信息 pill(KG 那颗), 做到"像原生"
    UILabel *refLab=nil;
    for(UILabel *l in labels){
        NSString *t=l.text; if(!t.length||t.length>8) continue;
        if([t rangeOfString:@"KG" options:NSCaseInsensitiveSearch].location==NSNotFound) continue;
        CGRect r=[l convertRect:l.bounds toView:content];
        if(r.origin.y<26||r.origin.y>52) continue;
        refLab=l; break;
    }
    UIFont *chipFont=refLab.font?:[UIFont systemFontOfSize:12];
    UIView *refPill=refLab.superview;
    CGRect refPillR=refPill?[refPill convertRect:refPill.bounds toView:content]:CGRectZero;
    CGFloat pillH=(refPillR.size.height>10&&refPillR.size.height<34)?refPillR.size.height:20;
    UIColor *pillBg=(refPill&&refPill.backgroundColor)?refPill.backgroundColor:[[UIColor labelColor] colorWithAlphaComponent:.07];
    CGFloat pillCorner=(refPill&&refPill.layer.cornerRadius>0)?refPill.layer.cornerRadius:pillH/2.0;
    CGFloat cw=MAX(24,[attr sizeWithAttributes:@{NSFontAttributeName:chipFont}].width+14);
    CGRect chipFrame162;
    if(BHSwitchEnabled(@"BHSwitch_184_tag_tight")){ // EXP217: 字号/高度按宿主信息行字号, 位置贴 KG 右缘并与动态 pill 避让
        UIFont *lf=[UIFont systemFontOfSize:12];
        CGFloat tw=[attr sizeWithAttributes:@{NSFontAttributeName:lf}].width;
        CGFloat cw=tw+14;
        CGFloat pillH=22;
        CGRect lr=[best convertRect:best.bounds toView:content];
        CGFloat x0=CGRectGetMaxX(lr)+6;
        CGFloat cy=lr.origin.y+lr.size.height/2.0;
        chipFrame162=CGRectMake(x0,cy-pillH/2.0,cw,pillH);
        chipFontOverride=lf; chipHOverride=pillH; chipCornerOverride=pillH/2.0;
        // 与右侧 "N条动态" 避让: 动态 pill 右移到 chip 之后(原版角色/徽章重摆)
        for(UILabel *l in labels){
            NSString *t=l.text; if(!t.length||![t containsString:@"条动态"]) continue;
            UIView *dp=l.superview?:l; CGRect dr=[dp convertRect:dp.bounds toView:content];
            CGFloat needX=CGRectGetMaxX(chipFrame162)+6;
            if(dr.origin.x<needX){
                dp.frame=CGRectMake(dp.frame.origin.x+(needX-dr.origin.x), dp.frame.origin.y, dp.frame.size.width, dp.frame.size.height);
                static int mv=0; if(mv++<5) SWLog([NSString stringWithFormat:@"v217 dyn-pill shift %.0f tag=076ALBUMCITY217",needX-dr.origin.x]);
            }
            break;
        }
        static int tn217=0; if(tn217++<10) SWLog([NSString stringWithFormat:@"v217 attr-chip x=%.0f y=%.0f w=%.0f h=%.0f font=%.1f refH=%.0f tag=076ALBUMCITY217",chipFrame162.origin.x,chipFrame162.origin.y,cw,pillH,lf.pointSize,lr.size.height]);
    } else {
        chipFrame162=CGRectMake(CGRectGetMaxX(bestR)+4,bestR.origin.y,cw,bestR.size.height);
    }
    if(oldChip162&&[oldChip162.text isEqualToString:attr]
       &&fabs(oldChip162.frame.origin.x-chipFrame162.origin.x)<1&&fabs(oldChip162.frame.origin.y-chipFrame162.origin.y)<1)
        return; // EXP162 chip idempotent: same attr+anchor, no remove/re-add on every layout
    if(oldChip162) [oldChip162 removeFromSuperview];
    UILabel *chip=[[UILabel alloc] initWithFrame:chipFrame162];
    chip.tag=12901; chip.text=attr; chip.textAlignment=NSTextAlignmentCenter;
    chip.font=chipFontOverride?:chipFont; chip.textColor=[UIColor secondaryLabelColor];
    chip.backgroundColor=pillBg; chip.layer.cornerRadius=(chipCornerOverride>0?chipCornerOverride:pillCorner); chip.clipsToBounds=YES;
    chip.layer.cornerRadius=6; chip.clipsToBounds=YES;
    [content addSubview:chip];
    static int n=0; if(n++<10) SWLog([NSString stringWithFormat:@"attr shown %@ chip=%.0f,%.0f",attr,chip.frame.origin.x,chip.frame.origin.y]);
    @try{ NSInteger hid184=SW184TightenTrailing(content,bestR); static int tn=0; if((tn++<10)||hid184) SWLog([NSString stringWithFormat:@"v184 tag-tight hid=%ld chip=%.0f,%.0f tag=076ALBUMCITY184",(long)hid184,chip.frame.origin.x,chip.frame.origin.y]); }@catch(NSException*e){}
    // EXP179 chip misplace: 178 log chip y=34 and y=42 same session =
    // anchor read before host layout settled, chip stayed on row above.
    // Re-anchor once next runloop; idempotent check above stops loops.
    if(!objc_getAssociatedObject(cell,@"swChip179Deferred")){
        objc_setAssociatedObject(cell,@"swChip179Deferred",@1,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        __weak UIView *wc179=cell;
        dispatch_async(dispatch_get_main_queue(),^{
            if(!wc179) return;
            NSString *a179=objc_getAssociatedObject(wc179,@"swAttr"); if(!a179) return;
            [wc179 layoutIfNeeded];
            NSMutableArray *ls179=[NSMutableArray array]; NSMutableArray *st179=[NSMutableArray arrayWithObject:wc179];
            while(st179.count){ UIView *v179=st179.lastObject; [st179 removeLastObject];
                if([v179 isKindOfClass:[UILabel class]]&&v179.tag!=12901) [ls179 addObject:v179];
                [st179 addObjectsFromArray:v179.subviews]; }
            UIView *ct179=[wc179 respondsToSelector:@selector(contentView)]?[(UITableViewCell*)wc179 contentView]:wc179;
            SWAnchorChip(wc179,ct179,ls179,a179,body); // flag still set: no re-defer loop
            objc_setAssociatedObject(wc179,@"swChip179Deferred",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        });
    }
}

// EXP133 emoji/dynamic pill in tag row: screenshot shows image-type pill
// (yellow face image, no text label) after body tag; EXP131 only hid
// text-emoji labels so it survived. Hide tag-row pills that carry a small
// image (or emoji/attachment-only text) and no meaningful text. Info pill
// (digits/CJK), attr chip (ours), dynamic-count pill (CJK) are meaningful
// and never touched; signature row (y>70) and nickname row (y<22) excluded.
static BOOL SWTextMeaningful(NSString *t){
    for(NSUInteger i=0;i<t.length;i++){
        unichar c=[t characterAtIndex:i];
        if((c>='0'&&c<='9')||(c>='A'&&c<='Z')||(c>='a'&&c<='z')||(c>=0x4E00&&c<=0x9FFF)) return YES;
    }
    return NO;
}
static void SW170CollapseBlank(UIView *seg,UIView *content); // EXP170
static void SW170CleanSignature(UIView *cell,UIView *content); // EXP170
static BOOL SW200HasCJK(UIView *root){
    NSMutableArray *st=[NSMutableArray arrayWithObject:root];
    while(st.count){ UIView *v=st.lastObject; [st removeLastObject];
        if([v isKindOfClass:[UILabel class]]){ NSString *t=((UILabel*)v).text;
            for(NSUInteger i=0;i<t.length;i++){ unichar c=[t characterAtIndex:i]; if(c>=0x4E00&&c<=0x9FFF) return YES; } }
        [st addObjectsFromArray:v.subviews]; }
    return NO;
}
static void SWHideEmojiPills(UIView *cell,UIView *content){
    static BOOL busy=NO; if(busy) return; busy=YES; // EXP219: 恢复(含CJK/数字不藏)
    // restore first: reused pill may now hold real text
    NSMutableArray *all=[NSMutableArray array];
    NSMutableArray *st=[NSMutableArray arrayWithObject:cell];
    while(st.count){ UIView *v=st.lastObject; [st removeLastObject];
        [all addObject:v]; [st addObjectsFromArray:v.subviews]; }
    for(UIView *v in all) if(objc_getAssociatedObject(v,@"swEmojiHidden")){
        v.hidden=NO;
        objc_setAssociatedObject(v,@"swEmojiHidden",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    CGFloat cw=content.bounds.size.width;
    for(UIView *v in all){
        if(v==cell||v==content||v.tag==12901||v.tag==12701||v.hidden) continue;
        BOOL isImg=[v isKindOfClass:[UIImageView class]]&&((UIImageView*)v).image
                   &&v.bounds.size.width<=36&&v.bounds.size.height<=36;
        BOOL isEmojiText=[v isKindOfClass:[UILabel class]]&&((UILabel*)v).text.length
                   &&((UILabel*)v).text.length<=4&&!SWTextMeaningful(((UILabel*)v).text);
        if(isEmojiText){ // EXP194: 含中文或数字 -> 不是表情
            NSString *t2=((UILabel*)v).text; BOOL keepT=NO;
            for(NSUInteger ci=0;ci<t2.length;ci++){ unichar ch=[t2 characterAtIndex:ci]; if((ch>=0x4E00&&ch<=0x9FFF)||(ch>='0'&&ch<='9')){ keepT=YES; break; } }
            if(keepT) isEmojiText=NO;
        }
        if(isEmojiText){ // EXP188: 含中文(身材/角色如 肉壮/偏胖/匀称/其他)绝不当作 emoji 隐藏
            NSString *tt=((UILabel*)v).text; BOOL cjk=NO;
            for(NSUInteger ci=0;ci<tt.length;ci++){ unichar ch=[tt characterAtIndex:ci]; if(ch>=0x4E00&&ch<=0x9FFF){ cjk=YES; break; } }
            if(cjk) isEmojiText=NO;
        }
        // EXP220: 只对"信息行小 pill 内的图片"隐藏(纯表情); 大头像/封面(大尺寸)不动
        if(isImg){
            UIView *pv=v.superview;
            CGSize ps=pv?pv.bounds.size:CGSizeZero;
            if(ps.width<40 && ps.height<40 && pv.superview && pv.superview!=cell){ /* 小 pill 内图片=表情 */ }
            else continue;
        }
        if(!isImg && !isEmojiText) continue;
        // ascend to pill container (gray rounded bg), stop at tag-row container
        UIView *root=v;
        // EXP169: log44324432 emoji pill hidden frame=19x15 img=1 yet blank
        // gray pill remained + emoji pill still shown: ascend stopped at
        // inner view, pill bg container is a higher ancestor. Walk all
        // ancestors, keep highest that still fits pill geometry.
        for(UIView *sup=v.superview; sup&&sup!=content&&sup!=cell; sup=sup.superview){
            CGRect sr=[sup convertRect:sup.bounds toView:content];
            if(sr.size.width>=16&&sr.size.width<=96&&sr.size.height>=12&&sr.size.height<=34
               &&sr.origin.y>=20&&sr.origin.y<=72&&sr.origin.x>=70) root=sup;
        }
        CGRect r=[root convertRect:root.bounds toView:content];
        if(r.origin.y<22||r.origin.y>70||r.size.height<12||r.size.height>32) continue;
        if(r.origin.x<70||CGRectGetMaxX(r)>cw-56||r.size.width<16||r.size.width>96) continue;
        if(root.tag==12901||root.tag==12701) continue;
        // any meaningful text inside root -> real pill, keep
        BOOL meaningful=NO;
        NSMutableArray *st2=[NSMutableArray arrayWithObject:root];
        while(st2.count){ UIView *x=st2.lastObject; [st2 removeLastObject];
            if([x isKindOfClass:[UILabel class]]&&SWTextMeaningful(((UILabel*)x).text)){ meaningful=YES; break; }
            [st2 addObjectsFromArray:x.subviews]; }
        if(meaningful) continue;
        if(SW200HasCJK(root)) continue; // EXP200: 含中文(身材/角色/标签)绝不隐藏
        if(!root.hidden){
            static int en=0; if(en++<8) SWLog([NSString stringWithFormat:
                @"emoji pill hidden cls=%@ frame=%.0f,%.0f,%.0f,%.0f img=%d",
                NSStringFromClass([root class]),r.origin.x,r.origin.y,r.size.width,r.size.height,isImg]);
        }
        root.hidden=YES;
        objc_setAssociatedObject(root,@"swEmojiHidden",@1,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    // EXP169 blank pill: tag-row pill container with no meaningful text
    // and no visible image (dynamic/emoji content already hidden/empty)
    for(UIView *v in all){
        if(v==cell||v==content||v.tag==12901||v.tag==12701||v.hidden) continue;
        CGRect r=[v convertRect:v.bounds toView:content];
        if(r.origin.y<22||r.origin.y>70||r.origin.x<70||CGRectGetMaxX(r)>cw-56) continue;
        if(r.size.width<16||r.size.width>96||r.size.height<12||r.size.height>32) continue;
        if(!v.backgroundColor&&v.layer.cornerRadius<4) continue;
        BOOL hasContent=NO;
        NSMutableArray *st3=[NSMutableArray arrayWithObject:v];
        while(st3.count){ UIView *x=st3.lastObject; [st3 removeLastObject];
            if(x!=v&&!x.hidden){
                if([x isKindOfClass:[UILabel class]]&&SWTextMeaningful(((UILabel*)x).text)) hasContent=YES;
                if([x isKindOfClass:[UIImageView class]]&&((UIImageView*)x).image) hasContent=YES;
            }
            [st3 addObjectsFromArray:x.subviews]; }
        if(hasContent) continue;
        if(SW200HasCJK(v)) continue; // EXP201: 含中文(身材/角色)的 pill 绝不按空白隐藏
        v.hidden=YES;
        objc_setAssociatedObject(v,@"swEmojiHidden",@1,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        // EXP179 thin divider residue: orig info pill segments split by
        // thin divider views (ref img); blank seg hidden but divider
        // siblings stayed = "| | |" strips (178 screenshot, blank
        // frames y64 w22-44 levels=0 x7/8). Hide only thin same-band
        // divider siblings of the blank seg; restore via swEmojiHidden.
        if(v.superview) for(UIView *dv in v.superview.subviews){
            if(dv==v||dv.hidden||dv.tag==12901||dv.tag==12701) continue;
            CGRect df=dv.frame;
            BOOL thin=(df.size.width<=3&&df.size.height>=8&&df.size.height<=34)||
                      ([dv isKindOfClass:[UILabel class]]&&((UILabel*)dv).text.length<=2&&!SWTextMeaningful(((UILabel*)dv).text));
            if(thin&&fabs(df.origin.y-v.frame.origin.y)<10&&
               fabs(CGRectGetMidX(df)-CGRectGetMidX(v.frame))<v.frame.size.width+16){
                if(SW200HasCJK(dv)) continue; // EXP200 含中文不隐藏
                dv.hidden=YES;
                objc_setAssociatedObject(dv,@"swEmojiHidden",@1,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                static int dn179=0; if(dn179++<8) SWLog179([NSString stringWithFormat:@"divider hidden w=%.0f h=%.0f",df.size.width,df.size.height]);
            } }
        static int bn169=0; if(bn169++<8) SWLog([NSString stringWithFormat:
            @"v169 blank pill hidden frame=%.0f,%.0f,%.0f,%.0f tag=076ALBUMCITY169",
            r.origin.x,r.origin.y,r.size.width,r.size.height]);
        SW171CollapseBlank(v,content); // EXP171 multi-level collapse (170 highest-ancestor only left placeholder)
    }
    SW170CleanSignature(cell,content); // EXP170 empty signature segments/separators
    busy=NO;
}
// ===== EXP284: native strip helpers (thumb-ready only, no placeholder) =====
static UIImage *SW284CachedImage(NSString *url){
    if(!url.length) return nil;
    if(!g284ThumbImage) g284ThumbImage=[NSMutableDictionary dictionary];
    UIImage *cached=g284ThumbImage[url];
    if(cached) return cached;
    Class c=NSClassFromString(@"SDImageCache");
    if(c){
        id cache=nil; SEL ss=NSSelectorFromString(@"sharedImageCache");
        if([c respondsToSelector:ss]) cache=((id(*)(id,SEL))objc_msgSend)(c,ss);
        for(NSString *seln in @[@"imageFromCacheForKey:",@"imageFromMemoryCacheForKey:",@"imageFromDiskCacheForKey:"]){
            SEL s=NSSelectorFromString(seln);
            if(cache&&[cache respondsToSelector:s]){
                id im=((id(*)(id,SEL,id))objc_msgSend)(cache,s,url);
                if([im isKindOfClass:[UIImage class]]){ g284ThumbImage[url]=im; return (UIImage*)im; }
            }
        }
    }
    return nil;
}
static NSInteger SW284ReadyCount(long long uid){
    NSArray *urls=gAlbumCache[@(uid)]; if(!urls.count) return 0;
    NSInteger n=0;
    for(NSString *u in urls){ if([SW284CachedImage(u) isKindOfClass:[UIImage class]]) n++; }
    if(!g283ReadyCount) g283ReadyCount=[NSMutableDictionary dictionary];
    g283ReadyCount[@(uid)]=@(n);
    return n;
}
static void __attribute__((unused)) SW284EnsureThumb(long long uid,NSString *url){
    if(!uid||!url.length) return;
    if(!g284ThumbBusy) g284ThumbBusy=[NSMutableSet set];
    if(!g284ThumbImage) g284ThumbImage=[NSMutableDictionary dictionary];
    if(g284ThumbImage[url]) return;
    if([g284ThumbBusy containsObject:url]) return;
    if(SW284CachedImage(url)) return;
    [g284ThumbBusy addObject:url];
    Class mgrCls=NSClassFromString(@"SDWebImageManager");
    id mgr=nil; SEL sm=NSSelectorFromString(@"sharedManager");
    if(mgrCls&&[mgrCls respondsToSelector:sm]) mgr=((id(*)(id,SEL))objc_msgSend)(mgrCls,sm);
    SEL load=NSSelectorFromString(@"loadImageWithURL:options:progress:completed:");
    if(!mgr||![mgr respondsToSelector:load]){
        [g284ThumbBusy removeObject:url];
        g284ThumbSkipped++;
        SWLog284([NSString stringWithFormat:@"thumb-skip no-manager uid=%@",SW283Hash(uid)]);
        return;
    }
    void (^done)(UIImage*,NSData*,NSError*,NSInteger,BOOL,NSURL*) = ^(UIImage *image,NSData *data,NSError *error,NSInteger cacheType,BOOL finished,NSURL *imageURL){
        dispatch_async(dispatch_get_main_queue(),^{
            [g284ThumbBusy removeObject:url];
            if(image){
                g284ThumbImage[url]=image; g284ThumbLoaded++;
                if(!g283ReadyCount) g283ReadyCount=[NSMutableDictionary dictionary];
                g283ReadyCount[@(uid)]=@(SW284ReadyCount(uid));
                SWLog284([NSString stringWithFormat:@"thumb-ok uid=%@ n=%lu cache=%ld",SW283Hash(uid),(unsigned long)g284ThumbLoaded,(long)cacheType]);
                @try{ SWRefreshUid162(uid); }@catch(NSException *e){}
            }else{
                if(!g284ThumbFail) g284ThumbFail=[NSMutableDictionary dictionary];
                int n=[g284ThumbFail[url] intValue]+1; g284ThumbFail[url]=@(n);
                SWLog284([NSString stringWithFormat:@"thumb-fail uid=%@ n=%d err=%@",SW283Hash(uid),n,error.domain?:@"nil"]);
            }
        });
    };
    @try{
        ((id(*)(id,SEL,id,NSUInteger,id,id))objc_msgSend)(mgr,load,[NSURL URLWithString:url],(NSUInteger)0,nil,done);
    }@catch(NSException *e){ [g284ThumbBusy removeObject:url]; g284ThumbSkipped++; }
}
static CGFloat SW284ContentBottom(UIView *cell,UIView *content){
    CGFloat maxB=0;
    NSMutableArray *stack=[NSMutableArray arrayWithArray:[content.subviews copy]];
    while(stack.count){
        UIView *v=stack.lastObject; [stack removeLastObject];
        if(v.tag==12701||v.tag==12703||v.tag==13001||v.tag==13002||v.tag==88030||v.tag==88031||v.tag==88010||v.tag==88014||v.tag==88013||v.tag==88011||v.tag==88012) continue;
        if(v.hidden||v.alpha<0.02) continue;
        NSString *cn=NSStringFromClass([v class]);
        CGRect r=[v convertRect:v.bounds toView:content];
        BOOL infoView=[cn containsString:@"PublicUserInfo"]||[cn containsString:@"Interest"]||[cn containsString:@"Tags"];
        if([v isKindOfClass:[UILabel class]] && r.origin.y>=28&&r.origin.y<=95 && r.size.width>2 && r.size.height>0.5){
            maxB=MAX(maxB,CGRectGetMaxY(r));
        } else if(infoView && r.size.height>0.5){
            maxB=MAX(maxB,CGRectGetMaxY(r));
        }
        [stack addObjectsFromArray:[v.subviews copy]];
    }
    if(maxB<=0) return SW283_BASE_H;
    if(maxB<SW283_BASE_H) return SW283_BASE_H;
    return MIN(200.0,maxB);
}
static void SW284LayoutStrip(UIView *cell){
    if(!BHSwitchEnabled(BHKeyNearbyAlbum)||!SW163StripOn()) return;
    @try{
        UIView *content=[cell respondsToSelector:@selector(contentView)]?[(UITableViewCell*)cell contentView]:cell;
        UIView *strip=[content viewWithTag:12701]; if(!strip) return;
        long long uid=[objc_getAssociatedObject(cell,@"swUid163") longLongValue];
        if(!uid) uid=[objc_getAssociatedObject(strip,@"swUid284") longLongValue];
        if(!uid) return;
        CGFloat bottom=SW284ContentBottom(cell,content);
        if(!g283ContentBottom) g283ContentBottom=[NSMutableDictionary dictionary];
        g283ContentBottom[@(uid)]=@(bottom);
        CGFloat y=MAX(SW283_BASE_H,bottom);
        CGRect f=strip.frame; if(fabs(f.origin.y-y)>0.5){ f.origin.y=y; strip.frame=f; }
    }@catch(NSException *e){}
}
static void SW284Sweep(UIView *capsule){
    CGFloat w=capsule.bounds.size.width,h=capsule.bounds.size.height;
    if(w<8||h<8) return;
    g285Sweep++;
    UIView *clip=[[UIView alloc] initWithFrame:capsule.bounds]; clip.tag=88013;
    clip.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    clip.clipsToBounds=YES; clip.userInteractionEnabled=NO;
    UIView *bar=[[UIView alloc] initWithFrame:CGRectMake(-w*0.55,0,w*0.55,h)];
    bar.userInteractionEnabled=NO;
    CAGradientLayer *g=[CAGradientLayer layer]; g.frame=bar.bounds;
    g.colors=@[(__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor,
               (__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.16].CGColor,
               (__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor];
    g.startPoint=CGPointMake(0,0); g.endPoint=CGPointMake(1,0.3);
    [bar.layer addSublayer:g];
    [clip addSubview:bar];
    [capsule insertSubview:clip atIndex:2];
    [UIView animateWithDuration:0.55 delay:0.05 options:UIViewAnimationOptionCurveLinear animations:^{
        bar.frame=CGRectMake(w,0,w*0.55,h);
    } completion:^(BOOL finished){ [clip removeFromSuperview]; }];
    SWLog284([NSString stringWithFormat:@"sweep capsule w=%.0f h=%.0f",w,h]);
}
static void SW284SweepVisible(UIView *root){
    if(!root) return;
    NSMutableArray *stack=[NSMutableArray arrayWithObject:root];
    while(stack.count){
        UIView *v=stack.lastObject; [stack removeLastObject];
        if(v.tag==88011) SW284Sweep(v.superview?v.superview:v);
        for(UIView *c in v.subviews) [stack addObject:c];
    }
}
static void __attribute__((unused)) SW284SkinCapsule(UIView *v){
    if(!v||[v viewWithTag:88011]) return;
    CGFloat h=v.bounds.size.height; if(h<10||h>22) return;
    UIColor *bg=v.backgroundColor; CGFloat rr=0,gg=0,bb=0,aa=0;
    @try{ [bg getRed:&rr green:&gg blue:&bb alpha:&aa]; }@catch(id e){}
    if((!bg||aa<=0.01)&&v.layer.backgroundColor){
        @try{
            CGColorRef lc=v.layer.backgroundColor; size_t n=CGColorGetNumberOfComponents(lc); const CGFloat *cp=CGColorGetComponents(lc);
            if(cp&&n>=2){
                if(n==2){ rr=gg=bb=cp[0]; aa=cp[1]; }
                else if(n>=4){ rr=cp[0]; gg=cp[1]; bb=cp[2]; aa=cp[3]; }
                else if(n==3){ rr=cp[0]; gg=cp[1]; bb=cp[2]; aa=1.0; }
            }
        }@catch(id e){}
    }
    BOOL darkCapsule=(aa>0.02&&aa<0.5&&rr<0.5&&gg<0.5&&bb<0.5);
    BOOL lightCapsule=(aa>0.01&&rr>0.72&&gg>0.72&&bb>0.72&&!(rr>0.995&&gg>0.995&&bb>0.995));
    if(!darkCapsule&&!lightCapsule){
        g285GlassMiss++;
        static int miss=0; if(miss++<12) SWLog284([NSString stringWithFormat:@"glass-miss cls=%@ h=%.0f w=%.0f rgba=%.2f/%.2f/%.2f/%.2f",NSStringFromClass([v class]),h,v.bounds.size.width,rr,gg,bb,aa]);
        return;
    }
    NSString *hitReason=darkCapsule?@"dark":@"light";
    g285GlassSkin++;
    CGFloat r=v.layer.cornerRadius; if(r<=0) r=4.0;
    objc_setAssociatedObject(v,@"sw284OrigBg",bg?:[UIColor clearColor],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    v.backgroundColor=[UIColor clearColor];
    UIView *blue=[[UIView alloc] initWithFrame:v.bounds];
    blue.tag=88011; blue.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    blue.backgroundColor=[UIColor colorWithRed:0.62 green:0.74 blue:0.95 alpha:0.55];
    blue.layer.cornerRadius=r; blue.layer.cornerCurve=kCACornerCurveContinuous;
    blue.layer.borderWidth=1.2; blue.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.95].CGColor;
    blue.userInteractionEnabled=NO; [v insertSubview:blue atIndex:0];
    NSString *gm=nil; UIView *glass=BHVLocMakeGlass(r,&gm); glass.tag=88012;
    glass.frame=v.bounds; glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    glass.userInteractionEnabled=NO; [v insertSubview:glass atIndex:1];
    for(CALayer *l in glass.layer.sublayers){ l.frame=glass.bounds; }
    SWLog284([NSString stringWithFormat:@"glass-skin w=%.0f h=%.0f r=%.0f mode=%@ hit=%@",v.bounds.size.width,h,r,gm?:@"?",hitReason]);
    SW284Sweep(v);
}
static UIView *SW285SegmentContainerForLabel(UIView *label,UIView *content){
    if(!label) return nil;
    UIView *sup=label.superview;
    if(sup&&sup!=content&&![NSStringFromClass([sup class]) containsString:@"PublicUserInfo"]&&sup.bounds.size.height>=10&&sup.bounds.size.height<=22&&sup.bounds.size.width>20) return sup;
    if(!sup) return nil;
    CGRect lr=[label convertRect:label.bounds toView:sup];
    CGPoint mid=CGPointMake(CGRectGetMidX(lr),CGRectGetMidY(lr));
    for(UIView *c in [sup.subviews copy]){
        if(c==label||[c isKindOfClass:[UILabel class]]||[c isKindOfClass:[UIImageView class]]) continue;
        if(c.bounds.size.height<10||c.bounds.size.height>22||c.bounds.size.width<20) continue;
        CGRect r=[c convertRect:c.bounds toView:sup];
        if(CGRectContainsPoint(r,mid)) return c;
    }
    NSMutableArray *stack=[NSMutableArray arrayWithArray:[content.subviews copy]];
    while(stack.count){
        UIView *c=stack.lastObject; [stack removeLastObject];
        if(c!=label&&![c isKindOfClass:[UILabel class]]&&![c isKindOfClass:[UIImageView class]]&&c.bounds.size.height>=10&&c.bounds.size.height<=22&&c.bounds.size.width>20){
            CGRect r=[c convertRect:c.bounds toView:content];
            CGPoint cm=[label convertRect:label.bounds toView:content].origin; CGFloat cx=cm.x+[label convertRect:label.bounds toView:content].size.width/2.0; CGFloat cy=cm.y+[label convertRect:label.bounds toView:content].size.height/2.0;
            if(CGRectContainsPoint(r,CGPointMake(cx,cy))) return c;
        }
        [stack addObjectsFromArray:[c.subviews copy]];
    }
    return sup;
}
static UIColor *SW285SegmentColor(UIView *anchorSeg){
    UIColor *c=anchorSeg.backgroundColor;
    CGFloat r=0,g=0,b=0,a=0;
    @try{ [c getRed:&r green:&g blue:&b alpha:&a]; }@catch(id e){}
    if(a>0.02&&r>0.55&&g>0.55&&b>0.55) return [c copy];
    return [UIColor colorWithRed:220.0/255.0 green:228.0/255.0 blue:244.0/255.0 alpha:1.0]; // host screenshot sampled RGB(220,228,244)
}
static UIView *SW285MakeAttrSegment(NSString *text,UIFont *font,UIColor *bg,UIColor *textColor,UILabel **outLabel){
    CGFloat tw=ceil([text sizeWithAttributes:@{NSFontAttributeName:font}].width);
    CGFloat slant=5.0,padL=7.0,padR=9.0,h=15.0;
    CGFloat w=tw+padL+padR+slant;
    UIView *seg=[[UIView alloc] initWithFrame:CGRectMake(0,0,w,h)];
    seg.tag=13002; seg.backgroundColor=bg?:[UIColor colorWithWhite:0.953 alpha:1.0]; seg.userInteractionEnabled=NO;
    CAShapeLayer *mask=[CAShapeLayer layer]; mask.frame=seg.bounds;
    UIBezierPath *path=[UIBezierPath bezierPath];
    [path moveToPoint:CGPointMake(slant,0)];
    [path addLineToPoint:CGPointMake(w-4.0,0)];
    [path addQuadCurveToPoint:CGPointMake(w,4.0) controlPoint:CGPointMake(w,0)];
    [path addLineToPoint:CGPointMake(w,h-4.0)];
    [path addQuadCurveToPoint:CGPointMake(w-4.0,h) controlPoint:CGPointMake(w,h)];
    [path addLineToPoint:CGPointMake(0,h)];
    [path closePath];
    mask.path=path.CGPath; seg.layer.mask=mask;
    UILabel *lab=[[UILabel alloc] initWithFrame:CGRectMake(slant+padL,0,tw,h)];
    lab.tag=13001; lab.text=text; lab.font=font; lab.textColor=textColor; lab.backgroundColor=[UIColor clearColor];
    lab.textAlignment=NSTextAlignmentLeft; lab.userInteractionEnabled=NO;
    [seg addSubview:lab]; if(outLabel) *outLabel=lab;
    return seg;
}
static UIView * __attribute__((unused)) SW285FindAnchorSeg(UIView *content,NSString *attr,UILabel **outLabel,NSString **outKind){
    UILabel *kg=nil,*body=nil; UIView *emojiPill=nil;
    NSSet *bodySet=[NSSet setWithObjects:@"偏胖",@"微壮",@"匀称",@"肌肉",@"肉壮",@"偏瘦",@"壮硕",@"精壮",nil];
    NSMutableArray *st=[NSMutableArray arrayWithObject:content];
    while(st.count){
        UIView *v=st.lastObject; [st removeLastObject];
        if([v isKindOfClass:[UILabel class]]){
            UILabel *lb=(UILabel*)v; NSString *t=[lb.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            CGRect r=[lb convertRect:lb.bounds toView:content];
            if(t.length&&[[t uppercaseString] isEqualToString:@"KG"]&&r.origin.y>=28&&r.origin.y<=44&&r.size.width>4) kg=lb;
            if(t.length&&[bodySet containsObject:t]&&r.origin.y>=28&&r.origin.y<=44) body=lb;
        } else if([v isKindOfClass:[UIImageView class]]&&v!=content){
            CGRect r=[v convertRect:v.bounds toView:content];
            if(r.origin.y>=28&&r.origin.y<=44&&r.size.width<40&&r.size.height<40&&r.size.width>6&&r.origin.x>=150) emojiPill=v;
        }
        [st addObjectsFromArray:v.subviews];
    }
    UILabel *anchor=body?:kg; if(outLabel) *outLabel=anchor;
    if(outKind) *outKind=body?@"body":(kg?@"kg":@"none");
    UIView *seg=anchor.superview?:anchor;
    if(!seg) seg=emojiPill.superview?:emojiPill;
    if(!seg||seg==content) seg=nil;
    return seg;
}
static BOOL SW285IsRowSegment(UIView *v){
    if(!v||[v isKindOfClass:[UILabel class]]||[v isKindOfClass:[UIImageView class]]) return NO;
    if(v.hidden||v.alpha<0.02) return NO;
    if(objc_getAssociatedObject(v,@"sw284OrigBg")) return YES;
    if(v.bounds.size.height<10||v.bounds.size.height>22||v.bounds.size.width<20) return NO;
    CGFloat rr=0,gg=0,bb=0,aa=0; UIColor *bg=v.backgroundColor;
    @try{ [bg getRed:&rr green:&gg blue:&bb alpha:&aa]; }@catch(id e){}
    if((!bg||aa<=0.01)&&v.layer.backgroundColor){ @try{ CGColorRef lc=v.layer.backgroundColor; const CGFloat *cp=CGColorGetComponents(lc); if(cp){ rr=cp[0]; gg=cp[1]; bb=cp[2]; aa=1.0; } }@catch(id e){} }
    BOOL dark=(aa>0.02&&aa<0.5&&rr<0.5&&gg<0.5&&bb<0.5);
    BOOL light=(aa>0.01&&rr>0.72&&gg>0.72&&bb>0.72&&!(rr>0.995&&gg>0.995&&bb>0.995));
    return dark||light;
}
static void __attribute__((unused)) SW285SkinRow(UIView *info){
    if(!info||![NSStringFromClass([info class]) containsString:@"PublicUserInfo"]) return;
    if(!objc_getAssociatedObject(info,@"sw285InfoOrigBg")) objc_setAssociatedObject(info,@"sw285InfoOrigBg",info.backgroundColor?:[UIColor clearColor],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    info.backgroundColor=[UIColor clearColor];
    NSMutableArray *segs=objc_getAssociatedObject(info,@"sw285Segs");
    if(!segs){ segs=[NSMutableArray array]; objc_setAssociatedObject(info,@"sw285Segs",segs,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    NSMutableArray *stack=[NSMutableArray arrayWithArray:[info.subviews copy]];
    while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject]; CGRect vr=[v convertRect:v.bounds toView:info]; if(SW285IsRowSegment(v)&&vr.origin.y>=20&&vr.origin.y<=45&&![segs containsObject:v]) [segs addObject:v]; [stack addObjectsFromArray:[v.subviews copy]]; }
    if(!segs.count){ g285GlassMiss++; return; }
    CGRect unionRect=CGRectZero; BOOL first=YES;
    for(UIView *seg in [segs copy]){
        if(!seg.superview||seg.hidden||seg.alpha<0.02) continue;
        CGRect r=[seg convertRect:seg.bounds toView:info];
        if(r.origin.y<20||r.origin.y>45) continue;
        unionRect=first?r:CGRectUnion(unionRect,r); first=NO;
        id obg=objc_getAssociatedObject(seg,@"sw284OrigBg");
        if(!obg){ objc_setAssociatedObject(seg,@"sw284OrigBg",seg.backgroundColor?:[UIColor clearColor],OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
        seg.backgroundColor=[UIColor clearColor];
    }
    if(first) return;
    UIView *row=[info viewWithTag:88010];
    if(!row){
        row=[[UIView alloc] initWithFrame:unionRect]; row.tag=88010; row.userInteractionEnabled=NO;
        row.backgroundColor=[UIColor colorWithRed:243.0/255.0 green:246.0/255.0 blue:255.0/255.0 alpha:0.88];
        row.layer.cornerRadius=4; row.layer.cornerCurve=kCACornerCurveContinuous;
        row.layer.borderWidth=1.2; row.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.95].CGColor;
        [info insertSubview:row atIndex:0];
        g285GlassSkin++;
    }
    row.frame=unionRect;
    NSString *gm=nil; UIView *glass=[info viewWithTag:88014];
    if(!glass){ glass=BHVLocMakeGlass(4,&gm); glass.tag=88014; glass.userInteractionEnabled=NO; [info insertSubview:glass atIndex:1]; }
    glass.frame=unionRect;
    for(CALayer *l in glass.layer.sublayers) l.frame=glass.bounds;
    SWLog284([NSString stringWithFormat:@"glass-row x=%.0f y=%.0f w=%.0f h=%.0f segs=%lu mode=%@",unionRect.origin.x,unionRect.origin.y,unionRect.size.width,unionRect.size.height,(unsigned long)segs.count,gm?:@"?"]);
    if(![row viewWithTag:88013]) SW284Sweep(row);
}
static void SW285UnskinRow(UIView *info){
    if(!info) return;
    id ibg=objc_getAssociatedObject(info,@"sw285InfoOrigBg");
    if([ibg isKindOfClass:[UIColor class]]){ info.backgroundColor=(UIColor*)ibg; objc_setAssociatedObject(info,@"sw285InfoOrigBg",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    NSMutableArray *stack=[NSMutableArray arrayWithArray:[info.subviews copy]];
    while(stack.count){
        UIView *v=stack.lastObject; [stack removeLastObject];
        id obg=objc_getAssociatedObject(v,@"sw284OrigBg");
        if([obg isKindOfClass:[UIColor class]]){ v.backgroundColor=(UIColor*)obg; objc_setAssociatedObject(v,@"sw284OrigBg",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
        if(v.tag==88010||v.tag==88014||v.tag==88013) [v removeFromSuperview];
        [stack addObjectsFromArray:[v.subviews copy]];
    }
    objc_setAssociatedObject(info,@"sw285Segs",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static UIView *SW285FindInfoView(UIView *root){
    if(!root) return nil;
    NSMutableArray *stack=[NSMutableArray arrayWithObject:root];
    while(stack.count){
        UIView *v=stack.lastObject; [stack removeLastObject];
        if([NSStringFromClass([v class]) containsString:@"BDNearbyListPublicUserInfoView"]) return v;
        [stack addObjectsFromArray:[v.subviews copy]];
    }
    return nil;
}
static void SW285ResetInlineCapsule(UIView *cell,UIView *content){
    UIView *info=SW285FindInfoView(content); if(!info) return;
    UIView *old=[info viewWithTag:88030]; if(old) [old removeFromSuperview];
    UIView *oldRow=[info viewWithTag:88010]; if(oldRow) [oldRow removeFromSuperview];
    UIView *oldGlass=[info viewWithTag:88014]; if(oldGlass) [oldGlass removeFromSuperview];
    id hid=objc_getAssociatedObject(info,@"sw285InlineHidden");
    if([hid isKindOfClass:[NSArray class]]) for(UIView *v in (NSArray*)hid) v.hidden=NO;
    objc_setAssociatedObject(info,@"sw285InlineHidden",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static void SW292StartSweep(UIView *cap){
    CGFloat w=cap.bounds.size.width;
    if(w<2) return;
    UIView *hi=[[UIView alloc] initWithFrame:CGRectMake(-w*0.5,0,w*0.5,18)];
    hi.tag=88014; hi.userInteractionEnabled=NO; hi.backgroundColor=[UIColor clearColor];
    CAGradientLayer *g=[CAGradientLayer layer]; g.frame=hi.bounds;
    g.colors=@[(__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor,
               (__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.55].CGColor,
               (__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor];
    g.locations=@[@0.0,@0.5,@1.0]; g.startPoint=CGPointMake(0,0); g.endPoint=CGPointMake(1,0);
    [hi.layer addSublayer:g];
    [cap addSubview:hi];
    CABasicAnimation *a=[CABasicAnimation animationWithKeyPath:@"position.x"];
    a.fromValue=@(-w*0.25); a.toValue=@(w*1.25); a.duration=2.2; a.repeatCount=HUGE_VALF;
    a.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    [hi.layer addAnimation:a forKey:@"liquidSweep"];
    g285Sweep++;
}
static UIView *SW289MakeCapsule(NSString *txt,UILabel **outLabel){
    UIFont *font=[UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    CGFloat tw=ceil([txt sizeWithAttributes:@{NSFontAttributeName:font}].width);
    CGFloat w=tw+12.0;
    UIView *cap=[[UIView alloc] initWithFrame:CGRectMake(0,0,w,18)];
    cap.tag=88030; cap.userInteractionEnabled=NO;
    cap.backgroundColor=[UIColor colorWithRed:0.93 green:0.95 blue:1.0 alpha:0.90];
    cap.layer.cornerRadius=7; cap.layer.cornerCurve=kCACornerCurveContinuous;
    cap.clipsToBounds=YES;
    cap.layer.borderWidth=1.0; cap.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.85].CGColor;
    CAGradientLayer *vg=[CAGradientLayer layer]; vg.frame=cap.bounds; vg.cornerRadius=7;
    vg.colors=@[(__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.60].CGColor,
                (__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.12].CGColor];
    vg.startPoint=CGPointMake(0,0); vg.endPoint=CGPointMake(0,1); vg.name=@"liquidVertical";
    [cap.layer addSublayer:vg];
    UILabel *lab=[[UILabel alloc] initWithFrame:CGRectMake(6,0,tw,18)];
    lab.text=txt; lab.font=font; lab.textColor=[UIColor colorWithWhite:0.33 alpha:1.0];
    lab.backgroundColor=[UIColor clearColor]; lab.textAlignment=NSTextAlignmentCenter;
    lab.numberOfLines=1; lab.userInteractionEnabled=NO; lab.tag=88031; [cap addSubview:lab];
    if(outLabel) *outLabel=lab;
    if(SW284GlassOn()) SW292StartSweep(cap);
    SWLog284([NSString stringWithFormat:@"liquid-capsule w=%.0f h=18 text=%@",w,txt]);
    return cap;
}
static BOOL SW288ExactNumber(NSString *t,double *out){
    NSString *x=[t stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if(!x.length) return NO;
    NSString *u=[x uppercaseString];
    NSArray *suf=@[@"CM",@"KG",@"岁"];
    for(NSString *s in suf){ if([u hasSuffix:s]){ x=[x substringToIndex:x.length-s.length]; break; } }
    if(!x.length) return NO;
    if([x rangeOfCharacterFromSet:[[NSCharacterSet decimalDigitCharacterSet] invertedSet]].location!=NSNotFound) return NO;
    if(out) *out=[x doubleValue];
    return YES;
}
static void SW285BuildInlineCapsule(UIView *cell,UIView *content,id user){
    UIView *info=SW285FindInfoView(content); if(!info) return;
    SW285ResetInlineCapsule(cell,content);
    objc_setAssociatedObject(info,@"sw285Segs",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if(!SW285AttrMergeOn()||!BHSwitchEnabled(BHKeyShowAttr)) return;
    NSSet *bodySet=[NSSet setWithObjects:@"偏胖",@"微壮",@"匀称",@"肌肉",@"肉壮",@"偏瘦",@"壮硕",@"精壮",nil];
    NSMutableArray *labs=[NSMutableArray array];
    NSMutableArray *st=[NSMutableArray arrayWithArray:[info.subviews copy]];
    while(st.count){
        UIView *v=st.lastObject; [st removeLastObject];
        if(v.tag==88030||v.tag==88010||v.tag==88014||v.tag==88013||v.tag==88011||v.tag==88012) continue;
        if([v isKindOfClass:[UILabel class]]){
            UILabel *lb=(UILabel*)v; CGRect r=[lb convertRect:lb.bounds toView:info];
            if(lb.text.length&&r.origin.y>=20&&r.origin.y<=45&&r.size.width>1) [labs addObject:lb];
        }
        [st addObjectsFromArray:[v.subviews copy]];
    }
    [labs sortUsingComparator:^NSComparisonResult(UILabel *a,UILabel *b){ CGFloat xa=[a convertRect:a.bounds toView:info].origin.x, xb=[b convertRect:b.bounds toView:info].origin.x; return xa<xb?NSOrderedAscending:(xa>xb?NSOrderedDescending:NSOrderedSame); }];
    double age=0,height=0,weight=0; UILabel *ref=nil,*body=nil;
    NSMutableArray *hostSegs=[NSMutableArray array];
    NSMutableArray *hostLabels=[NSMutableArray array];
    for(UILabel *lb in labs){
        NSString *t=[lb.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if([bodySet containsObject:t]){ if(!body){ body=lb; [hostLabels addObject:lb]; UIView *sv=lb.superview; if(sv&&sv!=info&&![hostSegs containsObject:sv]) [hostSegs addObject:sv]; } continue; }
        double n=0; if(!SW288ExactNumber(t,&n)) continue;
        BOOL used=NO;
        if(age<=0&&height<=0&&weight<=0&&n>=18&&n<=99){ age=n; used=YES; }
        else if(height<=0&&n>=120&&n<=220){ height=n; used=YES; }
        else if(weight<=0&&n>=30&&n<=200){ weight=n; used=YES; }
        else if(age<=0&&n>=18&&n<=99){ age=n; used=YES; }
        if(used){ if(!ref) ref=lb; [hostLabels addObject:lb]; UIView *sv=lb.superview; if(sv&&sv!=info&&![hostSegs containsObject:sv]) [hostSegs addObject:sv]; }
    }
    if(!ref) return;
    NSMutableArray *parts=[NSMutableArray array];
    if(age>0) [parts addObject:[NSString stringWithFormat:@"%.0f岁",age]];
    if(height>0) [parts addObject:[NSString stringWithFormat:@"%.0fcm",height]];
    if(weight>0) [parts addObject:[NSString stringWithFormat:@"%.0fkg",weight]];
    if(body.text.length) [parts addObject:body.text];
    NSString *attr=SWAttrOf(user); if(attr.length&&![parts containsObject:attr]) [parts addObject:attr];
    if(!parts.count) return;
    NSString *txt=[parts componentsJoinedByString:@" · "];
    CGRect ar=[ref convertRect:ref.bounds toView:info];
    CGFloat capY=ar.origin.y;
    UIView *cap=SW289MakeCapsule(txt,NULL);
    cap.frame=CGRectMake(0,capY,cap.bounds.size.width,18);
    [info addSubview:cap]; [info bringSubviewToFront:cap];
    NSMutableArray *hidden=[NSMutableArray array];
    for(UILabel *lb in labs){ NSString *ut=[[lb.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString]; if([ut isEqualToString:@"CM"]||[ut isEqualToString:@"KG"]||[ut isEqualToString:@"岁"]){ lb.hidden=YES; [hidden addObject:lb]; } }
    for(UILabel *hl in hostLabels){ if(hl&&hl!=ref&&hl!=body){ hl.hidden=YES; [hidden addObject:hl]; } }
    if(ref){ ref.hidden=YES; [hidden addObject:ref]; }
    if(body){ body.hidden=YES; [hidden addObject:body]; }
    for(UIView *sv in hostSegs){
        if(!sv||sv==info) continue;
        if(sv.bounds.size.height<8||sv.bounds.size.height>26||sv.bounds.size.width<10) continue;
        for(UIView *kid in [sv.subviews copy]){ if(kid.tag==88030) continue; if([kid isKindOfClass:[UILabel class]]||[kid isKindOfClass:[UIImageView class]]||kid.bounds.size.height<8){ kid.hidden=YES; [hidden addObject:kid]; } }
    }
    objc_setAssociatedObject(info,@"sw285InlineHidden",hidden,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SWLog284([NSString stringWithFormat:@"inline-capsule '%@' uid=%@ y=%.0f w=%.0f host=%@",txt,SW283Hash(SWUid(user)),capY,cap.bounds.size.width,NSStringFromClass([info class])]);
}
static void SW284SkinInfo(UIView *root){
    if(!root) return;
    NSMutableArray *stack=[NSMutableArray arrayWithObject:root];
    int seen=0;
    while(stack.count){
        UIView *v=stack.lastObject; [stack removeLastObject]; seen++;
        if([NSStringFromClass([v class]) containsString:@"BDNearbyListPublicUserInfoView"]){
            if(!SW284GlassOn()) SW285UnskinRow(v); // glass ON is drawn inside the inline capsule itself
            continue;
        }
        for(UIView *c in [v.subviews copy]) [stack addObject:c];
    }
    static int sn=0; if(sn++<8) SWLog284([NSString stringWithFormat:@"info-scan seen=%d",seen]);
}
static void SW284UnskinInfo(UIView *root){
    if(!root) return;
    NSMutableArray *stack=[NSMutableArray arrayWithObject:root];
    while(stack.count){
        UIView *v=stack.lastObject; [stack removeLastObject];
        if([NSStringFromClass([v class]) containsString:@"PublicUserInfo"]){ objc_setAssociatedObject(v,@"sw285Segs",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); id ibg=objc_getAssociatedObject(v,@"sw285InfoOrigBg"); if([ibg isKindOfClass:[UIColor class]]){ v.backgroundColor=(UIColor*)ibg; objc_setAssociatedObject(v,@"sw285InfoOrigBg",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); } }
        id obgAny=objc_getAssociatedObject(v,@"sw284OrigBg");
        if([obgAny isKindOfClass:[UIColor class]]){ v.backgroundColor=(UIColor*)obgAny; objc_setAssociatedObject(v,@"sw284OrigBg",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
        if(v.tag==88010||v.tag==88014||v.tag==88013){ [v removeFromSuperview]; continue; }
        UIView *blue=nil;
        for(UIView *c in v.subviews){ if(c.tag==88011){ blue=c; break; } }
        if(blue){
            id obg=objc_getAssociatedObject(v,@"sw284OrigBg");
            if([obg isKindOfClass:[UIColor class]]) v.backgroundColor=(UIColor*)obg;
            [[v viewWithTag:88013] removeFromSuperview];
            [[v viewWithTag:88012] removeFromSuperview];
            [blue removeFromSuperview];
            objc_setAssociatedObject(v,@"sw284OrigBg",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        for(UIView *c in [v.subviews copy]) [stack addObject:c];
    }
}
static BOOL SW284HostAlreadyShowsRole(UIView *cell,NSString *attr){
    if(!attr.length) return NO;
    BOOL numeric=YES;
    for(NSUInteger i=0;i<attr.length;i++){ unichar c=[attr characterAtIndex:i]; if(!((c>='0'&&c<='9')||c=='.'||c=='/')){ numeric=NO; break; } }
    NSMutableArray *stack=[NSMutableArray arrayWithObject:cell];
    while(stack.count){
        UIView *v=stack.lastObject; [stack removeLastObject];
        BOOL ours=NO;
        for(UIView *p=v;p;p=p.superview){ if(p.tag==12701||p.tag==12703||p.tag==13001){ ours=YES; break; } if(p==cell) break; }
        if(ours) continue;
        if([v isKindOfClass:[UILabel class]]&&!v.hidden&&v.alpha>0.02){
            CGRect lr=[v convertRect:v.bounds toView:cell];
            if(lr.origin.y<28||lr.origin.y>82) continue;
            NSString *t=[((UILabel*)v).text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if(t.length&&([t isEqualToString:attr]||(!numeric&&[t containsString:attr]))){
                SWLog284([NSString stringWithFormat:@"role-skip host-shows attr=%@ label=%@",attr,t]);
                return YES;
            }
        }
        for(UIView *c in v.subviews) [stack addObject:c];
    }
    return NO;
}
static void SW283AttachStrip(UIView *cell,long long uid,NSArray *urls){
    @try{ if(SW284GlassOn()) SW284SkinInfo(cell); else SW284UnskinInfo(cell); }@catch(NSException *e){}
    if(!SW284NativeOn()){ SW283AttachStripLegacy(cell,uid,urls); return; }
    @try{
        UIView *content=[cell respondsToSelector:@selector(contentView)]?[(UITableViewCell*)cell contentView]:cell;
        UIView *old=[content viewWithTag:12701];
        if(!BHSwitchEnabled(BHKeyNearbyAlbum)||!SW163StripOn()){
            if(old) [old removeFromSuperview];
            g283StripSkip++; SWLog284([NSString stringWithFormat:@"strip-skip reason=switch-off uid=%@ cellH=%.0f",SW283Hash(uid),cell.bounds.size.height]); return;
        }
        if(!urls.count){
            if(old) [old removeFromSuperview];
            g283StripSkip++; SWLog284([NSString stringWithFormat:@"strip-skip reason=no-urls uid=%@ cellH=%.0f",SW283Hash(uid),cell.bounds.size.height]); return;
        }
        g283CacheHit++;
        { static int ch284=0; if(ch284++<20||(ch284%20)==0) SWLog284([NSString stringWithFormat:@"[Album283] cache-hit n=%lu uid=%@ urls=%lu src=%@",(unsigned long)g283CacheHit,SW283Hash(uid),(unsigned long)urls.count,SW283Src(uid)]); }
        if(!g283ReadyCount) g283ReadyCount=[NSMutableDictionary dictionary];
        NSInteger ready=0;
        for(NSString *u in urls){
            UIImage *im=SW284CachedImage(u);
            if(im) ready++;
            // no SDWebImageManager dependency here: SWLoadImageQ below is the proven fallback (EXP283)
        }
        g283ReadyCount[@(uid)]=@(ready);
        CGFloat bottom=SW284ContentBottom(cell,content);
        if(!g283ContentBottom) g283ContentBottom=[NSMutableDictionary dictionary];
        g283ContentBottom[@(uid)]=@(bottom);
        CGFloat y=MAX(SW283_BASE_H,bottom);
        CGFloat cellH=cell.bounds.size.height;
        NSString *key=[NSString stringWithFormat:@"%lld|%lu|%@",uid,(unsigned long)urls.count,urls.firstObject];
        if(old&&[objc_getAssociatedObject(old,@"swStripKey284") isEqualToString:key]&&cellH-y>=SW283_STRIP_H-0.5){
            old.frame=CGRectMake(87,y,cell.bounds.size.width-95,SW283_STRIP_H);
            objc_setAssociatedObject(old,@"swUid284",@(uid),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            g283StripShow++; SWLog284([NSString stringWithFormat:@"strip-show uid=%@ urls=%lu ready=%ld cellH=%.0f y=%.0f reuse=1",SW283Hash(uid),(unsigned long)urls.count,(long)ready,cellH,y]); return;
        }
        if(old) [old removeFromSuperview];
        if(cellH-y<SW283_STRIP_H-0.5){
            g283StripSkip++;
            if(!g288NeedTotal) g288NeedTotal=[NSMutableDictionary dictionary];
            g288NeedTotal[@(uid)]=@(y+SW283_STRIP_H+2.0); // EXP288 exact strip bottom for next height pass
            if(cellH>=SW283_BASE_H+SW283_STRIP_H-1.5){
                if(!g283StripFail) g283StripFail=[NSMutableSet set];
                if(!g283StripFailTime) g283StripFailTime=[NSMutableDictionary dictionary];
                [g283StripFail addObject:@(uid)]; g283StripFailTime[@(uid)]=@([[NSDate date] timeIntervalSince1970]);
            }
            { // EXP286: never wait for scroll; actively ask a coalesced height refresh after no-room
                if(!g285NoRoomRefreshAt) g285NoRoomRefreshAt=[NSMutableDictionary dictionary];
                double now285=[[NSDate date] timeIntervalSince1970];
                double last285=[g285NoRoomRefreshAt[@(uid)] doubleValue];
                if(now285-last285>1.0){
                    g285NoRoomRefreshAt[@(uid)]=@(now285);
                    if(g283RefreshAsked) [g283RefreshAsked removeObject:@(uid)];
                    SWRefreshUid162(uid);
                }
            }
            SWLog284([NSString stringWithFormat:@"strip-skip reason=no-room uid=%@ cellH=%.0f y=%.0f urls=%lu",SW283Hash(uid),cellH,y,(unsigned long)urls.count]); return;
        }
        if(!g186StripOk) g186StripOk=[NSMutableSet set];
        BOOL firstOk=![g186StripOk containsObject:@(uid)]; [g186StripOk addObject:@(uid)]; if(g190Reclaimed) [g190Reclaimed removeObject:@(uid)];
        UIScrollView *strip=[[UIScrollView alloc] initWithFrame:CGRectMake(87,y,cell.bounds.size.width-95,SW283_STRIP_H)];
        strip.tag=12701; strip.showsHorizontalScrollIndicator=NO; strip.clipsToBounds=YES; strip.backgroundColor=[UIColor clearColor];
        CGFloat x=0;
        for(NSString *u in [urls subarrayWithRange:NSMakeRange(0,MIN((NSUInteger)6,urls.count))]){
            UIImage *im=SW284CachedImage(u);
            UIImageView *iv=[[UIImageView alloc] initWithFrame:CGRectMake(x,SW283_TOP,SW283_THUMB,SW283_THUMB)];
            iv.image=im; iv.layer.cornerRadius=SW283_RADIUS; iv.clipsToBounds=YES; iv.contentMode=UIViewContentModeScaleAspectFill;
            iv.backgroundColor=[UIColor clearColor]; iv.userInteractionEnabled=YES;
            objc_setAssociatedObject(iv,@"swURL",SWOrigURL173(u),OBJC_ASSOCIATION_RETAIN_NONATOMIC); objc_setAssociatedObject(iv,@"swURLs173",urls,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [iv addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[BHSpyPanel class] action:@selector(swThumbTap:)]];
            if(!im) SWLoadImageQ(iv,u,224); // EXP285: proven thumb loader, no original upgrade, no gray placeholder
            [strip addSubview:iv]; x+=SW283_STEP;
        }
        strip.contentSize=CGSizeMake(MAX(0,x-SW283_GAP+12),SW283_STRIP_H);
        objc_setAssociatedObject(strip,@"swStripKey284",key,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(strip,@"swUid284",@(uid),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [content addSubview:strip];
        g283StripShow++; SWLog284([NSString stringWithFormat:@"strip-show uid=%@ urls=%lu ready=%ld cellH=%.0f y=%.0f first=%d",SW283Hash(uid),(unsigned long)urls.count,(long)ready,cellH,y,firstOk?1:0]);
        if(firstOk) SWLog([NSString stringWithFormat:@"v186 strip-ok uidHash=%04llx n=%lu tag=076ALBUMCITY186",(uid&0xffff),(unsigned long)g186StripOk.count]);
        SW166Badge(cell,uid);
    }@catch(NSException *e){ SWLog284([NSString stringWithFormat:@"strip-exception uid=%@ %@",SW283Hash(uid),e.name]); }
}
// ===== EXP283: legacy strip builder (previous form, A/B fallback) =====
static void SW283AttachStripLegacy(UIView *cell,long long uid,NSArray *urls){
    @try{
        UIView *content=[cell respondsToSelector:@selector(contentView)]?[(UITableViewCell*)cell contentView]:cell;
        UIView *old=[content viewWithTag:12701];
        if(!BHSwitchEnabled(BHKeyNearbyAlbum)||!SW163StripOn()){
            if(old) [old removeFromSuperview];
            g283StripSkip++;
            SWLog([NSString stringWithFormat:@"[Album283] strip-skip reason=switch-off uidHash=%@ cellH=%.0f",SW283Hash(uid),cell.bounds.size.height]);
            return;
        }
        if(!urls.count){
            if(old) [old removeFromSuperview];
            g283StripSkip++;
            SWLog([NSString stringWithFormat:@"[Album283] strip-skip reason=no-urls uidHash=%@ cellH=%.0f",SW283Hash(uid),cell.bounds.size.height]);
            return;
        }
        g283CacheHit++;
        { static int ch=0; if(ch++<20||(ch%20)==0) SWLog([NSString stringWithFormat:@"[Album283] cache-hit n=%lu uidHash=%@ urls=%lu src=%@",(unsigned long)g283CacheHit,SW283Hash(uid),(unsigned long)urls.count,SW283Src(uid)]); }
        NSString *key=[NSString stringWithFormat:@"%lld|%lu|%@",uid,(unsigned long)urls.count,urls.firstObject];
        CGFloat cellH=cell.bounds.size.height;
        SW180RecordSig(cell,uid);
        CGFloat y=SW180StripY(cell,uid);
        if(old&&[objc_getAssociatedObject(old,@"swStripKey162") isEqualToString:key]&&cellH-y>=SW283_STRIP_H-0.5){
            old.frame=CGRectMake(87,y,cell.bounds.size.width-95,SW283_STRIP_H);
            g283StripShow++;
            SWLog([NSString stringWithFormat:@"[Album283] strip-show n=%lu uidHash=%@ urls=%lu cellH=%.0f y=%.0f reuse=1",(unsigned long)g283StripShow,SW283Hash(uid),(unsigned long)urls.count,cellH,y]);
            return;
        }
        if(old) [old removeFromSuperview];
        if(cellH-y<SW283_STRIP_H-0.5){
            g283StripSkip++;
            if(cellH>=SW283_BASE_H+SW283_STRIP_H-1.5){ // row already expanded but still no room -> rollback reserve
                if(!g283StripFail) g283StripFail=[NSMutableSet set];
                [g283StripFail addObject:@(uid)];
            }
            SWLog([NSString stringWithFormat:@"[Album283] strip-skip reason=no-room uidHash=%@ cellH=%.0f y=%.0f urls=%lu",SW283Hash(uid),cellH,y,(unsigned long)urls.count]);
            return;
        }
        if(!g186StripOk) g186StripOk=[NSMutableSet set];
        BOOL firstOk=![g186StripOk containsObject:@(uid)];
        [g186StripOk addObject:@(uid)]; if(g190Reclaimed) [g190Reclaimed removeObject:@(uid)];
        UIScrollView *strip=[[UIScrollView alloc] initWithFrame:CGRectMake(87,y,cell.bounds.size.width-95,SW283_STRIP_H)];
        strip.tag=12701; strip.showsHorizontalScrollIndicator=NO; strip.clipsToBounds=YES; strip.backgroundColor=[UIColor clearColor];
        CGFloat x=0;
        for(NSString *u in [urls subarrayWithRange:NSMakeRange(0,MIN((NSUInteger)6,urls.count))]){
            UIImageView *iv=[[UIImageView alloc] initWithFrame:CGRectMake(x,SW283_TOP,SW283_THUMB,SW283_THUMB)];
            iv.layer.cornerRadius=SW283_RADIUS; iv.clipsToBounds=YES; iv.contentMode=UIViewContentModeScaleAspectFill;
            iv.backgroundColor=[[UIColor labelColor] colorWithAlphaComponent:.1];
            iv.userInteractionEnabled=YES;
            objc_setAssociatedObject(iv,@"swURL",SWOrigURL173(u),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(iv,@"swURLs173",urls,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [iv addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[BHSpyPanel class] action:@selector(swThumbTap:)]];
            SWLoadStrip173(iv,u);
            [strip addSubview:iv]; x+=SW283_STEP;
        }
        strip.contentSize=CGSizeMake(MAX(0,x-SW283_GAP+12),SW283_STRIP_H); // OriginalHush: count*60-6+12
        objc_setAssociatedObject(strip,@"swStripKey162",key,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [content addSubview:strip];
        g283StripShow++;
        SWLog([NSString stringWithFormat:@"[Album283] strip-show n=%lu uidHash=%@ urls=%lu cellH=%.0f y=%.0f first=%d",(unsigned long)g283StripShow,SW283Hash(uid),(unsigned long)urls.count,cellH,y,firstOk?1:0]);
        if(firstOk) SWLog([NSString stringWithFormat:@"v186 strip-ok uidHash=%04llx n=%lu tag=076ALBUMCITY186",(uid&0xffff),(unsigned long)g186StripOk.count]);
        SW166Badge(cell,uid);
    }@catch(NSException *e){
        SWLog([NSString stringWithFormat:@"[Album283] strip-exception uidHash=%@ %@",SW283Hash(uid),e.name]);
    }
}
static void (*gOrigSetUser)(id,SEL,id)=NULL;
static void SWDecorateCellInner(UIView *cell,id user);
static BOOL gDecorating=NO;
static void SWDecorateCell(UIView *cell,id user){
    if(gDecorating) return; gDecorating=YES;
    @try{ SWDecorateCellInner(cell,user); }@finally{ gDecorating=NO; }
}
static void SWDecorateCellInner(UIView *cell,id user){
    SWDumpOnce(user,@"nearbyUser");
    SWCacheProfile(user);
    SWCaptureUser(user,@"nearby");
    long long uid=SWUid(user);
    NSString *uidStr=[NSString stringWithFormat:@"%lld",uid];
    // long press on avatar (leftmost large image view)
    UIImageView *avatar=nil;
    NSMutableArray *stack=[NSMutableArray arrayWithObject:cell];
    NSMutableArray *labels=[NSMutableArray array];
    while(stack.count){
        UIView *v=stack.lastObject; [stack removeLastObject];
        if([v isKindOfClass:[UIImageView class]]&&v.bounds.size.width>=40&&v.frame.origin.x<90) avatar=(UIImageView*)v;
        if([v isKindOfClass:[UILabel class]]) [labels addObject:v];
        [stack addObjectsFromArray:v.subviews];
    }
    UIView *content=[cell respondsToSelector:@selector(contentView)]?[(UITableViewCell*)cell contentView]:cell;
    if(uid) SWAttachLongPressZone(content,uidStr,SWNameOf(user),SWAvatarOf(user),
                                  CGRectMake(0,0,96,MAX(80,cell.bounds.size.height)),@"cell");
    if(avatar){ avatar.layer.cornerRadius=avatar.bounds.size.width/2; avatar.clipsToBounds=YES; } // EXP177 avatar round restore, original ref
        if(avatar&&uid) SWAttachLongPress(avatar,uidStr,SWNameOf(user),SWAvatarOf(user));
    // EXP130 reuse cleanup first: chip/strip live in contentView, dynamic pill restored
    for(UIView *v in [cell.subviews copy]) if(v.tag==12701||v.tag==12702||v.tag==12801||v.tag==12901) [v removeFromSuperview];
    for(UIView *v in [content.subviews copy])
        if((v.tag==12701&&!BHSwitchEnabled(BHKeyNearbyAlbum))||(v.tag==12901&&!BHSwitchEnabled(BHKeyShowAttr)))
            [v removeFromSuperview]; // EXP162: strip/chip preserved for idempotent reuse below
    objc_setAssociatedObject(cell,@"swAttr",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [cell layoutIfNeeded]; // anchor only after host layout settles
    // EXP129 dynamic-count pill covers attr chip: hide it while attr on
    for(UILabel *l in labels){
        UIView *pill=l.superview?:l;
        if(l.text&&[l.text containsString:@"条动态"]){
            pill.hidden=BHSwitchEnabled(BHKeyShowAttr);
            continue;
        }
    }
    SWHideEmojiPills(cell,content); // EXP133 image/text emoji pill
    if(BHSwitchEnabled(BHKeyShowAttr) && !SW285AttrMergeOn()){
      @try{
        NSString *attr=SWAttrOf(user);
        if(attr){
          { static int d280=0; if(d280++<3){ NSMutableString *dmp=[NSMutableString string]; NSMutableArray *q=[NSMutableArray arrayWithObject:content]; int cnt=0;
              while(q.count && cnt<80){ UIView *v=[q objectAtIndex:0]; [q removeObjectAtIndex:0]; cnt++;
                CGRect r=[v convertRect:v.bounds toView:content];
                NSString *cls=NSStringFromClass([v class]); NSString *tx=@"";
                if([v isKindOfClass:[UILabel class]]) tx=[(UILabel*)v text]?:@"";
                [dmp appendFormat:@"|%@(%.0f,%.0f,%.0f,%.0f)%@",cls,r.origin.x,r.origin.y,r.size.width,r.size.height,tx.length?[NSString stringWithFormat:@"[%@]",tx]:@""];
                [q addObjectsFromArray:v.subviews]; }
              SWLog([NSString stringWithFormat:@"v280 tree uid=%lld %@",uid,dmp]); } }
          UILabel *role=(UILabel*)objc_getAssociatedObject(cell,@"roleLab");
          NSString *sig=[NSString stringWithFormat:@"%lld|%.0f|%.0f|%@",uid,content.bounds.size.width,content.bounds.size.height,attr];
          BOOL already=[sig isEqual:objc_getAssociatedObject(cell,@"swAttrSig238")];
          BOOL skipRole=!already && SW284RoleFixOn() && SW284HostAlreadyShowsRole(cell,attr);
          if(!already){
            if(skipRole){
              if(role) role.hidden=YES;
              UIView *os=objc_getAssociatedObject(cell,@"roleSeg285"); if(os) os.hidden=YES;
              objc_setAssociatedObject(cell,@"swAttrSig238",sig,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
              objc_setAssociatedObject(cell,@"swAttr253",attr,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
              { long long _u=SWUid(user); if(_u>0&&attr.length){ if(!gRoleByUid259) gRoleByUid259=[NSMutableDictionary new]; gRoleByUid259[[NSString stringWithFormat:@"%lld",_u]]=attr; } }
              SWLog284([NSString stringWithFormat:@"role-skip attr=%@ uid=%@",attr,SW283Hash(uid)]);
            } else {
            UILabel *kg=nil; UIView *emojiPill=nil; UILabel *bodyPill=nil;
            NSMutableArray *nums266=[NSMutableArray array];
            NSSet *bodySet=[NSSet setWithObjects:@"偏胖",@"微壮",@"匀称",@"肌肉",@"肉壮",@"偏瘦",@"壮硕",@"精壮",nil];
            NSMutableArray *st=[NSMutableArray arrayWithObject:content];
            while(st.count){ UIView *v=st.lastObject; [st removeLastObject];
              if([v isKindOfClass:[UILabel class]]){ UILabel *lb=(UILabel*)v; NSString *t=[lb.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
                if(t.length&&[[t uppercaseString] isEqualToString:@"KG"]){ CGRect r=[lb convertRect:lb.bounds toView:content]; if(r.origin.y>=28&&r.origin.y<=44&&r.size.width>4) kg=lb; }
                if(t.length&&[bodySet containsObject:t]){ CGRect r=[lb convertRect:lb.bounds toView:content]; if(r.origin.y>=28&&r.origin.y<=44) bodyPill=lb; }
                if(t.length>=1&&t.length<=3&&[[t stringByTrimmingCharactersInSet:[NSCharacterSet decimalDigitCharacterSet]] length]==0){ CGRect r=[lb convertRect:lb.bounds toView:content]; if(r.origin.y>=28&&r.origin.y<=44) [nums266 addObject:lb]; } }
              else if([v isKindOfClass:[UIImageView class]]&&v!=content){ CGRect r=[v convertRect:v.bounds toView:content]; if(r.origin.y>=28&&r.origin.y<=44&&r.size.width<40&&r.size.height<40&&r.size.width>6&&r.origin.x>=150) emojiPill=v; }
              [st addObjectsFromArray:v.subviews]; }
            UIView *anchorView=bodyPill?:kg?:emojiPill; // EXP285: body first, then weight/KG, never KG before body
            UIView *anchorSeg = bodyPill?SW285SegmentContainerForLabel(bodyPill,content):(kg?SW285SegmentContainerForLabel(kg,content):(emojiPill?SW285SegmentContainerForLabel(emojiPill,content):nil));
            NSString *anchorKind = bodyPill?@"body":(kg?@"weight":(emojiPill?@"emoji":@"none"));
            int attrLeft=BHSwitchEnabled(@"BHSwitch_attr_right")?1:0;
            if(attrLeft ? YES : (anchorSeg!=nil)){
              UIView *capHost = anchorSeg?([NSStringFromClass([anchorSeg class]) containsString:@"PublicUserInfo"]?anchorSeg:anchorSeg.superview):content;
              if(!capHost) capHost=content; // attribute segment goes into host info view, same row flow
              { UIView *dup=[content viewWithTag:13002]; if(dup) [dup removeFromSuperview]; }
              UIView *oldSeg=objc_getAssociatedObject(cell,@"roleSeg285"); if(oldSeg) [oldSeg removeFromSuperview];
              UIFont *segFont=(bodyPill?bodyPill.font:(kg?kg.font:[UIFont systemFontOfSize:11 weight:UIFontWeightRegular]));
              UIColor *segText=(bodyPill?bodyPill.textColor:(kg?kg.textColor:[UIColor colorWithWhite:0.55 alpha:1.0]));
              BOOL mergeAttr=SW285AttrMergeOn();
              UIColor *segBg=mergeAttr?(anchorSeg?SW285SegmentColor(anchorSeg):[UIColor colorWithRed:0.953 green:0.953 blue:0.953 alpha:1.0]):[UIColor clearColor];
              UILabel *segLabel=nil;
              UIView *roleSeg=SW285MakeAttrSegment(attr,segFont,segBg,segText,&segLabel);
              if(!mergeAttr) roleSeg.layer.mask=nil;
              [capHost addSubview:roleSeg];
              role=segLabel;
              objc_setAssociatedObject(cell,@"roleLab",role,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
              objc_setAssociatedObject(cell,@"roleSeg285",roleSeg,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
              objc_setAssociatedObject(cell,@"swAnchorSeg285",anchorSeg,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
              objc_setAssociatedObject(cell,@"swRoleHost284",capHost,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
              UIView *arView = ([NSStringFromClass([anchorSeg class]) containsString:@"PublicUserInfo"] ? anchorView : anchorSeg);
              CGRect arInHost=arView?[arView convertRect:arView.bounds toView:capHost]:CGRectZero;
              CGFloat segX=anchorSeg?CGRectGetMaxX(arInHost)-5.0:8;
              CGFloat segY=anchorSeg?arInHost.origin.y+(arInHost.size.height-15)/2.0:2;
              roleSeg.frame=CGRectMake(segX,segY,roleSeg.frame.size.width,15);
              role.tag=0x4855524F; role.userInteractionEnabled=NO; role.hidden=NO;
              objc_setAssociatedObject(cell,@"swAttrSig238",sig,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
              objc_setAssociatedObject(cell,@"swAttr253",attr,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
              { long long _u2=SWUid(user); if(_u2>0&&nums266.count>=2){ if(!gInfoByUid266) gInfoByUid266=[NSMutableDictionary new];
                  NSArray *ss=[nums266 sortedArrayUsingComparator:^NSComparisonResult(UILabel *a,UILabel *b){ CGFloat xa=[a convertRect:a.bounds toView:content].origin.x, xb=[b convertRect:b.bounds toView:content].origin.x; return xa<xb?NSOrderedAscending:NSOrderedDescending; }];
                  NSMutableDictionary *d=[NSMutableDictionary dictionary];
                  if(ss.count>=3){ d[@"age"]=((UILabel*)ss[0]).text; d[@"height"]=((UILabel*)ss[1]).text; d[@"weight"]=((UILabel*)ss[2]).text; }
                  else { d[@"height"]=((UILabel*)ss[0]).text; d[@"weight"]=((UILabel*)ss[1]).text; }
                  gInfoByUid266[[NSString stringWithFormat:@"%lld",_u2]]=d; } }
              { long long _u=SWUid(user); if(_u>0&&attr.length){ if(!gRoleByUid259) gRoleByUid259=[NSMutableDictionary new]; gRoleByUid259[[NSString stringWithFormat:@"%lld",_u]]=attr; } }
              objc_setAssociatedObject(cell,@"swAnchorView253",anchorView,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
              static int n285=0; if(n285++<30) SWLog284([NSString stringWithFormat:@"role-seg attr=%@ uid=%@ anchorKind=%@ anchorX=%.0f anchorW=%.0f segX=%.0f segW=%.0f capHost=%@",attr,SW283Hash(uid),anchorKind,CGRectGetMaxX(arInHost),arInHost.size.width,segX,roleSeg.frame.size.width,NSStringFromClass([capHost class])]);
            } else { if(role) role.hidden=YES; UIView *os=objc_getAssociatedObject(cell,@"roleSeg285"); if(os) os.hidden=YES; }
            } // EXP284 close native-role else
          } else if(role){ role.hidden=(SW284RoleFixOn()&&SW284HostAlreadyShowsRole(cell,attr))?YES:NO; role.userInteractionEnabled=NO; UIView *rs=objc_getAssociatedObject(cell,@"roleSeg285"); if(rs) rs.hidden=role.hidden; }
        } else {
          UILabel *r0=(UILabel*)objc_getAssociatedObject(cell,@"roleLab"); if(r0) r0.hidden=YES;
          UIView *roleSeg0=objc_getAssociatedObject(cell,@"roleSeg285"); if(roleSeg0) roleSeg0.hidden=YES;
          objc_setAssociatedObject(cell,@"swAttrSig238",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
      }@catch(NSException *e){ BHLog(@"[BHSpy] v230 attr exc %@", e.reason); }
    }
    @try{ SW285BuildInlineCapsule(cell,content,user); }@catch(NSException *e){ SWLog284([NSString stringWithFormat:@"inline exc %@",e.name]); }
    // album strip under signature (overlay bottom of cell)
    if(BHSwitchEnabled(BHKeyNearbyAlbum)){
        { static int e196=0; if(e196++<6) SWLog([NSString stringWithFormat:@"v196 cell uid=%lld userCls=%@ albumOn=%d tag=076ALBUMCITY196",uid,user?NSStringFromClass([user class]):@"nil",BHSwitchEnabled(BHKeyNearbyAlbum)]); }
        SWAlbumCell160(cell,uid);
        NSArray *urls=(uid&&gAlbumCache[@(uid)])?gAlbumCache[@(uid)]:nil;
        if(!urls.count&&uid&&![gAlbumPending containsObject:@(uid)]&&![gAlbumEmpty containsObject:@(uid)]){
            urls=SWAlbumURLs(user); } // EXP143 orig: model/sniff data only, no per-cell fetch
        SW283AttachStrip(cell,uid,urls);
        if(urls.count&&uid&&cell.bounds.size.height<SW283_BASE_H+SW283_STRIP_H-1){ // EXP169/283: height not landed -> one coalesced refresh re-decorates
            if(!g283RefreshAsked) g283RefreshAsked=[NSMutableSet set];
            if(![g283RefreshAsked containsObject:@(uid)]){ [g283RefreshAsked addObject:@(uid)]; SWRefreshUid162(uid); }
        }
        SW166Badge(cell,uid); // EXP166 locked badge, single centered
    }
    @try{ if(SW284GlassOn()) SW284SkinInfo(cell); else SW284UnskinInfo(cell); }@catch(NSException *e){}
}
@implementation BHSpyPanel (Thumb)
+ (void)swThumbTap:(UITapGestureRecognizer*)g{ // EXP173 fullscreen original + swipe paging
    NSArray *urls=objc_getAssociatedObject(g.view,@"swURLs173");
    NSString *url=objc_getAssociatedObject(g.view,@"swURL");
    UIWindow *kw=SWWindow(); if(!kw) return;
    if(!urls.count) urls=url?@[url]:@[]; if(!urls.count) return;
    NSInteger idx=[urls indexOfObject:url]; if(idx==NSNotFound) idx=0;
    // urls stored raw (!Head); match by orig form
    if(idx==0&&url){ for(NSUInteger i=0;i<urls.count;i++) if([SWOrigURL173(urls[i]) isEqualToString:url]){ idx=i; break; } }
    UIView *bg=[[UIView alloc] initWithFrame:kw.bounds];
    bg.backgroundColor=[[UIColor blackColor] colorWithAlphaComponent:.96]; bg.tag=12702;
    UIScrollView *sv=[[UIScrollView alloc] initWithFrame:kw.bounds];
    sv.pagingEnabled=YES; sv.showsHorizontalScrollIndicator=NO; sv.tag=12703;
    CGFloat W=kw.bounds.size.width,H=kw.bounds.size.height;
    for(NSUInteger i=0;i<urls.count;i++){
        UIImageView *iv=[[UIImageView alloc] initWithFrame:CGRectMake(i*W+8,70,W-16,H-150)];
        iv.contentMode=UIViewContentModeScaleAspectFit;
        NSString *ou=SWOrigURL173(urls[i]);
        objc_setAssociatedObject(iv,@"swURL",ou,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SWLoadImageQ(iv,ou,1600); [sv addSubview:iv];
    }
    sv.contentSize=CGSizeMake(W*urls.count,H); sv.contentOffset=CGPointMake(idx*W,0);
    [bg addSubview:sv];
    UILabel *pg=[[UILabel alloc] initWithFrame:CGRectMake(0,H-60,W,24)];
    pg.textAlignment=NSTextAlignmentCenter; pg.textColor=[UIColor whiteColor]; pg.tag=12704;
    pg.text=[NSString stringWithFormat:@"%ld / %lu",(long)idx+1,(unsigned long)urls.count];
    [bg addSubview:pg];
    [bg addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[BHSpyPanel class]
                                                                     action:@selector(swBigTap:)]];
    [kw addSubview:bg];
    SWLog(@"v173 album big original paging tag=076ALBUMCITY173");
}
+ (void)swBigTap:(UITapGestureRecognizer*)g{ [g.view removeFromSuperview]; }
@end
static void sw_setUser(id self,SEL _cmd,id user){
    { static int n176=0; if(n176++<5) SWLog(@"entry BDNearbyListTableViewCell.setUser:"); } // EXP176 sampled
    if(gOrigSetUser) gOrigSetUser(self,_cmd,user);
    @try{ if(user) SWDecorateCell((UIView*)self,user); }@catch(NSException *e){ SWLog([NSString stringWithFormat:@"decorate exception %@",e.name]); }
}

// ---------- visitor page ----------
static void (*gOrigVisitorWillAppear)(id,SEL,BOOL)=NULL;
static void sw_visitorWillAppear(id self,SEL _cmd,BOOL animated){
    SWLog(@"entry RecentlyVisitorViewController.viewWillAppear:");
    if(gOrigVisitorWillAppear) gOrigVisitorWillAppear(self,_cmd,animated);
    __weak id weakSelf=self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(2.5*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        if(weakSelf) SWRecordVisitors(weakSelf);
    });
}

// ---------- homepage long press ----------
static void (*gOrigHeaderLayout)(id,SEL)=NULL;
static void sw_headerLayout(id self,SEL _cmd){
    static int n=0; if(n++<5) SWLog(@"entry BDHomePageHeaderView.layoutSubviews");
    if(gOrigHeaderLayout) gOrigHeaderLayout(self,_cmd);
    @try{
        // avatar = leftmost round image; uid from any label-free ivar scan of header
        // EXP132: old gate (UIImageView w>=56, frame.x<60 in superview coords)
        // never matched on homepage (no attach/no-uid log). Pick the largest
        // image-bearing view in header coords instead, log candidates.
        UIView *avatar=nil; CGFloat bestArea=0; int cand=0;
        NSMutableArray *stack=[NSMutableArray arrayWithObject:self];
        while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
            BOOL img=[v isKindOfClass:[UIImageView class]]||([v isKindOfClass:[UIButton class]]&&((UIButton*)v).currentImage);
            if(img&&v.bounds.size.width>=40&&v.bounds.size.height>=40){
                cand++;
                CGRect r=[v convertRect:v.bounds toView:(UIView*)self];
                CGFloat area=r.size.width*r.size.height;
                if(r.origin.y<220&&area>bestArea){ bestArea=area; avatar=v; }
            }
            [stack addObjectsFromArray:v.subviews]; }
        if(!avatar){ static int an=0; if(an++<5) SWLog([NSString stringWithFormat:@"home longpress no avatar cand=%d header=%@",cand,NSStringFromCGRect(((UIView*)self).bounds)]); return; }
        // name from largest label
        NSString *name=@""; CGFloat best=0;
        stack=[NSMutableArray arrayWithObject:self];
        while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
            if([v isKindOfClass:[UILabel class]]&&((UILabel*)v).text.length&&((UILabel*)v).font.pointSize>best){
                best=((UILabel*)v).font.pointSize; name=((UILabel*)v).text; }
            [stack addObjectsFromArray:v.subviews]; }
        // uid: match profile cache by name, else scan header/VC ivars for user model
        NSString *uid=nil;
        for(NSNumber *k in gProfile) if([gProfile[k][@"name"] isEqualToString:name]){ uid=[k stringValue]; break; }
        if(!uid){
            id carriers[2]; int nc=0; carriers[nc++]=self;
            UIViewController *vc=nil;
            for(UIResponder *r=[(UIView*)self nextResponder]; r; r=[r nextResponder])
                if([r isKindOfClass:[UIViewController class]]){ vc=(UIViewController*)r; break; }
            if(vc) carriers[nc++]=vc;
            for(int ci=0; ci<nc && !uid; ci++){ id o=carriers[ci];
                for(Class c=[o class]; c && c!=[NSObject class] && !uid; c=class_getSuperclass(c)){
                    unsigned int n=0; Ivar *list=class_copyIvarList(c,&n); if(!list) continue;
                    for(unsigned int i=0;i<n;i++){ Ivar iv=list[i]; const char *te=ivar_getTypeEncoding(iv);
                        if(!te||te[0]!='@') continue; id v=nil;
                        @try{ v=object_getIvar(o,iv); }@catch(NSException*e){ v=nil; }
                        if(!v||![v isKindOfClass:[NSObject class]]) continue;
                        long long u=0; @try{ u=SWUid(v); }@catch(NSException*e){ u=0; }
                        if(u>10000){ uid=[NSString stringWithFormat:@"%lld",u];
                            if(!name.length) @try{ name=SWNameOf(v); }@catch(NSException*e){}
                            @try{ SWCaptureUser(v,@"home"); }@catch(NSException*e){}
                            static int un=0; if(un++<5) SWLog([NSString stringWithFormat:@"home uid via ivar %@.%@",NSStringFromClass([o class]),@(ivar_getName(iv))]);
                            break; }
                    }
                    free(list);
                }
            }
        }
        if(uid){
            CGRect az=[avatar convertRect:avatar.bounds toView:(UIView*)self];
            SWAttachLongPressZone((UIView*)self,uid,name,@"",CGRectInset(az,-16,-16),@"home");
            if(avatar.superview&&avatar.superview!=(UIView*)self)
                SWAttachLongPressZone(avatar.superview,uid,name,@"",CGRectInset(avatar.frame,-16,-16),@"homeSuper");
            SWAttachLongPressZone(avatar,uid,name,@"",CGRectZero,@"homeAvatar");
        } else { static int nn=0; if(nn++<5) SWLog(@"home longpress no uid"); }
    }@catch(NSException *e){}
}

// ---------- chat card v5 (EXP139) ----------
// 昵称旁三行紫字无卡 + 点开浮窗(头像/三行/媒体库) + 右侧悬浮球避让
static UILabel *gChatCard=nil;
static NSDictionary *gChatProf=nil;
static UIView *gChatPop=nil;
static void SWChatPopClose(void){ if(gChatPop){ [gChatPop removeFromSuperview]; gChatPop=nil; } }
@interface BHSpyPanel (ChatCard)
+ (void)swChatTap:(UITapGestureRecognizer*)g;
+ (void)swPopBgTap:(UITapGestureRecognizer*)g;
+ (void)swMediaTap:(UITapGestureRecognizer*)g;
@end
@implementation BHSpyPanel (ChatCard)
+ (void)swPopBgTap:(UITapGestureRecognizer*)g{
    CGPoint p=[g locationInView:g.view];
    for(UIView *v in g.view.subviews) if(CGRectContainsPoint(v.frame,p)) return;
    SWChatPopClose();
}
+ (void)swMediaTap:(UITapGestureRecognizer*)g{
    UIImage *im=((UIImageView*)g.view).image; UIWindow *kw=SWWindow(); if(!kw||!im) return;
    UIView *bg=[[UIView alloc] initWithFrame:kw.bounds];
    bg.backgroundColor=[[UIColor blackColor] colorWithAlphaComponent:.92]; bg.tag=12702;
    UIImageView *iv=[[UIImageView alloc] initWithFrame:CGRectInset(kw.bounds,12,90)];
    iv.contentMode=UIViewContentModeScaleAspectFit; iv.image=im; [bg addSubview:iv];
    [bg addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[BHSpyPanel class] action:@selector(swBigTap:)]];
    [kw addSubview:bg];
}
+ (void)swChatTap:(UITapGestureRecognizer*)g{
    UIWindow *kw=SWWindow(); if(!kw||!gChatProf) return;
    SWChatPopClose();
    CGFloat W=kw.bounds.size.width,H=kw.bounds.size.height;
    CGFloat cw=MIN(300,W-92); // 右侧预留悬浮球区
    UIView *ov=[[UIView alloc] initWithFrame:kw.bounds]; ov.backgroundColor=[UIColor clearColor]; ov.tag=13901;
    [ov addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[BHSpyPanel class] action:@selector(swPopBgTap:)]];
    UIVisualEffectView *card=[[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial]];
    card.layer.cornerRadius=38; card.layer.cornerCurve=kCACornerCurveContinuous; card.clipsToBounds=YES;
    // collect peer media from visible chat cells (images + video covers)
    NSMutableArray *media=[NSMutableArray array]; NSMutableSet *seenImg=[NSMutableSet set];
    UIViewController *top=SWTopVC();
    NSMutableArray *stack=[NSMutableArray arrayWithObject:top.view?:kw];
    while(stack.count&&media.count<12){
        UIView *v=stack.lastObject; [stack removeLastObject];
        if([v isKindOfClass:[UIImageView class]]){
            UIImageView *iv=(UIImageView*)v; CGRect r=[iv convertRect:iv.bounds toView:kw];
            BOOL isVideo=[NSStringFromClass([v.superview class]) containsString:@"Video"];
            if(iv.image&&r.size.width>=56&&r.size.height>=56&&r.origin.y>110&&![seenImg containsObject:iv.image]){
                [seenImg addObject:iv.image];
                [media addObject:@{@"img":iv.image,@"video":@(isVideo)}];
            }
        }
        [stack addObjectsFromArray:v.subviews];
    }
    NSInteger rows=(media.count+2)/3;
    CGFloat gridH=media.count?rows*78+8:34;
    CGFloat ch=84+34+58+gridH+36;
    card.frame=CGRectMake(W/2-cw/2-30,MAX(70,(H-ch)/2),cw,ch);
    UIView *cv=card.contentView;
    UIImageView *av=[[UIImageView alloc] initWithFrame:CGRectMake(cw/2-42,16,84,84)];
    av.layer.cornerRadius=42; av.clipsToBounds=YES; av.contentMode=UIViewContentModeScaleAspectFill;
    av.backgroundColor=[[UIColor labelColor] colorWithAlphaComponent:.12];
    if(gChatProf[@"avatar"]) SWLoadImage(av,gChatProf[@"avatar"]);
    [cv addSubview:av];
    UILabel *nm=[[UILabel alloc] initWithFrame:CGRectMake(12,104,cw-24,22)];
    nm.text=gChatProf[@"name"]?:@""; nm.textAlignment=NSTextAlignmentCenter;
    nm.font=[UIFont systemFontOfSize:16 weight:UIFontWeightSemibold]; [cv addSubview:nm];
    NSDateFormatter *df=[[NSDateFormatter alloc] init]; df.dateFormat=@"yyyy-MM-dd HH:mm";
    UILabel *info=[[UILabel alloc] initWithFrame:CGRectMake(12,128,cw-24,52)];
    info.numberOfLines=3; info.textAlignment=NSTextAlignmentCenter;
    info.font=[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    info.textColor=[UIColor systemPurpleColor];
    info.text=[NSString stringWithFormat:@"%@ · %@岁\n%@cm · %@kg\n%@",
        gChatProf[@"attr"]?:@"其他",gChatProf[@"age"]?:@"-",gChatProf[@"height"]?:@"-",gChatProf[@"weight"]?:@"-",
        [df stringFromDate:[NSDate date]]];
    [cv addSubview:info];
    UILabel *mh=[[UILabel alloc] initWithFrame:CGRectMake(16,184,cw-32,20)];
    mh.text=@"媒体库"; mh.font=[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold]; [cv addSubview:mh];
    if(!media.count){
        UILabel *em=[[UILabel alloc] initWithFrame:CGRectMake(16,208,cw-32,24)];
        em.text=@"暂无对方图片/视频（上滑加载更多消息后重开）";
        em.font=[UIFont systemFontOfSize:11]; em.textColor=[UIColor secondaryLabelColor]; [cv addSubview:em];
    }
    CGFloat gx=16,gy=208,gs=(cw-32-12)/3;
    for(NSInteger i=0;i<(NSInteger)media.count;i++){
        UIImageView *iv=[[UIImageView alloc] initWithFrame:CGRectMake(gx+(i%3)*(gs+6),gy+(i/3)*(gs+6),gs,gs)];
        iv.image=media[i][@"img"]; iv.contentMode=UIViewContentModeScaleAspectFill;
        iv.layer.cornerRadius=10; iv.clipsToBounds=YES; iv.userInteractionEnabled=YES;
        [iv addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[BHSpyPanel class] action:@selector(swMediaTap:)]];
        [cv addSubview:iv];
        if([media[i][@"video"] boolValue]){
            UILabel *pl=[[UILabel alloc] initWithFrame:CGRectMake(iv.frame.origin.x+gs-24,iv.frame.origin.y+gs-22,20,18)];
            pl.text=@"▶"; pl.textColor=[UIColor whiteColor]; pl.font=[UIFont systemFontOfSize:12]; [cv addSubview:pl];
        }
    }
    UIButton *x=[UIButton buttonWithType:UIButtonTypeSystem];
    x.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.22]; x.layer.cornerRadius=17;
    UIImage *xi=[UIImage systemImageNamed:@"xmark"]; if(xi)[x setImage:xi forState:UIControlStateNormal];
    x.tintColor=[UIColor labelColor]; x.frame=CGRectMake(cw-50,12,34,34);
    [x addTarget:[BHSpyPanel class] action:@selector(swPopCloseBtn) forControlEvents:UIControlEventTouchUpInside];
    [cv addSubview:x];
    [ov addSubview:card]; [kw addSubview:ov]; gChatPop=ov;
    card.transform=CGAffineTransformMakeScale(.88,.88); card.alpha=0;
    [UIView animateWithDuration:.42 delay:0 usingSpringWithDamping:.72 initialSpringVelocity:.6 options:0
        animations:^{ card.transform=CGAffineTransformIdentity; card.alpha=1; } completion:nil];
    SWLog([NSString stringWithFormat:@"v139 chat pop media=%lu",(unsigned long)media.count]);
}
+ (void)swPopCloseBtn{ SWChatPopClose(); }
@end
static void SWChatCardTick(void){
    if(!BHSwitchEnabled(BHKeyShowAttr)){ gChatCard.hidden=YES; SWChatPopClose(); return; }
    UIViewController *top=SWTopVC();
    NSString *cls=NSStringFromClass([top class]);
    BOOL isChat=[cls containsString:@"Chat"]&&![cls containsString:@"List"]&&![cls containsString:@"SessionList"];
    static NSMutableSet *seen=nil; if(!seen) seen=[NSMutableSet set];
    if(isChat&&![seen containsObject:cls]){ [seen addObject:cls]; SWLog([NSString stringWithFormat:@"probe chat VC cls=%@",cls]); }
    UIWindow *kw=SWWindow();
    if(!kw||!isChat){ gChatCard.hidden=YES; SWChatPopClose(); return; } // EXP139 离开聊天清浮层,不残留遮页
    NSString *title=top.navigationItem.title?:top.title;
    NSDictionary *prof=nil;
    if(title.length) for(NSNumber *k in gProfile)
        if([gProfile[k][@"name"] isEqualToString:title]){ prof=gProfile[k]; break; }
    if(!prof){ gChatCard.hidden=YES; return; }
    gChatProf=prof;
    if(!gChatCard){
        gChatCard=[[UILabel alloc] init];
        gChatCard.numberOfLines=3; gChatCard.font=[UIFont systemFontOfSize:10 weight:UIFontWeightSemibold];
        gChatCard.textColor=[UIColor systemPurpleColor]; gChatCard.textAlignment=NSTextAlignmentLeft;
        gChatCard.userInteractionEnabled=YES;
        [gChatCard addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[BHSpyPanel class] action:@selector(swChatTap:)]];
    }
    NSDateFormatter *df=[[NSDateFormatter alloc] init]; df.dateFormat=@"yyyy-MM-dd HH:mm";
    gChatCard.text=[NSString stringWithFormat:@"%@ · %@岁\n%@cm · %@kg\n%@",
        prof[@"attr"]?:@"其他",prof[@"age"]?:@"-",prof[@"height"]?:@"-",prof[@"weight"]?:@"-",
        [df stringFromDate:[NSDate date]]];
    UINavigationBar *bar=top.navigationController.navigationBar;
    if(bar){
        if(gChatCard.superview!=bar){ [gChatCard removeFromSuperview]; [bar addSubview:gChatCard]; }
        CGFloat tw=[title sizeWithAttributes:@{NSFontAttributeName:[UIFont systemFontOfSize:17 weight:UIFontWeightSemibold]}].width;
        CGFloat x=MIN(bar.bounds.size.width/2+tw/2+8,bar.bounds.size.width-118);
        gChatCard.frame=CGRectMake(MAX(96,x),1,112,42);
    }else{
        if(gChatCard.superview!=kw){ [gChatCard removeFromSuperview]; [kw addSubview:gChatCard]; }
        gChatCard.frame=CGRectMake(kw.bounds.size.width/2+30,kw.safeAreaInsets.top,112,42);
    }
    gChatCard.hidden=NO;
    [gChatCard.superview bringSubviewToFront:gChatCard];
}

// ---------- nearby entry hooks + switch watch ----------
static void (*gOrigNearbyWillAppear)(id,SEL,BOOL)=NULL;
static void SW283Summary(void){
    @try{
        if(!gNearbyVC) return;
        int visible=0;
        NSMutableArray *stack=[NSMutableArray arrayWithObject:gNearbyVC.view];
        while(stack.count){
            UIView *v=stack.lastObject; [stack removeLastObject];
            if([v isKindOfClass:[UITableView class]]){
                NSArray *ips=[(UITableView*)v indexPathsForVisibleRows];
                visible+=(int)ips.count;
            }
            [stack addObjectsFromArray:v.subviews];
        }
        SWLog284([NSString stringWithFormat:@"[Album283] summary visible=%d cacheHit=%lu fetchReq=%lu fetchOk=%lu fetchFail=%lu empty=%lu stripShow=%lu stripSkip=%lu thumbs=%lu glassHit=%lu glassMiss=%lu sweep=%lu",visible,(unsigned long)g283CacheHit,(unsigned long)g283FetchReq,(unsigned long)g283FetchOk,(unsigned long)g283FetchFail,(unsigned long)g283FetchEmpty,(unsigned long)g283StripShow,(unsigned long)g283StripSkip,(unsigned long)g284ThumbLoaded,(unsigned long)g285GlassSkin,(unsigned long)g285GlassMiss,(unsigned long)g285Sweep]);
    }@catch(NSException *e){}
}
static void sw_nearbyWillAppear(id self,SEL _cmd,BOOL animated){
    SWLog(@"entry BDNearbyBViewController.viewWillAppear:");
    if(gOrigNearbyWillAppear) gOrigNearbyWillAppear(self,_cmd,animated);
    SWEnsureEntryIn((UIViewController*)self,@"willAppear");
    SW283ResetPageCounters();
    dispatch_async(dispatch_get_main_queue(),^{ SWEnsureEntryIn((UIViewController*)self,@"willAppear-async"); });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.35*NSEC_PER_SEC)),
        dispatch_get_main_queue(),^{ SW171ProactiveVisible(); }); // EXP171 fetch on entry, no profile visit needed
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(2.5*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ SW283Summary(); });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(8.0*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ SW283Summary(); });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(1.2*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ if(SW284GlassOn()&&gNearbyVC) SW284SweepVisible(gNearbyVC.view); });
    if(gPanelWanted && !gPanel){ BHSpyWatchPanelShow(); } // 回到身边页才恢复面板
}
static void (*gOrigNearbyWillDisappear)(id,SEL,BOOL)=NULL;
static void sw_nearbyWillDisappear(id self,SEL _cmd,BOOL animated){
    if(gOrigNearbyWillDisappear) gOrigNearbyWillDisappear(self,_cmd,animated);
    SWPanelHideKeepWanted(); // 离开身边页(进主页/聊天)先收面板
}
static void (*gOrigNearbyLayout)(id,SEL)=NULL;
static void sw_nearbyLayout(id self,SEL _cmd){
    static int n=0; if(n++<5) SWLog(@"entry BDNearbyBViewController.viewDidLayoutSubviews");
    if(gOrigNearbyLayout) gOrigNearbyLayout(self,_cmd);
    SWEnsureEntryIn((UIViewController*)self,@"layout");
}
static void SWSwitchWatch(void){ // attr/album toggle -> reload visible list now
    static int lastAttr=-1,lastAlbum=-1;
    int a=BHSwitchEnabled(BHKeyShowAttr)?1:0, b=BHSwitchEnabled(BHKeyNearbyAlbum)?1:0;
    if(lastAttr<0){ lastAttr=a; lastAlbum=b; return; }
    if(a==lastAttr&&b==lastAlbum) return;
    lastAttr=a; lastAlbum=b;
    SWLog([NSString stringWithFormat:@"switch changed attr=%d album=%d reload",a,b]);
    if(b){ [gAlbumEmpty removeAllObjects]; [gAlbumReq162 removeAllObjects]; [gAlbumQueue162 removeAllObjects]; [gAlbumQueueSet162 removeAllObjects]; } // EXP131/162 re-open retries fetch, no stale empty/req
    UIViewController *top=gNearbyVC?:SWTopVC(); if(!top) return;
    NSMutableArray *stack=[NSMutableArray arrayWithObject:top.view];
    while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
        if([v isKindOfClass:[UITableView class]]) [(UITableView*)v reloadData];
        [stack addObjectsFromArray:v.subviews]; }
}

// ---------- install ----------
static BOOL SWHook(Class cls,NSString *selName,IMP repl,IMP *orig,NSString *label){
    if(!cls){ SWLog([NSString stringWithFormat:@"hook %@ no-class",label]); return NO; }
    Method m=class_getInstanceMethod(cls,NSSelectorFromString(selName));
    if(!m){ SWLog([NSString stringWithFormat:@"hook %@ no-method",label]); return NO; }
    *orig=method_setImplementation(m,repl);
    SWLog([NSString stringWithFormat:@"hook %@ ok enc=%s",label,method_getTypeEncoding(m)]);
    return YES;
}
static void (*gOrigPrepareReuse)(id,SEL)=NULL;
static void sw_prepareReuse(id self,SEL _cmd){
    static int n=0; if(n++<5) SWLog(@"entry BDNearbyListTableViewCell.prepareForReuse");
    if(gOrigPrepareReuse) gOrigPrepareReuse(self,_cmd);
    @try{
        UIView *cell=(UIView*)self;
        UIView *content=[cell respondsToSelector:@selector(contentView)]?[(UITableViewCell*)cell contentView]:cell;
        UIView *oldStrip284=[content viewWithTag:12701]; if(oldStrip284) [oldStrip284 removeFromSuperview]; // EXP284 no residual strip on reuse
        SW285ResetInlineCapsule(self,content); // EXP287 reset inline info capsule on reuse
        NSString *attr=objc_getAssociatedObject(cell,@"swAttr253");
        UILabel *role=(UILabel*)objc_getAssociatedObject(cell,@"roleLab");
        UIView *anc=objc_getAssociatedObject(cell,@"swAnchorView253");
        UIView *roleSeg=objc_getAssociatedObject(cell,@"roleSeg285"); if(roleSeg) roleSeg.hidden=YES;
        if(roleSeg){ /* EXP285 segment is rebuilt by decorate; hide only */ }
        else if(role && anc && attr.length && BHSwitchEnabled(BHKeyShowAttr) && role.superview==content){
            CGRect ar=[anc convertRect:anc.bounds toView:content];
            CGFloat h=MAX(14,MIN(26,ar.size.height));
            CGFloat w=[attr sizeWithAttributes:@{NSFontAttributeName:role.font}].width+12;
            role.layer.cornerRadius=h/2.0;
            role.text=attr; role.hidden=NO;
            role.frame=CGRectMake(CGRectGetMaxX(ar)+6, ar.origin.y+(ar.size.height-h)/2.0, w, h);
        }
    }@catch(NSException *e){}
    objc_setAssociatedObject(self,@"swAttrSig238",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    { UILabel *r=(UILabel*)objc_getAssociatedObject(self,@"roleLab"); if(r) r.hidden=YES; }
}

// ===== EXP255: 用户主页头部「角色/属性」标签 (对应原版 _HushApplyRoleToHomeHeader) =====
static IMP gOrigHomeUpdate=NULL;      // -updateWithUserInfo:isCacheData:
static IMP gOrigHomeLayout=NULL;      // -layoutSubviews
static UIView *SWHomeFindHostTag(UIView *hdr){
    NSMutableArray *st=[NSMutableArray arrayWithObject:hdr];
    while(st.count){
        UIView *v=st.lastObject; [st removeLastObject];
        NSString *cn=NSStringFromClass([v class]);
        if(([cn containsString:@"BDPersonInfoTagScrollView"]||[cn containsString:@"BDPersonInfoTagView"]) && v.bounds.size.height>=10 && v.bounds.size.width>40) return v;
        [st addObjectsFromArray:[v.subviews copy]];
    }
    return nil;
}
static int SW292RemoveHomeCapsules(UIView *hdr){
    if(!hdr) return 0;
    int n=0;
    NSMutableArray *stack=[NSMutableArray arrayWithArray:[hdr.subviews copy]];
    while(stack.count){
        UIView *v=stack.lastObject; [stack removeLastObject];
        if(v.tag==13003){ [v removeFromSuperview]; n++; continue; }
        [stack addObjectsFromArray:[v.subviews copy]];
    }
    return n;
}
static void SW292RestoreHomeKids(UIView *hdr){
    id kids=objc_getAssociatedObject(hdr,(__bridge const void*)@"swHomeHiddenKids");
    if([kids isKindOfClass:[NSArray class]]) for(UIView *v in (NSArray*)kids) v.hidden=NO;
    objc_setAssociatedObject(hdr,(__bridge const void*)@"swHomeHiddenKids",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id hv=objc_getAssociatedObject(hdr,(__bridge const void*)@"swHomeHiddenHost");
    if([hv isKindOfClass:[UIView class]]) ((UIView*)hv).hidden=NO;
    objc_setAssociatedObject(hdr,(__bridge const void*)@"swHomeHiddenHost",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static BOOL gHomeRoleBusy294=NO;
static UILabel *SW295FindHomeAnchorLabel(NSArray *labs){
    UILabel *age=nil,*height=nil,*weight=nil,*body=nil;
    NSSet *bs=[NSSet setWithObjects:@"偏胖",@"微壮",@"匀称",@"肌肉",@"肉壮",@"偏瘦",@"壮硕",@"精壮",nil];
    for(UILabel *lb in labs){
        if(lb.hidden||!lb.text.length) continue;
        NSString *t=[lb.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if(!t.length) continue;
        NSString *u=[t uppercaseString];
        if([t containsString:@"岁"] && !age) age=lb;
        else if(([u hasSuffix:@"CM"]||[u hasSuffix:@"KG"]) && !height) height=lb;
        else if([bs containsObject:t] && !body) body=lb;
    }
    return age?:height?:weight?:body; // no arbitrary 刚刚/IP labels
}
static void SWHomeRoleDraw(UIView *hdr){
    if(gHomeRoleBusy294) return; // EXP294: prevent layoutSubviews re-entry from remove/add subview
    gHomeRoleBusy294=YES;
    @try{
        if(!hdr || !BHSwitchEnabled(BHKeyShowAttr)) return;
        NSString *attr=objc_getAssociatedObject(hdr,(__bridge const void*)@"swHomeAttr255");
        id model=objc_getAssociatedObject(hdr,(__bridge const void*)@"swHomeUser255");
        long long uid=SWUid(hdr); if(uid<=0&&model) uid=SWUid(model);
        if(!attr.length&&uid>0&&gRoleByUid259) attr=gRoleByUid259[[NSString stringWithFormat:@"%lld",uid]];
        NSDictionary *info=(uid>0&&gInfoByUid266)?gInfoByUid266[[NSString stringWithFormat:@"%lld",uid]]:nil;
        NSString *age=info[@"age"],*height=info[@"height"],*weight=info[@"weight"];
        if(!age.length) age=SWStr(model,@[@"age",@"_age"]);
        if(!height.length) height=SWStr(model,@[@"height",@"_height",@"stature"]);
        if(!weight.length) weight=SWStr(model,@[@"weight",@"_weight"]);
        NSString *body=SWStr(model,@[@"body",@"_body",@"shape",@"_shape",@"body_type",@"bodyType"]);
        UIView *hostTag=SWHomeFindHostTag(hdr);
        NSMutableArray *hostLabs=[NSMutableArray array];
        NSMutableArray *ls=hostTag?[NSMutableArray arrayWithArray:[hostTag.subviews copy]]:[NSMutableArray arrayWithArray:[hdr.subviews copy]];
        while(ls.count){ UIView *v=ls.lastObject; [ls removeLastObject]; if([v isKindOfClass:[UILabel class]]) [hostLabs addObject:v]; [ls addObjectsFromArray:[v.subviews copy]]; }
        NSSet *bodySet=[NSSet setWithObjects:@"偏胖",@"微壮",@"匀称",@"肌肉",@"肉壮",@"偏瘦",@"壮硕",@"精壮",nil];
        if(!hostTag){
            NSString *a=nil,*h=nil,*w=nil,*b=nil;
            for(UILabel *lb in hostLabs){ NSString *t=[lb.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]; if(!t.length) continue; if([bodySet containsObject:t]&&!b.length){ b=t; continue; } double n=0; if(!SW288ExactNumber(t,&n)) continue; if(!a.length&&n>=18&&n<=99) a=t; else if(!h.length&&n>=120&&n<=220) h=t; else if(!w.length&&n>=30&&n<=200) w=t; }
            if(!age.length) age=a; if(!height.length) height=h; if(!weight.length) weight=w; if(!body.length) body=b;
        } else {
            for(UILabel *lb in hostLabs){ NSString *t=[lb.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]; if([bodySet containsObject:t]&&!body.length){ body=t; break; } }
        }
        NSMutableArray *parts=[NSMutableArray array];
        if(age.length) [parts addObject:[age hasSuffix:@"岁"]?age:[age stringByAppendingString:@"岁"]];
        if(height.length) [parts addObject:[height hasSuffix:@"cm"]?height:[height stringByAppendingString:@"cm"]];
        if(weight.length) [parts addObject:[weight hasSuffix:@"kg"]?weight:[weight stringByAppendingString:@"kg"]];
        if(body.length) [parts addObject:body];
        if(attr.length&&![parts containsObject:attr]) [parts addObject:attr];
        int removedCaps=SW292RemoveHomeCapsules(hdr);
        if(removedCaps>0) SWLog284([NSString stringWithFormat:@"home-capsule-clean removed=%d",removedCaps]);
        if(!parts.count){ SW292RestoreHomeKids(hdr); return; }
        NSString *txt=[parts componentsJoinedByString:@" · "];
        UILabel *lab=nil; UIView *cap=SW289MakeCapsule(txt,&lab); cap.tag=13003;
        [hdr addSubview:cap]; [hdr bringSubviewToFront:cap];
        objc_setAssociatedObject(hdr,(__bridge const void*)@"swHomeRole255",lab,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        hdr.clipsToBounds=NO;
        CGRect nr=CGRectZero; UILabel *nick=nil;
        @try{ id v=[hdr valueForKey:@"nickLabel"]; if([v isKindOfClass:[UILabel class]]) nick=(UILabel*)v; }@catch(NSException *e){}
        if(nick&&nick.text.length) nr=[nick convertRect:nick.bounds toView:hdr];
        CGRect cr=[hostTag convertRect:hostTag.bounds toView:hdr];
        NSString *anchorText=@"host-container";
        if(hostTag){
            UILabel *anchorLb=SW295FindHomeAnchorLabel(hostLabs);
            if(anchorLb){ CGRect lr=[anchorLb convertRect:anchorLb.bounds toView:hdr]; if(lr.size.width>2&&lr.size.height>0.5){ cr=lr; anchorText=anchorLb.text; } }
        }
        CGFloat x=(hostTag&&cr.size.width>20)?cr.origin.x:(CGRectGetMaxX(nr)+6);
        CGFloat y=(hostTag&&cr.size.height>8)?cr.origin.y:(nr.origin.y+(nr.size.height-18)/2.0);
        if(y<0) y=0;
        if(x<0) x=0;
        if(x+cap.bounds.size.width>((UIView*)hdr).bounds.size.width) x=MAX(0,((UIView*)hdr).bounds.size.width-cap.bounds.size.width-4);
        cap.frame=CGRectMake(x,y,cap.bounds.size.width,18);
        if(hostTag){
            SW292RestoreHomeKids(hdr);
            NSMutableArray *kids=[NSMutableArray array];
            for(UIView *c in [hostTag.subviews copy]){ if(c.tag==13003) continue; c.hidden=YES; [kids addObject:c]; }
            objc_setAssociatedObject(hdr,(__bridge const void*)@"swHomeHiddenKids",kids,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(hdr,(__bridge const void*)@"swHomeHiddenHost",hostTag,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        SWLog284([NSString stringWithFormat:@"home-capsule '%@' x=%.0f y=%.0f w=%.0f h=18 host=%@ anchor=%@ hostFrame=%@ removed=%d",txt,x,y,cap.bounds.size.width,hostTag?NSStringFromClass([hostTag class]):@"nick",anchorText,NSStringFromCGRect(cr),removedCaps]);
    }@catch(NSException *e){ SWLog284([NSString stringWithFormat:@"home-capsule exc %@",e.name]); }
    @finally { gHomeRoleBusy294=NO; }
}
static IMP gOrigAllowRole=NULL;
static long sw_allowRole(id self,SEL _cmd){
    long v = gOrigAllowRole? ((long(*)(id,SEL))gOrigAllowRole)(self,_cmd) : -1;
    static int n=0; if(n++<6) SWLog([NSString stringWithFormat:@"v257 allow_view_role=%ld",v]);
    return v;
}
static void sw_homeUpdate(id self,SEL _cmd,id userInfo,BOOL cache){
    if(gOrigHomeUpdate) ((void(*)(id,SEL,id,BOOL))gOrigHomeUpdate)(self,_cmd,userInfo,cache);
    { static int hu0=0; if(hu0++<10) SWLog([NSString stringWithFormat:@"v261 home update hit cls=%@ userInfo=%@",NSStringFromClass([self class]),userInfo?NSStringFromClass([userInfo class]):@"nil"]); }
    @try{ NSString *at=nil;
        if(userInfo){
            at=SWAttrOf(userInfo);
            if(!at.length){ // 主页模型常把角色放在嵌套 extra/userInfo 里
                for(NSString *kp in @[@"extra",@"_extra",@"userInfo",@"_userInfo",@"baseInfo",@"_baseInfo"]){
                    @try{ id sub=[userInfo valueForKey:kp]; if(sub&&sub!=[NSNull null]){ NSString *t=SWAttrOf(sub); if(t.length){ at=t; break; } } }@catch(NSException *e){}
                }
            }
        }
        long long hu=userInfo?SWUid(userInfo):0;
        if(!at.length && hu>0 && gRoleByUid259) at=gRoleByUid259[[NSString stringWithFormat:@"%lld",hu]];
        static int hn=0; if(hn++<8) SWLog([NSString stringWithFormat:@"v259 home attr=%@ uid=%lld cls=%@",at.length?at:@"(nil)",hu,userInfo?NSStringFromClass([userInfo class]):@"nil"]);
        if(at.length) objc_setAssociatedObject(self,(__bridge const void*)@"swHomeAttr255",at,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if(userInfo) objc_setAssociatedObject(self,(__bridge const void*)@"swHomeUser255",userInfo,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }@catch(NSException *e){}
    gHomeHeader293=(UIView*)self;
    SWHomeRoleDraw((UIView*)self);
}
static void sw_homeLayout(id self,SEL _cmd){
    if(gOrigHomeLayout) ((void(*)(id,SEL))gOrigHomeLayout)(self,_cmd);
    { static int hl=0; if(hl++<10) SWLog([NSString stringWithFormat:@"v261 home layout hit cls=%@",NSStringFromClass([self class])]); }
    gHomeHeader293=(UIView*)self;
    SWHomeRoleDraw((UIView*)self); // 仅重定位, 不建视图(已存在才动)
}
static void (*gOrigCellLayout)(id,SEL)=NULL;
// ===== EXP266: 聊天页顶部「资料行」(1:1 原版 ProfileIntel：纯文本) =====
static IMP gOrigChatSetupTitle=NULL;
static void (*gOrigChatDidAppear)(id,SEL,BOOL)=NULL;
static void (*gOrigChatWillAppear)(id,SEL,BOOL)=NULL;
static void SWChatLineDraw(id vc){
    { static int e0=0; if(e0++<100) SWLog([NSString stringWithFormat:@"v275 chat enter cls=%@",vc?NSStringFromClass([vc class]):@"nil"]); }
    @try{
        if(!vc) return;
        long long uid=0;
        @try{ id cu=objc_getAssociatedObject(vc,(__bridge const void*)@"swChatUid274"); if(cu) uid=[cu longLongValue]; }@catch(NSException *e){}
        if(uid<=0){ @try{ uid=SWUid(vc); }@catch(NSException *e){} }
        if(uid<=0){ for(NSString *k in (@[@"chatUserUid",@"toUid",@"userId",@"uid",@"targetUid",@"requestToIgnoreUid",@"toUserId",@"peerUid",@"chatUid"])){ @try{ id v=[vc valueForKey:k]; if([v isKindOfClass:[NSString class]]||[v isKindOfClass:[NSNumber class]]){ long long t=[[v description] longLongValue]; if(t>0){ uid=t; break; } } }@catch(NSException *e){} } }
        { static int u0=0; if(u0++<30) SWLog([NSString stringWithFormat:@"v267 chat uid=%lld",uid]); }
        if(uid<=0){ static int d0=0; if(d0++<20){ NSDictionary *iv=SWIvars(vc); NSMutableString *dmp=[NSMutableString string];
            for(NSString *k in iv){ NSString *lk=[k lowercaseString];
                if([lk containsString:@"uid"]||[lk containsString:@"user"]||[lk containsString:@"chat"]||[lk containsString:@"session"]||[lk containsString:@"model"]){
                    id v=iv[k]; if([v isKindOfClass:[NSNumber class]]||[v isKindOfClass:[NSString class]]) [dmp appendFormat:@" %@=%@",k,v];
                    else [dmp appendFormat:@" %@=%s",k,object_getClassName(v)]; } }
            SWLog([NSString stringWithFormat:@"v269 chat ivars%@",dmp]); } }
        NSString *attr=(uid>0&&gRoleByUid259)?gRoleByUid259[[NSString stringWithFormat:@"%lld",uid]]:nil;
        { static int st0=0; if(st0++<20) SWLog([NSString stringWithFormat:@"v271 chat state uid=%lld attr=%@ hasinfo=%d",uid,attr?attr:@"nil",(int)((uid>0&&gInfoByUid266)?1:0)]); }
        if(uid<=0){ static int d2=0; if(d2++<8){ NSDictionary *iv=SWIvars(vc); NSMutableString *dmp=[NSMutableString string];
            for(NSString *k in iv){ NSString *lk=[k lowercaseString];
                if([lk containsString:@"uid"]||[lk containsString:@"user"]||[lk containsString:@"chat"]||[lk containsString:@"session"]||[lk containsString:@"model"]){
                    id v=iv[k]; if([v isKindOfClass:[NSNumber class]]||[v isKindOfClass:[NSString class]]) [dmp appendFormat:@" %@=%@",k,v]; else [dmp appendFormat:@" %@=%s",k,object_getClassName(v)]; } }
            SWLog([NSString stringWithFormat:@"v272 chat ivars%@",dmp]); } }
        NSDictionary *info=(uid>0&&gInfoByUid266)?gInfoByUid266[[NSString stringWithFormat:@"%lld",uid]]:nil;
        if(!attr.length && !info){ static int s0=0; if(s0++<5) SWLog(@"v266 chatline skip uid=0/nodata"); return; }
        UILabel *titleLab=nil;
        @try{ id t=[vc valueForKey:@"titleLab"]; if([t isKindOfClass:[UILabel class]]) titleLab=(UILabel*)t; }@catch(NSException *e){}
        UIView *root=nil;
        if(titleLab) root=titleLab.superview; if(!root) root=((UIViewController*)vc).view;
        if(!root) return;
        NSMutableString *txt=[NSMutableString string];
        if(attr.length) [txt appendString:attr];
        if(info[@"age"]) [txt appendFormat:@"%@%@岁",(txt.length?@" · ":@""),info[@"age"]];
        if(info[@"height"]||info[@"weight"]){ [txt appendString:txt.length?@" / ":@""]; if(info[@"height"]) [txt appendFormat:@"%@cm",info[@"height"]]; if(info[@"weight"]) [txt appendFormat:@"%@%@kg",(info[@"height"]?@" ":@""),info[@"weight"]]; }
        NSDateFormatter *df=[NSDateFormatter new]; df.dateFormat=@"yyyy-MM-dd HH:mm";
        [txt appendFormat:@" / %@",[df stringFromDate:[NSDate date]]];
        UILabel *lab=(UILabel*)objc_getAssociatedObject(vc,(__bridge const void*)@"chatLine266");
        if(!lab){ lab=[UILabel new]; lab.userInteractionEnabled=NO; lab.numberOfLines=1; lab.backgroundColor=[UIColor clearColor];
            lab.textColor=[UIColor secondaryLabelColor]; lab.font=[UIFont systemFontOfSize:10];
            [root addSubview:lab]; objc_setAssociatedObject(vc,(__bridge const void*)@"chatLine266",lab,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
        lab.text=txt;
        CGRect tr=titleLab?[titleLab convertRect:titleLab.bounds toView:root]:CGRectMake(12,44,200,20);
        CGFloat w=[txt sizeWithAttributes:@{NSFontAttributeName:lab.font}].width+2;
        lab.frame=CGRectMake(tr.origin.x, CGRectGetMaxY(tr)+2, w, 14);
        static int s1=0; if(s1++<8) SWLog([NSString stringWithFormat:@"v266 chatline '%@' x=%.0f y=%.0f",txt,lab.frame.origin.x,lab.frame.origin.y]);
    }@catch(NSException *e){ SWLog([NSString stringWithFormat:@"v267 chat exc %@",e.reason]); }
}
static IMP gOrigChatInit=NULL;
static void sw_chatInit(id self,SEL _cmd,id nick,id uid,id head,int vb,BOOL b1,BOOL b2,id model){
    if(gOrigChatInit) ((void(*)(id,SEL,id,id,id,int,BOOL,BOOL,id))gOrigChatInit)(self,_cmd,nick,uid,head,vb,b1,b2,model);
    @try{ long long u=[[uid description] longLongValue]; if(u>0){ objc_setAssociatedObject(self,(__bridge const void*)@"swChatUid274",@(u),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        static int i0=0; if(i0++<50) SWLog([NSString stringWithFormat:@"v275 chat init uid=%lld nick=%@",u,nick]); } }@catch(NSException *e){}
}
static void sw_chatWillAppear(id self,SEL _cmd,BOOL anim){
    if(gOrigChatWillAppear) gOrigChatWillAppear(self,_cmd,anim);
    SWChatLineDraw(self);
}
static void sw_chatSetupTitle(id self,SEL _cmd){
    if(gOrigChatSetupTitle) ((void(*)(id,SEL))gOrigChatSetupTitle)(self,_cmd);
    SWChatLineDraw(self);
}
static void sw_chatDidAppear(id self,SEL _cmd,BOOL anim){
    if(gOrigChatDidAppear) gOrigChatDidAppear(self,_cmd,anim);
    SWChatLineDraw(self);
}
static IMP gOrigCellWindow=NULL;
static void sw_cellWindow(id self,SEL _cmd){
    if(gOrigCellWindow) ((void(*)(id,SEL))gOrigCellWindow)(self,_cmd);
    // EXP282: 创建只在 decorate 一处; 这里不再扫描/建视图(此前两处并存导致叠加/错位/时有时无)
}
static void sw_cellLayout(id self,SEL _cmd){
    static int n=0; if(n++<5) SWLog(@"entry BDNearbyListTableViewCell.layoutSubviews");
    if(gOrigCellLayout) gOrigCellLayout(self,_cmd);
    @try{
        UIView *cell=(UIView*)self;
        UIView *content=[cell respondsToSelector:@selector(contentView)]?[(UITableViewCell*)cell contentView]:cell;
        SWHideEmojiPills(cell,content); // EXP133 host layout may revive pill
        // EXP278: layout 只做轻量重定位(不 DFS, 不建视图)
        NSString *attr278=objc_getAssociatedObject(cell,@"swAttr253");
        UILabel *role278=(UILabel*)objc_getAssociatedObject(cell,@"roleLab");
        UIView *anc278=objc_getAssociatedObject(cell,@"swAnchorView253");
        UIView *roleHost=objc_getAssociatedObject(cell,@"swRoleHost284");
        UIView *roleSeg=objc_getAssociatedObject(cell,@"roleSeg285");
        UIView *ancSeg=objc_getAssociatedObject(cell,@"swAnchorSeg285");
        if(roleSeg&&ancSeg&&roleSeg.superview){
          UIView *host=roleSeg.superview;
          UIView *arView=([NSStringFromClass([ancSeg class]) containsString:@"PublicUserInfo"]&&anc278)?anc278:ancSeg;
          CGRect ar=[arView convertRect:arView.bounds toView:host];
          CGRect sf=roleSeg.frame;
          sf.origin.x=CGRectGetMaxX(ar)-5.0;
          sf.origin.y=ar.origin.y+(ar.size.height-15)/2.0;
          roleSeg.frame=sf; roleSeg.hidden=NO;
        } else if(role278){
          if(attr278.length && anc278 && BHSwitchEnabled(BHKeyShowAttr)){
            UIView *host=roleHost&&role278.superview==roleHost?roleHost:content;
            CGRect ar=[anc278 convertRect:anc278.bounds toView:host];
            CGFloat tw=[attr278 sizeWithAttributes:@{NSFontAttributeName:role278.font}].width;
            role278.frame=CGRectMake(CGRectGetMaxX(ar)+6, ar.origin.y+(ar.size.height-16)/2.0, tw+2, 16);
            role278.hidden=NO; role278.userInteractionEnabled=NO; [host bringSubviewToFront:role278];
          } else { role278.hidden=YES; }
        }
        /* EXP238: attr 统一在 decorate 构建+缓存, layout 不再做 DFS */
        SW284LayoutStrip(cell); // EXP284 native strip follows host content bottom every layout (no addSubview here)
    }@catch(NSException *e){}
}
static void (*gOrigInfoSetUser284)(id,SEL,id)=NULL;
static void sw_infoSetUser284(id self,SEL _cmd,id user){
    if(gOrigInfoSetUser284) gOrigInfoSetUser284(self,_cmd,user);
    __weak UIView *wv=(UIView*)self;
    dispatch_async(dispatch_get_main_queue(),^{ if(wv){ if(SW284GlassOn()) SW284SkinInfo(wv); else SW284UnskinInfo(wv); } });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.06*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ if(wv){ if(SW284GlassOn()) SW284SkinInfo(wv); else SW284UnskinInfo(wv); } });
}
static BOOL SWHookOwn(Class cls,NSString *selName,IMP repl,IMP *orig,NSString *label){
    // only hook if the class itself implements it; replacing an inherited
    // IMP would hit every UITableViewCell in the host.
    Method m=class_getInstanceMethod(cls,NSSelectorFromString(selName));
    Method sup=class_getInstanceMethod(class_getSuperclass(cls),NSSelectorFromString(selName));
    if(!m||m==sup){ SWLog([NSString stringWithFormat:@"hook %@ skipped not-own-method",label]); return NO; }
    return SWHook(cls,selName,repl,orig,label);
}
// EXP142 dad: remove follow card (BDFollowSomeoneSecretlyVC 普通/悄悄关注)
// at source: never present it. Chat security view untouched.
static void (*gOrigPresent)(id,SEL,id,BOOL,id)=NULL;
static void sw_present(id self,SEL _cmd,id vc,BOOL animated,id completion){
    SWLog([NSString stringWithFormat:@"entry present cls=%@",NSStringFromClass([vc class])]);
    if([NSStringFromClass([vc class]) isEqualToString:@"BDFollowSomeoneSecretlyVC"]){
        SWLog(@"follow card blocked present");
        if(completion) ((void(^)(void))completion)();
        return;
    }
    if(gOrigPresent) gOrigPresent(self,_cmd,vc,animated,completion);
}
NSString *BHRemoteTreeJSON(void){
    __block NSString *out=@"{}";
    void (^work)(void)=^{
        UIWindow *w=SWWindow();
        UIView *root=(gNearbyVC&&gNearbyVC.view)?gNearbyVC.view:w;
        if(!root) return;
        NSMutableArray *cells=[NSMutableArray array];
        NSMutableArray *stack=[NSMutableArray arrayWithObject:root];
        while(stack.count){
            UIView *v=stack.lastObject; [stack removeLastObject];
            if([v isKindOfClass:[UITableView class]]){
                UITableView *tv=(UITableView*)v;
                for(NSIndexPath *ip in [tv indexPathsForVisibleRows]){
                    UITableViewCell *cell=[tv cellForRowAtIndexPath:ip];
                    if(!cell) continue;
                    UIView *content=[cell respondsToSelector:@selector(contentView)]?[(UITableViewCell*)cell contentView]:cell;
                    CGRect rf=[cell convertRect:cell.bounds toView:root];
                    NSMutableDictionary *d=[NSMutableDictionary dictionary];
                    d[@"row"]=@(ip.row); d[@"section"]=@(ip.section);
                    d[@"frame"]=NSStringFromCGRect(rf);
                    d[@"cell_height"]=@(cell.bounds.size.height);
                    d[@"content_height"]=@(content.bounds.size.height);
                    d[@"content_bottom"]=@(SW284ContentBottom(cell,content));
                    NSNumber *uid=objc_getAssociatedObject(cell,@"swUid163");
                    if(uid) d[@"uid_hash"]=SW283Hash([uid longLongValue]);
                    NSMutableArray *labels=[NSMutableArray array];
                    NSMutableArray *ls=[NSMutableArray arrayWithArray:[content.subviews copy]];
                    while(ls.count){
                        UIView *sv=ls.lastObject; [ls removeLastObject];
                        if([sv isKindOfClass:[UILabel class]]){
                            UILabel *lb=(UILabel*)sv;
                            if(lb.text.length){
                                CGRect lr=[lb convertRect:lb.bounds toView:content];
                                [labels addObject:@{@"text":lb.text?:@"",@"frame":NSStringFromCGRect(lr),@"tag":@(lb.tag),@"hidden":@(lb.hidden)}];
                            }
                        }
                        [ls addObjectsFromArray:[sv.subviews copy]];
                    }
                    d[@"labels"]=labels;
                    UIView *strip=[content viewWithTag:12701];
                    if(strip) d[@"strip"]=@{@"frame":NSStringFromCGRect([strip convertRect:strip.bounds toView:content]),@"hidden":@(strip.hidden)};
                    UIView *cap=[content viewWithTag:88030];
                    if(cap) d[@"capsule"]=@{@"frame":NSStringFromCGRect([cap convertRect:cap.bounds toView:content]),@"hidden":@(cap.hidden)};
                    [cells addObject:d];
                }
            }
            [stack addObjectsFromArray:[v.subviews copy]];
        }
        NSMutableArray *homeCaps=[NSMutableArray array];
        NSMutableArray *homeHosts=[NSMutableArray array];
        UIView *hh=gHomeHeader293;
        if(hh){
            NSMutableArray *q=[NSMutableArray arrayWithArray:[hh.subviews copy]];
            while(q.count){ UIView *v=q.lastObject; [q removeLastObject]; NSString *cn=NSStringFromClass([v class]);
                if(v.tag==13003){ UILabel *cl=nil; for(UIView *z in v.subviews){ if([z isKindOfClass:[UILabel class]]){ cl=(UILabel*)z; break; } } [homeCaps addObject:@{@"frame":NSStringFromCGRect([v convertRect:v.bounds toView:hh]),@"text":cl.text?:@""}]; }
                if([cn containsString:@"BDPersonInfoTag"]&&v.bounds.size.height>0.5){ NSMutableArray *cs=[NSMutableArray array]; for(NSLayoutConstraint *c in v.constraints){ [cs addObject:[NSString stringWithFormat:@"%@ %@ %@ %.1f",c.firstItem?NSStringFromClass([c.firstItem class]):@"nil",c.firstAttribute==1?@"left":c.firstAttribute==2?@"right":c.firstAttribute==3?@"top":c.firstAttribute==4?@"bottom":c.firstAttribute==5?@"width":c.firstAttribute==6?@"height":@"attr",c.secondItem?NSStringFromClass([c.secondItem class]):@"nil",c.constant]]; } [homeHosts addObject:@{@"class":cn,@"frame":NSStringFromCGRect([v convertRect:v.bounds toView:hh]),@"window":NSStringFromCGRect([v convertRect:v.bounds toView:w]),@"hidden":@(v.hidden),@"alpha":@(v.alpha),@"constraints":cs}]; }
                [q addObjectsFromArray:[v.subviews copy]];
            }
        }
        NSDictionary *rootD=@{@"ok":@1,@"tag":@"076ALBUMCITY296",@"screen":NSStringFromCGRect(w?w.bounds:CGRectZero),@"cells":cells,@"home_capsules":homeCaps,@"home_hosts":homeHosts,@"home_header":hh?NSStringFromCGRect([hh convertRect:hh.bounds toView:w]):@""};
        NSData *jd=[NSJSONSerialization dataWithJSONObject:rootD options:0 error:nil];
        if(jd) out=[[NSString alloc] initWithData:jd encoding:NSUTF8StringEncoding]?:@"{}";
    };
    if([NSThread isMainThread]) work(); else dispatch_sync(dispatch_get_main_queue(),work);
    return out;
}

void BHSpyWatchInstall(void){
    static BOOL done=NO; if(done) return; done=YES;
    SWLog(@"entry BHSpyWatchInstall");
    SWPicsV2Load(); // EXP181
    SWLog([NSString stringWithFormat:@"switch state attr=%d album=%d spy=%d stalk=%d",
        BHSwitchEnabled(BHKeyShowAttr),BHSwitchEnabled(BHKeyNearbyAlbum),
        BHSwitchEnabled(BHKeySpyDetect),BHSwitchEnabled(BHKeyStalk)]);
    SWHook([UIViewController class],@"presentViewController:animated:completion:",(IMP)sw_present,(IMP*)&gOrigPresent,@"vc.present");
    SWHook(objc_getClass("BDNearbyListTableViewCell"),@"setUser:",(IMP)sw_setUser,(IMP*)&gOrigSetUser,@"nearbyCell.setUser:");
    SWHook(objc_getClass("BDNearbyListPublicUserInfoView"),@"setUser:",(IMP)sw_infoSetUser284,(IMP*)&gOrigInfoSetUser284,@"infoView.setUser284");
    SWHookOwn(objc_getClass("BDNearbyListTableViewCell"),@"prepareForReuse",(IMP)sw_prepareReuse,(IMP*)&gOrigPrepareReuse,@"nearbyCell.prepareForReuse");
    SWHookOwn(objc_getClass("BDNearbyListTableViewCell"),@"layoutSubviews",(IMP)sw_cellLayout,(IMP*)&gOrigCellLayout,@"nearbyCell.layoutSubviews");
    SWHook(objc_getClass("BDNearbyListTableViewCell"),@"didMoveToWindow",(IMP)sw_cellWindow,(IMP*)&gOrigCellWindow,@"nearbyCell.didMoveToWindow");
    SWHook(objc_getClass("BDHomePageHeaderView"),@"updateWithUserInfo:isCacheData:",(IMP)sw_homeUpdate,(IMP*)&gOrigHomeUpdate,@"homeHeader.updateUserInfo");
    SWHook(objc_getClass("BDHomePageHeaderView"),@"layoutSubviews",(IMP)sw_homeLayout,(IMP*)&gOrigHomeLayout,@"homeHeader.layout");
    SWHook(objc_getClass("UserSetting"),@"is_allow_view_role",(IMP)sw_allowRole,(IMP*)&gOrigAllowRole,@"userSetting.allowViewRole");
    SWHook(objc_getClass("PrivateChatViewController"),@"setupTitleView",(IMP)sw_chatSetupTitle,(IMP*)&gOrigChatSetupTitle,@"chat.setupTitleView");
    SWHook(objc_getClass("PrivateChatViewController"),@"viewDidAppear:",(IMP)sw_chatDidAppear,(IMP*)&gOrigChatDidAppear,@"chat.viewDidAppear");
    SWHook(objc_getClass("PrivateChatViewController"),@"viewWillAppear:",(IMP)sw_chatWillAppear,(IMP*)&gOrigChatWillAppear,@"chat.viewWillAppear");
    SWHook(objc_getClass("PrivateChatViewController"),@"initWithChatUserNickName:chatUserUid:chatUserHeadImageUrl:vbadge:isFromMessageView:isPeep:searchMsgModel:",(IMP)sw_chatInit,(IMP*)&gOrigChatInit,@"chat.initWithUid");
    SWHook(objc_getClass("RecentlyVisitorViewController"),@"viewWillAppear:",(IMP)sw_visitorWillAppear,
           (IMP*)&gOrigVisitorWillAppear,@"visitor.viewWillAppear:");
    SWHook(objc_getClass("BDHomePageHeaderView"),@"layoutSubviews",(IMP)sw_headerLayout,
           (IMP*)&gOrigHeaderLayout,@"homeHeader.layoutSubviews");
    // EXP129 entry resident on nearby willAppear/layout, not scroll/timer only
    SWHook(objc_getClass("BDNearbyBViewController"),@"viewWillAppear:",(IMP)sw_nearbyWillAppear,
           (IMP*)&gOrigNearbyWillAppear,@"nearby.viewWillAppear:");
    SWHook(objc_getClass("BDNearbyBViewController"),@"viewDidLayoutSubviews",(IMP)sw_nearbyLayout,
           (IMP*)&gOrigNearbyLayout,@"nearby.viewDidLayoutSubviews");
    SWHook(objc_getClass("BDNearbyBViewController"),@"viewWillDisappear:",(IMP)sw_nearbyWillDisappear,
           (IMP*)&gOrigNearbyWillDisappear,@"nearby.viewWillDisappear:");
    [NSTimer scheduledTimerWithTimeInterval:.6 repeats:YES block:^(NSTimer *t){
        @try{ SWEnsureEntry(); SWChatCardTick(); SWSwitchWatch(); SWWatchTick(); SWFetchVisitorsBG(); }@catch(NSException *e){}
    }];
}

// EXP161 additions only (baseline EXP160 albumcity160 untouched):
// log BHOverlay-64189b12: album fetch ok BDOpenedPrivacyAlbum urls=0,
// AlbumSniff 0 hits, chat VC probe only no card, dynamic pill still shown.
// Fixes: (1) album model full object-ivar URL extraction + JSON-layer
// sniff (host does not use NSURLSession completion for these responses);
// (2) chat card resolve peer uid from VC + fetch profile (title-name
// match alone failed); (3) dynamic-count pill hidden at source in
// setUser (dad explicit removal). Screenshot line untouched.
static NSString * const SWTag161 = @"076ALBUMCITY161";
static NSMutableSet *g167Seen=nil; static int g167Nodes=0; // EXP167 extraction guard state (main-serialized below)
static void SWExtract161Inner(id o,NSMutableArray *out,int depth){
    if(!o||depth>6||out.count>=12) return; // EXP166 opened-album nesting depth (log: _dynamic->_feed_pics arr1, urls missed at cap4)
    // EXP167 crash fix: log930a3efe died seconds after fetch161 urls=4, no
    // record/dual/badge log. EXP166 depth4->6 made this walk ALL object
    // ivars of every nested model (delegate/parent back-refs = graph
    // explosion + KVC on unrelated ivars). Guard: visited set + node
    // budget + only album-shaped ivar names below.
    if(depth==0){ g167Seen=[NSMutableSet set]; g167Nodes=0; }
    if(++g167Nodes>400) return;
    if(![o isKindOfClass:[NSString class]]){
        NSValue *ptr=[NSValue valueWithPointer:(const void*)o];
        if([g167Seen containsObject:ptr]) return; [g167Seen addObject:ptr];
    }
    if([o isKindOfClass:[NSString class]]){ if(SWIsURLStr(o)) [out addObject:[o hasPrefix:@"//"]?[@"https:" stringByAppendingString:o]:o]; return; }
    if([o isKindOfClass:[NSArray class]]){ for(id e in (NSArray*)o) SWExtract161Inner(e,out,depth+1); return; }
    if([o isKindOfClass:[NSDictionary class]]){ for(id k in (NSDictionary*)o) SWExtract161Inner(o[k],out,depth+1); return; }
    if([o isKindOfClass:[NSNumber class]]||[o isKindOfClass:[NSDate class]]) return;
    SWDumpOnce(o,@"albumElem161");
    NSDictionary *iv=SWIvars(o);
    for(NSString *k in iv){
        NSString *lk=[k lowercaseString];
        if([lk containsString:@"avatar"]||[lk containsString:@"head"]) continue;
        // EXP167: only album-shaped ivars (keeps _dynamic->_feed_pics->url)
        if(!([lk containsString:@"pic"]||[lk containsString:@"photo"]||[lk containsString:@"album"]||
             [lk containsString:@"feed"]||[lk containsString:@"dynamic"]||[lk containsString:@"url"]||
             [lk containsString:@"thumb"]||[lk containsString:@"image"]||[lk containsString:@"cover"])) continue;
        SWExtract161Inner(iv[k],out,depth+1);
        if(out.count>=12) return;
    }
}
// EXP175: extraction state (g167Seen/g167Nodes) is shared; sw_json161
// sniff runs on network threads while fetch161 extraction runs on main.
// Concurrent NSMutableSet mutation = crash layer (log b8132bc8 ends at
// fetch161 AlbumPics record, no refresh/exception). Serialize whole walk.
static void SWExtract161(id o,NSMutableArray *out,int depth){
    static id lk175=nil; static dispatch_once_t o175;
    dispatch_once(&o175,^{ lk175=[NSObject new]; });
    // EXP178 entry guard: log 18:44:34 ends at albumElem161 BDOpenedPrivacyAlbum dump in this walk;
    // visited+node400+depth6 already inside, exception must never escape into host callback.
    @try{ @synchronized(lk175){ SWExtract161Inner(o,out,depth); } }
    @catch(NSException *e178){ static int n178=0; if(n178++<5) SWLog([NSString stringWithFormat:@"v178 extract161 guard %@ tag=076ALBUMCITY178",e178.name]); }
}
static void __attribute__((unused)) SWStore161(long long uid,id payload,NSString *src){
    NSMutableArray *urls=[NSMutableArray array];
    SWExtract161(payload,urls,0);
    if(urls.count) SWAlbumStore160(uid,urls,src);
}
// (1a) wrap host album fetch success with full extraction
static void (*gOrigFetch161)(id,SEL,int,id,id,id)=NULL;
static void sw_fetch161(id self,SEL _cmd,int page,id uidArg,id ok,id fail){
    long long uid=[uidArg respondsToSelector:@selector(longLongValue)]?[uidArg longLongValue]:0;
    void (^wrapped)(id)=^(id resp){
        if(!SW167DualOn()){ if(ok) ((void(^)(id))ok)(resp); return; } // EXP178 dual off: host privacy resp untouched, no extract/store (orig list photowall only)
        @try{
            NSMutableArray *urls=[NSMutableArray array];
            // EXP167: extraction guard state is shared; serialize on main
            if([NSThread isMainThread]) SWExtract161(resp,urls,0);
            else dispatch_sync(dispatch_get_main_queue(),^{ SWExtract161(resp,urls,0); });
            int httpN=0; for(NSString *u in urls) if([u hasPrefix:@"http"]) httpN++;
            SWLog([NSString stringWithFormat:@"v161 album fetch161 urls=%lu http=%d tag=%@",(unsigned long)urls.count,httpN,SWTag161]);
            if(urls.count&&uid) SWAlbumStore160(uid,urls,@"fetch161");
        }@catch(NSException *e){}
        if(ok) ((void(^)(id))ok)(resp);
    };
    gOrigFetch161(self,_cmd,page,uidArg,ok?wrapped:nil,fail);
}
// (1b) JSON-layer sniff: catches delegate-based networking too
static BOOL gSniffBusy161=NO;
static void SWSniffWalk161(id o,long long ctxUid,int depth){
    if(!o||depth>8) return;
    if([o isKindOfClass:[NSDictionary class]]){
        NSDictionary *d=o; long long uid=ctxUid;
        for(NSString *k in @[@"uid",@"id",@"user_id"])
            if([d[k] respondsToSelector:@selector(longLongValue)]&&[d[k] longLongValue]){ uid=[d[k] longLongValue]; break; }
        for(NSString *k in @[@"personal_card_album",@"pics",@"photowall",@"album",@"photos",@"super_call_album",@"listSuper_call_album"]){
            id v=d[k];
            if((([v isKindOfClass:[NSArray class]]&&[(NSArray*)v count])||[v isKindOfClass:[NSDictionary class]])&&uid){ 
                NSMutableArray *urls=[NSMutableArray array];
                SWExtract161(v,urls,0);
                if(urls.count){ SWLog([NSString stringWithFormat:@"v161 AlbumSniff161 hit key=%@ urls=%lu tag=%@",k,(unsigned long)urls.count,SWTag161]);
                    SWAlbumStore160(uid,urls,k); }
            }
        }
        for(id k in d) SWSniffWalk161(d[k],uid,depth+1);
    } else if([o isKindOfClass:[NSArray class]]){
        for(id e in (NSArray*)o) SWSniffWalk161(e,ctxUid,depth+1);
    }
}
static id (*gOrigJSON161)(id,SEL,id,NSUInteger,NSError**)=NULL;
static id sw_json161(id self,SEL _cmd,id data,NSUInteger opt,NSError **err){
    id r=gOrigJSON161(self,_cmd,data,opt,err);
    if(r&&!gSniffBusy161&&SW163FetchOn()&&BHSwitchEnabled(BHKeyNearbyAlbum)&&[data isKindOfClass:[NSData class]]&&[(NSData*)data length]<8000000){
        gSniffBusy161=YES;
        @try{
            NSData *d=data;
            for(NSString *kw in @[@"personal_card_album",@"\"pics\"",@"photowall",@"super_call_album",@"\"photos\"",@"\"album\""]) { // EXP164
                NSData *kd=[kw dataUsingEncoding:NSUTF8StringEncoding];
                if([d rangeOfData:kd options:0 range:NSMakeRange(0,d.length)].location!=NSNotFound){
                    SWSniffWalk161(r,0,0); break;
                }
            }
        }@catch(NSException *e){}
        gSniffBusy161=NO;
    }
    return r;
}
// (3) dynamic-count pill cut at source (dad explicit)
static void SWHideDynamicPill161(UIView *cell){
    UIView *content=[cell respondsToSelector:@selector(contentView)]?[(UITableViewCell*)cell contentView]:cell;
    NSMutableArray *all=[NSMutableArray array]; NSMutableArray *st=[NSMutableArray arrayWithObject:cell];
    while(st.count){ UIView *v=st.lastObject; [st removeLastObject]; [all addObject:v]; [st addObjectsFromArray:v.subviews]; }
    for(UIView *v in all){
        if(![v isKindOfClass:[UILabel class]]) continue;
        UILabel *l=(UILabel*)v; NSString *t=l.text?:@"";
        BOOL dyn=[t containsString:@"条动态"];
        if(!dyn&&t.length>=1&&t.length<=3){
            BOOL digits=YES;
            for(NSUInteger i=0;i<t.length;i++){ unichar c=[t characterAtIndex:i]; if(c<'0'||c>'9') digits=NO; }
            if(digits){
                // dynamic pill = small image + digit count in same pill root
                UIView *root=l.superview?:l;
                NSMutableArray *sub=[NSMutableArray arrayWithObject:root]; BOOL hasImg=NO;
                while(sub.count){ UIView *x=sub.lastObject; [sub removeLastObject];
                    if([x isKindOfClass:[UIImageView class]]&&((UIImageView*)x).image&&x.bounds.size.width<=36) hasImg=YES;
                    [sub addObjectsFromArray:x.subviews]; }
                dyn=hasImg;
            }
        }
        if(!dyn) continue;
        UIView *root=l.superview?:l;
        while(root.superview&&root.superview!=content&&root.superview!=cell
              &&root.superview.bounds.size.height<=30&&root.superview.bounds.size.width<=96)
            root=root.superview;
        if(root.bounds.size.width>96||root.bounds.size.height>32) continue;
        BOOL otherText=NO; NSMutableArray *sub2=[NSMutableArray arrayWithObject:root];
        while(sub2.count){ UIView *x=sub2.lastObject; [sub2 removeLastObject];
            if([x isKindOfClass:[UILabel class]]&&x!=l){ NSString *xt=((UILabel*)x).text?:@"";
                if(xt.length>3||[xt containsString:@"cm"]||[xt containsString:@"kg"]) otherText=YES; }
            [sub2 addObjectsFromArray:x.subviews]; }
        if(otherText) continue;
        if(root.tag==12901||root.tag==12701) continue;
        if(!root.hidden){ root.hidden=YES;
            static int n=0; if(n++<10) SWLog([NSString stringWithFormat:@"v161 dynamic pill hidden text=%@ tag=%@",t,SWTag161]); }
    }
}
static void (*gOrigSetUser161)(id,SEL,id)=NULL;
static void sw_setUser161(id self,SEL _cmd,id user){
    if(gOrigSetUser161) gOrigSetUser161(self,_cmd,user);
    @try{
        SWHideDynamicPill161((UIView*)self);
        __weak UIView *wc=(UIView*)self;
        dispatch_async(dispatch_get_main_queue(),^{ if(wc) SWHideDynamicPill161(wc); });
    }@catch(NSException *e){}
}
// (2) chat card: resolve peer uid, fetch profile if cache miss
static NSMutableSet *gChatFetched161=nil;
static UILabel *gChatCard161=nil;
static long long SWChatPeerUid161(UIViewController *vc){
    for(NSString *k in @[@"userId",@"uid",@"targetUid",@"peerId",@"chatUserId",@"toUid",@"otherUid",@"_userId",@"_uid"]){
        @try{ id v=[vc valueForKey:k];
            if([v respondsToSelector:@selector(longLongValue)]&&[v longLongValue]>1000) return [v longLongValue];
        }@catch(NSException *e){}
    }
    NSDictionary *iv=SWIvars(vc);
    for(NSString *k in iv){
        id v=iv[k]; NSString *lk=[k lowercaseString];
        if([v respondsToSelector:@selector(longLongValue)]&&([lk containsString:@"uid"]||[lk containsString:@"userid"])){
            long long u=[v longLongValue]; if(u>1000) return u;
        }
        if([lk containsString:@"user"]&&![v isKindOfClass:[NSString class]]&&![v isKindOfClass:[NSNumber class]]){
            long long u=SWUid(v); if(u>1000) return u;
        }
    }
    return 0;
}
static void SWChatTick161(void){
    if(!BHSwitchEnabled(BHKeyShowAttr)){ gChatCard161.hidden=YES; return; }
    UIViewController *top=SWTopVC();
    NSString *cls=NSStringFromClass([top class]);
    BOOL isChat=[cls containsString:@"Chat"]&&![cls containsString:@"List"]&&![cls containsString:@"SessionList"];
    UIWindow *kw=SWWindow();
    if(!kw||!isChat){ gChatCard161.hidden=YES; return; }
    long long uid=SWChatPeerUid161(top);
    NSDictionary *prof=uid?gProfile[@(uid)]:nil;
    NSString *title=top.navigationItem.title?:top.title;
    if(!prof&&title.length) for(NSNumber *k in gProfile)
        if([gProfile[k][@"name"] isEqualToString:title]){ prof=gProfile[k]; break; }
    static NSString *lastState=nil;
    NSString *state=[NSString stringWithFormat:@"%@|%lld|%d|%@",cls,uid,prof?1:0,title?:@""];
    if(![state isEqualToString:lastState]){ lastState=state;
        SWLog([NSString stringWithFormat:@"v161 chat card cls=%@ uidHash=%04llx prof=%d titleLen=%lu tag=%@",
            cls,(uid&0xffff),prof?1:0,(unsigned long)title.length,SWTag161]); }
    if(!prof&&uid){
        if(!gChatFetched161) gChatFetched161=[NSMutableSet set];
        if(![gChatFetched161 containsObject:@(uid)]){
            [gChatFetched161 addObject:@(uid)];
            SWFetchProfile([NSString stringWithFormat:@"%lld",uid],^(id obj){
                if(obj){ SWCacheProfile(obj);
                    if(!gProfile[@(uid)]){
                        NSMutableDictionary *p=[NSMutableDictionary dictionary];
                        p[@"name"]=SWNameOf(obj); NSString *av=SWAvatarOf(obj); if(av.length) p[@"avatar"]=av;
                        NSString *at=SWAttrOf(obj); if(at) p[@"attr"]=at;
                        NSString *age=SWStr(obj,@[@"age"]); if(age) p[@"age"]=age;
                        NSString *h=SWStr(obj,@[@"height"]); if(h) p[@"height"]=h;
                        NSString *w=SWStr(obj,@[@"weight"]); if(w) p[@"weight"]=w;
                        if(!gProfile) gProfile=[NSMutableDictionary dictionary];
                        gProfile[@(uid)]=p;
                    }
                    SWLog([NSString stringWithFormat:@"v161 chat profile fetched uidHash=%04llx tag=%@",(uid&0xffff),SWTag161]);
                    dispatch_async(dispatch_get_main_queue(),^{ @try{ SWChatTick161(); }@catch(NSException *e){} });
                }
            });
        }
        gChatCard161.hidden=YES; return;
    }
    if(!prof){ gChatCard161.hidden=YES; return; }
    gChatProf=prof;
    if(!gChatCard161){
        gChatCard161=[[UILabel alloc] init];
        gChatCard161.numberOfLines=3; gChatCard161.font=[UIFont systemFontOfSize:10 weight:UIFontWeightSemibold];
        gChatCard161.textColor=[UIColor systemPurpleColor]; gChatCard161.textAlignment=NSTextAlignmentLeft;
        gChatCard161.userInteractionEnabled=YES;
        [gChatCard161 addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[BHSpyPanel class] action:@selector(swChatTap:)]];
    }
    NSDateFormatter *df=[[NSDateFormatter alloc] init]; df.dateFormat=@"yyyy-MM-dd HH:mm";
    gChatCard161.text=[NSString stringWithFormat:@"%@ · %@岁\n%@cm · %@kg\n%@",
        prof[@"attr"]?:@"其他",prof[@"age"]?:@"-",prof[@"height"]?:@"-",prof[@"weight"]?:@"-",
        [df stringFromDate:[NSDate date]]];
    UINavigationBar *bar=top.navigationController.navigationBar;
    if(bar){
        if(gChatCard161.superview!=bar){ [gChatCard161 removeFromSuperview]; [bar addSubview:gChatCard161]; }
        CGFloat tw=[(title?:@"") sizeWithAttributes:@{NSFontAttributeName:[UIFont systemFontOfSize:17 weight:UIFontWeightSemibold]}].width;
        CGFloat x=MIN(bar.bounds.size.width/2+tw/2+8,bar.bounds.size.width-118);
        gChatCard161.frame=CGRectMake(MAX(96,x),1,112,42);
    }else{
        if(gChatCard161.superview!=kw){ [gChatCard161 removeFromSuperview]; [kw addSubview:gChatCard161]; }
        gChatCard161.frame=CGRectMake(kw.bounds.size.width/2+30,kw.safeAreaInsets.top,112,42);
    }
    gChatCard161.hidden=NO;
    [gChatCard161.superview bringSubviewToFront:gChatCard161];
}
static void (*gOrigChatAppear161)(id,SEL,BOOL)=NULL;
static void sw_chatAppear161(id self,SEL _cmd,BOOL animated){
    if(gOrigChatAppear161) gOrigChatAppear161(self,_cmd,animated);
    dispatch_async(dispatch_get_main_queue(),^{ @try{ SWChatTick161(); }@catch(NSException *e){} });
}
static void (*gOrigChatDisappear161)(id,SEL,BOOL)=NULL;
static void sw_chatDisappear161(id self,SEL _cmd,BOOL animated){
    gChatCard161.hidden=YES;
    if(gOrigChatDisappear161) gOrigChatDisappear161(self,_cmd,animated);
}
static void SW161HookSetUser(int attempt){
    // chain after baseline decorate hook (one method, ordered wrappers):
    // wait until BHSpyWatchInstall has set gOrigSetUser, else retry briefly
    if(!gOrigSetUser&&attempt<20){
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.25*NSEC_PER_SEC)),
            dispatch_get_main_queue(),^{ SW161HookSetUser(attempt+1); });
        return;
    }
    SWHook(objc_getClass("BDNearbyListTableViewCell"),@"setUser:",(IMP)sw_setUser161,(IMP*)&gOrigSetUser161,@"nearbyCell.setUser161");
}
__attribute__((constructor)) static void SW161Init(void){
    // sniff/fetch hooks synchronous: early nearby response must not slip past
    Class mgr=objc_getClass("BDHomeAlbumManager");
    if(mgr){ Method m=class_getClassMethod(mgr,NSSelectorFromString(@"fecthAllPhotosWithPage:userId:success:failure:"));
        if(m){ gOrigFetch161=(void(*)(id,SEL,int,id,id,id))method_setImplementation(m,(IMP)sw_fetch161);
            SWLog([NSString stringWithFormat:@"v161 hook albumFetch161 ok tag=%@",SWTag161]); } }
    Method jm=class_getClassMethod([NSJSONSerialization class],@selector(JSONObjectWithData:options:error:));
    if(jm){ gOrigJSON161=(id(*)(id,SEL,id,NSUInteger,NSError**))method_setImplementation(jm,(IMP)sw_json161);
        SWLog([NSString stringWithFormat:@"v161 hook jsonSniff161 ok tag=%@",SWTag161]); }
    dispatch_async(dispatch_get_main_queue(),^{
        SW161HookSetUser(0);
        // chat card event-driven (log cls=PrivateChatViewController):
        // class_addMethod override, inherited IMP kept, superclass untouched
        Class chat=objc_getClass("PrivateChatViewController");
        if(chat){
            SEL aSel=@selector(viewDidAppear:);
            Method am=class_getInstanceMethod(chat,aSel);
            if(am){ gOrigChatAppear161=(void(*)(id,SEL,BOOL))method_getImplementation(am);
                if(!class_addMethod(chat,aSel,(IMP)sw_chatAppear161,method_getTypeEncoding(am)))
                    method_setImplementation(am,(IMP)sw_chatAppear161); }
            SEL dSel=@selector(viewWillDisappear:);
            Method dm=class_getInstanceMethod(chat,dSel);
            if(dm){ gOrigChatDisappear161=(void(*)(id,SEL,BOOL))method_getImplementation(dm);
                if(!class_addMethod(chat,dSel,(IMP)sw_chatDisappear161,method_getTypeEncoding(dm)))
                    method_setImplementation(dm,(IMP)sw_chatDisappear161); }
            SWLog([NSString stringWithFormat:@"v161 hook chatAppear161 ok tag=%@",SWTag161]);
        }
        SWLog([NSString stringWithFormat:@"v161 install end tag=%@",SWTag161]);
    });
}

// EXP162 additions only (baseline EXP161 albumcity161; minimal guard edits
// above, no deletions): break album refresh self-excitation loop.
// Log BHOverlay-8142a3d4 11:03:56-11:04:00: refreshVisible=14/15 x6,
// setUser x86, fetch trigger x10, fetch161 x13, strip x9 in 4s -> crash.
// Loop was: fetch back -> photos updated -> refresh ALL visible rows ->
// setUser re-decorate -> no-photo rows re-trigger fetch -> refresh again.
// Orig hooo NearbyAlbum (5 lines): return-to-list reconfigures 9 visible
// rows; photos updated refreshes 0 visible rows (only matching uid row,
// none visible = 0); row-height table update row -> +64 ask table recalc.
// Fixes 1:1 orig: (1) photos updated refreshes matching uid row only,
// 1s tick full-refresh removed; (2) fetch trigger once per uid incl.
// empty negative cache, inflight-full queued+drained not retriggered;
// (3) decorate strip/chip idempotent, cell reuse no remove/re-add flicker.
// Screenshot line / chat card / dynamic pill untouched.
static NSString * const SWTag162 = @"076ALBUMCITY162";
static void SWAlbumEnqueue162(long long uid,int page){
    if(!uid) return;
    if(!gAlbumQueue162) gAlbumQueue162=[NSMutableArray array];
    if(!gAlbumQueueSet162) gAlbumQueueSet162=[NSMutableSet set];
    NSString *k=[NSString stringWithFormat:@"%lld:%d",uid,page];
    if([gAlbumQueueSet162 containsObject:k]) return;
    if(gAlbumQueue162.count>=128){ static int qn=0; if(qn++<3) SWLog(@"v164 album fetch queue cap 128 hit tag=076ALBUMCITY164"); return; }
    [gAlbumQueueSet162 addObject:k];
    [gAlbumQueue162 addObject:@[@(uid),@(page)]];
}
static BOOL g172Draining=NO;
static void SWAlbumDrain162(void){
    if(g172Draining) return; g172Draining=YES; int pops172=0; // EXP172 drain reentry/pop cap: fetch->enqueue->drain recursion + watchdog hang guard
    while(gAlbumQueue162.count&&gAlbumInflight<4 /*EXP177 inflight4*/&&SW164BudgetPeek()&&pops172++<64){ // EXP164 leave queued till window resets (1s tick drains)
        NSArray *it=gAlbumQueue162.firstObject;
        [gAlbumQueue162 removeObjectAtIndex:0];
        [gAlbumQueueSet162 removeObject:[NSString stringWithFormat:@"%lld:%d",[it[0] longLongValue],[it[1] intValue]]];
        SWFetchAlbumPage([it[0] longLongValue],[it[1] intValue]); // guards cache/pending/empty inside
    }
    g172Draining=NO;
    if(gAlbumQueue162.count&&gAlbumInflight<2 /*EXP176*/&&SW164BudgetPeek())
        dispatch_async(dispatch_get_main_queue(),^{ SWAlbumDrain162(); }); // EXP172 capped drain continues next runloop
}
static NSMutableSet *g167RefreshPending=nil;
static BOOL g175RefreshScheduled=NO;
static void SWRefreshUid162(long long uid){
    if(!uid||!BHSwitchEnabled(BHKeyNearbyAlbum)||!gNearbyVC) return;
    // EXP167 defer out of host layout/setUser reentry; EXP175 coalesce
    // ALL pending uids into ONE begin/endUpdates (per-uid refresh burst
    // at list load = repeated table height recalc crash suspect).
    if(!g167RefreshPending) g167RefreshPending=[NSMutableSet set];
    [g167RefreshPending addObject:@(uid)];
    if(g175RefreshScheduled) return; g175RefreshScheduled=YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.5*NSEC_PER_SEC)), // EXP176 merge window >=0.5s
        dispatch_get_main_queue(),^{ g175RefreshScheduled=NO; SWRefreshUid167Now(uid); });
}
static void SWRefreshUid167Now(long long uid){
    if(!BHSwitchEnabled(BHKeyNearbyAlbum)||!gNearbyVC) return;
    NSSet *batch=g167RefreshPending?[g167RefreshPending copy]:[NSSet set];
    [g167RefreshPending removeAllObjects];
    if(!batch.count&&uid) batch=[NSSet setWithObject:@(uid)];
    if(!batch.count) return;
    int refreshed=0;
    SWLog([NSString stringWithFormat:@"v176 refresh batch n=%lu tag=076ALBUMCITY176",(unsigned long)batch.count]);
    @try{
        NSMutableArray *stack=[NSMutableArray arrayWithObject:gNearbyVC.view];
        while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
            if([v isKindOfClass:[UITableView class]]){
                UITableView *tv=(UITableView*)v;
                NSMutableArray *match=[NSMutableArray array]; NSMutableArray *matchUid=[NSMutableArray array];
                for(NSIndexPath *ip in [tv indexPathsForVisibleRows]){
                    UITableViewCell *c163=[tv cellForRowAtIndexPath:ip];
                    NSNumber *ru=gRowUid160[@(ip.row)];
                    NSNumber *cu=c163?objc_getAssociatedObject(c163,@"swUid163"):nil;
                    NSNumber *hit=(ru&&[batch containsObject:ru])?ru:((cu&&[batch containsObject:cu])?cu:nil);
                    if(hit){ if(!gRowUid160) gRowUid160=[NSMutableDictionary dictionary];
                        gRowUid160[@(ip.row)]=hit; [match addObject:ip]; [matchUid addObject:hit]; } }
                // EXP176 validate before begin/endUpdates: table on-screen,
                // sections/rows still in range (stale batch after reload
                // = NSInternalInconsistency crash suspect); skip if stale.
                BOOL tvOK176=(tv.window!=nil&&tv.numberOfSections>0);
                if(tvOK176) for(NSIndexPath *vip in match){ if(vip.section>=tv.numberOfSections||vip.row>=[tv numberOfRowsInSection:vip.section]){ tvOK176=NO; break; } }
                if(match.count&&!tvOK176){ static int vn176=0; if(vn176++<5) SWLog(@"v176 refresh skip stale-table tag=076ALBUMCITY176"); match=[NSMutableArray array]; matchUid=[NSMutableArray array]; }
                if(match.count){ [UIView performWithoutAnimation:^{ [tv beginUpdates]; [tv endUpdates]; }];
                    for(NSUInteger i=0;i<match.count;i++){ UITableViewCell *mc=[tv cellForRowAtIndexPath:match[i]];
                        long long mu=[matchUid[i] longLongValue];
                        NSNumber *cu2=mc?objc_getAssociatedObject(mc,@"swUid163"):nil;
                        if(mc&&(!cu2||[cu2 longLongValue]==mu)) SW165Strip(mc,mu); }
                    refreshed+=(int)match.count; }
            }
            [stack addObjectsFromArray:v.subviews]; }
    }@catch(NSException *e){}
    SWLog179([NSString stringWithFormat:@"refreshVisible=%d batch=%lu",refreshed,(unsigned long)batch.count]);
}
__attribute__((constructor)) static void SW162Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWLog([NSString stringWithFormat:@"v162 album loop-fix on tag=%@",SWTag162]);
    });
}

// EXP163: log BHOverlay-60580c94 11:30:45-49 crash in seconds, no images.
// refreshVisible=0 x1 (162 full-refresh loop fixed), fetch161 x12 (9x urls=0,
// 1x urls=2 photos=2 stored but refresh matched 0 rows), setUser x40,
// heightForRow ok on BDNearbyMakeFriendsSubPageController, no strip/rowHeight
// log, last line album fetch. Suspects: (a) unbounded fetch queue over 114
// merged users draining 2-inflight continuously; (b) album cache mutated
// off-main from JSON-sniff/fetch161 callbacks racing decorate reads;
// (c) gRowUid160 never recorded (cell not in table at setUser) so stored
// photos refresh 0 rows and +64 never applies. Fixes: fetch budget 30/min
// + queue cap 16, store serialized to main, cell assoc uid + deferred row
// record + visible-cell fallback match. A/B switches (panel 相册 group,
// default ON): 取图 BHSwitch_163_album_fetch / 相册条 _strip / 行高 _height.
// Kill one at a time on device to isolate crash layer. No deletions.
static NSString * const SWTag163 = @"076ALBUMCITY163";
__attribute__((constructor)) static void SW163Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SW163LoadPersisted(); // EXP163 orig hush_album_pics_v2 format
        SWLog([NSString stringWithFormat:@"v163 album AB fetch=%d strip=%d height=%d tag=%@",
            SW163FetchOn(),SW163StripOn(),SW163HeightOn(),SWTag163]);
    });
}

// EXP163 orig persistence (dad-provided hush_album_pics_v2, desensitized
// census): exactly 300 entries uidStr->{u:[url x0..6],t:ts,f:ts}, 256/300
// u empty = persisted negative cache, 44 with pics. Badge file keys
// hush_album_locked_<uid>/hush_album_actual_<uid>/.hintAt (not touched).
// Ours was memory-only: every entry refetched everyone -> flood. Align:
// same file name/format in Documents, load at init, save on change
// (existing 1s tick), cap 300 newest by t, u capped 6.
static NSMutableDictionary *g163Meta=nil; // uidStr -> {t,f}
static BOOL g163Dirty=NO;
static void SW163MarkDirty(void){ g163Dirty=YES; }
static NSString *SW163Path(void){
    NSString *docs=[NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,NSUserDomainMask,YES) firstObject];
    return [docs stringByAppendingPathComponent:@"hush_album_pics_v2.json"];
}
static void SW163LoadPersisted(void){
    @try{
        NSData *d=[NSData dataWithContentsOfFile:SW163Path()];
        if(!d) { SWLog(@"v163 album persist none tag=076ALBUMCITY163"); return; }
        NSDictionary *root=[NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
        if(![root isKindOfClass:[NSDictionary class]]) return;
        if(!gAlbumCache) gAlbumCache=[NSMutableDictionary dictionary];
        if(!gAlbumEmpty) gAlbumEmpty=[NSMutableSet set];
        if(!g163Meta) g163Meta=[NSMutableDictionary dictionary];
        int withPics=0,empty=0;
        for(NSString *k in root){
            NSDictionary *e=root[k]; if(![e isKindOfClass:[NSDictionary class]]) continue;
            long long uid=[k longLongValue]; if(!uid) continue;
            NSMutableDictionary *m=[NSMutableDictionary dictionary];
            if(e[@"t"]) m[@"t"]=e[@"t"]; if(e[@"f"]) m[@"f"]=e[@"f"];
            g163Meta[k]=m;
            NSArray *u=e[@"u"];
            if([u isKindOfClass:[NSArray class]]&&u.count){ gAlbumCache[@(uid)]=u; if(!g283CacheSrc) g283CacheSrc=[NSMutableDictionary dictionary]; g283CacheSrc[@(uid)]=@"pics_v2"; withPics++; }
            else { NSTimeInterval f=[e[@"f"] doubleValue]; NSTimeInterval now=[[NSDate date] timeIntervalSince1970];
                if(f&&now-f>3600){ /* EXP164 stale negative expired, allow refetch */ }
                else { [gAlbumEmpty addObject:@(uid)]; SW164MarkTrueEmpty(uid); empty++; } }
        }
        SWLog([NSString stringWithFormat:@"v163 album persist loaded n=%lu pics=%d empty=%d tag=%@",
            (unsigned long)root.count,withPics,empty,SWTag163]);
    }@catch(NSException *e){}
}
static void SW163PersistIfChanged(void){
    static NSUInteger lastSig=0;
    NSUInteger sig=gAlbumCache.count*100000+gAlbumEmpty.count;
    if(!g163Dirty&&sig==lastSig) return;
    static NSTimeInterval lastSave173=0; NSTimeInterval now173=[[NSDate date] timeIntervalSince1970];
    if(now173-lastSave173<3) return; // EXP173 debounce full persist IO (crash/slow)
    lastSave173=now173;
    g163Dirty=NO; lastSig=sig;
    @try{
        if(!g163Meta) g163Meta=[NSMutableDictionary dictionary];
        NSTimeInterval now=[[NSDate date] timeIntervalSince1970];
        NSMutableDictionary *root=[NSMutableDictionary dictionary];
        for(NSNumber *uid in [gAlbumCache copy]){ // EXP170 crash5edd213a dict mutated while enumerated
            NSString *k=[uid stringValue];
            NSMutableDictionary *m=g163Meta[k]?:[NSMutableDictionary dictionary];
            if(!m[@"f"]) m[@"f"]=@(now); m[@"t"]=@(now); g163Meta[k]=m;
            NSArray *u=gAlbumCache[uid];
            root[k]=@{@"u":[u subarrayWithRange:NSMakeRange(0,MIN((NSUInteger)6,u.count))],
                      @"t":m[@"t"],@"f":m[@"f"]};
        }
        for(NSNumber *uid in [gAlbumEmpty copy]){ // EXP170
            if(g164TrueEmpty&&![g164TrueEmpty containsObject:uid]) continue; // EXP164 unparsed/fail not persisted
            NSString *k=[uid stringValue]; if(root[k]) continue;
            NSMutableDictionary *m=g163Meta[k]?:[NSMutableDictionary dictionary];
            if(!m[@"f"]) m[@"f"]=@(now); if(!m[@"t"]) m[@"t"]=@(now); g163Meta[k]=m;
            root[k]=@{@"u":@[],@"t":m[@"t"],@"f":m[@"f"]};
        }
        if(root.count>300){ // orig cap 300, keep newest t
            NSArray *keys=[root.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *a,NSString *b){
                return [root[b][@"t"] compare:root[a][@"t"]]; }];
            for(NSUInteger i=300;i<keys.count;i++) [root removeObjectForKey:keys[i]];
        }
        NSData *d=[NSJSONSerialization dataWithJSONObject:root options:0 error:nil];
        if(d&&[d writeToFile:SW163Path() atomically:YES])
            SWLog([NSString stringWithFormat:@"v163 album persist saved n=%lu tag=%@",(unsigned long)root.count,SWTag163]);
    }@catch(NSException *e){}
}

// EXP164: 163 device pics show no crash, but some profile-3-pics users
// missing in list + flash on appear. Log BHOverlay-67c65844: persist
// loaded empty=28, fetch161 urls=0 x24 vs urls>0 x2, AlbumSniff161 hit 0,
// budget cap x3. Causes: (1) budget/queue overflow dropped uid after
// Req162 marked -> never retrigger; (2) nonempty unparsed fetch
// (BDOpenedPrivacyAlbum) negative-cached+persisted as empty; (3) loaded
// negative never expired. Orig persist census: empty t==f (fetch time),
// pics {t,u} no f. Fixes above: defer queue, true-empty only persist,
// 1h negative expiry, sniff gate broaden, no-animation row update.
static NSString * const SWTag164 = @"076ALBUMCITY164";
__attribute__((constructor)) static void SW164Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWLog([NSString stringWithFormat:@"v164 album defer+negcache-expiry+noflash on tag=%@",SWTag164]);
    });
}


// EXP165: log BHOverlay-6d90e820 + FLEX frames. (1) strip frame
// (76,84,356,56) vs infoView (87,41.7,353,61) bottom=102.7: +64 row
// put strip over signature line. Fix +88, strip anchored y=108,
// strip only when cellH>=164. rowHeight +64 DID fire (rows 0/1/8).
// (2) only first user pics: fetch queue/drain/budget all worked
// (16 fetch161, inflight=2 sustained, no defer log) but 15/16
// urls=0: BDHomeAlbumManager privacy fetch is wrong source for
// public album. Orig hooo: silent fetch = ticktocks/users/N/photowall
// (11+6 hits), key feed_pics, dynamics discarded, empty = no public
// album. Fix: capture photowall base template from host requests
// (persisted), silent-fetch it with captured headers, cap u=6.
// (3) crash: last log line entry setUser right after AlbumPics
// record photos=7 -> refresh reloadRows reentered host setUser.
// Fix: height begin/endUpdates only + direct strip build, no
// reloadRows; store cap 6 (orig format). No deletions.
static NSString * const SWTag165 = @"076ALBUMCITY165";
static NSString *g165Base=nil;
static NSMutableSet *g166PwDone; // EXP170 fwd (defined EXP166 section below)
static void SW170RetriggerVisible(void); // EXP170
static void SW165CaptureBase(NSURL *url){
    if(!url) return;
    NSString *path=url.path?:@"";
    if(![path containsString:@"/ticktocks/users/"]||![path hasSuffix:@"/photowall"]){
        // EXP170 orig hooo template ticktocks/users/N/photowall?page=1&size=20:
        // derive base from ANY ticktocks request host, no profile visit needed
        if(!g165Base&&[path containsString:@"/ticktocks/"]&&url.host){
            g165Base=[NSString stringWithFormat:@"%@://%@/ticktocks/users/{uid}/photowall?page=1&size=20",url.scheme?:@"https",url.host];
            [[NSUserDefaults standardUserDefaults] setObject:g165Base forKey:@"BH165PhotowallBase"];
            SWLog(@"v170 photowall base derived tag=076ALBUMCITY170");
            dispatch_async(dispatch_get_main_queue(),^{ SW170RetriggerVisible(); });
        }
        return; }
    NSMutableArray *parts=[[path componentsSeparatedByString:@"/"] mutableCopy];
    for(NSUInteger i=0;i+1<parts.count;i++)
        if([parts[i] isEqualToString:@"users"]&&[parts[i+1] longLongValue]) parts[i+1]=@"{uid}";
    NSString *tmpl=[NSString stringWithFormat:@"%@://%@%@%@",url.scheme,url.host,[parts componentsJoinedByString:@"/"],url.query?[@"?" stringByAppendingString:url.query]:@"?page=1&size=20"]; // EXP170 orig query
    if([tmpl isEqualToString:g165Base]) return;
    BOOL first=!g165Base;
    g165Base=tmpl;
    [[NSUserDefaults standardUserDefaults] setObject:tmpl forKey:@"BH165PhotowallBase"];
    SWLog([NSString stringWithFormat:@"v165 photowall base captured tag=%@",SWTag165]);
    if(first){ // privacy-fetch empty marks are not public-album empty: allow photowall retry on next decorate
        dispatch_async(dispatch_get_main_queue(),^{
            for(NSNumber *u in [gAlbumEmpty copy]) if(!gAlbumCache[u]){ [gAlbumEmpty removeObject:u]; [gAlbumReq162 removeObject:u]; }
            if(g164TrueEmpty) [g164TrueEmpty removeAllObjects];
            SW170RetriggerVisible(); // EXP170 log5edd213a base captured but photowall fetch=0: pre-capture rows marked done, never retried
        });
    }
}
static NSURLSession *g185Session=nil;
static NSMutableDictionary *g181Hdrs=nil;
static NSMutableURLRequest *SW182BuildPhotowall(long long uid){
    if(!g165Base) return nil;
    NSString *t=g165Base;
    if([t rangeOfString:@"{uid}"].location==NSNotFound) return nil;
    NSString *u=[t stringByReplacingOccurrencesOfString:@"{uid}" withString:[NSString stringWithFormat:@"%lld",uid]];
    NSURL *url=[NSURL URLWithString:u]; if(!url) return nil;
    NSMutableURLRequest *r=[NSMutableURLRequest requestWithURL:url];
    if(g181Hdrs.count){
        for(NSString *k in g181Hdrs){
            if([k caseInsensitiveCompare:@"Host"]==NSOrderedSame||[k caseInsensitiveCompare:@"Content-Length"]==NSOrderedSame) continue;
            @try{ [r setValue:g181Hdrs[k] forHTTPHeaderField:k]; }@catch(NSException *e){}
        }
    }
    return r;
}
static BOOL SW165PhotowallFetch(long long uid){
    if(!SW163FetchOn()) return NO; // EXP183 主动取图 A/B 开关(BHSwitch_163_album_fetch)
    if(!g165Base) g165Base=[[NSUserDefaults standardUserDefaults] stringForKey:@"BH165PhotowallBase"];
    if(!g165Base) return NO; // not captured yet: fallback privacy fetch
    if(!gAlbumCache) gAlbumCache=[NSMutableDictionary dictionary];
    if(!gAlbumPending) gAlbumPending=[NSMutableSet set];
    if(!gAlbumEmpty) gAlbumEmpty=[NSMutableSet set];
    if([gAlbumPending containsObject:@(uid)]||[gAlbumEmpty containsObject:@(uid)]){
        static int sn171=0; if(sn171++<8){ SWLog([NSString stringWithFormat:
            @"v171 photowall skip uidHash=%04llx pending=%d empty=%d tag=076ALBUMCITY171",
            (uid&0xffff),[gAlbumPending containsObject:@(uid)],[gAlbumEmpty containsObject:@(uid)]]); }
        return [gAlbumPending containsObject:@(uid)] ? YES : NO; } // EXP283: negative cache = no request sent -> fall through, not dead-end
    if(!SW164BudgetPeek()||gAlbumInflight>=4 /*EXP177 inflight4*/){ SWAlbumEnqueue162(uid,1);
        static int qn171=0; if(qn171++<8){ SWLog([NSString stringWithFormat:
            @"v171 photowall queued uidHash=%04llx inflight=%ld tag=076ALBUMCITY171",(uid&0xffff),(long)gAlbumInflight]); } return YES; }
    if(!SW163FetchBudgetOK()){ SWAlbumEnqueue162(uid,1); return YES; }
    // EXP180: clone host-captured photowall template (method/headers/body)
    // swapping only uid. 179 evidence: derived base + globally-accumulated
    // headers (14/20/2 varying, incl. foreign Host/sign) -> 42/42 err http=0.
    NSMutableURLRequest *req=SW180CloneReq(uid);
    NSDictionary *hdrs=req.allHTTPHeaderFields?:@{}; // EXP180 template headers only
    if(!req){ static int off194=0; if(off194++<3) SWLog(@"v194 photowall-off (all -1005, use album-api) tag=076ALBUMCITY194"); [gAlbumReq162 removeObject:@(uid)]; return NO; } // EXP283: not sent -> don't block fallback
    if(0){ req=SW182BuildPhotowall(uid); // EXP182 disabled by EXP194
        if(req){ static int bn182=0; if(bn182++<8) SWLog([NSString stringWithFormat:@"v182 photowall active(no template) uidHash=%04llx hdrs=%lu tag=076ALBUMCITY182",(uid&0xffff),(unsigned long)(req.allHTTPHeaderFields.count)]); } }
    if(!req){ // no base/headers yet: wait, never guess/negative
        static int wn180=0; if(wn180++<8) SWLog180(@"photowall wait-template (no fetch, no negative)");
        [gAlbumReq162 removeObject:@(uid)]; return NO; }
    [gAlbumPending addObject:@(uid)]; gAlbumInflight++;
    SWLog([NSString stringWithFormat:@"v165 photowall fetch uidHash=%04llx inflight=%ld headers=%lu tag=%@",
        (uid&0xffff),(long)gAlbumInflight,(unsigned long)hdrs.count,SWTag165]);
    NSURLSession *sess185=g185Session?:[NSURLSession sharedSession];
    static int sn185=0; if(sn185++<6) SWLog([NSString stringWithFormat:@"v185 session-reuse=%d tag=076ALBUMCITY185",g185Session?1:0]);
    [[sess185 dataTaskWithRequest:req completionHandler:^(NSData *data,NSURLResponse *r,NSError *e){
        NSMutableArray *urls=[NSMutableArray array];
        @try{
            id json=data?[NSJSONSerialization JSONObjectWithData:data options:0 error:nil]:nil;
            if(json) SWExtract161(json,urls,0);
        }@catch(NSException *ex){}
        NSMutableArray *uniq=[NSMutableArray array];
        for(NSString *u in urls) if([u hasPrefix:@"http"]&&![uniq containsObject:u]) [uniq addObject:u];
        dispatch_async(dispatch_get_main_queue(),^{
            gAlbumInflight=MAX(0,gAlbumInflight-1); /*EXP172 clamp*/ [gAlbumPending removeObject:@(uid)];
            long http180=[(NSHTTPURLResponse*)r statusCode];
            SWLog180([NSString stringWithFormat:@"photowall done uidHash=%04llx urls=%lu http=%ld err=%d errDomain=%@ errCode=%ld queue=%lu inflight=%ld",
                (uid&0xffff),(unsigned long)uniq.count,http180,e?1:0,e.domain?:@"-",e?(long)e.code:0,
                (unsigned long)gAlbumQueue162.count,(long)gAlbumInflight]); // EXP180 err domain/code, no uid/url/values
            if(e||http180==0||http180>=400){ // EXP180 transport/HTTP error != empty: NO negative, retryable
                [gAlbumReq162 removeObject:@(uid)];
                if(g166PwDone) [g166PwDone removeObject:@(uid)]; // EXP180 Mark* never called on err, Decide cannot negative
                SW180ScheduleRetry(uid); SWAlbumDrain162(); return; }
            if(uniq.count) SWAlbumStore160(uid,uniq,@"photowall165");
            SW166MarkPw(uid,uniq.count==0); // EXP166 public empty alone is not negative
            SWAlbumDrain162();
            if(SW167DualOn()&&[(NSArray*)(gAlbumCache[@(uid)]?:@[]) count]<6) SWFetchAlbumPage(uid,1); // EXP166 chain privacy source (EXP178 dual-on only)
            else SW166MarkPv(uid,!SW167DualOn()&&uniq.count==0); // EXP178 dual off: photowall empty = no public album (orig); dual on strip-full NO
        });
    }] resume];
    return YES;
}
static void SW165Strip(UIView *cell,long long uid){
    @try{
        [cell layoutIfNeeded];
        if(cell.bounds.size.height<SW283_BASE_H+SW283_STRIP_H-1){ // height update not landed yet: one retry
            __weak UIView *wc=cell;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.08*NSEC_PER_SEC)),
                dispatch_get_main_queue(),^{ if(wc&&wc.bounds.size.height>=SW283_BASE_H+SW283_STRIP_H-1) SW165Strip(wc,uid); });
            return;
        }
        SW283AttachStrip(cell,uid,gAlbumCache[@(uid)]?:@[]);
    }@catch(NSException *e){ SWLog([NSString stringWithFormat:@"v165 strip exception %@ tag=%@",e.name,SWTag165]); }
}
__attribute__((constructor)) static void SW165Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        g165Base=[[NSUserDefaults standardUserDefaults] stringForKey:@"BH165PhotowallBase"];
        SWLog([NSString stringWithFormat:@"v165 album strip-y108 +88 photowall base=%d no-reloadRows tag=%@",
            g165Base?1:0,SWTag165]);
    });
}

// EXP166: dad asked privacy album. Evidence: orig badge census
// hush_album_locked_<uid> 2290 keys (924=1/1366=0), actual/declared
// ~890 counts, .hintAt ts; pics u<=6. Homepage badge spec (finalized):
// single centered blue "隐私相册 🔓" under album row, only raw islock!=0.
// Log dump: privacy fetch elem BDOpenedPrivacyAlbum->_dynamic->
// _feed_pics arr1 = opened privacy pics exist but extract depth cap4
// missed urls. Fixes: public photowall + privacy fetch both run
// (sequential), merge dedupe cap6, negative cache only when BOTH
// sources truly empty, locked badge in list strip zone / under strip.
static NSString * const SWTag166 = @"076ALBUMCITY166";
static NSMutableSet *g166PwDone=nil,*g166PwEmpty=nil,*g166PvDone=nil,*g166PvEmpty=nil;
static BOOL SW166PwDone(long long uid){ return [g166PwDone containsObject:@(uid)]; }
static BOOL SW166PvDone(long long uid){ return [g166PvDone containsObject:@(uid)]; }
static void SW166Decide(long long uid){
    if(!SW166PwDone(uid)||!SW166PvDone(uid)) return;
    BOOL bothEmpty=[g166PwEmpty containsObject:@(uid)]&&[g166PvEmpty containsObject:@(uid)];
    if(bothEmpty&&!gAlbumCache[@(uid)]&&!SW166Locked(uid)){
        if(!gAlbumEmpty) gAlbumEmpty=[NSMutableSet set];
        [gAlbumEmpty addObject:@(uid)]; SW164MarkTrueEmpty(uid); SW163MarkDirty();
        SWLog179([NSString stringWithFormat:@"both sources empty uidHash=%04llx negative locked=%d",(uid&0xffff),SW166Locked(uid)]);
    }else{
        [gAlbumEmpty removeObject:@(uid)]; if(g164TrueEmpty) [g164TrueEmpty removeObject:@(uid)];
        SWLog179([NSString stringWithFormat:@"dual done uidHash=%04llx pics=%lu locked=%d",
            (uid&0xffff),(unsigned long)[(NSArray*)(gAlbumCache[@(uid)]?:@[]) count],SW166Locked(uid)]);
        dispatch_async(dispatch_get_main_queue(),^{ SWRefreshUid162(uid); });
    }
}
static void SW166MarkPw(long long uid,BOOL empty){
    if(!g166PwDone) g166PwDone=[NSMutableSet set]; if(!g166PwEmpty) g166PwEmpty=[NSMutableSet set];
    [g166PwDone addObject:@(uid)]; if(empty) [g166PwEmpty addObject:@(uid)]; else [g166PwEmpty removeObject:@(uid)];
    SW166Decide(uid);
}
static void SW166MarkPv(long long uid,BOOL empty){
    if(!g166PvDone) g166PvDone=[NSMutableSet set]; if(!g166PvEmpty) g166PvEmpty=[NSMutableSet set];
    [g166PvDone addObject:@(uid)]; if(empty) [g166PvEmpty addObject:@(uid)]; else [g166PvEmpty removeObject:@(uid)];
    SW166Decide(uid);
}
static BOOL SW166Locked(long long uid){
    if(!uid) return NO;
    id v=[[NSUserDefaults standardUserDefaults] objectForKey:
        [NSString stringWithFormat:@"hush_album_locked_%lld",uid]]; // orig key
    return v&&[v respondsToSelector:@selector(intValue)]&&[v intValue]!=0;
}
static void SW166RecordOpened(long long uid,NSUInteger n){
    NSUserDefaults *d=[NSUserDefaults standardUserDefaults]; // orig badge keys
    [d setObject:@0 forKey:[NSString stringWithFormat:@"hush_album_locked_%lld",uid]];
    if(n) [d setObject:@(n) forKey:[NSString stringWithFormat:@"hush_album_actual_%lld",uid]];
    [d setObject:@([[NSDate date] timeIntervalSince1970])
          forKey:[NSString stringWithFormat:@"hush_album_locked_%lld.hintAt",uid]];
}
static void SW166Badge(UIView *cell,long long uid){
    // EXP178: badge is orig locked-key only, not dual-gated (photowall+badge 1:1 orig)
    @try{
        UIView *content=[cell respondsToSelector:@selector(contentView)]?[(UITableViewCell*)cell contentView]:cell;
        UILabel *badge=(UILabel*)[content viewWithTag:12703];
        if(!uid||!SW166Locked(uid)||!BHSwitchEnabled(BHKeyNearbyAlbum)){
            if(badge) [badge removeFromSuperview]; return; }
        if(cell.bounds.size.height<SW283_BASE_H+SW283_STRIP_H-1) return; // EXP283: album row = 80+64; refresh re-decorates
        BOOL hasStrip=[(NSArray*)(gAlbumCache[@(uid)]?:@[]) count]>0;
        if(!badge){
            badge=[[UILabel alloc] initWithFrame:CGRectZero];
            badge.tag=12703; badge.text=@"隐私相册 🔓";
            badge.font=[UIFont systemFontOfSize:10.0 weight:UIFontWeightMedium];
            badge.textColor=[UIColor colorWithRed:0.16 green:0.47 blue:0.94 alpha:1.0];
            badge.backgroundColor=[UIColor clearColor];
            badge.textAlignment=NSTextAlignmentCenter; badge.userInteractionEnabled=NO;
            [content addSubview:badge];
            static int n=0; if(n++<10) SWLog([NSString stringWithFormat:@"v166 locked badge uidHash=%04llx strip=%d tag=%@",
                (uid&0xffff),hasStrip,SWTag166]);
        }
        CGFloat w=84,h=14,y=hasStrip?cell.bounds.size.height-16:108; // EXP283 follow new strip height
        badge.frame=CGRectMake((cell.bounds.size.width-w)/2.0,y,w,h);
        [content bringSubviewToFront:badge];
    }@catch(NSException *e){}
}
__attribute__((constructor)) static void SW166Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        NSUInteger stale=gAlbumEmpty.count; // pre-166 negatives were single-source: recheck dual
        [gAlbumEmpty removeAllObjects]; if(g164TrueEmpty) [g164TrueEmpty removeAllObjects];
        SWLog([NSString stringWithFormat:@"v166 dual-source album on staleNegCleared=%lu tag=%@",
            (unsigned long)stale,SWTag166]);
    });
}

// EXP167: log BHOverlay-930a3efe (166) nearby entry crash in ~3s.
// Evidence: photowall base=0, fetch161 urls=4 at 12:08:15 then log ends;
// zero AlbumPics record / dual done / locked badge / strip logs, so crash
// layer = fetch extraction/merge-refresh, NOT badge. Prime suspect EXP166
// SWExtract161 depth4->6 walking all object ivars (graph explosion/KVC).
// Fixes above: visited+node budget+album-shaped ivar filter, main-serial
// extraction, refresh coalesce/defer, base=0 Decide completion, dual A/B
// switch BHSwitch_167_album_dual (panel album group, default ON).
// Note: dad-pasted 12:09:41 log (Panel/Purify/FindTarget format) is NOT
// our BHOverlay format (BHSpy/BHRemove) - different build/original, not
// used for this diagnosis. Orig data census (desensitized): pics 300
// (44 with pics/256 empty), badge 6366 keys - format unchanged.
static NSString * const SWTag167 = @"076ALBUMCITY167";
__attribute__((constructor)) static void SW167Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWLog([NSString stringWithFormat:@"v167 album extract-guard+refresh-coalesce dual=%d tag=%@",
            SW167DualOn(),SWTag167]);
    });
}

// EXP168: 167 nearby entry crash (log BHOverlay-22a963fd 12:17:57):
// dual done x2 then log ends, zero refreshVisible/strip logs. Layer =
// refresh height recalc: 167 sw_rowHeight160 called
// cellForRowAtIndexPath inside begin/endUpdates. Removed that query
// (zero feature deletion; dual/badge/strip/height all stay default on),
// stale-row uid guard moved to refresh strip step, v168 step logs added.
static NSString * const SWTag168 = @"076ALBUMCITY168";
__attribute__((constructor)) static void SW168Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWLog([NSString stringWithFormat:@"v168 height-no-cellquery dual=%d tag=%@",SW167DualOn(),SWTag168]);
    });
}

// EXP169: 168 device no crash but zero pics, emoji pill still shown,
// blank pill appeared. Log BHOverlay-44324432: photowall base=0 (capture
// hooks only saw completion-handler dataTasks; host photowall goes via
// delegate-style dataTaskWithRequest:), persist pics=11 loaded yet zero
// strip/rowHeight/refresh logs, fetch161 urls=0 x8 (privacy source),
// dual done x0, emoji pill hidden frame=19x15 img=1 (inner only).
// Fixes: capture base on delegate-style NSURLSession entry points too;
// cached-pics decorate triggers deferred height recalc (above); pill
// hide ascends to whole container + blank-pill pass (above).
static NSString * const SWTag169 = @"076ALBUMCITY169";
static id (*gOrigDataTaskReq169)(id,SEL,id)=NULL;
static id sw_dataTaskReq169(id self,SEL _cmd,id req){
    @try{ if([self isKindOfClass:[NSURLSession class]]) g185Session=(NSURLSession*)self; SW165CaptureBase([(NSURLRequest*)req URL]); SW180CaptureReq((NSURLRequest*)req);
        NSDictionary *hh=[(NSURLRequest*)req allHTTPHeaderFields];
        if(hh.count){ if(!g181Hdrs) g181Hdrs=[NSMutableDictionary dictionary]; [g181Hdrs addEntriesFromDictionary:hh]; } // EXP182 header capture(any host req)
    }@catch(NSException *e){} // EXP180 template
    return gOrigDataTaskReq169(self,_cmd,req);
}
static id (*gOrigDataTaskURL169)(id,SEL,id)=NULL;
static id sw_dataTaskURL169(id self,SEL _cmd,id url){
    @try{ if([self isKindOfClass:[NSURLSession class]]&&!g185Session) g185Session=(NSURLSession*)self; SW165CaptureBase((NSURL*)url); }@catch(NSException *e){}
    return gOrigDataTaskURL169(self,_cmd,url);
}
// ===== EXP182: delegate 层 body 嗅探（宿主回包走 delegate 版，completion 钩子拿不到 body）=====
static NSMutableDictionary *g182DidRecvOrig=nil;
static NSMutableDictionary *g182CompleteOrig=nil;
static dispatch_queue_t g182q=NULL;
static unsigned long g183Hit=0,g183Drop=0,g183Pass=0;
static BOOL SW182TargetURL(NSURL *u){
    if(!u) return NO;
    NSString *p=u.path?:@""; NSString *s=u.absoluteString?:@"";
    if([p hasSuffix:@".png"]||[p hasSuffix:@".jpg"]||[p hasSuffix:@".jpeg"]||[p hasSuffix:@".webp"]||[p hasSuffix:@".gif"]||[p hasSuffix:@".mp4"]) return NO;
    if([p containsString:@"/photowall"]) return YES;
    if([p containsString:@"/ticktocks/users/"]) return YES;
    if([p containsString:@"/users/"]) return YES;
    (void)s; return NO;
}
static NSMutableData *SW182Buf(NSURLSessionTask *t){
    id b=objc_getAssociatedObject(t,@"sw182buf");
    if(!b){ b=[NSMutableData data]; objc_setAssociatedObject(t,@"sw182buf",b,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    return b;
}
static void sw182_didRecv(id self,SEL _cmd,NSURLSession *sess,NSURLSessionDataTask *task,NSData *data){
    // EXP183 P0: 原回调必须先行、原样调用（顺序/参数/线程不变）
    void (*o)(id,SEL,id,id,id)=NULL; Class c=[self class];
    while(c){ NSValue *v=g182DidRecvOrig[[NSString stringWithFormat:@"%@|d",NSStringFromClass(c)]]; if(v){ o=(void(*)(id,SEL,id,id,id))[v pointerValue]; break; } c=class_getSuperclass(c); }
    if(o) o(self,_cmd,sess,task,data);
    // 嗅探仅做有界拷贝，绝不反压宿主
    @try{ if(!BHSwitchEnabled(@"BHSwitch_182_delegate_sniff")) return;
        if(!task||!data.length) return; if(!SW182TargetURL(task.originalRequest.URL)){ g183Pass++; return; }
        if(objc_getAssociatedObject(task,@"sw182drop")){ g183Drop++; return; }
        NSMutableData *b=SW182Buf(task); if(b.length+data.length>2000000){ objc_setAssociatedObject(task,@"sw182drop",@1,OBJC_ASSOCIATION_RETAIN_NONATOMIC); g183Drop++; return; }
        [b appendData:data]; g183Hit++;
    }@catch(NSException *e){}
}
static void sw182_complete(id self,SEL _cmd,NSURLSession *sess,NSURLSessionTask *task,NSError *err){
    // EXP183 P0: 原回调先行
    void (*o)(id,SEL,id,id,id)=NULL; Class c=[self class];
    while(c){ NSValue *v=g182CompleteOrig[[NSString stringWithFormat:@"%@|c",NSStringFromClass(c)]]; if(v){ o=(void(*)(id,SEL,id,id,id))[v pointerValue]; break; } c=class_getSuperclass(c); }
    if(o) o(self,_cmd,sess,task,err);
    // 解析/落盘移出回调线程：串行队列
    @try{ if(!BHSwitchEnabled(@"BHSwitch_182_delegate_sniff")) return;
        id b=objc_getAssociatedObject(task,@"sw182buf"); id dr=objc_getAssociatedObject(task,@"sw182drop");
        objc_setAssociatedObject(task,@"sw182buf",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(task,@"sw182drop",nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if([b length]&&!dr){ NSData *copy=[b copy]; NSURL *u=task.originalRequest.URL; if(!SW182TargetURL(u)) return;
            if(!g182q) g182q=dispatch_queue_create("sw182sniff",DISPATCH_QUEUE_SERIAL);
            static unsigned long comp=0; if((comp++%20)==0) SWLog([NSString stringWithFormat:@"v183 sniff hit=%lu drop=%lu pass=%lu tag=076ALBUMCITY183",g183Hit,g183Drop,g183Pass]);
            dispatch_async(g182q,^{ @try{ SWSniffData160(copy,u); }@catch(NSException *e){} }); }
    }@catch(NSException *e){}
}
static BOOL SW182ClassHasOwn(Class c,NSString *sel){
    Method m=class_getInstanceMethod(c,NSSelectorFromString(sel)); if(!m) return NO;
    unsigned int n=0; Method *ms=class_copyMethodList(c,&n); BOOL own=NO;
    for(unsigned int i=0;i<n;i++) if(method_getName(ms[i])==NSSelectorFromString(sel)){ own=YES; break; }
    if(ms) free(ms); return own;
}
static void SW182InstallDelegateSniff(void){
    g182DidRecvOrig=[NSMutableDictionary dictionary]; g182CompleteOrig=[NSMutableDictionary dictionary];
    int cnt=objc_getClassList(NULL,0); if(cnt<=0) return; Class *cls=(Class*)malloc(sizeof(Class)*cnt);
    cnt=objc_getClassList(cls,cnt); int hookedD=0,hookedC=0;
    for(int i=0;i<cnt;i++){ Class c=cls[i];
        NSString *dn=NSStringFromClass(c);
        if(SW182ClassHasOwn(c,@"URLSession:dataTask:didReceiveData:")){
            Method m=class_getInstanceMethod(c,NSSelectorFromString(@"URLSession:dataTask:didReceiveData:"));
            IMP o=method_setImplementation(m,(IMP)sw182_didRecv); g182DidRecvOrig[[dn stringByAppendingString:@"|d"]]=[NSValue valueWithPointer:(void*)o]; hookedD++;
        }
        if(SW182ClassHasOwn(c,@"URLSession:task:didCompleteWithError:")){
            Method m=class_getInstanceMethod(c,NSSelectorFromString(@"URLSession:task:didCompleteWithError:"));
            IMP o=method_setImplementation(m,(IMP)sw182_complete); g182CompleteOrig[[dn stringByAppendingString:@"|c"]]=[NSValue valueWithPointer:(void*)o]; hookedC++;
        }
    }
    free(cls);
    SWLog([NSString stringWithFormat:@"v182 delegate-sniff hooked didRecv=%d didComplete=%d tag=076ALBUMCITY182",hookedD,hookedC]);
}
__attribute__((constructor)) static void SW169Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWHook([NSURLSession class],@"dataTaskWithRequest:",(IMP)sw_dataTaskReq169,(IMP*)&gOrigDataTaskReq169,@"urlsession.dataTaskReq169");
        SWHook([NSURLSession class],@"dataTaskWithURL:",(IMP)sw_dataTaskURL169,(IMP*)&gOrigDataTaskURL169,@"urlsession.dataTaskURL169");
        SW182InstallDelegateSniff();
        if(!g165Base) g165Base=[[NSUserDefaults standardUserDefaults] stringForKey:@"BH165PhotowallBase"];
        SWLog([NSString stringWithFormat:@"v169 base-capture-delegate+pill-container+cache-height base=%d tag=%@",
            g165Base?1:0,SWTag169]);
    });
}

// EXP170: log BHOverlay-5edd213a. (1) base captured 12:55:18 yet
// photowall fetch=0: rows decorated pre-capture were marked PwDone
// (base=0 fallback) + Req162, capture never re-triggered them; only
// profile-visit sniff (AlbumSniff161 urls=6) filled strips. Fix:
// capture/derive base -> retrigger visible rows; base derived from
// any /ticktocks/ host per orig hooo template, no profile visit.
// (2) thin strip: row->uid recorded after height query, first-frame
// rows stay 80pt, strip clipped. Fix cellForRow hook records row
// map synchronously (setUser already ran inside orig) + deferred
// height refresh; strip reuse requires full height.
// (3) blank pill/placeholder: blank segment hidden but parent pill
// kept width = gray placeholder; signature empty segments left
// separators. Fix collapse parent + shift siblings, clean signature.
// (4) crash 12:56:19 dict mutated while enumerated (timer path):
// persist iterates copies.
static NSString * const SWTag170 = @"076ALBUMCITY170";
static void SW170RetriggerVisible(void){
    if(!gNearbyVC) return;
    @try{
        NSMutableArray *stack=[NSMutableArray arrayWithObject:gNearbyVC.view]; int n=0;
        while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
            if([v isKindOfClass:[UITableView class]]){
                for(NSIndexPath *ip in [(UITableView*)v indexPathsForVisibleRows]){
                    UITableViewCell *c=[(UITableView*)v cellForRowAtIndexPath:ip];
                    long long uid=[objc_getAssociatedObject(c,@"swUid163") longLongValue];
                    if(uid&&!SW166PwDone(uid)){ [gAlbumReq162 removeObject:@(uid)]; SWFetchAlbum(uid); n++; }
                    else if(uid&&![(NSArray*)(gAlbumCache[@(uid)]?:@[]) count]){
                        [g166PwDone removeObject:@(uid)]; [gAlbumReq162 removeObject:@(uid)]; SWFetchAlbum(uid); n++; }
                }
            }
            [stack addObjectsFromArray:v.subviews]; }
        SWLog([NSString stringWithFormat:@"v170 retrigger visible n=%d tag=%@",n,SWTag170]);
    }@catch(NSException *e){}
}
static NSMutableDictionary *g170OrigCellForRow=nil;
static id sw_cellForRow170(id self,SEL _cmd,id tv,id ip){
    NSValue *v=g170OrigCellForRow[NSStringFromClass([self class])];
    id (*orig)(id,SEL,id,id)=v?(id(*)(id,SEL,id,id))[v pointerValue]:NULL;
    id cell=orig?orig(self,_cmd,tv,ip):nil;
    @try{
        long long uid=[objc_getAssociatedObject(cell,@"swUid163") longLongValue];
        if(uid&&ip){ if(!gRowUid160) gRowUid160=[NSMutableDictionary dictionary];
            gRowUid160[@(((NSIndexPath*)ip).row)]=@(uid); // EXP170 first-frame row map
            if(gAlbumCache[@(uid)]&&[(UIView*)cell bounds].size.height<SW283_BASE_H+SW283_STRIP_H-1){
                if(!g283RefreshAsked) g283RefreshAsked=[NSMutableSet set];
                if(![g283RefreshAsked containsObject:@(uid)]){ [g283RefreshAsked addObject:@(uid)]; SWRefreshUid162(uid); } } }
    }@catch(NSException *e){}
    return cell;
}
static void SW170InstallCellForRow(Class cls){
    if(!cls) return;
    if(!g170OrigCellForRow) g170OrigCellForRow=[NSMutableDictionary dictionary];
    NSString *name=NSStringFromClass(cls);
    if(g170OrigCellForRow[name]) return;
    SEL sel=@selector(tableView:cellForRowAtIndexPath:);
    Method m=class_getInstanceMethod(cls,sel);
    if(!m) return;
    g170OrigCellForRow[name]=[NSValue valueWithPointer:(void*)method_getImplementation(m)];
    if(!class_addMethod(cls,sel,(IMP)sw_cellForRow170,method_getTypeEncoding(m)))
        method_setImplementation(m,(IMP)sw_cellForRow170);
    SWLog([NSString stringWithFormat:@"v170 hook cellForRow ok cls=%@ tag=%@",name,SWTag170]);
}
static void __attribute__((unused)) SW170CollapseBlank(UIView *seg,UIView *content){ // EXP171 superseded by SW171CollapseBlank, kept undeleted
    @try{
        CGRect r=[seg convertRect:seg.bounds toView:content];
        UIView *pill=nil;
        for(UIView *sup=seg.superview; sup&&sup!=content; sup=sup.superview){
            CGRect sr=[sup convertRect:sup.bounds toView:content];
            if(sr.size.height>=12&&sr.size.height<=34&&sr.origin.y>=20&&sr.origin.y<=72
               &&sr.size.width>r.size.width+24) pill=sup; // highest info-pill container
        }
        if(!pill) return;
        NSNumber *done=objc_getAssociatedObject(pill,@"sw170Collapsed");
        if(done&&fabs([done doubleValue]-pill.frame.size.width)<1) return; // already collapsed this layout
        CGFloat segW=r.size.width;
        CGRect pf=pill.frame;
        if(pf.size.width-segW<40) return;
        CGFloat oldMaxX=CGRectGetMaxX(pf);
        pf.size.width-=segW; pill.frame=pf;
        objc_setAssociatedObject(pill,@"sw170Collapsed",@(pf.size.width),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        for(UIView *sib in pill.superview.subviews){
            if(sib==pill) continue;
            CGRect sf=sib.frame;
            if(sf.origin.x>=oldMaxX-2&&fabs(sf.origin.y-pf.origin.y)<8){ sf.origin.x-=segW; sib.frame=sf; }
        }
        static int n=0; if(n++<8) SWLog([NSString stringWithFormat:
            @"v170 blank segment collapsed segW=%.0f pillW=%.0f tag=%@",segW,pf.size.width,SWTag170]);
    }@catch(NSException *e){}
}
static void SW170CleanSignature(UIView *cell,UIView *content){
    @try{
        NSMutableArray *st=[NSMutableArray arrayWithObject:cell];
        while(st.count){ UIView *v=st.lastObject; [st removeLastObject];
            if([v isKindOfClass:[UILabel class]]&&v.tag!=12901){
                UILabel *l=(UILabel*)v;
                CGRect r=[l convertRect:l.bounds toView:content];
                if(r.origin.y>22&&r.origin.y<116&&l.text.length&&!SWTextMeaningful(l.text)){
                    l.hidden=YES; // EXP179 separator-only label ("| | |") any info/signature row
                    objc_setAssociatedObject(l,@"swEmojiHidden",@1,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                }else if(r.origin.y>70&&r.origin.y<108&&l.text.length){
                    NSMutableArray *keep=[NSMutableArray array];
                    NSString *norm179=[l.text stringByReplacingOccurrencesOfString:@"｜" withString:@"|"]; // EXP179 fullwidth sep
                    for(NSString *part in [norm179 componentsSeparatedByString:@"|"]){
                        NSString *t=[part stringByTrimmingCharactersInSet:
                            [NSCharacterSet whitespaceAndNewlineCharacterSet]];
                        if(t.length) [keep addObject:t];
                    }
                    NSString *joined=[keep componentsJoinedByString:@" | "];
                    if(![joined isEqualToString:l.text]) l.text=joined; // EXP170 no empty segments
                    if(!joined.length) l.hidden=YES;
                }
            }
            [st addObjectsFromArray:v.subviews]; }
    }@catch(NSException *e){}
}
__attribute__((constructor)) static void SW170Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWLog([NSString stringWithFormat:@"v170 base-retrigger+firstframe-height+blank-collapse tag=%@",SWTag170]);
    });
}


// EXP171: log BHOverlay-3b0da50f (170). Evidence: base=1 at boot
// (persisted), retrigger=0, photowall fetch=0, album fetch=0,
// setUser x30, album model urls=0 x5, AB fetch/strip/height=1/1/1,
// persist loaded n=16 pics=16 empty=0; only profile-visit sniff
// (AlbumSniff161 key=album urls=3) filled a strip, then refresh.
// Why 170 did not take: (1) retrigger only hangs off base
// capture/derive; with base persisted capture never fires again, so
// retrigger is dead code in every later session. (2) decorate fetch
// failed silently: Req162 marked before dispatch, throws swallowed
// by SWAlbumCell160 @try (captured-headers dict mutated by host
// while enumerated is the prime suspect; Authorization header was
// being re-captured the same second), uid never retried.
// Fix: proactive visible-row scan on nearby willAppear + 1s tick
// (throttled 2s, window-gated) that clears stale Req marks and
// fetches; exception/skip/trigger logs; headers snapshot.
// Pill: 170 collapsed only the highest ancestor (pillW 107-286
// after segW 22-33 shrink = whole info row), inner pill and its
// following segments kept frames = placeholder remained. Fix:
// collapse every ancestor level + shift following siblings at
// each level + shrink full-width background subviews.
static NSString * const SWTag171 = @"076ALBUMCITY171";
static NSMutableSet *g171PwCleared=nil;
static void SW171ProactiveVisible(void){
    static int pe195=0; if(pe195++<3) SWLog([NSString stringWithFormat:@"v195 proactive enter vc=%d win=%d tag=076ALBUMCITY195",gNearbyVC?1:0,(gNearbyVC&&gNearbyVC.view.window)?1:0]);
    if(!BHSwitchEnabled(BHKeyNearbyAlbum)||!SW163FetchOn()||!gNearbyVC||!gNearbyVC.view.window) return;
    static NSTimeInterval last171=0; NSTimeInterval now171=[[NSDate date] timeIntervalSince1970];
    if(now171-last171<2.0) return; last171=now171;
    @try{
        NSMutableArray *stack=[NSMutableArray arrayWithObject:gNearbyVC.view]; int n=0,seen=0;
        while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
            if([v isKindOfClass:[UITableView class]]){
                for(NSIndexPath *ip in [(UITableView*)v indexPathsForVisibleRows]){
                    UITableViewCell *c=[(UITableView*)v cellForRowAtIndexPath:ip];
                    long long uid=[objc_getAssociatedObject(c,@"swUid163") longLongValue];
                    if(!uid&&gRowUid160){ uid=[gRowUid160[@(ip.row)] longLongValue]; } // EXP283 fallback map
                    if(!uid) continue; seen++;
                    BOOL hasCache=[(NSArray*)(gAlbumCache[@(uid)]?:@[]) count]>0;
                    if([gAlbumEmpty containsObject:@(uid)]||[gAlbumPending containsObject:@(uid)]) continue;
                    if(!hasCache){ @try{ SW194FetchAlbumPriority(uid,YES); n++; }@catch(NSException*e){
                        SWLog([NSString stringWithFormat:@"v171 proactive exception %@ uidHash=%04llx tag=%@",e.name,(uid&0xffff),SWTag171]); } }
                }
            }
            [stack addObjectsFromArray:v.subviews]; }
        static int ln171=0;
        if(n||ln171<6){ ln171++; SWLog([NSString stringWithFormat:
            @"v171 proactive visible fetch=%d seen=%d base=%d inflight=%ld queue=%lu tag=%@",
            n,seen,g165Base?1:0,(long)gAlbumInflight,(unsigned long)g194Queue.count,SWTag171]); }
    }@catch(NSException *e){
        SWLog([NSString stringWithFormat:@"v171 proactive scan exception %@ tag=%@",e.name,SWTag171]); }
}
static void SW171CollapseBlank(UIView *seg,UIView *content){
    @try{
        CGRect r=[seg convertRect:seg.bounds toView:content];
        CGFloat segW=r.size.width; if(segW<8||!seg.superview) return;
        // shift following siblings inside the pill, once per seg/layout
        NSNumber *shifted=objc_getAssociatedObject(seg,@"sw171Shifted");
        if(!shifted||fabs([shifted doubleValue]-seg.superview.frame.size.width)>1){
            objc_setAssociatedObject(seg,@"sw171Shifted",@(seg.superview.frame.size.width),
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            for(UIView *sib in seg.superview.subviews){
                if(sib==seg) continue; CGRect sf=sib.frame;
                if(sf.origin.x>=CGRectGetMaxX(seg.frame)-2&&fabs(sf.origin.y-seg.frame.origin.y)<8){
                    sf.origin.x-=segW; sib.frame=sf; } }
        }
        int levels=0; CGFloat lastW=0;
        for(UIView *sup=seg.superview; sup&&sup!=content; sup=sup.superview){
            CGRect sr=[sup convertRect:sup.bounds toView:content];
            if(sr.size.height<12||sr.size.height>34||sr.origin.y<20||sr.origin.y>72) continue;
            if(sup.frame.size.width>260) continue; // EXP179 log levels=2 pillW=275: row container collapsed+shifted normal tags; pill only
            if(sup.frame.size.width-segW<40) continue;
            NSMutableSet *doneSegs=objc_getAssociatedObject(sup,@"sw171CollapsedSegs");
            if(!doneSegs){ doneSegs=[NSMutableSet set];
                objc_setAssociatedObject(sup,@"sw171CollapsedSegs",doneSegs,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
            NSValue *segPtr=[NSValue valueWithPointer:(const void*)seg];
            NSNumber *doneW=objc_getAssociatedObject(sup,@"sw171CollapsedW");
            if([doneSegs containsObject:segPtr]&&doneW&&
               fabs([doneW doubleValue]-sup.frame.size.width)<1) continue; // already collapsed this layout
            [doneSegs addObject:segPtr];
            CGFloat oldMaxX=CGRectGetMaxX(sup.frame);
            CGRect pf=sup.frame; pf.size.width-=segW; sup.frame=pf;
            objc_setAssociatedObject(sup,@"sw171CollapsedW",@(pf.size.width),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            for(UIView *sub in sup.subviews){ // full-width background follows pill
                if(sub==seg) continue; CGRect bf=sub.frame;
                if(bf.origin.x<=2&&bf.size.width>=pf.size.width+segW-2){
                    bf.size.width-=segW; sub.frame=bf; } }
            if(sup.superview&&sup.superview!=content) for(UIView *sib in sup.superview.subviews){ // EXP179 never shift content-level normal tags
                if(sib==sup) continue; CGRect sf=sib.frame;
                if(sf.origin.x>=oldMaxX-2&&fabs(sf.origin.y-pf.origin.y)<8){
                    sf.origin.x-=segW; sib.frame=sf; } }
            levels++; lastW=pf.size.width;
        }
        static int cn171=0; if(cn171++<8) SWLog([NSString stringWithFormat:
            @"v171 blank collapse segW=%.0f levels=%d pillW=%.0f tag=%@",segW,levels,lastW,SWTag171]);
    }@catch(NSException *e){} }
__attribute__((constructor)) static void SW171Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWLog([NSString stringWithFormat:@"v171 proactive-fetch+multilevel-collapse tag=%@",SWTag171]);
    });
}

// EXP172: log BHOverlay-b22b6b2e 14:04:57-14:05:12 proactive works but slow
// + crash. queue=23 inflight=0 fetch=0 repeated: 30/min budget shared by
// photowall+privacy+page0-probe (3 req/user) exhausted in ~5s, visible rows
// starved behind 111 merged-user backlog full 60s window; inflight cap 2
// serial dual chain. Crash layer: log ends queue-stuck, no exception;
// suspects drain recursion/pop-unbounded hang + full-size image decode
// memory. Fixes: budget 90/min, inflight 4, visible-first queue pull,
// drain reentry+pop cap, thumbnail decode+cache cap, inflight clamp.
static NSString * const SWTag172 = @"076ALBUMCITY172";
__attribute__((constructor)) static void SW172Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWLog([NSString stringWithFormat:@"v172 budget90 inflight4 visible-first drain-guard thumb-decode tag=%@",SWTag172]);
    });
}

// EXP173: dad 6 items log BHOverlay-5e1769b2: uneven spacing (only
// cache rows +88), slow, strip/signature slight overlap (y108),
// !Head lowest thumb quality, tap no swipe, crash. Fixes: flat +88
// all rows, strip y116 h48, strip orig-url 336 decode, fullscreen
// original paging viewer, budget180 inflight8, persist debounce,
// image reuse guard.
static NSString * const SWTag173 = @"076ALBUMCITY173";
__attribute__((constructor)) static void SW173Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWLog([NSString stringWithFormat:@"v173 uniform-height strip-y116 orig-quality paging budget180 tag=%@",SWTag173]);
    });
}

// EXP174: crash 4s after boot at list load (log d3a6d8db). Image-load
// concurrency cap 4 + dedupe + no big-original full-decode fallback +
// album inflight 8->4; budget180/uniform height/strip y116/orig
// quality/paging viewer all kept.
static NSString * const SWTag174 = @"076ALBUMCITY174";
__attribute__((constructor)) static void SW174Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWLog([NSString stringWithFormat:@"v174 imgcap4 dedupe inflight4 crash-guard tag=%@",SWTag174]);
    });
}

// EXP175: dad spacing correction (no-album original height, album rows
// +88 only, orig ref img) + crash guards: extraction serialized across
// JSON-sniff/fetch threads, refresh coalesced one begin/end per batch,
// image jobs run outside lock. 173/174 features kept.
static NSString * const SWTag175 = @"076ALBUMCITY175";
__attribute__((constructor)) static void SW175Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWLog([NSString stringWithFormat:@"v175 album-height-only extract-lock refresh-batch tag=%@",SWTag175]);
    });
}

// EXP176: throttle only, zero feature deletion, spacing rule kept
// (no-album original height 80, album rows +88). Budget 180->60/min,
// album inflight 4->2, image gate 4->2, refresh merge window
// 0.25->0.5s + validate table/sections/rows before begin/endUpdates,
// strip decode 336->224, log sampling (SWLog/setUser/fetch/M-5 flood).
static NSString * const SWTag176 = @"076ALBUMCITY176";
__attribute__((constructor)) static void SW176Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWLog([NSString stringWithFormat:@"v176 budget60 inflight2 imggate2 refresh0.5-validated strip224 logs sampled tag=%@",SWTag176]);
    });
}
// EXP177 evidence: 176 log photowall inflight2 queue starved, screenshot
// grey strip placeholders (orig-only loads behind gate2); original pics
// data stored !Head thumb form; FLEX info view x=87; original ref round
// avatars + strip aligned under nickname. Fixes: thumb-first+orig
// upgrade, img gate4, album inflight4, strip x87, avatar round restore.
static NSString * const SWTag177 = @"076ALBUMCITY177";
__attribute__((constructor)) static void SW177Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWLog([NSString stringWithFormat:@"v177 thumb-first orig-upgrade imggate4 inflight4 strip-x87 avatar-round tag=%@",SWTag177]);
    });
}

// EXP178: log BHOverlay-3a1bdfa9 18:44:34 ends probe dump albumElem161
// cls=BDOpenedPrivacyAlbum ivars=_dynamic=Dynamic, then setLock/setAccess:
// crash in privacy-source extraction chain. Orig evidence: pics !Head
// form, badge locked key, orig log AlbumSniff photowall feed_pics; orig
// list album = photowall public + locked badge, no BDHomeAlbumManager
// privacy extraction evidence. Fix zero-deletion: dual switch default
// OFF (code kept, panel A/B), list photowall+badge only, extraction
// entry exception guards (visited/nodes400/depth6 verified present).
// EXP177 kept: thumb-first, strip x87, avatar round, spacing 80/+88,
// budget60, inflight4, img gate4.
static NSString * const SWTag178 = @"076ALBUMCITY178";
__attribute__((constructor)) static void SW178Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWLog([NSString stringWithFormat:@"v178 photowall-only dual=%d badge=locked-key extract-guard tag=%@",
            SW167DualOn(),SWTag178]);
    });
}

// EXP179: 178 device screenshot+log BHOverlay-293bb082 (970 lines).
// Counts: fetch trigger x7, photowall fetch x4 (inflight1-4), queued x3,
// completion visible x1 (queued uid urls=0, drain works), both-empty x1,
// budget defer x0, persist loaded pics23 empty0, blank pill x8 collapse
// levels=0 x7 / levels=2 pillW275 x1, chip y34+y42. SWLog sampling
// (c>=120 every20th) hides most completions/refresh/strip. Orig census
// pics300: 44-52 with pics, 248-256 empty (~85% no public album), cap6,
// !Head. So most no-strip = true no public album, NOT budget60/queue/
// negative misjudge; no param change without evidence. Fixes: unsampled
// step logs (photowall http/err/queue, decide, refreshVisible, strip),
// thin divider siblings of blank seg hidden + separator-only labels,
// collapse pill-only (<=260, no content-level sibling shift), chip
// deferred re-anchor after host layout, refresh strip x76->87.
// Zero deletion; spacing 80/+88, budget60, inflight4, img gate4 kept.
static NSString * const SWTag179 = @"076ALBUMCITY179";
__attribute__((constructor)) static void SW179Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SWLog179([NSString stringWithFormat:@"photowall-only dual=%d divider-clean chip-reanchor collapse-pill-only strip-x87 tag=%@",
            SW167DualOn(),SWTag179]);
    });
}

// EXP180: 179 log BHOverlay-3aa84efe counts: photowall done x42 ALL
// err=1 http=0 urls=0, both-sources-empty x37 (err misjudged negative),
// strip built n=1/3/4 only from profile-sniff cache. Orig hooo.1 census:
// photowall feed_pics x29 + pics x21, URL ticktocks/users/<uid>/photowall
// ?page=1&size=20, host success. Root: EXP170 derived base from ANY
// /ticktocks/ host + persisted forever; headers = BHTarget global
// accumulation from irisgw /users + every setValue (14/20/2 varying).
// Fix: capture host photowall request template (method/headers/body
// shape), clone swapping only uid path segment, strip Host/Content-Length
// (recomputed), persist template device-local (values never logged/pushed),
// err/http0/>=400 never negative + capped retry, capture clears err
// negatives + retriggers. Chip: anchor y>=38 (y34 nickname row rejected).
// Spacing: signature-aware strip Y + row +88 sig / +64 no-sig (orig ref:
// no-album original spacing, album strip under signature). Kept: dual
// default OFF, thumb-first, strip x87, avatar round, fullscreen paging,
// budget60 inflight4. Zero deletion.
static NSMutableURLRequest *g180Template=nil;
static NSMutableDictionary *g180Retry=nil,*g180Sig=nil; // uid -> count / sigBottom(0=none)
static void SW180PersistTemplate(void){
    if(!g180Template) return;
    NSDictionary *d=@{@"url":g180Template.URL.absoluteString?:@"",
        @"method":g180Template.HTTPMethod?:@"GET",
        @"headers":g180Template.allHTTPHeaderFields?:@{},
        @"body":g180Template.HTTPBody?:[NSData data]};
    [[NSUserDefaults standardUserDefaults] setObject:d forKey:@"BH180PwTemplate"];
}
static void SW180LoadTemplate(void){
    if(g180Template) return;
    NSDictionary *d=[[NSUserDefaults standardUserDefaults] dictionaryForKey:@"BH180PwTemplate"];
    if(![d isKindOfClass:[NSDictionary class]]||![d[@"url"] length]) return;
    NSMutableURLRequest *r=[NSMutableURLRequest requestWithURL:[NSURL URLWithString:d[@"url"]]];
    if(!r.URL) return;
    r.HTTPMethod=d[@"method"]?:@"GET";
    for(NSString *k in d[@"headers"]) [r setValue:d[@"headers"][k] forHTTPHeaderField:k];
    if([d[@"body"] length]) r.HTTPBody=d[@"body"];
    g180Template=r;
    SWLog180([NSString stringWithFormat:@"template loaded method=%@ headers=%lu body=%lu",
        r.HTTPMethod,(unsigned long)r.allHTTPHeaderFields.count,(unsigned long)r.HTTPBody.length]);
}
static void SW180CaptureReq(NSURLRequest *req){
    if(![req isKindOfClass:[NSURLRequest class]]) return;
    NSString *path=req.URL.path?:@"";
    if(![path containsString:@"/ticktocks/users/"]||![path hasSuffix:@"/photowall"]) return;
    BOOL first=!g180Template;
    g180Template=[req mutableCopy];
    SW180PersistTemplate();
    static int cn180=0; if(cn180++<8) SWLog180([NSString stringWithFormat:
        @"template captured method=%@ headers=%lu body=%lu first=%d",
        req.HTTPMethod?:@"GET",(unsigned long)req.allHTTPHeaderFields.count,
        (unsigned long)req.HTTPBody.length,first]);
    if(first) dispatch_async(dispatch_get_main_queue(),^{
        // err-era negatives are not true empty: clear + retrigger visible
        NSUInteger cleared=0;
        for(NSNumber *u in [gAlbumEmpty copy]) if(!gAlbumCache[u]){ [gAlbumEmpty removeObject:u]; [gAlbumReq162 removeObject:u]; cleared++; }
        if(g164TrueEmpty) [g164TrueEmpty removeAllObjects];
        if(g180Retry) [g180Retry removeAllObjects];
        SWLog180([NSString stringWithFormat:@"template first-capture clearedNeg=%lu retrigger", (unsigned long)cleared]);
        SW170RetriggerVisible();
    });
}
static NSMutableURLRequest *SW180CloneReq(long long uid){
    SW180LoadTemplate();
    if(!g180Template) return nil;
    NSMutableURLRequest *r=[g180Template mutableCopy];
    NSURLComponents *c=[NSURLComponents componentsWithURL:g180Template.URL resolvingAgainstBaseURL:NO];
    NSMutableArray *parts=[[c.path componentsSeparatedByString:@"/"] mutableCopy];
    for(NSUInteger i=0;i+1<parts.count;i++)
        if([parts[i] isEqualToString:@"users"]&&[parts[i+1] longLongValue])
            parts[i+1]=[NSString stringWithFormat:@"%lld",uid];
    c.path=[parts componentsJoinedByString:@"/"];
    if(!c.query.length) c.query=@"page=1&size=20"; // orig hooo template query
    r.URL=c.URL;
    [r setValue:nil forHTTPHeaderField:@"Host"]; // EXP180 recomputed by URLSession
    [r setValue:nil forHTTPHeaderField:@"Content-Length"];
    return r.URL?r:nil;
}
static void SW180ScheduleRetry(long long uid){
    if(!g180Retry) g180Retry=[NSMutableDictionary dictionary];
    NSInteger n=[g180Retry[@(uid)] integerValue]+1; g180Retry[@(uid)]=@(n);
    if(n>2){ SWLog180([NSString stringWithFormat:@"photowall retry cap uidHash=%04llx n=%ld",(uid&0xffff),(long)n]); return; }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(3.0*n*NSEC_PER_SEC)),
        dispatch_get_main_queue(),^{ SWFetchAlbum(uid); });
    SWLog180([NSString stringWithFormat:@"photowall retry scheduled uidHash=%04llx n=%ld",(uid&0xffff),(long)n]);
}
static void SW180RecordSig(UIView *cell,long long uid){
    if(!uid||!cell) return;
    if(!g180Sig) g180Sig=[NSMutableDictionary dictionary];
    UIView *content=[cell respondsToSelector:@selector(contentView)]?[(UITableViewCell*)cell contentView]:cell;
    CGFloat bottom=0; NSMutableArray *st=[NSMutableArray arrayWithObject:cell];
    while(st.count){ UIView *v=st.lastObject; [st removeLastObject];
        if([v isKindOfClass:[UILabel class]]&&v.tag!=12901&&((UILabel*)v).text.length
           &&SWTextMeaningful(((UILabel*)v).text)){
            CGRect r=[v convertRect:v.bounds toView:content];
            if(r.origin.y>=70&&r.origin.y<112&&r.origin.x>=70) bottom=MAX(bottom,CGRectGetMaxY(r)); }
        [st addObjectsFromArray:v.subviews]; }
    g180Sig[@(uid)]=@(bottom); // 0 = no signature line
}
static BOOL __attribute__((unused)) SW180SigKnown(long long uid){ return g180Sig[@(uid)]!=nil; }
static BOOL __attribute__((unused)) SW180HasSig(long long uid){ return [g180Sig[@(uid)] doubleValue]>0; }
static CGFloat SW180StripY(UIView *cell,long long uid){
    SW180RecordSig(cell,uid);
    CGFloat bottom=[g180Sig[@(uid)] doubleValue];
    CGFloat cellH=cell.bounds.size.height;
    if(cellH>=SW283_BASE_H+SW283_STRIP_H-1.5){ // EXP283: expanded row -> strip occupies the reserved 64pt below original 80pt content
        return cellH-SW283_STRIP_H;
    }
    CGFloat y=bottom>0?bottom+8:92; // sig bottom+8; no-sig: under tag row (orig ref)
    return MIN(116,MAX(88,y));
}
__attribute__((constructor)) static void SW180Init(void){
    dispatch_async(dispatch_get_main_queue(),^{
        SW180LoadTemplate();
        SWLog180([NSString stringWithFormat:@"template-clone err-no-negative chip-y38 sig-height dual=%d template=%d",
            SW167DualOn(),g180Template?1:0]);
    });
}
