# LiveContainer + AutoClick — 工程交接（简版）

> 新会话先读 `AUTOCLICK_HANDOFF.md`（含完整清单）与 `PIP_NOTES.md`（画中画专项）。源码在 `autoclick2` 分支，`main` 仅文档。

## 0. 结论
- 项目：`projects/livecontainer-autopip`
- 源码分支：`autoclick2`
- 上一构建：run `50493590055` success（3:4 拉伸，真机：高度没加高、内容变形）
- 本轮：容器 PiP 等比拉大放弃拉伸变形，构建见本提交 Actions run，产物名 `livecontainer-autopip-sidestore-ipa` 不变
- 真机验收前不要报已修好（验收清单见 PIP_NOTES）

## 1. 构建
- Workflow：`.github/workflows/livecontainer-autopip.yml`（macos-26）
- 触发：push `projects/livecontainer-autopip/**` 或 workflow_dispatch
- 本地无 Xcode；全部 GitHub Actions
- 文档：下载 artifact，同证书重签覆盖安装

## 2. 本轮（2026-12-19 21:58 容器 PiP 等比拉大）
- 这是容器画中画不是单 App 画中画；只能 dock 图标手动开，手动关三途径，回前台不结束保留
- 切后台绝不自动起：两条路停了无条件销毁 controller+清 displayingVC（全屏 source 时 canStart=NO 拦不住系统自动起）；prepare 预热改空操作、设置页 onChange 删；重试/KVO/单 App 延迟 start 加前台检查，后台放弃
- 默认大窗口开、内容比例、等比 fit 完整不裁居中、捏合 KVO 跟随；竖屏上限约 192×418
- 删：整窗背景截图（胶囊黑框/漏宿主）、放大滑杆、完整显示开关、私有 KVC 探测、`controlsStyle`、镜像槽位进容器、tick 重摆
- `attachLiveViews` 返回已挂总数，DidStart 不再误判重试；bounds KVO 只注册一次、注销配对
- 大窗口：多任务设置页宿主级单键 `LCPiPSquareExperiment`（保留兼容）默认开（键不存在按开）；开后 preferredContentSize 等比报大 4 倍（1760×3824）推开窗到约 192×418 上限（实测 want506→192×418、want440→167×363），内容等比 fit 不变形；关时原尺寸小窗。日志 `large= want= got= scale=`
- 单 App 路补 willStart/didStart/willStop/didStop 日志（auto=0 + appState + want/got）
- dock 原生 Button、最大化还原兜底不动；AutoClick/窗口化四开关不动

## 3. 已排除的做法（不要再试）
- guest 侧 `beginBackgroundTask` 保活（会让宿主计数归零 → 整包被杀）
- 宿主侧长时后台任务保活（到期被系统终止）
- 私有 KVC 改 PiP 窗口尺寸（无对应键/ivar）

## 4. 交付要点
- 球默认「关」，手动点球启动
- 全局词：必点按列表顺序、点后冷却；短词（≤3）只认完全相等
- 重试填 0 = 无限，不跳备用
- 连线小节点 = 上一节点点完后等几秒
