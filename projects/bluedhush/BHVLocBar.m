//
//  BHVLocBar.m — 076ALBUMCITY14 身边页顶部「位置信息」条
//
//  任务书要求：
//    · 身边页顶部显示位置信息：开关开 = 「虚拟定位」+ 虚拟地址；关 = 「虚拟定位关」+ 真实实时地址
//    · 点击/切换时弹窗提示（开：「位置已更新」；关：「已关闭」+ 选项「自动刷新距离列表」）
//    · 长按位置信息 → 打开地图面板（BHVLocPanelShow）
//
//  实现方式（零侵入）：
//    不改宿主任何视图树 —— 自己建一个浮条挂在 keyWindow 上，
//    用一个 0.5s 的 NSTimer 判断当前顶层 VC 类名是否含 "Nearby"，
//    是则显示并把条贴在安全区顶部，否则隐藏。
//    这样既满足「身边页顶部显示」，又不会像往宿主视图里塞东西那样引起布局问题。
//
#import <MapKit/MapKit.h>
#import <CoreLocation/CoreLocation.h>
#import "BHVLocPanel.h"
#import "BHSettings.h"

void BHVLocBarRefreshSource(NSString *src);
void BHVLocBarSetRealAddr(NSString *addr, NSString *src);
static NSString *bhv_firstHistoryAddr(void);
static NSString *bhv_firstHistoryAddr(void) {
    NSArray *h = [[NSUserDefaults standardUserDefaults] arrayForKey:@"BHVLocHistory"];
    if (![h isKindOfClass:[NSArray class]] || h.count == 0) return nil;
    NSDictionary *d = h.firstObject;
    if (![d isKindOfClass:[NSDictionary class]]) return nil;
    NSString *a = d[@"addr"];
    return ([a isKindOfClass:[NSString class]] && a.length) ? a : nil;
}

#import "BHSettingsKeys.h"

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
extern BOOL BHSwitchEnabled(NSString *key);
extern void BHSetSwitch(NSString *key, BOOL on);

@interface BHVLocBarView : UIView
@property (nonatomic, strong) UILabel *stateLabel;
@property (nonatomic, strong) UILabel *addrLabel;
@property (nonatomic, strong) UIView *dot;
@property (nonatomic, strong) UIView *halo;
@property (nonatomic, copy) NSString *firstLine;
- (void)applyState:(BOOL)on addr:(NSString *)addr animated:(BOOL)animated;
@end

@implementation BHVLocBarView
- (instancetype)initWithFrame:(CGRect)f {
    if (self = [super initWithFrame:f]) {
        self.backgroundColor = [UIColor clearColor];
        self.layer.cornerRadius = 0;
        self.userInteractionEnabled = YES;

        // 076ALBUMCITY49 §2：开=绿点+光晕脉冲 / 关=灰点收缩
        _halo = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 18, 18)];
        _halo.backgroundColor = [UIColor colorWithRed:0.13 green:0.77 blue:0.37 alpha:0.22];
        _halo.layer.cornerRadius = 9;
        _halo.userInteractionEnabled = NO;
        _halo.hidden = YES;
        [self addSubview:_halo];

        _dot = [[UIView alloc] initWithFrame:CGRectMake(10, 6, 9, 9)];
        _dot.layer.cornerRadius = 4.5;
        _dot.layer.shadowColor = [UIColor blackColor].CGColor;
        _dot.layer.shadowOpacity = 0.4;
        _dot.layer.shadowRadius = 1.0;
        _dot.layer.shadowOffset = CGSizeZero;
        [self addSubview:_dot];

        _stateLabel = [[UILabel alloc] initWithFrame:CGRectMake(24, 2, f.size.width - 30, 16)];
        _stateLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightBold];
        _stateLabel.textAlignment = NSTextAlignmentCenter;
        _stateLabel.textColor = [UIColor labelColor];
        _stateLabel.layer.shadowColor = [UIColor whiteColor].CGColor;
        _stateLabel.layer.shadowOpacity = 0.85;
        _stateLabel.layer.shadowRadius = 1.4;
        _stateLabel.layer.shadowOffset = CGSizeZero;
        [self addSubview:_stateLabel];

        _addrLabel = [[UILabel alloc] initWithFrame:CGRectMake(6, 18, f.size.width - 12, 14)];
        _addrLabel.font = [UIFont systemFontOfSize:10 weight:UIFontWeightRegular];
        _addrLabel.textAlignment = NSTextAlignmentCenter;
        _addrLabel.textColor = [UIColor colorWithWhite:0.35 alpha:1];
        _addrLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        _addrLabel.layer.shadowColor = [UIColor whiteColor].CGColor;
        _addrLabel.layer.shadowOpacity = 0.85;
        _addrLabel.layer.shadowRadius = 1.4;
        _addrLabel.layer.shadowOffset = CGSizeZero;
        [self addSubview:_addrLabel];

        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped:)];
        [self addGestureRecognizer:tap];
        UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(longPressed:)];
        lp.minimumPressDuration = 0.45;
        [self addGestureRecognizer:lp];
        _firstLine = nil;
    }
    return self;
}

- (void)tapped:(id)s {
    BHLog(@"[BHVLoc] v30 bar tap t=%.3f frame=({%.1f},{%.1f},{%.1f},{%.1f}) center=(%.1f,%.1f)",
          CFAbsoluteTimeGetCurrent(),
          self.frame.origin.x, self.frame.origin.y, self.frame.size.width, self.frame.size.height,
          self.center.x, self.center.y);
    BHVLocBarToggle(BHSwitchEnabled(BHKeyVirtualLocation) ? NO : YES);
}
- (void)longPressed:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) return;
    BHLog(@"[BHVLoc] v30 bar long-press t=%.3f frame=({%.1f},{%.1f},{%.1f},{%.1f}) center=(%.1f,%.1f)",
          CFAbsoluteTimeGetCurrent(),
          self.frame.origin.x, self.frame.origin.y, self.frame.size.width, self.frame.size.height,
          self.center.x, self.center.y);
    BHLog(@"[BHVLoc] bar long-press -> open panel");
    BHVLocPanelShow();
}

- (void)layoutContent {
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    if (w < 10 || h < 10) return;
    CGSize ts = [_stateLabel sizeThatFits:CGSizeMake(w - 20, 16)];
    CGFloat dotW = 9.0, gap = 5.0;
    CGFloat groupW = dotW + gap + ts.width;
    if (groupW > w - 8) groupW = w - 8;
    CGFloat x0 = (w - groupW) / 2.0;
    if (x0 < 4) x0 = 4;
    _dot.frame = CGRectMake(x0, 5.5, dotW, dotW);
    _halo.frame = CGRectMake(x0 + dotW / 2.0 - 9.0, 5.5 + dotW / 2.0 - 9.0, 18, 18);
    _stateLabel.frame = CGRectMake(x0 + dotW + gap, 2, MAX(20, ts.width + 2), 16);
    _addrLabel.frame = CGRectMake(6, 18, w - 12, 14);
}

- (void)applyState:(BOOL)on addr:(NSString *)addr animated:(BOOL)animated {
    NSString *first = on ? @"虚拟定位开" : @"虚拟定位关";
    UIColor *green = [UIColor colorWithRed:0.13 green:0.77 blue:0.37 alpha:1.0];
    UIColor *gray = [UIColor colorWithWhite:0.55 alpha:1.0];
    if (!animated) {
        _stateLabel.text = first;
        _addrLabel.text = addr ?: @"";
        _dot.backgroundColor = on ? green : gray;
        _dot.transform = on ? CGAffineTransformIdentity : CGAffineTransformMakeScale(0.78, 0.78);
        _halo.hidden = !on;
        _halo.alpha = on ? 0.22 : 0.0;
        _halo.transform = CGAffineTransformIdentity;
        [self layoutContent];
        return;
    }
    // 状态点颜色 + 脉冲
    [UIView animateWithDuration:0.38 delay:0 options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState animations:^{
        self->_dot.backgroundColor = on ? green : gray;
    } completion:nil];
    CAKeyframeAnimation *pulse = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
    pulse.values = on ? @[ @1.0, @1.45, @0.92, @1.0 ] : @[ @1.0, @0.60, @0.84, @0.78 ];
    pulse.keyTimes = @[ @0.0, @0.35, @0.72, @1.0 ];
    pulse.duration = 0.38;
    pulse.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    [_dot.layer removeAnimationForKey:@"v28pulse"];
    [_dot.layer addAnimation:pulse forKey:@"v28pulse"];
    _dot.transform = on ? CGAffineTransformIdentity : CGAffineTransformMakeScale(0.78, 0.78);
    // 绿点光晕脉冲
    if (on) {
        _halo.hidden = NO;
        _halo.alpha = 0.30;
        _halo.transform = CGAffineTransformMakeScale(0.55, 0.55);
        [UIView animateWithDuration:0.38 delay:0 options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState animations:^{
            self->_halo.transform = CGAffineTransformMakeScale(1.55, 1.55);
            self->_halo.alpha = 0.0;
        } completion:^(BOOL f) { self->_halo.hidden = YES; }];
    } else {
        [UIView animateWithDuration:0.2 animations:^{ self->_halo.alpha = 0.0; } completion:^(BOOL f) { self->_halo.hidden = YES; }];
    }
    // 状态文字翻转
    [UIView animateWithDuration:0.16 delay:0 options:UIViewAnimationOptionCurveEaseIn | UIViewAnimationOptionBeginFromCurrentState animations:^{
        self->_stateLabel.transform = CGAffineTransformMakeScale(1.0, 0.08);
        self->_stateLabel.alpha = 0.25;
    } completion:^(BOOL f) {
        self->_stateLabel.text = first;
        [self layoutContent];
        [UIView animateWithDuration:0.22 delay:0 usingSpringWithDamping:0.68 initialSpringVelocity:0.5
                            options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
                         animations:^{
            self->_stateLabel.transform = CGAffineTransformIdentity;
            self->_stateLabel.alpha = 1.0;
        } completion:nil];
    }];
    // 地址淡入滑动换新
    [UIView animateWithDuration:0.12 animations:^{
        self->_addrLabel.alpha = 0.0;
        self->_addrLabel.transform = CGAffineTransformMakeTranslation(0, -5);
    } completion:^(BOOL f) {
        self->_addrLabel.text = addr ?: @"";
        self->_addrLabel.transform = CGAffineTransformMakeTranslation(0, 6);
        [UIView animateWithDuration:0.26 delay:0 options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState animations:^{
            self->_addrLabel.alpha = 1.0;
            self->_addrLabel.transform = CGAffineTransformIdentity;
        } completion:nil];
    }];
    BHLog(@"[BHVLoc] v30 bar anim state=%@ dur=380", on ? @"on" : @"off");
}
@end

#pragma mark - 状态

// 076ALBUMCITY17：iOS 13+ 在部分时机 [UIApplication sharedApplication].keyWindow 会返回 nil
//   （多 scene / 转场中），EXP16 的 tick 里只用了 keyWindow 且 `if (!kw) return;`
//   → frame 永远停在 install 时的初始值，真机表现就是"灰条、无地址、位置不对"。
static UIWindow *bhv_keyWindow(void) {
    UIWindow *kw = [UIApplication sharedApplication].keyWindow;
    if (kw) return kw;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if (w.isKeyWindow) return w;
    }
    UIWindow *best = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if (!w.hidden && w.bounds.size.width > 100) { best = w; break; }
    }
    if (best) return best;
    return [UIApplication sharedApplication].windows.firstObject;
}

static BHVLocBarView *gBar = nil;
static NSTimer *gTimer = nil;
static NSString *gRealAddr = nil;
// 076ALBUMCITY49 §2：虚拟地址（反地理得到的地址文字）——bar 第二行永远优先用它，
// 坐标只允许在反地理返回前临时兜底，成功后必须立即回写。
static NSString *gVirtualAddr = nil;
static NSInteger gGeoRetry = 0;
static CLLocationManager *gRealMgr = nil;
static unsigned long gTick = 0;
static BOOL gBarShown = NO;   // 076ALBUMCITY19：上一状态（判定不明时沿用）
// 076ALBUMCITY20 §1.1：钉死用的固定基准
//   根因：bar 挂在 keyWindow 上，而 bhv_tick 每 0.5s 用"当前 keyWindow 的 bounds"重算 x；
//   菜单球/取证球/FLEX 球拖动或展开时 keyWindow 会切换成另一个 window（尺寸/坐标系不同），
//   算出来的 x 就变了 → 视觉上"文字会飘"。修法：首次算一次 W/topInset 作为基准（gRefW/gRefTop），
//   之后 frame 恒定；只有屏幕尺寸真的变了（旋转/分屏）才更新基准。
//   同时记 gBarHost，只在这个窗口里挂 bar，换窗口才重挂。
// 076ALBUMCITY24 §3：基准只认宿主 App 主窗口
//   真机证据（exp21-fail-bar-drift.png）：菜单球展开后顶部文字跑到左上角并被截断。
//   原因：EXP20 的 tick 里 `if (|ΔW|>1) gRefW = kw.bounds.size.width;` —— 球窗宽度只有 40/56，
//   一旦 fallback 落到球窗，基准就被改成 40 → x=(40-178)/2 为负 → 文字飞到左上。
//   修：只有"宽≥300 且 高≥500"的窗口才算主窗口，才允许更新基准与承载 bar。
static BOOL bhv_isMainWindow(UIWindow *w) {
    if (!w) return NO;
    CGSize s = w.bounds.size;
    return (s.width >= 300.0 && s.height >= 500.0);
}

static UIWindow *gBarHost = nil;
static CGFloat gRefW = 0, gRefTop = 0;

@interface BHVLocBarHelper : NSObject <CLLocationManagerDelegate>
@end
@implementation BHVLocBarHelper
- (void)locationManager:(CLLocationManager *)m didUpdateLocations:(NSArray<CLLocation *> *)locs {
    CLLocation *l = locs.lastObject;
    if (!l) return;
    [m stopUpdatingLocation];
    CLGeocoder *gc = [CLGeocoder new];
    [gc reverseGeocodeLocation:l completionHandler:^(NSArray<CLPlacemark *> *marks, NSError *e) {
        NSString *a = nil;
        if (marks.count) {
            CLPlacemark *p = marks.firstObject;
            NSMutableArray *parts = [NSMutableArray array];
            if (p.locality.length) [parts addObject:p.locality];
            if (p.subLocality.length) [parts addObject:p.subLocality];
            if (p.thoroughfare.length) [parts addObject:p.thoroughfare];
            if (!parts.count && p.name.length) [parts addObject:p.name];
            a = [parts componentsJoinedByString:@" "];
        }
        if (!a.length) {
            a = [NSString stringWithFormat:@"%.4f, %.4f", l.coordinate.latitude, l.coordinate.longitude];
        }
        gRealAddr = a;
        BHLog(@"[BHVLoc] real addr=%@", a);
        BHVLocBarSetRealAddr(a, @"real");
    }];
}
- (void)locationManager:(CLLocationManager *)m didFailWithError:(NSError *)e {
    [m stopUpdatingLocation];
}
@end

static BHVLocBarHelper *gHelper = nil;

//  076ALBUMCITY49 §2：bar 文案**单一写入入口**——除本函数外任何地方不许直接写 bar 文字。
static void bhv_setBarAddr(NSString *addr, NSString *src) {
    BHVLocBarRefreshSource(src);
    return;
    (void)addr;
}

// 对当前目标点做反地理，成功后回写 bar；失败按递增间隔重试 3 次
static void bhv_geocodeForBar(NSString *src) {
    if (!BHVLocHasTarget()) return;
    double la = 0, ln = 0;
    BHVLocGetTarget(&la, &ln);
    CLLocation *loc = [[CLLocation alloc] initWithLatitude:la longitude:ln];
    CLGeocoder *gc = [CLGeocoder new];
    [gc reverseGeocodeLocation:loc completionHandler:^(NSArray<CLPlacemark *> *marks, NSError *e) {
        NSString *a = nil;
        if (marks.count) {
            CLPlacemark *p = marks.firstObject;
            NSMutableArray *parts = [NSMutableArray array];
            if (p.locality.length) [parts addObject:p.locality];
            if (p.subLocality.length) [parts addObject:p.subLocality];
            if (p.thoroughfare.length) [parts addObject:p.thoroughfare];
            if (!parts.count && p.name.length) [parts addObject:p.name];
            a = [parts componentsJoinedByString:@" "];
        }
        if (a.length) {
            gVirtualAddr = a;
            gGeoRetry = 0;
            bhv_setBarAddr(a, src);
        } else {
            gGeoRetry++;
            if (gGeoRetry <= 3) {
                BHLog(@"[BHVLoc] v26 bar geocode retry=%ld src=%@", (long)gGeoRetry, src ?: @"-");
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * gGeoRetry * NSEC_PER_SEC)),
                               dispatch_get_main_queue(), ^{ bhv_geocodeForBar(src); });
            } else {
                BHLog(@"[BHVLoc] v26 bar geocode failed after 3 retries src=%@", src ?: @"-");
                bhv_setBarAddr(nil, src);
            }
        }
    }];
}

//  供面板调用：设点/确认/子卡选点后刷新 bar 地址
void BHVLocBarSetVirtualAddr(double lat, double lng, NSString *src) {
    gVirtualAddr = nil;
    bhv_geocodeForBar(src ?: @"confirm");
}

static int bhv_visibility(UIWindow *kw, NSString **reasonOut, NSString **topClsOut);
// EXP126: top bar follows nav transition (fade+shrink) instead of hard
// hide/show. While animating, every hard show/hide path stands down so
// keep-alive/layout cannot snap alpha/hidden mid-transition.
static BOOL gBarAnim=NO;
static CGAffineTransform bhv_topShrink(void){ return CGAffineTransformConcat(CGAffineTransformMakeScale(0.92,0.92), CGAffineTransformMakeTranslation(0,-8)); }
void BHVLocBarAnimateTop(UIViewController *vc, BOOL show, NSString *src){
    if(show && !gBar){ BHVLocBarInstall(); }
    if(!gBar){ BHLog(@"[BHVLoc] v126 bar anim skipped show=%d reason=no-bar src=%@",show?1:0,src?:@"-"); return; }
    if(!show && gBar.hidden && gBar.alpha<0.01) return;
    id<UIViewControllerTransitionCoordinator> coord=vc.transitionCoordinator;
    gBarAnim=YES;
    if(show){ gBar.hidden=NO; gBar.alpha=0; gBar.transform=bhv_topShrink(); if(gBar.superview)[gBar.superview bringSubviewToFront:gBar]; }
    BHLog(@"[BHVLoc] v126 bar anim %@ src=%@ coord=%d interactive=%d reduceMotion=%d",show?@"fade-in":@"fade-out",src?:@"-",coord?1:0,(coord&&coord.isInteractive)?1:0,UIAccessibilityIsReduceMotionEnabled()?1:0);
    void (^anim)(void)=^{ gBar.alpha=show?1:0; gBar.transform=show?CGAffineTransformIdentity:bhv_topShrink(); };
    void (^done)(BOOL)=^(BOOL cancelled){
        gBarAnim=NO;
        if(cancelled){ // swipe-back cancelled: restore pre-transition state
            if(show){ gBar.hidden=YES; gBar.alpha=0; gBar.transform=bhv_topShrink(); gBarShown=NO; }
            else { gBar.hidden=NO; gBar.alpha=1; gBar.transform=CGAffineTransformIdentity; gBarShown=YES; }
        } else if(show){ gBar.hidden=NO; gBar.alpha=1; gBar.transform=CGAffineTransformIdentity; gBarShown=YES; }
        else { gBar.hidden=YES; gBar.alpha=0; gBarShown=NO; }
        BHLog(@"[BHVLoc] v126 bar anim done show=%d cancelled=%d hidden=%d",show?1:0,cancelled?1:0,gBar.hidden?1:0);
    };
    BOOL ok=NO;
    if(coord) ok=[coord animateAlongsideTransition:^(id<UIViewControllerTransitionCoordinatorContext> ctx){ anim(); }
                                        completion:^(id<UIViewControllerTransitionCoordinatorContext> ctx){ done(ctx.isCancelled); }];
    if(!ok){ [UIView animateWithDuration:0.35 delay:0 options:UIViewAnimationOptionCurveEaseInOut|UIViewAnimationOptionAllowUserInteraction animations:anim completion:^(BOOL f){ done(NO); }]; }
}
void BHVLocBarEnsureVisible(NSString *src){
    if(gBarAnim) return; // EXP126 transition owns alpha/hidden
    UIWindow *kw=bhv_keyWindow();
    if(!kw||!bhv_isMainWindow(kw)) return;
    if(!gBar){ BHVLocBarInstall(); if(!gBar) return; }
    NSString *reason=nil,*topCls=nil;
    int vis=bhv_visibility(kw,&reason,&topCls);
    // 076ALBUMCITY77: strict nearby-only. vis!=1 (other/uncertain/transition) hides; Nearby lifecycle fires during tab transitions and previously re-showed on chat/mine/visitor.
    if(vis!=1){ if(!gBar.hidden){ gBar.hidden=YES; gBarShown=NO; BHLog(@"[BHVLoc] v50 bar hide src=%@ reason=%@ vis=%d topVC=%@",src,reason?:@"-",vis,topCls?:@"-"); } return; }
    NSMutableArray *why=[NSMutableArray array];
    if(gBar.superview!=kw) [why addObject:@"superview-nil"];
    if(gBar.hidden) [why addObject:@"hidden"];
    if(gBar.alpha<0.99) [why addObject:@"alpha"];
    CGFloat topInset=kw.safeAreaInsets.top+2;
    CGFloat bw=178; if(bw>kw.bounds.size.width-40) bw=kw.bounds.size.width-40; if(bw<140) bw=140;
    CGRect target=CGRectMake((kw.bounds.size.width-bw)/2.0, topInset+6, bw, 34);
    if(!CGRectEqualToRect(gBar.frame,target)) [why addObject:@"frame"];
    BOOL covered = (gBar.superview==kw && kw.subviews.lastObject!=gBar);
    if(covered) [why addObject:@"covered"];
    if(why.count){
        if(gBar.superview!=kw){ [gBar removeFromSuperview]; [kw addSubview:gBar]; }
        gBar.hidden=NO; gBar.alpha=1; gBar.transform=CGAffineTransformIdentity; gBar.frame=target; [gBar layoutContent];
        [kw bringSubviewToFront:gBar]; gBarShown=YES; gBarHost=kw;
        BHLog(@"[BHVLoc] v50 bar reattach src=%@ reason=%@ frame=({%.0f},{%.0f},{%.0f},{%.0f}) topVC=%@",src,[why componentsJoinedByString:@","],target.origin.x,target.origin.y,target.size.width,target.size.height,topCls?:@"-");
    } else {
        static NSMutableSet *sSeen=nil; if(!sSeen) sSeen=[NSMutableSet set];
        if(![src isEqualToString:@"layout"] || ![sSeen containsObject:src]){
            [sSeen addObject:src];
            BHLog(@"[BHVLoc] v50 bar visible src=%@ frame=({%.0f},{%.0f},{%.0f},{%.0f})",src,gBar.frame.origin.x,gBar.frame.origin.y,gBar.frame.size.width,gBar.frame.size.height);
        }
    }
    BHVLocBarRefreshSource(src);
}
void BHVLocBarShowInWindow(UIWindow *kw,NSString *src){
    if(gBarAnim) return; // EXP126 transition owns alpha/hidden
    if(!kw) kw=bhv_keyWindow();
    // EXP125: unconditional show path must not fire mid-transition either.
    if(kw){ NSString *rsn=nil,*tc=nil; int v=bhv_visibility(kw,&rsn,&tc);
        if(v==2&&[rsn isEqualToString:@"transition"]){ if(gBar&&!gBar.hidden){gBar.hidden=YES;gBarShown=NO;} BHLog(@"[BHVLoc] v125 bar hide src=%@ reason=transition topVC=%@",src?:@"-",tc?:@"-"); return; } }
    if(!kw||!bhv_isMainWindow(kw)){ BHLog(@"[BHVLoc] v64 bar show skipped src=%@ mainWindow=0",src?:@"-"); return; }
    if(!gBar){ BHVLocBarInstall(); }
    if(!gBar){ // install may have picked no/other window at ctor; create directly in nearby window
        CGFloat bw=178; if(bw>kw.bounds.size.width-40) bw=kw.bounds.size.width-40; if(bw<140) bw=140;
        gBar=[[BHVLocBarView alloc] initWithFrame:CGRectMake((kw.bounds.size.width-bw)/2.0,kw.safeAreaInsets.top+8,bw,34)];
        [gBar layoutContent]; [kw addSubview:gBar]; gBarHost=kw;
        BHLog(@"[BHVLoc] v64 bar created-in-nearby-window src=%@",src?:@"-");
    }
    CGFloat bw=178; if(bw>kw.bounds.size.width-40) bw=kw.bounds.size.width-40; if(bw<140) bw=140;
    CGRect target=CGRectMake((kw.bounds.size.width-bw)/2.0,kw.safeAreaInsets.top+8,bw,34);
    if(gBar.superview!=kw){ [gBar removeFromSuperview]; [kw addSubview:gBar]; }
    gBar.hidden=NO; gBar.alpha=1; gBar.transform=CGAffineTransformIdentity; gBar.frame=target; [gBar layoutContent]; [kw bringSubviewToFront:gBar]; gBarShown=YES; gBarHost=kw;
    BHLog(@"[BHVLoc] v64 bar show src=%@ frame=({%.0f},{%.0f},{%.0f},{%.0f})",src?:@"-",target.origin.x,target.origin.y,target.size.width,target.size.height);
    BHVLocBarRefreshSource(src);
}
void BHVLocBarReattachIfNeeded(void){ BHVLocBarEnsureVisible(@"appear"); }
void BHVLocBarHide(NSString *src){ if(gBarAnim) return; if(gBar&&!gBar.hidden){ gBar.hidden=YES; gBarShown=NO; BHLog(@"[BHVLoc] v50 bar hide src=%@ reason=leave-nearby",src?:@"-"); } }
void BHVLocBarRefresh(void) {
    BHVLocBarRefreshSource(@"refresh");
}

void BHVLocBarToggle(BOOL on) {
    BHSetSwitch(BHKeyVirtualLocation, on);
    BHLog(@"[BHVLoc] toggle %d", on ? 1 : 0);

    UIWindow *kw = [UIApplication sharedApplication].keyWindow;
    if (!kw) return;
    // 076ALBUMCITY16：EXP15 这里也只沿 presented 往下钻，停在 tabbar 根 → 弹窗没弹出来。
    UIViewController *top = kw.rootViewController;
    for (int hop = 0; hop < 12 && top; hop++) {
        if ([top isKindOfClass:[UITabBarController class]]) {
            UIViewController *sel = ((UITabBarController *)top).selectedViewController;
            if (!sel || sel == top) break;
            top = sel; continue;
        }
        if ([top isKindOfClass:[UINavigationController class]]) {
            UIViewController *t = ((UINavigationController *)top).topViewController;
            if (!t || t == top) break;
            top = t; continue;
        }
        if (top.presentedViewController) { top = top.presentedViewController; continue; }
        break;
    }
    if (!top) return;

    if (on) {
        UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"位置已更新"
                                                                   message:@"已按新坐标重新生效，身边列表正在刷新"
                                                            preferredStyle:UIAlertControllerStyleAlert];
        [ac addAction:[UIAlertAction actionWithTitle:@"好的" style:UIAlertActionStyleDefault handler:nil]];
        [top presentViewController:ac animated:YES completion:nil];
    } else {
        UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"虚拟定位已关闭"
                                                                   message:@"是否自动刷新距离列表?"
                                                            preferredStyle:UIAlertControllerStyleAlert];
        [ac addAction:[UIAlertAction actionWithTitle:@"自动刷新" style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction *a) {
            BHLog(@"[BHVLoc] auto refresh distance list requested");
            [[NSNotificationCenter defaultCenter] postNotificationName:@"BHVLocRefreshDistance" object:nil];
        }]];
        [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        [top presentViewController:ac animated:YES completion:nil];
    }
    BHVLocBarRefreshSource(@"tap");
}

#pragma mark - 安装

// 076ALBUMCITY19 §1：显示判定重写
//  EXP18 的代码路径（证据）：
//     top = 沿 tabbar.selected → nav.top → presented 一路钻到底
//     onNearby = [top 类名 containsString:@"Nearby"|@"MakeFriends"]
//     gBar.hidden = !onNearby
//  两条真实误判路径：
//    ① presentedViewController 会把 top 顶掉 —— 只要弹窗（开关 Alert）或地图面板（BHVLocPanelVC）
//       出现，top 就变成 Alert/面板 VC，类名不含 Nearby → **条被隐藏**。这就是"时隐时现"。
//    ② tabbar.selectedViewController 在转场/刷新瞬间可能为 nil → break 停在 tabbar 根 → 隐藏。
//  新逻辑：不看"最顶层"，而是看**当前选中 tab 整条链上有没有 Nearby**
//    （nav stack 全遍历 + presented 链），找不到 tabbar/链时不改状态（保持上次结果），
//    只在"确证离开身边页"时才隐藏。
// 返回 1=显示 2=隐藏 3=不确定（保持）
//  076ALBUMCITY24 §2.2：判定改看**当前最上层页面**。
//  EXP22 的问题（真机 exp23-fail-bar-on-profile.png）：遍历 nav.viewControllers **全栈**找 Nearby，
//  进别人主页时身边页仍在 nav 栈底 → 永远 found=YES → bar 永不隐藏（全程只有 1 行 show、0 行 hide）。
//  现在的规则：
//    · 取选中 tab 的 nav.topViewController（无 nav 时用 selected 本身）作为"当前页面"；
//    · 只有它是 Nearby/MakeFriends 才显示；
//    · 例外保活（仅两种）：presented 链顶是我们自己的开关 Alert 或地图面板，
//      且它下面那层 top 是 Nearby → 保持显示；宿主其他 presented 页不保活；
//    · 拿不到 tabbar/selected → 不确定，保持上次（防闪），但确证离开一定隐藏。
static BOOL bhv_clsNearby(UIViewController *vc) {
    if (!vc) return NO;
    NSString *c = NSStringFromClass([vc class]);
    return [c containsString:@"Nearby"] || [c containsString:@"MakeFriends"];
}

static BOOL bhv_isOurOverlay(UIViewController *vc) {
    if (!vc) return NO;
    NSString *c = NSStringFromClass([vc class]);
    // 我们自己的开关弹窗（UIAlertController）与地图面板（BHVLocPanel 内的 VC 类名含 BHVLoc）
    if ([vc isKindOfClass:[UIAlertController class]]) return YES;
    if ([c containsString:@"BHVLoc"]) return YES;
    return NO;
}

static int bhv_visibility(UIWindow *kw, NSString **reasonOut, NSString **topClsOut) {
    UIViewController *root = kw.rootViewController;
    if (!root) { if (reasonOut) *reasonOut = @"no-root-vc"; return 3; }

    UITabBarController *tb = nil;
    if ([root isKindOfClass:[UITabBarController class]]) {
        tb = (UITabBarController *)root;
    } else if ([root isKindOfClass:[UINavigationController class]]) {
        UIViewController *t = ((UINavigationController *)root).topViewController;
        if ([t isKindOfClass:[UITabBarController class]]) tb = (UITabBarController *)t;
    }
    if (!tb) { if (reasonOut) *reasonOut = @"no-tabbar"; return 3; }

    UIViewController *sel = tb.selectedViewController;
    if (!sel) { if (reasonOut) *reasonOut = @"no-selected"; return 3; }
    NSInteger tabIndex = [tb.viewControllers indexOfObject:sel];

    // 当前页面 = nav 的 top（无 nav 就是 selected 本身）
    UIViewController *cur = sel;
    if ([cur isKindOfClass:[UINavigationController class]]) {
        UIViewController *t = ((UINavigationController *)cur).topViewController;
        if (t) cur = t;
    }
    if (topClsOut) *topClsOut = NSStringFromClass([cur class]);

    // ① 当前页面就是身边页 → 显示
    if (bhv_clsNearby(cur)) {
        // EXP125: pop transition sets nav top to nearby at transition start;
        // showing then puts the bar over the homepage mid-swipe. Hide while
        // the transition coordinator is active (our own overlay excepted);
        // viewDidAppear / keep-alive re-shows right at completion.
        if (cur.transitionCoordinator) {
            BOOL ourOverlay = NO;
            UIViewController *pres = cur;
            while (pres.presentedViewController) {
                pres = pres.presentedViewController;
                if (bhv_isOurOverlay(pres)) ourOverlay = YES;
            }
            if (!ourOverlay) {
                if (reasonOut) *reasonOut = @"transition";
                return 2;
            }
        }
        if (reasonOut) *reasonOut = [NSString stringWithFormat:@"top-is-nearby(tab%ld)", (long)tabIndex];
        return 1;
    }

    // ② 例外保活：presented 链顶是我们自己的浮层，且它下面那层 top 是 Nearby
    UIViewController *pres = cur;
    BOOL ourOverlay = NO;
    while (pres.presentedViewController) {
        pres = pres.presentedViewController;
        if (bhv_isOurOverlay(pres)) ourOverlay = YES;
    }
    if (ourOverlay && bhv_clsNearby(cur)) {
        if (reasonOut) *reasonOut = [NSString stringWithFormat:@"our-overlay-on-nearby(tab%ld)", (long)tabIndex];
        return 1;
    }

    // ③ 确证离开
    if (reasonOut) *reasonOut = [NSString stringWithFormat:@"top-is-other(tab%ld)", (long)tabIndex];
    return 2;
}

//  076ALBUMCITY49 §2：bar 状态的**单一数据源**。
//  开关值（BHSwitch_virtual_location 持久值）是唯一真相：
//    on  → 第一行「虚拟定位开」+ 绿点 + 第二行虚拟地址
//    off → 第一行「虚拟定位关」+ 灰点 + 第二行真实实时地址
//  任何路径（install / tap / 面板开关 / 确认 / 选点 / show）都必须走 bhv_refreshBar，
//  禁止建 bar 时写死、禁止各路径各写一份。
static NSString *gBarAddrCache = nil;    // 当前显示的地址
static NSString *gRealAddrCache = nil;   // 最近一次真实地址

static int gBarLastOn = -1;

static void bhv_applyBarText(BOOL on, NSString *addr, NSString *src) {
    if (!gBar) return;
    BOOL animated = (gBarLastOn != -1 && gBarLastOn != (on ? 1 : 0));
    gBarLastOn = on ? 1 : 0;
    [gBar applyState:on addr:addr animated:animated];
    gBarAddrCache = [addr copy];
    BHLog(@"[BHVLoc] v30 bar state=%@ dot=%@ addr=%@ src=%@",
          on ? @"on" : @"off", on ? @"green" : @"gray", addr ?: @"-", src ?: @"-");
}

//  统一刷新入口：所有触发点都调它
void BHVLocBarRefreshSource(NSString *src) {
    BOOL on = BHSwitchEnabled(BHKeyVirtualLocation);
    NSString *addr = nil;
    if (on) {
        addr = gVirtualAddr;                                  // 反地理得到的虚拟地址
        if (!addr.length) addr = bhv_firstHistoryAddr();      // 历史里第一条
        if (!addr.length) addr = BHVLocTargetText();          // 坐标兜底
    } else {
        addr = gRealAddrCache;                                // 关：真实地址（未返回先用上次）
        if (!addr.length) addr = gRealAddr;
        if (!addr.length) addr = gBarAddrCache;
        if (!addr.length) addr = @"定位中…";
    }
    bhv_applyBarText(on, addr, src);
}

//  真实地址回写（关状态下必须立即更新，禁止常驻虚拟地址）
void BHVLocBarSetRealAddr(NSString *addr, NSString *src) {
    if (![addr isKindOfClass:[NSString class]] || !addr.length) return;
    gRealAddrCache = [addr copy];
    if (!BHSwitchEnabled(BHKeyVirtualLocation)) {
        bhv_applyBarText(NO, gRealAddrCache, src ?: @"real");
    }
}

__attribute__((unused)) static void bhv_tick(void) {
    if (!gBar) return;
    gTick++;
    UIWindow *kw = bhv_keyWindow();
    if (!bhv_isMainWindow(kw)) {
        // 球窗/菜单窗/FLEX 窗一律不算，回退到上次的主窗口
        if (bhv_isMainWindow(gBarHost)) {
            kw = gBarHost;
        } else {
            for (UIWindow *w in [UIApplication sharedApplication].windows) {
                if (bhv_isMainWindow(w)) { kw = w; break; }
            }
        }
    }
    if (!kw) return;

    // 076ALBUMCITY19 §1：判定换成"整条链找 Nearby"，不确定时保持上次状态（不闪）
    NSString *reason = nil, *topCls = nil;
    int vis = bhv_visibility(kw, &reason, &topCls);
    BOOL onNearby = gBarShown;          // 不确定时沿用上次
    if (vis == 1) onNearby = YES;
    else if (vis == 2) onNearby = NO;

    // 状态转换日志：只在变化时打一行（含原因 + 顶层类名），不刷屏
    if (onNearby != gBarShown) {
        gBarShown = onNearby;
        if (onNearby) {
            BHLog(@"[BHVLoc] v30 bar show reason=%@ topVC=%@", reason ?: @"-", topCls ?: @"-");
        } else {
            BHLog(@"[BHVLoc] v30 bar hide reason=%@ topVC=%@", reason ?: @"-", topCls ?: @"-");
        }
    }
    gBar.hidden = !onNearby;

    // 076ALBUMCITY17：frame 无条件更新（不再因为 onNearby=false 提前 return 就保持旧尺寸），
    // 这样即使页面判断有偏差，条也是正确尺寸，不会出现"320x26 单行灰条"。
    {

    // 贴到安全区顶部（身边页导航栏下方一点）
    // 076ALBUMCITY15：照截图贴在页面标题右侧（不是整条居中）
    CGFloat topInset = 44;
    if ([kw respondsToSelector:NSSelectorFromString(@"safeAreaInsets")]) {
        topInset = kw.safeAreaInsets.top + 2;
    }
    // 076ALBUMCITY20 §1.1：换成"固定基准"，不再用当前 keyWindow 的尺寸
    if (gRefW <= 0) {
        gRefW = kw.bounds.size.width;
        gRefTop = topInset;
        gBarHost = kw;
        BHLog(@"[BHVLoc] v30 bar base W=%.0f top=%.0f host=%@ src=main",
              gRefW, gRefTop, NSStringFromClass([kw class]));
    }
    if (bhv_isMainWindow(kw) && fabs(kw.bounds.size.width - gRefW) > 1.0) {
        // 只有主窗口尺寸真的变（旋转/分屏）才更新基准；球窗永不参与
        BHLog(@"[BHVLoc] v30 bar base updated src=mainWindow W=%.0f -> %.0f",
              gRefW, kw.bounds.size.width);
        gRefW = kw.bounds.size.width;
        gRefTop = topInset;
    }
    if (bhv_isMainWindow(kw) && gBar.superview != kw) {
        BHLog(@"[BHVLoc] v30 bar rehost -> %@ (main)", NSStringFromClass([kw class]));
        [gBar removeFromSuperview];
        gBarHost = kw;
        [kw addSubview:gBar];
    }

    CGFloat w = 178;
    if (w > gRefW - 40) w = gRefW - 40;
    if (w < 140) w = 140;
    CGRect target = CGRectMake((gRefW - w) / 2.0, gRefTop + 6, w, 34);
    if (!CGRectEqualToRect(gBar.frame, target)) {
        CGRect from = gBar.frame;
        gBar.frame = target;
        [gBar layoutContent];
        // 只在"被外部动过"时打，正常情况下不会出现
        static unsigned long sReset = 0;
        if (++sReset <= 12) {
            BHLog(@"[BHVLoc] v30 bar reset src=external from=({%.1f},{%.1f},{%.1f},{%.1f}) to=({%.1f},{%.1f}) center=%.1f",
                  from.origin.x, from.origin.y, from.size.width, from.size.height,
                  target.origin.x, target.origin.y, gBar.center.x);
        }
    }

    static unsigned long sFrameLog = 0;
    if (++sFrameLog <= 3) {
        BHLog(@"[BHVLoc] bar v21 frame=({%.0f},{%.0f},{%.0f},{%.0f}) nearby=%d W=%.0f center=%.1f",
              gBar.frame.origin.x, gBar.frame.origin.y, gBar.frame.size.width, gBar.frame.size.height,
              (int)onNearby, gRefW, gBar.center.x);
    }

    }   // 076ALBUMCITY17：frame 更新块结束

    if ((gTick % 40) == 1) {   // 每 20 秒刷一次真实地址
        BHVLocBarRefresh();
    }
}

void BHVLocBarInstall(void) {
    if (gBar) return;
    UIWindow *kw = bhv_keyWindow();
    if (!kw) { BHLog(@"[BHVLoc] bar install skipped (no window)"); return; }

    // 076ALBUMCITY17：初始 frame 直接给最终形态（贴标题右侧 / 两行 / 36 高），
    // 不再依赖 tick 才纠正 —— 这是 EXP16 "灰条无地址"的另一半原因。
    CGFloat initTop = 44;
    if ([kw respondsToSelector:NSSelectorFromString(@"safeAreaInsets")]) {
        initTop = kw.safeAreaInsets.top + 2;
    }
    CGFloat initW = kw.bounds.size.width;
    gRefW = initW;
    gRefTop = initTop;
    gBarHost = kw;
    CGFloat initBarW = 178;
    if (initBarW > initW - 40) initBarW = initW - 40;
    if (initBarW < 140) initBarW = 140;
    gBar = [[BHVLocBarView alloc] initWithFrame:CGRectMake((initW - initBarW) / 2.0, initTop + 6, initBarW, 34)];
    gBar.hidden = YES; // v50: hidden until strict nearby check shows it
    [gBar layoutContent];
    [kw addSubview:gBar];

    if (!gHelper) gHelper = [BHVLocBarHelper new];
    if (!gRealMgr) {
        gRealMgr = [CLLocationManager new];
        gRealMgr.delegate = gHelper;
        gRealMgr.desiredAccuracy = kCLLocationAccuracyHundredMeters;
    }
    [gRealMgr requestWhenInUseAuthorization];
    [gRealMgr startUpdatingLocation];

    // 076ALBUMCITY49：定位条周期 timer 删除（原版日志 timer=0），改事件刷新
    [gTimer invalidate]; gTimer=nil;
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n){ BHVLocBarEnsureVisible(@"active"); }];
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidEnterBackgroundNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n){ BHVLocBarRefreshSource(@"background"); }];

    BHVLocBarRefresh();
    BHVLocBarRefreshSource(@"install");
    BHVLocBarEnsureVisible(@"install");
    BHLog(@"[BHVLoc] v30 bar installed build=076ALBUMCITY77 frame=({%.0f},{%.0f},{%.0f},{%.0f})",
          gBar.frame.origin.x, gBar.frame.origin.y, gBar.frame.size.width, gBar.frame.size.height);
}