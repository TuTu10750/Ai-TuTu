// HushPatch.h — hook 包装层
// 深挖报告 §7.1：11 个类方法；反编译报告 §10.1：_HushPatch_hookClass 的
// 去重集合 + SKIP_CLASS/SKIP_METHOD 日志格式。
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

NS_ASSUME_NONNULL_BEGIN

@interface HushPatch : NSObject

+ (BOOL)hasClass:(NSString *)className;
+ (BOOL)class:(NSString *)className hasSelector:(SEL)sel;

// 实例方法 hook（主入口）。原实现不存在时记 SKIP_METHOD，不中断。
// 成功返回 YES；origOut 可为 NULL。
+ (BOOL)hookClass:(NSString *)className
         selector:(SEL)sel
      replacement:(IMP)replacement
         original:(IMP * _Nullable)origOut;

// 类方法 hook
+ (BOOL)hookClassMethod:(NSString *)className
               selector:(SEL)sel
           replacement:(IMP)replacement
              original:(IMP * _Nullable)origOut;

// 多候选方法 hook：按名匹配到的都装
+ (void)hookClass:(NSString *)className
       candidates:(NSArray<NSString *> *)selectors
      replacement:(IMP)replacement
         original:(IMP * _Nullable)origOut;

// 给类加方法
+ (BOOL)addMethod:(NSString *)className
         selector:(SEL)sel
     replacement:(IMP)replacement
        original:(IMP * _Nullable)origOut;

+ (BOOL)isHookedClass:(NSString *)className selector:(SEL)sel classMethod:(BOOL)isClassMethod;

+ (NSArray<NSString *> *)records;
+ (NSString *)dumpReport;
+ (void)note:(NSString *)note;
+ (void)reset;

@end

// 守门函数（深挖报告 §7.4）：宿主类不存在则跳过安装，不报错。
extern BOOL HushClassExists(NSString *className);

NS_ASSUME_NONNULL_END
