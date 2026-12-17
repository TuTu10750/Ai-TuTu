//  BHSecret.m — 076ALBUMCITY56 悄悄看（对照原版）
//  两个开关：
//    BHSwitch_read_receipt   （原版 switch_read_receipt）  = 悄悄查看：看会话不发已读直到主动发消息
//    BHSwitch_secret_view_all（原版 switch_secret_view_all）= 悄悄看全部：看主页不留访问记录
//  实现三层：
//    1) 特权位 getter：BDVIPPrivilegeConfigModel/UserSetting/UserSettingModel/BDProfile
//    2) 已读回执出口：GJIMEngine +gji_sendReadedAckWithMessageId:sessionType:sessionId:messageType:from:completion:
//       主动发消息出口：GJIMEngine +gji_sendMessageWithContent:...（记录 self-send，恢复该会话已读）
//       新消息入口：GJIMMessageModel -initWithPushPackage:（收到新消息后重新抑制）
//    3) 主页访问：BDCallGuideConditionManager recordHomePageVisitWithUid:（本地访问记录抑制）
//  全部带入口日志；开关关=完全透传。

#import <objc/runtime.h>
#import <objc/message.h>
#import <Foundation/Foundation.h>
#import "BHSecret.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

static NSMutableDictionary<NSNumber *, NSNumber *> *gSelfSend = nil;   // sessionId -> 自己最近发消息时间
static NSMutableDictionary<NSNumber *, NSNumber *> *gIncoming = nil;   // sessionId -> 最近收到消息时间
static double gGlobalSelfSend = 0;
static double gGlobalIncoming = 0;
static NSMutableSet<NSString *> *gForcedLogged = nil;
static BOOL gInstalled = NO;

static double bh_now(void) { return CFAbsoluteTimeGetCurrent(); }

static BOOL bh_secret_on(void) {
    return BHSwitchEnabled(BHKeyReadReceipt) || BHSwitchEnabled(BHKeySecretViewAll);
}
static BOOL bh_secret_all(void) {
    return BHSwitchEnabled(BHKeySecretViewAll);
}

static void bh_state_init(void) {
    if (!gSelfSend) gSelfSend = [NSMutableDictionary new];
    if (!gIncoming) gIncoming = [NSMutableDictionary new];
}

static void bh_mark_self(int sid) {
    bh_state_init();
    double t = bh_now();
    gGlobalSelfSend = t;
    if (sid > 0) gSelfSend[@(sid)] = @(t);
}
static void bh_mark_incoming(int sid) {
    bh_state_init();
    double t = bh_now();
    gGlobalIncoming = t;
    if (sid > 0) gIncoming[@(sid)] = @(t);
}
static BOOL bh_should_suppress(int sid) {
    double st = gGlobalSelfSend, it = gGlobalIncoming;
    if (sid > 0) {
        NSNumber *s = gSelfSend[@(sid)];
        NSNumber *i = gIncoming[@(sid)];
        if (s || i) {
            st = s ? s.doubleValue : 0;
            it = i ? i.doubleValue : 0;
        }
    }
    return !(st > it);
}

static void bh_log_forced(NSString *name, long long v) {
    if (!gForcedLogged) gForcedLogged = [NSMutableSet new];
    NSString *k = [NSString stringWithFormat:@"%@=%lld", name, v];
    if (![gForcedLogged containsObject:k]) {
        [gForcedLogged addObject:k];
        BHLog(@"[BHSecret] v32 secret gate %@ -> %lld (forced)", name, v);
    }
}

#pragma mark - 原 IMP 槽

static IMP origVipGlobal = NULL, origVipView = NULL, origVipTraceless = NULL;
static IMP origUserSetGlobal = NULL, origUserSetTraceless = NULL, origUserSetModelTraceless = NULL;
static IMP origProfileTraceless = NULL;
static IMP origSendReadAck = NULL;
static IMP origSendMessage = NULL;
static IMP origInitPush = NULL;
static IMP origRecordHomeVisit = NULL;

#pragma mark - 特权 getter hooks

static long long bh_vip_global(id self, SEL _cmd) {
    long long o = origVipGlobal ? ((long long (*)(id, SEL))origVipGlobal)(self, _cmd) : 0;
    // 076ALBUMCITY56：恢复原版 OR 耦合——read_receipt || secret_view_all 任一开 → global=1
    if (bh_secret_on()) { bh_log_forced(@"BDVIPPrivilegeConfigModel.is_global_view_secretly", 1); return 1; }
    return o;
}
static long long bh_vip_view(id self, SEL _cmd) {
    long long o = origVipView ? ((long long (*)(id, SEL))origVipView)(self, _cmd) : 0;
    if (bh_secret_on()) { bh_log_forced(@"BDVIPPrivilegeConfigModel.is_view_secretly", 1); return 1; }
    return o;
}
static long long bh_vip_traceless(id self, SEL _cmd) {
    long long o = origVipTraceless ? ((long long (*)(id, SEL))origVipTraceless)(self, _cmd) : 0;
    if (bh_secret_all()) { bh_log_forced(@"BDVIPPrivilegeConfigModel.is_traceless_access", 1); return 1; }
    return o;
}
static unsigned long long bh_uset_global(id self, SEL _cmd) {
    unsigned long long o = origUserSetGlobal ? ((unsigned long long (*)(id, SEL))origUserSetGlobal)(self, _cmd) : 0;
    // 076ALBUMCITY56：同原版 OR——read_receipt || secret_view_all 任一开 → global=1
    if (bh_secret_on()) { bh_log_forced(@"UserSetting.is_global_view_secretly", 1); return 1; }
    return o;
}
static short bh_uset_traceless(id self, SEL _cmd) {
    short o = origUserSetTraceless ? ((short (*)(id, SEL))origUserSetTraceless)(self, _cmd) : 0;
    if (bh_secret_all()) { bh_log_forced(@"UserSetting.is_traceless_access", 1); return 1; }
    return o;
}
static short bh_usetmodel_traceless(id self, SEL _cmd) {
    short o = origUserSetModelTraceless ? ((short (*)(id, SEL))origUserSetModelTraceless)(self, _cmd) : 0;
    if (bh_secret_all()) { bh_log_forced(@"UserSettingModel.is_traceless_access", 1); return 1; }
    return o;
}
static short bh_profile_traceless(id self, SEL _cmd) {
    short o = origProfileTraceless ? ((short (*)(id, SEL))origProfileTraceless)(self, _cmd) : 0;
    if (bh_secret_all()) { bh_log_forced(@"BDProfile.is_traceless_access", 1); return 1; }
    return o;
}

#pragma mark - GJIM 出口 hooks

// 已读回执上报：GJIMEngine +gji_sendReadedAckWithMessageId:sessionType:sessionId:messageType:from:completion:
static void bh_send_read_ack(id self, SEL _cmd, unsigned long long mid, unsigned char st,
                             unsigned int sid, unsigned int mt, unsigned int from, id comp) {
    BOOL on = bh_secret_on();
    // 076ALBUMCITY56：无条件入口日志（开关关也打），下一轮真机判定该出口到底走不走
    BHLog(@"[BHSecret] v32 secret readack entry sessionHash=%04x type=%u sw=%d%d",
          (unsigned)(sid & 0xffff), mt,
          BHSwitchEnabled(BHKeyReadReceipt) ? 1 : 0, BHSwitchEnabled(BHKeySecretViewAll) ? 1 : 0);
    if (on && bh_should_suppress((int)sid)) {
        BHLog(@"[BHSecret] v32 secret read suppress sessionHash=%04x type=%u sw=%d%d",
              (unsigned)(sid & 0xffff), mt,
              BHSwitchEnabled(BHKeyReadReceipt) ? 1 : 0, BHSwitchEnabled(BHKeySecretViewAll) ? 1 : 0);
        return;
    }
    if (origSendReadAck)
        ((void (*)(id, SEL, unsigned long long, unsigned char, unsigned int, unsigned int, unsigned int, id))origSendReadAck)(self, _cmd, mid, st, sid, mt, from, comp);
    if (on) BHLog(@"[BHSecret] v32 secret read pass sessionHash=%04x type=%u", (unsigned)(sid & 0xffff), mt);
}

// 自己主动发消息：GJIMEngine +gji_sendMessageWithContent:messageType:sessionType:sessionId:fromUserAvatar:fromUserName:fromUID:msgExtra:completion:
static void bh_send_message(id self, SEL _cmd, id content, unsigned char mt, unsigned char st,
                            unsigned int sid, id av, id name, unsigned int fromUid, id extra, id comp) {
    bh_mark_self((int)sid);
    BHLog(@"[BHSecret] v32 secret selfsend sessionHash=%04x type=%u (receipts resumed)", (unsigned)(sid & 0xffff), mt);
    if (origSendMessage)
        ((void (*)(id, SEL, id, unsigned char, unsigned char, unsigned int, id, id, unsigned int, id, id))origSendMessage)(self, _cmd, content, mt, st, sid, av, name, fromUid, extra, comp);
}

// 收到新消息：GJIMMessageModel -initWithPushPackage:
static id bh_init_push(id self, SEL _cmd, id pkg) {
    id obj = origInitPush ? ((id (*)(id, SEL, id))origInitPush)(self, _cmd, pkg) : nil;
    @try {
        int from = 0, to = 0;
        id v = nil;
        v = [obj valueForKey:@"fromId"]; if ([v respondsToSelector:@selector(intValue)]) from = [v intValue];
        v = [obj valueForKey:@"toId"];   if ([v respondsToSelector:@selector(intValue)]) to = [v intValue];
        if (from > 0) bh_mark_incoming(from);
        if (to > 0) bh_mark_incoming(to);
        BHLog(@"[BHSecret] v32 secret incoming from=%04x to=%04x (re-arm suppress)", (unsigned)(from & 0xffff), (unsigned)(to & 0xffff));
    } @catch (__unused NSException *e) {}
    return obj;
}

// 主页访问记录：BDCallGuideConditionManager recordHomePageVisitWithUid:
static void bh_record_home_visit(id self, SEL _cmd, id uidObj) {
    if (bh_secret_all()) {
        BHLog(@"[BHSecret] v32 secret visit suppress uidHash=%@", uidObj ? @"set" : @"nil");
        return;
    }
    if (origRecordHomeVisit) ((void (*)(id, SEL, id))origRecordHomeVisit)(self, _cmd, uidObj);
    BHLog(@"[BHSecret] v32 secret visit pass uidHash=%@", uidObj ? @"set" : @"nil");
}

#pragma mark - 076ALBUMCITY56 已读回执旁路出口（BDChatMessageReceiptManager / GJIMReceiptManager / GJIMEngine）

static IMP origBDReceiptAdd = NULL, origBDReceiptSendRest = NULL;
static IMP origGJIMReceiptAdd = NULL, origGJIMReceiptSendRest = NULL;
static IMP origGJIMSendReceipt = NULL;

// BDChatMessageReceiptManager -addMessageReceiptWithSessionType:messageType:sessionId:messageId:from:receivedAck:type:
static void bh_bd_receipt_add(id self, SEL _cmd, unsigned char st, unsigned int mt, unsigned int sid,
                              unsigned long long mid, unsigned int from, unsigned char ack, unsigned long long type) {
    BOOL on = bh_secret_on();
    BHLog(@"[BHSecret] v32 secret receiptq entry cls=BD sessionHash=%04x ack=%d type=%llu sw=%d%d",
          (unsigned)(sid & 0xffff), ack ? 1 : 0, (unsigned long long)type,
          BHSwitchEnabled(BHKeyReadReceipt) ? 1 : 0, BHSwitchEnabled(BHKeySecretViewAll) ? 1 : 0);
    // 已读回执方向以出口为准：只要本会话处于抑制态就丢弃（主动发消息后 state 已恢复，不会拦自己的送达 ACK）
    if (on && bh_should_suppress((int)sid)) {
        BHLog(@"[BHSecret] v32 secret receiptq suppress cls=BD sessionHash=%04x ack=%d", (unsigned)(sid & 0xffff), ack ? 1 : 0);
        return;
    }
    if (origBDReceiptAdd)
        ((void (*)(id, SEL, unsigned char, unsigned int, unsigned int, unsigned long long, unsigned int, unsigned char, unsigned long long))origBDReceiptAdd)(self, _cmd, st, mt, sid, mid, from, ack, type);
}

static void bh_bd_receipt_sendrest(id self, SEL _cmd) {
    BHLog(@"[BHSecret] v32 secret sendrest entry cls=BD sw=%d%d", BHSwitchEnabled(BHKeyReadReceipt) ? 1 : 0, BHSwitchEnabled(BHKeySecretViewAll) ? 1 : 0);
    if (origBDReceiptSendRest) ((void (*)(id, SEL))origBDReceiptSendRest)(self, _cmd);
}

// GJIMReceiptManager -addMessageReceiptWithSessionType:sessionId:messageId:messageType:from:receivedAck:
static void bh_gjim_receipt_add(id self, SEL _cmd, unsigned char st, unsigned int sid, unsigned long long mid,
                                unsigned int mt, unsigned int from, unsigned char ack) {
    BOOL on = bh_secret_on();
    BHLog(@"[BHSecret] v32 secret receiptq entry cls=GJ sessionHash=%04x ack=%d sw=%d%d",
          (unsigned)(sid & 0xffff), ack ? 1 : 0,
          BHSwitchEnabled(BHKeyReadReceipt) ? 1 : 0, BHSwitchEnabled(BHKeySecretViewAll) ? 1 : 0);
    if (on && bh_should_suppress((int)sid)) {
        BHLog(@"[BHSecret] v32 secret receiptq suppress cls=GJ sessionHash=%04x ack=%d", (unsigned)(sid & 0xffff), ack ? 1 : 0);
        return;
    }
    if (origGJIMReceiptAdd)
        ((void (*)(id, SEL, unsigned char, unsigned int, unsigned long long, unsigned int, unsigned int, unsigned char))origGJIMReceiptAdd)(self, _cmd, st, sid, mid, mt, from, ack);
}

static void bh_gjim_receipt_sendrest(id self, SEL _cmd) {
    BHLog(@"[BHSecret] v32 secret sendrest entry cls=GJ sw=%d%d", BHSwitchEnabled(BHKeyReadReceipt) ? 1 : 0, BHSwitchEnabled(BHKeySecretViewAll) ? 1 : 0);
    if (origGJIMReceiptSendRest) ((void (*)(id, SEL))origGJIMReceiptSendRest)(self, _cmd);
}

// GJIMEngine -sendReceiptWithSessionType:sessionId:messageId:messageType:from:receivedAck:
static void bh_gjim_send_receipt(id self, SEL _cmd, unsigned char st, unsigned int sid, unsigned long long mid,
                                 unsigned int mt, unsigned int from, unsigned char ack) {
    BOOL on = bh_secret_on();
    BHLog(@"[BHSecret] v32 secret sendReceipt entry sessionHash=%04x ack=%d sw=%d%d",
          (unsigned)(sid & 0xffff), ack ? 1 : 0,
          BHSwitchEnabled(BHKeyReadReceipt) ? 1 : 0, BHSwitchEnabled(BHKeySecretViewAll) ? 1 : 0);
    if (on && bh_should_suppress((int)sid)) {
        BHLog(@"[BHSecret] v32 secret sendReceipt suppress sessionHash=%04x ack=%d", (unsigned)(sid & 0xffff), ack ? 1 : 0);
        return;
    }
    if (origGJIMSendReceipt)
        ((void (*)(id, SEL, unsigned char, unsigned int, unsigned long long, unsigned int, unsigned int, unsigned char))origGJIMSendReceipt)(self, _cmd, st, sid, mid, mt, from, ack);
}

#pragma mark - 安装/探针

static id bh_probe_instance(Class cls) {
    if (!cls) return nil;
    @try {
        if ([cls respondsToSelector:@selector(sharedInstance)])
            return ((id (*)(id, SEL))objc_msgSend)(cls, NSSelectorFromString(@"sharedInstance"));
    } @catch (__unused NSException *e) {}
    @try { return [[cls alloc] init]; } @catch (__unused NSException *e) {}
    return nil;
}

static void bh_probe_getter(const char *clsName, const char *selName) {
    Class cls = objc_getClass(clsName);
    SEL sel = NSSelectorFromString([NSString stringWithUTF8String:selName]);
    Method m = cls ? class_getInstanceMethod(cls, sel) : NULL;
    BHLog(@"[BHSecret] v32 secret probe %s.%s exists=%d enc=%s switches=read%d/all%d",
          clsName, selName, m ? 1 : 0, m ? method_getTypeEncoding(m) : "-",
          BHSwitchEnabled(BHKeyReadReceipt) ? 1 : 0, BHSwitchEnabled(BHKeySecretViewAll) ? 1 : 0);
    if (!m) return;
    id obj = bh_probe_instance(cls);
    if (!obj) { BHLog(@"[BHSecret] v32 secret probe value %s.%s = no-instance", clsName, selName); return; }
    @try {
        NSMethodSignature *sig = [NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(m)];
        NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
        [inv setTarget:obj];
        [inv setSelector:sel];
        [inv invoke];
        long long v = 0;
        [inv getReturnValue:&v];
        BHLog(@"[BHSecret] v32 secret probe value %s.%s = %lld", clsName, selName, v);
    } @catch (NSException *e) {
        BHLog(@"[BHSecret] v32 secret probe value %s.%s exception=%@", clsName, selName, e.reason);
    }
}

static void bh_probe_method(const char *clsName, const char *selName, BOOL isClass) {
    Class cls = objc_getClass(clsName);
    SEL sel = NSSelectorFromString([NSString stringWithUTF8String:selName]);
    Method m = cls ? (isClass ? class_getClassMethod(cls, sel) : class_getInstanceMethod(cls, sel)) : NULL;
    BHLog(@"[BHSecret] v32 secret probe-method %s.%s class=%d exists=%d enc=%s",
          clsName, selName, isClass ? 1 : 0, m ? 1 : 0, m ? method_getTypeEncoding(m) : "-");
}

static void bh_hook_instance(const char *clsName, const char *selName, IMP newImp, IMP *slot) {
    Class cls = objc_getClass(clsName);
    if (!cls) { BHLog(@"[BHSecret] v32 secret hook %s missing-class", clsName); return; }
    SEL sel = NSSelectorFromString([NSString stringWithUTF8String:selName]);
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) { BHLog(@"[BHSecret] v32 secret hook %s.%s missing", clsName, selName); return; }
    IMP old = method_setImplementation(m, newImp);
    if (slot) *slot = old;
    BHLog(@"[BHSecret] v32 secret hook %s.%s ok=1", clsName, selName);
}

static void bh_hook_class(const char *clsName, const char *selName, IMP newImp, IMP *slot) {
    Class cls = objc_getClass(clsName);
    if (!cls) { BHLog(@"[BHSecret] v32 secret hook %s missing-class", clsName); return; }
    SEL sel = NSSelectorFromString([NSString stringWithUTF8String:selName]);
    Method m = class_getClassMethod(cls, sel);
    if (!m) { BHLog(@"[BHSecret] v32 secret hook +%s.%s missing", clsName, selName); return; }
    IMP old = method_setImplementation(m, newImp);
    if (slot) *slot = old;
    BHLog(@"[BHSecret] v32 secret hook +%s.%s ok=1", clsName, selName);
}

void BHSecretProbeAll(void) {
    bh_probe_getter("BDVIPPrivilegeConfigModel", "is_global_view_secretly");
    bh_probe_getter("BDVIPPrivilegeConfigModel", "is_view_secretly");
    bh_probe_getter("BDVIPPrivilegeConfigModel", "is_traceless_access");
    bh_probe_getter("UserSetting", "is_global_view_secretly");
    bh_probe_getter("UserSetting", "is_traceless_access");
    bh_probe_getter("UserSettingModel", "is_traceless_access");
    bh_probe_getter("UserInformation", "is_global_view_secretly");
    bh_probe_getter("BDProfile", "is_traceless_access");
    bh_probe_method("GJIMEngine", "gji_sendReadedAckWithMessageId:sessionType:sessionId:messageType:from:completion:", YES);
    bh_probe_method("GJIMEngine", "gji_sendMessageWithContent:messageType:sessionType:sessionId:fromUserAvatar:fromUserName:fromUID:msgExtra:completion:", YES);
    bh_probe_method("GJIMMessageModel", "initWithPushPackage:", NO);
    bh_probe_method("_TtC5Blued27BDCallGuideConditionManager", "recordHomePageVisitWithUid:", NO);
    bh_probe_method("BDNewPrivacySettingViewController", "changeGlobalPeep:", NO);
    bh_probe_method("BDNewPrivacySettingViewController", "changeTracelessVisit:", NO);
    bh_probe_method("BDChatMessageReceiptManager", "addMessageReceiptWithSessionType:messageType:sessionId:messageId:from:receivedAck:type:", NO);
    bh_probe_method("BDChatMessageReceiptManager", "sendRestReceipts", NO);
    bh_probe_method("GJIMReceiptManager", "addMessageReceiptWithSessionType:sessionId:messageId:messageType:from:receivedAck:", NO);
    bh_probe_method("GJIMReceiptManager", "sendRestReceipts", NO);
    bh_probe_method("GJIMEngine", "sendReceiptWithSessionType:sessionId:messageId:messageType:from:receivedAck:", NO);
    bh_probe_method("PrivateChatReceipt", "readWithRequest:handler:", NO);
    BHLog(@"[BHSecret] v32 secret switch state read_receipt=%d secret_view_all=%d",
          BHSwitchEnabled(BHKeyReadReceipt) ? 1 : 0, BHSwitchEnabled(BHKeySecretViewAll) ? 1 : 0);
}

void BHSecretInstall(void) {
    if (gInstalled) return;
    gInstalled = YES;
    BHLog(@"[BHSecret] v32 secret install build=076ALBUMCITY56");
    BHSecretProbeAll();

    bh_hook_instance("BDVIPPrivilegeConfigModel", "is_global_view_secretly", (IMP)bh_vip_global, &origVipGlobal);
    bh_hook_instance("BDVIPPrivilegeConfigModel", "is_view_secretly", (IMP)bh_vip_view, &origVipView);
    bh_hook_instance("BDVIPPrivilegeConfigModel", "is_traceless_access", (IMP)bh_vip_traceless, &origVipTraceless);
    bh_hook_instance("UserSetting", "is_global_view_secretly", (IMP)bh_uset_global, &origUserSetGlobal);
    bh_hook_instance("UserSetting", "is_traceless_access", (IMP)bh_uset_traceless, &origUserSetTraceless);
    bh_hook_instance("UserSettingModel", "is_traceless_access", (IMP)bh_usetmodel_traceless, &origUserSetModelTraceless);
    bh_hook_instance("BDProfile", "is_traceless_access", (IMP)bh_profile_traceless, &origProfileTraceless);

    bh_hook_class("GJIMEngine", "gji_sendReadedAckWithMessageId:sessionType:sessionId:messageType:from:completion:", (IMP)bh_send_read_ack, &origSendReadAck);
    bh_hook_class("GJIMEngine", "gji_sendMessageWithContent:messageType:sessionType:sessionId:fromUserAvatar:fromUserName:fromUID:msgExtra:completion:", (IMP)bh_send_message, &origSendMessage);
    bh_hook_instance("GJIMMessageModel", "initWithPushPackage:", (IMP)bh_init_push, &origInitPush);
    bh_hook_instance("_TtC5Blued27BDCallGuideConditionManager", "recordHomePageVisitWithUid:", (IMP)bh_record_home_visit, &origRecordHomeVisit);

    // 076ALBUMCITY56：已读回执旁路出口（队列 + 直发），同一状态机抑制
    bh_hook_instance("BDChatMessageReceiptManager", "addMessageReceiptWithSessionType:messageType:sessionId:messageId:from:receivedAck:type:", (IMP)bh_bd_receipt_add, &origBDReceiptAdd);
    bh_hook_instance("BDChatMessageReceiptManager", "sendRestReceipts", (IMP)bh_bd_receipt_sendrest, &origBDReceiptSendRest);
    bh_hook_instance("GJIMReceiptManager", "addMessageReceiptWithSessionType:sessionId:messageId:messageType:from:receivedAck:", (IMP)bh_gjim_receipt_add, &origGJIMReceiptAdd);
    bh_hook_instance("GJIMReceiptManager", "sendRestReceipts", (IMP)bh_gjim_receipt_sendrest, &origGJIMReceiptSendRest);
    bh_hook_instance("GJIMEngine", "sendReceiptWithSessionType:sessionId:messageId:messageType:from:receivedAck:", (IMP)bh_gjim_send_receipt, &origGJIMSendReceipt);
    BHLog(@"[BHSecret] v32 secret install done hooks=15");
}

void BHSecretOnToggle(NSString *key) {
    if (![key isEqualToString:BHKeyReadReceipt] && ![key isEqualToString:BHKeySecretViewAll]) return;
    BOOL r = BHSwitchEnabled(BHKeyReadReceipt);
    BOOL a = BHSwitchEnabled(BHKeySecretViewAll);
    BHLog(@"[BHSecret] v32 secret toggle key=%@ read_receipt=%d secret_view_all=%d",
          [key isEqualToString:BHKeyReadReceipt] ? @"read_receipt" : @"secret_view_all", r ? 1 : 0, a ? 1 : 0);
    // 开关变化即重置会话状态（重新开始抑制）
    [gSelfSend removeAllObjects];
    [gIncoming removeAllObjects];
    gGlobalSelfSend = 0;
    gGlobalIncoming = 0;
    if (gForcedLogged) [gForcedLogged removeAllObjects];
    BHLog(@"[BHSecret] v32 secret state reset (suppress=%d)", (r || a) ? 1 : 0);
    BHSecretProbeAll();
}
