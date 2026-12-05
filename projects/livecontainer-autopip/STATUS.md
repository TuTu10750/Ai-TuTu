# STATUS — LiveContainer AutoPiP

更新时间：2026-12-05 15:20 (+08:00)
分支：`main`
HEAD：见 `git log -1`（AutoPiP v2 + 扩展内动态取 UIApplication）

## 当前产物
- 名称：`livecontainer-autopip-sidestore-ipa`
- Actions run：`47490919607`（success，commit 54e8b09）
- 本地：`/var/minis/workspace/auto_pip/LiveContainer+SideStore-AutoPiP.ipa`
- SHA256：`f3c662fc934e478d215d42650c626c15a7622271e5be43f868a672fe541bb0a0`
- 大小：约 23.85 MB
- 内容：LiveContainer + SideStore + AutoPiP v2 + 窗口/缩放记忆

## 当前实现（v2，待真机验证）
1. **启动**：`AppDelegate.didBecomeActive` → `prepareAutoPiP` 前台预热 `AVPictureInPictureController`（视频通话 content source）。`willResignActive` 只调 `startPictureInPicture`，0.25/0.6/1/1.8/3/5s 重试 + KVO `isPictureInPicturePossible` 触发；3 秒内仍 not possible 就重建 controller 一次（`autoRearmCount`）。
2. **画面**：宿主通过已有 XPC 连接发 `LCLivePlugInCommandCaptureFrame`（cmd=4）→ LiveProcess 里 `LCCaptureGuestFrame` 用 `drawViewHierarchyInRect` 渲染 **guest 自己的 window** → JPEG(0.7, 512px 宽) 回包 → 宿主填进每窗口 `UIImageView`，15fps，1s 超时释放 in-flight。
3. **不改视图树**：不搬 contentView / windowHostingView / rootViewController.view；PiP 里只有位图 + LC 背景快照。
4. **诊断**：`Documents/LC-AutoPiP.log`（Files 可直接取出），设置页「测试自动画中画」3 秒未起来会弹诊断窗。

## 已知问题
1. 帧率上限 15fps（JPEG 编码在主线程，防止卡 guest）；Metal 独占渲染层可能仍黑。
2. `2722DAB0-B4C0-478F-979C-F5F5178E1915` 裁切/缩放后点击偏移未单独修。
3. PiP 内画面不可交互（只是镜像）。
4. 缩放/裁切时可能闪一下。

## 构建
- Workflow：`.github/workflows/livecontainer-autopip.yml`
- Runner：`macos-26`（实际 Xcode 26.6 / iOS 26.5 SDK）
- LiveProcess 是 App Extension target：`[UIApplication sharedApplication]` 编译不过，必须走 `NSClassFromString` + `performSelector`。

## 禁止
- 不搬 `contentView` / `windowHostingView` / `rootViewController.view` 进 PiP（已证明白屏）。
- 不在宿主侧截 Decorated 窗口（跨进程 scene 永远白/黑），真帧只能 guest 进程内截。
- 不用 ReplayKit（与用户录屏冲突）。
- 不依赖 iOS 27 `sampleBufferReceiver`（当前 SDK 编译不了）。