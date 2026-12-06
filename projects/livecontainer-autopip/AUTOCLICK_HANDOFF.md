# AutoClick 交接（悬浮球 + 画面识别自动点击）

本文件是新会话继续做 AutoClick 的唯一入口。请先读本文件，再读 `HANDOFF.md` 和 `STATUS.md`。

## 1. 用户真实需求（不要偏离）
- 范围：**LiveContainer 内单一 App 窗口内**，不是整个容器，不是系统全局。
- 目标：根据**画面内容**自动点击：数字、文字按钮、物品/图标、颜色区域。
- 明确不要：定时点击、录制手势回放。
- 交互形态：**悬浮球策略**，但图标要有设计感，不是系统圆点。
- 开关位置：加到**单 App 的设置页**（像窗口拖动/缩放设置那样），不是只放在多任务全局页。
- 目标 App：容器 `2722DAB0-B4C0-478F-979C-F5F5178E1915`，即 Dokkan Battle / BNGI0221。用户发了 6 张截图，显示典型 Unity/Metal 游戏 UI。

## 2. 已经 GitHub 查证的实现依据（不是凭记忆）
### 2.1 合成触摸
- `lyft/Hammer` → `Sources/Hammer/AppleInternal/AppleInternal+IOHID.swift`
  - 用 `dlsym` 从 IOKit 取 `IOHIDEventCreateDigitizerEvent` / `IOHIDEventCreateDigitizerFingerEvent`。
  - 定义了 `DigitizerEventMask`：`range/touch/position/identity/attribute/start`。
- `tigerduck-app/tigerduck-app` → `swift/TigerDuckTests/FingerTap.swift`
  - 完整触摸管线：`IOHIDEventCreateDigitizerEvent` → `BKSHIDEventSetDigitizerInfo` → `UIApplication _enqueueHIDEvent:`。
  - 这是本项目的点击实现参考，不要再用 `UIControl sendActionsForControlEvents:` 去点 Unity 按钮。
- 结论：在 guest App 进程内合成真实 HID 触摸，能点 Unity/Metal 渲染的游戏按钮。

### 2.2 OCR / 文字与数字识别
- Apple Vision：`VNRecognizeTextRequest`，`recognitionLevel = .accurate`，observation 有 `boundingBox` 和 `confidence`。
- `saagar210/AssistSupport` → `src-tauri/helpers/vision_ocr.swift`
  - 实际使用 `VNRecognizeTextRequest` + `boundingBox` + `confidence` + `topCandidates`。
- `arif12islam/snapper` → `Snapper/OCR.swift`
  - 说明 `accurate` 模型在某些环境会慢/失败，必须做 fast 回退和 warm-up。
- 结论：数字/文字用 Vision accurate + ROI + 置信度阈值；不要直接全局 OCR，性能和误识别都差。

### 2.3 模板匹配 / 固定图标
- `wendylabsinc/grayskull-swift` → `Sources/Grayskull/Core/GrayskullImage.swift` 有 `matchTemplate` 实现参考。
- 对 Dokkan 这种固定游戏 UI，模板匹配比通用 OCR 稳：数字按钮 1/2/3/4/5、灰蓝按钮、OK/再次挑戰 按钮、3/3 徽章。

### 2.4 颜色识别
- 自己做像素阈值：把截图缩到固定尺寸，在 ROI 内按 RGB/HSV 阈值找目标区域。
- 颜色用于：绿色返回/菜单按钮、橙红按钮、红色 CLEARED/挑战标签、蓝色道具图标等。

## 3. 目标 App 画面结论
用户截图显示 Dokkan Battle：
- 是 Unity/Metal 游戏渲染，UI 元素不是 `UILabel/UIButton`。
- 典型可识别目标：
  - 结算页：OK、再次挑戰、3/3、CLEARED、数字按钮 1/2/3/4/5。
  - 关卡页：HARD / Z-HARD / SUPER 卡片、绿色 CLEARED 标签、STA 数字。
  - 组队页：灰底/蓝底数字按钮 1、2、3。
  - 颜色目标：绿色按钮、红色标签、橙色按钮、蓝色/绿色道具图标。
- 用户特别提到“2”，在截图中对应灰底数字按钮 2。

## 4. 架构设计
### 4.1 设置位置
- 加到 `LCAppSettingsView.swift` 的单 App 设置页，不是全局多任务页。
- 每个 App 独立规则：按 bundleId/dataUUID 存。
- 规则建议键：`LCAutoClickRules.<dataUUID>`，数组 JSON：
  - `type`: text / template / color
  - `value`: "2" / 模板文件名 / RGB 范围
  - `roi`: 归一化区域 x,y,w,h
  - `confidence`: 0.7~0.95
  - `cooldown`: 秒
  - `times`: 最大次数，0 无限
  - `enabled`: Bool
- 单 App 总开关：`LCAutoClickEnabled.<dataUUID>`。

### 4.2 注入方式
- 生成 `Tweaks/AutoClick/LCAutoClick.dylib`。
- 在单 App 设置里提供“自动点击”开关；打开时自动把该 App 的 `LCTweakFolder` 指向 `AutoClick`（或合并已有 tweak 目录，避免覆盖用户已有模块）。
- 对 LiveProcess guest，必须注入到 guest 进程；宿主不能跨进程点。

### 4.3 悬浮球
- guest 进程内创建一个 overlay `UIView`，加到 keyWindow。
- 图标要有设计感：自定义 `CAShapeLayer`，建议“双环靶心 + 点击箭头”，渐变色、毛玻璃底、轻微阴影。
- 交互：
  - 单击：开/停
  - 长按：显示规则状态小面板
  - 拖动：移动到不挡目标的位置
- 状态颜色：绿=运行，黄=命中，红=暂停，蓝=单次。
- 识别时必须排除悬浮球自身 frame，避免自点。

### 4.4 抓帧
- Unity/Metal 截图：
  1. 优先在 guest 进程内用 `UIGraphicsImageRenderer` + `drawViewHierarchyInRect`；
  2. 若游戏画面黑，hook `CAMetalLayer nextDrawable` / `MTLTexture getBytes` 读帧；
  3. 不要用 ReplayKit（与用户录屏冲突，已验证不行）。
- 前台/后台都只在 guest 内运行，不走宿主。

### 4.5 识别
- OCR：Vision accurate，ROI 内，confidence 阈值。
- 固定按钮/图标：模板匹配，模板从用户截图裁剪。
- 颜色：HSV/RGB 阈值。
- 多次识别要节流：每 0.2~0.5 秒一次，命中后进入 cooldown。

### 4.6 点击
- 用第 2.1 节验证过的 IOHID 管线：
  - `IOHIDEventCreateDigitizerEvent`
  - `BKSHIDEventSetDigitizerInfo`
  - `UIApplication _enqueueHIDEvent:`
- 坐标换算：识别图坐标 → guest window 坐标 → 当前窗口 scale/frame → HID 屏幕坐标。
- 这一步同时解决该 App 之前“裁切缩放后点击偏移”的问题。

## 5. 验收标准
1. Dokkan 组队页识别灰底数字按钮 2，点击后确实切到 2 队。
2. 结算页识别 OK / 再次挑戰，点击后进入下一页。
3. 关卡页识别 CLEARED/3/3/STA 数字，不误点状态栏数字。
4. 悬浮球可拖动、可暂停，不会挡识别，不会被自己点到。
5. 单 App 设置里开关和规则生效；关闭后无悬浮球、无点击。
6. 不闪退、不白屏、不影响 SideStore、不影响 PiP 当前状态。

## 6. 禁止事项
- 不要用 LC 宿主跨进程识别/点击 guest。
- 不要用 ReplayKit。
- 不要再用 `sendActionsForControlEvents:` 去点 Unity 游戏按钮。
- 不要全局 OCR 全屏；必须 ROI + 置信度 + cooldown。
- 不要改用户容器数据；只读截图和规则。

## 7. 新会话启动指令
```
先读 AUTOCLICK_HANDOFF.md、HANDOFF.md、STATUS.md。
仓库 TuTu10750/Ai-TuTu，项目 projects/livecontainer-autopip。
目标：实现单 App 内基于画面识别的 AutoClick，悬浮球交互，设置加到单 App 设置页。
参考已验证源码：lyft/Hammer IOHID、tigerduck FingerTap、Apple Vision OCR、grayskull matchTemplate。
不要重复已排除方案：ReplayKit、宿主跨进程、定时点击、录制手势、UIControl sendActions 点 Unity。
先做静态设计 + 最小 Demo：识别 Dokkan 组队页数字 2 并用 IOHID 点击；通过后再扩展 OK/再次挑戰/颜色/模板。
```

## 8. 当前状态
- AutoClick **尚未实现代码**，本文件是需求、调研、架构和验收标准。
- PiP 当前进度见 `HANDOFF.md` / `STATUS.md`；新会话不要混淆两条线。