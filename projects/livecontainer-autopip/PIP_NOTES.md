# 画中画（PiP）专项对接文档

更新时间：2026-12-19 21:58（容器 PiP 等比拉大放弃拉伸变形，待真机验收，不要报已修好）
适用范围：LiveContainer **容器**画中画（dock 手动开，`armAutoPiP/startAutoPiP`）为主；单 App 路（原版 `startPiPWithVC:`）只做不自动起+补日志

## 1. 目标与口径
- 只允许**手动**开启/结束容器画中画；**切后台绝不自动起**（没手动开过、手动关过之后切后台都不许自己起；手动开着时切后台继续是正常）
- 结束途径只有三个：PiP 左上角 X、PiP 右上角「返回 App」、LiveContainer dock 的画中画图标
- 回 LiveContainer 前台**不结束** PiP
- 默认大窗口开（等比报大推上限）；内容完整不裁、等比适应不变形；竖屏完整上限约 192×418（系统封顶）
- 无胶囊黑框、不漏宿主列表：容器只放客 App live view，背景纯黑

## 2. 关键代码位置
| 位置 | 作用 |
|---|---|
| `PiPManager.m` `LCPiPPreferredSize()` | `preferredContentSize`：大窗口开时内容尺寸等比报大 4 倍，关时原尺寸 |
| `PiPManager.m` `LCLargeWindowEnabled()` | 读宿主级单键 `LCPiPSquareExperiment`（键保留兼容，多任务设置页、默认开，键不存在按开） |
| `PiPManager.m` `restoreAutoPiP`/单 App DidStop | 停了无条件销毁 controller+清 displayingVC，治系统后台自动起 |
| `PiPManager.m` `prepareAutoPiP` | 空操作（预热已删，arm 只在手动 start 内） |
| `PiPManager.m` `applyAutoContainerScale` | 永远等比 fit+居中，宽高同一缩放不变形；唯一缩放事实源 |
| `PiPManager.m` `observePiPBoundsOnce/stopObservingPiPBounds` | bounds KVO 只注册一次，auto/单 App 共用，注销配对 |
| `PiPManager.m` `attachLiveViews` | 返回已挂总数（moved+already），已在容器=成功 |
| `PiPManager.m` `stopAutoPiPIfNeeded` | 回前台不停（日志 `foreground: keep PiP alive (manual stop mode)`） |
| `MultitaskDockView.swift` `PiPButtonView` | dock 图标（原生 Button） |
| `LCMultitaskSettingView.swift` | 「容器画中画大窗口」宿主级开关默认开；完整显示开关与放大滑杆已删 |
| `LCAppSettingsView.swift` | 单 App 开关已删（容器功能不放单 App 页） |

已删（不要加回）：整窗背景截图层、私有 KVC 探测（`dumpPiPPrivateAPI/attemptEnlargePiPWindow`）、`controlsStyle`、镜像槽位进容器、tick 重摆 live view、旧键 `LCPiPFullContent/LCPiPContentZoom` 的读取。

## 3. 实测几何数据（iPhone，屏 440×956 点）
| 申请比例 | 系统实际窗口 |
|---|---|
| 0.46（竖屏内容） | 192×418 |
| 1.00（方形，旧） | 308×308 开窗 / 418×418 捏满，内容 fit 两边黑边（已弃） |
| 0.46 报大4倍（1760×3824） | 目标开窗即 192×418（want=506x1099 已实测到上限） |
| 0.75（3:4 拉伸，旧） | 272×363，scaleX≠scaleY 变形、高度没加高（已弃） |

规律：高度封顶 ≈418，宽度 = 高度 × 比例；`preferredContentSize` 绝对值影响开窗初始尺寸（440→167×363，506→192×418），等比报大能推到上限。

## 4. 等比拉大大窗口做到哪一层
- 开关宿主级单键存多任务设置，默认开（键不存在按开、明确关按关，已开状态兼容）；下次手动开容器 PiP 时生效
- 开后：容器路 preferredContentSize 等比报大 4 倍（440×956→1760×3824）+ 内容等比 fit，目标开窗即约 192×418、宽高同等拉大、不变形不裁切无黑边；多窗相对位置不变，捏合 KVO 重算
- 关时按原尺寸报，小窗开窗约 167×363，捏到最大约 192×418
- guest 场景重排**未做**；拉伸变形方案已弃，不要加回非等比缩放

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
- [ ] 大窗口：默认开手动开容器 PiP 开窗即约 192×418、内容等比不变形不裁切无黑边、捏合跟随、多窗不乱；关→恢复小窗
- [ ] AutoClick 球/画布/全局词、窗口化四开关不回归；晚上息屏挂机继续
- [ ] 日志：`live views attached` 总数稳定、无 KVC fail、无 attach retry 误报

## 7. 日志
- 路径：`Documents/LC-AutoPiP.log`
- 关键行：`PiP did start (auto), windows=N large=0/1 want=WxH got=WxH scale=`（等比单值）、`armed: ... large=0/1`、`willStart/didStop (auto=0) appState=N`（单 App 路，appState 非 0 时 willStart 即自动起证据）、`start(...) aborted: app not active`、`live views attached: N`、`foreground: keep PiP alive (manual stop mode)`
