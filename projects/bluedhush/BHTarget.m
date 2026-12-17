#pragma mark - panel
@interface TGCell : UIView
@property(nonatomic,strong) UILabel *title,*sub; @property(nonatomic,strong) UITextField *field; @property(nonatomic,strong) UIButton *unit;
@property(nonatomic,assign) BOOL on,isToggle; @property(nonatomic,copy) void(^onUnit)(void); @property(nonatomic,copy) void(^onToggle)(BOOL);
@end
@implementation TGCell
- (instancetype)initWithFrame:(CGRect)f{ if(self=[super initWithFrame:f]){ self.layer.cornerRadius=14; self.layer.cornerCurve=kCACornerCurveContinuous; self.layer.borderWidth=1; self.clipsToBounds=YES;
    _title=[[UILabel alloc] initWithFrame:CGRectMake(8,6,f.size.width-16,14)]; _title.font=[UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold]; [self addSubview:_title];
    _sub=[[UILabel alloc] initWithFrame:CGRectMake(8,f.size.height-18,f.size.width-16,12)]; _sub.font=[UIFont systemFontOfSize:10]; [self addSubview:_sub];
    _field=[[UITextField alloc] initWithFrame:CGRectMake(8,19,52,17)]; _field.font=[UIFont systemFontOfSize:12 weight:UIFontWeightBold]; _field.borderStyle=UITextBorderStyleNone; _field.backgroundColor=[UIColor clearColor]; _field.keyboardType=UIKeyboardTypeNumberPad; _field.hidden=YES; [self addSubview:_field];
    _unit=[UIButton buttonWithType:UIButtonTypeSystem]; _unit.frame=CGRectMake(62,18,30,17); _unit.titleLabel.font=[UIFont systemFontOfSize:10.5 weight:UIFontWeightBold]; _unit.hidden=YES; [_unit addTarget:self action:@selector(unitTap) forControlEvents:UIControlEventTouchUpInside]; [self addSubview:_unit];
    [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tap)]]; [self style]; } return self; }
- (void)style{ if(self.on){self.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.88]; self.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:.9].CGColor; UIColor *b=[UIColor colorWithRed:.04 green:.24 blue:.6 alpha:1]; self.title.textColor=b; self.sub.textColor=[b colorWithAlphaComponent:.6]; self.field.textColor=b; [self.unit setTitleColor:b forState:UIControlStateNormal];} else {self.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.09]; self.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:.16].CGColor; self.title.textColor=[UIColor colorWithWhite:.92 alpha:1]; self.sub.textColor=[UIColor colorWithWhite:.56 alpha:1]; self.field.textColor=[UIColor whiteColor]; [self.unit setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];} }
- (void)tap{ if(self.isToggle){ self.on=!self.on; [self style]; if(self.onToggle)self.onToggle(self.on);} }
- (void)unitTap{ if(self.onUnit)self.onUnit(); } @end

static UIView *gOverlay=nil,*gPanel=nil; static TGCell *gCell[8],*gLike=nil; static UILabel *gSubVisited,*gSubManual,*gSubSkip,*gSubLike=nil;
static void TGCounts(void){ if(gSubVisited)gSubVisited.text=[NSString stringWithFormat:@"该时段内已访 %ld人",(long)TGCountAuto()]; if(gSubManual)gSubManual.text=[NSString stringWithFormat:@"手动访问过 · %ld人",(long)TGCountManual()]; if(gSubSkip)gSubSkip.text=[NSString stringWithFormat:@"标记的人 · %ld人",(long)TGCountSkip()]; if(gSubLike)gSubLike.text=[NSString stringWithFormat:@"已点赞 %ld · 冷却中 %ld",(long)gLikeOK,(long)TGCountLikeCool()]; }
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
void TGClosePanel(void){ if(!gOverlay)return; UIView *o=gOverlay; gOverlay=nil; [UIView animateWithDuration:.38 animations:^{ gPanel.transform=CGAffineTransformMakeScale(.86,.86); gPanel.alpha=0; o.alpha=0; } completion:^(BOOL f){[o removeFromSuperview]; gPanel=nil;}]; BHLog(@"[BHTarget] v33 panel close"); }
static void TGSavePanel(void){
    NSInteger lim=[gCell[0].field.text integerValue],iv=[gCell[1].field.text integerValue],sv=[gCell[2].field.text integerValue],ov=[gCell[7].field.text integerValue],lv=[gLike.field.text integerValue];
    TGSI(kLimit,lim>0?lim:100000); TGSI(kInterval,iv>0?iv:1500); TGSI(kSkipVal,sv>0?sv:24); TGSI(kOnlineVal,ov>0?ov:30); TGSI(kLikeVal,lv>0?lv:1);
    TGSI(kSkipManual,gCell[4].on?1:0); TGSI(kSkipVisitedOn,gCell[2].on?1:0); TGSI(kSkipShadowOn,gCell[6].on?1:0); TGSI(kOnlineOn,gCell[7].on?1:0); TGSI(kSilent,gCell[5].on?1:0); TGSI(kLikeOn,gLike.on?1:0);
    BHLog(@"[BHTarget] v33 panel save limit=%ld interval=%ld",(long)lim,(long)iv); }
void TGStart(void); void TGStart(void){ TGSavePanel(); TGClosePanel(); gLimit=TGI(kLimit,100000); gDone=0; gRow=0; gPending=NO; gState=1; TGEntryState(); UIViewController *nv=TGNearbyVC(); gTable=TGFindTable(nv.view,0); gRows=gTable?[gTable numberOfRowsInSection:0]:0; BHLog(@"[BHTarget] v33 start limit=%ld rows=%ld",(long)gLimit,(long)gRows); if(!gTable){TGEntryProgress(@"未捕获身边列表（先打开身边页）");gState=2;TGEntryState();return;} TGStep(); }

void BHTargetPanelShow(void){
    if(gOverlay)return; UIViewController *top=TGTopVC(); UIView *host=top.view; if(!host)return; CGRect b=host.bounds;
    gOverlay=[[UIView alloc] initWithFrame:b]; gOverlay.backgroundColor=[UIColor clearColor]; gOverlay.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; [host addSubview:gOverlay];
    CGFloat W=278,H=334,x=(b.size.width-W)/2,y=(b.size.height-H)/2-24; if(y<70)y=70;
    gPanel=[[UIView alloc] initWithFrame:CGRectMake(x,y,W,H)]; gPanel.layer.cornerRadius=26; gPanel.layer.cornerCurve=kCACornerCurveContinuous; gPanel.clipsToBounds=YES; gPanel.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.10]; gPanel.layer.borderWidth=1; gPanel.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:.35].CGColor; gPanel.layer.shadowColor=[UIColor blackColor].CGColor; gPanel.layer.shadowOpacity=.42; gPanel.layer.shadowOffset=CGSizeMake(0,18); gPanel.layer.shadowRadius=36; [gOverlay addSubview:gPanel];
    @try{ UIBlurEffect *be=[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight]; UIVisualEffectView *bl=[UIVisualEffectView.alloc initWithEffect:be]; bl.frame=gPanel.bounds; bl.alpha=.62; bl.userInteractionEnabled=NO; bl.layer.cornerRadius=26; bl.clipsToBounds=YES; bl.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; [gPanel addSubview:bl]; }@catch(NSException*e){}
    CAGradientLayer *gr=[CAGradientLayer layer]; gr.frame=gPanel.bounds; gr.colors=@[(id)[UIColor colorWithWhite:1 alpha:.30].CGColor,(id)[UIColor colorWithWhite:1 alpha:.10].CGColor,(id)[UIColor colorWithWhite:1 alpha:.20].CGColor]; gr.startPoint=CGPointMake(0,0); gr.endPoint=CGPointMake(.75,1); [gPanel.layer addSublayer:gr];
    UILabel *ti=[[UILabel alloc] initWithFrame:CGRectMake(0,9,W,22)]; ti.text=@"痒了么？"; ti.font=[UIFont systemFontOfSize:15 weight:UIFontWeightHeavy]; ti.textColor=[UIColor labelColor]; ti.textAlignment=NSTextAlignmentCenter; ti.layer.shadowColor=[UIColor whiteColor].CGColor; ti.layer.shadowOpacity=.9; ti.layer.shadowRadius=4; [gPanel addSubview:ti];
    NSArray *titles=@[@"人数上限",@"间隔毫秒",@"跳过已访",@"跳过 🚫",@"跳过手动访",@"静默运行",@"跳过影子人",@"仅在线"],*subs=@[@"",@"",@"该时段内已访 0人",@"标记的人 · 0人",@"手动访问过 · 0人",@"关则每100人弹窗",@"分身定位",@"内上线过才访问"];
    BOOL onf[8]={YES,YES,TGB(kSkipVisitedOn,YES),YES,TGB(kSkipManual,NO),TGB(kSilent,YES),TGB(kSkipShadowOn,NO),TGB(kOnlineOn,NO)};
    NSInteger vals[8]={TGI(kLimit,100000),TGI(kInterval,1500),TGI(kSkipVal,24),0,0,0,0,TGI(kOnlineVal,30)};
    CGFloat gx=14,gy=36,cw=118,ch=42,gapX=14,gapY=7;
    for(int i=0;i<8;i++){ int col=i%2,row=i/2; TGCell *c=[[TGCell alloc] initWithFrame:CGRectMake(gx+col*(cw+gapX),gy+row*(ch+gapY),cw,ch)]; c.title.text=titles[i]; c.sub.text=subs[i]; c.on=onf[i];
        BOOL has=(i==0||i==1||i==2||i==7); c.isToggle=!has; if(has){ c.field.hidden=NO; c.field.text=[NSString stringWithFormat:@"%ld",(long)vals[i]]; c.unit.hidden=(i==0||i==1);
            if(i==2){ c.field.frame=CGRectMake(54,18,26,17); c.unit.frame=CGRectMake(82,17,26,17); [c.unit setTitle:TGSkipUnits()[TGI(kSkipUnit,1)] forState:UIControlStateNormal]; c.onUnit=^{ NSInteger u=(TGI(kSkipUnit,1)+1)%3; TGSI(kSkipUnit,u); [c.unit setTitle:TGSkipUnits()[u] forState:UIControlStateNormal]; TGCounts(); }; c.onToggle=^(BOOL o){TGSI(kSkipVisitedOn,o?1:0);}; c.isToggle=YES; }
            if(i==7){ c.field.frame=CGRectMake(46,18,26,17); c.unit.frame=CGRectMake(74,17,26,17); [c.unit setTitle:TGSkipUnits()[TGI(kOnlineUnit,0)] forState:UIControlStateNormal]; c.onUnit=^{ NSInteger u=(TGI(kOnlineUnit,0)+1)%3; TGSI(kOnlineUnit,u); [c.unit setTitle:TGSkipUnits()[u] forState:UIControlStateNormal]; }; c.onToggle=^(BOOL o){TGSI(kOnlineOn,o?1:0);}; c.isToggle=YES; }
        } else if(i==3){ UILongPressGestureRecognizer *lp=[[UILongPressGestureRecognizer alloc] initWithTarget:nil action:nil]; (void)lp; }
        if(i==4)c.onToggle=^(BOOL o){TGSI(kSkipManual,o?1:0);}; if(i==5)c.onToggle=^(BOOL o){TGSI(kSilent,o?1:0);}; if(i==6)c.onToggle=^(BOOL o){TGSI(kSkipShadowOn,o?1:0);};
        c.sub.hidden=(i==0||i==1); [gPanel addSubview:c]; gCell[i]=c; if(i==2)gSubVisited=c.sub; if(i==4)gSubManual=c.sub; if(i==3){gSubSkip=c.sub; [c addGestureRecognizer:[[UILongPressGestureRecognizer alloc] initWithTarget:c action:@selector(skipLP)]];}
    }
    gLike=[[TGCell alloc] initWithFrame:CGRectMake(gx,36+4*(ch+gapY)+2,W-2*gx,36)]; gLike.title.text=@"自动点赞"; gLike.on=TGB(kLikeOn,YES); gLike.isToggle=YES; gLike.sub.text=@"已点赞 0 · 冷却中 0"; gLike.field.hidden=NO; gLike.field.frame=CGRectMake(62,10,26,17); gLike.field.text=[NSString stringWithFormat:@"%ld",(long)TGI(kLikeVal,1)]; gLike.unit.hidden=NO; gLike.unit.frame=CGRectMake(90,9,26,17); [gLike.unit setTitle:TGLikeUnits()[TGI(kLikeUnit,1)] forState:UIControlStateNormal]; gLike.onUnit=^{ NSInteger u=(TGI(kLikeUnit,1)+1)%2; TGSI(kLikeUnit,u); [gLike.unit setTitle:TGLikeUnits()[u] forState:UIControlStateNormal]; }; gLike.onToggle=^(BOOL o){TGSI(kLikeOn,o?1:0);}; [gPanel addSubview:gLike]; gSubLike=gLike.sub;
    UIButton *cancel=[UIButton buttonWithType:UIButtonTypeSystem]; cancel.frame=CGRectMake(gx,H-44,(W-2*gx-8)/2,34); [cancel setTitle:@"取消" forState:UIControlStateNormal]; [cancel setTitleColor:[UIColor colorWithWhite:.2 alpha:1] forState:UIControlStateNormal]; cancel.titleLabel.font=[UIFont systemFontOfSize:13]; cancel.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.14]; cancel.layer.cornerRadius=17; cancel.layer.borderWidth=1; cancel.layer.borderColor=[[UIColor whiteColor] colorWithAlphaComponent:.35].CGColor; [cancel addTarget:gOverlay action:@selector(tgCancel) forControlEvents:UIControlEventTouchUpInside]; [gPanel addSubview:cancel];
    UIButton *go=[UIButton buttonWithType:UIButtonTypeSystem]; go.frame=CGRectMake(gx+(W-2*gx-8)/2+8,H-44,(W-2*gx-8)/2,34); [go setTitle:@"开始" forState:UIControlStateNormal]; [go setTitleColor:[UIColor colorWithRed:.04 green:.24 blue:.6 alpha:1] forState:UIControlStateNormal]; go.titleLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightBold]; go.backgroundColor=[[UIColor whiteColor] colorWithAlphaComponent:.92]; go.layer.cornerRadius=17; [go addTarget:gOverlay action:@selector(tgStart) forControlEvents:UIControlEventTouchUpInside]; [gPanel addSubview:go];
    TGCounts(); gPanel.transform=CGAffineTransformMakeScale(.86,.86); gPanel.alpha=0; [UIView animateWithDuration:.55 delay:0 usingSpringWithDamping:.78 initialSpringVelocity:.5 options:UIViewAnimationOptionCurveEaseOut animations:^{ gPanel.transform=CGAffineTransformIdentity; gPanel.alpha=1; } completion:nil]; BHLog(@"[BHTarget] v33 panel open 278x334");
}

// TGCell 长按管理 / overlay 动作
@interface TGCell (TGAct) - (void)skipLP; @end
@implementation TGCell (TGAct) - (void)skipLP{ TGSkipManager(); } @end
@interface UIView (TGOverlayAct) - (void)tgCancel; - (void)tgStart; @end
@implementation UIView (TGOverlayAct) - (void)tgCancel{TGClosePanel();} - (void)tgStart{TGStart();} @end

#pragma mark - hooks + install
static void (*origLike)(id,SEL,id,unsigned long long,BOOL,id,id,id);
static void TGLikeEntry(id self,SEL _cmd,id did,unsigned long long type,BOOL circle,id img,id ok,id bad){
    BHLog(@"[BHTarget] v33 like probe entry dynamic=%ld",(long)[did longValue]);
    id okb=^(id r){ BHLog(@"[BHTarget] v33 like probe success dynamic=%ld",(long)[did longValue]); if(ok)((void(^)(id))ok)(r); };
    id bdb=^(id r){ BHLog(@"[BHTarget] v33 like probe failure dynamic=%ld",(long)[did longValue]); if(bad)((void(^)(id))bad)(r); };
    if(origLike)((void(*)(id,SEL,id,unsigned long long,BOOL,id,id,id))origLike)(self,_cmd,did,type,circle,img,okb,bdb);
}
static void (*origBlock)(id,SEL,id);
static void TGBlock(id self,SEL _cmd,id snd){
    NSString *uid=TGStr(self,@[@"uid",@"targetUid"]); if(!uid.length){@try{id u=[self valueForKey:@"userInfo"]; uid=TGStr(u,@[@"target_uid",@"uid"]);}@catch(NSException*e){}}
    BHLog(@"[BHTarget] v33 block entry uid=%@",uid.length?[NSString stringWithFormat:@"%04lx",(unsigned long)(uid.hash&0xffff)]:@"-"); if(uid.length)TGSkipAdd(uid,nil); if(origBlock)((void(*)(id,SEL,id))origBlock)(self,_cmd,snd);
}
static void TGProbe(const char *c,const char *s,BOOL cls){ Class k=objc_getClass(c); SEL x=NSSelectorFromString([NSString stringWithUTF8String:s]); Method m=k?(cls?class_getClassMethod(k,x):class_getInstanceMethod(k,x)):NULL; BHLog(@"[BHTarget] v33 probe %s.%s class=%d exists=%d enc=%s",c,s,cls?1:0,m?1:0,m?method_getTypeEncoding(m):"-"); }
void BHTargetInstall(void){
    if(gInstalled)return; gInstalled=YES; BHLog(@"[BHTarget] v33 install build=076ALBUMCITY33");
    [[NSUserDefaults standardUserDefaults] registerDefaults:@{kLimit:@100000,kInterval:@1500,kSkipVal:@24,kSkipUnit:@1,kSkipManual:@NO,kSilent:@YES,kOnlineVal:@30,kOnlineUnit:@0,kLikeOn:@YES,kLikeVal:@1,kLikeUnit:@1,kSkipList:@[],kVisitedAuto:@{},kVisitedManual:@{},kLikeTimes:@{},kSkipVisitedOn:@YES,kSkipShadowOn:@NO,kOnlineOn:@NO}];
    TGProbe("BDNearbyBViewController","viewDidAppear:",NO); TGProbe("BDNearbyListTableViewCell","setUser:",NO);
    TGProbe("BDDynamicHttpRequest","markLikedForDynamicWithID:type:isFromCircle:img_id:success:failure:",NO);
    TGProbe("BDDynamicCell","zanPressed:isDouble:",NO); TGProbe("BDHomePageBlockController","onBlock:",NO);
    Class dc=objc_getClass("BDDynamicHttpRequest"); SEL ds=NSSelectorFromString(@"markLikedForDynamicWithID:type:isFromCircle:img_id:success:failure:"); if(dc){Method m=class_getInstanceMethod(dc,ds); if(m){origLike=(void*)method_setImplementation(m,(IMP)TGLikeEntry); BHLog(@"[BHTarget] v33 hook like probe ok=1");}}
    Class bc=objc_getClass("BDHomePageBlockController"); SEL bs=NSSelectorFromString(@"onBlock:"); if(bc){Method m=class_getInstanceMethod(bc,bs); if(m){origBlock=(void*)method_setImplementation(m,(IMP)TGBlock); BHLog(@"[BHTarget] v33 hook block ok=1");}}
    gEntry=[[TGEntry alloc] initWithFrame:CGRectMake(0,0,96,32)]; UIWindow *kw=[UIApplication sharedApplication].keyWindow; if(kw){gHost=kw;[kw addSubview:gEntry];} gEntry.hidden=YES;
    gTimer=[NSTimer timerWithTimeInterval:.5 repeats:YES block:^(NSTimer*t){TGTick();}]; [[NSRunLoop mainRunLoop] addTimer:gTimer forMode:NSRunLoopCommonModes];
    BHTargetRefreshEntry(); BHLog(@"[BHTarget] v33 install done");
}