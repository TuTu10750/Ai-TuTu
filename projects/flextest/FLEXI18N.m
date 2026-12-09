//
//  FLEXI18N.m — 运行时把 FLEX 界面英文换成中文（调用侧，0 swizzle）
//  容错：㊀ 精确全串匹配 + 代码样式串永不匹配；㊁ 单条 @try/@catch 隔离；㊂ 只改文字不动结构；㊃ 翻不出保持英文
//
#import "FLEXI18N.h"
#import "FLEXI18NDict.h"
#import <objc/runtime.h>

extern void BHFTLog(NSString *fmt, ...);

static NSDictionary<NSString *, NSString *> *gDict = nil;
static NSTimer *gTimer = nil;
static __weak UIWindow *gRoot = nil;
static long gTotalReplaced = 0;

// 词典只建一次（C 字符串对 → NSDictionary）
static NSDictionary<NSString *, NSString *> *BHFTDict(void) {
    if (gDict) return gDict;
    NSMutableDictionary *d = [NSMutableDictionary dictionaryWithCapacity:(NSUInteger)kFLEXI18NPairCount];
    for (int i = 0; i < kFLEXI18NPairCount; i++) {
        NSString *en = [NSString stringWithUTF8String:kFLEXI18NPairs[i].en];
        NSString *zh = [NSString stringWithUTF8String:kFLEXI18NPairs[i].zh];
        if (en && zh) d[en] = zh;
    }
    gDict = [d copy];
    return gDict;
}

// ㊀：只有“纯界面词”才允许匹配；含代码/路径/数值特征的串一律拒
static BOOL BHFTIsPlainUILabel(NSString *s) {
    if (!s || s.length == 0 || s.length > 60) return NO;
    // ㊀ 与任务书一致：只拒 . ( ) : / { } 这七个字符（L-4 补齐 ")"，不再额外拒双空格/纯数字）
    static NSCharacterSet *bad = nil;
    if (!bad) bad = [NSCharacterSet characterSetWithCharactersInString:@".():/{}"];
    if ([s rangeOfCharacterFromSet:bad].location != NSNotFound) return NO;
    return YES;
}

// 返回替换后的中文；不匹配返回 nil
static NSString *BHFTLookup(NSString *s) {
    if (!BHFTIsPlainUILabel(s)) return nil;
    return BHFTDict()[s];
}

// 单条替换（㊁ 每条各自 @try/@catch，失败只记一行并跳过）
static BOOL BHFTReplaceLabel(id obj, NSString *what, NSString * (^getter)(void), void (^setter)(NSString *)) {
    @try {
        NSString *cur = getter();
        NSString *zh = BHFTLookup(cur);
        if (!zh) return NO;
        setter(zh);
        return YES;
    } @catch (NSException *e) {
        BHFTLog(@"[BHFlexTest] i18n skip %@: %@", what ?: @"?", e.reason ?: @"exception");
        return NO;
    }
}

static void BHFTScanView(UIView *v, long *replaced, long *skipped) {
    if (!v) return;
    @try {
        if ([v isKindOfClass:[UILabel class]]) {
            UILabel *l = (UILabel *)v;
            if (BHFTReplaceLabel(l, @"UILabel.text",
                                 ^NSString *{ return l.text; },
                                 ^(NSString *s){ l.text = s; })) (*replaced)++;
            else if (l.text.length) (*skipped)++;
        } else if ([v isKindOfClass:[UIButton class]]) {
            UIButton *b = (UIButton *)v;
            UIControlState states[] = { UIControlStateNormal, UIControlStateHighlighted, UIControlStateSelected, UIControlStateDisabled };
            for (int i = 0; i < 4; i++) {
                UIControlState st = states[i];
                NSString *cur = [b titleForState:st];
                NSString *zh = BHFTLookup(cur);
                if (zh) {
                    @try { [b setTitle:zh forState:st]; (*replaced)++; }
                    @catch (NSException *e) { BHFTLog(@"[BHFlexTest] i18n skip UIButton.title: %@", e.reason ?: @"exception"); (*skipped)++; }
                } else if (cur.length) {
                    (*skipped)++;
                }
            }
        } else if ([v isKindOfClass:[UITextField class]]) {
            UITextField *tf = (UITextField *)v;
            if (BHFTReplaceLabel(tf, @"UITextField.placeholder",
                                 ^NSString *{ return tf.placeholder; },
                                 ^(NSString *s){ tf.placeholder = s; })) (*replaced)++;
            else if (tf.placeholder.length) (*skipped)++;
        } else if ([v isKindOfClass:[UISearchBar class]]) {
            UISearchBar *sb = (UISearchBar *)v;
            if (BHFTReplaceLabel(sb, @"UISearchBar.placeholder",
                                 ^NSString *{ return sb.placeholder; },
                                 ^(NSString *s){ sb.placeholder = s; })) (*replaced)++;
            else if (sb.placeholder.length) (*skipped)++;
        } else if ([v isKindOfClass:[UITableViewCell class]]) {
            UITableViewCell *c = (UITableViewCell *)v;
            UILabel *tl = c.textLabel;
            if (tl) {
                if (BHFTReplaceLabel(tl, @"UITableViewCell.textLabel",
                                     ^NSString *{ return tl.text; },
                                     ^(NSString *s){ tl.text = s; })) (*replaced)++;
                else if (tl.text.length) (*skipped)++;
            }
        } else if ([v isKindOfClass:[UISegmentedControl class]]) {
            UISegmentedControl *sc = (UISegmentedControl *)v;
            for (NSUInteger i = 0; i < sc.numberOfSegments; i++) {
                NSString *cur = [sc titleForSegmentAtIndex:i];
                NSString *zh = BHFTLookup(cur);
                if (zh) { @try { [sc setTitle:zh forSegmentAtIndex:i]; (*replaced)++; } @catch (NSException *e) { (*skipped)++; } }
                else if (cur.length) (*skipped)++;
            }
        } else if ([v isKindOfClass:[UINavigationBar class]]) {
            UINavigationBar *nb = (UINavigationBar *)v;
            NSString *cur = nb.topItem.title;
            NSString *zh = BHFTLookup(cur);
            if (zh) { @try { nb.topItem.title = zh; (*replaced)++; } @catch (NSException *e) { (*skipped)++; } }
            else if (cur.length) (*skipped)++;
        }
    } @catch (NSException *e) {
        BHFTLog(@"[BHFlexTest] i18n skip view %@: %@", NSStringFromClass([v class]), e.reason ?: @"exception");
    }
    NSArray<UIView *> *kids = [v subviews];
    for (UIView *k in kids) BHFTScanView(k, replaced, skipped);
}

// 一次全量扫描：从 explorerWindow 开始
static void BHFTScanNow(void) {
    UIWindow *root = gRoot;
    if (!root) return;
    @try {
        long replaced = 0, skipped = 0;
        BHFTScanView(root, &replaced, &skipped);
        gTotalReplaced += replaced;
        BHFTLog(@"[BHFlexTest] i18n scan replaced=%ld skipped=%ld dict=%d", replaced, skipped, kFLEXI18NPairCount);
        BHFTLog(@"[BHFlexTest] i18n total replaced=%ld", gTotalReplaced);
    } @catch (NSException *e) {
        BHFTLog(@"[BHFlexTest] i18n scan aborted: %@", e.reason ?: @"exception");
    }
}

void FLEXI18NStart(UIWindow *explorerWindow) {
    if (!explorerWindow) return;
    gRoot = explorerWindow;
    if (gTimer) { [gTimer invalidate]; gTimer = nil; }
    BHFTScanNow();
    // 守卫自检：词典 key 必须全部过守卫（L-4 补字符后回归确认）
    long rejected = 0;
    for (NSString *k in BHFTDict().allKeys) { if (!BHFTIsPlainUILabel(k)) rejected++; }
    BHFTLog(@"[BHFlexTest] i18n guard selfcheck rejected=%ld dict=%d", rejected, kFLEXI18NPairCount);
    gTimer = [NSTimer scheduledTimerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *t) {
        if (!gRoot) { [t invalidate]; return; }
        BHFTScanNow();
    }];
    BHFTLog(@"[BHFlexTest] i18n start dict=%d interval=0.5s", kFLEXI18NPairCount);
}

void FLEXI18NStop(void) {
    if (gTimer) { [gTimer invalidate]; gTimer = nil; }
    gRoot = nil;
    BHFTLog(@"[BHFlexTest] i18n stop total=%ld", gTotalReplaced);
}