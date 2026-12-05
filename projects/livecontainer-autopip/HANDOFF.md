# LiveContainer AutoPiP — 工程交接（新会话必读）

## 0. 结论先行
- 仓库：`TuTu10750/Ai-TuTu`
- 项目目录：`projects/livecontainer-autopip/`
- 工作流：`.github/workflows/livecontainer-autopip.yml`
- 当前分支：`main`
- 当前 HEAD：`5dbe1ed add snapshot views array property`
- 当前产物：`livecontainer-autopip-sidestore-ipa`（LiveContainer + SideStore 完整包）
- 产物 SHA256：`39ea20d4557c0459ba70f018489588732ffcaf89635fa2563ab96d274ffb9405`
- 本地交付文件：`/var/minis/workspace/auto_pip/LiveContainer+SideStore-AutoPiP.ipa`

## 1. 构建与交付规则
1. 所有构建走 GitHub Actions，不要求用户手动贴代码。
2. 工作流只监听 `projects/livecontainer-autopip/**` 和自身 workflow。
3. 产物名固定：
   - `livecontainer-autopip-sidestore-ipa`（完整包，必须含 SideStore）
   - `livecontainer-autopip-ipa`（纯 LiveContainer）
4. 构建成功后用 API 下载 artifact，复制到 `/var/minis/workspace/auto_pip/`，把 SHA256 和测试步骤发给用户。
5. 不要清理用户沙盒数据；不要覆盖 `Data/Application`、`Applications`。
6. Token：`/var/minis/memory/GLOBAL.md` 里的 `仓库token:ghp_...`，classic，scopes `repo, workflow`。环境变量 `GITHUB_TOKEN` 是只读 fine-grained，不能改 workflow。

## 2. 当前功能状态
- SideStore 完整包：已实现。包含 `SideStoreApp.framework/SideStore`、`SideStoreSupport.framework`、`LiveWidgetExtension.appex`、`ALTAppGroups`、`sidestore` URL scheme。
- 窗口位置/大小记忆：已实现，键 `LCWindowState.<dataUUID>`，存 `NSUserDefaults.lcSharedDefaults`。
- 缩放比例记忆：已实现，恢复后 0.3 秒再应用一次 scale。
- 记忆开关：多任务设置里「记忆窗口位置与大小」，键 `LCWindowStateMemory`，默认开。
- 自动 PiP 开关：多任务设置「切后台自动画中画」，键 `LCAutoPiPOnBackground`。
- 手动测试按钮：多任务设置「测试自动画中画」。
- 当前 PiP 实现（v2，真帧流）：`PiPManager.m`
  - 前台预热：`prepareAutoPiP` 在 `didBecomeActive` 建好 `AVPictureInPictureController`，切后台只调 `startPictureInPicture`，消除「后台才建 controller → 永远不启动」的竞态。
  - 画面来源：**guest 进程自己截自己的窗口**。新增 XPC 命令 `LCLivePlugInCommandCaptureFrame`，LiveProcess 里 `LCCaptureGuestFrame` 用 `drawViewHierarchyInRect` 渲染自己 window → JPEG(0.7, 512px 宽) → 回包；宿主把每帧塞进对应窗口的 UIImageView，15fps。
  - 不搬任何活视图，LC 视图树零改动；跨进程内容（游戏 Metal、WKWebView）也能拿到。
  - 诊断：`Documents/LC-AutoPiP.log`，设置页「测试自动画中画」失败会弹诊断。
- 自动触发：`AppDelegate.swift` 监听 `willResignActive` 立即调用 `startAutoPiP`，`didEnterBackground` 兜底；0.6/1.2 秒补启动，3 秒 watchdog。

## 3. 关键源码位置
- `LiveContainerSwiftUI/MultitaskSupport/PiPManager.m`
  - `startAutoPiP`：创建快照镜像容器 + PiP VC + controller。
  - `refreshAutoPiPSnapshots`：遍历 `windowHostingView.subviews`，对每个窗口 `snapshotViewAfterScreenUpdates:`，替换旧快照。
  - `restoreAutoPiP`：清理 timer/快照/controller。
  - `stopAutoPiPIfNeeded`：回前台停止。
- `LiveContainerSwiftUI/App/AppDelegate.swift`
  - `willResignActive` 立即触发；`didEnterBackground` 兜底；`didBecomeActive` 停止。
- `LiveContainerSwiftUI/Views/Settings/LCMultitaskSettingView.swift`
  - 三个开关：`LCAutoPiPOnBackground`、`LCWindowStateMemory`、测试按钮。
- `LiveContainerSwiftUI/MultitaskSupport/DecoratedAppSceneViewController.m`
  - `restoreSavedWindowState` / `saveWindowState` / `windowStateMemoryEnabled`
  - `viewDidLayoutSubviews` 首次布局后恢复记忆。
  - `resizeWindow:` / `moveWindow:` / `scaleSliderChanged:` 保存状态并更新 scene settings。
- `scripts/build-full.sh`：完整包组装，SideStore/dylibify/widget/ldid 全流程。
- `scripts/strip-codesig.py`：历史工具，当前构建不再依赖它（ldid 已用 codesign 替代）。
- `.github/workflows/livecontainer-autopip.yml`：`macos-26` runner，自动选 Xcode 27（实际当前 runner 是 Xcode 26.6/iOS 26.5 SDK）。

## 4. 已排除的方案（不要再走）
1. 搬单个 `AppSceneViewController.contentView` 进 PiP → 白屏，scene host 断。
2. 搬整个 `windowHostingView` → 白屏、X 关闭异常。
3. 搬每个 `DecoratedAppSceneViewController.view` → 仍可能白屏。
4. 搬 `keyWindow.rootViewController.view` → 仍可能白屏。
5. `AVSampleBufferDisplayLayer` + `drawViewHierarchy`/`layer renderInContext` 截图 → 黑屏或只截到 LC 本地 UI，guest 远程 scene 白。
6. ReplayKit `RPScreenRecorder` → 与用户录屏冲突、重复弹权限、后台采集被停。
6.5 宿主侧 `snapshotView` / `renderInContext` / `drawViewHierarchy` 截 Decorated 窗口 → 跨进程 scene 永远白/黑，别回头。真帧只能从 guest 进程内部截（已实现）。
7. iOS 27 `sampleBufferReceiver` API → 当前 GitHub runner 是 Xcode 26.6/iOS 26.5 SDK，编译不了；需要 Xcode 27 构建机。

## 5. 当前已知缺陷
- PiP 里的画面是 `snapshotView` 镜像：能看见窗口，但**不是连续 60fps 实时**，0.2 秒更新一次。
- 某些 guest 远程 scene 在 `snapshotViewAfterScreenUpdates:` 中仍可能白/黑，取决于 iOS 27 的 snapshot 服务行为。
- 容器 `2722DAB0-B4C0-478F-979C-F5F5178E1915`（疑似 Bandai 游戏）裁切/缩放后点击偏移仍未单独修；需要该容器挂载后查 `LCContainerInfo.plist`、`Info.plist`、`LCMultitaskMode`、`usesHostingControllerAPI`。
- 直接滑桌面 vs 先进后台页面的触发差异仍可能受 iOS 生命周期时序影响。
- 局部缩放闪屏：窗口 frame 与 scene settings 更新不同步时可能闪一下。

## 6. 下一步建议（按优先级）
0. **（已完成 v2）** PiP 启动竞态 + 真帧流：见第 2 节。剩下要验证的是真机是否出画中画、帧率与点击是否正常。
1. **验证 SnapshotView 镜像是否包含 guest 远程 scene**：
   - 在 `refreshAutoPiPSnapshots` 里把每个 snapshot 存成 PNG 到 `Documents/pip-snap-*.png`，让用户从 Files 发回；确认白屏是 snapshot 本身白，还是 PiP 容器渲染问题。
2. **若 snapshot 白屏**：改用 XPC 帧流：
   - 在 `LiveProcess.appex` 内截取 guest 场景（它拥有真实窗口），通过 XPC 把 JPEG/PNG 帧发给宿主；
   - 宿主合成多窗口帧，喂 `AVSampleBufferDisplayLayer`；
   - 这是跨进程架构改造，但能绕开 scene 搬移和 ReplayKit。
3. **若 snapshot 有画面但卡**：把 0.2 秒降到 0.1 秒，或只在窗口变化时刷新，降低 CPU。
4. **点击偏移**：拿到 2722 容器后，检查 `usesHostingControllerAPI`、`isNativeWindow`、`scaleRatio`、`settings.frame`；单独为它加坐标补偿，不要全局改。
5. **Xcode 27**：如果要上 `AVSampleBufferRenderSynchronizer` receiver，需要自建 macOS runner 或本地 Mac 构建。

## 7. 新会话启动指令（直接复制）
```
读 projects/livecontainer-autopip/HANDOFF.md 和 projects/livecontainer-autopip/STATUS.md。
仓库：TuTu10750/Ai-TuTu，项目：projects/livecontainer-autopip，构建走 GitHub Actions。
当前目标：把 PiP 从 snapshotView 镜像升级为真正实时多窗口画面，且不破坏 LC 视图树、不白屏、不闪退。
先跑一次现有 workflow 确认基线，再按 HANDOFF 第 6 节优先级做；每次改动先读日志/IPS，不重复已排除方案。
```

## 8. 构建产物获取
- Actions run：`https://github.com/TuTu10750/Ai-TuTu/actions`
- 最新成功 artifact：`livecontainer-autopip-sidestore-ipa`（23.7MB）
- 下载后必须用与 LiveContainer 同证书整包重签，再覆盖安装。