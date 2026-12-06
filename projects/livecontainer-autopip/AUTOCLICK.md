# AutoClick 实现记录（最小 Demo）

## 交互（2026-12-07 更新）
- App 设置页只有总开关：`画面识别自动点击`（只决定该 App 是否启用）。
- 进入 App 后长按悬浮球：弹出「自动点击设置」输入框，设置要识别的数字/文字（如 2、OK、再次挑戰）。
- 单击悬浮球：开始/暂停。
- 拖动：移动位置。

## 实现
- `TweakLoader/LCAutoClick.m`，编进 `TweakLoader.dylib`。
- 抓帧：`drawViewHierarchyInRect:afterScreenUpdates:YES`（真机已验证能拍到 Dokkan 画面并 OCR 出 CLEARED/SUPER）。
- OCR：`VNRecognizeTextRequest`，ROI，置信度 0.45（默认）。
- 点击：IOHID `IOHIDEventCreateDigitizerEvent` + `FingerEvent`，`BKSHIDEventSetDigitizerInfo`，`_enqueueHIDEvent:`。
- 悬浮球直接挂在目标 App 的 `keyWindow`，passthrough hitTest，不挡游戏触摸。
- 运行配置存 `NSUserDefaults`：`LCAutoClickRuntimeTarget`（长按设置）。
- 总开关存 `LCAppInfo.plist`：`LCAutoClickEnabled`。

## 产物
- `/var/minis/workspace/auto_pip/LiveContainer+SideStore-AutoClickDemo.ipa`
- SHA256：`5d2a1f24c77350a1e678c639b09fc6d907d7b81f69ba03f1cf73bad8c1907aea`

## 真机反馈
- 2026-12-07 00:49：悬浮球已在 LiveContainer 浮窗里出现；OCR 能读 CLEARED/SUPER/2,194,977；用户当时在关卡页，不是组队页，所以找不到独立 2。
- 面板改为中文短提示；长按改为配置弹窗。