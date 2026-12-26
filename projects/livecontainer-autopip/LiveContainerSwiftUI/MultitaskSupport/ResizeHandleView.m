//
//  ResizeHandleView.m
//  LiveContainer
//
//  Created by Duy Tran on 2/6/25.
//
//  mac16 定版：「」边角标志，34x34，括号臂长 13、线宽 3、圆角收尾，
//  白色带投影（对照 lc-full-ui-preview.html 的 .mark）。armed 时垫一层
//  半透明白圆表示已抓住。朝向按 corner 翻转括号路径，不动 view transform
//  （显隐缩放动画在用）。
//
#import "ResizeHandleView.h"

@interface ResizeHandleView ()
@property(nonatomic, strong) CAShapeLayer *bracketLayer;
@property(nonatomic, strong) UIView *armedBackdrop;
@end

@implementation ResizeHandleView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = UIColor.clearColor;
    self.opaque = NO;
    self.layer.masksToBounds = NO;

    _armedBackdrop = [[UIView alloc] initWithFrame:self.bounds];
    _armedBackdrop.backgroundColor = [UIColor colorWithWhite:1 alpha:0.35];
    _armedBackdrop.layer.cornerRadius = frame.size.width / 2;
    _armedBackdrop.alpha = 0;
    _armedBackdrop.userInteractionEnabled = NO;
    [self addSubview:_armedBackdrop];

    _bracketLayer = [CAShapeLayer layer];
    _bracketLayer.fillColor = UIColor.clearColor.CGColor;
    _bracketLayer.strokeColor = UIColor.whiteColor.CGColor;
    _bracketLayer.lineWidth = 3;
    _bracketLayer.lineCap = kCALineCapRound;
    _bracketLayer.lineJoin = kCALineJoinRound;
    _bracketLayer.shadowColor = UIColor.blackColor.CGColor;
    _bracketLayer.shadowOpacity = 0.7;
    _bracketLayer.shadowRadius = 3;
    _bracketLayer.shadowOffset = CGSizeMake(0, 1);
    [self.layer addSublayer:_bracketLayer];
    [self updateBracketPath];
    return self;
}

- (void)setCorner:(LCResizeCorner)corner {
    if (_corner == corner) return;
    _corner = corner;
    [self updateBracketPath];
}

- (void)setArmed:(BOOL)armed {
    if (_armed == armed) return;
    _armed = armed;
    [UIView animateWithDuration:0.18 animations:^{
        self.armedBackdrop.alpha = armed ? 1 : 0;
    }];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.armedBackdrop.frame = self.bounds;
    self.armedBackdrop.layer.cornerRadius = self.bounds.size.width / 2;
    [self updateBracketPath];
}

// 括号画在靠角一侧：以右下角为例，竖臂贴右、横臂贴底，拐角圆角半径 4，
// 整体内缩到中心 13x13 区域（标志中心压角点，括号正好骑在角上）。
- (void)updateBracketPath {
    CGRect bounds = self.bounds;
    if (bounds.size.width < 4 || bounds.size.height < 4) return;
    self.bracketLayer.frame = bounds;
    CGFloat arm = 13;
    CGFloat radius = 4;
    CGFloat cx = bounds.size.width / 2;
    CGFloat cy = bounds.size.height / 2;
    BOOL right = (_corner == LCResizeCornerBottomRight || _corner == LCResizeCornerTopRight);
    BOOL bottom = (_corner == LCResizeCornerBottomRight || _corner == LCResizeCornerBottomLeft);
    CGFloat sx = right ? 1 : -1;
    CGFloat sy = bottom ? 1 : -1;
    // 拐角点与两臂端点（相对中心，sx/sy 决定朝向）
    CGPoint cornerPoint = CGPointMake(cx + sx * arm / 2, cy + sy * arm / 2);
    CGPoint verticalEnd = CGPointMake(cornerPoint.x, cy - sy * arm / 2);
    CGPoint horizontalEnd = CGPointMake(cx - sx * arm / 2, cornerPoint.y);
    CGPoint arcStart = CGPointMake(cornerPoint.x, cornerPoint.y - sy * radius);
    CGPoint arcEnd = CGPointMake(cornerPoint.x - sx * radius, cornerPoint.y);
    CGPoint arcCenter = CGPointMake(cornerPoint.x - sx * radius, cornerPoint.y - sy * radius);
    CGFloat startAngle = atan2(arcStart.y - arcCenter.y, arcStart.x - arcCenter.x);
    CGFloat endAngle = atan2(arcEnd.y - arcCenter.y, arcEnd.x - arcCenter.x);
    // 弧线走短边：方向由 sx*sy 决定，保证括号外凸朝角。
    BOOL clockwise = (sx * sy) > 0;
    UIBezierPath *path = [UIBezierPath bezierPath];
    [path moveToPoint:verticalEnd];
    [path addLineToPoint:arcStart];
    [path addArcWithCenter:arcCenter radius:radius
                startAngle:startAngle endAngle:endAngle clockwise:clockwise];
    [path addLineToPoint:horizontalEnd];
    self.bracketLayer.path = path.CGPath;
}

@end
