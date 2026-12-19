//
//  BHChatLiveFix.m — REV23 Part A：聊天列表通话卡「创建时藏 + 高度源头归零」
//  只 hook BDSessionCallLiveHeader 的 5 个方法；开关 BHSwitch_no_call_module 开时生效，关时原样放行。
//  不改 sweep、不改 BHChatKickHeaderRelayout、不碰 BDSessionListHeader1。
//
#import "BHChatLiveFix.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>

extern void BHLog(NSString *fmt, ...);
extern BOOL BHSwitchEnabled(NSString *key);

static NSString *BHCFNorm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) { char c = *p; if ((c >= '0' && c <= '9') || c == ' ') continue; [s appendFormat:@"%c", c]; }
    return s;
}
static BOOL BHCFDefinesSelf(Class cls, SEL sel) {
    if (!cls) return NO;
    unsigned int n = 0; Method *list = class_copyMethodList(cls, &n); BOOL f = NO;
    for (unsigned int i = 0; i < n; i++) if (method_getName(list[i]) == sel) { f = YES; break; }
    if (list) free(list);
    return f;
}
static void BHCFInstall(Class cls, NSString *selName, BOOL classMethod, NSString *expect, IMP imp, IMP *origOut, NSString *label) {
    if (!cls) { BHLog(@"[BHChatFix] %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Class owner = classMethod ? object_getClass((id)cls) : cls;
    if (!BHCFDefinesSelf(owner, sel)) { BHLog(@"[BHChatFix] %@ installed=0 reason=not defined by self", label); return; }
    Method m = classMethod ? class_getClassMethod(cls, sel) : class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *norm = BHCFNorm(enc);
    NSString *expectNorm = BHCFNorm([expect UTF8String]);   // F1-1：expect 同样归一化后再比
    if (!m || !norm || !expectNorm || ![norm isEqualToString:expectNorm]) {
        BHLog(@"[BHChatFix] %@ installed=0 reason=expected=%@ actual=%@", label, expect, enc ? @(enc) : @"(null)");
        return;
    }
    IMP cur = method_getImplementation(m);
    if (cur == imp) { BHLog(@"[BHChatFix] %@ installed=1 enc=%s (already)", label, enc); return; }
    if (origOut && *origOut == NULL) *origOut = cur;
    method_setImplementation(m, imp);
    BHLog(@"[BHChatFix] %@ installed=1 enc=%s", label, enc);
}

#pragma mark - A1 initWithFrame:（创建时就藏）

static id (*gCF_initWithFrame)(id, SEL, CGRect) = NULL;
static id cf_initWithFrame(id self, SEL _cmd, CGRect frame) {
    id r = gCF_initWithFrame ? gCF_initWithFrame(self, _cmd, frame) : nil;
    @try {
        BOOL on = BHSwitchEnabled(BHKeyNoCallModule);
        BHLog(@"[BHChatFix] entry -[BDSessionCallLiveHeader initWithFrame:] switch=%d", on ? 1 : 0);
        if (on && r) ((UIView *)r).hidden = YES;   // 创建即藏，首帧不露
    } @catch (__unused NSException *e) {}
    return r;
}

#pragma mark - A2/A3/A4 三个高度源头归零

static CGFloat (*gCF_preferredHeight)(id, SEL) = NULL;
static CGFloat cf_preferredHeight(id self, SEL _cmd) {
    CGFloat v = gCF_preferredHeight ? gCF_preferredHeight(self, _cmd) : 0.0;
    BOOL on = BHSwitchEnabled(BHKeyNoCallModule);
    BHLog(@"[BHChatFix] entry +preferredHeight orig=%.1f switch=%d -> %.1f", v, on ? 1 : 0, on ? 0.0 : v);
    return on ? 0.0 : v;
}
static CGFloat (*gCF_contentHeight)(id, SEL) = NULL;
static CGFloat cf_contentHeight(id self, SEL _cmd) {
    CGFloat v = gCF_contentHeight ? gCF_contentHeight(self, _cmd) : 0.0;
    BOOL on = BHSwitchEnabled(BHKeyNoCallModule);
    BHLog(@"[BHChatFix] entry -p_contentHeight orig=%.1f switch=%d -> %.1f", v, on ? 1 : 0, on ? 0.0 : v);
    return on ? 0.0 : v;
}
static CGFloat (*gCF_baseHeaderHeight)(id, SEL) = NULL;
static CGFloat cf_baseHeaderHeight(id self, SEL _cmd) {
    CGFloat v = gCF_baseHeaderHeight ? gCF_baseHeaderHeight(self, _cmd) : 0.0;
    BOOL on = BHSwitchEnabled(BHKeyNoCallModule);
    BHLog(@"[BHChatFix] entry -p_baseHeaderHeight orig=%.1f switch=%d -> %.1f", v, on ? 1 : 0, on ? 0.0 : v);
    return on ? 0.0 : v;
}

#pragma mark - A5 layoutSubviews 二次兜底

static void (*gCF_layout)(id, SEL) = NULL;
static void cf_layoutSubviews(id self, SEL _cmd) {
    if (gCF_layout) gCF_layout(self, _cmd);
    @try {
        if (!BHSwitchEnabled(BHKeyNoCallModule)) return;
        NSInteger hid = 0;
        for (UIView *v in ((UIView *)self).subviews) {
            if ([NSStringFromClass([v class]) isEqualToString:@"BDSessionCallLiveCardView"] && !v.hidden) {
                v.hidden = YES; hid++;
            }
        }
        if (hid > 0) BHLog(@"[BHChatFix] layoutSubviews re-hide cards=%ld", (long)hid);
    } @catch (__unused NSException *e) {}
}


#pragma mark - EXP70 聊天页卡片+爱心源头去除（dump: BDChatSafeTipCell/BDMsgSafetyTipView/BDChatInfoCardView/BDPagView@378,100/NewKeyBoard gift@301.5,59；原版 purify: getSafetyTipViewHeight/setGiftButton:，enhancer: SafeTipCell fittingSize/layout）

static void BHCFInstallOverride(Class cls, NSString *selName, NSString *expect, IMP imp, IMP *origOut, NSString *label) {
    if (!cls) { BHLog(@"[BHChatFix] v70 %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) { BHLog(@"[BHChatFix] v70 %@ installed=0 reason=method absent", label); return; }
    const char *enc = method_getTypeEncoding(m);
    NSString *norm = BHCFNorm(enc), *en = BHCFNorm([expect UTF8String]);
    if (!norm || ![norm isEqualToString:en]) { BHLog(@"[BHChatFix] v70 %@ installed=0 expected=%@ actual=%s", label, expect, enc?enc:"(null)"); return; }
    IMP cur = method_getImplementation(m);
    if (cur == imp) { BHLog(@"[BHChatFix] v70 %@ installed=1 (already)", label); return; }
    if (origOut && *origOut == NULL) *origOut = cur;
    if (BHCFDefinesSelf(cls, sel)) method_setImplementation(m, imp);
    else class_addMethod(cls, sel, imp, enc);
    BHLog(@"[BHChatFix] v70 %@ installed=1 enc=%s", label, enc);
}
static BOOL BH70CardsOn(void){ return BHSwitchEnabled(BHKeyNoSessionCallCard); }
static BOOL BH70HeartOn(void){ return BHSwitchEnabled(BHKeyNoChatHeart); }
static int g70Log=0;
static void BH70Log(NSString *what){ if(g70Log++<40) BHLog(@"[BHChatFix] v70 %@", what); }

static void (*g70_safeLayout)(id,SEL)=NULL;
static void cf70_safeLayout(id self,SEL _cmd){ if(g70_safeLayout)g70_safeLayout(self,_cmd); @try{ if(!BH70CardsOn())return; UIView *cv=[(UITableViewCell*)self contentView]; for(UIView *v in cv.subviews) v.hidden=YES; BH70Log(@"SafeTipCell layout hide subviews"); }@catch(__unused NSException *e){} }
static CGSize (*g70_fit1)(id,SEL,CGSize)=NULL;
static CGSize cf70_fit1(id self,SEL _cmd,CGSize sz){ CGSize r=g70_fit1?g70_fit1(self,_cmd,sz):CGSizeZero; if(BH70CardsOn()){ BH70Log([NSString stringWithFormat:@"SafeTipCell fitting %.0fx%.0f -> 0 height",r.width,r.height]); return CGSizeMake(r.width,0); } return r; }
static CGSize (*g70_fit2)(id,SEL,CGSize,float,float)=NULL;
static CGSize cf70_fit2(id self,SEL _cmd,CGSize sz,float h,float v){ CGSize r=g70_fit2?g70_fit2(self,_cmd,sz,h,v):CGSizeZero; if(BH70CardsOn()){ BH70Log([NSString stringWithFormat:@"SafeTipCell fitting2 %.0fx%.0f -> 0 height",r.width,r.height]); return CGSizeMake(r.width,0); } return r; }
static CGFloat (*g70_tipH1)(id,SEL)=NULL;
static CGFloat cf70_tipH1(id self,SEL _cmd){ CGFloat v=g70_tipH1?g70_tipH1(self,_cmd):0; if(BH70CardsOn()){ BH70Log([NSString stringWithFormat:@"MsgSafetyTip height %.0f -> 0",v]); return 0; } return v; }
static CGFloat (*g70_tipH2)(id,SEL)=NULL;
static CGFloat cf70_tipH2(id self,SEL _cmd){ CGFloat v=g70_tipH2?g70_tipH2(self,_cmd):0; if(BH70CardsOn()){ BH70Log([NSString stringWithFormat:@"MessageSafetyTip height %.0f -> 0",v]); return 0; } return v; }
static void (*g70_infoLayout)(id,SEL)=NULL;
static void cf70_infoLayout(id self,SEL _cmd){ if(g70_infoLayout)g70_infoLayout(self,_cmd); @try{ if(BH70CardsOn() && !((UIView*)self).hidden){ ((UIView*)self).hidden=YES; BH70Log(@"ChatInfoCardView hidden"); } }@catch(__unused NSException *e){} }
static void (*g70_tipLayout)(id,SEL)=NULL;
static void cf70_tipLayout(id self,SEL _cmd){ if(g70_tipLayout)g70_tipLayout(self,_cmd); @try{ if(BH70CardsOn() && !((UIView*)self).hidden){ ((UIView*)self).hidden=YES; BH70Log(@"MsgSafetyTipView hidden"); } }@catch(__unused NSException *e){} }

// EXP71: EXP70 top heart missed because dump 125525 shows BDSecurityView is a SIBLING of BDPagView@378,100
// (parent chain is all generic UIView), so ancestor-only predicate never matched. Accept sibling evidence too.
static BOOL BH71IsHeartPagIn(UIView *v, UIView *parent){
    CGRect f=v.frame;
    BOOL top=fabs(f.origin.x-378.0)<6.0&&fabs(f.origin.y-100.0)<6.0;
    BOOL kb=fabs(f.origin.x-382.0)<4.0&&fabs(f.origin.y-2.5)<4.0;
    if(!top&&!kb) return NO;
    UIView *p=parent?:v.superview; int g=0;
    while(p&&g++<30){ NSString *c=NSStringFromClass([p class]);
        if(kb&&[c containsString:@"HPGrowingTextView"]) return YES;
        if(top&&([c hasPrefix:@"BDChat"]||[c isEqualToString:@"BDSecurityView"]||[c isEqualToString:@"BDMessageTableView"])) return YES;
        p=p.superview; }
    if(top){
        UIView *par=parent?:v.superview;
        for(UIView *sib in par.subviews){ NSString *c=NSStringFromClass([sib class]);
            if([c isEqualToString:@"BDSecurityView"]||[c isEqualToString:@"BDMessageTableView"]||[c hasPrefix:@"BDChat"]) return YES; }
        for(UIView *sub in v.subviews){ if([NSStringFromClass([sub class]) isEqualToString:@"PAGView"]&&fabs(sub.frame.origin.y-(-234.0))<8.0) return YES; }
    }
    return NO;
}
static BOOL BH70IsHeartPag(UIView *v){ return BH71IsHeartPagIn(v,nil); }
static void (*g70_pagMove)(id,SEL)=NULL;
static void cf70_pagMove(id self,SEL _cmd){ if(g70_pagMove)g70_pagMove(self,_cmd); @try{ if(BH70HeartOn()&&BH70IsHeartPag((UIView*)self)){ ((UIView*)self).hidden=YES; BH70Log(@"heart BDPagView hidden didMove"); } }@catch(__unused NSException *e){} }
static void (*g70_pagLayout)(id,SEL)=NULL;
static void cf70_pagLayout(id self,SEL _cmd){ if(g70_pagLayout)g70_pagLayout(self,_cmd); @try{ if(BH70HeartOn()&&!((UIView*)self).hidden&&BH70IsHeartPag((UIView*)self)){ ((UIView*)self).hidden=YES; BH70Log(@"heart BDPagView hidden layout"); } }@catch(__unused NSException *e){} }
static void (*g70_setGift)(id,SEL,id)=NULL;
static void cf70_setGift(id self,SEL _cmd,id btn){ if(g70_setGift)g70_setGift(self,_cmd,btn); @try{ if(BH70HeartOn()&&[btn isKindOfClass:[UIView class]]){ ((UIView*)btn).hidden=YES; BH70Log(@"heart giftButton hidden setGiftButton"); } }@catch(__unused NSException *e){} }
static void (*g70_kbLayout)(id,SEL)=NULL;
static void cf70_kbLayout(id self,SEL _cmd){ if(g70_kbLayout)g70_kbLayout(self,_cmd); @try{ if(!BH70HeartOn())return;
    id gift=nil; @try{ gift=[self valueForKey:@"giftButton"]; }@catch(__unused NSException *e){}
    if([gift isKindOfClass:[UIView class]]&&!((UIView*)gift).hidden){ ((UIView*)gift).hidden=YES; BH70Log(@"heart giftButton hidden kbLayout"); }
    for(UIView *v in ((UIView*)self).subviews){ if([v isKindOfClass:[UIButton class]]&&fabs(v.frame.origin.x-301.5)<6.0&&fabs(v.frame.origin.y-59.0)<6.0&&!v.hidden){ v.hidden=YES; BH70Log(@"heart keyboard button @301.5,59 hidden"); } }
    for(UIView *v in ((UIView*)self).subviews) for(UIView *w in v.subviews){ if([w isKindOfClass:[UIButton class]]&&fabs(w.frame.origin.x-301.5)<6.0&&fabs(w.frame.origin.y-59.0)<6.0&&!w.hidden){ w.hidden=YES; BH70Log(@"heart keyboard button nested @301.5,59 hidden"); } }
 }@catch(__unused NSException *e){} }


// EXP71 pink heart: hide before entering hierarchy + block host unhide
static void (*g71_pagWillMove)(id,SEL,id)=NULL;
static void cf71_pagWillMove(id self,SEL _cmd,id parent){ @try{ if(parent&&BH70HeartOn()&&BH71IsHeartPagIn((UIView*)self,(UIView*)parent)){ ((UIView*)self).hidden=YES; BH70Log(@"v71 heart BDPagView hidden willMove"); } }@catch(__unused NSException *e){} if(g71_pagWillMove)g71_pagWillMove(self,_cmd,parent); }
static void (*g71_pagSetHidden)(id,SEL,BOOL)=NULL;
static void cf71_pagSetHidden(id self,SEL _cmd,BOOL hidden){ @try{ if(!hidden&&BH70HeartOn()&&BH70IsHeartPag((UIView*)self)){ BH70Log(@"v71 heart BDPagView unhide blocked setHidden"); hidden=YES; } }@catch(__unused NSException *e){} if(g71_pagSetHidden)g71_pagSetHidden(self,_cmd,hidden); }

// EXP71 mine header profile guide ("66% complete" pill): source methods updateInfoProgress/updateProfileGuideView
// (objc_meta BDMineHeaderView3), views editGuideBackgroundView/editGuideButton/editGuideTitleLabel @99,144 / label @121,147.7
static BOOL BH71MineGuideOn(void){ return BHSwitchEnabled(BHKeyNoMineVip); }
static void BH71HideMineGuide(id self, NSString *src){
    @try{ if(!BH71MineGuideOn()) return;
        int hid=0;
        for(NSString *k in @[@"editGuideBackgroundView",@"editGuideButton",@"editGuideTitleLabel"]){
            id v=nil; @try{ v=[self valueForKey:k]; }@catch(__unused NSException *e){}
            if([v isKindOfClass:[UIView class]]&&!((UIView*)v).hidden){ ((UIView*)v).hidden=YES; hid++; }
        }
        // fallback by dump position/text in case property names drift
        UIView *root=(UIView*)self;
        NSMutableArray *stack=[NSMutableArray arrayWithArray:root.subviews];
        while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
            if([v isKindOfClass:[UILabel class]]){ NSString *t=((UILabel*)v).text?:@"";
                if(([t containsString:@"完善"]&&[t containsString:@"错配"])&&!v.hidden){ v.hidden=YES; hid++; } }
            [stack addObjectsFromArray:v.subviews]; }
        id con=nil; @try{ con=[self valueForKey:@"editGuideHeightConstraint"]; }@catch(__unused NSException *e){}
        if([con isKindOfClass:[NSLayoutConstraint class]]&&fabs(((NSLayoutConstraint*)con).constant)>0.01){
            ((NSLayoutConstraint*)con).constant=0; hid++;
            [(UIView*)self setNeedsLayout];
        }
        if(hid>0) BH70Log([NSString stringWithFormat:@"v71 mine guide hidden src=%@ n=%d",src,hid]);
    }@catch(__unused NSException *e){}
}
static void (*g71_updInfo)(id,SEL)=NULL;
static void cf71_updInfo(id self,SEL _cmd){ if(g71_updInfo)g71_updInfo(self,_cmd); BH71HideMineGuide(self,@"updateInfoProgress"); }
static void (*g71_updGuide)(id,SEL)=NULL;
static void cf71_updGuide(id self,SEL _cmd){ if(g71_updGuide)g71_updGuide(self,_cmd); BH71HideMineGuide(self,@"updateProfileGuideView"); }
static void (*g71_mineLayout)(id,SEL)=NULL;
static void cf71_mineLayout(id self,SEL _cmd){ if(g71_mineLayout)g71_mineLayout(self,_cmd); BH71HideMineGuide(self,@"layoutSubviews"); }


// EXP72 home page two guides (screenshot BDHomeViewController / BDHomeDynamicController):
//  1) "设置此刻状态，让交友更高效" button (UIButton 222x42 in profile header)
//  2) "主页吸引力 20% / 发布首个动态… / 查看攻略" card in dynamic table
// No dedicated class in objc_meta for either (searched attract/charm/guide classes; orig log silent),
// so event-source by exact copy: home VC appear/layout scan + dynamic controller cell/height hooks.
// Height recorded per indexPath -> 0, no blank gap. No periodic sweep.
static BOOL BH72On(void){ return BHSwitchEnabled(BHKeyNoMineVip); }
static int g72Log=0;
static void BH72Log(NSString *w){ if(g72Log++<40) BHLog(@"[BHChatFix] v72 %@",w); }
static NSMutableSet *BH72Rows(void){ static NSMutableSet *set=nil; if(!set) set=[NSMutableSet set]; return set; }
static NSString *BH72LabelText(UIView *v){
    if([v isKindOfClass:[UILabel class]]) return ((UILabel*)v).text;
    if([v isKindOfClass:[UIButton class]]) return ((UIButton*)v).currentTitle;
    return nil;
}
static void BH72Collapse(UIView *v){
    @try{
        for(NSLayoutConstraint *c in v.constraints)
            if(c.firstItem==v && c.firstAttribute==NSLayoutAttributeHeight && !c.secondItem) c.constant=0;
        for(NSLayoutConstraint *c in v.superview.constraints)
            if(c.firstItem==v && c.firstAttribute==NSLayoutAttributeHeight && !c.secondItem) c.constant=0;
        [v.superview setNeedsLayout];
    }@catch(__unused NSException *e){}
}
static BOOL BH72SubtreeHas(UIView *root, NSString *needle){
    NSMutableArray *stack=[NSMutableArray arrayWithObject:root];
    while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
        NSString *t=BH72LabelText(v);
        if(t && [t containsString:needle]) return YES;
        [stack addObjectsFromArray:v.subviews]; }
    return NO;
}
static int BH72ScanHome(UIView *root, NSString *src){
    if(!root || !BH72On()) return 0;
    int hid=0;
    @try{
        NSMutableArray *stack=[NSMutableArray arrayWithArray:root.subviews];
        while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
            NSString *t=BH72LabelText(v);
            if(t && [t containsString:@"设置此刻状态"]){
                UIView *target=v;
                for(UIView *a=v; a && a!=root; a=a.superview){
                    if([a isKindOfClass:[UIButton class]]){ target=a; break; }
                    if(a.frame.size.height<=55 && a.frame.size.width<330) target=a;
                }
                // EXP73: hide ONLY, no collapse/superview-hide. EXP72 collapsing height
                // pulled the white card up and exposed blue header (440x481) as a missing
                // chunk and swallowed follow/fans row. Leaving layout intact lets the
                // white card behind fill the spot.
                if(!target.hidden){ target.hidden=YES; hid++;
                    NSMutableString *chain=[NSMutableString string];
                    for(UIView *a=target;a&&a!=root;a=a.superview)
                        [chain appendFormat:@"%@:%.0fx%.0f@%.0f,%.0f ",NSStringFromClass([a class]),a.frame.size.width,a.frame.size.height,a.frame.origin.x,a.frame.origin.y];
                    BHLog(@"[BHChatFix] v73 home status guide hidden-only src=%@ chain=%@",src,chain); }
                continue;
            }
            if(t && ([t containsString:@"主页吸引力"] || [t containsString:@"查看攻略"])){
                UIView *cell=nil, *card=nil;
                for(UIView *a=v; a && a!=root; a=a.superview){
                    if([a isKindOfClass:[UITableViewCell class]]){ cell=a; break; }
                    if(a.frame.size.height>=80 && a.frame.size.height<=240 && a.frame.size.width>300) card=a;
                }
                if(cell){
                    for(UIView *sub in ((UITableViewCell*)cell).contentView.subviews)
                        if(!sub.hidden){ sub.hidden=YES; hid++; }
                    BH72Log([NSString stringWithFormat:@"home attract card cell hidden src=%@ cls=%@",src,NSStringFromClass([cell class])]);
                }else if(card && !card.hidden){
                    card.hidden=YES; BH72Collapse(card); hid++;
                    BH72Log([NSString stringWithFormat:@"home attract card hidden src=%@ cls=%@ %.0fx%.0f",src,NSStringFromClass([card class]),card.frame.size.width,card.frame.size.height]);
                }
                continue;
            }
            [stack addObjectsFromArray:v.subviews];
        }
    }@catch(__unused NSException *e){}
    return hid;
}
static void (*g72_homeWillAppear)(id,SEL,BOOL)=NULL;
static void cf72_homeWillAppear(id self,SEL _cmd,BOOL a){ if(g72_homeWillAppear)g72_homeWillAppear(self,_cmd,a);
    @try{ BH72ScanHome(((UIViewController*)self).view,@"viewWillAppear"); }@catch(__unused NSException *e){} }
static void (*g72_homeLayout)(id,SEL)=NULL;
static void cf72_homeLayout(id self,SEL _cmd){ if(g72_homeLayout)g72_homeLayout(self,_cmd);
    @try{ static NSTimeInterval last=0; NSTimeInterval now=[NSDate timeIntervalSinceReferenceDate];
        if(now-last<0.4) return; last=now;
        BH72ScanHome(((UIViewController*)self).view,@"viewDidLayoutSubviews"); }@catch(__unused NSException *e){} }
static BOOL BH72IsAttractCell(UIView *cell){
    return BH72SubtreeHas(cell,@"主页吸引力") || BH72SubtreeHas(cell,@"查看攻略");
}
static void BH72RecordRow(UITableView *tv, NSIndexPath *ip, UIView *cell, NSString *src){
    for(UIView *sub in ((UITableViewCell*)cell).contentView.subviews) sub.hidden=YES;
    NSString *key=[NSString stringWithFormat:@"%ld-%ld",(long)ip.section,(long)ip.row];
    if(![BH72Rows() containsObject:key]){
        [BH72Rows() addObject:key];
        BH72Log([NSString stringWithFormat:@"home attract row recorded src=%@ %@ cls=%@",src,key,NSStringFromClass([cell class])]);
        static BOOL reloading=NO;
        if(tv && !reloading){ reloading=YES;
            dispatch_async(dispatch_get_main_queue(),^{ @try{ [tv reloadData]; }@catch(__unused NSException *e){} reloading=NO; }); }
    }
}
static id (*g72_dynCell)(id,SEL,id,id)=NULL;
static id cf72_dynCell(id self,SEL _cmd,id tv,id ip){
    id cell=g72_dynCell?g72_dynCell(self,_cmd,tv,ip):nil;
    @try{ if(BH72On() && [cell isKindOfClass:[UITableViewCell class]] && BH72IsAttractCell(cell))
        BH72RecordRow(tv,ip,cell,@"cellForRow"); }@catch(__unused NSException *e){}
    return cell;
}
static CGFloat (*g72_dynHeight)(id,SEL,id,id)=NULL;
static CGFloat cf72_dynHeight(id self,SEL _cmd,id tv,id ip){
    @try{ if(BH72On() && ip){
        NSString *key=[NSString stringWithFormat:@"%ld-%ld",(long)((NSIndexPath*)ip).section,(long)((NSIndexPath*)ip).row];
        if([BH72Rows() containsObject:key]) return 0; } }@catch(__unused NSException *e){}
    return g72_dynHeight?g72_dynHeight(self,_cmd,tv,ip):0;
}
static void (*g72_dynWillDisplay)(id,SEL,id,id,id)=NULL;
static void cf72_dynWillDisplay(id self,SEL _cmd,id tv,id cell,id ip){
    if(g72_dynWillDisplay)g72_dynWillDisplay(self,_cmd,tv,cell,ip);
    @try{ if(BH72On() && [cell isKindOfClass:[UITableViewCell class]] && BH72IsAttractCell(cell))
        BH72RecordRow(tv,ip,cell,@"willDisplayCell"); }@catch(__unused NSException *e){}
}

// EXP73 visitor unlock (orig switch_visitor_unlock "卡片不模糊、自动加载全部";
// orig hooks RecentlyVisitorViewController.p_needToBuyVip, BDUserVisitorCell.setShowBlur:/showBlur).
// Screenshot: mask recentlyvisitor_mask_light UIImageView 440x314 over list +
// "还有229人也来看过你，开通会员解锁完整访客信息/立即开通" footer, cells blurred.
// privilege_all already on yet mask remained -> host check moved; cut at these sources.
static BOOL BH73VisitorOn(void){ return BHSwitchEnabled(BHKeyNoVisitorAd); }
static int BH73ScanVisitor(UIView *root, NSString *src);
static int g73Log=0;
static void BH73Log(NSString *w){ if(g73Log++<300) BHLog(@"[BHChatFix] v73 %@",w); }
// EXP74: p_needToBuyVip is VOID (log enc=v16@0:8; EXP73 B@: install failed).
// Orig: intercept it (no buy UI) and trigger loadMoreVisitor; scroll-to-bottom
// also auto-loads (visitorTable->loadMoreVisitor / visitTable->loadMoreVisit);
// p_processWithNewVisitors:/Visits: chain next page until count stops growing.
static void (*g73_needVip)(id,SEL)=NULL;
static NSInteger BH74Count(id vc,NSString *key){ @try{ id a=[vc valueForKey:key]; return [a respondsToSelector:@selector(count)]?(NSInteger)[a count]:-1; }@catch(__unused NSException *e){ return -1; } }
static void BH74ResetChain(void);
static BOOL g78ChainDead=NO; // EXP80: auto-chain done/paused only; scroll/refresh re-arm, never blocks host pagination
// EXP80 visitor chain root cause (log f46ec093): chain started fine both
// entries (6->12->18 / refresh-interleaved 6->12), then procVisitors returned
// full pages (argCount=6) with after==before (host dedup via visitorsIDSet,
// cursor not advanced under concurrent chain+scrollBottom+refresh triggers).
// stall>=2 declared chainDead permanently for the appearance; manual refresh
// (MJRefresh 16:02:44/47/55) never reset it (only viewWillAppear did) and
// chainDead blocked even scrollBottom loadMore (hundreds of blocked logs,
// BH73Log cap 300 eaten by spam) -> refresh stuck at 6. Fix from first
// principles: serialize loadMore (one in flight per list), duplicate page =
// retry with backoff not death, true end only on empty/partial page, refresh
// first-page replace re-arms chain + resets snapshot, scroll re-kicks.
static int g80Log=0;
static void BH80Log(NSString *w){ if(g80Log++<200) BHLog(@"[BHChatFix] v80 %@",w); }
static NSTimeInterval g80InFlightV=0,g80InFlightT=0;
static int g80RetryV=0,g80RetryT=0;
static NSInteger g80MaxIncV=0,g80MaxIncT=0;
static NSInteger BH80Int(id vc,NSString *key){ @try{ id a=[vc valueForKey:key]; return [a respondsToSelector:@selector(integerValue)]?[a integerValue]:-999; }@catch(__unused NSException *e){ return -999; } }
static void BH74LoadMore(id vc,NSString *selName,NSString *why){
    if(!vc||!BH73VisitorOn()) return;
    BOOL isV=[selName isEqualToString:@"loadMoreVisitor"];
    NSTimeInterval now0=[NSDate timeIntervalSinceReferenceDate];
    NSTimeInterval *inF=isV?&g80InFlightV:&g80InFlightT;
    if(*inF>0 && now0-*inF<4.0){ static int sk=0; if(sk++%50==0) BH80Log([NSString stringWithFormat:@"%@ skipped why=%@ inFlight age=%.1f",selName,why,now0-*inF]); return; }
    if(isV && g78ChainDead && [why isEqualToString:@"scrollBottom"]){
        g78ChainDead=NO; g80RetryV=0; BH80Log(@"scrollBottom re-kick chain (was done/paused)"); }
    // EXP75: log 22822659 loadMoreVisitor fired at visitor=0 during first load
    // poisoning page cursor -> stuck empty/refreshing, chain stalled at 6.
    NSInteger cur=BH74Count(vc,[selName isEqualToString:@"loadMoreVisit"]?@"visitArray":@"visitorArray");
    if(cur<=0){ BH73Log([NSString stringWithFormat:@"v75 %@ skipped why=%@ count=%ld first-load",selName,why,(long)cur]); return; }
    SEL sel=NSSelectorFromString(selName); if(![vc respondsToSelector:sel]){ BH73Log([NSString stringWithFormat:@"v74 %@ absent",selName]); return; }
    // EXP117: per-list throttle (was one shared 0.45s gate: visitor+visit chains
    // serialised against each other, 6/page -> entering visitor page crawled).
    static NSTimeInterval lastV=0,lastT=0; NSTimeInterval now=[NSDate timeIntervalSinceReferenceDate];
    NSTimeInterval *lastP=isV?&lastV:&lastT;
    if(now-*lastP<0.12) return; *lastP=now; *inF=now;
    BH73Log([NSString stringWithFormat:@"v74 %@ why=%@ visitor=%ld visit=%ld",selName,why,(long)BH74Count(vc,@"visitorArray"),(long)BH74Count(vc,@"visitArray")]);
    @try{ ((void(*)(id,SEL))[vc methodForSelector:sel])(vc,sel); }@catch(__unused NSException *e){}
}
static void cf73_needVip(id self,SEL _cmd){
    if(BH73VisitorOn()){ BH73Log(@"v74 p_needToBuyVip intercepted -> loadMoreVisitor"); BH74LoadMore(self,@"loadMoreVisitor",@"needVip"); return; }
    if(g73_needVip)g73_needVip(self,_cmd); }
static NSInteger g75_lastV=-1,g75_lastT=-1; static int g75_stallV=0,g75_stallT=0,g75_roundsV=0,g75_roundsT=0;
static void BH74ResetChain(void){ g75_lastV=-1; g75_lastT=-1; g75_stallV=0; g75_stallT=0; g75_roundsV=0; g75_roundsT=0; g78ChainDead=NO; g80InFlightV=0; g80InFlightT=0; g80RetryV=0; g80RetryT=0; g80MaxIncV=0; g80MaxIncT=0; }

// EXP78 visitor list integrity. Evidence log f90d1442: chain grew visitorArray
// 6->60 (10 pages x6), one extra loadMoreVisitor then count dropped 60->9
// (host replaced array, cursor wrapped/poisoned), regrew only to 20, after
// manual refresh stuck at 6 with loadMore never appending again. Fix: snapshot
// the largest visitorArray seen, merge-restore by uid whenever host shrinks it,
// stop the chain for this appearance after a shrink, stop on partial last page,
// and never fire loadMore from scroll once chain is dead (re-poison guard).
static NSMutableArray *g78SnapV=nil;
static long long BH78Uid(id item){ @try{ return [[item valueForKey:@"uid"] longLongValue]; }@catch(__unused NSException *e){ return 0; } }
// EXP121: snapshot was memory-only, cold entry always empty->loading.
// Persist snapshot to Documents (archiver, try/catch) and restore once
// per launch before willAppear merge, so entry shows list immediately.
static NSString *BH121SnapPath(void){
    NSString *dir=[NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,NSUserDomainMask,YES) firstObject];
    return [dir stringByAppendingPathComponent:@"BHVisitorSnap124.plist"];
}
// EXP124 root cause (log a06ac5eb): UserVisitorData has no encodeWithCoder:,
// NSKeyedArchiver failed every persist (Code=4866), restore always empty,
// entry flashed loading/empty ~1s. Serialize manually: dump plist-safe ivars
// via runtime, rebuild objects with KVC on restore.
static id BH124PlistSafe(id v,int depth){
    if(!v||depth>4) return nil;
    if([v isKindOfClass:[NSString class]]||[v isKindOfClass:[NSNumber class]]||
       [v isKindOfClass:[NSDate class]]||[v isKindOfClass:[NSData class]]) return v;
    if([v isKindOfClass:[NSArray class]]){ NSMutableArray *o=[NSMutableArray array];
        for(id e in (NSArray*)v){ id x=BH124PlistSafe(e,depth+1); if(x) [o addObject:x]; } return o; }
    if([v isKindOfClass:[NSDictionary class]]){ NSMutableDictionary *o=[NSMutableDictionary dictionary];
        for(id k in (NSDictionary*)v){ if(![k isKindOfClass:[NSString class]]) continue;
            id x=BH124PlistSafe([(NSDictionary*)v objectForKey:k],depth+1); if(x) o[k]=x; } return o; }
    return nil;
}
static NSDictionary *BH124EncodeItem(id item){
    NSMutableDictionary *iv=[NSMutableDictionary dictionary];
    for(Class c=[item class]; c && c!=[NSObject class]; c=class_getSuperclass(c)){
        unsigned int n=0; Ivar *list=class_copyIvarList(c,&n);
        for(unsigned int i=0;i<n;i++){
            const char *nm=ivar_getName(list[i]); const char *tp=ivar_getTypeEncoding(list[i]);
            if(!nm||!tp) continue; NSString *name=@(nm);
            if(iv[name]) continue;
            @try{
                if(tp[0]=='@'){ id v=object_getIvar(item,list[i]); id x=BH124PlistSafe(v,0); if(x) iv[name]=x; }
                else if(strchr("cislqCISLQfdB",tp[0])){
                    id v=[item valueForKey:name];
                    if([v isKindOfClass:[NSNumber class]]) iv[name]=v;
                }
            }@catch(__unused NSException *e){}
        }
        if(list) free(list);
    }
    return @{@"cls":NSStringFromClass([item class]),@"iv":iv};
}
static id BH124DecodeItem(NSDictionary *d){
    Class c=NSClassFromString(d[@"cls"]); if(!c) return nil;
    id obj=nil; @try{ obj=[[c alloc] init]; }@catch(__unused NSException *e){ return nil; }
    NSDictionary *iv=d[@"iv"];
    for(NSString *name in iv){ @try{ [obj setValue:iv[name] forKey:name]; }@catch(__unused NSException *e){} }
    return obj;
}
static void BH121PersistSnap(void){
    if(!g78SnapV || [g78SnapV count]<6) return;
    @try{
        NSMutableArray *rows=[NSMutableArray array];
        for(id it in g78SnapV){ NSDictionary *d=BH124EncodeItem(it); if(d) [rows addObject:d]; }
        NSError *err=nil;
        NSData *data=[NSPropertyListSerialization dataWithPropertyList:rows format:NSPropertyListBinaryFormat_v1_0 options:0 error:&err];
        if(data.length && [data writeToFile:BH121SnapPath() atomically:YES])
            BHLog(@"[BHChatFix] v124 snap persisted n=%lu bytes=%lu tag=076ALBUMCITY124",(unsigned long)[rows count],(unsigned long)data.length);
        else BHLog(@"[BHChatFix] v124 snap persist failed err=%@ tag=076ALBUMCITY124",err);
    }@catch(NSException *e){ BHLog(@"[BHChatFix] v124 snap persist exception %@ tag=076ALBUMCITY124",e.name); }
}
static void BH121RestoreSnap(void){
    if(g78SnapV && [g78SnapV count]>0) return;
    @try{
        NSData *data=[NSData dataWithContentsOfFile:BH121SnapPath()];
        if(!data.length) { BHLog(@"[BHChatFix] v124 snap restore empty tag=076ALBUMCITY124"); return; }
        id rows=[NSPropertyListSerialization propertyListWithData:data options:0 format:NULL error:NULL];
        if([rows isKindOfClass:[NSArray class]] && [rows count]>0){
            NSMutableArray *objs=[NSMutableArray array];
            for(id d in (NSArray*)rows){ if([d isKindOfClass:[NSDictionary class]]){ id o=BH124DecodeItem(d); if(o) [objs addObject:o]; } }
            if([objs count]>0){ g78SnapV=objs;
                BHLog(@"[BHChatFix] v124 snap restored n=%lu tag=076ALBUMCITY124",(unsigned long)[objs count]); }
        }
    }@catch(__unused NSException *e){ BHLog(@"[BHChatFix] v124 snap restore failed tag=076ALBUMCITY124"); }
}
// EXP124: empty-state views (_visitorNoDataView BDDefaultMapView etc, v78 ivar
// dump) flash on entry before first page lands. Hide at source points.
static void BH124HideEmpty(id vc){
    if(!vc||!BH73VisitorOn()) return;
    @try{ for(NSString *k in @[@"visitorNoDataView",@"visitorFailedView",@"myVisitNoDataView",@"myVisitFailedView"]){
        id v=nil; @try{ v=[vc valueForKey:k]; }@catch(__unused NSException *e){}
        if([v isKindOfClass:[UIView class]] && !((UIView*)v).hidden){
            ((UIView*)v).hidden=YES; ((UIView*)v).alpha=0;
            BHLog(@"[BHChatFix] v124 empty-state hidden %@ tag=076ALBUMCITY124",k); }
    } }@catch(__unused NSException *e){}
}
static void BH78Snapshot(id vc){
    @try{ id a=[vc valueForKey:@"visitorArray"]; if(![a isKindOfClass:[NSArray class]]) return;
        if(!g78SnapV || [a count]>[g78SnapV count]){ g78SnapV=[NSMutableArray arrayWithArray:a];
            BH73Log([NSString stringWithFormat:@"v78 snapshot visitorArray count=%lu",(unsigned long)[g78SnapV count]]);
            BH121PersistSnap(); }
    }@catch(__unused NSException *e){}
}
static NSInteger BH78MergeRestore(id vc,NSString *why){
    @try{ id a=[vc valueForKey:@"visitorArray"];
        if(!g78SnapV) return 0;
        if(![a isKindOfClass:[NSMutableArray class]]){
            NSMutableArray *na=[NSMutableArray arrayWithArray:g78SnapV];
            @try{ [vc setValue:na forKey:@"visitorArray"]; }@catch(__unused NSException *e){ return 0; }
            id t=nil; @try{ t=[vc valueForKey:@"visitorTable"]; }@catch(__unused NSException *e){}
            if([t isKindOfClass:[UITableView class]]) [(UITableView*)t reloadData];
            BHLog(@"[BHChatFix] v122 cache-first seeded n=%lu why=%@ tag=076ALBUMCITY124",(unsigned long)[na count],why);
            return (NSInteger)[na count];
        }
        NSMutableArray *arr=(NSMutableArray*)a;
        if([g78SnapV count]<=[arr count]) return 0;
        NSMutableSet *have=[NSMutableSet set];
        for(id it in arr){ long long u=BH78Uid(it); if(u) [have addObject:@(u)]; }
        NSInteger added=0;
        for(id it in g78SnapV){ long long u=BH78Uid(it); if(u && ![have containsObject:@(u)]){ [arr addObject:it]; [have addObject:@(u)]; added++; } }
        if(added>0){
            BH73Log([NSString stringWithFormat:@"v78 merge-restore why=%@ added=%ld now=%lu snap=%lu",why,(long)added,(unsigned long)[arr count],(unsigned long)[g78SnapV count]]);
            id t=nil; @try{ t=[vc valueForKey:@"visitorTable"]; }@catch(__unused NSException *e){}
            if([t isKindOfClass:[UITableView class]]) [(UITableView*)t reloadData];
        }
        return added;
    }@catch(__unused NSException *e){ return 0; }
}
static void BH74Chain(id vc,NSString *key,NSString *selName,NSInteger argCount){
    if(!BH73VisitorOn()) return;
    BOOL isV=[key isEqualToString:@"visitorArray"];
    NSInteger c=BH74Count(vc,key); if(c<0) return;
    if(isV) g80InFlightV=0; else g80InFlightT=0;
    NSInteger *last=isV?&g75_lastV:&g75_lastT; int *stall=isV?&g75_stallV:&g75_stallT; int *roundsP=isV?&g75_roundsV:&g75_roundsT;
    int *retry=isV?&g80RetryV:&g80RetryT;
    NSInteger inc=( *last>=0)?(c-*last):0;
    NSInteger *maxInc=isV?&g80MaxIncV:&g80MaxIncT;
    if(inc>*maxInc) *maxInc=inc;
    if(c>*last){ *stall=0; *retry=0; } else { (*stall)++; }
    *last=c; (*roundsP)++; int rounds=*roundsP;
    BH80Log([NSString stringWithFormat:@"chain %@ count=%ld inc=%ld arg=%ld stall=%d retry=%d round=%d page=%ld visitorPage=%ld visitPage=%ld idSet=%ld",key,(long)c,(long)inc,(long)argCount,*stall,*retry,rounds,(long)BH80Int(vc,@"page"),(long)BH80Int(vc,@"visitorPage"),(long)BH80Int(vc,@"visitPage"),(long)BH74Count(vc,isV?@"visitorsIDSet":@"visitIDSet")]);
    if(isV && g78ChainDead){ BH80Log(@"chain paused (done) scroll/refresh re-arms"); return; }
    if(argCount==0){ BH80Log([NSString stringWithFormat:@"chain done empty-page count=%ld",(long)c]); if(isV) g78ChainDead=YES; return; }
    if(inc>0 && argCount>0 && *maxInc>argCount && rounds>2){ BH80Log([NSString stringWithFormat:@"chain done partial-page arg=%ld maxInc=%ld count=%ld",(long)argCount,(long)*maxInc,(long)c]); if(isV) g78ChainDead=YES; return; }
    if(rounds>200){ if(isV) g78ChainDead=YES; return; }
    NSTimeInterval delay=0.22; // EXP118: 0.08 stormed main thread (scan+log per page), startup felt slower (in-flight guard still serialises per list)
    if(inc<=0 && rounds>1){
        (*retry)++;
        if(*retry>6){ BH80Log([NSString stringWithFormat:@"chain paused duplicate-page retries=%d count=%ld scroll/refresh re-arms",*retry,(long)c]); if(isV) g78ChainDead=YES; return; }
        delay=0.8;
        BH80Log([NSString stringWithFormat:@"chain duplicate-page retry=%d delay=%.1f count=%ld",*retry,delay,(long)c]);
    }
    __weak id weakVC=vc;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(delay*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ BH74LoadMore(weakVC,selName,@"chain"); });
}
static void BH77FixVisitor(id vc, NSString *src);
static void BH78ChartProbe(id vc);
static void BH78DumpIvars(id vc);
static void (*g74_procVisitors)(id,SEL,id)=NULL;
static void cf74_procVisitors(id self,SEL _cmd,id a){
    NSInteger before=BH74Count(self,@"visitorArray");
    if(g74_procVisitors)g74_procVisitors(self,_cmd,a);
    NSInteger after=BH74Count(self,@"visitorArray");
    NSInteger argCount=[a respondsToSelector:@selector(count)]?(NSInteger)[a count]:-1;
    BH80Log([NSString stringWithFormat:@"procVisitors argCls=%@ argCount=%ld before=%ld after=%ld page=%ld visitorPage=%ld idSet=%ld",a?NSStringFromClass([a class]):@"nil",(long)argCount,(long)before,(long)after,(long)BH80Int(self,@"page"),(long)BH80Int(self,@"visitorPage"),(long)BH74Count(self,@"visitorsIDSet")]);
    BOOL refreshReplace=(before==0&&after>0)||(before>0&&after>=0&&after<before&&after<=6);
    if(refreshReplace){
        BH80Log([NSString stringWithFormat:@"refresh first-page %ld->%ld re-arm chain snap=%lu tag=076ALBUMCITY124",(long)before,(long)after,(unsigned long)(g78SnapV?[g78SnapV count]:0)]);
        BH74ResetChain();
        // EXP119: entering visitor page flashed empty/loading because refresh
        // first page (0->6) reset snapshot. Keep cached list merged in so
        // page shows full cache immediately, chain refreshes behind it.
        if(g78SnapV && [g78SnapV count]>(NSUInteger)after){ BH78MergeRestore(self,@"refresh-cache"); }
        else { g78SnapV=nil; BH78Snapshot(self); }
    }else if(after>before) BH78Snapshot(self);
    else if(before>0 && after>=0 && after<before){ BH80Log([NSString stringWithFormat:@"visitorArray shrink %ld->%ld host replace, merge-restore + chain pause",(long)before,(long)after]);
        BH78MergeRestore(self,@"shrink"); g78ChainDead=YES; }
    BH77FixVisitor(self,@"procVisitors");
    BH74Chain(self,@"visitorArray",@"loadMoreVisitor",argCount); }
static void (*g74_procVisits)(id,SEL,id)=NULL;
static void cf74_procVisits(id self,SEL _cmd,id a){
    BHLog(@"[BHChatFix] v117 entry p_processWithNewVisits tag=076ALBUMCITY124");
    NSInteger before=BH74Count(self,@"visitArray");
    if(g74_procVisits)g74_procVisits(self,_cmd,a);
    NSInteger argCount=[a respondsToSelector:@selector(count)]?(NSInteger)[a count]:-1;
    BH80Log([NSString stringWithFormat:@"procVisits argCount=%ld before=%ld after=%ld visitPage=%ld", (long)argCount,(long)before,(long)BH74Count(self,@"visitArray"),(long)BH80Int(self,@"visitPage")]);
    BH74Chain(self,@"visitArray",@"loadMoreVisit",argCount); }
// EXP117: \u6211\u67e5\u770b\u8fc7\u7684\u4eba stale (yesterday's list): host keeps cached visitArray and
// tab-switch inside the VC triggers no reload. Evidence: objc_meta
// RecentlyVisitorViewController refreshVisit v16@0:8 exists. Force one
// refreshVisit per appearance when the visit table first becomes visible.
static BOOL g117VisitShown=NO; static NSTimeInterval g117LastRefresh=0;
static void BH117RefreshVisit(id vc,NSString *why){
    if(!vc||!BH73VisitorOn()) return;
    NSTimeInterval now=[NSDate timeIntervalSinceReferenceDate];
    if(now-g117LastRefresh<8.0) return; g117LastRefresh=now;
    SEL sel=NSSelectorFromString(@"refreshVisit");
    BHLog(@"[BHChatFix] v117 refreshVisit why=%@ visit=%ld responds=%d tag=076ALBUMCITY124",why,(long)BH74Count(vc,@"visitArray"),(int)[vc respondsToSelector:sel]);
    if([vc respondsToSelector:sel]){ @try{ ((void(*)(id,SEL))[vc methodForSelector:sel])(vc,sel); }@catch(__unused NSException *e){} }
}
static void (*g74_visScroll)(id,SEL,id)=NULL;
static void cf74_visScroll(id self,SEL _cmd,id sv){ if(g74_visScroll)g74_visScroll(self,_cmd,sv);
    @try{ if(!BH73VisitorOn()||![sv isKindOfClass:[UIScrollView class]]) return;
        UIScrollView *s=(UIScrollView*)sv;
        if(s.contentSize.height<=s.bounds.size.height+10) return; if(s.contentOffset.y+s.bounds.size.height < s.contentSize.height-240) return;
        id vt=nil,tt=nil; @try{ vt=[self valueForKey:@"visitorTable"]; }@catch(__unused NSException *e){}
        @try{ tt=[self valueForKey:@"visitTable"]; }@catch(__unused NSException *e){}
        if(vt&&sv==vt) BH74LoadMore(self,@"loadMoreVisitor",@"scrollBottom"); else if(tt&&sv==tt) BH74LoadMore(self,@"loadMoreVisit",@"scrollBottom");
        else BH74LoadMore(self,@"loadMoreVisitor",@"scrollBottom");
    }@catch(__unused NSException *e){} }
static void (*g74_visDidAppear)(id,SEL,BOOL)=NULL;
static void cf74_visDidAppear(id self,SEL _cmd,BOOL a){ if(g74_visDidAppear)g74_visDidAppear(self,_cmd,a);
    @try{ BH73ScanVisitor(((UIViewController*)self).view,@"viewDidAppear");
        BH77FixVisitor(self,@"viewDidAppear"); BH78DumpIvars(self);
        BH73Log(@"v75 viewDidAppear no kick wait first page");
        __weak id weakSelf=self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.8*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ BH77FixVisitor(weakSelf,@"appear+0.8s"); });
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(2.5*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ BH77FixVisitor(weakSelf,@"appear+2.5s"); BH78ChartProbe(weakSelf); });
    }@catch(__unused NSException *e){} }
static void (*g73_setBlur)(id,SEL,BOOL)=NULL;
static void cf73_setBlur(id self,SEL _cmd,BOOL b){ if(BH73VisitorOn()&&b){ BH73Log(@"visitor cell setShowBlur 1 -> 0"); b=NO; }
    if(g73_setBlur)g73_setBlur(self,_cmd,b); }
static BOOL (*g73_showBlur)(id,SEL)=NULL;
static BOOL cf73_showBlur(id self,SEL _cmd){ BOOL v=g73_showBlur?g73_showBlur(self,_cmd):NO;
    if(BH73VisitorOn()&&v){ BH73Log(@"visitor cell showBlur 1 -> 0"); return NO; } return v; }
static int BH73ScanVisitor(UIView *root, NSString *src){
    if(!root||!BH73VisitorOn()) return 0; int hid=0;
    @try{
        NSMutableArray *stack=[NSMutableArray arrayWithArray:root.subviews];
        while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
            if([v isKindOfClass:[UIImageView class]] && v.frame.size.width>=400 && v.frame.size.height>=250 && v.frame.size.height<=380){
                if(!v.hidden){ v.hidden=YES; v.userInteractionEnabled=NO; hid++;
                    BH73Log([NSString stringWithFormat:@"visitor mask hidden src=%@ %.0fx%.0f",src,v.frame.size.width,v.frame.size.height]); }
                continue; }
            NSString *t=BH72LabelText(v);
            if(t && ([t containsString:@"开通会员解锁"] || [t containsString:@"立即开通"] || ([t containsString:@"还有"]&&[t containsString:@"也来看过你"]))){
                UIView *box=v;
                for(UIView *a=v;a&&a!=root;a=a.superview)
                    if(a.frame.size.width>300 && a.frame.size.height>=40 && a.frame.size.height<=260) box=a;
                if(box!=v && !box.hidden){ box.hidden=YES; BH72Collapse(box); hid++;
                    BH73Log([NSString stringWithFormat:@"visitor vip footer hidden src=%@ cls=%@ %.0fx%.0f",src,NSStringFromClass([box class]),box.frame.size.width,box.frame.size.height]); }
                else if(!v.hidden){ v.hidden=YES; hid++; }
                continue; }
            [stack addObjectsFromArray:v.subviews]; }
    }@catch(__unused NSException *e){}
    return hid;
}
static void BH79RemoveTopBlock(id vc, NSString *src);
static void BH80RemoveVisitHeader(id vc, NSString *src);
static void (*g73_visWillAppear)(id,SEL,BOOL)=NULL;
static void cf73_visWillAppear(id self,SEL _cmd,BOOL a){ BH74ResetChain(); g117VisitShown=NO; BH73Log(@"v75 chain reset viewWillAppear");
    BH121RestoreSnap(); BH124HideEmpty(self);
    @try{ BH78MergeRestore(self,@"willAppear-cache"); }@catch(__unused NSException *e){} // EXP119/121 cache-first, no empty flash
    @try{ BH79RemoveTopBlock(self,@"viewWillAppear-pre"); BH80RemoveVisitHeader(self,@"viewWillAppear-pre"); }@catch(__unused NSException *e){}
    if(g73_visWillAppear)g73_visWillAppear(self,_cmd,a);
    // EXP122: host orig willAppear may reset array / show loading HUD even
    // with cache seeded pre-orig. Re-merge post-orig and hide spinners.
    @try{ BH78MergeRestore(self,@"willAppear-post"); BH124HideEmpty(self); }@catch(__unused NSException *e){}
    { __weak id w2=self; for(NSNumber *dly in @[@0.05,@0.3,@0.8])
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)([dly doubleValue]*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
            @try{ if(BH74Count(w2,@"visitorArray")<=0) return;
                NSMutableArray *stack=[NSMutableArray arrayWithArray:((UIViewController*)w2).view.subviews];
                int hid=0;
                while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
                    if([v isKindOfClass:[UIActivityIndicatorView class]] && !v.hidden){ [(UIActivityIndicatorView*)v stopAnimating]; v.hidden=YES; hid++; }
                    else [stack addObjectsFromArray:v.subviews]; }
                if(hid) BHLog(@"[BHChatFix] v122 loading spinner hidden n=%d tag=076ALBUMCITY124",hid);
            }@catch(__unused NSException *e){}
        }); }
    @try{ BH73ScanVisitor(((UIViewController*)self).view,@"viewWillAppear"); BH77FixVisitor(self,@"viewWillAppear"); }@catch(__unused NSException *e){}
    { __weak id w=self; dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(1.0*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ BH117RefreshVisit(w,@"willAppear+1s"); }); } } // EXP118: v117 visibility gate never fired (no refreshVisit log)
static void (*g73_visLayout)(id,SEL)=NULL;
static void cf73_visLayout(id self,SEL _cmd){ if(g73_visLayout)g73_visLayout(self,_cmd);
    @try{ static NSTimeInterval last=0; NSTimeInterval now=[NSDate timeIntervalSinceReferenceDate];
        if(now-last<0.4) return; last=now;
        BH124HideEmpty(self); BH73ScanVisitor(((UIViewController*)self).view,@"viewDidLayoutSubviews"); BH77FixVisitor(self,@"viewDidLayoutSubviews");
        if(!g117VisitShown){ id tt=nil; @try{ tt=[self valueForKey:@"visitTable"]; }@catch(__unused NSException *e){}
            if([tt isKindOfClass:[UIView class]]){ UIView *tv=(UIView*)tt;
                CGRect r=[tv convertRect:tv.bounds toView:nil];
                if(tv.window && !tv.hidden && tv.alpha>0.05 && r.size.width>100 && r.origin.x>-50 && r.origin.x<200){
                    g117VisitShown=YES; BH117RefreshVisit(self,@"visitTable-visible"); } } }
    }@catch(__unused NSException *e){} }


// EXP76 visitor top VIP cards (经常看你16人/互相看过56人, VIP badge may stay) +
// bottom mask source cut. Evidence: screenshot top cards are second-level entries;
// orig BDPrivilegeService +canGotoSecondLevelViewWithPid: (B24@0:8q16, imp 0x11c4a0)
// returns 1 when switch_local_vip on; +needToBuyPrivilege:sender: (v32@0:8q16@24)
// is the buy-UI entry; orig BDVisitBottomView initWithFrame: (imp 0x13aed4) returns
// nil when enabled ("访客页底部引导条未创建"). Dump: BDVisitBottomView
// frame(0,642,440,314) hidden=0 still covering list bottom. WKCompositingView
// 410x112 is the chart, untouched.
static BOOL BH76On(void){ return BH73VisitorOn()||BHSwitchEnabled(BHKeyPrivilegeAll)||BHSwitchEnabled(BHKeyLocalSVIP); }
static int g76Log=0;
static void BH76Log(NSString *w){ if(g76Log++<60) BHLog(@"[BHChatFix] v76 %@",w); }
static void BHCFInstallOverrideClass(Class cls, NSString *selName, NSString *expect, IMP imp, IMP *origOut, NSString *label){
    if(!cls){ BHLog(@"[BHChatFix] v76 %@ installed=0 reason=class absent",label); return; }
    SEL sel=NSSelectorFromString(selName);
    Method m=class_getClassMethod(cls,sel);
    if(!m){ BHLog(@"[BHChatFix] v76 %@ installed=0 reason=method absent",label); return; }
    const char *enc=method_getTypeEncoding(m);
    NSString *norm=BHCFNorm(enc), *en=BHCFNorm([expect UTF8String]);
    if(!norm||![norm isEqualToString:en]){ BHLog(@"[BHChatFix] v76 %@ installed=0 expected=%@ actual=%s",label,expect,enc?enc:"(null)"); return; }
    IMP cur=method_getImplementation(m);
    if(cur==imp){ BHLog(@"[BHChatFix] v76 %@ installed=1 (already)",label); return; }
    if(origOut&&*origOut==NULL) *origOut=cur;
    Class meta=object_getClass((id)cls);
    if(BHCFDefinesSelf(meta,sel)) method_setImplementation(m,imp);
    else class_addMethod(meta,sel,imp,enc);
    BHLog(@"[BHChatFix] v76 %@ installed=1 enc=%s",label,enc);
}
static BOOL (*g76_canGoto)(id,SEL,long long)=NULL;
static BOOL cf76_canGoto(id self,SEL _cmd,long long pid){
    if(BH76On()){ BH76Log([NSString stringWithFormat:@"canGotoSecondLevel pid=%lld -> YES",pid]); return YES; }
    return g76_canGoto?g76_canGoto(self,_cmd,pid):NO;
}
static void (*g76_needBuy)(id,SEL,long long,id)=NULL;
static void cf76_needBuy(id self,SEL _cmd,long long pid,id sender){
    if(BH76On()){ BH76Log([NSString stringWithFormat:@"needToBuyPrivilege pid=%lld intercepted no buy UI",pid]); return; }
    if(g76_needBuy)g76_needBuy(self,_cmd,pid,sender);
}
static id (*g76_bottomInit)(id,SEL,CGRect)=NULL;
static id cf76_bottomInit(id self,SEL _cmd,CGRect frame){
    if(BH73VisitorOn()){ BH76Log([NSString stringWithFormat:@"BDVisitBottomView initWithFrame %.0fx%.0f -> nil source cut",frame.size.width,frame.size.height]); return nil; }
    return g76_bottomInit?g76_bottomInit(self,_cmd,frame):nil;
}
static void (*g76_bottomLayout)(id,SEL)=NULL;
static void cf76_bottomLayout(id self,SEL _cmd){ if(g76_bottomLayout)g76_bottomLayout(self,_cmd);
    @try{ if(BH73VisitorOn()&&!((UIView*)self).hidden){ ((UIView*)self).hidden=YES; ((UIView*)self).userInteractionEnabled=NO; BH76Log(@"BDVisitBottomView hidden layout backup"); } }@catch(__unused NSException *e){} }
static void (*g76_bottomMove)(id,SEL)=NULL;
static void cf76_bottomMove(id self,SEL _cmd){ if(g76_bottomMove)g76_bottomMove(self,_cmd);
    @try{ if(BH73VisitorOn()&&((UIView*)self).superview&&!((UIView*)self).hidden){ ((UIView*)self).hidden=YES; ((UIView*)self).userInteractionEnabled=NO; BH76Log(@"BDVisitBottomView hidden didMove backup"); } }@catch(__unused NSException *e){} }


// EXP77 visitor waveform chart + bottom white block (Arue 2026-12-18: "底部还是有个
// 白块，顶上的访问量波形图没有去除"). Evidence: FLEX WKCompositingView 410x112
// inside RecentlyVisitorViewController (WKWebView chart between top cards and
// filter chips); BDVisitBottomView already nil (log 5ddb4bbd init->nil) yet a
// white block remains at list bottom -> table frame/inset still reserves the
// bottom area. Fix at layout events only (no periodic sweep): hide+collapse the
// WKWebView chart container and shrink tableHeaderView by its height so chips/
// list move up with no gap; stretch visitor/visit tables to superview bottom,
// zero bottom insets, hide any plain white filler view at the bottom.
static int g77Log=0;
static void BH77Log(NSString *w){ if(g77Log++<160) BHLog(@"[BHChatFix] v77 %@",w); }
static char kBH77Done;
static BOOL BH77Marked(UIView *v){ return objc_getAssociatedObject(v,&kBH77Done)!=nil; }
static void BH77Mark(UIView *v){ objc_setAssociatedObject(v,&kBH77Done,@1,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
static void BH77StretchTable(id vc, NSString *key){
    @try{
        id t=nil; @try{ t=[vc valueForKey:key]; }@catch(__unused NSException *e){}
        if(![t isKindOfClass:[UITableView class]]) return;
        UITableView *tv=(UITableView*)t;
        UIEdgeInsets ci=tv.contentInset, si=tv.scrollIndicatorInsets;
        if(ci.bottom>0||si.bottom>0){ ci.bottom=0; si.bottom=0; tv.contentInset=ci; tv.scrollIndicatorInsets=si;
            BH77Log([NSString stringWithFormat:@"%@ bottom inset -> 0",key]); }
        UIView *sup=tv.superview; if(!sup) return;
        CGFloat want=sup.bounds.size.height-tv.frame.origin.y;
        if(want>tv.frame.size.height+1 && tv.frame.size.height>200){
            CGRect f=tv.frame; CGFloat old=f.size.height; f.size.height=want; tv.frame=f;
            for(NSLayoutConstraint *c in sup.constraints){
                if(c.firstItem==tv && c.firstAttribute==NSLayoutAttributeBottom && c.secondItem==sup) c.constant=0;
                if(c.firstItem==tv && c.firstAttribute==NSLayoutAttributeHeight && !c.secondItem) c.constant=want;
            }
            BH77Log([NSString stringWithFormat:@"%@ frame height %.0f -> %.0f fill bottom",key,old,want]);
        }
    }@catch(__unused NSException *e){}
}

// EXP78 waveform detection. Evidence: EXP77 scan ran (bottom-filler logs) but
// never logged chart removed/hidden, while FLEX shows WKCompositingView
// 410x112 alive under RecentlyVisitorViewController -> class-name substring
// "WKWebView" + size gate missed the real chart view (Swift/wrapped webview
// class name, or size outside gate at layout time). Detect by superclass
// chain OR by WKCompositingView in subtree, wider size gate, re-scan from
// appear/process/delayed points, shift siblings up so space truly collapses.
static BOOL BH78IsWebView(UIView *v){
    Class wk=NSClassFromString(@"WKWebView");
    if(wk && [v isKindOfClass:wk]) return YES;
    for(Class c=[v class]; c; c=class_getSuperclass(c))
        if([NSStringFromClass(c) containsString:@"WKWebView"]) return YES;
    return NO;
}
static BOOL BH78HasCompositing(UIView *v){
    NSMutableArray *st=[NSMutableArray arrayWithArray:v.subviews]; int n=0;
    while(st.count && n++<200){ UIView *x=st.lastObject; [st removeLastObject];
        if([NSStringFromClass([x class]) containsString:@"WKCompositingView"]) return YES;
        [st addObjectsFromArray:x.subviews]; }
    return NO;
}
static BOOL g78ChartDone=NO;
static void BH78ChartProbe(id vc){
    if(g78ChartDone||!vc) return;
    @try{ UIView *root=((UIViewController*)vc).view; if(!root) return;
        NSMutableArray *st=[NSMutableArray arrayWithArray:root.subviews]; int shown=0;
        while(st.count && shown<24){ UIView *v=st.lastObject; [st removeLastObject];
            if(v.frame.size.width>=280 && v.frame.size.height>=40 && v.frame.size.height<=240 && !v.hidden){
                BH77Log([NSString stringWithFormat:@"v78 chart-candidate cls=%@ %.0fx%.0f@%.0f,%.0f web=%d comp=%d",NSStringFromClass([v class]),v.frame.size.width,v.frame.size.height,v.frame.origin.x,v.frame.origin.y,BH78IsWebView(v),BH78HasCompositing(v)]);
                shown++; }
            [st addObjectsFromArray:v.subviews]; }
        if(!shown) BH77Log(@"v78 chart-candidate none");
    }@catch(__unused NSException *e){}
}
static BOOL g78IvarDumped=NO;
static void BH78DumpIvars(id vc){
    if(g78IvarDumped||!vc) return; g78IvarDumped=YES;
    @try{ unsigned int n=0; Ivar *list=class_copyIvarList([vc class],&n);
        NSMutableString *out=[NSMutableString stringWithFormat:@"v78 ivars n=%u ",n];
        for(unsigned int i=0;i<n;i++){ const char *nm=ivar_getName(list[i]); const char *tp=ivar_getTypeEncoding(list[i]);
            [out appendFormat:@"%s:%s ",nm?nm:"?",tp?tp:"?"]; }
        if(list) free(list);
        BH73Log(out);
    }@catch(__unused NSException *e){}
}

// EXP79 visitor top block whole removal, no flash (Arue 2026-12-18: "这一块都
// 去掉吧，波形图刚进入的时候还有，然后才收起来"). Evidence log 3d0508c6:
// enter 15:40:03, chart removed src=appear+0.8s at 15:40:04 header 286->206,
// chain BDVisitorTopView:440x286 inside UITableView -> whole block (3 cards +
// waveform + filter chips) is visitorTable.tableHeaderView, ivar _topHeaderView
// (v78 ivar dump). Delayed rescan was the flash cause. Fix at source: hook
// BDVisitorTopView init (hidden at creation), setHidden:/setFrame: (host can
// never unhide or reserve height), layout/didMove backup, plus synchronous
// collapse in viewWillAppear before orig (pre first frame) via _topHeaderView
// ivar + tableHeaderView. Not init->nil: host may addSubview:/constrain it
// (addSubview:nil crashes); hidden zero-height view is message-safe.
// Delayed scans in BH77FixVisitor stay as backup only.
static int g79Log=0;
static void BH79Log(NSString *w){ if(g79Log++<80) BHLog(@"[BHChatFix] v79 %@",w); }
static void BH79CollapseTop(UIView *top, UITableView *tv, NSString *src){
    if(!top) return;
    BOOL changed=!top.hidden||top.frame.size.height>0.5;
    CGFloat oldH=top.frame.size.height;
    top.hidden=YES; top.userInteractionEnabled=NO; BH72Collapse(top);
    if(top.frame.size.height>0){ CGRect f=top.frame; f.size.height=0; top.frame=f; }
    if(tv&&tv.tableHeaderView==top) tv.tableHeaderView=top; // relayout at 0 height
    if(changed) BH79Log([NSString stringWithFormat:@"top block removed src=%@ %.0f->0 header=%d",src,oldH,(tv&&tv.tableHeaderView==top)?1:0]);
}
static void BH79RemoveTopBlock(id vc, NSString *src){
    if(!vc||!BH73VisitorOn()) return;
    @try{
        Class topCls=NSClassFromString(@"BDVisitorTopView"); if(!topCls) return;
        id top=nil,t=nil;
        @try{ top=[vc valueForKey:@"topHeaderView"]; }@catch(__unused NSException *e){}
        @try{ t=[vc valueForKey:@"visitorTable"]; }@catch(__unused NSException *e){}
        UITableView *tv=[t isKindOfClass:[UITableView class]]?(UITableView*)t:nil;
        if([top isKindOfClass:[UIView class]]) BH79CollapseTop((UIView*)top,tv,src);
        if(tv&&[tv.tableHeaderView isKindOfClass:topCls]) BH79CollapseTop(tv.tableHeaderView,tv,src);
        UIView *root=nil;
        @try{ root=[vc valueForKey:@"viewIfLoaded"]; }@catch(__unused NSException *e){}
        if(root){
            NSMutableArray *stack=[NSMutableArray arrayWithArray:root.subviews];
            while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
                if([v isKindOfClass:topCls]){ BH79CollapseTop(v,(tv&&tv.tableHeaderView==v)?tv:nil,src); continue; }
                [stack addObjectsFromArray:v.subviews]; }
        }
    }@catch(__unused NSException *e){}
}
static id (*g79_topInit)(id,SEL,CGRect)=NULL;
static id cf79_topInit(id self,SEL _cmd,CGRect frame){
    BH79Log([NSString stringWithFormat:@"entry BDVisitorTopView initWithFrame %.0fx%.0f on=%d",frame.size.width,frame.size.height,BH73VisitorOn()?1:0]);
    id r=g79_topInit?g79_topInit(self,_cmd,frame):nil;
    @try{ if(BH73VisitorOn()&&r){ ((UIView*)r).hidden=YES; ((UIView*)r).userInteractionEnabled=NO; } }@catch(__unused NSException *e){}
    return r;
}
static void (*g79_topSetHidden)(id,SEL,BOOL)=NULL;
static void cf79_topSetHidden(id self,SEL _cmd,BOOL b){
    if(BH73VisitorOn()&&!b){ BH79Log(@"entry BDVisitorTopView setHidden:0 -> forced 1"); b=YES; }
    if(g79_topSetHidden)g79_topSetHidden(self,_cmd,b);
}
static void (*g79_topSetFrame)(id,SEL,CGRect)=NULL;
static void cf79_topSetFrame(id self,SEL _cmd,CGRect f){
    if(BH73VisitorOn()&&f.size.height>0){ BH79Log([NSString stringWithFormat:@"entry BDVisitorTopView setFrame h=%.0f -> 0",f.size.height]); f.size.height=0; }
    if(g79_topSetFrame)g79_topSetFrame(self,_cmd,f);
}
static void (*g79_topLayout)(id,SEL)=NULL;
static void cf79_topLayout(id self,SEL _cmd){ if(g79_topLayout)g79_topLayout(self,_cmd);
    @try{ if(BH73VisitorOn()) BH79CollapseTop((UIView*)self,nil,@"topLayout"); }@catch(__unused NSException *e){} }
static void (*g79_topMove)(id,SEL)=NULL;
static void cf79_topMove(id self,SEL _cmd){ if(g79_topMove)g79_topMove(self,_cmd);
    @try{ if(BH73VisitorOn()&&((UIView*)self).superview){
        UIView *sup=((UIView*)self).superview;
        UITableView *tv=([sup isKindOfClass:[UITableView class]]&&((UITableView*)sup).tableHeaderView==(UIView*)self)?(UITableView*)sup:nil;
        BH79CollapseTop((UIView*)self,tv,@"topDidMove"); } }@catch(__unused NSException *e){} }

// EXP80 visit-page promo card whole removal (Arue 2026-12-18: "把查看页的
// 推广卡片去掉"). Screenshot: BDVisitHeaderView 440x128.5 = 会员专属/无痕访问
// BLUED X promo + filter chips, visitTable header, ivar _visitHeaderView
// (v78 ivar dump). Same source method as EXP79 BDVisitorTopView: hidden at
// creation, setHidden:/setFrame: forced, layout/didMove backup, synchronous
// collapse via ivar + tableHeaderView in BH77FixVisitor (willAppear/layout/
// proc/appear points). Gate BH73VisitorOn (BHSwitch_no_visitor_ad, same VC).
static void BH80CollapseHeader(UIView *hdr, UITableView *tv, NSString *src){
    if(!hdr) return;
    BOOL changed=!hdr.hidden||hdr.frame.size.height>0.5;
    CGFloat oldH=hdr.frame.size.height;
    hdr.hidden=YES; hdr.userInteractionEnabled=NO; BH72Collapse(hdr);
    if(hdr.frame.size.height>0){ CGRect f=hdr.frame; f.size.height=0; hdr.frame=f; }
    if(tv&&tv.tableHeaderView==hdr) tv.tableHeaderView=hdr;
    if(changed) BH80Log([NSString stringWithFormat:@"entry BDVisitHeaderView removed src=%@ %.0f->0 header=%d",src,oldH,(tv&&tv.tableHeaderView==hdr)?1:0]);
}
static void BH80RemoveVisitHeader(id vc, NSString *src){
    if(!vc||!BH73VisitorOn()) return;
    @try{
        Class hdrCls=NSClassFromString(@"BDVisitHeaderView"); if(!hdrCls) return;
        id hdr=nil,t=nil;
        @try{ hdr=[vc valueForKey:@"visitHeaderView"]; }@catch(__unused NSException *e){}
        @try{ t=[vc valueForKey:@"visitTable"]; }@catch(__unused NSException *e){}
        UITableView *tv=[t isKindOfClass:[UITableView class]]?(UITableView*)t:nil;
        if([hdr isKindOfClass:[UIView class]]) BH80CollapseHeader((UIView*)hdr,tv,src);
        if(tv&&[tv.tableHeaderView isKindOfClass:hdrCls]) BH80CollapseHeader(tv.tableHeaderView,tv,src);
        UIView *root=nil;
        @try{ root=[vc valueForKey:@"viewIfLoaded"]; }@catch(__unused NSException *e){}
        if(root){
            NSMutableArray *stack=[NSMutableArray arrayWithArray:root.subviews];
            while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
                if([v isKindOfClass:hdrCls]){ BH80CollapseHeader(v,(tv&&tv.tableHeaderView==v)?tv:nil,src); continue; }
                [stack addObjectsFromArray:v.subviews]; }
        }
    }@catch(__unused NSException *e){}
}
static id (*g80_hdrInit)(id,SEL,CGRect)=NULL;
static id cf80_hdrInit(id self,SEL _cmd,CGRect frame){
    BH80Log([NSString stringWithFormat:@"entry BDVisitHeaderView initWithFrame %.0fx%.0f on=%d",frame.size.width,frame.size.height,BH73VisitorOn()?1:0]);
    id r=g80_hdrInit?g80_hdrInit(self,_cmd,frame):nil;
    @try{ if(BH73VisitorOn()&&r){ ((UIView*)r).hidden=YES; ((UIView*)r).userInteractionEnabled=NO; } }@catch(__unused NSException *e){}
    return r;
}
static void (*g80_hdrSetHidden)(id,SEL,BOOL)=NULL;
static void cf80_hdrSetHidden(id self,SEL _cmd,BOOL b){
    if(BH73VisitorOn()&&!b){ BH80Log(@"entry BDVisitHeaderView setHidden:0 -> forced 1"); b=YES; }
    if(g80_hdrSetHidden)g80_hdrSetHidden(self,_cmd,b);
}
static void (*g80_hdrSetFrame)(id,SEL,CGRect)=NULL;
static void cf80_hdrSetFrame(id self,SEL _cmd,CGRect f){
    if(BH73VisitorOn()&&f.size.height>0){ BH80Log([NSString stringWithFormat:@"entry BDVisitHeaderView setFrame h=%.0f -> 0",f.size.height]); f.size.height=0; }
    if(g80_hdrSetFrame)g80_hdrSetFrame(self,_cmd,f);
}
static void (*g80_hdrLayout)(id,SEL)=NULL;
static void cf80_hdrLayout(id self,SEL _cmd){ if(g80_hdrLayout)g80_hdrLayout(self,_cmd);
    @try{ if(BH73VisitorOn()) BH80CollapseHeader((UIView*)self,nil,@"hdrLayout"); }@catch(__unused NSException *e){} }
static void (*g80_hdrMove)(id,SEL)=NULL;
static void cf80_hdrMove(id self,SEL _cmd){ if(g80_hdrMove)g80_hdrMove(self,_cmd);
    @try{ if(BH73VisitorOn()&&((UIView*)self).superview){
        UIView *sup=((UIView*)self).superview;
        UITableView *tv=([sup isKindOfClass:[UITableView class]]&&((UITableView*)sup).tableHeaderView==(UIView*)self)?(UITableView*)sup:nil;
        BH80CollapseHeader((UIView*)self,tv,@"hdrDidMove"); } }@catch(__unused NSException *e){} }

static void BH77FixVisitor(id vc, NSString *src){
    { static NSTimeInterval lastFix=0; NSTimeInterval nowF=[NSDate timeIntervalSinceReferenceDate];
      if(![src isEqualToString:@"viewWillAppear"] && nowF-lastFix<0.6) return; lastFix=nowF; } // EXP118 scan throttle
    if(!vc||!BH73VisitorOn()) return;
    BH79RemoveTopBlock(vc,src);
    BH80RemoveVisitHeader(vc,src);
    @try{
        UIView *root=((UIViewController*)vc).view; if(!root) return;
        BH77StretchTable(vc,@"visitorTable");
        BH77StretchTable(vc,@"visitTable");
        NSMutableArray *stack=[NSMutableArray arrayWithArray:root.subviews];
        while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
            if((BH78IsWebView(v)||BH78HasCompositing(v)) && v.frame.size.width>=280 && v.frame.size.height>=50 && v.frame.size.height<=220){
                if(!BH77Marked(v)){
                    BH77Mark(v);
                    UITableView *tv=nil; UIView *header=nil; UIView *container=v;
                    for(UIView *a=v.superview;a&&a!=root;a=a.superview){
                        if([a isKindOfClass:[UITableView class]]){ tv=(UITableView*)a; header=tv.tableHeaderView; break; }
                        if(a.frame.size.width>=300 && a.frame.size.height<=v.frame.size.height+48) container=a;
                    }
                    CGFloat delta=container.frame.size.height;
                    NSMutableString *chain=[NSMutableString string];
                    for(UIView *a=v;a&&a!=root;a=a.superview)
                        [chain appendFormat:@"%@:%.0fx%.0f@%.0f,%.0f ",NSStringFromClass([a class]),a.frame.size.width,a.frame.size.height,a.frame.origin.x,a.frame.origin.y];
                    container.hidden=YES; container.userInteractionEnabled=NO; BH72Collapse(container);
                    v.hidden=YES; BH72Collapse(v);
                    g78ChartDone=YES;
                    // EXP78: shift siblings below container up by delta inside
                    // same superview (chips/list header content), unless the
                    // superview is the table itself (header shrink handles it).
                    UIView *csup=container.superview;
                    if(csup && ![csup isKindOfClass:[UITableView class]]){
                        CGFloat cBottom=CGRectGetMaxY(container.frame); int shifted=0;
                        for(UIView *sib in csup.subviews){
                            if(sib==container) continue;
                            if(sib.frame.origin.y>=cBottom-1 && sib.frame.size.width>=200){
                                CGRect sf=sib.frame; sf.origin.y-=delta; sib.frame=sf; shifted++; }
                        }
                        if(shifted) BH77Log([NSString stringWithFormat:@"v78 chart siblings shifted=%d delta=%.0f sup=%@",shifted,delta,NSStringFromClass([csup class])]);
                    }
                    { CGRect cf=container.frame; cf.size.height=0; container.frame=cf; }
                    if(header && !BH77Marked(header) && header.frame.size.height>delta){
                        BH77Mark(header);
                        CGRect hf=header.frame; CGFloat oldH=hf.size.height; hf.size.height=oldH-delta; header.frame=hf;
                        if(tv) tv.tableHeaderView=header;
                        BH77Log([NSString stringWithFormat:@"chart removed src=%@ delta=%.0f header %.0f->%.0f chain=%@",src,delta,oldH,hf.size.height,chain]);
                    }else{
                        BH77Log([NSString stringWithFormat:@"chart hidden src=%@ delta=%.0f header=%@ chain=%@",src,delta,header?NSStringFromClass([header class]):@"nil",chain]);
                    }
                    [root setNeedsLayout];
                }
                continue;
            }
            if([v class]==[UIView class] && v.subviews.count==0 && !v.hidden && v.frame.size.width>=400 && v.frame.size.height>=50 && v.frame.size.height<=330){
                CGRect r=[v convertRect:v.bounds toView:root];
                if(r.origin.y>root.bounds.size.height-360 && CGRectGetMaxY(r)>=root.bounds.size.height-4){
                    v.hidden=YES; v.userInteractionEnabled=NO; BH72Collapse(v);
                    BH77Log([NSString stringWithFormat:@"bottom white filler hidden src=%@ %.0fx%.0f@%.0f,%.0f",src,r.size.width,r.size.height,r.origin.x,r.origin.y]);
                    continue;
                }
            }
            [stack addObjectsFromArray:v.subviews];
        }
    }@catch(__unused NSException *e){}
}


// EXP117 nearby online filter -> sort by distance near-to-far.
// Evidence: objc_meta BDNearbyMakeFriendsSubPageManager
// p_parseWithModel:offset:isCached:sortType: v44@0:8@16Q24B32@36 (sortType
// string, host request sort_by=online per original log); BDNearbyDataAdapter
// setListArray:/setGridArray: v24@0:8@16; UserBasic distance d16@0:8.
static NSString *g117SortType=nil; static int g117SortLog=0;
static NSArray *BH117Sorted(id arr,NSString *which);
static void (*g117_parse)(id,SEL,id,unsigned long long,BOOL,id)=NULL;
static void cf117_parse(id self,SEL _cmd,id model,unsigned long long off,BOOL cached,id sortType){
    BHLog(@"[BHNearbySort] v117 entry p_parseWithModel sortType=%@ tag=076ALBUMCITY124",sortType);
    if([sortType isKindOfClass:[NSString class]]) g117SortType=[sortType copy];
    if(g117_parse)g117_parse(self,_cmd,model,off,cached,sortType);
    // EXP118 root cause: setListArray:/setGridArray: entry never fired in
    // d14774b0 log (host writes ivars directly). Sort manager data sources
    // in place post-parse (fkj interface: listDataSources/gridDataSources
    // NSMutableArray) + sort inputWithArray arg below.
    if(g117SortType && [g117SortType containsString:@"online"]){
        for(NSString *k in @[@"listDataSources",@"gridDataSources"]){
            @try{ id arr=[self valueForKey:k];
                if([arr isKindOfClass:[NSMutableArray class]] && [arr count]>1){
                    NSArray *sorted=BH117Sorted(arr,k);
                    if(sorted!=arr){ [(NSMutableArray*)arr setArray:sorted]; }
                } else if(g117SortLog++<20) BHLog(@"[BHNearbySort] v118 %@ cls=%@ n=%lu",k,NSStringFromClass([arr class]),(unsigned long)([arr respondsToSelector:@selector(count)]?[arr count]:0));
            }@catch(NSException *e){ BHLog(@"[BHNearbySort] v118 %@ err=%@",k,e.reason); }
        }
    }
}
static double BH117Distance(id item){
    @try{ id v=[item valueForKey:@"distance"];
        if([v respondsToSelector:@selector(doubleValue)]){ double d=[v doubleValue]; if(d>0) return d; }
    }@catch(__unused NSException *e){}
    for(NSString *k in @[@"user",@"basic",@"userBasic",@"model",@"data"]){
        @try{ id sub=[item valueForKey:k]; if(sub&&sub!=item){ double d=BH117Distance(sub); if(d>0) return d; } }@catch(__unused NSException *e){}
    }
    return -1;
}
static NSArray *BH117Sorted(id arr,NSString *which){
    if(![arr isKindOfClass:[NSArray class]]||[arr count]<2) return arr;
    if(!g117SortType||![g117SortType containsString:@"online"]) return arr;
    NSInteger have=0; for(id it in arr) if(BH117Distance(it)>0) have++;
    if(have<(NSInteger)[arr count]*4/5){ if(g117SortLog++<20) BHLog(@"[BHNearbySort] v117 skip %@ haveDist=%ld/%lu sortType=%@",which,(long)have,(unsigned long)[arr count],g117SortType); return arr; }
    NSArray *sorted=[arr sortedArrayWithOptions:NSSortStable usingComparator:^NSComparisonResult(id a,id b){
        double da=BH117Distance(a),db=BH117Distance(b);
        if(da<0&&db<0) return NSOrderedSame; if(da<0) return NSOrderedDescending; if(db<0) return NSOrderedAscending;
        return da<db?NSOrderedAscending:(da>db?NSOrderedDescending:NSOrderedSame);
    }];
    if(g117SortLog++<20) BHLog(@"[BHNearbySort] v120 sorted %@ n=%lu have=%ld d0=%.3f d1=%.3f d2=%.3f last=%.3f tag=076ALBUMCITY124",which,(unsigned long)[sorted count],(long)have,BH117Distance(sorted[0]),[sorted count]>1?BH117Distance(sorted[1]):-1,[sorted count]>2?BH117Distance(sorted[2]):-1,BH117Distance(sorted.lastObject));
    return sorted;
}
static void (*g117_setList)(id,SEL,id)=NULL;
static void __attribute__((unused)) cf117_setList(id self,SEL _cmd,id arr){
    BHLog(@"[BHNearbySort] v117 entry setListArray n=%lu sortType=%@",(unsigned long)([arr respondsToSelector:@selector(count)]?[arr count]:0),g117SortType);
    if(g117_setList)g117_setList(self,_cmd,BH117Sorted(arr,@"list"));
}
static void (*g118_input)(id,SEL,id,long long,BOOL,long long,id)=NULL;
static void __attribute__((unused)) cf118_input(id self,SEL _cmd,id arr,long long off,BOOL more,long long limit,id headline){
    BHLog(@"[BHNearbySort] v118 entry inputWithArray n=%lu sortType=%@ tag=076ALBUMCITY124",(unsigned long)([arr respondsToSelector:@selector(count)]?[arr count]:0),g117SortType);
    if(g118_input)g118_input(self,_cmd,BH117Sorted(arr,@"input"),off,more,limit,headline);
}
static void (*g117_setGrid)(id,SEL,id)=NULL;
static void __attribute__((unused)) cf117_setGrid(id self,SEL _cmd,id arr){
    BHLog(@"[BHNearbySort] v117 entry setGridArray n=%lu sortType=%@",(unsigned long)([arr respondsToSelector:@selector(count)]?[arr count]:0),g117SortType);
    if(g117_setGrid)g117_setGrid(self,_cmd,BH117Sorted(arr,@"grid"));
}

// EXP119 display-layer sort: adapter listArray/gridArray getters are what
// the table/collection reads; return distance-sorted copy when online.
static __weak id g119Src=nil; static NSArray *g119Sorted=nil; static NSUInteger g119Count=0;
static __weak id g119First=nil; static __weak id g119Last=nil; static __weak id g119Mid=nil;
// EXP120 global sort: original (android NearbyPeopleHook) locks
// server sort_by (distance/online) so only first pages stay ordered;
// here every pagination append changes count/first/mid/last, cache
// misses and the whole array re-sorts, so deep pages stay ordered.
// EXP120 hotfix: EXP119 returned an immutable sorted copy from the
// listArray getter; host calls removeAllObjects on it (crash
// 1dcb9872) and appends pages through the getter, so a copy also
// loses host mutations. Sort the underlying mutable array in place
// and return the array itself; immutable input gets a fresh
// NSMutableArray copy per call (cache only holds the sorted order).
static id BH119SortedCopy(id arr,NSString *which){
    if(![arr isKindOfClass:[NSArray class]]||[arr count]<2) return arr;
    BOOL cacheHit=(g119Src==arr && g119Count==[arr count] && g119First==[arr firstObject] && g119Last==[arr lastObject] && g119Mid==arr[[arr count]/2]);
    if([arr isKindOfClass:[NSMutableArray class]]){
        if(cacheHit) return arr;
        NSArray *sorted=BH117Sorted(arr,which);
        if(sorted!=arr) [(NSMutableArray*)arr setArray:sorted];
        g119Src=arr; g119Count=[arr count]; g119First=[arr firstObject]; g119Last=[arr lastObject]; g119Mid=arr[[arr count]/2]; g119Sorted=nil;
        return arr;
    }
    if(cacheHit && g119Sorted) return [NSMutableArray arrayWithArray:g119Sorted];
    NSArray *sorted=BH117Sorted(arr,which);
    if(sorted!=arr){ g119Src=arr; g119Count=[arr count]; g119First=[arr firstObject]; g119Last=[arr lastObject]; g119Mid=arr[[arr count]/2]; g119Sorted=sorted;
        return [NSMutableArray arrayWithArray:sorted]; }
    return arr;
}
static id (*g119_listArray)(id,SEL)=NULL;
static id cf119_listArray(id self,SEL _cmd){ id arr=g119_listArray?g119_listArray(self,_cmd):nil;
    if(g117SortLog<20) BHLog(@"[BHNearbySort] v119 entry listArray n=%lu sortType=%@ tag=076ALBUMCITY124",(unsigned long)([arr respondsToSelector:@selector(count)]?[arr count]:0),g117SortType);
    return BH119SortedCopy(arr,@"listArray"); }
static id (*g119_gridArray)(id,SEL)=NULL;
static id cf119_gridArray(id self,SEL _cmd){ id arr=g119_gridArray?g119_gridArray(self,_cmd):nil;
    return BH119SortedCopy(arr,@"gridArray"); }
static id (*g119_objects)(id,SEL,id)=NULL;
static id cf119_objects(id self,SEL _cmd,id a){ id arr=g119_objects?g119_objects(self,_cmd,a):nil;
    if(g117SortLog<20) BHLog(@"[BHNearbySort] v119 entry objectsForListAdapter n=%lu sortType=%@ tag=076ALBUMCITY124",(unsigned long)([arr respondsToSelector:@selector(count)]?[arr count]:0),g117SortType);
    return BH119SortedCopy(arr,@"objects"); }


// EXP124: host "设置动态+筛选" icons (BDNearbyTopFixAtTheMomentView_V2
// @341,108 84x29, FLEX) reappear on scroll-down: sweep hide is undone by host
// scroll logic. Source removal like BDVisitorTopView precedent: force hidden
// in setHidden:/layout/didMove + isAtTheMomentState_show_V2 gate returns NO.
// Gate BHKeyNoDatingBanner (same key sweep used for this class in BHRemove).
static BOOL BH124MomentOn(void){ return BHSwitchEnabled(BHKeyNoDatingBanner); }
static int g124Log=0;
static void BH124Log(NSString *w){ if(g124Log++<40) BHLog(@"[BHChatFix] v124 %@",w); }
static void (*g124_momentSetHidden)(id,SEL,BOOL)=NULL;
static void cf124_momentSetHidden(id self,SEL _cmd,BOOL b){
    if(BH124MomentOn()&&!b){ BH124Log(@"entry AtTheMoment_V2 setHidden:0 -> forced 1"); b=YES; }
    if(g124_momentSetHidden)g124_momentSetHidden(self,_cmd,b);
}
static void (*g124_momentLayout)(id,SEL)=NULL;
static void cf124_momentLayout(id self,SEL _cmd){ if(g124_momentLayout)g124_momentLayout(self,_cmd);
    @try{ if(BH124MomentOn()&&!((UIView*)self).hidden){ ((UIView*)self).hidden=YES; ((UIView*)self).alpha=0; ((UIView*)self).userInteractionEnabled=NO; BH124Log(@"AtTheMoment_V2 hidden layout"); } }@catch(__unused NSException *e){} }
static void (*g124_momentMove)(id,SEL)=NULL;
static void cf124_momentMove(id self,SEL _cmd){ if(g124_momentMove)g124_momentMove(self,_cmd);
    @try{ if(BH124MomentOn()&&((UIView*)self).superview&&!((UIView*)self).hidden){ ((UIView*)self).hidden=YES; ((UIView*)self).alpha=0; ((UIView*)self).userInteractionEnabled=NO; BH124Log(@"AtTheMoment_V2 hidden didMove"); } }@catch(__unused NSException *e){} }
static BOOL (*g124_momentShow)(id,SEL)=NULL;
static BOOL cf124_momentShow(id self,SEL _cmd){ BOOL v=g124_momentShow?g124_momentShow(self,_cmd):NO;
    if(BH124MomentOn()&&v){ BH124Log(@"entry isAtTheMomentState_show_V2 1 -> 0"); return NO; } return v; }

void BHChatCardHeartInstall(void){
    static BOOL done=NO; if(done) return; done=YES;
    BHLog(@"[BHChatFix] v70 install begin cardsKey=%@ heartKey=%@",BHKeyNoSessionCallCard,BHKeyNoChatHeart);
    Class safe=NSClassFromString(@"BDChatSafeTipCell");
    BHCFInstallOverride(safe,@"layoutSubviews",@"v@:",(IMP)cf70_safeLayout,(IMP*)&g70_safeLayout,@"SafeTipCell.layout");
    BHCFInstallOverride(safe,@"systemLayoutSizeFittingSize:",@"{CGSize=dd}@:{CGSize=dd}",(IMP)cf70_fit1,(IMP*)&g70_fit1,@"SafeTipCell.fit1");
    BHCFInstallOverride(safe,@"systemLayoutSizeFittingSize:withHorizontalFittingPriority:verticalFittingPriority:",@"{CGSize=dd}@:{CGSize=dd}ff",(IMP)cf70_fit2,(IMP*)&g70_fit2,@"SafeTipCell.fit2");
    BHCFInstallOverride(NSClassFromString(@"BDMsgSafetyTipView"),@"getSafetyTipViewHeight",@"d@:",(IMP)cf70_tipH1,(IMP*)&g70_tipH1,@"MsgSafetyTip.height");
    BHCFInstallOverride(NSClassFromString(@"BDMessageSafetyTipView"),@"getSafetyTipViewHeight",@"d@:",(IMP)cf70_tipH2,(IMP*)&g70_tipH2,@"MessageSafetyTip.height");
    BHCFInstallOverride(NSClassFromString(@"BDChatInfoCardView"),@"layoutSubviews",@"v@:",(IMP)cf70_infoLayout,(IMP*)&g70_infoLayout,@"ChatInfoCard.layout");
    BHCFInstallOverride(NSClassFromString(@"BDMsgSafetyTipView"),@"layoutSubviews",@"v@:",(IMP)cf70_tipLayout,(IMP*)&g70_tipLayout,@"MsgSafetyTip.layout");
    Class pag=NSClassFromString(@"BDPagView");
    BHCFInstallOverride(pag,@"didMoveToSuperview",@"v@:",(IMP)cf70_pagMove,(IMP*)&g70_pagMove,@"PagView.didMove");
    BHCFInstallOverride(pag,@"layoutSubviews",@"v@:",(IMP)cf70_pagLayout,(IMP*)&g70_pagLayout,@"PagView.layout");
    Class kb=NSClassFromString(@"NewKeyBoard");
    BHCFInstallOverride(kb,@"setGiftButton:",@"v@:@",(IMP)cf70_setGift,(IMP*)&g70_setGift,@"NewKeyBoard.setGift");
    BHCFInstallOverride(kb,@"layoutSubviews",@"v@:",(IMP)cf70_kbLayout,(IMP*)&g70_kbLayout,@"NewKeyBoard.layout");
    BHCFInstallOverride(pag,@"willMoveToSuperview:",@"v@:@",(IMP)cf71_pagWillMove,(IMP*)&g71_pagWillMove,@"v71 PagView.willMove");
    BHCFInstallOverride(pag,@"setHidden:",@"v@:B",(IMP)cf71_pagSetHidden,(IMP*)&g71_pagSetHidden,@"v71 PagView.setHidden");
    Class mineHdr=NSClassFromString(@"BDMineHeaderView3");
    BHCFInstallOverride(mineHdr,@"updateInfoProgress",@"v@:",(IMP)cf71_updInfo,(IMP*)&g71_updInfo,@"v71 MineHeader.updateInfoProgress");
    BHCFInstallOverride(mineHdr,@"updateProfileGuideView",@"v@:",(IMP)cf71_updGuide,(IMP*)&g71_updGuide,@"v71 MineHeader.updateProfileGuideView");
    BHCFInstallOverride(mineHdr,@"layoutSubviews",@"v@:",(IMP)cf71_mineLayout,(IMP*)&g71_mineLayout,@"v71 MineHeader.layout");
    Class homeVC=NSClassFromString(@"BDHomeViewController");
    BHCFInstallOverride(homeVC,@"viewWillAppear:",@"v@:B",(IMP)cf72_homeWillAppear,(IMP*)&g72_homeWillAppear,@"v72 HomeVC.viewWillAppear");
    BHCFInstallOverride(homeVC,@"viewDidLayoutSubviews",@"v@:",(IMP)cf72_homeLayout,(IMP*)&g72_homeLayout,@"v72 HomeVC.viewDidLayoutSubviews");
    Class dyn=NSClassFromString(@"BDHomeDynamicController");
    BHCFInstallOverride(dyn,@"tableView:cellForRowAtIndexPath:",@"@@:@@",(IMP)cf72_dynCell,(IMP*)&g72_dynCell,@"v72 HomeDynamic.cellForRow");
    BHCFInstallOverride(dyn,@"tableView:heightForRowAtIndexPath:",@"d@:@@",(IMP)cf72_dynHeight,(IMP*)&g72_dynHeight,@"v72 HomeDynamic.heightForRow");
    BHCFInstallOverride(dyn,@"tableView:willDisplayCell:forRowAtIndexPath:",@"v@:@@@",(IMP)cf72_dynWillDisplay,(IMP*)&g72_dynWillDisplay,@"v72 HomeDynamic.willDisplayCell");
    Class visVC=NSClassFromString(@"RecentlyVisitorViewController");
    BHCFInstallOverride(visVC,@"p_needToBuyVip",@"v@:",(IMP)cf73_needVip,(IMP*)&g73_needVip,@"v74 Visitor.p_needToBuyVip");
    BHCFInstallOverride(visVC,@"p_processWithNewVisitors:",@"v@:@",(IMP)cf74_procVisitors,(IMP*)&g74_procVisitors,@"v74 Visitor.p_processWithNewVisitors");
    BHCFInstallOverride(visVC,@"p_processWithNewVisits:",@"v@:@",(IMP)cf74_procVisits,(IMP*)&g74_procVisits,@"v74 Visitor.p_processWithNewVisits");
    BHCFInstallOverride(visVC,@"scrollViewDidScroll:",@"v@:@",(IMP)cf74_visScroll,(IMP*)&g74_visScroll,@"v74 Visitor.scrollViewDidScroll");
    BHCFInstallOverride(visVC,@"viewDidAppear:",@"v@:B",(IMP)cf74_visDidAppear,(IMP*)&g74_visDidAppear,@"v74 Visitor.viewDidAppear");
    BHCFInstallOverride(visVC,@"viewWillAppear:",@"v@:B",(IMP)cf73_visWillAppear,(IMP*)&g73_visWillAppear,@"v73 Visitor.viewWillAppear");
    BHCFInstallOverride(visVC,@"viewDidLayoutSubviews",@"v@:",(IMP)cf73_visLayout,(IMP*)&g73_visLayout,@"v73 Visitor.viewDidLayoutSubviews");
    Class visCell=NSClassFromString(@"BDUserVisitorCell");
    BHCFInstallOverride(visCell,@"setShowBlur:",@"v@:B",(IMP)cf73_setBlur,(IMP*)&g73_setBlur,@"v73 VisitorCell.setShowBlur");
    BHCFInstallOverride(visCell,@"showBlur",@"B@:",(IMP)cf73_showBlur,(IMP*)&g73_showBlur,@"v73 VisitorCell.showBlur");
    Class privSvc=NSClassFromString(@"BDPrivilegeService");
    BHCFInstallOverrideClass(privSvc,@"canGotoSecondLevelViewWithPid:",@"B@:q",(IMP)cf76_canGoto,(IMP*)&g76_canGoto,@"v76 Privilege.canGotoSecondLevel");
    BHCFInstallOverrideClass(privSvc,@"needToBuyPrivilege:sender:",@"v@:q@",(IMP)cf76_needBuy,(IMP*)&g76_needBuy,@"v76 Privilege.needToBuy");
    Class visitBottom=NSClassFromString(@"BDVisitBottomView");
    BHCFInstallOverride(visitBottom,@"initWithFrame:",@"@@:{CGRect={CGPoint=dd}{CGSize=dd}}",(IMP)cf76_bottomInit,(IMP*)&g76_bottomInit,@"v76 VisitBottom.initWithFrame");
    BHCFInstallOverride(visitBottom,@"layoutSubviews",@"v@:",(IMP)cf76_bottomLayout,(IMP*)&g76_bottomLayout,@"v76 VisitBottom.layout");
    BHCFInstallOverride(visitBottom,@"didMoveToSuperview",@"v@:",(IMP)cf76_bottomMove,(IMP*)&g76_bottomMove,@"v76 VisitBottom.didMove");
    Class visitorTop=NSClassFromString(@"BDVisitorTopView");
    BHCFInstallOverride(visitorTop,@"initWithFrame:",@"@@:{CGRect={CGPoint=dd}{CGSize=dd}}",(IMP)cf79_topInit,(IMP*)&g79_topInit,@"v79 VisitorTop.initWithFrame");
    BHCFInstallOverride(visitorTop,@"setHidden:",@"v@:B",(IMP)cf79_topSetHidden,(IMP*)&g79_topSetHidden,@"v79 VisitorTop.setHidden");
    BHCFInstallOverride(visitorTop,@"setFrame:",@"v@:{CGRect={CGPoint=dd}{CGSize=dd}}",(IMP)cf79_topSetFrame,(IMP*)&g79_topSetFrame,@"v79 VisitorTop.setFrame");
    BHCFInstallOverride(visitorTop,@"layoutSubviews",@"v@:",(IMP)cf79_topLayout,(IMP*)&g79_topLayout,@"v79 VisitorTop.layout");
    BHCFInstallOverride(visitorTop,@"didMoveToSuperview",@"v@:",(IMP)cf79_topMove,(IMP*)&g79_topMove,@"v79 VisitorTop.didMove");
    Class visitHeader=NSClassFromString(@"BDVisitHeaderView");
    BHCFInstallOverride(visitHeader,@"initWithFrame:",@"@@:{CGRect={CGPoint=dd}{CGSize=dd}}",(IMP)cf80_hdrInit,(IMP*)&g80_hdrInit,@"v80 VisitHeader.initWithFrame");
    BHCFInstallOverride(visitHeader,@"setHidden:",@"v@:B",(IMP)cf80_hdrSetHidden,(IMP*)&g80_hdrSetHidden,@"v80 VisitHeader.setHidden");
    BHCFInstallOverride(visitHeader,@"setFrame:",@"v@:{CGRect={CGPoint=dd}{CGSize=dd}}",(IMP)cf80_hdrSetFrame,(IMP*)&g80_hdrSetFrame,@"v80 VisitHeader.setFrame");
    BHCFInstallOverride(visitHeader,@"layoutSubviews",@"v@:",(IMP)cf80_hdrLayout,(IMP*)&g80_hdrLayout,@"v80 VisitHeader.layout");
    BHCFInstallOverride(visitHeader,@"didMoveToSuperview",@"v@:",(IMP)cf80_hdrMove,(IMP*)&g80_hdrMove,@"v80 VisitHeader.didMove");

    Class nbMgr=NSClassFromString(@"BDNearbyMakeFriendsSubPageManager");
    BHCFInstallOverride(nbMgr,@"p_parseWithModel:offset:isCached:sortType:",@"v@:@QB@",(IMP)cf117_parse,(IMP*)&g117_parse,@"v117 NearbyMgr.p_parse");
    Class nbAd=NSClassFromString(@"BDNearbyDataAdapter");
    // EXP119: setListArray: already hooked elsewhere (same selector, our
    // entry never fired in 7005eb73 log). Sort at display-layer getters.
    BHCFInstallOverride(nbAd,@"listArray",@"@@:",(IMP)cf119_listArray,(IMP*)&g119_listArray,@"v119 NearbyAdapter.listArray");
    BHCFInstallOverride(nbAd,@"gridArray",@"@@:",(IMP)cf119_gridArray,(IMP*)&g119_gridArray,@"v119 NearbyAdapter.gridArray");
    BHCFInstallOverride(nbAd,@"objectsForListAdapter:",@"@@:@",(IMP)cf119_objects,(IMP*)&g119_objects,@"v119 NearbyAdapter.objects");
    Class momentV2=NSClassFromString(@"BDNearbyTopFixAtTheMomentView_V2");
    BHCFInstallOverride(momentV2,@"setHidden:",@"v@:B",(IMP)cf124_momentSetHidden,(IMP*)&g124_momentSetHidden,@"v124 AtMomentV2.setHidden");
    BHCFInstallOverride(momentV2,@"layoutSubviews",@"v@:",(IMP)cf124_momentLayout,(IMP*)&g124_momentLayout,@"v124 AtMomentV2.layout");
    BHCFInstallOverride(momentV2,@"didMoveToSuperview",@"v@:",(IMP)cf124_momentMove,(IMP*)&g124_momentMove,@"v124 AtMomentV2.didMove");
    BHCFInstallOverride(NSClassFromString(@"BDNearbyTopFixView"),@"isAtTheMomentState_show_V2",@"B@:",(IMP)cf124_momentShow,(IMP*)&g124_momentShow,@"v124 TopFix.isAtMomentShowV2");
    BHLog(@"[BHChatFix] v124 install end tag=076ALBUMCITY124");
}

void BHChatLiveFixInstall(void) {
    BHChatCardHeartInstall();
    Class cls = NSClassFromString(@"BDSessionCallLiveHeader");
    BHLog(@"[BHChatFix] install begin cls=%@", cls ? @"ok" : @"absent");
    BHCFInstall(cls, @"initWithFrame:", NO, @"@@:{CGRect={CGPoint=dd}{CGSize=dd}}", (IMP)cf_initWithFrame, (IMP *)&gCF_initWithFrame, @"A1.initWithFrame");
    BHCFInstall(cls, @"preferredHeight", YES, @"d@:", (IMP)cf_preferredHeight, (IMP *)&gCF_preferredHeight, @"A2.preferredHeight");
    BHCFInstall(cls, @"p_contentHeight", NO, @"d@:", (IMP)cf_contentHeight, (IMP *)&gCF_contentHeight, @"A3.p_contentHeight");
    BHCFInstall(cls, @"p_baseHeaderHeight", NO, @"d@:", (IMP)cf_baseHeaderHeight, (IMP *)&gCF_baseHeaderHeight, @"A4.p_baseHeaderHeight");
    BHCFInstall(cls, @"layoutSubviews", NO, @"v@:", (IMP)cf_layoutSubviews, (IMP *)&gCF_layout, @"A5.layoutSubviews");
    BHLog(@"[BHChatFix] install end");
}
