// HushPatch.m — hook 包装层
// 反编译报告 §10.1：去重集合（静态 NSMutableSet + 锁），重复 hook 同一方法直接返回；
// 类不存在记 SKIP_CLASS，方法不存在记 SKIP_METHOD，继续装下一个；
// 日志格式：OK / OK(已装载) / SKIP_CLASS / SKIP_METHOD。
#import "HushPatch.h"
#import "HushLogger.h"
#import <substrate.h>

static NSMutableSet<NSString *> *sHookedSet = nil;
static NSObject *sHookLock = nil;
static NSMutableArray<NSString *> *sRecords = nil;

BOOL HushClassExists(NSString *className) {
    return NSClassFromString(className) != Nil;
}

@implementation HushPatch

+ (void)initialize {
    if (self == [HushPatch class]) {
        sHookedSet = [NSMutableSet set];
        sHookLock = [[NSObject alloc] init];
        sRecords = [NSMutableArray array];
    }
}

+ (BOOL)hasClass:(NSString *)className {
    return HushClassExists(className);
}

+ (BOOL)class:(NSString *)className hasSelector:(SEL)sel {
    Class cls = NSClassFromString(className);
    if (!cls) return NO;
    return class_getInstanceMethod(cls, sel) != NULL;
}

+ (NSString *)keyForClass:(NSString *)cls selector:(SEL)sel classMethod:(BOOL)isCM {
    return [NSString stringWithFormat:@"%@|%@|%d", cls, NSStringFromSelector(sel), isCM ? 1 : 0];
}

+ (BOOL)hookClass:(NSString *)className
         selector:(SEL)sel
      replacement:(IMP)replacement
         original:(IMP *)origOut {
    return [self hookClass:className selector:sel replacement:replacement
                  original:origOut classMethod:NO];
}

+ (BOOL)hookClassMethod:(NSString *)className
               selector:(SEL)sel
           replacement:(IMP)replacement
              original:(IMP *)origOut {
    return [self hookClass:className selector:sel replacement:replacement
                  original:origOut classMethod:YES];
}

+ (BOOL)hookClass:(NSString *)className
         selector:(SEL)sel
      replacement:(IMP)replacement
         original:(IMP *)origOut
      classMethod:(BOOL)isCM {
    Class cls = NSClassFromString(className);
    if (!cls) {
        [HushLogger log:@"SKIP_CLASS  %@ %@", className, NSStringFromSelector(sel)];
        return NO;
    }
    Method m = isCM ? class_getClassMethod(cls, sel) : class_getInstanceMethod(cls, sel);
    if (!m) {
        [HushLogger log:@"SKIP_METHOD %@ %@", className, NSStringFromSelector(sel)];
        return NO;
    }
    NSString *key = [self keyForClass:className selector:sel classMethod:isCM];
    @synchronized (sHookLock) {
        if ([sHookedSet containsObject:key]) {
            [HushLogger log:@"OK(已装载)  %@ %@", className, NSStringFromSelector(sel)];
            return YES;
        }
        [sHookedSet addObject:key];
    }
    IMP orig = method_getImplementation(m);
    if (origOut) *origOut = orig;
    // 原插件此处走 _MSHookMessageEx（CydiaSubstrate）；Theos 工程里等价调用。
    MSHookMessageEx(cls, sel, replacement, origOut);
    @synchronized (sRecords) {
        [sRecords addObject:[NSString stringWithFormat:@"%@ %@", className, NSStringFromSelector(sel)]];
    }
    [HushLogger log:@"OK          %@ %@", className, NSStringFromSelector(sel)];
    return YES;
}

+ (void)hookClass:(NSString *)className
       candidates:(NSArray<NSString *> *)selectors
      replacement:(IMP)replacement
         original:(IMP *)origOut {
    for (NSString *s in selectors) {
        [self hookClass:className selector:NSSelectorFromString(s)
            replacement:replacement original:origOut];
    }
}

+ (BOOL)addMethod:(NSString *)className
         selector:(SEL)sel
     replacement:(IMP)replacement
        original:(IMP *)origOut {
    Class cls = NSClassFromString(className);
    if (!cls) return NO;
    const char *types = "v@:";
    if (origOut) *origOut = NULL;
    return class_addMethod(cls, sel, replacement, types);
}

+ (BOOL)isHookedClass:(NSString *)className selector:(SEL)sel classMethod:(BOOL)isClassMethod {
    NSString *key = [self keyForClass:className selector:sel classMethod:isClassMethod];
    @synchronized (sHookLock) {
        return [sHookedSet containsObject:key];
    }
}

+ (NSArray<NSString *> *)records {
    @synchronized (sRecords) {
        return [sRecords copy];
    }
}

+ (NSString *)dumpReport {
    return [[self records] componentsJoinedByString:@"\n"];
}

+ (void)note:(NSString *)note {
    [HushLogger log:@"[Patch] %@", note];
}

+ (void)reset {
    @synchronized (sHookLock) {
        [sHookedSet removeAllObjects];
    }
    @synchronized (sRecords) {
        [sRecords removeAllObjects];
    }
}

@end
