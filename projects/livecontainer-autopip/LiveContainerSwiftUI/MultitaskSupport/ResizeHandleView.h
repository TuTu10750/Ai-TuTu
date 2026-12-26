//
//  ResizeHandleView.h
//  LiveContainer
//
//  Created by Duy Tran on 2/6/25.
//
//  mac16 定版：「」边角标志。只随扇形键出现（DecoratedAppSceneViewController
//  控制显隐），中心压在窗口角点上半露窗外，长按武装后拖动整页等比调大小，
//  全屏不出现。corner 决定括号朝向，armed 是长按抓住后的高亮态。
//
#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, LCResizeCorner) {
    LCResizeCornerBottomRight = 0,
    LCResizeCornerBottomLeft,
    LCResizeCornerTopRight,
    LCResizeCornerTopLeft,
};

@interface ResizeHandleView : UIView
@property(nonatomic) LCResizeCorner corner;
@property(nonatomic) BOOL armed;
- (instancetype)initWithFrame:(CGRect)frame;
@end
