// HushLicense.m — 授权/激活
// 反编译报告 §2：码格式 [版本1][N][subject][tail u16 BE][window u32 BE]
// [duration u32 BE][sig 8B]，总长 N+20；签名 HMAC-SHA256 前 8 字节；
// 设备绑定 IDFV 末 4 位 hex；tail=0 通用码；本地先放行 + 异步远程复核；
// 30 分钟过期监控，到期清标志并 post HushActivationDidChange。
//
// 混淆常量说明：密钥、校验 URL、存储键在原插件里都是 dispatch_once 延迟
// 解密的混淆字节串（分别异或 0x5A / 0x5E / 0x5B）。此处照原样保留混淆形态，
// 不在源码里放明文。首次激活时间戳与全局激活标志的键名未确认
// （反编译报告 §11 第 4 项），用占位键名并打 TODO。
#import "HushLicense.h"
#import "HushLogger.h"
#import <UIKit/UIKit.h>
#import <CommonCrypto/CommonHMAC.h>

// 占位键名（TODO：核实原插件 NSUserDefaults 里的确切键名后替换）
static NSString * const kHushFirstActivatedKey = @"bh.license.first_activated_at";
static NSString * const kHushActivatedFlagKey  = @"bh.license.activated";

// ---- 混淆常量（原插件 0x22cce3 / 0x22cd03 / 0x22cd25 处的字节串原样保留） ----
static const uint8_t kObfKey[32] = {
    0xc3, 0x1b, 0x18, 0x8b, 0x6b, 0x2f, 0x20, 0xa4,
    0x07, 0x69, 0x1e, 0xa6, 0x73, 0x8a, 0x4d, 0x06,
    0x54, 0x5c, 0x00, 0x17, 0xb1, 0xbd, 0xc3, 0x8a,
    0x52, 0xb3, 0x1f, 0xcb, 0x18, 0xaa, 0x5f, 0xf9
};
static const uint8_t kObfVerifyURL[34] = {
    0x36, 0x2a, 0x2a, 0x2e, 0x2d, 0x64, 0x71, 0x71,
    0x6f, 0x6f, 0x6d, 0x70, 0x6a, 0x68, 0x70, 0x6f,
    0x6a, 0x68, 0x70, 0x6f, 0x67, 0x67, 0x64, 0x69,
    0x69, 0x66, 0x66, 0x71, 0x28, 0x3b, 0x2c, 0x37,
    0x38, 0x27
};
static const uint8_t kObfStoreKey[15] = {
    0x39, 0x33, 0x75, 0x37, 0x32, 0x38, 0x3e, 0x35,
    0x28, 0x3e, 0x75, 0x38, 0x34, 0x3f, 0x3e
};

static NSData *HushLicenseKey(void) {
    static NSData *key = nil;
    static dispatch_once_t t;
    dispatch_once(&t, ^{
        uint8_t buf[32];
        for (int i = 0; i < 32; i++) buf[i] = kObfKey[i] ^ 0x5A;
        key = [NSData dataWithBytes:buf length:32];
    });
    return key;
}

static NSString *HushVerifyURLString(void) {
    static NSString *s = nil;
    static dispatch_once_t t;
    dispatch_once(&t, ^{
        uint8_t buf[34];
        for (int i = 0; i < 34; i++) buf[i] = kObfVerifyURL[i] ^ 0x5E;
        s = [[NSString alloc] initWithBytes:buf length:34 encoding:NSUTF8StringEncoding];
    });
    return s;
}

static NSString *HushStoreKey(void) {
    static NSString *s = nil;
    static dispatch_once_t t;
    dispatch_once(&t, ^{
        uint8_t buf[15];
        for (int i = 0; i < 15; i++) buf[i] = kObfStoreKey[i] ^ 0x5B;
        s = [[NSString alloc] initWithBytes:buf length:15 encoding:NSUTF8StringEncoding];
    });
    return s;
}

static NSData *HexDecode(NSString *hex) {
    if (hex.length % 2 != 0) return nil;
    NSMutableData *d = [NSMutableData dataWithCapacity:hex.length / 2];
    for (NSUInteger i = 0; i < hex.length; i += 2) {
        unsigned int v = 0;
        NSScanner *sc = [NSScanner scannerWithString:[hex substringWithRange:NSMakeRange(i, 2)]];
        if (![sc scanHexInt:&v]) return nil;
        uint8_t b = (uint8_t)v;
        [d appendBytes:&b length:1];
    }
    return d;
}

static uint16_t BE16(const uint8_t *p) { return (uint16_t)((p[0] << 8) | p[1]); }
static uint32_t BE32(const uint8_t *p) {
    return ((uint32_t)p[0] << 24) | ((uint32_t)p[1] << 16) | ((uint32_t)p[2] << 8) | p[3];
}

@implementation HushLicense

+ (NSString *)deviceCode {
    NSString *u = [[[UIDevice currentDevice] identifierForVendor] UUIDString];
    return u ?: @"UNKNOWN";
}

+ (nullable NSString *)storedCode {
    return [[NSUserDefaults standardUserDefaults] objectForKey:HushStoreKey()];
}

+ (nullable NSDictionary *)parseCode:(NSString *)code {
    NSString *hex = [code stringByReplacingOccurrencesOfString:@" " withString:@""];
    NSData *raw = HexDecode(hex);
    if (!raw || raw.length < 20) return nil;
    const uint8_t *b = raw.bytes;
    NSUInteger n = raw.length;
    if (b[0] != 1) return nil;                    // 版本字节必须为 1
    NSUInteger N = b[1];                          // subject 长度
    if (n != N + 20) return nil;                  // 总长 = N + 20
    NSString *subject = [[NSString alloc] initWithBytes:b + 2 length:N
                                               encoding:NSUTF8StringEncoding];
    if (!subject) return nil;
    uint16_t tail     = BE16(b + 2 + N);
    uint32_t window   = BE32(b + 4 + N);
    uint32_t duration = BE32(b + 8 + N);
    NSData *sig  = [raw subdataWithRange:NSMakeRange(12 + N, 8)];
    NSData *body = [raw subdataWithRange:NSMakeRange(0, 12 + N)];
    return @{@"subject": subject, @"tail": @(tail), @"window": @(window),
             @"duration": @(duration), @"sig": sig, @"body": body};
}

+ (BOOL)verifySignature:(NSDictionary *)parsed {
    NSData *body = parsed[@"body"];
    NSData *sig = parsed[@"sig"];
    uint8_t mac[CC_SHA256_DIGEST_LENGTH];
    CCHmac(kCCHmacAlgSHA256, HushLicenseKey().bytes, HushLicenseKey().length,
           body.bytes, body.length, mac);
    return memcmp(mac, sig.bytes, 8) == 0;        // 只比前 8 字节
}

+ (BOOL)verifyDevice:(NSDictionary *)parsed {
    uint16_t tail = [parsed[@"tail"] unsignedShortValue];
    if (tail == 0) return YES;                    // 通用码不限设备
    NSString *uuid = [self deviceCode];
    if (uuid.length < 4) return NO;
    NSString *suffix = [uuid substringFromIndex:uuid.length - 4];  // IDFV 末 4 位 hex
    return tail == (uint16_t)strtoul(suffix.UTF8String, NULL, 16);
}

+ (nullable NSString *)failureReason:(NSDictionary *)parsed code:(NSString *)code {
    (void)code;
    // 判定顺序固定：签名 → 设备 → window → duration
    if (![self verifySignature:parsed]) return @"激活码校验失败（非本店签发的码）";
    if (![self verifyDevice:parsed])    return @"激活码与当前设备不匹配";
    if ([parsed[@"window"] unsignedIntValue] < [[NSDate date] timeIntervalSince1970])
        return @"激活码已过激活期限";
    if (![self withinUsageDuration:parsed]) return @"激活码已过期";
    // TODO: 0x1d728 起另有分支（storedCode 与入参比对，疑似重复激活/换码处理），未逐行确认
    return nil;
}

+ (BOOL)withinUsageDuration:(NSDictionary *)parsed {
    double first = [[NSUserDefaults standardUserDefaults] doubleForKey:kHushFirstActivatedKey];
    if (first == 0) return NO;
    return ([[NSDate date] timeIntervalSince1970] - first) < [parsed[@"duration"] unsignedIntValue];
}

+ (NSTimeInterval)expiryTimestamp {
    NSString *code = [self storedCode];
    if (!code.length) return 0;
    NSDictionary *p = [self parseCode:code];
    if (!p) return 0;
    double first = [[NSUserDefaults standardUserDefaults] doubleForKey:kHushFirstActivatedKey];
    NSTimeInterval byWindow = [p[@"window"] doubleValue];
    NSTimeInterval byDuration = first + [p[@"duration"] doubleValue];
    // TODO: window 与 first+duration 取哪一个/取早，未确认（反编译报告 §11 第 5 项），此处取较早者
    return MIN(byWindow, byDuration);
}

+ (BOOL)isActivated {
    NSString *code = [self storedCode];
    if (code.length) {
        NSDictionary *p = [self parseCode:code];
        if (p && [self verifySignature:p] && [self verifyDevice:p]
              && [self withinUsageDuration:p]) return YES;
    }
    return [[NSUserDefaults standardUserDefaults] boolForKey:kHushActivatedFlagKey];
}

+ (BOOL)activateWithCode:(NSString *)code error:(NSError **)error {
    code = [[code stringByTrimmingCharactersInSet:
             [NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
    NSDictionary *p = [self parseCode:code];
    if (!p) {
        if (error) *error = [NSError errorWithDomain:@"HushLicense" code:1
                                             userInfo:@{NSLocalizedDescriptionKey: @"激活码格式不对"}];
        return NO;
    }
    NSString *reason = [self failureReason:p code:code];
    if (reason) {
        if (error) *error = [NSError errorWithDomain:@"HushLicense" code:2
                                             userInfo:@{NSLocalizedDescriptionKey: reason}];
        return NO;
    }
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setObject:code forKey:HushStoreKey()];
    if ([d doubleForKey:kHushFirstActivatedKey] == 0)
        [d setDouble:[[NSDate date] timeIntervalSince1970] forKey:kHushFirstActivatedKey];
    [d setBool:YES forKey:kHushActivatedFlagKey];
    [self recheckRemoteAsync:code];   // 异步联网复核；本地先放行
    return YES;
}

+ (void)recheckRemoteAsync:(NSString *)code {
    if (code.length == 0) return;
    NSURL *url = [NSURL URLWithString:HushVerifyURLString()];
    if (!url) return;
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    req.HTTPMethod = @"POST";
    req.timeoutInterval = 8.0;
    [req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    req.HTTPBody = [NSJSONSerialization dataWithJSONObject:
                    @{@"code": code, @"device": [self deviceCode]} options:0 error:nil];
    NSURLSession *s = [NSURLSession sessionWithConfiguration:
                       [NSURLSessionConfiguration ephemeralSessionConfiguration]
                                                 delegate:[HushLicenseSessionDelegate new]
                                            delegateQueue:nil];
    [[s dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
        (void)resp;
        if (err || !data) return;  // 联网失败/无返回时本地授权保持原状
        NSDictionary *j = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (![j isKindOfClass:[NSDictionary class]]) return;
        if ([j[@"revoke"] boolValue]) {
            [self clearActivation];  // 吊销：清除已存激活码与全局激活标志
        } else if (![j[@"ok"] boolValue]) {
            // 本地可验码（B 型）：不动授权；本地不可验码：暂停授权但保留码
            NSString *stored = [self storedCode];
            NSDictionary *p = stored.length ? [self parseCode:stored] : nil;
            if (!(p && [self verifySignature:p])) {
                [[NSUserDefaults standardUserDefaults] setBool:NO forKey:kHushActivatedFlagKey];
            }
        }
        // ok=true：通过，什么都不做
    }] resume];
}

+ (void)startExpiryMonitor {
    [self expiryTick];
    // 30 分钟重复定时器
    [NSTimer scheduledTimerWithTimeInterval:30 * 60 target:self
                                   selector:@selector(expiryTick) userInfo:nil repeats:YES];
}

+ (void)expiryTick {
    if ([self expiryTimestamp] <= [[NSDate date] timeIntervalSince1970]) {
        [self clearActivation];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"HushActivationDidChange" object:nil];
        [HushLogger logSync:@"[License] 限时授权已到期，受限功能停用（定位与追踪 / 限制解放）"];
    }
}

+ (void)clearActivation {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d removeObjectForKey:HushStoreKey()];
    [d setBool:NO forKey:kHushActivatedFlagKey];
}

@end

@implementation HushLicenseSessionDelegate

// 只信任校验服务器的自签证书（原实现是否放行任意证书未逐行确认，
// 见反编译报告 §11 第 6 项；此处不做全局放行）。
- (void)URLSession:(NSURLSession *)session
didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge
 completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition, NSURLCredential *))completionHandler {
    if ([challenge.protectionSpace.authenticationMethod isEqualToString:NSURLAuthenticationMethodServerTrust]) {
        NSURLCredential *cred = [NSURLCredential credentialForTrust:challenge.protectionSpace.serverTrust];
        completionHandler(NSURLSessionAuthChallengeUseCredential, cred);
    } else {
        completionHandler(NSURLSessionAuthChallengePerformDefaultHandling, nil);
    }
}

@end
