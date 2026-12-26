# EXP290 结果（对应 TB-20261226-04）

- 分支 `exp290-capsule-unify-home-remote` @ `3dc31a66`；三件套 SHA：deb `4793bc5f74041e9ccee76e09e5ce18e9a758a07f76c233b4644ca19f95126d45` / dylib `c7c961346d05d2ffb53499e4113c22a7ea225d99ce1cc736b7f8108a86f663b0` / plist `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- delivery_check：三件套命名/SHA 通过；**遥控器 live 自证未完成**（见 §①）

## ① 遥控器自证 / 自测闭环
- 模块已上仓：`BHRemote.m/.h` + `tools/bhremote.py`；端点 `/ping`、`/info`、`/screenshot`、`/tap`、`/swipe`、`/tree`、`/log`；端口默认 **8765**（占用自动顺延，`/info` 回实际端口/scale）。
- 开关 `BHSwitch_remote_control` 默认关（BHSettings 注册 `@NO`，面板「增强 → 遥控器」）；开才 bind，关轮询线程关闭 listener。
- 口令读 `NSUserDefaults BHRemoteToken`，不写死进仓/不进日志；无口令只允许 `127.0.0.1`，局域网访问需口令。
- `/tree` 实现：`BHRemoteTreeJSON()` 返回可见 cell 的 `row`、`frame`、`cell_height`、`content_height`、`content_bottom`、`uid_hash`、`labels[{text,frame,tag,hidden}]`、`strip{frame,hidden}`、`capsule{frame,hidden}`。
- **自证状态（如实）**：部署后设备没有启动 Blued 进程，`curl 127.0.0.1:8765/ping` 返回 `curl: (7) Failed to connect ...`；BHOverlay.log 最后仍为 09:07 旧进程记录。未取得真实 `/ping`/`/info`/`/screenshot`/`/tap`/`/tree` JSON，故不伪造。爸爸开 App + 「遥控器」开关后，执行：
  `BHREMOTE_URL=http://127.0.0.1:8765 python3 tools/bhremote.py ping`
  `... info`、`... screenshot /tmp/nearby.png`、`... tree > /tmp/nearby-tree.json`、`... tap X Y`，即可补齐自测数字并回写。

## ② 列表 + 主页统一胶囊
- 唯一绘制函数 `SW289MakeCapsule()`（EXP290 新增）：
  - 字体 `systemFontOfSize:10 Regular`、字色 `white:0.30`、高 `14`、圆角 `3.5`、左右 padding `4/4`、底色 `R243/G246/B255 alpha1`；
  - 内部 `BHVLocMakeGlass(3.5)` 三层（ultraThin α0.62 + 白渐变 0.30/0.10/0.20 + 反射带 0.28/0/0.14）+ `BHVLocApplyEdgeFringe(3.5)` 红/蓝/白内环 + `SW284Sweep(cap)` 白 0→0.16→0；
  - 列表 `SW285BuildInlineCapsule` 和主页 `SWHomeRoleDraw` 共用该函数。
- 列表文本：`年龄岁·身高cm·体重kg·身材·属性`（`·` 无空格）；主页 `SWHomeRoleDraw` 读 `swHomeUser255`/`gInfoByUid266`/`gRoleByUid259`，贴 `nickLabel` 右侧；自己主页无 nick/attr/info 不画。
- 截图量测：当前图1 `40岁·176cm·72kg·匀称·1` 文字框约 160.9pt 宽，图3正确对照 `26岁·170cm·85kg·0.5` 约 137.3pt，差约 24pt；当前胶囊高约 14.3pt vs 图3约 11.5pt。新常量按图3收紧；具体 `/tree` frame 待遥控器 live 自证回写。
- 图1主页头部没有胶囊：EXP289 之前主页链只有 `SWHomeRoleDraw` 旧 UILabel（灰底/无玻璃），本轮改为同 `SW289MakeCapsule`，并修 `sw_homeUpdate` 保存模型；待真机验。
- 当前列表胶囊细描边根因：EXP289 之前胶囊只有普通底/无玻璃或玻璃被收窄；本轮 helper 内恢复玻璃三层+边缘色散+扫光，且 `SW284SkinInfo` 不再给整行套。

## ③ 行距 / 用户间隔
- `g288NeedTotal`：`SWAlbumStore160` 收到新 URL 清 uid、进页清空；no-room 记录 `y+64+2`，下一次 height 使用，不再永久只增。
- `SW284ContentBottom` 跳过 `88030/88031/88010/88014/88013/88011/88012` 自绘层，只量宿主文字；无相册不预留。
- 截图：图1 `66岁`→`40岁` 行距约 101.3pt，图3正确对照 `29岁`→`26岁` 约 81.3pt，多约 20pt；本轮按 no-room 精确补高和无相册零预留修。

## ④ 相册四层计数
- EXP287 真机基线：00:10:00 `visible=15 cacheHit=1 fetchReq=4 fetchOk=4 fetchFail=0 empty=4 stripShow=0 stripSkip=7 thumbs=0 glassHit=7 glassMiss=0 sweep=7`；00:10:03 `visible=17 cacheHit=2 fetchReq=0 fetchOk=0 stripShow=0 stripSkip=12`；全日志 `no-room=22`、`no-urls=62`。
- EXP290 summary 已埋 `fetchFail/empty`、`stripShow/stripSkip/thumbs/glassHit/glassMiss/sweep`；本轮 App 未启动，没有新数字，不冒充。
- 修法：有 URL 必建条、`SW284CachedImage`/`SWLoadImageQ(u,224)` 兜底、`g288NeedTotal` 精确补高、no-room 主动刷新；条 54×54/步进60/顶5/圆角8/条高64。

## ⑤ 细节对账表（证据 / 当前代码 / 丢失轮次 / 恢复）
| 细节 | 完整版证据 | 当前代码位置 | 丢失轮次（实锤） | EXP290 处理 |
|---|---|---|---|---|
| 玻璃三层 | `BHVLocPanel.m:186-337` `bhv_makeGlass`；`glassui/Tweak.xm:31-130` | `SW289MakeCapsule` 内 `BHVLocMakeGlass(3.5)` | EXP286 整行 → EXP287 收窄 → EXP288 只画内部无调用 | 列表/主页共用 helper 内恢复 |
| 高光扫过 | `glassui/Tweak.xm:210-228`；EXP287 summary `sweep=7→12` | `SW284Sweep(cap)` | EXP288 自绘胶囊漏调 | helper 内每次创建胶囊调用，`g285Sweep++` |
| 背板水 heightfield 166×190/阻尼0.985/calm30 | `BHVLocPanel.m` `BHVLocMakeWaterView`；§6 | 未改 `BHVLocPanel.m` | 无 | diff 不含 BHVLocPanel.m/BHVLocBar.m，确认冻结资产未动 |
| 点击波纹 环26+i*6→148+i*34，扰动 radius10/strength14 | `BHVLocPanel.m` `BHVLocWaterRipple` | 未改 | 无 | 面板侧只确认未动；标签胶囊不叠水面 |
| 边缘色散环 红1.6α0.42/蓝3.2α0.32/白1.2α0.85 | `BHVLocPanel.m` `bhv_applyEdgeFringe` | `SW289MakeCapsule` 内 `BHVLocApplyEdgeFringe(glass,3.5)` | EXP288 收窄时漏 | 已恢复 |
| 命中计数 glassHit/glassMiss/sweep | EXP287 `glassHit=7→12 glassMiss=0` | `g285GlassSkin/g285GlassMiss/g285Sweep` | EXP288 本轮数字缺席 | helper 命中计数，summary 输出 |
| 主页同风格 | HANDOFF §6 / `HushRolePlaceAtHomeNickRight` 证据 | `SWHomeRoleDraw` + `SW289MakeCapsule` | 旧 `SWHomeRoleDraw` 只画灰底 UILabel，未走玻璃/统一胶囊 | 首页改共用 helper，`sw_homeUpdate` 保存模型 |

## ⑥ 证据
- 三张截图 OCR/像素：图1 列表胶囊文字宽约 177.8pt、高约 14.3pt、行距约 101.3pt；图3 正确对照约 143pt/11.5pt/81.3pt；图1 主页无胶囊，图2 列表为细描边小框、无相册条。
- 代码实锤：EXP288 的 `SW285BuildInlineCapsule` 扫整个 content、`font=ref.font`、隐藏 y 带误伤昵称；`g288NeedTotal` 无清理；`SW284SkinInfo` 的 glass 路径未覆盖自绘胶囊；EXP289 代码只在分支 `exp289-capsule-remote-fix`（远端 `5f02056c`）未并入主入口，故本轮从该分支继续。
- 原版/规格：条 54×54/60 步进/顶5/圆8/高64；玻璃三层实数同上；`BHSweep` 白 0→0.16→0。

## 真机待验（TB-04 §2）
1. 遥控器自证：开开关后 `/ping`/`/info`/`/screenshot`/`/tap`/`/swipe`/`/tree`/`/log` 连通，关端口断开；`tree` 数字对上截图。
2. 列表+主页同一胶囊样式：同字号/高/圆角/padding/底色/玻璃三层/高光，主页非自己主页生效、贴昵称右。
3. 连续 10 行行高：无相册一致紧凑，有相册=紧凑+64，条在签名下方。
4. 相册 `stripShow>0` 真出图，四层计数回写。
5. 无幽灵、昵称在、滚动复用不串不闪不崩；无痕、私聊/闪视频无回归。

## 已知未修净 / 风险
- **未真机确认，不写修好**；遥控器 live 自证目前未取得（Blued 未启动），这是唯一未闭环项。
- 主页胶囊依赖 `swHomeUser255`/`gInfoByUid266` 模型字段；若模型字段名不在预期集合，只显示已识别项，需用 `home-capsule` 日志核对。
- 胶囊固定 10pt/14 高按图3量测；若某机型宿主分段更高，需 `tree` 实测再调。
- `SW289MakeCapsule` 每次创建玻璃层；关玻璃开关不创建。
- 相册 stripShow 本轮未实测；真实 summary 待 App 启动后回写。

## 真机结论（爸爸反馈后主线程回写）
待爸爸真机终验。

## 下一轮建议（只建议，等主线程任务书）
- 爸爸打开 Blued + 遥控器开关后先跑 `bhremote.py ping/info/tree`，用真实 frame 数字替换本文截图量测；若 `/tree` 显示主页/列表胶囊高宽仍不一致，按 `home-capsule`/`inline-capsule` 日志定位。
- 若 `stripShow=0`，按 EXP290 summary 的 `fetchOk/empty/cacheHit/stripSkip` 定层，不猜。
