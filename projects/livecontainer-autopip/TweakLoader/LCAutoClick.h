#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@interface LCAutoClickOverlay : NSObject
+ (instancetype)shared;
- (void)start;
- (void)stop;
- (void)toggleRunning;
@property (nonatomic, assign) BOOL enabled;
@end

void LCAutoClickLog(NSString *format, ...);