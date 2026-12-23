#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>

static NSString *GLogPath(void){ return [NSHomeDirectory() stringByAppendingPathComponent:@"Documents/glassui.log"]; }
static void GFLog(NSString *s){
    @try{
        NSString *p=GLogPath();
        if(![[NSFileManager defaultManager] fileExistsAtPath:p]){ [[NSData data] writeToFile:p atomically:YES]; }
        NSFileHandle *h=[NSFileHandle fileHandleForWritingAtPath:p];
        if(h){ [h seekToEndOfFile]; [h writeData:[[s stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding]]; [h closeFile]; }
    }@catch(id e){}
}
#define GLOG(fmt, ...) do{ NSString *_s=[NSString stringWithFormat:fmt, ##__VA_ARGS__]; NSLog(@"[BluedGlassUI] %@",_s); GFLog(_s); }while(0)

static UIWindow *BHKeyWindow(void){
    UIWindow *kw=nil;
    @try{
        for(UIScene *sc in [UIApplication sharedApplication].connectedScenes){
            if(![sc isKindOfClass:[UIWindowScene class]]) continue;
            for(UIWindow *w in ((UIWindowScene*)sc).windows){ if(w.isKeyWindow){ kw=w; break; } }
            if(kw) break;
        }
    }@catch(NSException *e){}
    if(!kw){ @try{ kw=[UIApplication sharedApplication].keyWindow; }@catch(id e){} }
    return kw;
}

static UIView *BHGlassCard(CGFloat radius){
    UIView *card=[UIView new];
    card.backgroundColor=[UIColor clearColor];
    card.layer.cornerRadius=radius;
    card.layer.cornerCurve=kCACornerCurveContinuous;
    card.layer.shadowColor=[UIColor colorWithRed:0.06 green:0.12 blue:0.27 alpha:1].CGColor;
    card.layer.shadowOpacity=0.42;
    card.layer.shadowOffset=CGSizeMake(0,22);
    card.layer.shadowRadius=44;

    UIView *clip=[UIView new];
    clip.frame=card.bounds;
    clip.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    clip.layer.cornerRadius=radius; clip.layer.cornerCurve=kCACornerCurveContinuous;
    clip.clipsToBounds=YES; clip.userInteractionEnabled=NO;
    [card addSubview:clip];

    UIVisualEffectView *blur=[[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight]];
    blur.frame=clip.bounds; blur.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    blur.alpha=0.62; [clip addSubview:blur];

    CAGradientLayer *g=[CAGradientLayer layer];
    g.frame=clip.bounds; g.cornerRadius=radius;
    g.colors=@[(__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.30].CGColor,
               (__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.10].CGColor,
               (__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.20].CGColor];
    g.startPoint=CGPointMake(0,0); g.endPoint=CGPointMake(1,1);
    [clip.layer addSublayer:g];

    UIView *border=[UIView new];
    border.frame=clip.bounds; border.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    border.layer.cornerRadius=radius; border.layer.cornerCurve=kCACornerCurveContinuous;
    border.layer.borderWidth=1.0;
    border.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.55].CGColor;
    border.userInteractionEnabled=NO;
    [clip addSubview:border];
    return card;
}

static UIView *BHCircleGlass(CGFloat d){
    UIView *v=[UIView new]; v.frame=CGRectMake(0,0,d,d);
    v.backgroundColor=[UIColor colorWithWhite:1.0 alpha:0.55];
    v.layer.cornerRadius=d/2.0; v.layer.cornerCurve=kCACornerCurveContinuous;
    v.layer.borderWidth=1.5;
    v.layer.borderColor=[[UIColor colorWithRed:0.29 green:0.49 blue:1.0 alpha:0.9] CGColor];
    v.layer.shadowColor=[UIColor colorWithWhite:0.20 alpha:1].CGColor;
    v.layer.shadowOpacity=0.55; v.layer.shadowRadius=10; v.layer.shadowOffset=CGSizeMake(0,5);
    UIVisualEffectView *blur=[[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight]];
    blur.frame=v.bounds; blur.layer.cornerRadius=d/2.0; blur.clipsToBounds=YES;
    blur.userInteractionEnabled=NO; blur.alpha=0.7;
    [v addSubview:blur];
    return v;
}

static UILabel *BHLabelMake(NSString *t, CGFloat sz, UIColor *c, NSTextAlignment al){
    UILabel *l=[UILabel new]; l.text=t;
    l.font=[UIFont systemFontOfSize:sz weight:UIFontWeightMedium];
    l.textColor=c; l.backgroundColor=[UIColor clearColor]; l.textAlignment=al;
    return l;
}

@interface BHWaterRippleView : UIView
- (void)rippleAt:(CGPoint)p;
@end
@implementation BHWaterRippleView
- (void)rippleAt:(CGPoint)p{
    for(int i=0;i<4;i++){
        CGFloat d0=26.0+i*6.0, d1=148.0+i*34.0, dur=0.72+i*0.12;
        UIView *ring=[[UIView alloc] initWithFrame:CGRectMake(p.x-d0/2.0,p.y-d0/2.0,d0,d0)];
        ring.backgroundColor=[UIColor clearColor]; ring.userInteractionEnabled=NO;
        ring.layer.cornerRadius=d0/2.0; ring.layer.borderWidth=3.0;
        ring.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.95].CGColor;
        ring.layer.shadowColor=[UIColor colorWithWhite:0.32 alpha:1.0].CGColor;
        ring.layer.shadowOpacity=0.55; ring.layer.shadowRadius=3.0; ring.layer.shadowOffset=CGSizeMake(0,1.0);
        ring.alpha=0.95-i*0.12;
        [self addSubview:ring];
        [UIView animateWithDuration:dur delay:i*0.06 options:UIViewAnimationOptionCurveEaseOut animations:^{
            ring.frame=CGRectMake(p.x-d1/2.0,p.y-d1/2.0,d1,d1);
            ring.layer.cornerRadius=d1/2.0; ring.alpha=0.0;
        } completion:^(BOOL f){ [ring removeFromSuperview]; }];
    }
}
@end

@interface BHGlassPanel : UIView
@property(nonatomic,copy) void(^onClose)(void);
@end
@implementation BHGlassPanel
- (instancetype)initWithFrame:(CGRect)f{
    if(self=[super initWithFrame:f]){
        CGRect b=CGRectMake(0,0,f.size.width,f.size.height);
        UIView *glass=BHGlassCard(38); glass.frame=b; glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        [self addSubview:glass];
        BHWaterRippleView *water=[[BHWaterRippleView alloc] initWithFrame:b];
        water.userInteractionEnabled=NO; water.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; water.tag=7001;
        [self addSubview:water];
        UIColor *dark=[UIColor colorWithRed:0.14 green:0.19 blue:0.30 alpha:1];
        UIColor *mid=[UIColor colorWithRed:0.22 green:0.28 blue:0.40 alpha:1];
        UILabel *ttl=BHLabelMake(@"UI 风格 · 全液态玻璃",17,dark,NSTextAlignmentLeft);
        ttl.frame=CGRectMake(18,16,f.size.width-36,26); [self addSubview:ttl];
        UIView *seg=[[UIView alloc] initWithFrame:CGRectMake(16,56,f.size.width-32,36)];
        seg.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:0.34];
        seg.layer.cornerRadius=18; seg.layer.borderWidth=1.0;
        seg.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.55].CGColor; [self addSubview:seg];
        NSArray *names=@[@"热门",@"历史",@"收藏",@"自定"];
        CGFloat cw=(f.size.width-32-8)/4.0;
        for(int i=0;i<4;i++){ UILabel *t=BHLabelMake(names[i],13,mid,NSTextAlignmentCenter); t.frame=CGRectMake(4+i*cw,4,cw,28); [seg addSubview:t]; }
        UILabel *sl=BHLabelMake(@"玻璃开关",15,mid,NSTextAlignmentLeft); sl.frame=CGRectMake(18,118,140,26); [self addSubview:sl];
        UIView *sw=[[UIView alloc] initWithFrame:CGRectMake(f.size.width-18-54,116,54,32)];
        sw.backgroundColor=[UIColor colorWithRed:0.29 green:0.49 blue:1.0 alpha:0.55];
        sw.layer.cornerRadius=16; sw.layer.borderWidth=1.0;
        sw.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.75].CGColor;
        UIView *knob=[[UIView alloc] initWithFrame:CGRectMake(24,2,26,26)];
        knob.backgroundColor=[UIColor whiteColor]; knob.layer.cornerRadius=13; knob.layer.borderWidth=1.0;
        knob.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.95].CGColor;
        knob.layer.shadowColor=[UIColor colorWithWhite:0.25 alpha:1].CGColor; knob.layer.shadowOpacity=0.25; knob.layer.shadowRadius=4; knob.layer.shadowOffset=CGSizeMake(0,2);
        [sw addSubview:knob];
        sw.tag=8001; knob.tag=8002; sw.userInteractionEnabled=YES;
        [sw addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onSwitch:)]];
        [self addSubview:sw];
        UILabel *note=BHLabelMake(@"全液态玻璃 · 点面板任意处看水波纹",12,[UIColor colorWithRed:0.36 green:0.42 blue:0.52 alpha:1],NSTextAlignmentLeft);
        note.frame=CGRectMake(18,176,f.size.width-36,20); [self addSubview:note];
        UIView *ok=[[UIView alloc] initWithFrame:CGRectMake(16,f.size.height-64,f.size.width-32,46)];
        ok.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:0.42];
        ok.layer.cornerRadius=23; ok.layer.borderWidth=1.5;
        ok.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.70].CGColor; ok.userInteractionEnabled=YES;
        UILabel *okl=BHLabelMake(@"完成",15,[UIColor colorWithRed:0.12 green:0.17 blue:0.28 alpha:1],NSTextAlignmentCenter);
        okl.frame=CGRectMake(0,0,ok.bounds.size.width,ok.bounds.size.height); [ok addSubview:okl]; [self addSubview:ok];
        [ok addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onDone)]];
        [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onTap:)]];
    }
    return self;
}
- (void)onTap:(UITapGestureRecognizer*)g{
    CGPoint p=[g locationInView:self];
    for(UIView *v in self.subviews){ if(v.tag==7001 && [v isKindOfClass:[BHWaterRippleView class]]) [(BHWaterRippleView*)v rippleAt:p]; }
}
- (void)onDone{ if(self.onClose) self.onClose(); }
- (void)onSwitch:(UITapGestureRecognizer*)g{
    UIView *sw=g.view;
    UIView *knob=[sw viewWithTag:8002];
    BOOL toRight=(knob.frame.origin.x < sw.bounds.size.width/2.0);
    [UIView animateWithDuration:0.28 delay:0 usingSpringWithDamping:0.7 initialSpringVelocity:0.5 options:0 animations:^{
        CGRect f=knob.frame; f.origin.x = toRight ? (sw.bounds.size.width-26-2) : 2; knob.frame=f;
        sw.backgroundColor = toRight ? [UIColor colorWithRed:0.29 green:0.49 blue:1.0 alpha:0.55] : [[UIColor whiteColor] colorWithAlphaComponent:0.30];
    } completion:nil];
}
@end

@interface BHUIEntryBall : UIView
@end
@implementation BHUIEntryBall
- (instancetype)initWithFrame:(CGRect)f{
    if(self=[super initWithFrame:f]){
        UIView *g=BHCircleGlass(f.size.width);
        g.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        [self addSubview:g];
        UILabel *l=BHLabelMake(@"UI",15,[UIColor colorWithRed:0.10 green:0.16 blue:0.30 alpha:1],NSTextAlignmentCenter);
        l.frame=self.bounds; l.font=[UIFont systemFontOfSize:15 weight:UIFontWeightBold]; [self addSubview:l];
        [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onTap)]];
        [self addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPan:)]];
    }
    return self;
}
- (void)onTap{ GLOG(@"ball tap"); extern void BHPresentPanel(void); BHPresentPanel(); }
- (void)onPan:(UIPanGestureRecognizer *)g{
    CGPoint t=[g translationInView:self.superview];
    self.center=CGPointMake(self.center.x+t.x,self.center.y+t.y);
    [g setTranslation:CGPointMake(0,0) inView:self.superview];
}
@end

static UIView *gDim=nil;
static BHGlassPanel *gPanel=nil;
void BHPresentPanel(void){
    UIWindow *kw=BHKeyWindow(); if(!kw){ GLOG(@"panel no window"); return; }
    if(gPanel){
        [UIView animateWithDuration:0.2 animations:^{ gPanel.alpha=0; gDim.alpha=0; } completion:^(BOOL f){
            [gPanel removeFromSuperview]; [gDim removeFromSuperview]; gPanel=nil; gDim=nil;
        }];
        return;
    }
    CGRect b=kw.bounds;
    gDim=[[UIView alloc] initWithFrame:b]; gDim.backgroundColor=[UIColor colorWithWhite:0 alpha:0.28];
    [kw addSubview:gDim];
    CGFloat W=332,H=480;
    gPanel=[[BHGlassPanel alloc] initWithFrame:CGRectMake((b.size.width-W)/2.0,(b.size.height-H)/2.0,W,H)];
    __weak typeof(gPanel) wp=gPanel;
    gPanel.onClose=^{
        UIView *p=wp;
        [UIView animateWithDuration:0.2 animations:^{ p.alpha=0; gDim.alpha=0; } completion:^(BOOL f){
            [p removeFromSuperview]; [gDim removeFromSuperview]; gPanel=nil; gDim=nil;
        }];
    };
    [kw addSubview:gPanel];
    gPanel.alpha=0;
    gPanel.transform=CGAffineTransformMakeScale(0.92,0.92);
    gDim.alpha=0;
    [UIView animateWithDuration:0.42 delay:0 usingSpringWithDamping:0.88 initialSpringVelocity:0.25 options:UIViewAnimationOptionCurveEaseOut|UIViewAnimationOptionBeginFromCurrentState animations:^{
        gPanel.alpha=1; gPanel.transform=CGAffineTransformIdentity; gDim.alpha=1;
    } completion:nil];
    GLOG(@"panel shown");
}

static void BHInstallBall(int attempt){
    UIWindow *kw=BHKeyWindow();
    if(!kw){ GLOG(@"install: no window attempt=%d",attempt); if(attempt<10){ dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(1.0*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ BHInstallBall(attempt+1); }); } return; }
    if([kw viewWithTag:987654]){ return; }
    BHUIEntryBall *ball=[[BHUIEntryBall alloc] initWithFrame:CGRectMake(kw.bounds.size.width-72,kw.bounds.size.height*0.4,56,56)];
    ball.tag=987654;
    [kw addSubview:ball];
    [kw bringSubviewToFront:ball];
    GLOG(@"ball added attempt=%d win=%@ size=%.0fx%.0f",attempt,NSStringFromClass([kw class]),kw.bounds.size.width,kw.bounds.size.height);
}

// ---- 身边页信息标签玻璃化（hook 宿主 BDNearbyListPublicUserInfoView.layoutSubviews）----
static void BHGlassifyCapsule(UIView *v){
    if(!v || [v viewWithTag:88001]) return;
    CGFloat h=v.bounds.size.height, w=v.bounds.size.width;
    if(h<10||h>20||w<20||w>320) return;
    UIVisualEffectView *blur=[[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight]];
    blur.frame=v.bounds; blur.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    blur.userInteractionEnabled=NO; blur.alpha=0.55; blur.tag=88001;
    blur.layer.cornerRadius=v.layer.cornerRadius; blur.clipsToBounds=YES;
    [v insertSubview:blur atIndex:0];
    v.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:0.30];
    v.layer.borderWidth=1.0;
    v.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.55].CGColor;
}
static void BHSkinInfoView(UIView *root){
    if(!root) return;
    for(UIView *v in root.subviews){
        CGFloat h=v.bounds.size.height;
        UIColor *bg=v.backgroundColor; CGFloat r=0,g=0,b=0,a=0;
        @try{ [bg getRed:&r green:&g blue:&b alpha:&a]; }@catch(id e){}
        BOOL grayCapsule=(a>0.02 && a<0.25 && r<0.3 && g<0.3 && b<0.3);
        if(grayCapsule && h>=10 && h<=20){ BHGlassifyCapsule(v); }
    }
}
static void (*gOrigInfoLayout)(id,SEL)=NULL;
static void BHSwizInfoLayout(id self, SEL _cmd){
    if(gOrigInfoLayout) gOrigInfoLayout(self,_cmd);
    @try{ BHSkinInfoView((UIView*)self); }@catch(id e){}
}
static void BHSwizzleInfo(void){
    Class c=objc_getClass("BDNearbyListPublicUserInfoView");
    if(!c){ GLOG(@"no info class"); return; }
    SEL s=@selector(layoutSubviews);
    Method m=class_getInstanceMethod(c,s);
    if(!m){ GLOG(@"no layoutSubviews"); return; }
    gOrigInfoLayout=(void(*)(id,SEL))method_getImplementation(m);
    method_setImplementation(m,(IMP)BHSwizInfoLayout);
    GLOG(@"swizzled %@ layoutSubviews",NSStringFromClass(c));
}

__attribute__((constructor)) static void BHUIBoot(void){
    GLOG(@"ctor v0.2.0");
    BHSwizzleInfo();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(1.5*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ BHInstallBall(0); });
}
