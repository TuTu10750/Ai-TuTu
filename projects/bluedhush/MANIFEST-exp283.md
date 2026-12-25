# MANIFEST-exp283（076ALBUMCITY283）2026-12-25

## 基线
- 分支：`albumcity282` 头 `14240545`（该头含 TB-20261225-01 任务书；代码基线为 `3c4ad84b`，标签修正版 `8dbae4c7`）
- 本轮分支：`exp283-album-strip-fix`
- 任务书：`docs/taskbooks/TB-20261225-01-album-strip-fix.md`

## 本轮改动（仅 `projects/bluedhush/BHSpyWatch.m`）
1. **四层探针 `[Album283]`**：fetch-req / fetch-resp / cache-hit / strip-show / strip-skip / summary 全套；uid 只打 hash 后 4 位；strip-skip reason 固定 `no-room|no-urls|switch-off`。
2. **行高**：`sw_rowHeight160` 恢复加高（EXP195 正确半），条件写死三条：总开关开 && height 子开关开 && strip 子开关开 && 该行 uid 缓存 `urls.count>0`。加高量 **64pt**（原版 `HushNAStripView` 自身高度 64，见证据）；无图/未取到/负缓存一律原高；条建不出 `strip-skip` 时进入 `g283StripFail`，下一次行高查询回滚为原高，不留空白顶位。行高只读 `gRowUid160` 的 row→uid 映射，不调用 `cellForRowAtIndexPath`。
3. **取图队列**：`SW194FetchAlbum` 改为 `SW194FetchAlbumPriority(uid, front)`，inflight 上限 2，超限入队不丢弃；队列去重，可见行可插队；失败/异常不负缓存，最多 3 次重试，退避 `4s×attempt`（第1次4s、第2次8s、第3次12s）；空结果才记负缓存。装饰处每行无图入队 + `SW171ProactiveVisible` 可见行兜底共用同一队列。
4. **photowall 死路修复**：`SW165PhotowallFetch` 未真发请求（无模板/无请求/负缓存）时不再 `return YES` 堵兜底；`SWFetchAlbumPage` 双源关分支在 photowall 未发时落到 `SW194FetchAlbumPriority`。双源 `BHSwitch_167_album_dual` 保持默认关。
5. **条几何按原版**：缩略图 `54×54`、步进 `60`、顶 `5`、圆角 `8`、间隔 `6`，条自身高 `64`；最多 6 张。条挂在签名下方（`SW180StripY` 展开行返回 `cellH-64`，未展开行走原签名逻辑）；`SW166Badge` 门限/位置随新条高调整。
6. **缓存来源**：`g283CacheSrc` 记录 `pics_v2|model|sniff|album194`，L3 日志可区分来源；`SWAlbumStore160` 收到图后清 `g283StripFail`。
7. **行高目标类复核**：原版 `HushNearby.m` hook 注册表明确 `BDNearbyMakeFriendsSubPageController -tableView:heightForRowAtIndexPath:`（0x139e9c）与 `-tableView:cellForRowAtIndexPath:`（0x139a00）；本轮显式安装该 delegate 的行高和 cellForRow 钩子，动态安装只允许类名含 `Nearby` 且排除 `Menu`/`TopFix`，避免再装到筛选菜单表。

## 证据
- 原版 `OriginalHush.dylib`（SHA256 `faba6aec494070fad3bd402de159842b93472da6e7f52fc6f4d9c443ca7d717c`）`HushNAStripView -configureWithURLs:` 反汇编：`fmov 60.0`（步进）、`fmov 54.0`（宽/高）、`fmov 5.0`（顶）、`fmov 8.0`（圆角）、`fmov 64.0`（条自身高）；内容宽 `count*60-6+12`。
- 原版 `HushNearby.m` hook 注册表：`BDNearbyMakeFriendsSubPageController` 行高/cellForRow 方法地址；`_HushNARowExtraHeight` 返回条自身高度 >0.5 才加。
- 源码实查：`sw_rowHeight160` 原 `if(0)` 关死；`SW194FetchAlbum` 原 `g194Inflight>=2` 直接 return 丢弃；`SW165PhotowallFetch` 无模板 return YES；条旧几何 48/54/x87/stripH48。
- 测试机 `hush_album_pics_v2.json` 300 条均有图（300 with pics），可用于缓存命中验证。

## 构建
- 构建机：`sg-sgp08.altare.global:32641`，`/root/Ai-TuTu/projects/bluedhush`，`THEOS=/root/theos`
- 命令：`make package -j1 ARCHS=arm64 _THEOS_DARWIN_CAN_USE_MODULES=0`
- 产物：
  - `BluedHush.dylib` 2,544,368 B，SHA256 `a51c5a5407f87c65ab8bb5bde77def9805456e0951d6bf7ec3df3ffcabcb5707`
  - `BluedHush.deb` 1,220,716 B，SHA256 `61bc704e09a25d927bb83565b04881bcccc25454ebe802839a8658ac4168f41e`
  - `BluedHush.plist` 76 B，SHA256 `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`

## 真机待验（爸爸照任务书 §5）
1. 进身边页缓存用户签名下方立即出方图（不等滚动）。
2. 无缓存新用户后台逐个取，取到一个出一个，不进主页。
3. 无相册用户原间距紧凑，无空白预留/顶位。
4. 有相册行 54×54 一排、间距均匀、不压签名/标签。
5. 滚动不串人、不闪、不卡、不崩。
6. 访问记录无新增（无痕）。
7. 日志 `[Album283] summary` 四项可对上；关 height 子开关回紧凑原样；关总开关条全撤。
