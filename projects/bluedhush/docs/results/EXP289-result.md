# EXP289 结果（对应 TB-20261226-03）

- 分支 `exp289-capsule-remote-fix` @ `2dda77c3`；三件套 SHA：deb `7b6fbdd90a7fd7e4d3d013a30c33a93577558ff107f94a4295825c9e7dc6a633` / dylib `b08f07f7c13cfda9d28c90aa54ca3330b825173fc88a06bcac1129b1f9a8d23b` / plist `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- delivery_check：过（三件套齐全、命名 BluedHush.deb/.dylib/.plist、dylib 最高 tag `076ALBUMCITY289`、SHA 与上述一致）

## ① 遥控器（上仓 + 自验入口）
- 新增独立模块 `BHRemote.m/.h`，并编入 `BluedHush_FILES`；客户端 `tools/bhremote.py`。
- 端点：`/ping`、`/info`、`/screenshot`、`/tap`（GET/POST）、`/swipe`、`/tree`、`/log?lines=`；端口默认 **8765**（被占自动顺延，`/info` 返回实际端口），坐标 pt，`/info` 返回 scale。
- 开关 `BHSwitch_remote_control` 默认关（BHSettings 注册 `@NO`，面板「增强」组「遥控器」）；关开关轮询线程关闭 listener，打开才 bind。
- 口令读 `NSUserDefaults BHRemoteToken`，不写死进仓/不进日志；无口令仅允许 `127.0.0.1`，局域网访问需口令。
- `/tree` 由 `BHRemoteTreeJSON()` 导出：每条可见 cell 的 `row/frame/cell_height/content_height/content_bottom/uid_hash`、`labels[{text,frame,tag,hidden}]`、`strip{frame,hidden}`、`capsule{frame,hidden}`。
- **自验状态**：代码与客户端已上仓并编译；设备当前未启动 Blued 进程（部署后 `curl 127.0.0.1:8765/ping` 连接失败，BHOverlay.log 最后仍是 01:43），没有可回写的真实 `/ping`、`/info`、`/screenshot`、`/tap`、`/tree` 输出。自验命令：`BHREMOTE_URL=http://127.0.0.1:8765 python3 tools/bhremote.py ping/info/tree`；爸爸打开 Blued 并开「遥控器」开关后即可生成，绝不拿假输出冒充。

## ② 标签风格/空格（截图实数对账）
- 截图坐标按 1320px 宽、3x scale 换算（440pt 屏）：
  - 当前图1正常胶囊（`66岁・168cm・70kg・匀称・其他`）OCR 文字框 x=0.211→92.8pt，宽=0.404→177.8pt，高=0.015→14.3pt；
  - 图3正确对照（`29岁・176cm・70kg・其他`）x=0.221→97.2pt，宽=0.325→143.0pt，高=0.012→11.5pt；
  - 同型四段（当前 `40岁・176cm・72kg・匀称・1` 0.366→160.9pt vs 图3 `26岁・170cm・85kg・0.5` 0.312→137.3pt）相差约 **24pt**；
- 修改：`" · "` → `"·"`（无空格）；固定字号 11→**10pt**、字色 white 0.28→**0.30**、胶囊高 15→**14**、圆角 4→**3.5**、左右 padding 7+7→**4+4**、底色仍 R243/G246/B255；属性固定最后一项。目标宽高差按上述实测收紧。

## ③ 用户间隔 / 行距
- `g288NeedTotal`（只增不减）改为：`SWAlbumStore160` 收到新 URL 时清该 uid、进页清空；no-room 记录本轮 `y+64+2`，下一次 height 使用。
- `SW284ContentBottom` 跳过自绘胶囊/玻璃全部 tag（88030/88031/88010/88014/88013/88011/88012），只量宿主文字；没相册不预留。
- 截图量测：图1 `66岁`→`40岁` 行距约 0.106×2868/3=**101.3pt**；图3正确对照 `29岁`→`26岁` 约 0.085×2868/3=**81.3pt**，当前多约 20pt，本轮按 no-room 精确行高修。

## ④ 相册计数（EXP287/288 真机基线 + EXP289 探针）
- EXP287 00:10:00：`visible=15 cacheHit=1 fetchReq=4 fetchOk=4 fetchFail=0 empty=4 stripShow=0 stripSkip=7 thumbs=0 glassHit=7 glassMiss=0 sweep=7`
- EXP287 00:10:03：`visible=17 cacheHit=2 fetchReq=0 fetchOk=0 fetchFail=0 empty=0 stripShow=0 stripSkip=12 thumbs=0 glassHit=12 glassMiss=0 sweep=12`
- 全日志：`fetch-req=6`、`fetch-resp=1`、`cache-hit=20`、`strip-show=0`、`strip-skip no-room=22 no-urls=62`；`height row` 多见 `base=80 add=64`、`no-room cellH=144 y=103` / `cellH=167 y=114`。
- EXP289 已埋 `[Album283] summary`（含 `fetchFail/empty`）+ `strip-skip` 原因 + `inline-capsule`/`glass-capsule`；本轮真机数字待爸爸打开 App 后原样回写，不用旧基线冒充 EXP289。

## ⑤ 完整细节对账表（证据 / 当前代码 / 丢失轮次 / 恢复）
| 细节 | 完整版证据 | 当前代码位置 | 丢失轮次（实锤） | 恢复处理 |
|---|---|---|---|---|
| 玻璃三层 ultraThin α0.62 + 白渐变 0.30/0.10/0.20 + 反射带 0.28/0/0.14 | `BHVLocPanel.m:186-337` `bhv_makeGlass`；`glassui/Tweak.xm:31-130` | `SW285BuildInlineCapsule` 调 `BHVLocMakeGlass(3.5)`；`BHSwitch_284_glass_tag` | EXP286 套整行 → EXP287/288 收进自绘胶囊，但 EXP288 `SW284SkinInfo` 不再走行玻璃，旧 `SW284SkinCapsule` 无实际目标 | 在 `tag=88030` 胶囊内新增 `BHVLocMakeGlass`，不依赖 `SW284SkinInfo`；`glass-capsule` 计数 |
| 高光扫过 `BHSweep` / `SW284Sweep` 白 0→0.16→0 clip | `glassui/Tweak.xm:210-228`、EXP287 summary `sweep=7→12` | `SW284Sweep`，`SW285BuildInlineCapsule` 调 | EXP288 收窄到自绘胶囊时漏调（旧 `SW284SkinCapsule` 只在整行 skin 里触发） | 胶囊创建后直接 `SW284Sweep(cap)`，`g285Sweep` 进 summary |
| 背板水 heightfield 166×190、阻尼 0.985、calm 30 帧 | `BHVLocPanel.m` `BHVLocMakeWaterView`；入口 §6 | 未改 `BHVLocPanel.m`、`BHVLocBar.m` | 无（本轮非标签侧；只确认未动） | 不顺手改；EXP289 diff 不含 BHVLocPanel.m/BHVLocBar.m |
| 点击波纹 `BHVLocWaterRipple` 环 26+i*6→148+i*34、扰动 radius10/strength14 | `BHVLocPanel.m` 导出 `BHVLocWaterRipple`；`glassui` `BHRipple` | 未改面板/水模块；标签胶囊不加水面 | 无 | 只确认冻结资产未动 |
| 边缘色散环 红 1.6 α0.42 / 蓝 3.2 α0.32 / 白 1.2 α0.85 | `BHVLocPanel.m` `bhv_applyEdgeFringe`；`BHVLocApplyEdgeFringe` 导出 | `SW285BuildInlineCapsule` 对胶囊内 glass 调 `BHVLocApplyEdgeFringe(glass,3.5)` | EXP288 收窄到胶囊时漏调 | 已恢复；胶囊边缘有红/蓝/白内环 |
| 命中计数 glassHit/glassMiss/sweep | EXP287 `glassHit=7→12 glassMiss=0` | `g285GlassSkin/g285GlassMiss/g285Sweep`；`SW284Sweep`/`SW285BuildInlineCapsule` | EXP288 summary 本轮数字缺席 | 胶囊玻璃命中 `g285GlassSkin++`，未命中 `SW285SkinRow` 路径 `g285GlassMiss++`，扫光 `g285Sweep++` |

## 证据
- 三张截图 OCR/像素：图1/2 胶囊文字有空格、宽约 177.8pt、高 14.3pt；图2 幽灵 `1岁·1` 与宿主 `53 / 170CM 60KG` 上下并存、昵称缺失；图3 目标 `29岁・176cm・70kg・其他` 宽 143pt、高 11.5pt、行距约 81.3pt。
- 代码实锤：EXP288 `SW285BuildInlineCapsule` 扫整个 content 纯数字冒充年龄；`font=ref.font`；`SW284ContentBottom` 不跳 88030/88010；`g288NeedTotal` 清空点缺；`SW284SkinInfo` 只调 `SW285SkinRow` 而该行玻璃在 EXP288 被收窄掉。
- 条几何 54×54/步进60/顶5/圆角8/条高64；water/ripple/edge 参数见 §6。

## 真机待验（对照图3）
1. 遥控器开关开：`/ping`、`/info`、`/screenshot`、`/tap`、`/tree`、`/log` 通；关开关端口断。
2. 每行一颗紧凑同规格胶囊：无空格、无 `1岁·1`、昵称在、无宿主分段上下并存。
3. 连续 10 行行高一致；有相册行高=紧凑+64，条在签名下方；相册 `stripShow>0`。
4. 玻璃三层+边缘色散+高光扫过只在胶囊；`sweep>0`；关玻璃无残留。
5. 无痕、主页/私聊/闪视频无回归。

## 已知未修净 / 风险
- **未真机确认，未写修好**；遥控器 live 自验需 Blued 进程打开后完成（当前设备 log 停在 01:43，端口无监听）。
- `SW285BuildInlineCapsule` 固定 10pt 是按截图量测；若某机型字体渲染差异，需按 `/tree` 的胶囊 frame 再调。
- `BHVLocApplyEdgeFringe` 添加三环可能增加小视图层数；关玻璃开关时不创建。
- 背板水/点击波纹为面板侧冻结资产，本轮只确认未改，不在标签胶囊上叠加水面。
- 相册 `g288NeedTotal` 仍可能因签名行高变化保留一次，重进页/URL 更新会清；真机以 `height row`/`strip-show` 对账。

## 真机结论（爸爸反馈后主线程回写）
待爸爸真机测试反馈。

## 下一轮建议（只建议，等主线程任务书）
- 先让爸爸开「遥控器」开关后跑 `tools/bhremote.py ping/info/tree`，用真实 frame 替换本文截图量测值，再核对胶囊/行高。
- 若 `stripShow` 仍 0，按 EXP289 summary 的 `fetchOk/empty/cacheHit/no-room` 定层，不猜。
