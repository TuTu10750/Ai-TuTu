// HushLicense.h — 授权/激活（深挖报告 §7.2：13 个类方法；反编译报告 §2）
// 校验链：本地先放行 + 异步远程复核；签名 HMAC-SHA256 前 8 字节；
// 设备绑定 IDFV 末 4 位 hex；tail=0 通用码。
// 注意：首次激活时间戳与全局激活标志的 NSUserDefaults 键名未确认
// （反编译报告 §11 第 4 项），此处用占位键名并打 TODO，补确认后再改。
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface HushLicense : NSObject

+ (NSString *)deviceCode;
+ (nullable NSString *)storedCode;
+ (BOOL)isActivated;
+ (BOOL)activateWithCode:(NSString *)code error:(NSError **)error;

+ (nullable NSDictionary *)parseCode:(NSString *)code;
+ (BOOL)verifySignature:(NSDictionary *)parsed;
+ (BOOL)verifyDevice:(NSDictionary *)parsed;
+ (nullable NSString *)failureReason:(NSDictionary *)parsed code:(NSString *)code;
+ (BOOL)withinUsageDuration:(NSDictionary *)parsed;
+ (NSTimeInterval)expiryTimestamp;

+ (void)startExpiryMonitor;
+ (void)expiryTick;
+ (void)clearActivation;
+ (void)recheckRemoteAsync:(NSString *)code;

@end

// 远程复核的 NSURLSession 代理：信任校验服务器的自签证书。
// （原实现是否放行任意证书未逐行确认，见反编译报告 §11 第 6 项；
//  此处只信任该 IP 的证书链里出现的自签证书，不做全局放行。）
@interface HushLicenseSessionDelegate : NSObject <NSURLSessionDelegate>
@end

NS_ASSUME_NONNULL_END
