# STATUS — LiveContainer AutoPiP

更新时间：2026-12-05 16:12 (+08:00)
分支：`main`
HEAD：见 `git log -1`（AutoPiP v2 + 扩展内动态取 UIApplication）

## 当前产物
- 名称：`livecontainer-autopip-sidestore-ipa`
- Actions run：`47507031563`（success，commit 07fbacf）
- 本地：`/var/minis/workspace/auto_pip/LiveContainer+SideStore-AutoPiP.ipa`
- SHA256：`e32c31ccc3a602a3b1d5a1bce5939085c52c9dc919e045e48c186a2ea753628d`
- 大小：约 23.85 MB
- 内容：LiveContainer + SideStore + AutoPiP v2 + 窗口/缩放记忆

## 当前实现（v2，待真机验证）
1. **启动**：`AppDelegate.didBecomeActive` → `prepareAutoPiP` 前台预热 `AVPictureInPictureController`（视频通话 content source）。`willResignActive` 只调 `startPictureInPicture`，0.25/0.6/1/1.8/3/5s 重试 + KVO `isPictureInPicturePossible` 触发；3 秒内仍 not possible 就重建 controller 一次（`autoRearmCount`）。
2. **画面（v8 自启推流 + 探针 + bundle 对号）**：宿主发 `StartMirror`(5) → guest 自己起 15fps 定时器，`drawViewHierarchyInRect` 渲染 **自己的 window** → JPEG(0.7,512px) 用 `Frame`(7) 主动推给宿主（不需要回包）；v4：宿主找不到 `LCLivePlugIn`（日志 `mirror: no LivePlugIn for pid=`）时指令根本发不出去，改为宿主在共享偏好里置 `LCMirrorOn` 并发 Darwin 通知，guest 自己开推流；宿主持 `autoFrameCache` 按 pid 缓存帧，新建窗口槽位时立刻套用缓存。宿主按 pid 播到对应 `UIImageView`；`applyAutoContainerScale` 监听 PiP 视图 bounds，把整块容器等比缩进画中画窗口（修掉只看见一角）。JPEG 解码放到后台队列。宿主每 2 秒对没画面的窗口重发 `StartMirror`。`Probe`(8) 回包打印 guest 窗口尺寸，用来确认 XPC 通不通。
2.1 **与单一 app 画中画共存**：单应用 PiP 活跃时 `startAutoPiP` 直接放弃（不再 stop→抢），`startPiPWithVC` 会先彻底拆掉自动 PiP 的 controller。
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