// LCStyle.h — Dokkan Battle 风格（橙黄渐变 + 半调网点 + 深海军蓝倒角）
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

NS_ASSUME_NONNULL_BEGIN

static inline UIColor *LCPaper(void)   { return [UIColor colorWithRed:0.949 green:0.949 blue:0.957 alpha:1.0]; } // #f2f2f4
static inline UIColor *LCPaper2(void)  { return [UIColor colorWithRed:0.878 green:0.882 blue:0.894 alpha:1.0]; }
static inline UIColor *LCInk(void)     { return [UIColor colorWithRed:0.078 green:0.082 blue:0.110 alpha:1.0]; } // #14151c
static inline UIColor *LCInkSoft(void) { return [UIColor colorWithRed:0.45 green:0.46 blue:0.50 alpha:1.0]; }
static inline UIColor *LCRed(void)     { return [UIColor colorWithRed:0.941 green:0.314 blue:0.243 alpha:1.0]; }
static inline UIColor *LCBlue(void)    { return [UIColor colorWithRed:0.247 green:0.525 blue:0.847 alpha:1.0]; }
static inline UIColor *LCGold(void)    { return [UIColor colorWithRed:0.949 green:0.569 blue:0.0 alpha:1.0]; }
static inline UIColor *LCGreen(void)   { return [UIColor colorWithRed:0.298 green:0.716 blue:0.412 alpha:1.0]; }
static inline UIColor *LCMuted(void)   { return [UIColor colorWithRed:0.376 green:0.380 blue:0.612 alpha:1.0]; }
static inline UIColor *LCOrange(void)  { return [UIColor colorWithRed:1.0 green:0.596 blue:0.110 alpha:1.0]; }
static inline UIColor *LCNavy(void)    { return [UIColor colorWithRed:0.137 green:0.169 blue:0.251 alpha:1.0]; }

// 标题栏：橙黄渐变 + 半调网点
static inline void LCApplyHeader(UIView *bar) {
    bar.backgroundColor = LCOrange();
    CAGradientLayer *g = [CAGradientLayer layer];
    g.frame = bar.bounds;
    g.colors = @[(__bridge id)[UIColor colorWithRed:1.0 green:0.788 blue:0.235 alpha:1.0].CGColor,
                 (__bridge id)[UIColor colorWithRed:1.0 green:0.624 blue:0.110 alpha:1.0].CGColor];
    g.startPoint = CGPointMake(0.5, 0);
    g.endPoint = CGPointMake(0.5, 1);
    [bar.layer insertSublayer:g atIndex:0];
    // 半调网点
    UIGraphicsBeginImageContextWithOptions(bar.bounds.size, NO, 0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:1.0 alpha:0.16].CGColor);
    for (CGFloat y = 3; y < bar.bounds.size.height; y += 7) {
        for (CGFloat x = 3; x < bar.bounds.size.width; x += 7) {
            CGContextFillEllipseInRect(ctx, CGRectMake(x, y, 1.4, 1.4));
        }
    }
    UIImage *dots = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    UIImageView *dv = [[UIImageView alloc] initWithFrame:bar.bounds];
    dv.image = dots;
    dv.userInteractionEnabled = NO;
    dv.tag = 9911;
    [bar addSubview:dv];
}

// 分区标签：橙黄小条 + 黑字
static inline void LCApplyLabelBar(UILabel *l) {
    l.backgroundColor = LCOrange();
    l.textColor = LCInk();
    l.font = [UIFont boldSystemFontOfSize:9.5];
    l.layer.borderWidth = 1.5;
    l.layer.borderColor = LCInk().CGColor;
    l.textAlignment = NSTextAlignmentLeft;
    l.adjustsFontSizeToFitWidth = NO;
    l.numberOfLines = 1;
    l.clipsToBounds = YES;
}

// 按钮：深海军蓝倒角 + 硬投影
static inline void LCStyleButton(UIButton *b, UIColor *fill, CGFloat radius) {
    UIColor *navy = fill ?: LCNavy();
    b.backgroundColor = navy;
    b.layer.cornerRadius = radius;
    b.layer.borderWidth = 1.8;
    b.layer.borderColor = LCInk().CGColor;
    b.titleLabel.font = [UIFont boldSystemFontOfSize:12];
    [b setTitleColor:[UIColor colorWithWhite:0.95 alpha:1.0] forState:UIControlStateNormal];
    b.layer.shadowColor = LCInk().CGColor;
    b.layer.shadowOpacity = 0.35;
    b.layer.shadowRadius = 0;
    b.layer.shadowOffset = CGSizeMake(0, 2.5);
}

// 输入框：白底 + 灰边
static inline void LCStyleField(UITextField *f) {
    f.backgroundColor = [UIColor whiteColor];
    f.textColor = LCInk();
    f.layer.cornerRadius = 2;
    f.layer.borderWidth = 1.6;
    f.layer.borderColor = [UIColor colorWithRed:0.60 green:0.63 blue:0.71 alpha:1.0].CGColor;
    f.font = [UIFont boldSystemFontOfSize:12.5];
}

NS_ASSUME_NONNULL_END