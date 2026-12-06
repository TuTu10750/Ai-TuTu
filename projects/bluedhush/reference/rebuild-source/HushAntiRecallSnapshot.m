// HushAntiRecallSnapshot.m — 防撤回：快照 + 定期复检 + 还原（对标原版日志做法）
// 原版不拦删线，而是在内存里存全部消息快照，定期拿快照跟库比对，
// 发现库里撤回态/缺行就从快照还原，并在 cell 上加「已拦截撤回」角标。
// 本文件独立成模块，不改动 HushAntiRecall.m 里已有的 119 条拦截钩子。
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <UIKit/UIKit.h>
#import "HushConfig.h"
#import "HushLogger.h"
#import "HushPatch.h"

#pragma mark - 快照库

// key = "sid|msgId"（sid = 会话 roomID 字符串，msgId = 消息 msgId）
// value = @{ sid, msgId, type, content, fromId, fromName, sendTime, status, recallType }
static NSMutableDictionary<NSString *, NSDictionary *> *sSnapshot = nil;
static NSMutableSet<NSString *> *sIntercepted = nil;   // 已拦截撤回的 key 集合（用于角标）
static NSLock *sSnapLock = nil;
static NSTimer *sRecheckTimer = nil;
static dispatch_queue_t sRecheckQueue = nil;
static BOOL sInstalled = NO;
static NSString *sCurrentSid = nil;
BOOL HushSnapSidValid(NSString *sid);  // 前向声明（供上方撤回事件机制等使用）

// task-021：缓存活的 GJIMDBService 实例（宿主调 DB 实例方法时 self 就是活实例）
// 单写者：只在钩子回调里更新；复检只读；读写都过 sSnapLock。
// __weak 引用：实例释放后自动变 nil，防悬空。
static __weak id sDbInstance = nil;
static NSString *sDbInstanceSource = nil;   // 记录实例来源（哪个宿主方法提供），用于日志
void HushSnapSetDbInstance(id db) {
    if (!db) return;
    // 类型校验：运行时类名必须含 GJIMDBService（防误缓存别的对象）
    NSString *cls = NSStringFromClass([db class]);
    if (![cls containsString:@"GJIMDBService"]) {
        return;   // 不是数据库服务实例，忽略
    }
    if (!sSnapLock) return;
    [sSnapLock lock];
    BOOL wasNil = (sDbInstance == nil);
    sDbInstance = db;
    [sSnapLock unlock];
    if (wasNil) {
        [HushLogger log:@"[Snap] 已缓存活DB实例 class=%@ ptr=%p", cls, db];
    }
}
id HushSnapGetDbInstance(void) {
    if (!sSnapLock) return nil;
    [sSnapLock lock];
    id db = sDbInstance;
    [sSnapLock unlock];
    return db;
}

// task-022：缓存宿主传给 p_messageWithToken:msgId: 的 token（会话对象）。
// 反汇编证实：该 token 必须是响应 sessionId 的会话对象，不是 NSString sid（-38/-39 传字符串崩溃根因）。
// 用 NSMapTable：key=sid 字符串(strong)，value=token(weak)，token 释放自动移除，防悬空。
static NSMapTable<NSString *, id> *sTokenBySid = nil;

// task-030：插件自己的撤回事件记录（setRecallType 拦截时记录，复检读它判撤回，不依赖被拦截的 getter）
// key = "sid:msgId"，value = @{ sid, msgId, recallType, time }。持久化到 Documents/hush_recall_events.plist。
// 幂等（同键不重复记）、清理（会话切换只留当前 sid）。
static NSMutableDictionary<NSString *, NSDictionary *> *sRecallEvents = nil;
static NSString *HushSnapRecallEventsPath(void) {
    NSArray *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    return [paths.firstObject stringByAppendingPathComponent:@"hush_recall_events.plist"];
}
static void HushSnapLoadRecallEvents(void) {
    NSString *path = HushSnapRecallEventsPath();
    NSDictionary *d = [NSDictionary dictionaryWithContentsOfFile:path];
    sRecallEvents = d ? [d mutableCopy] : [NSMutableDictionary dictionary];
}
static void HushSnapSaveRecallEventsLocked(void) {
    // 调用方持 sSnapLock
    @try { [sRecallEvents writeToFile:HushSnapRecallEventsPath() atomically:YES]; } @catch (__unused NSException *e) {}
}
// 记录撤回事件（setRecallType 收到非 0 值时调用）。幂等：同键已存在不重复记。
void HushSnapRecordRecallEvent(NSString *sid, NSString *msgId, int recallType) {
    if (!HushSnapSidValid(sid)) return;
    if (!msgId || msgId.length == 0) return;
    if (!sSnapLock || !sRecallEvents) return;
    NSString *key = [NSString stringWithFormat:@"%@:%@", sid, msgId];
    [sSnapLock lock];
    BOOL existed = (sRecallEvents[key] != nil);
    if (!existed) {
        sRecallEvents[key] = @{ @"sid": sid, @"msgId": msgId, @"recallType": @(recallType),
                                @"time": @([[NSDate date] timeIntervalSince1970]) };
        HushSnapSaveRecallEventsLocked();
    }
    NSUInteger cnt = sRecallEvents.count;
    [sSnapLock unlock];
    [HushLogger log:@"[Snap] 撤回事件记录 sid=%@ msgId=%@ recallType=%d 新增=%@ 事件总数=%lu",
        sid, msgId, recallType, existed ? @"否(已存在)" : @"是", (unsigned long)cnt];
}
// 复检查询：该 sid:msgId 是否有撤回事件
BOOL HushSnapHasRecallEvent(NSString *sid, NSString *msgId) {
    if (!sid || !msgId || !sSnapLock || !sRecallEvents) return NO;
    NSString *key = [NSString stringWithFormat:@"%@:%@", sid, msgId];
    [sSnapLock lock];
    BOOL hit = (sRecallEvents[key] != nil);
    [sSnapLock unlock];
    return hit;
}
// 清理：只保留当前 sid 的撤回事件（会话切换时调用）。调用方持锁。
static void HushSnapPruneRecallEventsLocked(NSString *keepSid) {
    if (!sRecallEvents) return;
    NSMutableArray *rm = [NSMutableArray array];
    for (NSString *k in [[sRecallEvents keyEnumerator] allObjects]) {
        NSDictionary *e = sRecallEvents[k];
        if (keepSid && [e[@"sid"] isEqualToString:keepSid]) continue;
        [rm addObject:k];
    }
    for (NSString *k in rm) [sRecallEvents removeObjectForKey:k];
    if (rm.count > 0) HushSnapSaveRecallEventsLocked();
}
// task-025：统一键生成函数（写读两侧都调它）。longLongValue→%lld→NSString；非法/零值返回 nil。
// 杜绝写读两侧各自格式化造成键不一致（H2）。
static NSString *HushSnapSidKey(id sidObj) {
    if (!sidObj) return nil;
    if (![sidObj respondsToSelector:@selector(longLongValue)]) return nil;
    long long v = [sidObj longLongValue];
    if (v == 0) return nil;
    return [NSString stringWithFormat:@"%lld", v];
}
void HushSnapCacheToken(id token) {
    if (!token) return;
    if (!sSnapLock || !sTokenBySid) return;
    id sidObj = nil;
    @try { sidObj = [token valueForKey:@"sessionId"]; } @catch (__unused NSException *e) {}
    // 写前日志：token 指针、运行时类、sessionId 原始类型和值
    [HushLogger log:@"[Snap] token写入前 ptr=%p class=%@ sessionId原始类型=%@ 原始值=%@",
        token, NSStringFromClass([token class]),
        sidObj ? NSStringFromClass([sidObj class]) : @"nil", sidObj ?: @"nil"];
    if (!sidObj) return;
    NSString *sid = HushSnapSidKey(sidObj);   // 统一键函数
    if (!HushSnapSidValid(sid)) return;
    [sSnapLock lock];
    // task-027：写入前校验——写入 sid 必须等于当前 sid，否则拒绝（防旧会话延迟写入污染缓存）
    if (!sCurrentSid || ![sid isEqualToString:sCurrentSid]) {
        NSString *cur = sCurrentSid;
        [sSnapLock unlock];
        [HushLogger log:@"[Snap] token写入拒绝 sid=%@ ≠ 当前sid=%@（旧会话延迟写入）", sid, cur ?: @"nil"];
        return;
    }
    id existing = [sTokenBySid objectForKey:sid];
    [sTokenBySid setObject:token forKey:sid];
    NSUInteger cnt = sTokenBySid.count;
    void *mapPtr = (__bridge void *)sTokenBySid;
    [sSnapLock unlock];
    // 写后日志：map 指针、map 条数、生成的键
    [HushLogger log:@"[Snap] token写入后 map=%p 条数=%lu 键=%@ (existing=%@)",
        mapPtr, (unsigned long)cnt, sid, existing ? @"有旧值" : @"新键"];
}
id HushSnapGetTokenForSid(NSString *sid) {
    if (!sid || !sSnapLock || !sTokenBySid) return nil;
    // 读时日志：map 指针、查询键、键原始类型
    void *mapPtr = (__bridge void *)sTokenBySid;
    [HushLogger log:@"[Snap] token读取时 map=%p 查询键=%@ 键类型=%@",
        mapPtr, sid, NSStringFromClass([sid class])];
    [sSnapLock lock];
    id t = [sTokenBySid objectForKey:sid];
    NSUInteger cnt = sTokenBySid.count;
    [sSnapLock unlock];
    // 读结果日志：命中与否、值是否 nil、token 指针和类
    [HushLogger log:@"[Snap] token读取结果 命中=%@ 值nil=%@ token指针=%p token类=%@ map条数=%lu",
        t ? @"是" : @"否", t ? @"否" : @"是", t, t ? NSStringFromClass([t class]) : @"nil", (unsigned long)cnt];
    return t;
}
// task-026：清理 token 缓存，只保留 keepSid（当前聊天会话）。按 sid 精确清理，不误清其他。
// 已取出的局部强引用不受影响（map 删除不影响已 retain 的对象），正在执行的查询可正常结束。
// task-027：调用方必须已持 sSnapLock（无锁内部版，避免 NSLock 重入死锁）。
static void HushSnapPruneTokensExceptLocked(NSString *keepSid, NSUInteger *beforeOut, NSArray **removedOut, NSUInteger *afterOut) {
    if (!sTokenBySid) return;
    NSUInteger before = sTokenBySid.count;
    NSMutableArray<NSString *> *removed = [NSMutableArray array];
    for (NSString *k in [[sTokenBySid keyEnumerator] allObjects]) {
        if (keepSid && [k isEqualToString:keepSid]) continue;
        [removed addObject:k];
    }
    for (NSString *k in removed) [sTokenBySid removeObjectForKey:k];
    if (beforeOut) *beforeOut = before;
    if (removedOut) *removedOut = removed;
    if (afterOut) *afterOut = sTokenBySid.count;
}
void HushSnapSetCurrentSid(NSString *sid) {
    if (!([sid isKindOfClass:[NSString class]] && sid.length > 0 && ![sid isEqualToString:@"0"])) return;
    if (!sSnapLock) { sCurrentSid = [sid copy]; return; }
    NSUInteger before = 0, after = 0; NSArray *removed = nil; BOOL changed = NO;
    // task-027：sCurrentSid 更新与清理在同一把锁下原子执行，与 HushSnapCacheToken 的 sid 校验互斥
    [sSnapLock lock];
    changed = (sCurrentSid == nil) || ![sCurrentSid isEqualToString:sid];
    sCurrentSid = [sid copy];
    if (changed) {
        HushSnapPruneTokensExceptLocked(sid, &before, &removed, &after);
        HushSnapPruneRecallEventsLocked(sid);   // task-030：会话切换清理旧会话撤回事件
    }
    [sSnapLock unlock];
    if (changed && removed.count > 0) {
        [HushLogger log:@"[Snap] token缓存清理 保留sid=%@ 清理前=%lu条 清理sid=%@ 剩余=%lu条",
            sid, (unsigned long)before, [removed componentsJoinedByString:@","], (unsigned long)after];
    }
}
NSString *HushSnapCurrentSid(void) {
    if (!sSnapLock) return sCurrentSid;
    [sSnapLock lock]; NSString *v = sCurrentSid; [sSnapLock unlock];
    return v;
}
BOOL HushSnapSidValid(NSString *sid) {
    if (![sid isKindOfClass:[NSString class]]) return NO;
    if (sid.length == 0) return NO;
    if ([sid isEqualToString:@"0"] || [sid isEqualToString:@"?"] || [sid isEqualToString:@"nil"]) return NO;
    return YES;
}

static NSString *HushSnapKey(NSString *sid, unsigned long long msgId) {
    return [NSString stringWithFormat:@"%@|%llu", sid ?: @"", msgId];
}

id HushSnapKV(id target, NSString *key) {
    if (!target || key.length == 0) return nil;
    if ([target isKindOfClass:[NSDictionary class]]) return [target objectForKey:key];
    // 用 KVC 直取，避免 performSelector 重入被 hook 的 getter（会触发大量 [Call] 甚至递归）
    @try {
        id v = [target valueForKey:key];
        if (v) return v;
    } @catch (__unused NSException *ex) {}
    // KVC 取不到再试下划线 ivar
    @try {
        id v = [target valueForKey:[@"_" stringByAppendingString:key]];
        if (v) return v;
    } @catch (__unused NSException *ex) {}
    return nil;
}

// 抓一条快照；返回是否存入，reason 输出跳过原因（nil 表示已存）
// sid 允许为 nil：取不到会话标识时用 "?" 占位，宁可 key 粗一点也别一条都不存
BOOL HushSnapCaptureMessageReason(id msg, NSString *sid, NSString **reason) {
    if (reason) *reason = nil;
    if (!msg) { if (reason) *reason = @"msg空"; return NO; }
    id msgIdObj = HushSnapKV(msg, @"msgId");
    if (!msgIdObj || ![msgIdObj respondsToSelector:@selector(unsignedLongLongValue)]) {
        if (reason) *reason = @"msgId空"; return NO;
    }
    unsigned long long msgId = [msgIdObj unsignedLongLongValue];
    if (msgId == 0) { if (reason) *reason = @"msgId=0"; return NO; }
    id recallObj = HushSnapKV(msg, @"recallType");
    NSInteger recallType = [recallObj respondsToSelector:@selector(integerValue)] ? [recallObj integerValue] : 0;
    if (recallType != 0) { if (reason) *reason = @"recallType非0"; return NO; }
    // 内容：先读 content，再兜底 image/destroyUrl/msgExtra（图片消息 content 可能为空但 image 有值）
    id content = HushSnapKV(msg, @"content");
    BOOL contentEmpty = (!content) || ([content isKindOfClass:[NSString class]] && [content length] == 0);
    if (contentEmpty) {
        id img = HushSnapKV(msg, @"image");
        if ([img isKindOfClass:[NSString class]] && [img length] > 0) { content = img; contentEmpty = NO; }
    }
    if (contentEmpty) {
        id du = HushSnapKV(msg, @"destroyUrl");
        if ([du isKindOfClass:[NSString class]] && [du length] > 0) { content = du; contentEmpty = NO; }
    }
    if (contentEmpty) { if (reason) *reason = @"内容空"; return NO; }
    if (!HushSnapSidValid(sid)) { if (reason) *reason = @"sid无效"; return NO; }
    NSString *useSid = sid;
    id typeObj = HushSnapKV(msg, @"type");
    id fromIdObj = HushSnapKV(msg, @"fromId");
    id fromName = HushSnapKV(msg, @"fromName");
    id sendTimeObj = HushSnapKV(msg, @"sendTime");
    id statusObj = HushSnapKV(msg, @"status");
    NSDictionary *entry = @{
        @"sid": useSid,
        @"msgId": @(msgId),
        @"type": typeObj ?: @(0),
        @"content": content ?: @"",
        @"fromId": fromIdObj ?: @(0),
        @"fromName": fromName ?: @"",
        @"sendTime": sendTimeObj ?: @(0),
        @"status": statusObj ?: @(0),
        @"recallType": @(recallType),
    };
    NSString *key = HushSnapKey(useSid, msgId);
    [sSnapLock lock];
    sSnapshot[key] = entry;
    NSUInteger total = sSnapshot.count;
    [sSnapLock unlock];
    [HushLogger log:@"[Snap] 快照已存 sid=%@ msgId=%llu 库中条数=%lu", useSid, msgId, (unsigned long)total];
    return YES;
}

void HushSnapCaptureMessage(id msg, NSString *sid) {
    NSString *reason = nil;
    HushSnapCaptureMessageReason(msg, sid, &reason);
}

// 抓入口诊断：记原始值
void HushSnapDiagEntry(const char *method, id msg, NSString *sid) {
    id msgIdObj = HushSnapKV(msg, @"msgId");
    unsigned long long mid = [msgIdObj respondsToSelector:@selector(unsignedLongLongValue)] ? [msgIdObj unsignedLongLongValue] : 0;
    id recallObj = HushSnapKV(msg, @"recallType");
    NSInteger rt = [recallObj respondsToSelector:@selector(integerValue)] ? [recallObj integerValue] : 0;
    id content = HushSnapKV(msg, @"content");
    NSUInteger clen = [content isKindOfClass:[NSString class]] ? [content length] : 0;
    NSString *reason = nil;
    BOOL stored = HushSnapCaptureMessageReason(msg, sid, &reason);
    [HushLogger log:@"[Snap] 抓入口 %s sid=%@ msgId=%llu recallType=%ld 内容长度=%lu 存入=%@",
        method, ([sid isKindOfClass:[NSString class]] && sid.length) ? sid : @"nil",
        mid, (long)rt, (unsigned long)clen, stored ? @"是" : [NSString stringWithFormat:@"否(%@)", reason ?: @"?"]];
}

// 从数组里批量抓快照（addMessages: / updateMessages: / p_insertForMessages: 传的是 NSArray）
// 全量抓记总数 + 跳过原因分布，不逐条刷屏
void HushSnapCaptureArray(id arr, NSString *sid) {
    if (![arr isKindOfClass:[NSArray class]]) {
        HushSnapCaptureMessage(arr, sid);
        return;
    }
    NSArray *list = (NSArray *)arr;
    NSUInteger before, after;
    [sSnapLock lock]; before = sSnapshot.count; [sSnapLock unlock];
    NSUInteger sidEmpty = 0, contentEmpty = 0, recallNonZero = 0, other = 0, stored = 0;
    for (id m in list) {
        NSString *reason = nil;
        if (HushSnapCaptureMessageReason(m, sid, &reason)) { stored++; continue; }
        if ([reason isEqualToString:@"内容空"]) contentEmpty++;
        else if ([reason isEqualToString:@"recallType非0"]) recallNonZero++;
        else if ([reason isEqualToString:@"msgId空"] || [reason isEqualToString:@"msgId=0"] || [reason isEqualToString:@"msg空"]) other++;
        else other++;
    }
    [sSnapLock lock]; after = sSnapshot.count; [sSnapLock unlock];
    [HushLogger log:@"[Snap] 全量抓快照 sid=%@ 列表=%lu条 存入=%lu 新增=%lu 库中条数=%lu 跳过(内容空=%lu recallType非0=%lu 其他=%lu)",
        ([sid isKindOfClass:[NSString class]] && sid.length) ? sid : @"nil",
        (unsigned long)list.count, (unsigned long)stored, (unsigned long)(after - before), (unsigned long)after,
        (unsigned long)contentEmpty, (unsigned long)recallNonZero, (unsigned long)other];
}

// 异步抓取：主线程只投递（拷贝数组引用 + sid），立即返回；抓取在快照串行队列做
void HushSnapCaptureArrayAsync(id arr, NSString *sid) {
    NSArray *list = [arr isKindOfClass:[NSArray class]] ? [(NSArray *)arr copy] : (arr ? @[arr] : nil);
    NSString *sidCopy = [sid copy];
    if (!sRecheckQueue) { HushSnapCaptureArray(list, sidCopy); return; }
    dispatch_async(sRecheckQueue, ^{
        [HushLogger log:@"[Snap] capture 已进 CaptureArrayAsync 列表=%lu条", (unsigned long)list.count];
        HushSnapCaptureArray(list, sidCopy);
    });
}

// 异步诊断入口（addMessages: / insertForMessages: / receiveNewMessage: 用）
void HushSnapDiagArrayAsync(const char *method, id arr, NSString *sid) {
    NSArray *list = [arr isKindOfClass:[NSArray class]] ? [(NSArray *)arr copy] : (arr ? @[arr] : nil);
    NSString *sidCopy = [sid copy];
    NSString *m = [NSString stringWithUTF8String:method ?: ""];
    if (!sRecheckQueue) {
        for (id _m in list) HushSnapDiagEntry([m UTF8String], _m, sidCopy);
        return;
    }
    dispatch_async(sRecheckQueue, ^{
        [HushLogger log:@"[Snap] capture 已进 DiagArrayAsync %@ 列表=%lu条", m, (unsigned long)list.count];
        for (id _m in list) HushSnapDiagEntry([m UTF8String], _m, sidCopy);
    });
}

#pragma mark - 复检 + 还原

static void HushSnapRefreshVisibleChatVC(void);
static id HushSnapFindChatVC(UIViewController *vc);

// 复检 + 还原（task-019 换机制版）
// 根因：旧版逐条同步调 p_messageWithToken:msgId:，该方法内部 dispatch_semaphore_wait
//       阻塞调用线程等查询完成；复检跑在 sRecheckQueue（串行），抓取也 dispatch_async 到同一队列，
//       逐条阻塞 × 几百条 → 5 秒窗口跑不完，完成行永远打不出。
// 新机制（方案 a：批量查库 + 异步回调 + 超时）：
//   1) 复检只做快操作：拷快照、按 sid 分组、发起异步批量查库，立即返回，绝不阻塞。
//   2) 用 p_getAllMessagesWithToken:complete:（已反汇编确认不调 dispatch_semaphore_wait，纯异步回调）
//      拉该会话全量消息，回调里建 msgId→消息 字典比对快照。
//   3) 还原写库 p_insertForMessages: 内部同步阻塞（已确认 dispatch_semaphore_wait），
//      挪到专用 sDbQueue，绝不与复检/抓取队列互等。
//   4) 每次复检设超时兜底：回调超时没回来就打「超时跳过」完成行，不卡后续。

static dispatch_queue_t sDbQueue = nil;   // 专用写库队列（p_insertForMessages: 同步阻塞，隔离）

// 一次复检的共享状态（复检串行执行，用锁保护跨回调访问）
static NSMutableArray *sPendingSids = nil;   // 还没回调的 sid
static NSMutableArray *sToRestore = nil;     // 待还原条目
static NSUInteger sDoneSids = 0;             // 已回调 sid 数
static NSUInteger sTotalSids = 0;
static NSUInteger sSkippedDirty = 0;
static NSUInteger sSnapTotal = 0;
static NSString *sRecheckSid = nil;
static NSDate *sRecheckT0 = nil;

static void HushSnapRefreshVisibleChatVC(void);
static id HushSnapFindChatVC(UIViewController *vc);

// 还原：把 toRestore 里的快照条目写回库（在 sDbQueue 上跑，同步阻塞但隔离）
static void HushSnapRestoreOnDbQueue(id db, SEL insertSel, NSArray<NSDictionary *> *toRestore) {
    if (![db respondsToSelector:insertSel]) return;
    void (*insertFn)(id, SEL, id) =
        (void (*)(id, SEL, id))[db methodForSelector:insertSel];
    Class msgCls = objc_getClass("GJIMMessageModel");
    NSMutableArray *restoreModels = [NSMutableArray array];
    NSMutableArray<NSString *> *restoredSids = [NSMutableArray array];
    for (NSDictionary *e in toRestore) {
        NSString *sid = e[@"sid"];
        unsigned long long msgId = [e[@"msgId"] unsignedLongLongValue];
        NSString *key = HushSnapKey(sid, msgId);
        [sSnapLock lock];
        BOOL already = [sIntercepted containsObject:key];
        [sIntercepted addObject:key];
        [sSnapLock unlock];
        if (already) continue;
        if (msgCls) {
            id model = [msgCls new];
            @try {
                [model setValue:e[@"content"] forKey:@"content"];
                [model setValue:@(msgId) forKey:@"msgId"];
                [model setValue:e[@"type"] forKey:@"type"];
                [model setValue:e[@"fromId"] forKey:@"fromId"];
                [model setValue:e[@"fromName"] forKey:@"fromName"];
                [model setValue:e[@"sendTime"] forKey:@"sendTime"];
                [model setValue:e[@"status"] forKey:@"status"];
                [model setValue:@(0) forKey:@"recallType"];
            } @catch (__unused NSException *ex) {}
            [restoreModels addObject:model];
        }
        [restoredSids addObject:sid];
        [HushLogger log:@"[AntiRecall] 已还原 sid=%@ msgId=%llu", sid, msgId];
    }
    BOOL ok = YES;
    if (restoreModels.count > 0) {
        @try { insertFn(db, insertSel, restoreModels); } @catch (__unused NSException *ex) { ok = NO; }
    }
    for (NSUInteger i = 0; i < restoredSids.count; i++) {
        [HushLogger log:@"[Snap] 还原写库 sid=%@ 结果=%@", restoredSids[i], ok ? @"成功" : @"失败"];
    }
    if (ok && restoredSids.count > 0) {
        dispatch_async(dispatch_get_main_queue(), ^{
            HushSnapRefreshVisibleChatVC();
        });
    }
}

// task-022：退回原版逐条查询 p_messageWithToken:msgId:（原版用的方法，token 必须是会话对象）。
// 在 sDbQueue 上逐条查（同步阻塞但专用队列隔离，不阻塞主线程/复检队列）。
// 每条用 HushSnapGetTokenForSid 缓存的宿主真实 token 对象（响应 sessionId），绝不传 NSString sid。
// task-024：统一完成计数（所有完成路径——无token跳过/无selector/正常完成——都走这里）。
// 锁内：去重（containsObject 才 remove+计数，防重复完成提前达标）+ 算 allDone。
// 锁外：allDone 时触发还原（在 sDbQueue 上，当前线程即 sDbQueue）。无 token 跳过也计入完成数，不会卡等。
static void HushSnapMarkSidDone(id db, NSString *sid) {
    BOOL allDone = NO;
    @synchronized (sPendingSids) {
        if ([sPendingSids containsObject:sid]) {
            [sPendingSids removeObject:sid];
            sDoneSids++;
        }
        allDone = (sDoneSids >= sTotalSids);
    }
    if (allDone) {
        NSArray *restoreCopy = nil; NSUInteger revoked = 0;
        @synchronized (sToRestore) { restoreCopy = [sToRestore copy]; revoked = sToRestore.count; }
        NSTimeInterval ms = -[sRecheckT0 timeIntervalSinceNow] * 1000.0;
        [HushLogger log:@"[Snap] 复检完成(全部查库完成触发) 检查=%lu条 跳过脏sid=%lu条 发现撤回=%lu条 耗时=%.0fms",
            (unsigned long)sSnapTotal, (unsigned long)sSkippedDirty, (unsigned long)revoked, ms];
        if (restoreCopy.count > 0) {
            SEL insertSel = NSSelectorFromString(@"p_insertForMessages:");
            HushSnapRestoreOnDbQueue(db, insertSel, restoreCopy);
        }
    }
}

static void HushSnapRecheckOneSid(id db, NSString *sid, NSArray<NSDictionary *> *entries) {
    id token = HushSnapGetTokenForSid(sid);
    if (!token) {
        [HushLogger log:@"[Snap] 逐条查库跳过 sid=%@ 原因=缓存读取未命中或弱引用值为nil（详见上方 token读取结果 日志）", sid];
        HushSnapMarkSidDone(db, sid);   // task-024：跳过也计入完成数（去重+触发还原）
        return;
    }
    SEL lookupSel = NSSelectorFromString(@"p_messageWithToken:msgId:");
    if (![db respondsToSelector:lookupSel]) {
        [HushLogger log:@"[Snap] 逐条查库不可用 sid=%@（无 p_messageWithToken:msgId:）", sid];
        HushSnapMarkSidDone(db, sid);   // task-024：跳过也计入完成数（去重+触发还原）
        return;
    }
    id (*lookupFn)(id, SEL, id, unsigned long long) =
        (id (*)(id, SEL, id, unsigned long long))[db methodForSelector:lookupSel];
    [HushLogger log:@"[Snap] 层③发起逐条查库 sid=%@ token=%@ ptr=%p 快照条数=%lu",
        sid, NSStringFromClass([token class]), token, (unsigned long)entries.count];

    NSUInteger localChecked = 0, localRevoked = 0, localQueryFail = 0, localEventHit = 0;
    for (NSDictionary *e in entries) {
        unsigned long long msgId = [e[@"msgId"] unsignedLongLongValue];
        localChecked++;
        // task-030：主判定 = 插件自己的撤回事件记录（不依赖被拦截的 recallType getter）
        NSString *msgIdStr = [NSString stringWithFormat:@"%llu", msgId];
        BOOL revoked = NO; NSString *state = nil;
        if (HushSnapHasRecallEvent(sid, msgIdStr)) {
            revoked = YES; state = @"事件记录命中"; localEventHit++;
        } else {
            // 辅助对照：DB 逐条查询（不作撤回主判定，仅记录状态；recallType getter 被拦截恒 0，不据此判撤回）
            id cur = nil;
            @try { cur = lookupFn(db, lookupSel, token, msgId); } @catch (__unused NSException *ex) { cur = nil; localQueryFail++; }
            if (!cur) { state = @"库中无(无事件)"; }
            else {
                id c = HushSnapKV(cur, @"content");
                BOOL empty = (!c) || ([c isKindOfClass:[NSString class]] && [c length] == 0);
                state = empty ? @"内容清空(无事件)" : @"正常(无事件)";
            }
        }
        [HushLogger log:@"[Snap] 比对 sid=%@ msgId=%llu 状态=%@", sid, msgId, state];
        if (revoked) {
            [HushLogger log:@"[AntiRecall] 发现撤回(事件记录) sid=%@ msgId=%llu", sid, msgId];
            @synchronized (sToRestore) { [sToRestore addObject:e]; }
            localRevoked++;
        }
    }
    NSUInteger localHit = localChecked - localQueryFail;
    [HushLogger log:@"[Snap] 查询完成 sid=%@ 查询成功=%lu/%lu条 查询异常=%lu条 比对=%lu条 发现撤回=%lu条",
        sid, (unsigned long)localHit, (unsigned long)localChecked, (unsigned long)localQueryFail,
        (unsigned long)localChecked, (unsigned long)localRevoked];
    // task-024：正常完成也走统一计数（去重 + allDone 触发还原）
    HushSnapMarkSidDone(db, sid);
}

// 在后台队列跑：批量异步查库，主线程零 I/O，循环内不阻塞
static void HushSnapRecheck(void) {
    NSArray<NSDictionary *> *snap;
    [sSnapLock lock];
    snap = [sSnapshot allValues];
    NSUInteger total = sSnapshot.count;
    [sSnapLock unlock];
    [HushLogger log:@"[Snap] 复检开始 库中条数=%lu 当前sid=%@", (unsigned long)total, sCurrentSid ?: @"nil"];
    NSDate *t0 = [NSDate date];
    if (snap.count == 0) {
        NSTimeInterval ms0 = -[t0 timeIntervalSinceNow] * 1000.0;
        [HushLogger log:@"[Snap] 复检完成 检查=0条 发现撤回=0条 耗时=%.0fms", ms0];
        return;
    }

    // task-021：不再用 [GJIMDBService sharedInstance]（该类无此方法，必 nil）。
    // 改用钩子缓存的活实例（宿主调 p_messageWithToken:msgId: 等实例方法时 self 即活实例）。
    // 五层判定：①实例存在 ②类型正确 ③查询成功 ④批量返回合理 ⑤比对有效
    id db = HushSnapGetDbInstance();
    if (!db) {
        [HushLogger log:@"[Snap] 复检完成 无db实例(缓存未命中) 跳过 层①实例存在=否"];
        return;
    }
    NSString *dbClsName = NSStringFromClass([db class]);
    BOOL typeOk = [dbClsName containsString:@"GJIMDBService"];
    [HushLogger log:@"[Snap] 层①实例存在=是 层②类型=%@(%@) ptr=%p",
        dbClsName, typeOk ? @"正确" : @"错误", db];
    if (!typeOk) { [HushLogger log:@"[Snap] 复检完成 类型不符 跳过"]; return; }

    SEL insertSel = NSSelectorFromString(@"p_insertForMessages:");

    // 按 sid 分组（跳过脏 sid）
    NSMutableDictionary<NSString *, NSMutableArray *> *bySid = [NSMutableDictionary dictionary];
    NSUInteger skipped = 0;
    for (NSDictionary *e in snap) {
        NSString *sid = e[@"sid"];
        if (!HushSnapSidValid(sid)) { skipped++; continue; }
        NSMutableArray *arr = bySid[sid];
        if (!arr) { arr = [NSMutableArray array]; bySid[sid] = arr; }
        [arr addObject:e];
    }
    if (bySid.count == 0) {
        NSTimeInterval ms0 = -[t0 timeIntervalSinceNow] * 1000.0;
        [HushLogger log:@"[Snap] 复检完成 检查=0条 跳过脏sid=%lu条 发现撤回=0条 耗时=%.0fms",
            (unsigned long)skipped, ms0];
        return;
    }

    // 初始化本轮共享状态
    @synchronized (sPendingSids) {
        sPendingSids = [NSMutableArray array];
        sToRestore = [NSMutableArray array];
        sDoneSids = 0;
        sTotalSids = bySid.count;
        sSkippedDirty = skipped;
        sSnapTotal = total;
        sRecheckSid = [sCurrentSid copy];
        sRecheckT0 = t0;
        for (NSString *sid in bySid) [sPendingSids addObject:sid];
    }

    for (NSString *sid in bySid) {
        NSArray *entries = bySid[sid];
        // 逐条查库同步阻塞，放专用 sDbQueue 串行执行，不阻塞复检队列/主线程
        dispatch_async(sDbQueue, ^{
            HushSnapRecheckOneSid(db, sid, entries);
        });
    }

    // 超时兜底：4 秒后若还有 sid 未回调，打「超时跳过」完成行，不卡后续（复检本身已返回）
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(4 * NSEC_PER_SEC)), sRecheckQueue, ^{
        NSUInteger stillPending = 0, done = 0, revoked = 0;
        NSArray *restoreCopy = nil;
        @synchronized (sPendingSids) {
            stillPending = sPendingSids.count;
            done = sDoneSids;
        }
        @synchronized (sToRestore) { revoked = sToRestore.count; restoreCopy = [sToRestore copy]; }
        NSTimeInterval ms = -[sRecheckT0 timeIntervalSinceNow] * 1000.0;
        // task-023 核查2：4 秒兜底只做「慢查库」告警，不触发还原（还原由全部查库完成时触发，
        // 避免用不完整数据还原；同步查库无迟到回调，完成时数据必完整）。
        if (stillPending > 0) {
            [HushLogger log:@"[Snap] 复检慢(4秒未全部完成) sid=%@ 未完成=%lu个 已回调=%lu/%lu 耗时=%.0fms（还原待完成后触发）",
                sRecheckSid ?: @"nil", (unsigned long)stillPending, (unsigned long)done,
                (unsigned long)sTotalSids, ms];
        }
        // 完成行由 HushSnapRecheckOneSid 全部完成时打印，此处不重复
    });
}

static void HushSnapRefreshVisibleChatVC(void) {
    UIWindow *keyWin = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if (w.isKeyWindow) { keyWin = w; break; }
    }
    if (!keyWin) keyWin = [UIApplication sharedApplication].windows.firstObject;
    UIViewController *vc = keyWin.rootViewController;
    id chat = HushSnapFindChatVC(vc);
    if (!chat) {
        [HushLogger log:@"[Snap] 刷新界面跳过 未找到可见 ChatVC"];
        return;
    }
    @try {
        id msgs = HushSnapKV(chat, @"messages");
        if (!msgs) msgs = HushSnapKV(chat, @"allMessages");
        if ([msgs isKindOfClass:[NSArray class]]) {
            SEL upd = NSSelectorFromString(@"updateMessages:updateType:");
            if ([chat respondsToSelector:upd]) {
                void (*updFn)(id, SEL, id, unsigned long long) =
                    (void (*)(id, SEL, id, unsigned long long))[chat methodForSelector:upd];
                updFn(chat, upd, msgs, 1);
                [HushLogger log:@"[Snap] 刷新界面完成 ChatVC=%p", chat];
                return;
            }
        }
        // 兜底：重载 tableView
        id tv = HushSnapKV(chat, @"tableView");
        if (!tv) tv = HushSnapKV(chat, @"mainTableView");
        if ([tv isKindOfClass:[UITableView class]]) {
            [(UITableView *)tv reloadData];
            [HushLogger log:@"[Snap] 刷新界面完成(兜底 reloadData) ChatVC=%p", chat];
            return;
        }
        [HushLogger log:@"[Snap] 刷新界面跳过 无 messages/tableView"];
    } @catch (__unused NSException *ex) {
        [HushLogger log:@"[Snap] 刷新界面异常"];
    }
}

// 从视图控制器树里找 BDMessageViewController
static id HushSnapFindChatVC(UIViewController *vc) {
    if (!vc) return nil;
    if ([vc isKindOfClass:objc_getClass("BDMessageViewController")]) return vc;
    UIViewController *found = HushSnapFindChatVC(vc.presentedViewController);
    if (found) return found;
    if ([vc isKindOfClass:[UINavigationController class]]) {
        for (UIViewController *c in ((UINavigationController *)vc).viewControllers) {
            UIViewController *f = HushSnapFindChatVC(c);
            if (f) return f;
        }
    }
    if ([vc isKindOfClass:[UITabBarController class]]) {
        UIViewController *f = HushSnapFindChatVC(((UITabBarController *)vc).selectedViewController);
        if (f) return f;
    }
    for (UIViewController *c in vc.childViewControllers) {
        UIViewController *f = HushSnapFindChatVC(c);
        if (f) return f;
    }
    return nil;
}

// 定时复检（5 秒），后台队列，主线程零 I/O
static void HushSnapStartRecheck(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        sRecheckQueue = dispatch_queue_create("com.hush.antirecall.recheck", DISPATCH_QUEUE_SERIAL);
        dispatch_async(dispatch_get_main_queue(), ^{
            sRecheckTimer = [NSTimer timerWithTimeInterval:5.0
                                                   repeats:YES
                                                     block:^(NSTimer *t) {
                dispatch_async(sRecheckQueue, ^{ HushSnapRecheck(); });
            }];
            // 挂到 common modes，保证聊天滚动（UITrackingRunLoopMode）时定时器也转
            [[NSRunLoop mainRunLoop] addTimer:sRecheckTimer forMode:NSRunLoopCommonModes];
            [HushLogger log:@"[Snap] 复检定时器已启动 间隔=5秒"];
        });
    });
}

#pragma mark - 角标（由 119 条的 BDChatBasicCell setupData 调用）

void HushSnapApplyBadge(id self) {
    if (![[HushConfig shared] isEnabled:@"switch_anti_recall"]) return;
    // 本轮先只记日志，不加视图：避免在 cell 渲染路径上做重操作/重入 layout
    id msg = HushSnapKV(self, @"messageModel");
    if (!msg) msg = HushSnapKV(self, @"model");
    if (!msg) return;
    id msgIdObj = HushSnapKV(msg, @"msgId");
    if (!msgIdObj) return;
    unsigned long long msgId = [msgIdObj unsignedLongLongValue];
    BOOL hit = NO;
    [sSnapLock lock];
    for (NSString *k in sIntercepted) {
        if ([k hasSuffix:[NSString stringWithFormat:@"|%llu", msgId]]) { hit = YES; break; }
    }
    [sSnapLock unlock];
    if (hit) [HushLogger log:@"[Snap] 角标命中 msgId=%llu（本轮仅记日志，未加视图）", msgId];
}

#pragma mark - 安装

void HushInstallAntiRecallSnapshot(void) {
    if (sInstalled) return;
    sInstalled = YES;
    sSnapshot = [NSMutableDictionary dictionary];
    sIntercepted = [NSMutableSet set];
    sSnapLock = [NSLock new];
    sDbQueue = dispatch_queue_create("com.hush.antirecall.db", DISPATCH_QUEUE_SERIAL);
    sPendingSids = [NSMutableArray array];
    sToRestore = [NSMutableArray array];
    sTokenBySid = [NSMapTable strongToStrongObjectsMapTable];   // task-026：强引用（H1证实弱引用失效）
    HushSnapLoadRecallEvents();   // task-030：加载持久化撤回事件
    HushSnapStartRecheck();
    [HushLogger log:@"[AntiRecall] 快照版防撤回已初始化（复用 119 条钩子，不另装）"];
}
