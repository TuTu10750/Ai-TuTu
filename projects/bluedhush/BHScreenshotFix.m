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
static void sf152_scan(id self, NSString *where); // EXP152 forward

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

#pragma mark - ① 主锚点：secure_updateSecure: 直接 return

// ===== EXP148：BDSecurityView 采集抹除机制逆向 =====
// 证据(objc_meta)：BDSecurityView : NSObject，且是 UITextFieldDelegate
//   （有 textFieldShouldBeginEditing:/textFieldDidChangeSelection:），
//   属性 mRootLayer/mHackView/mWeakContent。→ 典型 iOS「安全文本框」防截图：
//   内容被塞进 secureTextEntry 的 UITextField（或被其 layer 承载），系统截图/录屏会把这部分抹成空白。
//   破解=把该 UITextField.secureTextEntry 关掉（=NO），内容就会被正常采集。
static unsigned long gSF_tfN = 0;
static unsigned long gSF_probeN = 0;
static void sf_killSecureTF(UIView *root) {
    if (!root) return;
    NSMutableArray *st = [NSMutableArray arrayWithObject:root];
    while (st.count) {
        UIView *v = st.lastObject; [st removeLastObject];
        if ([v isKindOfClass:[UITextField class]]) {
            UITextField *tf = (UITextField *)v;
            if (tf.secureTextEntry) {
                tf.secureTextEntry = NO;
                if (gSF_tfN++ < 12) BHLog(@"[BHScreenshot] tag=076ALBUMCITY148 secureTextEntry OFF cls=%@ n=%lu", NSStringFromClass([tf class]), gSF_tfN);
            }
        }
        [st addObjectsFromArray:v.subviews];
    }
}
static void sf_probeSecure(NSString *where, id self) {
    if (gSF_probeN++ > 15) return;
    @try {
        id hv = [self valueForKey:@"mHackView"];
        id wc = [self valueForKey:@"mWeakContent"];
        id rl = [self valueForKey:@"mRootLayer"];
        BHLog(@"[BHScreenshot] tag=076ALBUMCITY148 probe %@ hackView=%@ weakContent=%@ rootLayer=%@",
              where, hv?NSStringFromClass([hv class]):@"nil", wc?NSStringFromClass([wc class]):@"nil", rl?NSStringFromClass([rl class]):@"nil");
    } @catch (__unused NSException *e) {}
}
static void sf_scanSecureTextFields(id self, NSString *where) {
    @try {
        id hv = [self valueForKey:@"mHackView"]; if ([hv isKindOfClass:[UIView class]]) sf_killSecureTF((UIView *)hv);
        id wc = [self valueForKey:@"mWeakContent"]; if ([wc isKindOfClass:[UIView class]]) sf_killSecureTF((UIView *)wc);
    } @catch (__unused NSException *e) {}
}
static void (*gSFOrigSetup)(id, SEL) = NULL;
static void sf_secureSetup(id self, SEL _cmd) {
    if (gSFOrigSetup) gSFOrigSetup(self, _cmd);
    if (!BHSwitchEnabled(BHKeyScreenshotOff)) return;
    @try { sf_probeSecure(@"setup", self); sf_scanSecureTextFields(self, @"setup"); sf152_scan(self, @"setup"); } @catch (__unused NSException *e) {}
}

// ===== EXP149：全窗口扫「安全文本框」采集抹除 =====
// EXP148 probe 结论：BDSecurityView 的 mHackView/weakContent 里没有 UITextField（secureTextEntry OFF 一条没打），
//   故不是 BDSecurityView 内部文本框。但系统截图整屏白、只有我们自己的覆盖层能截到 →
//   判断为【窗口级安全文本框】把整个 Blued 内容排除出采集。故改扫全部 UIWindow 子树，关掉所有 secureTextEntry。
static unsigned long gSF149n = 0;
static NSInteger sf049_disableSecureInView(UIView *root, NSMutableSet *classes) {
    NSInteger found = 0;
    NSMutableArray *st = [NSMutableArray arrayWithObject:root];
    while (st.count) {
        UIView *v = st.lastObject; [st removeLastObject];
        NSString *cn = NSStringFromClass([v class]);
        if (cn && ([cn rangeOfString:@"Secure"].location != NSNotFound || [cn rangeOfString:@"Canvas"].location != NSNotFound || [cn rangeOfString:@"Text"].location != NSNotFound)) [classes addObject:cn];
        if ([v isKindOfClass:[UITextField class]]) { UITextField *tf = (UITextField *)v; if (tf.secureTextEntry) { tf.secureTextEntry = NO; found++; } }
        [st addObjectsFromArray:v.subviews];
    }
    return found;
}
static void sf049_sweepWindows(void) {
    @try {
        UIApplication *app = [UIApplication sharedApplication];
        NSMutableArray *wins = [NSMutableArray array];
        if ([app respondsToSelector:@selector(connectedScenes)]) {
            for (UIScene *sc in app.connectedScenes) if ([sc isKindOfClass:[UIWindowScene class]]) [wins addObjectsFromArray:((UIWindowScene *)sc).windows];
        }
        if (!wins.count) wins = [[app windows] mutableCopy];
        NSInteger total = 0; NSMutableSet *cls = [NSMutableSet set];
        for (UIWindow *w in wins) total += sf049_disableSecureInView(w, cls);
        if (gSF149n++ < 20 || (gSF149n % 400) == 0)
            BHLog(@"[BHScreenshot] tag=076ALBUMCITY149 sweep wins=%lu secureTF_off=%ld classes=%@",
                  (unsigned long)wins.count, (long)total, [[cls allObjects] componentsJoinedByString:@","]);
    } @catch (__unused NSException *e) {}
}

// ===== EXP150：窗口/CALayer 采集抹除层探针（一次 dump）=====
static void sf150_dumpLayers(void) {
    @try {
        UIApplication *app = [UIApplication sharedApplication];
        NSMutableArray *wins = [NSMutableArray array];
        if ([app respondsToSelector:@selector(connectedScenes)]) {
            for (UIScene *sc in app.connectedScenes) if ([sc isKindOfClass:[UIWindowScene class]]) [wins addObjectsFromArray:((UIWindowScene *)sc).windows];
        }
        if (!wins.count) wins = [[app windows] mutableCopy];
        NSMutableArray *out = [NSMutableArray array];
        for (UIWindow *w in wins) {
            NSMutableArray *sl = [NSMutableArray array];
            for (CALayer *l in w.layer.sublayers) { NSString *n = NSStringFromClass([l class]); if (n) [sl addObject:n]; if (sl.count > 6) break; }
            [out addObject:[NSString stringWithFormat:@"%@|L=%@|sub=[%@]", NSStringFromClass([w class]), NSStringFromClass([w.layer class]), [sl componentsJoinedByString:@","]]];
        }
        BHLog(@"[BHScreenshot] tag=076ALBUMCITY150 windowLayers %@", [out componentsJoinedByString:@" || "]);
        NSMutableSet *special = [NSMutableSet set];
        for (UIWindow *w in wins) {
            NSMutableArray *st = [NSMutableArray arrayWithObject:(id)w.layer];
            NSInteger guard = 0;
            while (st.count && guard++ < 5000) {
                CALayer *l = st.lastObject; [st removeLastObject];
                NSString *n = NSStringFromClass([l class]);
                if (n && ![n isEqualToString:@"CALayer"] && ![n isEqualToString:@"_UILabelLayer"] && ![n isEqualToString:@"_UIImageViewLayer"] && ![n isEqualToString:@"_UIVisualEffectBackdropLayer"] && ![n isEqualToString:@"_UIVisualEffectLayerConfig"]) [special addObject:n];
                for (CALayer *s2 in l.sublayers) [st addObject:s2];
            }
        }
        BHLog(@"[BHScreenshot] tag=076ALBUMCITY150 specialLayers %@", [[special allObjects] componentsJoinedByString:@","]);
    } @catch (__unused NSException *e) {}
}

// ===== EXP152：复刻原版——用 secureTextEntry 关掉真正的安全文本框 =====
// 原版 dylib 字符串含 isSecureTextEntry / setSecureTextEntry: / BDSecurityView / mHackView，
//   说明原版是找到 secure 文本框把 secureTextEntry 设 NO。
// 我们之前把 `mHackView` getter 恒返 nil（蒙眼），真正承载安全的 hack view 根本没拿到。
// 这里绕开 getter，直接用 object_getIvar 读 BDSecurityView 所有对象 ivar（含 _mHackView/_mWeakContent/_mRootLayer），
//   递归找任何 respondsToSelector(isSecureTextEntry) 且为 YES 的对象，setSecureTextEntry:NO。
static id sf152_ivar(id self, const char *name) {
    Class c = [self class];
    while (c && c != [NSObject class]) {
        Ivar iv = class_getInstanceVariable(c, name);
        if (iv) { @try { return object_getIvar(self, iv); } @catch (__unused NSException *e) {} }
        c = class_getSuperclass(c);
    }
    return nil;
}
static unsigned long gSF152n = 0;
static NSInteger sf152_disableSecure(id root) {
    if (!root) return 0;
    NSInteger found = 0;
    NSMutableArray *st = [NSMutableArray arrayWithObject:root];
    NSInteger guard = 0;
    while (st.count && guard++ < 4000) {
        id v = st.lastObject; [st removeLastObject];
        @try {
            if ([v respondsToSelector:@selector(isSecureTextEntry)] && [v respondsToSelector:@selector(setSecureTextEntry:)]) {
                BOOL sec = ((BOOL (*)(id, SEL))objc_msgSend)(v, @selector(isSecureTextEntry));
                if (sec) {
                    ((void (*)(id, SEL, BOOL))objc_msgSend)(v, @selector(setSecureTextEntry:), NO);
                    found++;
                    if (gSF152n++ < 12) BHLog(@"[BHScreenshot] tag=076ALBUMCITY152 secureTextEntry OFF cls=%@", NSStringFromClass([v class]));
                }
            }
        } @catch (__unused NSException *e) {}
        if ([v isKindOfClass:[UIView class]]) { @try { [st addObjectsFromArray:((UIView *)v).subviews]; } @catch (__unused NSException *e) {} }
    }
    return found;
}
static void sf152_scan(id self, NSString *where) {
    @try {
        id hv = sf152_ivar(self, "_mHackView"); if (!hv) hv = sf152_ivar(self, "mHackView");
        id wc = sf152_ivar(self, "_mWeakContent"); if (!wc) wc = sf152_ivar(self, "mWeakContent");
        id rl = sf152_ivar(self, "_mRootLayer");
        static int pn = 0;
        if (pn++ < 10) BHLog(@"[BHScreenshot] tag=076ALBUMCITY152 %@ realHack=%@ weak=%@ root=%@", where, hv?NSStringFromClass([hv class]):@"nil", wc?NSStringFromClass([wc class]):@"nil", rl?NSStringFromClass([rl class]):@"nil");
        // EXP153：真 hack view 其实是 UITextField（遮挡/防截图层），把它藏掉；内容在 weakContent，不受影响
        if ([hv isKindOfClass:[UIView class]]) {
            UIView *hvv = (UIView *)hv;
            if (!hvv.hidden || hvv.alpha != 0.0) {
                hvv.hidden = YES; hvv.alpha = 0.0;
                if (gSF152n++ < 5) BHLog(@"[BHScreenshot] tag=076ALBUMCITY153 hide realHack cls=%@ frame=%@", NSStringFromClass([hv class]), NSStringFromCGRect(hvv.frame));
            }
        }
        NSInteger n = 0;
        n += sf152_disableSecure(hv);
        n += sf152_disableSecure(wc);
        if ([rl isKindOfClass:[CALayer class]]) { @try { id d = ((CALayer *)rl).delegate; if (d) n += sf152_disableSecure(d); } @catch (__unused NSException *e) {} }
        // 兜底：遍历本对象一层的所有对象 ivar
        for (Class c = [self class]; c && c != [NSObject class]; c = class_getSuperclass(c)) {
            unsigned int cnt = 0; Ivar *list = class_copyIvarList(c, &cnt); if (!list) continue;
            for (unsigned int i = 0; i < cnt; i++) { const char *te = ivar_getTypeEncoding(list[i]); if (!te || te[0] != '@') continue;
                id v = nil; @try { v = object_getIvar(self, list[i]); } @catch (__unused NSException *e) {}
                if (v && v != hv && v != wc) n += sf152_disableSecure(v); }
            free(list);
        }
        if (where && [where isEqualToString:@"setup"]) BHLog(@"[BHScreenshot] tag=076ALBUMCITY152 scan %@ disabled=%ld", where, (long)n);
    } @catch (__unused NSException *e) {}
}
static void (*gSF152OrigLayout)(id, SEL) = NULL;
static void sf152_layout(id self, SEL _cmd) {
    if (gSF152OrigLayout) gSF152OrigLayout(self, _cmd);
    if (BHSwitchEnabled(BHKeyScreenshotOff)) { @try { sf152_scan(self, @"layout"); } @catch (__unused NSException *e) {} }
}

static void (*gSFOrigUpdateSecure)(id, SEL, BOOL) = NULL;
static unsigned long gSF_updN = 0;

static void sf_updateSecure(id self, SEL _cmd, BOOL secure) {
    if (BHSwitchEnabled(BHKeyScreenshotOff)) {
        gSF_updN++;
        if (gSF_updN <= 10 || (gSF_updN % 300) == 0) {
            BHLog(@"[BHScreenshot] tag=076ALBUMCITY12 updateSecure blocked n=%lu secure=%d cls=%@",
                  gSF_updN, secure ? 1 : 0, NSStringFromClass([self class]));
        }
        @try { sf_probeSecure(@"updateSecure", self); sf_scanSecureTextFields(self, @"updateSecure"); sf152_scan(self, @"updateSecure"); } @catch (__unused NSException *e) {}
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
    if (BHSwitchEnabled(BHKeyScreenshotOff) && [v isKindOfClass:[UIView class]]) { @try { sf_killSecureTF((UIView *)v); } @catch (__unused NSException *e) {} }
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
    BHLog(@"[BHScreenshot] tag=076ALBUMCITY154 PASSIVE: no screenshot hooks (isolation test)");
    return; // EXP154: fully passive, do not touch BDSecurityView at all

    Class sec = NSClassFromString(@"BDSecurityView");
    if (!sec) {
        BHLog(@"[BHScreenshot] install aborted: BDSecurityView absent");
        return;
    }
    SFInstall(sec, @"secure_updateSecure:", @"v@:B", (IMP)sf_updateSecure, (IMP *)&gSFOrigUpdateSecure, @"shot.secure_updateSecure");
    SFInstall(sec, @"mHackView", @"@16@0:8", (IMP)sf_hackView, (IMP *)&gSFOrigHackView, @"shot.mHackView");
    SFInstall(sec, @"secure_addSubview:", @"v@:@", (IMP)sf_addSubview, (IMP *)&gSFOrigAddSubview, @"shot.secure_addSubview");
    SFInstall(sec, @"setup", @"v16@0:8", (IMP)sf_secureSetup, (IMP *)&gSFOrigSetup, @"shot.secureSetup");
    SFInstall(sec, @"layoutSubviews", @"v16@0:8", (IMP)sf152_layout, (IMP *)&gSF152OrigLayout, @"shot.sec152Layout");

    BHLog(@"[BHScreenshot] install end tag=076ALBUMCITY12");
    [NSTimer scheduledTimerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *t){
        if (BHSwitchEnabled(BHKeyScreenshotOff)) sf049_sweepWindows();
    }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(5*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ sf150_dumpLayers(); });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(9*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ sf150_dumpLayers(); });
    BHPrivacyFixInstall();
}