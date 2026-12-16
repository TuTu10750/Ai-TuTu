#import "LCAutoClickCanvas.h"
#import <QuartzCore/QuartzCore.h>
#import "LCStyle.h"

static UIColor *LCNodeColor(NSString *type) {
    if ([type isEqualToString:@"start"]) return LCBlue();
    if ([type isEqualToString:@"tap"]) return LCGold();
    if ([type isEqualToString:@"wait"]) return LCMuted();
    return LCGreen();
}

static NSString *LCNodeActionText(NSDictionary *node) {
    NSString *type = node[@"type"] ?: @"find";
    if ([type isEqualToString:@"start"]) return @"开始";
    if ([type isEqualToString:@"tap"]) return @"固定坐标点击";
    if ([type isEqualToString:@"wait"]) return @"只等待";
    NSString *action = node[@"action"] ?: @"text";
    if ([action isEqualToString:@"fixed"]) return @"固定坐标";
    if ([action isEqualToString:@"wait"]) return @"只等待";
    return @"点文字中心";
}

static NSString *LCNodeRegionText(NSString *r) {
    if ([r isEqualToString:@"top"]) return @"上半屏";
    if ([r isEqualToString:@"middle"]) return @"中间";
    if ([r isEqualToString:@"bottom"]) return @"下半屏";
    return @"全屏";
}

#pragma mark - Node card

@interface LCAutoClickNodeCard : UIView
@property (nonatomic, copy) NSString *nodeId;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subLabel;
@property (nonatomic, copy) void (^onTap)(NSString *nodeId);
@property (nonatomic, copy) void (^onKeyword)(NSString *nodeId);
@property (nonatomic, copy) void (^onMove)(NSString *nodeId, CGPoint center);
@end

@implementation LCAutoClickNodeCard

- (instancetype)initWithNode:(NSMutableDictionary *)node {
    self = [super initWithFrame:CGRectMake([node[@"x"] doubleValue], [node[@"y"] doubleValue], 110, 50)];
    if (!self) return nil;
    _nodeId = node[@"id"];
    NSString *type = node[@"type"] ?: @"find";
    self.backgroundColor = LCPaper();
    self.layer.cornerRadius = 14;
    self.layer.borderWidth = 2.0;
    self.layer.borderColor = LCInk().CGColor;
    self.layer.shadowColor = LCInk().CGColor;
    self.layer.shadowOpacity = 0.28;
    self.layer.shadowRadius = 5;
    self.layer.shadowOffset = CGSizeMake(0, 3);
    UIView *accent = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 5, 50)];
    accent.backgroundColor = LCNodeColor(type);
    accent.layer.cornerRadius = 2;
    [self addSubview:accent];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(8, 5, 78, 18)];
    _titleLabel.text = node[@"title"] ?: @"新步骤";
    _titleLabel.font = [UIFont boldSystemFontOfSize:11.5];
    _titleLabel.textColor = LCInk();
    _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [self addSubview:_titleLabel];

    _subLabel = [[UILabel alloc] initWithFrame:CGRectMake(8, 22, 94, 25)];
    _subLabel.numberOfLines = 2;
    _subLabel.font = [UIFont systemFontOfSize:8.5];
    _subLabel.textColor = LCInkSoft();
    NSString *region = LCNodeRegionText(node[@"region"] ?: @"full");
    _subLabel.text = [NSString stringWithFormat:@"%@ · %@\n等 %.1fs · 重试 %@", LCNodeActionText(node), region,
                      [node[@"wait"] doubleValue] ?: 1.5, node[@"retry"] ?: @3];
    [self addSubview:_subLabel];

    UILabel *orderLabel = [[UILabel alloc] initWithFrame:CGRectMake(88, 4, 18, 15)];
    orderLabel.text = [NSString stringWithFormat:@"%ld", (long)([node[@"order"] integerValue] ?: 0)];
    orderLabel.textAlignment = NSTextAlignmentCenter;
    orderLabel.font = [UIFont boldSystemFontOfSize:9];
    orderLabel.textColor = LCPaper();
    orderLabel.backgroundColor = LCInk();
    orderLabel.layer.cornerRadius = 5;
    orderLabel.layer.masksToBounds = YES;
    [self addSubview:orderLabel];

    UIButton *kw = [UIButton buttonWithType:UIButtonTypeSystem];
    kw.frame = CGRectMake(88, 30, 18, 15);
    [kw setTitle:@"词" forState:UIControlStateNormal];
    kw.titleLabel.font = [UIFont boldSystemFontOfSize:9];
    [kw setTitleColor:LCInk() forState:UIControlStateNormal];
    kw.backgroundColor = LCBlue();
    kw.layer.cornerRadius = 5;
    kw.layer.borderWidth = 1.2;
    kw.layer.borderColor = LCInk().CGColor;
    [kw addTarget:self action:@selector(keywordTapped:) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:kw];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped:)];
    [self addGestureRecognizer:tap];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(panned:)];
    [self addGestureRecognizer:pan];
    return self;
}

- (void)tapped:(id)s {
    if (self.onTap) self.onTap(self.nodeId);
}

- (void)keywordTapped:(id)s {
    if (self.onKeyword) self.onKeyword(self.nodeId);
}

- (void)panned:(UIPanGestureRecognizer *)p {
    CGPoint d = [p translationInView:self.superview];
    self.center = CGPointMake(self.center.x + d.x, self.center.y + d.y);
    [p setTranslation:CGPointZero inView:self.superview];
    self.center = CGPointMake(MAX(60, MIN(640, self.center.x)), MAX(30, MIN(670, self.center.y)));
    if (self.onMove) self.onMove(self.nodeId, self.center);
}

@end

#pragma mark - Keyword branch card

@interface LCAutoClickKeywordCard : UIView
@property (nonatomic, strong) NSMutableDictionary *node;
@property (nonatomic, strong) UITextView *wordView;
@property (nonatomic, copy) void (^onSave)(NSArray<NSString *> *words);
@property (nonatomic, copy) void (^onCancel)(void);
@end

@implementation LCAutoClickKeywordCard

- (instancetype)initWithFrame:(CGRect)frame node:(NSMutableDictionary *)node {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.node = node;
    self.backgroundColor = LCPaper();
    self.layer.cornerRadius = 16;
    self.layer.borderWidth = 2.0;
    self.layer.borderColor = LCInk().CGColor;
    self.layer.shadowColor = LCInk().CGColor;
    self.layer.shadowOpacity = 0.35;
    self.layer.shadowRadius = 8;

    CGFloat w = frame.size.width;
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(14, 12, w - 28, 24)];
    title.text = [NSString stringWithFormat:@"关键词分支 · %@", node[@"title"] ?: @"新步骤"];
    title.font = [UIFont boldSystemFontOfSize:15];
    title.textColor = LCInk();
    [self addSubview:title];

    UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(14, 40, w - 28, 34)];
    hint.text = @"输入要识别的关键词，多个用 / 分开\n识别到就点这一节点";
    hint.font = [UIFont systemFontOfSize:10.5];
    hint.textColor = LCInkSoft();
    hint.numberOfLines = 2;
    [self addSubview:hint];

    _wordView = [[UITextView alloc] initWithFrame:CGRectMake(14, 80, w - 28, 70)];
    _wordView.backgroundColor = [UIColor whiteColor];
    _wordView.textColor = LCInk();
    _wordView.font = [UIFont systemFontOfSize:13];
    _wordView.layer.cornerRadius = 9;
    _wordView.layer.borderWidth = 1.6;
    _wordView.layer.borderColor = LCInkSoft().CGColor;
    NSArray *aliases = node[@"aliases"];
    _wordView.text = [aliases isKindOfClass:NSArray.class] ? [aliases componentsJoinedByString:@" / "] : (node[@"title"] ?: @"");
    [self addSubview:_wordView];

    NSArray *items = @[@"取消", @"保存"];
    for (NSInteger i = 0; i < 2; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(14 + i * (w - 28) / 2.0, 160, (w - 28) / 2.0 - 6, 34);
        [b setTitle:items[i] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont boldSystemFontOfSize:13];
        b.backgroundColor = (i == 1) ? LCBlue() : LCPaper2();
        LCStyleButton(b, (i == 1) ? LCBlue() : LCPaper2(), 9);
        b.tag = i;
        [b addTarget:self action:@selector(act:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:b];
    }
    return self;
}

- (void)act:(UIButton *)b {
    [self endEditing:YES];
    if (b.tag == 0) {
        if (self.onCancel) self.onCancel();
        return;
    }
    NSString *txt = self.wordView.text ?: @"";
    NSCharacterSet *seps = [NSCharacterSet characterSetWithCharactersInString:@"/,，\n"];
    NSMutableArray *words = [NSMutableArray array];
    for (NSString *s in [txt componentsSeparatedByCharactersInSet:seps]) {
        NSString *t = [s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (t.length) [words addObject:t];
    }
    if (self.onSave) self.onSave(words);
}

@end

#pragma mark - Point picker

@interface LCAutoClickPointPicker : UIView
@property (nonatomic, copy) void (^onPick)(CGFloat xPct, CGFloat yPct);
@property (nonatomic, copy) void (^onCancel)(void);
@property (nonatomic, strong) UILabel *hint;
@end

@implementation LCAutoClickPointPicker

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.28];
    self.userInteractionEnabled = YES;

    _hint = [[UILabel alloc] initWithFrame:CGRectMake(12, frame.size.height - 96, frame.size.width - 24, 52)];
    _hint.backgroundColor = LCInk();
    _hint.textColor = LCPaper();
    _hint.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    _hint.textAlignment = NSTextAlignmentCenter;
    _hint.numberOfLines = 2;
    _hint.layer.cornerRadius = 12;
    _hint.layer.borderWidth = 2;
    _hint.layer.borderColor = LCGold().CGColor;
    _hint.layer.masksToBounds = YES;
    _hint.text = @"点画面任意位置取点\n点此提示条取消";
    [self addSubview:_hint];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped:)];
    [self addGestureRecognizer:tap];
    return self;
}

- (void)tapped:(UITapGestureRecognizer *)g {
    CGPoint p = [g locationInView:self];
    if (CGRectContainsPoint(self.hint.frame, p)) {
        if (self.onCancel) self.onCancel();
        [self removeFromSuperview];
        return;
    }
    CGFloat xp = MIN(1.0, MAX(0.0, p.x / MAX(1.0, self.bounds.size.width)));
    CGFloat yp = MIN(1.0, MAX(0.0, p.y / MAX(1.0, self.bounds.size.height)));
    if (self.onPick) self.onPick(xp, yp);
    [self removeFromSuperview];
}

@end
#pragma mark - Color picker

@interface LCAutoColorPicker : UIView
@property (nonatomic, copy) void (^onPick)(NSString *hex);
@property (nonatomic, copy) void (^onCancel)(void);
@property (nonatomic, strong) UIImage *image;
@property (nonatomic, strong) UILabel *hint;
@property (nonatomic, strong) UIView *preview;
@end

@implementation LCAutoColorPicker

- (instancetype)initWithFrame:(CGRect)frame image:(UIImage *)image {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.image = image;
    self.backgroundColor = UIColor.blackColor;
    UIImageView *bg = [[UIImageView alloc] initWithFrame:self.bounds];
    bg.image = image;
    bg.contentMode = UIViewContentModeScaleToFill;
    [self addSubview:bg];

    _hint = [[UILabel alloc] initWithFrame:CGRectMake(12, frame.size.height - 96, frame.size.width - 24, 52)];
    _hint.backgroundColor = LCInk();
    _hint.textColor = LCPaper();
    _hint.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    _hint.textAlignment = NSTextAlignmentCenter;
    _hint.numberOfLines = 2;
    _hint.layer.cornerRadius = 12;
    _hint.layer.borderWidth = 2;
    _hint.layer.borderColor = LCGold().CGColor;
    _hint.layer.masksToBounds = YES;
    _hint.text = @"点画面任意位置取颜色\n点此提示条取消";
    [self addSubview:_hint];

    _preview = [[UIView alloc] initWithFrame:CGRectMake(16, 60, 44, 44)];
    _preview.backgroundColor = UIColor.clearColor;
    _preview.layer.cornerRadius = 22;
    _preview.layer.borderWidth = 3;
    _preview.layer.borderColor = UIColor.whiteColor.CGColor;
    [self addSubview:_preview];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped:)];
    [self addGestureRecognizer:tap];
    return self;
}

- (NSString *)hexAtPoint:(CGPoint)pt {
    if (!self.image) return nil;
    CGFloat sx = self.image.size.width / MAX(1.0, self.bounds.size.width);
    CGFloat sy = self.image.size.height / MAX(1.0, self.bounds.size.height);
    CGPoint ip = CGPointMake(pt.x * sx, pt.y * sy);
    UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat defaultFormat];
    f.scale = 1.0; f.opaque = NO;
    UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(1, 1) format:f];
    UIImage *one = [r imageWithActions:^(UIGraphicsImageRendererContext *c) {
        [self.image drawAtPoint:CGPointMake(-ip.x, -ip.y)];
    }];
    CGImageRef cg = one.CGImage;
    if (!cg) return nil;
    unsigned char buf[4] = {0};
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(buf, 1, 1, 8, 4, cs, kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(ctx, CGRectMake(0, 0, 1, 1), cg);
    CGContextRelease(ctx); CGColorSpaceRelease(cs);
    return [NSString stringWithFormat:@"#%02X%02X%02X", buf[0], buf[1], buf[2]];
}

- (void)tapped:(UITapGestureRecognizer *)g {
    CGPoint p = [g locationInView:self];
    if (CGRectContainsPoint(self.hint.frame, p)) {
        if (self.onCancel) self.onCancel();
        [self removeFromSuperview];
        return;
    }
    NSString *hex = [self hexAtPoint:p];
    if (hex) {
        self.preview.backgroundColor = [self colorFromHex:hex];
        self.hint.text = [NSString stringWithFormat:@"已取 %@  再点确认", hex];
        if (self.onPick) self.onPick(hex);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self removeFromSuperview];
        });
    }
}

- (UIColor *)colorFromHex:(NSString *)hex {
    NSString *h = [hex stringByReplacingOccurrencesOfString:@"#" withString:@""];
    unsigned int rgb = 0;
    if (h.length >= 6) { NSScanner *sc = [NSScanner scannerWithString:h]; [sc scanHexInt:&rgb]; }
    return [UIColor colorWithRed:((rgb>>16)&0xFF)/255.0 green:((rgb>>8)&0xFF)/255.0 blue:(rgb&0xFF)/255.0 alpha:1.0];
}

@end
#pragma mark - Node picker

@interface LCAutoClickNodePickerView : UIView
@property (nonatomic, copy) void (^onPick)(NSString *nodeId);
@property (nonatomic, strong) NSMutableDictionary *orderToId;
@end

@implementation LCAutoClickNodePickerView

- (instancetype)initWithFrame:(CGRect)frame nodes:(NSArray<NSMutableDictionary *> *)nodes currentId:(NSString *)currentId selectedId:(NSString *)selectedId {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = LCPaper();
    _orderToId = [NSMutableDictionary dictionary];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(12, 10, frame.size.width - 60, 26)];
    title.text = @"选跳到哪一步";
    title.font = [UIFont boldSystemFontOfSize:15];
    title.textColor = LCInk();
    [self addSubview:title];
    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(frame.size.width - 52, 6, 44, 34);
    [close setTitle:@"关闭" forState:UIControlStateNormal];
    [close addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:close];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 44, frame.size.width, frame.size.height - 44)];
    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 7;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:10],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-10],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:8],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-10],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-20]
    ]];
    [scroll addSubview:stack];
    [self addSubview:scroll];

    UIButton *stop = [UIButton buttonWithType:UIButtonTypeSystem];
    [stop setTitle:@"停住 · 不跳到其他节点" forState:UIControlStateNormal];
    stop.titleLabel.font = [UIFont boldSystemFontOfSize:12.5];
    LCStyleButton(stop, LCPaper2(), 9);
    [stop.heightAnchor constraintEqualToConstant:40].active = YES;
    [stop addTarget:self action:@selector(stopTapped) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:stop];

    for (NSMutableDictionary *n in nodes) {
        if ([n[@"id"] isEqualToString:currentId]) continue;
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        NSString *t = [NSString stringWithFormat:@"第 %ld 步 · %@", (long)[n[@"order"] integerValue], n[@"title"] ?: @"新步骤"];
        [b setTitle:t forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont boldSystemFontOfSize:12.5];
        b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        b.contentEdgeInsets = UIEdgeInsetsMake(0, 12, 0, 12);
        BOOL on = [n[@"id"] isEqualToString:selectedId];
        LCStyleButton(b, on ? LCBlue() : LCPaper2(), 9);
        [b.heightAnchor constraintEqualToConstant:42].active = YES;
        b.tag = [n[@"order"] integerValue];
        self.orderToId[@(b.tag)] = n[@"id"];
        [b addTarget:self action:@selector(nodeTapped:) forControlEvents:UIControlEventTouchUpInside];
        [stack addArrangedSubview:b];
    }
    return self;
}

- (void)nodeTapped:(UIButton *)b {
    NSString *nid = self.orderToId[@(b.tag)];
    if (self.onPick) self.onPick(nid);
    [self removeFromSuperview];
}

- (void)closeTapped { [self removeFromSuperview]; }
- (void)stopTapped { if (self.onPick) self.onPick(nil); [self removeFromSuperview]; }
@end

#pragma mark - Node settings

@interface LCAutoClickNodeSettings : UIView
@property (nonatomic, strong) NSMutableDictionary *node;
@property (nonatomic, strong) NSArray<NSMutableDictionary *> *allNodes;
@property (nonatomic, copy) void (^onSave)(NSMutableDictionary *node);
@property (nonatomic, copy) void (^onDelete)(NSString *nodeId);
@property (nonatomic, copy) void (^onCancel)(void);
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UIStackView *stack;
@property (nonatomic, strong) UITextView *aliasView;
@property (nonatomic, strong) UISegmentedControl *matchSeg;
@property (nonatomic, strong) UISegmentedControl *regionSeg;
@property (nonatomic, strong) UISegmentedControl *actionSeg;
@property (nonatomic, strong) UITextField *xField;
@property (nonatomic, strong) UITextField *yField;
@property (nonatomic, strong) UITextField *waitField;
@property (nonatomic, strong) UITextField *retryField;
@property (nonatomic, strong) UITextField *orderField;
@property (nonatomic, strong) UITextField *colorField;
@property (nonatomic, strong) UITextField *toleranceField;
@property (nonatomic, strong) UIView *colorRow;
@property (nonatomic, strong) UIButton *nextButton;
@property (nonatomic, strong) UIButton *failButton;
@property (nonatomic, copy) NSArray *nextOptions;
@property (nonatomic, copy) NSArray *failOptions;
@property (nonatomic, assign) NSInteger nextIndex;
@property (nonatomic, assign) NSInteger failIndex;
@end

@implementation LCAutoClickNodeSettings

- (instancetype)initWithFrame:(CGRect)frame node:(NSMutableDictionary *)node allNodes:(NSArray<NSMutableDictionary *> *)allNodes {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = LCPaper();
    self.layer.borderWidth = 2;
    self.layer.borderColor = LCInk().CGColor;
    self.node = node;
    self.allNodes = allNodes;

    UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, frame.size.width, 40)];
    bar.backgroundColor = LCInk();
    LCApplyHeader(bar);
    [self addSubview:bar];
    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    back.frame = CGRectMake(4, 4, 58, 32);
    [back setTitle:@"‹ 画布" forState:UIControlStateNormal];
    back.titleLabel.font = [UIFont boldSystemFontOfSize:12.5];
    [back setTitleColor:LCPaper() forState:UIControlStateNormal];
    [back addTarget:self action:@selector(cancelTapped) forControlEvents:UIControlEventTouchUpInside];
    [bar addSubview:back];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(66, 6, frame.size.width - 128, 28)];
    title.text = [NSString stringWithFormat:@"节点 · %@", node[@"title"] ?: @"新步骤"];
    title.font = [UIFont boldSystemFontOfSize:14];
    title.textColor = UIColor.whiteColor;
    title.shadowColor = [UIColor colorWithRed:0.48 green:0.24 blue:0.0 alpha:1.0];
    title.shadowOffset = CGSizeMake(0, 1);
    title.lineBreakMode = NSLineBreakByTruncatingTail;
    [bar addSubview:title];

    _scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 40, frame.size.width, frame.size.height - 40)];
    _scroll.alwaysBounceVertical = YES;
    [self addSubview:_scroll];

    _stack = [[UIStackView alloc] init];
    _stack.axis = UILayoutConstraintAxisVertical;
    _stack.spacing = 5;
    _stack.translatesAutoresizingMaskIntoConstraints = NO;
    [_scroll addSubview:_stack];
    [NSLayoutConstraint activateConstraints:@[
        [_stack.leadingAnchor constraintEqualToAnchor:_scroll.contentLayoutGuide.leadingAnchor constant:9],
        [_stack.trailingAnchor constraintEqualToAnchor:_scroll.contentLayoutGuide.trailingAnchor constant:-9],
        [_stack.topAnchor constraintEqualToAnchor:_scroll.contentLayoutGuide.topAnchor constant:8],
        [_stack.bottomAnchor constraintEqualToAnchor:_scroll.contentLayoutGuide.bottomAnchor constant:-10],
        [_stack.widthAnchor constraintEqualToAnchor:_scroll.frameLayoutGuide.widthAnchor constant:-18]
    ]];

    // 识别词：单行紧凑输入
    _aliasView = [[UITextView alloc] init];
    _aliasView.backgroundColor = [UIColor whiteColor];
    _aliasView.textColor = LCInk();
    _aliasView.font = [UIFont systemFontOfSize:12.5];
    _aliasView.layer.cornerRadius = 8;
    _aliasView.layer.borderWidth = 1.5;
    _aliasView.layer.borderColor = LCInkSoft().CGColor;
    _aliasView.textContainerInset = UIEdgeInsetsMake(5, 5, 5, 5);
    NSArray *aliases = node[@"aliases"];
    _aliasView.text = [aliases isKindOfClass:NSArray.class] ? [aliases componentsJoinedByString:@" / "] : (node[@"title"] ?: @"");
    [_aliasView.heightAnchor constraintEqualToConstant:38].active = YES;
    [_stack addArrangedSubview:[self label:@"要找的字（/ 分隔）"]];
    [_stack addArrangedSubview:_aliasView];

    // 怎么认 + 在哪找 并排
    UIStackView *row1 = [self hstack];
    UIStackView *c1 = [self vstackWith:[self label:@"怎么认"]];
    _matchSeg = [[UISegmentedControl alloc] initWithItems:@[@"完全", @"包含"]];
    _matchSeg.selectedSegmentIndex = [node[@"match"] isEqualToString:@"contains"] ? 1 : 0;
    [_matchSeg.heightAnchor constraintEqualToConstant:28].active = YES;
    [c1 addArrangedSubview:_matchSeg];
    UIStackView *c2 = [self vstackWith:[self label:@"在哪找"]];
    _regionSeg = [[UISegmentedControl alloc] initWithItems:@[@"全屏", @"上", @"中", @"下"]];
    NSString *region = node[@"region"] ?: @"full";
    _regionSeg.selectedSegmentIndex = [region isEqualToString:@"top"] ? 1 : ([region isEqualToString:@"middle"] ? 2 : ([region isEqualToString:@"bottom"] ? 3 : 0));
    [_regionSeg.heightAnchor constraintEqualToConstant:28].active = YES;
    [c2 addArrangedSubview:_regionSeg];
    [row1 addArrangedSubview:c1];
    [row1 addArrangedSubview:c2];
    [_stack addArrangedSubview:row1];

    // 动作：识别后点 / 直接点坐标 / 只等待 / 认颜色点
    [_stack addArrangedSubview:[self label:@"动作"]];
    _actionSeg = [[UISegmentedControl alloc] initWithItems:@[@"识别点", @"点坐标", @"只等待", @"认颜色"]];
    NSString *type = node[@"type"] ?: @"find";
    if ([type isEqualToString:@"tap"]) _actionSeg.selectedSegmentIndex = 1;
    else if ([type isEqualToString:@"wait"]) _actionSeg.selectedSegmentIndex = 2;
    else if ([type isEqualToString:@"color"]) _actionSeg.selectedSegmentIndex = 3;
    else _actionSeg.selectedSegmentIndex = 0;
    [_actionSeg.heightAnchor constraintEqualToConstant:30].active = YES;
    [_actionSeg addTarget:self action:@selector(actionChanged) forControlEvents:UIControlEventValueChanged];
    [_stack addArrangedSubview:_actionSeg];

    // 颜色行（认颜色时显示）：颜色值 + 容差 + 取色
    _colorRow = [[UIView alloc] init];
    UIStackView *cr = [self hstack];
    _colorField = [[UITextField alloc] init];
    _toleranceField = [[UITextField alloc] init];
    UIStackView *cf = [self fieldStack:@"颜色 #RRGGBB" field:_colorField value:(node[@"colorHex"] ?: @"#FF0000")];
    _colorField.keyboardType = UIKeyboardTypeASCIICapable;
    _colorField.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
    UIStackView *tf = [self fieldStack:@"容差 0-100" field:_toleranceField value:[NSString stringWithFormat:@"%ld", (long)([node[@"colorTolerance"] integerValue] ?: 25)]];
    [cr addArrangedSubview:cf];
    [cr addArrangedSubview:tf];
    [_colorRow addSubview:cr];
    cr.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [cr.leadingAnchor constraintEqualToAnchor:_colorRow.leadingAnchor],
        [cr.trailingAnchor constraintEqualToAnchor:_colorRow.trailingAnchor],
        [cr.topAnchor constraintEqualToAnchor:_colorRow.topAnchor],
        [cr.bottomAnchor constraintEqualToAnchor:_colorRow.bottomAnchor]
    ]];
    UIButton *pickColor = [self smallButton:@"从当前画面取颜色" action:@selector(pickColorTapped)];
    UIStackView *colorCol = [self vstackWith:_colorRow];
    [colorCol addArrangedSubview:pickColor];
    [_stack addArrangedSubview:colorCol];
    self.colorRow = colorCol;

    // 第几步 + 等待 + 重试 一行三格
    UIStackView *row2 = [self hstack];
    _orderField = [[UITextField alloc] init];
    _waitField = [[UITextField alloc] init];
    _retryField = [[UITextField alloc] init];
    [row2 addArrangedSubview:[self fieldStack:@"第几步" field:_orderField value:[NSString stringWithFormat:@"%ld", (long)([node[@"order"] integerValue] ?: 1)]]];
    [row2 addArrangedSubview:[self fieldStack:@"点完后等(秒)" field:_waitField value:[NSString stringWithFormat:@"%.1f", [node[@"wait"] doubleValue] ?: 1.5]]];
    NSInteger rv = [node[@"retry"] integerValue];
    if (node[@"retry"] == nil) rv = 3;
    [row2 addArrangedSubview:[self fieldStack:@"重试(0=无限)" field:_retryField value:(rv <= 0 ? @"无限" : [NSString stringWithFormat:@"%ld", (long)rv])]];
    [_stack addArrangedSubview:row2];

    // X/Y + 取点
    UIStackView *row3 = [self hstack];
    _xField = [[UITextField alloc] init];
    _yField = [[UITextField alloc] init];
    [row3 addArrangedSubview:[self fieldStack:@"X%" field:_xField value:[NSString stringWithFormat:@"%.0f", [node[@"xpct"] doubleValue] * 100.0]]];
    [row3 addArrangedSubview:[self fieldStack:@"Y%" field:_yField value:[NSString stringWithFormat:@"%.0f", [node[@"ypct"] doubleValue] * 100.0]]];
    [_stack addArrangedSubview:row3];
    [_stack addArrangedSubview:[self smallButton:@"从当前画面取点" action:@selector(pickTapped)]];

    NSMutableArray *nextOptions = [NSMutableArray arrayWithObject:[NSNull null]];
    NSMutableArray *failOptions = [NSMutableArray arrayWithObject:[NSNull null]];
    for (NSMutableDictionary *n in allNodes) {
        if ([n[@"id"] isEqualToString:node[@"id"]]) continue;
        [nextOptions addObject:n[@"id"]];
        [failOptions addObject:n[@"id"]];
    }
    _nextOptions = nextOptions;
    _failOptions = failOptions;
    _nextIndex = [self indexOfId:node[@"next"] inOptions:nextOptions];
    _failIndex = [self indexOfId:node[@"failNext"] inOptions:failOptions];

    UIStackView *row4 = [self hstack];
    UIStackView *nc = [self vstackWith:[self label:@"成功 →"]];
    _nextButton = [self smallButton:[self optionTitle:_nextIndex options:nextOptions] action:@selector(pickNext)];
    [nc addArrangedSubview:_nextButton];
    UIStackView *fc = [self vstackWith:[self label:@"找不到 →"]];
    _failButton = [self smallButton:[self optionTitle:_failIndex options:failOptions] action:@selector(pickFail)];
    [fc addArrangedSubview:_failButton];
    [row4 addArrangedSubview:nc];
    [row4 addArrangedSubview:fc];
    [_stack addArrangedSubview:row4];

    UIStackView *buttons = [self hstack];
    [buttons addArrangedSubview:[self button:@"删除" color:LCRed() action:@selector(deleteTapped)]];
    [buttons addArrangedSubview:[self button:@"取消" color:LCMuted() action:@selector(cancelTapped)]];
    [buttons addArrangedSubview:[self button:@"保存" color:LCBlue() action:@selector(saveTapped)]];
    [_stack addArrangedSubview:buttons];

    [self actionChanged];
    return self;
}

- (UIStackView *)hstack {
    UIStackView *s = [[UIStackView alloc] init];
    s.axis = UILayoutConstraintAxisHorizontal;
    s.spacing = 7;
    s.distribution = UIStackViewDistributionFillEqually;
    return s;
}

- (UIStackView *)vstackWith:(UIView *)first {
    UIStackView *s = [[UIStackView alloc] init];
    s.axis = UILayoutConstraintAxisVertical;
    s.spacing = 3;
    if (first) [s addArrangedSubview:first];
    return s;
}

- (UILabel *)label:(NSString *)text {
    UILabel *l = [[UILabel alloc] init];
    l.text = [@" " stringByAppendingString:(text ?: @"")];
    LCApplyLabelBar(l);
    return l;
}

- (UIStackView *)fieldStack:(NSString *)label field:(UITextField *)f value:(NSString *)value {
    UIStackView *s = [[UIStackView alloc] init];
    s.axis = UILayoutConstraintAxisVertical;
    s.spacing = 4;
    [s addArrangedSubview:[self label:label]];
    f.backgroundColor = [UIColor whiteColor];
    f.textColor = LCInk();
    f.font = [UIFont systemFontOfSize:13];
    f.textAlignment = NSTextAlignmentRight;
    f.keyboardType = UIKeyboardTypeDecimalPad;
    f.layer.cornerRadius = 8;
    f.layer.borderWidth = 1.5;
    f.layer.borderColor = LCInkSoft().CGColor;
    f.text = value;
    UIView *pad = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 8, 30)];
    f.leftView = pad;
    f.leftViewMode = UITextFieldViewModeAlways;
    [f.heightAnchor constraintEqualToConstant:30].active = YES;
    [s addArrangedSubview:f];
    return s;
}

- (UIButton *)smallButton:(NSString *)title action:(SEL)action {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:title forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont boldSystemFontOfSize:12.5];
    LCStyleButton(b, LCPaper2(), 8);
    [b.heightAnchor constraintEqualToConstant:30].active = YES;
    [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return b;
}

- (UIButton *)button:(NSString *)title color:(UIColor *)color action:(SEL)action {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    LCStyleButton(b, color, 9);
    [b.heightAnchor constraintEqualToConstant:34].active = YES;
    [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return b;
}

- (void)actionChanged {
    NSInteger idx = self.actionSeg.selectedSegmentIndex;
    BOOL find = (idx == 0);
    BOOL color = (idx == 3);
    self.aliasView.alpha = find ? 1.0 : 0.35;
    self.aliasView.userInteractionEnabled = find;
    self.matchSeg.enabled = find;
    self.regionSeg.enabled = (find || color);
    self.xField.enabled = (idx != 2);
    self.yField.enabled = (idx != 2);
    self.colorRow.hidden = !color;
}

- (NSInteger)indexOfId:(NSString *)nid inOptions:(NSArray *)opts {
    if (!nid.length) return 0;
    NSUInteger i = [opts indexOfObject:nid];
    return i == NSNotFound ? 0 : (NSInteger)i;
}

- (NSString *)optionTitle:(NSInteger)idx options:(NSArray *)opts {
    if (idx <= 0 || idx >= opts.count) return @"停住";
    NSString *nid = opts[idx];
    for (NSMutableDictionary *n in self.allNodes) {
        if ([n[@"id"] isEqualToString:nid]) return n[@"title"] ?: nid;
    }
    return @"停住";
}

- (void)pickNext { [self showPickerForNext:YES]; }
- (void)pickFail { [self showPickerForNext:NO]; }

- (void)showPickerForNext:(BOOL)next {
    NSArray *options = next ? self.nextOptions : self.failOptions;
    NSInteger idx = next ? self.nextIndex : self.failIndex;
    NSString *selected = (idx > 0 && idx < options.count) ? options[idx] : nil;
    LCAutoClickNodePickerView *p = [[LCAutoClickNodePickerView alloc] initWithFrame:self.bounds
        nodes:self.allNodes currentId:self.node[@"id"] selectedId:selected];
    __weak typeof(self) ws = self;
    p.onPick = ^(NSString *nid) {
        NSInteger i = 0;
        if (nid.length) {
            NSUInteger found = [options indexOfObject:nid];
            if (found != NSNotFound) i = (NSInteger)found;
        }
        if (next) {
            ws.nextIndex = i;
            [ws.nextButton setTitle:[ws optionTitle:i options:ws.nextOptions] forState:UIControlStateNormal];
        } else {
            ws.failIndex = i;
            [ws.failButton setTitle:[ws optionTitle:i options:ws.failOptions] forState:UIControlStateNormal];
        }
    };
    [self addSubview:p];
}

- (void)nextCycle {
    self.nextIndex = (self.nextIndex + 1) % (NSInteger)self.nextOptions.count;
    [self.nextButton setTitle:[self optionTitle:self.nextIndex options:self.nextOptions] forState:UIControlStateNormal];
}

- (void)failCycle {
    self.failIndex = (self.failIndex + 1) % (NSInteger)self.failOptions.count;
    [self.failButton setTitle:[self optionTitle:self.failIndex options:self.failOptions] forState:UIControlStateNormal];
}

- (void)pickColorTapped {
    UIWindow *win = self.window;
    if (!win) return;
    // 隐藏整个画布面板，截一张干净画面，再让用户在冻结的画面上点取颜色
    UIView *canvas = self.superview ?: self;
    BOOL wasHidden = canvas.hidden;
    canvas.hidden = YES;
    UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat defaultFormat];
    f.scale = 1.0; f.opaque = YES;
    UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:win.bounds.size format:f];
    UIImage *shot = [r imageWithActions:^(UIGraphicsImageRendererContext *c) {
        [win drawViewHierarchyInRect:win.bounds afterScreenUpdates:YES];
    }];
    canvas.hidden = wasHidden;
    if (!shot) return;
    LCAutoColorPicker *p = [[LCAutoColorPicker alloc] initWithFrame:win.bounds image:shot];
    __weak typeof(self) ws = self;
    p.onPick = ^(NSString *hex) { ws.colorField.text = hex; };
    [win addSubview:p];
}

- (void)pickTapped {
    UIView *host = self.window ?: self.superview;
    if (!host) return;
    // 取点时把整个设置面板隐藏，露出游戏画面让用户能看见并选点；取完/取消都恢复。
    UIView *panel = self.superview ?: self;
    BOOL wasHidden = panel.hidden;
    panel.hidden = YES;
    LCAutoClickPointPicker *p = [[LCAutoClickPointPicker alloc] initWithFrame:host.bounds];
    __weak typeof(self) ws = self;
    p.onPick = ^(CGFloat xp, CGFloat yp) {
        ws.xField.text = [NSString stringWithFormat:@"%.0f", xp * 100];
        ws.yField.text = [NSString stringWithFormat:@"%.0f", yp * 100];
        panel.hidden = wasHidden;
    };
    p.onCancel = ^{ panel.hidden = wasHidden; };
    [host addSubview:p];
}

- (void)saveTapped {
    NSString *txt = self.aliasView.text ?: @"";
    NSCharacterSet *seps = [NSCharacterSet characterSetWithCharactersInString:@"/,，\n"];
    NSArray *raw = [txt componentsSeparatedByCharactersInSet:seps];
    NSMutableArray *aliases = [NSMutableArray array];
    for (NSString *s in raw) {
        NSString *t = [s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (t.length) [aliases addObject:t];
    }
    if (aliases.count == 0) [aliases addObject:(self.node[@"title"] ?: @"新步骤")];
    self.node[@"aliases"] = aliases;
    self.node[@"title"] = aliases.firstObject;
    BOOL isStart = [self.node[@"type"] isEqualToString:@"start"];
    if (!isStart) {
    self.node[@"match"] = self.matchSeg.selectedSegmentIndex == 1 ? @"contains" : @"exact";
    NSString *region = self.regionSeg.selectedSegmentIndex == 1 ? @"top" : (self.regionSeg.selectedSegmentIndex == 2 ? @"middle" : (self.regionSeg.selectedSegmentIndex == 3 ? @"bottom" : @"full"));
    self.node[@"region"] = region;
    NSInteger act = self.actionSeg.selectedSegmentIndex;
    self.node[@"type"] = (act == 1) ? @"tap" : ((act == 2) ? @"wait" : ((act == 3) ? @"color" : @"find"));
    self.node[@"action"] = (act == 1) ? @"fixed" : ((act == 2) ? @"wait" : ((act == 3) ? @"color" : @"text"));
    if (act == 3) {
        NSString *hex = self.colorField.text ?: @"#FF0000";
        if (![hex hasPrefix:@"#"]) hex = [@"#" stringByAppendingString:hex];
        self.node[@"colorHex"] = hex;
        self.node[@"colorTolerance"] = @(MAX(0, MIN(100, [self.toleranceField.text integerValue])));
    }
    self.node[@"order"] = @(MAX(1, [self.orderField.text integerValue]));
    self.node[@"xpct"] = @(MAX(0.0, MIN(1.0, [self.xField.text doubleValue] / 100.0)));
    self.node[@"ypct"] = @(MAX(0.0, MIN(1.0, [self.yField.text doubleValue] / 100.0)));
    self.node[@"wait"] = @(MAX(0.1, MIN(30.0, [self.waitField.text doubleValue])));
    NSString *rt = [self.retryField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    if (rt.length == 0 || [rt isEqualToString:@"无限"] || [rt isEqualToString:@"∞"] || [rt isEqualToString:@"-1"]) {
        self.node[@"retry"] = @(0);          // 0 = 无限重试，永不跳备用
    } else {
        self.node[@"retry"] = @(MAX(1, MIN(999, [rt integerValue])));
    }
    }
    if (self.nextIndex > 0 && self.nextIndex < self.nextOptions.count) self.node[@"next"] = self.nextOptions[self.nextIndex];
    else [self.node removeObjectForKey:@"next"];
    if (self.failIndex > 0 && self.failIndex < self.failOptions.count) self.node[@"failNext"] = self.failOptions[self.failIndex];
    else [self.node removeObjectForKey:@"failNext"];
    if (self.onSave) self.onSave(self.node);
}

- (void)cancelTapped { if (self.onCancel) self.onCancel(); }
- (void)deleteTapped { if ([self.node[@"type"] isEqualToString:@"start"]) return; if (self.onDelete) self.onDelete(self.node[@"id"]); }

@end

#pragma mark - Global words panel

@interface LCAutoClickGlobalWordsPanel : UIView
@property (nonatomic, strong) UIView *body;
@property (nonatomic, strong) UIView *cardsBox;
@property (nonatomic, strong) UIView *editorBox;
@property (nonatomic, strong) UITextView *editorView;
@property (nonatomic, strong) UILabel *editorTitle;
@property (nonatomic, copy) NSString *editingCat;
@property (nonatomic, strong) NSMutableDictionary *words;
@property (nonatomic, copy) void (^onSave)(void);
@end

@implementation LCAutoClickGlobalWordsPanel

static NSString *LCGWKey(void) { return @"LCAutoClickGlobalWords"; }

- (NSMutableDictionary *)loadWords {
    NSDictionary *saved = [[NSUserDefaults standardUserDefaults] dictionaryForKey:LCGWKey()];
    NSMutableDictionary *m = [NSMutableDictionary dictionary];
    for (NSString *k in @[@"battle", @"noclk", @"must"]) {
        id v = saved[k];
        m[k] = [v isKindOfClass:NSArray.class] ? [v mutableCopy] : [NSMutableArray array];
    }
    return m;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.words = [self loadWords];
    self.backgroundColor = LCPaper();
    self.layer.cornerRadius = 18;
    self.layer.borderWidth = 2.5;
    self.layer.borderColor = LCInk().CGColor;
    self.layer.shadowColor = LCInk().CGColor;
    self.layer.shadowOpacity = 0.45;
    self.layer.shadowRadius = 12;
    self.layer.shadowOffset = CGSizeMake(0, 6);

    CGFloat w = frame.size.width, h = frame.size.height;
    UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 44)];
    bar.backgroundColor = LCInk();
    LCApplyHeader(bar);
    bar.layer.cornerRadius = 18;
    bar.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
    [self addSubview:bar];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(14, 9, w - 74, 26)];
    title.text = @"全局关键词";
    title.font = [UIFont boldSystemFontOfSize:15.5];
    title.textColor = UIColor.whiteColor;
    title.shadowColor = [UIColor colorWithRed:0.48 green:0.24 blue:0.0 alpha:1.0];
    title.shadowOffset = CGSizeMake(0, 1);
    [bar addSubview:title];
    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(w - 56, 6, 48, 32);
    [close setTitle:@"关闭" forState:UIControlStateNormal];
    [close setTitleColor:LCPaper() forState:UIControlStateNormal];
    close.titleLabel.font = [UIFont boldSystemFontOfSize:12];
    [close addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [bar addSubview:close];

    _body = [[UIView alloc] initWithFrame:CGRectMake(0, 44, w, h - 44)];
    [self addSubview:_body];

    [self buildCards];
    return self;
}

- (void)buildCards {
    for (UIView *v in self.body.subviews) [v removeFromSuperview];
    self.editorBox = nil;
    CGRect b = self.body.bounds;
    CGFloat pad = 12, gap = 9;
    CGFloat cardH = MIN(94, (b.size.height - pad * 2 - gap * 2) / 3.0);
    NSArray *defs = @[
        @[@"battle", @"战斗词", @"识别到 → 战斗中，暂停点击并降频扫描", LCRed()],
        @[@"noclk",  @"不点词", @"识别到也绝不点，防误触", LCMuted()],
        @[@"must",   @"必点词", @"识别到 → 最高优先级，立刻点", LCGold()]
    ];
    CGFloat y = pad;
    for (NSArray *d in defs) {
        NSString *cat = d[0];
        UIView *card = [[UIView alloc] initWithFrame:CGRectMake(pad, y, b.size.width - pad * 2, cardH)];
        card.backgroundColor = [UIColor whiteColor];
        card.layer.cornerRadius = 12;
        card.layer.borderWidth = 2;
        card.layer.borderColor = LCInk().CGColor;
        card.tag = 100 + [@[@"battle", @"noclk", @"must"] indexOfObject:cat];
        UIView *stripe = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 7, cardH)];
        stripe.backgroundColor = d[3];
        stripe.layer.cornerRadius = 4;
        [card addSubview:stripe];
        UILabel *name = [[UILabel alloc] initWithFrame:CGRectMake(18, 9, 140, 20)];
        name.text = d[1];
        name.font = [UIFont boldSystemFontOfSize:14];
        name.textColor = d[3];
        [card addSubview:name];
        UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(18, 29, card.frame.size.width - 60, 15)];
        hint.text = d[2];
        hint.font = [UIFont systemFontOfSize:9.5];
        hint.textColor = LCInkSoft();
        [card addSubview:hint];
        NSArray *ws = self.words[cat];
        UILabel *preview = [[UILabel alloc] initWithFrame:CGRectMake(18, 48, card.frame.size.width - 70, cardH - 54)];
        preview.numberOfLines = 2;
        preview.font = [UIFont systemFontOfSize:10.5];
        preview.textColor = LCInk();
        NSString *joiner = [cat isEqualToString:@"must"] ? @" › " : @" / ";
        preview.text = ws.count ? [ws componentsJoinedByString:joiner] : @"点此添加…";
        if (!ws.count) preview.textColor = LCMuted();
        [card addSubview:preview];
        UILabel *count = [[UILabel alloc] initWithFrame:CGRectMake(card.frame.size.width - 42, 8, 34, 20)];
        count.text = [NSString stringWithFormat:@"%lu", (unsigned long)ws.count];
        count.textAlignment = NSTextAlignmentCenter;
        count.font = [UIFont boldSystemFontOfSize:11];
        count.textColor = LCPaper();
        count.backgroundColor = d[3];
        count.layer.cornerRadius = 9;
        count.layer.masksToBounds = YES;
        [card addSubview:count];
        UIButton *enter = [UIButton buttonWithType:UIButtonTypeSystem];
        enter.frame = CGRectMake(card.frame.size.width - 52, cardH - 32, 44, 24);
        [enter setTitle:@"编辑 ›" forState:UIControlStateNormal];
        [enter setTitleColor:LCInk() forState:UIControlStateNormal];
        enter.titleLabel.font = [UIFont boldSystemFontOfSize:10];
        enter.userInteractionEnabled = NO;
        [card addSubview:enter];

        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(cardTapped:)];
        [card addGestureRecognizer:tap];
        card.userInteractionEnabled = YES;
        [self.body addSubview:card];
        y += cardH + gap;
    }
}

- (void)cardTapped:(UITapGestureRecognizer *)g {
    NSInteger idx = g.view.tag - 100;
    NSArray *cats = @[@"battle", @"noclk", @"must"];
    if (idx < 0 || idx >= 3) return;
    [self openEditor:cats[idx]];
}

- (void)openEditor:(NSString *)cat {
    for (UIView *v in self.body.subviews) [v removeFromSuperview];
    CGRect b = self.body.bounds;
    NSArray *meta = @{
        @"battle": @[@"战斗词", LCRed()],
        @"noclk":  @[@"不点词", LCMuted()],
        @"must":   @[@"必点词", LCGold()]
    }[cat];
    self.editingCat = cat;

    UIView *box = [[UIView alloc] initWithFrame:b];
    self.editorBox = box;
    [self.body addSubview:box];

    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    back.frame = CGRectMake(10, 6, 54, 26);
    [back setTitle:@"‹ 返回" forState:UIControlStateNormal];
    [back setTitleColor:LCInk() forState:UIControlStateNormal];
    back.titleLabel.font = [UIFont boldSystemFontOfSize:11.5];
    [back addTarget:self action:@selector(backToCards) forControlEvents:UIControlEventTouchUpInside];
    [box addSubview:back];

    UILabel *t = [[UILabel alloc] initWithFrame:CGRectMake(70, 6, b.size.width - 84, 26)];
    t.text = [cat isEqualToString:@"must"]
        ? [NSString stringWithFormat:@"%@ · 从上到下依次优先", meta[0]]
        : [NSString stringWithFormat:@"%@ · 每行或 / 分隔", meta[0]];
    t.font = [UIFont boldSystemFontOfSize:12.5];
    t.textColor = meta[1];
    [box addSubview:t];

    UITextView *tv = [[UITextView alloc] initWithFrame:CGRectMake(12, 38, b.size.width - 24, b.size.height - 88)];
    tv.backgroundColor = [UIColor whiteColor];
    tv.textColor = LCInk();
    tv.font = [UIFont systemFontOfSize:14];
    tv.layer.cornerRadius = 10;
    tv.layer.borderWidth = 1.8;
    tv.layer.borderColor = LCInkSoft().CGColor;
    tv.textContainerInset = UIEdgeInsetsMake(8, 8, 8, 8);
    tv.text = [self.words[cat] componentsJoinedByString:@"\n"];
    self.editorView = tv;
    [box addSubview:tv];

    UIButton *save = [UIButton buttonWithType:UIButtonTypeSystem];
    save.frame = CGRectMake(12, b.size.height - 44, b.size.width - 24, 34);
    [save setTitle:@"保存到该分类" forState:UIControlStateNormal];
    LCStyleButton(save, meta[1], 9);
    [save setTitleColor:LCInk() forState:UIControlStateNormal];
    [save addTarget:self action:@selector(saveEditor) forControlEvents:UIControlEventTouchUpInside];
    [box addSubview:save];
}

- (NSArray *)split:(NSString *)text {
    NSCharacterSet *sep = [NSCharacterSet characterSetWithCharactersInString:@"/,，\n\r"];
    NSMutableArray *out = [NSMutableArray array];
    for (NSString *s in [text componentsSeparatedByCharactersInSet:sep]) {
        NSString *t = [s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (t.length) [out addObject:t];
    }
    return out;
}

- (void)saveEditor {
    if (!self.editingCat) return;
    self.words[self.editingCat] = [[self split:self.editorView.text ?: @""] mutableCopy];
    [self persist];
    [self backToCards];
}

- (void)backToCards {
    [self.editorView resignFirstResponder];
    [self buildCards];
}

- (void)persist {
    [[NSUserDefaults standardUserDefaults] setObject:self.words forKey:LCGWKey()];
    [[NSUserDefaults standardUserDefaults] synchronize];
    if (self.onSave) self.onSave();
}

- (void)closeTapped {
    [self persist];
    [self removeFromSuperview];
}
@end

#pragma mark - Plan panel

@interface LCAutoClickPlanPanel : UIView
- (instancetype)initWithFrame:(CGRect)frame plans:(NSArray<NSMutableDictionary *> *)plans activeId:(NSString *)activeId
                      onSelect:(void (^)(NSString *planId))onSelect
                        onNew:(void (^)(NSString *name))onNew
                     onRename:(void (^)(NSString *name))onRename
                       onLoop:(void (^)(NSInteger loop))onLoop
                     onDelete:(void (^)(void))onDelete;
@end

@interface LCAutoClickPlanPanel ()
@property (nonatomic, copy) void (^onPick)(NSString *planId);
@property (nonatomic, copy) void (^onNewBlock)(NSString *name);
@property (nonatomic, copy) void (^onRenameBlock)(NSString *name);
@property (nonatomic, copy) void (^onDeleteBlock)(void);
@property (nonatomic, copy) void (^onLoopBlock)(NSInteger loop);
@property (nonatomic, assign) BOOL deleteConfirm;
@end

@implementation LCAutoClickPlanPanel
- (instancetype)initWithFrame:(CGRect)frame plans:(NSArray<NSMutableDictionary *> *)plans activeId:(NSString *)activeId
                      onSelect:(void (^)(NSString *))onSelect onNew:(void (^)(NSString *))onNew
                     onRename:(void (^)(NSString *))onRename onLoop:(void (^)(NSInteger))onLoop onDelete:(void (^)(void))onDelete {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = LCPaper();
    self.layer.borderWidth = 2;
    self.layer.borderColor = LCInk().CGColor;
    self.layer.cornerRadius = 16;
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(12, 10, frame.size.width - 60, 26)];
    title.text = @"方案";
    title.font = [UIFont boldSystemFontOfSize:16];
    title.textColor = LCInk();
    [self addSubview:title];
    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(frame.size.width - 54, 6, 44, 34);
    [close setTitle:@"关闭" forState:UIControlStateNormal];
    [close addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:close];

    UILabel *current = [[UILabel alloc] initWithFrame:CGRectMake(12, 38, frame.size.width - 24, 18)];
    current.text = [NSString stringWithFormat:@"当前：%@", @"方案"];
    current.tag = 302;
    current.font = [UIFont boldSystemFontOfSize:11];
    current.textColor = LCInkSoft();
    [self addSubview:current];

    UITextField *nameField = [[UITextField alloc] initWithFrame:CGRectMake(12, 58, frame.size.width - 24, 32)];
    LCStyleField(nameField);
    nameField.placeholder = @"方案名称";
    nameField.tag = 301;
    [self addSubview:nameField];

    UITextField *loopField = [[UITextField alloc] initWithFrame:CGRectMake(12, 94, frame.size.width - 90, 30)];
    LCStyleField(loopField);
    loopField.placeholder = @"循环次数 0=无限";
    loopField.keyboardType = UIKeyboardTypeNumberPad;
    loopField.tag = 304;
    [self addSubview:loopField];
    UIButton *loopSave = [UIButton buttonWithType:UIButtonTypeSystem];
    loopSave.frame = CGRectMake(frame.size.width - 74, 94, 62, 30);
    [loopSave setTitle:@"存循环" forState:UIControlStateNormal];
    [loopSave setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    LCStyleButton(loopSave, LCGold(), 8);
    loopSave.titleLabel.font = [UIFont boldSystemFontOfSize:10.5];
    [loopSave addTarget:self action:@selector(loopTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:loopSave];

    NSArray *titles = @[@"新建方案", @"重命名当前", @"删除当前"];
    for (NSInteger i = 0; i < 3; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(12 + i * ((frame.size.width - 24) / 3.0), 136, (frame.size.width - 24) / 3.0 - 4, 34);
        [b setTitle:titles[i] forState:UIControlStateNormal];
        [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        LCStyleButton(b, i == 2 ? LCRed() : LCPaper2(), 8);
        b.titleLabel.font = [UIFont boldSystemFontOfSize:10.5];
        b.tag = 310 + i;
        [b addTarget:self action:@selector(actionTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:b];
    }

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 180, frame.size.width, frame.size.height - 180)];
    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 6;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:12],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-12],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:6],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-8],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-24]
    ]];
    [self addSubview:scroll];
    for (NSMutableDictionary *plan in plans) if ([plan[@"id"] isEqualToString:activeId]) {
        current.text = [NSString stringWithFormat:@"当前：%@", plan[@"name"]];
        loopField.text = [NSString stringWithFormat:@"%ld", (long)[plan[@"loop"] integerValue]];
    }
    for (NSMutableDictionary *plan in plans) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        BOOL active = [plan[@"id"] isEqualToString:activeId];
        NSString *t = [NSString stringWithFormat:@"%@  %@   ·   %lu 步", active ? @"✓" : @"", plan[@"name"], (unsigned long)[(NSArray *)plan[@"tree"][@"nodes"] count]];
        [b setTitle:t forState:UIControlStateNormal];
        [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont boldSystemFontOfSize:12.5];
        b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        b.contentEdgeInsets = UIEdgeInsetsMake(0, 12, 0, 12);
        b.backgroundColor = active ? [UIColor colorWithRed:0.18 green:0.52 blue:1.0 alpha:1.0] : [UIColor colorWithWhite:1.0 alpha:0.12];
        b.layer.cornerRadius = 9;
        [b.heightAnchor constraintEqualToConstant:42].active = YES;
        b.accessibilityIdentifier = plan[@"id"];
        [b addTarget:self action:@selector(planTapped:) forControlEvents:UIControlEventTouchUpInside];
        [stack addArrangedSubview:b];
    }
    __weak typeof(self) ws = self;
    self.onPick = onSelect;
    self.onNewBlock = onNew;
    self.onRenameBlock = onRename;
    self.onDeleteBlock = onDelete;
    self.onLoopBlock = onLoop;
    (void)ws;
    return self;
}
- (NSString *)nameText { return [(UITextField *)[self viewWithTag:301] text] ?: @""; }
- (void)loopTapped {
    NSInteger loop = [[(UITextField *)[self viewWithTag:304] text] integerValue];
    if (self.onLoopBlock) self.onLoopBlock(loop);
    [self removeFromSuperview];
}

- (void)planTapped:(UIButton *)b { if (self.onPick) self.onPick(b.accessibilityIdentifier); [self removeFromSuperview]; }
- (void)actionTapped:(UIButton *)b {
    NSInteger i = b.tag - 310;
    if (i == 0) {
        [self removeFromSuperview];
        if (self.onNewBlock) self.onNewBlock([self nameText].length ? [self nameText] : @"新方案");
    } else if (i == 1) {
        [self removeFromSuperview];
        if (self.onRenameBlock) self.onRenameBlock([self nameText].length ? [self nameText] : @"方案");
    } else if (i == 2) {
        if (!self.deleteConfirm) {
            self.deleteConfirm = YES;
            [b setTitle:@"再点确认" forState:UIControlStateNormal];
        } else {
            [self removeFromSuperview];
            if (self.onDeleteBlock) self.onDeleteBlock();
        }
    }
}
- (void)closeTapped { [self removeFromSuperview]; }
@end

#pragma mark - Canvas

@interface LCAutoClickCanvasPanel () <UIScrollViewDelegate>
@property (nonatomic, strong) NSMutableDictionary *tree;
@property (nonatomic, strong) NSMutableArray<NSMutableDictionary *> *nodes;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UIView *content;
@property (nonatomic, strong) CAShapeLayer *lines;
@property (nonatomic, strong) CAShapeLayer *failLines;
@property (nonatomic, strong) NSMutableArray<LCAutoClickNodeCard *> *cards;
@property (nonatomic, copy) NSString *selectedId;
@property (nonatomic, copy) void (^onSave)(NSMutableDictionary *tree);
@property (nonatomic, copy) void (^onTest)(NSString *nodeId);
@property (nonatomic, copy) void (^onCancel)(void);
@property (nonatomic, strong) LCAutoClickNodeSettings *settings;
@property (nonatomic, strong) LCAutoClickKeywordCard *keywordCard;
@property (nonatomic, strong) LCAutoClickGlobalWordsPanel *globalWordsPanel;
@property (nonatomic, strong) NSMutableArray<UIButton *> *linkButtons;
@property (nonatomic, strong) NSMutableDictionary *planStore;
@property (nonatomic, strong) NSMutableArray<NSMutableDictionary *> *plans;
@property (nonatomic, copy) NSString *activePlanId;
@end

@implementation LCAutoClickCanvasPanel

+ (NSMutableDictionary *)planStore {
    NSData *data = [[NSUserDefaults standardUserDefaults] dataForKey:@"LCAutoClickPlanStore"];
    NSMutableDictionary *store = nil;
    if (data) store = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableContainers error:nil];
    if ([store isKindOfClass:NSMutableDictionary.class] && [(NSArray *)store[@"plans"] count]) {
        NSMutableArray *mutablePlans = [NSMutableArray array];
        for (NSDictionary *pl in store[@"plans"]) {
            NSMutableDictionary *mp = [pl mutableCopy];
            if ([mp[@"tree"] isKindOfClass:NSDictionary.class]) mp[@"tree"] = [mp[@"tree"] mutableCopy];
            [mutablePlans addObject:mp];
        }
        store[@"plans"] = mutablePlans;
        return store;
    }
    NSMutableDictionary *tree = nil;
    NSData *tdata = [[NSUserDefaults standardUserDefaults] dataForKey:@"LCAutoClickTree"];
    if (tdata) tree = [NSJSONSerialization JSONObjectWithData:tdata options:NSJSONReadingMutableContainers error:nil];
    if (![tree isKindOfClass:NSMutableDictionary.class]) tree = [self treeFromSteps:@[@"2"]];
    NSString *pid = [NSUUID UUID].UUIDString;
    NSMutableDictionary *plan = [@{@"id": pid, @"name": @"默认方案", @"loop": @0, @"tree": tree} mutableCopy];
    store = [@{@"plans": [@[plan] mutableCopy], @"active": pid} mutableCopy];
    [self savePlanStore:store];
    return store;
}

+ (void)savePlanStore:(NSDictionary *)store {
    NSData *data = [NSJSONSerialization dataWithJSONObject:store options:0 error:nil];
    if (data) {
        [[NSUserDefaults standardUserDefaults] setObject:data forKey:@"LCAutoClickPlanStore"];
        [[NSUserDefaults standardUserDefaults] synchronize];
    }
}

+ (NSMutableDictionary *)treeFromSteps:(NSArray<NSString *> *)steps {
    NSMutableArray *arr = [NSMutableArray array];
    NSMutableArray *clean = [NSMutableArray array];
    for (NSString *s in steps) {
        NSString *t = [s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (t.length) [clean addObject:t];
    }
    if (clean.count == 0) [clean addObject:@"2"];
    for (NSInteger i = 0; i < (NSInteger)clean.count; i++) {
        NSString *nid = [NSString stringWithFormat:@"s%ld", (long)i];
        NSMutableDictionary *n = [@{
            @"id": nid, @"type": @"find", @"title": clean[i], @"order": @(i + 1),
            @"aliases": @[clean[i]], @"match": @"exact", @"region": @"full",
            @"action": @"text", @"wait": @1.5, @"retry": @999,
            @"x": @(40 + (i / 6) * 150), @"y": @(620 - (i % 6) * 85)
        } mutableCopy];
        [arr addObject:n];
    }
    for (NSInteger i = 0; i < (NSInteger)clean.count; i++) {
        NSMutableDictionary *n = arr[i];
        NSString *next = (i + 1 < (NSInteger)clean.count) ? [NSString stringWithFormat:@"s%ld", (long)(i + 1)] : @"s0";
        n[@"next"] = next;
    }
    return [@{@"root": @"s0", @"nodes": arr} mutableCopy];
}

- (instancetype)initWithFrame:(CGRect)frame tree:(NSMutableDictionary *)tree onSave:(void (^)(NSMutableDictionary *))onSave onTest:(void (^)(NSString *))onTest onCancel:(void (^)(void))onCancel {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = LCPaper();
    self.layer.cornerRadius = 18;
    self.layer.borderWidth = 2.5;
    self.layer.borderColor = LCInk().CGColor;
    self.layer.shadowColor = LCInk().CGColor;
    self.layer.shadowOpacity = 0.4;
    self.layer.shadowRadius = 10;
    self.layer.shadowOffset = CGSizeMake(0, 5);
    self.planStore = [self.class planStore];
    self.plans = [self.planStore[@"plans"] mutableCopy];
    self.planStore[@"plans"] = self.plans;
    self.activePlanId = self.planStore[@"active"];
    NSMutableDictionary *activePlan = nil;
    for (NSMutableDictionary *p in self.plans) if ([p[@"id"] isEqualToString:self.activePlanId]) { activePlan = p; break; }
    self.tree = activePlan[@"tree"] ?: (tree ?: [[self.class treeFromSteps:@[@"2"]] mutableCopy]);
    self.onSave = onSave;
    self.onTest = onTest;
    self.onCancel = onCancel;
    self.cards = [NSMutableArray array];

    NSMutableArray *nodes = [self.tree[@"nodes"] mutableCopy];
    if (!nodes) nodes = [NSMutableArray array];
    NSMutableArray *mutableNodes = [NSMutableArray array];
    for (NSDictionary *n in nodes) {
        if ([n isKindOfClass:NSDictionary.class]) [mutableNodes addObject:[n mutableCopy]];
    }
    if (mutableNodes.count == 0) {
        NSMutableDictionary *fallback = [self.class treeFromSteps:@[@"2"]];
        for (NSDictionary *n in fallback[@"nodes"]) [mutableNodes addObject:[n mutableCopy]];
        self.tree = fallback;
    }
    self.nodes = mutableNodes;

    UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, frame.size.width, 44)];
    bar.backgroundColor = LCInk();
    LCApplyHeader(bar);
    CAGradientLayer *barGrad = [CAGradientLayer layer];
    barGrad.frame = bar.bounds;
    barGrad.colors = @[(__bridge id)LCInk().CGColor,
                       (__bridge id)[UIColor colorWithRed:0.22 green:0.24 blue:0.31 alpha:1.0].CGColor];
    barGrad.startPoint = CGPointMake(0, 0);
    barGrad.endPoint = CGPointMake(1, 1);
    [bar.layer insertSublayer:barGrad atIndex:0];
    [self addSubview:bar];
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(10, 8, frame.size.width - 124, 28)];
    title.text = @"自动点击画布";
    title.font = [UIFont boldSystemFontOfSize:15.5];
    title.textColor = UIColor.whiteColor;
    title.shadowColor = [UIColor colorWithRed:0.48 green:0.24 blue:0.0 alpha:1.0];
    title.shadowOffset = CGSizeMake(0, 1);
    [bar addSubview:title];
    UIButton *planBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    planBtn.frame = CGRectMake(frame.size.width - 110, 5, 50, 34);
    [planBtn setTitle:@"方案" forState:UIControlStateNormal];
    planBtn.titleLabel.font = [UIFont boldSystemFontOfSize:12];
    [planBtn setTitleColor:LCPaper() forState:UIControlStateNormal];
    [planBtn addTarget:self action:@selector(planTapped) forControlEvents:UIControlEventTouchUpInside];
    [bar addSubview:planBtn];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(frame.size.width - 58, 5, 52, 34);
    [close setTitle:@"关闭" forState:UIControlStateNormal];
    close.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    [close setTitleColor:LCPaper() forState:UIControlStateNormal];
    [close addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [bar addSubview:close];

    CGFloat bottomH = 52;
    _scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 44, frame.size.width, frame.size.height - 44 - bottomH)];
    _scroll.backgroundColor = LCPaper2();
    _scroll.minimumZoomScale = 0.34;
    _scroll.maximumZoomScale = 1.5;
    _scroll.delegate = self;
    _scroll.showsHorizontalScrollIndicator = NO;
    _scroll.showsVerticalScrollIndicator = NO;
    [self addSubview:_scroll];

    _content = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 700, 700)];
    _content.backgroundColor = [UIColor clearColor];
    [_scroll addSubview:_content];
    _scroll.contentSize = CGSizeMake(700, 700);

    _lines = [CAShapeLayer layer];
    _lines.frame = _content.bounds;
    _lines.fillColor = UIColor.clearColor.CGColor;
    _lines.strokeColor = LCInk().CGColor;
    _lines.lineWidth = 2.4;
    _lines.lineCap = kCALineCapRound;
    [_content.layer addSublayer:_lines];

    UIView *bottom = [[UIView alloc] initWithFrame:CGRectMake(0, frame.size.height - bottomH, frame.size.width, bottomH)];
    bottom.backgroundColor = LCInk();
    [self addSubview:bottom];
    NSArray *titles = @[@"全局词", @"＋节点", @"适应", @"测一测", @"保存"];
    CGFloat w = frame.size.width / 5.0;
    for (NSInteger i = 0; i < 5; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(i * w + 3, 7, w - 6, 38);
        [b setTitle:titles[i] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont boldSystemFontOfSize:11];
        UIColor *fill = (i == 4) ? LCBlue() : (i == 0 ? LCGold() : [UIColor colorWithWhite:0.22 alpha:1.0]);
        LCStyleButton(b, fill, 9);
        [b setTitleColor:LCInk() forState:UIControlStateNormal];
        if (i == 4) [b setTitleColor:LCPaper() forState:UIControlStateNormal];
        b.tag = 200 + i;
        [b addTarget:self action:@selector(toolTapped:) forControlEvents:UIControlEventTouchUpInside];
        [bottom addSubview:b];
    }

    [self layoutTree];
    [self reloadCanvas];
    dispatch_async(dispatch_get_main_queue(), ^{
        CGFloat fitW = (self.scroll.bounds.size.width - 8) / 700.0;
        CGFloat fitH = (self.scroll.bounds.size.height - 8) / 700.0;
        CGFloat fit = MAX(self.scroll.minimumZoomScale, MIN(1.0, MIN(fitW, fitH)));
        self.scroll.zoomScale = fit;
        CGFloat ox = MAX(0, (700 * fit - self.scroll.bounds.size.width) / 2.0);
        CGFloat oy = MAX(0, (700 * fit - self.scroll.bounds.size.height) / 2.0);
        self.scroll.contentOffset = CGPointMake(ox, oy);
    });
    return self;
}

- (UIView *)viewForZoomingInScrollView:(UIScrollView *)scrollView { return self.content; }

- (void)layoutTree {
    if (self.nodes.count == 0) return;
    NSString *rootId = self.tree[@"root"];
    NSMutableDictionary *root = [self nodeById:rootId] ?: self.nodes.firstObject;
    if (!root) return;
    NSMutableSet *visited = [NSMutableSet set];
    [self layoutNode:root centerX:350 y:620 visited:visited];
    // nodes not reachable from root: place in a spare column, still bottom-up
    CGFloat y = 620;
    for (NSMutableDictionary *n in self.nodes) {
        if ([visited containsObject:n[@"id"]]) continue;
        [self layoutNode:n centerX:520 y:y visited:visited];
        y -= 88;
    }
}

- (void)layoutNode:(NSMutableDictionary *)node centerX:(CGFloat)x y:(CGFloat)y visited:(NSMutableSet *)visited {
    NSString *nid = node[@"id"];
    if (!nid.length || [visited containsObject:nid]) return;
    [visited addObject:nid];
    x = MAX(60, MIN(640, x));
    y = MAX(30, MIN(620, y));
    node[@"x"] = @(x - 55);
    node[@"y"] = @(y);
    NSMutableDictionary *nextNode = [self nodeById:node[@"next"]];
    NSMutableDictionary *failNode = [self nodeById:node[@"failNext"]];
    if (nextNode && failNode && nextNode != failNode) {
        [self layoutNode:nextNode centerX:x - 75 y:y - 88 visited:visited];
        [self layoutNode:failNode centerX:x + 75 y:y - 88 visited:visited];
    } else if (nextNode) {
        [self layoutNode:nextNode centerX:x y:y - 88 visited:visited];
    } else if (failNode) {
        [self layoutNode:failNode centerX:x y:y - 88 visited:visited];
    }
}

- (void)reloadCanvas {
    for (LCAutoClickNodeCard *c in self.cards) [c removeFromSuperview];
    [self.cards removeAllObjects];
    for (NSMutableDictionary *n in self.nodes) {
        LCAutoClickNodeCard *card = [[LCAutoClickNodeCard alloc] initWithNode:n];
        __weak typeof(self) weakSelf = self;
        card.onTap = ^(NSString *nid) { [weakSelf editNode:nid]; };
        card.onKeyword = ^(NSString *nid) { [weakSelf showKeywordCard:nid]; };
        card.onMove = ^(NSString *nid, CGPoint center) { [weakSelf moveNode:nid center:center]; };
        [self.content addSubview:card];
        [self.cards addObject:card];
    }
    [self drawLines];
    for (LCAutoClickNodeCard *c in self.cards) [self.content bringSubviewToFront:c];
}

- (NSMutableDictionary *)nodeById:(NSString *)nid {
    for (NSMutableDictionary *n in self.nodes) if ([n[@"id"] isEqualToString:nid]) return n;
    return nil;
}

- (void)moveNode:(NSString *)nid center:(CGPoint)c {
    NSMutableDictionary *n = [self nodeById:nid];
    if (!n) return;
    n[@"x"] = @(c.x - 55);
    n[@"y"] = @(c.y - 25);
    [self drawLines];
}

- (void)drawLines {
    for (UIButton *b in self.linkButtons) [b removeFromSuperview];
    if (!self.linkButtons) self.linkButtons = [NSMutableArray array];
    [self.linkButtons removeAllObjects];
    UIBezierPath *path = [UIBezierPath bezierPath];
    UIBezierPath *failPath = [UIBezierPath bezierPath];
    for (NSMutableDictionary *n in self.nodes) {
        CGFloat x1 = [n[@"x"] doubleValue] + 55;
        CGFloat y1 = [n[@"y"] doubleValue];
        NSString *next = n[@"next"];
        NSString *fail = n[@"failNext"];
        NSMutableDictionary *tn = next.length ? [self nodeById:next] : nil;
        NSMutableDictionary *fn = fail.length ? [self nodeById:fail] : nil;
        if (tn) {
            CGFloat x2 = [tn[@"x"] doubleValue] + 55;
            CGFloat y2 = [tn[@"y"] doubleValue] + 50;
            [path moveToPoint:CGPointMake(x1, y1)];
            CGFloat midY = (y1 + y2) / 2.0;
            [path addCurveToPoint:CGPointMake(x2, y2) controlPoint1:CGPointMake(x1, midY) controlPoint2:CGPointMake(x2, midY)];

            // 连线中点：小节点，填「点完上一节点后等几秒才点下一个」
            CGFloat lw = [n[@"linkWait"] doubleValue];
            UIButton *lb = [UIButton buttonWithType:UIButtonTypeCustom];
            lb.frame = CGRectMake((x1 + x2) / 2.0 - 13, (y1 + y2) / 2.0 - 9, 26, 18);
            lb.backgroundColor = lw > 0 ? LCBlue() : LCPaper();
            lb.layer.cornerRadius = 9;
            lb.layer.borderWidth = 1.6;
            lb.layer.borderColor = LCInk().CGColor;
            lb.titleLabel.font = [UIFont boldSystemFontOfSize:9];
            [lb setTitleColor:(lw > 0 ? UIColor.whiteColor : LCInkSoft()) forState:UIControlStateNormal];
            [lb setTitle:(lw > 0 ? [NSString stringWithFormat:@"%.0fs", lw] : @"+") forState:UIControlStateNormal];
            lb.accessibilityIdentifier = n[@"id"];
            [lb addTarget:self action:@selector(linkWaitTapped:) forControlEvents:UIControlEventTouchUpInside];
            [self.content addSubview:lb];
            [self.linkButtons addObject:lb];
        }
        if (fn) {
            CGFloat x2 = [fn[@"x"] doubleValue] + 55;
            CGFloat y2 = [fn[@"y"] doubleValue] + 50;
            [failPath moveToPoint:CGPointMake(x1, y1)];
            [failPath addLineToPoint:CGPointMake(x2, y2)];
        }
    }
    self.lines.path = path.CGPath;
    if (!self.failLines) {
        self.failLines = [CAShapeLayer layer];
        self.failLines.fillColor = UIColor.clearColor.CGColor;
        self.failLines.strokeColor = LCRed().CGColor;
        self.failLines.lineWidth = 2;
        self.failLines.lineDashPattern = @[@5, @4];
        [self.content.layer insertSublayer:self.failLines below:self.lines];
    }
    self.failLines.frame = self.content.bounds;
    self.failLines.path = failPath.CGPath;
}

- (void)linkWaitTapped:(UIButton *)b {
    NSString *nid = b.accessibilityIdentifier;
    NSMutableDictionary *n = [self nodeById:nid];
    if (!n) return;
    __weak typeof(self) ws = self;
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"连线等待"
        message:@"上一节点点完后，等几秒才点下一个" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.keyboardType = UIKeyboardTypeDecimalPad;
        tf.text = [NSString stringWithFormat:@"%.1f", [n[@"linkWait"] doubleValue]];
        tf.placeholder = @"秒（0 = 不用等）";
    }];
    [ac addAction:[UIAlertAction actionWithTitle:@"清除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [n removeObjectForKey:@"linkWait"];
        [ws drawLines];
        [ws saveActivePlanTree];
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        double v = [ac.textFields.firstObject.text doubleValue];
        if (v > 0) n[@"linkWait"] = @(MIN(60.0, v));
        else [n removeObjectForKey:@"linkWait"];
        [ws drawLines];
        [ws saveActivePlanTree];
    }]];
    UIViewController *vc = self.window.rootViewController;
    if (vc) [vc presentViewController:ac animated:YES completion:nil];
}

- (void)showKeywordCard:(NSString *)nid {
    NSMutableDictionary *n = [self nodeById:nid];
    if (!n) return;
    CGRect b = self.bounds;
    CGFloat w = MIN(250.0, b.size.width - 30.0);
    CGRect f = CGRectMake((b.size.width - w) / 2.0, (b.size.height - 210.0) / 2.0, w, 210.0);
    LCAutoClickKeywordCard *card = [[LCAutoClickKeywordCard alloc] initWithFrame:f node:n];
    __weak typeof(self) ws = self;
    card.onSave = ^(NSArray<NSString *> *words) {
        if (words.count) {
            n[@"aliases"] = words;
            n[@"title"] = words.firstObject;
        }
        [card removeFromSuperview];
        ws.keywordCard = nil;
        [ws renumberNode:n];
        [ws reloadCanvas];
        [ws saveActivePlanTree];
    };
    card.onCancel = ^{
        [card removeFromSuperview];
        ws.keywordCard = nil;
    };
    self.keywordCard = card;
    [self addSubview:card];
    [self popIn:card];
}

- (void)editNode:(NSString *)nid {
    NSMutableDictionary *n = [self nodeById:nid];
    if (!n) return;
    self.selectedId = nid;
    LCAutoClickNodeSettings *s = [[LCAutoClickNodeSettings alloc] initWithFrame:self.bounds node:n allNodes:self.nodes];
    __weak typeof(self) weakSelf = self;
    s.onCancel = ^{ [weakSelf closeSettings]; };
    s.onSave = ^(NSMutableDictionary *node) {
        [weakSelf closeSettings];
        [weakSelf renumberNode:node];
        [weakSelf reloadCanvas];
    };
    s.onDelete = ^(NSString *delId) {
        [weakSelf.nodes removeObject:n];
        for (NSMutableDictionary *other in weakSelf.nodes) {
            if ([other[@"next"] isEqualToString:delId]) [other removeObjectForKey:@"next"];
            if ([other[@"failNext"] isEqualToString:delId]) [other removeObjectForKey:@"failNext"];
        }
        [weakSelf closeSettings];
        [weakSelf reloadCanvas];
    };
    self.settings = s;
    [self addSubview:s];
    [self popIn:s];
}

- (void)renumberNode:(NSMutableDictionary *)node {
    NSInteger want = MAX(1, [node[@"order"] integerValue]);
    NSMutableArray *sorted = [[self.nodes sortedArrayUsingComparator:^NSComparisonResult(NSMutableDictionary *a, NSMutableDictionary *b) {
        return [a[@"order"] compare:b[@"order"]];
    }] mutableCopy];
    [sorted removeObject:node];
    NSInteger idx = MIN((NSInteger)sorted.count, want - 1);
    [sorted insertObject:node atIndex:idx];
    for (NSInteger i = 0; i < (NSInteger)sorted.count; i++) sorted[i][@"order"] = @(i + 1);
    self.nodes = sorted;
}

- (void)popIn:(UIView *)v {
    v.alpha = 0;
    v.transform = CGAffineTransformMakeScale(0.96, 0.96);
    [UIView animateWithDuration:0.22 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        v.alpha = 1;
        v.transform = CGAffineTransformIdentity;
    } completion:nil];
}

- (void)closeSettings {
    [self.settings removeFromSuperview];
    self.settings = nil;
}

- (void)saveActivePlanTree {
    NSDictionary *treeDict = @{@"root": self.tree[@"root"] ?: @"", @"nodes": self.nodes};
    for (NSMutableDictionary *p in self.plans) {
        if ([p[@"id"] isEqualToString:self.activePlanId]) {
            p[@"tree"] = treeDict;
            break;
        }
    }
    self.tree[@"nodes"] = self.nodes;
    [self.class savePlanStore:self.planStore];
}

- (void)loadPlanTree {
    NSMutableDictionary *activePlan = nil;
    for (NSMutableDictionary *p in self.plans) if ([p[@"id"] isEqualToString:self.activePlanId]) { activePlan = p; break; }
    if (!activePlan) return;
    NSMutableDictionary *t = activePlan[@"tree"];
    if (!t) return;
    self.tree = [t mutableCopy];
    NSMutableArray *nodes = [NSMutableArray array];
    for (NSDictionary *n in t[@"nodes"]) if ([n isKindOfClass:NSDictionary.class]) [nodes addObject:[n mutableCopy]];
    self.nodes = nodes;
    self.selectedId = nil;
    [self layoutTree];
    [self reloadCanvas];
}

- (void)planTapped {
    __weak typeof(self) ws = self;
    LCAutoClickPlanPanel *p = [[LCAutoClickPlanPanel alloc] initWithFrame:self.bounds plans:self.plans activeId:self.activePlanId
        onSelect:^(NSString *pid) {
            [ws saveActivePlanTree];
            ws.activePlanId = pid;
            [ws loadPlanTree];
            [ws.class savePlanStore:ws.planStore];
        }
        onNew:^(NSString *name) {
            [ws saveActivePlanTree];
            NSString *pid = [NSUUID UUID].UUIDString;
            NSMutableDictionary *newPlan = [@{@"id": pid, @"name": name ?: @"新方案", @"loop": @0, @"tree": [ws.class treeFromSteps:@[@"新步骤"]]} mutableCopy];
            [ws.plans addObject:newPlan];
            ws.activePlanId = pid;
            [ws loadPlanTree];
            [ws.class savePlanStore:ws.planStore];
        }
        onRename:^(NSString *name) {
            for (NSMutableDictionary *p in ws.plans) if ([p[@"id"] isEqualToString:ws.activePlanId]) { p[@"name"] = name ?: @"方案"; break; }
            [ws.class savePlanStore:ws.planStore];
        }
        onLoop:^(NSInteger loop) {
            for (NSMutableDictionary *p in ws.plans) if ([p[@"id"] isEqualToString:ws.activePlanId]) { p[@"loop"] = @(loop); break; }
            [ws.class savePlanStore:ws.planStore];
        }
        onDelete:^(void) {
            NSMutableArray *rest = [NSMutableArray array];
            for (NSMutableDictionary *p in ws.plans) if (![p[@"id"] isEqualToString:ws.activePlanId]) [rest addObject:p];
            if (rest.count == 0) return;
            ws.plans = rest;
            ws.activePlanId = rest.firstObject[@"id"];
            [ws loadPlanTree];
            [ws.class savePlanStore:ws.planStore];
        }];
    [self addSubview:p];
}

- (void)toolTapped:(UIButton *)b {
    NSInteger idx = b.tag - 200;
    if (idx == 0) {
        [self showGlobalWordsPanel];
    } else if (idx == 1) [self addNode];
    else if (idx == 2) {
        [self layoutTree];
        [self reloadCanvas];
        CGFloat maxY = self.scroll.contentSize.height * self.scroll.zoomScale - self.scroll.bounds.size.height;
        self.scroll.contentOffset = CGPointMake(0, MAX(0, maxY));
    }
    else if (idx == 3) {
        if (self.onTest) self.onTest(self.selectedId.length ? self.selectedId : nil);
    } else if (idx == 4) {
        [self saveActivePlanTree];
        if (self.onSave) self.onSave(self.tree);
    }
}

- (void)showGlobalWordsPanel {
    CGRect b = self.bounds;
    CGFloat w = MIN(260.0, b.size.width - 26.0);
    CGFloat h = MIN(370.0, b.size.height - 40.0);
    CGRect f = CGRectMake((b.size.width - w) / 2.0, (b.size.height - h) / 2.0, w, h);
    LCAutoClickGlobalWordsPanel *p = [[LCAutoClickGlobalWordsPanel alloc] initWithFrame:f];
    self.globalWordsPanel = p;
    [self addSubview:p];
    [self popIn:p];
}

- (void)addNode {
    NSInteger maxOrder = 0;
    for (NSMutableDictionary *n0 in self.nodes) maxOrder = MAX(maxOrder, [n0[@"order"] integerValue]);
    NSInteger idx = maxOrder;
    NSMutableDictionary *n = [@{
        @"id": [NSUUID UUID].UUIDString, @"type": @"find", @"title": @"新步骤", @"order": @(idx + 1),
        @"aliases": @[@"新步骤"], @"match": @"exact", @"region": @"full",
        @"action": @"text", @"wait": @1.5, @"retry": @999,
        @"x": @(40 + (idx / 6) * 150), @"y": @(620 - (idx % 6) * 85)
    } mutableCopy];
    NSMutableDictionary *selected = self.selectedId.length ? [self nodeById:self.selectedId] : nil;
    if (selected && !selected[@"next"]) selected[@"next"] = n[@"id"];
    else {
        NSMutableDictionary *last = self.nodes.lastObject;
        if (last && !last[@"next"]) last[@"next"] = n[@"id"];
    }
    [self.nodes addObject:n];
    [self reloadCanvas];
}

- (void)closeTapped {
    [self saveActivePlanTree];
    if (self.onSave) self.onSave(self.tree);
    else if (self.onCancel) self.onCancel();
}

@end