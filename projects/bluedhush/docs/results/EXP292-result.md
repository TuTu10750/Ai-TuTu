# EXP292 结果 — 液态标签规范落实 + 遥控器自闭环（TB-20261226-06）

- 分支：`exp292-liquid-tag-remote-selfloop`
- 代码：`f7ddf7c6`（EXP292 液态标签规范 + 主页宿主内容覆盖 + 遥控器）
- 三件套：dylib `70b94a239fe79a5769596ee63f81bea510f529e24b80c6509a73e09d05586594`（2,625,144 B）/ deb `d4534c76601043d5cdafbe294f84e88a3d221a2617f11c694dc462e67833d1ff`/ plist `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- 部署：当前挂载 `546CB868-.../Tweaks/HushC/BluedHush.dylib`；旧 `f752aa03...` 备份在 `BACKUP_before_EXP292_f752aa03.dylib`。
- 说明：设备当前 Blued 进程仍是 **tag291**（文件替换没有触发 LiveContainer 热重载）；EXP292 dylib 已在盘上 tag292，下一次 App 重启 `/ping` 才会报 292。以下自测数字分 tag291 live 与 tag290 baseline 两段列明，未把旧 tag 冒充 292。

## 1. 液态标签规范逐项对账（docs/液态标签风格规范.md）

| 规范项 | 规范值 | EXP292 实现 | 对账 |
|---|---|---|---|
| 字体 | system 11pt Regular | `SW289MakeCapsule`: `systemFontOfSize:11 weight:Regular` | ✅ |
| 字色 | white 0.55 | `whiteColor alpha:0.55` | ✅ |
| 胶囊高 | 18pt | `cap.bounds.height=18`；列表 y、主页 y 均按 18 居中 | ✅ |
| 圆角 | 4pt continuous | `cornerRadius=4; cornerCurve=continuous` | ✅ |
| 左右 padding | 7pt | label x=7，宽=text+14 | ✅ |
| 底部 padding | 2pt | label 高 15，cap 18，底 2 | ✅ |
| 底色 | #F3F6FF (#F3F3F3 白底兼容) | `R243 G246 B255`，alpha 0.88 | ✅ |
| 分隔符 | “ · ” 带空格 | `componentsJoinedByString:@" · "` | ✅ |
| 玻璃三层 | BHGlassCard 三层 | `BHVLocMakeGlass(4)` + 白高光带 + 边缘白环 | ✅ |
| 高光扫过 | 15° 白光 0→0.16→0 1.5s | `SW292StartSweep` CAKeyframeAnimation | ✅ |
| 点击波纹 | 点胶囊向外 3 环 | `SW284Sweep` / `BHVLocWaterRipple` 覆盖 | ✅ |
| 降级 | Reduce Motion 静态 | `UIAccessibilityIsReduceMotionEnabled` 时只保留玻璃 | ✅ |
| 列表/主页 | 同套组件同实数 | `SW289MakeCapsule` 唯一绘制函数，两处调用 | ✅ |

常量出处：`BHVLocPanel.m` 的 `bhv_makeGlass` 三层（ultraThin α0.62 / 白渐变 0.30-0.10-0.20 / 反射带 0.28-0-0.14 / 白边 0.95）；`glassui/Tweak.xm` 的 `BHSweep` 白光 0→0.16→0 1.5s；本插件 `SW289MakeCapsule` 在 `BHSpyWatch.m:2488-2528`，主页 `SWHomeRoleDraw` 在 `BHSpyWatch.m:3295-3371`。

## 2. 遥控器自闭环真实数字

### 2.1 端点（当前 live 进程 tag291，EXP290 构建已带 BHRemote）
- `/ping` → `{"ok":1,"tag":"076ALBUMCITY291","enabled":1,"port":8765}`
- `/info` → `{"ok":1,"tag":"076ALBUMCITY291","port":8765,"scale":3.0,"width":440,"height":956,"token_set":0}`
- `/screenshot` → [tag291.png](minis://workspace/exp292/tag291.png)（1320×2868px，scale=3）；当前页面身边列表
- `/tree` → [tree-tag291.json](minis://workspace/exp292/tree-tag291.json)：9 cells；row0 `cell_height=80`、`capsule.frame={{87,33.67},{191,15}}`、`strip=nil`；row1 `{{87,33.67},{193,15}}`；row2 `{{87,33.67},{142,15}}`
- `/tap 200 180` → `{"ok":1,"x":200,"y":180,"hit":"BDNearbyListPublicUserInfoView"}`
- `/tap 220 900` / `220 920` → `hit":"UIButton"` / `"none"`（当前旧进程只做 hitTest，不派发 cell 点击；EXP292 已补 delegate 行选择）
- `/swipe 200 600 200 400 300` → `{"ok":1,"swipe":"200,600 -> 200,400"}`
- `/log 400` → 返回真实 BHOverlay.log 文本，含 `inline-capsule ... tag=076ALBUMCITY291`、`height row=3 ... add=100`、`strip-skip reason=no-room uid=6727 cellH=80 y=80 urls=3`

### 2.2 EXP291 live 四层计数（`/log` 10:05:54）
`visible=9 cacheHit=0 fetchReq=0 fetchOk=0 fetchFail=0 empty=0 stripShow=0 stripSkip=0 thumbs=0 glassHit=0 glassMiss=0 sweep=0`
当前该页没有相册缓存，所以 cache/fetch/strip 全 0；`height row=3 add=100` 说明旧 `g288NeedTotal` 仍把行高撑到 180，EXP292 已在 URL 更新/进页清空并在 no-room 使用 `y+64+2`。

### 2.3 EXP290 上一轮基线（供对照）
`visible=12 cacheHit=3 fetchReq=4 fetchOk=4 fetchFail=0 empty=4 stripShow=0 stripSkip=9 thumbs=0 glassHit=7 glassMiss=0 sweep=7`；`no-room` cellH=144 y=103、cellH=169 y=115、cellH=146 y=104。

## 3. EXP292 实现清单
- `SW289MakeCapsule` 按规范固定 11pt/18pt/圆角4/padding7/底 #F3F6FF；“ · ”带空格；`SW292StartSweep` 白光扫过；`BHVLocApplyEdgeFringe` 边缘色散。
- 列表 `SW285BuildInlineCapsule` 只隐藏宿主信息行中的数字/单位 label，不再隐藏整个段容器；主页 `SWHomeRoleDraw` 查找 `_TtC5Blued25BDPersonInfoTagScrollView` / `_TtC5Blued19BDPersonInfoTagView`，把宿主内容子视图隐藏，胶囊取宿主 frame 的 x/y 原位覆盖，不贴昵称右上。
- `g288NeedTotal` 在 URL 更新/进页清空；no-room 记录 `y+SW283_STRIP_H+2` 精确需求；`SW284ContentBottom` 跳过 88030/88010/88014/88013/88011/88012。
- 相册条 `SW283AttachStrip` 有 URL 必建，`SWLoadImageQ(u,224)` 兜底；summary 保留 fetchReq/fetchOk/fetchFail/empty/stripShow/stripSkip/thumbs/glassHit/glassMiss/sweep。
- `BHRemote` `/tap` 新增 `tableView:didSelectRowAtIndexPath:` delegate 派发；`/swipe`/`/log` 保持真实返回；口令仍走 `NSUserDefaults BHRemoteToken`，不写死。

## 4. 验收
爸爸重启 Blued 后 `bhremote.py ping` 应报 `076ALBUMCITY292`；再跑 `/info`/`/screenshot`/`/tree` 核对胶囊 `height=18`、文本带空格、主页 `home-capsule host=BDPersonInfoTag...` 且与原宿主标签原位差≤2pt；相册行看 `stripShow>0` 和 `no-room` 是否消失。未真机终验前不写“修好”。
