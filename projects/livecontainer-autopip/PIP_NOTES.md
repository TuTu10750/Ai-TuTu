# 画中画（PiP）专项对接文档

更新时间：2026-12-19 21:15（容器 PiP 后台不自动起+方窗宿主级，待真机验收，不要报已修好）
适用范围：LiveContainer **容器**画中画（dock 手动开，`armAutoPiP/startAutoPiP`）为主；单 App 路（原版 `startPiPWithVC:`）只做不自动起+补日志

## 1. 目标与口径
- 只允许**手动**开启/结束容器画中画；**切后台绝不自动起**（没手动开过、手动关过之后切后台都不许自己起；手动开着时切后台继续是正常）
- 结束途径只有三个：PiP 左上角 X、PiP 右上角「返回 App」、LiveContainer dock 的画中画图标
- 回 LiveContainer 前台**不结束** PiP
- 默认小窗口；捏到大窗口内容完整不裁、等比适应；竖屏完整上限约 192×418（系统封顶）
- 无胶囊黑框、不漏宿主列表：容器只放客 App live view，背景纯黑

## 2. 关键代码位置
| 位置 | 作用 |
|---|---|
| `PiPManager.m` `LCPiPPreferredSize()` | `preferredContentSize`：默认内容比例，方窗实验开时方形 418×418 |
| `PiPManager.m` `LCSquareExperimentEnabled()` | 读宿主级单键 `LCPiPSquareExperiment`（多任务设置页、默认关） |
| `PiPManager.m` `restoreAutoPiP`/单 App DidStop | 停了无条件销毁 controller+清 displayingVC，治系统后台自动起 |
| `PiPManager.m` `prepareAutoPiP` | 空操作（预热已删，arm 只在手动 start 内） |
| `PiPManager.m` `applyAutoContainerScale` | 等比 fit（MIN）+ 居中，唯一缩放事实源 |
| `PiPManager.m` `observePiPBoundsOnce/stopObservingPiPBounds` | bounds KVO 只注册一次，auto/单 App 共用，注销配对 |
| `PiPManager.m` `attachLiveViews` | 返回已挂总数（moved+already），已在容器=成功 |
| `PiPManager.m` `stopAutoPiPIfNeeded` | 回前台不停（日志 `foreground: keep PiP alive (manual stop mode)`） |
| `MultitaskDockView.swift` `PiPButtonView` | dock 图标（原生 Button） |
| `LCMultitaskSettingView.swift` | 「容器画中画方窗大画面（实验）」宿主级开关；完整显示开关与放大滑杆已删 |
| `LCAppSettingsView.swift` | 单 App 方窗开关已删（容器功能不放单 App 页） |

已删（不要加回）：整窗背景截图层、私有 KVC 探测（`dumpPiPPrivateAPI/attemptEnlargePiPWindow`）、`controlsStyle`、镜像槽位进容器、tick 重摆 live view、旧键 `LCPiPFullContent/LCPiPContentZoom` 的读取。

## 3. 实测几何数据（iPhone，屏 440×956 点）
| 申请比例 | 系统实际窗口 |
|---|---|
| 0.46（竖屏内容） | 192×418 |
| 1.00（方形） | 418×418 |

规律：高度封顶 ≈418，宽度 = 高度 × 比例；`preferredContentSize` 只定比例，绝对大小系统定。

## 4. 方窗实验做到哪一层
- 开关宿主级单键存多任务设置，默认关，关时零影响（默认路径）；下次手动开容器 PiP 时生效
- 开后只做：容器路申请方形比例（约 418×418）+ 内容 fit 居中。竖屏内容两边留黑边是数学结果
- 关时默认小窗（竖屏开窗约 167×363 系统默认尺寸），捏到最大约 192×418 完整不裁；preferredContentSize 只定比例，不能命令开窗即最大
- guest 场景按方重排**未做**：不硬改 scene 尺寸，避免 guest 崩/黑屏；待真机看效果再定
- 布局可能变样只指窗口形状变化带来的观感，关掉即恢复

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
- [ ] 方窗实验：多任务设置页开→手动开容器 PiP 方形大窗 fit 居中；关→恢复默认小窗；单 App 设置页已无方窗开关
- [ ] AutoClick 球/画布/全局词、窗口化四开关不回归；晚上息屏挂机继续
- [ ] 日志：`live views attached` 总数稳定、无 KVC fail、无 attach retry 误报

## 7. 日志
- 路径：`Documents/LC-AutoPiP.log`
- 关键行：`PiP did start (auto), windows=N want=WxH got=WxH`、`armed: ... square=0/1`、`willStart/didStop (auto=0) appState=N`（单 App 路，appState 非 0 时 willStart 即自动起证据）、`start(...) aborted: app not active`、`live views attached: N`、`foreground: keep PiP alive (manual stop mode)`
