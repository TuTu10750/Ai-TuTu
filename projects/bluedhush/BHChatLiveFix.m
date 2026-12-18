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

static BOOL BH70IsHeartPag(UIView *v){
    CGRect f=v.frame;
    BOOL top=fabs(f.origin.x-378.0)<6.0&&fabs(f.origin.y-100.0)<6.0;
    BOOL kb=fabs(f.origin.x-382.0)<4.0&&fabs(f.origin.y-2.5)<4.0;
    if(!top&&!kb) return NO;
    UIView *p=v.superview; int g=0;
    while(p&&g++<30){ NSString *c=NSStringFromClass([p class]);
        if(kb&&[c containsString:@"HPGrowingTextView"]) return YES;
        if(top&&([c hasPrefix:@"BDChat"]||[c isEqualToString:@"BDSecurityView"]||[c isEqualToString:@"BDMessageTableView"])) return YES;
        p=p.superview; }
    return NO;
}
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
    BHLog(@"[BHChatFix] v70 install end tag=076ALBUMCITY70");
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
