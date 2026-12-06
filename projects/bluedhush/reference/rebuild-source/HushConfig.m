// HushConfig.m — 配置中心
// 反编译报告 §1：init 里 _defaults = standardUserDefaults，_flagCache = 空字典，
// 然后 registerDefaults，并注册通知清 flag 缓存；isEnabled 缓存优先。
#import "HushConfig.h"
#import "HushKeys.h"
#import "HushLogger.h"

// 互斥组（反编译报告 §1.10 逐字节确认的 5 个键）
static NSArray<NSString *> *kHushExclusivePeers = nil;

// 需激活键：反编译已逐个确认的 7 个。其余 10 个未确认，见反编译报告 §11 第 3 项，
// 补齐前不要往集合里加未确认的键。
static NSSet<NSString *> *kHushNeedsActivationKeys = nil;
static NSDictionary<NSString *, id> *kHushDefaults = nil;

static NSString *HushExplicitKey(NSString *key) {
    return [@"hush_explicit_" stringByAppendingString:(key.length ? key : @"")];
}

NSArray<NSString *> *HushExclusivePeerGroup(void) {
    return kHushExclusivePeers;
}

BOOL HushKeyNeedsActivation(NSString *key) {
    if (key.length == 0) return NO;
    return [kHushNeedsActivationKeys containsObject:key];
}

BOOL HushKeyHasExclusivePeer(NSString *key) {
    return [kHushExclusivePeers containsObject:key];
}

@interface HushConfig ()
@property (nonatomic, strong, readwrite) NSUserDefaults *defaults;
@property (nonatomic, strong, readwrite) NSMutableDictionary<NSString *, id> *flagCache;
@end

@implementation HushConfig

+ (instancetype)shared {
    static HushConfig *s = nil;
    static dispatch_once_t t;
    dispatch_once(&t, ^{
        s = [[HushConfig alloc] init];
    });
    return s;
}

- (instancetype)init {
    self = [super init];
    if (!self) return nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        kHushExclusivePeers = @[@"switch_track", @"switch_physical_track",
                                @"switch_track_instant", @"switch_device_fake",
                                @"switch_device_empty"];
        kHushNeedsActivationKeys = [NSSet setWithArray:@[
            @"switch_virtual_location", @"switch_track", @"switch_physical_track",
            @"switch_track_instant", @"switch_device_fake", @"switch_device_empty",
            @"switch_license_bypass",
            // TODO: 补齐其余 10 个需激活键（反编译报告 §11 第 3 项）
        ]];
        kHushDefaults = @{
#include "HushDefaults.inc"
        };
    });
    _defaults = [NSUserDefaults standardUserDefaults];
    _flagCache = [NSMutableDictionary dictionary];
    [self registerDefaults];
    // TODO: 注册 NSUserDefaults 变化通知，清 flag 缓存
    // （原实现通知名/选择器未确认，见反编译报告 §11 第 1 项）
    return self;
}

- (void)registerDefaults {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSDictionary *d = @{
#include "HushDefaults.inc"   // 136 项，由 defaults_pairs.json 生成
        };
        [self.defaults registerDefaults:d];
    });
}

- (void)prewarmFlagCache {
    // 单次快照：把全部 136 项默认值读进 _flagCache，后续 isEnabled 先查缓存。
    NSDictionary *d = [self.defaults dictionaryRepresentation];
    @synchronized (self.flagCache) {
        for (NSString *k in d) {
            id v = d[k];
            if (v) self.flagCache[k] = v;
        }
    }
}

- (void)resetToDefaults {
    // TODO: switch_log_level 的单独处理语义未确认（反编译报告 §11 第 1 项），
    // 恢复默认值时先保留它。
    id keepLogLevel = [self.defaults objectForKey:@"switch_log_level"];
    NSDictionary *d = @{
#include "HushDefaults.inc"
    };
    for (NSString *k in d) {
        [self.defaults removeObjectForKey:HushExplicitKey(k)];
        [self.defaults setObject:d[k] forKey:k];
    }
    if (keepLogLevel) [self.defaults setObject:keepLogLevel forKey:@"switch_log_level"];
    @synchronized (self.flagCache) {
        [self.flagCache removeAllObjects];
    }
}

- (BOOL)isEnabled:(NSString *)key {
    return [self isEnabled:key default:NO];
}

- (BOOL)isEnabled:(NSString *)key default:(BOOL)def {
    if (key.length == 0) return def;
    // 只有用户在本插件面板里改过的键才读持久值；其余键一律回文档默认值。
    id explicit = [self.defaults objectForKey:HushExplicitKey(key)];
    if (![explicit boolValue]) {
        id dv = kHushDefaults[key];
        if ([dv isKindOfClass:[NSNumber class]]) return [dv boolValue];
        if ([dv isKindOfClass:[NSString class]]) return [dv boolValue];
        return def;
    }
    id v = nil;
    @synchronized (self.flagCache) {
        v = self.flagCache[key];
    }
    if (!v) v = [self.defaults objectForKey:key];
    if (!v) return def;
    if ([v isKindOfClass:[NSNumber class]]) return [v boolValue];
    if ([v isKindOfClass:[NSString class]]) return [v boolValue];
    return def;
}

- (void)setEnabled:(BOOL)enabled forKey:(NSString *)key {
    [self.defaults setBool:YES forKey:HushExplicitKey(key)];
    [self.defaults setBool:enabled forKey:key];
    @synchronized (self.flagCache) {
        self.flagCache[key] = @(enabled);
    }
}

- (nullable NSString *)stringForKey:(NSString *)key {
    id explicit = [self.defaults objectForKey:HushExplicitKey(key)];
    if (![explicit boolValue]) {
        id dv = kHushDefaults[key];
        if ([dv isKindOfClass:[NSString class]]) return dv;
        if ([dv isKindOfClass:[NSNumber class]]) return [dv stringValue];
    }
    id v = [self.defaults objectForKey:key];
    if ([v isKindOfClass:[NSString class]]) return v;
    if ([v isKindOfClass:[NSNumber class]]) return [v stringValue];
    return nil;
}

- (void)setString:(nullable NSString *)value forKey:(NSString *)key {
    if (value) {
        [self.defaults setObject:value forKey:key];
        @synchronized (self.flagCache) {
            self.flagCache[key] = value;
        }
    } else {
        [self.defaults removeObjectForKey:key];
        @synchronized (self.flagCache) {
            [self.flagCache removeObjectForKey:key];
        }
    }
}

- (NSDictionary<NSString *, id> *)snapshot {
    return [self.defaults dictionaryRepresentation];
}

@end

// _HushKeyValue / _HushKeyValueDeep（反编译报告 §1.8/§1.9）：
// 动态 getter 解析链。取值顺序：字典直取 → 动态 getter（get<Key>/is<Key>/ _<key>/<key>）
// → ivar 回退（sub_0x3b630，未展开，见报告 §11 第 2 项）。
// 复刻时按调用点传入的默认值兜底；集中默认值表只有 registerDefaults 的 136 项。
