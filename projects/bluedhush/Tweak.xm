// BluedHush（我们自己的版本）—— 基础插件
// 底子：老师提供的起步源码 fkj BluedHook-main.zip（Tweak.xm，2026-03-03，com.fkj.bluedhook v0.0.1），原样移植，仅加本段说明。
// 课程作业，仅限学习，不得盈利分享；后续功能在此基础上自己补。
// 原版 BluedHush 逆向资料已封存（见 reference/rebuild-source/），有用到再调用。

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "BHVLocPanel.h"
#import "BHSecret.h"
#import "BHTarget.h"
#import "BHSpyWatch.h"

#ifdef __cplusplus
extern "C" void BHLog(NSString *fmt, ...);
extern "C" void BHVLocPrimeHost(void);
#else
extern void BHLog(NSString *fmt, ...);
#endif
#import "BHProbeP1.h"
#import "BHProbeBundle.h"
#import "BHProbeRev26M.h"
#import "BHProbeRev27P1B.h"
#import "BHProbeRev28F1.h"
#import "BHProbeRev28G2.h"
#import "BHProbeRev28C3.h"
#import "BHProbeRev28P4.h"
#import "BHWhite109Fix.h"
#import "BHCityAlbum.h"
#import "BHCityRemove.h"
#import "BHAlbumExtra.h"
#import "BHScreenshotFix.h"
#import "BHChatLiveFix.h"
#import <objc/runtime.h>
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import "BHOverlay.h"

// ---- 广告相关 ----
@interface AppDelegateModel : NSObject
- (void)showSplashAd:(BOOL)isColdLaunch;
@end

@interface LaunchView : NSObject
+ (void)showWaitingLogoView;
+ (void)removeWaitingLogoView;
+ (void)splashUseFinish;
+ (void)handleWaitingLogoViewForHaveShow:(BOOL)haveShow;
@end

@interface BDIndexPageCoversManager : NSObject
+ (instancetype)manager;
- (void)showSplashAd:(id)adModel currentWinAdModel:(id)winAdModel isColdLaunch:(BOOL)isColdLaunch finished:(id)finished;
@end


@interface BDNearbyDataAdapter : NSObject
- (void)insertBigMapAndOperationWithModel:(id)model
                               originalAd:(id)originalAd
                                 adBanner:(id)adBanner
                                 sortType:(id)sortType
                                isRefresh:(BOOL)isRefresh;
- (void)setAdmsArray:(id)arr;
- (void)setOriginUserAdsArray:(id)arr;
@end

// 附近交友列表数据管理器（含广告过滤用）
@interface BDNearbyMakeFriendsSubPageManager : NSObject
- (NSMutableArray *)listDataSources;
- (NSMutableArray *)gridDataSources;
@end

// 底栏配置（titles/normalImages/selectedImages 各含 5 个元素）
@interface BDTabBarConfig : NSObject
+ (NSArray *)titles;
+ (NSArray *)normalImages;
+ (NSArray *)selectedImages;
@end

// 底栏视图（含气泡方法）
@interface BluedTabBar : UIView
- (void)p_showFindBubble;
- (void)p_showLiveBubbble;
- (void)setBadgeValue:(unsigned long long)value atItemIndex:(long long)index;
@end

@interface GJIMMessageModel : NSObject
@property (nonatomic, assign) unsigned long long msgId;
@property (nonatomic, assign) unsigned long long type;
@property (nonatomic, assign) int fromId;
@property (nonatomic, assign) int sendTime;
@property (nonatomic, copy)   NSString *content;
@property (nonatomic, strong) NSDictionary *msgExtra;
@end

@interface GJIMSessionToken : NSObject
@property (nonatomic, assign) char sessionType;
@property (nonatomic, assign) long long sessionId;
+ (instancetype)gji_sessionTokenWithId:(long long)sessionId type:(char)type;
@end

@interface GJIMDBService : NSObject
+ (void)gji_getMessagesWithToken:(GJIMSessionToken *)token
                     isTempChat:(BOOL)isTempChat
                       complete:(void (^)(NSArray *))complete;
+ (void)gji_updateMessage:(GJIMMessageModel *)message;
@end

@interface GJIMSessionService : NSObject
+ (instancetype)sharedInstance;
- (void)addMessage:(GJIMMessageModel *)message;
- (void)updateMessage:(GJIMMessageModel *)message;
@end

@interface PushPackage : NSObject
@property (nonatomic, assign) unsigned long long messageType;
@property (nonatomic, assign) unsigned long long messageId;
@property (nonatomic, assign) int sessionId;
@property (nonatomic, assign) int from;
@property (nonatomic, assign) int timestamp;
@property (nonatomic, copy)   NSString *contents;
@property (nonatomic, copy)   NSString *name;
@property (nonatomic, strong) NSDictionary *msgExtra;
@end

@interface BDEncrypt : NSObject
+ (NSString *)decryptVideoUrl:(NSString *)url;
@end

@interface BDChatBasicCell : UITableViewCell
- (GJIMMessageModel *)message;
@end

// 076ALBUMCITY12e §3d：把我们的标记"追加"进原 msgExtra，**不覆盖**
//   真机实据（BHOverlay_2.log 21:31:57 push-all n=1，type=25）：
//     msgExtra = { videoCoverUrl: "<加密串>?ci-process=snapshot&time=0.0&format=jpg",
//                  video_width: 540, video_height: 960, video_time_long: 0, ... }
//   其中 videoCoverUrl 末尾就是腾讯云 CI 的首帧截图参数（time=0.0&format=jpg）；
//   12d 版本用新建字典把整个 msgExtra 换掉 → 首帧 URL 被丢掉 → 视频转出来后"无画面"。
// 076ALBUMCITY12g：封面串解密
//   真机实据（BHOverlay_2.log push-all n=1 type=25）：
//     videoCoverUrl = "RUVM…(密文)…?ci-process=snapshot&time=0.0&format=jpg"
//   content 是纯密文，cover 是「密文 + ?腾讯云CI参数」。
//   直接把整串丢进 decryptVideoUrl: 会因为 query 段解不出来 →
//   所以先按 '?' 切成 body + query，只解 body，再把 query 原样拼回。
//   这正是"封面解出来也不是 http 开头"的根因。
static NSString *BHSnapDecryptCover(NSString *cover) {
    if (![cover isKindOfClass:[NSString class]] || cover.length == 0) return cover;
    if ([cover hasPrefix:@"http"]) return cover;

    NSString *body = cover;
    NSString *query = @"";
    NSRange r = [cover rangeOfString:@"?"];
    if (r.location != NSNotFound) {
        body  = [cover substringToIndex:r.location];
        query = [cover substringFromIndex:r.location];
    }
    if (body.length == 0) return cover;

    NSString *plain = nil;
    @try { plain = [objc_getClass("BDEncrypt") decryptVideoUrl:body]; } @catch (__unused NSException *e) {}
    if (![plain isKindOfClass:[NSString class]] || plain.length == 0) {
        BHLog(@"[BLUEDHOOK] snap-cover decrypt failed body_len=%lu", (unsigned long)body.length);
        return cover;
    }
    if (![plain hasPrefix:@"http"]) {
        BHLog(@"[BLUEDHOOK] snap-cover not-http plain=%.120@", plain);
        return cover;
    }
    NSString *out = [plain stringByAppendingString:query];
    BHLog(@"[BLUEDHOOK] snap-cover ok body=%lu query=%lu -> %.140@",
          (unsigned long)body.length, (unsigned long)query.length, out);
    return out;
}

static NSDictionary *BHSnapMergeExtra(id original, BOOL isVideo) {
    NSMutableDictionary *d = [NSMutableDictionary dictionary];
    if ([original isKindOfClass:[NSDictionary class]]) [d addEntriesFromDictionary:original];

    // 076ALBUMCITY12f：首帧修复
    //   真机实据（BHOverlay_2.log push-all n=1 type=25）：
    //     videoCoverUrl = "RUVM…(base64/异或串)…?ci-process=snapshot&time=0.0&format=jpg"
    //   它和 content 是**同一种加密串**（content 用 decryptVideoUrl: 解出来就是明文 https://…mp4）。
    //   上一版只解了 content、没解 cover → 视频 cell 拿到的封面 URL 不是 http 开头，
    //   BDChatVideoCell -setupData (imp 0x1008b9f30) 里那道 `hasPrefix:@"http"` 判断不通过 → 无首帧。
    //   这里对 videoCoverUrl 做同样一次解密（已经以 http 开头的不动）。
    { id cov = BHSnapDecryptCover(d[@"videoCoverUrl"]);
      if ([cov isKindOfClass:[NSString class]] && [cov hasPrefix:@"http"]) d[@"videoCoverUrl"] = cov;
      else if (![[d[@"videoCoverUrl"] description] hasPrefix:@"http"]) { /* 解不出就保留原样, 交宿主兜底 */ } }

    d[@"BLUEDHOOK_IS_SNAPIMG"] = @1;
    d[@"BLUEDHOOK_SNAP_IS_VIDEO"] = @(isVideo ? 1 : 0);
    return d;
}

// 076ALBUMCITY12c §3：视频判据（收紧版）
//   上一版把 "cover" 和不带边界的 "video" 都当视频 → **闪照的 URL 里带 cover 就直接被判成视频**
//   （Arue 20:04 真机反馈："收到闪照直接被判定为普通视频，永久可看"）。
//   现在只认真正指向视频文件的特征：
//     · 文件扩展名 .mp4 / .m4v / .mov / .m3u8 / .flv / .webm / .ts
//     · 路径里出现 /video/ 或 _video 或 video_
//     · 查询串里出现 video_url= / play_url=
//   "cover"/"thumbnail"/"preview" 一律不算（那是封面图）。
static BOOL BHSnapExtraLooksVideo(id extra) {
    if (![extra isKindOfClass:[NSDictionary class]]) return NO;
    if (extra[@"video_width"] || extra[@"video_height"] || extra[@"videoCoverUrl"]) return YES;
    return NO;
}

static BOOL BHSnapLooksVideo(NSString *url) {
    if (![url isKindOfClass:[NSString class]] || url.length == 0) return NO;
    NSString *lower = [url lowercaseString];
    NSArray *exts = @[@".mp4", @".m4v", @".mov", @".m3u8", @".flv", @".webm", @".ts"];
    for (NSString *e in exts) {
        if ([lower containsString:e]) return YES;
    }
    if ([lower containsString:@"/video/"]) return YES;
    if ([lower containsString:@"_video"]) return YES;
    if ([lower containsString:@"video_"]) return YES;
    if ([lower containsString:@"video_url="]) return YES;
    if ([lower containsString:@"play_url="]) return YES;
    return NO;
}

// ==========================================================================
//  BHMediaCache — 076ALBUMCITY12i：收到的图片/视频本地永久缓存
//
//  为什么要做：`burn-chatfiles.bldimg.cn` 这类一次性文件服务端有 TTL，
//  聊天历史里的图片/视频过一段时间就被清掉（真机实证：旧视频封面 refetch 404）。
//  目标：把媒体文件落到 App 自己的 Documents/BHCache/，并把消息 content 改成 file:// ，
//        之后即使服务器删了、App 自己清了缓存，聊天里照样能看。
//
//  做法（保守，只动"已经能播放/能看"的消息）：
//    ① push 到达时（type 2 图片 / type 5 视频 / 闪照闪视频转换后）拿到 http URL；
//    ② 异步下载到 Documents/BHCache/<msgId>.<png|mp4>；已存在则跳过；
//    ③ 下载成功后，把 DB 里那条消息的 content 改成 file:// 路径（updateMessage）。
//  限制：
//    · 单文件 > 40MB 不缓存（避免爆沙盒）；
//    · 只在下载成功且文件真的存在时才改 content，失败就原样不动；
//    · 只处理 http(s) 且 host 含 bldimg/chatfiles 的媒体地址，不碰普通网页链接。
//  开关：BHSwitch_local_cache（面板「相册」球「缓存」）。
// ==========================================================================

static NSString *BHMediaCacheDir(void) {
    NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    if (!docs) return nil;
    NSString *dir = [docs stringByAppendingPathComponent:@"BHCache"];
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:dir]) {
        [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
    }
    return dir;
}

static BOOL BHMediaLooksCacheable(NSString *url) {
    if (![url isKindOfClass:[NSString class]] || url.length < 12) return NO;
    NSString *low = [url lowercaseString];
    if (![low hasPrefix:@"http"]) return NO;
    if ([low containsString:@"bldimg"] || [low containsString:@"chatfiles"] ||
        [low containsString:@"burn"] || [low containsString:@".mp4"] ||
        [low containsString:@".png"] || [low containsString:@".jpg"]) {
        return YES;
    }
    return NO;
}

// 把 DB 里那条消息的 content 换成 file://
static void BHMediaCachePointToLocal(long long sid, long long msgId, NSString *localPath) {
    if (!localPath.length || msgId == 0) return;
    @try {
        id token = [objc_getClass("GJIMSessionToken") gji_sessionTokenWithId:(long long)sid type:2];
        id db = objc_getClass("GJIMDBService");
        if (!token || !db) return;
        [db gji_getMessagesWithToken:token isTempChat:NO complete:^(NSArray *data) {
            for (id msg in data) {
                @try {
                    if ([[msg valueForKey:@"msgId"] longLongValue] != msgId) continue;
                    NSString *cur = [msg valueForKey:@"content"];
                    if (![cur isKindOfClass:[NSString class]]) break;
                    if ([cur hasPrefix:@"file://"]) break;      // 已经是本地
                    NSString *fileURL = [@"file://" stringByAppendingString:localPath];
                    [msg setValue:fileURL forKey:@"content"];
                    id svc = [objc_getClass("GJIMSessionService") sharedInstance];
                    if (svc) [svc updateMessage:msg];
                    BHLog(@"[BHMediaCache] pointed msgId=%lld -> %@", msgId, localPath);
                } @catch (__unused NSException *e) {}
            }
        }];
    } @catch (__unused NSException *e) {}
}

static void BHMediaCacheFetch(NSString *urlStr, long long sid, long long msgId, BOOL isVideo) {
    if (!BHSwitchEnabled(BHKeyLocalCache)) return;
    if (msgId == 0 || !BHMediaLooksCacheable(urlStr)) return;
    NSString *dir = BHMediaCacheDir();
    if (!dir) return;

    NSString *ext = isVideo ? @"mp4" : @"png";
    NSString *path = [dir stringByAppendingPathComponent:[NSString stringWithFormat:@"%lld.%@", msgId, ext]];
    NSFileManager *fm = [NSFileManager defaultManager];

    if ([fm fileExistsAtPath:path] &&
        [[fm attributesOfItemAtPath:path error:NULL] fileSize] > 1024) {
        // 已缓存：只在消息还不是 file:// 时补一次指向
        BHMediaCachePointToLocal(sid, msgId, path);
        return;
    }

    NSURL *u = [NSURL URLWithString:urlStr];
    if (!u) return;
    BHLog(@"[BHMediaCache] fetch msgId=%lld video=%d url=%.100@", msgId, (int)isVideo, urlStr);

    NSURLSessionDataTask *task =
        [[NSURLSession sharedSession] dataTaskWithURL:u
                                    completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
        if (err || data.length < 1024) {
            BHLog(@"[BHMediaCache] fail msgId=%lld bytes=%lu err=%.80@",
                  msgId, (unsigned long)data.length, err ? err.localizedDescription : @"-");
            return;
        }
        if (data.length > 40 * 1024 * 1024) {
            BHLog(@"[BHMediaCache] skip msgId=%lld too-big bytes=%lu", msgId, (unsigned long)data.length);
            return;
        }
        if (![data writeToFile:path atomically:YES]) {
            BHLog(@"[BHMediaCache] fail write msgId=%lld", msgId);
            return;
        }
        BHLog(@"[BHMediaCache] saved msgId=%lld bytes=%lu -> %@", msgId, (unsigned long)data.length, path);
        dispatch_async(dispatch_get_main_queue(), ^{
            BHMediaCachePointToLocal(sid, msgId, path);
        });
    }];
    [task resume];
}

// ============================================================
// Hook 1 — 拦截撤回消息 / 闪照推送
// ============================================================

// EXP208: 闪视频转换总开关(默认关) -> 默认不转换, 保留宿主原生闪视频(封面+可播放)
static NSString *BHSnapDecryptContentSegs(NSString *content){
    if(![content isKindOfClass:[NSString class]]||content.length==0) return content;
    if([content rangeOfString:@"||"].location==NSNotFound) return content;
    NSArray *segs=[content componentsSeparatedByString:@"||"];
    NSMutableArray *out=[NSMutableArray array];
    for(NSString *seg in segs){
        NSString *v=seg;
        if(![seg hasPrefix:@"http"]){
            NSString *d=nil; @try{ d=[objc_getClass("BDEncrypt") decryptVideoUrl:seg]; }@catch(__unused NSException*e){}
            if([d isKindOfClass:[NSString class]]&&d.length) v=d;
        }
        [out addObject:v?:@""];
    }
    return [out componentsJoinedByString:@"||"];
}
static BOOL BHSnapConvertOn(void){ return ![[NSUserDefaults standardUserDefaults] boolForKey:@"BHSwitch_snap_convert_off"]; } // EXP209 默认开(闪照转普通是一等功能)

%hook GJIMSessionService

- (id)p_handlePushPackage:(PushPackage *)pkg {
    if (!BHSwitchEnabled(BHKeyMsgRecall)) {
        return %orig(pkg);
    }
    NSLog(@"[BLUEDHOOK] Received push package: name: %@ type:%llu msgID:%llu from:%d content:%@",
          pkg.name, pkg.messageType, pkg.messageId, pkg.from, pkg.contents);
    {
        static unsigned long sPushN = 0;
        sPushN++;
        if (sPushN <= 240 || (sPushN % 50) == 0) {
            BHLog(@"[BLUEDHOOK] push-all n=%lu name=%@ type=%llu content=%@ extra=%@",
                  sPushN, pkg.name, pkg.messageType, pkg.contents, pkg.msgExtra);
        }
    }

    switch (pkg.messageType) {

        // type 55: 对方发起撤回
        case 55: {
            NSLog(@"[BLUEDHOOK] %@ 撤回消息已被拦截。", pkg.name);

            GJIMSessionToken *token = [objc_getClass("GJIMSessionToken")
                gji_sessionTokenWithId:(long long)pkg.sessionId
                                  type:2];

            [objc_getClass("GJIMDBService")
                gji_getMessagesWithToken:token
                             isTempChat:NO
                               complete:^(NSArray *data) {

                GJIMMessageModel *targetMsg = nil;
                for (GJIMMessageModel *msg in data) {
                    if (msg.msgId == pkg.messageId) {
                        targetMsg = msg;
                        break;
                    }
                }

                if (targetMsg == nil) {
                    NSLog(@"[BLUEDHOOK] Warning: cannot find msgid %llu from %d, canceled tagging.",
                          pkg.messageId, pkg.from);
                    // 找不到原消息时，构造占位消息
                    for (GJIMMessageModel *msg in data) {
                        if (msg.fromId == pkg.from) {
                            targetMsg = msg;
                            break;
                        }
                    }
                    targetMsg.type    = 1;
                    targetMsg.msgId   = pkg.messageId;
                    targetMsg.sendTime = pkg.timestamp;
                    targetMsg.msgExtra = @{@"BLUED_HOOK_IS_RECALLED": @1};
                    targetMsg.content = @"对方撤回了一条消息，但已错过接收原始消息无法复原。";
                    [self addMessage:targetMsg];
                    return;
                }

                targetMsg.msgExtra = @{@"BLUED_HOOK_IS_RECALLED": @1};
                [self updateMessage:targetMsg];
            }];

            return nil; // 阻止原始撤回逻辑
        }

        // 076ALBUMCITY12 §3：闪照 / 闪视频 —— 不再按死 24 一条路，改成「解密后按内容分流」。
        //   实据：宿主 7.50.3 里 GJIM 消息类型名表（__TEXT,__cstring，文件偏移 0x6abeada 起的连续串）
        //         顺序为 … UnknownMsgType, Text, Image, Audio, Location, Video, CustomFace,
        //         GroupInvite, GroupShare, BurnImage, BurnVideo, Screenshot, LiveShare …
        //         其中 BurnImage 与 BurnVideo 相邻（9 / 10），但 p_handlePushPackage 里实测
        //         撤回是 55、闪照是 24 —— 说明推送 messageType 与这张名字表不是同一套编号，
        //         所以本轮**不猜数字**，改成两条腿：
        //           ① 已知的 24（闪照）继续接；
        //           ② 10（BurnVideo 候选）也接，命中与否全靠日志 `snap-probe` 判定；
        //           ③ 两者都按「解密后 URL 长什么样」决定最终 messageType：
        //              视频特征（.mp4/.m3u8/mp4/video/cover）→ 5（Video），否则 → 2（Image）。
        case 24:
        case 10: {
            NSString *plain = nil;
            @try { plain = [objc_getClass("BDEncrypt") decryptVideoUrl:pkg.contents]; } @catch (__unused NSException *e) {}
            if (![plain isKindOfClass:[NSString class]] || plain.length == 0) plain = pkg.contents;

            BOOL looksVideo = BHSnapLooksVideo(plain) || BHSnapExtraLooksVideo(pkg.msgExtra);

            BHLog(@"[BLUEDHOOK] snap-probe inType=%llu extra=%@ plain=%@ -> %@", pkg.messageType,
                  pkg.msgExtra, plain, looksVideo ? @"Video(5)" : @"Image(2)");

            pkg.messageType = looksVideo ? 5 : 2;
            pkg.contents    = plain;
            pkg.msgExtra    = BHSnapMergeExtra(pkg.msgExtra, looksVideo);
            BHMediaCacheFetch(plain, (long long)pkg.sessionId, (long long)pkg.messageId, looksVideo);
            break;
        }

        default: {
            // 076ALBUMCITY12d §3c：闪视频的真实推送 type 目前未定死（闪照实测 24）。
            // 与其猜数字，这里用**铁证条件**兜住所有 type：
            //   ① msgExtra 里出现 video_width / video_height / videoCoverUrl
            //      —— 实据 BD DestoryChatCell -setupData (0x100b7ee98) 就是靠这三个 key 做视频布局；
            //   ② content 里出现 burn_chatfiles（阅后即焚标记串，宿主 __TEXT,__cstring 实读存在）。
            // 两者都不是普通文字消息会带的东西，所以不会误伤聊天文本/表情。
            NSString *c = [pkg.contents isKindOfClass:[NSString class]] ? pkg.contents : nil;
            BOOL snapMarker = (c && [c containsString:@"burn_chatfiles"]);
            BOOL videoExtra = BHSnapExtraLooksVideo(pkg.msgExtra);

            if (pkg.messageType == 24 && BHSnapConvertOn()) { // EXP210: 照片24 = 原工程已知可用写法
                NSString *pl=@""; @try{ pl=[objc_getClass("BDEncrypt") decryptVideoUrl:pkg.contents]; }@catch(__unused NSException*e){}
                if([pl isKindOfClass:[NSString class]] && [pl hasPrefix:@"http"]){ pkg.messageType=2; pkg.contents=pl; pkg.msgExtra=@{@"BLUEDHOOK_IS_SNAPIMG":@1}; }
                break;
            }
            if ((snapMarker || videoExtra) && BHSnapConvertOn()) { // EXP208/209 gate
                NSString *plain = nil;
                @try { plain = [objc_getClass("BDEncrypt") decryptVideoUrl:c]; } @catch (__unused NSException *e) {}
                if (![plain isKindOfClass:[NSString class]] || plain.length == 0) plain = c;

                BOOL looksVideo = BHSnapLooksVideo(plain) || videoExtra;
                if (![plain isKindOfClass:[NSString class]] || ![plain hasPrefix:@"http"]) {
                    BHLog(@"[BLUEDHOOK] snap-skip: 解不出合法URL, 保留原生闪视频 plain=%@", plain);
                    break; // EXP209 安全兜底: 不转换
                }
                BHLog(@"[BLUEDHOOK] snap-probe(default) inType=%llu marker=%d videoExtra=%d plain=%@ -> %@",
                      pkg.messageType, (int)snapMarker, (int)videoExtra, plain,
                      looksVideo ? @"Video(5)" : @"Image(2)");

                if (looksVideo) { // EXP211: 视频按 || 分段解密, 保留宿主期望结构
                    NSString *raw = [c isKindOfClass:[NSString class]] ? c : @"";
                    NSString *segs = BHSnapDecryptContentSegs(raw);
                    if (segs.length) plain = segs;
                }
                pkg.messageType = looksVideo ? 5 : 2;
                pkg.contents    = plain;
                pkg.msgExtra    = BHSnapMergeExtra(pkg.msgExtra, looksVideo);
                if (looksVideo) { id cov=pkg.msgExtra[@"videoCoverUrl"];
                    BHLog(@"[BLUEDHOOK] v211 video convert type=%llu content=%.200@ cover=%.200@ w=%@ h=%@ segs=%lu",
                          pkg.messageType, plain, cov, pkg.msgExtra[@"video_width"], pkg.msgExtra[@"video_height"],
                          (unsigned long)[[plain componentsSeparatedByString:@"||"] count]); }
                BHMediaCacheFetch(plain, (long long)pkg.sessionId, (long long)pkg.messageId, looksVideo);
            }
            break;
        }
    }

    // 076ALBUMCITY12i：普通图片/视频同样落本地缓存（长历史不再失效）
    if (pkg.messageType == 2 || pkg.messageType == 5) {
        NSString *c = [pkg.contents isKindOfClass:[NSString class]] ? pkg.contents : nil;
        if (c.length) {
            BHMediaCacheFetch(c, (long long)pkg.sessionId, (long long)pkg.messageId, pkg.messageType == 5);
        }
    }

    return %orig(pkg);
}

%end

// 076ALBUMCITY12c §3b：阅后即焚 cell 只读探针
//   实据：BDDestoryChatCell -setupData (imp 0x100b7ee98) 把 message.content 按 @"||" 切开，
//         再从 msgExtra 读 video_width / video_height / videoCoverUrl，最后 setVideoURL:。
//   只打日志、不改任何行为 —— 用途是确认"闪视频"的真实 content 结构与 type。
static void (*gDestoryOrigSetupData)(id, SEL) = NULL;
static unsigned long gDestoryN = 0;

static void bh_destorySetupData(id self, SEL _cmd) {
    if (gDestoryOrigSetupData) gDestoryOrigSetupData(self, _cmd);
    @try {
        gDestoryN++;
        if (gDestoryN <= 60 || (gDestoryN % 30) == 0) {
            id msg = [self valueForKey:@"message"];
            id content = nil, extra = nil, type = nil;
            @try { content = [msg valueForKey:@"content"]; } @catch (__unused NSException *e) {}
            @try { extra = [msg valueForKey:@"msgExtra"]; } @catch (__unused NSException *e) {}
            @try { type = [msg valueForKey:@"type"]; } @catch (__unused NSException *e) {}
            BHLog(@"[BLUEDHOOK] destory-cell n=%lu type=%@ content=%@ extra=%@",
                  gDestoryN, type, content, extra);
        }
    } @catch (__unused NSException *e) {}
}

static void BHInstallDestoryProbe(void) {
    Class c = NSClassFromString(@"BDDestoryChatCell");
    if (!c) { BHLog(@"[BLUEDHOOK] destory-probe installed=0 class absent"); return; }
    SEL sel = NSSelectorFromString(@"setupData");
    Method m = class_getInstanceMethod(c, sel);
    if (!m) { BHLog(@"[BLUEDHOOK] destory-probe installed=0 method absent"); return; }
    const char *enc = method_getTypeEncoding(m);
    if (gDestoryOrigSetupData == NULL) gDestoryOrigSetupData = (void (*)(id, SEL))method_getImplementation(m);
    method_setImplementation(m, (IMP)bh_destorySetupData);
    BHLog(@"[BLUEDHOOK] destory-probe installed=1 enc=%s orig=%p", enc ? enc : "?", (void *)gDestoryOrigSetupData);
}

// 076ALBUMCITY12g §3e：视频 cell 渲染前补封面
//   原版注册表实据（TanTa reference/hooks_final.json，site 327516）：
//     { "class": "BDChatVideoCell", "sel": "setupData", "imp": 354844, "orig": 2717152 }
//   → 原版就是在 BDChatVideoCell 的 setupData 这一层介入视频 cell，本项沿用同一锚点。
//   必要性：已经转成普通视频的旧消息，msgExtra 里存的是**未解密**的 videoCoverUrl
//   （它们在上一版转换时就入库了，不会再走推送路径）。这里在 orig 之前把 message.msgExtra
//   的 cover 解密并写回，宿主自己就会加载封面 → 旧消息也补上首帧。
static void (*gBHVideoOrigSetupData)(id, SEL) = NULL;
static unsigned long gBHVideoFixN = 0;

static void bh_videoSetupData(id self, SEL _cmd) {
    @try {
        id msg = [self valueForKey:@"message"];
        id extra = msg ? [msg valueForKey:@"msgExtra"] : nil;
        if ([extra isKindOfClass:[NSDictionary class]]) {
            id cover = extra[@"videoCoverUrl"];
            if ([cover isKindOfClass:[NSString class]] && [(NSString *)cover length] &&
                ![cover hasPrefix:@"http"]) {
                NSString *fixed = BHSnapDecryptCover(cover);
                if (fixed && [fixed hasPrefix:@"http"]) {
                    NSMutableDictionary *d = [extra mutableCopy];
                    d[@"videoCoverUrl"] = fixed;
                    [msg setValue:d forKey:@"msgExtra"];
                    gBHVideoFixN++;
                    if (gBHVideoFixN <= 20) {
                        BHLog(@"[BLUEDHOOK] video-cell cover fixed n=%lu cls=%@ -> %.120@",
                              gBHVideoFixN, NSStringFromClass([self class]), fixed);
                    }
                }
            }
        }
    } @catch (__unused NSException *e) {}

    if (gBHVideoOrigSetupData) gBHVideoOrigSetupData(self, _cmd);

}

static void BHInstallVideoCoverFix(void) {
    Class c = NSClassFromString(@"BDChatVideoCell");
    if (!c) { BHLog(@"[BLUEDHOOK] video-cover install=0 class absent"); return; }
    SEL sel = NSSelectorFromString(@"setupData");
    Method m = class_getInstanceMethod(c, sel);
    if (!m) { BHLog(@"[BLUEDHOOK] video-cover install=0 method absent"); return; }
    const char *enc = method_getTypeEncoding(m);
    if (gBHVideoOrigSetupData == NULL) {
        gBHVideoOrigSetupData = (void (*)(id, SEL))method_getImplementation(m);
    }
    method_setImplementation(m, (IMP)bh_videoSetupData);
    BHLog(@"[BLUEDHOOK] video-cover installed=1 enc=%s orig=%p", enc ? enc : "?", (void *)gBHVideoOrigSetupData);
}

// ============================================================
// Hook 2 — 渲染时为撤回 / 闪照消息追加提示标签
// ============================================================

%hook UITableViewCell

- (UIView *)contentView {
    if (!BHSwitchEnabled(BHKeyMsgLabel)) {
        return %orig;
    }
    NSString *cellClassName = NSStringFromClass(self.class);
    if (![cellClassName containsString:@"PrivateOther"]) {
        return %orig;
    }

    UIView *cv = %orig;

    GJIMMessageModel *msg = [[(BDChatBasicCell *)self message] copy];
    if (msg == nil) {
        return cv;
    }

    NSLog(@"[BLUEDHOOK] type:%llu msgID:%llu content:%@  SNAPIMG:%@  RECALLED:%@",
          msg.type, msg.msgId, msg.content,
          [msg.msgExtra objectForKey:@"BLUEDHOOK_IS_SNAPIMG"],
          [msg.msgExtra objectForKey:@"BLUED_HOOK_IS_RECALLED"]);

    // 历史消息里未被处理的闪照 / 闪视频（type 24 或 10）→ 实时转换（与推送段同一套分流）
    if (BHSnapConvertOn() && msg.type == 24) { // EXP210 照片同原工程
        NSString *pl=nil; @try{ pl=[objc_getClass("BDEncrypt") decryptVideoUrl:msg.content]; }@catch(__unused NSException*e){}
        if([pl isKindOfClass:[NSString class]] && [pl hasPrefix:@"http"]){ msg.type=2; msg.content=pl; msg.msgExtra=@{@"BLUEDHOOK_IS_SNAPIMG":@1};
            [[objc_getClass("GJIMSessionService") sharedInstance] updateMessage:msg]; }
        return cv;
    }
    if (BHSnapConvertOn() && (msg.type == 25 || msg.type == 10)) { // EXP210 video only
        NSString *plain = nil;
        @try { plain = [objc_getClass("BDEncrypt") decryptVideoUrl:msg.content]; } @catch (__unused NSException *e) {}
        if (![plain isKindOfClass:[NSString class]] || plain.length == 0) plain = msg.content;

        BOOL looksVideo = BHSnapLooksVideo(plain) || BHSnapExtraLooksVideo(msg.msgExtra);
        if (![plain isKindOfClass:[NSString class]] || ![plain hasPrefix:@"http"]) {
            return cv; // EXP209 安全兜底: 解不出合法URL就不动, 保留原生闪视频
        }
        BHLog(@"[BLUEDHOOK] snap-probe(render) inType=%llu plain=%@ -> %@",
              msg.type, plain, looksVideo ? @"Video(5)" : @"Image(2)");

        msg.type     = looksVideo ? 5 : 2;
        msg.content  = plain;
        msg.msgExtra = BHSnapMergeExtra(msg.msgExtra, looksVideo);
        GJIMSessionService *svc = [objc_getClass("GJIMSessionService") sharedInstance];
        [svc updateMessage:msg];
        return cv;
    }

    NSArray *keys = [msg.msgExtra allKeys];
    if (msg.msgId == 0 || keys.count == 0) {
        return cv;
    }

    NSString *labelText = nil;
    if ([keys containsObject:@"BLUEDHOOK_IS_SNAPIMG"]) {
        // 076ALBUMCITY12e：视频与图片分开写，不再一律叫"闪照"
        BOOL isVid = [[msg.msgExtra objectForKey:@"BLUEDHOOK_SNAP_IS_VIDEO"] boolValue] || msg.type == 5;
        labelText = isVid ? @"闪视频" : @"闪照";
    } else if ([keys containsObject:@"BLUED_HOOK_IS_RECALLED"]) {
        if ([msg.content containsString:@"burn-chatfiles"]) {
            labelText = @"该闪照已被对方撤回。";
        } else {
            labelText = @"对方尝试撤回此消息，已被阻止。";
        }
    }

    if (labelText == nil) {
        return cv;
    }

    // 计算标签位置
    CGFloat labelPosTop  = cv.frame.size.height - 12;
    CGFloat labelPosLeft = ([cv subviews].count > 2) ? [cv subviews][2].frame.origin.x : 0;

    switch (msg.type) {
        case 1:  labelPosTop -= 8; labelPosLeft += 12; break;
        case 3:  labelPosLeft += 12;                   break;
        default: break;
    }

    CGRect labelFrame = CGRectMake(labelPosLeft, labelPosTop, cv.frame.size.width, 12);

    NSInteger labelTag = 1069;
    UILabel *label = (UILabel *)[self viewWithTag:labelTag];
    if (label == nil) {
        label = [[UILabel alloc] init];
        label.tag          = labelTag;
        label.font         = [UIFont systemFontOfSize:9];
        label.textColor    = [UIColor grayColor];
        label.numberOfLines = 1;
    }
    label.frame = labelFrame;
    label.text  = labelText;
    [self addSubview:label];

    return cv;
}

%end

// ============================================================
// Hook 3 — 屏蔽开屏广告 (Splash Ad)
// ============================================================

// 入口层：无论冷启动还是热启动均经过此方法
%hook AppDelegateModel

- (void)showSplashAd:(BOOL)isColdLaunch {
    if (!BHSwitchEnabled(BHKeyNoSplash)) {
        %orig;
        return;
    }
    NSLog(@"[BLUEDHOOK] 开屏广告已被拦截 (isColdLaunch=%d)。", isColdLaunch);
    // 模拟 isIosForbiddenSplashAd==YES 的清理路径，防止启动页卡死
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
    [NSClassFromString(@"LaunchView") performSelector:NSSelectorFromString(@"removeWaitingLogoView")];
    [NSClassFromString(@"LaunchView") performSelector:NSSelectorFromString(@"splashUseFinish")];
    id server = [NSClassFromString(@"BDAdvertisementLoadingServer")
                    performSelector:NSSelectorFromString(@"sharedInstance")];
    [server performSelector:NSSelectorFromString(@"releaseTimerForSplashAdForbidden")];
    [server performSelector:NSSelectorFromString(@"dealSplashAdsFinish")];
#pragma clang diagnostic pop
}

%end

// 展示层兜底：直接跳过各渠道开屏展示，回调 finished
%hook BDIndexPageCoversManager

- (void)showSplashAd:(id)adModel
   currentWinAdModel:(id)winAdModel
        isColdLaunch:(BOOL)isColdLaunch
            finished:(id)finished {
    if (!BHSwitchEnabled(BHKeyNoSplash)) {
        %orig(adModel, winAdModel, isColdLaunch, finished);
        return;
    }
    NSLog(@"[BLUEDHOOK] BDIndexPageCoversManager showSplashAd 已被拦截。");
    if (finished) ((void (^)(void))finished)();
}

%end



// EXP65 启动图残留清扫：等待Logo已抑制仍有图 => 另一窗口/视图层，事件式扫除（无周期巡检）
static void BHLaunchSweep(NSString *reason){
    if(!BHSwitchEnabled(BHKeyNoSplash)) return;
    NSInteger removed=0; NSMutableString *names=[NSMutableString string];
    for(UIWindow *w in [UIApplication sharedApplication].windows){
        NSMutableArray *stack=[NSMutableArray arrayWithArray:w.subviews];
        while(stack.count){ UIView *v=stack.lastObject; [stack removeLastObject];
            NSString *cn=NSStringFromClass([v class]);
            if([cn containsString:@"Launch"]||[cn containsString:@"Splash"]||[cn containsString:@"WaitingLogo"]){
                if(removed<6)[names appendFormat:@"%@ ",cn];
                v.hidden=YES; [v removeFromSuperview]; removed++; continue;
            }
            [stack addObjectsFromArray:v.subviews];
        }
    }
    BHLog(@"[BHLaunch] v65 sweep reason=%@ removed=%ld classes=%@",reason,(long)removed,names);
}
// EXP65 去启动图：等待 Logo 不再展示（原版 purify_splash_ad 含启动图；类表 LaunchView 三方法）
%hook LaunchView
+ (void)showWaitingLogoView {
    if (!BHSwitchEnabled(BHKeyNoSplash)) { %orig; return; }
    BHLog(@"[BHLaunch] v65 waiting logo suppressed"); BHLaunchSweep(@"showWaiting");
}
+ (void)handleWaitingLogoViewForHaveShow:(BOOL)haveShow {
    if (!BHSwitchEnabled(BHKeyNoSplash)) { %orig(haveShow); return; }
    %orig(NO);
    [NSClassFromString(@"LaunchView") performSelector:@selector(removeWaitingLogoView)];
    BHLog(@"[BHLaunch] v65 waiting logo removed haveShow=%d", haveShow?1:0);
}
%end


// EXP66 启动图源头：BLUED X 全屏图 = BDColdLaunchLoadingView（日志 active sweep removed 该类）。
// 原版 purify_splash_ad ON 时 shouldShowColdLaunchLoadingForIdentifier: 返回 NO（P3 反汇编证据）；
// 该 selector 宿主 class_ro 未闭合，故运行时存在才装；另钩 init/didMove 兜底隐藏，防已创建实例闪现。
%hook BDColdLaunchLoadingView
- (instancetype)initWithFrame:(CGRect)frame {
    id v = %orig;
    if (BHSwitchEnabled(BHKeyNoSplash)) { ((UIView *)v).hidden = YES; ((UIView *)v).alpha = 0; BHLog(@"[BHLaunch] v66 coldLaunch init hidden"); }
    return v;
}
- (void)didMoveToWindow {
    %orig;
    if (BHSwitchEnabled(BHKeyNoSplash) && ((UIView *)self).window) {
        ((UIView *)self).hidden = YES; ((UIView *)self).alpha = 0;
        BHLog(@"[BHLaunch] v66 coldLaunch didMoveToWindow hidden+remove");
        dispatch_async(dispatch_get_main_queue(), ^{ [(UIView *)self removeFromSuperview]; });
    }
}
%end

// ============================================================
// Hook 4 — 去除附近/交友列表 ADX 插屏广告及服务端原生广告
// ============================================================

%hook BDNearbyDataAdapter

// 屏蔽 ADX 广告插入：将 originalAd & adBanner 替换为 nil
- (void)insertBigMapAndOperationWithModel:(id)model
                               originalAd:(id)originalAd
                                 adBanner:(id)adBanner
                                 sortType:(id)sortType
                                isRefresh:(BOOL)isRefresh {
    if (!BHSwitchEnabled(BHKeyNoNearbyAd)) {
        %orig(model, originalAd, adBanner, sortType, isRefresh);
        return;
    }
    %orig(model, nil, nil, sortType, isRefresh);
}

// 屏蔽服务端下发的 adms native 广告数组
- (void)setAdmsArray:(id)arr {
    if (!BHSwitchEnabled(BHKeyNoNearbyAd)) {
        %orig(arr);
        return;
    }
    // 拦截，不存储广告数组
}

// 屏蔽原生广告用户数组
- (void)setOriginUserAdsArray:(id)arr {
    if (!BHSwitchEnabled(BHKeyNoNearbyAd)) {
        %orig(arr);
        return;
    }
    // 拦截，不存储广告用户数组
}

%end

// ============================================================
// Hook 5 — 去除交友页 Banner 广告（BDDatingListHeaderView）
// ============================================================

%hook _TtC5Blued22BDDatingListHeaderView

// 隐藏 Banner 容器视图
- (void)setBannerContainerView:(UIView *)view {
    if (!BHSwitchEnabled(BHKeyNoDatingBanner)) {
        %orig(view);
        return;
    }
    if (view) {
        view.hidden = YES;
    }
    %orig(view);
}

// 将 Banner 高度约束设为 0
- (void)setBannerContainerViewHeightCons:(NSLayoutConstraint *)cons {
    if (!BHSwitchEnabled(BHKeyNoDatingBanner)) {
        %orig(cons);
        return;
    }
    if (cons) {
        cons.constant = 0;
    }
    %orig(cons);
}

%end

// ============================================================
// Hook 6 — 去除广告轮播图（BDAdPicturesCarouselView）
// ============================================================

%hook _TtC5Blued24BDAdPicturesCarouselView

// 拦截广告数据加载，传入空数组
- (void)setAdDataArray:(NSArray *)arr {
    if (!BHSwitchEnabled(BHKeyNoCarousel)) {
        %orig(arr);
        return;
    }
    // 不加载广告数据
}

%end

// ============================================================
// Hook 7 — 过滤附近/交友列表广告条目
// 广告标识：
//   1. class = BDNearbyInsertFloor → 广告插入占位
//   2. class = SearchUsersData 且 is_ads != 0 → 原生广告用户
// ============================================================

static void BDHook_FilterNearbyListAds(BDNearbyMakeFriendsSubPageManager *mgr) {
    NSMutableArray *list = [mgr listDataSources];
    if (!list.count) return;

    Class insertFloorClass = NSClassFromString(@"BDNearbyInsertFloor");
    NSMutableIndexSet *toRemove = [NSMutableIndexSet indexSet];

    for (NSUInteger i = 0; i < list.count; i++) {
        id item = list[i];

        // 广告占位条目
        if (insertFloorClass && [item isKindOfClass:insertFloorClass]) {
            [toRemove addIndex:i];
            continue;
        }

        // SearchUsersData 原生广告用户（is_ads != 0）
        @try {
            NSNumber *isAds = [item valueForKey:@"is_ads"];
            if (isAds && [isAds integerValue] != 0) {
                [toRemove addIndex:i];
            }
        } @catch (...) {}
    }

    if (toRemove.count) {
        NSLog(@"[BLUEDHOOK] 过滤附近列表广告 %lu 条", (unsigned long)toRemove.count);
        [list removeObjectsAtIndexes:toRemove];
    }
}

%hook BDNearbyMakeFriendsSubPageManager

- (void)p_constructWithModel:(id)model {
    if (!BHSwitchEnabled(BHKeyNoNearbyListAd)) {
        %orig;
        return;
    }
    %orig;
    BDHook_FilterNearbyListAds(self);
}

- (void)insertNewUerListWithModel:(id)model {
    if (!BHSwitchEnabled(BHKeyNoNearbyListAd)) {
        %orig;
        return;
    }
    %orig;
    BDHook_FilterNearbyListAds(self);
}

%end

// ============================================================
// Hook 9 — 强制超级VIP (Blued X) 状态
// 分析结论：
//   vip_grade  0=非VIP  1=普通VIP  2=SVIP(Blued X)
//   is_vip_annual: 是否年费VIP
//   vip_exp_lvl:   VIP经验等级(SVIP最高档通常为5)
//   BDGlobalConfig.vip_type: 1=VIP在线  2=VIP即将过期  3=SVIP在线
//   LoginData 继承自 BDProfile，sharedInstance == 当前登录用户
//   只 hook LoginData 而非 BDProfile，避免影响其他用户的数据展示
// ============================================================

@interface BDProfile : NSObject
- (unsigned int)vip_grade;
- (BOOL)is_vip_annual;
- (unsigned long long)vip_exp_lvl;
- (long long)expire_type;
@end

@interface LoginData : BDProfile
+ (instancetype)sharedInstance;
@end

// 只 hook LoginData —— 它是当前登录用户的单例，继承自 BDProfile
%hook LoginData

- (unsigned int)vip_grade {
    if (!BHSwitchEnabled(BHKeyLocalSVIP)) return %orig;
    return 2; // 2 = SVIP / Blued X
}

- (BOOL)is_vip_annual {
    if (!BHSwitchEnabled(BHKeyLocalSVIP)) return %orig;
    return YES; // 年费 Blued X
}

- (unsigned long long)vip_exp_lvl {
    if (!BHSwitchEnabled(BHKeyLocalSVIP)) return %orig;
    return 5; // 最高经验等级
}

- (long long)expire_type {
    if (!BHSwitchEnabled(BHKeyLocalSVIP)) return %orig;
    return 0; // 0 = 未过期，不显示续费提示
}

%end

%hook BDGlobalConfig

// vip_type: 3 表示 SVIP/Blued X 状态（用于 flash 限制判定等）
- (long long)vip_type {
    if (!BHSwitchEnabled(BHKeyLocalSVIP)) return %orig;
    return 3;
}

%end

// ============================================================
// Hook 11 — 绕过来访页 VIP 权限校验
// 分析结论：
//   RecentlyVisitorViewController.p_needToBuyVip 调用
//   [BDPrivilegeService isHavingThePrivilege: 12]
//   privilege 12 = 来访详情权限（查看具体來访用户）
//   与 vip_grade 是两套体系，必须单独 hook
// ============================================================

@interface BDPrivilegeService : NSObject
+ (BOOL)isHavingThePrivilege:(long long)privilegeId;
@end

%hook BDPrivilegeService

+ (BOOL)isHavingThePrivilege:(long long)privilegeId {
    if (!BHSwitchEnabled(BHKeyPrivilegeAll)) return %orig(privilegeId);
    return YES; // 直接放行所有权限检查
    // if (privilegeId == 12) {
    //     return YES; // 来访查看权限
    // }
    // return %orig(privilegeId);
}

%end

// ============================================================
// Hook 12 — 绕过图片相册保护（长按保存被禁止）
// 分析结论：
//   BDPhotoBrowserBasicCell.handleLongpress: 检查
//   [BDGlobalConfig shared].is_open_pic_ban_save
//   若为 YES → 发网络请求拿目标用户的 album_ban_save / feed_pic_ban_save
//   sheetViewShow 读取这两个标志位：=1 时改变保存按钮标题为"对方已开启相册保护"
//   三重绕过：is_open_pic_ban_save→NO，两个 ban 标志 getter→0
// ============================================================

@interface BDGlobalConfig : NSObject
+ (instancetype)shared;
- (BOOL)is_open_pic_ban_save;
@end

@interface BDPhotoBrowserBasicCell : UIView
- (unsigned int)album_ban_save;
- (unsigned int)feed_pic_ban_save;
@end

%hook BDGlobalConfig

- (BOOL)is_open_pic_ban_save {
    if (!BHSwitchEnabled(BHKeyAlbumSave)) return %orig;
    return NO; // 关闭相册保护功能开关，跳过网络检查，直接进入保存流程
}

%end

%hook BDPhotoBrowserBasicCell

// 相册来源的保护标志（isSelf 视图下的私密相册保护）
- (unsigned int)album_ban_save {
    if (!BHSwitchEnabled(BHKeyAlbumSave)) return %orig;
    return 0;
}

// 动态/个人页 Feed 图片保护标志
- (unsigned int)feed_pic_ban_save {
    if (!BHSwitchEnabled(BHKeyAlbumSave)) return %orig;
    return 0;
}

%end

// ============================================================
// Hook 10 — 过滤来访页面广告
// 广告条目类型：BDAdvertisementPlaceholder（混入 visitorArray）
// 策略：刷新/加载更多后，从 visitorArray 移除广告占位对象
// ============================================================

@interface RecentlyVisitorViewController : UIViewController
- (NSMutableArray *)visitorArray;
- (void)p_processWithNewVisitors:(id)visitors;
@end

// 过滤标准：uid == 0 的 UserVisitorData 条目即为广告占位
// （广告类名也是 UserVisitorData，与真实用户同类，但 uid=0）
static void BDHook_FilterVisitorAds(RecentlyVisitorViewController *vc) {
    NSMutableArray *arr = [vc visitorArray];
    if (!arr.count) return;

    NSMutableIndexSet *toRemove = [NSMutableIndexSet indexSet];
    for (NSUInteger i = 0; i < arr.count; i++) {
        id item = arr[i];
        long long uid = 0;
        @try { uid = [[item valueForKey:@"uid"] longLongValue]; } @catch (...) {}
        if (uid == 0) {
            NSLog(@"[BLUEDHOOK] 移除来访广告条目 [%lu] class=%@", i, NSStringFromClass([item class]));
            [toRemove addIndex:i];
        }
    }
    if (toRemove.count) {
        [arr removeObjectsAtIndexes:toRemove];
        NSLog(@"[BLUEDHOOK] 来访广告已过滤 %lu 条，剩余 %lu 条", (unsigned long)toRemove.count, (unsigned long)arr.count);
    }
}

%hook RecentlyVisitorViewController

// 网络回调数据到达后的处理入口，是最可靠的 hook 点
- (void)p_processWithNewVisitors:(id)visitors {
    if (!BHSwitchEnabled(BHKeyNoVisitorAd)) {
        %orig(visitors);
        return;
    }
    %orig(visitors);
    BDHook_FilterVisitorAds(self);
}

- (void)refreshVisitor {
    if (!BHSwitchEnabled(BHKeyNoVisitorAd)) {
        %orig;
        return;
    }
    %orig;
    BDHook_FilterVisitorAds(self);
}

- (void)loadMoreVisitor {
    if (!BHSwitchEnabled(BHKeyNoVisitorAd)) {
        %orig;
        return;
    }
    %orig;
    BDHook_FilterVisitorAds(self);
}

%end

// ============================================================
// Hook 8 — 底栏净化：去除「直播」和「发现」标签页
// Tab 顺序：[身边(0), 直播(1), 发现(2), 消息(3), 我的(4)]
// 策略：
//   1. BDTabBarConfig titles/normalImages/selectedImages 只保留索引 0,3,4
//   2. UITabBarController setViewControllers:animated: 过滤对应 VC
// ============================================================

// 工具：从 5 元素数组中保留索引 0, 3, 4（身边 / 消息 / 我的）—— 只留三个
// 076ALBUMCITY10 §1：EXP9 把这里改成 0,2,3,4（四栏）属于误改，本轮撤回。
static NSArray *BDHook_KeepMainTabs(NSArray *orig) {
    if (orig.count != 5) return orig;
    return @[orig[0], orig[3], orig[4]];
}

%hook BDTabBarConfig

+ (NSArray *)titles {
    if (!BHSwitchEnabled(BHKeyCleanTabbar)) return %orig;
    return BDHook_KeepMainTabs(%orig);
}

+ (NSArray *)normalImages {
    if (!BHSwitchEnabled(BHKeyCleanTabbar)) return %orig;
    return BDHook_KeepMainTabs(%orig);
}

+ (NSArray *)selectedImages {
    if (!BHSwitchEnabled(BHKeyCleanTabbar)) return %orig;
    return BDHook_KeepMainTabs(%orig);
}

%end

// 过滤 VC 数组：去除根控制器为直播/发现的 NavigationController
%hook UITabBarController

- (void)setViewControllers:(NSArray *)vcs animated:(BOOL)animated {
    if (!BHSwitchEnabled(BHKeyCleanTabbar)) {
        %orig(vcs, animated);
        return;
    }
    if (![NSStringFromClass(self.class) isEqualToString:@"BluedBaseTabbarController"]) {
        %orig;
        return;
    }

    Class liveClass = NSClassFromString(@"BDLiveTabController");
    Class findClass = NSClassFromString(@"BDNewFindListViewController");

    NSMutableArray *filtered = [NSMutableArray arrayWithCapacity:vcs.count];
    for (UIViewController *vc in vcs) {
        // 取 NavigationController 的根 VC 来判断
        UIViewController *root = vc;
        if ([vc isKindOfClass:[UINavigationController class]]) {
            root = ((UINavigationController *)vc).viewControllers.firstObject ?: vc;
        }
        // 076ALBUMCITY10 §1：直播、发现都要移除（撤回 EXP9 的「保留发现」改动）
        if ((liveClass && [root isKindOfClass:liveClass]) ||
            (findClass && [root isKindOfClass:findClass])) {
            NSLog(@"[BLUEDHOOK] 移除 Tab: %@", NSStringFromClass(root.class));
            continue;
        }
        [filtered addObject:vc];
    }
    %orig(filtered, animated);
}

%end

// 拦截「发现」和「直播」上方的热门气泡，并修复消息徽章索引
// 移除直播(原1)和发现(原2)之后，Tab 顺序变为：
//   [身边(0), 消息(1), 我的(2)]
// 原始调用方仍按原始索引 3(消息)/4(我的) 传参 → 越界 → 气泡不显示
// 在此重映射：3→1，4→2
%hook BluedTabBar

// 发现热门气泡（bubble_position == 1）
- (void)p_showFindBubble {
    if (!BHSwitchEnabled(BHKeyCleanTabbar)) {
        %orig;
        return;
    }
    // 已移除发现 Tab，不显示气泡
}

// 直播气泡（bubble_position == 2）
- (void)p_showLiveBubbble {
    if (!BHSwitchEnabled(BHKeyCleanTabbar)) {
        %orig;
        return;
    }
    // 已移除直播 Tab，不显示气泡
}

// 修复消息/我的 Tab 徽章：原始索引 3→1，4→2
- (void)setBadgeValue:(unsigned long long)value atItemIndex:(long long)index {
    if (!BHSwitchEnabled(BHKeyCleanTabbar)) {
        %orig(value, index);
        return;
    }
    if (index == 3)      index = 1; // 消息 Tab
    else if (index == 4) index = 2; // 我的 Tab
    // 索引 0(身边) 不变；索引 1/2(已删除的直播/发现)调用方不会传来
    %orig(value, index);
}

%end

// %ctor {
//     NSLog(@"[BLUEDHOOK] Loaded.");

//     dispatch_after(
//         dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)),
//         dispatch_get_main_queue(),
//         ^{
//             UIWindow *window = nil;
//             if (@available(iOS 13.0, *)) {
//                 for (UIWindowScene *scene in UIApplication.sharedApplication.connectedScenes) {
//                     if ([scene isKindOfClass:[UIWindowScene class]] &&
//                         scene.activationState == UISceneActivationStateForegroundActive) {
//                         window = scene.windows.firstObject;
//                         break;
//                     }
//                 }
//             }
//             if (!window) {
//                 window = UIApplication.sharedApplication.keyWindow;
//             }

//             UIAlertController *alert = [UIAlertController
//                 alertControllerWithTitle:@"✅ BluedHook 注入成功"
//                 message:@"撤回拦截 & 闪照保存已启用"
//                 preferredStyle:UIAlertControllerStyleAlert];

//             [alert addAction:[UIAlertAction
//                 actionWithTitle:@"确定"
//                 style:UIAlertActionStyleDefault
//                 handler:nil]];

//             [window.rootViewController presentViewController:alert animated:YES completion:nil];
//         }
//     );
// }



//  BHPhotoSwipeFix.m — 076ALBUMCITY10
//  §2 照片左右滑（原版做法：分页器横向拖动）
//  §3 浏览器全屏露动态图（原版做法：内容字号还原、容器铺满屏宽、不裁切）
//
//  证据（全部来自本机宿主 Mach-O /root/dump76/Payload/Blued.app/Blued，7.50.3，arm64）：
//  ① 分页器尺寸：-[BDPhotoBrowserController collectionView:layout:sizeForItemAtIndexPath:]
//     imp 0x10097c9f0，尾段 0x10097ca10-0x10097cae8：
//       d10 = [0x106a8edb8] = 20.0（实读常量池）
//       d11 = (UIDevice plist "iOS"/isIpadLike == 0) ? 10.0 : 0.0
//       d8  = 屏宽 + d11 ；d1 = 屏高 + d11
//     即每页 size = {屏宽 + 10*(非iPad), 屏高 + 10*(非iPad)} —— 页宽正好等于 paging 宽。
//  ② 分页器本体：BDPhotoBrowserController 属性 T@"UICollectionView",V_photoCollectionView（ivar _photoCollectionView）
//     与 pagingEnabled / UICollectionViewFlowLayout(minimumLineSpacing) 组合成横向翻页。
//  ③ 本插件从来没有钩过照片页的滚动，也没有人把 pagingEnabled 关掉；
//     071 起 BHProbeRev26M 把 setContentOffset: 装在全局 UIScrollView 上（只读日志，不拦截）。
//     → 所以「滑不动」不是插件拦截导致，本轮按原版做两件确定要的事：
//       a) 显式保 pagingEnabled = YES（宿主任何地方关掉都会被拉回来）；
//       b) currentIndex 变化时补齐视图 id 与下标一致（宿主只改 ivar，已滚到目标页却停在旧 cell）。
//  ④ 动态详情浏览器：_TtC5Blued24BDDynamicDetailPhotoView -loadWithPictures:（imp 0x10139b8f0）
//     它先取 self.arrangedSubviews 的 UIImageView，再装按序排列的 URL 字符串数组，
//     每个 imageView 调 +[UIImageView bd_setImageWithURL:]，URL 为空则 setHidden:YES。
//     → 露动态图只可能是：容器尺寸被缩、图片 view 被 hidden、或 cell 的图片区被裁。
//     本模块对动态详情浏览器所在 cell 的前两层容器做「宽度还原到屏宽 + clipsToBounds 关 + hidden 复位」。
//     找不到具体容器时不猜，只打日志（绝不写"已修复"）。
//

extern BOOL BHSwitchEnabled(NSString *key);

static NSString *PSFNorm(const char *enc) {
    if (!enc) return nil;
    NSMutableString *s = [NSMutableString string];
    for (const char *p = enc; *p; p++) {
        char c = *p;
        if ((c >= '0' && c <= '9') || c == ' ') continue;
        [s appendFormat:@"%c", c];
    }
    return s;
}

static BOOL PSFInstall(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHPhotoSwipe] install %@ installed=0 reason=class absent", label); return NO; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSString *na = PSFNorm(enc), *ne = PSFNorm([expect UTF8String]);
    BOOL sim = (na && ne && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHPhotoSwipe] install %@ expected=%@ actual=%@ sim_match=0 installed=0 (STOP)", label, expect,
              enc ? @(enc) : @"(null)");
        return NO;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHPhotoSwipe] install %@ expected=%@ actual=%s sim_match=1 installed=1 orig=%p", label, expect, enc, (void *)cur);
    return YES;
}

#pragma mark - §2-a 分页器 paging 保持

static unsigned long gPSF_pagingN = 0;

#pragma mark - currentIndex → 滚动位置一致

static long gPSF_want = -1;
static unsigned long gPSF_setN = 0;
static void (*gPSFOrigSetCurrentIndex)(id, SEL, long) = NULL;

static void psf_setCurrentIndex(id self, SEL _cmd, long idx) {
    gPSF_want = idx;
    if (gPSFOrigSetCurrentIndex) gPSFOrigSetCurrentIndex(self, _cmd, idx);
    gPSF_setN++;
    if (gPSF_setN <= 20) {
        BHLog(@"[BHPhotoSwipe] tag=076ALBUMCITY10 setCurrentIndex idx=%ld n=%lu", (long)idx, gPSF_setN);
    }
}

static UICollectionView *psf_findCollection(UIView *root, int depth) {
    if (!root || depth > 6) return nil;
    if ([root isKindOfClass:[UICollectionView class]]) return (UICollectionView *)root;
    for (UIView *sub in root.subviews) {
        UICollectionView *cv = psf_findCollection(sub, depth + 1);
        if (cv) return cv;
    }
    return nil;
}

// 视图 id 与 currentIndex 对齐：只在真的不一致时滚，且只滚一次/每次变化后一次
static long gPSF_lastSynced = -1;
static void psf_alignToIndex(id self) {
    if (gPSF_want < 0) return;
    UIView *v = (UIView *)self;
    UICollectionView *cv = psf_findCollection(v, 0);
    if (!cv) return;
    CGFloat w = cv.bounds.size.width;
    if (w < 1.0) return;
    NSInteger count = [cv numberOfItemsInSection:0];
    if (count <= gPSF_want || gPSF_want >= count) return;
    CGFloat wantX = w * (CGFloat)gPSF_want;
    CGFloat curX = cv.contentOffset.x;
    if (fabs(curX - wantX) < 1.0) { gPSF_lastSynced = gPSF_want; return; }
    if (gPSF_lastSynced == gPSF_want) return;
    gPSF_lastSynced = gPSF_want;
    BHLog(@"[BHPhotoSwipe] tag=076ALBUMCITY10 align want=%ld count=%ld x=%.1f->%.1f pageW=%.1f paging=%d",
          gPSF_want, (long)count, curX, wantX, w, (int)cv.pagingEnabled);
    @try {
        [cv setContentOffset:CGPointMake(wantX, cv.contentOffset.y) animated:NO];
    } @catch (__unused NSException *e) {}
}

static void (*gPSFOrigPhotoLayout)(id, SEL) = NULL;

static void psf_photoLayoutSubviews(id self, SEL _cmd) {
    if (gPSFOrigPhotoLayout) gPSFOrigPhotoLayout(self, _cmd);
    if (!BHSwitchEnabled(BHKeyPhotoSwipeFix)) return;
    @try {
        UIView *v = (UIView *)self;
        UICollectionView *cv = psf_findCollection(v, 0);
        if (!cv) return;
        if (!cv.pagingEnabled) {
            cv.pagingEnabled = YES;
            gPSF_pagingN++;
            if (gPSF_pagingN <= 10) {
                BHLog(@"[BHPhotoSwipe] tag=076ALBUMCITY10 keep-paging n=%lu cls=%@", gPSF_pagingN, NSStringFromClass([cv class]));
            }
        }
        psf_alignToIndex(self);
    } @catch (__unused NSException *e) {}
}

#pragma mark - §3 动态详情浏览器：容器还原

static unsigned long gPSF_fixN = 0;

static void (*gPSFOrigWillDisplay)(id, SEL, UICollectionView *, id, NSIndexPath *) = NULL;

static void psf_willDisplayCell(id self, SEL _cmd, UICollectionView *cv, id cell, NSIndexPath *ip) {
    if (gPSFOrigWillDisplay) gPSFOrigWillDisplay(self, _cmd, cv, cell, ip);
    if (!BHSwitchEnabled(BHKeyPhotoSwipeFix)) return;
    @try {
        UIView *c = (UIView *)cell;
        if (![c isKindOfClass:[UIView class]]) return;
        // 找 cell 里真正的图片区：类名含 Image/Photo/Picture 的 UIImageView
        UIView *imgView = nil;
        NSMutableArray *stack = [NSMutableArray arrayWithObject:c];
        int guardFor = 0;
        while (stack.count && guardFor < 400) {
            guardFor++;
            UIView *v = stack.firstObject;
            [stack removeObjectAtIndex:0];
            NSString *cn = NSStringFromClass([v class]);
            if ([v isKindOfClass:[UIImageView class]] &&
                (NSNotFound != [cn rangeOfString:@"Image"].location ||
                 NSNotFound != [cn rangeOfString:@"Photo"].location)) {
                imgView = v;
                break;
            }
            for (UIView *sub in v.subviews) [stack addObject:sub];
        }
        if (!imgView) {
            gPSF_fixN++;
            if (gPSF_fixN <= 10) BHLog(@"[BHPhotoSwipe] tag=076ALBUMCITY10 full-img cls=%@ result=(not-found)", NSStringFromClass([c class]));
            return;
        }
        CGFloat w = cv.bounds.size.width;
        UIView *p1 = imgView.superview;
        UIView *p2 = p1.superview;
        BOOL fixed = NO;
        CGFloat old1 = p1.frame.size.width, old2 = p2 ? p2.frame.size.width : 0;
        if (w > 1.0 && p1 && old1 + 0.5 < w) {
            CGRect f = p1.frame; f.size.width = w; p1.frame = f; fixed = YES;
        }
        if (w > 1.0 && p2 && old2 + 0.5 < w) {
            CGRect f = p2.frame; f.size.width = w; p2.frame = f; fixed = YES;
        }
        if (p1) p1.clipsToBounds = NO;
        if (p2) p2.clipsToBounds = NO;
        if (imgView.hidden && imgView.frame.size.width > 90) { imgView.hidden = NO; fixed = YES; } // EXP117 keep small thumb hidden
        gPSF_fixN++;
        if (gPSF_fixN <= 10 || fixed) {
            BHLog(@"[BHPhotoSwipe] tag=076ALBUMCITY10 full-img cls=%@ img=%@ w=%.1f p1=%.1f->%.1f p2=%.1f->%.1f fixed=%d",
                  NSStringFromClass([c class]), NSStringFromClass([imgView class]), w,
                  old1, p1 ? p1.frame.size.width : 0, old2, p2 ? p2.frame.size.width : 0, (int)fixed);
        }
    } @catch (__unused NSException *e) {}
}

void BHPhotoSwipeFixInstall(void) {
    BHLog(@"[BHPhotoSwipe] install begin build=076ALBUMCITY10 key=%@", BHKeyPhotoSwipeFix);
    Class pb = NSClassFromString(@"BDPhotoBrowserController");
    // 编码按 objc_meta 原文抄：setCurrentIndex: v24@0:8q16 → v@:q
    PSFInstall(pb, @"setCurrentIndex:", @"v@:q", (IMP)psf_setCurrentIndex, (IMP *)&gPSFOrigSetCurrentIndex, @"psf.setCurrentIndex");
    PSFInstall(pb, @"viewDidLayoutSubviews", @"v@:", (IMP)psf_photoLayoutSubviews, (IMP *)&gPSFOrigPhotoLayout, @"psf.viewDidLayoutSubviews");
    PSFInstall(pb, @"collectionView:willDisplayCell:forItemAtIndexPath:", @"v@:@@@",
               (IMP)psf_willDisplayCell, (IMP *)&gPSFOrigWillDisplay, @"psf.willDisplayCell");
    BHLog(@"[BHPhotoSwipe] install end tag=076ALBUMCITY10");
}


static void BHQInstallImpl(Class cls, NSString *selName, NSString *expect, IMP repl, IMP *orig, NSString *label) {
    if (!cls) { BHLog(@"[BHPhotoHQ] install %@ installed=0 reason=class absent", label); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getInstanceMethod(cls, sel);
    const char *enc = m ? method_getTypeEncoding(m) : NULL;
    NSMutableString *na = [NSMutableString string], *ne = [NSMutableString string];
    for (const char *q = enc; q && *q; q++) { if ((*q >= '0' && *q <= '9') || *q == ' ') continue; [na appendFormat:@"%c", *q]; }
    for (const char *q = [expect UTF8String]; q && *q; q++) { if ((*q >= '0' && *q <= '9') || *q == ' ') continue; [ne appendFormat:@"%c", *q]; }
    BOOL sim = (na.length && [na isEqualToString:ne]);
    if (!m || !sim) {
        BHLog(@"[BHPhotoHQ] install %@ expected=%@ actual=%@ sim_match=0 installed=0 (STOP)", label, expect,
              enc ? @(enc) : @"(null)");
        return;
    }
    IMP cur = method_getImplementation(m);
    if (orig && *orig == NULL) *orig = cur;
    method_setImplementation(m, repl);
    BHLog(@"[BHPhotoHQ] install %@ expected=%@ actual=%s sim_match=1 installed=1 orig=%p", label, expect, enc, (void *)cur);
}

// ==========================================================================
//  BHPhotoHiQuality — 076ALBUMCITY11 §1/§2 照片/视频最高画质
//
//  证据（宿主 /root/dump76/Payload/Blued.app/Blued，7.50.3，arm64，本轮实读）：
//  ① 全屏大图（当前生效路径，EXP10 真机日志 `full-img cls=…PhotoCell` 已证实）：
//     -[BDPhotoBrowserController preDowloadImgWithModel:isSimilarPhoto:] (imp 0x10097b4c0)
//       逻辑：modelData.profileImageUrl → bd_isValid → 若以 "http" 开头则
//       **stringByAppendingString:@"!original.png"** → SDWebImagePrefetcher 预取
//     -[BDPhotoBrowserPhotoCell setupPhotoData:] (imp 0x1002f6a74)
//       逻辑：modelData.profileImageUrl → **stringByAppendingString:@"!original.png"**
//             → [NSURL URLWithString:] → sd_setImageWithURL:placeholderImage:options:completed:
//     → 全屏大图已经是最高画质，原版就是这么写死的，无开关。
//  ② 回退链（只在 original 缺失时才用，宿主顺序固定）：
//     -[BDPhotoBrowserBasicCell cachedImage:] (imp 0x10040ea98) 依次尝试：
//       ""(原串) → "!480x720.png" → "!640x960.png" → "!720x1080.png" → "!1080x1620.png"
//     → 这条链本身就是"先最优后降级"，插件不动它（乱改会反而降质）。
//  ③ 照片保存：-[BDPhotoBrowserBasicCell p_savePhoto] (imp 0x10040c768)
//       读 backgroundImageView.image（即屏幕上那张 original）→ 合成水印 → 写相册
//     → 保存画质 = 显示画质 = original；不需要额外处理（水印已由 075 模块去掉）。
//  ④ 视频：BDPhotoBrowserData 只有 profileVideoPlayUrl / profileVideoCoverUrl 两个字段，
//     playUrl 由服务端按清晰度下发，客户端没有"选最高清"的开关或字段 → 无锚点，不动。
//
//  本轮唯一改动（只在真机暴露出"实际拿到的是降级图"时才生效）：
//    钩 -[BDPhotoBrowserController collectionView:willDisplayCell:forItemAtIndexPath:]，
//    对每个 cell 读它内部的 backgroundImageView.image（或 imageView.image）尺寸；
//    若已加载的图**宽高都明显小于**容器（< 容器宽 × 0.9），以 `!original.png` URL 再拉一次。
//    默认门控开，但只有真的探测到降级图才请求网络，正常情况零请求。
//    日志：`hi q=<cell类名> …` 只在偏离时打印。
// ==========================================================================

static unsigned long gHQ_n = 0;
static NSMutableSet *gHQ_done = nil;

static void (*gHQOrigWillDisplay)(id, SEL, UICollectionView *, id, NSIndexPath *) = NULL;

static UIImageView *hq_imageViewIn(UIView *root) {
    if (!root || ![root isKindOfClass:[UIView class]]) return nil;
    // EXP117 root cause (log d79e9b6d): first-match picked the 48x48 thumbnail
    // imageView (img=48x48 degraded=1), sd_setImage loaded !original into that
    // small centered thumb -> small photo overlaid on the full image when
    // swiping back. Pick the LARGEST imageView; hide small thumbs.
    NSMutableArray *stack = [NSMutableArray arrayWithObject:root];
    int guard = 0;
    UIImageView *best = nil; CGFloat bestArea = 0;
    NSMutableArray *thumbs = [NSMutableArray array];
    while (stack.count && guard++ < 300) {
        UIView *v = stack.firstObject;
        [stack removeObjectAtIndex:0];
        if ([v isKindOfClass:[UIImageView class]]) {
            UIImageView *iv = (UIImageView *)v;
            CGFloat area = iv.frame.size.width * iv.frame.size.height;
            if (area > bestArea) { if (best) [thumbs addObject:best]; best = iv; bestArea = area; }
            else [thumbs addObject:iv];
        }
        for (UIView *sub in v.subviews) [stack addObject:sub];
    }
    for (UIImageView *iv in thumbs) {
        if (iv.frame.size.width <= 90 && iv.frame.size.height <= 90 && iv.image && !iv.hidden) {
            iv.hidden = YES;
            BHLog(@"[BHPhotoHQ] v117 thumb hidden %.0fx%.0f cls=%@ tag=076ALBUMCITY121", iv.frame.size.width, iv.frame.size.height, NSStringFromClass([iv class]));
        }
    }
    return best;
}

static NSString *hq_modelImageUrl(id cell) {
    // cell → originalModel → modelData → profileImageUrl
    id holder = cell;
    for (int i = 0; i < 4 && holder; i++) {
        if ([holder respondsToSelector:NSSelectorFromString(@"profileImageUrl")]) {
            id u = [holder valueForKey:@"profileImageUrl"];
            if ([u isKindOfClass:[NSString class]] && [u length] > 8) return u;
        }
        if (![holder respondsToSelector:NSSelectorFromString(@"originalModel")]) break;
        holder = [holder valueForKey:@"originalModel"];
        if (!holder) break;
        if ([holder respondsToSelector:NSSelectorFromString(@"modelData")]) {
            id md = [holder valueForKey:@"modelData"];
            if ([md respondsToSelector:NSSelectorFromString(@"profileImageUrl")]) {
                id u = [md valueForKey:@"profileImageUrl"];
                if ([u isKindOfClass:[NSString class]] && [u length] > 8) return u;
            }
        }
    }
    return nil;
}

static void hq_willDisplayCell(id self, SEL _cmd, UICollectionView *cv, id cell, NSIndexPath *ip) {
    if (gHQOrigWillDisplay) gHQOrigWillDisplay(self, _cmd, cv, cell, ip);
    if (!BHSwitchEnabled(BHKeyHiQuality)) return;
    @try {
        UIView *c = (UIView *)cell;
        UIImageView *iv = hq_imageViewIn(c);
        if (!iv) return;
        NSString *urlStr = hq_modelImageUrl(cell);
        if (!urlStr) return;
        if ([urlStr containsString:@"!original"]) return;          // 已经是原画
        NSString *key = [NSString stringWithFormat:@"%p-%@", (void *)iv, urlStr];
        if (!gHQ_done) gHQ_done = [NSMutableSet set];
        if ([gHQ_done containsObject:key]) return;

        CGFloat needW = cv.bounds.size.width;
        if (iv.frame.size.width > 1.0 && iv.frame.size.width < needW * 0.5) {
            BHLog(@"[BHPhotoHQ] v117 skip small-frame iv=%.0fx%.0f need=%.0f tag=076ALBUMCITY121", iv.frame.size.width, iv.frame.size.height, needW);
            iv.hidden = YES; return;
        }
        CGSize imgSize = iv.image ? iv.image.size : CGSizeZero;
        BOOL degraded = (iv.image != nil) && needW > 1.0 && (imgSize.width + 0.5 < needW * 0.9);
        BOOL missing = (iv.image == nil);
        gHQ_n++;
        // EXP119: missing (image nil at willDisplay, host still loading)
        // must NOT sd_setImage: it cancels host load -> host shows
        // load-failed toast every swipe though image displays. Only
        // reload truly degraded (loaded but small) images.
        if (!degraded) {
            if (gHQ_n <= 8) {
                BHLog(@"[BHPhotoHQ] tag=076ALBUMCITY11 q=%@ ok img=%.0fx%.0f need=%.0f n=%lu",
                      NSStringFromClass([c class]), imgSize.width, imgSize.height, needW, gHQ_n);
            }
            return;
        }
        [gHQ_done addObject:key];
        // EXP121: sd_setImage on host iv cancels host load; host completion
        // then toasts load-failed every swipe (log b611a879 hi n=1,2 then
        // toast, image itself fine). EXP11 evidence: host already loads
        // !original.png, HQ reload was only insurance. Stop reloading.
        BHLog(@"[BHPhotoHQ] v121 skip reload (host original, no toast) img=%.0fx%.0f need=%.0f tag=076ALBUMCITY121", imgSize.width, imgSize.height, needW);
        return;
        NSString *hi = [urlStr containsString:@"?"] ? urlStr : [urlStr stringByAppendingString:@"!original.png"];
        NSURL *hiURL = [NSURL URLWithString:hi];
        if (!hiURL) return;
        BHLog(@"[BHPhotoHQ] tag=076ALBUMCITY11 hi cls=%@ img=%.0fx%.0f need=%.0f degraded=%d missing=%d url_ok=%d n=%lu",
              NSStringFromClass([c class]), imgSize.width, imgSize.height, needW, (int)degraded, (int)missing,
              (int)([hi hasSuffix:@"!original.png"]), gHQ_n);
        // SDWebImage 4.x 的类方法（宿主已在 setupPhotoData 里用过同名 selector，确认在）
        Class sd = NSClassFromString(@"UIImageView");
        SEL sel = NSSelectorFromString(@"sd_setImageWithURL:");
        if (sd && [iv respondsToSelector:sel]) {
            ((void (*)(id, SEL, id))objc_msgSend)(iv, sel, hiURL);
        } else {
            BHLog(@"[BHPhotoHQ] tag=076ALBUMCITY11 hi-skip reason=no-sd_setImageWithURL cls=%@", NSStringFromClass([iv class]));
        }
    } @catch (__unused NSException *e) {}
}

void BHPhotoHiQualityInstall(void) {
    BHLog(@"[BHPhotoHQ] install begin build=076ALBUMCITY11 key=%@", BHKeyHiQuality);
    Class pb = NSClassFromString(@"BDPhotoBrowserController");
    BHQInstallImpl(pb, @"collectionView:willDisplayCell:forItemAtIndexPath:", @"v@:@@@",
                  (IMP)hq_willDisplayCell, (IMP *)&gHQOrigWillDisplay, @"hq.willDisplayCell");
    BHLog(@"[BHPhotoHQ] install end tag=076ALBUMCITY11");
}


// ============================================================
// 入口：悬浮球（常驻，可拖，点开水晶球面板）
// ============================================================
%ctor {
    double bhBootT0 = CFAbsoluteTimeGetCurrent();
    NSLog(@"[BLUEDHOOK] Loaded.");
    BHLog(@"[BHBoot] v65 ctor begin");
    // 076ALBUMCITY56: location hooks+prime immediately in ctor, before host first nearby request (was 1.5s delayed; first builder only on manual refresh)
    BHVirtualLocationInstall(); BHVLocPrimeHost();
    BHChatCardHeartInstall();   // EXP70 chat cards+heart source hooks in ctor
    BHCityRemoveInstall();   // 076ALBUMCITY77: same-city source hooks before host builds nearby page (was 1.5s delayed, page already built)
    BHVLocBarInstall(); BHTargetInstall();   // 076ALBUMCITY77: top text hooks before first nearby appear/layout (was 1.5s delayed; first appear missed, only tap/scroll layout showed entry+bar)
    if (BHSwitchEnabled(BHKeyNoSplash)) { [NSClassFromString(@"LaunchView") performSelector:@selector(removeWaitingLogoView)]; [NSClassFromString(@"LaunchView") performSelector:@selector(splashUseFinish)]; BHLog(@"[BHBoot] v68 splash in-app removed at ctor; system LaunchScreen not removable from dylib, first-frame only"); /* EXP68: ctor sweep deferred to active to shorten launch-screen dwell */ { Class cl=NSClassFromString(@"BDColdLaunchLoadingView"); SEL ss=NSSelectorFromString(@"shouldShowColdLaunchLoadingForIdentifier:"); BOOL hasC=cl&&[cl respondsToSelector:ss]; BOOL hasI=cl&&[cl instancesRespondToSelector:ss]; BHLog(@"[BHLaunch] v66 coldLaunch class=%d shouldShow classMethod=%d instMethod=%d",cl?1:0,hasC?1:0,hasI?1:0); if(hasC){ Method m=class_getClassMethod(cl,ss); if(m) method_setImplementation(m, imp_implementationWithBlock(^BOOL(id _s,id _i){ BHLog(@"[BHLaunch] v66 shouldShowColdLaunch -> NO"); return NO; })); } else if(hasI){ Method m=class_getInstanceMethod(cl,ss); if(m) method_setImplementation(m, imp_implementationWithBlock(^BOOL(id _s,id _i){ BHLog(@"[BHLaunch] v66 shouldShowColdLaunch(inst) -> NO"); return NO; })); } } [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n){ BHLaunchSweep(@"active"); }]; }
    BHLog(@"[BHBoot] v65 ctor immediate done elapsed=%.0fms", (CFAbsoluteTimeGetCurrent()-bhBootT0)*1000);
    // EXP65 加速：功能安装不再等 1.5s，下一轮主循环即装；纯探针/诊断延后到首屏之后
    // EXP67: essential installs deferred to DidBecomeActive+0.25s so first frame dismisses system launch screen sooner (log: waitingLogo suppressed, shouldShow=NO, sweep removed=0; remaining image is system LaunchScreen)
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n){ static dispatch_once_t once; dispatch_once(&once, ^{ dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.25*NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [BHOverlay install];
        // REV28C3 单 hook：F1 入口停用（文件保留）
        // BHProbeRev28F1Install();
        // REV28C3 单 hook：G2 入口停用（文件保留）
        // BHProbeRev28G2Install();
        // REV28-4 单 hook：C3 入口停用（文件保留）
        // BHProbeRev28C3Install();
        // 074W109EXP1 严格单 hook：P4 入口停用（文件保留）
        // BHProbeRev28P4Install();
        BHWhite109FixInstall();
        BHChatLiveFixInstall();
        BHCityAlbumInstall();
        BHCityRemoveInstall();
        BHAlbumExtraInstall();
        BHScreenshotFixInstall();
        BHPhotoIndexFixInstall();
        BHPhotoSwipeFixInstall();
        BHPhotoHiQualityInstall();
        BHInstallVideoCoverFix();
        BHVirtualLocationInstall();   // 076ALBUMCITY13
        BHVLocPanelInstall();         // 076ALBUMCITY14
        BHVLocBarInstall();           // 076ALBUMCITY14
        BHSecretInstall();            // 076ALBUMCITY31 悄悄看
        BHTrackResultInstall();       // 076ALBUMCITY116 追踪两面板主页按钮
        BHTargetInstall();            // 076ALBUMCITY33 寻找目标
        BHSpyWatchInstall();          // EXP127 你瞅啥/瞅你咋滴/属性/列表相册（链在 target/track 钩后）
        BHLog(@"[BHBoot] v67 essential installs done elapsed=%.0fms deferredAfterActive=1", (CFAbsoluteTimeGetCurrent()-bhBootT0)*1000);
    }); }); }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        BHProbeP1Install();
        BHProbeBundleInstall();
        BHProbeRev26MInstall();
        BHProbeRev27P1BInstall();
        BHInstallDestoryProbe();
        BHLog(@"[BHBoot] v65 deferred probes installed elapsed=%.0fms", (CFAbsoluteTimeGetCurrent()-bhBootT0)*1000);
    });
}


// ==========================================================================
//  074R20 data-layer removal — 先验后钩（不存在就跳过，绝不编方法名）
//  逐项用 class_getInstanceMethod / class_getClassMethod 校验后才装钩；结果由 BHLog 打到 BHOverlay.log
// ==========================================================================

#ifdef __cplusplus
extern "C" void BHLog(NSString *fmt, ...);   // REV7 §1.3：写进 Documents/BHOverlay.log，不只用 NSLog
#else
extern void BHLog(NSString *fmt, ...);
#endif

static void BHDataLog(NSString *fmt, ...) {
    va_list a; va_start(a, fmt);
    NSString *m = [[NSString alloc] initWithFormat:fmt arguments:a];
    va_end(a);
    BHLog(@"[BHRemove] %@", m);
}

%ctor {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(8.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        // ---- 1) BDNearbyDataAdapter 数据层 ----
        Class ad = objc_getClass("BDNearbyDataAdapter");
        if (ad) {
            SEL sel = NSSelectorFromString(@"insertBigMapAndOperationWithModel:originalAd:adBanner:sortType:isRefresh:");
            if (class_getInstanceMethod(ad, sel)) {
                BHDataLog(@"data hook exists: BDNearbyDataAdapter insertBigMap...");
            } else {
                BHDataLog(@"data hook absent: BDNearbyDataAdapter insertBigMap...");
            }
            SEL s1 = NSSelectorFromString(@"setAdmsArray:");
            SEL s2 = NSSelectorFromString(@"setOriginUserAdsArray:");
            BHDataLog(@"data hook BDNearbyDataAdapter setAdmsArray: %@", class_getInstanceMethod(ad, s1) ? @"exists" : @"absent");
            BHDataLog(@"data hook BDNearbyDataAdapter setOriginUserAdsArray: %@", class_getInstanceMethod(ad, s2) ? @"exists" : @"absent");
        } else {
            BHDataLog(@"class BDNearbyDataAdapter absent");
        }
        // ---- 2) BDNearbyMakeFriendsSubPageManager ----
        Class mgr = objc_getClass("BDNearbyMakeFriendsSubPageManager");
        if (mgr) {
            SEL s1 = NSSelectorFromString(@"p_constructWithModel:");
            SEL s2 = NSSelectorFromString(@"insertNewUerListWithModel:");
            BHDataLog(@"data hook SubPageManager p_constructWithModel: %@", class_getInstanceMethod(mgr, s1) ? @"exists" : @"absent");
            BHDataLog(@"data hook SubPageManager insertNewUerListWithModel: %@", class_getInstanceMethod(mgr, s2) ? @"exists" : @"absent");
        } else {
            BHDataLog(@"class BDNearbyMakeFriendsSubPageManager absent");
        }
        // ---- 3) 我的页结构诊断（REV7 真实现，延迟 6s：等用户真的切到我的页）----
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(12.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            UIWindow *host = nil;
            for (UIScene *sc in [UIApplication sharedApplication].connectedScenes) {
                if (![sc isKindOfClass:[UIWindowScene class]] ||
                    sc.activationState != UISceneActivationStateForegroundActive) continue;
                for (UIWindow *w in ((UIWindowScene *)sc).windows) { if (w.isKeyWindow) { host = w; break; } }
                if (host) break;
            }
            if (!host) { BHDataLog(@"mine probe: no host window"); return; }
            NSMutableArray *stack = [NSMutableArray arrayWithObject:host];
            while (stack.count) {
                UIView *v = [stack lastObject];
                [stack removeLastObject];
                NSString *cls = NSStringFromClass([v class]);
                // REV7：我的页 collection 用「容器里出现过 BDMine* 目标 cell」来认，避免第三方类名干扰
                BOOL isMine = [v isKindOfClass:[UICollectionView class]];
                if (isMine) {
                    BOOL hasTarget = NO;
                    for (UIView *cvcell in v.subviews) {
                        if ([NSStringFromClass([cvcell class]) hasPrefix:@"BDMine"] ||
                            [NSStringFromClass([cvcell class]) hasPrefix:@"BDOtherService"] ||
                            [NSStringFromClass([cvcell class]) hasPrefix:@"BDLiveService"] ||
                            [NSStringFromClass([cvcell class]) hasPrefix:@"BDHealthService"] ||
                            [NSStringFromClass([cvcell class]) hasPrefix:@"BDMenHealthCare"]) { hasTarget = YES; break; }
                    }
                    isMine = hasTarget;
                }
                if (isMine) {
                    UICollectionView *cv = (UICollectionView *)v;
                    NSInteger nSec = (NSInteger)[cv numberOfSections];
                    BHDataLog(@"mine probe: collection=%@ sections=%ld size=%@",
                              cls, (long)nSec, NSStringFromCGRect(cv.frame));
                    for (NSInteger s = 0; s < nSec; s++) {
                        NSInteger items = (NSInteger)[cv numberOfItemsInSection:s];
                        BHDataLog(@"mine probe: section %ld items=%ld", (long)s, (long)items);
                    }
                    // supplementary：头部/尾部视图（对我有效：用 layout 的 attributes 探）
                    UICollectionViewLayout *lay = cv.collectionViewLayout;
                    for (NSInteger s = 0; s < nSec; s++) {
                        for (NSString *kind in @[UICollectionElementKindSectionHeader, UICollectionElementKindSectionFooter]) {
                            UICollectionViewLayoutAttributes *a =
                                [lay layoutAttributesForSupplementaryViewOfKind:kind
                                                                    atIndexPath:[NSIndexPath indexPathForItem:0 inSection:s]];
                            if (a) BHDataLog(@"mine probe: supp %@ sec=%ld size=%@", kind, (long)s,
                                             NSStringFromCGSize(a.size));
                        }
                    }
                    return;
                }
                for (UIView *sv in v.subviews) [stack addObject:sv];
            }
            BHDataLog(@"mine probe: no mine collection found");
        });
    });
}
