# LiveContainer + AutoClick — 工程交接（简版）

> 新会话先读 `AUTOCLICK_HANDOFF.md`（含完整清单）与 `PIP_NOTES.md`（画中画专项）。源码在 `autoclick2` 分支，`main` 仅文档。

## 0. 结论
- 项目：`projects/livecontainer-autopip`
- 源码分支：`autoclick2`
- 最新构建：run `50481782442` success
- 产物：`livecontainer-autopip-sidestore-ipa` → `LiveContainer+SideStore-AutoClickDemo.ipa`（约 23.9 MB）
- SHA256：`a75d04c6551cbeb63da545524f17e5f6128398fc44d991829c89d7dddd18e27f`

## 1. 构建
- Workflow：`.github/workflows/livecontainer-autopip.yml`（macos-26）
- 触发：push `projects/livecontainer-autopip/**` 或 workflow_dispatch
- 本地无 Xcode；全部 GitHub Actions
- 文档：下载 artifact，同证书重签覆盖安装

## 2. 本轮（2026-12-19）主要变化
- PiP 只手动开关；`canStartPictureInPictureAutomaticallyFromInline = NO`
- 回前台不再结束 PiP（`stopAutoPiPIfNeeded` 保留但不停）
- dock 画中画图标改原生 Button（点击可靠、拖拽不误触）
- PiP 尺寸：方形 418×418（系统上限）；内容随窗口缩放；设置里「完整显示内容」开关 + 「放大」滑杆
- 最大化启动后还原窗口不再消失（`safeWindowedFrameInMaxFrame:`）

## 3. 已排除的做法（不要再试）
- guest 侧 `beginBackgroundTask` 保活（会让宿主计数归零 → 整包被杀）
- 宿主侧长时后台任务保活（到期被系统终止）
- 私有 KVC 改 PiP 窗口尺寸（无对应键/ivar）

## 4. 交付要点
- 球默认「关」，手动点球启动
- 全局词：必点按列表顺序、点后冷却；短词（≤3）只认完全相等
- 重试填 0 = 无限，不跳备用
- 连线小节点 = 上一节点点完后等几秒
