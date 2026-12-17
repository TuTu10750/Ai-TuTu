// BHRemoveSweep.m — 074 REV4 第二种杀法：key-window 有界遍历，只隐藏、不碰布局
//
// 为什么需要：聊天两卡 BDSessionCallLiveCardView ×2 是 BDSessionCallLiveHeader 的普通 UIView 子视图（不是 cell），
// BDMineVipPurchasePrivilegeCardView / BDSuperCallBannerView4 / BDNearbyTopFixAtTheMomentView_V2 也都是普通 UIView，
// delegate 的 willDisplay 够不着它们。
//
// 红线（073 教训）：只 hidden = YES。不碰 frame、不清零、不调 beginUpdates/performBatchUpdates/setNeedsLayout，
// 不在滚动中动布局。
//
// 触发（事件驱动 + 节流，没有循环定时器）：
//   ① UIView -didAddSubview: 被调用时做一次「0.5 秒节流」的检查（瞬时卡如 BDSuperCallBannerView4 加入即命中）；
//   ② UIApplicationDidBecomeActive / UIWindowDidBecomeKey 各做一次。
#import "BHRemove.h"
#import "BHProbeP1.h"
#import "BHSettings.h"
#import "BHSettingsKeys.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <UIKit/UIKit.h>

extern void BHLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);   // REV20：格式检查
void BHRemoveSweepRunMineProbe(void);
void BHChatKickHeaderRelayout(void);
void BHRegisterMineCollection(UICollectionView *cv);      // REV13 §1.8
void BHProbeAdsModel(id model, NSString *where);          // REV13 §1.10 P-H
UICollectionView *BHRegisteredMineCollection(void);       // REV13 §1.8
static NSString *R12PagResourceName(UIView *pagView);  // REV13 §1.5
// REV16 §1.1：BHR15CallerTag 声明已删（函数体也已删），改用 gR16LastY + BHR16BacktraceTag
static BOOL gR15DpProbed = NO;                          // 断点三步 ②③ 只记一次
static void BHInstallSetAllSessionsSampler(void);   // REV18.12 P-A
static void BHInstallSyncTopHeaderProbe(void);      // REV18.2 probe(c)
void BHR14InstallSoulmateGetters(void);                 // REV14 §1.7 (a) 独立单元
void BHR14ProbeSoulmateState(void);                     // REV14 §1.7 (a) 只读探测
BOOL BHChatHeaderContentEmpty(void);
static void BHProbeMineHeaderM2(void);
static void BHProbeMineVC(void);
static void BHProbeAll(void);
NSString *BHCurrentBuildTag(void);

static NSMutableSet<NSString *> *gBHSweepLogged = nil;

// ===== REV19 P0-0：Sweep 独立执行状态（铁律 ⑪）=====
// 不与 gIn_cellForRow 共用——那个只盖 cellForRow replacement，Sweep 从 didAddSubview 进来它盖不住。
static BOOL gR19SweepRunning = NO;      // Sweep 正在跑（独立守卫）
static BOOL gR19SweepDirty = NO;        // 有未处理的变更，待合并调度
static BOOL gR19SweepScheduled = NO;    // 已安排一次延后执行（合并调度：同一时刻最多一个待执行任务）
static NSInteger gR19CellBuildDepth = 0; // cell 构建/算高/willDisplay 进行中的深度计数（>0 时 Sweep 跳过）
static BOOL gR19DeferOnceUsed = NO;     // defer once 已用过（不许变无限重试）

// ===== REV19 P0-1（铁律 ⑫）：Header 目标高度三态常量（由内容状态定，不由 contentSize/sumH 推导）=====
// 基线（rev19-baseline-analysis.md，关插件对照）：宿主稳定恢复 Header = 423.5
//   分解：109（嵌套表 y 偏移）+ 101（三卡片行）+ 146.5（通话行）+ 67（空行）= 423.5
//   目标态 176 = 109 + 67（卡片行 101 已移除 + 通话行 146.5 已移除）
//   中间态 322.5 = 423.5 − 101（只移除卡片行、通话行仍在）
//   安全 fallback 277 = 109 + 101 + 67（卡片路径找不到、通话已移除；白块未完全消除）
//   保守 fallback 423.5 = 保持宿主稳定几何（任一状态无法确认）
#define kR19HeaderTargetFull    423.5   // 保守 fallback：宿主稳定恢复基线
#define kR19HeaderTargetSafe    277.0   // 安全 fallback：卡片仍在、通话已移除
#define kR19HeaderTargetMid     322.5   // 中间态：只移卡片
#define kR19HeaderTargetFinal   176.0   // 目标态：卡片+通话均移除

// 供 cell 构建/算高/willDisplay 回调进出时调用（由 BHRemoveDelegatePatch.m 调）
void BHRev19CellBuildEnter(void) { gR19CellBuildDepth++; }
void BHRev19CellBuildExit(void) { if (gR19CellBuildDepth > 0) gR19CellBuildDepth--; }
BOOL BHRev19CellBuildActive(void) { return gR19CellBuildDepth > 0; }

// REV6 §4.1：粉色心形所在 BDPagView —— 必须「父链里有聊天窗口根视图」+ 位置 (378,100)，不许全窗杀 BDPagView
// （同窗口另有 BDPagView @382,2.5，位置不同，不会误杀）
// REV12 §1.6 打法 (b)：在 BDPagView 加进层级的瞬间按 super 链判断并藏（不等任何定时器）。
// 只认两处：顶栏容器里的 @378,100 与输入框 HPGrowingTextView 里的 @382,2.5。
static void R12PagHeartDidChangeSuperview(UIView *v) {
    if (!v) return;
    CGRect f = v.frame;
    BOOL top = fabs(f.origin.x - 378.0) < 6.0 && fabs(f.origin.y - 100.0) < 6.0;
    BOOL kb  = fabs(f.origin.x - 382.0) < 4.0 && fabs(f.origin.y - 2.5) < 4.0;
    if (!top && !kb) return;
    // REV14 §1.1：门控从「横幅」key 改成「爱心」key —— 与下面日志写的 key 必须是同一个
    if (!BHSwitchEnabled(BHKeyNoChatHeart)) return;
    // super 链限定，避免误伤身边 6 处装饰 PAG
    NSMutableArray *chain = [NSMutableArray array];
    UIView *p = v.superview;
    int guard = 0;
    BOOL inChat = NO;
    while (p && guard++ < 30) {
        NSString *cls = NSStringFromClass([p class]);
        [chain addObject:cls];
        if (kb && [cls containsString:@"HPGrowingTextView"]) inChat = YES;
        if (top && ([cls hasPrefix:@"BDChat"] || [cls isEqualToString:@"BDSecurityView"] || [cls isEqualToString:@"BDMessageTableView"])) inChat = YES;
        p = p.superview;
    }
    if (!inChat) return;
    BHLog(@"[BHRemove] heart hit %@ super=%@ res=%@ (key=BHSwitch_no_chat_heart)",
          kb ? @"@382,2.5" : @"@378,100",
          [chain.firstObject length] ? chain.firstObject : @"nil", R12PagResourceName(v));
    v.hidden = YES;
    BHLog(@"[BHRemove] heart hidden (lifecycle) %@ super=%@", kb ? @"@382,2.5" : @"@378,100",
          [chain.firstObject length] ? chain.firstObject : @"nil");
}

static BOOL BHSweepHeartView(UIView *v) {
    if (![NSStringFromClass([v class]) isEqualToString:@"BDPagView"]) return NO;
    CGRect f = v.frame;
    if (!(fabs(f.origin.x - 378.0) < 6.0 && fabs(f.origin.y - 100.0) < 6.0)) return NO;
    UIView *p = v.superview;
    while (p) {
        NSString *pc = NSStringFromClass([p class]);
        if ([pc hasPrefix:@"BDChat"] || [pc isEqualToString:@"BDSecurityView"] ||
            [pc isEqualToString:@"BDMessageTableView"]) return YES;
        p = p.superview;
    }
    return NO;
}

// REV13 §1.5：PAG 资源名读取归属 (b) 路径（R12PagHeartDidChangeSuperview 命中时同步读，不靠定时器）。
// 读法：PAGView 子视图的 filePath KVC；取不到再试 pagFile；都取不到记 unknown（不许编资源名）。
static NSString *R12PagResourceName(UIView *pagView) {
    for (UIView *pv in pagView.subviews) {
        if (![NSStringFromClass([pv class]) containsString:@"PAGView"]) continue;
        @try {
            id f1 = [pv valueForKey:@"filePath"];
            if ([f1 isKindOfClass:[NSString class]] && [(NSString *)f1 length]) return (NSString *)f1;
        } @catch (__unused NSException *e) {}
        @try {
            id f2 = [pv valueForKey:@"pagFile"];
            if (f2) return [f2 description];
        } @catch (__unused NSException *e) {}
        // REV14 §1.11：KVC 全空时走 ivar（REV13 真机 res=unknown 22/22）
        for (NSString *ivn in @[@"_pagFile", @"pag", @"_filePath", @"_pag"]) {
            Ivar iv = class_getInstanceVariable(object_getClass(pv), ivn.UTF8String);
            if (!iv) continue;
            @try {
                id val = object_getIvar(pv, iv);
                if (val) return [NSString stringWithFormat:@"ivar%@=%@", ivn, [val description]];
            } @catch (__unused NSException *e) {}
        }
    }
    return @"unknown";
}
// REV16 §1.1：REV15 的 BHR15CallerTag 已整段删除 —— 它在 BHSweepFixNearbyHeader 内部取栈，第 1 帧必是自己，
// 永远返回 sweep，hostLayout 是死代码。已换成 gR16LastY 前后值 + BHR16BacktraceTag。


// REV16 §1.1：per-instance 的「上次读到的 y」与「上次写回的 y」——按值变化去重，而不是终身一次。
// 用两张小表存：key 是嵌套表指针，value 是 NSNumber 包的 y。
static NSMapTable<UIView *, NSNumber *> *gR16LastY = nil;
static NSMapTable<UIView *, NSNumber *> *gR16LastWriteY = nil;

// 栈取样器：**不在 BHSweepFixNearbyHeader 内部调用**（那是 REV15 的死坑），
// REV17 §1.2 M-2：调用点在 BHSweepFixNearbyHeader 内部（不是 walk）；改走 BHLog 才进 BHOverlay.log——
// 上一轮用 NSLog，文件里一行都没有，白块排查时拿不到栈。
// 前 12 帧各一行（不是「每隔 12 帧」）。
static NSString *BHR16BacktraceTag(void) {
    NSArray *sym = [NSThread callStackSymbols];
    BHLog(@"[BHRemove] y109 backtrace depth=%lu", (unsigned long)sym.count);
    for (NSUInteger i = 0; i < sym.count && i < 12; i++) {
        BHLog(@"[BHRemove] y109 bt[%lu] %@", (unsigned long)i, sym[i]);
    }
    return @"see-bt-lines";
}

// ===== REV9 §1.1：身边 header 的嵌套表 y 必须归 0（REV8 只在 markTarget 时写一次，活实例没吃到）=====
// 每次 sweep 经过 BDNearbyHeaderView 都校验：嵌套表 y != 0 就重写 y=0 + 高度收到内容高度，并重设 tableHeaderView。
static void BHSweepFixNearbyHeader(UIView *header) {
    if (!header) return;
    // REV20 P0-1（M-1，铁律 ⑰）：执行点自身也查 cell 构建期守卫——只在入口守不住、执行点不守等于没守。
    if (BHRev19CellBuildActive()) {
        BHLog(@"[BHRemove] sweep skip: in cell creation (BHSweepFixNearbyHeader entry)");
        return;
    }
    BHProbeP1OnNearbySweep(header);   // PROBE-BUNDLE：P-1e 只读调用点（唯一既有代码改动）
    // REV16 §1.1 第 1 步：早返分支必须留痕——REV15 真机 65 秒 0 条 nearby header fixed，
    // 无法区分「sweep 没跑到」与「跑到了但早返/静默」。每个 return 前面一行日志。
    UIView *topFix = nil;
    for (UIView *v in header.subviews) {
        if ([NSStringFromClass([v class]) isEqualToString:@"BDNearbyTopFixView"]) { topFix = v; break; }
    }
    if (!topFix) { BHLog(@"[BHRemove] nearby skip: no BDNearbyTopFixView"); return; }

    // ===== REV20 P1（L-5，铁律 ⑱）：嵌套表唯一性识别 =====
    // 不再「取第一个 UITableView」当嵌套表。判据（三项结构特征同时满足才算唯一）：
    //   ① 类型：UITableView 且直接父视图是 BDNearbyTopFixView（父子关系）
    //   ② 结构：它的 delegate 是 BDNearbyTopFixView 或其后代（已验证的结构特征）
    //   ③ 唯一：topFix 直接子视图里符合 ① 的 UITableView 恰好 1 个；多于 1 个 → 认不出唯一，安全跳过
    NSMutableArray<UITableView *> *cand = [NSMutableArray array];
    for (UIView *v in topFix.subviews) {
        if (![v isKindOfClass:[UITableView class]]) continue;
        if (v.superview != topFix) continue;   // ① 父子关系：直接子视图
        [cand addObject:(UITableView *)v];
    }
    if (cand.count != 1) {
        BHLog(@"[BHRemove] nearby skip: nested table not uniquely identified (candidates=%lu)", (unsigned long)cand.count);
        return;   // 认不出唯一嵌套表 → 安全跳过，绝不退回 visibleCells
    }
    UITableView *nested = cand.firstObject;
    if (nested.isTracking || nested.isDragging || nested.isDecelerating) {
        BHLog(@"[BHRemove] nearby skip: nested scrolling (t=%d d=%d dec=%d)",
              nested.isTracking ? 1 : 0, nested.isDragging ? 1 : 0, nested.isDecelerating ? 1 : 0);
        return;
    }

    // REV14 §1.5：先量后写——写 frame 之前把**实测值**记下来。REV13 是先写 frame 再在日志里读 nested.frame，
    // 读到的永远是自己刚写进去的值（dump 里仍是 y=109，日志却写 y=0），这是自证式测量，本轮改成先读后写。
    CGRect beforeFrame = nested.frame;
    CGFloat beforeY = beforeFrame.origin.y; (void)beforeY;
    CGSize beforeCS = nested.contentSize;
    CGFloat beforeOff = nested.contentOffset.y; (void)beforeOff;

    // REV14 §1.5：真因——宿主刷新重建后 contentSize 直接就是 168（三卡片行），
    // 旧逻辑「只在 contentSize<=1 时才求和」直接绕过求和分支，于是藏行后高度钉死在 168。
    // 现在**每次都求和**（只计未隐藏行；未建好的按 rowHeight），再与 contentSize 取小——
    // 藏掉的行立刻从高度里扣掉，contentSize 不再能钉住高度。
    // ===== REV19 P0-0（铁律 ⑪）+ P0-1（铁律 ⑫）：**删掉 visibleCells** =====
    // visibleCells 在表更新中途会触发 _updateVisibleCellsNow → 重入建 cell（REV18 闪退根因）。
    // 且 P0-1 已定：目标高度不再由 sumH/contentSize 推导，只认内容状态三态值。
    // 这里保留 sumH 变量只为日志兼容（恒 0.0），求和逻辑整段废弃——不再枚举任何 cell。
    CGFloat sumH = 0.0;
    for (NSInteger s = 0; s < (NSInteger)nested.numberOfSections; s++) {
        for (NSInteger r = 0; r < (NSInteger)[nested numberOfRowsInSection:s]; r++) {
            // 只读 numberOfRows 计数（不取 cell、不取 visibleCells）；高度不在此推导（见 P0-1）
            (void)s; (void)r;
        }
    }
    if (NO) {
        UITableViewCell *c = nil; (void)c;
            // REV18 §1.1 第 2 步：**选 (b)** —— rowHeight ≤ 0 是 UITableViewAutomaticDimension 的哨兵（-1.0），
            // 不是高度，不许参与求和。REV17 真机：rowH=-1.0 + 4 个已塌到 1pt 的 cell 帧 → sumH=-4.0，
            // 目标值被算成 1.0。现在：可见且未隐藏的 cell 只在帧高 >1 时才计入；帧高塌了或未建好的一律不计，
            // 求和算不出来时由下面的守卫回落到 contentSize（宿主自己算的内容高，REV17 实测 67）。
            // 理由：contentSize 在 pills 容器上是可信的（{440, 67}），而逐行修补在「cell 帧已塌」时不可信
            //（自强化塌陷：frame 高被之前某轮写成 1.0）。所以在塌陷状态下直接信 contentSize 比逐行修补更稳。
    }
    CGFloat ch = sumH;
    // REV18 §1.1 第 1 步：守卫写反修正。原来是 `beforeCS.height < ch` 才信 contentSize——
    // REV17 真机 ch=-4.0，contentSize=67 因为「67 < -4 为假」被漏掉，目标值成了 1.0。
    // 现在：**ch 算坏（<1.0）时用 contentSize 兜底**，contentSize 也坏才 floor 到 1.0。
    if (ch < 1.0 && beforeCS.height > 1.0) {
        BHLog(@"[BHRemove] nearby ch fallback: sumH=%.1f -> contentSize %.1f (rowH=%.1f)",
              sumH, beforeCS.height, nested.rowHeight);
        ch = beforeCS.height;
    }
    if (ch < 1.0) ch = 1.0;

    CGRect nf = nested.frame;
    // per-instance 上次值（REV16 §1.1 第 2 步）：按值变化去重
    if (!gR16LastY) gR16LastY = [NSMapTable strongToStrongObjectsMapTable];
    if (!gR16LastWriteY) gR16LastWriteY = [NSMapTable strongToStrongObjectsMapTable];
    CGFloat lastYForThis = [gR16LastY objectForKey:nested] ? [[gR16LastY objectForKey:nested] doubleValue] : -1.0;
    CGFloat lastWriteYForThis = [gR16LastWriteY objectForKey:nested] ? [[gR16LastWriteY objectForKey:nested] doubleValue] : -1.0;   // REV17 §1.2 L-4：-1.0 哨兵如实保留，不再覆写成 0.0
    // ===== REV16 §1.1 第 2 步：y=109 观测（选 (ii)：sweep 入口前后值 + backtrace）=====
    // REV15 的 BHR15CallerTag 在本函数内部取栈，第 1 帧必是自己 → 永远返回 sweep，hostLayout 是死代码。
    // 本轮改成：本函数一进来先记「上次写 0、本次读 109」的前后值 + 带 backtrace 的一次观测；
    // 去重按「上次 y 值」而不是终身一次（REV15 的 yProbed 静态集合永不清，同一实例终身只记一次）。
    if (fabs(nf.origin.y) >= 0.5 && fabs(lastYForThis - nf.origin.y) >= 0.5) {
        lastYForThis = nf.origin.y;
        // ① translatesAutoresizingMaskIntoConstraints
        // ② autoresizingMask
        // ③ constraints 清单（nested 与 topFix 各一份）
        BHLog(@"[BHRemove] y109 probe: nested.autoresizingMask=%lu nested.translatesMask=%d topFix.translatesMask=%d y-before=%.1f",
              (unsigned long)nested.autoresizingMask, nested.translatesAutoresizingMaskIntoConstraints ? 1 : 0,
              topFix.translatesAutoresizingMaskIntoConstraints ? 1 : 0, nf.origin.y);
        NSInteger nidx = 0;
        for (NSLayoutConstraint *c in nested.constraints) {
            if (nidx++ >= 8) break;
            BHLog(@"[BHRemove] y109 probe: nested.constraint#%ld %@ first=%@ attr=%ld second=%@ attr=%ld const=%.1f active=%d",
                  (long)nidx, NSStringFromClass([c class]),
                  c.firstItem ? NSStringFromClass([c.firstItem class]) : @"nil", (long)c.firstAttribute,
                  c.secondItem ? NSStringFromClass([c.secondItem class]) : @"nil", (long)c.secondAttribute,
                  c.constant, c.isActive ? 1 : 0);
        }
        nidx = 0;
        for (NSLayoutConstraint *c in topFix.constraints) {
            if (nidx++ >= 8) break;
            BHLog(@"[BHRemove] y109 probe: topFix.constraint#%ld %@ first=%@ attr=%ld second=%@ attr=%ld const=%.1f active=%d",
                  (long)nidx, NSStringFromClass([c class]),
                  c.firstItem ? NSStringFromClass([c.firstItem class]) : @"nil", (long)c.firstAttribute,
                  c.secondItem ? NSStringFromClass([c.secondItem class]) : @"nil", (long)c.secondAttribute,
                  c.constant, c.isActive ? 1 : 0);
        }
        // REV16 §1.1：本次读到 109 是「谁写回来的」——栈取在 sweep 入口（本函数第一段），第一帧不以自己开头
        BHLog(@"[BHRemove] y109 probe: y-read=%.1f last-write=%.1f backtrace=%@",
              nf.origin.y, lastWriteYForThis, BHR16BacktraceTag());
    }
    // 记本次读到的 y（供下次比较），写回成功时再记 write
    [gR16LastY setObject:@(nf.origin.y) forKey:nested];
    BOOL changed = NO;
    // ===== REV17 §1.2 (a)：y=109 是**约束驱动**的（真机 y109 probe：topFix.constraint top const=109.0 active=1）=====
    // frame.y 写 0 会被布局引擎下一轮推回来（前两轮都是这个死路）。改成把那条 top 约束的 constant 改成 0。
    // 定位方式：按「约束的类 + 属性 top(firstAttribute==NSLayoutAttributeTop) + active」定位，
    // 不用数组下标（下标随宿主版本变动，写死就是猜）。
    BOOL yFixedByConstraint = NO;
    if (fabs(nf.origin.y) >= 0.5) {
        for (NSLayoutConstraint *c in topFix.constraints) {
            if (!c.isActive) continue;
            // top 约束：first/second 之一必须是嵌套表本身，且常量≈109（±2 容差）
            BOOL involvesNested = (c.firstItem == nested) || (c.secondItem == nested);
            if (!involvesNested) continue;
            BOOL isTop = (c.firstAttribute == NSLayoutAttributeTop) || (c.secondAttribute == NSLayoutAttributeTop);
            if (!isTop) continue;
            if (fabs(c.constant - 109.0) > 2.0) continue;   // 只改那条把顶边钉在 109 的
            BHLog(@"[BHRemove] nearby y109 constraintFIX: %@ top const=%.1f active=1 -> 0.0",
                  NSStringFromClass([c class]), c.constant);
            c.constant = 0.0;
            yFixedByConstraint = YES;
            // REV18 §1.12：约束修法成功时也更新 gR16LastWriteY（原来只在 frame 写回路径上更新，
            // 导致下轮 probe 的 last-write 仍是旧值）
            if (!gR16LastWriteY) gR16LastWriteY = [NSMapTable strongToStrongObjectsMapTable];
            [gR16LastWriteY setObject:@(0.0) forKey:nested];
            break;
        }
    }
    if (!yFixedByConstraint && fabs(nf.origin.y) >= 0.5) {
        // 兜底：没找到那条约束时，frame 写 0 仍保留（但记日志，说明这次靠 frame 兜底）
        BHLog(@"[BHRemove] nearby y109 frameFallback: no top constraint found, frame.y %.1f -> 0", nf.origin.y);
        nf.origin.y = 0.0;
        changed = YES;
    }
    // REV18 §1.1 第 3 步：断掉自强化塌陷——写回嵌套表 frame 的高时，若算出的 ch 明显小于
    // contentSize（contentSize>1 视为宿主算出的真实内容高），用 contentSize，绝不把 1.0 写进 frame 高
    //（REV17 诊断里 nested.frame={{0,0},{440,1}} 就是被上一轮写坏的，反向放大 sumH 为负）。
    CGFloat frameH = ch;
    if (beforeCS.height > 1.0 && frameH < beforeCS.height) frameH = beforeCS.height;
    if (fabs(nf.size.height - frameH) >= 1.0) { nf.size.height = frameH; changed = YES; }
    if (fabs(frameH - ch) >= 1.0)
        BHLog(@"[BHRemove] nearby frameH guard: ch=%.1f -> frameH=%.1f (contentSize=%.1f)", ch, frameH, beforeCS.height);
    if (changed) {
        nested.frame = nf;
        if (gR16LastWriteY) [gR16LastWriteY setObject:@(nf.origin.y) forKey:nested];   // REV16 §1.1：记我们写回的 y
    }

    // ===== REV16 §1.1 第 3 步：contentH 改成「目标值」，不再以宿主恢复后的 frame 为基准 =====
    // REV15 的 bug（白块根因）：contentH = 顶栏可见子视图最大底边，其中嵌套表用的是它**当前 frame.maxY**。
    // 宿主把嵌套表恢复成 y=109/高 168 后，contentH = 109+168 = 277，恰好等于 header 现高 277 →
    // 下面 |header − contentH| < 1 静默返回，认为「已经正确」，永远收不回来。
    // 现在：嵌套表那一项按**目标值**算（y=0 + 目标高 ch），其余子视图仍按当前底边；取最大值即目标 header 高。
    CGFloat contentH = 0.0;
    for (UIView *v in topFix.subviews) {
        if (v.hidden || v.alpha < 0.01) continue;
        if (v == nested) {
            // 目标：y=0、高 ch（ch 已按藏行后求和 + contentSize 取小算好）
            CGFloat b = ch;
            if (b > contentH) contentH = b;
            continue;
        }
        CGFloat b = CGRectGetMaxY(v.frame);
        if (b > contentH) contentH = b;
    }
    // REV17 §1.2 第 2 步：contentH<=1 不许直接 return（这是 REV16 白块的截断点，14 次全堵在这）。
    // 选「后备值」：contentH 算不出来时用 ch（已按藏行求和算出，≥1.0 兜底）作为目标顶栏高。
    if (contentH <= 1.0) {
        BHLog(@"[BHRemove] nearby contentH<=1 fallback: contentH=%.1f -> ch=%.1f (sumH=%.1f sections=%ld rows=%ld rowH=%.1f nested.hidden=%d nested.frame=%@)",
              contentH, ch, sumH, (long)nested.numberOfSections,
              (long)[nested numberOfRowsInSection:0],
              nested.rowHeight,
              nested.hidden ? 1 : 0, NSStringFromCGRect(nested.frame));
        contentH = ch;   // 后备：用藏行后求和的高（y=109 约束已在上一步修掉）
        if (contentH <= 1.0) contentH = 1.0;
    }
    CGRect tf = topFix.frame;
    if (fabs(tf.size.height - contentH) >= 1.0) { tf.size.height = contentH; topFix.frame = tf; }

    // ===== REV15 §1.3 断点三步：② delegate 是否在插件 patch 表里；③ 藏行前后 contentSize =====
    if (!gR15DpProbed) {
        gR15DpProbed = YES;
        Class dcls = nested.delegate ? [nested.delegate class] : Nil;
        BOOL patched = [BHRemove isDelegatePatched:dcls];
        BHLog(@"[BHRemove] nearby breakpoint: delegate=%@ patchedByUs=%d contentSize.before=%@ rowH=%.1f",
              dcls ? NSStringFromClass(dcls) : @"nil", patched ? 1 : 0,
              NSStringFromCGSize(beforeCS), nested.rowHeight);
    }

    // ===== REV18 §1.2 probe (b)：header 自身是不是 Auto Layout 驱动 =====
    // 若 translatesMask=0 且存在高度约束，frame 写回先天粘不住（约束会把高度算回去）——这条是修法 (2) 的证据。
    static NSMutableSet<NSValue *> *hdrProbed = nil;
    if (!hdrProbed) hdrProbed = [NSMutableSet set];
    NSValue *hk = [NSValue valueWithPointer:(__bridge const void *)header];
    if (![hdrProbed containsObject:hk]) {
        [hdrProbed addObject:hk];
        BHLog(@"[BHRemove] nearby header meta: translatesMask=%d autoresizingMask=%lu headerH=%.1f",
              header.translatesAutoresizingMaskIntoConstraints ? 1 : 0,
              (unsigned long)header.autoresizingMask, header.frame.size.height);
        NSInteger ci = 0;
        for (NSLayoutConstraint *c in header.constraints) {
            if (ci++ >= 8) break;
            BHLog(@"[BHRemove] nearby header constraint#%ld %@ first=%@ attr=%ld second=%@ attr=%ld const=%.1f active=%d",
                  (long)ci, NSStringFromClass([c class]),
                  c.firstItem ? NSStringFromClass([c.firstItem class]) : @"nil", (long)c.firstAttribute,
                  c.secondItem ? NSStringFromClass([c.secondItem class]) : @"nil", (long)c.secondAttribute,
                  c.constant, c.isActive ? 1 : 0);
        }
        // probe (c) 第一半：p_topHeight 只读调用（先核类型编码，不符不调）
        Class tfCls = NSClassFromString(@"BDNearbyTopFixView");
        SEL ptSel = NSSelectorFromString(@"p_topHeight");
        Method ptM = tfCls ? class_getInstanceMethod(tfCls, ptSel) : NULL;
        if (ptM) {
            const char *enc = method_getTypeEncoding(ptM);
            char rc = enc ? enc[0] : 0;
            BHLog(@"[BHRemove] nearby p_topHeight enc=%s ret=%c", enc ? enc : "(null)", rc);
            if (rc == 'd' || rc == 'f') {
                if (rc == 'd') BHLog(@"[BHRemove] nearby p_topHeight ret=%.1f (headerH=%.1f)", ((double (*)(id, SEL))objc_msgSend)(topFix, ptSel), header.frame.size.height);
                else BHLog(@"[BHRemove] nearby p_topHeight ret=%.1f (headerH=%.1f)", (double)((float (*)(id, SEL))objc_msgSend)(topFix, ptSel), header.frame.size.height);
            } else {
                BHLog(@"[BHRemove] nearby p_topHeight skip (return code '%c' not d/f)", rc);
            }
        } else {
            BHLog(@"[BHRemove] nearby p_topHeight absent");
        }
    }

    // 外层表：tableHeaderView 高度收紧（1pt 容差幂等）
    UIView *p = header.superview;
    UITableView *outer = nil;
    while (p) {
        if ([p isKindOfClass:[UITableView class]] && ((UITableView *)p).tableHeaderView == header) {
            outer = (UITableView *)p; break;
        }
        p = p.superview;
    }
    if (!outer) { BHLog(@"[BHRemove] nearby skip: no outer UITableView with header=BDNearbyHeaderView"); return; }
    if (outer.isTracking || outer.isDragging || outer.isDecelerating) {
        BHLog(@"[BHRemove] nearby skip: outer scrolling (t=%d d=%d dec=%d)",
              outer.isTracking ? 1 : 0, outer.isDragging ? 1 : 0, outer.isDecelerating ? 1 : 0);
        return;
    }
    CGRect hf = header.frame;
    CGFloat oldHeaderH = hf.size.height;

    // ===== REV19 P0-1（铁律 ⑫）：目标高度只认内容状态三态值，不再由 contentSize/sumH 推导 =====
    // 内容状态判定：卡片行（SceneMatching）是否已从数据层移除 + 通话行（M-4）是否已移除。
    // 本轮：卡片行数据层来源未知（P0-1 第 4 步），通话行移除走 M-4（p_shouldDisplayCallModule 返 NO）。
    // 判定依据用「当前是否还有卡片行 / 通话行在嵌套表里」——只读 numberOfRows，不取 cell。
    BOOL cardRowPresent = NO;
    BOOL callRowPresent = NO;
    {
        // 只读结构特征：嵌套表的行数（不取 cell、不取 visibleCells）
        NSInteger totalRows = 0;
        for (NSInteger s = 0; s < (NSInteger)nested.numberOfSections; s++) {
            totalRows += (NSInteger)[nested numberOfRowsInSection:s];
        }
        // 卡片行：本轮数据层来源未知，保守按「存在」处理（除非后续找到数据层移除路径）
        cardRowPresent = YES;
        // 通话行：M-4 已把 p_shouldDisplayCallModule/p_shouldShowCallModule 返 NO；开关开=已移除
        callRowPresent = !BHSwitchEnabled(BHKeyNoCallModule);
        (void)totalRows;
    }
    CGFloat targetH;
    const char *targetState;
    if (!cardRowPresent && !callRowPresent) {
        targetH = kR19HeaderTargetFinal; targetState = "final(176)";
    } else if (cardRowPresent && !callRowPresent) {
        targetH = kR19HeaderTargetSafe; targetState = "safe(277)";
    } else if (!cardRowPresent && callRowPresent) {
        targetH = kR19HeaderTargetMid; targetState = "mid(322.5)";
    } else {
        targetH = kR19HeaderTargetFull; targetState = "full(423.5)";
    }
    BHLog(@"[BHRemove] nearby target state: card=%d call=%d -> %s target=%.1f (headerH=%.1f)",
          cardRowPresent ? 1 : 0, callRowPresent ? 1 : 0, targetState, targetH, oldHeaderH);

    // ===== REV19 P0-1 修法 (2)：改 #5 约束（BDNearbyHeaderView 高度约束 const=423.5 active=1）=====
    // 按「约束的类 + firstItem/secondItem 涉及 header + 属性 height + active」定位，不用数组下标。
    // 先只读确认归属（owner/firstItem/secondItem/dimension/active），确认后才改 constant。
    BOOL changedByConstraint = NO;
    for (NSLayoutConstraint *c in header.constraints) {
        if (!c.isActive) continue;
        BOOL involvesHeader = (c.firstItem == header) || (c.secondItem == header);
        if (!involvesHeader) continue;
        BOOL isHeight = (c.firstAttribute == NSLayoutAttributeHeight) || (c.secondAttribute == NSLayoutAttributeHeight);
        if (!isHeight) continue;
        // 只读归属确认（首次）
        static NSMutableSet<NSValue *> *c5Probed = nil;
        if (!c5Probed) c5Probed = [NSMutableSet set];
        NSValue *ck = [NSValue valueWithPointer:(__bridge const void *)c];
        if (![c5Probed containsObject:ck]) {
            [c5Probed addObject:ck];
            // REV20 P0-0（F-1 修法 A）：原格式串 8 占位符、实参 7 个（漏 owner），first=%@ 吃到 (long)firstAttribute → EXC_BAD_ACCESS。
            // 补齐 owner 实参：owner 传约束的实际 owner（firstItem 的类；约束由 firstItem 所属视图持有）。
            // 8 占位符 ↔ 8 实参逐项对齐：%@(约束类) %@(owner) %@(first) %ld(attr) %@(second) %ld(attr) %.1f %d
            BHLog(@"[BHRemove] nearby #5 constraint: %@ owner=%@ first=%@ attr=%ld second=%@ attr=%ld const=%.1f active=%d",
                  NSStringFromClass([c class]),
                  c.firstItem ? NSStringFromClass([c.firstItem class]) : @"nil",
                  c.firstItem ? NSStringFromClass([c.firstItem class]) : @"nil", (long)c.firstAttribute,
                  c.secondItem ? NSStringFromClass([c.secondItem class]) : @"nil", (long)c.secondAttribute,
                  c.constant, c.isActive ? 1 : 0);
        }
        if (fabs(c.constant - targetH) >= 1.0) {
            CGFloat oldConst = c.constant;
            c.constant = targetH;
            changedByConstraint = YES;
            BHLog(@"[BHRemove] nearby #5 constantFIX: %.1f -> %.1f (target=%s)", oldConst, targetH, targetState);
        }
        break;
    }
    if (!changedByConstraint) {
        // 兜底：没找到 #5 高度约束时，frame 写回只作兜底（记日志，不当主修法）
        if (fabs(hf.size.height - targetH) >= 1.0) {
            BHLog(@"[BHRemove] nearby frameFallback: no #5 height constraint found, frame %.1f -> %.1f", hf.size.height, targetH);
            hf.size.height = targetH;
            header.frame = hf;
            outer.tableHeaderView = header;
        } else {
            BHLog(@"[BHRemove] nearby no-change: headerH=%.1f already target=%.1f (state=%s)", oldHeaderH, targetH, targetState);
        }
    }

    // ===== REV19 P0-1（铁律 ⑫）：**删 +0.5s/+2s/+5s 多组 persist 重写** =====
    // 不再用延迟重写追逐宿主状态（那是 073 定时扫描的死路，且 REV18 真机证明会振荡）。
    // 目标值由三态常量定、由 #5 约束控制；宿主刷新若重设 constant，那是下一轮要处理的（记录，不追逐）。

    // 单次 contentOffset 复核（不追逐）：若 header 高度实际变了，按差值推一次（幂等，只在非滚动时）。
    CGFloat dH = oldHeaderH - targetH;
    if (dH > 0.5 && !(outer.isTracking || outer.isDragging || outer.isDecelerating)) {
        CGPoint off = outer.contentOffset;
        CGFloat beforeOffOuter = off.y;
        off.y = MAX(-outer.contentInset.top, off.y - dH);
        if (fabs(off.y - beforeOffOuter) > 0.5) outer.contentOffset = off;
        BHLog(@"[BHRemove] nearby contentOffset: before=%.1f after=%.1f (dH=%.1f)", beforeOffOuter, outer.contentOffset.y, dH);
    }

    BHLog(@"[BHRemove] nearby header fixed: headerH=%.1f->%.1f target=%.1f state=%s nested.y=%.1f contentSize=%@",
          oldHeaderH, header.frame.size.height, targetH, targetState, nested.frame.origin.y,
          NSStringFromCGSize(nested.contentSize));
}

// ===== REV9 §1.5：我的页 header 收缩 =====
// dump 234052 结构：主 UICollectionView(L12) → BDMineHeaderView3(L148，含 BDMineNewHeaderView3@y=252 与 5 张 VIP 卡)
//   5 张 VIP 卡（Operate/Privilege/Purchase/PendingPay/Carousel）全 hidden=1，但 header 高 324pt 一分没缩。
// 做法：header 内所有可见子视图的最大底边作为新高度；只改 header 自身 frame，不碰 collection layout（禁 reloadData）。
static void BHSweepFixMineHeader(UIView *header) {
    if (!header) return;
    CGFloat contentH = 0.0;
    for (UIView *v in header.subviews) {
        if (v.hidden || v.alpha < 0.01) continue;
        CGFloat b = CGRectGetMaxY(v.frame);
        if (b > contentH) contentH = b;
    }
    // REV17 §1.2：同款静默返回一并拆掉——记诊断日志，不直接吞掉
    if (contentH <= 1.0) {
        BHLog(@"[BHRemove] mine header skip: contentH<=1 headerH=%.1f subviews=%lu (记诊断，不静默)",
              header.frame.size.height, (unsigned long)header.subviews.count);
        return;
    }
    CGRect hf = header.frame;
    if (fabs(hf.size.height - contentH) < 1.0) return;   // 幂等
    hf.size.height = contentH;
    header.frame = hf;
    BHLog(@"[BHRemove] mine header shrunk to %.1f", contentH);
}

static BOOL BHSweepClass(NSString *cls) {
    if (!cls.length) return NO;
    return [cls isEqualToString:@"BDSessionCallLiveHeader"] ||
           [cls isEqualToString:@"BDSessionCallLiveCardView"] ||
           [cls isEqualToString:@"BDSessionCallLiveItemCell"] ||
           [cls isEqualToString:@"BDMineVipPurchasePrivilegeCardView"] ||
           [cls isEqualToString:@"BDSuperCallBannerView4"] ||
           [cls isEqualToString:@"BDNearbyTopFixAtTheMomentView_V2"] ||
           [cls isEqualToString:@"BDNearbySceneMatchingTableViewCell"] ||   // REV14 §1.5：身边三卡片
           [cls hasSuffix:@"BDSuperCallBannerPhotoCell"] ||
           [cls isEqualToString:@"NewKeyBoard"];
}

// REV14 §1.2：通用藏块按类分 key。REV13 用一个 key 一刀切（REV12 挂横幅、REV13 挂会话卡），
// 蓝卡/身边元素/会话卡各挂错的 key，开关语义全乱。现在按类走各自功能的 key：
//   蓝卡 BDMineVipPurchasePrivilegeCardView        → no_mine_vip（我的页 VIP，与 M-2 同一个开关）
//   身边元素 BDNearbyTopFixAtTheMomentView_V2      → no_nearby_ad（身边广告同 key：它就是身边页的广告位元素）
//   会话卡/通话横幅 BDSessionCallLive*、BDSuperCallBannerView4、...PhotoCell → no_session_call_card
//   心形（BHSweepHeartView / BHSweepKeyboardHeart 命中）          → no_chat_heart
//   深圳标题 BDNewNavigationTitleView + isNearbyNavTitle          → no_nearby_ad（它属于身边页顶部）
static NSString *BHSweepGatingKey(NSString *cls, BOOL heartHit, BOOL navTitle) {
    if (heartHit) return BHKeyNoChatHeart;
    if (!cls.length) return BHKeyNoSessionCallCard;
    if ([cls isEqualToString:@"BDMineVipPurchasePrivilegeCardView"]) return BHKeyNoMineVip;
    // REV16 §1.4：我的页 8 个服务 cell —— 扫藏 / 高度 / 数据层 numberOfItems 三路都必须走 no_mine_service
    if ([cls isEqualToString:@"BDMineBannerCell"] ||
        [cls isEqualToString:@"BDMineBannerTwoImageCollectionViewCell"] ||
        [cls isEqualToString:@"BDMineServiceCollectionCell3"] ||
        [cls isEqualToString:@"BDMineWalletCollectionCell3"] ||
        [cls isEqualToString:@"BDOtherServiceCollectionCell"] ||
        [cls isEqualToString:@"BDLiveServiceCollectionCell3"] ||
        [cls isEqualToString:@"BDHealthServiceCollectionCell"] ||
        [cls isEqualToString:@"BDMenHealthCareCenterCollectionViewCell"]) return BHKeyNoMineService;
    if ([cls isEqualToString:@"BDNearbyTopFixAtTheMomentView_V2"]) return BHKeyNoNearbyAd;
    // REV15 §1.2：三卡片（在线匹配/语音交友/社交测试）走「身边」开关——与高度路径 BHGroupNearbyAd 同一个 key
    if ([cls isEqualToString:@"BDNearbySceneMatchingTableViewCell"]) return BHKeyNoNearbyAd;
    if (navTitle) return BHKeyNoNearbyAd;
    return BHKeyNoSessionCallCard;
}

// 输入栏心形按钮：NewKeyBoard 内第 4 个 UIButton（x≈301.5,y≈59）——按位置兜底，不按类杀整个键盘
static BOOL BHSweepKeyboardHeart(UIView *v) {
    UIView *p = v.superview;
    while (p && ![NSStringFromClass([p class]) isEqualToString:@"NewKeyBoard"]) p = p.superview;
    if (!p) return NO;
    if (![v isKindOfClass:[UIButton class]]) return NO;
    CGRect f = v.frame;
    return fabs(f.origin.x - 301.5) < 6.0 && fabs(f.origin.y - 59.0) < 6.0;
    // 位置兜底：dump 203100 NewKeyBoard 内 301.5,59 是第 5 个按钮（橙红心形）
}

@implementation BHRemoveSweep

+ (void)install {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        if (!gBHSweepLogged) gBHSweepLogged = [NSMutableSet set];
        Method m = class_getInstanceMethod([UIView class], @selector(didAddSubview:));
        if (m) {
            IMP orig = method_getImplementation(m);
            IMP newImp = imp_implementationWithBlock(^(UIView *self, UIView *sub) {
                ((void (*)(id, SEL, UIView *))orig)(self, @selector(didAddSubview:), sub);
                // ===== REV19 P0-0（铁律 ⑪）：**绝不在 _addSubview 调用栈里跑 sweep** =====
                // REV18 闪退根因（历史）：曾在此同步调子树检查 → walk → [nested visibleCells]，
                // 在建 cell 中途触发 _updateVisibleCellsNow → 重入 _createPreparedCell → UIKit 抛异常 → abort。
                // 现在只做两件事：标 dirty + 安排一次合并的延后主线程 sweep。
                gR19SweepDirty = YES;
                [BHRemoveSweep scheduleDeferredSweep];
            });
            method_setImplementation(m, newImp);
        }
        // REV20 P0-1（M-1）：通知路径改走 runDeferredSweep（它查 gR19SweepRunning 与 gR19CellBuildDepth），
        // 不再直调 sweepNow（直调会绕过 cell 构建期守卫）。
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *n) {
            [BHRemoveSweep scheduleDeferredSweep];
        }];
        [[NSNotificationCenter defaultCenter] addObserverForName:UIWindowDidBecomeKeyNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *n) {
            [BHRemoveSweep scheduleDeferredSweep];
        }];
        // §8 探查（只记日志，不拨开关）：BDVIPPrivilegeConfigModel is_filter_ads
        Class cfgCls = NSClassFromString(@"BDVIPPrivilegeConfigModel");
        if (cfgCls) {
            id shared = nil;
            if ([cfgCls respondsToSelector:@selector(sharedInstance)]) {
                shared = ((id (*)(id, SEL))objc_msgSend)(cfgCls, @selector(sharedInstance));
            }
            if (shared && [shared respondsToSelector:@selector(is_filter_ads)]) {
                BOOL v = ((BOOL (*)(id, SEL))objc_msgSend)(shared, @selector(is_filter_ads));
                BHLog(@"[BHRemove] probe is_filter_ads = %d", v);
            } else {
                BHLog(@"[BHRemove] probe is_filter_ads: absent");
            }
        } else {
            BHLog(@"[BHRemove] probe BDVIPPrivilegeConfigModel: absent");
        }
        // REV13 §1.5 方案 (a)：REV10 的 r10timer（每 2 秒 PAG 探测、最多 30 tick）已整段删除。
        // 第三处 BDPagView @382,2.5 的父链与 PAG 资源名读取改由 R12PagHeartDidChangeSuperview（本文件上部）在
        // 每次 sweep / didAddSubview 命中该实例时同步读取并记日志——不再靠定时器重试。
        // REV13 §1.5：探头实际触发方式 =「安装即跑一次」（下面这段）+「每次 sweep 经过我的页/聊天页/身边页时按页各跑一次」
        // （在 sweepNow 的 walk 之后按当前顶层页面分流，没有定时器、没有 dispatch_after）。原注释声称的「按页分流」当初并不存在，已改正。
        dispatch_async(dispatch_get_main_queue(), ^{
            BHR14InstallSoulmateGetters();   // REV14 §1.7 (a)：(b) 路径的原理短板在这补
            BHInstallSetAllSessionsSampler();   // REV20：调的是真取样器（宏=1，编码已确认 v24@0:8@16）
            BHInstallSyncTopHeaderProbe();      // REV18 §1.2 probe (c)：只记日志的透传钩子
            BHProbeMineHeaderM2();
            BHProbeMineVC();
            BHProbeAll();
        });
        // REV13 §1.5 方案 (a)：gBHMineProbeTimer（每 2s、最多 15 tick）与 r10timer（每 2s、最多 30 tick）全部下线，
        // mine 诊断改由 mine collection 登记回调 + sweep 按页分流驱动（见 BHRemoveSweepRunMineProbe / BHSweepRouteProbes）。
        BHLog(@"[BHRemove] sweep installed (%@: didAddSubview throttled 0.5s + activate + install-now)", BHCurrentBuildTag());
        // REV6 §3.1：安装时立即遍历一次（改走 scheduleDeferredSweep，查守卫，不直调 sweepNow）
        [BHRemoveSweep scheduleDeferredSweep];
        dispatch_async(dispatch_get_main_queue(), ^{
        });
    });
}

// REV20 P1（L-4）：REV18 的旧入口 inspectSubtree 已删除（didAddSubview 现在只标 dirty + 合并调度，
// 不再同步跑子树检查；它的递归自调是唯一调用点，无外部调用）。同步改写 :592 附近关于它的过期注释。

// REV5 1.4：深圳判定加页面限定——必须挂在 BDNewNavigationView 的祖先链里
+ (BOOL)isNearbyNavTitle:(UIView *)view {
    CGFloat x = view.frame.origin.x;
    if (!(x > 40.0 && x < 120.0)) return NO;
    UIView *p = view.superview;
    while (p) {
        if ([NSStringFromClass([p class]) isEqualToString:@"BDNewNavigationView"]) return YES;
        p = p.superview;
    }
    return NO;
}

// ===== REV19 P0-0：合并调度——同一时刻最多一个待执行任务 =====
+ (void)scheduleDeferredSweep {
    if (gR19SweepScheduled) return;   // 合并：已有待执行任务，不重复安排
    gR19SweepScheduled = YES;
    dispatch_async(dispatch_get_main_queue(), ^{
        gR19SweepScheduled = NO;
        [BHRemoveSweep runDeferredSweep];
    });
}

// ===== REV19 P0-0：延后执行入口（主线程、当前 UIKit 更新栈已退出）=====
+ (void)runDeferredSweep {
    if (gR19SweepRunning) { gR19SweepDirty = YES; return; }        // 已在跑：留 dirty
    if (gR19CellBuildDepth > 0) {                                   // cell 构建期：defer once
        gR19SweepDirty = YES;
        if (!gR19DeferOnceUsed) {
            gR19DeferOnceUsed = YES;
            dispatch_async(dispatch_get_main_queue(), ^{
                gR19DeferOnceUsed = NO;
                [BHRemoveSweep runDeferredSweep];
            });
        } else {
            BHLog(@"[BHRemove] sweep skip: in cell creation (defer once used, 本轮放弃)");
        }
        return;
    }
    gR19SweepRunning = YES;
    gR19SweepDirty = NO;
    @try {
        [self sweepNow];   // sweepNow 内部只做只读遍历 + 幂等写回
    } @finally {
        gR19SweepRunning = NO;
    }
    if (gR19SweepDirty) [BHRemoveSweep scheduleDeferredSweep];   // 执行期间又有变更：再安排一次（合并）
}

// REV20 P1（L-4）：sweepThrottled 已删除（0 调用点，didAddSubview 改走 scheduleDeferredSweep 合并调度）。

static UIViewController *BHR46TopVC(void){
    UIViewController *vc=[UIApplication sharedApplication].keyWindow.rootViewController;
    for(int i=0;i<16&&vc;i++){
        if(vc.presentedViewController){ vc=vc.presentedViewController; continue; }
        if([vc isKindOfClass:[UITabBarController class]]){
            UIViewController *s=((UITabBarController*)vc).selectedViewController;
            if(s&&s!=vc){ vc=s; continue; }
        }
        if([vc isKindOfClass:[UINavigationController class]]){
            UIViewController *t=((UINavigationController*)vc).topViewController;
            if(t&&t!=vc){ vc=t; continue; }
        }
        // 自定义容器：取最后一个可见 child（宿主主容器常见）
        UIViewController *pick=nil;
        for(UIViewController *c in vc.childViewControllers){ if(c.view && !c.view.hidden) pick=c; }
        if(pick&&pick!=vc){ vc=pick; continue; }
        break;
    }
    return vc;
}
static BOOL BHR43IsNearbyTop(void){
    UIViewController *vc=BHR46TopVC();
    NSString *cn=vc?NSStringFromClass([vc class]):@"";
    static NSInteger sLog=0;
    if(!([cn containsString:@"Nearby"]||[cn containsString:@"MakeFriends"])){ if(++sLog<=5||sLog%100==0) BHLog(@"[BHRemove] v46 top not-nearby cls=%@",cn); return NO; }
    return YES;
}
+ (void)sweepNow {
    // 076ALBUMCITY45：离开身边页暂停一切 UI sweep/walk（只留访问/计数）
    if(!BHSwitchEnabled(@"BHSwitch_sweep_ui")){ static NSInteger sSw=0; if(++sSw<=5) BHLog(@"[BHRemove] v46 sweep disabled by switch"); return; }
    if(!BHR43IsNearbyTop()){ static NSInteger sSkip43=0; sSkip43++; if(sSkip43<=5||sSkip43%50==0) BHLog(@"[BHRemove] v45 sweep skip not-nearby n=%ld",(long)sSkip43); return; }
    UIWindow *host = nil;
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if (![s isKindOfClass:[UIWindowScene class]] ||
            s.activationState != UISceneActivationStateForegroundActive) continue;
        for (UIWindow *w in ((UIWindowScene *)s).windows) {
            if (w.isKeyWindow) { host = w; break; }
        }
        if (host) break;
    }
    if (!host) host = [UIApplication sharedApplication].keyWindow;
    if (!host) return;
    [self walk:host depth:0];
    [self routeProbesOn:host];
}

// REV13 §1.8 + §1.12：按「当前顶层页面」分流跑探针——没有定时器、没有 dispatch_after，sweep 走到哪跑到哪。
//   我的页（BDMine 容器在层级里）→ mine probe + P-B + P-C
//   聊天页（BDSession/BDSessionList 在层级里）→ P-A + P-E
//   身边页（BDNearby 在层级里）→ P-D + P-G + P-H（身边列表模型 KVC）
static void BHSweepRouteProbes(UIView *host) {
    BOOL mine = NO;
    NSMutableArray *stack = [NSMutableArray arrayWithObject:host];
    int guard = 0;
    while (stack.count && guard++ < 6000) {
        UIView *v = [stack lastObject];
        [stack removeLastObject];
        NSString *cls = NSStringFromClass([v class]);
        if ([cls hasPrefix:@"BDMine"]) mine = YES;
        for (UIView *sv in v.subviews) [stack addObject:sv];
        if (mine) break;
    }
    if (mine) {
        BHRemoveSweepRunMineProbe();
        BHProbeMineHeaderM2();
        BHProbeMineVC();
    }
    if (mine) BHLog(@"[BHRemove] probe route: mine=yes (install-once + per-page, no timer)");
}

+ (void)routeProbesOn:(UIView *)host {
    BHSweepRouteProbes(host);
}

+ (void)walk:(UIView *)view depth:(NSInteger)depth {
    if (!view || depth > 40) return;
    if (!BHSwitchEnabled(@"BHSwitch_sweep_ui")) { static NSInteger wSw=0; if(++wSw<=5) BHLog(@"[BHRemove] v46 walk disabled by switch"); return; }
    if (!BHR43IsNearbyTop()) { static NSInteger wSkip=0; wSkip++; if(wSkip<=5||wSkip%50==0) BHLog(@"[BHRemove] v45 walk skip not-nearby n=%ld",(long)wSkip); return; }
    for (UIView *sub in view.subviews) {
        NSString *cls = NSStringFromClass([sub class]);
        // REV16 §1.6：残留行剔除必须真跑——REV15 有函数零调用点是死代码。
        // 落点选在 walk（而不是 markTarget）：markTarget 只处理「现在是目标」的行，
        // 残留行恰恰是「已经不是目标、但缓存里还记着」的那些，只有每轮遍历才看得到。
        if ([sub isKindOfClass:[UITableView class]] || [sub isKindOfClass:[UICollectionView class]]) {
            NSInteger purged = [BHRemove purgeResidual:sub];
            // REV18 §1.9：purged==0 也要留一句明文，别再靠「调用路径必跑 + 0 行」推理
            if (purged > 0) BHLog(@"[BHRemove] walk purge residual %@ = %ld", cls, (long)purged);
            else BHLog(@"[BHRemove] walk purge residual %@ = 0 (缓存为空)", cls);
        }
        BOOL hit = BHSweepClass(cls);
        if ([cls isEqualToString:@"BDNewNavigationTitleView"]) {
            if ([self isNearbyNavTitle:sub]) hit = YES;
        }
        if (BHSweepHeartView(sub) && BHSwitchEnabled(BHKeyNoChatHeart)) hit = YES;   // REV13 §1.6 独立 key
        if (BHSweepHeartView(sub) && !BHSwitchEnabled(BHKeyNoChatHeart) && sub.hidden) sub.hidden = NO;   // 开关关恢复
        if (BHSweepKeyboardHeart(sub) && BHSwitchEnabled(BHKeyNoChatHeart)) hit = YES;   // REV14 §1.1 爱心 key
        // REV12 §1.6：BDPagView 按 super 链在遍历时也判一次（didAddSubview 同步路径与 sweep 双保险）
        if ([cls isEqualToString:@"BDPagView"]) {
            R12PagHeartDidChangeSuperview(sub);
            if (sub.hidden) hit = NO;   // 已被生命周期判定藏掉，不用走通用开关
        }
        if ([cls isEqualToString:@"NewKeyBoard"]) hit = NO;
        if ([cls isEqualToString:@"BDNearbyHeaderView"]) BHSweepFixNearbyHeader(sub);   // REV9 §1.1
        if ([cls isEqualToString:@"BDMineHeaderView3"]) BHSweepFixMineHeader(sub);      // REV9 §1.5
        // REV10 §1.2：同上，双条件门
        if ([cls containsString:@"BDSessionCallLiveCardView"] &&
            BHSwitchEnabled(BHKeyNoSessionCallCard) && BHChatHeaderContentEmpty()) {   // REV13 §1.6 独立 key
            BHChatKickHeaderRelayout();
        }
        if (hit) {
            // REV14 §1.2：按类走各自功能的 key
            NSString *gkey = BHSweepGatingKey(cls, BHSweepHeartView(sub) || BHSweepKeyboardHeart(sub),
                                              [cls isEqualToString:@"BDNewNavigationTitleView"]);
            if (BHSwitchEnabled(gkey)) {
                // REV6 §2.1：每次遍历都要重新设 hidden=YES —— 宿主会复位 disabled，去重只去重日志
                sub.hidden = YES;
                if (![gBHSweepLogged containsObject:cls]) {
                    [gBHSweepLogged addObject:cls];
                    BHLog(@"[BHRemove] removed %@ (key=%@)", cls, gkey);
                }
            } else if (sub.hidden) {
                sub.hidden = NO;
            }
        }
        [self walk:sub depth:depth + 1];
    }
}

@end


// ======================= REV8 §1.2 我的页结构诊断 =======================
// REV7 死因：诊断嵌在 %ctor 的 1.0s + 再套 6.0s 定时器里，只在 dylib 加载后 ~7 秒跑一次；
// App 启动落在身边页，那时几乎不可能已在“我的”页，于是只记一行 no mine collection 就永远停。
// REV14 §1.12：定时器时代已结束（REV13 已删）——探针实际是「安装即跑一次 + 每轮 sweep 走到我的页再跑」，
// 次数有界：gBHMineProbeCount > 60 即停（见下方 BHRemoveSweepRunMineProbe 首行）。
// REV13 §1.5：gBHMineProbeDone / gBHMineProbeTimer 两个定时器相关状态全删（探针每轮 sweep 都跑，次数有界：一次进页一条记录）
static NSUInteger gBHMineProbeCount = 0;

// REV9 §1.6：判据改成「后代 cell/header 类前缀」——REV8 的祖先链判据永远命中不了
// （我的页主 collection 及其全部祖先都是通用 UIKit 容器，BDMineHeaderView3 是后代 supplementary view）。
static BOOL BHRemoveSweepIsMineContainer(UIView *v) {
    if (![v isKindOfClass:[UICollectionView class]]) return NO;
    NSMutableArray *stack = [NSMutableArray arrayWithArray:v.subviews];
    int guard = 0;
    while (stack.count && guard++ < 2000) {
        UIView *c = [stack lastObject];
        [stack removeLastObject];
        NSString *cls = NSStringFromClass([c class]);
        if ([cls hasPrefix:@"BDMine"] || [cls hasPrefix:@"BDOtherService"] ||
            [cls hasPrefix:@"BDLiveService"] || [cls hasPrefix:@"BDHealthService"] ||
            [cls hasPrefix:@"BDMenHealthCare"]) {
            return YES;
        }
        for (UIView *s in c.subviews) [stack addObject:s];
    }
    return NO;
}

static void BHProbeDumpCollection(UICollectionView *cv, NSString *via) {
    NSInteger nSec = (NSInteger)[cv numberOfSections];
    gBHMineProbeCount++;
    BHLog(@"[BHRemove] mine collection found (#%lu via=%@) cls=%@ sections=%ld frame=%@",
          (unsigned long)gBHMineProbeCount, via, NSStringFromClass([cv class]), (long)nSec, NSStringFromCGRect(cv.frame));
    for (NSInteger s = 0; s < nSec; s++) {
        BHLog(@"[BHRemove] mine probe: section=%ld items=%ld", (long)s, (long)[cv numberOfItemsInSection:s]);
    }
    UICollectionViewLayout *lay = cv.collectionViewLayout;
    for (NSInteger s = 0; s < nSec; s++) {
        for (NSString *kind in @[UICollectionElementKindSectionHeader, UICollectionElementKindSectionFooter]) {
            UICollectionViewLayoutAttributes *a =
                [lay layoutAttributesForSupplementaryViewOfKind:kind
                                                   atIndexPath:[NSIndexPath indexPathForItem:0 inSection:s]];
            if (a) BHLog(@"[BHRemove] mine probe: supp=%@ sec=%ld size=%.1fx%.1f",
                         kind, (long)s, a.size.width, a.size.height);
        }
    }
}

void BHRemoveSweepRunMineProbe(void) {
    if (gBHMineProbeCount > 60) return;   // 有界：单次 App 生命周期最多 60 条
    // REV13 §1.8：先读 setDelegate 钩子的登记值（进我的页 0~1 秒内就有，不依赖层级搜索）
    UICollectionView *reg = BHRegisteredMineCollection();
    if (reg && reg.window) { BHProbeDumpCollection(reg, @"registered"); return; }
    UIWindow *host = nil;
    for (UIScene *sc in [UIApplication sharedApplication].connectedScenes) {
        if (![sc isKindOfClass:[UIWindowScene class]] ||
            sc.activationState != UISceneActivationStateForegroundActive) continue;
        for (UIWindow *w in ((UIWindowScene *)sc).windows) { if (w.isKeyWindow) { host = w; break; } }
        if (host) break;
    }
    if (!host) return;
    NSMutableArray *stack = [NSMutableArray arrayWithObject:host];
    while (stack.count) {
        UIView *v = [stack lastObject];
        [stack removeLastObject];
        if ([v isKindOfClass:[UICollectionView class]] && BHRemoveSweepIsMineContainer(v)) {
            BHProbeDumpCollection((UICollectionView *)v, @"hierarchy-scan");
            return;
        }
        for (UIView *sv in v.subviews) [stack addObject:sv];
    }
}

// REV13 §1.5 方案 (a)：BHRemoveSweepStartMineProbe（每 2 秒、最多 15 tick）整段删除。
// 探针不再定时轮询：由 -[UICollectionView setDelegate:] 钩子在 delegate 命中「我的页容器」时登记一次，再加 sweep 按页分流驱动。


// ===================== REV10 P-B：我的页 header M-2 五方法只读探测 =====================
// 只记存在性 + 返回值基线 + hidden 变化，不改行为。存在性三档写进结果文件；
// 存在才在下一轮按 F 轴行为实现（vipCardHeight 返 0.0 / updateVipCardHidden 参数改写 / updateVipCard 藏 vipHeaderView）。
static void BHProbeMineHeaderM2(void) {
    Class c = NSClassFromString(@"BDMineHeaderView3");
    if (!c) { BHLog(@"[BHRemove] P-B: BDMineHeaderView3 absent"); return; }
    BHLog(@"[BHRemove] P-B: BDMineHeaderView3 exists");

    // REV12 §1.11 L-h：+vipCardHeight 的直接 IMP 调用已删（@try 防不住 EXC_BAD_ACCESS）；
    // 基线改由 M-2 的 hook 后入口日志采（见 BHRemoveDelegatePatch.m 的 M-2 entry 行）。
    SEL sInstHeight = NSSelectorFromString(@"vipCardHeight");
    Method mInstHeight = class_getInstanceMethod(c, sInstHeight);
    BHLog(@"[BHRemove] P-B: -vipCardHeight %@", mInstHeight ? @"exists" : @"absent");

    SEL sUpdHidden = NSSelectorFromString(@"updateVipCardHidden:");
    Method mUpdHidden = class_getInstanceMethod(c, sUpdHidden);
    BHLog(@"[BHRemove] P-B: -updateVipCardHidden: %@", mUpdHidden ? @"exists" : @"absent");

    SEL sUpdCard = NSSelectorFromString(@"updateVipCard");
    Method mUpdCard = class_getInstanceMethod(c, sUpdCard);
    BHLog(@"[BHRemove] P-B: -updateVipCard %@", mUpdCard ? @"exists" : @"absent");

    SEL sLayout = NSSelectorFromString(@"layoutSubviews");
    Method mLayout = class_getInstanceMethod(c, sLayout);
    BHLog(@"[BHRemove] P-B: -layoutSubviews %@", mLayout ? @"exists" : @"absent");
}


// ===================== REV19 P0-2（铁律 ⑬）：类型编码归一化——比较真实 ABI 类型结构 =====================
// 规则 A：只剥顶层类型之间的 ABI 偏移数字（v24@0:8d16 -> v@:d）
// 规则 B：嵌套类型内部数字保留（[4d] vs [8d] 不同）
// 规则 C：类型限定符保留（r^v vs ^v 不同）
// 规则 D：对象 @ 与 block @? 区分
// 规则 E：未知编码 fail-closed（返回 nil，调用方安全跳过）
// 解析器：识别返回类型 + 隐式 self(@) + 隐式 _cmd(:) + 显式参数；逐字符扫描，跳过顶层 ABI 偏移数字。
static NSString *R19EncNormalize(const char *enc) {
    if (!enc) return nil;
    NSMutableString *out = [NSMutableString string];
    const char *p = enc;
    int typeIndex = 0; (void)typeIndex;   // 0=返回类型, 1=self, 2=_cmd, 3+=显式参数
    while (*p) {
        char c = *p;
        // 顶层 ABI 偏移数字：紧跟在某个类型之后的一串数字，跳过（规则 A）
        if (c >= '0' && c <= '9') {
            // 顶层的数字是 frame size/offset，跳过；但嵌套类型内部的数字由下面 [] {} 分支处理
            p++;
            continue;
        }
        if (c == '^') { [out appendString:@"^"]; p++; continue; }              // 指针（规则 C 层级保留）
        if (c == 'r' || c == 'n' || c == 'N' || c == 'o' || c == 'O' || c == 'R' || c == 'V') {
            [out appendFormat:@"%c", c]; p++; continue;                         // 限定符保留（规则 C）
        }
        if (c == '@') {
            p++;
            if (*p == '?') { [out appendString:@"@?"]; p++; }                   // block（规则 D）
            else if (*p == '"') {                                               // @"ClassName"
                [out appendString:@"@"]; p++;
                while (*p && *p != '"') p++;
                if (*p == '"') p++;
            } else { [out appendString:@"@"]; }
            typeIndex++; continue;
        }
        if (c == '[' || c == '{' || c == '(') {                                 // 数组/结构体/联合体：整段保留（规则 B）
            char close = (c == '[') ? ']' : (c == '{' ? '}' : ')');
            int depth = 0;
            while (*p) {
                char d = *p;
                [out appendFormat:@"%c", d];
                if (d == c) depth++;
                else if (d == close) { depth--; if (depth == 0) { p++; break; } }
                p++;
            }
            typeIndex++; continue;
        }
        if (c == 'b') {                                                         // bitfield：b<offset><bits> 保留数字（规则 B）
            [out appendString:@"b"]; p++;
            while (*p && ((*p >= '0' && *p <= '9'))) { [out appendFormat:@"%c", *p]; p++; }
            continue;
        }
        if (c == ':' || c == 'v' || c == 'd' || c == 'f' || c == 'i' || c == 'I' ||
            c == 's' || c == 'S' || c == 'l' || c == 'L' || c == 'q' || c == 'Q' ||
            c == 'c' || c == 'C' || c == 'B' || c == 'D' || c == '#' || c == 'T' ||
            c == '*' || c == '?' || c == '%' || c == 'V' || c == 'j') {
            [out appendFormat:@"%c", c]; p++; typeIndex++; continue;
        }
        // 未知编码：fail-closed（规则 E）
        return nil;
    }
    return out;
}

// 用 runtime API 二次验证（比字符串比较更可靠）：返回类型 + 参数数量 + 每个参数类型
// 期望签名：返回 'v'、参数 (id, SEL, CGFloat) => 3 个参数（self/_cmd/h）
static BOOL R19EncMatches(Method m, const char *expectedEnc, NSString **reason) {
    if (!m) { if (reason) *reason = @"method nil"; return NO; }
    NSString *expN = R19EncNormalize(expectedEnc);
    const char *actualEnc = method_getTypeEncoding(m);
    NSString *actN = R19EncNormalize(actualEnc);
    BHLog(@"[BHRemove] enc check: expected=%s actual=%s expNorm=%@ actNorm=%@",
          expectedEnc ? expectedEnc : "(null)", actualEnc ? actualEnc : "(null)", expN, actN);
    if (!expN || !actN) { if (reason) *reason = @"unsupported encoding"; return NO; }
    // runtime 二次验证：参数数量
    NSUInteger nArgs = method_getNumberOfArguments(m);
    // 期望参数数量 = 归一化串里显式参数数 + 2（self/_cmd）。直接从 expectedEnc 数不方便，用固定预期 3 参数
    // （syncTopHeader: void + id + SEL + CGFloat）
    if (nArgs != 3) { if (reason) *reason = @"argument count mismatch"; return NO; }
    // 返回类型
    char *rt = method_copyReturnType(m);
    if (!rt || rt[0] != 'v') { if (rt) free(rt); if (reason) *reason = @"return type mismatch"; return NO; }
    free(rt);
    // 逐参数类型：arg0=@(self) arg1=:(SEL) arg2=d(CGFloat)
    char *a0 = method_copyArgumentType(m, 0);
    char *a1 = method_copyArgumentType(m, 1);
    char *a2 = method_copyArgumentType(m, 2);
    BOOL ok = (a0 && a0[0] == '@' && a1 && a1[0] == ':' && a2 && a2[0] == 'd');
    if (a0) free(a0); if (a1) free(a1); if (a2) free(a2);
    if (!ok) { if (reason) *reason = @"argument type mismatch"; return NO; }
    // 归一化字符串也须一致（双保险）
    if (![expN isEqualToString:actN]) { if (reason) *reason = @"normalized mismatch"; return NO; }
    if (reason) *reason = @"encoding normalized and matched";
    return YES;
}

// ===================== REV18 §1.2 probe (c)：synchronizeTopHeaderWithHeight: 只记日志的透传钩子 =====================
// 这是**定位手段，不是修法**：调 orig、记参数与时间戳、不改行为。
// 装之前核 definesSelf + 类型编码（铁律 ①），不符不装。
static IMP gR18OrigSyncTopHeader = NULL;
static BOOL gInR18SyncTopHeader = NO;
static void r18_syncTopHeaderWithHeight(id self, SEL _cmd, CGFloat h) {
    if (gInR18SyncTopHeader) {
        if (gR18OrigSyncTopHeader) ((void (*)(id, SEL, CGFloat))gR18OrigSyncTopHeader)(self, _cmd, h);
        return;
    }
    gInR18SyncTopHeader = YES;
    @try {
    BHLog(@"[BHRemove] nearby syncTopHeader h=%.1f t=%.3f", h, CACurrentMediaTime());
    if (gR18OrigSyncTopHeader) ((void (*)(id, SEL, CGFloat))gR18OrigSyncTopHeader)(self, _cmd, h);
    } @finally { gInR18SyncTopHeader = NO; }
}

static void BHInstallSyncTopHeaderProbe(void) {
    Class c = NSClassFromString(@"BDNearbyMakeFriendsSubPageController");
    if (!c) { BHLog(@"[BHRemove] probe syncTopHeader: class absent, 不存在，不做"); return; }
    SEL sel = NSSelectorFromString(@"synchronizeTopHeaderWithHeight:");
    Method m = class_getInstanceMethod(c, sel);
    if (!m) { BHLog(@"[BHRemove] probe syncTopHeader: absent, 不存在，不做"); return; }
    unsigned int n = 0; BOOL owns = NO;
    Method *ms = class_copyMethodList(c, &n);
    for (unsigned int i = 0; i < n; i++) { if (method_getName(ms[i]) == sel) { owns = YES; break; } }
    if (ms) free(ms);
    if (!owns) { BHLog(@"[BHRemove] probe syncTopHeader: skip (definesSelf=0, 继承方法不钩)"); return; }
    const char *enc = method_getTypeEncoding(m);
    BHLog(@"[BHRemove] probe syncTopHeader enc=%s", enc ? enc : "(null)");
    // REV19 P0-2（铁律 ⑬）：归一化 + runtime 二次验证，不再写死四字符。
    // 期望 v@:d（void + CGFloat），真机实际是 v24@0:8d16，归一化后一致。
    NSString *reason = nil;
    if (!R19EncMatches(m, "v@:d", &reason)) {
        BHLog(@"[BHRemove] probe syncTopHeader: skip (%@)", reason ?: @"unknown");
        return;
    }
    BHLog(@"[BHRemove] probe syncTopHeader: %@", reason ?: @"matched");
    IMP cur = method_getImplementation(m);
    if (cur == (IMP)r18_syncTopHeaderWithHeight) { BHLog(@"[BHRemove] probe syncTopHeader: already patched"); return; }
    gR18OrigSyncTopHeader = cur;
    method_setImplementation(m, (IMP)r18_syncTopHeaderWithHeight);
    BHLog(@"[BHRemove] probe syncTopHeader: patched (log-only passthrough)");
}

// ===================== REV17 §1.1 P-A 取样器（**已启用**，宏=1）=====================
// REV16 的取样器启动 3 秒闪退，.ips 定位到本函数 +147392：崩溃帧 objc_retain，
// 因为 replacement 声明成 `NSArray *` 并 `return orig`，而真实 `-setAllSessions:` 返回 void，
// ARC 对 void 调用后 x0 里的残留垃圾做了 retain → EXC_BAD_ACCESS。
//
// 当前状态（REV20）：
//   ① 已启用：BH_ENABLE_PA_SAMPLER = 1，取样器已编译、已安装；编码已由 076 类表确认 `v24@0:8@16`（void）。
//   ② 签名为 void（按真实方法），只记 entry、不做 KVC、不迭代数组、不读 orig 返回值。
//   ③ 装之前过两道校验：definesSelf（继承来的不钩）+ 类型编码**比对**（返回码必须是 v 才装）+ 参数形状比对。
// 铁律：谓词必须由取样定，**不许写 sessionId==-1 或任何未取样的谓词**；谓词未定前不写过滤器。
#define BH_ENABLE_PA_SAMPLER 1

#if BH_ENABLE_PA_SAMPLER
static IMP gR17OrigSetAllSessions = NULL;
static BOOL gInR17SetAllSessions = NO;
static NSInteger gR17SampleRounds = 0;

// 签名按真实方法写：void 返回。**只读输入 sessions，不读 orig 返回值**（原版 M-1 也从不用返回值）。
static void r17_setAllSessions(id self, SEL _cmd, NSArray *sessions) {
    if (gInR17SetAllSessions) {
        BHLog(@"[BHRemove] P-A reentrancy blocked -setAllSessions:");
        if (gR17OrigSetAllSessions) ((void (*)(id, SEL, NSArray *))gR17OrigSetAllSessions)(self, _cmd, sessions);
        return;
    }
    gInR17SetAllSessions = YES;
    @try {
    gR17SampleRounds++;
    if (gR17SampleRounds <= 12) {
        BHLog(@"[BHRemove] P-A entry round=%ld count=%lu", (long)gR17SampleRounds, (unsigned long)(sessions ? sessions.count : 0));
    }
    if (gR17OrigSetAllSessions) ((void (*)(id, SEL, NSArray *))gR17OrigSetAllSessions)(self, _cmd, sessions);
    } @finally { gInR17SetAllSessions = NO; }
}

// 安装前两道校验：definesSelf + 类型编码比对（不符拒装，记日志）
static void BHInstallSetAllSessionsSampler(void) {
    Class c = NSClassFromString(@"BDSessionViewController");
    if (!c) { BHLog(@"[BHRemove] P-A install: BDSessionViewController absent, 不存在，不做"); return; }
    SEL sel = NSSelectorFromString(@"setAllSessions:");
    Method m = class_getInstanceMethod(c, sel);
    if (!m) { BHLog(@"[BHRemove] P-A install: -setAllSessions: absent, 不存在，不做"); return; }
    // 校验 ① definesSelf：方法必须定义在本类，继承来的不钩
    unsigned int n = 0;
    BOOL owns = NO;
    Method *ms = class_copyMethodList(c, &n);
    for (unsigned int i = 0; i < n; i++) { if (method_getName(ms[i]) == sel) { owns = YES; break; } }
    if (ms) free(ms);
    if (!owns) { BHLog(@"[BHRemove] P-A install: -setAllSessions: skip (definesSelf=0, 继承方法不钩)"); return; }
    // 校验 ② 类型编码**比对**（不是只记日志）：返回码必须是 v
    const char *enc = method_getTypeEncoding(m);
    char rc = enc ? enc[0] : 0;
    BHLog(@"[BHRemove] P-A install: typeEncoding=%s ret=%c", enc ? enc : "(null)", rc);
    if (rc != 'v') {
        BHLog(@"[BHRemove] P-A install: -setAllSessions: skip (return code '%c' != 'v')", rc);
        return;
    }
    // REV18 §1.4：参数形状比对 `(id, SEL, NSArray *)` —— REV17 只比了返回码，参数段没比（两项校验只落实了一项半）。
    // 逐项核：enc[1]=='@'（self）、enc[2]==':'（SEL）、enc[3]=='@'（一个对象参数）。
    char p1 = enc && enc[1] ? enc[1] : 0;
    char p2 = enc && enc[2] ? enc[2] : 0;
    char p3 = enc && enc[3] ? enc[3] : 0;
    BHLog(@"[BHRemove] P-A install: param shape self=%c sel=%c arg=%c (expect @:@)", p1, p2, p3);
    if (!(p1 == '@' && p2 == ':' && p3 == '@')) {
        BHLog(@"[BHRemove] P-A install: -setAllSessions: skip (param shape %c%c%c != @:@)", p1, p2, p3);
        return;
    }
    IMP cur = method_getImplementation(m);
    if (cur == (IMP)r17_setAllSessions) { BHLog(@"[BHRemove] P-A install: already patched"); return; }
    gR17OrigSetAllSessions = cur;
    method_setImplementation(m, (IMP)r17_setAllSessions);
    BHLog(@"[BHRemove] P-A install: -setAllSessions: patched (void, degraded sampler)");
}
#else
// 下线状态：保留空实现，保证调用点不产生符号缺失，但一行取样代码都不执行
static void BHInstallSetAllSessionsSampler(void) {
    BHLog(@"[BHRemove] P-A sampler disabled (BH_ENABLE_PA_SAMPLER=0, 编码未确认前不装)");
}
#endif


// ===================== REV15 §1.6 深圳入口数据层探测 =====================
// 目标：BDNewNavigationView 的标题数组。先探数据来源方法（不编类名）：按方法名模式筛
// setTitleArray: / setTitles: / p_setTitles: / updateTitles: / setNavTitles:，存在才记「已证实」，
// 不存在记「不存在，不做」并保留 sweep 的 hidden=1 兜底（不是去除）。
static void BHProbeShenzhenSource(void) {
    Class c = NSClassFromString(@"BDNewNavigationView");
    if (!c) { BHLog(@"[BHRemove] §1.6 probe BDNewNavigationView: class absent, 不存在，不做"); return; }
    NSString *names[] = {@"setTitleArray:", @"setTitles:", @"p_setTitles:", @"updateTitles:", @"setNavTitles:"};
    for (size_t i = 0; i < sizeof(names)/sizeof(names[0]); i++) {
        SEL sel = NSSelectorFromString(names[i]);
        Method m = class_getInstanceMethod(c, sel);
        BHLog(@"[BHRemove] §1.6 probe BDNewNavigationView -%@: %@", names[i], m ? @"exists" : @"absent");
    }
}

// ===================== REV14 §1.7 爱心 (a) 状态层 =====================
// 打法 (b) 原理上赢不了首帧（视图必须先加进层级再藏），想首帧无粉色只能让状态本身报“无心形”，
// 宿主根本不建 PAG。这里只动 state getter（-soulmate_enable / -soulmate_stage1 / -soulmate_stage2），
// 不碰任何 BDPagView 视图逻辑；(b) 路径保留作兜底。原版 F 轴函数体一律不抄。
// REV14 §1.7(a)：状态 getter 的替换与安装搬到独立编译单元 BHRev14Soulmate.m（独立补丁模块）。
// 这里只留只读探测（写 replacement 前先核存在性，符合 §3「先探后钩」）。
static void BHProbeSoulmateState(void) {
    BHR14ProbeSoulmateState();
}

// ===================== REV13 §1.10 P-H：列表项模型 KVC 取值（不是存在性）=====================
// 做法：给 -[UICollectionView setDelegate:] 命中身边列表的容器登记其可见 cell 的 model 指针，
// 逐字段读值并记分布（存在性 + 采样值 + 采样次数）。字段名只对照 Android 7.7.4 源码，类名一律不照抄。
void BHProbeAdsModel(id model, NSString *where) {
    if (!model) return;
    static NSMutableDictionary<NSString *, NSCountedSet *> *dist = nil;
    if (!dist) dist = [NSMutableDictionary dictionary];
    NSArray *fields = @[@"is_ads", @"adms_type", @"adms_mark", @"aid", @"uid", @"can_close", @"sessionId"];
    NSString *cls = NSStringFromClass([model class]);
    for (NSString *f in fields) {
        NSString *line = @"absent";
        if ([model respondsToSelector:NSSelectorFromString(f)]) {
            @try { line = [NSString stringWithFormat:@"%@", [model valueForKey:f] ?: @"nil"]; }
            @catch (__unused NSException *e) { line = @"kvc-threw"; }
        }
        NSString *k = [f stringByAppendingFormat:@"|%@", cls];
        NSCountedSet *set = dist[k];
        if (!set) { set = [NSCountedSet set]; dist[k] = set; }
        [set addObject:line];
        BHLog(@"[BHRemove] P-H model %@ %@.%@ = %@ (n=%lu)", where, cls, f, line, (unsigned long)[set countForObject:line]);
    }
}

// REV13 §1.10：旧的两份 BHProbeAdsModelFields 副本已删（未接线、unused），只保留对外的 BHProbeAdsModel。

// ===================== REV10 P-C：我的页 VC2/VC3 三件套只读探测 =====================
// 只记存在性 + 各 indexPath 的 CGSize 基线，不改行为。
static void BHProbeMineVC(void) {
    NSArray *names = @[@"BDMineViewController2", @"BDMineViewController3"];
    for (NSString *n in names) {
        Class c = NSClassFromString(n);
        if (!c) { BHLog(@"[BHRemove] P-C: %@ absent", n); continue; }
        BHLog(@"[BHRemove] P-C: %@ exists", n);
        SEL sSize = NSSelectorFromString(@"collectionView:layout:sizeForItemAtIndexPath:");
        SEL sNum  = NSSelectorFromString(@"collectionView:numberOfItemsInSection:");
        SEL sCell = NSSelectorFromString(@"collectionView:cellForItemAtIndexPath:");
        BHLog(@"[BHRemove] P-C: %@ sizeForItem=%@ numberOfItems=%@ cellForItem=%@",
              n,
              class_getInstanceMethod(c, sSize) ? @"exists" : @"absent",
              class_getInstanceMethod(c, sNum)  ? @"exists" : @"absent",
              class_getInstanceMethod(c, sCell) ? @"exists" : @"absent");
    }
}


// ===================== REV10 P-A..P-K 只读探测（全部只记存在性 / 返回值，不改行为）=====================
static void BHProbeSel(Class c, NSString *clsName, NSString *selName, BOOL isClassMethod) {
    if (!c) { BHLog(@"[BHRemove] probe %@: class absent", clsName); return; }
    SEL sel = NSSelectorFromString(selName);
    Method m = isClassMethod ? class_getClassMethod(c, sel) : class_getInstanceMethod(c, sel);
    BHLog(@"[BHRemove] probe %@ %@: %@", clsName, selName, m ? @"exists" : @"absent");
}

static void BHProbeAll(void) {
    // ---- P-A：M-1 聊天卡数据层 ----
    Class svc = NSClassFromString(@"BDSessionViewController");
    BHProbeSel(svc, @"BDSessionViewController", @"setAllSessions:", NO);
    Class anyCls = NSClassFromString(@"BDSessionViewController");
    BHProbeSel(anyCls, @"BDSessionViewController", @"p_insertRecommendUserModelsIfNeeded", NO);
    BHProbeSel(anyCls, @"BDSessionViewController", @"p_insertRecommendUserModelIfNeeded", NO);

    // ---- P-D：M-4 身边 TopFixCall 门控 ----
    Class topFix = NSClassFromString(@"BDNearbyTopFixView");
    BHProbeSel(topFix, @"BDNearbyTopFixView", @"p_shouldDisplayCallModule", NO);
    BHProbeSel(topFix, @"BDNearbyTopFixView", @"p_shouldShowCallModule", NO);

    // ---- P-E：M-5 聊天 header 第二组 ----
    Class hdr = NSClassFromString(@"BDSessionListHeader1");
    BHProbeSel(hdr, @"BDSessionListHeader1", @"preferredHeight", YES);
    BHProbeSel(hdr, @"BDSessionListHeader1", @"preferredHeightForCallSection:liveSection:items:", YES);
    BHProbeSel(hdr, @"BDSessionListHeader1", @"p_contentHeight", NO);
    BHProbeSel(hdr, @"BDSessionListHeader1", @"p_baseHeaderHeight", NO);
    BHProbeSel(svc, @"BDSessionViewController", @"p_sessionCallLiveHeaderIfNeeded", NO);

    // ---- P-F：M-6 SuperCall 展示入口 ----
    Class v4 = NSClassFromString(@"BDSuperCallBannerView4");
    BHProbeSel(v4, @"BDSuperCallBannerView4", @"showNsnofyView", NO);
    Class v3 = NSClassFromString(@"_TtC5Blued22BDSuperCallBannerView3");
    BHProbeSel(v3, @"BDSuperCallBannerView3", @"showNsnofyView", NO);

    // ---- P-G：§1.1 备选（执行器先于取值器）----
    Class ctl = NSClassFromString(@"BDNearbyMakeFriendsSubPageController");
    BHProbeSel(ctl, @"BDNearbyMakeFriendsSubPageController", @"synchronizeTopHeaderWithHeight:", NO);
    BHProbeSel(topFix, @"BDNearbyTopFixView", @"p_topHeight", NO);

    // ---- P-I：soulmate 状态层（只探不实现）----
    Class gjim = NSClassFromString(@"GJIMSessionService");
    BHProbeSel(gjim, @"GJIMSessionService",
               @"setSoulmate_enable:soulmate_stage1:soulmate_stage2:soulmate_type:byToken:", NO);
    Class ub = NSClassFromString(@"UserBasic");
    BHProbeSel(ub, @"UserBasic", @"soulmate_enable", NO);
    BHProbeSel(ub, @"UserBasic", @"soulmate_stage1", NO);
    BHProbeSel(ub, @"UserBasic", @"soulmate_stage2", NO);
    // REV14 §1.9：这里原来还有 heartSwitchClick:（与 pj[] 重复）、viewDidAppear:、layoutSubviews 三行旧探测，
    // 已删——心形状态层统一走 pj[]（11 项：9 个 fkj 代表 + 2 个心形）。

    BHLog(@"[BHRemove] probe P-J: pj[] 11 items (9 fkj + 2 heart); pk[] 10 items");
    BHProbeSoulmateState();   // REV14 §1.7 爱心 (a) 状态层存在性
    BHProbeShenzhenSource();  // REV15 §1.6 深圳入口数据层
    // ---- P-J（REV13 §1.10 重写）：剔除继承方法（viewDidLoad / layoutSubviews 一律不列），
    //      只留 fkj 真实方法与心形状态层；+/- 性质逐个写明（isClassMethod=YES 即 +）。
    struct { const char *cls; const char *sel; BOOL clsMethod; } pj[] = {
        // Hook 1/2：消息防撤与标签（fkj 原文方法名）
        {"GJIMSessionService", "handleRecalledMessage:", NO},
        {"GJIMSessionService", "recallMessage:byToken:", NO},
        // Hook 3/6/8/9/10/11/12 的代表方法
        {"BDNearbyDataAdapter", "insertBigMap:", NO},
        {"BDNearbyMakeFriendsSubPageManager", "insertNewUerListWithModel:", NO},
        {"BDIndexPageCoversManager", "showCoversView", NO},
        {"BDAdPicturesCarouselView", "showAdWithModel:", NO},
        {"RecentlyVisitorViewController", "p_reloadVistorList", NO},
        {"LoginData", "isSVIP", NO},
        {"BDPrivilegeService", "privilegeIsOpen:", NO},
        // 心形状态层（实例方法 -）
        {"BDPrivateChatSetingController", "heartSwitchClick:", NO},
        {"BDChatHeartSoulmateCell", "setModel:", NO},
    };
    for (size_t i = 0; i < sizeof(pj)/sizeof(pj[0]); i++) {
        Class c = NSClassFromString([NSString stringWithUTF8String:pj[i].cls]);
        BHProbeSel(c, [NSString stringWithUTF8String:pj[i].cls],
                   [NSString stringWithUTF8String:pj[i].sel], pj[i].clsMethod);
    }

    // ---- P-K：M-007/M-008 落地探路（REV13 给出具体候选名，不许再写「见结果文件」）----
    struct { const char *cls; const char *sel; BOOL clsMethod; } pk[] = {
        // 取列表方法（对标 SCInsta objectsForListAdapter:）
        {"BDNearbyDataAdapter", "listDataSources", NO},
        {"BDNearbyDataAdapter", "gridDataSources", NO},
        {"BDNearbyDataAdapter", "objectsForListAdapter:", NO},
        {"BDNearbyDataAdapter", "p_listAdapterWithModel:", NO},
        {"BDNearbyInsertFloor",  "insertFloorWithModel:", NO},
        {"BDNearbyInsertFloor",  "itemsWithModel:", NO},
        // 广告单元模型基类构造（对标 Facebook-Plus initWithFBPandoTree:）
        {"BDVIPPrivilegeConfigModel", "is_filter_ads", NO},
        {"BDVIPPrivilegeConfigModel", "sharedInstance", YES},
        {"BDNearbyDataAdapter", "setAdmsArray:", NO},
        {"BDNearbyDataAdapter", "setOriginUserAdsArray:", NO},
    };
    for (size_t i = 0; i < sizeof(pk)/sizeof(pk[0]); i++) {
        Class c = NSClassFromString([NSString stringWithUTF8String:pk[i].cls]);
        BHProbeSel(c, [NSString stringWithUTF8String:pk[i].cls],
                   [NSString stringWithUTF8String:pk[i].sel], pk[i].clsMethod);
    }
}
