//
//  BHWhite109Fix.m — 白块 EXP7：筛选钉到身边页 VC 视图（build 074W109EXP7）
//
//  EXP6 真机：高度/切页完美跟原版，但滑动时筛选被遮挡；日志 pin winAfter y=199 ≠ 132
//  → header 在滚动内容里随 contentOffset 平移，钉在 header 内永远跟滚动走。
//
//  EXP7 做法（门控 = BHSwitch_no_nearby_ad 去广开关，开=修，关=全透传）：
//    1) p_totalHeight 277→168 / sync 钳 168 / header setFrame 钉 {0,0,宽,168}（保留）
//    2) 筛选 BDTabSwitchView 改钉到身边页 VC 的 view（header 的 nextResponder 链找 VC），
//       滚动层之外，frame {15,132,425,27}，窗口坐标即 132
//    3) 筛选下方加不透明白底 backing {0,110,440,58}，挡列表穿透
//    4) header layoutSubviews / refreshUI 持续校验补钉；离页随 VC view 一起隐藏
//
#import "BHWhite109Fix.h"
#import <objc/runtime.h>
#import <objc/message.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
extern BOOL BHSwitchEnabled(NSString *key);

#define WHITE_BLOCK_109     109.0
#define WHITE_BLOCK_277     277.0
#define WHITE_BLOCK_TARGET  (WHITE_BLOCK_277 - WHITE_BLOCK_109)   // 168.0

static NSString *const kSwitchKey = @"BHSwitch_no_nearby_ad";

static BOOL W5SwitchOn(void) { return BHSwitchEnabled(kSwitchKey); }

static NSString *W5Norm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static id W5Obj(id o, NSString *name) {
    if (!o) return nil;
    SEL s = NSSelectorFromString(name);
    if (![o respondsToSelector:s]) return nil;
    @try { return ((id (*)(id, SEL))objc_msgSend)(o, s); } @catch (__unused NSException *e) { return nil; }
}

static NSString *W5Fstr(UIView *v) {
    if (!v) return @"(nil)";
    CGRect f = v.frame;
    return [NSString stringWithFormat:@"{%.1f,%.1f,%.1f,%.1f}", f.origin.x, f.origin.y, f.size.width, f.size.height];
}

static NSString *W5WStr(UIView *v) {
    if (!v || !v.window) return @"(no-window)";
    CGRect w = [v.superview convertRect:v.frame toView:v.window];
    return [NSString stringWithFormat:@"{%.1f,%.1f,%.1f,%.1f}", w.origin.x, w.origin.y, w.size.width, w.size.height];
}

#pragma mark - 1) p_totalHeight 277 -> 168

static double (*gW5_pTotalOrig)(id, SEL) = NULL;
static unsigned long gW5Hit = 0, gW5Pass = 0;

static double w5_pTotalHeight(id self, SEL _cmd) {
    double ret = gW5_pTotalOrig ? gW5_pTotalOrig(self, _cmd) : -1.0;
    BOOL sw = W5SwitchOn();
    double out = ret;
    if (sw && fabs(ret - WHITE_BLOCK_277) < 0.01) {
        out = WHITE_BLOCK_TARGET;
        gW5Hit++;
        BHLog(@"[BHWhite109] hit tag=074W109EXP7 self=%p ret=%.1f returned=%.1f delta=%.1f n=%lu",
              (__bridge void *)self, ret, out, ret - out, (unsigned long)gW5Hit);
    } else {
        gW5Pass++;
        if (gW5Pass <= 20) {
            BHLog(@"[BHWhite109] pass tag=074W109EXP7 self=%p ret=%.1f returned=%.1f nearbyAd=%d n=%lu",
                  (__bridge void *)self, ret, out, sw ? 1 : 0, (unsigned long)gW5Pass);
        }
    }
    return out;
}

#pragma mark - 2) synchronizeTopHeaderWithHeight: 恒钳 168

static void (*gW5_syncOrig)(id, SEL, double) = NULL;
static int gW5_syncLog = 0;

static void w5_syncTopHeader(id self, SEL _cmd, double h) {
    double pass = h;
    BOOL sw = W5SwitchOn();
    if (sw) pass = WHITE_BLOCK_TARGET;   // 168.0，杀变大变小
    if (gW5_syncLog < 20) {
        gW5_syncLog++;
        BHLog(@"[BHWhite109] sync tag=074W109EXP7 n=%d nearAd=%@ hOrig=%.1f hPass=%.1f", gW5_syncLog, sw ? @"on" : @"off", h, pass);
    }
    if (gW5_syncOrig) gW5_syncOrig(self, _cmd, pass);
}

#pragma mark - 3) 筛选钉到 VC 视图（滚动层之外）

static __weak UIView *gW7Row = nil;
static __weak UIView *gW7Backing = nil;
static BOOL gW5_inPin = NO;
static BOOL gW5_hadRow = NO;
static BOOL gW7_backingOffLogged = NO;

static UIView *W7FindRow(UIView *root, int depth) {
    if (!root || depth > 8) return nil;
    NSString *cn = NSStringFromClass([root class]);
    if ([cn containsString:@"TabSwitchView"] || [cn containsString:@"TabSwitch"]) return root;
    for (UIView *s in root.subviews) {
        UIView *r = W7FindRow(s, depth + 1);
        if (r) return r;
    }
    return nil;
}

// 从 header 沿 nextResponder 链找所属 VC（不写死类名，子类/包装也能找到）
static UIViewController *W7FindVC(UIView *v) {
    id r = v;
    int guard = 0;
    while (r && guard++ < 64) {
        if ([r isKindOfClass:[UIViewController class]]) return (UIViewController *)r;
        r = [r nextResponder];
    }
    return nil;
}

static void W7RemoveBacking(void) {
    UIView *b = gW7Backing;
    if (b) {
        [b removeFromSuperview];
        gW7Backing = nil;
        if (!gW7_backingOffLogged) {
            gW7_backingOffLogged = YES;
            BHLog(@"[BHWhite109] backing tag=074W109EXP7 removed (gate off)");
        }
    }
}

// 门控开：筛选 reparent 到 VC view（找不到 VC 退回 header），frame 钉死，底下垫白底
// 日志只记真纠正
static void W7Pin(UIView *header, UIView *topFix) {
    @try {
        if (!header || gW5_inPin) return;
        if (!W5SwitchOn()) { W7RemoveBacking(); return; }
        gW7_backingOffLogged = NO;

        // 宿主树里能找到的就是权威行；找不到则沿用我们已钉到 VC 上的那行
        UIView *found = W7FindRow(header, 0);
        if (!found) found = W7FindRow(topFix, 0);
        UIView *row = found;
        if (!row) {
            UIView *ours = gW7Row;
            if (ours && ours.superview) row = ours;
        } else if (gW7Row && gW7Row != row && gW7Row.superview) {
            // 宿主新建了一行：旧行摘掉，防重影
            [gW7Row removeFromSuperview];
        }
        if (!row) {
            if (gW5_hadRow) {
                gW5_hadRow = NO;
                BHLog(@"[BHWhite109] pin tag=074W109EXP7 row=(lost) header=%@ — 本帧未找到，等下次布局", W5Fstr(header));
            }
            return;
        }
        gW7Row = row;

        UIViewController *vc = W7FindVC(header);
        UIView *host = (vc && vc.view) ? vc.view : header;
        BOOL toVC = (host != header);
        NSString *hostName = toVC ? NSStringFromClass([vc class]) : @"header";

        NSString *cls = NSStringFromClass([row class]);
        NSString *fBefore = W5Fstr(row);
        NSString *wBefore = W5WStr(row);
        BOOL wasHidden = row.hidden;

        gW5_inPin = YES;
        BOOL reparented = NO;
        if (row.superview != host) {
            [row removeFromSuperview];
            [host addSubview:row];
            reparented = YES;
        }
        CGRect target = CGRectMake(15.0, 132.0, 425.0, 27.0);
        BOOL moved = !CGRectEqualToRect(row.frame, target);
        if (moved) row.frame = target;
        if (wasHidden) row.hidden = NO;

        // 白底：垫在筛选正下方，挡列表穿透
        BOOL backingNew = NO, backingMoved = NO;
        UIView *backing = gW7Backing;
        CGFloat bw = host.bounds.size.width;
        if (bw <= 0.5) bw = 440.0;
        if (bw > 440.0) bw = 440.0;
        CGRect bTarget = CGRectMake(0.0, 110.0, bw, 58.0);
        if (!backing) {
            backing = [[UIView alloc] init];
            backing.backgroundColor = [UIColor whiteColor];
            backing.userInteractionEnabled = NO;
            backing.frame = bTarget;
            gW7Backing = backing;
            [host insertSubview:backing belowSubview:row];
            backingNew = YES;
        } else {
            if (backing.superview != host) {
                [backing removeFromSuperview];
                [host insertSubview:backing belowSubview:row];
                backingMoved = YES;
            }
            if (!CGRectEqualToRect(backing.frame, bTarget)) { backing.frame = bTarget; backingMoved = YES; }
            if (backing.hidden) { backing.hidden = NO; backingMoved = YES; }
        }
        [host bringSubviewToFront:row];
        gW5_inPin = NO;

        BOOL corrected = reparented || moved || wasHidden || backingNew || backingMoved;
        if (corrected) {
            gW5_hadRow = YES;
            BHLog(@"[BHWhite109] pin tag=074W109EXP7 row=%@ host=%@ reparented=%d moved=%d hiddenReset=%d backing=%d/%d backingFrame=%@ frameBefore=%@ frameAfter=%@ winBefore=%@ winAfter=%@",
                  cls, hostName, reparented ? 1 : 0, moved ? 1 : 0, wasHidden ? 1 : 0,
                  backingNew ? 1 : 0, backingMoved ? 1 : 0, W5Fstr(backing), fBefore, W5Fstr(row), wBefore, W5WStr(row));
        }
    } @catch (__unused NSException *e) {}
}

#pragma mark - 4) BDNearbyHeaderView setFrame: 恒 {0,0,宽,168}

static void (*gW5_setFrameOrig)(id, SEL, CGRect) = NULL;
static int gW5_frameLog = 0;

static void w5_headerSetFrame(UIView *self, SEL _cmd, CGRect r) {
    CGRect out = r;
    BOOL sw = W5SwitchOn();
    if (sw) {
        CGFloat w = r.size.width;
        if (w <= 0.5) w = self.superview ? self.superview.bounds.size.width : 0.0;
        out = CGRectMake(0.0, 0.0, w, WHITE_BLOCK_TARGET);
    }
    if (gW5_frameLog < 20) {
        gW5_frameLog++;
        BHLog(@"[BHWhite109] header tag=074W109EXP7 n=%d nearAd=%@ orig=%@ pass=%@",
              gW5_frameLog, sw ? @"on" : @"off", W5Fstr((UIView *)self),
              [NSString stringWithFormat:@"{%.1f,%.1f,%.1f,%.1f}", out.origin.x, out.origin.y, out.size.width, out.size.height]);
    }
    if (gW5_setFrameOrig) ((void (*)(id, SEL, CGRect))gW5_setFrameOrig)(self, _cmd, out);
    if (sw) W7Pin(self, self.superview);
}

#pragma mark - 5) BDNearbyHeaderView layoutSubviews：持续校验

static void (*gW5_layoutOrig)(id, SEL) = NULL;

static void w5_headerLayoutSubviews(UIView *self, SEL _cmd) {
    if (gW5_layoutOrig) ((void (*)(id, SEL))gW5_layoutOrig)(self, _cmd);
    if (!W5SwitchOn()) return;
    W7Pin(self, self.superview);
}

#pragma mark - 6) refreshUI：校验筛选位置

static void (*gW5_refreshOrig)(id, SEL) = NULL;

static void w5_refreshUI(id self, SEL _cmd) {
    if (gW5_refreshOrig) gW5_refreshOrig(self, _cmd);
    UIView *topFix = (UIView *)self;
    UIView *hdr = (UIView *)W5Obj(self, @"emptyHeader");
    W7Pin(hdr, topFix);
}

#pragma mark - 安装

static void W5Install(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHWhite109] install %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = W5Norm(enc), *ne = W5Norm([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHWhite109] install %@ expected=%@ actual=%@ sim_match=0 installed=0 (STOP)", label, expect,
              enc ? @(enc) : @"(null)");
        return;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHWhite109] install %@ expected=%@ actual=%s sim_match=1 installed=1 orig=%p", label, expect, enc, (void *)cur);
}

// 本类没有自有实现（继承自 UIView）时只 class_addMethod 到本类，绝不动 UIView 的 Method
static void W5EnsureOwnMethod(Class cls, SEL sel, const char *expect, IMP repl, IMP *origOut, NSString *label) {
    if (!cls) { BHLog(@"[BHWhite109] install %@ installed=0 reason=class absent", label); return; }
    Method inherited = class_getInstanceMethod(cls, sel);
    const char *enc = inherited ? method_getTypeEncoding(inherited) : NULL;
    NSString *na = W5Norm(enc), *ne = W5Norm(expect);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!inherited || !sim) {
        BHLog(@"[BHWhite109] install %@ expected=%@ actual=%@ sim_match=0 installed=0 (STOP)", label, @(expect),
              enc ? @(enc) : @"(null)");
        return;
    }
    IMP orig = method_getImplementation(inherited);
    if (origOut) *origOut = orig;
    BOOL defined = NO;
    unsigned int cnt = 0;
    Method *list = class_copyMethodList(cls, &cnt);
    for (unsigned int i = 0; i < cnt; i++) {
        if (method_getName(list[i]) == sel) { defined = YES; break; }
    }
    if (list) free(list);
    BOOL ok = NO;
    if (defined) {
        method_setImplementation(inherited, repl);
        ok = YES;
    } else {
        ok = class_addMethod(cls, sel, repl, enc);
    }
    BHLog(@"[BHWhite109] install %@ actual=%s sim_match=1 definedSelf=%d addMethod=%d installed=%d orig=%p super=%@",
          label, enc, defined ? 1 : 0, defined ? 0 : 1, ok ? 1 : 0, (void *)orig,
          NSStringFromClass(class_getSuperclass(cls)) ?: @"(nil)");
}

void BHWhite109FixInstall(void) {
    Class topFix = NSClassFromString(@"BDNearbyTopFixView");
    if (!topFix) { BHLog(@"[BHWhite109] install aborted: BDNearbyTopFixView absent"); return; }
    BHLog(@"[BHWhite109] install begin build=074W109EXP7 switch=%@ target=%.1f row={15,132,425,27} backing={0,110,440,58}",
          kSwitchKey, WHITE_BLOCK_TARGET);
    W5Install(topFix, @"p_totalHeight", @"d@:", (IMP)w5_pTotalHeight, (IMP *)&gW5_pTotalOrig, @"W109EXP7.p_totalHeight");
    W5Install(topFix, @"refreshUI", @"v@:", (IMP)w5_refreshUI, (IMP *)&gW5_refreshOrig, @"W109EXP7.refreshUI(pin)");
    Class subVC = NSClassFromString(@"BDNearbyMakeFriendsSubPageController");
    W5Install(subVC, @"synchronizeTopHeaderWithHeight:", @"v@:d", (IMP)w5_syncTopHeader, (IMP *)&gW5_syncOrig, @"W109EXP7.synchronizeTopHeaderWithHeight");
    Class headerCls = NSClassFromString(@"BDNearbyHeaderView");
    W5EnsureOwnMethod(headerCls, @selector(setFrame:), "v@:{CGRect={CGPoint=dd}{CGSize=dd}}",
                      (IMP)w5_headerSetFrame, (IMP *)&gW5_setFrameOrig, @"W109EXP7.header.setFrame");
    W5EnsureOwnMethod(headerCls, @selector(layoutSubviews), "v@:",
                      (IMP)w5_headerLayoutSubviews, (IMP *)&gW5_layoutOrig, @"W109EXP7.header.layoutSubviews");
    BHLog(@"[BHWhite109] install end tag=074W109EXP7 target=%.1f", WHITE_BLOCK_TARGET);
}
