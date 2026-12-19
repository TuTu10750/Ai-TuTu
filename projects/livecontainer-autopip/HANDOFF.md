# LiveContainer + AutoClick — 工程交接（简版）

> 新会话先读 `AUTOCLICK_HANDOFF.md`（含完整清单）与 `PIP_NOTES.md`（画中画专项）。源码在 `autoclick2` 分支，`main` 仅文档。

## 0. 结论
- 项目：`projects/livecontainer-autopip`
- 源码分支：`autoclick2`
- 上一构建：run `50481782442` success（滑杆版，真机胶囊黑框/漏列表）
- 本轮：PiP 干净版+方窗实验，构建见本提交 Actions run，产物名 `livecontainer-autopip-sidestore-ipa` 不变
- 真机验收前不要报已修好（验收清单见 PIP_NOTES）

## 1. 构建
- Workflow：`.github/workflows/livecontainer-autopip.yml`（macos-26）
- 触发：push `projects/livecontainer-autopip/**` 或 workflow_dispatch
- 本地无 Xcode；全部 GitHub Actions
- 文档：下载 artifact，同证书重签覆盖安装

## 2. 本轮（2026-12-19 晚 PiP 干净版+方窗实验）
- PiP 只手动开关；`canStartPictureInPictureAutomaticallyFromInline = NO`；回前台不结束保留
- 默认小窗口、内容比例、等比 fit 完整不裁居中、捏合 KVO 跟随；竖屏上限约 192×418
- 删：整窗背景截图（胶囊黑框/漏宿主）、放大滑杆、完整显示开关、私有 KVC 探测、`controlsStyle`、镜像槽位进容器、tick 重摆
- `attachLiveViews` 返回已挂总数，DidStart 不再误判重试；bounds KVO 只注册一次、注销配对
- 方窗实验：单 App 设置 `LCPiPSquareExperiment.<bundleId>` 默认关，开后方形 418×418 + fit 居中（可能留黑边）；guest 重排未做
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
