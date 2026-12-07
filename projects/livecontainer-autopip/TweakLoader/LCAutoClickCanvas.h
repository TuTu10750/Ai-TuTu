#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@interface LCAutoClickCanvasPanel : UIView
- (instancetype)initWithFrame:(CGRect)frame
                         tree:(NSMutableDictionary *)tree
                       onSave:(void (^)(NSMutableDictionary *tree))onSave
                       onTest:(void (^)(NSString *nodeId))onTest
                     onCancel:(void (^)(void))onCancel;
+ (NSMutableDictionary *)treeFromSteps:(NSArray<NSString *> *)steps;
+ (NSMutableDictionary *)planStore;
+ (void)savePlanStore:(NSDictionary *)store;
@end