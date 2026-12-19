# BluedHush 追踪功能交付说明（076ALBUMCITY116）

本文档为最终交付说明，只记录**最终实现**、接口、算法、UI 与验收方式，不包含试错过程。

---

## 1. 交付物

| 文件 | 说明 |
|---|---|
| `bluedhush-src-076ALBUMCITY116.tar.gz` | 完整 Theos 工程（`projects/bluedhush`，排除构建产物与 IPA） |
| `BluedHush.deb` | 安装包（rootless，arm64） |
| `BluedHush.dylib` | 注入动态库（已 strip，`076ALBUMCITY116`） |
| `BluedHush.plist` | 注入配置 |
| `README-076ALBUMCITY116.md` | 本文档 |

- 代码仓库：`TuTu10750/Ai-TuTu`，分支 `albumcity116`，合并后 main `dc0c5d09d7bcd02d67a8451d51d1002353488125`
- 交付仓库：`TuTu10750/TanTa`，`bluedhush-exchange/builds/` 与 `bluedhush-exchange/results/album-city-116.md`
- Tag：`076ALBUMCITY116`

---

## 2. 功能位置

- 入口：悬浮面板 → 「定位」分组 →「追踪›」
- 设置面板：`BHTrackPanelController`（300 宽玻璃卡）四行开关：
  - 位置追踪 `BHTrackModeLocation`
  - 物理追踪 `BHTrackModePhysical`
  - 快速定位 `BHTrackModeInstant`
  - fold 精确坐标（试验）`BHTrackFoldCoord`
- 三模式互斥；fold 独立。设置只存本地偏好。
- 目标主页：`BDHomePageHeaderView` 的「关注」左侧注入单按钮，只显示当前开启模式；点击进入解算流程（加载窗 → 结果卡）。

---

## 3. 设置键

```
BHTrackModeLocation   // 位置追踪
BHTrackModePhysical   // 物理追踪
BHTrackModeInstant    // 快速定位
BHTrackFoldCoord      // fold 精确坐标（试验）
```

宿主偏好键（对照原版）：
```
switch_track / switch_physical_track / switch_track_instant / switch_fold_coord
```

---

## 4. 解算总览

两条通道，按优先级：

1. **fold 精确通道（0.00）**
   - 请求头：从宿主实时请求捕获（`NSMutableURLRequest setValue:forHTTPHeaderField:` / `setAllHTTPHeaderFields:`），大小写不敏感取值
   - 步骤（全部 `social.irisgw.cn`）：
     1. `POST /users/private/add_fold_chat`，JSON `{"target_uid": uid}`
     2. 等待 0.5s
     3. `GET /users/private/fold_list?is_info=1`
     4. 回包按 uid 递归取 `lat/latitude` 与 `lng/lon/longitude`
     5. `POST /users/private/del_fold_chat`，同 body（取关）
   - 命中：精确坐标，结果残余 0.00，自动写入虚拟定位并同步服务端
   - 未命中：立即回调失败，不阻塞，进入 argo

2. **argo 距离 + 三边测量（0.01 下限）**
   - 距离提供 `fetchDynamicDistance(uid, token, lat, lng)`：
     1. `GET https://argo.blued.cn/users?sort_by=nearby&latitude=..&longitude=..&limit=1&llhook_ignore=1`（header `authorization: token`）
     2. `sleep(0.2)`
     3. `GET https://argo.blued.cn/users/<uid>/basic?llhook_ignore=1`
     4. 读 `data[0]`：`is_hide_distance==0 && distance>0.001` → 用该值（km）
     5. 否则 `GET /users?sort_by=nearby&...&limit=100&llhook_ignore=1`，按 uid 找 distance
   - 步长（`locateFastAnalytic`）：
     `r>100→50km；>20→10；>5→2；>0.01→0.6r；否则 0.005`
   - 探针：北 `lat+step/111.32`，东 `lng+step/(111.32·cos lat)`
   - 三边测量：
     `xE=((r0²-rE²)+off²)/(2·off)`
     `yN=((r0²-rN²)+off²)/(2·off)`
     新点 `lat+yN/111.32`、`lng+xE/(111.32·cos lat)`
   - 收敛：`<0.001km` 最优；实际服务端 distance 最小非零 0.01km（10m 量化），因此 argo 结果通常 0.00~0.01
   - 模式差异：物理 3 轮 + 精修；位置/快速 2 轮

> 结论：要稳定 0.00 用 fold；argo 受服务端 10m 量化限制。

---

## 5. 定位到此 / 服务端同步

`bh_track_apply_location(lat, lng)`：
1. `BHVLocSetTarget(lat,lng)` 写入虚拟定位
2. `BHVLocPrimeHost()` 写宿主定位缓存
3. `BHVLocBarSetVirtualAddr` 刷新顶栏地址
4. `BDLocationService startLocationWithCompletion:` + `p_startLocation`
5. 刷新主页 `loadUserInfoData`、列表 `p_headerRefreshWithCallbackApi`
6. 用 argo `limit=1&lat/lng=结果` 同步服务端位置（`locate sync server target`）

结果卡按钮：
- 定位到此：执行上述流程
- 空降地图：系统 Maps（`maps://`）
- 重新解算：同 uid/模式重跑

---

## 6. UI 规格（最终版）

**加载窗**
- 300×246、圆角 38 玻璃卡；标题=模式名；副文「隐藏距离处理 · UID ——」；菊花；「正在验证候选位置…」；取消胶囊
- 最短 1.6s 展示；结果完成即切换；取消/点空白中断，generation 丢弃迟到结果

**结果卡**
- 宽 `min(348, 屏宽-20)`、高 440、圆角 38
- 标题「◎ 对方位置 · 模式名」+ 关闭胶囊
- 地图区：示意路网、圆角 26；图钉为**正立水滴**（圆 + 底三角，白 3px 描边）
- 图钉下文字：**「找到你了！」**（80 宽、居中）
- 左上状态「✓ 精确收敛 · 残余N米 · 探测N次」
- 左下坐标胶囊
- 底部三按钮：定位到此 / 空降地图 / 重新解算
- 果冻落钉 + 落地推水（4 圈涟漪 + 水波 + 高光扫过）

**动效/材质**
- 复用虚拟定位面板：`bhv_makeGlass` / `bhv_applyEdgeFringe` / `BHVWaterView` / `BHVGlassSwitch` / `BHVLocSweepOnce`
- 展开 .42s spring .88/.25；收起 .35s；高光 .5s；按压 .94/.86；toast .22/1.3/.22
- 不门控减弱动态

---

## 7. 关键源码

| 文件 | 内容 |
|---|---|
| `BHVLocPanel.m` | 追踪面板、主页按钮、加载/结果卡、argo 距离、三边测量、fold raw、定位应用 |
| `BHTarget.m/.h` | 请求头捕获、列表候选（不受追踪影响） |
| `BHVirtualLocation.m` | 虚拟定位写入/触发 |
| `BHVLocBar.m` | 顶栏地址刷新 |
| `BHVLocPanel.h` | 对外接口 |
| `Tweak.xm` | 模块 install 顺序 |

核心函数：
```
bh_track_run / bh_track_run_argo / bh_argo_get / bh_argo_distanance_once
bh_track_fold_raw / bh_track_fold_try
bh_track_apply_location
BHLoading/Result flow: showLoadingForMode: / applyResultOk / showResult
```

---

## 8. 编译

依赖：Theos、iOS SDK、arm64。

```sh
make clean
make -j1 package DEBUG=0 MODULESFLAGS= ARCHS=arm64
```

产物：`rootless/com.aitu.bluedhush_*_iphoneos-arm64.deb`、`.theos/obj/arm64/BluedHush.dylib`。

---

## 9. 验收

1. 面板开「物理追踪」（或位置/快速），进他人主页，点「物理追踪」按钮
2. 若 fold 命中：日志 `fold raw add/list/del code=200`，结果残余 0.00，自动落位
3. 若 fold 未命中：`route=argo`，8–11 秒出结果（argo 0.01 为服务端下限）
4. 点「定位到此」：顶栏地址跳到目标、主页/列表距离刷新、`locate sync server target`
5. 图钉正立，钉尖下显示「找到你了！」

日志关键行：
```
[BHTrack] fold raw add code=200
[BHTrack] fold raw list code=200 lat=… lng=…
[BHTrack] fold raw del code=200
[BHTrack] route=argo
[BHTrack] argo done ok=1 residual=…
[BHTrack] locate sync server target
```

---

## 10. 已知边界

- argo 的 distance 由服务端计算，最小非零粒度 0.01km；要 0.00 需 fold 命中。
- fold 会临时关注目标再取关（原版行为）；请保留 fold 开关开启以获得 0.00。
- 结果卡地图为示意路网；「空降地图」打开系统 Maps。
- 追踪只作用于当前打开的目标主页；不改变其他模块行为（来访页、访客链、虚拟定位面板保持原状）。

---

## 11. 最终结论（真机日志）

2026-12-19 真机 `BHOverlay_13.log`，两次完整 fold 链路：

```
13:05:23 fold raw add code=200
13:05:24 fold raw list code=200 len=10951 lat=31.241957 lng=121.447052
13:05:24 fold raw del code=200
13:05:24 fold hit exact 31.241957,121.447052
13:05:25 locate sync server target
13:05:25 flow solve ok=1 residual=0.0000 probes=0
---
13:06:40 fold raw add code=200
13:06:41 fold raw list code=200 len=10984 lat=31.266971 lng=121.466084
13:06:41 fold raw del code=200
13:06:41 fold hit exact 31.266971,121.466084
13:06:42 locate sync server target
13:06:43 flow solve ok=1 residual=0.0000 probes=0
```

结论：

1. fold 精确通道成功：add/list/del 全部 200，0 次距离探测，残余 `0.0000`，直接 0.00。
2. 定位到此执行 `locate sync server target`，服务端位置同步到精确坐标。
3. argo 通道作为未命中兜底，实测 `argo done residual=0.0100`；该值为服务端 10m 量化下限，属于预期行为。
4. 图钉正立，「找到你了！」位于钉尖；坐标、残余、探测次数与结果卡一致。
5. 最终交付版本 `076ALBUMCITY116`，通过真机验收。