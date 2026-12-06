# AutoClick 实现记录（最小 Demo）

## 目标
- 单 App 内基于画面识别自动点击；悬浮球交互；设置加到单 App 设置页。

## 已实现
- `TweakLoader/LCAutoClick.m`
  - Vision OCR：`VNRecognizeTextRequest`，`regionOfInterest`，置信度阈值。
  - 目标：默认数字 `2`；匹配 `2` / `②` / `２`。
  - 点击：IOHID `IOHIDEventCreateDigitizerEvent` + `IOHIDEventCreateDigitizerFingerEvent`，`BKSHIDEventSetDigitizerInfo`，`_enqueueHIDEvent:`。
  - 悬浮球：自定义 CAShapeLayer、拖动、单击启停、长按状态面板。
  - 默认最大点击 1 次，冷却 1 秒。
- 单 App 设置页：
  - 开关 `LCAutoClickEnabled`
  - 目标 `LCAutoClickTarget`（默认 `2`）
  - 置信度 `LCAutoClickConfidence`
  - 冷却 `LCAutoClickCooldown`
- 钥匙串/偏好键位于 `LCAppInfo.plist`，由 LiveContainer 启动时传入 guest。

## 构建
- 分支：`autoclick`
- 代码提交：`035208c`
- 产物：`/var/minis/workspace/auto_pip/LiveContainer+SideStore-AutoClickDemo.ipa`
- SHA256：`41b1c66044d72452d68100ace3f82ccf47d674800f2cc07739e6bc02eab80a50`

## 测试步骤
1. 安装 IPA，重签后启动。
2. 进入目标 App（Dokkan）设置页，打开“画面识别自动点击”，目标填 `2`，保存。
3. 重新启动目标 App；出现悬浮球。
4. 进入组队页，悬浮球单击启动；命中后点击数字 2。
5. 长按悬浮球查看状态/最近 OCR。

## 已知风险
- Unity/Metal 画面可能 `drawViewHierarchy` 截图为黑；先看长按面板中的截图尺寸与 OCR 结果。
- 若截图为黑，下一步改 `CAMetalLayer nextDrawable` / 帧流；不要用 ReplayKit。
- 区域/缩放后的坐标偏移需在真机验证后按 App 修正。