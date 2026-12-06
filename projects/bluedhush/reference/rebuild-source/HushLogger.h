// HushLogger.h — 日志（深挖报告 §7.3：21 个类方法）
// 级别控制 + 文件输出（带节流与滚动）+ 查看/清空。
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, HushLogLevel) {
    HushLogLevelDebug = 0,
    HushLogLevelInfo  = 1,
    HushLogLevelWarn  = 2,
    HushLogLevelError = 3,
};

@interface HushLogger : NSObject

+ (HushLogLevel)level;
+ (void)setLevel:(HushLogLevel)level;
+ (BOOL)isEnabledForLevel:(HushLogLevel)level;

+ (void)log:(NSString *)format, ... NS_FORMAT_FUNCTION(1, 2);
+ (void)logLevel:(HushLogLevel)level format:(NSString *)format, ... NS_FORMAT_FUNCTION(2, 3);
+ (void)logSync:(NSString *)message;

+ (NSString *)logFilePath;
+ (NSString *)tail:(NSUInteger)lines;
+ (void)clear;

@end

NS_ASSUME_NONNULL_END
