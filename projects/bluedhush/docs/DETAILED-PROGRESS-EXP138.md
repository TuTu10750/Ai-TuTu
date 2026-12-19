# BluedHush 详细进展与对接文档（EXP133 → EXP138，2026-12-19 定版）

> 接手先读：TanTa `bluedhush-exchange/HANDOFF.md` §1 → 本文档 → Ai-TuTu `albumcity138` 分支源码 `projects/bluedhush/`。
> 铁规则：①先查原工程资料对照、再查 GitHub、再动手，不猜；②交付前跑 delivery_check/编译自检；③删文件/花 bolts/不可逆先问 Arue。

## 0. 本轮定版结论（EXP138，076ALBUMCITY138）
- 新增「瞅你咋滴」监控引擎 + 「你瞅啥」后台累计 + 历史浮窗（可进主页）+ 位置变化记录。**Arue 2026-12-19 定版**。
- 只改 `BHSpyWatch.m`（+相对 EXP133 约 +190 行）。核心/定版段未动。
- 三件套：deb 880,942 sha256 `6cbc78df…82cdc`；dylib 1,243,176 sha256 `4eb348a8…fe7a1`；plist 76 sha `8c97ffce…d1b5`。tag `076ALBUMCITY138`。
- 编译线：sg-sgp08.altare.global:32641 `~/Ai-TuTu`，`export THEOS=/root/theos && make package MODULESFLAGS= ARCHS=arm64 DEBUG=0 FINALPACKAGE=1 -j2`。

## 1. 功能规格（现状）
### 1.1 「瞅你咋滴」监控（名单机制）
- 加入：身边页 / 用户主页 长按头像 → 玻璃菜单「瞅他（加入名单）」→ 进名单（NSUserDefaults `BHWatchList127`，数组 {uid,name,avatar}）。
- 开关：`BHSwitch_stalk`(`BHKeyStalk`)，默认关。**开=跑，关=暂停、名单保留**。
- 周期：面板「访问间隔」[数值][分/时/天]（`BHWatchGapVal/BHWatchGapUnit`，默认 30 分）。
- 每名单用户记 5 类事件（存 `Documents/BHStalkData.plist`，每 uid 一条 events 时间线）：
  - 改名：名字变化（非注销/封禁）→「改名:旧→新」
  - 注销：名字含「已注销」→ 注销次数+1（含匹配；主页显示「-用户已注销-」、聊天列表「账号已注销」）
  - 封禁：名字含「已封禁」→ 记「已封禁」（永久；主页「-用户已封禁-」、聊天列表「账号已封禁」）
  - 位置：资料接口 `_location`（距离串如「17.92 km」或地名如「广东 深圳」）+ `_ip_location`（如「上海」）→ 归一显示「位置:17.92km 上海」；km 按 0.1 去重防抖
  - 上下线：`online_state` 翻转 →「上线/下线 + 时间」
- 实时性：在线/改名/位置**看到即记**（身边 cell / 主页 header 一命中立即 diff 记录，不等周期）；位置对不可见用户按「访问间隔」拉资料。
- 查看：点面板名单用户 → 玻璃浮窗（材质动效同面板）看时间线；**浮窗标题「名字 ›」可点 → 进该用户主页**（进主页自动收面板/浮窗）。**禁止弹窗/Toast**。

### 1.2 「你瞅啥」访客累计
- 名单：高频访问你的人，按次数降序；窗口 [数值][分/时/天] 内访问 ≥ N 次才算可疑。
- 后台累计：`SWFetchVisitorsBG` 每 30s 调 `UserHTTPRequest +sharedInstance -getMyVisitorsByPage:success:failure:` 拉 page0/page1，递归找 UserVisitorData 数组 → `SWIngestVisitors`，按服务器 `visitors_time` 去重防刷倍。**不点进来访页也攒**；进页也记（src=page）。
- 查看：点用户 → 浮窗列「第N次访问 · 时间」；标题可点进主页。

## 2. 关键根因（真机踩坑，务必保留）
- **进主页闪退**（EXP135 修）：`sw_headerLayout` 从主页 header 取 uid 时，用户名不在 gProfile（只有身边页浏览过才进缓存）会走「全 ivar 扫描」，对 VC 所有 ivar valueForKey+消息 → 坏指针 SIGSEGV（@try 抓不住信号）。修：只扫 `@` 类型 ivar 用 `object_getIvar` + @try + 类型校验，取不到跳过。**这条极重要，勿回退成 valueForKey 全扫。**
- **位置不记**（EXP137-138 修）：`UserHTTPRequest getUserInformationWithUID:` 返回 **`UserInformation`** 类，**没有 latitude/longitude**；只有 `_distance`(常0)、`_location`(距离串/地名)、`_city_settled`、`_ip_location`。用坐标方案必然取不到。改用 `_location`/`_ip_location` 归一。
- **位置乱**（EXP138 修）：混用了身边页距离「d:19.74」和资料「loc:…」两来源来回跳。现统一资料单源 + human 串。
- **浮窗over主页**（EXP138 修）：面板加在 keyWindow 会浮在所有页上。hook `BDNearbyBViewController viewWillDisappear`→收面板(留 gPanelWanted)、`viewWillAppear`→恢复。
- **主页路由**：正确类是 `BDHomeViewController +homeViewControllerWithUserId:userInfo:`（之前找 BDUserHomePageViewController 等是错类名 → no route）。

## 3. 代码锚点（全在 BHSpyWatch.m）
- 名单/账本：`SWWatchList/SWWatchAdd/SWWatchHas`（BHWatchList127）；`SWLedger/SWIngestVisitors`（BHSpyLedger127.plist）；`SWStalkAll/SWStalkRow/SWStalkSetRow`（BHStalkData.plist）。
- 捕获：`SWCaptureUser`（身边/主页，记 name/online 实时）、`SWSnapFromLive`、`SWFetchProfile`（HomeDataProvider instance）。
- 位置：`SWParseKm`、`SWPosFromProfile`（_location→km/地名 + _ip_location）、`SWFindCoords`（兜底经纬度，一般无）。
- 处理：`SWProcessSnap`（diff+事件，仅 dirty 落盘）、`SWProcessUid`、`SWWatchTick`（周期轮询）、`SWFetchVisitorsBG`。
- 视图：`BHSpyPanel`（双面板）、`SWShowGlassTimeline`（玻璃浮窗）、`SWShowWatchHistory`、`SWShowSpyHistory`、`SWOpenUserHome`（BDHomeViewController 路由）。
- 入口/开关：`SWEntryBtn` 警察小人（挂 BDNearbyBViewController view）、`watchSwitch/spySwitch`；install `BHSpyWatchInstall`。
- 钩子：BDNearbyListTableViewCell setUser/prepareForReuse/layoutSubviews；RecentlyVisitorViewController viewWillAppear；BDHomePageHeaderView layoutSubviews；BDNearbyBViewController viewWillAppear/viewDidLayoutSubviews/**viewWillDisappear**；UserHTTPRequest(不hook，仅调用)。
- 日志标记：`[BHSpy] v138 …`（stalk cycle / stalk uidHash nm ev pos src / stalk profile pos human / spy ingest src / spy bg fail / open home pushed / emoji pill hidden）。

## 4. 已知限制（下轮可优化）
- 资料 API 无经纬度 → 位置只能到「距离/城市串」粒度；同城内小范围微调可能分辨不出。
- 后台访客只拉 page0/page1；更久历史需进来访页（src=page 全量补）。
- 位置对"不可见用户"是按访问间隔拉，非实时；身边可见用户在线/改名实时。

## 5. EXP134→138 迭代史
- EXP134：第一版监控引擎（live capture + profile 兜底 + 事件落盘 + 浮窗）。真机：面板壳正常、监控跑起来（stalk cycle），无回归问题。
- EXP135：①你瞅啥点用户→访问时间浮窗；②修进主页闪退（header ivar 全扫 SIGSEGV，改对象 ivar）；③面板 badge 由写死「未接入」改动态。真机：浮窗OK、闪退仍在来访/聊天→由 EXP137 header 修彻底。
- EXP136：①去「（占位）」；②你瞅啥后台 API 拉取；③实时记录；④位置兜底。真机：发现资料无经纬度（关键）。
- EXP137：①浮窗点名字进主页（BDHomeViewController 路由）；②位置改 _location/_ip 兜底 + 日志；③后台访客 page0+1/30s。真机：位置有了但乱。
- EXP138：①位置统一资料单源、human 清洗「位置:17.92km 上海」；②浮窗进主页收面板/回身边页恢复。**定版。**

## 6. 成品与留档
- Ai-TuTu `albumcity138` 分支 `projects/bluedhush/`：源码 `BHSpyWatch.m` + `MANIFEST-exp138.md` + 本文件 `docs/DETAILED-PROGRESS-EXP138.md`。
- 三件套：TanTa `bluedhush-exchange/builds/`（BluedHush.deb/.dylib/.plist）；本地 `~/workspace/exp138/out/`。
- 结果：TanTa `bluedhush-exchange/results/album-city-138.md`。
