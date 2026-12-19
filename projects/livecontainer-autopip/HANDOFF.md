# LiveContainer + AutoClick — 工程交接（简版）

> 新会话先读 `AUTOCLICK_HANDOFF.md`（含完整清单）与 `PIP_NOTES.md`（画中画专项）。源码在 `autoclick2` 分支，`main` 仅文档。

## 0. 结论
- 项目：`projects/livecontainer-autopip`
- 源码分支：`autoclick2`
- 上一构建：run `50488081476` success（干净版，真机：切后台自动起、窗口没变大）
- 本轮：容器 PiP 3:4 拉伸填满大画面，构建见本提交 Actions run，产物名 `livecontainer-autopip-sidestore-ipa` 不变
- 真机验收前不要报已修好（验收清单见 PIP_NOTES）

## 1. 构建
- Workflow：`.github/workflows/livecontainer-autopip.yml`（macos-26）
- 触发：push `projects/livecontainer-autopip/**` 或 workflow_dispatch
- 本地无 Xcode；全部 GitHub Actions
- 文档：下载 artifact，同证书重签覆盖安装

## 2. 本轮（2026-12-19 21:32 容器 PiP 3:4 拉伸）
- 这是容器画中画不是单 App 画中画；只能 dock 图标手动开，手动关三途径，回前台不结束保留
- 切后台绝不自动起：两条路停了无条件销毁 controller+清 displayingVC（全屏 source 时 canStart=NO 拦不住系统自动起）；prepare 预热改空操作、设置页 onChange 删；重试/KVO/单 App 延迟 start 加前台检查，后台放弃
- 默认小窗口、内容比例、等比 fit 完整不裁居中、捏合 KVO 跟随；竖屏上限约 192×418
- 删：整窗背景截图（胶囊黑框/漏宿主）、放大滑杆、完整显示开关、私有 KVC 探测、`controlsStyle`、镜像槽位进容器、tick 重摆
- `attachLiveViews` 返回已挂总数，DidStart 不再误判重试；bounds KVO 只注册一次、注销配对
- 大画面 3:4 拉伸（实验）：多任务设置页宿主级单键 `LCPiPSquareExperiment`（保留兼容）默认关；开后容器路申请 750×1000（3:4，最大约 313×418），`applyAutoContainerScale` 整容器 scaleX/scaleY 非等比拉伸填满、不裁无黑边、多窗相对位置不变、捏合 KVO 重算；关时 fit 完整小窗捏大到约 192×418；guest 重排未做。日志 `large34=0/1` + scaleX/scaleY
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
