# 画中画（PiP）专项对接文档

更新时间：2026-12-19
适用范围：LiveContainer 自身画中画（自动镜像 / 单 App 两种路径）

## 1. 目标与口径
- 只允许**手动**开启/结束画中画
- 结束途径只有三个：PiP 左上角 X、PiP 右上角「返回 App」、LiveContainer dock 的画中画图标
- 回 LiveContainer 前台**不结束** PiP

## 2. 关键代码位置
| 位置 | 作用 |
|---|---|
| `PiPManager.m` `LCSquarePiPSize()` | 计算 `preferredContentSize`（决定宽高比） |
| `PiPManager.m` `applyAutoContainerScale` | 自动镜像路径内容缩放（随窗口 bounds） |
| `PiPManager.m` `observeValueForKeyPath:kAutoPiPBoundsContext` | 窗口尺寸变化 → 重新缩放 |
| `PiPManager.m` `stopAutoPiPIfNeeded` | 回前台不停（日志 `foreground: keep PiP alive (manual stop mode)`） |
| `PiPManager.m` `armAutoPiP` / `startPiPWithVC` | 创建控制器；`canStartPictureInPictureAutomaticallyFromInline = NO` |
| `MultitaskDockView.swift` `PiPButtonView` | dock 图标（原生 Button，点击即响应、拖拽自动取消） |
| `LCMultitaskSettingView.swift` | 「画中画完整显示内容」开关 + 「画中画放大」滑杆 |

## 3. 实测几何数据（iPhone，屏 440×956 点）
| 申请尺寸 | 申请比例 | 系统实际窗口 |
|---|---|---|
| 506×956 | 0.53 | 418×270 |
| 506×1099 | 0.46 | 192×418 |
| 506×506 | 1.00 | 418×418 |

规律：
- 高度封顶 ≈ **418**（屏高 44%）
- 宽度 = 418 × 比例，且不超过 ≈418（屏宽 95%）
- 可用范围是一个 **418×418 的方框**；方形面积最大

## 4. 取舍模型
- **完整不裁**：`LCPiPFullContent = YES` → 按内容比例（窗口约 192×418），内容 fit，无黑边无裁切
- **大窗**：`LCPiPFullContent = NO` → 方形 418×418，内容 fill，上下裁切
- **放大倍数**：`LCPiPContentZoom` 1.00~1.40（默认 1.0）→ 在既定窗口上整体放大，越大裁越多

三者关系：开关决定**窗口形状**；滑杆决定**内容在窗口内的放大程度**。

## 5. 已知系统限制
1. `preferredContentSize` **只影响比例**，不影响绝对大小；系统按自己的规则定窗口
2. PiP 窗口不可超过 418×418 方框
3. 私有 API 探测结果：`AVPictureInPictureController` 仅 2 个 size 相关私有方法（`contentSourceVideoRectInWindowChanged`、`sampleBufferDisplayLayerRenderSizeDidChangeToSize:`），**ivar 0 个** → 无法用 KVC 强制改窗口尺寸
4. 用户捏合可放大 PiP，但上限仍是上面的方框

## 6. 常见故障与排查
| 现象 | 排查 |
|---|---|
| 进后台自己起 PiP | 检查 `canStartPictureInPictureAutomaticallyFromInline` 是否 NO；检查设备是否残留旧 AutoPiP 组件（`autopip.log` 出现 `background detected / start_pip direct`） |
| dock 图标点不动 | 确认 `PiPButtonView` 是 `Button` 而非 `onLongPressGesture`（后者与拖动手势冲突） |
| 内容有白边 | 确认 pip view 与 contentView 背景已刷黑；确认 content 缩放用 `MAX`（fill） |
| 内容被裁太多 | 用设置里的开关（改 fit）或把滑杆调回 1.0 |
| 画中画很小 | 比例设 1.55/1.0 可拿到 418 宽；0.46 只能 192 宽 |
| 最大化启动后还原消失 | `DecoratedAppSceneViewController.safeWindowedFrameInMaxFrame:` 兜底 |

## 7. 日志
- 路径：`Documents/LC-AutoPiP.log`
- 关键行：
  - `PiP did start (auto), windows=N want=WxH got=WxH screen=WxH`（want=申请，got=系统实际）
  - `live views attached: N (host subviews=X hidden=Y autoContainer=0/1)`
  - `foreground: keep PiP alive (manual stop mode)`
  - `startAutoPiP called from: ...`（抓谁在启动）
