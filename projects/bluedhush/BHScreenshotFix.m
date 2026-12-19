//
//  BHScreenshotFix.m — 解除截图保护（build 076ALBUMCITY12）
//
//  原版注册表截图保护锚点：BDSecurityView -secure_updateSecure:（宿主 imp 0x101a3099c）
//  宿主实据（本轮反汇编）：
//    BDSecurityView（安全层容器）方法：setup / layoutSubviews / secure_addSubview: /
//    secure_updateSecure: / getWeakContentView / dealloc …
//    属性：mRootLayer、mHackView（防截屏遮挡层）、mWeakContent
//    secure_updateSecure:：
//       mov w0,#2; mov w1,#13; …  → bl（判断是否在真机/录屏环境）
//       cbz w0 → 直接 return（不启用保护）
//       否则 → 取 self 的某个子层 → 调 update（把 hackView 挂上/更新）
//     即：B 分支才装遮挡层，A 分支什么都不做。
//
//  做法（照原版锚点，不猜 selector）：门控开时 **secure_updateSecure: 直接 return**，
//  安全层永远不启用 → 截图就是看到什么是什么。
//  另加两道兜底（只对 BDSecurityView 自身，不碰全局 UIView）：
//    ① -mHackView getter 恒返 nil（遮挡层取不到）
//    ② -secure_addSubview: 门控开时不转发（不往里塞遮挡内容）
//  开关 BHSwitch_screenshot_off（默认开，面板「相册」球「截图」）。
//
#import "BHScreenshotFix.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <UIKit/UIKit.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

static NSString *SFNorm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static BOOL SFInstall(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHScreenshot] install %@ installed=0 reason=class absent", label); return NO; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = SFNorm(enc), *ne = SFNorm([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHScreenshot] install %@ expected=%@ actual=%@ sim_match=0 installed=0 (STOP)", label, expect,
              enc ? @(enc) : @"(null)");
        return NO;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHScreenshot] install %@ expected=%@ actual=%s sim_match=1 installed=1 orig=%p", label, expect, enc, (void *)cur);
    return YES;
}

static void sf_fixEmpty(id self); // EXP143 forward

#pragma mark - ① 主锚点：secure_updateSecure: 直接 return

static void (*gSFOrigUpdateSecure)(id, SEL, BOOL) = NULL;
static unsigned long gSF_updN = 0;

static void sf_updateSecure(id self, SEL _cmd, BOOL secure) {
    if (BHSwitchEnabled(BHKeyScreenshotOff)) {
        gSF_updN++;
        if (gSF_updN <= 10 || (gSF_updN % 300) == 0) {
            BHLog(@"[BHScreenshot] tag=076ALBUMCITY12 updateSecure blocked n=%lu secure=%d cls=%@",
                  gSF_updN, secure ? 1 : 0, NSStringFromClass([self class]));
        }
        @try { sf_fixEmpty(self); } @catch (__unused NSException *e) {}
        return;   // 不启用安全层
    }
    if (gSFOrigUpdateSecure) gSFOrigUpdateSecure(self, _cmd, secure);
}

#pragma mark - ② 兜底：hackView 恒 nil

static id (*gSFOrigHackView)(id, SEL) = NULL;
static unsigned long gSF_hackN = 0;

static id sf_hackView(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyScreenshotOff)) {
        gSF_hackN++;
        if (gSF_hackN <= 5) {
            BHLog(@"[BHScreenshot] tag=076ALBUMCITY12 hackView nil n=%lu", gSF_hackN);
        }
        return nil;
    }
    return gSFOrigHackView ? gSFOrigHackView(self, _cmd) : nil;
}

#pragma mark - ③ 兜底：不塞遮挡内容

static void (*gSFOrigAddSubview)(id, SEL, id) = NULL;

// 076ALBUMCITY12 §1【误伤修复 · 实据】
//   宿主 -[BDSecurityView secure_addSubview:]（imp 0x101a30890）反汇编（/tmp/resolve_calls.py 逐条解出）：
//     mHackView → setFrame(bounds)
//     mWeakContent → setFrame(bounds)
//     [v isEqual: mWeakContent] → 是：mHackView.subviews.firstObject → setUserInteractionEnabled:NO
//                                     → setMWeakContent:（换新内容）
//                                否：→ addSubview:
//   即：**这个方法是内容视图的唯一入口**，宿主把消息里的图片/视频视图从这里加进来。
//   EXP6 把它整条吞掉（直接 return），内容视图永远加不进去 → 私聊图片/视频"点不了"。
//   修法：只拦真正的遮挡层（mHackView 本身 / 类名含 Hack|Shield|Mask|Protect 的视图），其余原样转发。
static BOOL sf_isHackLayer(id self, id v) {
    if (!v) return NO;
    @try {
        if ([self respondsToSelector:NSSelectorFromString(@"mHackView")]) {
            id h = [self valueForKey:@"mHackView"];
            if (h && h == v) return YES;
        }
    } @catch (__unused NSException *e) {}
    NSString *cn = NSStringFromClass([v class]);
    if (cn.length &&
        (NSNotFound != [cn rangeOfString:@"Hack"].location ||
         NSNotFound != [cn rangeOfString:@"Shield"].location ||
         NSNotFound != [cn rangeOfString:@"Protect"].location ||
         NSNotFound != [cn rangeOfString:@"Mask"].location)) {
        return YES;
    }
    return NO;
}

static void sf_addSubview(id self, SEL _cmd, id v) {
    if (BHSwitchEnabled(BHKeyScreenshotOff) && sf_isHackLayer(self, v)) {
        gSF_hackN++;
        if (gSF_hackN <= 10) {
            BHLog(@"[BHScreenshot] tag=076ALBUMCITY12 addSubview blocked(hack) cls=%@ n=%lu",
                  v ? NSStringFromClass([v class]) : @"(nil)", gSF_hackN);
        }
        return;
    }
    // 其余（内容视图）照常加，不能吞——吞掉就是"点不了"
    if (gSFOrigAddSubview) gSFOrigAddSubview(self, _cmd, v);
}


#pragma mark - ⑤ 空壳遮挡层透传（076ALBUMCITY12 §1b，真机 dump 实证）

// 真机现场（BHViewDump-20261215-194615.txt 第 533 行）：
//   UIView                      ← 聊天页根
//     ├─ UIView
//     │    ├─ UIImageView
//     │    └─ BDMessageTableView   ← 真正的聊天内容
//     └─ BDSecurityView frame=@0.0,0.0 hidden=0 alpha=1 interaction=1   ← 全屏、**无任何子视图**、盖在最上层
// 且 FLEX 显示它的 frame = (0 0; 440 956)，即铺满全屏。
//   → 一个 userInteractionEnabled=1 的全屏空壳做 hitTest 时只会返回它自己，
//     把下面所有的点击（图片/视频/输入框）全吞掉 —— 这就是"还是点不了"的第二层原因。
// 宿主的 BDSecurityView 类表里**没有 hitTest:withEvent: / pointInside:withEvent:**（继承 UIView）：
//   python3 /tmp/mdcls.py Blued BDSecurityView | grep -c "hitTest|pointInside"  → 0
//   所以必须用 class_addMethod 只加在本类，绝不能对 UIView 做 method_setImplementation。

static UIView *(*gSFOrigHitTest)(id, SEL, CGPoint, UIEvent *) = NULL;
static unsigned long gSF_hitN = 0;

// 判断是不是"空壳"：没有内容视图，或内容视图不挂在自身上
static BOOL sf_isEmptyShell(UIView *self) {
    if (!self) return YES;
    for (UIView *sub in self.subviews) {
        NSString *cn = NSStringFromClass([sub class]);
        // 只要还有真实子视图（不是遮挡层/非内容）就不算空壳
        if (!(NSNotFound != [cn rangeOfString:@"Hack"].location) &&
            !(NSNotFound != [cn rangeOfString:@"Shield"].location) &&
            !(NSNotFound != [cn rangeOfString:@"Mask"].location)) {
            return NO;
        }
    }
    return YES;
}

static UIView *sf_hitTest(id self, SEL _cmd, CGPoint point, UIEvent *event) {
    if (BHSwitchEnabled(BHKeyScreenshotOff)) {
        @try {
            if (sf_isEmptyShell((UIView *)self)) {
                gSF_hitN++;
                if (gSF_hitN <= 10 || (gSF_hitN % 500) == 0) {
                    BHLog(@"[BHScreenshot] tag=076ALBUMCITY12 hitTest passthrough (empty shell) n=%lu cls=%@",
                          gSF_hitN, NSStringFromClass([self class]));
                }
                return nil;   // 不参与命中测试 → 点击直接落到下面的 table
            }
        } @catch (__unused NSException *e) {}
    }
    return gSFOrigHitTest ? gSFOrigHitTest(self, _cmd, point, event) : nil;
}

static BOOL (*gSFOrigPointInside)(id, SEL, CGPoint, UIEvent *) = NULL;

static BOOL sf_pointInside(id self, SEL _cmd, CGPoint point, UIEvent *event) {
    if (BHSwitchEnabled(BHKeyScreenshotOff) && sf_isEmptyShell((UIView *)self)) return NO;
    return gSFOrigPointInside ? gSFOrigPointInside(self, _cmd, point, event) : NO;
}

// EXP143：聊天页有个全屏空壳 BDSecurityView（secure 层、无子视图、盖在最上层），系统截图会把
//   这块渲染成空白/黑，把下面聊天内容全遮住。聊天真实内容(BDMessageTableView)是它的兄弟节点、
//   不在它里面，所以把「空壳」隐藏掉不影响聊天显示，截图也不再空白。
//   只隐藏空壳；若它变成有真实内容(私密照片/视频容器)则恢复，避免误伤。
static UIViewController *sf_ownerVC(UIView *v) {
    UIResponder *r = v;
    while (r) { r = [r nextResponder]; if ([r isKindOfClass:[UIViewController class]]) return (UIViewController *)r; }
    return nil;
}
static void sf_fixEmpty(id self) {
    if (!BHSwitchEnabled(BHKeyScreenshotOff)) return;
    UIView *v = (UIView *)self; if (!v) return;
    // EXP145：EXP143 一刀切"空壳就藏"把身边/聊天列表/我的等页面里承载内容的 BDSecurityView 也藏了，
    //   导致列表全空白。现只对【聊天会话页(PrivateChatViewController 等)】藏空壳；其它页一律不动(误藏则恢复)。
    UIViewController *vc = sf_ownerVC(v);
    NSString *cn = vc ? NSStringFromClass([vc class]) : @"";
    BOOL isChat = ([cn rangeOfString:@"Chat"].location != NSNotFound)
               && ([cn rangeOfString:@"List"].location == NSNotFound)
               && ([cn rangeOfString:@"Session"].location == NSNotFound);
    if (!isChat) {
        if (objc_getAssociatedObject(v, @"exp143hidden")) {
            v.hidden = NO; v.alpha = 1.0;
            objc_setAssociatedObject(v, @"exp143hidden", nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return;
    }
    if (sf_isEmptyShell(v) && !objc_getAssociatedObject(v, @"exp143hidden")) {
        v.hidden = YES; v.alpha = 0.0;
        objc_setAssociatedObject(v, @"exp143hidden", @1, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        static unsigned long hn = 0; if (hn++ < 8 || (hn % 500) == 0)
            BHLog(@"[BHScreenshot] tag=076ALBUMCITY145 hide chat empty security overlay n=%lu", hn);
    }
}
static void (*gSFOrigSecLayout)(id, SEL) = NULL;
static void sf_secLayout(id self, SEL _cmd) {
    if (gSFOrigSecLayout) gSFOrigSecLayout(self, _cmd);
    @try { sf_fixEmpty(self); } @catch (__unused NSException *e) {}
}
static void (*gSFOrigSecDidMove)(id, SEL) = NULL;
static void sf_secDidMove(id self, SEL _cmd) {
    if (gSFOrigSecDidMove) gSFOrigSecDidMove(self, _cmd);
    @try { sf_fixEmpty(self); } @catch (__unused NSException *e) {}
}

// class_addMethod 版安装：只加在本类，orig 取 UIView 的实现
static void SFInstallAddMethod(Class cls, NSString *selName, NSString *expect,
                               IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHScreenshot] install %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    const char *enc = expect.UTF8String;
    Method super = class_getInstanceMethod(class_getSuperclass(cls), sel);
    if (orig && *orig == NULL) {
        *orig = super ? method_getImplementation(super) : NULL;
    }
    BOOL added = class_addMethod(cls, sel, repl, enc);
    Method own = class_getInstanceMethod(cls, sel);
    if (added && own) {
        // 加成功后把 orig 指向父类实现（上面已取）
        BHLog(@"[BHScreenshot] install %@ enc=%s addMethod=1 installed=1 orig=%p",
              label, enc, (void *)(orig ? *orig : NULL));
    } else {
        // 已存在（不应发生）：退回到 setImplementation，但只在本类
        if (own) method_setImplementation(own, repl);
        BHLog(@"[BHScreenshot] install %@ enc=%s addMethod=%d installed=%d orig=%p",
              label, enc, added ? 1 : 0, own ? 1 : 0, (void *)(orig ? *orig : NULL));
    }
}

#pragma mark - 安装


#pragma mark - ④ 私聊禁截图 / 禁录像解禁（076ALBUMCITY12 §2）

// 实据（宿主 7.50.3）：
//   -[BDMessageViewController is_prohibit_chat_screenshot]   q16@0:8  imp 0x10038533c
//     反汇编：adrp/ldrsw x8,[global+0x7cc]; ldr x0,[x0,x8]; ret —— 纯 ivar getter，返回 long，非 0 = 禁止
//   -[BDChatProtectionManager is_prohibit_chat_screenshot]   q16@0:8  imp 0x10077f2b0（同族改写）
//   -[BDMessageViewController screenDidCapture:]  (0x10034bdd4) 先读 self.is_prohibit_…，再用
//       UIScreen.isCaptured 判录屏 —— 所以这个 getter 恒 0，截图与录屏两条检测一起失效
//   -[BDMessageViewController userDidTakeScreenshot:] (0x10034bd9c) 同样先读它
// 原版 Hush：日志里能看到 BDChatProtectionManager_is_prohibit_chat_screenshot 被调用，
//   但 Hush 没有对它的 replacement 登记 → 原版未解禁，本项属自研（结果文件已标注）。
// 修法：两个 getter 门控开时恒返 0。

static long (*gSFOrigChatProhibitVM)(id, SEL) = NULL;
static long (*gSFOrigChatProhibitMgr)(id, SEL) = NULL;
static unsigned long gSF_chatN = 0;

static long sf_chatProhibitVM(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyChatScreenshotOff)) {
        gSF_chatN++;
        if (gSF_chatN <= 10 || (gSF_chatN % 200) == 0) {
            BHLog(@"[BHScreenshot] tag=076ALBUMCITY12 chat-prohibit=0 (VM) n=%lu orig=%ld",
                  gSF_chatN, gSFOrigChatProhibitVM ? gSFOrigChatProhibitVM(self, _cmd) : -1);
        }
        return 0;
    }
    return gSFOrigChatProhibitVM ? gSFOrigChatProhibitVM(self, _cmd) : 0;
}

static long sf_chatProhibitMgr(id self, SEL _cmd) {
    if (BHSwitchEnabled(BHKeyChatScreenshotOff)) return 0;
    return gSFOrigChatProhibitMgr ? gSFOrigChatProhibitMgr(self, _cmd) : 0;
}

static void BHPrivacyFixInstall(void) {
    BHLog(@"[BHScreenshot] install begin privacy build=076ALBUMCITY12 key=%@", BHKeyChatScreenshotOff);
    Class vm = NSClassFromString(@"BDMessageViewController");
    Class mgr = NSClassFromString(@"BDChatProtectionManager");
    SFInstall(vm, @"is_prohibit_chat_screenshot", @"q@:", (IMP)sf_chatProhibitVM, (IMP *)&gSFOrigChatProhibitVM, @"chat.prohibit(VM)");
    SFInstall(mgr, @"is_prohibit_chat_screenshot", @"q@:", (IMP)sf_chatProhibitMgr, (IMP *)&gSFOrigChatProhibitMgr, @"chat.prohibit(Mgr)");

    // §1b 空壳透传：BDSecurityView 自身没有这两个方法（继承 UIView），必须 class_addMethod
    Class sec = NSClassFromString(@"BDSecurityView");
    SFInstallAddMethod(sec, @"hitTest:withEvent:", @"@32@0:8{CGPoint=dd}16@24",
                       (IMP)sf_hitTest, (IMP *)&gSFOrigHitTest, @"shot.hitTest(passthrough)");
    SFInstallAddMethod(sec, @"pointInside:withEvent:", @"B32@0:8{CGPoint=dd}16@24",
                       (IMP)sf_pointInside, (IMP *)&gSFOrigPointInside, @"shot.pointInside(passthrough)");

    BHLog(@"[BHScreenshot] install end privacy tag=076ALBUMCITY12");
}

void BHScreenshotFixInstall(void) {
    BHLog(@"[BHScreenshot] install begin build=076ALBUMCITY12 key=%@", BHKeyScreenshotOff);

    Class sec = NSClassFromString(@"BDSecurityView");
    if (!sec) {
        BHLog(@"[BHScreenshot] install aborted: BDSecurityView absent");
        return;
    }
    SFInstall(sec, @"secure_updateSecure:", @"v@:B", (IMP)sf_updateSecure, (IMP *)&gSFOrigUpdateSecure, @"shot.secure_updateSecure");
    SFInstall(sec, @"mHackView", @"@16@0:8", (IMP)sf_hackView, (IMP *)&gSFOrigHackView, @"shot.mHackView");
    SFInstall(sec, @"secure_addSubview:", @"v@:@", (IMP)sf_addSubview, (IMP *)&gSFOrigAddSubview, @"shot.secure_addSubview");
    SFInstall(sec, @"layoutSubviews", @"v16@0:8", (IMP)sf_secLayout, (IMP *)&gSFOrigSecLayout, @"shot.secLayout");
    SFInstall(sec, @"didMoveToWindow", @"v16@0:8", (IMP)sf_secDidMove, (IMP *)&gSFOrigSecDidMove, @"shot.secDidMove");

    BHLog(@"[BHScreenshot] install end tag=076ALBUMCITY12");
    BHPrivacyFixInstall();
}