# 画中画（PiP）专项对接文档

更新时间：2026-12-19 22:23（容器 PiP 跟随方向+尽量最大，待真机验收，不要报已修好）
适用范围：LiveContainer **容器**画中画（dock 手动开，`armAutoPiP/startAutoPiP`）为主；单 App 路（原版 `startPiPWithVC:`）只做不自动起+补日志

## 1. 目标与口径
- 只允许**手动**开启/结束容器画中画；**切后台绝不自动起**（没手动开过、手动关过之后切后台都不许自己起；手动开着时切后台继续是正常）
- 结束途径只有三个：PiP 左上角 X、PiP 右上角「返回 App」、LiveContainer dock 的画中画图标
- 回 LiveContainer 前台**不结束** PiP
- **跟随方向**：比例跟客窗当前实际矩形走，竖报竖、横报横，开着时动态改报；内容完整不裁、等比不变形。不强迫 App 转向（GO Play 横屏空白风险）
- 尽量最大：preferred 长边缩放到 1099 甜点档，系统判断有效范围内尽量大；开窗可能是默认档，捏合到上限 418
- 无胶囊黑框、不漏宿主列表：容器只放客 App live view，背景纯黑

## 2. 关键代码位置
| 位置 | 作用 |
|---|---|
| `PiPManager.m` `LCPiPPreferredSize()` | `preferredContentSize`：比例=内容矩形，大窗口开时等比缩放到长边1099甜点档，关时原尺寸 |
| `PiPManager.m` `autoEffectiveContentRectFromHost/Attached` + `refreshAutoPiPOrientationIfNeeded` | 跟随方向：客窗并集矩形定比例，tick 每0.5s查、变超8%动态改报+重算缩放 |
| `PiPManager.m` `LCLargeWindowEnabled()` | 读宿主级单键 `LCPiPSquareExperiment`（键保留兼容，多任务设置页、默认开，键不存在按开） |
| `PiPManager.m` `restoreAutoPiP`/单 App DidStop | 停了无条件销毁 controller+清 displayingVC，治系统后台自动起 |
| `PiPManager.m` `prepareAutoPiP` | 空操作（预热已删，arm 只在手动 start 内） |
| `PiPManager.m` `applyAutoContainerScale` | 永远等比 fit+居中，宽高同一缩放不变形；唯一缩放事实源 |
| `PiPManager.m` `observePiPBoundsOnce/stopObservingPiPBounds` | bounds KVO 只注册一次，auto/单 App 共用，注销配对 |
| `PiPManager.m` `attachLiveViews` | 返回已挂总数（moved+already），已在容器=成功 |
| `PiPManager.m` `stopAutoPiPIfNeeded` | 回前台不停（日志 `foreground: keep PiP alive (manual stop mode)`） |
| `MultitaskDockView.swift` `PiPButtonView` | dock 图标（原生 Button） |
| `LCMultitaskSettingView.swift` | 「容器画中画跟随方向大窗口」宿主级开关默认开；完整显示开关与放大滑杆已删 |
| `LCAppSettingsView.swift` | 单 App 开关已删（容器功能不放单 App 页） |

已删（不要加回）：整窗背景截图层、私有 KVC 探测（`dumpPiPPrivateAPI/attemptEnlargePiPWindow`）、`controlsStyle`、镜像槽位进容器、tick 重摆 live view、旧键 `LCPiPFullContent/LCPiPContentZoom` 的读取。

## 3. 实测几何数据（iPhone，屏 440×956 点）
| 申请比例 | 系统实际窗口 |
|---|---|
| 0.46（竖屏内容） | 192×418 |
| 1.00（方形，旧） | 308×308 开窗 / 418×418 捏满，内容 fit 两边黑边（已弃） |
| 0.46 报大4倍（1760×3824） | 167×363（报大证伪，已弃） |
| 0.46 甜点档（506×1099） | 曾 got 192×418 上限（疑似捏合记忆，未证实，本轮 A/B） |
| 0.75（3:4 拉伸，旧） | 272×363，scaleX≠scaleY 变形、高度没加高（已弃） |

规律：高度/宽度封顶 ≈418；`preferredContentSize` 只报比例，绝对值无效（440 与 1760 同 got167×363）；开窗系统默认档、捏合到上限。

## 4. 跟随方向+尽量最大做到哪一层
- 开关宿主级单键存多任务设置，默认开（键不存在按开、明确关按关，已开状态兼容）
- 比例口径：可见客窗并集矩形（单窗即主窗方向，多窗整体比例）；arm/start/willStart/didStart/tick(0.5s) 查比例，变超8%动态改报 preferred + 等比 fit 重算，内容矩形外空宿主不占画面
- 尽量最大：开时 preferred 长边1099甜点档（竖506×1099/横1099×506），关时原尺寸；开窗仍可能是默认档167×363，捏合到192×418上限，不承诺欺骗系统
- 不强迫 App 转向、不改 guest scene；guest 重排未做；拉伸变形已弃，不要加回非等比缩放

## 5. 已知系统限制
1. PiP 窗口不可超过 418×418 方框，私有 KVC 改尺寸已实测 fail
2. 不开 PiP 时 guest 仍可能被系统回收；guest 侧 `beginBackgroundTask` 禁用（会杀宿主）；不用假音频
3. 旧 AutoPiP 组件残留（`autopip.log` 的 `start_pip direct`）会冲突，需删除

## 6. 真机验收清单
- [ ] 胶囊黑框消失，PiP 里无宿主列表/启动卡片/dock 漏入
- [ ] 默认小窗口内容完整四边都在；捏到最大仍完整不裁、等比居中
- [ ] 没开过 PiP 直接切后台不自动起；手动开→关→切后台不自动起；单 App PiP 开→关→切后台不自动起
- [ ] 手动开/关（dock、X、返回各一次），回前台 PiP 不结束；手动开着切后台 PiP 继续
- [ ] 设置里放大滑杆和完整显示开关已消失
- [ ] 跟随方向：B站 feed 竖屏完整、播视频横屏 PiP 自动横宽大窗填满；GO Play 不空白不裁切；关开关恢复小窗
- [ ] 尽量最大：记录开窗 got 是否接近上限（竖192×418/横418宽），捏合到上限
- [ ] AutoClick 球/画布/全局词、窗口化四开关不回归；晚上息屏挂机继续
- [ ] 日志：`live views attached` 总数稳定、无 KVC fail、无 attach retry 误报

## 7. 日志
- 路径：`Documents/LC-AutoPiP.log`
- 关键行：`orientation(reason): portrait/landscape rect= aspect= large= want= got=`、`PiP did start (auto), windows=N large= orient= want= got= scale=`、`armed: ... large=0/1`、`willStart/didStop (auto=0) appState=N`、`start(...) aborted: app not active`、`live views attached: N`、`foreground: keep PiP alive (manual stop mode)`

## A/B 第一步：preferred 只设一次（2026-12-20）
- 背景：旧版 want=506x1099 四次 got=192x418，现版同 want got=167x363。审计头号嫌疑：现版开窗前同值 preferredContentSize 设 3 次（arm + refresh(arm,force) + refresh(start,force)），旧版只设 1 次。
- 本轮只改这一变量：容器路 refresh 时 want 与当前 preferred 同值跳过设置（preferredSkippedSame 计数），方向/比例真变化时仍动态改报，跟随方向保留。开窗前 preferredSet 应为 1。
- 不恢复 controlsStyle、背景截图、滑杆、KVC；不改后台不自动起/手动开/回前台不结束。
- 真机同条件验收（单窗竖屏、手动开）：日志 didStart 看 preferredSet=1、preferredSkippedSame>=2、want=506x1099、got 是否回 192x418；若仍 167x363，下一步才单变量试 controlsStyle。

## A/B 第二步（2026-12-20）
AB1 preferred只设一次仍167x363排除。本轮：controlsStyle=@1按旧版arm后恢复（日志set ok/fail，风险控件X/返回可能受影响须真机验）；容器纯色占位层铺满在live views之下。看got是否回192x418，不行则大档为系统档位状态。

## controlsStyle 证据（2026-12-20）
@1藏播放控件（快进/暂停/进度），@2藏全部含关闭/返回（iOS16+）。旧版@1无图标与现版@1有图标差异未完全解释，可能旧版当时系统/内容源差异；按证据用@2+点画面手势。

## 2026-12-20 摇杆语义修复
滑杆旧语义 0=自动、>0 字面倍数，×0.05 把内容缩没全黑。新语义：自动铺满单独开关默认开，手动 ×1.00–×1.40，下限锁 fit；旧 zoom<1 迁自动。比例档位默认 3:4（272x363 面积最大），稍宽 200x363 更小已证。验收：升级后不黑窗、自动铺满消黑框、关自动滑杆 ×1.00 完整、×1.40 放大、档位默认显示 3:4、点画面返回、后台不自动起。

## PiP 宽高分开调整（2026-12-20）
摇杆拆横向拉伸 ×1.00–×1.80、纵向拉伸 ×1.00–×1.40，只 PiP 期间生效；自动铺满开时横向自动拉到铺满窗口宽、纵向 ×1（非等比横向拉伸消黑框不裁切），手动滑杆禁用；关时两滑杆独立调。旧单滑杆存值迁移到横纵同值。两轴下限锁完整 fit。默认 3:4 档、controlsStyle=@2 无图标点返回、跟随方向、后台不自动起、手动开、回前台不结束保留。待真机验收。

## 5:6 档（2026-12-20）
tier=4 为 5:6（want≈916x1099）、tier=5 为 1:1 方窗（want=1099x1099），默认 tier=4 一次性迁移。真机看 got 是否比 3:4 的 272x363 更大。


## 2026-12-20 20:47 比例档位扩全（待真机验收）
- 爸爸：5:6 窗口确实大了点，想再长一点，并扩多几档宽版高版。
- 高版：原比例/2:3/3:4/4:5/5:6/6:7/1:1；宽版：7:6/6:5/5:4/4:3/3:2/16:9；旧稍宽/宽保留。
- 默认改 6:7 一次性迁移（LCPiPTier67Migrated），之后改档不再覆盖。宽版长边锁 1099。
- 保留宽高分开滑杆、自动铺满、controlsStyle=@2 无图标点返回、跟随方向、后台不自动起。

## 2026-12-20 21:06 窗口宽/高滑杆实时调比例（待真机验收）
验收：PiP 开着停在设置页拖窗口宽/高滑杆，看窗口形状跟不跟变、日志 orientation(tick) wh/ratio/want/got 变化；高度不够把高拉大。选档位宽高滑杆同步。内容拉伸横到 ×2.50、纵到 ×2.00。点画面回 App、后台不自动起。

## 2026-12-23 锁定捏大尺寸实验（待真机验收）
- 爸爸：双指捏着窗口几乎满屏，松手弹回固定最大档（got=332x363，wh1.40x1.53），捏着没法点返回，要锁住捏大尺寸。
- 设置加「锁定捏大尺寸（实验）」开关 LCPiPLockPinch 默认开。tick 15fps 轮询实际窗口 got，baseline 只取开窗稳定最大档、只升不随缩小下调（2026-12-23 真机 332x363 被 250x273/190x208 覆盖误 armed 已修），peak 须超 baseline 面积 12% 才 armed，松手回落到 peak 92% 以下首帧立刻按 peak 宽高比重报 preferredContentSize（长边 1099）并保持，tick 刷新不改回滑杆值；系统不跟 1s 后微调重报最多 3 次。日志 lock baseline/armed/attempt/giveup 带 peak/got/want。
- 点返回只认单指（numberOfTouchesRequired=1），双指捏不误触发，捏完单指点仍返回。
- 诚实标注实验：preferred 只定比例，系统天花板可能不跟，锁不住日志实锤。保留宽高滑杆、拉伸、档位、controlsStyle=@2、后台不自动起、手动开、回前台不结束。

## 后台保活降载（2026-12-23）
近期回归排查：15fps lock tick、18fps 镜像 JPEG、宽高滑杆 0.5s 轮询叠加内存/CPU。已降：宿主 tick 10fps、探针 5s、客体镜像 12fps（息屏/无 PiP 1fps 小图）、息屏跳过锁定/方向/解码。无 PiP 保命默认开，概率改善不保证。

- 2026-12-23 杠杆实时同步：捏大过程 tick 实时写宽/高杠杆（范围扩 0.40-2.50）并按峰值比例重报 preferred，不等松手；日志 lever sync。真机日志 armed peak=440x481 多次无 attempt，松手检测未触发。preferred 只定比例，待真机验 got 是否停峰值。

- 定版：放到最大自动锁定不自动变小，参数以画中画捏出为准锁死；设置杠杆只读显示+解锁/重置按钮，不手动拉。
