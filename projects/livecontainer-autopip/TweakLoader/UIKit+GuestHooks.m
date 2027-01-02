@import UIKit;
#import <ctype.h>
#include <errno.h>
#import "LCSharedUtils.h"
#import "UIKitPrivate.h"
#import "../LiveContainer/utils.h"
#import <LocalAuthentication/LocalAuthentication.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <dlfcn.h>
#include <mach-o/dyld.h>
#import "Localization.h"

UIInterfaceOrientation LCOrientationLock = UIInterfaceOrientationUnknown;
NSMutableArray<NSString*>* LCSupportedUrlSchemes = nil;
BOOL launchURLProcessed = NO;

static void LCGuestLogWrite(NSString *probeLine, NSString *nsLogLine);
static BOOL LCVirtualScreenSize(CGSize *outSize);

// mac149 抖音搜索命中入口不跳转兜底:真手指命中入口视图,断点在
// handler/导航。触摸结束0.45秒后若顶层VC签名没变(没跳转),对命中
// 视图及祖先的点按识别器目标/控件补发一次,识别器被宿主手势取消
// 时也能进搜索;已跳转则不补发防双跳。只认入口/搜索类名不误伤。
static NSString *LCTopSignature90(UIWindow *win) {
    UIViewController *vc = win.rootViewController;
    NSMutableString *sig = [NSMutableString stringWithString:
        vc ? NSStringFromClass(vc.class) : @"-"];
    if ([vc isKindOfClass:UINavigationController.class])
        [sig appendFormat:@"/nav%lu",
         (unsigned long)((UINavigationController *)vc).viewControllers.count];
    UIViewController *presented = vc.presentedViewController;
    if (presented) [sig appendFormat:@"/p:%@", NSStringFromClass(presented.class)];
    if (vc.childViewControllers.count)
        [sig appendFormat:@"/child%lu", (unsigned long)vc.childViewControllers.count];
    return sig;
}
// mac149 返回真执行数:旧版进分支就置fired,targets取不到也算补发,
// 假阳性空转还堵死a11y/replay后路(23下实锤)。0执行必须走后路记no-fire。
static __attribute__((unused)) NSInteger LCFireTapTargets90(UIGestureRecognizer *gr) {
    NSInteger executed95 = 0;
    NSArray *targets = nil;
    @try { targets = [gr valueForKey:@"_targets"]; } @catch (NSException *e) { targets = nil; }
    for (id t in targets) {
        id target = nil;
        SEL action = NULL;
        @try {
            target = [t valueForKey:@"_target"];
            id actionVal = [t valueForKey:@"_action"];
            if ([actionVal isKindOfClass:NSString.class])
                action = NSSelectorFromString(actionVal);
            else if ([actionVal isKindOfClass:NSValue.class])
                action = (SEL)[actionVal pointerValue];
        } @catch (NSException *e) { target = nil; action = NULL; }
        if (target && action && [target respondsToSelector:action]) {
            NSString *line = [NSString stringWithFormat:
                @"mac149 probe search-fallback fire target=%@ action=%@",
                NSStringFromClass([target class]), NSStringFromSelector(action)];
            LCGuestLogWrite(line, line);
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
            [target performSelector:action withObject:gr];
#pragma clang diagnostic pop
            executed95++;
        }
    }
    return executed95;
}
static void LCRecognizeEvidence(NSString *kind, NSString *detail);
// mac149 文件模态让行:客体弹文件选择器时往共享区举旗(时间戳),
// 宿主全窗手势(edgePan/windowTap/bodyFront)看见新鲜旗(<45s)就
// shouldBegin/shouldReceiveTouch 让行,不跟系统远程视图抢触摸;
// 客体每15s续旗,选择器关/客体被杀旗过期自动恢复,不卡死已过功能。
static NSTimer *LCModalPickerTimer108 = nil;
// mac149 本进程模态在场标记:sendEvent私货摘除只认它,不读共享区
// (共享旗是给宿主的,残留旗误让行实锤过);举旗/降旗同步置位。
static BOOL LCModalPickerActive108 = NO;
static __weak UIViewController *LCModalPickerCurrent110 = nil;
static NSInteger LCModalPickerGen110 = 0;
static void LCModalPickerFlag108(BOOL on, NSString *why) {
    LCModalPickerActive108 = on;
    NSUserDefaults *d = NSUserDefaults.lcSharedDefaults;
    if (!d) return;
    if (on) {
        [d setDouble:[NSDate date].timeIntervalSince1970
              forKey:@"LCGuestModalPicker108At"];
        // mac149 举旗带包名:宿主几何归一只放大举旗客体那扇窗,
        // 不误放大其他窗。关窗同删,残留靠时间戳新鲜度兜底。
        [d setObject:[[NSBundle mainBundle] bundleIdentifier] ?: @""
              forKey:@"LCGuestModalPicker109Bundle"];
    } else {
        [d removeObjectForKey:@"LCGuestModalPicker108At"];
        [d removeObjectForKey:@"LCGuestModalPicker109Bundle"];
    }
    [d synchronize];
    NSString *line = [NSString stringWithFormat:
        @"mac149 probe modal-yield flag=%d why=%@", on ? 1 : 0, why ?: @"-"];
    LCGuestLogWrite(line, line);
    LCRecognizeEvidence(@"modal-yield", line);
}
static void LCModalPickerArm108(UIViewController *picker) {
    // mac149 旗认实例+代次:新picker接管旗,旧dismiss不得误降。
    LCModalPickerCurrent110 = picker;
    LCModalPickerGen110++;
    [LCModalPickerTimer108 invalidate];
    __weak UIViewController *weakPicker = picker;
    LCModalPickerTimer108 = [NSTimer
        scheduledTimerWithTimeInterval:15.0 repeats:YES
        block:^(NSTimer *t) {
            UIViewController *p = weakPicker;
            if (p && (p.presentingViewController || p.view.window))
                LCModalPickerFlag108(YES, @"refresh");
            else {
                [t invalidate];
                if (LCModalPickerTimer108 == t) LCModalPickerTimer108 = nil;
                LCModalPickerFlag108(NO, @"picker-gone");
            }
        }];
}
static NSInteger LCRouteDispatchCount105 = 0; // mac149 派发计数
BOOL canAppOpenItself(NSURL *url);
BOOL shouldRedirectOpenURLToHost(NSURL *url);
// mac149 搜索只记账不补发:mac95实锤targets在但action读不到,补发/
// a11y/replay全是猜,还会双跳风险。改记手势状态变化点(0.45/1.2秒)、
// responder链、顶层签名,分清识别器没识别、handler没进、导航没提交。
static void LCSearchStateProbe96(UIView *h, UIWindow *w, NSString *when, NSString *before) {
    NSMutableString *grs = [NSMutableString string];
    UIView *v = h;
    for (int depth = 0; v && depth < 8; v = v.superview, depth++) {
        for (UIGestureRecognizer *gr in v.gestureRecognizers) {
            NSArray *tg = nil;
            @try { tg = [gr valueForKey:@"_targets"]; } @catch (NSException *e) {}
            NSMutableString *tgCls = [NSMutableString string];
            for (id t in tg) {
                id tgt = nil;
                @try { tgt = [t valueForKey:@"_target"]; } @catch (NSException *e) {}
                [tgCls appendFormat:@"%@,", tgt ? NSStringFromClass([tgt class]) : @"-"];
            }
            [grs appendFormat:@"%@/%@ state=%ld enabled=%d targets=%lu[%@] delegate=%@ cancels=%d delaysB=%d delaysE=%d; ",
             NSStringFromClass(v.class), NSStringFromClass(gr.class),
             (long)gr.state, gr.enabled ? 1 : 0, (unsigned long)tg.count, tgCls,
             gr.delegate ? NSStringFromClass([gr.delegate class]) : @"-",
             gr.cancelsTouchesInView ? 1 : 0,
             gr.delaysTouchesBegan ? 1 : 0, gr.delaysTouchesEnded ? 1 : 0];
        }
    }
    NSMutableString *resp = [NSMutableString string];
    UIResponder *r = h;
    for (int d = 0; r && d < 12; r = r.nextResponder, d++)
        [resp appendFormat:@"%@>", NSStringFromClass(r.class)];
    NSString *line = [NSString stringWithFormat:
        @"mac149 probe search-state when=%@ hit=%@ before=%@ top=%@ grs=[%@] responder=%@",
        when, NSStringFromClass(h.class), before, LCTopSignature90(w), grs, resp];
    LCGuestLogWrite(line, line);
    LCRecognizeEvidence(@"search-state", line);
}

// mac149 窗口层级/key/QuickPanel探针:mac98实锤DIQPNoKeyWindow非key窗
// 50秒接管覆盖区触摸、滑不了点不了,但面板何时出现/消失/key何时
// 易主全无账。key通知+present/dismiss/触摸began时快照全窗签名,
// 只记变化(diff),QuickPanel在场翻转单记。只读不改窗。
static NSTimeInterval LCLastSearchTouch99 = 0;
static void LCWindowSnapshot99(NSString *reason) {
    NSMutableString *sig = [NSMutableString string];
    BOOL qp99 = NO;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *win in ((UIWindowScene *)scene).windows) {
            NSString *wc = NSStringFromClass(win.class);
            NSString *top = LCTopSignature90(win);
            if ([wc containsString:@"QuickPanel"] || [wc containsString:@"DIQP"] ||
                [top containsString:@"QuickPanel"]) qp99 = YES;
            [sig appendFormat:@"[%@ lvl=%.0f key=%d hidden=%d %.0fx%.0f top=%@]",
             wc, win.windowLevel, win.isKeyWindow ? 1 : 0, win.hidden ? 1 : 0,
             win.bounds.size.width, win.bounds.size.height, top];
        }
    }
    static NSString *lastSig99 = nil;
    static BOOL lastQP99 = NO;
    if (lastSig99 && [lastSig99 isEqualToString:sig]) return;
    NSString *line = [NSString stringWithFormat:
        @"mac149 probe window-hierarchy reason=%@ quickpanel=%d wins=%@",
        reason, qp99 ? 1 : 0, sig.length ? sig : @"-"];
    LCGuestLogWrite(line, line);
    LCRecognizeEvidence(@"window-hierarchy", line);
    if (qp99 != lastQP99) {
        NSString *qline = [NSString stringWithFormat:
            @"mac149 probe quickpanel-%@ reason=%@ wins=%@",
            qp99 ? @"appear" : @"disappear", reason, sig.length ? sig : @"-"];
        LCGuestLogWrite(qline, qline);
        LCRecognizeEvidence(qp99 ? @"quickpanel-appear" : @"quickpanel-disappear", qline);
        lastQP99 = qp99;
    }
    lastSig99 = [sig copy];
}
// mac149 search handler/导航提交探针:mac98手势state动了(state1/2)
// 页面没跳,handler入口无账。handler是客体私有方法钩不到,改记
// 导航提交面:push/setViewControllers/present/dismiss/viewDidAppear,
// 搜索触摸后2秒内或Search类名才记,分清handler没进导航还是
// 导航提交了页面没可见。只记不改导航。
static void LCNavProbe99(NSString *what, NSString *cls) {
    NSTimeInterval now = [NSDate date].timeIntervalSince1970;
    BOOL searchish = [cls containsString:@"Search"] || [cls containsString:@"search"];
    if (!searchish) return; // mac149 普通导航不刷屏,只记Search类
    NSString *line = [NSString stringWithFormat:
        @"mac149 probe nav-commit what=%@ vc=%@ sinceSearchTouch=%.2f",
        what, cls, LCLastSearchTouch99 ? now - LCLastSearchTouch99 : -1.0];
    LCGuestLogWrite(line, line);
    LCRecognizeEvidence(@"nav-commit", line);
}
// mac149 search handler入口深挖:mac149实锤13下真命中入口、手势
// state1/2识别了、nav-commit无Search类VC,断点在handler入口。
// handler私有方法名未知钩不到,先运行时自省:入口视图/祖先/识别器/
// targets逐个记类链、疑似handler方法名(关键词过滤)、成员变量
// 名+类型+对象类,下轮按真名钩入口。只读自省不调用不改行为,
// 10秒节流防刷屏。
static void LCSearchHandlerDump100(UIView *hit) {
    static NSTimeInterval lastDump100 = 0;
    NSTimeInterval now100 = [NSDate date].timeIntervalSince1970;
    if (now100 - lastDump100 < 10.0) return;
    lastDump100 = now100;
    NSMutableArray *objs100 = [NSMutableArray array];
    NSMutableSet *seen100 = [NSMutableSet set];
    void (^addObj100)(id) = ^(id o) {
        if (!o) return;
        NSValue *ptr = [NSValue valueWithPointer:(__bridge void *)o];
        if ([seen100 containsObject:ptr]) return;
        [seen100 addObject:ptr];
        [objs100 addObject:o];
    };
    UIView *v100 = hit;
    for (int d = 0; v100 && d < 5; v100 = v100.superview, d++) {
        addObj100(v100);
        for (UIGestureRecognizer *gr in v100.gestureRecognizers) {
            addObj100(gr);
            NSArray *tg = nil;
            @try { tg = [gr valueForKey:@"_targets"]; } @catch (NSException *e) {}
            for (id t in tg) {
                NSString *wline = [NSString stringWithFormat:
                    @"mac149 probe search-handler targetwrap cls=%@ desc=%.220@",
                    NSStringFromClass([t class]), [t description]];
                LCGuestLogWrite(wline, wline);
                LCRecognizeEvidence(@"search-handler", wline);
                id tgt = nil;
                @try { tgt = [t valueForKey:@"_target"]; } @catch (NSException *e) {}
                addObj100(tgt);
            }
            for (NSString *k in @[@"_failureRequirements", @"_dependentRecognizers"]) {
                id dep = nil;
                @try { dep = [gr valueForKey:k]; } @catch (NSException *e) {}
                if (dep) {
                    NSString *dline = [NSString stringWithFormat:
                        @"mac149 probe search-handler gr=%@ %@=%@",
                        NSStringFromClass(gr.class), k, dep];
                    LCGuestLogWrite(dline, dline);
                    LCRecognizeEvidence(@"search-handler", dline);
                }
            }
        }
    }
    NSArray *keys100 = @[@"search", @"tap", @"click", @"press", @"handle",
        @"action", @"entrance", @"open", @"route", @"jump", @"trigger",
        @"invoke", @"block", @"didselect", @"gesture"];
    for (id obj in objs100) {
        NSMutableString *chain = [NSMutableString string];
        NSMutableString *methods = [NSMutableString string];
        NSMutableString *ivars = [NSMutableString string];
        int mCount = 0, iCount = 0;
        for (Class c = [obj class]; c && c != NSObject.class;
             c = class_getSuperclass(c)) {
            NSString *cn = NSStringFromClass(c);
            [chain appendFormat:@"%@>", cn];
            if ([cn hasPrefix:@"UI"] || [cn hasPrefix:@"NS"] ||
                [cn hasPrefix:@"_"]) break;
            unsigned mc = 0;
            Method *ml = class_copyMethodList(c, &mc);
            for (unsigned i = 0; i < mc && mCount < 60; i++) {
                NSString *sel = NSStringFromSelector(method_getName(ml[i]));
                NSString *low = sel.lowercaseString;
                for (NSString *k in keys100) {
                    if ([low containsString:k]) {
                        [methods appendFormat:@"%@.%@,", cn, sel];
                        mCount++;
                        break;
                    }
                }
            }
            if (ml) free(ml);
            unsigned ic = 0;
            Ivar *il = class_copyIvarList(c, &ic);
            for (unsigned i = 0; i < ic && iCount < 80; i++) {
                const char *nm = ivar_getName(il[i]);
                const char *tp = ivar_getTypeEncoding(il[i]);
                if (!nm) continue;
                NSString *name = [NSString stringWithUTF8String:nm];
                NSString *type = tp ? [NSString stringWithUTF8String:tp] : @"?";
                NSString *valCls = @"";
                if ([type hasPrefix:@"@"]) {
                    @try {
                        id val = [obj valueForKey:name];
                        if (val) valCls = [NSString stringWithFormat:@"=%@",
                            NSStringFromClass([val class])];
                    } @catch (NSException *e) {}
                }
                [ivars appendFormat:@"%@.%@:%@%@,", cn, name, type, valCls];
                iCount++;
            }
            if (il) free(il);
        }
        NSString *line = [NSString stringWithFormat:
            @"mac149 probe search-handler obj=%@ chain=%@ methods=[%@] ivars=[%@]",
            NSStringFromClass([obj class]), chain, methods, ivars];
        LCGuestLogWrite(line, line);
        LCRecognizeEvidence(@"search-handler", line);
    }
}

// mac149 按真名钩入口出口跳转链:mac100自省实锤真handler
// onDiscoverButtonClicked:->AWEHPTopBarSearchEntranceController,
// 跳转链jumpToSearchWithSearchWord:ges:fromCaption:/
// _generateSearchURLWithParams:fromCaption:/管控门
// p_shouldHideSearchEntranceForCurrentTopTab。入口进没进、
// BOOL门值、_searchEntryContext是否nil、jump/URL走到哪层,
// 一次定层。只记不改行为,原样调原实现。类可能晚注册,
// 构造期+搜索触摸时重试安装,装上只装一次。
static NSString *LCSearchGateDump101(id obj) {
    NSMutableString *out = [NSMutableString string];
    for (Class c = [obj class]; c && c != NSObject.class;
         c = class_getSuperclass(c)) {
        NSString *cn = NSStringFromClass(c);
        if ([cn hasPrefix:@"UI"] || [cn hasPrefix:@"NS"] ||
            [cn hasPrefix:@"_"]) break;
        unsigned ic = 0;
        Ivar *il = class_copyIvarList(c, &ic);
        for (unsigned i = 0; i < ic; i++) {
            const char *nm = ivar_getName(il[i]);
            const char *tp = ivar_getTypeEncoding(il[i]);
            if (!nm || !tp) continue;
            NSString *name = [NSString stringWithUTF8String:nm];
            ptrdiff_t off = ivar_getOffset(il[i]);
            if (tp[0] == 'B' || tp[0] == 'c') {
                BOOL v = *(BOOL *)((char *)(__bridge void *)obj + off);
                [out appendFormat:@"%@=%d,", name, v ? 1 : 0];
            } else if (tp[0] == '@') {
                NSString *low = name.lowercaseString;
                if (![low containsString:@"search"] &&
                    ![low containsString:@"context"] &&
                    ![low containsString:@"entrance"]) continue;
                id v = object_getIvar(obj, il[i]);
                [out appendFormat:@"%@=%@,", name,
                 v ? NSStringFromClass([v class]) : @"nil"];
            }
        }
        if (il) free(il);
    }
    return out.length ? out : @"-";
}

// mac149 搜索导航链快照:单任务通/多任务final吞,差异只剩托管scene
// 身份。final-enter时快照整条链只记账不改行为:手势窗/key窗/rootVC/
// 顶层/nav是否nil/scene原始状态/context字段/带router-nav方法清单。
// 分三行写防单行截断;单多同口径逐字段比,差的字段就是门。
static NSString *LCNav130ObjDump(id obj, NSUInteger cap) {
    if (!obj) return @"nil";
    NSMutableString *out = [NSMutableString stringWithFormat:@"%@[",
        NSStringFromClass([obj class])];
    for (Class c = [obj class]; c && c != NSObject.class;
         c = class_getSuperclass(c)) {
        NSString *cn = NSStringFromClass(c);
        if ([cn hasPrefix:@"UI"] || [cn hasPrefix:@"NS"] ||
            [cn hasPrefix:@"_"]) break;
        unsigned ic = 0; Ivar *il = class_copyIvarList(c, &ic);
        for (unsigned i = 0; i < ic && out.length < cap; i++) {
            const char *nm = ivar_getName(il[i]);
            const char *tp = ivar_getTypeEncoding(il[i]);
            if (!nm || !tp) continue;
            NSString *name = [NSString stringWithUTF8String:nm];
            ptrdiff_t off = ivar_getOffset(il[i]);
            if (tp[0] == 'B' || tp[0] == 'c') {
                BOOL v = *(BOOL *)((char *)(__bridge void *)obj + off);
                [out appendFormat:@"%@=%d,", name, v ? 1 : 0];
            } else if (tp[0] == 'q' || tp[0] == 'Q' || tp[0] == 'i' ||
                       tp[0] == 'I' || tp[0] == 'l' || tp[0] == 'L') {
                long long v = *(long long *)((char *)(__bridge void *)obj + off);
                [out appendFormat:@"%@=%lld,", name, v];
            } else if (tp[0] == '@') {
                id v = nil;
                @try { v = object_getIvar(obj, il[i]); } @catch (NSException *e) {}
                [out appendFormat:@"%@=%@,", name,
                 v ? NSStringFromClass([v class]) : @"nil"];
            }
        }
        if (il) free(il);
        if (out.length >= cap) break;
    }
    [out appendString:@"]"];
    return out;
}
static id LCNav130IvarObj(id obj, NSString *want) {
    for (Class c = [obj class]; c && c != NSObject.class;
         c = class_getSuperclass(c)) {
        unsigned ic = 0; Ivar *il = class_copyIvarList(c, &ic);
        id found = nil;
        for (unsigned i = 0; i < ic; i++) {
            const char *nm = ivar_getName(il[i]);
            const char *tp = ivar_getTypeEncoding(il[i]);
            if (!nm || !tp || tp[0] != '@') continue;
            if ([[NSString stringWithUTF8String:nm] isEqualToString:want]) {
                @try { found = object_getIvar(obj, il[i]); }
                @catch (NSException *e) {}
                break;
            }
        }
        if (il) free(il);
        if (found) return found;
    }
    return nil;
}

// mac149 深快照+三候选对照:mac116实锤navi活着、context字典空,
// 且fix把resolve返回的NSDictionary喂setContext:污染后续轮次。
// 本轮删污染喂法,resolve三候选(selTop/respVC/selVC)对照记账,
// 任一非空才合并进现有context字典;补可见性账(part=vis)。
static NSString *LCNav130Enc(id obj, SEL sel) {
    if (!obj || !sel) return @"";
    Method m = class_getInstanceMethod([obj class], sel);
    if (!m) return @"";
    const char *e = method_getTypeEncoding(m);
    if (!e) return @"";
    NSMutableString *out = [NSMutableString string];
    for (const char *c = e; *c; c++) {
        if (*c == '"') { while (*++c && *c != '"') {} if (!*c) break; continue; }
        if (isdigit((unsigned char)*c)) continue;
        [out appendFormat:@"%c", *c];
    }
    return out;
}
static id LCNav130CallObj(id obj, SEL sel) {
    if (![LCNav130Enc(obj, sel) isEqualToString:@"@@:"]) return nil;
    IMP imp = [obj methodForSelector:sel];
    return imp ? ((id (*)(id, SEL))imp)(obj, sel) : nil;
}
static BOOL LCNav130BoolIvar(id obj, NSString *want, BOOL *found) {
    *found = NO;
    for (Class c = [obj class]; c && c != NSObject.class;
         c = class_getSuperclass(c)) {
        unsigned ic = 0; Ivar *il = class_copyIvarList(c, &ic);
        for (unsigned i = 0; i < ic; i++) {
            const char *nm = ivar_getName(il[i]);
            const char *tp = ivar_getTypeEncoding(il[i]);
            if (!nm || !tp || (tp[0] != 'B' && tp[0] != 'c')) continue;
            if ([[NSString stringWithUTF8String:nm] isEqualToString:want]) {
                *found = YES;
                BOOL v = *(BOOL *)((char *)(__bridge void *)obj +
                                   ivar_getOffset(il[i]));
                if (il) free(il);
                return v;
            }
        }
        if (il) free(il);
    }
    return NO;
}
static NSString *LCNav130NavDesc(id nav) {
    if (!nav) return @"nil";
    if ([nav isKindOfClass:UINavigationController.class]) {
        UINavigationController *n = nav;
        return [NSString stringWithFormat:@"%@(stack=%lu top=%@ vis=%@)",
            NSStringFromClass([nav class]),
            (unsigned long)n.viewControllers.count,
            n.topViewController ? NSStringFromClass(n.topViewController.class) : @"nil",
            n.visibleViewController ? NSStringFromClass(n.visibleViewController.class) : @"nil"];
    }
    return NSStringFromClass([nav class]);
}
static NSString *LCNav130Rect(CGRect r) {
    return [NSString stringWithFormat:@"%.0f,%.0f,%.0fx%.0f",
        r.origin.x, r.origin.y, r.size.width, r.size.height];
}
static NSString *LCNav130Insets(UIEdgeInsets e) {
    return [NSString stringWithFormat:@"t%.0f l%.0f b%.0f r%.0f",
        e.top, e.left, e.bottom, e.right];
}
// mac149 safeArea定点补:mac118单/多diff唯一字段差是托管多任务
// window safeArea清零(单任务t62 b34/statusBarH54,多任务全0),
// 其余win/deep/vis/handle/context逐字段全同。只在final原实现
// 执行瞬间武装:UIView safeAreaInsets读数按单任务实测合成
// top62/bottom34(按view在window内几何折算,不给不贴边view乱塞),
// final退出立刻解除。平时/单任务(window insets非零)/横屏一律
// 原样返回,布局不重排、statusBarH不动,一次只改一个变量分功劳。
// mac149 safe武装整套已撤(Arm/Disarm/合成钩全删):mac120武装
// +真重布局照吞、mac127自推绕开final勾对搜索页,武装只剩
// 点搜索顶栏跳18pt+解除再跳回的副作用。快照探针代码保留
// 编译但final不再调用,armed账恒0。
static BOOL LCSafe130Armed = NO;
static BOOL LCSafe130Raw = NO;
static UIViewController *LCNav130SelTop(void) {
    UIWindow *kw = nil;
    for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
        if (![sc isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *w in ((UIWindowScene *)sc).windows)
            if (w.isKeyWindow) { kw = w; break; }
        if (kw) break;
    }
    UIViewController *root = kw.rootViewController;
    UIViewController *sel = [root isKindOfClass:UITabBarController.class]
        ? ((UITabBarController *)root).selectedViewController : root;
    if ([sel isKindOfClass:UINavigationController.class])
        return ((UINavigationController *)sel).topViewController;
    return sel.navigationController
        ? sel.navigationController.topViewController : sel;
}
static void LCNav130InstallNaviHooks(id navi);
static void LCSearchNavDeep130(id ctrl, id ges, UIView *gesView,
                               UIViewController *rootVC, id ctx, BOOL half) {
    @try {
        SEL naviSel = NSSelectorFromString(@"naviController");
        id navi = LCNav130CallObj(ctrl, naviSel);
        LCNav130InstallNaviHooks(navi); // mac149 final原实现前装push/present记账
        UIViewController *selVC = nil;
        if ([rootVC isKindOfClass:UITabBarController.class])
            selVC = ((UITabBarController *)rootVC).selectedViewController;
        UINavigationController *selNav = nil;
        UIViewController *selTop = nil;
        if ([selVC isKindOfClass:UINavigationController.class]) {
            selNav = (UINavigationController *)selVC;
            selTop = selNav.topViewController;
        } else if (selVC) {
            selNav = selVC.navigationController;
            selTop = selNav ? selNav.topViewController : selVC;
        }
        NSMutableString *chain = [NSMutableString string];
        UIViewController *respVC = nil;
        UIResponder *r = gesView;
        for (int i = 0; r && i < 14; i++) {
            if (chain.length < 500)
                [chain appendFormat:@"%@>", NSStringFromClass(r.class)];
            if (!respVC && [r isKindOfClass:UIViewController.class])
                respVC = (UIViewController *)r;
            r = r.nextResponder;
        }
        id dict = ctx ? LCNav130IvarObj(ctx, @"_dictionary") : nil;
        NSUInteger dictCount = [dict isKindOfClass:NSDictionary.class]
            ? ((NSDictionary *)dict).count : 0;
        NSString *dictKeys = @"";
        if ([dict isKindOfClass:NSDictionary.class] && dictCount > 0) {
            NSArray *keys = [[(NSDictionary *)dict allKeys]
                sortedArrayUsingSelector:@selector(compare:)];
            dictKeys = [[keys componentsJoinedByString:@","]
                substringToIndex:MIN((NSUInteger)400,
                    [[keys componentsJoinedByString:@","] length])];
        }
        BOOL hasUpdFound = NO;
        BOOL hasUpd = LCNav130BoolIvar(ctrl, @"_hasUpdatedContext",
                                       &hasUpdFound);
        SEL resolveSel = NSSelectorFromString(
            @"_resolvePageContextWithFeedVC:isHalfScreen:extraLogParams:");
        NSString *line = [NSString stringWithFormat:
            @"mac149 probe search-nav130 part=deep naviEnc=%@ navi=%@ selVC=%@ selNav=%@ selTop=%@ respVC=%@ respNav=%@ chain=%@ ctxCls=%@ dictCls=%@ dictCount=%lu dictKeys=[%@] hasUpdated=%d/%d resolveEnc=%@ setCtxEnc=%@",
            LCNav130Enc(ctrl, naviSel), LCNav130NavDesc(navi),
            selVC ? NSStringFromClass(selVC.class) : @"nil",
            LCNav130NavDesc(selNav),
            selTop ? NSStringFromClass(selTop.class) : @"nil",
            respVC ? NSStringFromClass(respVC.class) : @"nil",
            LCNav130NavDesc(respVC.navigationController), chain,
            ctx ? NSStringFromClass([ctx class]) : @"nil",
            dict ? NSStringFromClass([dict class]) : @"nil",
            (unsigned long)dictCount, dictKeys,
            hasUpd ? 1 : 0, hasUpdFound ? 1 : 0,
            LCNav130Enc(ctrl, resolveSel),
            LCNav130Enc(ctrl, NSSelectorFromString(@"setContext:"))];
        LCGuestLogWrite(line, line);
        LCRecognizeEvidence(@"search-nav130", line);
        // mac149 可见性账:navi/feedRoot/入口view的window与可见状态,
        // tab选中下标、navi presented/transition、feedRoot子VC类名。
        {
            UIViewController *naviVC = [navi isKindOfClass:UIViewController.class]
                ? (UIViewController *)navi : nil;
            NSMutableString *kids = [NSMutableString string];
            for (UIViewController *k in selTop.childViewControllers) {
                if (kids.length < 300)
                    [kids appendFormat:@"%@,", NSStringFromClass(k.class)];
            }
            NSString *vis = [NSString stringWithFormat:
                @"mac149 probe search-nav130 part=vis naviWin=%@ naviWinKey=%d naviLoaded=%d naviHidden=%d naviAlpha=%.2f feedWin=%@ feedLoaded=%d feedHidden=%d feedAlpha=%.2f gesWin=%@ gesHidden=%d gesAlpha=%.2f tabIdx=%ld naviPresented=%@ naviTrans=%d feedKids=[%@] selTopPresented=%@",
                naviVC.viewIfLoaded.window ? NSStringFromClass(naviVC.viewIfLoaded.window.class) : @"nil",
                naviVC.viewIfLoaded.window.isKeyWindow ? 1 : 0,
                naviVC.isViewLoaded ? 1 : 0,
                naviVC.viewIfLoaded.hidden ? 1 : 0,
                naviVC.viewIfLoaded ? naviVC.viewIfLoaded.alpha : -1.0,
                selTop.viewIfLoaded.window ? NSStringFromClass(selTop.viewIfLoaded.window.class) : @"nil",
                selTop.isViewLoaded ? 1 : 0,
                selTop.viewIfLoaded.hidden ? 1 : 0,
                selTop.viewIfLoaded ? selTop.viewIfLoaded.alpha : -1.0,
                gesView.window ? NSStringFromClass(gesView.window.class) : @"nil",
                gesView.hidden ? 1 : 0, gesView.alpha,
                [rootVC isKindOfClass:UITabBarController.class]
                    ? (long)((UITabBarController *)rootVC).selectedIndex : -1L,
                naviVC.presentedViewController
                    ? NSStringFromClass(naviVC.presentedViewController.class) : @"nil",
                naviVC.transitionCoordinator ? 1 : 0, kids,
                selTop.presentedViewController
                    ? NSStringFromClass(selTop.presentedViewController.class) : @"nil"];
            LCGuestLogWrite(vis, vis);
            LCRecognizeEvidence(@"search-nav130", vis);
        }

        // mac149 几何/身份账:触摸落点y多任务62/68/77单任务94/87,
        // 专盯安全区/坐标身份这一层,单多同口径。
        {
            UIWindow *gwin = gesView.window;
            UIViewController *naviVC2 = [navi isKindOfClass:UIViewController.class]
                ? (UIViewController *)navi : nil;
            UIView *naviView = naviVC2.viewIfLoaded;
            UIView *feedView = selTop.viewIfLoaded;
            UITraitCollection *tc = gesView.traitCollection;
            CGPoint locView = CGPointMake(-1, -1), locWin = CGPointMake(-1, -1);
            if ([ges isKindOfClass:UIGestureRecognizer.class]) {
                locView = [(UIGestureRecognizer *)ges locationInView:gesView];
                locWin = [(UIGestureRecognizer *)ges locationInView:nil];
            }
            CGFloat sbH = -1;
            if (gwin.windowScene.statusBarManager)
                sbH = gwin.windowScene.statusBarManager.statusBarFrame.size.height;
            // mac149 武装已提前到handler,geo的gesSafe/winSafe读raw
            // 原值保与mac118/119同口径,另记武装后winSafeArmed。
            LCSafe130Raw = YES;
            UIEdgeInsets gesSafeRaw130 = gesView.safeAreaInsets;
            UIEdgeInsets winSafeRaw130 = gwin.safeAreaInsets;
            LCSafe130Raw = NO;
            UIEdgeInsets winSafeArmed130 = gwin.safeAreaInsets;
            NSString *geo = [NSString stringWithFormat:
                @"mac149 probe search-nav130 part=geo gesFrame=%@ gesBounds=%@ gesWinRect=%@ gesSafe=[%@] winFrame=%@ winBounds=%@ winSafe=[%@] naviFrame=%@ naviWinRect=%@ feedFrame=%@ feedWinRect=%@ rootFrame=%@ traitH=%ld traitV=%ld scale=%.1f idiom=%ld locView=%.0f,%.0f locWin=%.0f,%.0f screen=%@ statusBarH=%.0f winSafeArmed=[%@] armed=%d",
                LCNav130Rect(gesView.frame), LCNav130Rect(gesView.bounds),
                LCNav130Rect([gesView convertRect:gesView.bounds toView:nil]),
                LCNav130Insets(gesSafeRaw130),
                LCNav130Rect(gwin.frame), LCNav130Rect(gwin.bounds),
                LCNav130Insets(winSafeRaw130),
                LCNav130Rect(naviView.frame),
                LCNav130Rect([naviView convertRect:naviView.bounds toView:nil]),
                LCNav130Rect(feedView.frame),
                LCNav130Rect([feedView convertRect:feedView.bounds toView:nil]),
                LCNav130Rect(rootVC.viewIfLoaded.frame),
                (long)tc.horizontalSizeClass, (long)tc.verticalSizeClass,
                tc.displayScale, (long)tc.userInterfaceIdiom,
                locView.x, locView.y, locWin.x, locWin.y,
                LCNav130Rect(UIScreen.mainScreen.bounds), sbH,
                LCNav130Insets(winSafeArmed130),
                LCSafe130Armed ? 1 : 0];
            LCGuestLogWrite(geo, geo);
            LCRecognizeEvidence(@"search-nav130", geo);
        }
        // mac149 身份层账:safeArea清零只是托管scene身份的可见标记,
        // 补statusBarManager/additionalSafeAreaInsets/safeAreaLayoutGuide/
        // 顶栏容器frame,与单任务同口径找下一个字段差。只记不改。
        {
            UIWindow *gwin2 = gesView.window;
            UIViewController *naviVC3 = [navi isKindOfClass:UIViewController.class]
                ? (UIViewController *)navi : nil;
            UIView *sup1 = gesView.superview;
            UIView *sup2 = sup1.superview;
            id sbMgr130 = gwin2.windowScene.statusBarManager;
            NSString *ident130 = [NSString stringWithFormat:
                @"mac149 probe search-nav130 part=ident130 sbMgr=%@ sbFrame=%@ sbHidden=%d sbHook=removed130 addSafeNavi=[%@] addSafeFeed=[%@] addSafeRoot=[%@] guideGes=%@ guideNavi=%@ guideFeed=%@ guideRoot=%@ sup1=%@ sup1WinRect=%@ sup2=%@ sup2WinRect=%@ armed=%d",
                sbMgr130
                    ? NSStringFromClass([sbMgr130 class]) : @"nil",
                LCNav130Rect(gwin2.windowScene.statusBarManager.statusBarFrame),
                gwin2.windowScene.statusBarManager.isStatusBarHidden ? 1 : 0,
                LCNav130Insets(naviVC3.additionalSafeAreaInsets),
                LCNav130Insets(selTop.additionalSafeAreaInsets),
                LCNav130Insets(rootVC.additionalSafeAreaInsets),
                LCNav130Rect(gesView.safeAreaLayoutGuide.layoutFrame),
                LCNav130Rect(naviVC3.viewIfLoaded.safeAreaLayoutGuide.layoutFrame),
                LCNav130Rect(selTop.viewIfLoaded.safeAreaLayoutGuide.layoutFrame),
                LCNav130Rect(rootVC.viewIfLoaded.safeAreaLayoutGuide.layoutFrame),
                sup1 ? NSStringFromClass(sup1.class) : @"nil",
                LCNav130Rect([sup1 convertRect:sup1.bounds toView:nil]),
                sup2 ? NSStringFromClass(sup2.class) : @"nil",
                LCNav130Rect([sup2 convertRect:sup2.bounds toView:nil]),
                LCSafe130Armed ? 1 : 0];
            LCGuestLogWrite(ident130, ident130);
            LCRecognizeEvidence(@"search-nav130", ident130);
        }
        // mac149 scene几何身份账:SB合成路已撤,托管差异还剩scene
        // 身份层。只记账不改行为,与单任务同口径找下一个字段差:
        // interfaceOrientation/coordinateSpace/effectiveGeometry/
        // activationState/traitCollection/sizeRestrictions/session。
        {
            UIWindowScene *ws130 = gesView.window.windowScene;
            UIScreen *scr130 = ws130.screen;
            UITraitCollection *stc130 = ws130.traitCollection;
            NSString *eff130 = @"na";
            if (@available(iOS 16.0, *)) {
                if ([ws130 respondsToSelector:@selector(effectiveGeometry)]) {
                    UIWindowSceneGeometry *geo130 = ws130.effectiveGeometry;
                    if (geo130) {
                        eff130 = [NSString stringWithFormat:@"%@/ori%ld",
                            LCNav130Rect(geo130.coordinateSpace.bounds),
                            (long)geo130.interfaceOrientation];
                    }
                }
            }
            UISceneSizeRestrictions *sr130 = ws130.sizeRestrictions;
            NSString *scene130 = [NSString stringWithFormat:
                @"mac149 probe search-nav130 part=scene130 sceneCls=%@ actState=%ld ori=%ld coordBounds=%@ effGeo=%@ traitH=%ld traitV=%ld traitScale=%.1f idiom=%ld uiStyle=%ld layoutDir=%ld screen=%@ scrScale=%.1f scrNative=%@ sizeMin=%.0fx%.0f sizeMax=%.0fx%.0f fullScreen=%d winCount=%lu keyWin=%@ delegate=%@ sessionRole=%@ configName=%@ sbFrame=%@ sbHidden=%d",
                ws130 ? NSStringFromClass(ws130.class) : @"nil",
                ws130 ? (long)ws130.activationState : -1L,
                ws130 ? (long)ws130.interfaceOrientation : -1L,
                LCNav130Rect(ws130.coordinateSpace.bounds),
                eff130,
                (long)stc130.horizontalSizeClass,
                (long)stc130.verticalSizeClass,
                stc130.displayScale, (long)stc130.userInterfaceIdiom,
                (long)stc130.userInterfaceStyle,
                (long)stc130.layoutDirection,
                LCNav130Rect(scr130.bounds), scr130.scale,
                LCNav130Rect(scr130.nativeBounds),
                sr130.minimumSize.width, sr130.minimumSize.height,
                sr130.maximumSize.width, sr130.maximumSize.height,
                sr130.allowsFullScreen ? 1 : 0,
                (unsigned long)ws130.windows.count,
                ws130.keyWindow
                    ? NSStringFromClass(ws130.keyWindow.class) : @"nil",
                ws130.delegate
                    ? NSStringFromClass([ws130.delegate class]) : @"nil",
                ws130.session.configuration.role ?: @"nil",
                ws130.session.configuration.name ?: @"nil",
                LCNav130Rect(ws130.statusBarManager.statusBarFrame),
                ws130.statusBarManager.isStatusBarHidden ? 1 : 0];
            LCGuestLogWrite(scene130, scene130);
            LCRecognizeEvidence(@"search-nav130", scene130);
        }
        // mac149 删context合并:mac117轮A/B鉴别实锤字典6键照吞,
        // 合并陪跑不对症,删掉减变量,只记账不改行为。
        {
            NSString *fix = [NSString stringWithFormat:
                @"mac149 probe search-nav130 part=fix action=removed130 naviNil=%d dictCount=%lu hasUpdated=%d/%d",
                navi ? 0 : 1, (unsigned long)dictCount,
                hasUpd ? 1 : 0, hasUpdFound ? 1 : 0];
            LCGuestLogWrite(fix, fix);
            LCRecognizeEvidence(@"search-nav130", fix);
        }
    } @catch (NSException *e) {
        NSString *line = [NSString stringWithFormat:
            @"mac149 probe search-nav130 part=deep-exc exc=%@ reason=%@",
            e.name, e.reason ?: @""];
        LCGuestLogWrite(line, line);
        LCRecognizeEvidence(@"search-nav130", line);
    }
}
static void LCSearchNavSnapshot130(id ctrl, id ges, BOOL half) {
    @try {
        UIView *gesView = [ges isKindOfClass:UIGestureRecognizer.class]
            ? ((UIGestureRecognizer *)ges).view : nil;
        UIWindow *gesWin = gesView.window;
        NSMutableString *wins = [NSMutableString string];
        UIWindow *kw = nil;
        for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
            if (![sc isKindOfClass:UIWindowScene.class]) continue;
            UIWindowScene *ws = (UIWindowScene *)sc;
            for (UIWindow *w in ws.windows) {
                if (w.isKeyWindow && !kw) kw = w;
                if (wins.length < 700)
                    [wins appendFormat:@"[%@ key=%d hid=%d %.0fx%.0f lvl=%.0f sceneState=%ld root=%@ top=%@]",
                     NSStringFromClass(w.class), w.isKeyWindow?1:0,
                     w.hidden?1:0, w.bounds.size.width, w.bounds.size.height,
                     w.windowLevel, (long)ws.activationState,
                     w.rootViewController ? NSStringFromClass(w.rootViewController.class) : @"nil",
                     LCTopSignature90(w)];
            }
        }
        UIViewController *rootVC = kw.rootViewController;
        UIViewController *topVC = rootVC;
        while (topVC.presentedViewController)
            topVC = topVC.presentedViewController;
        NSString *line1 = [NSString stringWithFormat:
            @"mac149 probe search-nav130 part=win appState=%ld gesView=%@ gesWin=%@ gesWinKey=%d gesSceneState=%ld kw=%@ rootVC=%@ rootNav=%@ topVC=%@ topNav=%@ wins=%@",
            (long)UIApplication.sharedApplication.applicationState,
            gesView ? NSStringFromClass(gesView.class) : @"nil",
            gesWin ? NSStringFromClass(gesWin.class) : @"nil",
            gesWin.isKeyWindow?1:0,
            gesWin.windowScene ? (long)gesWin.windowScene.activationState : -1L,
            kw ? NSStringFromClass(kw.class) : @"nil",
            rootVC ? NSStringFromClass(rootVC.class) : @"nil",
            rootVC.navigationController ? NSStringFromClass(rootVC.navigationController.class) : @"nil",
            topVC ? NSStringFromClass(topVC.class) : @"nil",
            topVC.navigationController ? NSStringFromClass(topVC.navigationController.class) : @"nil",
            wins];
        LCGuestLogWrite(line1, line1);
        LCRecognizeEvidence(@"search-nav130", line1);
        id ctx = LCNav130IvarObj(ctrl, @"_context");
        id entryCtx = LCNav130IvarObj(ctrl, @"_searchEntryContext");
        NSString *line2 = [NSString stringWithFormat:
            @"mac149 probe search-nav130 part=ctx ctrl=%@ context=%@ entryContext=%@",
            LCNav130ObjDump(ctrl, 500), LCNav130ObjDump(ctx, 700),
            LCNav130ObjDump(entryCtx, 700)];
        LCGuestLogWrite(line2, line2);
        LCRecognizeEvidence(@"search-nav130", line2);
        NSMutableString *meths = [NSMutableString string];
        for (Class c = [ctrl class]; c && c != NSObject.class;
             c = class_getSuperclass(c)) {
            NSString *cn = NSStringFromClass(c);
            if ([cn hasPrefix:@"UI"] || [cn hasPrefix:@"NS"] ||
                [cn hasPrefix:@"_"]) break;
            unsigned mc = 0; Method *ml = class_copyMethodList(c, &mc);
            for (unsigned i = 0; i < mc && meths.length < 900; i++) {
                NSString *mn = NSStringFromSelector(method_getName(ml[i]));
                NSString *low = mn.lowercaseString;
                if ([low containsString:@"router"] ||
                    [low containsString:@"nav"] ||
                    [low containsString:@"context"] ||
                    [low containsString:@"present"] ||
                    [low containsString:@"push"])
                    [meths appendFormat:@"%@,", mn];
            }
            if (ml) free(ml);
            if (meths.length >= 900) break;
        }
        NSString *line3 = [NSString stringWithFormat:
            @"mac149 probe search-nav130 part=methods ctrlCls=%@ methods=[%@]",
            NSStringFromClass([ctrl class]), meths];
        LCGuestLogWrite(line3, line3);
        LCRecognizeEvidence(@"search-nav130", line3);
        LCSearchNavDeep130(ctrl, ges, gesView, rootVC, ctx, half);
    } @catch (NSException *e) {
        NSString *line = [NSString stringWithFormat:
            @"mac149 probe search-nav130 part=exc exc=%@", e.name];
        LCGuestLogWrite(line, line);
        LCRecognizeEvidence(@"search-nav130", line);
    }
}

// mac149 navi push/present记账钩状态:addMethod路存原IMP直调,
// exchange路(类自带实现)走hook选择器调原实现,两路分清防递归。
static IMP LCNav130OrigPushIMP = NULL;
static IMP LCNav130OrigPresentIMP = NULL;
static BOOL LCNav130PushExchanged = NO;
static BOOL LCNav130PresentExchanged = NO;
static Class LCNav130NaviCls = Nil;
// mac149 navi push/present记账钩安装:只装navi类本身,不动全局
// UINavigationController。类自带实现走exchange;继承实现走
// addMethod覆盖+存原IMP直调,绝不exchange父类方法污染全局。
static void LCNav130InstallNaviHooks(id navi) {
    if (!navi || ![navi isKindOfClass:UINavigationController.class]) return;
    Class cls = [navi class];
    if (LCNav130NaviCls == cls) return;
    if (LCNav130NaviCls) return; // 只装首个navi类,防多类状态串扰
    LCNav130NaviCls = cls;
    struct { SEL orig; SEL hook; IMP *store; BOOL *exchanged; } items[2] = {
        { @selector(pushViewController:animated:),
          @selector(hook130_pushVC:animated:),
          &LCNav130OrigPushIMP, &LCNav130PushExchanged },
        { @selector(presentViewController:animated:completion:),
          @selector(hook130_presentVC:animated:completion:),
          &LCNav130OrigPresentIMP, &LCNav130PresentExchanged },
    };
    for (int i = 0; i < 2; i++) {
        Method orig = class_getInstanceMethod(cls, items[i].orig);
        if (!orig) continue;
        const char *enc = method_getTypeEncoding(orig);
        IMP hookIMP = class_getMethodImplementation(NSObject.class,
                                                    items[i].hook);
        if (class_addMethod(cls, items[i].orig, hookIMP, enc)) {
            *items[i].store = method_getImplementation(orig);
            *items[i].exchanged = NO;
        } else if (class_addMethod(cls, items[i].hook, hookIMP, enc)) {
            method_exchangeImplementations(orig,
                class_getInstanceMethod(cls, items[i].hook));
            *items[i].exchanged = YES;
        }
    }
    NSString *line = [NSString stringWithFormat:
        @"mac149 probe search-nav130 part=navi-hook-install cls=%@ pushExchanged=%d presentExchanged=%d",
        NSStringFromClass(cls), LCNav130PushExchanged ? 1 : 0,
        LCNav130PresentExchanged ? 1 : 0];
    LCGuestLogWrite(line, line);
    LCRecognizeEvidence(@"search-nav130", line);
}
static void LCSearchChainLog101(NSString *what, id obj, NSString *extra) {
    NSString *line = [NSString stringWithFormat:
        @"mac149 probe search-chain what=%@ cls=%@ %@",
        what, NSStringFromClass([obj class]), extra ?: @""]; // mac149 gate全扫退役
    LCGuestLogWrite(line, line);
    LCRecognizeEvidence(@"search-chain", line);
}
// mac149 猎类自推定版:mac127实锤final内部hosted身份门吞跳、
// 主搜索页类在AWESearchFramework未加载,dlopen后自推勾对
// (历史/热榜/键盘/结果页全通)。本轮砍慢消跳:撤safe武装、
// 猎类直达dlopen、删枚举/dump探针账、自推等待0.35->0.08s。
// 只在托管多任务(window insets清零)触发,单任务不动;
// final后0.08s查push计数/top,已跳不重复;2s防连点重复推;
// NSUserDefaults键LCFerrisSelfPush130Disabled=YES可关兜底。
// 裸init构造,已知setter编码对齐才注入真参数,全程@try记账,
// 失败不崩客体。animated=0对齐单任务实测。
static NSInteger LCSearchPush130Count = 0;
static NSTimeInterval LCSelfPush130Last = 0;
static BOOL LCSelfPush130Dumped = NO;
static void LCSelfPush130Log(NSString *line130) {
    LCGuestLogWrite(line130, line130);
    LCRecognizeEvidence(@"search-nav130", line130);
}
static NSString *LCSelfPush130Methods(Class cls130, BOOL meta130) {
    NSMutableString *out130 = [NSMutableString string];
    Class walk130 = meta130 ? object_getClass(cls130) : cls130;
    for (Class c130 = walk130; c130 && c130 != NSObject.class &&
         c130 != UIViewController.class;
         c130 = class_getSuperclass(c130)) {
        unsigned mc130 = 0;
        Method *ml130 = class_copyMethodList(c130, &mc130);
        for (unsigned i130 = 0; i130 < mc130 && out130.length < 900; i130++) {
            NSString *nm130 = NSStringFromSelector(method_getName(ml130[i130]));
            NSString *low130 = nm130.lowercaseString;
            if ([low130 hasPrefix:@"init"] || [low130 containsString:@"search"] ||
                [low130 containsString:@"create"] || [low130 containsString:@"config"] ||
                [low130 containsString:@"make"] || [low130 containsString:@"factory"] ||
                [low130 containsString:@"shared"] || [low130 containsString:@"open"] ||
                [low130 containsString:@"present"] || [low130 containsString:@"jump"] ||
                [low130 hasPrefix:@"setenter"] || [low130 hasPrefix:@"setpage"] ||
                [low130 hasPrefix:@"seturl"] || [low130 hasPrefix:@"setkeyword"] ||
                [low130 hasPrefix:@"setword"] || [low130 hasPrefix:@"setonly"] ||
                [low130 hasPrefix:@"setsug"] || [low130 hasPrefix:@"setcontext"] ||
                [low130 hasPrefix:@"setparam"] || [low130 hasPrefix:@"settrack"]) {
                const char *enc130 =
                    method_getTypeEncoding(ml130[i130]);
                [out130 appendFormat:@"%@:%s,", nm130,
                 enc130 ? enc130 : "-"];
            }
        }
        if (ml130) free(ml130);
        if (out130.length >= 900) break;
    }
    return out130.length ? out130 : @"-";
}
static BOOL LCSelfPush130CtrlDumped = NO;
static void LCSelfPush130DumpClassFlag(Class cls130, NSString *when130,
                                       BOOL *flag130) {
    if (!cls130 || *flag130) return;
    *flag130 = YES;
    @try {
        NSMutableString *iv130 = [NSMutableString string];
        for (Class c130 = cls130; c130 && c130 != UIViewController.class &&
             c130 != NSObject.class; c130 = class_getSuperclass(c130)) {
            unsigned ic130 = 0; Ivar *il130 = class_copyIvarList(c130, &ic130);
            for (unsigned i130 = 0; i130 < ic130 && iv130.length < 900; i130++) {
                const char *nm130 = ivar_getName(il130[i130]);
                const char *tp130 = ivar_getTypeEncoding(il130[i130]);
                if (nm130 && tp130)
                    [iv130 appendFormat:@"%s:%s,", nm130, tp130];
            }
            if (il130) free(il130);
            if (iv130.length >= 900) break;
        }
        NSMutableString *pr130 = [NSMutableString string];
        for (Class c130 = cls130; c130 && c130 != UIViewController.class &&
             c130 != NSObject.class; c130 = class_getSuperclass(c130)) {
            unsigned pc130 = 0;
            objc_property_t *pl130 = class_copyPropertyList(c130, &pc130);
            for (unsigned i130 = 0; i130 < pc130 && pr130.length < 700; i130++)
                [pr130 appendFormat:@"%s,", property_getName(pl130[i130])];
            if (pl130) free(pl130);
            if (pr130.length >= 700) break;
        }
        LCSelfPush130Log([NSString stringWithFormat:
            @"mac149 probe search-nav130 part=selfpush130-dump when=%@ cls=%@ super=%@ classMethods=[%@]",
            when130, NSStringFromClass(cls130),
            NSStringFromClass(class_getSuperclass(cls130)),
            LCSelfPush130Methods(cls130, YES)]);
        LCSelfPush130Log([NSString stringWithFormat:
            @"mac149 probe search-nav130 part=selfpush130-dump2 when=%@ instMethods=[%@] ivars=[%@] props=[%@]",
            when130, LCSelfPush130Methods(cls130, NO),
            iv130.length ? iv130 : @"-", pr130.length ? pr130 : @"-"]);
    } @catch (NSException *e130) {
        LCSelfPush130Log([NSString stringWithFormat:
            @"mac149 probe search-nav130 part=selfpush130-dump-exc exc=%@ reason=%.160@",
            e130.name, e130.reason ?: @"-"]);
    }
}
static void LCSelfPush130Inject(id vc130, id pn130, id ef130, id up130,
                                id td130) {
    NSArray<NSString *> *sels130 = @[@"setEnterFrom:", @"setPageName:",
        @"setEnterFromSecond:", @"setUrlParams:", @"setParams:",
        @"setTrackData:", @"setSearchWord:", @"setKeyword:"];
    NSArray *vals130 = @[ef130 ?: NSNull.null, pn130 ?: NSNull.null,
        ef130 ?: NSNull.null, up130 ?: NSNull.null, up130 ?: NSNull.null,
        td130 ?: NSNull.null, @"", @""];
    for (NSUInteger i130 = 0; i130 < sels130.count; i130++) {
        SEL s130 = NSSelectorFromString(sels130[i130]);
        id val130 = vals130[i130];
        if (val130 == NSNull.null) continue;
        if (![LCNav130Enc(vc130, s130) isEqualToString:@"v@:@"]) continue;
        @try {
            ((void (*)(id, SEL, id))[vc130 methodForSelector:s130])(
                vc130, s130, val130);
            LCSelfPush130Log([NSString stringWithFormat:
                @"mac149 probe search-nav130 part=selfpush130-inject sel=%@ valCls=%@ ok=1",
                sels130[i130], NSStringFromClass([val130 class])]);
        } @catch (NSException *e130) {
            LCSelfPush130Log([NSString stringWithFormat:
                @"mac149 probe search-nav130 part=selfpush130-inject sel=%@ ok=0 exc=%@",
                sels130[i130], e130.name]);
        }
    }
    for (NSString *nm130 in @[@"setOnlyShowSug:", @"setOnlyShowSuggestion:"]) {
        SEL s130 = NSSelectorFromString(nm130);
        if (![LCNav130Enc(vc130, s130) isEqualToString:@"v@:B"]) continue;
        @try {
            ((void (*)(id, SEL, BOOL))[vc130 methodForSelector:s130])(
                vc130, s130, YES);
            LCSelfPush130Log([NSString stringWithFormat:
                @"mac149 probe search-nav130 part=selfpush130-inject sel=%@ ok=1 bool=1",
                nm130]);
        } @catch (NSException *e130) {}
    }
}

static Class LCSelfPush130CachedCls = nil;
static NSTimeInterval LCSelfPush130LastHunt = 0;
// mac149 猎类直达:mac127实锤主搜索页类在
// AWESearchFramework.framework里,final吞跳导致框架从未加载
// (direct=0/枚举25.8万类exact=0,dlopen后exactAfter=1)。
// 探针使命完成:不再枚举全类/svc/dyld名单记账堵主线程,
// 直查不到就dlopen该框架复查精确名;框架名对不上时兜底
// 扫Frameworks含search候选逐个dlopen(只记成败不记名单)。
// 缓存只缓存精确类,失败猎10s节流。
static Class LCSelfPush130DlopenExact(NSString *fwDir130,
                                       NSString *cand130) {
    NSString *base130 = [cand130 stringByDeletingPathExtension];
    NSString *bin130 = [[fwDir130
        stringByAppendingPathComponent:cand130]
        stringByAppendingPathComponent:base130];
    void *h130 = dlopen(bin130.UTF8String, RTLD_LAZY | RTLD_LOCAL);
    const char *err130 = h130 ? NULL : dlerror();
    Class after130 = h130
        ? NSClassFromString(@"AWESearchViewController") : nil;
    LCSelfPush130Log([NSString stringWithFormat:
        @"mac149 probe search-nav130 part=selfpush130-hunt-dlopen fw=%@ ok=%d exactAfter=%d err=%.160s",
        cand130, h130 ? 1 : 0, after130 ? 1 : 0,
        err130 ? err130 : "-"]);
    return after130;
}
static Class LCSelfPush130HuntClass(id ctrl130) {
    Class direct130 = NSClassFromString(@"AWESearchViewController");
    LCSelfPush130Log([NSString stringWithFormat:
        @"mac149 probe search-nav130 part=selfpush130-hunt direct=%d cached=%@",
        direct130 ? 1 : 0,
        LCSelfPush130CachedCls ? NSStringFromClass(LCSelfPush130CachedCls)
                                : @"nil"]);
    if (direct130) { LCSelfPush130CachedCls = direct130; return direct130; }
    if (LCSelfPush130CachedCls) return LCSelfPush130CachedCls;
    NSTimeInterval now130 = NSDate.date.timeIntervalSince1970;
    if (now130 - LCSelfPush130LastHunt < 10.0) {
        LCSelfPush130Log(@"mac149 probe search-nav130 part=selfpush130-hunt-skip why=throttle-10s");
        return nil;
    }
    LCSelfPush130LastHunt = now130;
    NSMutableArray<NSString *> *roots130 = [NSMutableArray array];
    NSString *main130 = NSBundle.mainBundle.bundlePath;
    if (main130) [roots130 addObject:main130];
    NSString *ctrl130Path = ctrl130
        ? [NSBundle bundleForClass:[ctrl130 class]].bundlePath : nil;
    if (ctrl130Path && ![roots130 containsObject:ctrl130Path])
        [roots130 addObject:ctrl130Path];
    for (NSString *root130 in roots130) {
        NSString *fwDir130 = [root130
            stringByAppendingPathComponent:@"Frameworks"];
        Class exact130 = LCSelfPush130DlopenExact(fwDir130,
            @"AWESearchFramework.framework");
        if (exact130) { LCSelfPush130CachedCls = exact130; return exact130; }
    }
    for (NSString *root130 in roots130) {
        NSString *fwDir130 = [root130
            stringByAppendingPathComponent:@"Frameworks"];
        NSArray<NSString *> *items130 = [NSFileManager.defaultManager
            contentsOfDirectoryAtPath:fwDir130 error:nil] ?: @[];
        for (NSString *it130 in items130) {
            if (![it130.lowercaseString containsString:@"search"] ||
                [it130 isEqualToString:@"AWESearchFramework.framework"])
                continue;
            Class exact130 = LCSelfPush130DlopenExact(fwDir130, it130);
            if (exact130) {
                LCSelfPush130CachedCls = exact130;
                return exact130;
            }
        }
    }
    return nil;
}
static void LCSelfPush130Schedule(id ctrl130, id pn130, id ef130, id up130,
                                  id td130, NSString *url130) {
    if ([NSUserDefaults.standardUserDefaults
            boolForKey:@"LCFerrisSelfPush130Disabled"]) {
        LCSelfPush130Log(@"mac149 probe search-nav130 part=selfpush130-skip why=disabled-switch");
        return;
    }
    NSInteger base130 = LCSearchPush130Count;
    __weak id weakCtrl130 = ctrl130;
    id pnC130 = pn130, efC130 = ef130, upC130 = up130, tdC130 = td130;
    NSString *urlC130 = [url130 copy];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
        (int64_t)(0.08 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        @try {
            NSTimeInterval now130 = NSDate.date.timeIntervalSince1970;
            id navi130 = weakCtrl130 ? LCNav130CallObj(weakCtrl130,
                NSSelectorFromString(@"naviController")) : nil;
            UINavigationController *nav130 =
                [navi130 isKindOfClass:UINavigationController.class]
                    ? navi130 : nil;
            NSString *top130 = nav130.topViewController
                ? NSStringFromClass(nav130.topViewController.class) : @"nil";
            if (LCSearchPush130Count != base130 ||
                [top130 isEqualToString:@"AWESearchViewController"]) {
                LCSelfPush130Log([NSString stringWithFormat:
                    @"mac149 probe search-nav130 part=selfpush130-skip why=already-pushed pushDelta=%ld top=%@",
                    (long)(LCSearchPush130Count - base130), top130]);
                return;
            }
            if (!nav130 || !nav130.view.window ||
                nav130.viewControllers.count == 0) {
                LCSelfPush130Log([NSString stringWithFormat:
                    @"mac149 probe search-nav130 part=selfpush130-skip why=no-navi navi=%@ top=%@",
                    navi130 ? NSStringFromClass([navi130 class]) : @"nil",
                    top130]);
                return;
            }
            if (now130 - LCSelfPush130Last < 2.0) {
                LCSelfPush130Log(@"mac149 probe search-nav130 part=selfpush130-skip why=debounce-2s");
                return;
            }
            // mac149 探针dump已撤:入口/搜索页类dump账使命完成,
            // 不再堵在push前面拖慢出页。
            Class cls130 = LCSelfPush130HuntClass(weakCtrl130);
            if (!cls130) {
                LCSelfPush130Log(@"mac149 probe search-nav130 part=selfpush130-fail why=class-nil-after-hunt");
                return;
            }
            LCSelfPush130Log([NSString stringWithFormat:
                @"mac149 probe search-nav130 part=selfpush130-hunt-found cls=%@",
                NSStringFromClass(cls130)]);
            LCSelfPush130Last = now130;
            id vc130 = nil;
            @try { vc130 = [[cls130 alloc] init]; }
            @catch (NSException *e130) {
                LCSelfPush130Log([NSString stringWithFormat:
                    @"mac149 probe search-nav130 part=selfpush130-fail why=init-exc exc=%@ reason=%.160@",
                    e130.name, e130.reason ?: @"-"]);
                return;
            }
            if (![vc130 isKindOfClass:UIViewController.class]) {
                LCSelfPush130Log([NSString stringWithFormat:
                    @"mac149 probe search-nav130 part=selfpush130-fail why=not-vc vc=%@",
                    vc130 ? NSStringFromClass([vc130 class]) : @"nil"]);
                return;
            }
            LCSelfPush130Inject(vc130, pnC130, efC130, upC130, tdC130);
            LCSelfPush130Log([NSString stringWithFormat:
                @"mac149 probe search-nav130 part=selfpush130-push navi=%@ stackBefore=%lu topBefore=%@ urlPre=%.100@",
                NSStringFromClass(nav130.class),
                (unsigned long)nav130.viewControllers.count, top130,
                urlC130 ?: @"-"]);
            [nav130 pushViewController:vc130 animated:NO];
            __weak UIViewController *weakVC130 = vc130;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                (int64_t)(0.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                UIViewController *v130 = weakVC130;
                LCSelfPush130Log([NSString stringWithFormat:
                    @"mac149 probe search-nav130 part=selfpush130-check top=%@ vcWin=%d vcLoaded=%d subviews=%lu title=%@ stack=%lu",
                    nav130.topViewController
                        ? NSStringFromClass(nav130.topViewController.class)
                        : @"nil",
                    (v130 && v130.view.window) ? 1 : 0,
                    (v130 && v130.isViewLoaded) ? 1 : 0,
                    (unsigned long)(v130 && v130.isViewLoaded
                        ? v130.view.subviews.count : 0),
                    v130.title ?: @"-",
                    (unsigned long)nav130.viewControllers.count]);
            });
        } @catch (NSException *e130) {
            LCSelfPush130Log([NSString stringWithFormat:
                @"mac149 probe search-nav130 part=selfpush130-exc exc=%@ reason=%.160@",
                e130.name, e130.reason ?: @"-"]);
        }
    });
}
@interface NSObject (LCHook101)
- (void)hook101_onDiscoverButtonClicked:(id)ges;
- (void)hook101_jumpToSearchWithSearchWord:(id)w ges:(id)g fromCaption:(id)c;
- (id)hook101_generateSearchURLWithParams:(id)p fromCaption:(id)c;
- (BOOL)hook101_shouldHideSearchEntrance;
// mac149 最后跳转/中间逻辑/路由打开:mac101实锤handler进/jump走/
// URL生成就是不跳,断点在gen-url之后jump返回之前。钩真名
// _performFinalSearchJumpWithUrl:...与_handleGestureLogicWithGes:...
// 入口出口+UIApplication openURL(只记search/aweme),分清final没进/
// 进了没派发openURL/openURL被拒/成功仍不跳。clickIntoSearchTime
// 类型未知(id或double),按运行时typeEncoding选包装,不猜不串参。
- (void)hook102_finalJumpUrl:(id)url pageName:(id)pn enterFrom:(id)ef
    isHalfScreen:(BOOL)half clickTime:(id)ct urlParams:(id)up
    trackData:(id)td ges:(id)g fromCaption:(id)c;
- (void)hook102_finalJumpUrlD:(id)url pageName:(id)pn enterFrom:(id)ef
    isHalfScreen:(BOOL)half clickTime:(double)ct urlParams:(id)up
    trackData:(id)td ges:(id)g fromCaption:(id)c;
- (BOOL)hook102_handleGes:(id)g searchUrl:(id)url itemID:(id)iid
    clickTime:(id)ct launch:(id)ls currentVC:(id)vc prefetch:(BOOL)pf
    middle:(BOOL)mid phWord:(id)pw videoInfo:(id)vi author:(id)au
    enterFrom:(id)ef pageName:(id)pn fresh:(id)fr isHalfScreen:(BOOL)half;
- (BOOL)hook102_handleGesD:(id)g searchUrl:(id)url itemID:(id)iid
    clickTime:(double)ct launch:(id)ls currentVC:(id)vc prefetch:(BOOL)pf
    middle:(BOOL)mid phWord:(id)pw videoInfo:(id)vi author:(id)au
    enterFrom:(id)ef pageName:(id)pn fresh:(id)fr isHalfScreen:(BOOL)half;
- (void)hook102_finalJumpUrlQ:(id)url pageName:(id)pn enterFrom:(id)ef
    isHalfScreen:(BOOL)half clickTime:(unsigned long long)ct urlParams:(id)up
    trackData:(id)td ges:(id)g fromCaption:(id)c;
- (BOOL)hook102_handleGesQ:(id)g searchUrl:(id)url itemID:(id)iid
    clickTime:(unsigned long long)ct launch:(id)ls currentVC:(id)vc prefetch:(BOOL)pf
    middle:(BOOL)mid phWord:(id)pw videoInfo:(id)vi author:(id)au
    enterFrom:(id)ef pageName:(id)pn fresh:(id)fr isHalfScreen:(BOOL)half;
- (void)hook113_finalJumpUrl:(id)url pageName:(id)pn enterFrom:(id)ef
    isHalfScreen:(BOOL)half clickTime:(unsigned long long)ct urlParams:(id)up
    trackData:(id)td ges:(id)g fromCaption:(BOOL)c;
- (BOOL)hook130_handleGes:(id)g searchUrl:(id)url itemID:(id)iid
    clickTime:(unsigned long long)ct launch:(id)ls currentVC:(id)vc
    prefetch:(BOOL)pf middle:(BOOL)mid phWord:(id)pw videoInfo:(id)vi
    author:(id)au enterFrom:(id)ef pageName:(id)pn fresh:(id)fr
    isHalfScreen:(BOOL)half;
- (void)hook130_pushVC:(UIViewController *)vc animated:(BOOL)animated;
- (void)hook130_presentVC:(UIViewController *)vc animated:(BOOL)animated
    completion:(void (^)(void))done;
- (void)hook102_openURL:(NSURL *)url options:(NSDictionary *)opt
    completionHandler:(void (^)(BOOL))done;
- (BOOL)hook102_openURL:(NSURL *)url;
@end
@implementation NSObject (LCHook101)
- (void)hook101_onDiscoverButtonClicked:(id)ges {
    // mac149 handler-enter先记账再Arm:mac121 Arm在记账前挂死,
    // handler-enter缺席误导定层;这轮先落账,断点一眼可见。
    LCSearchChainLog101(@"handler-enter", self,
        [NSString stringWithFormat:@"ges=%@ state=%ld",
         NSStringFromClass([ges class]),
         [ges isKindOfClass:UIGestureRecognizer.class] ?
             (long)((UIGestureRecognizer *)ges).state : -1L]);
    // mac149 撤safe武装:mac127自推已绕开final,武装只剩副作用
    // (点搜索顶栏被t62合成撑跳18pt、final-exit+1s解除再跳回)。
    // handler/final全程不武装,几何与平时一致,消跳位。
    [self hook101_onDiscoverButtonClicked:ges];
    LCSearchChainLog101(@"handler-exit", self, @"");
}
- (void)hook101_jumpToSearchWithSearchWord:(id)w ges:(id)g fromCaption:(id)c {
    LCSearchCtrl111 = self; LCSearchGes111 = g; LCSearchCaption111 = c;
    LCSearchChainLog101(@"jump-enter", self,
        [NSString stringWithFormat:@"word=%@ caption=%@", w, c]);
    // mac149 final早退账:不重装mac102会闪退的final/handle钩子,
    // 在jump出口记耗时+派发差+canOpen自查+顶层签名。耗时极短、
    // dispatchDelta=0、顶层不变三件齐,就是final内部早退或走
    // 不经openURL的内部路由被吞,下一轮只攻这一层。
    NSTimeInterval t109 = [NSDate date].timeIntervalSince1970;
    NSInteger base109 = LCRouteDispatchCount105;
    [self hook101_jumpToSearchWithSearchWord:w ges:g fromCaption:c];
    UIWindow *kw109 = nil;
    for (UIScene *sc109 in UIApplication.sharedApplication.connectedScenes) {
        if (![sc109 isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *w109 in ((UIWindowScene *)sc109).windows)
            if (w109.isKeyWindow) { kw109 = w109; break; }
        if (kw109) break;
    }
    BOOL canAweme109 = canAppOpenItself(
        [NSURL URLWithString:@"aweme://search"]);
    LCSearchChainLog101(@"final-early-exit-check", self,
        [NSString stringWithFormat:
         @"elapsedMs=%.1f dispatchDelta=%ld canSelfAweme=%d top=%@",
         ([NSDate date].timeIntervalSince1970 - t109) * 1000.0,
         (long)(LCRouteDispatchCount105 - base109),
         canAweme109 ? 1 : 0,
         kw109 ? LCTopSignature90(kw109) : @"no-key-window"]);
    LCSearchChainLog101(@"jump-exit", self, @"");
}
static __weak id LCSearchCtrl111 = nil;
static NSString *LCSearchUrl111 = nil;
static id LCSearchCaption111 = nil;
static id LCSearchGes111 = nil;
- (id)hook101_generateSearchURLWithParams:(id)p fromCaption:(id)c {
    id url = [self hook101_generateSearchURLWithParams:p fromCaption:c];
    LCSearchCtrl111 = self;
    LCSearchUrl111 = [[url description] copy];
    LCSearchCaption111 = c;
    LCSearchChainLog101(@"gen-url", self,
        [NSString stringWithFormat:@"url=%@ urlCls=%@ paramsCls=%@ captionCls=%@ dispatchCount=%ld", url ?: @"nil", url?NSStringFromClass([url class]):@"nil", p?NSStringFromClass([p class]):@"nil", c?NSStringFromClass([c class]):@"nil",
         (long)LCRouteDispatchCount105]);
    // mac149 dispatch-check退役(派发口径已证伪)
    return url;
}
- (BOOL)hook101_shouldHideSearchEntrance {
    BOOL r = [self hook101_shouldHideSearchEntrance];
    LCSearchChainLog101(@"should-hide", self,
        [NSString stringWithFormat:@"result=%d", r ? 1 : 0]);
    return r;
}

- (void)hook113_finalJumpUrl:(id)url pageName:(id)pn enterFrom:(id)ef
    isHalfScreen:(BOOL)half clickTime:(unsigned long long)ct urlParams:(id)up
    trackData:(id)td ges:(id)g fromCaption:(BOOL)c {
    // mac149 删置位:mac114实锤ctx置位无罪(final进30次全吞)。
    // 改导航链快照只记账,原样调原实现,不改行为减变量。
    NSString *urlStr130 = [url description] ?: @"nil";
    NSString *urlPre130 = urlStr130.length > 120 ? [urlStr130 substringToIndex:120] : urlStr130;
    LCSearchChainLog101(@"final-enter130", self,
        [NSString stringWithFormat:@"urlPre=%@ urlLen=%lu urlCls=%@ page=%@ from=%@ half=%d clickTime=%llu urlParamsCls=%@ urlParamsKeys=[%@] trackCls=%@ trackKeys=[%@] gesCls=%@ gesState=%ld caption=%d",
         urlPre130, (unsigned long)urlStr130.length,
         url?NSStringFromClass([url class]):@"nil", pn, ef,
         half?1:0, ct, up?NSStringFromClass([up class]):@"nil",
         [up isKindOfClass:NSDictionary.class] ? [[[up allKeys] sortedArrayUsingSelector:@selector(compare:)] componentsJoinedByString:@","] : @"-",
         td?NSStringFromClass([td class]):@"nil",
         [td isKindOfClass:NSDictionary.class] ? [[[td allKeys] sortedArrayUsingSelector:@selector(compare:)] componentsJoinedByString:@","] : @"-",
         g?NSStringFromClass([g class]):@"nil",
         [g isKindOfClass:UIGestureRecognizer.class]?(long)((UIGestureRecognizer*)g).state:-1L, c?1:0]);
    // mac149 探针使命完成:final前不再跑deep/vis/geo/ident/scene
    // 全套快照记账(堵主线程拖慢出页),只装navi push记账钩
    // 保push计数判已跳。
    LCNav130InstallNaviHooks(LCNav130CallObj(self,
        NSSelectorFromString(@"naviController")));
    // mac149 不武装:只读自然safeArea判托管多任务(window
    // insets清零=top<0.5,单任务自然t62),原final照跑,吞跳后
    // 自推。顶栏/搜索页几何全程一致,不再跳位。
    {
        UIView *gesView130 = [g isKindOfClass:UIGestureRecognizer.class]
            ? ((UIGestureRecognizer *)g).view : nil;
        UIWindow *gwin130 = gesView130.window;
        UIEdgeInsets win130 = gwin130.safeAreaInsets;
        CGFloat sbH130 = gwin130.windowScene.statusBarManager
            ? gwin130.windowScene.statusBarManager.statusBarFrame.size.height
            : -1;
        BOOL hosted130 = win130.top < 0.5;
        NSString *safe130 = [NSString stringWithFormat:
            @"mac149 probe search-nav130 part=safe130 hosted=%d armed=0 win=[%@] statusBarH=%.0f",
            hosted130 ? 1 : 0, LCNav130Insets(win130), sbH130];
        LCGuestLogWrite(safe130, safe130);
        LCRecognizeEvidence(@"search-nav130", safe130);
        [self hook113_finalJumpUrl:url pageName:pn enterFrom:ef
            isHalfScreen:half clickTime:ct urlParams:up
            trackData:td ges:g fromCaption:c];
        // mac149 final吞跳自推:只托管多任务且url含search才排,
        // 0.08s后检出无push自行构造搜索页push,单任务不动。
        if (hosted130 &&
            [urlStr130.lowercaseString containsString:@"search"])
            LCSelfPush130Schedule(self, pn, ef, up, td, urlStr130);
        else
            LCSelfPush130Log([NSString stringWithFormat:
                @"mac149 probe search-nav130 part=selfpush130-skip why=not-hosted hosted=%d urlPre=%.80@",
                hosted130 ? 1 : 0, urlPre130]);
    }
    LCSearchChainLog101(@"final-exit130", self,
        [NSString stringWithFormat:@"dispatchCount=%ld",
         (long)LCRouteDispatchCount105]);
}

// mac149 navi push/present只记账:分清final从不调push还是调了被吞。
- (void)hook130_pushVC:(UIViewController *)vc animated:(BOOL)animated {
    if (vc && [NSStringFromClass(vc.class)
                   isEqualToString:@"AWESearchViewController"]) {
        LCSearchPush130Count++;
        LCSelfPush130Log([NSString stringWithFormat:
            @"mac149 probe search-nav130 part=selfpush130-hunt-push direct=%d cls=%@ bundle=%@",
            NSClassFromString(@"AWESearchViewController") ? 1 : 0,
            NSStringFromClass(vc.class),
            [NSBundle bundleForClass:vc.class].bundlePath.lastPathComponent
                ?: @"-"]);
    }
    NSUInteger before130 = [self isKindOfClass:UINavigationController.class]
        ? ((UINavigationController *)self).viewControllers.count : 0;
    NSString *line130 = [NSString stringWithFormat:
        @"mac149 probe search-nav130 part=push navi=%@ vc=%@ animated=%d stackBefore=%lu",
        NSStringFromClass([self class]),
        vc ? NSStringFromClass(vc.class) : @"nil", animated ? 1 : 0,
        (unsigned long)before130];
    LCGuestLogWrite(line130, line130);
    LCRecognizeEvidence(@"search-nav130", line130);
    if (LCNav130PushExchanged)
        [self hook130_pushVC:vc animated:animated];
    else if (LCNav130OrigPushIMP)
        ((void (*)(id, SEL, id, BOOL))LCNav130OrigPushIMP)(
            self, @selector(pushViewController:animated:), vc, animated);
    NSString *done130 = [NSString stringWithFormat:
        @"mac149 probe search-nav130 part=push-done vc=%@ stackAfter=%lu top=%@",
        vc ? NSStringFromClass(vc.class) : @"nil",
        (unsigned long)([self isKindOfClass:UINavigationController.class]
            ? ((UINavigationController *)self).viewControllers.count : 0),
        [self isKindOfClass:UINavigationController.class] &&
            ((UINavigationController *)self).topViewController
            ? NSStringFromClass(((UINavigationController *)self).topViewController.class)
            : @"nil"];
    LCGuestLogWrite(done130, done130);
    LCRecognizeEvidence(@"search-nav130", done130);
}
- (void)hook130_presentVC:(UIViewController *)vc animated:(BOOL)animated
    completion:(void (^)(void))done {
    NSString *line130 = [NSString stringWithFormat:
        @"mac149 probe search-nav130 part=present from=%@ vc=%@ animated=%d",
        NSStringFromClass([self class]),
        vc ? NSStringFromClass(vc.class) : @"nil", animated ? 1 : 0];
    LCGuestLogWrite(line130, line130);
    LCRecognizeEvidence(@"search-nav130", line130);
    if (LCNav130PresentExchanged)
        [self hook130_presentVC:vc animated:animated completion:done];
    else if (LCNav130OrigPresentIMP)
        ((void (*)(id, SEL, id, BOOL, id))LCNav130OrigPresentIMP)(
            self, @selector(presentViewController:animated:completion:),
            vc, animated, done);
}
// mac149 handle层:currentVC身份从没记过,多任务若拿到tabbar/nil
// router可能拒推。只记账+条件修复(currentVC为tabbar/nil才换selTop),
// 正常纯记账不改行为。轻量日志不走gate dump,防mac102/103叠钩闪退。
- (BOOL)hook130_handleGes:(id)g searchUrl:(id)url itemID:(id)iid
    clickTime:(unsigned long long)ct launch:(id)ls currentVC:(id)vc
    prefetch:(BOOL)pf middle:(BOOL)mid phWord:(id)pw videoInfo:(id)vi
    author:(id)au enterFrom:(id)ef pageName:(id)pn fresh:(id)fr
    isHalfScreen:(BOOL)half {
    id useVC130 = vc;
    NSString *action130 = @"keep";
    @try {
        LCNav130InstallNaviHooks(LCNav130CallObj(self,
            NSSelectorFromString(@"naviController")));
        id entry130 = LCNav130IvarObj(self, @"_searchEntryContext");
        id ctx130 = LCNav130IvarObj(self, @"_context");
        id dict130 = ctx130 ? LCNav130IvarObj(ctx130, @"_dictionary") : nil;
        if (!vc || [vc isKindOfClass:UITabBarController.class]) {
            UIViewController *selTop130 = LCNav130SelTop();
            if (selTop130 && selTop130 != vc) {
                useVC130 = selTop130;
                action130 = @"replace-selTop";
            } else action130 = @"replace-failed";
        }
        NSString *line130 = [NSString stringWithFormat:
            @"mac149 probe search-handle130 part=enter currentVC=%@ useVC=%@ action=%@ itemID=%@ prefetch=%d middle=%d enterFrom=%@ pageName=%@ half=%d gesState=%ld entryCtx=%@ ctxDict=%lu urlLen=%lu",
            vc ? NSStringFromClass([vc class]) : @"nil",
            useVC130 ? NSStringFromClass([useVC130 class]) : @"nil",
            action130,
            iid ? NSStringFromClass([iid class]) : @"nil",
            pf ? 1 : 0, mid ? 1 : 0, ef, pn, half ? 1 : 0,
            [g isKindOfClass:UIGestureRecognizer.class]
                ? (long)((UIGestureRecognizer *)g).state : -1L,
            entry130 ? NSStringFromClass([entry130 class]) : @"nil",
            (unsigned long)([dict130 isKindOfClass:NSDictionary.class]
                ? ((NSDictionary *)dict130).count : 0),
            (unsigned long)[[url description] length]];
        LCGuestLogWrite(line130, line130);
        LCRecognizeEvidence(@"search-handle130", line130);
    } @catch (NSException *e) {
        NSString *line130 = [NSString stringWithFormat:
            @"mac149 probe search-handle130 part=enter-exc exc=%@", e.name];
        LCGuestLogWrite(line130, line130);
        LCRecognizeEvidence(@"search-handle130", line130);
    }
    BOOL r130 = [self hook130_handleGes:g searchUrl:url itemID:iid
        clickTime:ct launch:ls currentVC:useVC130 prefetch:pf middle:mid
        phWord:pw videoInfo:vi author:au enterFrom:ef pageName:pn
        fresh:fr isHalfScreen:half];
    @try {
        id entry130 = LCNav130IvarObj(self, @"_searchEntryContext");
        NSString *line130 = [NSString stringWithFormat:
            @"mac149 probe search-handle130 part=exit result=%d action=%@ entryCtx=%@",
            r130 ? 1 : 0, action130,
            entry130 ? NSStringFromClass([entry130 class]) : @"nil"];
        LCGuestLogWrite(line130, line130);
        LCRecognizeEvidence(@"search-handle130", line130);
    } @catch (NSException *e) {}
    return r130;
}
// mac149 最后跳转入口出口:只记不改,原样调原实现。
- (void)hook102_finalJumpUrl:(id)url pageName:(id)pn enterFrom:(id)ef
    isHalfScreen:(BOOL)half clickTime:(id)ct urlParams:(id)up
    trackData:(id)td ges:(id)g fromCaption:(id)c {
    LCSearchChainLog101(@"final-enter", self,
        [NSString stringWithFormat:@"url=%@ page=%@ from=%@ half=%d caption=%@",
         url ?: @"nil", pn, ef, half ? 1 : 0, c]);
    [self hook102_finalJumpUrl:url pageName:pn enterFrom:ef
        isHalfScreen:half clickTime:ct urlParams:up trackData:td
        ges:g fromCaption:c];
    LCSearchChainLog101(@"final-exit", self, @"");
}
- (void)hook102_finalJumpUrlD:(id)url pageName:(id)pn enterFrom:(id)ef
    isHalfScreen:(BOOL)half clickTime:(double)ct urlParams:(id)up
    trackData:(id)td ges:(id)g fromCaption:(id)c {
    LCSearchChainLog101(@"final-enter", self,
        [NSString stringWithFormat:@"url=%@ page=%@ from=%@ half=%d caption=%@",
         url ?: @"nil", pn, ef, half ? 1 : 0, c]);
    [self hook102_finalJumpUrlD:url pageName:pn enterFrom:ef
        isHalfScreen:half clickTime:ct urlParams:up trackData:td
        ges:g fromCaption:c];
    LCSearchChainLog101(@"final-exit", self, @"");
}
- (BOOL)hook102_handleGes:(id)g searchUrl:(id)url itemID:(id)iid
    clickTime:(id)ct launch:(id)ls currentVC:(id)vc prefetch:(BOOL)pf
    middle:(BOOL)mid phWord:(id)pw videoInfo:(id)vi author:(id)au
    enterFrom:(id)ef pageName:(id)pn fresh:(id)fr isHalfScreen:(BOOL)half {
    LCSearchChainLog101(@"handle-enter", self,
        [NSString stringWithFormat:@"url=%@ page=%@ from=%@ half=%d",
         url ?: @"nil", pn, ef, half ? 1 : 0]);
    BOOL r103 = [self hook102_handleGes:g searchUrl:url itemID:iid clickTime:ct
        launch:ls currentVC:vc prefetch:pf middle:mid phWord:pw
        videoInfo:vi author:au enterFrom:ef pageName:pn fresh:fr
        isHalfScreen:half];
    LCSearchChainLog101(@"handle-exit", self,
        [NSString stringWithFormat:@"result=%d", r103 ? 1 : 0]);
    return r103;
}
- (BOOL)hook102_handleGesD:(id)g searchUrl:(id)url itemID:(id)iid
    clickTime:(double)ct launch:(id)ls currentVC:(id)vc prefetch:(BOOL)pf
    middle:(BOOL)mid phWord:(id)pw videoInfo:(id)vi author:(id)au
    enterFrom:(id)ef pageName:(id)pn fresh:(id)fr isHalfScreen:(BOOL)half {
    LCSearchChainLog101(@"handle-enter", self,
        [NSString stringWithFormat:@"url=%@ page=%@ from=%@ half=%d",
         url ?: @"nil", pn, ef, half ? 1 : 0]);
    BOOL r103 = [self hook102_handleGesD:g searchUrl:url itemID:iid clickTime:ct
        launch:ls currentVC:vc prefetch:pf middle:mid phWord:pw
        videoInfo:vi author:au enterFrom:ef pageName:pn fresh:fr
        isHalfScreen:half];
    LCSearchChainLog101(@"handle-exit", self,
        [NSString stringWithFormat:@"result=%d", r103 ? 1 : 0]);
    return r103;
}
// mac149 Q整数包装:mac102 clickType=Q(unsigned long long时间戳)落进
// id包装,ARC把整数当对象指针接传retain/release,首次闪退后面卡死。
// 整数一律unsigned long long包装,handle返回BOOL对齐原实现。
- (void)hook102_finalJumpUrlQ:(id)url pageName:(id)pn enterFrom:(id)ef
    isHalfScreen:(BOOL)half clickTime:(unsigned long long)ct urlParams:(id)up
    trackData:(id)td ges:(id)g fromCaption:(id)c {
    LCSearchChainLog101(@"final-enter", self,
        [NSString stringWithFormat:@"url=%@ page=%@ from=%@ half=%d caption=%@ clickTime=%llu",
         url ?: @"nil", pn, ef, half ? 1 : 0, c, ct]);
    [self hook102_finalJumpUrlQ:url pageName:pn enterFrom:ef
        isHalfScreen:half clickTime:ct urlParams:up trackData:td
        ges:g fromCaption:c];
    LCSearchChainLog101(@"final-exit", self, @"");
}
- (BOOL)hook102_handleGesQ:(id)g searchUrl:(id)url itemID:(id)iid
    clickTime:(unsigned long long)ct launch:(id)ls currentVC:(id)vc prefetch:(BOOL)pf
    middle:(BOOL)mid phWord:(id)pw videoInfo:(id)vi author:(id)au
    enterFrom:(id)ef pageName:(id)pn fresh:(id)fr isHalfScreen:(BOOL)half {
    LCSearchChainLog101(@"handle-enter", self,
        [NSString stringWithFormat:@"url=%@ page=%@ from=%@ half=%d clickTime=%llu",
         url ?: @"nil", pn, ef, half ? 1 : 0, ct]);
    BOOL r103 = [self hook102_handleGesQ:g searchUrl:url itemID:iid clickTime:ct
        launch:ls currentVC:vc prefetch:pf middle:mid phWord:pw
        videoInfo:vi author:au enterFrom:ef pageName:pn fresh:fr
        isHalfScreen:half];
    LCSearchChainLog101(@"handle-exit", self,
        [NSString stringWithFormat:@"result=%d", r103 ? 1 : 0]);
    return r103;
}
// mac149 路由派发面:只记search/aweme/snssdk,防刷屏;记接收/拒绝。
static BOOL LCIsSearchRoute102(NSURL *url) {
    NSString *u = url.absoluteString.lowercaseString ?: @"";
    return [u containsString:@"search"] || [u hasPrefix:@"aweme:"] ||
           [u hasPrefix:@"snssdk"];
}
- (void)hook102_openURL:(NSURL *)url options:(NSDictionary *)opt
    completionHandler:(void (^)(BOOL))done {
    BOOL hit102 = LCIsSearchRoute102(url);
    if (hit102) LCSearchChainLog101(@"open-url", self,
        [NSString stringWithFormat:@"url=%@", url]);
    [self hook102_openURL:url options:opt completionHandler:^(BOOL ok) {
        if (hit102) LCSearchChainLog101(@"open-url-done", self,
            [NSString stringWithFormat:@"url=%@ success=%d", url, ok ? 1 : 0]);
        if (done) done(ok);
    }];
}
- (BOOL)hook102_openURL:(NSURL *)url {
    BOOL r = [self hook102_openURL:url];
    if (LCIsSearchRoute102(url)) LCSearchChainLog101(@"open-url-legacy",
        self, [NSString stringWithFormat:@"url=%@ result=%d", url, r ? 1 : 0]);
    return r;
}
@end
static BOOL LCSearchChainInstalled101 = NO;
static void LCInstallSearchChainHook101(void) {
    if (LCSearchChainInstalled101) return;
    Class cls = NSClassFromString(@"AWEHPTopBarSearchEntranceController");
    if (!cls) return;
    struct { SEL orig; SEL hook; } pairs[] = {
        { @selector(onDiscoverButtonClicked:),
          @selector(hook101_onDiscoverButtonClicked:) },
        { NSSelectorFromString(@"jumpToSearchWithSearchWord:ges:fromCaption:"),
          @selector(hook101_jumpToSearchWithSearchWord:ges:fromCaption:) },
        { NSSelectorFromString(@"_generateSearchURLWithParams:fromCaption:"),
          @selector(hook101_generateSearchURLWithParams:fromCaption:) },
        { NSSelectorFromString(@"p_shouldHideSearchEntranceForCurrentTopTab"),
          @selector(hook101_shouldHideSearchEntrance) },
    };
    int installed = 0;
    for (int i = 0; i < 4; i++) {
        Method orig = class_getInstanceMethod(cls, pairs[i].orig);
        if (!orig) continue;
        IMP imp = class_getMethodImplementation(NSObject.class, pairs[i].hook);
        if (!class_addMethod(cls, pairs[i].hook, imp,
                             method_getTypeEncoding(orig))) continue;
        method_exchangeImplementations(orig,
            class_getInstanceMethod(cls, pairs[i].hook));
        installed++;
    }
    // mac149 撤mac102叠加探针:handle/final/openURL三层钩子不再安装
    // (mac102闪退卡死/mac103点多闪退死在handle-exit后final-enter前,
    // 双swizzle openURL亦嫌疑)。实现保留休眠不装,改记原版改写账。

    // mac149 只装final一个exact签名钩子(Q+BOOL),不叠handle/openURL。
    {
        SEL fsel113 = NSSelectorFromString(@"_performFinalSearchJumpWithUrl:pageName:enterFrom:isHalfScreen:clickIntoSearchTime:urlParams:trackData:ges:fromCaption:");
        Method fm113 = class_getInstanceMethod(cls, fsel113);
        const char *enc113 = fm113 ? method_getTypeEncoding(fm113) : "";
        NSMutableString *types113 = [NSMutableString string];
        for (const char *e113 = enc113; *e113; e113++)
            if (!isdigit((unsigned char)*e113)) [types113 appendFormat:@"%c", *e113];
        BOOL ok113 = [types113 isEqualToString:@"v@:@@@BQ@@@B"];
        if (fm113 && ok113) {
            SEL hsel113 = @selector(hook113_finalJumpUrl:pageName:enterFrom:isHalfScreen:clickTime:urlParams:trackData:ges:fromCaption:);
            IMP himp113 = class_getMethodImplementation(NSObject.class, hsel113);
            if (class_addMethod(cls, hsel113, himp113, enc113)) {
                method_exchangeImplementations(fm113, class_getInstanceMethod(cls, hsel113));
                installed++;
            }
        }
        // context更新入口清单(只读)
        NSMutableString *ctx113 = [NSMutableString string];
        unsigned int mc113 = 0; Method *ml113 = class_copyMethodList(cls, &mc113);
        for (unsigned int i113=0;i113<mc113;i113++) {
            NSString *n113 = NSStringFromSelector(method_getName(ml113[i113]));
            NSString *low113 = n113.lowercaseString;
            if ([low113 containsString:@"context"] || [low113 containsString:@"update"] || [low113 containsString:@"enter"])
                [ctx113 appendFormat:@"%@;", n113];
        }
        if (ml113) free(ml113);
        NSString *line113 = [NSString stringWithFormat:@"mac149 probe search-final-install enc=%@ ok=%d ctxMethods=[%@]", types113, ok113?1:0, ctx113];
        LCGuestLogWrite(line113, line113);
        LCRecognizeEvidence(@"search-chain", line113);
    }
    // mac149 handle钩:编码严格对齐B@:@@@Q@@BB@@@@@@B才装,
    // currentVC记账+tabbar/nil条件替换selTop,不叠openURL。
    {
        SEL hsel130 = NSSelectorFromString(@"_handleGestureLogicWithGes:searchUrl:itemID:clickIntoSearchTime:launchTaskSessionIdentifier:currentVC:gsTouchPrefetch:isMiddlePrelayout:searchVideoPHWord:currentVideoInfo:itemAuthorId:enterFrom:pageName:lifeHomepageFreshType:isHalfScreen:");
        Method hm130 = class_getInstanceMethod(cls, hsel130);
        const char *enc130 = hm130 ? method_getTypeEncoding(hm130) : "";
        NSMutableString *types130 = [NSMutableString string];
        for (const char *e130 = enc130; *e130; e130++) {
            if (*e130 == '"') { while (*++e130 && *e130 != '"') {} if (!*e130) break; continue; }
            if (!isdigit((unsigned char)*e130)) [types130 appendFormat:@"%c", *e130];
        }
        BOOL ok130 = [types130 isEqualToString:@"B@:@@@Q@@BB@@@@@@B"];
        if (hm130 && ok130) {
            SEL hook130 = @selector(hook130_handleGes:searchUrl:itemID:clickTime:launch:currentVC:prefetch:middle:phWord:videoInfo:author:enterFrom:pageName:fresh:isHalfScreen:);
            IMP himp130 = class_getMethodImplementation(NSObject.class, hook130);
            if (class_addMethod(cls, hook130, himp130, enc130)) {
                method_exchangeImplementations(hm130,
                    class_getInstanceMethod(cls, hook130));
                installed++;
            }
        }
        NSString *line130 = [NSString stringWithFormat:
            @"mac149 probe search-handle130 part=install enc=%@ ok=%d",
            types130, ok130 ? 1 : 0];
        LCGuestLogWrite(line130, line130);
        LCRecognizeEvidence(@"search-handle130", line130);
    }
    if (installed > 0) {
        LCSearchChainInstalled101 = YES;
        NSString *line = [NSString stringWithFormat:
            @"mac149 probe search-chain what=hook-installed cls=%@ count=%d",
            NSStringFromClass(cls), installed];
        LCGuestLogWrite(line, line);
        LCRecognizeEvidence(@"search-chain", line);
    }
}
static void LCScheduleSearchFallback90(UIView *hit, UIWindow *win, UIEvent *evt93, NSSet<UITouch *> *touches93) {
    (void)evt93; (void)touches93;
    if (!hit || !win) return;
    NSString *cls = NSStringFromClass(hit.class);
    // mac149 搜索探针判定放宽:mac97用户前台点搜索好几次账0条,判定只认
    // 类名含Entrance/Search可能漏。调用方顶部区域(y<140)触摸无条件
    // 排采样,hit类名原样记search-state,不靠类名猜入口。
    BOOL topTouch98 = NO;
    for (UITouch *tt98 in touches93) {
        if ([tt98 locationInView:win].y < 140) { topTouch98 = YES; break; }
    }
    if ([cls containsString:@"LeftSideBar"]) return; // mac149 侧边栏误记排除
    if (!topTouch98 && ![cls containsString:@"Entrance"] &&
        ![cls containsString:@"Search"] && ![cls containsString:@"search"]) return;
    if ([cls containsString:@"Entrance"] || [cls containsString:@"Search"] ||
        [cls containsString:@"search"])
        LCLastSearchTouch99 = [NSDate date].timeIntervalSince1970; // mac149 导航探针时间锚
    if ([cls containsString:@"Entrance"] || [cls containsString:@"Search"])
        LCInstallSearchChainHook101(); // mac149 handler自省退役(真名已实锤)
    LCWindowSnapshot99(@"search-touch");
    NSString *before = LCTopSignature90(win);
    __weak UIView *weakHit = hit;
    __weak UIWindow *weakWin = win;
    for (NSNumber *delay in @[@0.45]) { // mac149 五点采样砍到一点
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
            (int64_t)(delay.doubleValue * NSEC_PER_SEC)),
            dispatch_get_main_queue(), ^{
            UIView *h = weakHit; UIWindow *w = weakWin;
            if (!h || !w) return;
            LCSearchStateProbe96(h, w,
                [NSString stringWithFormat:@"%.2fs", delay.doubleValue], before);
        });
    }
}
// mac81 辨认器病历本:同类毛病自动认+留账,单独证据文件不跟流水日志挤,
// 只记变化去重计数,异步批量写不挡使用,上限轮转不丢关键账。
static void LCRecognizeEvidence(NSString *kind, NSString *detail) {
    static NSMutableDictionary<NSString *, NSNumber *> *counts = nil;
    static NSMutableDictionary<NSString *, NSNumber *> *lastAt = nil;
    static dispatch_queue_t q = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        counts = [NSMutableDictionary dictionary];
        lastAt = [NSMutableDictionary dictionary];
        q = dispatch_queue_create("ferris.evidence", DISPATCH_QUEUE_SERIAL);
    });
    NSString *app = NSUserDefaults.lcGuestAppId ?: @"-";
    NSString *key = [NSString stringWithFormat:@"%@|%@", app, kind];
    NSTimeInterval now = [NSDate date].timeIntervalSince1970;
    @synchronized ([NSUserDefaults class]) {
        counts[key] = @([counts[key] integerValue] + 1);
        // mac149 搜索/文件选择器探针走evidence且不节流:mac95刷屏挤tail丢账
        BOOL urgent96 = [kind containsString:@"url-rewrite"] || [kind containsString:@"fix-file-picker"] || [kind containsString:@"picker"] || [kind containsString:@"search"]  || [kind containsString:@"window"] || [kind containsString:@"nav-"] || [kind containsString:@"vc-appear"]; // mac149 window/nav探针不节流防挤账
        if (!urgent96 && now - [lastAt[key] doubleValue] < 10.0) return;
        lastAt[key] = @(now);
    }
    NSInteger count = [counts[key] integerValue];
    NSString *line = [NSString stringWithFormat:
        @"mac149 evidence t=%.3f app=%@ kind=%@ count=%ld %@\n",
        now, app, kind, (long)count, detail ?: @""];
    dispatch_async(q, ^{
        @synchronized ([NSUserDefaults class]) {
          // mac149 双写:appGroup+客体Documents,任一路径通账就不丢
          NSMutableArray<NSString *> *paths82 = [NSMutableArray array];
          NSString *group = [NSUserDefaults lcAppGroupPath];
          if (group.length)
              [paths82 addObject:[group stringByAppendingPathComponent:@"ferris-evidence.log"]];
          NSString *docs82 = [NSSearchPathForDirectoriesInDomains(
              NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
          if (docs82.length)
              [paths82 addObject:[docs82 stringByAppendingPathComponent:@"ferris-evidence.log"]];
          // mac149 证据写路定层:mac97客体行只进Documents、共享区副本0行,
          // 旧版写失败静默continue分不清路径空/沙盒拒。记每路结果,
          // 共享区失败时往Documents副本补一行write-diag(60秒节流)。
          static NSTimeInterval lastDiag98 = 0;
          NSMutableString *diag98 = [NSMutableString string];
          for (NSString *path in paths82) {
            NSFileManager *fm = [NSFileManager defaultManager];
            NSDictionary *attr = [fm attributesOfItemAtPath:path error:nil];
            if ([attr fileSize] > 256 * 1024) {
                NSString *old = [path stringByAppendingString:@".1"];
                [fm removeItemAtPath:old error:nil];
                [fm moveItemAtPath:path toPath:old error:nil];
            }
            BOOL created98 = YES;
            if (![fm fileExistsAtPath:path])
                created98 = [fm createFileAtPath:path contents:nil attributes:nil];
            NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
            BOOL isGroup98 = group.length && [path hasPrefix:group];
            if (!fh) {
                [diag98 appendFormat:@"%@:fh-nil created=%d errno=%d ",
                 isGroup98 ? @"group" : @"docs", created98 ? 1 : 0, errno];
                continue;
            }
            BOOL ok98 = YES;
            @try { [fh seekToEndOfFile]; [fh writeData:[line dataUsingEncoding:NSUTF8StringEncoding]]; }
            @catch (__unused NSException *e) { ok98 = NO; }
            [fh closeFile];
            [diag98 appendFormat:@"%@:%@ ", isGroup98 ? @"group" : @"docs",
             ok98 ? @"ok" : @"write-exc"];
          }
          if (!group.length) [diag98 appendString:@"group:path-nil "];
          BOOL groupOk98 = [diag98 containsString:@"group:ok"];
          NSTimeInterval now98 = [NSDate date].timeIntervalSince1970;
          if (!groupOk98 && docs82.length && now98 - lastDiag98 >= 60.0) {
              lastDiag98 = now98;
              NSString *dpath98 = [docs82 stringByAppendingPathComponent:@"ferris-evidence.log"];
              NSFileHandle *dfh98 = [NSFileHandle fileHandleForWritingAtPath:dpath98];
              if (dfh98) {
                  NSString *dline98 = [NSString stringWithFormat:
                      @"mac149 evidence-write-diag t=%.3f app=%@ groupPath=%@ results=%@\n",
                      now98, app, group ?: @"-", diag98];
                  @try { [dfh98 seekToEndOfFile];
                         [dfh98 writeData:[dline98 dataUsingEncoding:NSUTF8StringEncoding]]; }
                  @catch (__unused NSException *e) {}
                  [dfh98 closeFile];
              }
          }
        }
    });
}
static BOOL LCIsRenderLayerView(UIView *v) {
    NSString *cls = NSStringFromClass(v.class);
    NSString *layerCls = NSStringFromClass(v.layer.class);
    return [cls containsString:@"MTKView"] || [cls containsString:@"Metal"] ||
           [layerCls containsString:@"Metal"] || [layerCls containsString:@"AVPlayerLayer"];
}
// mac61 探针补证据:客体几何快照。Blued 读到 vs=320 仍右切,断点在
// vs->scene->window->root->内部布局哪层没证据;Dokkan vs 初值/后值
// 不一致也缺时序。只读快照,不改任何 frame/bounds/transform。
static NSTimeInterval LCMac59StartAt = 0;
static void LCMac59GeomSnapshot(NSString *reason) {
    if (LCMac59StartAt == 0) LCMac59StartAt = [NSDate date].timeIntervalSince1970;
    CGSize vs = CGSizeZero;
    BOOL hasVS = LCVirtualScreenSize(&vs);
    NSMutableString *wins = [NSMutableString string];
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        UIWindowScene *ws = (UIWindowScene *)scene;
        for (UIWindow *win in ws.windows) {
            UIView *root = win.rootViewController.view;
            CGFloat widest = 0;
            NSString *widestCls = @"-";
            for (UIView *sub in root.subviews) {
                if (sub.frame.size.width > widest) {
                    widest = sub.frame.size.width;
                    widestCls = NSStringFromClass(sub.class);
                }
            }
            [wins appendFormat:@"[scene=%.0fx%.0f win=%.0fx%.0f@%.0f,%.0f root=%.0fx%.0f widest=%.0f:%@ subs=%lu]",
             ws.coordinateSpace.bounds.size.width, ws.coordinateSpace.bounds.size.height,
             win.bounds.size.width, win.bounds.size.height,
             win.frame.origin.x, win.frame.origin.y,
             root.bounds.size.width, root.bounds.size.height,
             widest, widestCls, (unsigned long)root.subviews.count];
        }
    }
    NSString *line = [NSString stringWithFormat:
        @"mac61 probe geom app=%@ t=%.2f reason=%@ vs=%@%.0fx%.0f wins=%@",
        NSUserDefaults.lcGuestAppId ?: @"-",
        [NSDate date].timeIntervalSince1970 - LCMac59StartAt, reason,
        hasVS ? @"" : @"none ", vs.width, vs.height,
        wins.length ? wins : @"-"];
    LCGuestLogWrite(line, line);
}
// mac56 单一 once 安装虚拟屏 UIScreen 钩子,构造期与 setDelegate 共用,
// 防重复 swizzle 把钩子换回去。
// mac72 GO分页传播:客体分页scrollView页宽按启动原生宽缓存,viewport
// 撑宽537后多97露出下一页。vs尺寸一变,通用把横向分页contentSize/
// offset按新页宽同代重排(只认contentSize≈整数页x旧宽的分页容器,
// 不写死bundle),并强制整窗重布局让缓存屏宽的布局重算。

// mac79 约束探针+改约束:mac75 实锤页子视图找到也挪了(pagesMoved=2),
// 但下一轮 whole/页宽弹回 880/440,frame 改动被客体 autolayout 约束
// 或 layoutSubviews 弹回。本轮:落位前探整页容器+页的约束(tamic/
// 宽/leading 等全打日志定层),通用改与旧页宽/整页宽相等的宽约束
// constant、页位 leading 约束 constant 到新宽(退出反向同路),不写死
// bundle/类名;尾部 layoutIfNeeded 后加存活探针,whole=1074/页=537
// 保持才算落位存活。三等分不动。
static NSString *LCAttrName77(NSLayoutAttribute a) {
    switch (a) {
        case NSLayoutAttributeLeft: return @"left";
        case NSLayoutAttributeRight: return @"right";
        case NSLayoutAttributeTop: return @"top";
        case NSLayoutAttributeBottom: return @"bottom";
        case NSLayoutAttributeLeading: return @"leading";
        case NSLayoutAttributeTrailing: return @"trailing";
        case NSLayoutAttributeWidth: return @"width";
        case NSLayoutAttributeHeight: return @"height";
        case NSLayoutAttributeCenterX: return @"centerX";
        case NSLayoutAttributeCenterY: return @"centerY";
        default: return [NSString stringWithFormat:@"attr%ld", (long)a];
    }
}
static NSInteger LCAdjustConstraints77(UIView *view, CGFloat oldW, CGFloat newW,
                                       CGFloat oldX, CGFloat newX, NSString *role) {
    NSMutableSet<NSLayoutConstraint *> *seen = [NSMutableSet set];
    NSMutableArray<NSLayoutConstraint *> *all = [NSMutableArray array];
    [all addObjectsFromArray:view.constraints];
    NSInteger depth = 0;
    for (UIView *anc = view.superview; anc && depth < 3; anc = anc.superview, depth++) // mac149 回退祖先搜索6->3
        [all addObjectsFromArray:anc.constraints];
    NSInteger adjusted = 0, dumped = 0;
    for (NSLayoutConstraint *c in all) {
        if ([seen containsObject:c]) continue;
        [seen addObject:c];
        if (c.firstItem != view && c.secondItem != view) continue;
        if (dumped < ([role isEqualToString:@"fullwidth"] ? 0 : 24)) { // mac79 全宽枚举量大不逐条刷约束日志
            dumped++;
            NSString *line = [NSString stringWithFormat:
                @"mac149 probe constraint app=%@ role=%@ view=%@ tamic=%d first=%@.%@ rel=%ld second=%@.%@ mult=%.3f const=%.1f prio=%.0f active=%d",
                NSUserDefaults.lcGuestAppId ?: @"-", role,
                NSStringFromClass(view.class),
                view.translatesAutoresizingMaskIntoConstraints ? 1 : 0,
                c.firstItem ? NSStringFromClass([c.firstItem class]) : @"nil",
                LCAttrName77(c.firstAttribute), (long)c.relation,
                c.secondItem ? NSStringFromClass([c.secondItem class]) : @"nil",
                c.secondItem ? LCAttrName77(c.secondAttribute) : @"-",
                c.multiplier, c.constant, c.priority, c.active ? 1 : 0];
            LCGuestLogWrite(line, line);
        }
        if (!c.active || c.relation != NSLayoutRelationEqual) continue;
        // 宽约束 constant=旧宽 -> 新宽(页 440->537,整页 880->1074)
        if (c.firstItem == view && c.firstAttribute == NSLayoutAttributeWidth &&
            !c.secondItem && fabs(c.constant - oldW) <= 2 &&
            fabs(newW - oldW) > 2) {
            c.constant = newW;
            adjusted++;
            continue;
        }
        // 页位 leading/left constant=旧页位 -> 新页位
        if (c.firstItem == view &&
            (c.firstAttribute == NSLayoutAttributeLeading ||
             c.firstAttribute == NSLayoutAttributeLeft) &&
            c.secondItem == view.superview &&
            (c.secondAttribute == NSLayoutAttributeLeading ||
             c.secondAttribute == NSLayoutAttributeLeft) &&
            fabs(c.constant - oldX) <= 2 && fabs(newX - oldX) > 2) {
            c.constant = newX;
            adjusted++;
            continue;
        }
        // 反向 leading:superview.leading = view.leading + const(-旧页位)
        if (c.secondItem == view &&
            (c.secondAttribute == NSLayoutAttributeLeading ||
             c.secondAttribute == NSLayoutAttributeLeft) &&
            c.firstItem == view.superview &&
            (c.firstAttribute == NSLayoutAttributeLeading ||
             c.firstAttribute == NSLayoutAttributeLeft) &&
            fabs(c.constant + oldX) <= 2 && fabs(newX - oldX) > 2) {
            c.constant = -newX;
            adjusted++;
            continue;
        }
    }
    // mac149 回退mac90-93约束改写:改centerX/trailing常数不存不还+宽钉
    // 把抖音顶栏揉乱搜索图标裁出窗外。只保留原有宽constant/leading调整。
    NSString *sum = [NSString stringWithFormat:
        @"mac149 probe constraint-sum app=%@ role=%@ view=%@ tamic=%d dumped=%ld adjusted=%ld %.0f->%.0f x%.0f->%.0f",
        NSUserDefaults.lcGuestAppId ?: @"-", role,
        NSStringFromClass(view.class),
        view.translatesAutoresizingMaskIntoConstraints ? 1 : 0,
        (long)dumped, (long)adjusted, oldW, newW, oldX, newX];
    LCGuestLogWrite(sum, sum);
    return adjusted;
}
static CGSize LCRealScreenSize72 = {0, 0};
static CGSize LCEffectiveScreenSize72 = {0, 0};
static NSUInteger LCWidthGen81 = 0;
static BOOL LCRestoreArmed81 = NO;
static BOOL LCPrevHasVS81 = NO;
static NSInteger LCNoVSBeats81 = 0;
// mac149 candidates=0 彻底停手账:同宽对 noop 过就记死,30秒内同对
// 再进直接返回不走树不 layoutIfNeeded 全窗——抖音搜索页停住声音
// 还在,33行 paging 空转全窗重排搅主线程是嫌疑之一。宽对变了才解。
static CGFloat LCNoopOldW83 = 0, LCNoopNewW83 = 0;
static CFTimeInterval LCNoopAt83 = 0;
static NSInteger LCPagingRelayout72(CGSize oldSize, CGSize newSize) {
    if (oldSize.width < 50 || newSize.width < 50) return 0;
    if (fabs(oldSize.width - newSize.width) < 2) return 0;
    // 双向锁:440->489 noop 后 489->440 再 noop 会互相解锁横跳,
    // 同一对宽任一方向30秒内都不再走树。真还原走看门狗清锁路。
    if (((fabs(oldSize.width - LCNoopOldW83) <= 2 &&
          fabs(newSize.width - LCNoopNewW83) <= 2) ||
         (fabs(oldSize.width - LCNoopNewW83) <= 2 &&
          fabs(newSize.width - LCNoopOldW83) <= 2)) &&
        CACurrentMediaTime() - LCNoopAt83 < 30.0) { // mac149 noop锁回30s:8s空转又回来搅搜索/播放,真还原走清锁路不受影响
        return 0; // mac149 同对已证 noop,彻底停手不空转
    }
    // mac74 定层:mac72 paging-fix 全日志0条根因是 LCGuestLogIsKey
    // 放行名单只有 mac57/mac61 probe,mac72 行被门控掐掉,异步跑没跑
    // 都看不见。本轮:放行名单补 mac72/mac74/mac65;重排改同步执行
    // (轮询本就在主队列),进入/完成双探针;判据放宽并把页面子视图
    // 跟宽——GO 内容停440黑条97,是分页页子视图 frame/约束停旧宽,
    // 只改 contentSize/offset 不够,页容器须按新页宽重排内部才重布局。
    NSString *enter = [NSString stringWithFormat:
        @"mac149 probe paging-fix-enter app=%@ %.0fx%.0f->%.0fx%.0f",
        NSUserDefaults.lcGuestAppId ?: @"-",
        oldSize.width, oldSize.height, newSize.width, newSize.height];
    LCGuestLogWrite(enter, enter);
    NSInteger fixed = 0, pagesMoved = 0, candidates = 0, constraintsAdjusted = 0;
    NSMutableArray<NSArray *> *survive76 = [NSMutableArray array];
    NSMutableArray<UIView *> *stack = [NSMutableArray array];
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *win in ((UIWindowScene *)scene).windows) [stack addObject:win];
    }
    while (stack.count) {
        UIView *v = stack.lastObject; [stack removeLastObject];
        [stack addObjectsFromArray:v.subviews];
        if (![v isKindOfClass:UIScrollView.class]) continue;
        UIScrollView *sv = (UIScrollView *)v;
        if (!sv.pagingEnabled) continue;
        candidates++;
        CGFloat cw = sv.contentSize.width;
        // 页数:contentSize 可能已被 scene 撑宽改掉,旧宽/新宽/bounds
        // 三口径取能整除者;都不整除按 bounds 宽估页数(至少2页才动)。
        NSInteger pages = 0;
        for (NSNumber *basis in @[@(oldSize.width), @(newSize.width), @(sv.bounds.size.width)]) {
            CGFloat b = basis.doubleValue;
            if (b < 50) continue;
            NSInteger pf = (NSInteger)llround(cw / b);
            if (pf >= 2 && fabs(cw - pf * b) <= 2) { pages = pf; break; }
        }
        if (pages < 2 && cw > newSize.width * 1.3) {
            // mac79 二次进入兜底:contentSize 已是新宽口径(重进时客体
            // 按 537 重建)旧口径整除全 miss 时按新宽估页数再落位。
            NSInteger pf = (NSInteger)llround(cw / newSize.width);
            if (pf >= 2) pages = pf;
        }
        if (pages < 2) {
            NSString *skip = [NSString stringWithFormat:
                @"mac149 probe paging-skip app=%@ sv=%@ bounds=%.0fx%.0f content=%.0fx%.0f offset=%.0f hidden=%d paging=%d",
                NSUserDefaults.lcGuestAppId ?: @"-",
                NSStringFromClass(sv.class), sv.bounds.size.width,
                sv.bounds.size.height, cw, sv.contentSize.height,
                sv.contentOffset.x, sv.hidden ? 1 : 0,
                sv.pagingEnabled ? 1 : 0];
            LCGuestLogWrite(skip, skip);
            continue;
        }
        CGFloat idxBasis = fabs(cw - pages * newSize.width) <= 2 ? newSize.width : oldSize.width;
        NSInteger idx = (NSInteger)llround(sv.contentOffset.x / MAX(idxBasis, 1));
        idx = MAX(0, MIN(idx, pages - 1));
        // mac74 页子视图清单探针:mac73 pagesMoved=0,判据(宽≈旧宽
        // 且 x 整数页位)没命中。先把候选分页容器全部直接子视图
        // 类名/frame/hidden 打出来定层,再放宽重排:高≈容器高、
        // 宽在[0.5,1.3]x旧宽、x≈整数页x旧宽(容差0.25页)的子视图
        // 按 x 排序逐页落位新页宽,内部 autolayout 跟宽填满。
        NSMutableString *dump = [NSMutableString string];
        for (UIView *sub in sv.subviews) {
            [dump appendFormat:@"[%@ %.0f,%.0f %.0fx%.0f h=%d]",
             NSStringFromClass(sub.class), sub.frame.origin.x,
             sub.frame.origin.y, sub.frame.size.width,
             sub.frame.size.height, sub.hidden ? 1 : 0];
        }
        NSString *dumpLine = [NSString stringWithFormat:
            @"mac149 probe page-subviews app=%@ sv=%@ bounds=%.0fx%.0f content=%.0fx%.0f offset=%.0f pages=%ld subs=%@",
            NSUserDefaults.lcGuestAppId ?: @"-",
            NSStringFromClass(sv.class), sv.bounds.size.width,
            sv.bounds.size.height, cw, sv.contentSize.height,
            sv.contentOffset.x, (long)pages, dump];
        LCGuestLogWrite(dumpLine, dumpLine);
        // mac75 递归整页容器:mac74 清单实锤 GO 分页容器直接子层只有
        // 一个 880=2x440 整页容器,真页子视图在它下一层,判据在直接
        // 子层无对象 pagesMoved 恒0。本轮:直接子层找不到逐页子视图
        // 时,进宽≈pagesx旧宽的整页容器子层找页子视图逐页落位,并把
        // 整页容器宽改 pagesx新宽;通用不写死 bundle/类名,三等分不动。
        NSMutableArray<UIView *> *pageViews = [NSMutableArray array];
        NSMutableArray<UIView *> *wholeContainers = [NSMutableArray array];
        for (UIView *page in sv.subviews) {
            CGRect f = page.frame;
            if (f.size.height < sv.bounds.size.height * 0.7) continue;
            if (fabs(f.size.width - pages * oldSize.width) <= oldSize.width * 0.3 &&
                f.size.width > oldSize.width * 1.3) {
                [wholeContainers addObject:page];
                continue;
            }
            if (f.size.width < oldSize.width * 0.5 ||
                f.size.width > oldSize.width * 1.3) continue;
            CGFloat pageIdxF = f.origin.x / oldSize.width;
            if (fabs(pageIdxF - llround(pageIdxF)) > 0.25) continue;
            [pageViews addObject:page];
        }
        if (pageViews.count < 2) {
            for (UIView *whole in wholeContainers) {
                NSMutableString *ndump = [NSMutableString string];
                NSMutableArray<UIView *> *nested = [NSMutableArray array];
                for (UIView *page in whole.subviews) {
                    CGRect f = page.frame;
                    [ndump appendFormat:@"[%@ %.0f,%.0f %.0fx%.0f h=%d]",
                     NSStringFromClass(page.class), f.origin.x, f.origin.y,
                     f.size.width, f.size.height, page.hidden ? 1 : 0];
                    if (f.size.height < sv.bounds.size.height * 0.7) continue;
                    if (f.size.width < oldSize.width * 0.5 ||
                        f.size.width > oldSize.width * 1.3) continue;
                    CGFloat pageIdxF = f.origin.x / oldSize.width;
                    if (fabs(pageIdxF - llround(pageIdxF)) > 0.25) continue;
                    [nested addObject:page];
                }
                NSString *nline = [NSString stringWithFormat:
                    @"mac149 probe page-nested app=%@ whole=%@ %.0fx%.0f subs=%@",
                    NSUserDefaults.lcGuestAppId ?: @"-",
                    NSStringFromClass(whole.class), whole.frame.size.width,
                    whole.frame.size.height, ndump];
                LCGuestLogWrite(nline, nline);
                constraintsAdjusted += LCAdjustConstraints77(whole,
                    pages * oldSize.width, pages * newSize.width,
                    whole.frame.origin.x, whole.frame.origin.x, @"whole");
                [survive76 addObject:@[whole, @(pages * newSize.width), @"whole"]];
                if (nested.count >= 2 && (NSInteger)nested.count <= pages + 2) {
                    [pageViews addObjectsFromArray:nested];
                    CGRect wf = whole.frame;
                    wf.size.width = pages * newSize.width;
                    whole.frame = wf;
                    [whole setNeedsLayout];
                } else {
                    // 子层无逐页子视图(autolayout 约束排):整页容器改宽
                    // 后强制内部重布局,看约束跟不跟宽。
                    CGRect wf = whole.frame;
                    wf.size.width = pages * newSize.width;
                    whole.frame = wf;
                    [whole setNeedsLayout];
                    [whole layoutIfNeeded];
                }
            }
        }
        [pageViews sortUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
            return a.frame.origin.x < b.frame.origin.x ? NSOrderedAscending
                 : a.frame.origin.x > b.frame.origin.x ? NSOrderedDescending
                 : NSOrderedSame;
        }];
        if ((NSInteger)pageViews.count >= 2 &&
            (NSInteger)pageViews.count <= pages + 2) {
            NSInteger pi = 0;
            for (UIView *page in pageViews) {
                constraintsAdjusted += LCAdjustConstraints77(page,
                    oldSize.width, newSize.width,
                    pi * oldSize.width, pi * newSize.width, @"page");
                [survive76 addObject:@[page, @(newSize.width), @"page"]];
                CGRect f = page.frame;
                f.origin.x = pi * newSize.width;
                f.size.width = newSize.width;
                page.frame = f;
                [page setNeedsLayout];
                pagesMoved++;
                pi++;
            }
        }
        sv.clipsToBounds = YES; // mac149 相邻页两侧露出=重复裁切填边,分页容器裁剪
        for (UIView *pv91 in pageViews) pv91.clipsToBounds = YES;
        for (UIView *wv91 in wholeContainers) wv91.clipsToBounds = YES;
        sv.contentSize = CGSizeMake(pages * newSize.width, sv.contentSize.height);
        sv.contentOffset = CGPointMake(idx * newSize.width, sv.contentOffset.y);
        if ([sv isKindOfClass:UICollectionView.class])
            [((UICollectionView *)sv).collectionViewLayout invalidateLayout];
        fixed++;
    }
    // mac79 全容器枚举:mac76 交友分页约束改对存活,但聊天页黑条、
    // 顶栏底栏没跟宽——它们不是分页容器,candidates 只命中交友一个。
    // 通用枚举全部左对齐全宽视图(宽≈旧宽、x≈0、父宽已新宽,含隐藏
    // 页/tab),按深度浅->深逐个改宽约束 constant+frame 到新宽;顶底
    // 栏/聊天容器/列表全覆盖,不写死 bundle/类名,三等分不动。退出
    // 还原同路反向。居中固定宽卡 x!=0 不误伤。
    {
        NSMutableArray<NSArray *> *fw = [NSMutableArray array];
        NSMutableArray<NSArray *> *walk = [NSMutableArray array];
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *win in ((UIWindowScene *)scene).windows)
                [walk addObject:@[win, @0]];
        }
        while (walk.count) {
            NSArray *e = walk.lastObject; [walk removeLastObject];
            UIView *v = e[0]; NSInteger depth = [e[1] integerValue];
            for (UIView *sub in v.subviews)
                [walk addObject:@[sub, @(depth + 1)]];
            if (!v.superview) continue;
            if (LCIsRenderLayerView(v)) continue; // mac81 渲染层天然宽不改
            // mac149 中间左右没拉满:槽位488->634时抖音内容列停原生440,
            // 旧判据只认宽≈oldSize(488)全 miss,黑边留着。放宽认
            // 宽在[0.62*父宽, oldSize+2]、左对齐或居中、父宽已到新宽
            // 的全宽列,逐个撑到父宽。居中固定宽卡(<0.62父宽)不误伤。
            // mac149 中间440黑边根:内容列父容器也停440,旧父宽门槛
            // (parentW>=new-4)把整列挡在门外没撑。改按窗口坐标判:
            // 宽在[0.55*目标,目标-4]、窗口内左对齐或居中、高>=44
            // 的列撑到目标宽,父宽不再当门槛。
            CGFloat targetW88 = newSize.width;
            if (v.frame.size.width > targetW88 - 4) continue;
            if (v.frame.size.width < targetW88 * 0.55) continue;
            if (v.frame.size.height < 36) continue; // mac149 顶栏层高36也撑,弹回层不再漏
            CGRect winRect88 = [v convertRect:v.bounds toView:nil];
            CGFloat centeredX88 = (targetW88 - v.frame.size.width) / 2;
            BOOL wide89 = v.frame.size.width >= targetW88 * 0.70;
            if (!wide89 && fabs(winRect88.origin.x) > 4 &&
                fabs(winRect88.origin.x - centeredX88) > 6) continue; // mac149 590宽顶层x不对齐也撑
            if (wide89 && (winRect88.origin.x < -8 ||
                winRect88.origin.x > targetW88 - v.frame.size.width + 8)) continue;
            [fw addObject:@[v, @(depth)]];
        }
        [fw sortUsingComparator:^NSComparisonResult(NSArray *a, NSArray *b) {
            return [a[1] compare:b[1]];
        }];
        NSInteger fwFixed = 0;
        NSMutableString *fwDump = [NSMutableString string];
        for (NSArray *e in fw) {
            if (fwFixed >= 200) break;
            UIView *v = e[0];
            // mac149 撑到目标宽:frame.x按父窗口偏移反算,窗口内落0
            CGFloat targetW87 = newSize.width;
            if (v.frame.size.width > targetW87 - 4) continue;
            CGRect parentWin88 = [v.superview convertRect:v.superview.bounds toView:nil];
            CGFloat wantX88 = -parentWin88.origin.x;
            constraintsAdjusted += LCAdjustConstraints77(v,
                v.frame.size.width, targetW87, v.frame.origin.x, wantX88, @"fullwidth");
            CGRect f = v.frame; f.origin.x = wantX88; f.size.width = targetW87; v.frame = f;
            [v setNeedsLayout];
            [survive76 addObject:@[v, @(targetW87), @"fullwidth"]];
            if (fwDump.length < 600)
                [fwDump appendFormat:@"[%@ %.0fx%.0f h=%d d=%ld]",
                 NSStringFromClass(v.class), v.frame.size.width,
                 v.frame.size.height, v.hidden ? 1 : 0,
                 (long)[e[1] integerValue]];
            fwFixed++;
        }
        NSString *fwLine = [NSString stringWithFormat:
            @"mac149 probe fullwidth app=%@ %.0f->%.0f candidates=%lu fixed=%ld %@",
            NSUserDefaults.lcGuestAppId ?: @"-",
            oldSize.width, newSize.width,
            (unsigned long)fw.count, (long)fwFixed, fwDump];
        LCGuestLogWrite(fwLine, fwLine);
        fixed += fwFixed > 0 ? 1 : 0;
    }
    // mac79 镜像分辨率:客体窗倍率本来满屏,糊不在这。探针打窗
    // bounds/trait displayScale/实际 scale 定客体源像素;缩小采样
    // bias=-0.5 锐化。逻辑宽不动,只升不降。
    {
        CGFloat scrScale = UIScreen.mainScreen.scale;
        NSMutableString *winDump = [NSMutableString string];
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *win in ((UIWindowScene *)scene).windows) {
                if (win.contentScaleFactor < scrScale)
                    win.contentScaleFactor = scrScale;
                win.layer.contentsScale = MAX(win.layer.contentsScale, scrScale);
                win.layer.minificationFilter = kCAFilterTrilinear;
                win.layer.minificationFilterBias = -0.5;
                [winDump appendFormat:@"[win %.0fx%.0f csf=%.1f contentsScale=%.1f traitScale=%.1f raster=%d]",
                 win.bounds.size.width, win.bounds.size.height,
                 win.contentScaleFactor, win.layer.contentsScale,
                 win.traitCollection.displayScale, win.layer.shouldRasterize];
            }
        }
        NSString *rLine = [NSString stringWithFormat:
            @"mac149 probe render app=%@ screenScale=%.1f %@",
            NSUserDefaults.lcGuestAppId ?: @"-", scrScale, winDump];
        LCGuestLogWrite(rLine, rLine);
    }
    // mac149 真填满靠客体重排不靠拉帧:集合视图失效布局,cell按新宽
    // 重算(player真变宽),不是把440内容裁切重复填边。
    {
        NSMutableArray<UIView *> *cstack91 = [NSMutableArray array];
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *win in ((UIWindowScene *)scene).windows) [cstack91 addObject:win];
        }
        NSInteger coll91 = 0;
        while (cstack91.count && coll91 < 40) {
            UIView *cv91 = cstack91.lastObject; [cstack91 removeLastObject];
            [cstack91 addObjectsFromArray:cv91.subviews];
            if ([cv91 isKindOfClass:UICollectionView.class]) {
                [((UICollectionView *)cv91).collectionViewLayout invalidateLayout];
                [cv91 setNeedsLayout];
                coll91++;
            }
        }
        if (coll91) {
            NSString *cline91 = [NSString stringWithFormat:
                @"mac149 probe collection-invalidate app=%@ count=%ld target=%.0f",
                NSUserDefaults.lcGuestAppId ?: @"-", (long)coll91, newSize.width];
            LCGuestLogWrite(cline91, cline91);
        }
    }
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *win in ((UIWindowScene *)scene).windows) {
            [win setNeedsLayout];
            [win layoutIfNeeded];
        }
    }
    // mac79 存活探针:layoutIfNeeded 后 whole/页宽是否仍新宽,
    // 弹回旧宽说明约束没改中或 layoutSubviews 手算,下轮定层。
    if (survive76.count) {
        NSMutableString *sv76 = [NSMutableString string];
        for (NSArray *e in survive76) {
            UIView *v76 = e[0];
            [sv76 appendFormat:@"[%@ %@ %.0fx%.0f target=%.0f alive=%d]",
             e[2], NSStringFromClass(v76.class),
             v76.frame.size.width, v76.frame.size.height,
             [e[1] doubleValue],
             fabs(v76.frame.size.width - [e[1] doubleValue]) <= 2 ? 1 : 0];
        }
        NSString *svLine = [NSString stringWithFormat:
            @"mac149 probe paging-survive app=%@ constraintsAdjusted=%ld %@",
            NSUserDefaults.lcGuestAppId ?: @"-",
            (long)constraintsAdjusted, sv76];
        LCGuestLogWrite(svLine, svLine);
    }
    // mac149 顶部9层撑后弹回实锤:layout后二遍重撑弹回层+改约束再布局
    {
        NSInteger bounced89 = 0;
        for (NSArray *e in survive76) {
            UIView *v89 = e[0]; CGFloat tw89 = [e[1] doubleValue];
            if (fabs(v89.frame.size.width - tw89) <= 2) continue;
            bounced89++;
            CGRect pw89 = [v89.superview convertRect:v89.superview.bounds toView:nil];
            CGFloat wx89 = -pw89.origin.x;
            if ([e[2] isEqualToString:@"whole"] || [e[2] isEqualToString:@"page"]) wx89 = v89.frame.origin.x;
            constraintsAdjusted += LCAdjustConstraints77(v89, v89.frame.size.width, tw89,
                v89.frame.origin.x, wx89, @"fullwidth2");
            CGRect f89 = v89.frame; f89.origin.x = wx89; f89.size.width = tw89; v89.frame = f89;
            [v89 setNeedsLayout];
        }
        if (bounced89) {
            for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
                if (![scene isKindOfClass:UIWindowScene.class]) continue;
                for (UIWindow *win in ((UIWindowScene *)scene).windows) [win layoutIfNeeded];
            }
            NSString *b89 = [NSString stringWithFormat:
                @"mac149 probe fullwidth-bounce-retry app=%@ bounced=%ld target=%.0f",
                NSUserDefaults.lcGuestAppId ?: @"-", (long)bounced89, newSize.width];
            LCGuestLogWrite(b89, b89);
        }
    }
    // mac149 专项探针:画中画客体侧二遍存活定层。二遍重撑+布局后
    // 逐层还活没活、顶栏层(h<120)弹回几层、collection可见cell
    // 最大宽多少——分清顶栏弹回、cell没真变宽、内容列没撑住。
    if (survive76.count) {
        NSInteger alive92 = 0, topAlive92 = 0, topTotal92 = 0;
        NSMutableString *dead92 = [NSMutableString string];
        for (NSArray *e92 in survive76) {
            UIView *v92 = e92[0]; CGFloat tw92 = [e92[1] doubleValue];
            BOOL ok92 = fabs(v92.frame.size.width - tw92) <= 2;
            if (ok92) alive92++;
            if (v92.frame.size.height < 120) {
                topTotal92++;
                if (ok92) topAlive92++;
            }
            if (!ok92 && dead92.length < 500)
                [dead92 appendFormat:@"[%@ %@ %.0fx%.0f target=%.0f] ",
                 e92[2], NSStringFromClass(v92.class),
                 v92.frame.size.width, v92.frame.size.height, tw92];
        }
        CGFloat cellMax92 = 0; NSInteger cellCount92 = 0;
        NSMutableArray<UIView *> *cstack92 = [NSMutableArray array];
        for (UIScene *scene92 in UIApplication.sharedApplication.connectedScenes) {
            if (![scene92 isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *win92 in ((UIWindowScene *)scene92).windows)
                [cstack92 addObject:win92];
        }
        while (cstack92.count) {
            UIView *cv92 = cstack92.lastObject; [cstack92 removeLastObject];
            [cstack92 addObjectsFromArray:cv92.subviews];
            if ([cv92 isKindOfClass:UICollectionViewCell.class] && !cv92.hidden) {
                cellCount92++;
                if (cv92.frame.size.width > cellMax92)
                    cellMax92 = cv92.frame.size.width;
            }
        }
        NSString *pline92 = [NSString stringWithFormat:
            @"mac149 probe pip-survive2 app=%@ target=%.0f alive=%ld/%lu topAlive=%ld/%ld cellMax=%.0f cells=%ld dead=%@",
            NSUserDefaults.lcGuestAppId ?: @"-", newSize.width,
            (long)alive92, (unsigned long)survive76.count,
            (long)topAlive92, (long)topTotal92, cellMax92, (long)cellCount92,
            dead92.length ? dead92 : @"-"];
        LCGuestLogWrite(pline92, pline92);
        LCRecognizeEvidence(@"pip-survive2", pline92);
    }
    NSString *line = [NSString stringWithFormat:
        @"mac149 probe paging-fix app=%@ %.0fx%.0f->%.0fx%.0f fixed=%ld pagesMoved=%ld candidates=%ld",
        NSUserDefaults.lcGuestAppId ?: @"-",
        oldSize.width, oldSize.height, newSize.width, newSize.height,
        (long)fixed, (long)pagesMoved, (long)candidates];
    LCGuestLogWrite(line, line);
    if (fixed > 0 || pagesMoved > 0)
        LCRecognizeEvidence(newSize.width > oldSize.width ? @"container-not-follow-widen" : @"widen-residue-restore",
            [NSString stringWithFormat:@"%.0f->%.0f fixed=%ld pagesMoved=%ld candidates=%ld",
             oldSize.width, newSize.width, (long)fixed, (long)pagesMoved, (long)candidates]);
    // mac149 candidates=0且fixed=0记noop账并锁同宽对30秒彻底停手
    if (fixed == 0 && pagesMoved == 0) {
        LCNoopOldW83 = oldSize.width; LCNoopNewW83 = newSize.width;
        LCNoopAt83 = CACurrentMediaTime();
        LCRecognizeEvidence(@"paging-noop-stop",
            [NSString stringWithFormat:@"%.0f->%.0f candidates=%ld stopPair=30s",
             oldSize.width, newSize.width, (long)candidates]);
    } else {
        LCNoopOldW83 = 0; LCNoopNewW83 = 0; LCNoopAt83 = 0;
    }
    return fixed + pagesMoved;
}
static void LCVirtualScreenPoll72(void) {
    CGSize vs = CGSizeZero;
    BOOL hasVS = LCVirtualScreenSize(&vs);
    CGSize eff = hasVS ? vs : LCRealScreenSize72;
    if (hasVS) { LCRestoreArmed81 = YES; LCNoVSBeats81 = 0; }
    else if (LCPrevHasVS81) { LCNoVSBeats81 = 1; }
    else if (LCRestoreArmed81) { LCNoVSBeats81++; }
    LCPrevHasVS81 = hasVS;
    // mac80 切回前台强制还原原生宽:VS已清但客体窗仍停拉宽宽
    // (随机app白条实锤,轮询变化边沿可能已错过/约束残留)。
    // 无VS+窗宽>原生+2时按窗宽->原生反向重排清拉宽约束,节流2s。
    static CFTimeInterval lastRestore80 = 0;
    if (!hasVS && LCRestoreArmed81 && LCNoVSBeats81 >= 2 && LCRealScreenSize72.width > 50 &&
        fabs(eff.width - LCRealScreenSize72.width) <= 2 &&
        CACurrentMediaTime() - lastRestore80 > 2.0) {
        CGFloat winW80 = 0;
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *win in ((UIWindowScene *)scene).windows)
                winW80 = MAX(winW80, win.bounds.size.width);
        }
        // 窗宽可能已被宿主恢复原生,但内部全宽视图仍停拉宽:
        // 探最宽左对齐子视图宽作残留口径。
        CGFloat residue80 = winW80;
        if (residue80 <= LCRealScreenSize72.width + 2) {
            NSMutableArray<UIView *> *stk80 = [NSMutableArray array];
            for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
                if (![scene isKindOfClass:UIWindowScene.class]) continue;
                for (UIWindow *win in ((UIWindowScene *)scene).windows)
                    [stk80 addObjectsFromArray:win.subviews];
            }
            NSInteger guard80 = 0;
            while (stk80.count && guard80++ < 1200) { // mac149 残留扫描上限4000->1200别堵客体主线程
                UIView *v80 = stk80.lastObject; [stk80 removeLastObject];
                [stk80 addObjectsFromArray:v80.subviews];
                if (!LCIsRenderLayerView(v80) &&
                    fabs(v80.frame.origin.x) <= 2 &&
                    v80.frame.size.width > residue80 && v80.frame.size.width <= 640 &&
                    v80.frame.size.height >= 20)
                    residue80 = v80.frame.size.width;
            }
        }
        lastRestore80 = CACurrentMediaTime();
        // mac149 干净(无残留)长退避20秒再扫:旧版2秒一轮全树扫描+
        // 抑制账反复写文件,抖音前台搜索点按被主线程churn吞/暂停嫌疑。
        if (residue80 <= LCRealScreenSize72.width + 2)
            lastRestore80 = CACurrentMediaTime() + 58.0; // mac149 干净退避60s,别搅抖音搜索/播放
        // mac81 看门狗一次性:同残留宽30秒内只还原一次,不反复搅视频层
        static CGFloat restoredResidue81 = 0;
        static CFTimeInterval restoredAt81 = 0;
        if (residue80 <= LCRealScreenSize72.width + 2) restoredResidue81 = 0;
        if (residue80 > LCRealScreenSize72.width + 2 &&
            fabs(residue80 - restoredResidue81) <= 2 &&
            CACurrentMediaTime() - restoredAt81 < 30.0) {
            // mac149 抑制期只记账不重排,但有效宽钉死原生,轮询不许
            // 再把489当目标宽推回去(440->489反复横跳源头之一)。
            LCEffectiveScreenSize72 = LCRealScreenSize72;
            static CGFloat suppressedLogged84 = 0; // mac149 同残留只记一次账不反复写文件
            if (fabs(residue80 - suppressedLogged84) > 2) {
                suppressedLogged84 = residue80;
                LCRecognizeEvidence(@"restore-watchdog-suppressed",
                    [NSString stringWithFormat:@"residue=%.0f native=%.0f", residue80, LCRealScreenSize72.width]);
            }
        } else if (residue80 > LCRealScreenSize72.width + 2) {
            restoredResidue81 = residue80;
            restoredAt81 = CACurrentMediaTime();
            NSString *r80 = [NSString stringWithFormat:
                @"mac149 probe restore-native app=%@ residue=%.0f native=%.0f win=%.0f",
                NSUserDefaults.lcGuestAppId ?: @"-", residue80,
                LCRealScreenSize72.width, winW80];
            LCGuestLogWrite(r80, r80);
            // mac149 还原绕过 noop 锁:489->440 是真还原不是空转,
            // 清锁确保这轮真走;走完有效宽钉原生,残留未清30秒后
            // 看门狗可再试一轮(旧一次性永久放弃,489残留回不去)。
            LCNoopOldW83 = 0; LCNoopNewW83 = 0; LCNoopAt83 = 0;
            LCPagingRelayout72(CGSizeMake(residue80, LCRealScreenSize72.height),
                               LCRealScreenSize72);
            LCEffectiveScreenSize72 = LCRealScreenSize72;
            LCRestoreArmed81 = YES; // mac149 保持武装,30秒节流防循环搅
        }
    }
    // mac149 宽已到634但内容列停440居中黑边:eff没变化旧轮询永不
    // 触发重排。eff>原生且不变时6秒节流扫窄列,发现清noop锁补一轮。
    static CFTimeInterval lastNarrow88 = 0;
    if (hasVS && eff.width > LCRealScreenSize72.width + 2 &&
        fabs(eff.width - LCEffectiveScreenSize72.width) <= 2 &&
        CACurrentMediaTime() - lastNarrow88 > 6.0) {
        lastNarrow88 = CACurrentMediaTime();
        BOOL narrow88 = NO;
        NSMutableArray<UIView *> *stk88 = [NSMutableArray array];
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *win in ((UIWindowScene *)scene).windows)
                [stk88 addObjectsFromArray:win.subviews];
        }
        NSInteger guard88 = 0;
        while (stk88.count && guard88++ < 1200 && !narrow88) {
            UIView *v88 = stk88.lastObject; [stk88 removeLastObject];
            [stk88 addObjectsFromArray:v88.subviews];
            if (LCIsRenderLayerView(v88) || v88.hidden) continue;
            if (v88.frame.size.height < 200) continue; // mac149 窄列扫描放宽
            if (v88.frame.size.width < eff.width * 0.55) continue;
            if (v88.frame.size.width > eff.width - 4) continue;
            CGRect wr88 = [v88 convertRect:v88.bounds toView:nil];
            CGFloat cx88 = (eff.width - v88.frame.size.width) / 2;
            if (fabs(wr88.origin.x - cx88) <= 6 && cx88 > 8) narrow88 = YES;
        }
        if (narrow88) {
            NSString *n88 = [NSString stringWithFormat:
                @"mac149 probe narrow-column-retry app=%@ eff=%.0f native=%.0f",
                NSUserDefaults.lcGuestAppId ?: @"-", eff.width,
                LCRealScreenSize72.width];
            LCGuestLogWrite(n88, n88);
            LCNoopOldW83 = 0; LCNoopNewW83 = 0; LCNoopAt83 = 0;
            LCPagingRelayout72(CGSizeMake(LCRealScreenSize72.width, eff.height), eff);
        }
    }
    if (eff.width < 50) return;
    if (LCEffectiveScreenSize72.width < 50) { LCEffectiveScreenSize72 = eff; return; }
    if (fabs(eff.width - LCEffectiveScreenSize72.width) > 2 ||
        fabs(eff.height - LCEffectiveScreenSize72.height) > 2) {
        CGSize old = LCEffectiveScreenSize72;
        LCEffectiveScreenSize72 = eff;
        NSInteger fixed82 = LCPagingRelayout72(old, eff);
        // mac149 空转停手:candidates/fixed全0(抖音实锤8轮空转)不再
        // 延迟补轮搅播放;真修过(fixed>0,GO类)才补轮等客体重建。
        if (fixed82 == 0) { LCMac59GeomSnapshot(@"vs-poll-noop"); return; }
        NSUInteger gen81 = ++LCWidthGen81;
        for (NSNumber *delay in @[@0.6, @1.5]) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                (int64_t)(delay.doubleValue * NSEC_PER_SEC)),
                dispatch_get_main_queue(), ^{
                if (gen81 != LCWidthGen81) return; // mac81 过期轮次作废防对打闪烁
                CGSize cur81 = CGSizeZero;
                BOOL hasCur81 = LCVirtualScreenSize(&cur81);
                CGSize curEff81 = hasCur81 ? cur81 : LCRealScreenSize72;
                if (fabs(curEff81.width - eff.width) > 2) return;
                LCPagingRelayout72(old, eff);
            });
        }
        LCMac59GeomSnapshot(@"vs-poll-change");
    }
}
static void LCInstallVirtualScreenHook(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        LCRealScreenSize72 = UIScreen.mainScreen.bounds.size;
        swizzle(UIScreen.class, @selector(bounds), @selector(hook_screenBounds));
        swizzle(UIScreen.class, @selector(nativeBounds), @selector(hook_screenNativeBounds));
        // mac57 三链探针(几何链):钩子装没装上、装时虚拟屏写入值
        // 是多少,以前日志 0 条无法定层。只记不改返回值。
        CGSize vs = CGSizeZero;
        BOOL hasVS = LCVirtualScreenSize(&vs);
        NSString *line = [NSString stringWithFormat:
            @"mac65 probe vs-hook installed app=%@ vs=%@%.0fx%.0f imp=%p",
            NSUserDefaults.lcGuestAppId ?: @"-", hasVS ? @"" : @"none ",
            vs.width, vs.height,
            (void *)class_getMethodImplementation(UIScreen.class, @selector(bounds))];
        LCGuestLogWrite(line, line);
        // mac72 客体不一定再查UIScreen,0.5s轮询vs尺寸变化触发分页重排。
        dispatch_async(dispatch_get_main_queue(), ^{
            LCVirtualScreenPoll72();
            // mac149 轮询1->2s降churn
            [NSTimer scheduledTimerWithTimeInterval:2.0 repeats:YES block:^(NSTimer *timer) {
                LCVirtualScreenPoll72();
            }];
        });
    });
}

__attribute__((constructor))
static void UIKitGuestHooksInit() {
    if(!NSUserDefaults.lcGuestAppId) return;
    swizzle(UIApplication.class, @selector(_applicationOpenURLAction:payload:origin:), @selector(hook__applicationOpenURLAction:payload:origin:));
    swizzle(UIApplication.class, @selector(_connectUISceneFromFBSScene:transitionContext:), @selector(hook__connectUISceneFromFBSScene:transitionContext:));
    swizzle(UIApplication.class, @selector(openURL:options:completionHandler:), @selector(hook_openURL:options:completionHandler:));
    swizzle(UIApplication.class, @selector(canOpenURL:), @selector(hook_canOpenURL:));
    swizzle(UIApplication.class, @selector(setDelegate:), @selector(hook_setDelegate:));
    // mac56 虚拟屏钩子构造期就装:等 setDelegate 时客体可能已按真机
    // 440 宽排完版并缓存,自适应开了也不生效。once 与 setDelegate 共用。
    LCInstallVirtualScreenHook();
    // mac61 探针:启动后 1/3/8 秒各一张几何快照,看 scene/window/root
    // 尺寸何时跟上 vs、内部最宽子视图停在哪。只读。
    for (NSNumber *delay in @[@1.0, @3.0, @8.0]) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
            (int64_t)(delay.doubleValue * NSEC_PER_SEC)),
            dispatch_get_main_queue(), ^{
                LCMac59GeomSnapshot([NSString stringWithFormat:@"t+%.0fs", delay.doubleValue]);
            });
    }
    // mac55 Dokkan 点击探针:只 Dokkan 装 sendEvent 探针,记落点/窗口/
    // 虚拟屏三组数定层坐标乱在哪,只记不改事件。
    // mac149 触摸探针扩全客体:抖音搜索点没跳转,落点/命中类/窗宽
    // 记账定层(坐标错位还是handler没走),只记不改事件,0.3s节流。
    swizzle(UIApplication.class, @selector(sendEvent:), @selector(hook_sendEventDokkanProbe:));
    LCInstallSearchChainHook101(); // mac149 真名钩入口,类晚注册则搜索触摸时重试
    // mac149 预加载搜索框架:mac128实锤框架dlopen后final恢复自推,
    // 首点慢在现加载。客体起来2.5s后主线程预热(只抖音:入口类在
    // 才动),类晚注册6s再试一次;自推兜底保留。只记一行账。
    for (NSNumber *pd130 in @[@2.5, @6.0]) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
            (int64_t)(pd130.doubleValue * NSEC_PER_SEC)),
            dispatch_get_main_queue(), ^{
            static BOOL preloaded130 = NO;
            if (preloaded130) return;
            if (!NSClassFromString(@"AWEHPTopBarSearchEntranceController"))
                return;
            if (NSClassFromString(@"AWESearchViewController")) {
                preloaded130 = YES; return;
            }
            NSTimeInterval pt130 = [NSDate date].timeIntervalSince1970;
            NSString *fw130 = [[NSBundle.mainBundle.bundlePath
                stringByAppendingPathComponent:@"Frameworks"]
                stringByAppendingPathComponent:
                    @"AWESearchFramework.framework/AWESearchFramework"];
            void *h130 = dlopen(fw130.UTF8String, RTLD_LAZY | RTLD_LOCAL);
            BOOL exact130 = NSClassFromString(@"AWESearchViewController") != nil;
            if (exact130) preloaded130 = YES;
            NSString *pline130 = [NSString stringWithFormat:
                @"mac149 probe search-nav130 part=preload130 ok=%d exact=%d ms=%.0f delay=%.1f",
                h130 ? 1 : 0, exact130 ? 1 : 0,
                ([NSDate date].timeIntervalSince1970 - pt130) * 1000.0,
                pd130.doubleValue];
            LCGuestLogWrite(pline130, pline130);
            LCRecognizeEvidence(@"search-nav130", pline130);
        });
    }
    // mac149 safeArea合成钩已撤:自推绕开final后武装只剩顶栏
    // 跳位副作用,不装safeAreaInsets钩,读数全自然。
    // mac149 statusBarManager钩已撤(mac121-123三连爆音/闪退),
    // 不装任何SB钩,statusBarFrame只读记账,回mac120行为。
    swizzle(UIViewController.class, @selector(presentViewController:animated:completion:), @selector(hook_presentViewController94:animated:completion:)); // mac149 客体选择器present探针
    // mac149 window/key/QuickPanel+导航提交探针安装
    swizzle(UIViewController.class, @selector(dismissViewControllerAnimated:completion:), @selector(hook_dismiss99:completion:));
    swizzle(UIViewController.class, @selector(viewDidAppear:), @selector(hook_viewDidAppear99:));
    swizzle(UINavigationController.class, @selector(pushViewController:animated:), @selector(hook_push99:animated:));
    swizzle(UINavigationController.class, @selector(setViewControllers:animated:), @selector(hook_setVCs99:animated:));
    [[NSNotificationCenter defaultCenter] addObserverForName:UIWindowDidBecomeKeyNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) {
        NSString *line = [NSString stringWithFormat:@"mac149 probe window-key become win=%@ top=%@",
            NSStringFromClass([n.object class]), [n.object isKindOfClass:UIWindow.class] ? LCTopSignature90(n.object) : @"-"];
        LCGuestLogWrite(line, line); LCRecognizeEvidence(@"window-key", line);
        LCWindowSnapshot99(@"become-key");
    }];
    [[NSNotificationCenter defaultCenter] addObserverForName:UIWindowDidResignKeyNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) {
        NSString *line = [NSString stringWithFormat:@"mac149 probe window-key resign win=%@ top=%@",
            NSStringFromClass([n.object class]), [n.object isKindOfClass:UIWindow.class] ? LCTopSignature90(n.object) : @"-"];
        LCGuestLogWrite(line, line); LCRecognizeEvidence(@"window-key", line);
        LCWindowSnapshot99(@"resign-key");
    }];
    swizzle(UIScene.class, @selector(scene:didReceiveActions:fromTransitionContext:), @selector(hook_scene:didReceiveActions:fromTransitionContext:));
    swizzle(UIScene.class, @selector(openURL:options:completionHandler:), @selector(hook_openURL:options:completionHandler:));
    // mac149 启动强制记:openURL双路钩子装没装/自家scheme认不认/
    // 重定向开关,搜索派发零账先分清钩子没装还是没派发。
    {
        NSURL *probe105 = [NSURL URLWithString:@"aweme://search"];
        NSString *line105 = [NSString stringWithFormat:
            @"mac149 probe hook105-startup appOpenIMP=%p sceneOpenIMP=%p canOpenIMP=%p lcScheme=%@ canSelfAweme=%d redirectAweme=%d schemes=%@ liveProcess=%d sidestore=%d",
            (void *)class_getMethodImplementation(UIApplication.class, @selector(openURL:options:completionHandler:)),
            (void *)class_getMethodImplementation(UIScene.class, @selector(openURL:options:completionHandler:)),
            (void *)class_getMethodImplementation(UIApplication.class, @selector(canOpenURL:)),
            NSUserDefaults.lcAppUrlScheme ?: @"-",
            canAppOpenItself(probe105) ? 1 : 0,
            shouldRedirectOpenURLToHost(probe105) ? 1 : 0,
            [LCSupportedUrlSchemes componentsJoinedByString:@","] ?: @"-",
            NSUserDefaults.isLiveProcess ? 1 : 0,
            NSUserDefaults.isSideStore ? 1 : 0];
        LCGuestLogWrite(line105, line105);
        LCRecognizeEvidence(@"url-rewrite", line105);
    }
    NSInteger LCOrientationLockDirection = [NSUserDefaults.guestAppInfo[@"LCOrientationLock"] integerValue];
    if(LCOrientationLockDirection != 0 && [UIDevice.currentDevice userInterfaceIdiom] == UIUserInterfaceIdiomPhone) {
        switch (LCOrientationLockDirection) {
            case 1:
                LCOrientationLock = UIInterfaceOrientationLandscapeRight;
                break;
            case 2:
                LCOrientationLock = UIInterfaceOrientationPortrait;
                break;
            default:
                break;
        }
        if(!NSUserDefaults.isLiveProcess && LCOrientationLock != UIInterfaceOrientationUnknown) {
//            swizzle(UIApplication.class, @selector(_handleDelegateCallbacksWithOptions:isSuspended:restoreState:), @selector(hook__handleDelegateCallbacksWithOptions:isSuspended:restoreState:));
            swizzle(FBSSceneParameters.class, @selector(initWithXPCDictionary:), @selector(hook_initWithXPCDictionary:));
            swizzle(UIViewController.class, @selector(__supportedInterfaceOrientations), @selector(hook___supportedInterfaceOrientations));
            swizzle(UIViewController.class, @selector(shouldAutorotateToInterfaceOrientation:), @selector(hook_shouldAutorotateToInterfaceOrientation:));
            swizzle(UIWindow.class, @selector(setAutorotates:forceUpdateInterfaceOrientation:), @selector(hook_setAutorotates:forceUpdateInterfaceOrientation:));
        }

    }
}

NSString* findDefaultContainerWithBundleId(NSString* bundleId) {
    // find app's default container
    NSString *appGroupPath = [NSUserDefaults lcAppGroupPath];
    NSString* appGroupFolder = [appGroupPath stringByAppendingPathComponent:@"LiveContainer"];
    
    NSString* bundleInfoPath = [NSString stringWithFormat:@"%@/Applications/%@/LCAppInfo.plist", appGroupFolder, bundleId];
    NSDictionary* infoDict = [NSDictionary dictionaryWithContentsOfFile:bundleInfoPath];
    if(!infoDict) {
        NSString* lcDocFolder = [[NSString stringWithUTF8String:getenv("LC_HOME_PATH")] stringByAppendingPathComponent:@"Documents"];
        
        bundleInfoPath = [NSString stringWithFormat:@"%@/Applications/%@/LCAppInfo.plist", lcDocFolder, bundleId];
        infoDict = [NSDictionary dictionaryWithContentsOfFile:bundleInfoPath];
    }
    
    return infoDict[@"LCDataUUID"];
}

void forEachInstalledNotCurrentLC(BOOL isFree, void (^block)(NSString* scheme, BOOL* isBreak)) {
    for(NSString* scheme in [NSClassFromString(@"LCSharedUtils") lcUrlSchemes]) {
        if([scheme isEqualToString:NSUserDefaults.lcAppUrlScheme]) {
            continue;
        }
        BOOL isInstalled = [UIApplication.sharedApplication canOpenURL:[NSURL URLWithString: [NSString stringWithFormat: @"%@://", scheme]]];
        if(!isInstalled) {
            continue;
        }
        BOOL isBreak = false;
        if(isFree && [NSClassFromString(@"LCSharedUtils") isLCSchemeInUse:scheme]) {
            continue;
        }
        block(scheme, &isBreak);
        if(isBreak) {
            return;
        }
    }
}

void LCShowSwitchAppConfirmation(NSURL *url, NSString* bundleId, bool isSharedApp) {
    NSURLComponents* newUrlComp = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
    
    // check if there's any free LiveContainer to run the app
    if(isSharedApp) {
        __block BOOL anotherLCLaunched = false;
        forEachInstalledNotCurrentLC(YES, ^(NSString * scheme, BOOL* isBreak) {
            newUrlComp.scheme = scheme;
            [UIApplication.sharedApplication openURL:newUrlComp.URL options:@{} completionHandler:nil];
            *isBreak = YES;
            anotherLCLaunched = YES;
            return;
        });
        if(anotherLCLaunched) {
            return;
        }
    }
    
    // if LCSwitchAppWithoutAsking is enabled we directly open the app in current lc
    if ([NSUserDefaults.lcUserDefaults boolForKey:@"LCSwitchAppWithoutAsking"]) {
        [NSClassFromString(@"LCSharedUtils") launchToGuestAppWithURL:url];
        return;
    }

    NSString *message = [@"lc.guestTweak.appSwitchTip %@" localizeWithFormat:bundleId];
    UIWindow *window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"LiveContainer" message:message preferredStyle:UIAlertControllerStyleAlert];
    UIAlertAction* okAction = [UIAlertAction actionWithTitle:@"lc.common.ok".loc style:UIAlertActionStyleDefault handler:^(UIAlertAction * action) {
        [NSUserDefaults.lcUserDefaults setBool:NO forKey:@"LCOpenSideStore"];
        [NSClassFromString(@"LCSharedUtils") launchToGuestAppWithURL:url];
        window.windowScene = nil;
    }];
    [alert addAction:okAction];
    
    if(isSharedApp) {
        forEachInstalledNotCurrentLC(NO, ^(NSString * scheme, BOOL* isBreak) {
            UIAlertAction* openlcAction = [UIAlertAction actionWithTitle:[@"lc.guestTweak.openInLc %@" localizeWithFormat:scheme] style:UIAlertActionStyleDefault handler:^(UIAlertAction * action) {
                newUrlComp.scheme = scheme;
                [UIApplication.sharedApplication openURL:newUrlComp.URL options:@{} completionHandler:nil];
                window.windowScene = nil;
            }];
            [alert addAction:openlcAction];
        });
    }
    
    UIAlertAction* cancelAction = [UIAlertAction actionWithTitle:@"lc.common.cancel".loc style:UIAlertActionStyleCancel handler:^(UIAlertAction * action) {
        window.windowScene = nil;
    }];
    [alert addAction:cancelAction];
    window.rootViewController = [UIViewController new];
    window.windowLevel = UIApplication.sharedApplication.windows.lastObject.windowLevel + 1;
    window.windowScene = (id)UIApplication.sharedApplication.connectedScenes.anyObject;
    [window makeKeyAndVisible];
    [window.rootViewController presentViewController:alert animated:YES completion:nil];
    objc_setAssociatedObject(alert, @"window", window, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

void LCShowAlert(NSString* message) {
    UIWindow *window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"LiveContainer" message:message preferredStyle:UIAlertControllerStyleAlert];
    UIAlertAction* okAction = [UIAlertAction actionWithTitle:@"lc.common.ok".loc style:UIAlertActionStyleDefault handler:^(UIAlertAction * action) {
        window.windowScene = nil;
    }];
    [alert addAction:okAction];
    window.rootViewController = [UIViewController new];
    window.windowLevel = UIApplication.sharedApplication.windows.lastObject.windowLevel + 1;
    window.windowScene = (id)UIApplication.sharedApplication.connectedScenes.anyObject;
    [window makeKeyAndVisible];
    [window.rootViewController presentViewController:alert animated:YES completion:nil];
    objc_setAssociatedObject(alert, @"window", window, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

void LCShowAppNotFoundAlert(NSString* bundleId) {
    LCShowAlert([@"lc.guestTweak.error.bundleNotFound %@" localizeWithFormat: bundleId]);
}

void openUniversalLink(NSString* decodedUrl) {
    NSURL* urlToOpen = [NSURL URLWithString: decodedUrl];
    if(![urlToOpen.scheme isEqualToString:@"https"] && ![urlToOpen.scheme isEqualToString:@"http"]) {
        NSData *data = [decodedUrl dataUsingEncoding:NSUTF8StringEncoding];
        NSString *encodedUrl = [data base64EncodedStringWithOptions:0];
        
        NSString* finalUrl = [NSString stringWithFormat:@"%@://open-url?url=%@", NSUserDefaults.lcAppUrlScheme, encodedUrl];
        NSURL* url = [NSURL URLWithString: finalUrl];
        
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        return;
    }
    
    UIActivityContinuationManager* uacm = [[UIApplication sharedApplication] _getActivityContinuationManager];
    NSUserActivity* activity = [[NSUserActivity alloc] initWithActivityType:NSUserActivityTypeBrowsingWeb];
    activity.webpageURL = urlToOpen;
    NSDictionary* dict = @{
        @"UIApplicationLaunchOptionsUserActivityKey": activity,
        @"UICanvasConnectionOptionsUserActivityKey": activity,
        @"UIApplicationLaunchOptionsUserActivityIdentifierKey": NSUUID.UUID.UUIDString,
        @"UINSUserActivitySourceApplicationKey": @"com.apple.mobilesafari",
        @"UIApplicationLaunchOptionsUserActivityTypeKey": NSUserActivityTypeBrowsingWeb,
        @"_UISceneConnectionOptionsUserActivityTypeKey": NSUserActivityTypeBrowsingWeb,
        @"_UISceneConnectionOptionsUserActivityKey": activity,
        @"UICanvasConnectionOptionsUserActivityTypeKey": NSUserActivityTypeBrowsingWeb
    };
    
    [uacm handleActivityContinuation:dict isSuspended:nil];
}

void LCOpenWebPage(NSString* webPageUrlString, NSString* originalUrl) {
    if ([NSUserDefaults.lcUserDefaults boolForKey:@"LCOpenWebPageWithoutAsking"]) {
        openUniversalLink(webPageUrlString);
        return;
    }
    
    NSURLComponents* newUrlComp = [NSURLComponents componentsWithString:originalUrl];
    __block BOOL anotherLCLaunched = false;
    forEachInstalledNotCurrentLC(YES, ^(NSString * scheme, BOOL* isBreak) {
        newUrlComp.scheme = scheme;
        [UIApplication.sharedApplication openURL:newUrlComp.URL options:@{} completionHandler:nil];
        *isBreak = YES;
        anotherLCLaunched = YES;
        return;
    });
    if(anotherLCLaunched) {
        return;
    }
    
    NSString *message = @"lc.guestTweak.openWebPageTip".loc;
    UIWindow *window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"LiveContainer" message:message preferredStyle:UIAlertControllerStyleAlert];
    UIAlertAction* okAction = [UIAlertAction actionWithTitle:@"lc.common.ok".loc style:UIAlertActionStyleDefault handler:^(UIAlertAction * action) {
        [NSClassFromString(@"LCSharedUtils") setWebPageUrlForNextLaunch:webPageUrlString];
        [NSClassFromString(@"LCSharedUtils") launchToGuestAppWithClassicMode:0];
    }];
    [alert addAction:okAction];
    UIAlertAction* openNowAction = [UIAlertAction actionWithTitle:@"lc.guestTweak.openInCurrentApp".loc style:UIAlertActionStyleDefault handler:^(UIAlertAction * action) {
        openUniversalLink(webPageUrlString);
        window.windowScene = nil;
    }];

    forEachInstalledNotCurrentLC(NO, ^(NSString * scheme, BOOL* isBreak) {
        UIAlertAction* openlc2Action = [UIAlertAction actionWithTitle:[@"lc.guestTweak.openInLc %@" localizeWithFormat:scheme] style:UIAlertActionStyleDefault handler:^(UIAlertAction * action) {
            newUrlComp.scheme = scheme;
            [UIApplication.sharedApplication openURL:newUrlComp.URL options:@{} completionHandler:nil];
            window.windowScene = nil;
        }];
        [alert addAction:openlc2Action];
    });
    
    [alert addAction:openNowAction];
    UIAlertAction* cancelAction = [UIAlertAction actionWithTitle:@"lc.common.cancel".loc style:UIAlertActionStyleCancel handler:^(UIAlertAction * action) {
        window.windowScene = nil;
    }];
    [alert addAction:cancelAction];
    window.rootViewController = [UIViewController new];
    window.windowLevel = UIApplication.sharedApplication.windows.lastObject.windowLevel + 1;
    window.windowScene = (id)UIApplication.sharedApplication.connectedScenes.anyObject;
    [window makeKeyAndVisible];
    [window.rootViewController presentViewController:alert animated:YES completion:nil];
    objc_setAssociatedObject(alert, @"window", window, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    

}

void LCOpenSideStoreURL(NSURL* sidestoreUrl) {
    if ([NSUserDefaults.lcUserDefaults boolForKey:@"LCSwitchAppWithoutAsking"]) {
        [NSUserDefaults.lcUserDefaults setObject:sidestoreUrl.absoluteString forKey:@"launchAppUrlScheme"];
        [NSUserDefaults.lcUserDefaults setObject:@"builtinSideStore" forKey:@"selected"];
        [NSClassFromString(@"LCSharedUtils") launchToGuestAppWithClassicMode:0];
    }
    NSString *message = [@"lc.guestTweak.appSwitchTip %@" localizeWithFormat:@"SideStore"];
    UIWindow *window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"LiveContainer" message:message preferredStyle:UIAlertControllerStyleAlert];
    UIAlertAction* okAction = [UIAlertAction actionWithTitle:@"lc.common.ok".loc style:UIAlertActionStyleDefault handler:^(UIAlertAction * action) {
        [NSUserDefaults.lcUserDefaults setObject:sidestoreUrl.absoluteString forKey:@"launchAppUrlScheme"];
        [NSUserDefaults.lcUserDefaults setObject:@"builtinSideStore" forKey:@"selected"];
        [NSClassFromString(@"LCSharedUtils") launchToGuestAppWithClassicMode:0];
    }];
    [alert addAction:okAction];
    
    UIAlertAction* cancelAction = [UIAlertAction actionWithTitle:@"lc.common.cancel".loc style:UIAlertActionStyleCancel handler:^(UIAlertAction * action) {
        window.windowScene = nil;
    }];
    [alert addAction:cancelAction];
    window.rootViewController = [UIViewController new];
    window.windowLevel = UIApplication.sharedApplication.windows.lastObject.windowLevel + 1;
    window.windowScene = (id)UIApplication.sharedApplication.connectedScenes.anyObject;
    [window makeKeyAndVisible];
    [window.rootViewController presentViewController:alert animated:YES completion:nil];
    objc_setAssociatedObject(alert, @"window", window, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    
}

void authenticateUser(void (^completion)(BOOL success, NSError *error)) {
    LAContext *context = [[LAContext alloc] init];
    NSError *error = nil;

    if ([context canEvaluatePolicy:LAPolicyDeviceOwnerAuthentication error:&error]) {
        NSString *reason = @"lc.utils.requireAuthentication".loc;

        // Evaluate the policy for both biometric and passcode authentication
        [context evaluatePolicy:LAPolicyDeviceOwnerAuthentication
                localizedReason:reason
                          reply:^(BOOL success, NSError * _Nullable evaluationError) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (success) {
                    completion(YES, nil);
                } else {
                    completion(NO, evaluationError);
                }
            });
        }];
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{
            if([error code] == LAErrorPasscodeNotSet) {
                completion(YES, nil);
            } else {
                completion(NO, error);
            }
        });
    }
}

void handleLiveContainerLaunch(NSString* bundleName, NSString* containerFolderName, NSURL* url) {
    // check if there are other LCs is running this app
        NSString* runningLC = [NSClassFromString(@"LCSharedUtils") getContainerUsingLCSchemeWithFolderName:containerFolderName];
        // the app is running in an lc, that lc is not me, also is not my avatar
        if(runningLC) {
            if([runningLC hasSuffix:@"liveprocess"]) {
                runningLC = runningLC.stringByDeletingPathExtension;
            }
            NSString* urlStr = [NSString stringWithFormat:@"%@://livecontainer-launch?bundle-name=%@&container-folder-name=%@", runningLC, bundleName, containerFolderName];
            [UIApplication.sharedApplication openURL:[NSURL URLWithString:urlStr] options:@{} completionHandler:nil];
            return;
        }
        
        bool isSharedApp = false;
        NSBundle* bundle = [NSClassFromString(@"LCSharedUtils") findBundleWithBundleId: bundleName isSharedAppOut:&isSharedApp];
        NSDictionary* lcAppInfo;
        if(bundle) {
            lcAppInfo = [NSDictionary dictionaryWithContentsOfURL:[bundle URLForResource:@"LCAppInfo" withExtension:@"plist"]];
        }
        
        if(!bundle || ([lcAppInfo[@"isHidden"] boolValue] && [NSUserDefaults.lcSharedDefaults boolForKey:@"LCStrictHiding"])) {
            LCShowAppNotFoundAlert(bundleName);
        } else if ([lcAppInfo[@"isLocked"] boolValue]) {
            // need authentication
            authenticateUser(^(BOOL success, NSError *error) {
                if (success) {
                    LCShowSwitchAppConfirmation(url, bundleName, isSharedApp);
                } else {
                    if ([error.domain isEqualToString:LAErrorDomain]) {
                        if (error.code != LAErrorUserCancel) {
                            NSLog(@"[LC] Authentication Error: %@", error.localizedDescription);
                        }
                    } else {
                        NSLog(@"[LC] Authentication Error: %@", error.localizedDescription);
                    }
                }
            });
        } else {
            LCShowSwitchAppConfirmation(url, bundleName, isSharedApp);
        }
    
}

BOOL shouldRedirectOpenURLToHost(NSURL* url) {
    NSUserDefaults *ud = NSUserDefaults.lcSharedDefaults;
    return NSUserDefaults.isLiveProcess &&
    [ud boolForKey:@"LCRedirectURLToHost"] &&
    [[ud arrayForKey:@"LCGuestURLSchemes"] containsObject:url.scheme];
}
BOOL canAppOpenItself(NSURL* url) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSDictionary *infoDictionary = [[NSBundle mainBundle] infoDictionary];
        NSArray *urlTypes = [infoDictionary objectForKey:@"CFBundleURLTypes"];
        LCSupportedUrlSchemes = [[NSMutableArray alloc] init];
        for (NSDictionary *urlType in urlTypes) {
            NSArray *schemes = [urlType objectForKey:@"CFBundleURLSchemes"];
            for(NSString* scheme in schemes) {
                [LCSupportedUrlSchemes addObject:[scheme lowercaseString]];
            }
        }
        // mac149 aweme补认领:抖音内部路由aweme://不在CFBundleURLSchemes
        // 声明表(对外snssdk1128),原版认领天然漏认,自查canOpenURL=0
        // 后final早退不派发(GitHub官方Limitations明写scheme查询可能
        // 不工作)。客体是抖音(snssdk1128已声明或bundle含aweme)才补,
        // 不劫持其他客体打开抖音。补后自查直通+openURL改写回放。
        NSString *bid106 = [[NSBundle mainBundle] bundleIdentifier].lowercaseString ?: @"";
        if (([LCSupportedUrlSchemes containsObject:@"snssdk1128"] ||
             [bid106 containsString:@"aweme"]) &&
            ![LCSupportedUrlSchemes containsObject:@"aweme"]) {
            [LCSupportedUrlSchemes addObject:@"aweme"];
        }
    });
    return [LCSupportedUrlSchemes containsObject:[url.scheme lowercaseString]];
}

// mac149 改写账:记在原版hook_openURL内,不再叠swizzle。只记
// search/aweme/snssdk或自家scheme,分清没派发/改写/被拒/解码回放。
static BOOL LCIsRouteLog104(NSURL *url, BOOL openSelf) {
    NSString *u = url.absoluteString.lowercaseString ?: @"";
    return openSelf || [u containsString:@"search"] ||
           [u hasPrefix:@"aweme:"] || [u hasPrefix:@"snssdk"];
}
static void LCRouteLog104(NSString *what, NSString *extra) {
    // mac149 修计数口径:can-open 探测不算派发(mac108假阳性实锤),
    // 只真 open/改写/回放才涨,delta=0 才是真没派发。
    if (![what isEqualToString:@"can-open-url"]) LCRouteDispatchCount105++;
    NSString *line = [NSString stringWithFormat:
        @"mac149 probe url-rewrite what=%@ lcScheme=%@ %@",
        what, NSUserDefaults.lcAppUrlScheme ?: @"-", extra ?: @""];
    LCGuestLogWrite(line, line);
    LCRecognizeEvidence(@"url-rewrite", line);
}

typedef NS_ENUM(NSInteger, LCControlAppURLHandling) {
    LCControlAppURLHandlingPassThrough,
    LCControlAppURLHandlingReplaceURL,
    LCControlAppURLHandlingStop,
};

static NSString* LCDecodedURLStringFromControlURL(NSURL *url) {
    NSURLComponents* lcUrl = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
    NSString* realUrlEncoded = nil;
    for(NSURLQueryItem *queryItem in lcUrl.queryItems) {
        if([queryItem.name isEqualToString:@"url"]) {
            realUrlEncoded = queryItem.value;
            break;
        }
    }
    if(!realUrlEncoded) {
        realUrlEncoded = lcUrl.queryItems.firstObject.value;
    }
    if(!realUrlEncoded) {
        return nil;
    }
    NSData *decodedData = [[NSData alloc] initWithBase64EncodedString:realUrlEncoded options:0];
    if(!decodedData) {
        return nil;
    }
    return [[NSString alloc] initWithData:decodedData encoding:NSUTF8StringEncoding];
}

static void resolveLaunchExtensionFileBookmark(void) {
    NSData* bookmarkData = [NSUserDefaults.lcSharedDefaults dataForKey:@"LCLaunchExtensionFileBookmark"];
    if(!bookmarkData) {
        return;
    }
    BOOL isStale = NO;
    NSError* error = nil;
    NSURL* resolvedURL = [NSURL URLByResolvingBookmarkData:bookmarkData
                                                   options:(1UL << 10)
                                             relativeToURL:nil
                                       bookmarkDataIsStale:&isStale
                                                     error:&error];
    if(!resolvedURL) {
        NSLog(@"[LC] Failed to resolve shared file bookmark: %@", error.localizedDescription);
    }
    [NSUserDefaults.lcSharedDefaults removeObjectForKey:@"LCLaunchExtensionFileBookmark"];
    
}

static LCControlAppURLHandling LCHandleControlAppURL(NSURL *url, NSString** modifiedURLStr) {
    if(!url || url.isFileURL) {
        return LCControlAppURLHandlingPassThrough;
    }

    // pass through sidestore urls
    if(NSUserDefaults.isSideStore && ![url.scheme isEqualToString:@"livecontainer"]) {
        return LCControlAppURLHandlingPassThrough;
    }

    if([url.scheme isEqualToString:@"sidestore"]) {
        LCOpenSideStoreURL(url);
        return LCControlAppURLHandlingStop;
    }

    NSString *lcScheme = NSUserDefaults.lcAppUrlScheme;
    // pass through any url that should not be handled by current lc
    if(![url.scheme isEqualToString:lcScheme]) {
        if([url.host isEqualToString:@"open-url"])
            LCRouteLog104(@"decode-scheme-mismatch",
                [NSString stringWithFormat:@"url=%@ scheme=%@", url, url.scheme]);
        return LCControlAppURLHandlingPassThrough;
    }
    NSString* urlHost = url.host;
    
    if([urlHost isEqualToString:@"livecontainer-relaunch"]) {
        return LCControlAppURLHandlingStop;
    }
    
    if([urlHost isEqualToString:@"livecontainer-launch"]) {
        // If it's not current app, then switch, otherwise check if we need to open the url
        NSString* bundleName = nil;
        NSString* openUrl = nil;
        NSString* containerFolderName = nil;
        NSURLComponents* components = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
        for (NSURLQueryItem* queryItem in components.queryItems) {
            if ([queryItem.name isEqualToString:@"bundle-name"]) {
                bundleName = queryItem.value;
            } else if ([queryItem.name isEqualToString:@"open-url"]) {
                NSData *decodedData = [[NSData alloc] initWithBase64EncodedString:queryItem.value options:0];
                openUrl = [[NSString alloc] initWithData:decodedData encoding:NSUTF8StringEncoding];
            } else if ([queryItem.name isEqualToString:@"container-folder-name"]) {
                containerFolderName = queryItem.value;
            }
        }
        
        // launch to LiveContainerUI
        if([bundleName isEqualToString:@"ui"]) {
            LCShowSwitchAppConfirmation(url, @"LiveContainer", false);
            return LCControlAppURLHandlingStop;
        }
        
        NSString* containerId = [NSString stringWithUTF8String:getenv("HOME")].lastPathComponent;
        if(!containerFolderName) {
            containerFolderName = findDefaultContainerWithBundleId(bundleName);
        }
        // current bundlename and container folder name matches OR sidestore is running and we are launching builtinSideStore
        if (([bundleName isEqualToString:NSBundle.mainBundle.bundlePath.lastPathComponent] && [containerId isEqualToString:containerFolderName]) ||
            (NSUserDefaults.isSideStore && [bundleName isEqualToString:@"builtinSideStore"])) {
            if(openUrl) {
                if([openUrl hasPrefix:@"file:"]) {
                    resolveLaunchExtensionFileBookmark();
                    *modifiedURLStr = openUrl;
                    return LCControlAppURLHandlingReplaceURL;
                } else {
                    openUniversalLink(openUrl);
                }
            }
        } else {
            if([bundleName isEqualToString:@"builtinSideStore"]) {
                LCShowSwitchAppConfirmation(url, @"SideStore", NO);
                return LCControlAppURLHandlingStop;
            }
            handleLiveContainerLaunch(bundleName, containerFolderName, url);
        }
        
        return LCControlAppURLHandlingStop;
    }

    if([urlHost isEqualToString:@"open-web-page"]) {
        NSString *decodedUrl = LCDecodedURLStringFromControlURL(url);
        if(decodedUrl) {
            LCOpenWebPage(decodedUrl, url.absoluteString);
        }
        return LCControlAppURLHandlingStop;
    }

    if([urlHost isEqualToString:@"open-url"]) {
        NSString *decodedUrl = LCDecodedURLStringFromControlURL(url);
        LCRouteLog104(@"decode-open-url",
            [NSString stringWithFormat:@"decoded=%@", decodedUrl ?: @"nil"]);
        if(!decodedUrl) {
            return LCControlAppURLHandlingStop;
        }
        // it's a Universal link, let's call -[UIActivityContinuationManager handleActivityContinuation:isSuspended:]
        if([decodedUrl hasPrefix:@"https"]) {
            openUniversalLink(decodedUrl);
            return LCControlAppURLHandlingStop;
        }
        *modifiedURLStr = decodedUrl;
        return LCControlAppURLHandlingReplaceURL;
    }

    if([urlHost isEqualToString:@"install"]) {
        LCShowAlert(@"lc.guestTweak.restartToInstall".loc);
        return LCControlAppURLHandlingStop;
    }

    return LCControlAppURLHandlingStop;
}

static void LCGuestLogWrite(NSString *probeLine, NSString *nsLogLine);
static BOOL LCVirtualScreenSize(CGSize *outSize);

// Handler for AppDelegate
@implementation UIApplication(LiveContainerHook)
// mac55 Dokkan 点击探针:began/ended 各记一行,落点(window 坐标)对
// 窗口 bounds、根视图 bounds、UIScreen(虚拟屏)bounds,看坐标系
// 哪层对不上。只读不改事件,节流防刷屏。
- (void)hook_sendEventDokkanProbe:(UIEvent *)event {
    if (event.type == UIEventTypeTouches) {
        static NSTimeInterval lastLogAt = 0;
        for (UITouch *touch in event.allTouches) {
            if (touch.phase == UITouchPhaseStationary) continue; // mac149 cancelled/moved也进探针:旧版只放began/ended,cancelled被吞账全程缺段
            UIWindow *win = touch.window;
            // mac149 专项探针:搜索触摸全程定层(began/ended/cancelled)。
            // 命中入口类才记:落点/命中链/识别器数与状态/key/appState/
            // 顶层签名,分清触摸没到、被取消、handler没跑、导航没跳。
            BOOL moved97 = touch.phase == UITouchPhaseMoved;
            if (moved97) { /* mac149 moved不记,滑动刷屏源头 */ }
            else if (win) {
                CGPoint spt92 = [touch locationInView:win];
                UIView *shit92 = [win hitTest:spt92 withEvent:event];
                NSString *scls92 = shit92 ? NSStringFromClass(shit92.class) : @"-";
                // mac149 顶部区域无条件记:类名不含判定词也记search-top-touch,
                // hit/chain原样,分清落点不在入口还是类名漏判。
                BOOL top98 = spt92.y < 140;
                if ((top98 || [scls92 containsString:@"Entrance"] ||
                    [scls92 containsString:@"Search"] ||
                    [scls92 containsString:@"search"]) &&
                    ![scls92 containsString:@"LeftSideBar"]) { // mac149 侧边栏入口误记搜索排除
                    NSMutableString *chain92 = [NSMutableString string];
                    NSInteger grCount92 = 0, grEnabled92 = 0;
                    UIView *cv92 = shit92;
                    for (int d92 = 0; cv92 && d92 < 8; cv92 = cv92.superview, d92++) {
                        [chain92 appendFormat:@"%@(gr%lu)>",
                         NSStringFromClass(cv92.class),
                         (unsigned long)cv92.gestureRecognizers.count];
                        for (UIGestureRecognizer *gr92 in cv92.gestureRecognizers) {
                            grCount92++;
                            if (gr92.enabled) grEnabled92++;
                            [chain92 appendFormat:@"[%@ st%ld]", NSStringFromClass(gr92.class), (long)gr92.state]; // mac149 每phase记手势状态全程
                        }
                    }
                    NSString *sline92 = [NSString stringWithFormat:
                        @"mac149 probe search-touch phase=%ld pt=%.0f,%.0f hit=%@ chain=%@ gr=%ld/%ld key=%d appState=%ld top=%@ win=%.0fx%.0f",
                        (long)touch.phase, spt92.x, spt92.y, scls92, chain92,
                        (long)grEnabled92, (long)grCount92,
                        win.isKeyWindow ? 1 : 0,
                        (long)UIApplication.sharedApplication.applicationState,
                        LCTopSignature90(win),
                        win.bounds.size.width, win.bounds.size.height];
                    LCGuestLogWrite(sline92, sline92);
                    LCRecognizeEvidence(top98 && ![scls92 containsString:@"Entrance"] && ![scls92 containsString:@"Search"] && ![scls92 containsString:@"search"] ? @"search-top-touch" : @"search-touch", sline92);
                }
            }
            // mac149 客体私信文件选择器探针无条件记:旧版只认top签名含
            // Picker/Document,选择器调出3次点滑0账——系统远程视图触摸
            // 可能不进客体sendEvent,或touch.window不是客体窗。改began/
            // ended全记win类/top/落点/hit,选择器在场另记evidence。
            // 只记不改事件;began/ended成对不记moved防刷屏。
            if (win && touch.phase != UITouchPhaseMoved) {
                NSString *top94 = LCTopSignature90(win);
                BOOL pickerish95 = [top94 containsString:@"Picker"] ||
                    [top94 containsString:@"Document"] ||
                    [top94 containsString:@"FileProvider"] ||
                    [top94 containsString:@"QuickPanel"] ||
                    [NSStringFromClass(win.class) containsString:@"Picker"] ||
                    [NSStringFromClass(win.class) containsString:@"Document"];
                // mac149 全记退役:只记选择器/QuickPanel/非key异常窗,
                // 普通触摸不再刷屏也不再白做hitTest
                if (pickerish95 || !win.isKeyWindow) {
                CGPoint ppt94 = [touch locationInView:win];
                UIView *phit94 = [win hitTest:ppt94 withEvent:event];
                NSString *pline94 = [NSString stringWithFormat:
                    @"mac149 probe guest-touch-any phase=%ld pt=%.0f,%.0f hit=%@ winClass=%@ top=%@ pickerish=%d key=%d appState=%ld win=%.0fx%.0f",
                    (long)touch.phase, ppt94.x, ppt94.y,
                    phit94 ? NSStringFromClass(phit94.class) : @"-",
                    NSStringFromClass(win.class), top94, pickerish95 ? 1 : 0,
                    win.isKeyWindow ? 1 : 0,
                    (long)UIApplication.sharedApplication.applicationState,
                    win.bounds.size.width, win.bounds.size.height];
                LCGuestLogWrite(pline94, pline94);
                LCRecognizeEvidence(@"guest-touch-any", pline94);
                if (touch.phase == UITouchPhaseBegan) LCWindowSnapshot99(@"touch-began"); // mac149 面板常驻接管时触摸当刻窗层级
                if (pickerish95) {
                    NSString *pk95 = [NSString stringWithFormat:
                        @"mac149 probe guest-picker-touch phase=%ld pt=%.0f,%.0f hit=%@ winClass=%@ top=%@ key=%d appState=%ld win=%.0fx%.0f",
                        (long)touch.phase, ppt94.x, ppt94.y,
                        phit94 ? NSStringFromClass(phit94.class) : @"-",
                        NSStringFromClass(win.class), top94,
                        win.isKeyWindow ? 1 : 0,
                        (long)UIApplication.sharedApplication.applicationState,
                        win.bounds.size.width, win.bounds.size.height];
                    LCGuestLogWrite(pk95, pk95);
                    LCRecognizeEvidence(@"guest-picker-touch", pk95);
                }
                }
            }
            if ((touch.phase == UITouchPhaseEnded || touch.phase == UITouchPhaseBegan) && win) {
                // mac149 began也排采样:全程状态从按下起记,不只松手后
                CGPoint pt90 = [touch locationInView:win];
                LCScheduleSearchFallback90([win hitTest:pt90 withEvent:event], win, event, [event.allTouches copy]);
            }
            NSTimeInterval now = [NSDate date].timeIntervalSince1970;
            if (now - lastLogAt < 0.3) continue;
            lastLogAt = now;
            // mac149 文件模态摘sendEvent私货:选择器在场时落指不再
            // makeKeyWindow抢key、不再伪造DidBecomeActive——原版触摸
            // 路径零拦截,key易主触发resign/become链与识别器重置,
            // 系统远程视图began可能被吞、moved全是空气(所有app文件
            // 管理器点滑卡死对上共用层)。模态外原样保留(搜索靠它
            // 设key),不影响已过功能;只摘这两样,探针记账不动。
            // mac149收敛:sendEvent私货全摘——落指不再makeKeyWindow抢key、
            // 不再伪造DidBecomeActive,回原版触摸路径零拦截(全量对照:
            // 原版零拦截,我们began中途换key+伪造激活是搜索/文件共用
            // 嫌疑)。只记账:key/appState当刻值留证据,不改事件。
            if (touch.phase == UITouchPhaseBegan && win && (LCModalPickerActive108 || !win.isKeyWindow)) { // mac149 正常began不记
                NSString *yieldLine = [NSString stringWithFormat:
                    @"mac149 probe modal-yield sendEvent-untouched key=%d appState=%ld modal=%d winClass=%@",
                    win.isKeyWindow ? 1 : 0,
                    (long)UIApplication.sharedApplication.applicationState,
                    LCModalPickerActive108 ? 1 : 0,
                    NSStringFromClass(win.class)];
                LCGuestLogWrite(yieldLine, yieldLine);
                LCRecognizeEvidence(@"modal-yield", yieldLine);
            }
            // mac149 dokkan tap探针退役(坐标链已定层)
        }
    }
    [self hook_sendEventDokkanProbe:event];
}
- (void)hook__applicationOpenURLAction:(id)action payload:(NSDictionary *)payload origin:(id)origin {
    NSURL *url = [NSURL URLWithString:payload[UIApplicationLaunchOptionsURLKey]];
    NSString* replacementURLString = nil;
    LCControlAppURLHandling decision = LCHandleControlAppURL(url, &replacementURLString);
    if(decision == LCControlAppURLHandlingStop) {
        return;
    }
    if(decision == LCControlAppURLHandlingReplaceURL) {
        NSMutableDictionary* newPayload = [payload mutableCopy];
        newPayload[UIApplicationLaunchOptionsURLKey] = replacementURLString;
        [self hook__applicationOpenURLAction:action payload:newPayload origin:origin];
        return;
    }
    [self hook__applicationOpenURLAction:action payload:payload origin:origin];
}

- (void)hook__connectUISceneFromFBSScene:(id)scene transitionContext:(UIApplicationSceneTransitionContext*)context {
#if !TARGET_OS_MACCATALYST
    NSString* decodedUrlStr = launchURLProcessed ? nil : NSUserDefaults.lcLaunchURL;
    launchURLProcessed = YES;
    NSString* urlStr;
        
    if(!decodedUrlStr && context.payload && (urlStr = context.payload[UIApplicationLaunchOptionsURLKey])) {
        do {
            if([urlStr hasPrefix:[NSString stringWithFormat: @"%@://open-url", NSUserDefaults.lcAppUrlScheme]]) {
                NSURLComponents* lcUrl = [NSURLComponents componentsWithString:urlStr];
                NSString* realUrlEncoded = lcUrl.queryItems[0].value;
                if(!realUrlEncoded) break;
                // Convert the base64 encoded url into String
                NSData *decodedData = [[NSData alloc] initWithBase64EncodedString:realUrlEncoded options:0];
                decodedUrlStr = [[NSString alloc] initWithData:decodedData encoding:NSUTF8StringEncoding];
            } else if([urlStr hasPrefix:NSUserDefaults.lcAppUrlScheme]) {
                context.payload = nil;
                context.actions = nil;
            }
        } while (0);
    }
    
    do {
        if(!decodedUrlStr) break;
        NSURL* decodedUrl = [NSURL URLWithString:decodedUrlStr];
        if(decodedUrl.isFileURL) {
            resolveLaunchExtensionFileBookmark();
        }
        
        NSMutableDictionary* newDict = [context.payload mutableCopy];
        if(!newDict) newDict = [NSMutableDictionary new];
        newDict[UIApplicationLaunchOptionsURLKey] = decodedUrlStr;
        context.payload = newDict;
        
        
        UIOpenURLAction *urlAction = nil;
        for (id obj in context.actions.allObjects) {
            if ([obj isKindOfClass:UIOpenURLAction.class]) {
                urlAction = obj;
                break;
            }
        }
        
        NSMutableSet *newActions = context.actions.mutableCopy;
        if(newActions && urlAction) {
            [newActions removeObject:urlAction];
        }
        if(!newActions) newActions = [NSMutableSet new];
        
        UIOpenURLAction *newUrlAction = [[UIOpenURLAction alloc] initWithURL:decodedUrl];
        [newActions addObject:newUrlAction];
        context.actions = newActions;
        
    } while(0);
    
#endif
    [self hook__connectUISceneFromFBSScene:scene transitionContext:context];
}

-(BOOL)hook__handleDelegateCallbacksWithOptions:(id)arg1 isSuspended:(BOOL)arg2 restoreState:(BOOL)arg3 {
    BOOL ans = [self hook__handleDelegateCallbacksWithOptions:arg1 isSuspended:arg2 restoreState:arg3];
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
//        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            LSApplicationWorkspace* workspace = [objc_lookUpClass("LSApplicationWorkspace") defaultWorkspace];
            [workspace openApplicationWithBundleID:@"com.apple.springboard"];
            [workspace openApplicationWithBundleID:NSUserDefaults.lcMainBundle.bundleIdentifier];
        });

    });


    return ans;
}

- (void)hook_openURL:(NSURL *)url options:(NSDictionary<NSString *,id> *)options completionHandler:(void (^)(_Bool))completion {
    if(NSUserDefaults.isSideStore && ![url.scheme isEqualToString:@"livecontainer"]) {
        [self hook_openURL:url options:options completionHandler:completion];
        return;
    }
    
    BOOL openSelf = canAppOpenItself(url);
    BOOL redirectToHost = shouldRedirectOpenURLToHost(url);;
    BOOL log104 = LCIsRouteLog104(url, openSelf);
    if(openSelf || redirectToHost) {
        NSString* schemeToUse = openSelf ? NSUserDefaults.lcAppUrlScheme : @"livecontainer";
        NSData *data = [url.absoluteString dataUsingEncoding:NSUTF8StringEncoding];
        NSString *encodedUrl = [data base64EncodedStringWithOptions:0];
        NSString* finalUrlStr = [NSString stringWithFormat:@"%@://open-url?url=%@", schemeToUse, encodedUrl];
        NSURL* finalUrl = [NSURL URLWithString:finalUrlStr];
        if(log104) LCRouteLog104(@"app-rewrite",
            [NSString stringWithFormat:@"orig=%@ openSelf=%d redirect=%d finalScheme=%@ finalNil=%d",
             url, openSelf ? 1 : 0, redirectToHost ? 1 : 0, schemeToUse, finalUrl ? 0 : 1]);
        [self hook_openURL:finalUrl options:options completionHandler:^(BOOL ok) {
            if(log104) LCRouteLog104(@"app-rewrite-done",
                [NSString stringWithFormat:@"orig=%@ success=%d", url, ok ? 1 : 0]);
            if(completion) completion(ok);
        }];
    } else {
        if(log104) LCRouteLog104(@"app-passthrough",
            [NSString stringWithFormat:@"orig=%@ openSelf=0 redirect=0", url]);
        [self hook_openURL:url options:options completionHandler:completion];
    }
}
- (BOOL)hook_canOpenURL:(NSURL *) url {
    BOOL self105 = canAppOpenItself(url);
    BOOL redir105 = shouldRedirectOpenURLToHost(url);
    BOOL orig105 = [self hook_canOpenURL:url];
    if (LCIsRouteLog104(url, self105))
        LCRouteLog104(@"can-open-url",
            [NSString stringWithFormat:@"orig=%@ openSelf=%d redirect=%d origResult=%d",
             url, self105 ? 1 : 0, redir105 ? 1 : 0, orig105 ? 1 : 0]);
    return self105 || redir105 || orig105;
}

- (void)hook_setDelegate:(id<UIApplicationDelegate>)delegate {
    // mac54 通用自适应:虚拟屏 UIScreen 钩子对所有客体装。旧版只给
    // 不支持 scene 的老 app 装,现代 scene app(交友类)永远读真机
    // 440 宽排版,全局自适应开了也不生效、右缘裁切。once 防重复
    // swizzle 把钩子换回去。
    LCInstallVirtualScreenHook();
    if(![delegate respondsToSelector:@selector(application:configurationForConnectingSceneSession:options:)]) {
        // Fix old apps black screen when UIApplicationSupportsMultipleScenes is YES
        static dispatch_once_t oldAppOnce;
        dispatch_once(&oldAppOnce, ^{
            swizzle(UIWindow.class, @selector(makeKeyAndVisible), @selector(hook_makeKeyAndVisible));
            swizzle(UIWindow.class, @selector(makeKeyWindow), @selector(hook_makeKeyWindow));
            swizzle(UIWindow.class, @selector(setHidden:), @selector(hook_setHidden:));
            // Fix apps that do not support UISceneDelegate getting 0 status bar frame
            swizzle(UIApplication.class, @selector(statusBarFrame), @selector(hook_statusBarFrame));
        });
    }
    [self hook_setDelegate:delegate];
}

// Per-app "virtual screen": apps such as bilibili compute their player layout from
// UIScreen.main.bounds, which is process wide and unaffected by scene settings. The
// host writes the window size into the app group; we answer UIScreen with it.
// TweakLoader is not linked against LCSharedUtils; look the class up at runtime.
static NSString *LCGuestAppGroupID(void) {
    Class cls = NSClassFromString(@"LCSharedUtils");
    if (cls && [cls respondsToSelector:@selector(appGroupID)]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
        return [cls performSelector:@selector(appGroupID)];
#pragma clang diagnostic pop
    }
    return nil;
}

static BOOL LCVirtualScreenSize(CGSize *outSize) {
    NSString *group = LCGuestAppGroupID();
    if (!group.length) return NO;
    NSString *bundleId = [NSBundle mainBundle].bundleIdentifier ?: @"";
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:group];
    // mac54 同 app 多容器/多窗各读各的:优先容器 UUID 键(HOME 末段
    // 即容器文件夹名),没有再退 bundle 键兼容旧宿主写入。
    const char *home = getenv("HOME");
    NSString *containerId = home ? [NSString stringWithUTF8String:home].lastPathComponent : @"";
    double width = 0, height = 0;
    if (containerId.length) {
        width = [defaults doubleForKey:[@"LCVirtualScreenW." stringByAppendingString:containerId]];
        height = [defaults doubleForKey:[@"LCVirtualScreenH." stringByAppendingString:containerId]];
    }
    if (width < 50 || height < 50) {
        width = [defaults doubleForKey:[@"LCVirtualScreenW." stringByAppendingString:bundleId]];
        height = [defaults doubleForKey:[@"LCVirtualScreenH." stringByAppendingString:bundleId]];
    }
    if (width < 50 || height < 50) return NO;
    if (outSize) *outSize = CGSizeMake(width, height);
    return YES;
}

+ (BOOL)_wantsApplicationBehaviorAsExtension {
    // Fix LiveProcess: Make _UIApplicationWantsExtensionBehavior return NO so delegate code runs in the run loop
    return YES;
}

- (CGRect)hook_statusBarFrame {
    UIStatusBarManager* manager = [(UIWindowScene*)(UIApplication.sharedApplication.connectedScenes.anyObject) statusBarManager];
    if(manager) {
        return manager.statusBarFrame;
    } else {
        return [self hook_statusBarFrame];
    }
}

@end

// Handler for SceneDelegate
@implementation UIScreen(LiveContainerHook)

- (CGRect)hook_screenBounds {
    CGSize size = CGSizeZero;
    BOOL hasVS = LCVirtualScreenSize(&size);
    // mac57 三链探针:客体自然读 UIScreen.bounds 的次数与返回值,
    // 前 3 次全记、之后 15s 节流,证明钩子被真实查询路径走到。
    static NSUInteger vsQueryCount = 0;
    static NSTimeInterval vsQueryLastLogAt = 0;
    static CGSize vsLastRet = {0, 0};
    vsQueryCount++;
    NSTimeInterval nowQ = [NSDate date].timeIntervalSince1970;
    // mac61 探针:vs 返回值一变就记(Dokkan 初值 229 后值 321 的时序),
    // 并跟一张几何快照看 scene/window 跟没跟上。
    CGSize retNow = hasVS ? size : [self hook_screenBounds].size;
    if (vsLastRet.width > 0 &&
        (fabs(retNow.width - vsLastRet.width) > 0.5 ||
         fabs(retNow.height - vsLastRet.height) > 0.5)) {
        NSString *chg = [NSString stringWithFormat:
            @"mac65 probe vs-change count=%lu %.0fx%.0f->%.0fx%.0f",
            (unsigned long)vsQueryCount,
            vsLastRet.width, vsLastRet.height, retNow.width, retNow.height];
        LCGuestLogWrite(chg, chg);
        dispatch_async(dispatch_get_main_queue(), ^{
            LCMac59GeomSnapshot(@"vs-change");
        });
    }
    vsLastRet = retNow;
    if (vsQueryCount <= 3 || nowQ - vsQueryLastLogAt > 15.0) {
        vsQueryLastLogAt = nowQ;
        NSString *line = [NSString stringWithFormat:
            @"mac65 probe vs-query count=%lu ret=%@%.0fx%.0f",
            (unsigned long)vsQueryCount, hasVS ? @"" : @"real ",
            hasVS ? size.width : [self hook_screenBounds].size.width,
            hasVS ? size.height : [self hook_screenBounds].size.height];
        LCGuestLogWrite(line, line);
    }
    if (hasVS) return CGRectMake(0, 0, size.width, size.height);
    return [self hook_screenBounds];
}

- (CGRect)hook_screenNativeBounds {
    CGSize size = CGSizeZero;
    if (LCVirtualScreenSize(&size)) {
        CGFloat scale = UIScreen.mainScreen.scale > 0 ? UIScreen.mainScreen.scale : 3.0;
        return CGRectMake(0, 0, size.width * scale, size.height * scale);
    }
    return [self hook_screenNativeBounds];
}

@end

@implementation UIScene(LiveContainerHook)
- (void)hook_scene:(id)scene didReceiveActions:(NSSet *)actions fromTransitionContext:(id)context {
    UIOpenURLAction *urlAction = nil;
    for (id obj in actions.allObjects) {
        if ([obj isKindOfClass:UIOpenURLAction.class]) {
            urlAction = obj;
            break;
        }
    }

    if(!urlAction) {
        [self hook_scene:scene didReceiveActions:actions fromTransitionContext:context];
        return;
    }
    NSString* replacementURLString = nil;
    LCControlAppURLHandling decision = LCHandleControlAppURL(urlAction.url, &replacementURLString);
    if(decision == LCControlAppURLHandlingStop) {
        return;
    }
    if(decision == LCControlAppURLHandlingReplaceURL) {
        NSURL* finalURL = [NSURL URLWithString:replacementURLString];
        if(!finalURL) {
            return;
        }
        NSMutableSet *newActions = actions.mutableCopy;
        [newActions removeObject:urlAction];
        UIOpenURLAction *newUrlAction = [[UIOpenURLAction alloc] initWithURL:finalURL];
        [newActions addObject:newUrlAction];
        [self hook_scene:scene didReceiveActions:newActions fromTransitionContext:context];
        return;
    }
    [self hook_scene:scene didReceiveActions:actions fromTransitionContext:context];
}

- (void)hook_openURL:(NSURL *)url options:(UISceneOpenExternalURLOptions *)options completionHandler:(void (^)(BOOL success))completion {
    BOOL openSelf = canAppOpenItself(url);
    BOOL redirectToHost = shouldRedirectOpenURLToHost(url);
    BOOL log104 = LCIsRouteLog104(url, openSelf);
    if(openSelf || redirectToHost) {
        NSString* schemeToUse = openSelf ? NSUserDefaults.lcAppUrlScheme : @"livecontainer";
        NSData *data = [url.absoluteString dataUsingEncoding:NSUTF8StringEncoding];
        NSString *encodedUrl = [data base64EncodedStringWithOptions:0];
        NSString* finalUrlStr = [NSString stringWithFormat:@"%@://open-url?url=%@", schemeToUse, encodedUrl];
        NSURL* finalUrl = [NSURL URLWithString:finalUrlStr];
        if(log104) LCRouteLog104(@"scene-rewrite",
            [NSString stringWithFormat:@"orig=%@ openSelf=%d redirect=%d finalScheme=%@ finalNil=%d",
             url, openSelf ? 1 : 0, redirectToHost ? 1 : 0, schemeToUse, finalUrl ? 0 : 1]);
        [self hook_openURL:finalUrl options:options completionHandler:^(BOOL ok) {
            if(log104) LCRouteLog104(@"scene-rewrite-done",
                [NSString stringWithFormat:@"orig=%@ success=%d", url, ok ? 1 : 0]);
            if(completion) completion(ok);
        }];
    } else {
        if(log104) LCRouteLog104(@"scene-passthrough",
            [NSString stringWithFormat:@"orig=%@ openSelf=0 redirect=0", url]);
        [self hook_openURL:url options:options completionHandler:completion];
    }
}
@end

@implementation FBSSceneParameters(LiveContainerHook)
- (instancetype)hook_initWithXPCDictionary:(NSDictionary*)dict {

    FBSSceneParameters* ans = [self hook_initWithXPCDictionary:dict];
    UIMutableApplicationSceneSettings* settings = [ans.settings mutableCopy];
    UIMutableApplicationSceneClientSettings* clientSettings = [ans.clientSettings mutableCopy];
    [settings setInterfaceOrientation:LCOrientationLock];
    [clientSettings setInterfaceOrientation:LCOrientationLock];
    ans.settings = settings;
    ans.clientSettings = clientSettings;
    return ans;
}
@end



@implementation UIViewController(LiveContainerHook)

// mac149 客体文件选择器探针:present/完成全记(选择器类/presenter/key),
// 选中取消走选择器窗触摸账+top签名变化对账。只记不改呈现。
- (void)hook_presentViewController94:(UIViewController *)vc animated:(BOOL)animated completion:(void (^)(void))completion {
    NSString *cls94 = NSStringFromClass(vc.class);
    BOOL isPicker94 = [cls94 containsString:@"Picker"] || [cls94 containsString:@"Document"] || [cls94 containsString:@"FileProvider"];
    // mac149 A宿主代弹桥:系统远程视图不复合任何祖先变换(mac110宿主层/
    // mac113客体内层双实锤),等比形态与可点滑在客体scene内互斥。
    // 文档选择器拦截不真弹,写共享请求给宿主在真实全屏scene代弹
    // (单任务等价,形态正可点滑、app窗不被顶),选中复制回客体
    // Inbox合成delegate回调。宿主2.5s无应答(单任务/无宿主窗)
    // 回退原present随窗挤压保可用,不卡死。照片类picker不拦。
    static BOOL LCPickerBridgeActive114 = NO;
    if ([vc isKindOfClass:UIDocumentPickerViewController.class] &&
        !LCPickerBridgeActive114 && NSUserDefaults.lcSharedDefaults) {
        LCPickerBridgeActive114 = YES;
        UIDocumentPickerViewController *doc114 = (UIDocumentPickerViewController *)vc;
        NSString *reqId114 = NSUUID.UUID.UUIDString;
        id delegate114 = doc114.delegate;
        UIViewController *presenter114 = self;
        void (^origCompletion114)(void) = completion;
        NSUserDefaults *shared114 = NSUserDefaults.lcSharedDefaults;
        [shared114 removeObjectForKey:@"LCPickerBridge149Result"];
        [shared114 removeObjectForKey:@"LCPickerBridge149Ack"];
        [shared114 setObject:@{
            @"id": reqId114,
            @"bundle": [[NSBundle mainBundle] bundleIdentifier] ?: @"",
            @"at": @([NSDate date].timeIntervalSince1970),
            @"multiple": @(doc114.allowsMultipleSelection),
        } forKey:@"LCPickerBridge149Request"];
        [shared114 synchronize];
        NSString *line114 = [NSString stringWithFormat:
            @"mac149 probe picker-bridge130 what=request id=%@ picker=%@ presenter=%@ delegate=%@ multiple=%d",
            reqId114, cls94, NSStringFromClass(self.class),
            delegate114 ? NSStringFromClass([delegate114 class]) : @"nil",
            doc114.allowsMultipleSelection ? 1 : 0];
        LCGuestLogWrite(line114, line114);
        LCRecognizeEvidence(@"picker-bridge130", line114);
        __block BOOL acked114 = NO;
        __block BOOL done114 = NO;
        __block NSInteger ticks114 = 0;
        __block void (^poll114)(void) = nil;
        poll114 = ^{
            if (done114) { poll114 = nil; return; }
            ticks114++;
            NSUserDefaults *d114 = NSUserDefaults.lcSharedDefaults;
            if (!acked114 &&
                [[d114 stringForKey:@"LCPickerBridge149Ack"] isEqualToString:reqId114]) {
                acked114 = YES;
                NSString *al114 = [NSString stringWithFormat:
                    @"mac149 probe picker-bridge130 what=ack id=%@ ticks=%ld",
                    reqId114, (long)ticks114];
                LCGuestLogWrite(al114, al114);
                LCRecognizeEvidence(@"picker-bridge130", al114);
                if (origCompletion114) origCompletion114();
            }
            NSDictionary *res114 = [d114 dictionaryForKey:@"LCPickerBridge149Result"];
            if (res114 && [res114[@"id"] isEqualToString:reqId114]) {
                done114 = YES;
                LCPickerBridgeActive114 = NO;
                [d114 removeObjectForKey:@"LCPickerBridge149Request"];
                [d114 removeObjectForKey:@"LCPickerBridge149Result"];
                [d114 removeObjectForKey:@"LCPickerBridge149Ack"];
                [d114 synchronize];
                BOOL cancelled114 = [res114[@"cancelled"] boolValue];
                NSArray<NSString *> *paths114 = res114[@"paths"] ?: @[];
                NSMutableArray<NSURL *> *urls114 = [NSMutableArray array];
                NSString *docs114 = [NSSearchPathForDirectoriesInDomains(
                    NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
                NSString *inbox114 = [docs114 stringByAppendingPathComponent:@"Inbox"];
                [[NSFileManager defaultManager] createDirectoryAtPath:inbox114
                    withIntermediateDirectories:YES attributes:nil error:nil];
                for (NSString *src114 in paths114) {
                    NSString *name114 = src114.lastPathComponent ?: @"file";
                    NSString *dst114 = [inbox114 stringByAppendingPathComponent:name114];
                    if ([[NSFileManager defaultManager] fileExistsAtPath:dst114]) {
                        NSString *stem114 = name114.stringByDeletingPathExtension;
                        NSString *ext114 = name114.pathExtension;
                        dst114 = [inbox114 stringByAppendingPathComponent:
                            [NSString stringWithFormat:@"%@-%@%@%@",
                             stem114, [reqId114 substringToIndex:8],
                             ext114.length ? @"." : @"", ext114]];
                    }
                    NSError *err114 = nil;
                    if ([[NSFileManager defaultManager] copyItemAtPath:src114
                            toPath:dst114 error:&err114])
                        [urls114 addObject:[NSURL fileURLWithPath:dst114]];
                    else
                        [urls114 addObject:[NSURL fileURLWithPath:src114]];
                }
                NSString *rl114 = [NSString stringWithFormat:
                    @"mac149 probe picker-bridge130 what=result id=%@ cancelled=%d paths=%lu urls=%lu delegate=%@",
                    reqId114, cancelled114 ? 1 : 0,
                    (unsigned long)paths114.count, (unsigned long)urls114.count,
                    delegate114 ? NSStringFromClass([delegate114 class]) : @"nil"];
                LCGuestLogWrite(rl114, rl114);
                LCRecognizeEvidence(@"picker-bridge130", rl114);
                if (cancelled114) {
                    if ([delegate114 respondsToSelector:@selector(documentPickerWasCancelled:)])
                        [delegate114 documentPickerWasCancelled:doc114];
                } else if ([delegate114 respondsToSelector:
                        @selector(documentPicker:didPickDocumentsAtURLs:)]) {
                    [delegate114 documentPicker:doc114 didPickDocumentsAtURLs:urls114];
                }
                poll114 = nil;
                return;
            }
            if (!acked114 && ticks114 >= 10) {
                // 2.5s无宿主应答:回退原present(随窗挤压保可用)
                done114 = YES;
                LCPickerBridgeActive114 = NO;
                [d114 removeObjectForKey:@"LCPickerBridge149Request"];
                [d114 synchronize];
                NSString *fl114 = [NSString stringWithFormat:
                    @"mac149 probe picker-bridge130 what=fallback-no-ack id=%@", reqId114];
                LCGuestLogWrite(fl114, fl114);
                LCRecognizeEvidence(@"picker-bridge130", fl114);
                LCModalPickerFlag108(YES, cls94);
                LCModalPickerArm108(doc114);
                [presenter114 hook_presentViewController94:doc114
                    animated:animated completion:origCompletion114];
                poll114 = nil;
                return;
            }
            if (ticks114 >= 720) { // 应答后180s无结果按取消收尾
                done114 = YES;
                LCPickerBridgeActive114 = NO;
                NSString *tl114 = [NSString stringWithFormat:
                    @"mac149 probe picker-bridge130 what=timeout-cancel id=%@", reqId114];
                LCGuestLogWrite(tl114, tl114);
                LCRecognizeEvidence(@"picker-bridge130", tl114);
                if ([delegate114 respondsToSelector:@selector(documentPickerWasCancelled:)])
                    [delegate114 documentPickerWasCancelled:doc114];
                poll114 = nil;
                return;
            }
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                (int64_t)(0.25 * NSEC_PER_SEC)),
                dispatch_get_main_queue(), poll114);
        };
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
            (int64_t)(0.25 * NSEC_PER_SEC)),
            dispatch_get_main_queue(), poll114);
        LCNavProbe99(@"present", cls94);
        return;
    }
    if (isPicker94) {
        NSString *line94 = [NSString stringWithFormat:
            @"mac149 probe guest-picker-present picker=%@ presenter=%@ key=%d appState=%ld",
            cls94, NSStringFromClass(self.class),
            self.view.window.isKeyWindow ? 1 : 0,
            (long)UIApplication.sharedApplication.applicationState];
        LCGuestLogWrite(line94, line94);
        LCRecognizeEvidence(@"guest-picker-present", line94);
        LCModalPickerFlag108(YES, cls94); // mac149 举旗让宿主全窗手势让行
        LCModalPickerArm108(vc);
    }
    void (^wrapped94)(void) = completion;
    if (isPicker94) {
        void (^orig94)(void) = completion;
        wrapped94 = ^{
            NSString *line94 = [NSString stringWithFormat:
                @"mac149 probe guest-picker-presented picker=%@ top=%@",
                cls94, vc.view.window ? LCTopSignature90(vc.view.window) : @"-"];
            LCGuestLogWrite(line94, line94);
            LCRecognizeEvidence(@"guest-picker-presented", line94);
            if (orig94) orig94();
        };
    }
    LCNavProbe99(@"present", cls94);
    [self hook_presentViewController94:vc animated:animated completion:wrapped94];
    LCWindowSnapshot99(@"present");
}

- (void)hook_dismiss99:(BOOL)animated completion:(void (^)(void))completion {
    // mac149 降旗认实例+代次:只降自己举的旗。迟到dismiss打在
    // 新picker上不降旗(扩窗跳回卡死根因);真关后延迟复查,
    // 期间有新picker接管(gen变)则不降。
    NSString *selfCls108 = NSStringFromClass(self.class);
    UIViewController *pres108 = self.presentedViewController;
    NSString *presCls108 = pres108 ? NSStringFromClass(pres108.class) : @"";
    BOOL selfPicker110 = [selfCls108 containsString:@"Picker"] ||
        [selfCls108 containsString:@"Document"];
    BOOL presPicker110 = [presCls108 containsString:@"Picker"] ||
        [presCls108 containsString:@"Document"];
    UIViewController *target110 = presPicker110 ? pres108
        : (selfPicker110 ? self : nil);
    if (target110) {
        if (LCModalPickerCurrent110 && target110 != LCModalPickerCurrent110) {
            NSString *line110 = [NSString stringWithFormat:
                @"mac149 probe modal-yield dismiss-ignored target=%@ current=%@",
                NSStringFromClass(target110.class),
                NSStringFromClass(LCModalPickerCurrent110.class)];
            LCGuestLogWrite(line110, line110);
            LCRecognizeEvidence(@"modal-yield", line110);
        } else {
            NSInteger gen110 = LCModalPickerGen110;
            __weak UIViewController *weakTarget110 = target110;
            // mac149 返回不挤:旧0.6s单查+续旗节拍让exit滞后
            // 5.8s挤压实锤。改0.08s重试环(上限约2.4s):picker
            // 一离场立刻降旗,宿主0.15s巡查即恢复;代次变(新
            // picker接管)立刻停,护栏防误降不拖慢真关。
            __block NSInteger tries112 = 0;
            __block void (^check112)(void) = nil;
            check112 = ^{
                if (gen110 != LCModalPickerGen110) { check112 = nil; return; }
                UIViewController *tp = weakTarget110;
                if (tp && (tp.presentingViewController || tp.view.window)) {
                    if (++tries112 < 30)
                        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                            (int64_t)(0.08 * NSEC_PER_SEC)),
                            dispatch_get_main_queue(), check112);
                    else check112 = nil;
                    return;
                }
                [LCModalPickerTimer108 invalidate];
                LCModalPickerTimer108 = nil;
                LCModalPickerCurrent110 = nil;
                LCModalPickerFlag108(NO, @"dismiss-confirmed");
                check112 = nil;
            };
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                (int64_t)(0.08 * NSEC_PER_SEC)),
                dispatch_get_main_queue(), check112);
        }
    }
    LCNavProbe99(@"dismiss", NSStringFromClass(self.class));
    [self hook_dismiss99:animated completion:completion];
    LCWindowSnapshot99(@"dismiss");
}

- (void)hook_viewDidAppear99:(BOOL)animated {
    [self hook_viewDidAppear99:animated];
    LCNavProbe99(@"vc-appear", NSStringFromClass(self.class));
}
- (UIInterfaceOrientationMask)hook___supportedInterfaceOrientations {
    if(LCOrientationLock == UIInterfaceOrientationLandscapeRight) {
        return UIInterfaceOrientationMaskLandscape;
    } else {
        return UIInterfaceOrientationMaskPortrait;
    }

}

- (BOOL)hook_shouldAutorotateToInterfaceOrientation:(NSInteger)orientation {
    return YES;
}

@end

@implementation UINavigationController(LiveContainerHook99)
- (void)hook_push99:(UIViewController *)vc animated:(BOOL)animated {
    LCNavProbe99(@"push", NSStringFromClass(vc.class));
    [self hook_push99:vc animated:animated];
}
- (void)hook_setVCs99:(NSArray<UIViewController *> *)vcs animated:(BOOL)animated {
    LCNavProbe99(@"setVCs", vcs.count ? NSStringFromClass(vcs.lastObject.class) : @"-");
    [self hook_setVCs99:vcs animated:animated];
}
@end

@implementation UIWindow(hook)
- (void)hook_setAutorotates:(BOOL)autorotates forceUpdateInterfaceOrientation:(BOOL)force {
    [self hook_setAutorotates:YES forceUpdateInterfaceOrientation:YES];
}

- (void)hook_makeKeyAndVisible {
    [self updateWindowScene];
    [self hook_makeKeyAndVisible];
}
- (void)hook_makeKeyWindow {
    [self updateWindowScene];
    [self hook_makeKeyWindow];
}
- (void)hook_resignKeyWindow {
    [self updateWindowScene];
    [self hook_resignKeyWindow];
}
- (void)hook_setHidden:(BOOL)hidden {
    [self updateWindowScene];
    [self hook_setHidden:hidden];
}
- (void)updateWindowScene {
    for(UIWindowScene *windowScene in UIApplication.sharedApplication.connectedScenes) {
        if(!self.windowScene && self.screen == windowScene.screen) {
            self.windowScene = windowScene;
            break;
        }
    }
}
@end

// ===== LCBeauty 全局美颜（美颜相机全套 E0+E1，2026-12-24）=====
// E0 探针：与麦克风探针共用 LCMicProbe 开关，记录 output/delegate/帧格式/预览路。
// E1 单应用：hook AVCaptureVideoDataOutput delegate，帧回调内 CI 高反差磨皮
// （YUCI/MetalPetal 同算法的 CI 等价链，项目未引 MetalPetal 依赖故不整引）
// +美白/红润/锐化，Vision 76 点 warp 瘦脸/大眼/瘦鼻/下巴，镜头镜像，
// 人像分割背景虚化。参数 LCBeauty* 存 appGroup，设置页四组滑杆，默认全关。
// 多任务扩展进程无摄像头，本层只在单应用（宿主进程）生效；多任务等代采骨架。
#import <AVFoundation/AVFoundation.h>
#import <CoreImage/CoreImage.h>
#import <Vision/Vision.h>
#import <CoreMedia/CoreMedia.h>
#include <math.h>
#include <unistd.h>

static NSUserDefaults *LCBeautyDefaults(void) { return NSUserDefaults.lcSharedDefaults; }
static BOOL LCBeautyOn(void) { return [LCBeautyDefaults() boolForKey:@"LCBeautyEnabled"]; }
static BOOL LCVCamOn(void) { return [LCBeautyDefaults() boolForKey:@"LCVCamEnabled"]; }
static BOOL LCBeautyProbeOn(void) { return [LCBeautyDefaults() boolForKey:@"LCMicProbe"] || LCBeautyOn() || LCVCamOn(); }
// mac14 默认（2026-12-26 真机反馈：mac13 画面扭曲不自然、美白磨皮不明显）：
// 液化默认略回落求自然（slim/eye/head/chin），皮肤默认上调求看得见
// （smooth 0.55/white 0.40，对齐 Uyali white 默认 40/100、YUCI amount 锚点）。
static NSDictionary *LCBeautyDefaultsV14(void) {
    return @{@"LCBeautySmooth":@0.55,@"LCBeautyWhiten":@0.40,
        @"LCBeautyRosy":@0.15,@"LCBeautySharpen":@0.12,@"LCBeautyEye":@0.25,
        @"LCBeautyNose":@0.15,@"LCBeautySlim":@0.22,@"LCBeautyHead":@0.12,
        @"LCBeautyChin":@0.10,@"LCBeautyFilter":@0.0,@"LCBeautyBgBlur":@0.0};
}
// 一次性迁移：已存档的旧默认不随新默认生效。只迁「没存过」或「存的正好是
// 任一旧默认（mac13 档/客体旧默认/设置页旧 @AppStorage 默认）」的键，用户
// 自己调过的值原样保留；迁完打版本标记 LCBeautyDefaultsV14Migrated 不再跑。
static void LCBeautyMigrateDefaultsV14(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSUserDefaults *d = LCBeautyDefaults();
        if ([d boolForKey:@"LCBeautyDefaultsV14Migrated"]) return;
        NSArray *oldDefaults = @[
            @{@"LCBeautySmooth":@0.45,@"LCBeautyWhiten":@0.30,@"LCBeautyEye":@0.28,
              @"LCBeautyNose":@0.15,@"LCBeautySlim":@0.25,@"LCBeautyHead":@0.15,
              @"LCBeautyChin":@0.12},
            @{@"LCBeautySmooth":@0.35,@"LCBeautyWhiten":@0.25,@"LCBeautyEye":@0.25,
              @"LCBeautyNose":@0.10,@"LCBeautySlim":@0.18,@"LCBeautyHead":@0.10,
              @"LCBeautyChin":@0.10},
            @{@"LCBeautySmooth":@0.5,@"LCBeautyWhiten":@0.4,@"LCBeautyEye":@0.3,
              @"LCBeautyNose":@0.2,@"LCBeautySlim":@0.3,@"LCBeautyHead":@0.2,
              @"LCBeautyChin":@0.2}];
        NSDictionary *def = LCBeautyDefaultsV14();
        for (NSString *k in def) {
            NSNumber *stored = [d objectForKey:k];
            BOOL isOldDefault = NO;
            for (NSDictionary *old in oldDefaults) {
                if (stored && old[k] &&
                    fabs(stored.doubleValue - [old[k] doubleValue]) < 0.001)
                    isOldDefault = YES;
            }
            if (!stored || isOldDefault) [d setObject:def[k] forKey:k];
        }
        [d setBool:YES forKey:@"LCBeautyDefaultsV14Migrated"];
    });
}
static double LCBeautyParam(NSString *k) {
    LCBeautyMigrateDefaultsV14();
    NSUserDefaults *d = LCBeautyDefaults();
    if (![d objectForKey:k]) {
        return [LCBeautyDefaultsV14()[k] doubleValue];
    }
    double v = [d doubleForKey:k];
    return v < 0 ? 0 : (v > 1 ? 1 : v);
}
// 统一探针日志（2026-12-24）：客体直写 AppGroup 共享文件 guest-probe.log，
// 宿主 PiPManager 按偏移合并进 LC-AutoPiP.log。
// mac20 日志精简真落地（采集链冻结，只掐日志）：
// 旧版三处漏：1) 见 "err" 放行，err=0/verr=- 全绕过；2) LCBeautyLog
// 绕过门控直写 NSLog+defaults 环，宿主每 100ms 排水逐行重打；
// 3) mic 同时写文件+defaults 双通道，宿主两路都收重复刷。
// 现单入口 LCGuestLogWrite：mic/beauty 默认只计数、30 秒汇一行
// log-summary，详细开关 LCVerboseLog（默认关、诊断才开）开才逐行；
// 真错误（err=非零/fail/denied/exception）与关键行（hooks installed/
// ball/vcam 启停）永记；单通道写文件，文件不可用才 defaults 环兜底。
static BOOL LCGuestLogVerbose(void) {
    return [NSUserDefaults.lcSharedDefaults boolForKey:@"LCVerboseLog"];
}
static BOOL LCGuestLogHasRealError(NSString *line) {
    NSString *lower = line.lowercaseString;
    if ([lower containsString:@"fail"] || [lower containsString:@"denied"] ||
        [lower containsString:@"exception"] || [lower containsString:@"crash"])
        return YES;
    NSRange search = NSMakeRange(0, lower.length);
    while (search.length > 0) {
        NSRange r = [lower rangeOfString:@"err=" options:0 range:search];
        if (r.location == NSNotFound) break;
        NSUInteger i = NSMaxRange(r);
        if (i < lower.length) {
            unichar c = [lower characterAtIndex:i];
            if (c == '-' && i + 1 < lower.length &&
                isdigit([lower characterAtIndex:i + 1])) return YES;
            if (isdigit(c) && c != '0') return YES;
        }
        search = NSMakeRange(NSMaxRange(r), lower.length - NSMaxRange(r));
    }
    return NO;
}
static BOOL LCGuestLogIsKey(NSString *line) {
    // mac149 fake 假成功行含 failed 字样曾绕门控整包排空:fake 行不享
    // 真错误豁免(源头已节流,verbose 才逐行)。
    if ([line containsString:@"fake setActive"] ||
        [line containsString:@"mic relay fake"]) return NO;
    if (LCGuestLogHasRealError(line)) return YES;
    return [line containsString:@"hooks installed"] ||
           [line containsString:@"log-summary"] ||
           [line hasPrefix:@"beauty ball"] ||
           [line containsString:@"vcam preview overlay"] ||
           [line hasPrefix:@"dokkan tap"] || [line hasPrefix:@"mac61 probe"] ||
           [line hasPrefix:@"mac57 probe"] || [line hasPrefix:@"mac72 probe"] ||
           [line hasPrefix:@"mac149 probe"] || [line hasPrefix:@"mac149 audio"] ||
           [line hasPrefix:@"mac65 probe"] ||
           [line containsString:@"mic demand stop"];
}
// 原始落盘（无门控）：文件单通道，成功返回 YES；失败由调用方 defaults 兜底。
static BOOL LCGuestProbeAppendRaw(NSString *line) {
    @synchronized ([NSUserDefaults class]) {
        NSString *group = [NSUserDefaults lcAppGroupPath];
        if (!group.length) return NO;
        NSString *path = [group stringByAppendingPathComponent:@"guest-probe.log"];
        NSFileManager *fm = [NSFileManager defaultManager];
        NSDictionary *attr = [fm attributesOfItemAtPath:path error:nil];
        if ([attr fileSize] > 512 * 1024) [fm removeItemAtPath:path error:nil];
        if (![fm fileExistsAtPath:path]) [fm createFileAtPath:path contents:nil attributes:nil];
        NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
        if (!fh) return NO;
        BOOL ok = YES;
        @try {
            [fh seekToEndOfFile];
            NSString *full = [NSString stringWithFormat:@"[guest pid=%d %@] %@\n",
                getpid(), NSUserDefaults.lcGuestAppId ?: @"-", line];
            [fh writeData:[full dataUsingEncoding:NSUTF8StringEncoding]];
        } @catch (__unused NSException *e) { ok = NO; }
        [fh closeFile];
        return ok;
    }
}
static void LCGuestLogEmitNow(NSString *probeLine, NSString *nsLogLine) {
    NSLog(@"%@", nsLogLine);
    if (LCGuestProbeAppendRaw(probeLine)) return;
    // 文件不可用才 defaults 环兜底（单通道，不双写重复）。
    @synchronized ([NSUserDefaults class]) {
        NSUserDefaults *d = LCBeautyDefaults();
        NSMutableArray *log = [[d arrayForKey:@"LCMicProbeGuestLog"] mutableCopy]
            ?: [NSMutableArray array];
        [log addObject:probeLine];
        while (log.count > 200) [log removeObjectAtIndex:0];
        [d setObject:log forKey:@"LCMicProbeGuestLog"];
    }
}
static void LCGuestLogWrite(NSString *probeLine, NSString *nsLogLine) {
    static NSUInteger suppressed = 0;
    static NSTimeInterval lastSummaryAt = 0;
    NSTimeInterval now = [NSDate date].timeIntervalSince1970;
    BOOL pass = LCGuestLogVerbose() || LCGuestLogIsKey(probeLine);
    NSString *summary = nil;
    @synchronized ([NSUserDefaults class]) {
        if (lastSummaryAt == 0) lastSummaryAt = now;
        if (!pass) suppressed++;
        if (suppressed > 0 && now - lastSummaryAt >= 300.0) {
            summary = [NSString stringWithFormat:
                @"log-summary guest suppressed %lu mic/beauty lines in last 300s (LCVerboseLog=1 for detail)",
                (unsigned long)suppressed];
            suppressed = 0;
            lastSummaryAt = now;
        }
    }
    if (summary) LCGuestLogEmitNow(summary, summary);
    if (!pass) return;
    LCGuestLogEmitNow(probeLine, nsLogLine);
}
static void LCBeautyLog(NSString *fmt, ...) {
    va_list ap; va_start(ap, fmt);
    NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:ap];
    va_end(ap);
    LCGuestLogWrite([NSString stringWithFormat:@"beauty %@", msg],
                    [NSString stringWithFormat:@"[LCBeauty] %@", msg]);
}

static void LCVCamPreviewEnqueue(CMSampleBufferRef sb);
@interface LCBeautyProxy : NSObject <AVCaptureVideoDataOutputSampleBufferDelegate>
@property (nonatomic, weak) id<AVCaptureVideoDataOutputSampleBufferDelegate> target;
@property (nonatomic, strong) CIContext *ctx;
@property (nonatomic, strong) VNDetectFaceLandmarksRequest *faceReq;
@property (nonatomic, strong) VNGeneratePersonSegmentationRequest *segReq;
@property (nonatomic) NSTimeInterval lastFaceAt;
@property (nonatomic, strong) NSArray *lastFaces;
@property (nonatomic) BOOL loggedFrame;
@property (nonatomic, strong) AVAssetReader *vcamReader;
@property (nonatomic, strong) AVAssetReaderTrackOutput *vcamOutput;
@property (nonatomic, copy) NSString *vcamPath;
@property (nonatomic) OSType vcamFmt;
@property (nonatomic) NSUInteger vcamLoops;
@property (nonatomic) BOOL vcamLogged;
@property (nonatomic, strong) CIImage *lastMask;
@property (nonatomic) NSTimeInterval lastSegAt;
@property (nonatomic, strong) dispatch_queue_t visionQueue;
@property (nonatomic) BOOL visionInFlight;
@property (nonatomic) NSTimeInterval lastFaceSeenAt;
@property (nonatomic, strong) NSValue *emaFaceRect;
@property (nonatomic, strong) NSArray *featureRects;
@property (nonatomic) double maskCoverage;
@property (nonatomic) NSTimeInterval lastParamLogAt;
@property (nonatomic) CGImagePropertyOrientation orient;
@property (nonatomic) BOOL frontCam;
@end

@implementation LCBeautyProxy
- (instancetype)init {
    if ((self = [super init])) {
        // sRGB 工作色彩空间（mac7 美颜报告：默认 linear/混空间会在 mask
        // 边界出光晕，与溢出同貌）；原图与美颜图同源同空间合成。
        static CGColorSpaceRef srgb = NULL;
        static dispatch_once_t srgbOnce;
        dispatch_once(&srgbOnce, ^{ srgb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB); });
        _ctx = [CIContext contextWithOptions:@{kCIContextWorkingColorSpace: (__bridge id)srgb}];
        _faceReq = [VNDetectFaceLandmarksRequest new];
        _visionQueue = dispatch_queue_create("com.kdt.lc.beauty.vision", DISPATCH_QUEUE_SERIAL);
        _maskCoverage = -1;
        if (@available(iOS 15.0, *)) {
            _segReq = [VNGeneratePersonSegmentationRequest new];
            // 实时档 balanced（accurate 每帧太贵）；10Hz 异步更新 + EMA。
            _segReq.qualityLevel = VNGeneratePersonSegmentationRequestQualityLevelBalanced;
            _segReq.outputPixelFormat = kCVPixelFormatType_OneComponent8;
        }
    }
    return self;
}
- (id)forwardingTargetForSelector:(SEL)s { return self.target; }
- (BOOL)respondsToSelector:(SEL)s {
    return [super respondsToSelector:s] || [self.target respondsToSelector:s];
}

- (CIImage *)warpImage:(CIImage *)img faces:(NSArray<VNFaceObservation *> *)faces
                  slim:(double)slim eye:(double)eye nose:(double)nose chin:(double)chin head:(double)head {
    if (!faces.count || (slim <= 0.01 && eye <= 0.01 && nose <= 0.01 && chin <= 0.01 && head <= 0.01)) return img;
    // mac14：滑杆直通不加幂曲线（对照表 §3）；系数在 mac11/mac13 之间再回落
    // 一档求自然，背景靠收紧 wFace/ox 门控 + 总位移软上限防扭，不靠砍默认。
    double slimEff = slim;
    static CIWarpKernel *kernel = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        // CIWarpKernel 不带 sampler 参数（带了 kernel 创建为 nil、五项液化全静默直通，
        // 2026-12-25 实锤）；瘦脸改 GPUPixel 式下颌轮廓锚点 warp，位移在轮廓处最大。
        NSString *src = @"kernel vec2 warp(vec2 c, float rx, float ry, float slim, vec2 jl, vec2 jr, vec2 el, vec2 er, float eye, vec2 nc, float nose, vec2 chinP, float chin, float head) {"
            " vec2 p0 = destCoord(); vec2 p = p0; vec2 d = p0 - c;"
            " float ex = abs(d.x)/(rx*1.02); float ey = abs(d.y)/(ry*1.00);"
            " float q = ex*ex*ex + ey*ey*ey;"
            " float tf = clamp((1.18-q)/0.30, 0.0, 1.0); float wFace = tf*tf*(3.0-2.0*tf);" // mac14 wFace 收紧（对照表 §3 门控2）：水平归零 1.17rx->1.12rx，下颌锚点处仍≈1
            " float R = rx*0.85; float delta = slim * 0.20 * rx;" // mac14 瘦脸 0.20rx（mac11 0.16/mac13 0.24 之间）：默认0.22 单侧 0.044rx=2.2%脸宽、总宽-4.4%，满档总宽-20%（再受位移上限约束）
            " float dyjl = (p0.y-jl.y)/(ry*0.46); float wYl = clamp(1.0-dyjl*dyjl, 0.0, 1.0); wYl *= wYl;"
            " float oxl = clamp(1.0-max(jl.x-p0.x,0.0)/(rx*0.12), 0.0, 1.0); oxl = oxl*oxl*(3.0-2.0*oxl);" // mac14 ox 外衰减 0.18rx->0.12rx 再收窄背景弯曲带，轮廓内 ox 恒1 不伤本体；wY 0.52ry->0.46ry 收窄下颌带少拖脸颊
            " float tl = clamp(1.0-length(p0-jl)/R, 0.0, 1.0);"
            " p.x -= tl*tl*(3.0-2.0*tl) * wYl * wFace * oxl * delta;"
            " float dyjr = (p0.y-jr.y)/(ry*0.46); float wYr = clamp(1.0-dyjr*dyjr, 0.0, 1.0); wYr *= wYr;"
            " float oxr = clamp(1.0-max(p0.x-jr.x,0.0)/(rx*0.12), 0.0, 1.0); oxr = oxr*oxr*(3.0-2.0*oxr);"
            " float tr = clamp(1.0-length(p0-jr)/R, 0.0, 1.0);"
            " p.x += tr*tr*(3.0-2.0*tr) * wYr * wFace * oxr * delta;"
            " float nx = d.x/(rx*0.98); float ny = d.y/(ry*0.95);" // mac14 小头 fall 支持域收到轮廓内，脸缘/背景更早归零
            " float fall = clamp(1.0-(nx*nx+ny*ny), 0.0, 1.0); fall = fall*fall*(3.0-2.0*fall);"
            " p.y += d.y * head * 0.10 * fall * wFace; p.x += d.x * head * 0.05 * fall * wFace;" // mac14 小头 y0.10/x0.05（mac11 y0.08/x0.04、mac13 y0.12/x0.06 之间）；fall 脸缘≈0 动不了轮廓，是五官内收不扭背景（对照表 §1）
            " vec2 dl = p0 - el; float fl = clamp(1.0 - dot(dl,dl)/(rx*rx*0.08), 0.0, 1.0); fl = fl*fl*(3.0-2.0*fl); p -= dl * eye * 0.10 * fl * wFace;" // mac14 大眼 0.10（mac11 0.08/mac13 0.12 之间）+支持半径 0.316rx->0.283rx 少拖眉颧，默认0.25 放大+2.6%
            " vec2 dr = p0 - er; float fr = clamp(1.0 - dot(dr,dr)/(rx*rx*0.08), 0.0, 1.0); fr = fr*fr*(3.0-2.0*fr); p -= dr * eye * 0.10 * fr * wFace;"
            " vec2 dn = p0 - nc; float fn = clamp(1.0 - dot(dn,dn)/(rx*rx*0.05), 0.0, 1.0); fn = fn*fn*(3.0-2.0*fn); p.x += dn.x * nose * 0.17 * fn * wFace;" // mac14 瘦鼻 0.17（mac11 0.15/mac13 0.20 之间），默认0.15 窄-2.5%
            " vec2 dc = p0 - chinP; float fc = clamp(1.0 - dot(dc,dc)/(rx*rx*0.12), 0.0, 1.0); fc = fc*fc*(3.0-2.0*fc); p.y += chin * ry * 0.10 * fc * wFace;" // mac14 下巴 0.10ry（mac11 0.08ry/mac13 0.11ry 之间），默认0.10 +0.5%脸高
            // mac14 总位移软上限：五项叠加/单项拉满时位移渐近 0.14rx 不硬截断，
            // 默认档位移≈0.044rx 处缩放≈0.998 不受影响，防叠加扭脸/撕背景。
            " vec2 disp = p - p0; float cap = rx*0.14;"
            " float rr = dot(disp,disp)/(cap*cap);"
            " p = p0 + disp * pow(1.0+rr*rr, -0.25);"
            " return p; }";
        kernel = [CIWarpKernel kernelWithString:src];
        LCBeautyLog(@"warp kernel=%@", kernel ? @"ok" : @"NIL");
    });
    if (!kernel) return img;
    CGRect ext = img.extent;
    for (VNFaceObservation *face in faces) {
        CGRect bb = VNImageRectForNormalizedRect(face.boundingBox, ext.size.width, ext.size.height);
        bb.origin.x += ext.origin.x; bb.origin.y += ext.origin.y;
        CGPoint c = CGPointMake(CGRectGetMidX(bb), CGRectGetMidY(bb));
        CGPoint el = c, er = c, nc = c, chinP = CGPointMake(c.x, CGRectGetMinY(bb));
        // normalizedPoints 相对人脸 boundingBox，不是全图（旧码按全图乘，
        // 眼/鼻/下巴点位全挤到画面一角，warp 等于没打在脸上）。
        // 本函数在已摆正的竖屏 CI 坐标里跑：bb 与点位同为左下原点。
        VNFaceLandmarks2D *lm = face.landmarks;
        CGPoint (^lmPt)(VNFaceLandmarkRegion2D *) = ^CGPoint(VNFaceLandmarkRegion2D *r) {
            double ax = 0, ay = 0; NSUInteger n = r.pointCount;
            for (NSUInteger i = 0; i < n; i++) { ax += [r normalizedPoints][i].x; ay += [r normalizedPoints][i].y; }
            return CGPointMake(bb.origin.x + (ax / n) * bb.size.width,
                               bb.origin.y + (ay / n) * bb.size.height);
        };
        if (lm.leftEye.pointCount) el = lmPt(lm.leftEye);
        if (lm.rightEye.pointCount) er = lmPt(lm.rightEye);
        if (lm.nose.pointCount) nc = lmPt(lm.nose);
        if (lm.faceContour.pointCount) { // 下巴=轮廓最低点
            chinP = lmPt(lm.faceContour); double minY = 1e9;
            for (NSUInteger i = 0; i < lm.faceContour.pointCount; i++) {
                CGPoint q = [lm.faceContour normalizedPoints][i];
                double y = bb.origin.y + q.y * bb.size.height;
                if (y < minY) { minY = y; chinP = CGPointMake(bb.origin.x + q.x * bb.size.width, y); }
            }
        }
        // 下颌锚点：faceContour 下 2/3 区域 minX/maxX 点，兜底 bb 左右缘中下部
        CGPoint jl = CGPointMake(CGRectGetMinX(bb), c.y - bb.size.height * 0.22);
        CGPoint jr = CGPointMake(CGRectGetMaxX(bb), c.y - bb.size.height * 0.22);
        if (lm.faceContour.pointCount) {
            double minX = 1e9, maxX = -1e9;
            for (NSUInteger i = 0; i < lm.faceContour.pointCount; i++) {
                CGPoint q = [lm.faceContour normalizedPoints][i];
                if (q.y < 0.12 || q.y > 0.45) continue; // 真下颌区（左下原点）
                double x = bb.origin.x + q.x * bb.size.width;
                double y = bb.origin.y + q.y * bb.size.height;
                if (x < minX) { minX = x; jl = CGPointMake(x, y); }
                if (x > maxX) { maxX = x; jr = CGPointMake(x, y); }
            }
        }
        { // 关键点时序平滑防抽搐：10Hz 检测阶梯跳变，逐帧 EMA 追随
            static CGPoint sC,sJL,sJR,sEL,sER,sNC,sChin; static CGSize sBB; static NSTimeInterval sAt=0;
            NSTimeInterval now=[NSDate date].timeIntervalSince1970;
            double jump = hypot(c.x-sC.x,c.y-sC.y);
            if (sAt==0 || now-sAt>0.5 || jump>bb.size.width*0.6) {
                sC=c;sJL=jl;sJR=jr;sEL=el;sER=er;sNC=nc;sChin=chinP;sBB=bb.size;
            } else {
                // mac14 自适应 EMA：小位移（检测微抖）alpha 0.12 + 0.2%脸宽死区
                // 冻住锚点防画面呼吸；大位移（真转头/移动）alpha 升到 0.45 跟手
                // 不拖影。旧固定 0.30 两头都不讨好。
                #define LC_EMA(p,sp) do { double _dx=(p).x-(sp).x, _dy=(p).y-(sp).y; \
                    double _dist=hypot(_dx,_dy); \
                    if (_dist > bb.size.width*0.002) { \
                        double _a=0.12+0.33*MIN(1.0,_dist/(bb.size.width*0.08)); \
                        (sp)=CGPointMake((sp).x+_dx*_a, (sp).y+_dy*_a); } } while(0)
                LC_EMA(c,sC);LC_EMA(jl,sJL);LC_EMA(jr,sJR);LC_EMA(el,sEL);LC_EMA(er,sER);LC_EMA(nc,sNC);LC_EMA(chinP,sChin);
                #undef LC_EMA
                sBB=CGSizeMake(sBB.width+(bb.size.width-sBB.width)*0.20, sBB.height+(bb.size.height-sBB.height)*0.20);
                c=sC;jl=sJL;jr=sJR;el=sEL;er=sER;nc=sNC;chinP=sChin;bb.size=sBB;
            }
            sAt=now;
        }
        CGFloat roiPad = MAX(64.0, bb.size.width * 0.45);
        img = [kernel applyWithExtent:ext roiCallback:^CGRect(int i, CGRect r) { return CGRectInset(r, -roiPad, -roiPad); }
            inputImage:img arguments:@[[CIVector vectorWithCGPoint:c],
                @(bb.size.width / 2), @(bb.size.height / 2), @(slimEff),
                [CIVector vectorWithCGPoint:jl], [CIVector vectorWithCGPoint:jr],
                [CIVector vectorWithCGPoint:el], [CIVector vectorWithCGPoint:er], @(eye),
                [CIVector vectorWithCGPoint:nc], @(nose),
                [CIVector vectorWithCGPoint:chinP], @(chin), @(head)]];
        if (!img) return nil;
    }
    return img;
}

// ===== LCVCam 虚拟视频 E1+E2（2026-12-24）=====
// 单应用帧回调换帧：AVAssetReader 读 AppGroup 共享容器 vcam-video.<ext>，
// 按原帧像素格式解码、只取像素、用原帧 PTS/duration 重打包（process 尾部统一），
// 播完重建 reader 循环；fill/fit/stretch 三档缩放对齐原帧尺寸。
// 美颜开时作用在文件帧上（虚拟帧先换、美颜后加工）。多任务泵模式未做（E4）。
- (NSString *)vcamFilePath {
    NSString *name = [LCBeautyDefaults() stringForKey:@"LCVCamFileName"];
    NSString *group = [NSUserDefaults lcAppGroupPath];
    if (!group.length) return nil;
    // 首选 key 对齐的 vcam-video.<ext>；key 为空/旧值无扩展名时扫共享容器
    // 任意 vcam-video.* 兜底，避免相册导入写了文件客体却找不到。
    if (name.length) {
        NSString *ext = name.pathExtension.length ? name.pathExtension : @"mp4";
        NSString *p = [group stringByAppendingPathComponent:
            [NSString stringWithFormat:@"vcam-video.%@", ext]];
        if ([NSFileManager.defaultManager fileExistsAtPath:p]) return p;
    }
    for (NSString *f in [NSFileManager.defaultManager contentsOfDirectoryAtPath:group error:nil] ?: @[]) {
        if ([f hasPrefix:@"vcam-video."])
            return [group stringByAppendingPathComponent:f];
    }
    return nil;
}
// 共享 reader 状态：Blued 反复重建 output/delegate、proxy 跟着新建，
// 实例级 reader 每 2 秒从头重建（2026-12-24 日志实锤）帧永远在开头/白。
// 改类级共享，只在播完 EOF 或换文件/格式时重建。
static AVAssetReader *LCVCamSharedReader = nil;
static AVAssetReaderTrackOutput *LCVCamSharedOutput = nil;
static NSString *LCVCamSharedPath = nil;
static OSType LCVCamSharedFmt = 0;
static CIImage *LCVCamLastGood = nil;
static NSLock *LCVCamLock = nil;
- (BOOL)vcamRebuildReaderForFormat:(OSType)fmt {
    NSString *path = LCVCamSharedPath ?: [self vcamFilePath];
    if (!path || ![NSFileManager.defaultManager fileExistsAtPath:path]) {
        if (!self.vcamLogged) { self.vcamLogged = YES;
            LCBeautyLog(@"vcam no file path=%@", path ?: @"-"); }
        return NO;
    }
    LCVCamSharedPath = path; self.vcamPath = path;
    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:[NSURL fileURLWithPath:path] options:nil];
    AVAssetTrack *track = [asset tracksWithMediaType:AVMediaTypeVideo].firstObject;
    if (!track) { LCBeautyLog(@"vcam no video track %@", path.lastPathComponent); return NO; }
    NSError *err = nil;
    AVAssetReader *reader = [[AVAssetReader alloc] initWithAsset:asset error:&err];
    if (!reader) { LCBeautyLog(@"vcam reader err %@", err.localizedDescription); return NO; }
    (void)fmt; // 恒 BGRA 解码：双输出 420f/420v 交替曾让共享 reader 每帧重建狂刷 loop
    OSType outFmt = kCVPixelFormatType_32BGRA;
    AVAssetReaderTrackOutput *output = [[AVAssetReaderTrackOutput alloc]
        initWithTrack:track outputSettings:@{(id)kCVPixelBufferPixelFormatTypeKey: @(outFmt)}];
    output.alwaysCopiesSampleData = NO;
    if (![reader canAddOutput:output]) return NO;
    [reader addOutput:output];
    if (![reader startReading]) {
        LCBeautyLog(@"vcam startReading fail %@", reader.error.localizedDescription);
        return NO;
    }
    LCVCamSharedReader = reader; LCVCamSharedOutput = output; LCVCamSharedFmt = fmt;
    self.vcamReader = reader; self.vcamOutput = output; self.vcamFmt = fmt;
    {
        LCBeautyLog(@"vcam reader %@ fmt=%c%c%c%c track=%.0fx%.0f",
            path.lastPathComponent, (char)(outFmt >> 24), (char)(outFmt >> 16),
            (char)(outFmt >> 8), (char)outFmt,
            track.naturalSize.width, track.naturalSize.height); }
    return YES;
}
- (CIImage *)vcamNextImageWidth:(size_t)w height:(size_t)h format:(OSType)fmt {
    if (!LCVCamLock) LCVCamLock = [NSLock new];
    [LCVCamLock lock];
    CIImage *result = [self vcamNextImageLockedWidth:w height:h format:fmt];
    [LCVCamLock unlock];
    return result;
}
- (CIImage *)vcamNextImageLockedWidth:(size_t)w height:(size_t)h format:(OSType)fmt {
    NSString *path = [self vcamFilePath];
    if (!path) return LCVCamLastGood;
    if (!LCVCamSharedReader || ![LCVCamSharedPath isEqualToString:path]) {
        LCVCamSharedReader = nil; LCVCamSharedOutput = nil; LCVCamSharedPath = path;
        if (![self vcamRebuildReaderForFormat:fmt]) return LCVCamLastGood;
    }
    self.vcamOutput = LCVCamSharedOutput;
    CMSampleBufferRef fsb = [LCVCamSharedOutput copyNextSampleBuffer];
    if (!fsb) { // 播完才重建 reader 循环；重建/取帧失败用上一好帧，不白
        self.vcamLoops++;
        LCBeautyLog(@"vcam loop %lu", (unsigned long)self.vcamLoops);
        if (![self vcamRebuildReaderForFormat:fmt]) return LCVCamLastGood;
        self.vcamOutput = LCVCamSharedOutput;
        fsb = [LCVCamSharedOutput copyNextSampleBuffer];
        if (!fsb) return LCVCamLastGood;
    }
    CVPixelBufferRef fpb = CMSampleBufferGetImageBuffer(fsb);
    CIImage *img = fpb ? [CIImage imageWithCVPixelBuffer:fpb] : nil;
    if (!img) { CFRelease(fsb); return nil; }
    // 文件方向摆正（preferredTransform），再按三档对齐原帧尺寸
    AVAssetTrack *track = self.vcamOutput.track;
    CGAffineTransform pt = track.preferredTransform;
    if (!CGAffineTransformIsIdentity(pt)) {
        img = [img imageByApplyingTransform:pt];
        img = [img imageByApplyingTransform:
            CGAffineTransformMakeTranslation(-img.extent.origin.x, -img.extent.origin.y)];
    }
    CGRect src = img.extent;
    if (src.size.width < 1 || src.size.height < 1) { CFRelease(fsb); return nil; }
    NSInteger mode = [LCBeautyDefaults() integerForKey:@"LCVCamMode"]; // 0 fill 1 fit 2 stretch
    CGFloat sx = (CGFloat)w / src.size.width, sy = (CGFloat)h / src.size.height;
    CIImage *out = nil;
    if (mode == 2) {
        out = [img imageByApplyingTransform:CGAffineTransformMakeScale(sx, sy)];
    } else {
        CGFloat scale = (mode == 1) ? MIN(sx, sy) : MAX(sx, sy);
        CIImage *scaled = [img imageByApplyingTransform:CGAffineTransformMakeScale(scale, scale)];
        CGFloat dx = ((CGFloat)w - scaled.extent.size.width) / 2 - scaled.extent.origin.x;
        CGFloat dy = ((CGFloat)h - scaled.extent.size.height) / 2 - scaled.extent.origin.y;
        scaled = [scaled imageByApplyingTransform:CGAffineTransformMakeTranslation(dx, dy)];
        if (mode == 1) { // fit 黑边
            CIImage *black = [[CIImage imageWithColor:[CIColor blackColor]]
                imageByCroppingToRect:CGRectMake(0, 0, w, h)];
            out = [scaled imageByCompositingOverImage:black];
        } else {
            out = scaled;
        }
    }
    out = [out imageByCroppingToRect:CGRectMake(0, 0, w, h)];
    CFRelease(fsb);
    if (out && !CGRectIsEmpty(out.extent)) LCVCamLastGood = out;
    return out ?: LCVCamLastGood;
}


// ===== 三重皮肤 mask（mac7，按 beauty-github-deep-2026-12-25 报告）=====
// skinMask = 人物分割 x 脸径向衰减 x 肤色软概率 x (1-五官挖除)，
// mask 曲线收缩防溢边，分割/脸框 EMA 防闪；磨皮美白只 mask 内合成，
// mask 外逐比特原图。Vision 10Hz 异步，渲染帧用上一张，不堵帧。
- (CIImage *)lcMultiplyMask:(CIImage *)a with:(CIImage *)b extent:(CGRect)ext {
    static CIColorKernel *kernel = nil; static dispatch_once_t once;
    dispatch_once(&once, ^{
        kernel = [CIColorKernel kernelWithString:
            @"kernel vec4 mulMask(sampler a, sampler b) {"
            @" float v = sample(a, samplerCoord(a)).r * sample(b, samplerCoord(b)).r;"
            @" return vec4(v, v, v, 1.0); }"];
    });
    if (!kernel) return a;
    return [kernel applyWithExtent:ext
        roiCallback:^CGRect(int i, CGRect r) { return r; } arguments:@[a, b]];
}
- (CIImage *)lcSkinProbMask:(CIImage *)img extent:(CGRect)ext {
    static CIColorKernel *kernel = nil; static dispatch_once_t once;
    dispatch_once(&once, ^{
        // YCbCr 软概率：Cb[85,135] Cr[135,180] smoothstep 软边，不硬阈值。
        kernel = [CIColorKernel kernelWithString:
            @"kernel vec4 skinProb(sampler s) {"
            @" vec4 c = sample(s, samplerCoord(s));"
            @" float cb = 128.0 - 37.797*c.r - 74.203*c.g + 112.0*c.b;"
            @" float cr = 128.0 + 112.0*c.r - 93.786*c.g - 18.214*c.b;"
            // mac14 放宽软边+软增益 p*(1.6-0.6p)：旧范围下正常肤色 p 常只有
            // 0.4-0.6，与径向/分割连乘后 mask 被压到近 0，磨皮美白等于没开。
            // 唇色 cr>176 仍被压住，背景靠人物分割+径向双门挡。
            @" float p = smoothstep(68.0, 90.0, cb) * (1.0 - smoothstep(130.0, 152.0, cb))"
            @"         * smoothstep(118.0, 140.0, cr) * (1.0 - smoothstep(176.0, 198.0, cr));"
            @" p = p * (1.6 - 0.6 * p);"
            @" return vec4(p, p, p, 1.0); }"];
    });
    if (!kernel) return [[CIImage imageWithColor:[CIColor whiteColor]]
                             imageByCroppingToRect:ext];
    return [kernel applyWithExtent:ext
        roiCallback:^CGRect(int i, CGRect r) { return r; } arguments:@[img]];
}
- (double)lcMaskCoverage:(CIImage *)mask extent:(CGRect)ext {
    CIFilter *avg = [CIFilter filterWithName:@"CIAreaAverage"];
    if (!avg) return -1;
    [avg setValue:mask forKey:kCIInputImageKey];
    [avg setValue:[CIVector vectorWithCGRect:ext] forKey:@"inputExtent"];
    CIImage *out = avg.outputImage;
    if (!out) return -1;
    float px[4] = {0, 0, 0, 0};
    [self.ctx render:out toBitmap:px rowBytes:16 bounds:CGRectMake(0, 0, 1, 1)
              format:kCIFormatRGBAf colorSpace:nil];
    return px[0];
}
- (void)lcUpdateVisionAsync:(CVPixelBufferRef)pb
                     orient:(CGImagePropertyOrientation)orient extent:(CGRect)ext {
    @synchronized (self) { if (self.visionInFlight) return; self.visionInFlight = YES; }
    CFRetain(pb);
    dispatch_async(self.visionQueue, ^{
        VNImageRequestHandler *req = [[VNImageRequestHandler alloc]
            initWithCVPixelBuffer:pb orientation:orient options:@{}];
        NSMutableArray *reqs = [NSMutableArray arrayWithObject:self.faceReq];
        if (self.segReq) [reqs addObject:self.segReq];
        NSError *err = nil;
        BOOL ok = [req performRequests:reqs error:&err];
        NSArray *faces = ok ? self.faceReq.results : nil;
        NSTimeInterval now = CACurrentMediaTime();
        CIImage *segMask = nil;
        if (ok && self.segReq.results.count) {
            CVPixelBufferRef maskPb = self.segReq.results.firstObject.pixelBuffer;
            if (maskPb) {
                segMask = [[[CIImage imageWithCVPixelBuffer:maskPb]
                    imageByApplyingOrientation:(int)orient]
                    imageByApplyingTransform:CGAffineTransformMakeScale(
                        ext.size.width / MAX(1.0, (double)CVPixelBufferGetWidth(maskPb)),
                        ext.size.height / MAX(1.0, (double)CVPixelBufferGetHeight(maskPb)))];
                segMask = [segMask imageByApplyingTransform:
                    CGAffineTransformMakeTranslation(ext.origin.x - segMask.extent.origin.x,
                                                     ext.origin.y - segMask.extent.origin.y)];
                segMask = [segMask imageByCroppingToRect:ext];
            }
        }
        @synchronized (self) {
            self.visionInFlight = NO;
            self.lastSegAt = now;
            if (segMask) {
                // 分割 mask EMA：m = 0.35*new + 0.65*old，防闪。
                static CIColorKernel *emaKernel = nil; static dispatch_once_t emaOnce;
                dispatch_once(&emaOnce, ^{
                    emaKernel = [CIColorKernel kernelWithString:
                        @"kernel vec4 emaMask(sampler a, sampler b) {"
                        @" float v = 0.35*sample(a, samplerCoord(a)).r"
                        @"         + 0.65*sample(b, samplerCoord(b)).r;"
                        @" return vec4(v, v, v, 1.0); }"];
                });
                if (emaKernel && self.lastMask &&
                    CGRectEqualToRect(self.lastMask.extent, ext)) {
                    self.lastMask = [emaKernel applyWithExtent:ext
                        roiCallback:^CGRect(int i, CGRect r) { return r; }
                        arguments:@[segMask, self.lastMask]];
                } else self.lastMask = segMask;
            }
            if (faces.count) {
                self.lastFaces = faces;
                self.lastFaceSeenAt = now;
                VNFaceObservation *face = faces.firstObject;
                CGRect bb = face.boundingBox;
                if (self.emaFaceRect) { // 脸框 EMA alpha=0.35
                    CGRect old = self.emaFaceRect.CGRectValue;
                    bb = CGRectMake(old.origin.x + 0.35 * (bb.origin.x - old.origin.x),
                                    old.origin.y + 0.35 * (bb.origin.y - old.origin.y),
                                    old.size.width + 0.35 * (bb.size.width - old.size.width),
                                    old.size.height + 0.35 * (bb.size.height - old.size.height));
                }
                self.emaFaceRect = [NSValue valueWithCGRect:bb];
                // 五官挖除矩形（归一化全图坐标，已外扩）：眼30% 眉20% 唇15% 鼻15%
                NSMutableArray *rects = [NSMutableArray array];
                VNFaceLandmarks2D *lm = face.landmarks;
                NSArray *regions = @[
                    lm.leftEye ?: [NSNull null], lm.rightEye ?: [NSNull null],
                    lm.leftEyebrow ?: [NSNull null], lm.rightEyebrow ?: [NSNull null],
                    lm.outerLips ?: [NSNull null], lm.nose ?: [NSNull null]];
                double pads[] = {0.30, 0.30, 0.20, 0.20, 0.15, 0.15};
                CGRect fbb = face.boundingBox;
                for (NSUInteger i = 0; i < regions.count; i++) {
                    id r = regions[i];
                    if (r == [NSNull null] || ![r pointCount]) continue;
                    double minX = 1e9, minY = 1e9, maxX = -1e9, maxY = -1e9;
                    for (NSUInteger j = 0; j < [r pointCount]; j++) {
                        CGPoint q = [r normalizedPoints][j];
                        minX = MIN(minX, q.x); maxX = MAX(maxX, q.x);
                        minY = MIN(minY, q.y); maxY = MAX(maxY, q.y);
                    }
                    CGRect nr = CGRectMake(fbb.origin.x + minX * fbb.size.width,
                                           fbb.origin.y + minY * fbb.size.height,
                                           (maxX - minX) * fbb.size.width,
                                           (maxY - minY) * fbb.size.height);
                    nr = CGRectInset(nr, -nr.size.width * pads[i] / 2 - 0.004,
                                         -nr.size.height * pads[i] / 2 - 0.004);
                    [rects addObject:[NSValue valueWithCGRect:nr]];
                }
                self.featureRects = rects;
            } else if (now - self.lastFaceSeenAt > 0.3) {
                // 丢脸保留最后一张 <=300ms 再清，防闪烁跳变。
                self.lastFaces = nil; self.emaFaceRect = nil; self.featureRects = nil;
            }
        }
        CFRelease(pb);
    });
}

- (CMSampleBufferRef)process:(CMSampleBufferRef)sb connection:(AVCaptureConnection *)conn {
    CVPixelBufferRef pb = CMSampleBufferGetImageBuffer(sb);
    if (!pb) return sb;
    OSType fmt = CVPixelBufferGetPixelFormatType(pb);
    size_t w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb);
    if (!self.loggedFrame) {
        self.loggedFrame = YES;
        LCBeautyLog(@"frame fmt=%c%c%c%c %zux%zu beauty=%d mirror=%d",
            (char)(fmt >> 24), (char)(fmt >> 16), (char)(fmt >> 8), (char)fmt, w, h,
            LCBeautyOn(), [LCBeautyDefaults() boolForKey:@"LCBeautyMirror"]);
    }
    BOOL beauty = LCBeautyOn(), vcam = LCVCamOn();
    if (!beauty && !vcam) return sb;
    @try {
        CIImage *img = nil;
        if (vcam) img = [self vcamNextImageWidth:w height:h format:fmt];
        else img = [CIImage imageWithCVPixelBuffer:pb]; // 美颜单独开也要加工原帧（旧码 img=nil 直通，美颜永不生效）
        if (!img) return sb; // 虚拟帧取不到直通原帧，绝不加工出白帧
        // 方向摆正（2026-12-24 真机上下倒置根因）：摄像头缓冲是传感器横向
        // 1920x1080，竖屏显示时下游旋转 90 度。旧码在横向缓冲里做 x 轴翻转
        // 当镜像，旋转后变成竖屏上下翻转；Vision 不带 orientation 也检不到
        // 侧着的脸，warp/背景虚化全程空转。改：先按 EXIF 方向摆正到竖屏
        // （前置 leftMirrored/后置 right），美颜/warp/镜像全在竖屏坐标做，
        // 渲染前逆变换回横向缓冲，下游旋转后即正像+左右镜像。
        BOOL front = YES;
        @try { front = conn.inputPorts.firstObject.sourceDevicePosition == AVCaptureDevicePositionFront; } @catch (__unused NSException *e) {}
        self.frontCam = front;
        CGImagePropertyOrientation orient = kCGImagePropertyOrientationUp;
        CGImagePropertyOrientation invOrient = kCGImagePropertyOrientationUp;
        BOOL oriented = NO;
        if (!vcam && w > h) { // 横向缓冲 + 竖屏应用（通话/录制常态）
            orient = front ? kCGImagePropertyOrientationLeftMirrored : kCGImagePropertyOrientationRight;
            invOrient = front ? kCGImagePropertyOrientationLeftMirrored : kCGImagePropertyOrientationLeft;
            img = [img imageByApplyingOrientation:(int)orient];
            oriented = YES;
        } else if (!vcam && front) {
            orient = kCGImagePropertyOrientationUpMirrored;
            invOrient = kCGImagePropertyOrientationUpMirrored;
            img = [img imageByApplyingOrientation:(int)orient];
            oriented = YES;
        }
        self.orient = orient;
        double smooth = beauty ? LCBeautyParam(@"LCBeautySmooth") : 0;
        double white = beauty ? LCBeautyParam(@"LCBeautyWhiten") : 0;
        double rosy = beauty ? LCBeautyParam(@"LCBeautyRosy") : 0;
        double sharp = beauty ? LCBeautyParam(@"LCBeautySharpen") : 0;
        double filterAmt = beauty ? LCBeautyParam(@"LCBeautyFilter") : 0;
        NSError *verr = nil; (void)verr;
        double slim = beauty ? LCBeautyParam(@"LCBeautySlim") : 0;
        double eye = beauty ? LCBeautyParam(@"LCBeautyEye") : 0;
        double nose = beauty ? LCBeautyParam(@"LCBeautyNose") : 0;
        double chin = beauty ? LCBeautyParam(@"LCBeautyChin") : 0;
        double head = beauty ? LCBeautyParam(@"LCBeautyHead") : 0;
        double bgBlur = beauty ? LCBeautyParam(@"LCBeautyBgBlur") : 0;
        (void)filterAmt; // 自然滤镜不再全图叠色，保留滑杆兼容
        // 三重 mask 美颜链（mac7 报告版）：Vision 10Hz 异步更新脸/分割，
        // warp 小量程在 mask 前，磨皮频率分离+美白只 mask 内合成，
        // mask 外逐比特原图（锐化也只进候选图，不再全图锐化溢背景）。
        // 无脸/丢脸超 300ms 整段直通，不拿旧 mask 硬套。vcam 帧不打美颜段。
        CIImage *segSnapshot = nil;
        if (beauty && !vcam) {
            NSTimeInterval nowF = CACurrentMediaTime();
            if (nowF - self.lastFaceAt > 0.1) {
                self.lastFaceAt = nowF;
                [self lcUpdateVisionAsync:pb orient:orient extent:img.extent];
            }
            NSArray *faces = nil; NSValue *emaRectV = nil; NSArray *featRects = nil;
            @synchronized (self) {
                faces = self.lastFaces; segSnapshot = self.lastMask;
                emaRectV = self.emaFaceRect; featRects = self.featureRects;
            }
            if (faces.count && (slim > 0.01 || eye > 0.01 || nose > 0.01 ||
                                chin > 0.01 || head > 0.01)) {
                CIImage *warped = [self warpImage:img faces:faces
                    slim:slim eye:eye nose:nose chin:chin head:head];
                if (warped) img = warped;
            }
            if (faces.count && (smooth > 0.01 || white > 0.01 ||
                                rosy > 0.01 || sharp > 0.01)) {
                CGRect ext0 = img.extent;
                CGRect bb = emaRectV ? emaRectV.CGRectValue
                                     : ((VNFaceObservation *)faces.firstObject).boundingBox;
                CGRect faceRect = CGRectMake(ext0.origin.x + bb.origin.x * ext0.size.width,
                                             ext0.origin.y + bb.origin.y * ext0.size.height,
                                             bb.size.width * ext0.size.width,
                                             bb.size.height * ext0.size.height);
                double faceSize = (faceRect.size.width + faceRect.size.height) / 2;
                CGPoint center = CGPointMake(CGRectGetMidX(faceRect), CGRectGetMidY(faceRect));
                // 1) 人物分割（挡背景/墙）；未就绪时只靠径向+肤色，径向收紧防溢
                CIImage *person = segSnapshot;
                if (person && !CGRectEqualToRect(person.extent, ext0)) {
                    person = [[person imageByApplyingTransform:CGAffineTransformMakeScale(
                        ext0.size.width / MAX(1.0, person.extent.size.width),
                        ext0.size.height / MAX(1.0, person.extent.size.height))]
                        imageByCroppingToRect:ext0];
                }
                // 2) 脸径向衰减（mac14 放宽, 旧 0.32/0.50 把脸颊下颌压到 0.3 以下，
                // 连乘后整脸 mask 近 0 是磨皮美白不明显的主因；有分割挡背景才
                // 放到 0.44/0.64 覆盖全脸皮肤，无分割保持 0.34/0.52 防溢背景）
                CIImage *mask = [[[CIFilter filterWithName:@"CIRadialGradient" keysAndValues:
                    @"inputCenter", [CIVector vectorWithCGPoint:center],
                    @"inputRadius0", @(faceSize * (person ? 0.44 : 0.34)),
                    @"inputRadius1", @(faceSize * (person ? 0.64 : 0.52)),
                    @"inputColor0", [CIColor whiteColor],
                    @"inputColor1", [CIColor blackColor], nil] outputImage]
                    imageByCroppingToRect:ext0];
                if (person) mask = [self lcMultiplyMask:mask with:person extent:ext0];
                // 3) 肤色软概率（挡衣服/唇色/背景肤色物）
                mask = [self lcMultiplyMask:mask
                                       with:[self lcSkinProbMask:img extent:ext0]
                                     extent:ext0];
                // 4) 五官挖除：白底黑矩形（眼眉唇鼻已外扩），羽化后相乘
                if (featRects.count) {
                    CIImage *excl = [[CIImage imageWithColor:[CIColor whiteColor]]
                        imageByCroppingToRect:ext0];
                    CIImage *black = [CIImage imageWithColor:[CIColor blackColor]];
                    for (NSValue *v in featRects) {
                        CGRect nr = v.CGRectValue;
                        CGRect r = CGRectMake(ext0.origin.x + nr.origin.x * ext0.size.width,
                                              ext0.origin.y + nr.origin.y * ext0.size.height,
                                              nr.size.width * ext0.size.width,
                                              nr.size.height * ext0.size.height);
                        excl = [[black imageByCroppingToRect:r]
                            imageByCompositingOverImage:excl];
                    }
                    excl = [[excl imageByApplyingFilter:@"CIGaussianBlur"
                        withInputParameters:@{kCIInputRadiusKey:
                            @(MAX(2.0, MIN(6.0, faceRect.size.width * 0.01)))}]
                        imageByCroppingToRect:ext0];
                    mask = [self lcMultiplyMask:mask with:excl extent:ext0];
                }
                // mask 模糊 sigma=clamp(faceW*0.022,3,9) + 曲线收缩防溢边
                // （mac14 收缩放缓 0.45/0.75->0.28/0.60：旧曲线把连乘后的
                // 中间值整段清零；边缘仍由 person/肤色概率的软边收口）
                mask = [[mask imageByApplyingFilter:@"CIGaussianBlur"
                    withInputParameters:@{kCIInputRadiusKey:
                        @(MAX(3.0, MIN(9.0, faceRect.size.width * 0.022)))}]
                    imageByCroppingToRect:ext0];
                mask = [[mask imageByApplyingFilter:@"CIToneCurve" withInputParameters:@{
                    @"inputPoint0":[CIVector vectorWithX:0 Y:0],
                    @"inputPoint1":[CIVector vectorWithX:0.28 Y:0],
                    @"inputPoint2":[CIVector vectorWithX:0.60 Y:1],
                    @"inputPoint3":[CIVector vectorWithX:1 Y:1]}]
                    imageByCroppingToRect:ext0];
                self.maskCoverage = [self lcMaskCoverage:mask extent:ext0];
                // 候选图：频率分离磨皮 + 美白曲线/去黄 + 候选内锐化
                CIImage *cand = img;
                if (smooth > 0.01) {
                    // mac14 半径按脸宽（旧按画幅宽，脸占画面小时半径过小磨不动）；
                    // amount 默认 smooth0.55->0.67 对齐 YUCI 0.65-0.75 自然档锚点
                    double radius = MAX(5.0, MIN(14.0, faceRect.size.width * 0.03));
                    double amount = 0.38 + 0.52 * smooth;
                    CIImage *blur = [[[cand imageByClampingToExtent]
                        imageByApplyingFilter:@"CIGaussianBlur"
                        withInputParameters:@{kCIInputRadiusKey: @(radius)}]
                        imageByCroppingToRect:ext0];
                    // GPUPixel 方差门控：平坦皮肤多磨，边缘/五官/纹理少磨。
                    static CIColorKernel *smoothKernel = nil; static dispatch_once_t skOnce;
                    dispatch_once(&skOnce, ^{
                        smoothKernel = [CIColorKernel kernelWithString:
                            @"kernel vec4 skinSmooth(sampler img, sampler blur, float amount) {"
                            @" vec4 c = sample(img, samplerCoord(img));"
                            @" vec4 b = sample(blur, samplerCoord(blur));"
                            @" vec3 d = c.rgb - b.rgb;"
                            @" float var = dot(d, d) / 3.0;"
                            @" float k = amount * (1.0 - var / (var + 0.0025));" // mac14 theta 0.001->0.0025：中等纹理/痘印也磨，强边缘(var>>theta)仍受保护；mix(c,blur,k)=频率分离(低频+高频*(1-k))，k 上限 0.85 保 15% 细节防塑料感
                            @" return vec4(mix(c.rgb, b.rgb, clamp(k, 0.0, 0.85)), c.a); }"];
                    });
                    if (smoothKernel) cand = [[smoothKernel applyWithExtent:ext0
                        roiCallback:^CGRect(int i, CGRect r) { return r; }
                        arguments:@[cand, blur, @(amount)]] imageByCroppingToRect:ext0];
                    // YUCI 曲线按 amount 部分应用：(0,0)(120/255,146/255)(1,1)
                    cand = [cand imageByApplyingFilter:@"CIToneCurve" withInputParameters:@{
                        @"inputPoint0":[CIVector vectorWithX:0 Y:0],
                        @"inputPoint1":[CIVector vectorWithX:120.0/255
                                                       Y:120.0/255 + (20.0/255) * amount], // mac14 26->20：与下方加强的美白曲线分工，避免双曲线叠加洗白
                        @"inputPoint2":[CIVector vectorWithX:1 Y:1]}];
                }
                if (white > 0.01 || rosy > 0.01) {
                    double wht = white;
                    // mac14 美白曲线抬升加大（旧默认 white0.30 中调只 +0.018
                    // 肉眼无感；新默认 0.40 中调 +0.030，高光端收口防爆白）
                    cand = [cand imageByApplyingFilter:@"CIToneCurve" withInputParameters:@{
                        @"inputPoint0":[CIVector vectorWithX:0 Y:0],
                        @"inputPoint1":[CIVector vectorWithX:0.25 Y:0.25 + 0.045 * wht],
                        @"inputPoint2":[CIVector vectorWithX:0.5 Y:0.5 + 0.075 * wht],
                        @"inputPoint3":[CIVector vectorWithX:0.75 Y:0.75 + 0.055 * wht],
                        @"inputPoint4":[CIVector vectorWithX:1 Y:1]}];
                    // 去黄冷平衡：压 R 抬 B（只候选图、mask 内合成，不全图叠色），
                    // 配合降饱和防提亮后发黄发红；rosy 只小幅回补血色
                    cand = [cand imageByApplyingFilter:@"CIColorMatrix" withInputParameters:@{
                        @"inputRVector":[CIVector vectorWithX:1.0 - 0.025 * wht Y:0 Z:0 W:0],
                        @"inputGVector":[CIVector vectorWithX:0 Y:1 Z:0 W:0],
                        @"inputBVector":[CIVector vectorWithX:0 Y:0 Z:1.0 + 0.035 * wht W:0],
                        @"inputAVector":[CIVector vectorWithX:0 Y:0 Z:0 W:1]}];
                    cand = [cand imageByApplyingFilter:@"CIColorControls" withInputParameters:@{
                        kCIInputSaturationKey: @(1.0 - 0.15 * wht + 0.06 * rosy),
                        kCIInputBrightnessKey: @(0.015 * wht),
                        kCIInputContrastKey: @(1.0 - 0.02 * wht)}];
                }
                if (sharp > 0.01) { // 只候选内锐化，mask 外不溢光晕
                    cand = [[cand imageByApplyingFilter:@"CIUnsharpMask" withInputParameters:@{
                        kCIInputRadiusKey: @(1.2), kCIInputIntensityKey: @(sharp * 0.5)}]
                        imageByCroppingToRect:ext0];
                }
                img = [[cand imageByApplyingFilter:@"CIBlendWithMask" withInputParameters:@{
                    kCIInputBackgroundImageKey: img, kCIInputMaskImageKey: mask}]
                    imageByCroppingToRect:ext0];
            }
        }
        if (!vcam && bgBlur > 0.01 && segSnapshot) {
            CIImage *blurred = [[img imageByApplyingFilter:@"CIGaussianBlur"
                withInputParameters:@{kCIInputRadiusKey: @(4.0 + bgBlur * 36.0)}]
                imageByCroppingToRect:img.extent];
            CIImage *person = segSnapshot;
            if (!CGRectEqualToRect(person.extent, img.extent)) {
                person = [[person imageByApplyingTransform:CGAffineTransformMakeScale(
                    img.extent.size.width / MAX(1.0, person.extent.size.width),
                    img.extent.size.height / MAX(1.0, person.extent.size.height))]
                    imageByCroppingToRect:img.extent];
            }
            img = [[img imageByApplyingFilter:@"CIBlendWithMask" withInputParameters:@{
                kCIInputBackgroundImageKey: blurred, kCIInputMaskImageKey: person}]
                imageByCroppingToRect:img.extent];
        }
        { NSTimeInterval now3 = CACurrentMediaTime();
          static NSTimeInterval lcParamLogGlobal = 0; // mac10 全局节流:多 proxy 不再各打一份
          if (now3 - lcParamLogGlobal > 2.0) { lcParamLogGlobal = now3; self.lastParamLogAt = now3;
            LCBeautyLog(@"params smooth=%.2f white=%.2f rosy=%.2f sharp=%.2f eye=%.2f nose=%.2f slim=%.2f head=%.2f chin=%.2f filter=%.2f bg=%.2f mirror=%d faces=%lu mask=%@ maskCoverage=%.3f seg=%d orient=%d front=%d connOrient=%ld connMirror=%d verr=%@",
                smooth, white, rosy, sharp, eye, nose, slim, head, chin, filterAmt, bgBlur,
                [LCBeautyDefaults() boolForKey:@"LCBeautyMirror"],
                (unsigned long)self.lastFaces.count,
                self.lastMask ? NSStringFromCGRect(self.lastMask.extent) : @"-",
                self.maskCoverage, segSnapshot != nil,
                (int)orient, front, (long)conn.videoOrientation, conn.isVideoMirrored,
                verr.localizedDescription ?: @"-"); } }
        if ([LCBeautyDefaults() boolForKey:@"LCBeautyMirror"]) {
            // 竖屏坐标里 x 翻转=左右镜像；vcam 横向缓冲则翻 y 轴，
            // 下游旋转 90 度后同为左右镜像（旧码横向翻 x 成上下倒置）。
            if (oriented)
                img = [img imageByApplyingTransform:CGAffineTransformMake(-1, 0, 0, 1, img.extent.size.width, 0)];
            else
                img = [img imageByApplyingTransform:CGAffineTransformMake(1, 0, 0, -1, 0, img.extent.size.height)];
        }
        if (oriented) img = [img imageByApplyingOrientation:(int)invOrient]; // 逆变换回原缓冲方向/尺寸
        // 白画面守卫：extent 异常/非有限直通原帧；输出同格式同尺寸，
        // 拷贝源帧色彩附件（YCbCrMatrix/Primaries/Transfer），缺附件时
        // YUV 被按错色彩空间解读正是白/灰画面常见根因。
        CGRect ext = img.extent;
        if (CGRectIsEmpty(ext) || CGRectIsInfinite(ext) ||
            !isfinite(ext.size.width) || !isfinite(ext.size.height)) {
            LCBeautyLog(@"frame guard extent invalid %@ -> passthrough", NSStringFromCGRect(ext));
            return sb;
        }
        img = [[img imageByApplyingTransform:CGAffineTransformMakeTranslation(-ext.origin.x, -ext.origin.y)]
               imageByCroppingToRect:CGRectMake(0, 0, w, h)];
        CVPixelBufferRef out = NULL;
        NSDictionary *attrs = @{(id)kCVPixelBufferIOSurfacePropertiesKey: @{}};
        if (CVPixelBufferCreate(kCFAllocatorDefault, w, h, fmt,
                (__bridge CFDictionaryRef)attrs, &out) != kCVReturnSuccess || !out) {
            LCBeautyLog(@"frame guard create fail fmt=%c%c%c%c %zux%zu -> passthrough",
                (char)(fmt >> 24), (char)(fmt >> 16), (char)(fmt >> 8), (char)fmt, w, h);
            return sb;
        }
        CFDictionaryRef attach = CVBufferCopyAttachments(pb, kCVAttachmentMode_ShouldPropagate);
        if (attach) { CVBufferSetAttachments(out, attach, kCVAttachmentMode_ShouldPropagate); CFRelease(attach); }
        [self.ctx render:img toCVPixelBuffer:out bounds:CGRectMake(0, 0, w, h) colorSpace:nil];
        if (!self.vcamLogged) {
            self.vcamLogged = YES;
            { // 中心像素采样：白屏定层（Y=235/UV=128 或 BGRA 全255 即帧本身白）
                CVPixelBufferLockBaseAddress(out, kCVPixelBufferLock_ReadOnly);
                NSString *px = @"-";
                if (CVPixelBufferIsPlanar(out)) {
                    uint8_t *y = CVPixelBufferGetBaseAddressOfPlane(out, 0);
                    uint8_t *uv = CVPixelBufferGetBaseAddressOfPlane(out, 1);
                    size_t yr = CVPixelBufferGetBytesPerRowOfPlane(out, 0);
                    size_t ur = CVPixelBufferGetBytesPerRowOfPlane(out, 1);
                    if (y && uv) px = [NSString stringWithFormat:@"Y=%u UV=%u,%u",
                        y[(h/2)*yr + w/2], uv[(h/4)*ur + (w/2 & ~1)], uv[(h/4)*ur + (w/2 & ~1) + 1]];
                } else {
                    uint8_t *b = CVPixelBufferGetBaseAddress(out);
                    size_t r = CVPixelBufferGetBytesPerRow(out);
                    if (b) { uint8_t *c = b + (h/2)*r + (w/2)*4;
                        px = [NSString stringWithFormat:@"BGRA=%u,%u,%u,%u", c[0], c[1], c[2], c[3]]; }
                }
                CVPixelBufferUnlockBaseAddress(out, kCVPixelBufferLock_ReadOnly);
                LCBeautyLog(@"frame px %@ beauty=%d vcam=%d", px, beauty, vcam);
            }
            LCBeautyLog(@"frame out fmt=%c%c%c%c %zux%zu attach=%d beauty=%d vcam=%d",
                (char)(CVPixelBufferGetPixelFormatType(out) >> 24),
                (char)(CVPixelBufferGetPixelFormatType(out) >> 16),
                (char)(CVPixelBufferGetPixelFormatType(out) >> 8),
                (char)CVPixelBufferGetPixelFormatType(out),
                CVPixelBufferGetWidth(out), CVPixelBufferGetHeight(out),
                attach != NULL, beauty, vcam);
        }
        CMVideoFormatDescriptionRef desc = NULL;
        CMVideoFormatDescriptionCreateForImageBuffer(kCFAllocatorDefault, out, &desc);
        CMSampleTimingInfo timing; CMSampleBufferGetSampleTimingInfo(sb, 0, &timing);
        CMSampleBufferRef outSb = NULL;
        CMSampleBufferCreateReadyWithImageBuffer(kCFAllocatorDefault, out, desc, &timing, &outSb);
        if (desc) CFRelease(desc);
        CVPixelBufferRelease(out);
        if (outSb && (vcam || beauty)) LCVCamPreviewEnqueue(outSb); // 本地预览叠层与对方同源：同一 proxy 帧
        return outSb ?: sb;
    } @catch (NSException *e) {
        LCBeautyLog(@"process exception %@", e.reason);
        return sb;
    }
}

- (void)captureOutput:(AVCaptureOutput *)output didOutputSampleBuffer:(CMSampleBufferRef)sb
       fromConnection:(AVCaptureConnection *)conn {
    CMSampleBufferRef out = [self process:sb connection:conn];
    if ([self.target respondsToSelector:@selector(captureOutput:didOutputSampleBuffer:fromConnection:)])
        [self.target captureOutput:output didOutputSampleBuffer:out fromConnection:conn];
    if (out != sb) CFRelease(out);
}
- (void)captureOutput:(AVCaptureOutput *)output didDropSampleBuffer:(CMSampleBufferRef)sb
       fromConnection:(AVCaptureConnection *)conn {
    if ([self.target respondsToSelector:@selector(captureOutput:didDropSampleBuffer:fromConnection:)])
        [self.target captureOutput:output didDropSampleBuffer:sb fromConnection:conn];
}
@end


// 预览同步：PreviewLayer 直出形态叠黑遮罩 + AVSampleBufferDisplayLayer，
// 同一路虚拟帧 enqueue；客体自渲染形态预览同源自动一致，叠层无害（同画面）。
static NSMutableArray *LCVCamPreviewLayers = nil;
static NSLock *LCVCamPreviewLock = nil;
static void LCVCamPreviewRegister(AVCaptureVideoPreviewLayer *layer) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        LCVCamPreviewLayers = [NSMutableArray array];
        LCVCamPreviewLock = [NSLock new];
    });
    AVSampleBufferDisplayLayer *disp = [AVSampleBufferDisplayLayer layer];
    disp.videoGravity = AVLayerVideoGravityResizeAspectFill;
    disp.backgroundColor = [UIColor clearColor].CGColor; // 未出帧不遮挡真预览，防白/黑屏
    disp.hidden = YES;
    disp.name = @"LCVCamPreview";
    [layer addSublayer:disp];
    [LCVCamPreviewLock lock];
    [LCVCamPreviewLayers addObject:[NSValue valueWithNonretainedObject:disp]];
    [LCVCamPreviewLock unlock];
    LCBeautyLog(@"vcam preview overlay added");
}
static void LCVCamPreviewEnqueue(CMSampleBufferRef sb) {
    if (!LCVCamPreviewLayers) return;
    [LCVCamPreviewLock lock];
    NSArray *vals = [LCVCamPreviewLayers copy];
    [LCVCamPreviewLock unlock];
    for (NSValue *v in vals) {
        AVSampleBufferDisplayLayer *disp = v.nonretainedObjectValue;
        if (!disp || !disp.superlayer) continue;
        if (!LCVCamOn() && !LCBeautyOn()) {
            dispatch_async(dispatch_get_main_queue(), ^{ disp.hidden = YES; [disp flush]; });
            continue;
        }
        if (disp.status == AVQueuedSampleBufferRenderingStatusFailed) [disp flush];
        [disp enqueueSampleBuffer:sb];
        // 首帧成功入队后才显示叠层；无文件/未出帧时保持隐藏，真预览原样。
        dispatch_async(dispatch_get_main_queue(), ^{
            disp.frame = disp.superlayer.bounds;
            disp.hidden = NO;
        });
    }
}

static NSMutableDictionary *LCBeautyProxies = nil;
@interface AVCaptureVideoDataOutput (LCBeauty)
- (void)lc_setSampleBufferDelegate:(id<AVCaptureVideoDataOutputSampleBufferDelegate>)d queue:(dispatch_queue_t)q;
@end
@implementation AVCaptureVideoDataOutput (LCBeauty)
- (void)lc_setSampleBufferDelegate:(id<AVCaptureVideoDataOutputSampleBufferDelegate>)d queue:(dispatch_queue_t)q {
    if (d && ![d isKindOfClass:LCBeautyProxy.class]) { // 恒装代理，开关逐帧判断，运行中开美颜/虚拟视频即生效
        LCBeautyLog(@"output=%@ delegate=%@ settings=%@ liveProcess=%d",
            NSStringFromClass(self.class), NSStringFromClass([d class]),
            self.videoSettings, NSUserDefaults.isLiveProcess);
        LCBeautyProxy *proxy = [LCBeautyProxy new];
        proxy.target = d;
        if (!LCBeautyProxies) LCBeautyProxies = [NSMutableDictionary dictionary];
        LCBeautyProxies[[NSValue valueWithNonretainedObject:self]] = proxy;
        [self lc_setSampleBufferDelegate:proxy queue:q];
        return;
    }
    [self lc_setSampleBufferDelegate:d queue:q];
}
@end

@interface AVCaptureVideoPreviewLayer (LCBeauty)
- (instancetype)lc_initWithSession:(AVCaptureSession *)s;
@end
@implementation AVCaptureVideoPreviewLayer (LCBeauty)
- (instancetype)lc_initWithSession:(AVCaptureSession *)s {
    LCBeautyLog(@"previewLayer init session=%@ outputs=%lu", NSStringFromClass([s class]),
        (unsigned long)s.outputs.count);
    AVCaptureVideoPreviewLayer *layer = [self lc_initWithSession:s];
    if (layer) LCVCamPreviewRegister(layer);
    return layer;
}
@end


// ===== 美颜悬浮球（2026-12-24）：LCBeautyBall 开后客体内浮球，点开面板调参，
// 实时写共享 key，帧处理逐帧读 LCBeautyParam 即时生效；关开关球消失。=====
static UIButton *LCBeautyBallBtn = nil;
static UIView *LCBeautyPanel = nil;
static NSString *LCBeautyBallAppKey(void) {
    return [@"LCBeautyBall." stringByAppendingString:[NSBundle mainBundle].bundleIdentifier ?: @""];
}
// 按应用启用：本应用单独设过以单独为准，没设跟全局开关；不需要的应用在面板里关本应用即可
static BOOL LCBeautyBallOn(void) {
    id perApp = [LCBeautyDefaults() objectForKey:LCBeautyBallAppKey()];
    if (perApp) return [perApp boolValue];
    return [LCBeautyDefaults() boolForKey:@"LCBeautyBall"];
}
static UIWindow *LCBeautyKeyWindow(void) {
    for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
        if (![sc isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *w in ((UIWindowScene *)sc).windows) if (w.isKeyWindow) return w;
    }
    return UIApplication.sharedApplication.windows.firstObject;
}
@interface LCBeautyBallCtl : NSObject
@property (nonatomic) BOOL docked;      // 已贴边半隐藏
@property (nonatomic) BOOL dockLeft;
@property (nonatomic, strong) NSTimer *idleTimer;
@end
@implementation LCBeautyBallCtl
+ (instancetype)shared { static LCBeautyBallCtl *c; static dispatch_once_t t; dispatch_once(&t, ^{ c = [self new]; }); return c; }
- (void)wakeBall { // 从贴边半隐藏恢复完整显示
    [self.idleTimer invalidate]; self.idleTimer = nil;
    if (!LCBeautyBallBtn) return;
    UIWindow *w = LCBeautyKeyWindow(); if (!w) return;
    CGFloat r = LCBeautyBallBtn.bounds.size.width / 2;
    [UIView animateWithDuration:0.22 animations:^{
        LCBeautyBallBtn.alpha = 1.0;
        if (self.docked) {
            CGFloat x = self.dockLeft ? r + 2 : w.bounds.size.width - r - 2;
            LCBeautyBallBtn.center = CGPointMake(x, LCBeautyBallBtn.center.y);
        }
    }];
    self.docked = NO;
}
- (void)dockBall { // 松手贴最近的边，半个球藏到屏外，闲置淡化
    if (!LCBeautyBallBtn) return;
    UIWindow *w = LCBeautyKeyWindow(); if (!w) return;
    CGFloat W = w.bounds.size.width, H = w.bounds.size.height;
    CGFloat r = LCBeautyBallBtn.bounds.size.width / 2;
    self.dockLeft = LCBeautyBallBtn.center.x < W / 2;
    CGFloat y = MIN(MAX(r + 60, LCBeautyBallBtn.center.y), H - r - 60);
    [UIView animateWithDuration:0.25 animations:^{
        LCBeautyBallBtn.center = CGPointMake(self.dockLeft ? 2 : W - 2, y);
    }];
    self.docked = YES;
    [self.idleTimer invalidate];
    self.idleTimer = [NSTimer scheduledTimerWithTimeInterval:1.5 repeats:NO block:^(__unused NSTimer *t) {
        if (self.docked) [UIView animateWithDuration:0.3 animations:^{ LCBeautyBallBtn.alpha = 0.45; }];
    }];
}
- (void)drag:(UIPanGestureRecognizer *)gr {
    UIView *v = gr.view;
    if (gr.state == UIGestureRecognizerStateBegan) [self wakeBall];
    CGPoint p = [gr translationInView:v.superview];
    v.center = CGPointMake(v.center.x + p.x, v.center.y + p.y);
    [gr setTranslation:CGPointZero inView:v.superview];
    if (LCBeautyPanel && !LCBeautyPanel.hidden) [self layoutPanel];
    if (gr.state == UIGestureRecognizerStateEnded || gr.state == UIGestureRecognizerStateCancelled) {
        if (!LCBeautyPanel || LCBeautyPanel.hidden) [self dockBall];
    }
}
- (void)layoutPanel {
    UIWindow *w = LCBeautyKeyWindow(); if (!w || !LCBeautyPanel) return;
    CGFloat pw = MIN(300, w.bounds.size.width - 24), ph = MIN(460, w.bounds.size.height - 120);
    CGFloat x = MIN(MAX(12, LCBeautyBallBtn.center.x - pw / 2), w.bounds.size.width - pw - 12);
    CGFloat y = LCBeautyBallBtn.center.y + 36;
    if (y + ph > w.bounds.size.height - 12) y = MAX(12, LCBeautyBallBtn.center.y - ph - 36);
    LCBeautyPanel.frame = CGRectMake(x, y, pw, ph);
}
- (void)sliderChanged:(UISlider *)sl {
    NSArray *keys = @[@"LCBeautySmooth",@"LCBeautyWhiten",@"LCBeautyRosy",@"LCBeautySharpen",
        @"LCBeautyEye",@"LCBeautyNose",@"LCBeautySlim",@"LCBeautyHead",@"LCBeautyChin",
        @"LCBeautyFilter",@"LCBeautyBgBlur"];
    if (sl.tag < 0 || sl.tag >= (NSInteger)keys.count) return;
    [LCBeautyDefaults() setDouble:sl.value forKey:keys[sl.tag]]; [LCBeautyDefaults() synchronize];
    UILabel *val = [LCBeautyPanel viewWithTag:1000 + sl.tag];
    if (val) val.text = [NSString stringWithFormat:@"%.0f", sl.value * 100];
}
- (void)sliderTouchDown:(UISlider *)sl { // 按住拖动隐藏面板看效果
    [UIView animateWithDuration:0.18 animations:^{ LCBeautyPanel.alpha = 0.0; }];
}
- (void)sliderTouchUp:(UISlider *)sl { // 松开恢复
    [UIView animateWithDuration:0.18 animations:^{ LCBeautyPanel.alpha = 1.0; }];
}
- (void)switchChanged:(UISwitch *)sw {
    if (sw.tag == 2002) { // 本应用悬浮球：关掉只对这个应用生效，其他应用不受影响
        [LCBeautyDefaults() setBool:sw.on forKey:LCBeautyBallAppKey()];
        [LCBeautyDefaults() synchronize];
        LCBeautyLog(@"ball perApp %@=%d", LCBeautyBallAppKey(), sw.on);
        if (!sw.on) [self poll];
        return;
    }
    NSString *k = sw.tag == 2000 ? @"LCBeautyEnabled" : @"LCBeautyMirror";
    [LCBeautyDefaults() setBool:sw.on forKey:k]; [LCBeautyDefaults() synchronize];
    LCBeautyLog(@"ball %@=%d", k, sw.on);
}
- (UIView *)buildPanel {
    UIView *panel = [UIView new];
    panel.backgroundColor = [UIColor clearColor];
    panel.layer.cornerRadius = 22; panel.clipsToBounds = YES;
    UIVisualEffectView *glass = [[UIVisualEffectView alloc]
        initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];
    glass.alpha = 0.82; // 液态透明毛玻璃
    glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [panel addSubview:glass];
    panel.layer.borderWidth = 0.5;
    panel.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.25].CGColor;
    UIScrollView *scroll = [UIScrollView new];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [panel addSubview:scroll];
    NSArray *names = @[@"磨皮",@"美白",@"红润",@"锐化",@"大眼",@"瘦鼻",@"瘦脸",@"小头",@"下巴",@"自然滤镜",@"背景虚化"];
    NSArray *keys = @[@"LCBeautySmooth",@"LCBeautyWhiten",@"LCBeautyRosy",@"LCBeautySharpen",
        @"LCBeautyEye",@"LCBeautyNose",@"LCBeautySlim",@"LCBeautyHead",@"LCBeautyChin",
        @"LCBeautyFilter",@"LCBeautyBgBlur"];
    CGFloat y = 10, W = 300;
    for (NSInteger i = 0; i < 3; i++) {
        UILabel *lab = [[UILabel alloc] initWithFrame:CGRectMake(14, y, 160, 28)];
        lab.text = i == 0 ? @"全局美颜" : (i == 1 ? @"镜头镜像" : @"本应用悬浮球");
        lab.textColor = UIColor.whiteColor; lab.font = [UIFont systemFontOfSize:14];
        [scroll addSubview:lab];
        UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(W - 66, y, 52, 28)];
        sw.tag = 2000 + i;
        sw.on = i == 2 ? LCBeautyBallOn()
            : [LCBeautyDefaults() boolForKey:i == 0 ? @"LCBeautyEnabled" : @"LCBeautyMirror"];
        [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        [scroll addSubview:sw]; y += 38;
    }
    for (NSInteger i = 0; i < (NSInteger)names.count; i++) {
        UILabel *lab = [[UILabel alloc] initWithFrame:CGRectMake(14, y, 64, 24)];
        lab.text = names[i]; lab.textColor = UIColor.whiteColor;
        lab.font = [UIFont systemFontOfSize:13]; [scroll addSubview:lab];
        UISlider *sl = [[UISlider alloc] initWithFrame:CGRectMake(80, y, W - 126, 24)];
        sl.minimumValue = 0; sl.maximumValue = 1; sl.tag = i;
        sl.value = LCBeautyParam(keys[i]);
        [sl addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
        [sl addTarget:self action:@selector(sliderTouchDown:) forControlEvents:UIControlEventTouchDown];
        [sl addTarget:self action:@selector(sliderTouchUp:) forControlEvents:
            UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
        [scroll addSubview:sl];
        UILabel *val = [[UILabel alloc] initWithFrame:CGRectMake(W - 42, y, 34, 24)];
        val.tag = 1000 + i; val.textColor = UIColor.whiteColor;
        val.font = [UIFont systemFontOfSize:12]; val.textAlignment = NSTextAlignmentRight;
        val.text = [NSString stringWithFormat:@"%.0f", sl.value * 100];
        [scroll addSubview:val]; y += 34;
    }
    scroll.contentSize = CGSizeMake(W, y + 8);
    return panel;
}
- (void)tapBall {
    UIWindow *w = LCBeautyKeyWindow(); if (!w) return;
    if (self.docked) { [self wakeBall]; return; } // 半隐藏时先探出，再点开面板
    if (!LCBeautyPanel) { LCBeautyPanel = [self buildPanel]; }
    if (LCBeautyPanel.hidden || !LCBeautyPanel.superview) {
        // 每次打开重建，滑杆值与设置页最新值对齐
        [LCBeautyPanel removeFromSuperview]; LCBeautyPanel = [self buildPanel];
        [w addSubview:LCBeautyPanel]; LCBeautyPanel.hidden = NO; [self layoutPanel];
    } else LCBeautyPanel.hidden = YES;
}
- (void)poll {
    if (!LCBeautyBallOn()) {
        [self.idleTimer invalidate]; self.idleTimer = nil; self.docked = NO;
        [LCBeautyBallBtn removeFromSuperview]; LCBeautyBallBtn = nil;
        [LCBeautyPanel removeFromSuperview]; LCBeautyPanel = nil;
        return;
    }
    UIWindow *w = LCBeautyKeyWindow(); if (!w) return;
    if (!LCBeautyBallBtn) {
        LCBeautyBallBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        LCBeautyBallBtn.frame = CGRectMake(w.bounds.size.width - 22, w.bounds.size.height * 0.4, 40, 40);
        LCBeautyBallBtn.backgroundColor = [UIColor colorWithRed:0.95 green:0.35 blue:0.55 alpha:0.92];
        LCBeautyBallBtn.layer.cornerRadius = 20;
        LCBeautyBallBtn.alpha = 0.45;
        self.docked = YES; self.dockLeft = NO;
        [LCBeautyBallBtn setTitle:@"美颜" forState:UIControlStateNormal];
        LCBeautyBallBtn.titleLabel.font = [UIFont boldSystemFontOfSize:11];
        [LCBeautyBallBtn addTarget:self action:@selector(tapBall) forControlEvents:UIControlEventTouchUpInside];
        [LCBeautyBallBtn addGestureRecognizer:[[UIPanGestureRecognizer alloc]
            initWithTarget:self action:@selector(drag:)]];
        LCBeautyLog(@"ball shown");
    }
    if (LCBeautyBallBtn.superview != w) [w addSubview:LCBeautyBallBtn];
    [w bringSubviewToFront:LCBeautyBallBtn];
    if (LCBeautyPanel && !LCBeautyPanel.hidden) [w bringSubviewToFront:LCBeautyPanel];
}
@end
static void LCBeautyBallStart(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:YES block:^(__unused NSTimer *t) {
            [LCBeautyBallCtl.shared poll];
        }];
    });
}


// ===== LCMic 客体侧安装（2026-12-24 日志定层）=====
// LivePlugInMain 在单应用/多任务客体里根本没执行（guestDiagPid=0、mic 零行），
// 美颜钩子在客体进程跑通证明 TweakLoader 才是客体入口。麦克风探针/转发整套
// 搬到这里由 LCBeautyInit constructor 安装；LivePlugIn.m 原份保留（那条入口
// 若将来跑，dispatch_once 各自独立、开关逐次判断，不重复假喂同一 API 两遍的
// 风险由 relay 开关与假队列 magic 兜底）。
#import <AudioToolbox/AudioToolbox.h>
#import <objc/runtime.h>
#include <dlfcn.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <fcntl.h>
static NSUserDefaults *LCSharedDefaultsCached(void) {
    static NSUserDefaults *defaults; static dispatch_once_t once;
    dispatch_once(&once, ^{ defaults = NSUserDefaults.lcSharedDefaults; });
    return defaults;
}
// 只记录不替换。开关 LCMicProbe 默认关；关时探针不装、已装也直通原实现。
// 日志写共享 defaults LCMicProbeGuestLog（环形200条），宿主 PiPManager 轮询
// 转打进 LC-AutoPiP.log 的 mic guest 行。定层目标：微信/Blued 各走
// AVAudioRecorder / AudioQueue / AudioUnit(VoiceProcessing) / AVAudioEngine 哪条，
// 以及 AVAudioSession category 与错误码，决定 E2/E3 shim 替换点。
static BOOL LCMicRelayEnabled(void);
static BOOL LCMicSwitch(NSString *key) {
    if ([LCSharedDefaultsCached() boolForKey:key]) return YES;
    // 设置页写 LCUtils.appGroupUserDefault、美颜客体读 lcSharedDefaults 都通，
    // LivePlugIn 读 LCGuestAppGroupID() 却零行（2026-12-24 日志实锤）：
    // SideStore/AltStore 候选 suite 任一为真即开，不再单 suite 猜。
    NSString *gid = LCGuestAppGroupID() ?: @"";
    NSString *alt = nil;
    if ([gid hasPrefix:@"group.com.SideStore.SideStore"])
        alt = [@"group.com.rileytestut.AltStore" stringByAppendingString:[gid substringFromIndex:@"group.com.SideStore.SideStore".length]];
    else if ([gid hasPrefix:@"group.com.rileytestut.AltStore"])
        alt = [@"group.com.SideStore.SideStore" stringByAppendingString:[gid substringFromIndex:@"group.com.rileytestut.AltStore".length]];
    if (alt.length && [[[NSUserDefaults alloc] initWithSuiteName:alt] boolForKey:key]) return YES;
    return NO;
}
static BOOL LCMicProbeEnabled(void) { return YES; } // 原生内置，无开关
// LCMicRelay 默认开全客体（mac7）：键不存在=true，显式关仍关。
// 主 suite 有键以主为准，否则看候选 suite，都没键默认开。
static BOOL LCMicRelaySwitch(void) { return YES; } // 原生内置，无开关
static void LCMicProbeLog(NSString *format, ...) {
    if (!LCMicProbeEnabled() && !LCMicRelayEnabled()) return;
    va_list args; va_start(args, format);
    NSString *msg = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    // mac20 单入口合并计数（见 LCGuestLogWrite），采集链不动只掐日志；
    // 不再文件+defaults 双写，宿主不再两路重复收。
    LCGuestLogWrite([NSString stringWithFormat:@"mic %@", msg],
                    [NSString stringWithFormat:@"[LCMicProbe] %@", msg]);
}
static NSString *LCMicFourCC(OSType t) {
    char c[5] = {(char)(t >> 24), (char)(t >> 16), (char)(t >> 8), (char)t, 0};
    for (int i = 0; i < 4; i++) if (c[i] < 32 || c[i] > 126) c[i] = '.';
    return [NSString stringWithUTF8String:c];
}

// 原生按需（mac10 改引用计数）：真消费者（录音/AQ/AU/engine tap/capture）
// Acquire/Release 配对，计数归零立即写停（文件写 0 + defaults 清零），宿主
// 100ms 轮询见停即停采音灭橙灯，不再靠 15s 心跳过期。预热触发
// （setCategory/recordPermission/recorder init，why=NULL）保留，下次按住
// 宿主已热；但停后 1.5s 内预热刷屏不许把橙灯再点亮，真启动（why 非空）
// 清抑制。宿主窗口同步缩到 2.5s，消费者靠 RingRead/Collect 每 <=1s 续心跳。
static int LCMicDemandActive = 0;
static NSTimeInterval LCMicDemandSuppressUntil = 0;
// mac149 A1 预热不占麦:预热只记账不写 mic-demand,宿主不拉采音。
// 探针走 mac149 audio 前缀避开宿主 noisy 过滤(mic/AVAudioSession 行被吞)。
static void LCMicAudioProbe130(NSString *format, ...) {
    va_list args; va_start(args, format);
    NSString *msg = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    LCGuestLogWrite(msg, msg);
}
static void LCMicPrewarmNote130(const char *why) {
    static NSTimeInterval lastAt130 = 0; static const char *lastWhy130 = NULL;
    NSTimeInterval now130 = [[NSDate date] timeIntervalSince1970];
    if (why == lastWhy130 && now130 - lastAt130 < 2.0) return; // 节流防刷屏
    lastWhy130 = why; lastAt130 = now130;
    LCMicAudioProbe130(@"mac149 audio prewarm why=%s pid=%d demand=%d (no host capture)",
                       why ?: "-", getpid(), LCMicDemandActive);
}
static NSString *LCMicCatOpts130(AVAudioSessionCategoryOptions o) {
    NSMutableArray *parts = [NSMutableArray array];
    if (o & AVAudioSessionCategoryOptionMixWithOthers) [parts addObject:@"mix"];
    if (o & AVAudioSessionCategoryOptionDuckOthers) [parts addObject:@"duck"];
    if (o & AVAudioSessionCategoryOptionDefaultToSpeaker) [parts addObject:@"speaker"];
    if (o & AVAudioSessionCategoryOptionAllowBluetooth) [parts addObject:@"bt"];
    if (o & AVAudioSessionCategoryOptionAllowBluetoothA2DP) [parts addObject:@"btA2DP"];
    if (o & AVAudioSessionCategoryOptionAllowAirPlay) [parts addObject:@"airplay"];
    if (o & AVAudioSessionCategoryOptionInterruptSpokenAudioAndMixWithOthers) [parts addObject:@"interruptSpoken"];
    return parts.count ? [parts componentsJoinedByString:@"+"] : @"none";
}
static void LCMicDemandWrite(BOOL on) {
    // suite 心跳宿主读不到（mac8 实锤 on=0）；改共享容器文件，guest-probe 同路已通
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    NSString *gp = [NSUserDefaults lcAppGroupPath];
    if (gp.length) {
        NSString *p=[gp stringByAppendingPathComponent:[NSString stringWithFormat:@"mic-demand-%d.txt", getpid()]]; // mac11 多客体各写各的,别人停录不许清掉我的需求
        [(on ? [NSString stringWithFormat:@"%.3f", now] : @"0.000")
            writeToFile:p atomically:YES encoding:NSUTF8StringEncoding error:nil];
    }
    NSUserDefaults *d = LCBeautyDefaults();
    [d setDouble:(on ? now : 0) forKey:@"LCMicDemandAt"];
    [d synchronize];
}
static void LCMicDemandTouchForce(const char *why, BOOL force) {
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    // setActive 刷屏按预热算:停后抑制期内不许重亮橙灯;通话中靠它 1s 节流续命
    BOOL prewarm = !why || strcmp(why, "setActive-record") == 0;
    // mac149 A1 中央门:无真消费者时预热/setActive/心跳一律不写 demand,
    // 只记账。真消费者 Acquire 后 active>0,续心跳照旧。
    if (prewarm && LCMicDemandActive == 0) {
        LCMicPrewarmNote130(why ?: "heartbeat-no-consumer");
        return;
    }
    if (prewarm && now < LCMicDemandSuppressUntil) return;
    if (!prewarm) LCMicDemandSuppressUntil = 0;
    static NSTimeInterval lastWrite = 0;
    static const char *lastWhy = NULL; static NSTimeInterval lastWhyAt = 0;
    if (!force && why && why == lastWhy && now - lastWhyAt < 1.0) return;
    if (!force && !why && now - lastWrite < 0.4) return; // 预热/续心跳节流
    lastWrite = now; lastWhy = why; lastWhyAt = now;
    LCMicDemandWrite(YES);
    if (why) LCMicAudioProbe130(@"mac149 audio demand why=%s pid=%d demand=%d",
                                why, getpid(), LCMicDemandActive);
}
static void LCMicDemandTouch(const char *why) { LCMicDemandTouchForce(why, NO); }
static void LCMicDemandAcquire(const char *why) {
    LCMicDemandActive++;
    LCMicDemandTouchForce(why, YES); // 真启动必写,不受同 why 节流(快速重录)
}
static void LCMicDemandRelease(const char *why) {
    if (LCMicDemandActive > 0) LCMicDemandActive--;
    if (LCMicDemandActive == 0) {
        LCMicDemandSuppressUntil = [[NSDate date] timeIntervalSince1970] + 1.5;
        LCMicDemandWrite(NO);
        LCMicAudioProbe130(@"mac149 audio demand stop why=%s pid=%d demand=0", why, getpid());
    } else {
        LCMicAudioProbe130(@"mac149 audio demand release why=%s pid=%d demand=%d",
                           why, getpid(), LCMicDemandActive);
    }
}
static BOOL (*lcOrigSetActive)(id, SEL, BOOL, NSError **); // 定义见下方 swizzle 表
// mac149 A4 音频失焦(客体侧):宿主进后台无 PiP 广播失焦,假发
// AVAudioSession 中断 Began 让客体按原生逻辑自己暂停媒体;回前台
// 发 Ended+shouldResume 自动继续,并真恢复会话。真消费者在场
// (录音/通话 demand>0)豁免,不打断。失焦期客体 setActive:YES
// 重试(mac149 实锤 100ms 一轮刷 1414 行)直接假成功不直通,
// 免得跟系统抢会话空转;恢复时统一真激活一次。
static volatile int LCAudioDefocused133 = 0;
// mac149 可逆停声:上一轮 真机实锤真 setActive:NO 是单向门(关得掉、
// 回前台 reactivate err=0 引擎也不重启输出,画面动没声,下个视频才
// 恢复)。本轮永不关会话(sessionOff 恒 0 只记账),改停引擎输出端:
// 真 AU AudioOutputUnitStop/Start、输出 AudioQueue Pause/Start、
// AUGraph Stop/Start、AVAudioEngine pause+主混音音量、AUAudioUnit
// stopHardware/startHardware,全可逆且只恢复我们停的;另包一层
// render callback 失焦期清零缓冲兜底内部启动的 unit。auFound=0
// 也只记账不关会话。
static volatile int LCRenderMute134 = 0; // render 回调清零开关(原子读)
static volatile int LCAudioUnitsApplying134 = 0; // 我们自己停/启时防 demand 误记
static NSMapTable *LCEngines134 = nil;   // weak AVAudioEngine -> {running,pausedByUs,vol}
static NSMapTable *LCAUAudioUnits134 = nil; // weak AUAudioUnit -> {subtype,running,stoppedByUs,demandHeld}
static NSMutableDictionary *LCEngineState134(id e, BOOL create) {
    @synchronized ([NSUserDefaults class]) {
        if (!LCEngines134)
            LCEngines134 = [NSMapTable mapTableWithKeyOptions:NSPointerFunctionsWeakMemory
                                                 valueOptions:NSPointerFunctionsStrongMemory];
        NSMutableDictionary *st = [LCEngines134 objectForKey:e];
        if (!st && create) { st = [NSMutableDictionary dictionary]; [LCEngines134 setObject:st forKey:e]; }
        return st;
    }
}
static NSMutableDictionary *LCAUAudioState134(id u, BOOL create) {
    @synchronized ([NSUserDefaults class]) {
        if (!LCAUAudioUnits134)
            LCAUAudioUnits134 = [NSMapTable mapTableWithKeyOptions:NSPointerFunctionsWeakMemory
                                                       valueOptions:NSPointerFunctionsStrongMemory];
        NSMutableDictionary *st = [LCAUAudioUnits134 objectForKey:u];
        if (!st && create) { st = [NSMutableDictionary dictionary]; [LCAUAudioUnits134 setObject:st forKey:u]; }
        return st;
    }
}
// 实现在 interpose 登记区(下方);counts 全出参记账。
static void LCAudioUnitsPause134(int *auFound, int *auStopped, int *auRegistered,
                                 int *queueFound, int *queuePaused,
                                 int *graphStopped, int *engineStopped,
                                 int *auAudioStopped, int *renderArmed);
static void LCAudioUnitsResume134(int *auResumed, int *queueResumed,
                                  int *graphResumed, int *engineResumed,
                                  int *auAudioResumed);

// mac149 直达媒体暂停(全客体,非抖音专属):mac131 假中断真机证伪
// (抖音不理),改登记所有 AVPlayer/AVAudioPlayer,失焦直接 pause、
// 回前台按原 rate 恢复;用户自己暂停的(pausedByUs=0)绝不自动续。
// 失焦期客体 play/setRate>0 一律抑制并记待恢复,防 watchdog 续播。
// 自定义引擎(非 AVPlayer)靠 mac149 AU/AQ/graph/engine 可逆停输出兜底,不关会话。
static NSMapTable *LCMediaPlayers133 = nil; // weak player -> {rate,pausedByUs,kind,pos}
static NSMapTable *LCDisplayLinks133 = nil; // weak link -> {pausedByUs}
static int LCMediaLayerFound133 = 0;
static int LCMediaDisplayLinksPaused133 = 0;
static volatile int LCMediaResumeDone133 = 0; // 直达恢复只做一次,防与假Ended双重续播
static volatile int LCMediaDisplayLinkFallback133 = 0;
static void (*lcOrigAVPlayerPlay)(id, SEL);
static void (*lcOrigAVPlayerPause)(id, SEL);
static void (*lcOrigAVPlayerSetRate)(id, SEL, float);
static void (*lcOrigAVPlayerPlayRate)(id, SEL, float);
static BOOL (*lcOrigAVAudioPlay)(id, SEL);
static void (*lcOrigAVAudioPause)(id, SEL);
static void (*lcOrigAVAudioStop)(id, SEL);
static id (*lcOrigDisplayLink133)(id, SEL, id, SEL);
static NSMutableDictionary *LCMediaState133(id player, BOOL create) {
    @synchronized ([NSUserDefaults class]) {
        if (!LCMediaPlayers133)
            LCMediaPlayers133 = [NSMapTable mapTableWithKeyOptions:NSPointerFunctionsWeakMemory
                                                      valueOptions:NSPointerFunctionsStrongMemory];
        NSMutableDictionary *st = [LCMediaPlayers133 objectForKey:player];
        if (!st && create) {
            st = [NSMutableDictionary dictionary];
            [LCMediaPlayers133 setObject:st forKey:player];
        }
        return st;
    }
}
static void LCMediaNote133(id player, float rate, BOOL pausedByUs, NSString *kind) {
    NSMutableDictionary *st = LCMediaState133(player, YES);
    @synchronized ([NSUserDefaults class]) {
        st[@"rate"] = @(rate); st[@"pausedByUs"] = @(pausedByUs); st[@"kind"] = kind;
    }
}
static BOOL LCMediaPausedByUs133(id player) {
    NSMutableDictionary *st = LCMediaState133(player, NO);
    return st && [st[@"pausedByUs"] boolValue];
}
// mac149 逐播放器位置账:失焦记 currentTime,回前台静默前进超0.5s先seek回再续播,治追赶加速。
static double LCMediaPos133(id player, NSString *kind) {
    if ([kind isEqualToString:@"avaudio"]) return ((AVAudioPlayer *)player).currentTime;
    CMTime tm = ((AVPlayer *)player).currentTime;
    return CMTIME_IS_NUMERIC(tm) ? CMTimeGetSeconds(tm) : -1;
}
static void LCMediaCapturePos133(id player, NSString *kind) {
    NSMutableDictionary *st = LCMediaState133(player, YES);
    @synchronized ([NSUserDefaults class]) { st[@"pos"] = @(LCMediaPos133(player, kind)); }
}
static void LCAVPlayerPlay133(id self, SEL _cmd) {
    if (LCAudioDefocused133 && LCMicDemandActive == 0 && LCMicRelayEnabled()) {
        if (!LCMediaPausedByUs133(self)) { // 已登记的别覆盖原 rate/pos
            LCMediaNote133(self, 1.0f, YES, @"avplayer");
            LCMediaCapturePos133(self, @"avplayer");
        }
        LCMicAudioProbe130(@"mac149 audio media play suppressed defocused cls=%@ pid=%d",
                           NSStringFromClass([self class]), getpid());
        return;
    }
    lcOrigAVPlayerPlay(self, _cmd);
    float r = ((AVPlayer *)self).rate;
    LCMediaNote133(self, r, NO, @"avplayer");
}
static void LCAVPlayerPause133(id self, SEL _cmd) {
    lcOrigAVPlayerPause(self, _cmd);
    if (LCAudioDefocused133 && LCMicRelayEnabled()) {
        // 失焦期 pause 多半是客体响应假中断自停,不是用户暂停:保住/补记待恢复,
        // 别把 pausedByUs 覆盖成 NO 害回前台没人续播。
        if (!LCMediaPausedByUs133(self) && !LCMediaState133(self, NO)) {
            LCMediaNote133(self, 1.0f, YES, @"avplayer");
            LCMediaCapturePos133(self, @"avplayer");
        }
        return;
    }
    LCMediaNote133(self, 0, NO, @"avplayer"); // 客体自己暂停,不自动续
}
static void LCAVPlayerSetRate133(id self, SEL _cmd, float rate) {
    if (rate > 0 && LCAudioDefocused133 && LCMicDemandActive == 0 && LCMicRelayEnabled()) {
        BOOL fresh = !LCMediaState133(self, NO);
        LCMediaNote133(self, rate, YES, @"avplayer"); // 显式 rate 更新,pos 不动
        if (fresh) LCMediaCapturePos133(self, @"avplayer");
        return;
    }
    lcOrigAVPlayerSetRate(self, _cmd, rate);
    if (rate == 0 && LCAudioDefocused133 && LCMicRelayEnabled()) {
        if (!LCMediaState133(self, NO)) {
            LCMediaNote133(self, 1.0f, YES, @"avplayer");
            LCMediaCapturePos133(self, @"avplayer");
        }
        return;
    }
    LCMediaNote133(self, rate, NO, @"avplayer");
}
static void LCAVPlayerPlayRate133(id self, SEL _cmd, float rate) {
    if (rate > 0 && LCAudioDefocused133 && LCMicDemandActive == 0 && LCMicRelayEnabled()) {
        BOOL fresh = !LCMediaState133(self, NO);
        LCMediaNote133(self, rate, YES, @"avplayer");
        if (fresh) LCMediaCapturePos133(self, @"avplayer");
        return;
    }
    if (lcOrigAVPlayerPlayRate) lcOrigAVPlayerPlayRate(self, _cmd, rate);
    LCMediaNote133(self, rate, NO, @"avplayer");
}
static BOOL LCAVAudioPlay133(id self, SEL _cmd) {
    if (LCAudioDefocused133 && LCMicDemandActive == 0 && LCMicRelayEnabled()) {
        if (!LCMediaPausedByUs133(self)) {
            LCMediaNote133(self, 1.0f, YES, @"avaudio");
            LCMediaCapturePos133(self, @"avaudio");
        }
        return YES;
    }
    BOOL ok = lcOrigAVAudioPlay(self, _cmd);
    if (ok) LCMediaNote133(self, 1.0f, NO, @"avaudio");
    return ok;
}
static void LCAVAudioPause133(id self, SEL _cmd) {
    lcOrigAVAudioPause(self, _cmd);
    if (LCAudioDefocused133 && LCMicRelayEnabled()) {
        if (!LCMediaPausedByUs133(self) && !LCMediaState133(self, NO)) {
            LCMediaNote133(self, 1.0f, YES, @"avaudio");
            LCMediaCapturePos133(self, @"avaudio");
        }
        return;
    }
    LCMediaNote133(self, 0, NO, @"avaudio");
}
static void LCAVAudioStop133(id self, SEL _cmd) {
    lcOrigAVAudioStop(self, _cmd);
    LCMediaNote133(self, 0, NO, @"avaudio");
}
// mac149 CADisplayLink 登记:只在播放器全找不到时当冻结兜底(见 PauseAll)。
static id LCDisplayLinkCreate133(id self, SEL _cmd, id target, SEL sel) {
    id link = lcOrigDisplayLink133 ? lcOrigDisplayLink133(self, _cmd, target, sel) : nil;
    if (link) {
        @synchronized ([NSUserDefaults class]) {
            if (!LCDisplayLinks133)
                LCDisplayLinks133 = [NSMapTable mapTableWithKeyOptions:NSPointerFunctionsWeakMemory
                                                          valueOptions:NSPointerFunctionsStrongMemory];
            if (![LCDisplayLinks133 objectForKey:link])
                [LCDisplayLinks133 setObject:[NSMutableDictionary dictionaryWithDictionary:@{@"pausedByUs": @NO}]
                                      forKey:link];
        }
        if (LCMediaDisplayLinkFallback133 && LCAudioDefocused133 && LCMicDemandActive == 0) {
            ((CADisplayLink *)link).paused = YES;
            @synchronized ([NSUserDefaults class]) {
                [LCDisplayLinks133 objectForKey:link][@"pausedByUs"] = @YES;
            }
        }
    }
    return link;
}
// mac149 逮漏登记播放器:遍历客体 window 的 layer 树找 AVPlayerLayer 取 player
// (思路借 skwallace36/Pepper pausePlayersInLayer,自写实现)。主线程、限深限量防卡。
static void LCMediaCollectLayerPlayers133(CALayer *layer, int depth, int *visited,
                                          NSMutableArray *out, NSMutableSet *seen) {
    if (!layer || depth > 14 || *visited > 4000) return;
    (*visited)++;
    if ([layer isKindOfClass:[AVPlayerLayer class]]) {
        AVPlayer *pl = ((AVPlayerLayer *)layer).player;
        NSValue *key = pl ? [NSValue valueWithPointer:(__bridge void *)pl] : nil;
        if (pl && ![seen containsObject:key]) { [seen addObject:key]; [out addObject:pl]; }
    }
    for (CALayer *sub in layer.sublayers)
        LCMediaCollectLayerPlayers133(sub, depth + 1, visited, out, seen);
}
// mac149 失焦直达暂停拆两段:登记播放器同步先停(停声优先,不等主
// 线程排队);layer 遍历+displayLink 冻结主线程补做并单独记账。
// 上一轮 receipt->began 332/471/650ms 的延迟来自 dispatch 主队列+
// 假中断通知先行+遍历图层,本轮顺序全反过来。
static int LCMediaPauseAll133(void) {
    LCMediaLayerFound133 = 0;
    LCMediaDisplayLinksPaused133 = 0;
    LCMediaResumeDone133 = 0;
    int n = 0;
    NSArray *players = nil;
    @synchronized ([NSUserDefaults class]) {
        players = LCMediaPlayers133 ? [[LCMediaPlayers133 keyEnumerator] allObjects] : @[];
    }
    for (id player in players) {
        NSMutableDictionary *st = LCMediaState133(player, NO);
        if (!st) continue;
        NSString *kind = st[@"kind"];
        if ([kind isEqualToString:@"avaudio"]) {
            AVAudioPlayer *ap = (AVAudioPlayer *)player;
            if (ap.isPlaying) {
                LCMediaCapturePos133(player, kind);
                LCMediaNote133(player, 1.0f, YES, kind);
                LCMicAudioProbe130(@"mac149 audio media pause cls=%@ kind=avaudio rate=1.00 t=%.2f dur=%.2f src=registry pid=%d",
                                   NSStringFromClass([player class]), ap.currentTime, ap.duration, getpid());
                if (lcOrigAVAudioPause) lcOrigAVAudioPause(player, @selector(pause));
                n++;
            }
        } else {
            AVPlayer *vp = (AVPlayer *)player;
            float r = vp.rate;
            if (r > 0) {
                LCMediaCapturePos133(player, @"avplayer");
                LCMediaNote133(player, r, YES, @"avplayer");
                LCMicAudioProbe130(@"mac149 audio media pause cls=%@ kind=avplayer rate=%.2f t=%.2f src=registry pid=%d",
                                   NSStringFromClass([player class]), r,
                                   LCMediaPos133(player, @"avplayer"), getpid());
                if (lcOrigAVPlayerPause) lcOrigAVPlayerPause(player, @selector(pause));
                n++;
            }
        }
    }
    return n;
}
// 主线程补段:layer 树扫漏停未登记播放器 + displayLink 冻结(恒冻,
// 不再只在播放器全找不到时;画面暂停与声音暂停同等重要)。计数
// 对账:registered=pausedByUs+alreadyPaused+runningLeft,回前台只
// 恢复 pausedByUs,客体自己暂停的 alreadyPaused 绝不替它恢复。
static void LCMediaSweepAndFreeze134(void) {
    NSMutableArray *found = [NSMutableArray array];
    NSMutableSet *seen = [NSMutableSet set];
    int visited = 0;
    for (UIWindow *w in [UIApplication sharedApplication].windows)
        LCMediaCollectLayerPlayers133(w.layer, 0, &visited, found, seen);
    int layerPaused = 0;
    for (AVPlayer *vp in found) {
        if (vp.rate <= 0 || LCMediaPausedByUs133(vp)) continue;
        LCMediaLayerFound133++;
        LCMediaCapturePos133(vp, @"avplayer");
        LCMediaNote133(vp, vp.rate, YES, @"avplayer");
        LCMicAudioProbe130(@"mac149 audio media pause cls=%@ kind=avplayer rate=%.2f t=%.2f src=layer pid=%d",
                           NSStringFromClass([vp class]), vp.rate,
                           LCMediaPos133(vp, @"avplayer"), getpid());
        if (lcOrigAVPlayerPause) lcOrigAVPlayerPause(vp, @selector(pause));
        layerPaused++;
    }
    LCMediaDisplayLinkFallback133 = 1; // 失焦期新建 link 一并冻结登记
    NSArray *links = nil;
    @synchronized ([NSUserDefaults class]) {
        links = LCDisplayLinks133 ? [[LCDisplayLinks133 keyEnumerator] allObjects] : @[];
    }
    int dl = 0, already = 0;
    for (CADisplayLink *link in links) {
        NSMutableDictionary *st = nil;
        @synchronized ([NSUserDefaults class]) { st = [LCDisplayLinks133 objectForKey:link]; }
        if (link.isPaused) {
            if (![st[@"pausedByUs"] boolValue]) already++; // 客体自己停的,不算我们的
            continue;
        }
        link.paused = YES;
        @synchronized ([NSUserDefaults class]) { if (st) st[@"pausedByUs"] = @YES; }
        dl++;
    }
    LCMediaDisplayLinksPaused133 = dl;
    LCMicAudioProbe130(@"mac149 audio defocus sweep layerFound=%d layerPaused=%d visitedLayers=%d displayLinksPaused=%d displayLinksAlreadyPaused=%d displayLinksRegistered=%lu pid=%d",
                       LCMediaLayerFound133, layerPaused, visited, dl, already,
                       (unsigned long)links.count, getpid());
}
// 主线程:只恢复我们冻结的 displayLink;客体已自己恢复的清标记记账,
// 不重复动。返回实际恢复数。
static int LCMediaResumeDisplayLinks134(int *alreadyResumed) {
    LCMediaDisplayLinkFallback133 = 0;
    NSArray *links = nil;
    @synchronized ([NSUserDefaults class]) {
        links = LCDisplayLinks133 ? [[LCDisplayLinks133 keyEnumerator] allObjects] : @[];
    }
    int dl = 0, already = 0;
    for (CADisplayLink *link in links) {
        NSMutableDictionary *st = nil;
        @synchronized ([NSUserDefaults class]) { st = [LCDisplayLinks133 objectForKey:link]; }
        if (st && [st[@"pausedByUs"] boolValue]) {
            if (link.isPaused) { link.paused = NO; dl++; }
            else already++; // 客体自己已恢复
            @synchronized ([NSUserDefaults class]) { st[@"pausedByUs"] = @NO; }
        }
    }
    if (alreadyResumed) *alreadyResumed = already;
    return dl;
}
static int LCMediaResumeAll133(void) {
    if (LCMediaResumeDone133) { // 双重续播收敛:直达恢复只做一次
        LCMicAudioProbe130(@"mac149 audio media resume skipped duplicate resumePath=direct pid=%d", getpid());
        return 0;
    }
    LCMediaResumeDone133 = 1;
    int n = 0;
    NSArray *players = nil;
    @synchronized ([NSUserDefaults class]) {
        players = LCMediaPlayers133 ? [[LCMediaPlayers133 keyEnumerator] allObjects] : @[];
    }
    for (id player in players) {
        NSMutableDictionary *st = LCMediaState133(player, NO);
        if (!st || ![st[@"pausedByUs"] boolValue]) continue; // 用户自己暂停的绝不自动续
        float r = [st[@"rate"] floatValue]; if (r <= 0) r = 1.0f;
        double pos = st[@"pos"] ? [st[@"pos"] doubleValue] : -1;
        NSString *kind = st[@"kind"] ?: @"avplayer";
        if (r > 2.0f) // 异常 rate 只记账不钳制,防误伤用户倍速;带账下轮再定
            LCMicAudioProbe130(@"mac149 audio media resume rateAnomaly cls=%@ rate=%.2f pid=%d",
                               NSStringFromClass([player class]), r, getpid());
        if ([kind isEqualToString:@"avaudio"]) {
            AVAudioPlayer *ap = (AVAudioPlayer *)player;
            double cur = ap.currentTime;
            if (pos >= 0 && cur - pos > 0.5) {
                ap.currentTime = pos;
                LCMicAudioProbe130(@"mac149 audio media seekBack cls=%@ kind=avaudio from=%.2f to=%.2f pid=%d",
                                   NSStringFromClass([player class]), cur, pos, getpid());
            }
            LCMediaNote133(player, r, NO, kind);
            LCMicAudioProbe130(@"mac149 audio media resume cls=%@ kind=avaudio rate=%.2f t=%.2f dur=%.2f pid=%d",
                               NSStringFromClass([player class]), r, cur, ap.duration, getpid());
            if (lcOrigAVAudioPlay) lcOrigAVAudioPlay(player, @selector(play));
        } else {
            AVPlayer *vp = (AVPlayer *)player;
            if (vp.rate > 0) { // 客体已自己续上,不再叠一脚
                LCMicAudioProbe130(@"mac149 audio media resume skip alreadyPlaying cls=%@ rate=%.2f t=%.2f pid=%d",
                                   NSStringFromClass([player class]), vp.rate,
                                   LCMediaPos133(player, kind), getpid());
                LCMediaNote133(player, vp.rate, NO, kind);
                continue;
            }
            double cur = LCMediaPos133(player, kind);
            if (pos >= 0 && cur - pos > 0.5) { // 静默前进过:先 seek 回记录位置再续播,治追赶加速
                [vp seekToTime:CMTimeMakeWithSeconds(pos, 600)
               toleranceBefore:CMTimeMakeWithSeconds(0.05, 600)
                toleranceAfter:CMTimeMakeWithSeconds(0.05, 600)
             completionHandler:nil];
                LCMicAudioProbe130(@"mac149 audio media seekBack cls=%@ kind=avplayer from=%.2f to=%.2f pid=%d",
                                   NSStringFromClass([player class]), cur, pos, getpid());
            }
            LCMediaNote133(player, r, NO, kind);
            LCMicAudioProbe130(@"mac149 audio media resume cls=%@ kind=avplayer rate=%.2f t=%.2f pid=%d",
                               NSStringFromClass([player class]), r, cur, getpid());
            if (lcOrigAVPlayerSetRate) lcOrigAVPlayerSetRate(player, @selector(setRate:), r);
        }
        n++;
    }
    return n;
}

static volatile int LCAudioPostingFake133 = 0;
// mac149 假生命周期补发(全客体通杀,非抖音专属):mac134 实锤自定义
// 引擎输出端全在框架内,公开 AU/AQ/graph/engine/AVPlayer 登记全 0,
// 一刀落不到声音上;mac133 会话层 setActive:NO 能停声但是单向门。
// 原生 app 后台暂停靠的是生命周期通知,而前台钉把 scene 参数改回
// foreground、applicationState 掩成 active,客体压根收不到后台信。
// 本轮失焦时只补发原生顺序的生命周期(WillResignActive->
// DidEnterBackground,回前台 WillEnterForeground->DidBecomeActive,
// 含 scene 通知与 app/scene delegate 回调),让客体走自己的原生
// 暂停/恢复;画面钉不动,进程不真挂起。失焦期 applicationState/
// activationState 由 LivePlugIn 盾如实报 background(读同一失焦标志),
// 免得客体 handler 里查状态又当没事。真录音/通话 demand>0 在
// Apply 入口已豁免不补发;PiP 开宿主不广播失焦。直达停输出保留兜底。
static void LCAudioPostLifecycle136(BOOL background) {
    UIApplication *app = [UIApplication sharedApplication];
    id<UIApplicationDelegate> delegate = app.delegate;
    UIScene *scene = app.connectedScenes.anyObject;
    id<UISceneDelegate> sceneDelegate = scene.delegate;
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    if (background) {
        [nc postNotificationName:UIApplicationWillResignActiveNotification object:app];
        if (scene) [nc postNotificationName:UISceneWillDeactivateNotification object:scene];
        if ([delegate respondsToSelector:@selector(applicationWillResignActive:)])
            [delegate applicationWillResignActive:app];
        if (scene && [sceneDelegate respondsToSelector:@selector(sceneWillResignActive:)])
            [sceneDelegate sceneWillResignActive:scene];
        [nc postNotificationName:UIApplicationDidEnterBackgroundNotification object:app];
        if (scene) [nc postNotificationName:UISceneDidEnterBackgroundNotification object:scene];
        if ([delegate respondsToSelector:@selector(applicationDidEnterBackground:)])
            [delegate applicationDidEnterBackground:app];
        if (scene && [sceneDelegate respondsToSelector:@selector(sceneDidEnterBackground:)])
            [sceneDelegate sceneDidEnterBackground:scene];
    } else {
        [nc postNotificationName:UIApplicationWillEnterForegroundNotification object:app];
        if (scene) [nc postNotificationName:UISceneWillEnterForegroundNotification object:scene];
        if ([delegate respondsToSelector:@selector(applicationWillEnterForeground:)])
            [delegate applicationWillEnterForeground:app];
        if (scene && [sceneDelegate respondsToSelector:@selector(sceneWillEnterForeground:)])
            [sceneDelegate sceneWillEnterForeground:scene];
        [nc postNotificationName:UIApplicationDidBecomeActiveNotification object:app];
        if (scene) [nc postNotificationName:UISceneDidActivateNotification object:scene];
        if ([delegate respondsToSelector:@selector(applicationDidBecomeActive:)])
            [delegate applicationDidBecomeActive:app];
        if (scene && [sceneDelegate respondsToSelector:@selector(sceneDidBecomeActive:)])
            [sceneDelegate sceneDidBecomeActive:scene];
    }
    LCMicAudioProbe130(@"mac149 audio lifecycle posted background=%d scene=%d appDelegate=%d sceneDelegate=%d appState=%ld sceneState=%ld pid=%d",
                       background, scene != nil, delegate != nil,
                       sceneDelegate != nil, (long)app.applicationState,
                       scene ? (long)scene.activationState : -1L, getpid());
}
// mac149 路径探针:失焦时记已加载音频/播放相关镜像名(只记账不下刀),
// 定层引擎走哪家框架;上限 24 个防刷屏。
static void LCAudioLogImages136(void) {
    static volatile int logged136 = 0;
    if (logged136) return;
    logged136 = 1;
    NSMutableArray<NSString *> *hits = [NSMutableArray array];
    uint32_t n = _dyld_image_count();
    for (uint32_t i = 0; i < n && hits.count < 24; i++) {
        const char *path = _dyld_get_image_name(i);
        if (!path) continue;
        NSString *name = [[NSString stringWithUTF8String:path] lastPathComponent];
        NSString *low = name.lowercaseString;
        if ([low containsString:@"audio"] || [low containsString:@"player"] ||
            [low containsString:@"media"] || [low containsString:@"video"] ||
            [low containsString:@"ffmpeg"] || [low containsString:@"ijk"] ||
            [low containsString:@"ttplayer"] || [low containsString:@"avfoundation"] ||
            [low containsString:@"coreaudio"] || [low containsString:@"audiotoolbox"])
            [hits addObject:name];
    }
    LCMicAudioProbe130(@"mac149 audio images total=%u hits=%@ pid=%d",
                       n, [hits componentsJoinedByString:@","], getpid());
}
// mac149 同步停声:Darwin 回调里先停输出端+登记播放器再记账,假中断
// 通知与 layer 遍历/displayLink 冻结主线程补做。目标 receipt->began
// <50ms,began 账带 delayMs 实测。永不 setActive:NO(sessionOff=0);
// 回前台先 reactivate(会话从未关,只是保险)再原样恢复我们停的。
// mac149 真绑定去重:宿主/客体双侧停钉后真 scene 后台应自己触发
// 原生生命周期通知;真通知到了就不再假补发,防 handler 双跑。
// 真通知没到(0.6s窗)才假补发兜底,账里分清 real/fake。
static volatile int LCRealBgSeen136 = 0;
static volatile int LCRealFgSeen136 = 0;
static volatile int LCFakePosting136 = 0;
static void LCInstallRealLifecycleWatch136(void) {
    static dispatch_once_t once136;
    dispatch_once(&once136, ^{
        [[NSNotificationCenter defaultCenter]
            addObserverForName:UIApplicationDidEnterBackgroundNotification
            object:nil queue:[NSOperationQueue mainQueue]
            usingBlock:^(__unused NSNotification *note) {
                if (LCFakePosting136) return;
                LCRealBgSeen136 = 1;
                LCMicAudioProbe130(@"mac149 audio lifecycle real background pid=%d", getpid());
            }];
        [[NSNotificationCenter defaultCenter]
            addObserverForName:UIApplicationDidBecomeActiveNotification
            object:nil queue:[NSOperationQueue mainQueue]
            usingBlock:^(__unused NSNotification *note) {
                if (LCFakePosting136) return;
                LCRealFgSeen136 = 1;
                LCMicAudioProbe130(@"mac149 audio lifecycle real foreground pid=%d", getpid());
            }];
    });
}
// mac149 静挂降足:暂停已定版(mac149 真绑定)不动,只在失焦后做
// 外围加法——漏声窗二次压制 + malloc 已释放页归还系统(只还空页,
// 不清缓存不动状态,回前台恢复路径零改动)。自动暂停做成手动暂停
// 的安静样子:不重试、不刷屏、足迹往下走。
#include <malloc/malloc.h>
#include <mach/mach.h>
static double LCGuestFootprintMB149(void) {
    task_vm_info_data_t info; mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
    if (task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&info, &count) != KERN_SUCCESS) return -1;
    return info.phys_footprint / 1048576.0;
}
static void LCAudioDefocusApply133(BOOL defocus) {
    if (!LCMicRelayEnabled()) return;
    if (defocus && LCMicDemandActive > 0) {
        LCMicAudioProbe130(@"mac149 audio defocus skip true-demand demand=%d pid=%d",
                           LCMicDemandActive, getpid());
        return;
    }
    if (defocus == (LCAudioDefocused133 != 0)) return;
    double t0 = CACurrentMediaTime();
    LCAudioDefocused133 = defocus ? 1 : 0;
    if (defocus) {
        LCRenderMute134 = 1; // 先清零 render 回调,内部启动的 unit 也哑
        int auFound=0, auStopped=0, auReg=0, qFound=0, qPaused=0;
        int gStopped=0, eStopped=0, aaStopped=0, renderArmed=0;
        LCAudioUnitsPause134(&auFound, &auStopped, &auReg, &qFound, &qPaused,
                             &gStopped, &eStopped, &aaStopped, &renderArmed);
        int paused133 = LCMediaPauseAll133();
        double delayMs = (CACurrentMediaTime() - t0) * 1000.0;
        LCMicAudioProbe130(@"mac149 audio defocus receipt defocus=1 demand=%d pid=%d",
                           LCMicDemandActive, getpid());
        LCMicAudioProbe130(@"mac149 audio defocus began pid=%d cat=%@ mediaPaused=%d auFound=%d auStopped=%d auRegistered=%d queueFound=%d queuePaused=%d graphStopped=%d engineStopped=%d auAudioStopped=%d renderMuteArmed=%d sessionOff=0 delayMs=%.1f",
                           getpid(), [AVAudioSession sharedInstance].category,
                           paused133, auFound, auStopped, auReg, qFound, qPaused,
                           gStopped, eStopped, aaStopped, renderArmed, delayMs);
        LCRealBgSeen136 = 0; LCRealFgSeen136 = 0;
        LCInstallRealLifecycleWatch136();
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!LCAudioDefocused133) return; // 已回前台,别补假中断
            LCAudioLogImages136();
            // mac149 真后台通知0.6s内到就跳过假补发;没到才补。
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                if (!LCAudioDefocused133) return;
                if (LCRealBgSeen136) {
                    LCMicAudioProbe130(@"mac149 audio lifecycle fake skipped real-seen pid=%d", getpid());
                    return;
                }
                LCFakePosting136 = 1;
                LCAudioPostLifecycle136(YES);
                LCFakePosting136 = 0;
            });
            if (!LCAudioDefocused133) return;
            LCAudioPostingFake133 = 1;
            [[NSNotificationCenter defaultCenter]
                postNotificationName:AVAudioSessionInterruptionNotification
                object:[AVAudioSession sharedInstance]
                userInfo:@{AVAudioSessionInterruptionTypeKey:
                           @(AVAudioSessionInterruptionTypeBegan)}];
            LCAudioPostingFake133 = 0;
            LCMediaSweepAndFreeze134();
        });
        // mac149 漏声守卫:mac149 实测暂停后约0.6s 引擎内部延迟任务
        // 漏一截全音量原声。+0.45s 赶在漏声前二次压制(重发假中断
        // Began + 直达暂停登记面,全幂等);仍失焦且无真 demand 才跑,
        // 回前台自动作废,不碰会话不碰恢复路径。
        double defocusAt149 = CACurrentMediaTime();
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.45 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            if (!LCAudioDefocused133 || LCMicDemandActive > 0) return;
            LCAudioPostingFake133 = 1;
            [[NSNotificationCenter defaultCenter]
                postNotificationName:AVAudioSessionInterruptionNotification
                object:[AVAudioSession sharedInstance]
                userInfo:@{AVAudioSessionInterruptionTypeKey:
                           @(AVAudioSessionInterruptionTypeBegan)}];
            LCAudioPostingFake133 = 0;
            int auF=0, auS=0, auR=0, qF=0, qP=0, gS=0, eS=0, aaS=0, rA=0;
            LCAudioUnitsPause134(&auF, &auS, &auR, &qF, &qP, &gS, &eS, &aaS, &rA);
            int paused149 = LCMediaPauseAll133();
            LCMicAudioProbe130(@"mac149 audio leakGuard pid=%d atMs=%.0f mediaPaused=%d auStopped=%d queuePaused=%d graphStopped=%d engineStopped=%d guestMB=%.0f",
                               getpid(), (CACurrentMediaTime() - defocusAt149) * 1000.0,
                               paused149, auS, qP, gS, eS, LCGuestFootprintMB149());
        });
        // mac149 静挂降足:+1.2s 暂停落定后把 malloc 已释放的空页
        // 归还系统,降 phys_footprint 延缓 jetsam 回收。只还空页,
        // 不清客体缓存/状态;仍失焦才跑,回前台作废。
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)),
                       dispatch_get_global_queue(QOS_CLASS_BACKGROUND, 0), ^{
            if (!LCAudioDefocused133 || LCMicDemandActive > 0) return;
            double before149 = LCGuestFootprintMB149();
            size_t freed149 = malloc_zone_pressure_relief(NULL, 0);
            LCMicAudioProbe130(@"mac149 audio quietRelief pid=%d freedMB=%.1f guestMB=%.0f->%.0f",
                               getpid(), freed149 / 1048576.0,
                               before149, LCGuestFootprintMB149());
        });
    } else {
        LCRenderMute134 = 0;
        NSError *err133 = nil;
        BOOL ok133 = lcOrigSetActive
            ? lcOrigSetActive([AVAudioSession sharedInstance],
                              @selector(setActive:error:), YES, &err133)
            : NO;
        int auRes=0, qRes=0, gRes=0, eRes=0, aaRes=0;
        LCAudioUnitsResume134(&auRes, &qRes, &gRes, &eRes, &aaRes);
        int resumed133 = LCMediaResumeAll133();
        double delayMs = (CACurrentMediaTime() - t0) * 1000.0;
        LCMicAudioProbe130(@"mac149 audio defocus receipt defocus=0 demand=%d pid=%d",
                           LCMicDemandActive, getpid());
        dispatch_async(dispatch_get_main_queue(), ^{
            int alreadyDl = 0;
            int dl = LCMediaResumeDisplayLinks134(&alreadyDl);
            if (LCRealFgSeen136) {
                LCMicAudioProbe130(@"mac149 audio lifecycle fake skipped real-seen fg pid=%d", getpid());
            } else {
                LCFakePosting136 = 1;
                LCAudioPostLifecycle136(NO); // mac149 原生回前台恢复
                LCFakePosting136 = 0;
            }
            LCAudioPostingFake133 = 1;
            [[NSNotificationCenter defaultCenter]
                postNotificationName:AVAudioSessionInterruptionNotification
                object:[AVAudioSession sharedInstance]
                userInfo:@{AVAudioSessionInterruptionTypeKey:
                           @(AVAudioSessionInterruptionTypeEnded),
                           AVAudioSessionInterruptionOptionKey:
                           @(AVAudioSessionInterruptionOptionShouldResume)}];
            LCAudioPostingFake133 = 0;
            LCMicAudioProbe130(@"mac149 audio defocus ended resume pid=%d reactivate=%d err=%ld cat=%@ mediaResumed=%d auResumed=%d queueResumed=%d graphResumed=%d engineResumed=%d auAudioResumed=%d displayLinksResumed=%d displayLinksAlreadyResumed=%d sessionOff=0 delayMs=%.1f resumePath=direct",
                               getpid(), ok133, err133 ? (long)err133.code : 0L,
                               [AVAudioSession sharedInstance].category, resumed133,
                               auRes, qRes, gRes, eRes, aaRes, dl, alreadyDl, delayMs);
        });
    }
}
static void LCAudioFocusDarwin133(CFNotificationCenterRef center, void *observer,
                                  CFStringRef name, const void *object,
                                  CFDictionaryRef userInfo) {
    BOOL defocus = [LCBeautyDefaults() boolForKey:@"LCAudioDefocus133"];
    LCAudioDefocusApply133(defocus); // receipt 账在停声后补记,先停后记
}
// 真中断恢复(微信语音抢麦后):系统发 Ended+shouldResume 且宿主
// 在前台(未失焦)时,帮客体把会话真激活回来,保活资格随之回来,
// 不让它自己 100ms 重试。咱自己假发的 Ended 不重复处理。
static void LCAudioRealInterruption133(NSNotification *note) {
    if (LCAudioPostingFake133 || LCAudioDefocused133) return;
    NSNumber *type = note.userInfo[AVAudioSessionInterruptionTypeKey];
    NSNumber *opts = note.userInfo[AVAudioSessionInterruptionOptionKey];
    if (type.unsignedIntegerValue != AVAudioSessionInterruptionTypeEnded) return;
    BOOL shouldResume = (opts.unsignedIntegerValue &
                         AVAudioSessionInterruptionOptionShouldResume) != 0;
    LCMicAudioProbe130(@"mac149 audio real interruption ended shouldResume=%d pid=%d",
                       shouldResume, getpid());
    if (!shouldResume || !lcOrigSetActive) return;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (LCAudioDefocused133) return;
        NSError *err133 = nil;
        BOOL ok133 = lcOrigSetActive([AVAudioSession sharedInstance],
                                     @selector(setActive:error:), YES, &err133);
        LCMicAudioProbe130(@"mac149 audio real interruption reactivate ok=%d err=%ld pid=%d",
                           ok133, err133 ? (long)err133.code : 0L, getpid());
    });
}
// fake setActive 节流记账:同类 5 秒最多一行,带累计次数。
static void LCMicFakeLog133(NSString *what) {
    static NSTimeInterval lastAt133 = 0; static int suppressed133 = 0;
    NSTimeInterval now133 = [[NSDate date] timeIntervalSince1970];
    if (now133 - lastAt133 < 5.0) { suppressed133++; return; }
    LCMicProbeLog(@"%@ (suppressed=%d)", what, suppressed133);
    suppressed133 = 0; lastAt133 = now133;
}

// 麦克风代录 E2 转发（2026-12-24 爸爸优先音频）：开关 LCMicRelay 默认开全客体，显式关才停。
// 宿主主进程采音写 AppGroup 共享环形文件 mic-relay-ring.bin（头+float32 单声道），
// 客体假麦克风从环里读：AVAudioRecorder 收集后按客体 settings 编码写回它的文件，
// AudioQueue 输入队列用假队列按回调喂 PCM；通话 VoiceProcessing/AudioUnit
// 保存回调后假启动定时器喂环 PCM（mac7）。显式关开关全部直通原实现。
static volatile int LCMicHostBypassFlag = 0;
__attribute__((visibility("default"))) void LCMicSetHostBypass(int on) { LCMicHostBypassFlag = on; }
static BOOL LCMicRelayEnabled(void) { return !LCMicHostBypassFlag && NSUserDefaults.lcGuestAppId && LCMicRelaySwitch(); } // 宿主进程也加载 TweakLoader 时 interpose 不许假喂宿主自己
#define LC_MIC_RING_MAGIC 0x4C43524Du
typedef struct {
    uint32_t magic; uint32_t version; double sampleRate;
    uint32_t channels; uint32_t capacityFrames; uint64_t writeFrame;
    int32_t hostPid; uint32_t reserved; double startedAt;
} LCMicRingHeader;
static LCMicRingHeader *LCMicRingHdr = NULL;
static float *LCMicRingData = NULL;
static BOOL LCMicRingOpen(void) {
    if (LCMicRingHdr) return YES;
    NSString *gp = [NSUserDefaults lcAppGroupPath];
    if (!gp.length) return NO;
    NSString *path = [gp stringByAppendingPathComponent:@"mic-relay-ring.bin"];
    int fd = open(path.fileSystemRepresentation, O_RDONLY);
    if (fd < 0) return NO;
    struct stat st;
    if (fstat(fd, &st) != 0 || st.st_size < (off_t)sizeof(LCMicRingHeader)) { close(fd); return NO; }
    void *map = mmap(NULL, (size_t)st.st_size, PROT_READ, MAP_SHARED, fd, 0);
    close(fd);
    if (map == MAP_FAILED) return NO;
    LCMicRingHeader *hdr = (LCMicRingHeader *)map;
    if (hdr->magic != LC_MIC_RING_MAGIC || hdr->capacityFrames == 0 ||
        st.st_size < (off_t)(sizeof(LCMicRingHeader) + hdr->capacityFrames * sizeof(float))) {
        munmap(map, (size_t)st.st_size); return NO;
    }
    LCMicRingHdr = hdr;
    LCMicRingData = (float *)((char *)map + sizeof(LCMicRingHeader));
    LCMicProbeLog(@"mic relay ring open sr=%.0f cap=%u write=%llu hostPid=%d",
                  hdr->sampleRate, hdr->capacityFrames,
                  (unsigned long long)hdr->writeFrame, hdr->hostPid);
    return YES;
}
static uint64_t LCMicRingWriteFrame(void) {
    if (!LCMicRingOpen()) return 0;
    return __atomic_load_n(&LCMicRingHdr->writeFrame, __ATOMIC_ACQUIRE);
}
static double LCMicRingSampleRate(void) {
    return LCMicRingOpen() ? LCMicRingHdr->sampleRate : 48000.0;
}
// 读头留 250ms 缓冲垫：贴写头读必然周期性欠载、零填充切碎人声（2026-12-25）。
static double LCMicRingPadPos(void) {
    double w = (double)LCMicRingWriteFrame();
    double pad = LCMicRingSampleRate() * 0.25;
    return w > pad ? w - pad : 0;
}
static void LCMicLogRMS(const char *where, const float *v, NSUInteger n, NSUInteger count) {
    static NSTimeInterval last = 0; NSTimeInterval now = [NSDate date].timeIntervalSince1970;
    if (now - last < 1.0 || n == 0) return; last = now;
    double sum = 0, peak = 0;
    for (NSUInteger i = 0; i < n; i++) { sum += (double)v[i]*v[i]; if (fabs(v[i]) > peak) peak = fabs(v[i]); }
    LCMicProbeLog(@"mic relay %s rms=%.4f peak=%.4f done=%lu/%lu", where,
                  sqrt(sum / n), peak, (unsigned long)n, (unsigned long)count);
}
// 从环里按目标采样率读 count 帧单声道 float 到 out，readPos 以宿主帧计推进；
// 数据不够的尾巴填 0 且 readPos 只推进到已有数据末尾（不虚报进度）。
static NSUInteger LCMicRingRead(double *readPos, float *out, NSUInteger count, double outSR) {
    static NSTimeInterval lastDemand = 0; NSTimeInterval nowD = CACurrentMediaTime();
    if (nowD - lastDemand > 1.0) { lastDemand = nowD; LCMicDemandTouch(NULL); } // 录音/通话持续续心跳
    memset(out, 0, count * sizeof(float));
    if (!LCMicRingOpen() || count == 0) return 0;
    uint64_t write = LCMicRingWriteFrame();
    double hostSR = LCMicRingHdr->sampleRate > 0 ? LCMicRingHdr->sampleRate : 48000.0;
    uint32_t cap = LCMicRingHdr->capacityFrames;
    if (*readPos > (double)write || *readPos < (double)write - (double)cap)
        *readPos = (double)write; // 宿主重启/落后整圈：对齐到最新，不读旧声
    double step = hostSR / (outSR > 0 ? outSR : hostSR);
    NSUInteger done = 0;
    for (NSUInteger i = 0; i < count; i++) {
        double pos = *readPos + i * step;
        if (pos + 1.0 >= (double)write) break;
        uint64_t idx = (uint64_t)pos;
        double frac = pos - (double)idx;
        float a = LCMicRingData[idx % cap];
        float b = LCMicRingData[(idx + 1) % cap];
        out[i] = (float)(a + (b - a) * frac);
        done = i + 1;
    }
    *readPos += done * step;
    return done;
}
// 收集型读取（AVAudioRecorder 用）：把环里新到的宿主原始采样追加进 data。
static NSUInteger LCMicRingCollect(double *readPos, NSMutableData *data, double *outRMS) {
    if (!LCMicRingOpen()) return 0;
    uint64_t write = LCMicRingWriteFrame();
    uint32_t cap = LCMicRingHdr->capacityFrames;
    if (*readPos > (double)write || *readPos < (double)write - (double)cap)
        *readPos = (double)write;
    uint64_t from = (uint64_t)*readPos;
    if (write <= from) return 0;
    uint64_t n = write - from;
    NSUInteger oldLen = data.length;
    [data increaseLengthBy:(NSUInteger)(n * sizeof(float))];
    float *dst = (float *)((char *)data.mutableBytes + oldLen);
    double sum = 0;
    for (uint64_t i = 0; i < n; i++) {
        float v = LCMicRingData[(from + i) % cap];
        dst[i] = v; sum += (double)v * v;
    }
    *readPos = (double)write;
    if (outRMS) *outRMS = sqrt(sum / (double)n);
    return (NSUInteger)n;
}

// 假 AudioQueue 输入队列：客体用 AudioQueue 录语音（常见于自带编码的社交软件）时，
// 不建真队列（扩展里必失败），建假队列按原回调节奏喂宿主 PCM，客体编码逻辑不变。
#define LC_MIC_FAKE_QUEUE_MAGIC 0x4C434651u
typedef struct {
    uint32_t magic;
    AudioStreamBasicDescription fmt;
    AudioQueueInputCallback cb;
    void *ud;
    CFRunLoopRef runLoop;
    BOOL running;
    NSMutableArray *buffers;      // NSValue(AudioQueueBufferRef) 待填
    dispatch_source_t timer;
    double readPos;
    uint64_t deliveredFrames;
    void (^dispatchBlock)(AudioQueueRef, AudioQueueBufferRef);
} LCMicFakeQueue;
static BOOL LCMicIsFakeQueue(AudioQueueRef q) {
    return q && NSUserDefaults.lcGuestAppId && ((LCMicFakeQueue *)q)->magic == LC_MIC_FAKE_QUEUE_MAGIC;
}
static void LCMicFakeQueueFill(LCMicFakeQueue *fq) {
    if (!fq->running) return;
    NSUInteger snapshot = MIN((NSUInteger)1, fq->buffers.count); // 每 tick 至多一个 buffer，按时长 pacing
    double outSR = fq->fmt.mSampleRate > 0 ? fq->fmt.mSampleRate : 48000.0;
    NSUInteger ch = fq->fmt.mChannelsPerFrame ? fq->fmt.mChannelsPerFrame : 1;
    BOOL isFloat = (fq->fmt.mFormatFlags & kAudioFormatFlagIsFloat) != 0;
    NSUInteger bits = fq->fmt.mBitsPerChannel ? fq->fmt.mBitsPerChannel : 16;
    NSUInteger bytesPerFrame = fq->fmt.mBytesPerFrame;
    if (!bytesPerFrame) bytesPerFrame = ch * ((bits + 7) / 8);
    for (NSUInteger s = 0; s < snapshot; s++) {
        AudioQueueBufferRef buf = NULL;
        @synchronized (fq->buffers) {
            if (!fq->buffers.count) break;
            buf = (AudioQueueBufferRef)[fq->buffers[0] pointerValue];
            [fq->buffers removeObjectAtIndex:0];
        }
        NSUInteger frames = bytesPerFrame ? buf->mAudioDataBytesCapacity / bytesPerFrame : 0;
        if (frames == 0) continue;
        float *mono = malloc(frames * sizeof(float));
        NSUInteger done = LCMicRingRead(&fq->readPos, mono, frames, outSR);
        LCMicLogRMS("aq", mono, done, frames);
        if (done < frames) { free(mono); @synchronized (fq->buffers) { [fq->buffers insertObject:[NSValue valueWithPointer:buf] atIndex:0]; } return; }
        uint8_t *dst = (uint8_t *)buf->mAudioData;
        memset(dst, 0, buf->mAudioDataBytesCapacity); // 未覆盖格式绝不交付未初始化内存
        BOOL bigEndian = (fq->fmt.mFormatFlags & kAudioFormatFlagIsBigEndian) != 0;
        BOOL planar = (fq->fmt.mFormatFlags & kAudioFormatFlagIsNonInterleaved) != 0 && ch > 1;
        NSUInteger sampleBytes = bytesPerFrame / ch;
        for (NSUInteger i = 0; i < frames; i++) {
            for (NSUInteger c = 0; c < ch; c++) {
                uint8_t *p = planar ? dst + (c * frames + i) * sampleBytes
                                    : dst + i * bytesPerFrame + c * sampleBytes;
                if (isFloat && bits == 32) {
                    float v = mono[i]; uint32_t u; memcpy(&u,&v,4);
                    if (bigEndian) u = CFSwapInt32HostToBig(u); memcpy(p, &u, 4);
                } else if (bits == 16) {
                    float v = MAX(-1.0f, MIN(1.0f, mono[i]));
                    int16_t s16 = (int16_t)(v * 32767.0f);
                    if (bigEndian) s16 = (int16_t)CFSwapInt16HostToBig((uint16_t)s16);
                    memcpy(p, &s16, 2);
                } else if (bits == 8) {
                    float v = MAX(-1.0f, MIN(1.0f, mono[i]));
                    p[0] = (uint8_t)((v + 1.0f) * 127.5f);
                } else if (bits == 32) {
                    float v = MAX(-1.0f, MIN(1.0f, mono[i]));
                    int32_t s32 = (int32_t)(v * 2147483647.0f); memcpy(p, &s32, 4);
                }
            }
        }
        free(mono);
        buf->mAudioDataByteSize = (UInt32)(frames * bytesPerFrame);
        buf->mPacketDescriptionCount = 0;
        fq->deliveredFrames += frames;
        AudioQueueRef q = (AudioQueueRef)fq;
        if (fq->dispatchBlock) {
            void (^blk)(AudioQueueRef, AudioQueueBufferRef) = fq->dispatchBlock;
            dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ blk(q, buf); });
        } else if (fq->cb) {
            AudioQueueInputCallback cb = fq->cb; void *ud = fq->ud;
            if (fq->runLoop) {
                CFRunLoopPerformBlock(fq->runLoop, kCFRunLoopCommonModes, ^{ cb(ud, q, buf, NULL, 0, NULL); });
                CFRunLoopWakeUp(fq->runLoop);
            } else {
                cb(ud, q, buf, NULL, 0, NULL);
            }
        }
    }
}
static LCMicFakeQueue *LCMicFakeQueueCreate(const AudioStreamBasicDescription *fmt,
                                            AudioQueueInputCallback cb, void *ud, CFRunLoopRef rl) {
    LCMicFakeQueue *fq = calloc(1, sizeof(LCMicFakeQueue));
    fq->magic = LC_MIC_FAKE_QUEUE_MAGIC;
    if (fmt) fq->fmt = *fmt;
    fq->cb = cb; fq->ud = ud; fq->runLoop = rl;
    fq->buffers = [NSMutableArray array];
    fq->readPos = LCMicRingPadPos();
    LCMicProbeLog(@"mic relay fake AudioQueue created sr=%.0f fmt=%@ ch=%u bits=%u ringWrite=%llu",
                  fq->fmt.mSampleRate, LCMicFourCC(fq->fmt.mFormatID),
                  (unsigned)fq->fmt.mChannelsPerFrame, (unsigned)fq->fmt.mBitsPerChannel,
                  (unsigned long long)LCMicRingWriteFrame());
    return fq;
}
static void LCMicFakeQueueStartTimer(LCMicFakeQueue *fq) {
    if (fq->timer) return;
    fq->timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0,
                                       dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0));
    dispatch_source_set_timer(fq->timer, dispatch_time(DISPATCH_TIME_NOW, 0),
                              5 * NSEC_PER_MSEC, 2 * NSEC_PER_MSEC);
    dispatch_source_set_event_handler(fq->timer, ^{ LCMicFakeQueueFill(fq); });
    dispatch_resume(fq->timer);
}

// 假 AVAudioRecorder：record 不碰真麦克风，定时从环里收集宿主 PCM；
// stop 时按客体 init 的 settings（格式/采样率/声道）编码写回客体自己的文件 URL，
// 再回调 delegate，客体后续上传逻辑不变。
static char kLCMicRecorderState;
static NSMutableDictionary *LCMicRecorderState(id rec, BOOL create) {
    NSMutableDictionary *st = objc_getAssociatedObject(rec, &kLCMicRecorderState);
    if (!st && create) {
        st = [NSMutableDictionary dictionary];
        st[@"data"] = [NSMutableData data];
        st[@"recording"] = @NO; st[@"paused"] = @NO;
        st[@"accumulated"] = @0.0; st[@"rms"] = @0.0; st[@"peak"] = @0.0;
        objc_setAssociatedObject(rec, &kLCMicRecorderState, st, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return st;
}
static void LCMicRecorderCollect(id rec) {
    NSMutableDictionary *st = LCMicRecorderState(rec, NO);
    if (!st || ![st[@"recording"] boolValue] || [st[@"paused"] boolValue]) return;
    LCMicDemandTouch(NULL); // mac10:Collect 不走 RingRead,自己续心跳(内部 0.4s 节流)
    double readPos = [st[@"readPos"] doubleValue];
    double rms = 0;
    NSUInteger n = LCMicRingCollect(&readPos, st[@"data"], &rms);
    st[@"readPos"] = @(readPos);
    if (n) {
        st[@"rms"] = @(rms);
        if (rms > [st[@"peak"] doubleValue]) st[@"peak"] = @(rms);
    }
}
static BOOL LCMicRecorderStartFake(id rec, NSTimeInterval maxDuration) {
    NSMutableDictionary *st = LCMicRecorderState(rec, YES);
    if ([st[@"recording"] boolValue] && [st[@"paused"] boolValue]) {
        st[@"paused"] = @NO; st[@"startedAt"] = [NSDate date];
        st[@"readPos"] = @((double)LCMicRingWriteFrame());
        if (![st[@"demandHeld"] boolValue]) { st[@"demandHeld"] = @YES; LCMicDemandAcquire("recorder-resume"); }
        LCMicProbeLog(@"mic relay recorder resume");
        return YES;
    }
    st[@"data"] = [NSMutableData data];
    st[@"recording"] = @YES; st[@"paused"] = @NO;
    st[@"accumulated"] = @0.0; st[@"rms"] = @0.0; st[@"peak"] = @0.0;
    st[@"startedAt"] = [NSDate date];
    LCMicDemandTouch("recorder-start-early");
    st[@"readPos"] = @((double)LCMicRingWriteFrame()); // 不读旧环垫，宿主新采才算
    st[@"hostSR"] = @(LCMicRingSampleRate());
    dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0,
                                                     dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0));
    dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, 0),
                              50 * NSEC_PER_MSEC, 10 * NSEC_PER_MSEC);
    __weak id weakRec = rec;
    dispatch_source_set_event_handler(timer, ^{ LCMicRecorderCollect(weakRec); });
    dispatch_resume(timer);
    st[@"timer"] = timer;
    if (![st[@"demandHeld"] boolValue]) { st[@"demandHeld"] = @YES; LCMicDemandAcquire("recorder-start"); }
    LCMicProbeLog(@"mic relay recorder start url=%@ settings=%@ ringWrite=%llu",
                  ((AVAudioRecorder *)rec).url.lastPathComponent,
                  ((AVAudioRecorder *)rec).settings,
                  (unsigned long long)LCMicRingWriteFrame());
    if (maxDuration > 0) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(maxDuration * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            NSMutableDictionary *s2 = LCMicRecorderState(weakRec, NO);
            if (s2 && [s2[@"recording"] boolValue]) [(AVAudioRecorder *)weakRec stop];
        });
    }
    return YES;
}
static BOOL LCMicRecorderEncode(id rec) {
    NSMutableDictionary *st = LCMicRecorderState(rec, NO);
    AVAudioRecorder *r = (AVAudioRecorder *)rec;
    NSMutableData *data = st[@"data"];
    double elapsed = st[@"startedAt"] ? -[st[@"startedAt"] timeIntervalSinceNow] : 0;
    double hostSR0 = [st[@"hostSR"] doubleValue] > 0 ? [st[@"hostSR"] doubleValue] : 48000.0;
    NSUInteger wantFrames = (NSUInteger)(elapsed * hostSR0);
    if (data.length / sizeof(float) < wantFrames)
        [data increaseLengthBy:(wantFrames - data.length / sizeof(float)) * sizeof(float)]; // 宿主启动延迟垫静音，时长不缩水
    double hostSR = [st[@"hostSR"] doubleValue] > 0 ? [st[@"hostSR"] doubleValue] : 48000.0;
    NSUInteger hostFrames = data.length / sizeof(float);
    NSDictionary *settings = st[@"settings"] ?: r.settings;
    NSMutableDictionary *fileSettings = [NSMutableDictionary dictionary];
    if (settings[AVFormatIDKey]) fileSettings[AVFormatIDKey] = settings[AVFormatIDKey];
    if (settings[AVSampleRateKey]) fileSettings[AVSampleRateKey] = settings[AVSampleRateKey];
    if (settings[AVNumberOfChannelsKey]) fileSettings[AVNumberOfChannelsKey] = settings[AVNumberOfChannelsKey];
    if (settings[AVEncoderAudioQualityKey]) fileSettings[AVEncoderAudioQualityKey] = settings[AVEncoderAudioQualityKey];
    if (settings[AVEncoderBitRateKey]) fileSettings[AVEncoderBitRateKey] = settings[AVEncoderBitRateKey];
    if (settings[AVLinearPCMBitDepthKey]) fileSettings[AVLinearPCMBitDepthKey] = settings[AVLinearPCMBitDepthKey];
    if (settings[AVLinearPCMIsFloatKey]) fileSettings[AVLinearPCMIsFloatKey] = settings[AVLinearPCMIsFloatKey];
    if (settings[AVLinearPCMIsBigEndianKey]) fileSettings[AVLinearPCMIsBigEndianKey] = settings[AVLinearPCMIsBigEndianKey];
    if (!fileSettings[AVFormatIDKey]) fileSettings[AVFormatIDKey] = @(kAudioFormatMPEG4AAC);
    if (!fileSettings[AVSampleRateKey]) fileSettings[AVSampleRateKey] = @(hostSR);
    if (!fileSettings[AVNumberOfChannelsKey]) fileSettings[AVNumberOfChannelsKey] = @1;
    if (!fileSettings[AVEncoderAudioQualityKey] && settings[@"AVEncoderQualityKey"])
        fileSettings[AVEncoderAudioQualityKey] = settings[@"AVEncoderQualityKey"];
    if ([fileSettings[AVFormatIDKey] unsignedIntValue] == kAudioFormatLinearPCM) {
        if (!fileSettings[AVLinearPCMBitDepthKey]) fileSettings[AVLinearPCMBitDepthKey] = @16;
        if (!fileSettings[AVLinearPCMIsFloatKey]) fileSettings[AVLinearPCMIsFloatKey] = @NO;
        if (!fileSettings[AVLinearPCMIsBigEndianKey]) fileSettings[AVLinearPCMIsBigEndianKey] = @NO;
    }
    [[NSFileManager defaultManager] createDirectoryAtPath:r.url.URLByDeletingLastPathComponent.path
                              withIntermediateDirectories:YES attributes:nil error:nil];
    [[NSFileManager defaultManager] removeItemAtURL:r.url error:nil];
    NSError *err = nil;
    AVAudioFile *file = [[AVAudioFile alloc] initForWriting:r.url settings:fileSettings error:&err];
    if (!file) {
        LCMicProbeLog(@"mic relay recorder encode open fail fmt=%@ err=%ld %@",
                      LCMicFourCC([fileSettings[AVFormatIDKey] unsignedIntValue]),
                      (long)err.code, err.localizedDescription);
        return NO;
    }
    AVAudioFormat *proc = file.processingFormat;
    double outSR = proc.sampleRate > 0 ? proc.sampleRate : hostSR;
    NSUInteger outFrames = (NSUInteger)(hostFrames * outSR / hostSR);
    const float *src = (const float *)data.bytes;
    NSUInteger written = 0;
    while (written < outFrames) {
        NSUInteger chunk = MIN((NSUInteger)4096, outFrames - written);
        AVAudioPCMBuffer *buf = [[AVAudioPCMBuffer alloc] initWithPCMFormat:proc
                                                              frameCapacity:(AVAudioFrameCount)chunk];
        buf.frameLength = (AVAudioFrameCount)chunk;
        for (NSUInteger i = 0; i < chunk; i++) {
            double pos = (written + i) * hostSR / outSR;
            NSUInteger idx = (NSUInteger)pos;
            float v = idx < hostFrames ? src[idx] : 0;
            if (idx + 1 < hostFrames) {
                double frac = pos - idx;
                v = (float)(src[idx] + (src[idx + 1] - src[idx]) * frac);
            }
            for (NSUInteger c = 0; c < proc.channelCount; c++)
                if (buf.floatChannelData) buf.floatChannelData[c][i] = v;
        }
        if (![file writeFromBuffer:buf error:&err]) {
            LCMicProbeLog(@"mic relay recorder encode write fail err=%ld %@", (long)err.code, err.localizedDescription);
            return NO;
        }
        written += chunk;
    }
    file = nil; // 关闭落盘
    unsigned long long size = [[[NSFileManager defaultManager] attributesOfItemAtPath:r.url.path error:nil] fileSize];
    double encRMS = 0, encPeak = 0; NSUInteger encZeros = 0;
    for (NSUInteger i = 0; i < hostFrames; i++) { double v = src[i]; encRMS += v * v; if (fabs(v) > encPeak) encPeak = fabs(v); if (v == 0) encZeros++; }
    if (hostFrames) encRMS = sqrt(encRMS / hostFrames);
    LCMicProbeLog(@"mic relay recorder encoded hostFrames=%lu outSR=%.0f ch=%u fmt=%@ bytes=%llu dur=%.2fs rms=%.4f peak=%.4f zero=%.2f",
                  (unsigned long)hostFrames, outSR, (unsigned)proc.channelCount,
                  LCMicFourCC([fileSettings[AVFormatIDKey] unsignedIntValue]), size,
                  hostFrames / hostSR, encRMS, encPeak, hostFrames ? (double)encZeros / hostFrames : 0);
    return size > 0;
}
static void LCMicRecorderStopFake(id rec) {
    NSMutableDictionary *st = LCMicRecorderState(rec, NO);
    if (!st || ![st[@"recording"] boolValue]) return;
    LCMicRecorderCollect(rec);
    st[@"recording"] = @NO;
    if ([st[@"demandHeld"] boolValue]) { st[@"demandHeld"] = @NO; LCMicDemandRelease("recorder-stop"); } // mac10 松开即写停,宿主灭橙灯
    dispatch_source_t timer = st[@"timer"];
    if (timer) { dispatch_source_cancel(timer); [st removeObjectForKey:@"timer"]; }
    BOOL ok = LCMicRecorderEncode(rec);
    id<AVAudioRecorderDelegate> delegate = ((AVAudioRecorder *)rec).delegate;
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([delegate respondsToSelector:@selector(audioRecorderDidFinishRecording:successfully:)])
            [delegate audioRecorderDidFinishRecording:(AVAudioRecorder *)rec successfully:ok];
    });
}

// C 层 interpose：AudioQueue/AudioUnit 无 ObjC 入口，只能在扩展主二进制
// __DATA,__interpose 截。开关关时直通原函数，零行为改变。
typedef OSStatus (*LCAQNewInputFn)(const AudioStreamBasicDescription *, AudioQueueInputCallback, void *, CFRunLoopRef, CFStringRef, UInt32, AudioQueueRef *);
typedef OSStatus (*LCAQStartFn)(AudioQueueRef, const AudioTimeStamp *);
typedef OSStatus (*LCACINewFn)(AudioComponent, AudioComponentInstance *);
typedef OSStatus (*LCAUInitFn)(AudioUnit);
typedef OSStatus (*LCAUSetPropFn)(AudioUnit, AudioUnitPropertyID, AudioUnitScope, AudioUnitElement, const void *, UInt32);
static OSStatus LCMicAQNewInput(const AudioStreamBasicDescription *fmt, AudioQueueInputCallback cb, void *ud, CFRunLoopRef rl, CFStringRef mode, UInt32 flags, AudioQueueRef *out) {
    if (LCMicRelayEnabled() && out) {
        *out = (AudioQueueRef)LCMicFakeQueueCreate(fmt, cb, ud, rl);
        return noErr;
    }
    LCAQNewInputFn orig = (LCAQNewInputFn)dlsym(RTLD_NEXT, "AudioQueueNewInput");
    OSStatus st = orig(fmt, cb, ud, rl, mode, flags, out);
    if (fmt) LCMicProbeLog(@"AudioQueueNewInput sr=%.0f fmt=%@ ch=%u bits=%u -> %d",
                           fmt->mSampleRate, LCMicFourCC(fmt->mFormatID),
                           (unsigned)fmt->mChannelsPerFrame, (unsigned)fmt->mBitsPerChannel, (int)st);
    return st;
}
static NSMutableDictionary *LCOutQueueEntry134(AudioQueueRef q, BOOL create);
static OSStatus LCMicAQStart(AudioQueueRef q, const AudioTimeStamp *ts) {
    if (LCMicIsFakeQueue(q)) {
        LCMicFakeQueue *fq = (LCMicFakeQueue *)q;
        if (!fq->running) { fq->running = YES; LCMicDemandAcquire("aq-start"); }
        fq->readPos = LCMicRingPadPos();
        LCMicFakeQueueStartTimer(fq);
        LCMicProbeLog(@"mic relay fake AudioQueueStart ringWrite=%llu buffers=%lu",
                      (unsigned long long)LCMicRingWriteFrame(), (unsigned long)fq->buffers.count);
        return noErr;
    }
    NSMutableDictionary *qe134 = LCOutQueueEntry134(q, NO);
    if (qe134 && LCAudioDefocused133 && LCMicDemandActive == 0 &&
        LCMicRelayEnabled() && !LCAudioUnitsApplying134) {
        qe134[@"pausedByUs"] = @YES; // 失焦期启动抑制,回前台替它启动
        LCMicAudioProbe130(@"mac149 audio queue start suppressed defocused pid=%d", getpid());
        return noErr;
    }
    LCAQStartFn orig = (LCAQStartFn)dlsym(RTLD_NEXT, "AudioQueueStart");
    OSStatus st = orig(q, ts);
    if (qe134 && st == noErr) { qe134[@"running"] = @YES; qe134[@"pausedByUs"] = @NO; }
    LCMicProbeLog(@"AudioQueueStart -> %d", (int)st);
    return st;
}

#include <mach/mach_time.h>
// ===== 通话链 AudioUnit/VoiceProcessing 假喂（mac7）=====
// 保存 SetInputCallback/SetRenderCallback/StreamFormat；relay 开且为
// VoiceProcessingIO/RemoteIO 或已设 input callback 的 unit：
// AudioOutputUnitStart 不调原实现（真 unit 在扩展里采不到音还会与定时器
// 双路回调），假成功后 10ms 定时器以环 PCM 调 input callback（ioData 按
// 麦克风 StreamFormat 转换填充），回调内客体调 AudioUnitRender(bus1)
// 则填同一帧 pending PCM，不重复消费环。render callback 同 tick 先驱动
// （扬声器数据丢弃，只保证客体播放管线不堵；远端声音不经此 unit 出声）。
static NSMutableDictionary *LCMicAUUnits(void) {
    static NSMutableDictionary *d; static dispatch_once_t o;
    dispatch_once(&o, ^{ d = [NSMutableDictionary dictionary]; }); return d;
}
static NSMutableDictionary *LCMicAUEntry(AudioUnit unit, BOOL create) {
    if (!unit) return nil;
    NSValue *k = [NSValue valueWithPointer:(void *)unit];
    @synchronized (LCMicAUUnits()) {
        NSMutableDictionary *e = LCMicAUUnits()[k];
        if (!e && create) {
            e = [NSMutableDictionary dictionary];
            e[@"formats"] = [NSMutableDictionary dictionary];
            e[@"readPos"] = @0.0; e[@"sampleTime"] = @0.0; e[@"fed"] = @0ULL;
            LCMicAUUnits()[k] = e;
        }
        return e;
    }
}
static BOOL LCMicAUIsCall(NSMutableDictionary *e) {
    if (!e) return NO;
    OSType sub = [e[@"subtype"] unsignedIntValue];
    return sub == kAudioUnitSubType_VoiceProcessingIO ||
           sub == kAudioUnitSubType_RemoteIO || e[@"inputProc"] != nil;
}
// mac149 输出端登记:输出 AudioQueue / AUGraph 以前没钩,自定义引擎
// 走这两条时完全看不见。只登记真输出队列(输入假队列不进表)。
static NSMutableDictionary *LCOutQueues134(void) {
    static NSMutableDictionary *d; static dispatch_once_t o;
    dispatch_once(&o, ^{ d = [NSMutableDictionary dictionary]; }); return d;
}
static NSMutableDictionary *LCOutQueueEntry134(AudioQueueRef q, BOOL create) {
    if (!q) return nil;
    NSValue *k = [NSValue valueWithPointer:(void *)q];
    @synchronized (LCOutQueues134()) {
        NSMutableDictionary *e = LCOutQueues134()[k];
        if (!e && create) { e = [NSMutableDictionary dictionary]; LCOutQueues134()[k] = e; }
        return e;
    }
}
static NSMutableDictionary *LCAUGraphs134(void) {
    static NSMutableDictionary *d; static dispatch_once_t o;
    dispatch_once(&o, ^{ d = [NSMutableDictionary dictionary]; }); return d;
}
static NSMutableDictionary *LCAUGraphEntry134(void *g, BOOL create) {
    if (!g) return nil;
    NSValue *k = [NSValue valueWithPointer:g];
    @synchronized (LCAUGraphs134()) {
        NSMutableDictionary *e = LCAUGraphs134()[k];
        if (!e && create) { e = [NSMutableDictionary dictionary]; LCAUGraphs134()[k] = e; }
        return e;
    }
}
// render callback 包裹:失焦期清零缓冲(可逆静音,时钟照走但 displayLink
// 已冻画面;AU 能停的优先停,清零兜内部启动/图内 unit)。只包客体经
// AudioUnitSetProperty 设置的 render callback,原 proc/refCon 原样转发。
typedef struct {
    AURenderCallback proc;
    void *refCon;
} LCRenderWrap134;
static OSStatus LCRenderTrampoline134(void *inRefCon,
                                      AudioUnitRenderActionFlags *ioActionFlags,
                                      const AudioTimeStamp *inTimeStamp,
                                      UInt32 inBusNumber, UInt32 inNumberFrames,
                                      AudioBufferList *ioData) {
    LCRenderWrap134 *w = (LCRenderWrap134 *)inRefCon;
    if (!w || !w->proc) return noErr;
    OSStatus st = w->proc(w->refCon, ioActionFlags, inTimeStamp,
                          inBusNumber, inNumberFrames, ioData);
    if (LCRenderMute134 && LCMicDemandActive == 0 && ioData) {
        for (UInt32 i = 0; i < ioData->mNumberBuffers; i++)
            if (ioData->mBuffers[i].mData)
                memset(ioData->mBuffers[i].mData, 0,
                       ioData->mBuffers[i].mDataByteSize);
        if (ioActionFlags) *ioActionFlags |= kAudioUnitRenderAction_OutputIsSilence;
    }
    return st;
}
typedef OSStatus (*LCAUGraphFn134)(void *);
typedef OSStatus (*LCAUGetPropFn)(AudioUnit, AudioUnitPropertyID, AudioUnitScope, AudioUnitElement, void *, UInt32 *);
typedef OSStatus (*LCAQSimpleFn)(AudioQueueRef);
static void LCAudioUnitsPause134(int *auFound, int *auStopped, int *auRegistered,
                                 int *queueFound, int *queuePaused,
                                 int *graphStopped, int *engineStopped,
                                 int *auAudioStopped, int *renderArmed) {
    *auFound = *auStopped = *auRegistered = *queueFound = *queuePaused = 0;
    *graphStopped = *engineStopped = *auAudioStopped = *renderArmed = 0;
    LCAudioUnitsApplying134 = 1;
    // 真 AU:登记表逐个查 IsRunning(内部/图内启动也查得到),在跑的停。
    LCAUInitFn origStop = (LCAUInitFn)dlsym(RTLD_NEXT, "AudioOutputUnitStop");
    LCAUGetPropFn origGet = (LCAUGetPropFn)dlsym(RTLD_NEXT, "AudioUnitGetProperty");
    NSArray *auKeys = nil;
    @synchronized (LCMicAUUnits()) { auKeys = LCMicAUUnits().allKeys; }
    *auRegistered = (int)auKeys.count;
    for (NSValue *k in auKeys) {
        AudioUnit unit = (AudioUnit)[k pointerValue];
        NSMutableDictionary *e = LCMicAUEntry(unit, NO);
        if (!e) continue;
        if (e[@"renderWrap"]) (*renderArmed)++;
        if ([e[@"fake"] boolValue]) continue; // 假喂通话链 demand 豁免域,不动
        BOOL running = [e[@"outRunning"] boolValue];
        if (!running && origGet) {
            UInt32 v = 0, sz = sizeof(v);
            if (origGet(unit, kAudioOutputUnitProperty_IsRunning,
                        kAudioUnitScope_Global, 0, &v, &sz) == noErr && v)
                running = YES;
        }
        if (!running) continue;
        (*auFound)++;
        if (origStop && origStop(unit) == noErr) {
            e[@"outRunning"] = @NO; e[@"stoppedByUs"] = @YES;
            (*auStopped)++;
            LCMicAudioProbe130(@"mac149 audio au stop subtype=%@ pid=%d",
                               LCMicFourCC([e[@"subtype"] unsignedIntValue]), getpid());
        }
    }
    // 输出 AudioQueue:Pause 可逆,缓冲保留。
    LCAQSimpleFn origQPause = (LCAQSimpleFn)dlsym(RTLD_NEXT, "AudioQueuePause");
    NSArray *qKeys = nil;
    @synchronized (LCOutQueues134()) { qKeys = LCOutQueues134().allKeys; }
    for (NSValue *k in qKeys) {
        AudioQueueRef q = (AudioQueueRef)[k pointerValue];
        NSMutableDictionary *e = LCOutQueueEntry134(q, NO);
        if (!e || ![e[@"running"] boolValue]) continue;
        (*queueFound)++;
        if (origQPause && origQPause(q) == noErr) {
            e[@"running"] = @NO; e[@"pausedByUs"] = @YES;
            (*queuePaused)++;
            LCMicAudioProbe130(@"mac149 audio queue pause pid=%d", getpid());
        }
    }
    // AUGraph:Stop 可逆。
    LCAUGraphFn134 origGStop = (LCAUGraphFn134)dlsym(RTLD_NEXT, "AUGraphStop");
    NSArray *gKeys = nil;
    @synchronized (LCAUGraphs134()) { gKeys = LCAUGraphs134().allKeys; }
    for (NSValue *k in gKeys) {
        void *g = [k pointerValue];
        NSMutableDictionary *e = LCAUGraphEntry134(g, NO);
        if (!e || ![e[@"running"] boolValue]) continue;
        if (origGStop && origGStop(g) == noErr) {
            e[@"running"] = @NO; e[@"stoppedByUs"] = @YES;
            (*graphStopped)++;
            LCMicAudioProbe130(@"mac149 audio graph stop pid=%d", getpid());
        }
    }
    // AVAudioEngine:pause + 主混音音量压 0 双保险,原音量记账恢复。
    NSArray *engines = nil;
    @synchronized ([NSUserDefaults class]) {
        engines = LCEngines134 ? [[LCEngines134 keyEnumerator] allObjects] : @[];
    }
    for (id eng in engines) {
        NSMutableDictionary *st = LCEngineState134(eng, NO);
        if (!st || ![st[@"running"] boolValue] || [st[@"pausedByUs"] boolValue]) continue;
        AVAudioEngine *engine = (AVAudioEngine *)eng;
        st[@"vol"] = @(engine.mainMixerNode.outputVolume);
        engine.mainMixerNode.outputVolume = 0;
        [engine pause];
        st[@"pausedByUs"] = @YES;
        (*engineStopped)++;
        LCMicAudioProbe130(@"mac149 audio engine pause vol=%.2f pid=%d",
                           [st[@"vol"] floatValue], getpid());
    }
    // AUAudioUnit(非通话类):stopHardware 可逆;通话类 demandHeld 的不动。
    NSArray *aaUnits = nil;
    @synchronized ([NSUserDefaults class]) {
        aaUnits = LCAUAudioUnits134 ? [[LCAUAudioUnits134 keyEnumerator] allObjects] : @[];
    }
    for (id u in aaUnits) {
        NSMutableDictionary *st = LCAUAudioState134(u, NO);
        if (!st || ![st[@"running"] boolValue] || [st[@"stoppedByUs"] boolValue] ||
            [st[@"demandHeld"] boolValue]) continue;
        ((void (*)(id, SEL))objc_msgSend)(u, @selector(stopHardware));
        st[@"running"] = @NO; st[@"stoppedByUs"] = @YES;
        (*auAudioStopped)++;
        LCMicAudioProbe130(@"mac149 audio auaudio stop subtype=%@ pid=%d",
                           LCMicFourCC([st[@"subtype"] unsignedIntValue]), getpid());
    }
    LCAudioUnitsApplying134 = 0;
}
static void LCAudioUnitsResume134(int *auResumed, int *queueResumed,
                                  int *graphResumed, int *engineResumed,
                                  int *auAudioResumed) {
    *auResumed = *queueResumed = *graphResumed = *engineResumed = *auAudioResumed = 0;
    LCAudioUnitsApplying134 = 1;
    // 只恢复我们停的(stoppedByUs/pausedByUs);客体失焦期自己停的标记
    // 已被其 Stop/Pause 钩清掉,不会误续。用户自己暂停的不自动续。
    LCAUInitFn origStart = (LCAUInitFn)dlsym(RTLD_NEXT, "AudioOutputUnitStart");
    NSArray *auKeys = nil;
    @synchronized (LCMicAUUnits()) { auKeys = LCMicAUUnits().allKeys; }
    for (NSValue *k in auKeys) {
        AudioUnit unit = (AudioUnit)[k pointerValue];
        NSMutableDictionary *e = LCMicAUEntry(unit, NO);
        if (!e || ![e[@"stoppedByUs"] boolValue]) continue;
        e[@"stoppedByUs"] = @NO;
        if (origStart && origStart(unit) == noErr) {
            e[@"outRunning"] = @YES; (*auResumed)++;
            LCMicAudioProbe130(@"mac149 audio au start subtype=%@ pid=%d",
                               LCMicFourCC([e[@"subtype"] unsignedIntValue]), getpid());
        }
    }
    LCAQStartFn origQStart = (LCAQStartFn)dlsym(RTLD_NEXT, "AudioQueueStart");
    NSArray *qKeys = nil;
    @synchronized (LCOutQueues134()) { qKeys = LCOutQueues134().allKeys; }
    for (NSValue *k in qKeys) {
        AudioQueueRef q = (AudioQueueRef)[k pointerValue];
        NSMutableDictionary *e = LCOutQueueEntry134(q, NO);
        if (!e || ![e[@"pausedByUs"] boolValue]) continue;
        e[@"pausedByUs"] = @NO;
        if (origQStart && origQStart(q, NULL) == noErr) {
            e[@"running"] = @YES; (*queueResumed)++;
            LCMicAudioProbe130(@"mac149 audio queue start pid=%d", getpid());
        }
    }
    LCAUGraphFn134 origGStart = (LCAUGraphFn134)dlsym(RTLD_NEXT, "AUGraphStart");
    NSArray *gKeys = nil;
    @synchronized (LCAUGraphs134()) { gKeys = LCAUGraphs134().allKeys; }
    for (NSValue *k in gKeys) {
        void *g = [k pointerValue];
        NSMutableDictionary *e = LCAUGraphEntry134(g, NO);
        if (!e || ![e[@"stoppedByUs"] boolValue]) continue;
        e[@"stoppedByUs"] = @NO;
        if (origGStart && origGStart(g) == noErr) {
            e[@"running"] = @YES; (*graphResumed)++;
            LCMicAudioProbe130(@"mac149 audio graph start pid=%d", getpid());
        }
    }
    NSArray *engines = nil;
    @synchronized ([NSUserDefaults class]) {
        engines = LCEngines134 ? [[LCEngines134 keyEnumerator] allObjects] : @[];
    }
    for (id eng in engines) {
        NSMutableDictionary *st = LCEngineState134(eng, NO);
        if (!st || ![st[@"pausedByUs"] boolValue]) continue;
        AVAudioEngine *engine = (AVAudioEngine *)eng;
        engine.mainMixerNode.outputVolume =
            st[@"vol"] ? [st[@"vol"] floatValue] : 1.0f;
        st[@"pausedByUs"] = @NO;
        NSError *eErr = nil;
        [engine startAndReturnError:&eErr]; // 走自家钩:假成功+tap 续喂
        (*engineResumed)++;
        LCMicAudioProbe130(@"mac149 audio engine resume vol=%.2f pid=%d",
                           engine.mainMixerNode.outputVolume, getpid());
    }
    NSArray *aaUnits = nil;
    @synchronized ([NSUserDefaults class]) {
        aaUnits = LCAUAudioUnits134 ? [[LCAUAudioUnits134 keyEnumerator] allObjects] : @[];
    }
    for (id u in aaUnits) {
        NSMutableDictionary *st = LCAUAudioState134(u, NO);
        if (!st || ![st[@"stoppedByUs"] boolValue]) continue;
        st[@"stoppedByUs"] = @NO;
        NSError *aErr = nil;
        if (((BOOL (*)(id, SEL, NSError **))objc_msgSend)(u, @selector(startHardwareAndReturnError:), &aErr)) {
            st[@"running"] = @YES; (*auAudioResumed)++;
            LCMicAudioProbe130(@"mac149 audio auaudio start subtype=%@ pid=%d",
                               LCMicFourCC([st[@"subtype"] unsignedIntValue]), getpid());
        }
    }
    LCAudioUnitsApplying134 = 0;
}
static BOOL LCMicAUFormat(NSMutableDictionary *e, NSArray<NSString *> *keys,
                          AudioStreamBasicDescription *out) {
    for (NSString *k in keys) {
        NSData *d = e[@"formats"][k];
        if (d.length >= sizeof(*out)) { memcpy(out, d.bytes, sizeof(*out)); return YES; }
    }
    return NO;
}
static AudioStreamBasicDescription LCMicAUMicFormat(NSMutableDictionary *e) {
    AudioStreamBasicDescription f = {0};
    // VP/RemoteIO 麦克风格式惯例：output scope bus1；兼容 input scope bus1。
    if (LCMicAUFormat(e, @[@"2-1", @"1-1", @"0-1"], &f) && f.mSampleRate > 0) return f;
    f.mSampleRate = LCMicRingSampleRate(); f.mFormatID = kAudioFormatLinearPCM;
    f.mFormatFlags = kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked;
    f.mBitsPerChannel = 16; f.mChannelsPerFrame = 1;
    f.mFramesPerPacket = 1; f.mBytesPerFrame = 2; f.mBytesPerPacket = 2;
    return f;
}
static AudioStreamBasicDescription LCMicAURenderFormat(NSMutableDictionary *e) {
    AudioStreamBasicDescription f = {0};
    if (LCMicAUFormat(e, @[@"1-0", @"2-0", @"0-0"], &f) && f.mSampleRate > 0) return f;
    return LCMicAUMicFormat(e);
}
static void LCMicAUWriteSample(uint8_t *p, float v, const AudioStreamBasicDescription *f) {
    BOOL isFloat = (f->mFormatFlags & kAudioFormatFlagIsFloat) != 0;
    BOOL bigEndian = (f->mFormatFlags & kAudioFormatFlagIsBigEndian) != 0;
    NSUInteger bits = f->mBitsPerChannel ? f->mBitsPerChannel : 16;
    v = MAX(-1.0f, MIN(1.0f, v));
    if (isFloat && bits == 32) {
        uint32_t u; memcpy(&u, &v, 4);
        if (bigEndian) u = CFSwapInt32HostToBig(u); memcpy(p, &u, 4);
    } else if (isFloat && bits == 64) {
        double dv = v; uint64_t u; memcpy(&u, &dv, 8);
        if (bigEndian) u = CFSwapInt64HostToBig(u); memcpy(p, &u, 8);
    } else if (bits == 16) {
        int16_t s = (int16_t)(v * 32767.0f);
        if (bigEndian) s = (int16_t)CFSwapInt16HostToBig((uint16_t)s); memcpy(p, &s, 2);
    } else if (bits == 8) {
        BOOL isSigned = (f->mFormatFlags & kAudioFormatFlagIsSignedInteger) != 0;
        p[0] = isSigned ? (uint8_t)(int8_t)(v * 127.0f) : (uint8_t)((v + 1.0f) * 127.5f);
    } else if (bits == 24) {
        int32_t s = (int32_t)(v * 8388607.0f);
        if (bigEndian) { p[0] = (s >> 16) & 0xFF; p[1] = (s >> 8) & 0xFF; p[2] = s & 0xFF; }
        else { p[0] = s & 0xFF; p[1] = (s >> 8) & 0xFF; p[2] = (s >> 16) & 0xFF; }
    } else if (bits == 32) {
        int32_t s = (int32_t)(v * 2147483647.0f); uint32_t u = (uint32_t)s;
        if (bigEndian) u = CFSwapInt32HostToBig(u); memcpy(p, &u, 4);
    }
}
// 把单声道 float 帧按 StreamFormat 填进客体给的 AudioBufferList（交错/非交错）。
static void LCMicAUFillList(const AudioStreamBasicDescription *f, const float *mono,
                            NSUInteger frames, AudioBufferList *list) {
    if (!list || !mono) return;
    NSUInteger ch = f->mChannelsPerFrame ? f->mChannelsPerFrame : 1;
    NSUInteger bits = f->mBitsPerChannel ? f->mBitsPerChannel : 16;
    NSUInteger sampleBytes = MAX((NSUInteger)1, (bits + 7) / 8);
    BOOL planar = (f->mFormatFlags & kAudioFormatFlagIsNonInterleaved) != 0 && ch > 1;
    for (UInt32 b = 0; b < list->mNumberBuffers; b++) {
        AudioBuffer *buf = &list->mBuffers[b];
        if (!buf->mData) continue;
        NSUInteger bufCh = planar ? 1 : (buf->mNumberChannels ? buf->mNumberChannels : ch);
        NSUInteger bytesPerFrame = planar ? sampleBytes : bufCh * sampleBytes;
        NSUInteger capFrames = bytesPerFrame ? buf->mDataByteSize / bytesPerFrame : 0;
        NSUInteger n = MIN(frames, capFrames);
        memset(buf->mData, 0, buf->mDataByteSize);
        for (NSUInteger i = 0; i < n; i++)
            for (NSUInteger c = 0; c < bufCh; c++)
                LCMicAUWriteSample((uint8_t *)buf->mData + i * bytesPerFrame + c * sampleBytes,
                                   mono[i], f);
        buf->mDataByteSize = (UInt32)(n * bytesPerFrame);
        if (!buf->mNumberChannels) buf->mNumberChannels = (UInt32)bufCh;
    }
}
// 按格式造一块自有 AudioBufferList（定时器调 callback 用），用完 LCMicAUFreeList。
static AudioBufferList *LCMicAUMakeList(const AudioStreamBasicDescription *f,
                                        NSUInteger frames, const float *mono) {
    NSUInteger ch = f->mChannelsPerFrame ? f->mChannelsPerFrame : 1;
    NSUInteger bits = f->mBitsPerChannel ? f->mBitsPerChannel : 16;
    NSUInteger sampleBytes = MAX((NSUInteger)1, (bits + 7) / 8);
    BOOL planar = (f->mFormatFlags & kAudioFormatFlagIsNonInterleaved) != 0 && ch > 1;
    UInt32 nbuf = planar ? (UInt32)ch : 1;
    AudioBufferList *list = calloc(1, sizeof(AudioBufferList) + (nbuf - 1) * sizeof(AudioBuffer));
    list->mNumberBuffers = nbuf;
    for (UInt32 b = 0; b < nbuf; b++) {
        NSUInteger bufCh = planar ? 1 : ch;
        list->mBuffers[b].mNumberChannels = (UInt32)bufCh;
        list->mBuffers[b].mDataByteSize = (UInt32)(frames * bufCh * sampleBytes);
        list->mBuffers[b].mData = calloc(1, MAX((NSUInteger)1, list->mBuffers[b].mDataByteSize));
    }
    if (mono) LCMicAUFillList(f, mono, frames, list);
    return list;
}
static void LCMicAUFreeList(AudioBufferList *list) {
    if (!list) return;
    for (UInt32 b = 0; b < list->mNumberBuffers; b++) free(list->mBuffers[b].mData);
    free(list);
}
static void LCMicAULogFeed(const char *where, const float *mono, NSUInteger done,
                           NSUInteger frames, const AudioStreamBasicDescription *f,
                           unsigned long long fed) {
    static NSTimeInterval last = 0; NSTimeInterval now = [NSDate date].timeIntervalSince1970;
    if (now - last < 1.0 || frames == 0) return; last = now;
    double sum = 0, peak = 0;
    for (NSUInteger i = 0; i < frames; i++) {
        sum += (double)mono[i] * mono[i];
        if (fabs(mono[i]) > peak) peak = fabs(mono[i]);
    }
    LCMicProbeLog(@"mic call au feed rms=%.4f peak=%.4f where=%s done=%lu/%lu sr=%.0f ch=%u bits=%u fed=%llu",
                  sqrt(sum / frames), peak, where, (unsigned long)done,
                  (unsigned long)frames, f->mSampleRate,
                  (unsigned)f->mChannelsPerFrame, (unsigned)f->mBitsPerChannel, fed);
}
static void LCMicAUTick(AudioUnit unit, NSMutableDictionary *e) {
    if (![e[@"running"] boolValue] || !LCMicRelayEnabled()) return;
    AudioStreamBasicDescription micFmt = LCMicAUMicFormat(e);
    double sr = micFmt.mSampleRate > 0 ? micFmt.mSampleRate : 48000.0;
    NSUInteger frames = (NSUInteger)MAX(80.0, MIN(960.0, sr / 100.0)); // 10ms
    float *mono = calloc(frames, sizeof(float));
    double readPos;
    @synchronized (e) { readPos = [e[@"readPos"] doubleValue]; }
    NSUInteger done = LCMicRingRead(&readPos, mono, frames, sr);
    unsigned long long fed; double sampleTime;
    @synchronized (e) {
        e[@"readPos"] = @(readPos);
        e[@"pendingMono"] = [NSData dataWithBytes:mono length:frames * sizeof(float)];
        e[@"pendingFrames"] = @(frames); e[@"pendingSR"] = @(sr);
        e[@"pendingServed"] = @NO;
        fed = [e[@"fed"] unsignedLongLongValue] + frames; e[@"fed"] = @(fed);
        sampleTime = [e[@"sampleTime"] doubleValue]; e[@"sampleTime"] = @(sampleTime + frames);
    }
    LCMicAULogFeed("timer", mono, done, frames, &micFmt, fed);
    AudioTimeStamp ts = {0};
    ts.mSampleTime = sampleTime;
    ts.mHostTime = mach_absolute_time();
    ts.mRateScalar = 1.0;
    ts.mFlags = kAudioTimeStampSampleTimeValid | kAudioTimeStampHostTimeValid |
                kAudioTimeStampRateScalarValid;
    // 先驱动 render callback（扬声器侧丢弃），再 input callback 喂麦克风。
    AURenderCallback renderProc = (AURenderCallback)[e[@"renderProc"] pointerValue];
    if (renderProc) {
        AudioStreamBasicDescription rf = LCMicAURenderFormat(e);
        NSUInteger rframes = (NSUInteger)MAX(80.0, MIN(960.0, (rf.mSampleRate > 0 ? rf.mSampleRate : sr) / 100.0));
        AudioBufferList *rlist = LCMicAUMakeList(&rf, rframes, NULL);
        AudioUnitRenderActionFlags flags = 0;
        renderProc([e[@"renderRefCon"] pointerValue], &flags, &ts, 0, (UInt32)rframes, rlist);
        LCMicAUFreeList(rlist);
    }
    AURenderCallback inputProc = (AURenderCallback)[e[@"inputProc"] pointerValue];
    if (inputProc) {
        AudioBufferList *list = LCMicAUMakeList(&micFmt, frames, mono);
        AudioUnitRenderActionFlags flags = 0;
        inputProc([e[@"inputRefCon"] pointerValue], &flags, &ts, 1, (UInt32)frames, list);
        LCMicAUFreeList(list);
    }
    free(mono);
    (void)unit;
}
static void LCMicAUStopTimer(NSMutableDictionary *e) {
    dispatch_source_t t = e[@"timer"];
    if (t) { dispatch_source_cancel(t); [e removeObjectForKey:@"timer"]; }
    e[@"running"] = @NO; e[@"fake"] = @NO;
    if ([e[@"demandHeld"] boolValue]) { e[@"demandHeld"] = @NO; LCMicDemandRelease("au-stop"); }
}

static void LCMicAUTryAutoStart(AudioUnit unit, NSMutableDictionary *e, const char *why);
static OSStatus LCMicACINew(AudioComponent comp, AudioComponentInstance *out) {
    LCACINewFn orig = (LCACINewFn)dlsym(RTLD_NEXT, "AudioComponentInstanceNew");
    OSStatus st = orig(comp, out);
    AudioComponentDescription desc = {0};
    if (comp) AudioComponentGetDescription(comp, &desc);
    if (st == noErr && out && *out) {
        NSMutableDictionary *e = LCMicAUEntry(*out, YES);
        e[@"subtype"] = @(desc.componentSubType);
        e[@"type"] = @(desc.componentType);
    }
    LCMicProbeLog(@"AudioComponentInstanceNew type=%@ subtype=%@ manu=%@ voiceProcessing=%d -> %d",
                  LCMicFourCC(desc.componentType), LCMicFourCC(desc.componentSubType),
                  LCMicFourCC(desc.componentManufacturer),
                  desc.componentSubType == kAudioUnitSubType_VoiceProcessingIO, (int)st);
    return st;
}
static OSStatus LCMicAUInitialize(AudioUnit unit) {
    LCAUInitFn orig = (LCAUInitFn)dlsym(RTLD_NEXT, "AudioUnitInitialize");
    OSStatus st = orig(unit);
    NSMutableDictionary *e = LCMicAUEntry(unit, YES);
    if (st != noErr && LCMicRelayEnabled() && LCMicAUIsCall(e)) {
        LCMicProbeLog(@"mic call au initialize fake success (orig %d)", (int)st);
        e[@"initialized"] = @YES;
        LCMicAUTryAutoStart(unit, e, "initialize");
        return noErr;
    }
    LCMicProbeLog(@"AudioUnitInitialize -> %d call=%d", (int)st, LCMicAUIsCall(e));
    if (st == noErr) { e[@"initialized"] = @YES; LCMicAUTryAutoStart(unit, e, "initialize"); }
    return st;
}
// mac10:假启动抽成共用入口。日志实锤通话链只刷 setActive/recordPermission、
// mic call 零行——SDK 可能卡在 AU 创建前,也可能 EnableIO/Initialize 后没走
// AudioOutputUnitStart(或走框架内 AUAudioUnit,interpose 看不见)。三件套
// (inputProc + EnableIO bus1 + Initialize)齐了就自动假喂,不等 Start;
// Start 真来时 running 守卫不重复建。喂 PCM/日志走既有 LCMicAUTick。
static void LCMicAUStartFake(AudioUnit unit, NSMutableDictionary *e, const char *why) {
    if ([e[@"running"] boolValue]) return;
    e[@"running"] = @YES; e[@"fake"] = @YES;
    e[@"readPos"] = @(LCMicRingPadPos()); e[@"sampleTime"] = @0.0; e[@"fed"] = @0ULL;
    dispatch_queue_t q = dispatch_queue_create("com.kdt.lc.mic.au", DISPATCH_QUEUE_SERIAL);
    dispatch_source_t t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, q);
    dispatch_source_set_timer(t, dispatch_time(DISPATCH_TIME_NOW, 0),
                              10 * NSEC_PER_MSEC, 2 * NSEC_PER_MSEC);
    e[@"timer"] = t;
    dispatch_source_set_event_handler(t, ^{ LCMicAUTick(unit, e); });
    dispatch_resume(t);
    AudioStreamBasicDescription mf = LCMicAUMicFormat(e);
    e[@"demandHeld"] = @YES; LCMicDemandAcquire("au-start");
    LCMicProbeLog(@"mic call au start fake success why=%s subtype=%@ inputCb=%d renderCb=%d sr=%.0f ch=%u bits=%u ringWrite=%llu",
                  why, LCMicFourCC([e[@"subtype"] unsignedIntValue]),
                  e[@"inputProc"] != nil, e[@"renderProc"] != nil,
                  mf.mSampleRate, (unsigned)mf.mChannelsPerFrame,
                  (unsigned)mf.mBitsPerChannel,
                  (unsigned long long)LCMicRingWriteFrame());
}
static void LCMicAUTryAutoStart(AudioUnit unit, NSMutableDictionary *e, const char *why) {
    if (!LCMicRelayEnabled() || !LCMicAUIsCall(e) || [e[@"running"] boolValue]) return;
    if (e[@"inputProc"] && [e[@"inputEnabled"] boolValue] && [e[@"initialized"] boolValue]) {
        LCMicProbeLog(@"mic call au autostart why=%s", why);
        LCMicAUStartFake(unit, e, why);
    }
}
static OSStatus LCMicAUStart(AudioUnit unit) {
    NSMutableDictionary *e = LCMicAUEntry(unit, YES);
    if (LCMicRelayEnabled() && LCMicAUIsCall(e)) {
        LCMicAUStartFake(unit, e, "au-start");
        return noErr; // 假成功：不调原 start，避免真 unit 静音回调与定时器双喂
    }
    if (LCAudioDefocused133 && LCMicDemandActive == 0 && LCMicRelayEnabled() &&
        !LCAudioUnitsApplying134) {
        e[@"stoppedByUs"] = @YES; // 失焦期启动抑制,回前台替它启动
        LCMicAudioProbe130(@"mac149 audio au start suppressed defocused subtype=%@ pid=%d",
                           LCMicFourCC([e[@"subtype"] unsignedIntValue]), getpid());
        return noErr;
    }
    LCAUInitFn orig = (LCAUInitFn)dlsym(RTLD_NEXT, "AudioOutputUnitStart");
    OSStatus st = orig(unit);
    if (st == noErr) { e[@"outRunning"] = @YES; e[@"stoppedByUs"] = @NO; }
    LCMicProbeLog(@"AudioOutputUnitStart -> %d", (int)st);
    return st;
}
static OSStatus LCMicAUStop(AudioUnit unit) {
    NSMutableDictionary *e = LCMicAUEntry(unit, NO);
    if (e && [e[@"fake"] boolValue]) {
        LCMicAUStopTimer(e);
        LCMicProbeLog(@"mic call au stop fed=%llu", [e[@"fed"] unsignedLongLongValue]);
        return noErr;
    }
    LCAUInitFn orig = (LCAUInitFn)dlsym(RTLD_NEXT, "AudioOutputUnitStop");
    OSStatus st = orig(unit);
    if (e && !LCAudioUnitsApplying134) { e[@"outRunning"] = @NO; e[@"stoppedByUs"] = @NO; }
    return st;
}
static OSStatus LCMicAUUninitialize(AudioUnit unit) {
    NSMutableDictionary *e = LCMicAUEntry(unit, NO);
    if (e && [e[@"fake"] boolValue]) LCMicAUStopTimer(e);
    if (e) e[@"initialized"] = @NO;
    LCAUInitFn orig = (LCAUInitFn)dlsym(RTLD_NEXT, "AudioUnitUninitialize");
    OSStatus st = orig(unit);
    if (st != noErr && LCMicRelayEnabled() && LCMicAUIsCall(e)) return noErr;
    return st;
}
typedef OSStatus (*LCAURenderFn)(AudioUnit, AudioUnitRenderActionFlags *,
                                 const AudioTimeStamp *, UInt32, UInt32, AudioBufferList *);
static OSStatus LCMicAURender(AudioUnit unit, AudioUnitRenderActionFlags *flags,
                              const AudioTimeStamp *ts, UInt32 bus,
                              UInt32 frames, AudioBufferList *ioData) {
    NSMutableDictionary *e = LCMicAUEntry(unit, NO);
    if (LCMicRelayEnabled() && e && LCMicAUIsCall(e) && ioData && frames > 0) {
        if (bus == 1) { // 输入 bus：填环 PCM（优先定时器本帧 pending，不重复消费）
            AudioStreamBasicDescription mf = LCMicAUMicFormat(e);
            double sr = mf.mSampleRate > 0 ? mf.mSampleRate : 48000.0;
            float *mono = calloc(frames, sizeof(float));
            NSUInteger done = 0;
            @synchronized (e) {
                NSData *pending = e[@"pendingMono"];
                if (pending && ![e[@"pendingServed"] boolValue] &&
                    [e[@"pendingSR"] doubleValue] == sr) {
                    NSUInteger n = MIN((NSUInteger)frames, pending.length / sizeof(float));
                    memcpy(mono, pending.bytes, n * sizeof(float));
                    done = n; e[@"pendingServed"] = @YES;
                }
            }
            if (done < frames) {
                double readPos;
                @synchronized (e) { readPos = [e[@"readPos"] doubleValue]; }
                done += LCMicRingRead(&readPos, mono + done, frames - done, sr);
                @synchronized (e) { e[@"readPos"] = @(readPos); }
            }
            LCMicAUFillList(&mf, mono, frames, ioData);
            LCMicAULogFeed("render", mono, done, frames, &mf,
                           [e[@"fed"] unsignedLongLongValue]);
            free(mono);
            if (flags) *flags &= ~kAudioUnitRenderAction_OutputIsSilence;
            return noErr;
        }
        if (bus == 0 && [e[@"fake"] boolValue] && e[@"renderProc"]) {
            // 假运行中客体手动 pull 扬声器 bus：转交其 render callback 填充。
            AURenderCallback rp = (AURenderCallback)[e[@"renderProc"] pointerValue];
            AudioUnitRenderActionFlags f2 = flags ? *flags : 0;
            AudioTimeStamp ts2 = ts ? *ts : (AudioTimeStamp){0};
            return rp([e[@"renderRefCon"] pointerValue], &f2, &ts2, 0, frames, ioData);
        }
    }
    LCAURenderFn orig = (LCAURenderFn)dlsym(RTLD_NEXT, "AudioUnitRender");
    return orig(unit, flags, ts, bus, frames, ioData);
}
typedef OSStatus (*LCAUGetPropFn)(AudioUnit, AudioUnitPropertyID, AudioUnitScope,
                                  AudioUnitElement, void *, UInt32 *);
static OSStatus LCMicAUGetProperty(AudioUnit unit, AudioUnitPropertyID prop,
                                   AudioUnitScope scope, AudioUnitElement elem,
                                   void *outData, UInt32 *ioSize) {
    NSMutableDictionary *e = LCMicAUEntry(unit, NO);
    if (e && [e[@"fake"] boolValue] && prop == kAudioOutputUnitProperty_IsRunning &&
        outData && ioSize && *ioSize >= 4) {
        UInt32 v = [e[@"running"] boolValue] ? 1 : 0;
        memcpy(outData, &v, 4); *ioSize = 4;
        return noErr;
    }
    LCAUGetPropFn orig = (LCAUGetPropFn)dlsym(RTLD_NEXT, "AudioUnitGetProperty");
    OSStatus st = orig(unit, prop, scope, elem, outData, ioSize);
    if (st != noErr && e && prop == kAudioUnitProperty_StreamFormat && outData && ioSize) {
        NSData *d = e[@"formats"][[NSString stringWithFormat:@"%u-%u",
                                    (unsigned)scope, (unsigned)elem]];
        if (d && *ioSize >= d.length) {
            memcpy(outData, d.bytes, d.length); *ioSize = (UInt32)d.length;
            return noErr;
        }
    }
    return st;
}
static OSStatus LCMicACIDispose(AudioComponentInstance unit) {
    NSMutableDictionary *e = LCMicAUEntry(unit, NO);
    if (e) {
        LCMicAUStopTimer(e);
        @synchronized (LCMicAUUnits()) {
            [LCMicAUUnits() removeObjectForKey:[NSValue valueWithPointer:(void *)unit]];
        }
    }
    LCAUInitFn orig = (LCAUInitFn)dlsym(RTLD_NEXT, "AudioComponentInstanceDispose");
    return orig(unit);
}
static OSStatus LCMicAUSetProperty(AudioUnit unit, AudioUnitPropertyID prop, AudioUnitScope scope, AudioUnitElement elem, const void *data, UInt32 size) {
    NSMutableDictionary *e = LCMicAUEntry(unit, YES);
    // 先保存通话链三件套，relay 开时定时器/Render 全靠它。
    if (data && prop == kAudioOutputUnitProperty_SetInputCallback &&
        size >= sizeof(AURenderCallbackStruct)) {
        const AURenderCallbackStruct *cb = (const AURenderCallbackStruct *)data;
        if (cb->inputProc) {
            e[@"inputProc"] = [NSValue valueWithPointer:(void *)cb->inputProc];
            e[@"inputRefCon"] = [NSValue valueWithPointer:cb->inputProcRefCon];
        } else { [e removeObjectForKey:@"inputProc"]; [e removeObjectForKey:@"inputRefCon"]; }
        LCMicProbeLog(@"mic call au SetInputCallback proc=%p scope=%u elem=%u",
                      (void *)cb->inputProc, (unsigned)scope, (unsigned)elem);
        LCMicAUTryAutoStart(unit, e, "set-input-callback");
    } else if (data && prop == kAudioUnitProperty_SetRenderCallback &&
               size >= sizeof(AURenderCallbackStruct)) {
        const AURenderCallbackStruct *cb = (const AURenderCallbackStruct *)data;
        if (cb->inputProc) {
            e[@"renderProc"] = [NSValue valueWithPointer:(void *)cb->inputProc];
            e[@"renderRefCon"] = [NSValue valueWithPointer:cb->inputProcRefCon];
        } else { [e removeObjectForKey:@"renderProc"]; [e removeObjectForKey:@"renderRefCon"]; }
        LCMicProbeLog(@"mic call au SetRenderCallback proc=%p scope=%u elem=%u",
                      (void *)cb->inputProc, (unsigned)scope, (unsigned)elem);
        // mac149 包一层 trampoline:失焦清零兜底(见 LCRenderTrampoline134)。
        // 通话假喂用保存的原 proc,不受包裹影响。
        if (cb->inputProc && LCMicRelayEnabled()) {
            LCRenderWrap134 *w134 = (LCRenderWrap134 *)[e[@"renderWrap"] pointerValue];
            if (!w134) {
                w134 = calloc(1, sizeof(LCRenderWrap134));
                e[@"renderWrap"] = [NSValue valueWithPointer:w134];
            }
            w134->proc = cb->inputProc;
            w134->refCon = cb->inputProcRefCon;
            AURenderCallbackStruct wrapped134 = { LCRenderTrampoline134, w134 };
            LCAUSetPropFn orig134 = (LCAUSetPropFn)dlsym(RTLD_NEXT, "AudioUnitSetProperty");
            OSStatus st134 = orig134(unit, prop, scope, elem, &wrapped134, sizeof(wrapped134));
            if (st134 == noErr) return st134;
            // 包裹失败回落原样设置(下方 orig 调用),清标记免误报 armed
            [e removeObjectForKey:@"renderWrap"];
            free(w134);
        }
    } else if (data && prop == kAudioUnitProperty_StreamFormat &&
               size >= sizeof(AudioStreamBasicDescription)) {
        e[@"formats"][[NSString stringWithFormat:@"%u-%u", (unsigned)scope, (unsigned)elem]] =
            [NSData dataWithBytes:data length:sizeof(AudioStreamBasicDescription)];
    } else if (data && prop == kAudioOutputUnitProperty_EnableIO && size >= 4) {
        UInt32 v = *(const UInt32 *)data;
        if (elem == 1) { // 麦克风 bus
            e[@"inputEnabled"] = @(v != 0);
            LCMicProbeLog(@"mic call au EnableIO scope=%u elem=%u value=%u initialized=%d inputCb=%d",
                          (unsigned)scope, (unsigned)elem, (unsigned)v,
                          [e[@"initialized"] boolValue], e[@"inputProc"] != nil);
            if (v) { LCMicPrewarmNote130("au-enableio"); LCMicAUTryAutoStart(unit, e, "enable-io"); } // mac149 A1 真启动由 au-start Acquire
            else if ([e[@"running"] boolValue]) LCMicAUStopTimer(e); // 通话静音:停喂+写停,取消静音 EnableIO=1 再 autostart
        }
    }
    LCAUSetPropFn orig = (LCAUSetPropFn)dlsym(RTLD_NEXT, "AudioUnitSetProperty");
    OSStatus st = orig(unit, prop, scope, elem, data, size);
    if (prop == 2003 || prop == 8 || prop == 23 || prop == 2005 || prop == 2000) {
        if (prop == 2003 && data && size >= 4)
            LCMicProbeLog(@"AudioUnitSetProperty EnableIO scope=%u elem=%u value=%u -> %d",
                          (unsigned)scope, (unsigned)elem, *(const UInt32 *)data, (int)st);
        else if (prop == 8 && data && size >= sizeof(AudioStreamBasicDescription)) {
            const AudioStreamBasicDescription *f = (const AudioStreamBasicDescription *)data;
            LCMicProbeLog(@"AudioUnitSetProperty StreamFormat scope=%u elem=%u sr=%.0f fmt=%@ ch=%u bits=%u flags=0x%x -> %d",
                          (unsigned)scope, (unsigned)elem, f->mSampleRate, LCMicFourCC(f->mFormatID),
                          (unsigned)f->mChannelsPerFrame, (unsigned)f->mBitsPerChannel,
                          (unsigned)f->mFormatFlags, (int)st);
        } else
            LCMicProbeLog(@"AudioUnitSetProperty prop=%u scope=%u elem=%u size=%u -> %d",
                          (unsigned)prop, (unsigned)scope, (unsigned)elem, (unsigned)size, (int)st);
    }
    if (st != noErr && LCMicRelayEnabled() && LCMicAUIsCall(e)) {
        LCMicProbeLog(@"mic call au SetProperty prop=%u fake success (orig %d)",
                      (unsigned)prop, (int)st);
        return noErr;
    }
    return st;
}

// 假队列配套入口：只处理假队列，真队列全部直通。
typedef OSStatus (*LCAQAllocFn)(AudioQueueRef, UInt32, AudioQueueBufferRef *);
typedef OSStatus (*LCAQEnqueueFn)(AudioQueueRef, AudioQueueBufferRef, UInt32, const AudioStreamPacketDescription *);
typedef OSStatus (*LCAQStopFn)(AudioQueueRef, Boolean);
typedef OSStatus (*LCAQSimpleFn)(AudioQueueRef);
typedef OSStatus (*LCAQDisposeFn)(AudioQueueRef, Boolean);
typedef OSStatus (*LCAQFreeFn)(AudioQueueRef, AudioQueueBufferRef);
typedef OSStatus (*LCAQParamFn)(AudioQueueRef, AudioQueueParameterID, AudioQueueParameterValue);
typedef OSStatus (*LCAQGetParamFn)(AudioQueueRef, AudioQueueParameterID, AudioQueueParameterValue *);
typedef OSStatus (*LCAQSetPropFn)(AudioQueueRef, AudioQueuePropertyID, const void *, UInt32);
typedef OSStatus (*LCAQGetPropFn)(AudioQueueRef, AudioQueuePropertyID, void *, UInt32 *);
typedef OSStatus (*LCAQNewInputDQFn)(const AudioStreamBasicDescription *, UInt32, dispatch_queue_t, void (^)(AudioQueueRef, AudioQueueBufferRef), AudioQueueRef *);
static OSStatus LCMicAQAlloc(AudioQueueRef q, UInt32 size, AudioQueueBufferRef *out) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQAllocFn)dlsym(RTLD_NEXT, "AudioQueueAllocateBuffer"))(q, size, out);
    AudioQueueBuffer *buf = calloc(1, sizeof(AudioQueueBuffer));
    *(UInt32 *)&buf->mAudioDataBytesCapacity = size;
    *(void **)&buf->mAudioData = malloc(size ? size : 1);
    *out = buf;
    return noErr;
}
static OSStatus LCMicAQEnqueue(AudioQueueRef q, AudioQueueBufferRef buf, UInt32 np, const AudioStreamPacketDescription *pd) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQEnqueueFn)dlsym(RTLD_NEXT, "AudioQueueEnqueueBuffer"))(q, buf, np, pd);
    LCMicFakeQueue *fq = (LCMicFakeQueue *)q;
    @synchronized (fq->buffers) { [fq->buffers addObject:[NSValue valueWithPointer:buf]]; }
    return noErr;
}
static OSStatus LCMicAQStop(AudioQueueRef q, Boolean immediate) {
    if (!LCMicIsFakeQueue(q)) {
        NSMutableDictionary *e134 = LCOutQueueEntry134(q, NO);
        if (e134 && !LCAudioUnitsApplying134) { e134[@"running"] = @NO; e134[@"pausedByUs"] = @NO; }
        return ((LCAQStopFn)dlsym(RTLD_NEXT, "AudioQueueStop"))(q, immediate);
    }
    LCMicFakeQueue *fq = (LCMicFakeQueue *)q;
    if (fq->running) { fq->running = NO; LCMicDemandRelease("aq-stop"); }
    LCMicProbeLog(@"mic relay fake AudioQueueStop deliveredFrames=%llu", fq->deliveredFrames);
    return noErr;
}
static OSStatus LCMicAQPause(AudioQueueRef q) {
    if (!LCMicIsFakeQueue(q)) {
        NSMutableDictionary *e134 = LCOutQueueEntry134(q, NO);
        if (e134 && !LCAudioUnitsApplying134) { e134[@"running"] = @NO; e134[@"pausedByUs"] = @NO; }
        return ((LCAQSimpleFn)dlsym(RTLD_NEXT, "AudioQueuePause"))(q);
    }
    LCMicFakeQueue *fq = (LCMicFakeQueue *)q;
    if (fq->running) { fq->running = NO; LCMicDemandRelease("aq-pause"); }
    return noErr;
}
static OSStatus LCMicAQReset(AudioQueueRef q) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQSimpleFn)dlsym(RTLD_NEXT, "AudioQueueReset"))(q);
    LCMicFakeQueue *fq = (LCMicFakeQueue *)q;
    @synchronized (fq->buffers) { [fq->buffers removeAllObjects]; }
    return noErr;
}
static OSStatus LCMicAQFlush(AudioQueueRef q) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQSimpleFn)dlsym(RTLD_NEXT, "AudioQueueFlush"))(q);
    return noErr;
}
static OSStatus LCMicAQDispose(AudioQueueRef q, Boolean immediate) {
    if (!LCMicIsFakeQueue(q)) {
        @synchronized (LCOutQueues134()) {
            [LCOutQueues134() removeObjectForKey:[NSValue valueWithPointer:(void *)q]];
        }
        return ((LCAQDisposeFn)dlsym(RTLD_NEXT, "AudioQueueDispose"))(q, immediate);
    }
    LCMicFakeQueue *fq = (LCMicFakeQueue *)q;
    if (fq->running) { fq->running = NO; LCMicDemandRelease("aq-dispose"); }
    if (fq->timer) dispatch_source_cancel(fq->timer);
    LCMicProbeLog(@"mic relay fake AudioQueueDispose deliveredFrames=%llu", fq->deliveredFrames);
    return noErr; // 不 free：客体可能还持有指针，泄漏一个小结构换不崩
}
static OSStatus LCMicAQFreeBuffer(AudioQueueRef q, AudioQueueBufferRef buf) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQFreeFn)dlsym(RTLD_NEXT, "AudioQueueFreeBuffer"))(q, buf);
    return noErr;
}
static OSStatus LCMicAQSetParam(AudioQueueRef q, AudioQueueParameterID pid, AudioQueueParameterValue v) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQParamFn)dlsym(RTLD_NEXT, "AudioQueueSetParameter"))(q, pid, v);
    return noErr;
}
static OSStatus LCMicAQGetParam(AudioQueueRef q, AudioQueueParameterID pid, AudioQueueParameterValue *v) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQGetParamFn)dlsym(RTLD_NEXT, "AudioQueueGetParameter"))(q, pid, v);
    if (v) *v = 1.0;
    return noErr;
}
static OSStatus LCMicAQSetProp(AudioQueueRef q, AudioQueuePropertyID pid, const void *data, UInt32 size) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQSetPropFn)dlsym(RTLD_NEXT, "AudioQueueSetProperty"))(q, pid, data, size);
    return noErr;
}
static OSStatus LCMicAQGetProp(AudioQueueRef q, AudioQueuePropertyID pid, void *data, UInt32 *size) {
    if (!LCMicIsFakeQueue(q)) return ((LCAQGetPropFn)dlsym(RTLD_NEXT, "AudioQueueGetProperty"))(q, pid, data, size);
    if (data && size && *size >= 4) {
        UInt32 v = (pid == kAudioQueueProperty_IsRunning) ? (((LCMicFakeQueue *)q)->running ? 1 : 0) : 0;
        memcpy(data, &v, 4); *size = 4;
    }
    return noErr;
}
static OSStatus LCMicAQNewInputDQ(const AudioStreamBasicDescription *fmt, UInt32 flags, dispatch_queue_t dq,
                                  void (^block)(AudioQueueRef, AudioQueueBufferRef), AudioQueueRef *out) {
    if (LCMicRelayEnabled() && out) {
        LCMicFakeQueue *fq = LCMicFakeQueueCreate(fmt, NULL, NULL, NULL);
        fq->dispatchBlock = [block copy];
        *out = (AudioQueueRef)fq;
        return noErr;
    }
    return ((LCAQNewInputDQFn)dlsym(RTLD_NEXT, "AudioQueueNewInputWithDispatchQueue"))(fmt, flags, dq, block, out);
}

// mac149 输出队列登记:NewOutput/NewOutputWithDispatchQueue 以前没钩。
typedef OSStatus (*LCAQNewOutputFn)(const AudioStreamBasicDescription *, AudioQueueOutputCallback, void *, CFRunLoopRef, CFStringRef, UInt32, AudioQueueRef *);
typedef OSStatus (*LCAQNewOutputDQFn)(const AudioStreamBasicDescription *, UInt32, dispatch_queue_t, void (^)(AudioQueueRef, AudioQueueBufferRef), AudioQueueRef *);
static OSStatus LCMicAQNewOutput134(const AudioStreamBasicDescription *fmt, AudioQueueOutputCallback cb, void *ud, CFRunLoopRef rl, CFStringRef mode, UInt32 flags, AudioQueueRef *out) {
    LCAQNewOutputFn orig = (LCAQNewOutputFn)dlsym(RTLD_NEXT, "AudioQueueNewOutput");
    OSStatus st = orig(fmt, cb, ud, rl, mode, flags, out);
    if (st == noErr && out && *out) {
        LCOutQueueEntry134(*out, YES)[@"running"] = @NO;
        LCMicAudioProbe130(@"mac149 audio queue newOutput sr=%.0f ch=%u pid=%d",
                           fmt ? fmt->mSampleRate : 0,
                           fmt ? (unsigned)fmt->mChannelsPerFrame : 0, getpid());
    }
    return st;
}
static OSStatus LCMicAQNewOutputDQ134(const AudioStreamBasicDescription *fmt, UInt32 flags, dispatch_queue_t dq, void (^block)(AudioQueueRef, AudioQueueBufferRef), AudioQueueRef *out) {
    LCAQNewOutputDQFn orig = (LCAQNewOutputDQFn)dlsym(RTLD_NEXT, "AudioQueueNewOutputWithDispatchQueue");
    OSStatus st = orig(fmt, flags, dq, block, out);
    if (st == noErr && out && *out) {
        LCOutQueueEntry134(*out, YES)[@"running"] = @NO;
        LCMicAudioProbe130(@"mac149 audio queue newOutputDQ sr=%.0f ch=%u pid=%d",
                           fmt ? fmt->mSampleRate : 0,
                           fmt ? (unsigned)fmt->mChannelsPerFrame : 0, getpid());
    }
    return st;
}
// mac149 AUGraph 登记:图内 unit 的 Start/Stop 框架内部调用截不到,
// 图本身的 Start/Stop 可逆停整图。
typedef OSStatus (*LCNewAUGraphFn134)(void **);
static OSStatus LCMicNewAUGraph134(void **outGraph) {
    LCNewAUGraphFn134 orig = (LCNewAUGraphFn134)dlsym(RTLD_NEXT, "NewAUGraph");
    OSStatus st = orig(outGraph);
    if (st == noErr && outGraph && *outGraph) {
        LCAUGraphEntry134(*outGraph, YES)[@"running"] = @NO;
        LCMicAudioProbe130(@"mac149 audio graph new pid=%d", getpid());
    }
    return st;
}
static OSStatus LCMicAUGraphStart134(void *g) {
    NSMutableDictionary *e = LCAUGraphEntry134(g, YES);
    if (LCAudioDefocused133 && LCMicDemandActive == 0 && LCMicRelayEnabled() &&
        !LCAudioUnitsApplying134) {
        e[@"stoppedByUs"] = @YES;
        LCMicAudioProbe130(@"mac149 audio graph start suppressed defocused pid=%d", getpid());
        return noErr;
    }
    LCAUGraphFn134 orig = (LCAUGraphFn134)dlsym(RTLD_NEXT, "AUGraphStart");
    OSStatus st = orig(g);
    if (st == noErr) { e[@"running"] = @YES; e[@"stoppedByUs"] = @NO; }
    LCMicAudioProbe130(@"mac149 audio graph start -> %d pid=%d", (int)st, getpid());
    return st;
}
static OSStatus LCMicAUGraphStop134(void *g) {
    NSMutableDictionary *e = LCAUGraphEntry134(g, NO);
    LCAUGraphFn134 orig = (LCAUGraphFn134)dlsym(RTLD_NEXT, "AUGraphStop");
    OSStatus st = orig(g);
    if (e && !LCAudioUnitsApplying134) { // 客体自己停:清标记不误续
        e[@"running"] = @NO; e[@"stoppedByUs"] = @NO;
    }
    return st;
}
static OSStatus LCMicDisposeAUGraph134(void *g) {
    @synchronized (LCAUGraphs134()) {
        [LCAUGraphs134() removeObjectForKey:[NSValue valueWithPointer:g]];
    }
    LCAUGraphFn134 orig = (LCAUGraphFn134)dlsym(RTLD_NEXT, "DisposeAUGraph");
    return orig(g);
}

// mac149 路径记账:客体直调 AudioComponentFindNext 找输出组件就落账,
// 与 auRegistered=0 对照定层是直调创建还是框架内创建。只记账直通。
typedef AudioComponent (*LCACFindNextFn135)(AudioComponent, AudioComponentDescription *);
static AudioComponent LCMicACFindNext135(AudioComponent comp, AudioComponentDescription *desc) {
    LCACFindNextFn135 orig = (LCACFindNextFn135)dlsym(RTLD_NEXT, "AudioComponentFindNext");
    AudioComponent found = orig(comp, desc);
    if (desc && LCMicRelayEnabled())
        LCMicAudioProbe130(@"mac149 audio componentFindNext type=%@ subtype=%@ found=%d pid=%d",
                           LCMicFourCC(desc->componentType),
                           LCMicFourCC(desc->componentSubType),
                           found != NULL, getpid());
    return found;
}
#define LC_MIC_INTERPOSE(repl, orig) \
    __attribute__((used)) static struct { const void *repl; const void *orig; } \
    _lc_mic_interpose_##orig __attribute__((section("__DATA,__interpose"))) = \
    { (const void *)(repl), (const void *)(orig) };
LC_MIC_INTERPOSE(LCMicACFindNext135, AudioComponentFindNext)
LC_MIC_INTERPOSE(LCMicAQNewInput, AudioQueueNewInput)
LC_MIC_INTERPOSE(LCMicAQStart, AudioQueueStart)
LC_MIC_INTERPOSE(LCMicACINew, AudioComponentInstanceNew)
LC_MIC_INTERPOSE(LCMicAUInitialize, AudioUnitInitialize)
LC_MIC_INTERPOSE(LCMicAUStart, AudioOutputUnitStart)
LC_MIC_INTERPOSE(LCMicAUSetProperty, AudioUnitSetProperty)
LC_MIC_INTERPOSE(LCMicAUStop, AudioOutputUnitStop)
LC_MIC_INTERPOSE(LCMicAURender, AudioUnitRender)
LC_MIC_INTERPOSE(LCMicAUUninitialize, AudioUnitUninitialize)
LC_MIC_INTERPOSE(LCMicAUGetProperty, AudioUnitGetProperty)
LC_MIC_INTERPOSE(LCMicACIDispose, AudioComponentInstanceDispose)
LC_MIC_INTERPOSE(LCMicAQAlloc, AudioQueueAllocateBuffer)
LC_MIC_INTERPOSE(LCMicAQEnqueue, AudioQueueEnqueueBuffer)
LC_MIC_INTERPOSE(LCMicAQStop, AudioQueueStop)
LC_MIC_INTERPOSE(LCMicAQPause, AudioQueuePause)
LC_MIC_INTERPOSE(LCMicAQReset, AudioQueueReset)
LC_MIC_INTERPOSE(LCMicAQFlush, AudioQueueFlush)
LC_MIC_INTERPOSE(LCMicAQDispose, AudioQueueDispose)
LC_MIC_INTERPOSE(LCMicAQFreeBuffer, AudioQueueFreeBuffer)
LC_MIC_INTERPOSE(LCMicAQSetParam, AudioQueueSetParameter)
LC_MIC_INTERPOSE(LCMicAQGetParam, AudioQueueGetParameter)
LC_MIC_INTERPOSE(LCMicAQSetProp, AudioQueueSetProperty)
LC_MIC_INTERPOSE(LCMicAQGetProp, AudioQueueGetProperty)
LC_MIC_INTERPOSE(LCMicAQNewInputDQ, AudioQueueNewInputWithDispatchQueue)
LC_MIC_INTERPOSE(LCMicAQNewOutput134, AudioQueueNewOutput)
LC_MIC_INTERPOSE(LCMicAQNewOutputDQ134, AudioQueueNewOutputWithDispatchQueue)
LC_MIC_INTERPOSE(LCMicNewAUGraph134, NewAUGraph)
LC_MIC_INTERPOSE(LCMicAUGraphStart134, AUGraphStart)
LC_MIC_INTERPOSE(LCMicAUGraphStop134, AUGraphStop)
LC_MIC_INTERPOSE(LCMicDisposeAUGraph134, DisposeAUGraph)

static void LCMicSwizzle(Class cls, SEL sel, IMP imp) {
    Method m = class_getInstanceMethod(cls, sel);
    if (m) method_setImplementation(m, imp);
}
// ObjC 层 swizzle：原 IMP 存静态表，探针只包一层打日志。
static BOOL (*lcOrigSetCategory)(id, SEL, AVAudioSessionCategory, NSError **);
static BOOL (*lcOrigSetCategoryMode)(id, SEL, AVAudioSessionCategory, AVAudioSessionMode, AVAudioSessionCategoryOptions, NSError **);
static BOOL (*lcOrigSetActiveOpts)(id, SEL, BOOL, AVAudioSessionSetActiveOptions, NSError **);
static void (*lcOrigReqPerm)(id, SEL, void (^)(BOOL));
static id (*lcOrigRecorderInit)(id, SEL, NSURL *, NSDictionary *, NSError **);
static BOOL (*lcOrigRecorderRecord)(id, SEL);
static BOOL (*lcOrigRecorderRecordFor)(id, SEL, NSTimeInterval);
static void (*lcOrigRecorderStop)(id, SEL);
static BOOL (*lcOrigEngineStart)(id, SEL, NSError **);
static BOOL LCMicCategoryIsRecord(AVAudioSessionCategory cat) {
    return [cat isEqualToString:AVAudioSessionCategoryRecord] ||
           [cat isEqualToString:AVAudioSessionCategoryPlayAndRecord];
}
static BOOL LCMicSetCategory(id self, SEL _cmd, AVAudioSessionCategory cat, NSError **err) {
    if (LCMicCategoryIsRecord(cat)) LCMicPrewarmNote130("setCategory-record"); // mac149 A1
    BOOL ok = lcOrigSetCategory(self, _cmd, cat, err);
    if (!ok && LCMicRelayEnabled() && LCMicCategoryIsRecord(cat)) {
        if (err) *err = nil;
        LCMicProbeLog(@"mic relay fake setCategory=%@ success (orig failed)", cat);
        return YES;
    }
    LCMicProbeLog(@"AVAudioSession setCategory=%@ -> %d err=%ld", cat, ok,
                  err && *err ? (long)(*err).code : 0L);
    return ok;
}
static BOOL LCMicSetCategoryMode(id self, SEL _cmd, AVAudioSessionCategory cat, AVAudioSessionMode mode, AVAudioSessionCategoryOptions opts, NSError **err) {
    if (LCMicCategoryIsRecord(cat)) LCMicPrewarmNote130("setCategory-record"); // mac149 A1
    BOOL ok = lcOrigSetCategoryMode(self, _cmd, cat, mode, opts, err);
    if (!ok && LCMicRelayEnabled() && LCMicCategoryIsRecord(cat)) {
        if (err) *err = nil;
        LCMicProbeLog(@"mic relay fake setCategory=%@ mode=%@ success (orig failed)", cat, mode);
        return YES;
    }
    LCMicAudioProbe130(@"mac149 audio setCategory cat=%@ mode=%@ opts=%@(%lu) ok=%d err=%ld pid=%d demand=%d otherAppPlaying=%d",
                       cat, mode, LCMicCatOpts130(opts), (unsigned long)opts, ok,
                       err && *err ? (long)(*err).code : 0L, getpid(), LCMicDemandActive,
                       ((AVAudioSession *)self).isOtherAudioPlaying);
    return ok;
}
static void LCMicSetActiveLog134(BOOL active, NSString *opts, NSString *cat,
                                 BOOL ok, long errCode) {
    static NSString *lastLine134 = nil; static NSTimeInterval lastAt134 = 0;
    NSString *line = [NSString stringWithFormat:
        @"mac149 audio guest setActive=%d opts=%@ cat=%@ ok=%d err=%ld pid=%d demand=%d",
        active, opts, cat, ok, errCode, getpid(), LCMicDemandActive];
    NSTimeInterval now134 = CACurrentMediaTime();
    @synchronized ([NSUserDefaults class]) {
        if ([line isEqualToString:lastLine134] && now134 - lastAt134 < 0.2) return;
        lastLine134 = line; lastAt134 = now134;
    }
    LCMicAudioProbe130(@"%@", line);
}
static BOOL LCMicSetActive(id self, SEL _cmd, BOOL active, NSError **err) {
    // mac149 A4 失焦期不真激活:假成功挡重试,回前台统一恢复。
    if (active && LCAudioDefocused133 && LCMicDemandActive == 0 && LCMicRelayEnabled()) {
        if (err) *err = nil;
        LCMicFakeLog133(@"mac149 audio defocused setActive fake success (no orig)");
        return YES;
    }
    // mac10:通话链只刷 setActive 不走 AU 时,setActive 本身就是需求触发
    // (旧码只在 setCategory/recordPermission 触发,category 早设好时宿主 on=0)。
    if (active && LCMicCategoryIsRecord(((AVAudioSession *)self).category)) {
        // mac149 A1:录音类 setActive 仅真消费者在场才续心跳
        if (LCMicDemandActive > 0) LCMicDemandTouch("setActive-record");
        else LCMicPrewarmNote130("setActive-record");
    }
    BOOL ok = lcOrigSetActive(self, _cmd, active, err);
    // mac149 去双写:setActive/setActiveOpts 两路统一一行,同文 200ms 内折叠。
    LCMicSetActiveLog134(active, @"none", ((AVAudioSession *)self).category, ok,
                         err && *err ? (long)(*err).code : 0L);
    if (!ok && active && LCMicRelayEnabled()) {
        if (err) *err = nil;
        LCMicFakeLog133([NSString stringWithFormat:
            @"mic relay fake setActive success (orig failed) cat=%@",
            ((AVAudioSession *)self).category]);
        return YES;
    }
    return ok;
}
static BOOL LCMicSetActiveOpts(id self, SEL _cmd, BOOL active, AVAudioSessionSetActiveOptions opts, NSError **err) {
    if (active && LCAudioDefocused133 && LCMicDemandActive == 0 && LCMicRelayEnabled()) {
        if (err) *err = nil;
        LCMicFakeLog133(@"mac149 audio defocused setActive opts fake success (no orig)");
        return YES;
    }
    if (active && LCMicCategoryIsRecord(((AVAudioSession *)self).category)) {
        if (LCMicDemandActive > 0) LCMicDemandTouch("setActive-record");
        else LCMicPrewarmNote130("setActive-record");
    }
    BOOL ok = lcOrigSetActiveOpts(self, _cmd, active, opts, err);
    if (!ok && active && LCMicRelayEnabled()) {
        if (err) *err = nil;
        LCMicFakeLog133(@"mic relay fake setActive opts success (orig failed)");
        return YES;
    }
    LCMicSetActiveLog134(active,
        (opts & AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation)
            ? @"notifyOthers" : @"none",
        ((AVAudioSession *)self).category, ok,
        err && *err ? (long)(*err).code : 0L);
    return ok;
}
static void LCMicReqPerm(id self, SEL _cmd, void (^handler)(BOOL)) {
    LCMicPrewarmNote130("requestRecordPermission"); // mac149 A1
    if (LCMicRelayEnabled()) {
        static NSTimeInterval lastLog = 0; NSTimeInterval nowL = CACurrentMediaTime();
        if (nowL - lastLog > 1.0) { lastLog = nowL; LCMicProbeLog(@"mic relay fake recordPermission granted"); }
        if (handler) handler(YES);
        return;
    }
    LCMicProbeLog(@"AVAudioSession requestRecordPermission status=%ld",
                  (long)((AVAudioSession *)self).recordPermission);
    lcOrigReqPerm(self, _cmd, ^(BOOL granted) {
        LCMicProbeLog(@"AVAudioSession recordPermission granted=%d", granted);
        if (handler) handler(granted);
    });
}
static id LCMicRecorderInit(id self, SEL _cmd, NSURL *url, NSDictionary *settings, NSError **err) {
    LCMicPrewarmNote130("recorder-init"); // mac149 A1
    id rec = lcOrigRecorderInit(self, _cmd, url, settings, err);
    if (rec && settings) LCMicRecorderState(rec, YES)[@"settings"] = [settings copy];
    LCMicProbeLog(@"AVAudioRecorder init settings=%@ -> %@ err=%ld", settings,
                  rec ? @"ok" : @"nil", err && *err ? (long)(*err).code : 0L);
    return rec;
}
static BOOL LCMicRecorderRecord(id self, SEL _cmd) {
    if (LCMicRelayEnabled()) return LCMicRecorderStartFake(self, 0);
    BOOL ok = lcOrigRecorderRecord(self, _cmd);
    LCMicProbeLog(@"AVAudioRecorder record -> %d recording=%d", ok,
                  ((AVAudioRecorder *)self).isRecording);
    return ok;
}
static BOOL LCMicRecorderRecordFor(id self, SEL _cmd, NSTimeInterval dur) {
    if (LCMicRelayEnabled()) return LCMicRecorderStartFake(self, dur);
    BOOL ok = lcOrigRecorderRecordFor(self, _cmd, dur);
    LCMicProbeLog(@"AVAudioRecorder recordForDuration=%.1f -> %d recording=%d", dur, ok,
                  ((AVAudioRecorder *)self).isRecording);
    return ok;
}
static void LCMicRecorderStop(id self, SEL _cmd) {
    NSMutableDictionary *st = LCMicRecorderState(self, NO);
    if (st && [st[@"recording"] boolValue]) { LCMicRecorderStopFake(self); return; }
    LCMicProbeLog(@"AVAudioRecorder stop t=%.2f", ((AVAudioRecorder *)self).currentTime);
    lcOrigRecorderStop(self, _cmd);
}
// 假录音机配套 getter/动作：只在假录状态接管，其余直通。
static BOOL (*lcOrigRecorderIsRecording)(id, SEL);
static NSTimeInterval (*lcOrigRecorderCurrentTime)(id, SEL);
static BOOL (*lcOrigRecorderPrepare)(id, SEL);
static void (*lcOrigRecorderPause)(id, SEL);
static BOOL (*lcOrigRecorderDelete)(id, SEL);
static float (*lcOrigRecorderAvgPower)(id, SEL, NSUInteger);
static float (*lcOrigRecorderPeakPower)(id, SEL, NSUInteger);
static AVAudioSessionRecordPermission (*lcOrigRecordPermission)(id, SEL);
static BOOL LCMicRecorderIsRecording(id self, SEL _cmd) {
    NSMutableDictionary *st = LCMicRecorderState(self, NO);
    if (st && [st[@"recording"] boolValue]) return YES;
    return lcOrigRecorderIsRecording(self, _cmd);
}
static NSTimeInterval LCMicRecorderCurrentTime(id self, SEL _cmd) {
    NSMutableDictionary *st = LCMicRecorderState(self, NO);
    if (st && [st[@"recording"] boolValue]) {
        double hostSR = [st[@"hostSR"] doubleValue] > 0 ? [st[@"hostSR"] doubleValue] : 48000.0;
        return [st[@"data"] length] / sizeof(float) / hostSR;
    }
    return lcOrigRecorderCurrentTime(self, _cmd);
}
static BOOL LCMicRecorderPrepare(id self, SEL _cmd) {
    if (LCMicRelayEnabled()) return YES;
    return lcOrigRecorderPrepare(self, _cmd);
}
static void LCMicRecorderPause(id self, SEL _cmd) {
    NSMutableDictionary *st = LCMicRecorderState(self, NO);
    if (st && [st[@"recording"] boolValue]) {
        LCMicRecorderCollect(self);
        st[@"paused"] = @YES;
        if ([st[@"demandHeld"] boolValue]) { st[@"demandHeld"] = @NO; LCMicDemandRelease("recorder-pause"); }
        LCMicProbeLog(@"mic relay recorder pause");
        return;
    }
    lcOrigRecorderPause(self, _cmd);
}
static BOOL LCMicRecorderDelete(id self, SEL _cmd) {
    NSMutableDictionary *st = LCMicRecorderState(self, NO);
    if (st) {
        st[@"data"] = [NSMutableData data];
        return [[NSFileManager defaultManager] removeItemAtURL:((AVAudioRecorder *)self).url error:nil];
    }
    return lcOrigRecorderDelete(self, _cmd);
}
static float LCMicPowerFromRMS(double rms) {
    if (rms <= 0) return -160.0f;
    return (float)MAX(-160.0, MIN(0.0, 20.0 * log10(rms)));
}
static float LCMicRecorderAvgPower(id self, SEL _cmd, NSUInteger ch) {
    NSMutableDictionary *st = LCMicRecorderState(self, NO);
    if (st && [st[@"recording"] boolValue]) return LCMicPowerFromRMS([st[@"rms"] doubleValue]);
    return lcOrigRecorderAvgPower(self, _cmd, ch);
}
static float LCMicRecorderPeakPower(id self, SEL _cmd, NSUInteger ch) {
    NSMutableDictionary *st = LCMicRecorderState(self, NO);
    if (st && [st[@"recording"] boolValue]) return LCMicPowerFromRMS([st[@"peak"] doubleValue]);
    return lcOrigRecorderPeakPower(self, _cmd, ch);
}
static AVAudioSessionRecordPermission LCMicRecordPermission(id self, SEL _cmd) {
    if (LCMicRelayEnabled()) return AVAudioSessionRecordPermissionGranted;
    return lcOrigRecordPermission(self, _cmd);
}
// mac10:扩展里真输入不可用,通话 SDK 若查 isInputAvailable/声道数会一直
// 重试不建 AU(日志 10Hz 刷 setActive+recordPermission 与此吻合)。relay 开
// 时假报有输入,逼它往下走 AU/engine 链,PCM 由宿主环喂。
static BOOL (*lcOrigInputAvailable)(id, SEL);
static BOOL LCMicInputAvailable(id self, SEL _cmd) {
    if (LCMicRelayEnabled()) return YES;
    return lcOrigInputAvailable(self, _cmd);
}
static NSInteger (*lcOrigInputChannels)(id, SEL);
static NSInteger LCMicInputChannels(id self, SEL _cmd) {
    NSInteger n = lcOrigInputChannels(self, _cmd);
    return (LCMicRelayEnabled() && n < 1) ? 1 : n;
}
static NSInteger (*lcOrigMaxInputChannels)(id, SEL);
static NSInteger LCMicMaxInputChannels(id self, SEL _cmd) {
    NSInteger n = lcOrigMaxInputChannels(self, _cmd);
    return (LCMicRelayEnabled() && n < 1) ? 1 : n;
}
static NSMutableDictionary *LCMicEngineTaps(void);
static void LCMicEngineTapStart(NSMutableDictionary *st);
static BOOL LCMicEngineVPEnabled130 = NO;
static BOOL LCMicEngineVPHeld130 = NO;
static BOOL LCMicEngineStart(id self, SEL _cmd, NSError **err) {
    if (LCMicRelayEnabled()) {
        // mac149 A1:tap 消费者已 Acquire 才续;VP 通话引擎 start 是真消费者配对 Acquire;
        // 纯播放引擎 start 不占麦。
        if (LCMicDemandActive > 0) LCMicDemandTouch("engine-start");
        else if (LCMicEngineVPEnabled130 && !LCMicEngineVPHeld130) {
            LCMicEngineVPHeld130 = YES; LCMicDemandAcquire("engine-vp-start");
        } else LCMicPrewarmNote130("engine-start-no-consumer");
    }
    BOOL ok = LCMicRelayEnabled() ? YES : lcOrigEngineStart(self, _cmd, err);
    if (ok) { NSMutableDictionary *es134 = LCEngineState134(self, YES);
              es134[@"running"] = @YES; if (!LCAudioUnitsApplying134) es134[@"pausedByUs"] = @NO; }
    if (LCMicRelayEnabled()) {
        if (err) *err = nil;
        @synchronized (LCMicEngineTaps()) {
            for (NSMutableDictionary *st in LCMicEngineTaps().allValues) LCMicEngineTapStart(st);
        }
    }
    AVAudioFormat *fmt = [((AVAudioEngine *)self).inputNode outputFormatForBus:0];
    LCMicProbeLog(@"AVAudioEngine start -> %d err=%ld input sr=%.0f ch=%u", ok,
                  err && *err ? (long)(*err).code : 0L, fmt.sampleRate, (unsigned)fmt.channelCount);
    return ok;
}

// AVAudioEngine inputNode tap 假喂（2026-12-24：Blued 录音 recorder/AudioQueue
// 零行，走别的 API）：installTap 记下回调，engine start 时定时从宿主环喂
// AVAudioPCMBuffer；真 start 失败也假报成功。removeTap/stop 停喂。
static NSMutableDictionary *LCMicEngineTaps(void) {
    static NSMutableDictionary *d; static dispatch_once_t o;
    dispatch_once(&o, ^{ d = [NSMutableDictionary dictionary]; }); return d;
}
static void (*lcOrigInstallTap)(id, SEL, AVAudioNodeBus, AVAudioFrameCount, AVAudioFormat *, AVAudioNodeTapBlock);
static void (*lcOrigRemoveTap)(id, SEL, AVAudioNodeBus);
static void (*lcOrigEngineStop)(id, SEL);
static void (*lcOrigEnginePrepare)(id, SEL);
static id (*lcOrigEngineInputNode)(id, SEL);
static void LCMicEngineTapStart(NSMutableDictionary *st) {
    if (st[@"timer"]) return;
    AVAudioFormat *fmt = st[@"format"];
    AVAudioFrameCount frames = [st[@"frames"] unsignedIntValue] ?: 4096;
    if (!fmt || fmt.sampleRate <= 0) return;
    dispatch_queue_t q = dispatch_queue_create("com.kdt.lc.mic.engine", DISPATCH_QUEUE_SERIAL);
    dispatch_source_t t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, q);
    uint64_t iv = (uint64_t)(NSEC_PER_SEC * frames / fmt.sampleRate);
    dispatch_source_set_timer(t, dispatch_time(DISPATCH_TIME_NOW, 0), iv, iv / 4);
    __block double readPos = LCMicRingPadPos();
    AVAudioNodeTapBlock block = st[@"block"];
    dispatch_source_set_event_handler(t, ^{
        AVAudioPCMBuffer *buf = [[AVAudioPCMBuffer alloc] initWithPCMFormat:fmt frameCapacity:frames];
        buf.frameLength = frames;
        float *tmp = malloc(frames * sizeof(float));
        NSUInteger done = LCMicRingRead(&readPos, tmp, frames, fmt.sampleRate);
        LCMicLogRMS("engine", tmp, done, frames);
        if (done == 0) { free(tmp); return; }
        buf.frameLength = (AVAudioFrameCount)done;
        AVAudioFrameCount useFrames = (AVAudioFrameCount)done;
        NSUInteger chN = fmt.channelCount ?: 1;
        for (AVAudioChannelCount c = 0; c < chN; c++) {
            for (AVAudioFrameCount i = 0; i < useFrames; i++) {
                NSUInteger idx = fmt.isInterleaved ? (i * chN + c) : i;
                float v = MAX(-1.0f, MIN(1.0f, tmp[i]));
                if (fmt.commonFormat == AVAudioPCMFormatFloat32 && buf.floatChannelData)
                    buf.floatChannelData[fmt.isInterleaved ? 0 : c][idx] = v;
                else if (fmt.commonFormat == AVAudioPCMFormatFloat64 && buf.audioBufferList && buf.audioBufferList->mBuffers[fmt.isInterleaved ? 0 : c].mData)
                    ((double *)buf.audioBufferList->mBuffers[fmt.isInterleaved ? 0 : c].mData)[idx] = v;
                else if (fmt.commonFormat == AVAudioPCMFormatInt16 && buf.int16ChannelData)
                    buf.int16ChannelData[fmt.isInterleaved ? 0 : c][idx] = (int16_t)(v * 32767);
                else if (fmt.commonFormat == AVAudioPCMFormatInt32 && buf.int32ChannelData)
                    buf.int32ChannelData[fmt.isInterleaved ? 0 : c][idx] = (int32_t)(v * 2147483647.0);
            }
        }
        free(tmp);
        static uint64_t fed = 0; fed += useFrames;
        if (fed % (useFrames * 50) < useFrames)
            LCMicProbeLog(@"mic relay engine tap fedFrames=%llu sr=%.0f", fed, fmt.sampleRate);
        if (block) block(buf, [AVAudioTime timeWithSampleTime:(AVAudioFramePosition)fed atRate:fmt.sampleRate]);
    });
    st[@"timer"] = t;
    dispatch_resume(t);
    if (![st[@"demandHeld"] boolValue]) { st[@"demandHeld"] = @YES; LCMicDemandAcquire("engine-tap"); }
    LCMicProbeLog(@"mic relay engine tap start sr=%.0f ch=%u frames=%u", fmt.sampleRate, (unsigned)fmt.channelCount, (unsigned)frames);
}
static void LCMicInstallTap(id self, SEL _cmd, AVAudioNodeBus bus, AVAudioFrameCount size, AVAudioFormat *fmt, AVAudioNodeTapBlock block) {
    LCMicProbeLog(@"AVAudioEngine installTap node=%@ bus=%lu frames=%u sr=%.0f ch=%u relay=%d",
        NSStringFromClass([self class]), (unsigned long)bus, (unsigned)size,
        fmt ? fmt.sampleRate : 0, fmt ? (unsigned)fmt.channelCount : 0, LCMicRelayEnabled());
    if (!LCMicRelayEnabled()) { lcOrigInstallTap(self, _cmd, bus, size, fmt, block); return; }
    AVAudioFormat *useFmt = fmt ?: [(AVAudioNode *)self outputFormatForBus:bus];
    if (!useFmt || useFmt.sampleRate <= 0)
        useFmt = [[AVAudioFormat alloc] initWithCommonFormat:AVAudioPCMFormatFloat32
            sampleRate:LCMicRingSampleRate() channels:1 interleaved:NO];
    NSMutableDictionary *st = [@{@"format": useFmt, @"frames": @(size ?: 4096),
        @"block": [block copy]} mutableCopy];
    @synchronized (LCMicEngineTaps()) { [LCMicEngineTaps() setObject:st forKey:[NSValue valueWithNonretainedObject:self]]; }
    // 不装真 tap（扩展无麦必失败/静音）。install 后即喂（mac7 修时序：
    // 客体常 installTap 后才 start、甚至不 start 就等 tap 数据，旧码只记
    // 不喂、等 start 才动，通话链时序对不上）；start 里再确保 timer 在跑
    // （TapStart 有 timer 守卫，不重复建）。
    LCMicEngineTapStart(st);
}
static void LCMicRemoveTap(id self, SEL _cmd, AVAudioNodeBus bus) {
    LCMicProbeLog(@"AVAudioEngine removeTap node=%@ bus=%lu", NSStringFromClass([self class]), (unsigned long)bus);
    @synchronized (LCMicEngineTaps()) {
        NSMutableDictionary *st = [LCMicEngineTaps() objectForKey:[NSValue valueWithNonretainedObject:self]];
        if (st[@"timer"]) dispatch_source_cancel(st[@"timer"]);
        if ([st[@"demandHeld"] boolValue]) { st[@"demandHeld"] = @NO; LCMicDemandRelease("engine-removetap"); }
        [LCMicEngineTaps() removeObjectForKey:[NSValue valueWithNonretainedObject:self]];
    }
    if (!LCMicRelayEnabled()) lcOrigRemoveTap(self, _cmd, bus);
}
static void LCMicEngineStop(id self, SEL _cmd) {
    LCMicProbeLog(@"AVAudioEngine stop relay=%d", LCMicRelayEnabled());
    NSMutableDictionary *es134 = LCEngineState134(self, NO);
    if (es134) { es134[@"running"] = @NO; es134[@"pausedByUs"] = @NO; }
    @synchronized (LCMicEngineTaps()) {
        // stop 只停喂不清 tap：客体 stop->start 不重装 tap 时能直接续喂；
        // removeTap 才真正移除。
        for (NSMutableDictionary *st in LCMicEngineTaps().allValues) {
            if (st[@"timer"]) dispatch_source_cancel(st[@"timer"]);
            [st removeObjectForKey:@"timer"];
            if ([st[@"demandHeld"] boolValue]) { st[@"demandHeld"] = @NO; LCMicDemandRelease("engine-stop"); }
        }
    }
    if (LCMicEngineVPHeld130) { LCMicEngineVPHeld130 = NO; LCMicDemandRelease("engine-vp-stop"); }
    lcOrigEngineStop(self, _cmd);
}
static void LCMicEnginePrepare(id self, SEL _cmd) {
    LCMicProbeLog(@"AVAudioEngine prepare relay=%d", LCMicRelayEnabled());
    if (!LCMicRelayEnabled()) lcOrigEnginePrepare(self, _cmd);
}
static id LCMicEngineInputNode(id self, SEL _cmd) {
    id node = lcOrigEngineInputNode(self, _cmd);
    LCMicProbeLog(@"AVAudioEngine inputNode=%@ relay=%d", NSStringFromClass([node class]), LCMicRelayEnabled());
    return node;
}
// AVCaptureAudioDataOutput 探针+假喂：RTC 类客体走 capture 音频输出时，
// delegate 记下，relay 开时定时喂宿主 PCM 的 CMSampleBuffer。
static void (*lcOrigCaptureAudioDelegate)(id, SEL, id, dispatch_queue_t);
static void LCMicCaptureAudioDelegate(id self, SEL _cmd, id delegate, dispatch_queue_t queue) {
    LCMicProbeLog(@"AVCaptureAudioDataOutput setDelegate=%@ relay=%d",
        delegate ? NSStringFromClass([delegate class]) : @"nil", LCMicRelayEnabled());
    lcOrigCaptureAudioDelegate(self, _cmd, delegate, queue);
    static dispatch_source_t timer = NULL;
    static BOOL captureDemandHeld = NO;
    if (!LCMicRelayEnabled() || !delegate) {
        if (timer) { dispatch_source_cancel(timer); timer = NULL; }
        if (captureDemandHeld) { captureDemandHeld = NO; LCMicDemandRelease("capture-stop"); }
        return;
    }
    if (timer) dispatch_source_cancel(timer);
    if (!captureDemandHeld) { captureDemandHeld = YES; LCMicDemandAcquire("capture-start"); }
    dispatch_queue_t q = queue ?: dispatch_queue_create("com.kdt.lc.mic.capture", DISPATCH_QUEUE_SERIAL);
    timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, q);
    dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, 0), NSEC_PER_SEC / 50, NSEC_PER_MSEC * 2);
    __weak id weakDelegate = delegate; __weak id weakSelf = self;
    __block double readPos = LCMicRingPadPos();
    __block int64_t ptsFrames = 0;
    dispatch_source_set_event_handler(timer, ^{
        if (!LCMicRelayEnabled() || !weakDelegate) return;
        int frames = 960; double sr = LCMicRingSampleRate();
        float *tmp = malloc(frames * sizeof(float));
        NSUInteger done = LCMicRingRead(&readPos, tmp, frames, sr);
        LCMicLogRMS("capture", tmp, done, frames);
        if (done == 0) { free(tmp); return; }
        frames = (int)done;
        int16_t *pcm = malloc(frames * sizeof(int16_t));
        for (int i = 0; i < frames; i++) pcm[i] = (int16_t)MAX(-32768, MIN(32767, tmp[i] * 32767));
        free(tmp);
        AudioStreamBasicDescription asbd = {0};
        asbd.mSampleRate = sr; asbd.mFormatID = kAudioFormatLinearPCM;
        asbd.mFormatFlags = kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked;
        asbd.mBitsPerChannel = 16; asbd.mChannelsPerFrame = 1;
        asbd.mFramesPerPacket = 1; asbd.mBytesPerFrame = 2; asbd.mBytesPerPacket = 2;
        CMAudioFormatDescriptionRef desc = NULL;
        if (CMAudioFormatDescriptionCreate(kCFAllocatorDefault, &asbd, 0, NULL, 0, NULL, NULL, &desc) != noErr) { free(pcm); return; }
        CMBlockBufferRef bb = NULL;
        CMBlockBufferCreateWithMemoryBlock(kCFAllocatorDefault, pcm, frames * 2,
            kCFAllocatorDefault, NULL, 0, frames * 2, kCMBlockBufferAssureMemoryNowFlag, &bb);
        CMSampleBufferRef sb = NULL;
        CMSampleTimingInfo timing = {CMTimeMake(1, (int32_t)sr), CMTimeMake(ptsFrames, (int32_t)sr), kCMTimeInvalid};
        CMSampleBufferCreateReady(kCFAllocatorDefault, bb, desc, frames, 1, &timing, 0, NULL, &sb);
        ptsFrames += frames;
        if (sb && [weakDelegate respondsToSelector:@selector(captureOutput:didOutputSampleBuffer:fromConnection:)])
            [weakDelegate captureOutput:weakSelf didOutputSampleBuffer:sb fromConnection:nil];
        if (sb) CFRelease(sb);
        if (bb) CFRelease(bb);
        CFRelease(desc);
    });
    dispatch_resume(timer);
    LCMicProbeLog(@"mic relay capture audio feed start sr=%.0f", LCMicRingSampleRate());
}
// mac10:AUAudioUnit/AVAudioEngine voiceProcessing 是框架内 AU,C interpose
// 截不到;ObjC 层探针留痕 + 需求触发,下一轮日志定层后再决定喂法。
static id (*lcOrigAUAudioInit)(id, SEL, AudioComponentDescription, AudioComponentInstantiationOptions, NSError **);
static id LCMicAUAudioInit(id self, SEL _cmd, AudioComponentDescription desc,
                           AudioComponentInstantiationOptions opts, NSError **err) {
    id unit = lcOrigAUAudioInit(self, _cmd, desc, opts, err);
    if (unit) LCAUAudioState134(unit, YES)[@"subtype"] = @(desc.componentSubType);
    LCMicProbeLog(@"mic call auaudio init type=%@ subtype=%@ -> %@ err=%ld",
                  LCMicFourCC(desc.componentType), LCMicFourCC(desc.componentSubType),
                  unit ? @"ok" : @"nil", err && *err ? (long)(*err).code : 0L);
    if (desc.componentSubType == kAudioUnitSubType_VoiceProcessingIO ||
        desc.componentSubType == kAudioUnitSubType_RemoteIO)
        LCMicPrewarmNote130("auaudio-init"); // mac149 A1
    return unit;
}
static BOOL (*lcOrigAUAudioStart)(id, SEL, NSError **);
static BOOL LCMicAUAudioHeld130 = NO;
static BOOL LCMicAUAudioStart(id self, SEL _cmd, NSError **err) {
    // mac149 修 demand 误记:只有通话类(VP/RemoteIO)start 才占麦;
    // 纯播放 AUAudioUnit 以前也 Acquire,害失焦被 demand>0 豁免永不暂停。
    NSMutableDictionary *st134 = LCAUAudioState134(self, YES);
    OSType sub134 = [st134[@"subtype"] unsignedIntValue];
    BOOL call134 = sub134 == kAudioUnitSubType_VoiceProcessingIO ||
                   sub134 == kAudioUnitSubType_RemoteIO;
    if (call134 && !LCAudioUnitsApplying134 && ![st134[@"demandHeld"] boolValue]) {
        st134[@"demandHeld"] = @YES; LCMicDemandAcquire("auaudio-start");
    }
    if (!call134 && LCAudioDefocused133 && LCMicDemandActive == 0 &&
        LCMicRelayEnabled() && !LCAudioUnitsApplying134) {
        st134[@"stoppedByUs"] = @YES;
        LCMicAudioProbe130(@"mac149 audio auaudio start suppressed defocused subtype=%@ pid=%d",
                           LCMicFourCC(sub134), getpid());
        if (err) *err = nil;
        return YES;
    }
    BOOL ok = lcOrigAUAudioStart(self, _cmd, err);
    if (ok) { st134[@"running"] = @YES; if (!LCAudioUnitsApplying134) st134[@"stoppedByUs"] = @NO; }
    LCMicProbeLog(@"mic call auaudio startHardware -> %d err=%ld", ok,
                  err && *err ? (long)(*err).code : 0L);
    return ok;
}
static void (*lcOrigAUAudioStop)(id, SEL);
static void LCMicAUAudioStop(id self, SEL _cmd) {
    NSMutableDictionary *st134 = LCAUAudioState134(self, NO);
    if (st134 && [st134[@"demandHeld"] boolValue]) {
        st134[@"demandHeld"] = @NO; LCMicDemandRelease("auaudio-stop");
    }
    if (st134 && !LCAudioUnitsApplying134) { st134[@"running"] = @NO; st134[@"stoppedByUs"] = @NO; }
    LCMicProbeLog(@"mic call auaudio stopHardware");
    lcOrigAUAudioStop(self, _cmd);
}
static BOOL (*lcOrigSetVPEnabled)(id, SEL, BOOL, NSError **);
static BOOL LCMicSetVPEnabled(id self, SEL _cmd, BOOL enabled, NSError **err) {
    LCMicEngineVPEnabled130 = enabled;
    if (enabled) LCMicPrewarmNote130("engine-voiceprocessing"); // mac149 A1 设置不占麦,start 才 Acquire
    BOOL ok = lcOrigSetVPEnabled(self, _cmd, enabled, err);
    LCMicProbeLog(@"mic call engine setVoiceProcessingEnabled=%d -> %d err=%ld",
                  enabled, ok, err && *err ? (long)(*err).code : 0L);
    return ok;
}
static void LCInstallMicProbe(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Class sess = [AVAudioSession class];
        lcOrigSetCategory = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(setCategory:error:)));
        LCMicSwizzle(sess, @selector(setCategory:error:), (IMP)LCMicSetCategory);
        lcOrigSetCategoryMode = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(setCategory:mode:options:error:)));
        LCMicSwizzle(sess, @selector(setCategory:mode:options:error:), (IMP)LCMicSetCategoryMode);
        lcOrigSetActive = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(setActive:error:)));
        LCMicSwizzle(sess, @selector(setActive:error:), (IMP)LCMicSetActive);
        lcOrigSetActiveOpts = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(setActive:withOptions:error:)));
        LCMicSwizzle(sess, @selector(setActive:withOptions:error:), (IMP)LCMicSetActiveOpts);
        lcOrigReqPerm = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(requestRecordPermission:)));
        LCMicSwizzle(sess, @selector(requestRecordPermission:), (IMP)LCMicReqPerm);
        Class rec = [AVAudioRecorder class];
        lcOrigRecorderInit = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(initWithURL:settings:error:)));
        LCMicSwizzle(rec, @selector(initWithURL:settings:error:), (IMP)LCMicRecorderInit);
        lcOrigRecorderRecord = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(record)));
        LCMicSwizzle(rec, @selector(record), (IMP)LCMicRecorderRecord);
        lcOrigRecorderRecordFor = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(recordForDuration:)));
        LCMicSwizzle(rec, @selector(recordForDuration:), (IMP)LCMicRecorderRecordFor);
        lcOrigRecorderStop = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(stop)));
        LCMicSwizzle(rec, @selector(stop), (IMP)LCMicRecorderStop);
        lcOrigRecorderIsRecording = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(isRecording)));
        LCMicSwizzle(rec, @selector(isRecording), (IMP)LCMicRecorderIsRecording);
        lcOrigRecorderCurrentTime = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(currentTime)));
        LCMicSwizzle(rec, @selector(currentTime), (IMP)LCMicRecorderCurrentTime);
        lcOrigRecorderPrepare = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(prepareToRecord)));
        LCMicSwizzle(rec, @selector(prepareToRecord), (IMP)LCMicRecorderPrepare);
        lcOrigRecorderPause = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(pause)));
        LCMicSwizzle(rec, @selector(pause), (IMP)LCMicRecorderPause);
        lcOrigRecorderDelete = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(deleteRecording)));
        LCMicSwizzle(rec, @selector(deleteRecording), (IMP)LCMicRecorderDelete);
        lcOrigRecorderAvgPower = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(averagePowerForChannel:)));
        LCMicSwizzle(rec, @selector(averagePowerForChannel:), (IMP)LCMicRecorderAvgPower);
        lcOrigRecorderPeakPower = (void *)method_getImplementation(class_getInstanceMethod(rec, @selector(peakPowerForChannel:)));
        LCMicSwizzle(rec, @selector(peakPowerForChannel:), (IMP)LCMicRecorderPeakPower);
        lcOrigRecordPermission = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(recordPermission)));
        LCMicSwizzle(sess, @selector(recordPermission), (IMP)LCMicRecordPermission);
        lcOrigInputAvailable = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(isInputAvailable)));
        LCMicSwizzle(sess, @selector(isInputAvailable), (IMP)LCMicInputAvailable);
        lcOrigInputChannels = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(inputNumberOfChannels)));
        LCMicSwizzle(sess, @selector(inputNumberOfChannels), (IMP)LCMicInputChannels);
        lcOrigMaxInputChannels = (void *)method_getImplementation(class_getInstanceMethod(sess, @selector(maximumInputNumberOfChannels)));
        LCMicSwizzle(sess, @selector(maximumInputNumberOfChannels), (IMP)LCMicMaxInputChannels);
        Class auaudio = NSClassFromString(@"AUAudioUnit");
        if (auaudio) {
            lcOrigAUAudioInit = (void *)method_getImplementation(class_getInstanceMethod(auaudio, @selector(initWithComponentDescription:options:error:)));
            LCMicSwizzle(auaudio, @selector(initWithComponentDescription:options:error:), (IMP)LCMicAUAudioInit);
            lcOrigAUAudioStart = (void *)method_getImplementation(class_getInstanceMethod(auaudio, @selector(startHardwareAndReturnError:)));
            LCMicSwizzle(auaudio, @selector(startHardwareAndReturnError:), (IMP)LCMicAUAudioStart);
            lcOrigAUAudioStop = (void *)method_getImplementation(class_getInstanceMethod(auaudio, @selector(stopHardware)));
            LCMicSwizzle(auaudio, @selector(stopHardware), (IMP)LCMicAUAudioStop);
        }
        Class inputNode = NSClassFromString(@"AVAudioInputNode");
        if (inputNode) {
            Method vpm = class_getInstanceMethod(inputNode, @selector(setVoiceProcessingEnabled:error:));
            if (vpm) {
                lcOrigSetVPEnabled = (void *)method_getImplementation(vpm);
                LCMicSwizzle(inputNode, @selector(setVoiceProcessingEnabled:error:), (IMP)LCMicSetVPEnabled);
            }
        }
        Class eng = [AVAudioEngine class];
        lcOrigEngineStart = (void *)method_getImplementation(class_getInstanceMethod(eng, @selector(startAndReturnError:)));
        LCMicSwizzle(eng, @selector(startAndReturnError:), (IMP)LCMicEngineStart);
        Class node = [AVAudioNode class];
        lcOrigInstallTap = (void *)method_getImplementation(class_getInstanceMethod(node, @selector(installTapOnBus:bufferSize:format:block:)));
        LCMicSwizzle(node, @selector(installTapOnBus:bufferSize:format:block:), (IMP)LCMicInstallTap);
        lcOrigRemoveTap = (void *)method_getImplementation(class_getInstanceMethod(node, @selector(removeTapOnBus:)));
        LCMicSwizzle(node, @selector(removeTapOnBus:), (IMP)LCMicRemoveTap);
        lcOrigEngineStop = (void *)method_getImplementation(class_getInstanceMethod(eng, @selector(stop)));
        LCMicSwizzle(eng, @selector(stop), (IMP)LCMicEngineStop);
        lcOrigEnginePrepare = (void *)method_getImplementation(class_getInstanceMethod(eng, @selector(prepare)));
        LCMicSwizzle(eng, @selector(prepare), (IMP)LCMicEnginePrepare);
        lcOrigEngineInputNode = (void *)method_getImplementation(class_getInstanceMethod(eng, @selector(inputNode)));
        LCMicSwizzle(eng, @selector(inputNode), (IMP)LCMicEngineInputNode);
        Class capAudio = NSClassFromString(@"AVCaptureAudioDataOutput");
        if (capAudio) {
            lcOrigCaptureAudioDelegate = (void *)method_getImplementation(class_getInstanceMethod(capAudio, @selector(setSampleBufferDelegate:queue:)));
            LCMicSwizzle(capAudio, @selector(setSampleBufferDelegate:queue:), (IMP)LCMicCaptureAudioDelegate);
        }
        // 无条件留痕：开关读不到时日志本身也要能证明装过、读到什么。
        {
            NSString *gp = [NSUserDefaults lcAppGroupPath];
            if (gp.length) {
                NSString *path = [gp stringByAppendingPathComponent:@"guest-probe.log"];
                if (![[NSFileManager defaultManager] fileExistsAtPath:path])
                    [[NSFileManager defaultManager] createFileAtPath:path contents:nil attributes:nil];
                NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
                if (fh) { @try { [fh seekToEndOfFile];
                    [fh writeData:[[NSString stringWithFormat:
                        @"[guest pid=%d mic] mic probe/relay installed probe=%d relay=%d suite=%@\n",
                        getpid(), LCMicProbeEnabled(), LCMicRelayEnabled(),
                        LCGuestAppGroupID() ?: @"-"] dataUsingEncoding:NSUTF8StringEncoding]];
                } @catch (__unused NSException *e) {} [fh closeFile]; }
            }
        }
        // mac149 直达媒体钩:全客体 AVPlayer/AVAudioPlayer 登记。
        Class avp = [AVPlayer class];
        lcOrigAVPlayerPlay = (void *)method_getImplementation(class_getInstanceMethod(avp, @selector(play)));
        LCMicSwizzle(avp, @selector(play), (IMP)LCAVPlayerPlay133);
        lcOrigAVPlayerPause = (void *)method_getImplementation(class_getInstanceMethod(avp, @selector(pause)));
        LCMicSwizzle(avp, @selector(pause), (IMP)LCAVPlayerPause133);
        lcOrigAVPlayerSetRate = (void *)method_getImplementation(class_getInstanceMethod(avp, @selector(setRate:)));
        LCMicSwizzle(avp, @selector(setRate:), (IMP)LCAVPlayerSetRate133);
        Method prm = class_getInstanceMethod(avp, @selector(playImmediatelyAtRate:));
        if (prm) {
            lcOrigAVPlayerPlayRate = (void *)method_getImplementation(prm);
            LCMicSwizzle(avp, @selector(playImmediatelyAtRate:), (IMP)LCAVPlayerPlayRate133);
        }
        Class ava = [AVAudioPlayer class];
        lcOrigAVAudioPlay = (void *)method_getImplementation(class_getInstanceMethod(ava, @selector(play)));
        LCMicSwizzle(ava, @selector(play), (IMP)LCAVAudioPlay133);
        lcOrigAVAudioPause = (void *)method_getImplementation(class_getInstanceMethod(ava, @selector(pause)));
        LCMicSwizzle(ava, @selector(pause), (IMP)LCAVAudioPause133);
        lcOrigAVAudioStop = (void *)method_getImplementation(class_getInstanceMethod(ava, @selector(stop)));
        LCMicSwizzle(ava, @selector(stop), (IMP)LCAVAudioStop133);
        // mac149 CADisplayLink 登记钩(类方法):播放器全找不到时冻结兜底。
        Method dlm133 = class_getClassMethod([CADisplayLink class],
                                             @selector(displayLinkWithTarget:selector:));
        if (dlm133) {
            lcOrigDisplayLink133 = (void *)method_getImplementation(dlm133);
            method_setImplementation(dlm133, (IMP)LCDisplayLinkCreate133);
        }
        // mac149 A4 失焦广播观察者+真中断恢复观察者,只装一次。
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
            NULL, LCAudioFocusDarwin133,
            CFSTR("com.kdt.livecontainer.audiofocus"), NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately);
        [[NSNotificationCenter defaultCenter]
            addObserverForName:AVAudioSessionInterruptionNotification
            object:nil queue:[NSOperationQueue mainQueue]
            usingBlock:^(NSNotification *note) { LCAudioRealInterruption133(note); }];
        LCMicProbeLog(@"mic probe/relay installed probe=%d relay=%d suite=%@",
            LCMicProbeEnabled(), LCMicRelayEnabled(), LCGuestAppGroupID() ?: @"-");
    });
}


__attribute__((constructor))
static void LCBeautyInit(void) {
    if (!NSUserDefaults.lcGuestAppId) return;
    swizzle(AVCaptureVideoDataOutput.class,
        @selector(setSampleBufferDelegate:queue:),
        @selector(lc_setSampleBufferDelegate:queue:));
    swizzle(AVCaptureVideoPreviewLayer.class,
        @selector(initWithSession:), @selector(lc_initWithSession:));
    LCBeautyLog(@"hooks installed liveProcess=%d beauty=%d vcam=%d probe=%d mirror=%d suite=%@ groupPath=%@",
        NSUserDefaults.isLiveProcess, LCBeautyOn(), LCVCamOn(),
        [LCBeautyDefaults() boolForKey:@"LCMicProbe"],
        [LCBeautyDefaults() boolForKey:@"LCBeautyMirror"],
        LCGuestAppGroupID() ?: @"-", [NSUserDefaults lcAppGroupPath] ?: @"-");
    LCInstallMicProbe(); // 客体入口装麦克风探针/转发，无条件日志在安装内
    LCBeautyBallStart();
}

// mac149 retrigger build
// mac149 retrigger build 3
// mac149 retrigger build 4
