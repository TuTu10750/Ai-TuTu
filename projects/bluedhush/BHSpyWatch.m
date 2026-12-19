// BHSpyWatch.m — EXP129 你瞅啥？/瞅你咋滴！双面板 + 显示对方属性 + 身边列表相册
// Evidence: four-features-evidence.md + v13 preview. Field names unknown ->
// runtime ivar dump probe (log first) + value-shape scan, never guessed keys
// for attribute/album. Watch = panel shell + local list only (no monitoring).
#import <objc/runtime.h>
#import <objc/message.h>
#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIKit.h>
#import "BHSpyWatch.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import "BHVLocPanel.h"
extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1,2);
#define SWTAG @"076ALBUMCITY129"
static void SWLog(NSString *w){ static int n=0; if(n++<400) BHLog(@"[BHSpy] v129 %@ tag=%@",w,SWTAG); }

// ---------- defaults helpers ----------
static id SWD(NSString *k){ id v=[[NSUserDefaults standardUserDefaults] objectForKey:k]; return v; }
static void SWSD(NSString *k,id v){ [[NSUserDefaults standardUserDefaults] setObject:v forKey:k]; [[NSUserDefaults standardUserDefaults] synchronize]; }
static NSInteger SWI(NSString *k,NSInteger d){ id v=SWD(k); return v?[[NSUserDefaults standardUserDefaults] integerForKey:k]:d; }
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
static long long SWUid(id o){ NSString *s=SWStr(o,@[@"uid",@"target_uid",@"user_id"]); return s?[s longLongValue]:0; }
static NSDictionary *SWIvars(id o){
    NSMutableDictionary *d=[NSMutableDictionary dictionary];
    for(Class c=[o class]; c&&c!=[NSObject class]; c=class_getSuperclass(c)){
        unsigned int n=0; Ivar *list=class_copyIvarList(c,&n);
        for(unsigned int i=0;i<n;i++){
            const char *nm=ivar_getName(list[i]); if(!nm) continue;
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
static NSArray *SWAlbumURLs(id user){
    long long uid=SWUid(user);
    if(uid&&gAlbumCache[@(uid)]) return gAlbumCache[@(uid)];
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
    p[@"name"]=SWNameOf(user);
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
static void SWRecordVisitors(id vc){
    if(!BHSwitchEnabled(BHKeySpyDetect)) return;
    NSTimeInterval now=[[NSDate date] timeIntervalSince1970];
    if(now-gSpyLastRecord<20) return; // one accumulation per entry
    NSArray *arr=nil; @try{ arr=[vc valueForKey:@"visitorArray"]; }@catch(NSException *e){}
    if(![arr isKindOfClass:[NSArray class]]||!arr.count){ SWLog(@"spy record skip empty"); return; }
    gSpyLastRecord=now;
    SWDumpOnce(arr.firstObject,@"visitor");
    NSMutableDictionary *led=SWLedger();
    NSInteger added=0;
    for(id it in arr){
        long long uid=SWUid(it); if(!uid) continue;
        NSString *key=[NSString stringWithFormat:@"%lld",uid];
        NSMutableDictionary *row=[led[key] mutableCopy]?:[NSMutableDictionary dictionary];
        NSMutableArray *times=[row[@"times"] mutableCopy]?:[NSMutableArray array];
        [times addObject:@(now)];
        if(times.count>200) [times removeObjectsInRange:NSMakeRange(0,times.count-200)];
        row[@"times"]=times; row[@"name"]=SWNameOf(it); row[@"avatar"]=SWAvatarOf(it);
        led[key]=row; added++;
    }
    // cap 500 people: drop oldest last-seen
    if(led.count>500){
        NSArray *keys=[led.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *a,NSString *b){
            double ta=[led[a][@"times"] lastObject]?[[led[a][@"times"] lastObject] doubleValue]:0;
            double tb=[led[b][@"times"] lastObject]?[[led[b][@"times"] lastObject] doubleValue]:0;
            return ta<tb?NSOrderedAscending:NSOrderedDescending; }];
        for(NSInteger i=0;i<(NSInteger)led.count-500;i++) [led removeObjectForKey:keys[i]];
    }
    SWSaveLedger(led);
    SWLog([NSString stringWithFormat:@"spy recorded +%ld total=%lu",(long)added,(unsigned long)led.count]);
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
static void SWLoadImage(UIImageView *iv,NSString *url){
    if(!url.length) return;
    static NSCache *cache=nil; if(!cache) cache=[[NSCache alloc] init];
    UIImage *img=[cache objectForKey:url];
    if(img){ iv.image=img; return; }
    NSURL *u=[NSURL URLWithString:url]; if(!u) return;
    [[[NSURLSession sharedSession] dataTaskWithURL:u completionHandler:^(NSData *data,NSURLResponse *r,NSError *e){
        if(!data) return; UIImage *im=[UIImage imageWithData:data]; if(!im) return;
        [cache setObject:im forKey:url];
        dispatch_async(dispatch_get_main_queue(),^{ iv.image=im; });
    }] resume];
}

// ---------- open profile (route probe) ----------
static void SWOpenProfile(NSString *uid,NSString *name){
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
@end
static BHSpyPanel *gPanel=nil;
static UISwitch *SWSwitch(BOOL on,id target,SEL sel){
    UISwitch *s=[[UISwitch alloc] init]; s.on=on; s.onTintColor=[UIColor colorWithRed:1 green:.84 blue:0 alpha:1];
    s.transform=CGAffineTransformMakeScale(.82,.82);
    [s addTarget:target action:sel forControlEvents:UIControlEventValueChanged];
    return s;
}
static UILabel *SWLabel(NSString *t,CGFloat size,BOOL bold,UIColor *color){
    UILabel *l=[[UILabel alloc] init]; l.text=t;
    l.font=bold?[UIFont systemFontOfSize:size weight:UIFontWeightHeavy]:[UIFont systemFontOfSize:size];
    l.textColor=color?:[UIColor labelColor]; return l;
}
@implementation BHSpyPanel
- (instancetype)initWithFrame:(CGRect)f{
    if(self=[super initWithFrame:f]){
        self.backgroundColor=[UIColor clearColor]; // EXP129 dim alpha0 like virtual panel
        UITapGestureRecognizer *tap=[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(bgTap:)];
        [self addGestureRecognizer:tap];
        CGFloat W=f.size.width, cardW=MIN(340,W-24), x=(W-cardW)/2;
        // EXP129 compact + vertically centered as a pair
        CGFloat spyRows=MIN((NSInteger)3,(NSInteger)SWSpyRows().count);
        CGFloat watchRows=MIN((NSInteger)3,(NSInteger)SWWatchList().count);
        CGFloat spyTableH=spyRows?spyRows*30:20, watchTableH=watchRows?watchRows*30:20;
        CGFloat spyH=108+spyTableH+38, watchH=108+watchTableH+38;
        CGFloat top=MAX(70,(f.size.height-spyH-watchH-10)/2);
        UIView *spy=[self card:CGRectMake(x,top,cardW,spyH) title:@"你瞅啥？" badge:@""];
        UIView *watch=[self card:CGRectMake(x,top+spyH+10,cardW,watchH) title:@"瞅你咋滴！" badge:@"未接入"];
        // spy controls
        _spyBadge=(UILabel*)[spy viewWithTag:900];
        UILabel *sub=SWLabel(@"高频访问你的人进名单 · 次数降序",11,NO,[UIColor secondaryLabelColor]);
        sub.frame=CGRectMake(16,34,cardW-32,15); [spy addSubview:sub];
        [self settingRow:spy y:52 text:@"统计窗口" field:&_winField val:SWI(@"BHSpyWinVal",30)
                    unitBtn:&_winUnitBtn unit:SWI(@"BHSpyWinUnit",2) unitSel:@selector(winUnitTap)
                    tail:@"内访问 ≥" field2:&_thrField val2:SWI(@"BHSpyThreshold",3) tail2:@"次才算"];
        [self switchRow:spy y:80 text:@"你瞅啥" on:BHSwitchEnabled(BHKeySpyDetect) sel:@selector(spySwitch:)];
        _spyTable=[self table:CGRectMake(8,108,cardW-16,spyTableH)]; if(!spyRows)[spy addSubview:[self emptyLabel:108 width:cardW text:@"暂无可疑名单"]]; [spy addSubview:_spyTable];
        UIButton *clear=[self bottomBtn:CGRectMake(16,108+spyTableH+6,cardW-32,30) title:@"一键清空" sel:@selector(clearSpy)];
        [spy addSubview:clear];
        // watch controls
        UILabel *wsub=SWLabel(@"名单本地增删 · 定时访问未接入",11,NO,[UIColor secondaryLabelColor]);
        wsub.frame=CGRectMake(16,34,cardW-32,15); [watch addSubview:wsub];
        [self settingRow:watch y:52 text:@"访问间隔" field:&_gapField val:SWI(@"BHWatchGapVal",30)
                    unitBtn:&_gapUnitBtn unit:SWI(@"BHWatchGapUnit",0) unitSel:@selector(gapUnitTap)
                    tail:@"（占位）" field2:NULL val2:0 tail2:nil];
        [self switchRow:watch y:80 text:@"瞅你咋滴" on:BHSwitchEnabled(BHKeyStalk) sel:@selector(watchSwitch:)];
        _watchTable=[self table:CGRectMake(8,108,cardW-16,watchTableH)]; if(!watchRows)[watch addSubview:[self emptyLabel:108 width:cardW text:@"名单为空 · 长按头像添加"]]; [watch addSubview:_watchTable];
        UIButton *add=[self bottomBtn:CGRectMake(16,108+watchTableH+6,cardW-32,30) title:@"＋ 长按头像添加用户" sel:@selector(addHint)];
        [watch addSubview:add];
        [self bounce:spy delay:0]; [self bounce:watch delay:.09];
        [self refreshBadge];
    }
    return self;
}
- (UILabel*)emptyLabel:(CGFloat)y width:(CGFloat)w text:(NSString*)t{
    UILabel *l=SWLabel(t,11,NO,[UIColor secondaryLabelColor]);
    l.textAlignment=NSTextAlignmentCenter; l.frame=CGRectMake(16,y,w-32,22); return l;
}
- (UIView*)card:(CGRect)fr title:(NSString*)title badge:(NSString*)badge{
    // EXP129 same structure as virtual panel: clear card, glass subview
    // (frame=bounds, autoresizing), fringe on card, water on top.
    UIView *card=[[UIView alloc] initWithFrame:fr];
    card.backgroundColor=[UIColor clearColor];
    card.layer.cornerRadius=18; card.layer.cornerCurve=kCACornerCurveContinuous;
    card.layer.shadowColor=[UIColor colorWithRed:0.06 green:0.12 blue:0.27 alpha:1].CGColor;
    card.layer.shadowOpacity=0.42; card.layer.shadowOffset=CGSizeMake(0,22); card.layer.shadowRadius=44;
    NSString *gm=nil; UIView *glass=BHVLocMakeGlass(18,&gm);
    glass.frame=card.bounds;
    glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    glass.userInteractionEnabled=NO;
    [card addSubview:glass];
    BHVLocApplyEdgeFringe(card,18);
    SWLog([NSString stringWithFormat:@"panel card glass=%@",gm?:@"none"]);
    UILabel *t=SWLabel(title,16,YES,nil); t.frame=CGRectMake(16,10,180,24); [card addSubview:t];
    UILabel *b=SWLabel(badge,11,YES,[UIColor secondaryLabelColor]);
    b.tag=900; b.textAlignment=NSTextAlignmentRight;
    b.frame=CGRectMake(fr.size.width-150,13,104,18); [card addSubview:b];
    UIButton *x=[UIButton buttonWithType:UIButtonTypeSystem];
    [x setTitle:@"✕" forState:UIControlStateNormal]; x.titleLabel.font=[UIFont systemFontOfSize:15 weight:UIFontWeightBold];
    x.tintColor=[UIColor secondaryLabelColor];
    x.frame=CGRectMake(fr.size.width-42,6,34,34);
    [x addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:x];
    UIView *water=BHVLocMakeWaterView(card.bounds,18);
    water.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    water.layer.cornerRadius=18; water.layer.cornerCurve=kCACornerCurveContinuous;
    water.clipsToBounds=YES; water.userInteractionEnabled=NO;
    [card addSubview:water];
    [self addSubview:card];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(.62*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ BHVLocSweepOnce(card); });
    return card;
}
- (void)bounce:(UIView*)v delay:(NSTimeInterval)d{
    CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:@"transform"];
    a.values=@[[NSValue valueWithCATransform3D:CATransform3DMakeScale(.82,.88,1)],
               [NSValue valueWithCATransform3D:CATransform3DMakeScale(1.045,.965,1)],
               [NSValue valueWithCATransform3D:CATransform3DMakeScale(.985,1.012,1)],
               [NSValue valueWithCATransform3D:CATransform3DIdentity]];
    a.keyTimes=@[@0,@.45,@.72,@1]; a.duration=.58; a.beginTime=CACurrentMediaTime()+d;
    a.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    [v.layer addAnimation:a forKey:@"swBounce"];
    CABasicAnimation *op=[CABasicAnimation animationWithKeyPath:@"opacity"];
    op.fromValue=@0; op.toValue=@1; op.duration=.25; op.beginTime=CACurrentMediaTime()+d;
    [v.layer addAnimation:op forKey:@"swFade"];
}
- (void)settingRow:(UIView*)card y:(CGFloat)y text:(NSString*)text field:(UITextField* __strong*)field val:(NSInteger)val
           unitBtn:(UIButton* __strong*)unitBtn unit:(NSInteger)unit unitSel:(SEL)unitSel
              tail:(NSString*)tail field2:(UITextField* __strong*)field2 val2:(NSInteger)val2 tail2:(NSString*)tail2{
    CGFloat x=16;
    UILabel *l=SWLabel(text,12,NO,nil); l.frame=CGRectMake(x,y,62,24); [card addSubview:l]; x+=64;
    *field=[self numField:CGRectMake(x,y,42,24) val:val]; [card addSubview:*field]; x+=46;
    UIButton *ub=[UIButton buttonWithType:UIButtonTypeSystem];
    [ub setTitle:SWUnits()[MIN(2,MAX(0,unit))] forState:UIControlStateNormal];
    ub.titleLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightBold];
    ub.frame=CGRectMake(x,y,34,24); ub.layer.cornerRadius=8;
    ub.backgroundColor=[[UIColor labelColor] colorWithAlphaComponent:.08];
    [ub addTarget:self action:unitSel forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:ub]; *unitBtn=ub; x+=38;
    UILabel *t=SWLabel(tail,12,NO,nil); t.frame=CGRectMake(x,y,64,24); [card addSubview:t]; x+=66;
    if(field2){ *field2=[self numField:CGRectMake(x,y,36,24) val:val2]; [card addSubview:*field2]; x+=40;
        UILabel *t2=SWLabel(tail2,12,NO,nil); t2.frame=CGRectMake(x,y,52,24); [card addSubview:t2]; }
}
- (UITextField*)numField:(CGRect)fr val:(NSInteger)val{
    UITextField *tf=[[UITextField alloc] initWithFrame:fr];
    tf.text=[NSString stringWithFormat:@"%ld",(long)val];
    tf.keyboardType=UIKeyboardTypeNumberPad; tf.textAlignment=NSTextAlignmentCenter;
    tf.font=[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    tf.backgroundColor=[[UIColor labelColor] colorWithAlphaComponent:.08];
    tf.layer.cornerRadius=8; tf.delegate=self;
    return tf;
}
- (void)switchRow:(UIView*)card y:(CGFloat)y text:(NSString*)text on:(BOOL)on sel:(SEL)sel{
    UILabel *l=SWLabel(text,13,YES,nil); l.frame=CGRectMake(16,y,180,26); [card addSubview:l];
    UISwitch *s=SWSwitch(on,self,sel); s.frame=CGRectMake(card.bounds.size.width-70,y-2,52,30); [card addSubview:s];
}
- (UITableView*)table:(CGRect)fr{
    UITableView *t=[[UITableView alloc] initWithFrame:fr style:UITableViewStylePlain];
    t.backgroundColor=[UIColor clearColor]; t.separatorStyle=UITableViewCellSeparatorStyleNone;
    t.dataSource=self; t.delegate=self; t.rowHeight=30; t.showsVerticalScrollIndicator=NO;
    return t;
}
- (UIButton*)bottomBtn:(CGRect)fr title:(NSString*)title sel:(SEL)sel{
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:title forState:UIControlStateNormal];
    b.titleLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    b.frame=fr; b.layer.cornerRadius=10;
    b.backgroundColor=[[UIColor labelColor] colorWithAlphaComponent:.08];
    [b addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
    return b;
}
- (void)refreshBadge{
    NSArray *rows=SWSpyRows();
    NSInteger total=rows.count?[[rows.firstObject objectForKey:@"total"] integerValue]:(NSInteger)SWLedger().count;
    _spyBadge.text=[NSString stringWithFormat:@"可疑 %lu / 共 %ld",(unsigned long)rows.count,(long)total];
}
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
- (void)spySwitch:(UISwitch*)s{ BHSetSwitch(BHKeySpyDetect,s.on); SWToast(s.on?@"你瞅啥？开（进访客页累计）":@"你瞅啥？关"); }
- (void)watchSwitch:(UISwitch*)s{ BHSetSwitch(BHKeyStalk,s.on); SWToast(s.on?@"瞅你咋滴！开（名单壳）":@"瞅你咋滴！关"); }
- (void)clearSpy{ SWSaveLedger(@{}); [self refreshBadge]; [_spyTable reloadData]; SWToast(@"可疑名单已清空"); }
- (void)addHint{ SWToast(@"在身边列表或主页长按头像加入"); [self close]; }
- (void)bgTap:(UITapGestureRecognizer*)g{
    CGPoint p=[g locationInView:self];
    for(UIView *s in self.subviews) if(CGRectContainsPoint(s.frame,p)) return;
    [self close];
}
- (void)close{
    [self endEditing:YES]; [self saveSettings];
    [UIView animateWithDuration:.28 animations:^{ self.alpha=0; } completion:^(BOOL f){ [self removeFromSuperview]; gPanel=nil; }];
}
- (NSInteger)tableView:(UITableView*)t numberOfRowsInSection:(NSInteger)s{
    return t==_spyTable?(NSInteger)SWSpyRows().count:(NSInteger)SWWatchList().count;
}
- (UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)ip{
    UITableViewCell *c=[t dequeueReusableCellWithIdentifier:@"sw"];
    if(!c) c=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"sw"];
    c.backgroundColor=[UIColor clearColor]; c.selectionStyle=UITableViewCellSelectionStyleNone;
    for(UIView *v in [c.contentView.subviews copy]) [v removeFromSuperview];
    NSDictionary *row=nil; NSString *right=nil;
    if(t==_spyTable){ NSArray *rows=SWSpyRows(); if(ip.row<(NSInteger)rows.count) row=rows[ip.row];
        right=row?[NSString stringWithFormat:@"%@ 次",row[@"count"]]:@""; }
    else { NSArray *rows=SWWatchList(); if(ip.row<(NSInteger)rows.count) row=rows[ip.row]; right=@"未接入"; }
    UIImageView *av=[[UIImageView alloc] initWithFrame:CGRectMake(6,3,24,24)];
    av.layer.cornerRadius=12; av.clipsToBounds=YES; av.contentMode=UIViewContentModeScaleAspectFill;
    av.backgroundColor=[[UIColor labelColor] colorWithAlphaComponent:.12];
    SWLoadImage(av,row[@"avatar"]); [c.contentView addSubview:av];
    UILabel *n=SWLabel(row[@"name"]?:@"",13,YES,nil); n.frame=CGRectMake(38,1,170,16); [c.contentView addSubview:n];
    UILabel *s=SWLabel(t==_spyTable?@"高频访问你":@"名单内 · 状态占位",10,NO,[UIColor secondaryLabelColor]);
    s.frame=CGRectMake(38,16,170,12); [c.contentView addSubview:s];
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
    if(row){ [self close]; dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(.3*NSEC_PER_SEC)),
        dispatch_get_main_queue(),^{ SWOpenProfile(row[@"uid"],row[@"name"]); }); }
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
}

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
    gMenu=menu; [kw addSubview:menu];
    CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:@"transform"];
    a.values=@[[NSValue valueWithCATransform3D:CATransform3DMakeScale(.85,.85,1)],
               [NSValue valueWithCATransform3D:CATransform3DMakeScale(1.04,1.04,1)],
               [NSValue valueWithCATransform3D:CATransform3DIdentity]];
    a.duration=.4; [menu.layer addAnimation:a forKey:@"swMenuBounce"];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(4*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        if(gMenu==menu){ [menu removeFromSuperview]; gMenu=nil; } });
    SWLog(@"entry longpress menu show");
}
@implementation BHSpyPanel (Menu)
+ (void)swMenuTap:(UIButton*)b{
    NSString *uid=objc_getAssociatedObject(b,@"swUid");
    NSString *name=objc_getAssociatedObject(b,@"swName");
    NSString *avatar=objc_getAssociatedObject(b,@"swAvatar");
    [gMenu removeFromSuperview]; gMenu=nil;
    if(b.tag==0){
        if(SWWatchHas(uid)) SWToast(@"已在瞅你咋滴名单");
        else { SWWatchAdd(uid,name,avatar); SWToast(@"已加入瞅你咋滴名单"); }
    } else BHSpyWatchPanelShow();
}
@end
@interface SWLongPress : UILongPressGestureRecognizer
@property(nonatomic,copy)NSString *uid,*swName,*avatar;
@end
@implementation SWLongPress @end
static void SWAttachLongPress(UIView *view,NSString *uid,NSString *name,NSString *avatar){
    if(!view||!uid.length) return;
    for(UIGestureRecognizer *g in view.gestureRecognizers)
        if([g isKindOfClass:[SWLongPress class]]){
            SWLongPress *lp=(SWLongPress*)g; lp.uid=uid; lp.swName=name; lp.avatar=avatar; return; }
    SWLongPress *lp=[[SWLongPress alloc] initWithTarget:[BHSpyPanel class] action:@selector(swLongPress:)];
    lp.minimumPressDuration=.48; lp.uid=uid; lp.swName=name; lp.avatar=avatar;
    view.userInteractionEnabled=YES;
    [view addGestureRecognizer:lp];
}
@implementation BHSpyPanel (LongPress)
+ (void)swLongPress:(SWLongPress*)lp{
    if(lp.state!=UIGestureRecognizerStateBegan) return;
    UIWindow *kw=SWWindow();
    CGPoint p=[lp locationInView:kw];
    SWShowMenu(lp.uid,lp.swName,lp.avatar,CGPointMake(p.x+8,p.y+8));
}
@end


// EXP129 album data: nearby model carries no photo URLs (dump evidence:
// _photos_count=0, no url arrays). Host fetch path from objc_meta:
// +[BDHomeAlbumManager fecthAllPhotosWithPage:userId:success:failure:]
// (host typo fecth). Fetch per visible user, throttled, cache +/-.
static NSMutableSet *gAlbumPending=nil, *gAlbumEmpty=nil;
static NSInteger gAlbumInflight=0;
static void SWExtractURLs(id o,NSMutableArray *out,int depth){
    if(!o||depth>3||out.count>=12) return;
    if([o isKindOfClass:[NSString class]]){ if([(NSString*)o hasPrefix:@"http"]) [out addObject:o]; return; }
    if([o isKindOfClass:[NSArray class]]){ for(id e in (NSArray*)o) SWExtractURLs(e,out,depth+1); return; }
    if([o isKindOfClass:[NSDictionary class]]){ for(id k in (NSDictionary*)o) SWExtractURLs(o[k],out,depth+1); return; }
    if([o isKindOfClass:[NSNumber class]]) return;
    NSDictionary *iv=SWIvars(o);
    for(NSString *k in iv) SWExtractURLs(iv[k],out,depth+1);
}
static void SWReloadNearby(void){
    static NSTimeInterval last=0; NSTimeInterval now=[[NSDate date] timeIntervalSince1970];
    if(now-last<1.0) return; last=now;
    if(!gNearbyVC) return;
    NSMutableArray *stack=[NSMutableArray arrayWithObject:gNearbyVC.view];
    while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
        if([v isKindOfClass:[UITableView class]]) [(UITableView*)v reloadData];
        [stack addObjectsFromArray:v.subviews]; }
}
static void SWFetchAlbum(long long uid){
    if(!uid||!BHSwitchEnabled(BHKeyNearbyAlbum)) return;
    if(!gAlbumCache) gAlbumCache=[NSMutableDictionary dictionary];
    if(!gAlbumPending) gAlbumPending=[NSMutableSet set];
    if(!gAlbumEmpty) gAlbumEmpty=[NSMutableSet set];
    if(gAlbumCache[@(uid)]||[gAlbumPending containsObject:@(uid)]||[gAlbumEmpty containsObject:@(uid)]) return;
    if(gAlbumInflight>=3) return;
    Class mgr=objc_getClass("BDHomeAlbumManager");
    SEL sel=NSSelectorFromString(@"fecthAllPhotosWithPage:userId:success:failure:");
    if(!mgr||![mgr respondsToSelector:sel]){
        static int n=0; if(n++<3) SWLog(@"album fetch no manager/selector"); return; }
    [gAlbumPending addObject:@(uid)]; gAlbumInflight++;
    SWLog([NSString stringWithFormat:@"album fetch uidHash=%04llx inflight=%ld",(uid&0xffff),(long)gAlbumInflight]);
    void (^ok)(id)=^(id resp){
        dispatch_async(dispatch_get_main_queue(),^{
            gAlbumInflight--; [gAlbumPending removeObject:@(uid)];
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
            if(uniq.count){ gAlbumCache[@(uid)]=uniq; SWReloadNearby(); }
            else [gAlbumEmpty addObject:@(uid)];
        });
    };
    void (^fail)(id)=^(id err){
        dispatch_async(dispatch_get_main_queue(),^{
            gAlbumInflight--; [gAlbumPending removeObject:@(uid)]; [gAlbumEmpty addObject:@(uid)];
            static int fn=0; if(fn++<5) SWLog([NSString stringWithFormat:@"album fetch fail cls=%@",NSStringFromClass([err class])]);
        });
    };
    @try{
        ((void(*)(id,SEL,int,id,id,id))objc_msgSend)(mgr,sel,1,[NSString stringWithFormat:@"%lld",uid],ok,fail);
    }@catch(NSException *e){
        gAlbumInflight--; [gAlbumPending removeObject:@(uid)];
        SWLog([NSString stringWithFormat:@"album fetch exception %@",e.name]);
    }
}

// ---------- nearby cell decoration ----------
static void (*gOrigSetUser)(id,SEL,id)=NULL;
static void SWDecorateCell(UIView *cell,id user){
    SWDumpOnce(user,@"nearbyUser");
    SWCacheProfile(user);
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
    if(avatar&&uid) SWAttachLongPress(avatar,uidStr,SWNameOf(user),SWAvatarOf(user));
    // attribute segment: append to body-type label
    for(UIView *v in [cell.subviews copy]) if(v.tag==12701||v.tag==12702||v.tag==12801||v.tag==12901) [v removeFromSuperview];
    // EXP129 dynamic-count pill covers attr chip: hide it while attr on
    for(UILabel *l in labels){
        if(l.text&&[l.text containsString:@"条动态"]){
            UIView *pill=l.superview?:l;
            pill.hidden=BHSwitchEnabled(BHKeyShowAttr);
        }
    }
    if(BHSwitchEnabled(BHKeyShowAttr)){
        NSString *attr=SWAttrOf(user);
        if(attr){
            NSSet *body=[NSSet setWithObjects:@"偏胖",@"微壮",@"匀称",@"肌肉",@"肉壮",@"偏瘦",@"壮硕",@"精壮",nil];
            for(UILabel *l in labels){
                NSString *base=[[l.text componentsSeparatedByString:@" / "] firstObject];
                if(base&&[body containsObject:base]){
                    if(![l.text isEqualToString:base]) l.text=base; // undo EXP129 mutation
                    // own chip right after host tag pill; host label never resized/truncated
                    UIView *pill=l.superview?:l;
                    CGRect pr=[pill convertRect:pill.bounds toView:cell];
                    CGFloat cw=MAX(30,[attr sizeWithAttributes:@{NSFontAttributeName:[UIFont systemFontOfSize:12]}].width+16);
                    UILabel *chip=[[UILabel alloc] initWithFrame:CGRectMake(CGRectGetMaxX(pr)+4,pr.origin.y,cw,pr.size.height)];
                    chip.tag=12901; chip.text=attr; chip.textAlignment=NSTextAlignmentCenter;
                    chip.font=[UIFont systemFontOfSize:12]; chip.textColor=[UIColor secondaryLabelColor];
                    chip.backgroundColor=[[UIColor labelColor] colorWithAlphaComponent:.07];
                    chip.layer.cornerRadius=6; chip.clipsToBounds=YES;
                    [cell addSubview:chip];
                    static int n=0; if(n++<10) SWLog([NSString stringWithFormat:@"attr shown %@ chipX=%.0f",attr,chip.frame.origin.x]);
                    break;
                }
            }
        }
    }
    // album strip under signature (overlay bottom of cell)
    if(BHSwitchEnabled(BHKeyNearbyAlbum)){
        NSArray *urls=SWAlbumURLs(user);
        if(!urls.count) SWFetchAlbum(uid);
        if(urls.count){
            CGFloat stripH=40, y=cell.bounds.size.height-stripH-2;
            { static int hn=0; if(hn++<5) SWLog([NSString stringWithFormat:@"album cellH=%.0f stripY=%.0f",cell.bounds.size.height,y]); }
            if(y>30){
                UIScrollView *strip=[[UIScrollView alloc] initWithFrame:CGRectMake(76,y,cell.bounds.size.width-84,stripH)];
                strip.tag=12701; strip.showsHorizontalScrollIndicator=NO;
                CGFloat x=0;
                for(NSString *u in [urls subarrayWithRange:NSMakeRange(0,MIN((NSUInteger)8,urls.count))]){
                    UIImageView *iv=[[UIImageView alloc] initWithFrame:CGRectMake(x,0,stripH,stripH)];
                    iv.layer.cornerRadius=8; iv.clipsToBounds=YES; iv.contentMode=UIViewContentModeScaleAspectFill;
                    iv.backgroundColor=[[UIColor labelColor] colorWithAlphaComponent:.1];
                    iv.userInteractionEnabled=YES;
                    objc_setAssociatedObject(iv,@"swURL",u,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                    [iv addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[BHSpyPanel class]
                                                                                     action:@selector(swThumbTap:)]];
                    SWLoadImage(iv,u);
                    [strip addSubview:iv]; x+=stripH+6;
                }
                strip.contentSize=CGSizeMake(x,stripH);
                [cell addSubview:strip];
                static int n=0; if(n++<10) SWLog([NSString stringWithFormat:@"album strip n=%lu",(unsigned long)urls.count]);
            }
        }
    }
}
@implementation BHSpyPanel (Thumb)
+ (void)swThumbTap:(UITapGestureRecognizer*)g{
    NSString *url=objc_getAssociatedObject(g.view,@"swURL");
    UIWindow *kw=SWWindow(); if(!kw||!url) return;
    UIView *bg=[[UIView alloc] initWithFrame:kw.bounds];
    bg.backgroundColor=[[UIColor blackColor] colorWithAlphaComponent:.92]; bg.tag=12702;
    UIImageView *iv=[[UIImageView alloc] initWithFrame:CGRectInset(kw.bounds,12,90)];
    iv.contentMode=UIViewContentModeScaleAspectFit;
    SWLoadImage(iv,url); [bg addSubview:iv];
    [bg addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[BHSpyPanel class]
                                                                     action:@selector(swBigTap:)]];
    [kw addSubview:bg];
    SWLog(@"album big view");
}
+ (void)swBigTap:(UITapGestureRecognizer*)g{ [g.view removeFromSuperview]; }
@end
static void sw_setUser(id self,SEL _cmd,id user){
    SWLog(@"entry BDNearbyListTableViewCell.setUser:");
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
        UIImageView *avatar=nil;
        NSMutableArray *stack=[NSMutableArray arrayWithObject:self];
        while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
            if([v isKindOfClass:[UIImageView class]]&&v.bounds.size.width>=56&&v.frame.origin.x<60) avatar=(UIImageView*)v;
            [stack addObjectsFromArray:v.subviews]; }
        if(!avatar) return;
        // name from largest label
        NSString *name=@""; CGFloat best=0;
        stack=[NSMutableArray arrayWithObject:self];
        while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
            if([v isKindOfClass:[UILabel class]]&&((UILabel*)v).text.length&&((UILabel*)v).font.pointSize>best){
                best=((UILabel*)v).font.pointSize; name=((UILabel*)v).text; }
            [stack addObjectsFromArray:v.subviews]; }
        // uid: match profile cache by name
        NSString *uid=nil;
        for(NSNumber *k in gProfile) if([gProfile[k][@"name"] isEqualToString:name]){ uid=[k stringValue]; break; }
        if(uid) SWAttachLongPress(avatar,uid,name,@"");
    }@catch(NSException *e){}
}

// ---------- chat card ----------
static UILabel *gChatCard=nil;
static void SWChatCardTick(void){
    if(!BHSwitchEnabled(BHKeyShowAttr)){ gChatCard.hidden=YES; return; }
    UIViewController *top=SWTopVC();
    NSString *cls=NSStringFromClass([top class]);
    BOOL isChat=[cls containsString:@"Chat"]&&![cls containsString:@"List"]&&![cls containsString:@"SessionList"];
    static NSMutableSet *seen=nil; if(!seen) seen=[NSMutableSet set];
    if(isChat&&![seen containsObject:cls]){ [seen addObject:cls]; SWLog([NSString stringWithFormat:@"probe chat VC cls=%@",cls]); }
    UIWindow *kw=SWWindow(); if(!kw||!isChat){ gChatCard.hidden=YES; return; }
    // match peer by nav title label text vs profile cache name
    NSString *title=top.navigationItem.title?:top.title;
    NSDictionary *prof=nil;
    if(title.length) for(NSNumber *k in gProfile)
        if([gProfile[k][@"name"] isEqualToString:title]){ prof=gProfile[k]; break; }
    if(!prof){ gChatCard.hidden=YES; return; }
    if(!gChatCard){
        gChatCard=[[UILabel alloc] init];
        gChatCard.numberOfLines=3; gChatCard.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        gChatCard.textColor=[UIColor systemPurpleColor]; gChatCard.textAlignment=NSTextAlignmentCenter;
    }
    if(gChatCard.superview!=kw){ [gChatCard removeFromSuperview]; [kw addSubview:gChatCard]; }
    NSDateFormatter *df=[[NSDateFormatter alloc] init]; df.dateFormat=@"yyyy-MM-dd HH:mm";
    gChatCard.text=[NSString stringWithFormat:@"%@ · %@岁\n%@cm %@kg\n%@",
        prof[@"attr"]?:@"",prof[@"age"]?:@"",prof[@"height"]?:@"",prof[@"weight"]?:@"",
        [df stringFromDate:[NSDate date]]];
    gChatCard.frame=CGRectMake(kw.bounds.size.width/2-70,kw.safeAreaInsets.top,150,52);
    gChatCard.hidden=NO;
    [kw bringSubviewToFront:gChatCard];
}

// ---------- nearby entry hooks + switch watch ----------
static void (*gOrigNearbyWillAppear)(id,SEL,BOOL)=NULL;
static void sw_nearbyWillAppear(id self,SEL _cmd,BOOL animated){
    SWLog(@"entry BDNearbyBViewController.viewWillAppear:");
    if(gOrigNearbyWillAppear) gOrigNearbyWillAppear(self,_cmd,animated);
    SWEnsureEntryIn((UIViewController*)self,@"willAppear");
    dispatch_async(dispatch_get_main_queue(),^{ SWEnsureEntryIn((UIViewController*)self,@"willAppear-async"); });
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
    UIViewController *top=SWTopVC(); if(!top) return;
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
void BHSpyWatchInstall(void){
    static BOOL done=NO; if(done) return; done=YES;
    SWLog(@"entry BHSpyWatchInstall");
    SWHook(objc_getClass("BDNearbyListTableViewCell"),@"setUser:",(IMP)sw_setUser,(IMP*)&gOrigSetUser,@"nearbyCell.setUser:");
    SWHook(objc_getClass("RecentlyVisitorViewController"),@"viewWillAppear:",(IMP)sw_visitorWillAppear,
           (IMP*)&gOrigVisitorWillAppear,@"visitor.viewWillAppear:");
    SWHook(objc_getClass("BDHomePageHeaderView"),@"layoutSubviews",(IMP)sw_headerLayout,
           (IMP*)&gOrigHeaderLayout,@"homeHeader.layoutSubviews");
    // EXP129 entry resident on nearby willAppear/layout, not scroll/timer only
    SWHook(objc_getClass("BDNearbyBViewController"),@"viewWillAppear:",(IMP)sw_nearbyWillAppear,
           (IMP*)&gOrigNearbyWillAppear,@"nearby.viewWillAppear:");
    SWHook(objc_getClass("BDNearbyBViewController"),@"viewDidLayoutSubviews",(IMP)sw_nearbyLayout,
           (IMP*)&gOrigNearbyLayout,@"nearby.viewDidLayoutSubviews");
    [NSTimer scheduledTimerWithTimeInterval:.6 repeats:YES block:^(NSTimer *t){
        @try{ SWEnsureEntry(); SWChatCardTick(); SWSwitchWatch(); }@catch(NSException *e){}
    }];
}
