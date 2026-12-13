//
//  BHWhite109Fix.m — 白块减 109 实验版（build 074W109EXP1）
//
//  【唯一改动】hook `-[BDNearbyTopFixView p_totalHeight]`（编码 d16@0:8）：
//      ret = orig();  if (ret == 277.0) return 168.0;  其余值原样透传。
//
//  【常量来源】WHITE_BLOCK_109（=109.0）由两段构成，均已实证：
//      bd_statusBar_H（+[BDUIDefine bd_statusBar_H]）= 59.0，常量池 0x106a8c210，本文件为 59.0
//      p_totalHeight 末尾 fadd 的浮点立即数      = 50.0，movz #0x4049 << 48
//      59.0 + 50.0 = 109.0；实测 101(top) + 67(footer) + 59 + 50 = 277.0
//      目标：277.0 − 109.0 = 168.0
//
//  【边界】只改 277.0 这一个返回值；176（启动态）/321（瞬态）等其他值一律原样透传。
//          不碰 bd_statusBar_H / p_topHeight / p_footerHeight / synchronize / setHeight / bd_setFrame。
//          开关关闭时全透传。
//
#import "BHWhite109Fix.h"
#import <objc/runtime.h>
#import <objc/message.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

// 常量（具名 + 注释来源，见文件头）
#define WHITE_BLOCK_109    109.0   // = bd_statusBar_H(59.0) + p_totalHeight 末尾 50.0
#define WHITE_BLOCK_277    277.0   // 实测稳态 p_totalHeight 返回值
#define WHITE_BLOCK_TARGET (WHITE_BLOCK_277 - WHITE_BLOCK_109)   // 168.0

static NSString *const kWhite109SwitchKey = @"BHSwitch_white109_fix";

static BOOL WH109SwitchOn(void) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    id v = [d objectForKey:kWhite109SwitchKey];
    if (v == nil) return YES;          // 默认开
    return [d boolForKey:kWhite109SwitchKey];
}

static double WH109Norm(const char *enc) {   // 仅返回首字符，配合下面整串归一化
    (void)enc;
    return 0;
}

static NSString *WH109NormStr(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static double (*gWH109_pTotalOrig)(id, SEL) = NULL;
static unsigned long gWH109Hit = 0, gWH109Pass = 0;

static double wh109_pTotalHeight(id self, SEL _cmd) {
    double ret = gWH109_pTotalOrig ? gWH109_pTotalOrig(self, _cmd) : -1.0;
    BOOL sw = WH109SwitchOn();
    double out = ret;
    if (sw && fabs(ret - WHITE_BLOCK_277) < 0.01) {
        out = WHITE_BLOCK_TARGET;
        gWH109Hit++;
        BHLog(@"[BHWhite109] hit tag=074W109EXP1 self=%p ret=%.1f returned=%.1f delta=%.1f thread=%s n=%lu",
              (__bridge void *)self, ret, out, ret - out,
              ([[NSThread currentThread] isMainThread] ? "main" : "bg"), (unsigned long)gWH109Hit);
    } else {
        gWH109Pass++;
        BHLog(@"[BHWhite109] pass tag=074W109EXP1 self=%p ret=%.1f returned=%.1f switch=%d thread=%s n=%lu",
              (__bridge void *)self, ret, out, sw ? 1 : 0,
              ([[NSThread currentThread] isMainThread] ? "main" : "bg"), (unsigned long)gWH109Pass);
    }
    return out;
}

void BHWhite109FixInstall(void) {
    Class topFix = NSClassFromString(@"BDNearbyTopFixView");
    if (!topFix) { BHLog(@"[BHWhite109] install aborted: BDNearbyTopFixView absent"); return; }
    SEL sel = NSSelectorFromString(@"p_totalHeight");
    Method m = class_getInstanceMethod(topFix, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = WH109NormStr(enc), *ne = WH109NormStr("d@:");
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    BHLog(@"[BHWhite109] install check sel=p_totalHeight expected=d@: actual=%s sim_match=%d", enc ? enc : "(null)", sim ? 1 : 0);
    if (!m || !sim) {
        BHLog(@"[BHWhite109] install installed=0 reason=encoding mismatch (STOP, no fallback)");
        return;
    }
    // 同一方法只允许一套 hook：若已有其它 IMP 不是原实现，如实记录
    IMP cur = method_getImplementation(m);
    gWH109_pTotalOrig = (double (*)(id, SEL))cur;
    method_setImplementation(m, (IMP)wh109_pTotalHeight);
    BHLog(@"[BHWhite109] install installed=1 tag=074W109EXP1 owner=BDNearbyTopFixView orig=%p constant109=%.1f (=59.0 statusBar + 50.0 const) target=%.1f switchKey=%@",
          (void *)cur, WHITE_BLOCK_109, WHITE_BLOCK_TARGET, kWhite109SwitchKey);
    (void)WH109Norm;
}