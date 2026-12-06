// HushLogger.m — 日志
// 深挖报告 §7.3：级别持久化（loadLevelFromConfig / persistLevel），
// 文件输出带节流与滚动（openFdIfNeeded / rollIfNeeded / flushBuffer / appendLine）。
#import "HushLogger.h"
#import "HushConfig.h"

static HushLogLevel sLevel = HushLogLevelInfo;
static NSFileHandle *sFd = nil;
static NSObject *sLogLock = nil;
static NSTimeInterval sLastFlush = 0;

@implementation HushLogger

+ (void)initialize {
    if (self == [HushLogger class]) {
        sLogLock = [[NSObject alloc] init];
        [self loadLevelFromConfig];
    }
}

+ (HushLogLevel)level { return sLevel; }

+ (void)setLevel:(HushLogLevel)level {
    sLevel = level;
    [self persistLevel:level];
}

+ (BOOL)isEnabledForLevel:(HushLogLevel)level {
    return level >= sLevel;
}

+ (void)loadLevelFromConfig {
    // 级别持久化键：switch_log_level（40 个无默认值键之一）
    NSNumber *n = [[HushConfig shared].defaults objectForKey:@"switch_log_level"];
    if (n) sLevel = (HushLogLevel)[n integerValue];
}

+ (void)persistLevel:(HushLogLevel)level {
    [[HushConfig shared].defaults setInteger:level forKey:@"switch_log_level"];
}

+ (NSString *)logFilePath {
    NSArray *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    return [paths.firstObject stringByAppendingPathComponent:@"hush.log"];
}

+ (void)openFdIfNeeded {
    if (sFd) return;
    NSString *path = [self logFilePath];
    [[NSFileManager defaultManager] createFileAtPath:path contents:nil attributes:nil];
    sFd = [NSFileHandle fileHandleForWritingAtPath:path];
    [sFd seekToEndOfFile];
}

+ (void)rollIfNeeded {
    // 单文件超 1MB 则截断重写（原插件有滚动逻辑，具体阈值未确认，用 1MB 兜底）
    NSString *path = [self logFilePath];
    NSDictionary *attr = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil];
    if ([attr fileSize] > 1024 * 1024) {
        [sFd closeFile]; sFd = nil;
        [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
        [self openFdIfNeeded];
    }
}

+ (void)appendLine:(NSString *)line {
    @synchronized (sLogLock) {
        [self openFdIfNeeded];
        [self rollIfNeeded];
        NSData *d = [[line stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
        [sFd writeData:d];
        NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
        if (now - sLastFlush > 1.0) {
            [sFd synchronizeFile];
            sLastFlush = now;
        }
    }
}

+ (void)flushBuffer {
    @synchronized (sLogLock) {
        [sFd synchronizeFile];
    }
}

+ (void)emit:(NSString *)message levelTag:(NSString *)tag throttle:(BOOL)throttle {
    (void)throttle;
    NSDateFormatter *fmt = [[NSDateFormatter alloc] init];
    fmt.dateFormat = @"yyyy-MM-dd HH:mm:ss";
    NSString *line = [NSString stringWithFormat:@"[%@] %@ %@", [fmt stringFromDate:[NSDate date]], tag, message];
    NSLog(@"%@", line);
    [self appendLine:line];
}

+ (void)log:(NSString *)format, ... {
    va_list ap;
    va_start(ap, format);
    NSString *msg = [[NSString alloc] initWithFormat:format arguments:ap];
    va_end(ap);
    [self emit:msg levelTag:@"INFO" throttle:NO];
}

+ (void)logLevel:(HushLogLevel)level format:(NSString *)format, ... {
    if (![self isEnabledForLevel:level]) return;
    va_list ap;
    va_start(ap, format);
    NSString *msg = [[NSString alloc] initWithFormat:format arguments:ap];
    va_end(ap);
    NSString *tag = (level == HushLogLevelDebug) ? @"DEBUG" : (level == HushLogLevelWarn) ? @"WARN" : (level == HushLogLevelError) ? @"ERROR" : @"INFO";
    [self emit:msg levelTag:tag throttle:NO];
}

+ (void)logSync:(NSString *)message {
    [self emit:message levelTag:@"INFO" throttle:NO];
    [self flushBuffer];
}

+ (NSString *)tail:(NSUInteger)lines {
    NSString *content = [NSString stringWithContentsOfFile:[self logFilePath]
                                                  encoding:NSUTF8StringEncoding error:nil];
    if (!content) return @"";
    NSArray *all = [content componentsSeparatedByString:@"\n"];
    if (all.count <= lines) return content;
    return [[all subarrayWithRange:NSMakeRange(all.count - lines, lines)] componentsJoinedByString:@"\n"];
}

+ (void)clear {
    @synchronized (sLogLock) {
        [sFd closeFile]; sFd = nil;
        [[NSFileManager defaultManager] removeItemAtPath:[self logFilePath] error:nil];
    }
}

@end
