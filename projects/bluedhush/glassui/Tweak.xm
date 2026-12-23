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

// ===== 玻璃表面：三层降级 + 三环边缘 =====
static UIView *BHGlassCard(CGFloat radius){
    UIView *card=[UIView new];
    card.backgroundColor=[UIColor clearColor];
    card.layer.cornerRadius=radius;
    card.layer.cornerCurve=kCACornerCurveContinuous;
    card.layer.shadowColor=[UIColor colorWithRed:0.06 green:0.12 blue:0.27 alpha:1].CGColor;
    card.layer.shadowOpacity=0.42; card.layer.shadowOffset=CGSizeMake(0,22); card.layer.shadowRadius=44;

    UIView *clip=[UIView new];
    clip.frame=card.bounds; clip.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    clip.layer.cornerRadius=radius; clip.layer.cornerCurve=kCACornerCurveContinuous;
    clip.clipsToBounds=YES; clip.userInteractionEnabled=NO;
    [card addSubview:clip];

    UIVisualEffectView *blur=[[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight]];
    blur.frame=clip.bounds; blur.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    blur.alpha=0.62; [clip addSubview:blur];

    CAGradientLayer *tint=[CAGradientLayer layer];
    tint.frame=clip.bounds; tint.cornerRadius=radius;
    tint.colors=@[(__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.30].CGColor,
                  (__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.10].CGColor,
                  (__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.20].CGColor];
    tint.locations=@[@0.0,@0.45,@1.0]; tint.startPoint=CGPointMake(0,0); tint.endPoint=CGPointMake(0.75,1); tint.name=@"bhvTintGrad";
    [clip.layer addSublayer:tint];

    CAGradientLayer *refl=[CAGradientLayer layer];
    refl.frame=clip.bounds; refl.cornerRadius=radius;
    refl.colors=@[(__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.28].CGColor,
                  (__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor,
                  (__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.14].CGColor];
    refl.locations=@[@0.0,@0.55,@1.0]; refl.startPoint=CGPointMake(0,0); refl.endPoint=CGPointMake(1,1); refl.name=@"bhvReflect";
    [clip.layer addSublayer:refl];

    // 三环边缘
    UIView *ringR=[UIView new]; ringR.tag=9000; ringR.userInteractionEnabled=NO;
    ringR.layer.cornerRadius=radius; ringR.layer.cornerCurve=kCACornerCurveContinuous;
    ringR.layer.borderWidth=1.6; ringR.layer.borderColor=[UIColor colorWithRed:1.0 green:0.43 blue:0.43 alpha:0.42].CGColor;
    ringR.frame=card.bounds; ringR.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    [card addSubview:ringR];
    UIView *ringB=[UIView new]; ringB.tag=9001; ringB.userInteractionEnabled=NO;
    ringB.layer.cornerRadius=radius; ringB.layer.cornerCurve=kCACornerCurveContinuous;
    ringB.layer.borderWidth=3.2; ringB.layer.borderColor=[UIColor colorWithRed:0.43 green:0.75 blue:1.0 alpha:0.32].CGColor;
    ringB.frame=card.bounds; ringB.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    [card addSubview:ringB];
    UIView *ringW=[UIView new]; ringW.tag=9002; ringW.userInteractionEnabled=NO;
    ringW.layer.cornerRadius=radius; ringW.layer.cornerCurve=kCACornerCurveContinuous;
    ringW.layer.borderWidth=1.2; ringW.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.85].CGColor;
    ringW.frame=card.bounds; ringW.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    [card addSubview:ringW];
    return card;
}

// ===== 背板水体（heightfield）=====
#define BHW_GW 166
#define BHW_GH 190
@interface BHWaterView : UIView
- (void)disturbAt:(CGPoint)p radius:(CGFloat)r strength:(float)s;
- (void)stopAll;
@end
@implementation BHWaterView {
    float *_prev; float *_curr; CADisplayLink *_link; NSInteger _calm; NSInteger _frames;
}
- (instancetype)initWithFrame:(CGRect)f{
    if(self=[super initWithFrame:f]){
        _prev=(float*)calloc(BHW_GW*BHW_GH,sizeof(float));
        _curr=(float*)calloc(BHW_GW*BHW_GH,sizeof(float));
        self.userInteractionEnabled=NO; self.backgroundColor=[UIColor clearColor]; self.opaque=NO;
        self.layer.magnificationFilter=kCAFilterLinear; self.layer.minificationFilter=kCAFilterLinear;
        self.layer.cornerRadius=f.size.width>0? 0:0; // 圆角由调用者设
    }
    return self;
}
- (void)layoutSubviews{ [super layoutSubviews]; for(CALayer *l in self.layer.sublayers){ l.frame=self.bounds; } }
- (void)disturbAt:(CGPoint)p radius:(CGFloat)r strength:(float)s{
    if(!_prev) return;
    CGFloat W=self.bounds.size.width, H=self.bounds.size.height; if(W<2||H<2) return;
    int gx=(int)round(p.x/W*BHW_GW), gy=(int)round(p.y/H*BHW_GH);
    int gr=(int)MAX(1,round(r/W*BHW_GW));
    for(int y=-gr;y<=gr;y++)for(int x=-gr;x<=gr;x++){
        float d=sqrtf((float)(x*x+y*y)); if(d>gr) continue;
        int px=gx+x,py=gy+y; if(px<1||py<1||px>=BHW_GW-1||py>=BHW_GH-1) continue;
        _prev[py*BHW_GW+px]+=s*cosf(d/(float)gr*(float)M_PI/2.0f);
    }
    [self startIfNeeded];
}
- (void)startIfNeeded{ if(_link) return; _calm=0; _link=[CADisplayLink displayLinkWithTarget:self selector:@selector(tick)]; [_link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes]; }
- (void)tick{
    float maxA=0;
    for(int y=1;y<BHW_GH-1;y++)for(int x=1;x<BHW_GW-1;x++){
        int i=y*BHW_GW+x;
        float v=((_prev[i-1]+_prev[i+1]+_prev[i-BHW_GW]+_prev[i+BHW_GW])/2.0f-_curr[i])*0.985f;
        _curr[i]=v; float av=fabsf(v); if(av>maxA)maxA=av;
    }
    float *t=_prev;_prev=_curr;_curr=t;
    [self render];
    _frames++;
    if(maxA<=0.012f) _calm++; else _calm=0;
    if(_calm>=30){ [self stopAll]; }
}
- (void)render{
    if(!_prev) return;
    size_t n=(size_t)BHW_GW*BHW_GH;
    uint8_t *buf=(uint8_t*)calloc(n,4); if(!buf) return;
    for(int y=1;y<BHW_GH-1;y++)for(int x=1;x<BHW_GW-1;x++){
        int i=y*BHW_GW+x;
        float dx=_prev[i-1]-_prev[i+1], dy=_prev[i-BHW_GW]-_prev[i+BHW_GW];
        float shade=dx*1.5f+dy*2.1f; int o=i*4; int a;
        if(shade>0){ a=(int)fminf(165.0f,shade*125.0f); buf[o]=buf[o+1]=buf[o+2]=(uint8_t)(255*(a/255.0f)); }
        else { a=(int)fminf(52.0f,-shade*46.0f); buf[o]=buf[o+1]=buf[o+2]=(uint8_t)(120*(a/255.0f)); }
        buf[o+3]=(uint8_t)a;
    }
    CGColorSpaceRef cs=CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx=CGBitmapContextCreate(buf,BHW_GW,BHW_GH,8,BHW_GW*4,cs,kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big);
    if(ctx){ CGImageRef img=CGBitmapContextCreateImage(ctx); if(img){ self.layer.contents=(__bridge_transfer id)img; } CGContextRelease(ctx); }
    CGColorSpaceRelease(cs); free(buf);
}
- (void)stopAll{
    if(_link){ [_link invalidate]; _link=nil; }
    if(_prev) memset(_prev,0,sizeof(float)*BHW_GW*BHW_GH);
    if(_curr) memset(_curr,0,sizeof(float)*BHW_GW*BHW_GH);
    self.layer.contents=nil;
    GLOG(@"water stop frames=%ld",(long)_frames); _frames=0;
}
@end

// ===== 玻璃开关 54x32 =====
@interface BHGlassSwitch : UIControl
- (void)setSwOn:(BOOL)on;
@end
@implementation BHGlassSwitch { UIView *_inner; UIView *_knob; BOOL _swOn; }
- (instancetype)initWithFrame:(CGRect)f{
    if(self=[super initWithFrame:f]){
        self.layer.cornerRadius=f.size.height/2.0; self.layer.cornerCurve=kCACornerCurveContinuous;
        self.backgroundColor=[UIColor colorWithWhite:1 alpha:0.28];
        self.layer.borderWidth=1.4; self.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.42].CGColor;
        _inner=[UIView new]; _inner.frame=self.bounds; _inner.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        _inner.layer.cornerRadius=f.size.height/2.0; _inner.layer.borderWidth=1.2;
        _inner.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.95].CGColor; _inner.userInteractionEnabled=NO;
        [self addSubview:_inner];
        _knob=[UIView new]; _knob.frame=CGRectMake(2,2,f.size.height-4,f.size.height-4);
        _knob.layer.cornerRadius=(f.size.height-4)/2.0; _knob.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:0.97];
        _knob.layer.borderWidth=1.2; _knob.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.9].CGColor;
        _knob.layer.shadowColor=[UIColor colorWithWhite:0.25 alpha:1].CGColor; _knob.layer.shadowOpacity=0.22; _knob.layer.shadowRadius=4; _knob.layer.shadowOffset=CGSizeMake(0,2);
        _knob.userInteractionEnabled=NO; [self addSubview:_knob];
        [self addTarget:self action:@selector(onUp) forControlEvents:UIControlEventTouchUpInside];
    }
    return self;
}
- (void)setSwOn:(BOOL)on{ _swOn=on; [UIView animateWithDuration:0.30 delay:0 usingSpringWithDamping:0.66 initialSpringVelocity:0.6 options:UIViewAnimationOptionBeginFromCurrentState animations:^{
    CGRect f=_knob.frame; f.origin.x = on ? (self.bounds.size.width-f.size.width-2) : 2; _knob.frame=f;
    self.backgroundColor = on ? [UIColor colorWithRed:0.29 green:0.49 blue:1.0 alpha:0.55] : [UIColor colorWithWhite:1 alpha:0.28];
} completion:nil]; }
- (void)onUp{ [self setSwOn:!_swOn];
    UIImpactFeedbackGenerator *g=[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight]; [g impactOccurred]; }
@end

// ===== 波纹环 + 扰动 =====
static void BHRipple(UIView *card, BHWaterView *water, CGPoint p, int rings){
    int n=rings>0?rings:3; if(n>6)n=6;
    for(int i=0;i<n;i++){
        CGFloat d0=26.0+i*6.0, d1=148.0+i*34.0, dur=0.72+i*0.12;
        UIView *ring=[[UIView alloc] initWithFrame:CGRectMake(p.x-d0/2.0,p.y-d0/2.0,d0,d0)];
        ring.backgroundColor=[UIColor clearColor]; ring.userInteractionEnabled=NO;
        ring.layer.cornerRadius=d0/2.0; ring.layer.borderWidth=3.0;
        ring.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.95].CGColor;
        ring.layer.shadowColor=[UIColor colorWithWhite:1.0 alpha:1.0].CGColor;
        ring.layer.shadowOpacity=0.55; ring.layer.shadowRadius=3.0; ring.layer.shadowOffset=CGSizeMake(0,1.0);
        ring.alpha=0.95-i*0.12;
        [card addSubview:ring];
        [UIView animateWithDuration:dur delay:i*0.06 options:UIViewAnimationOptionCurveEaseOut animations:^{
            ring.frame=CGRectMake(p.x-d1/2.0,p.y-d1/2.0,d1,d1);
            ring.layer.cornerRadius=d1/2.0; ring.alpha=0.0;
        } completion:^(BOOL f){ [ring removeFromSuperview]; }];
    }
    if(water){ [water disturbAt:p radius:10 strength:14]; [water disturbAt:CGPointMake(p.x-26,p.y-18) radius:8 strength:6]; }
}

// ===== 扫光 =====
static void BHSweep(UIView *card, CGFloat radius){
    UIView *clip=[UIView new]; clip.frame=card.bounds; clip.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    clip.layer.cornerRadius=radius; clip.layer.cornerCurve=kCACornerCurveContinuous; clip.clipsToBounds=YES; clip.userInteractionEnabled=NO;
    [card addSubview:clip];
    CGFloat w=card.bounds.size.width;
    UIView *bar=[[UIView alloc] initWithFrame:CGRectMake(-w*0.5,0,w*0.5,card.bounds.size.height)];
    bar.userInteractionEnabled=NO;
    CAGradientLayer *g=[CAGradientLayer layer]; g.frame=bar.bounds;
    g.colors=@[(__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor,
               (__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.16].CGColor,
               (__bridge id)[[UIColor whiteColor] colorWithAlphaComponent:0.0].CGColor];
    g.startPoint=CGPointMake(0,0); g.endPoint=CGPointMake(1,0.3);
    [bar.layer addSublayer:g];
    [clip addSubview:bar];
    [UIView animateWithDuration:0.5 delay:0 options:UIViewAnimationOptionCurveLinear animations:^{
        bar.frame=CGRectMake(w,0,w*0.5,card.bounds.size.height);
    } completion:^(BOOL f){ [clip removeFromSuperview]; }];
}

// ===== 效果面板 =====
@interface BHGlassPanel : UIView <UIGestureRecognizerDelegate>
@property(nonatomic,copy) void(^onClose)(void);
- (void)playEnter;
@end
@implementation BHGlassPanel {
    BHWaterView *_water; BHGlassSwitch *_sw1; BHGlassSwitch *_sw2;
}
- (instancetype)initWithFrame:(CGRect)f{
    if(self=[super initWithFrame:f]){
        UIView *glass=BHGlassCard(38); glass.frame=self.bounds; glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        [self addSubview:glass];
        _water=[[BHWaterView alloc] initWithFrame:self.bounds];
        _water.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        _water.layer.cornerRadius=38; _water.layer.cornerCurve=kCACornerCurveContinuous; _water.clipsToBounds=YES;
        [self addSubview:_water];

        UIColor *dark=[UIColor colorWithRed:0.14 green:0.19 blue:0.30 alpha:1];
        UILabel *ttl=[UILabel new]; ttl.text=@"液态玻璃"; ttl.font=[UIFont systemFontOfSize:17 weight:UIFontWeightSemibold]; ttl.textColor=dark;
        ttl.frame=CGRectMake(18,16,220,24); [self addSubview:ttl];
        UILabel *hint=[UILabel new]; hint.text=@"点空白起波 · 拨开关 · 按按钮"; hint.font=[UIFont systemFontOfSize:12]; hint.textColor=[UIColor colorWithRed:0.30 green:0.36 blue:0.46 alpha:1];
        hint.frame=CGRectMake(18,42,290,18); [self addSubview:hint];

        _sw1=[[BHGlassSwitch alloc] initWithFrame:CGRectMake(f.size.width-18-54,96,54,32)]; [_sw1 setSwOn:YES]; [self addSubview:_sw1];
        UILabel *l1=[UILabel new]; l1.text=@"开关 A"; l1.font=[UIFont systemFontOfSize:14]; l1.textColor=[UIColor colorWithRed:0.2 green:0.26 blue:0.38 alpha:1];
        l1.frame=CGRectMake(18,100,140,24); [self addSubview:l1];
        _sw2=[[BHGlassSwitch alloc] initWithFrame:CGRectMake(f.size.width-18-54,146,54,32)]; [self addSubview:_sw2];
        UILabel *l2=[UILabel new]; l2.text=@"开关 B"; l2.font=[UIFont systemFontOfSize:14]; l2.textColor=[UIColor colorWithRed:0.2 green:0.26 blue:0.38 alpha:1];
        l2.frame=CGRectMake(18,150,140,24); [self addSubview:l2];

        UIView *btn=[UIView new]; btn.frame=CGRectMake(18,f.size.height-62,f.size.width-36,46);
        btn.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:0.42];
        btn.layer.cornerRadius=23; btn.layer.borderWidth=1.5; btn.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.7].CGColor;
        UILabel *bl=[UILabel new]; bl.text=@"完成"; bl.font=[UIFont systemFontOfSize:15 weight:UIFontWeightSemibold]; bl.textColor=[UIColor colorWithRed:0.12 green:0.17 blue:0.28 alpha:1];
        bl.textAlignment=NSTextAlignmentCenter; bl.frame=btn.bounds; [btn addSubview:bl];
        UITapGestureRecognizer *bt=[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapDone:)];
        [btn addGestureRecognizer:bt]; btn.userInteractionEnabled=YES; btn.tag=7100;
        [self addSubview:btn];

        UITapGestureRecognizer *tap=[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapCard:)];
        tap.cancelsTouchesInView=NO; tap.delegate=self;
        [self addGestureRecognizer:tap];
    }
    return self;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceiveTouch:(UITouch *)t{
    UIView *v=t.view;
    if([v isKindOfClass:[UIControl class]] || [v isKindOfClass:[UISwitch class]]) return NO;
    if(v.tag==7100) return NO;
    return YES;
}
- (void)tapCard:(UITapGestureRecognizer*)g{ CGPoint p=[g locationInView:self]; BHRipple(self,_water,p,3); }
- (void)tapDone:(UITapGestureRecognizer*)g{ CGPoint p=[g locationInView:self]; BHRipple(self,_water,p,4); if(self.onClose) self.onClose(); }
- (void)playEnter{
    self.alpha=0; self.transform=CGAffineTransformMakeScale(0.94,0.94);
    [UIView animateWithDuration:0.42 delay:0 usingSpringWithDamping:0.88 initialSpringVelocity:0.25 options:UIViewAnimationOptionCurveEaseOut|UIViewAnimationOptionBeginFromCurrentState animations:^{
        self.alpha=1; self.transform=CGAffineTransformIdentity;
    } completion:^(BOOL f){ self.alpha=1; self.transform=CGAffineTransformIdentity; BHSweep(self,38); GLOG(@"entrance landed"); }];
    GLOG(@"entrance start");
}
@end

// ===== 球 & 呼出 =====
@interface BHUIEntryBall : UIView @end
@implementation BHUIEntryBall
- (instancetype)initWithFrame:(CGRect)f{
    if(self=[super initWithFrame:f]){
        UIView *g=[UIView new]; g.frame=self.bounds; g.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        g.backgroundColor=[UIColor colorWithWhite:1 alpha:0.55]; g.layer.cornerRadius=f.size.width/2.0;
        g.layer.borderWidth=1.5; g.layer.borderColor=[UIColor colorWithRed:0.29 green:0.49 blue:1.0 alpha:0.9].CGColor;
        g.layer.shadowColor=[UIColor colorWithWhite:0.2 alpha:1].CGColor; g.layer.shadowOpacity=0.55; g.layer.shadowRadius=10; g.layer.shadowOffset=CGSizeMake(0,5);
        UIVisualEffectView *blur=[[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight]];
        blur.frame=g.bounds; blur.layer.cornerRadius=f.size.width/2.0; blur.clipsToBounds=YES; blur.userInteractionEnabled=NO; blur.alpha=0.7; [g addSubview:blur];
        [self addSubview:g];
        UILabel *l=[UILabel new]; l.text=@"UI"; l.font=[UIFont systemFontOfSize:15 weight:UIFontWeightBold]; l.textColor=[UIColor colorWithRed:0.10 green:0.16 blue:0.30 alpha:1]; l.textAlignment=NSTextAlignmentCenter; l.frame=self.bounds; [self addSubview:l];
        [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onTap)]];
        [self addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPan:)]];
    }
    return self;
}
- (void)onTap{ extern void BHPresentPanel(void); BHPresentPanel(); }
- (void)onPan:(UIPanGestureRecognizer *)g{ CGPoint t=[g translationInView:self.superview]; self.center=CGPointMake(self.center.x+t.x,self.center.y+t.y); [g setTranslation:CGPointMake(0,0) inView:self.superview]; }
@end

static UIView *gDim=nil; static BHGlassPanel *gPanel=nil; static BHWaterView *gCurWater=nil;
void BHPresentPanel(void){
    UIWindow *kw=BHKeyWindow(); if(!kw){ GLOG(@"panel no window"); return; }
    if(gPanel){ if(gPanel.onClose) gPanel.onClose(); return; }
    CGRect b=kw.bounds;
    gDim=[[UIView alloc] initWithFrame:b]; gDim.backgroundColor=[UIColor clearColor];
    [kw addSubview:gDim];
    CGFloat W=332,H=300;
    gPanel=[[BHGlassPanel alloc] initWithFrame:CGRectMake((b.size.width-W)/2.0,(b.size.height-H)/2.0,W,H)];
    __weak typeof(gPanel) wp=gPanel;
    gPanel.onClose=^{
        BHGlassPanel *p=wp;
        [UIView animateWithDuration:0.35 delay:0 options:UIViewAnimationOptionCurveEaseIn|UIViewAnimationOptionBeginFromCurrentState animations:^{
            p.alpha=0; p.transform=CGAffineTransformMakeScale(0.94,0.94);
        } completion:^(BOOL f){
            [p removeFromSuperview]; [gDim removeFromSuperview]; gPanel=nil; gDim=nil; GLOG(@"exit done");
        }];
    };
    [kw addSubview:gPanel];
    [gPanel playEnter];
    GLOG(@"panel shown");
}

static void BHInstallBall(int attempt){
    UIWindow *kw=BHKeyWindow();
    if(!kw){ if(attempt<10){ dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(1.0*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ BHInstallBall(attempt+1); }); } return; }
    if([kw viewWithTag:987654]) return;
    BHUIEntryBall *ball=[[BHUIEntryBall alloc] initWithFrame:CGRectMake(kw.bounds.size.width-72,kw.bounds.size.height*0.4,56,56)];
    ball.tag=987654; [kw addSubview:ball]; [kw bringSubviewToFront:ball];
    GLOG(@"ball added attempt=%d",attempt);
}

// ===== 身边页：信息标签玻璃化 =====
static void BHSkinCapsule(UIView *v){
    if(!v || [v viewWithTag:88011]) return;
    CGFloat h=v.bounds.size.height; if(h<10||h>22) return;
    CGFloat r=v.layer.cornerRadius; if(r<=0) r=4;
    UIView *ov=[UIView new]; ov.frame=v.bounds; ov.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    ov.backgroundColor=[UIColor colorWithRed:0.62 green:0.74 blue:0.95 alpha:0.55]; ov.layer.cornerRadius=r; ov.layer.cornerCurve=kCACornerCurveContinuous;
    ov.layer.borderWidth=1.2; ov.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:0.95].CGColor;
    ov.userInteractionEnabled=NO; ov.tag=88011;
    [v insertSubview:ov atIndex:0];
    UIView *gloss=[UIView new]; gloss.frame=CGRectMake(0,0,v.bounds.size.width,MAX(1.0,v.bounds.size.height*0.5));
    gloss.autoresizingMask=UIViewAutoresizingFlexibleWidth; gloss.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:0.45];
    gloss.userInteractionEnabled=NO; gloss.tag=88013; gloss.layer.cornerRadius=r;
    [v insertSubview:gloss atIndex:1];
    UIVisualEffectView *blur=[[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight]];
    blur.frame=v.bounds; blur.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    blur.alpha=0.55; blur.layer.cornerRadius=r; blur.layer.cornerCurve=kCACornerCurveContinuous; blur.clipsToBounds=YES;
    blur.userInteractionEnabled=NO; blur.tag=88012;
    [v insertSubview:blur atIndex:0];
    v.backgroundColor=[UIColor clearColor];
    static int sk=0; if(sk++<8) GLOG(@"skinned capsule h=%.0f w=%.0f",h,v.bounds.size.width);
}
static void BHSkinInfo(UIView *root){
    int found=0, visited=0;
    NSMutableArray *stack=[NSMutableArray arrayWithObject:root];
    while(stack.count){
        UIView *v=[stack lastObject]; [stack removeLastObject]; visited++;
        if(v!=root){
            CGFloat h=v.bounds.size.height;
            UIColor *bg=v.backgroundColor; CGFloat rr=0,gg=0,bb=0,aa=0;
            @try{ [bg getRed:&rr green:&gg blue:&bb alpha:&aa]; }@catch(id e){}
            BOOL grayCapsule=(aa>0.02 && aa<0.25 && rr<0.3 && gg<0.3 && bb<0.3);
            if(grayCapsule && h>=10 && h<=20 && v.bounds.size.width>=20){ BHSkinCapsule(v); found++; }
        }
        for(UIView *c in v.subviews){ if(c.tag>=88011&&c.tag<=88013) continue; [stack addObject:c]; }
    }
    static int inf=0; if(inf++<10) GLOG(@"info scan visited=%d skinned=%d",visited,found);
}
static void (*gOrigInfoLayout)(id,SEL)=NULL;
static void BHSwizInfoLayout(id self,SEL _cmd){
    if(gOrigInfoLayout) gOrigInfoLayout(self,_cmd);
    @try{ BHSkinInfo((UIView*)self); }@catch(id e){}
}
static void BHSwizzle(void){
    Class c=objc_getClass("BDNearbyListPublicUserInfoView");
    if(!c){ GLOG(@"no info class"); return; }
    Method m=class_getInstanceMethod(c,@selector(layoutSubviews));
    if(!m){ GLOG(@"no layoutSubviews"); return; }
    gOrigInfoLayout=(void(*)(id,SEL))method_getImplementation(m);
    method_setImplementation(m,(IMP)BHSwizInfoLayout);
    GLOG(@"swizzled info layout");
}

// ===== 身边页整页液态表面 =====
static BHWaterView *gPageWater=nil;
static UIView *gPageGlass=nil;
@interface BHPageTapHelper : NSObject @end
@implementation BHPageTapHelper
- (void)onTap:(UITapGestureRecognizer*)g{ CGPoint p=[g locationInView:g.view]; if(gPageWater) BHRipple(g.view,gPageWater,p,3); }
@end
static BHPageTapHelper *gTapHelper=nil;
static void BHInstallPageSurface(UIViewController*vc){
    if(!vc||!vc.view) return;
    if([vc.view viewWithTag:77001]) return;
    CGRect b=vc.view.bounds;
    // 深色底（让玻璃模糊采到深色，避免白上白）
    UIView *base=[[UIView alloc] initWithFrame:b]; base.tag=77000;
    base.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    base.backgroundColor=[UIColor colorWithRed:0.06 green:0.08 blue:0.14 alpha:1.0];
    CAGradientLayer *gl=[CAGradientLayer layer]; gl.frame=base.bounds;
    gl.colors=@[(__bridge id)[UIColor colorWithRed:0.11 green:0.15 blue:0.27 alpha:1].CGColor,
                (__bridge id)[UIColor colorWithRed:0.04 green:0.06 blue:0.11 alpha:1].CGColor];
    gl.startPoint=CGPointMake(0,0); gl.endPoint=CGPointMake(0.6,1);
    [base.layer addSublayer:gl];
    [vc.view insertSubview:base atIndex:0];
    UIView *glass=BHGlassCard(0); glass.tag=77001; glass.frame=b;
    glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; glass.userInteractionEnabled=NO;
    [vc.view insertSubview:glass aboveSubview:base];
    BHWaterView *w=[[BHWaterView alloc] initWithFrame:b];
    w.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    w.layer.cornerRadius=0; w.clipsToBounds=YES; w.tag=77002; w.userInteractionEnabled=NO;
    [vc.view insertSubview:w aboveSubview:glass];
    gPageWater=w;
    vc.view.backgroundColor=[UIColor colorWithWhite:0.05 alpha:1];
    for(UIView *v in vc.view.subviews){
        if([v isKindOfClass:[UITableView class]]){ UITableView*t=(UITableView*)v; t.backgroundColor=[UIColor clearColor]; t.separatorStyle=UITableViewCellSeparatorStyleNone; }
    }
    if(!gTapHelper) gTapHelper=[BHPageTapHelper new];
    UITapGestureRecognizer *tap=[[UITapGestureRecognizer alloc] initWithTarget:gTapHelper action:@selector(onTap:)];
    tap.cancelsTouchesInView=NO;
    [vc.view addGestureRecognizer:tap];
    GLOG(@"page surface installed");
}
static void (*gOrigNearbyAppear)(id,SEL,BOOL)=NULL;
static void BHPageAppear(id self,SEL _cmd,BOOL anim){ if(gOrigNearbyAppear) gOrigNearbyAppear(self,_cmd,anim); @try{ BHInstallPageSurface((UIViewController*)self); }@catch(id e){} }
static void (*gOrigCellLayout2)(id,SEL)=NULL;
static void BHCellLayout2(id self,SEL _cmd){
    if(gOrigCellLayout2) gOrigCellLayout2(self,_cmd);
    @try{
        UIView *cell=(UIView*)self; cell.backgroundColor=[UIColor clearColor];
        UIView *content=[cell respondsToSelector:@selector(contentView)]?[(UITableViewCell*)cell contentView]:cell;
        content.backgroundColor=[UIColor clearColor];
        NSMutableArray *st=[NSMutableArray arrayWithObject:content];
        while(st.count){ UIView *v=[st lastObject]; [st removeLastObject];
            if([v isKindOfClass:[UILabel class]]) ((UILabel*)v).textColor=[UIColor whiteColor];
            [st addObjectsFromArray:v.subviews];
        }
    }@catch(id e){}
}
static void BHPageSwizzle(void){
    Class c=objc_getClass("BDNearbyBViewController");
    if(c){ Method m=class_getInstanceMethod(c,@selector(viewDidAppear:)); if(m){ gOrigNearbyAppear=(void(*)(id,SEL,BOOL))method_getImplementation(m); method_setImplementation(m,(IMP)BHPageAppear); GLOG(@"swizzled nearby appear"); } }
    Class c2=objc_getClass("BDNearbyListTableViewCell");
    if(c2){ Method m2=class_getInstanceMethod(c2,@selector(layoutSubviews)); if(m2){ gOrigCellLayout2=(void(*)(id,SEL))method_getImplementation(m2); method_setImplementation(m2,(IMP)BHCellLayout2); GLOG(@"swizzled cell layout"); } }
}

__attribute__((constructor)) static void BHUIBoot(void){
    GLOG(@"ctor v0.7.0");
    BHSwizzle();
    // BHPageSwizzle(); // 整页白屏，暂时关闭
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(1.5*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ BHInstallBall(0); });
}
