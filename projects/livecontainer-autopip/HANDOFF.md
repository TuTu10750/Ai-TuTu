# LiveContainer AutoClick — 工程交接

> 新会话先读 `AUTOCLICK_HANDOFF.md`。源码在 `autoclick2` 分支，`main` 仅文档。

## 0. 结论
- 项目：`projects/livecontainer-autopip`（仓库内目录名）
- 源码分支：`autoclick2`
- 基于：`2dd50e5`（含缩放/PiP/虚拟屏幕/重启适配）
- AutoClick 提交：`b668a0c`
- 构建 run：`48013321038`
- 产物：`/var/minis/workspace/auto_pip/LiveContainer+SideStore-AutoClickDemo.ipa`
- SHA256：`beb8c844bea395c99097c7856b6a123fc89b2898908a5290d17ab56c4873f6e0`

## 1. 构建
- Workflow：`.github/workflows/livecontainer-autopip.yml`
- 触发：push `projects/livecontainer-autopip/**` 或 workflow_dispatch
- Runner：macos-26，Xcode 26.6 / iOS 26.5 SDK
- 本地不编译；全部 GitHub Actions。
- 下载 artifact `livecontainer-autopip-sidestore-ipa`，同证书重签。

## 2. 关键源码
- `TweakLoader/LCAutoClick.m`：引擎/悬浮球/HID/OCR/战斗模式/共享日志
- `TweakLoader/LCAutoClickCanvas.m`：画布/节点设置/节点跳转/方案/循环
- `LiveContainerSwiftUI/Views/AppList/AppSettings/LCAppSettingsView.swift`：总开关+日志
- `LiveContainerSwiftUI/Models/LCAppInfo.h/.m`：`LCAutoClickEnabled`
- `LiveContainerSwiftUI/Models/LCAppModel.swift`：`uiAutoClickEnabled`
- `LiveContainer.xcodeproj/project.pbxproj`：membership + Vision/QuartzCore

## 3. 已排除
- ReplayKit
- 宿主跨进程识别/点击
- 定时点击
- 录制手势
- `UIControl sendActions` 点 Unity
- 系统 `UIAlertController` 做配置（不随浮窗缩放）

## 4. 交接要点
- 球默认关，手动启动；保存/关闭不再自动开始。
- OCR 2x，跳过扫描所有节点并允许回退；短目标 exact，长目标 contain/prefix。
- HID 点击坐标必须除以截图 scale（2x）。
- 战斗入口 `ENEMY+SKILL` / `TURN` / `DAMAGES`；战斗每 4s 轻量检测，结算立即恢复。
- 方案存 `LCAutoClickPlanStore`，`loop` 0 无限，>0 轮次。
- 共享日志 `LCAutoClickSharedLog`，设置页优先读它。

## 5. 已知问题
- 后台保活无完整解：LiveProcess 是 App Extension，普通后台无 backgroundTask；建议开 PiP + 修复后台任务标识符。
- OCR 对极花哨艺术字仍可能漏；可加模板匹配。
- 节点画布/方案 UI 仍需真机细调布局。
- `main` 无源码，新会话不要从 main 构建。