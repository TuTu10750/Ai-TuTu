# AutoClick 实现记录（最小 Demo）

## 交互（2026-12-07 多段更新）
- App 设置页只有总开关：`画面识别自动点击`（只决定该 App 是否启用）。
- 进入 App 后长按悬浮球：在 App 窗口内弹出「自动点击步骤」自绘面板，面板随 App 缩放，不再用系统 UIAlertController 铺全屏。
  - 第一步输入框：多个步骤用竖线 `|` 或逗号分隔，例如 `再次挑戰|开始战斗|OK`
  - 第二步输入框：每步等待秒数，默认 `1.5`
  - 引擎按顺序识别并点击；点完最后一步回到第一步循环。
- 单击悬浮球：开始/暂停。
- 拖动：移动位置。

## 多段实现
- 运行时步骤存 `NSUserDefaults`：`LCAutoClickRuntimeSteps`（数组）、`LCAutoClickRuntimeStepDelay`（秒）。
- `currentStepIndex` 记录当前步骤；命中后 `pendingAdvanceUntil = now + delay`，等待结束再切下一步。
- 不再按同一文字去重，允许连续步骤出现相同按钮（如 OK 两次）。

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
- SHA256：`ccbed780331ab558280c8c0e484cc325f1eab3975b4c6488e4a258f824a6543f`

## 真机反馈
- 2026-12-07 00:49：悬浮球已在 LiveContainer 浮窗里出现；OCR 能读 CLEARED/SUPER/2,194,977；用户当时在关卡页，不是组队页，所以找不到独立 2。
- 面板改为中文短提示；长按改为配置弹窗。

## 2026-12-07 真机视频排查
- 闪：每 0.4s 把 overlay view 隐藏再截屏，且 `afterScreenUpdates:YES`；已改为不隐藏 overlay，截图先 `afterScreenUpdates:NO`，只有纯黑才降级 YES。
- 点不动 / 配不了：
  - 视频 2 键盘挡住保存按钮，步骤没保存；已加键盘工具栏「保存并开始 / 收起键盘」。
  - HID 事件参数与 FingerTap 对齐：hand event mask=touchMask，hand 坐标=0，finger isRange=isTouch=down，递增 touchID。
  - OCR 文字做 Hant-Hans 归一 + 去标点 + 长度>=2 包含匹配，修「出發/出发」。
  - 点击失败时面板直接提示，日志 `Documents/LCAutoClick.log` 含 HID click ctx。
