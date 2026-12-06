// HushConfig.h — 配置中心（单例）
// 反编译报告 §1：dispatch_once 单例；NSUserDefaults + 内存开关缓存；
// registerDefaults 注册 136 项默认值；isEnabled 先查缓存再读 defaults。
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// 需激活键 / 互斥键（反编译报告 §1.10；需激活清单只逐个确认了 7 个，
// 其余 10 个见报告未确认清单第 3 项，补齐前不要把未确认的键放进集合）。
extern BOOL HushKeyNeedsActivation(NSString *key);
extern BOOL HushKeyHasExclusivePeer(NSString *key);

// 互斥组（5 个，同一时间只允许一个为开，面板层执行开一关四）
extern NSArray<NSString *> *HushExclusivePeerGroup(void);

@interface HushConfig : NSObject

@property (nonatomic, strong, readonly) NSUserDefaults *defaults;
@property (nonatomic, strong, readonly) NSMutableDictionary<NSString *, id> *flagCache;

+ (instancetype)shared;

- (void)registerDefaults;
- (void)prewarmFlagCache;
- (void)resetToDefaults;

- (BOOL)isEnabled:(NSString *)key;
- (BOOL)isEnabled:(NSString *)key default:(BOOL)def;
- (void)setEnabled:(BOOL)enabled forKey:(NSString *)key;

- (nullable NSString *)stringForKey:(NSString *)key;
- (void)setString:(nullable NSString *)value forKey:(NSString *)key;

- (NSDictionary<NSString *, id> *)snapshot;

@end

NS_ASSUME_NONNULL_END
