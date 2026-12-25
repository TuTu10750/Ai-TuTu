//  BHListAlbum.m — EXP289：列表相册（公开 feed_pics + 私密相册合并；真实 delegate 行高）
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <Foundation/Foundation.h>
#import "BHListAlbum.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

static NSMutableDictionary<NSString *, NSArray *> *gCache = nil;
static NSMutableDictionary<NSNumber *, NSString *> *gRowUid = nil;
static NSMapTable *gCellUid = nil;
static NSMutableDictionary *gOrigHFR = nil;   // className -> NSValue(IMP)
static __weak id gTopFix = nil;
static BOOL gInstalled = NO, gDirty = NO, gReloadScheduled = NO;
static int gHit = 0, gLogHFR = 0, gLogStrip = 0;
#define STRIP_TAG 778899
#define STRIP_H 64.0
#define STRIP_MIN_H 130.0

static NSString *bh_digits(id s){ if(!s)return @""; if(![s isKindOfClass:[NSString class]])s=[s description]; NSMutableString*o=[NSMutableString string]; for(NSUInteger i=0;i<[(NSString*)s length];i++){unichar c=[(NSString*)s characterAtIndex:i]; if(c>='0'&&c<='9')[o appendFormat:@"%C",c];} return o; }
static NSString *bh_uidOfUser(id user){ NSString*u=@""; @try{u=bh_digits([user valueForKey:@"uid"]);}@catch(__unused NSException*e){} return u; }

static UITableView *bh_tableInView(UIView *root){
    if(!root) return nil;
    if([root isKindOfClass:[UITableView class]]) return (UITableView*)root;
    NSMutableArray *q=[NSMutableArray arrayWithObject:root];
    while(q.count){ UIView *v=q.firstObject; [q removeObjectAtIndex:0];
        if([v isKindOfClass:[UITableView class]]) return (UITableView*)v;
        for(UIView *s in v.subviews) [q addObject:s]; }
    return nil;
}
static UITableView *bh_currentTable(void){
    @try{ if(gTopFix){ id t=[gTopFix valueForKey:@"tableView"]; if([t isKindOfClass:[UITableView class]]) return (UITableView*)t; } }@catch(__unused NSException*e){}
    @try{ for(UIWindow *w in [UIApplication sharedApplication].windows){ UITableView *t=bh_tableInView(w); if(t) return t; } }@catch(__unused NSException*e){}
    return nil;
}

static void bh_scheduleReload(void);
static void bh_installHFR(Class cls);

// ---- 行高：装在 table 真实 delegate 类上（TopFixView 只是 dataSource）----
static double bh_hfr(id self, SEL _cmd, id tv, id ip){
    NSValue *v=gOrigHFR[NSStringFromClass([self class])];
    double (*orig)(id,SEL,id,id)=v?(double(*)(id,SEL,id,id))[v pointerValue]:NULL;
    double base=orig?orig(self,_cmd,tv,ip):80.0;
    if(!BHSwitchEnabled(BHKeyListAlbum)) return base;
    if(base<=0||base>2000) return base;
    NSInteger row=[(NSIndexPath*)ip row];
    NSString *uid=nil;
    @try{ NSArray *dl=[gTopFix valueForKey:@"dataList"]; if([dl isKindOfClass:[NSArray class]]&&row>=0&&row<(NSInteger)dl.count) uid=bh_uidOfUser(dl[row]); }@catch(__unused NSException*e){}
    if(!uid.length&&gRowUid) uid=gRowUid[@(row)];
    if(gLogHFR<40){ gLogHFR++; BHLog(@"[BHListAlbum] hfr row=%ld uid=%@ cache=%lu base=%.0f",(long)row,uid.length?uid:@"-",(unsigned long)(uid?gCache[uid].count:0),base); }
    if(uid.length&&gCache[uid].count) return base+STRIP_H;
    return base;
}
static void bh_installHFR(Class cls){
    if(!cls) return;
    if(!gOrigHFR) gOrigHFR=[NSMutableDictionary new];
    NSString *name=NSStringFromClass(cls);
    if(gOrigHFR[name]) return;
    SEL sel=@selector(tableView:heightForRowAtIndexPath:);
    Method m=class_getInstanceMethod(cls,sel);
    if(!m){ BHLog(@"[BHListAlbum] hfr miss cls=%@",name); return; }
    gOrigHFR[name]=[NSValue valueWithPointer:(void*)method_getImplementation(m)];
    if(!class_addMethod(cls,sel,(IMP)bh_hfr,method_getTypeEncoding(m)))
        method_setImplementation(m,(IMP)bh_hfr);
    BHLog(@"[BHListAlbum] hfr hook cls=%@ added=%d",name,class_getInstanceMethod(cls,sel)?1:0);
}

// ---- 安全刷新：只在列表不滚动时做一次 reloadData ----
static void bh_tryReload(int tries){
    UITableView *tv=bh_currentTable();
    if(tv&&!gTopFix) gTopFix=tv.dataSource;
    if(!tv||tv.window==nil){ gReloadScheduled=NO; return; }
    if(tv.isTracking||tv.isDragging||tv.isDecelerating){
        if(tries<20) dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.5*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ bh_tryReload(tries+1); });
        else gReloadScheduled=NO;
        return;
    }
    bh_installHFR([tv.delegate class]);
    [tv reloadData];
    gReloadScheduled=NO; gDirty=NO;
    BHLog(@"[BHListAlbum] reload idle ok tries=%d",tries);
}
static void bh_scheduleReload(void){
    if(gReloadScheduled) return; gReloadScheduled=YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.4*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ bh_tryReload(1); });
}

void BHListAlbumStore(NSString *uid, NSArray *urls){
    if(!uid.length) return;
    if(![NSThread isMainThread]){ NSString *u=[uid copy]; NSArray *a=[urls copy]; dispatch_async(dispatch_get_main_queue(),^{ BHListAlbumStore(u,a); }); return; }
    if(!gCache) gCache=[NSMutableDictionary new];
    NSString *k=bh_digits(uid); if(!k.length) return;
    NSMutableArray *merged=[NSMutableArray arrayWithArray:gCache[k]?:@[]];
    if([urls isKindOfClass:[NSArray class]]) for(id u in urls) if([u isKindOfClass:[NSString class]]&&[u length]&&![merged containsObject:u]) [merged addObject:u];
    if(merged.count>6) merged=[[merged subarrayWithRange:NSMakeRange(0,6)] mutableCopy];
    if([gCache[k] isEqualToArray:merged]&&gCache[k]) return;
    if(merged.count) gCache[k]=merged; else [gCache removeObjectForKey:k];
    gDirty=YES;
    BHLog(@"[BHListAlbum] store uid=%@ n=%lu",k,(unsigned long)merged.count);
    if(BHSwitchEnabled(BHKeyListAlbum)) bh_scheduleReload();
}

static void bh_loadURL(UIImageView *iv, NSString *url){
    if(![url isKindOfClass:[NSString class]]||!url.length) return;
    NSURL *u=[NSURL URLWithString:url]; if(!u) return;
    objc_setAssociatedObject(iv,@"bh_url",url,OBJC_ASSOCIATION_COPY_NONATOMIC);
    SEL s=NSSelectorFromString(@"sd_setImageWithURL:placeholderImage:options:completed:");
    if([iv respondsToSelector:s]){
        static int ln=0; if(ln++<24) BHLog(@"[BHListAlbum] image request hostSD=1 len=%lu",(unsigned long)url.length);
        void(^done)(UIImage*,NSError*,NSInteger,NSURL*)=^(UIImage*im,NSError*err,NSInteger cache,NSURL*finalURL){
            dispatch_async(dispatch_get_main_queue(),^{
                NSString *cur=objc_getAssociatedObject(iv,@"bh_url");
                if(cur&&[cur isEqualToString:url]&&im) iv.image=im;
                static int cn=0; if(cn++<24) BHLog(@"[BHListAlbum] image done ok=%d err=%ld cache=%ld",im?1:0,(long)err.code,(long)cache);
            });
        };
        IMP imp=[iv methodForSelector:s];
        ((void(*)(id,SEL,id,id,NSUInteger,id))imp)(iv,s,u,nil,0,done);
        return;
    }
    SEL s2=NSSelectorFromString(@"sd_setImageWithURL:placeholderImage:");
    if([iv respondsToSelector:s2]){ IMP imp=[iv methodForSelector:s2]; ((void(*)(id,SEL,id,id))imp)(iv,s2,u,nil); BHLog(@"[BHListAlbum] image request fallbackSD=1"); }
    else BHLog(@"[BHListAlbum] image request noSDSelector");
}

static void bh_attachStrip(UIView *cell, NSString *uid){
    UIView *host=[cell isKindOfClass:[UITableViewCell class]]?[(UITableViewCell*)cell contentView]:cell;
    NSArray *urls=uid?gCache[uid]:nil;
    UIScrollView *sv=(UIScrollView*)[host viewWithTag:STRIP_TAG];
    if(!urls.count){ if(sv) sv.hidden=YES; return; }
    CGFloat H=host.bounds.size.height;
    if(H<STRIP_MIN_H){ if(sv) sv.hidden=YES; if(gLogStrip<30){gLogStrip++;BHLog(@"[BHListAlbum] strip wait uid=%@ hostH=%.0f",uid,H);} return; }
    if(!sv){
        sv=[[UIScrollView alloc] initWithFrame:CGRectZero]; sv.tag=STRIP_TAG;
        sv.backgroundColor=[UIColor clearColor]; sv.showsHorizontalScrollIndicator=NO;
        sv.alwaysBounceHorizontal=YES; sv.clipsToBounds=YES;
        [host addSubview:sv];
    }
    NSString *key=[NSString stringWithFormat:@"%@|%lu|%@",uid,(unsigned long)urls.count,urls.firstObject];
    if(![objc_getAssociatedObject(sv,@"bh_strip_key") isEqualToString:key]){
        for(UIView *v in [sv.subviews copy]) [v removeFromSuperview];
        CGFloat s=54,gap=6,top=5,x=0;
        for(NSInteger i=0;i<(NSInteger)urls.count;i++){
            UIImageView *iv=[[UIImageView alloc] initWithFrame:CGRectMake(x+i*(s+gap),top,s,s)];
            iv.layer.cornerRadius=8; iv.layer.cornerCurve=kCACornerCurveContinuous;
            iv.clipsToBounds=YES; iv.contentMode=UIViewContentModeScaleAspectFill;
            iv.backgroundColor=[UIColor colorWithWhite:1 alpha:0.12];
            bh_loadURL(iv,urls[i]); [sv addSubview:iv];
        }
        sv.contentSize=CGSizeMake(MAX(host.bounds.size.width-95, x+urls.count*(s+gap)),STRIP_H);
        objc_setAssociatedObject(sv,@"bh_strip_key",key,OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
    CGFloat W=host.bounds.size.width>1?host.bounds.size.width:[UIScreen mainScreen].bounds.size.width;
    sv.frame=CGRectMake(87,MAX(0,H-STRIP_H),MAX(0,W-95),STRIP_H);
    sv.hidden=NO; [host bringSubviewToFront:sv];
    if(gHit<40){gHit++;BHLog(@"[BHListAlbum] strip uid=%@ n=%lu y=%.0f H=%.0f W=%.0f",uid,(unsigned long)urls.count,H-STRIP_H,H,W-95);}
}

static void handleSetUser(id self,id user){
    if(!BHSwitchEnabled(BHKeyListAlbum)) return;
    NSString *u=bh_uidOfUser(user); if(!u.length) return;
    if(!gCellUid) gCellUid=[NSMapTable weakToStrongObjectsMapTable];
    [gCellUid setObject:u forKey:self];
    static int hn=0; if(hn++<40) BHLog(@"[BHListAlbum] setUser uid=%@ cache=%lu cls=%@",u,(unsigned long)gCache[u].count,NSStringFromClass([self class]));
    if(gCache[u].count) bh_attachStrip(self,u);
    else { UIScrollView *old=(UIScrollView*)[([self isKindOfClass:[UITableViewCell class]]?[(UITableViewCell*)self contentView]:self) viewWithTag:STRIP_TAG]; if(old) old.hidden=YES; }
}

static void (*o_setUserList)(id,SEL,id);
static void f_setUserList(id self,SEL _cmd,id user){ if(o_setUserList)o_setUserList(self,_cmd,user); handleSetUser(self,user); }
static void (*o_setUserCard)(id,SEL,id);
static void f_setUserCard(id self,SEL _cmd,id user){ if(o_setUserCard)o_setUserCard(self,_cmd,user); handleSetUser(self,user); }
static void (*o_setUserGrid)(id,SEL,id);
static void f_setUserGrid(id self,SEL _cmd,id user){ if(o_setUserGrid)o_setUserGrid(self,_cmd,user); handleSetUser(self,user); }
static void (*o_setUserStyle2)(id,SEL,id);
static void f_setUserStyle2(id self,SEL _cmd,id user){ if(o_setUserStyle2)o_setUserStyle2(self,_cmd,user); handleSetUser(self,user); }

static id (*o_cellForRow)(id,SEL,id,id);
static id f_cellForRow(id self,SEL _cmd,id tv,id ip){
    gTopFix=self;
    id cell=o_cellForRow?o_cellForRow(self,_cmd,tv,ip):nil;
    if(BHSwitchEnabled(BHKeyListAlbum)&&cell){
        @try{
            NSString *uid=bh_uidOfUser([cell valueForKey:@"user"]);
            NSInteger row=[(NSIndexPath*)ip row];
            if(!gRowUid) gRowUid=[NSMutableDictionary new];
            if(uid.length) gRowUid[@(row)]=uid;
            if(!gCellUid) gCellUid=[NSMapTable weakToStrongObjectsMapTable];
            if(uid.length) [gCellUid setObject:uid forKey:cell];
            bh_installHFR([(UITableView*)tv delegate].class);
        }@catch(__unused NSException*e){}
    }
    return cell;
}

// 列表重新出现 → 安装行高并刷新一次
static void (*o_vda)(id,SEL,BOOL);
static void f_vda(id self,SEL c,BOOL a){
    if(o_vda) o_vda(self,c,a);
    if(!BHSwitchEnabled(BHKeyListAlbum)) return;
    dispatch_async(dispatch_get_main_queue(),^{
        UITableView *tv=bh_tableInView(((UIViewController*)self).view);
        if(tv){ if(!gTopFix) gTopFix=tv.dataSource; bh_installHFR([tv.delegate class]); bh_scheduleReload(); }
    });
}
static void (*o_vdl)(id,SEL);
static void f_vdl(id self,SEL _cmd){
    if(o_vdl) o_vdl(self,_cmd);
    if(!BHSwitchEnabled(BHKeyListAlbum)) return;
    UITableView *tv=bh_tableInView(((UIViewController*)self).view);
    if(tv){ if(!gTopFix) gTopFix=tv.dataSource; bh_installHFR([tv.delegate class]); if(gDirty) bh_scheduleReload(); }
}

static void bh_hookInst(const char*cls,const char*sel,IMP imp,IMP*slot){
    Class c=objc_getClass(cls); if(!c){BHLog(@"[BHListAlbum] miss %s",cls);return;}
    Method m=class_getInstanceMethod(c,NSSelectorFromString([NSString stringWithUTF8String:sel]));
    if(!m){BHLog(@"[BHListAlbum] miss %s.%s",cls,sel);return;}
    IMP o=method_setImplementation(m,imp); if(slot)*slot=o;
    BHLog(@"[BHListAlbum] hook %s.%s ok",cls,sel);
}

void BHListAlbumInstall(void){
    if(gInstalled) return; gInstalled=YES;
    bh_hookInst("BDNearbyListTableViewCell","setUser:",(IMP)f_setUserList,(IMP*)&o_setUserList);
    bh_hookInst("BDNearbyListCardCell","setUser:",(IMP)f_setUserCard,(IMP*)&o_setUserCard);
    bh_hookInst("BDNearbyGridView","setUser:",(IMP)f_setUserGrid,(IMP*)&o_setUserGrid);
    bh_hookInst("BDNearbyList_live_style2_TableViewCell","setUser:",(IMP)f_setUserStyle2,(IMP*)&o_setUserStyle2);
    bh_hookInst("BDNearbyTopFixView","tableView:cellForRowAtIndexPath:",(IMP)f_cellForRow,(IMP*)&o_cellForRow);
    bh_hookInst("BDNearbyBViewController","viewDidAppear:",(IMP)f_vda,(IMP*)&o_vda);
    bh_hookInst("BDNearbyBViewController","viewDidLayoutSubviews",(IMP)f_vdl,(IMP*)&o_vdl);
    BHLog(@"[BHListAlbum] install done (v12 public-merge/real-delegate-height) gateOn=%d", BHSwitchEnabled(BHKeyListAlbum)?1:0);
}
