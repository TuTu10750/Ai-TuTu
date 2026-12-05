# STATUS — LiveContainer AutoPiP

更新时间：2026-12-05 14:10 (+08:00)
分支：`main`
HEAD：`5dbe1ed add snapshot views array property`

## 当前产物
- 名称：`livecontainer-autopip-sidestore-ipa`
- 本地：`/var/minis/workspace/auto_pip/LiveContainer+SideStore-AutoPiP.ipa`
- SHA256：`39ea20d4557c0459ba70f018489588732ffcaf89635fa2563ab96d274ffb9405`
- 大小：约 23.7 MB
- 内容：LiveContainer + SideStore + AutoPiP + 窗口/缩放记忆

## 当前实现（v2，待真机验证）
- PiP 启动：`didBecomeActive` 预热 controller（`prepareAutoPiP`），`willResignActive` 只 call start，0.25/0.6/1/1.8/3/5s 重试 + KVO `isPictureInPicturePossible` 触发。
- PiP 画面：host 发 XPC `CaptureFrame` → guest 进程渲染自己窗口 → JPEG 512px/15fps → 填进每个窗口的 UIImageView。不搬视图。
- 失败诊断：`Documents/LC-AutoPiP.log` + 测试按钮弹窗。
- 触发：`willResignActive` 立即 + `didEnterBackground` 兜底 + 0.6/1.2s 补启动 + 3s watchdog。
- 记忆：`LCWindowState.<dataUUID>`，开关 `LCWindowStateMemory`。
- 设置：多任务页有「切后台自动画中画」「记忆窗口位置与大小」「测试自动画中画」。

## 已知问题
1. PiP 不是连续实时，5fps 镜像；某些远程 scene 可能白/黑。
2. `2722DAB0-B4C0-478F-979C-F5F5178E1915` 裁切/缩放后点击偏移未单独修。
3. 直接滑桌面触发时序仍可能不稳定。
4. 缩放/裁切时可能闪一下。

## 构建
- Workflow：`.github/workflows/livecontainer-autopip.yml`
- Runner：`macos-26`（实际 Xcode 26.6 / iOS 26.5 SDK）
- 触发：push 到 `projects/livecontainer-autopip/**`，或 `workflow_dispatch`
- 手动触发：
  `POST /repos/TuTu10750/Ai-TuTu/actions/workflows/livecontainer-autopip.yml/dispatches {"ref":"main"}`

## 禁止
- 不搬 `contentView` / `windowHostingView` / `rootViewController.view` 进 PiP（已证明白屏）。
- 不用 ReplayKit（与用户录屏冲突）。
- 不依赖 iOS 27 `sampleBufferReceiver`（当前 SDK 编译不了）。