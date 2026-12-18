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
    BHLog(@"[BHChatFix] v71 install end tag=076ALBUMCITY71");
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
