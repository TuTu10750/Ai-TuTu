// LCStyle.h — 线条画动漫风格（Line-art anime）色板与组件
// 米白纸底 / 墨黑描边 / 赛璐璐色块 / 圆润线稿
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

static inline UIColor *LCPaper(void)      { return [UIColor colorWithRed:0.973 green:0.957 blue:0.910 alpha:1.0]; } // 米白纸
static inline UIColor *LCPaper2(void)     { return [UIColor colorWithRed:0.941 green:0.918 blue:0.855 alpha:1.0]; } // 纸阴影
static inline UIColor *LCInk(void)        { return [UIColor colorWithRed:0.129 green:0.145 blue:0.188 alpha:1.0]; } // 墨黑
static inline UIColor *LCInkSoft(void)    { return [UIColor colorWithRed:0.29 green:0.30 blue:0.35 alpha:1.0]; }
static inline UIColor *LCRed(void)        { return [UIColor colorWithRed:0.961 green:0.318 blue:0.333 alpha:1.0]; } // 赛璐璐红
static inline UIColor *LCBlue(void)       { return [UIColor colorWithRed:0.267 green:0.545 blue:0.878 alpha:1.0]; }
static inline UIColor *LCGold(void)       { return [UIColor colorWithRed:0.988 green:0.749 blue:0.208 alpha:1.0]; }
static inline UIColor *LCGreen(void)      { return [UIColor colorWithRed:0.298 green:0.716 blue:0.412 alpha:1.0]; }
static inline UIColor *LCMuted(void)      { return [UIColor colorWithRed:0.55 green:0.56 blue:0.60 alpha:1.0]; }

// 描边按钮：色块填充 + 墨线 + 粗体字
static inline void LCStyleButton(UIButton *b, UIColor *fill, CGFloat radius) {
    b.backgroundColor = fill;
    b.layer.cornerRadius = radius;
    b.layer.borderWidth = 1.8;
    b.layer.borderColor = LCInk().CGColor;
    b.titleLabel.font = [UIFont boldSystemFontOfSize:12.5];
    [b setTitleColor:LCInk() forState:UIControlStateNormal];
    b.layer.shadowColor = LCInk().CGColor;
    b.layer.shadowOpacity = 0.18;
    b.layer.shadowRadius = 2;
    b.layer.shadowOffset = CGSizeMake(0, 2);
}

// 输入框：白底 + 墨线
static inline void LCStyleField(UITextField *f) {
    f.backgroundColor = [UIColor whiteColor];
    f.textColor = LCInk();
    f.layer.cornerRadius = 8;
    f.layer.borderWidth = 1.5;
    f.layer.borderColor = LCInkSoft().CGColor;
    f.font = [UIFont systemFontOfSize:13];
}

NS_ASSUME_NONNULL_END
