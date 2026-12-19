# EXP158 (076ALBUMCITY158)
- 证据: 原版 OriginalHush.dylib 引用 p_screenshotTip/p_screenshotWarning/checkSendScreenshotTip → 怀疑宿主截图后弹白色告警遮罩致之后每张截图都白。
- 做法: base157(EXP6机制) + hook BDMessageViewController 的 p_screenshotTip/p_screenshotWarning/checkSendScreenshotTip/p_whiteAlertShow/userDidTakeScreenshot:/screenDidCapture:，开关开时 no-op。
- 待真机: 截图不白=找到真元凶(白色告警遮罩)；仍白=另有机制。
