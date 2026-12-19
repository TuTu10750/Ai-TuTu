# AutoClick + PiP 交接（2026-12-19 19:47）

> 源码在 `autoclick2` 分支；`main` 只有文档。新会话先 `git switch autoclick2`，不要从 main 编译。

## 0. 一眼状态
- 最新构建：run `50481782442` success
- SHA256：`a75d04c6551cbeb63da545524f17e5f6128398fc44d991829c89d7dddd18e27f`
- 产物：`/var/minis/workspace/auto_pip/LiveContainer+SideStore-AutoClickDemo.ipa`
- 构建 workflow：`.github/workflows/livecontainer-autopip.yml`（macos-26，push 触发 + workflow_dispatch）

## 1. 产品口径（不要偏离）
- 单 App 内的画面识别自动点击，禁止定时点击/录制回放/跨进程/ReplayKit/sendActions 点 Unity
- 悬浮球：手动启动；三态形象；气焰动效
- 画中画：**只手动开启/结束**，禁止系统自动起 PiP

## 2. 关键文件
| 文件 | 作用 |
|---|---|
| `TweakLoader/LCAutoClick.m` | 引擎、悬浮球（三态图 + 气焰/火焰/闪电/爆气）、OCR、HID、全局词、颜色识别、后台暂停 |
| `TweakLoader/LCAutoClickCanvas.m` | 画布、节点卡片/设置、关键词卡片、方案、全局词面板、连线等待 |
| `TweakLoader/LCStyle.h` | Dokkan 风格色板与组件（橙黄渐变标题栏 + 半调网点 + 海军蓝倒角按钮） |
| `TweakLoader/ballart.inc` | 三张球图 base64（normal/gold/blue） |
| `LiveContainerSwiftUI/MultitaskSupport/PiPManager.m` | PiP 尺寸/布局/手动结束/内容缩放 |
| `LiveContainerSwiftUI/MultitaskSupport/MultitaskDockView.swift` | dock 画中画图标（原生 Button） |
| `LiveContainerSwiftUI/Views/Settings/LCMultitaskSettingView.swift` | 「画中画完整显示内容」开关 + 「画中画放大」滑杆 |
| `LiveContainerSwiftUI/MultitaskSupport/DecoratedAppSceneViewController.m` | 最大化/还原；`safeWindowedFrameInMaxFrame:` 防窗口塌到 0,0 |

## 3. 数据键（App Group）
- `LCAutoClickEnabled`（LCAppInfo.plist）：单 App 总开关
- `LCAutoClickPlanStore`：方案 JSON
- `LCAutoClickGlobalWords`：`{battle:[], noclk:[], must:[]}`，must 按数组顺序优先
- `LCPiPFullContent`：BOOL，开=按内容比例不裁；关=方形大窗
- `LCPiPContentZoom`：NSNumber，1.0~1.4，内容放大倍数

## 4. 引擎行为要点
- 点击：HID 合成事件；坐标 = OCR 框中心 / 截图缩放比
- 匹配：完全 / 包含；全局词用严格匹配（词长≤3 只认完全相等；长句不命中）
- 必点词：命中即点（优先于节点），点过后冷却 2.6s 让位给下一个 rank
- 颜色节点：截图降采样 → ROI 内找目标色±容差像素簇质心 → 点击
- 等待：节点「点完后等」+ 连线 `linkWait` 叠加
- 重试：retry=0 表示无限（永不跳备用）
- 性能：64×64 灰度帧指纹，画面不变则跳过 OCR；未命中自适应退避（0.35→0.9s）；命中回落 0.35s
- 后台：无 PiP 时暂停扫描并释放截图；有 PiP 时保持识别

## 5. 画中画几何（实测，重要）
- 系统高度封顶 ≈418（屏高 44%）；宽度 = 高度 × 申请比例；可用方框 418×418
- 申请 506×956 → 418×270；申请 506×1099 → 192×418；申请 506×506 → 418×418
- 结论：`preferredContentSize` 只决定比例；「大窗」与「不裁」互斥，用开关+滑杆取舍
- 禁止自动起 PiP：`canStartPictureInPictureAutomaticallyFromInline = NO`
- 回前台不停 PiP（手动结束模式）

## 6. 构建/交付
```
git switch autoclick2
# push 到 projects/livecontainer-autopip/** 会触发 Actions；本地无 Xcode
```
- 产物固定名：`livecontainer-autopip-sidestore-ipa`
- 覆盖安装必须用与 LiveContainer 相同证书重签
- 本机 push 前需 `rm -f .git/hooks/pre-push` 并加 `-c http.sslVerify=false -c core.hooksPath=/dev/null`（git-lfs 钩子会崩）

## 7. 已知问题 / 下一步
1. PiP 尺寸无法超过系统方框；如需更大只能改内容缩放（会裁）
2. 不开 PiP 时 guest 仍可能被系统回收；guest 侧 beginBackgroundTask 会杀宿主，禁止使用
3. OCR 艺术字偶发漏识；可加模板匹配兜底
4. 设备上旧版 AutoPiP 组件（`autopip.log` 里 `start_pip direct`）需删除，否则会与手动逻辑冲突
5. 最大化启动 → 还原窗口已修复（兜底居中 72%×78%）

## 8. 测试清单
1. 重签安装；单 App 设置开总开关；球显示「关」
2. 点球 → 「找」金发；命中 → 暴气 2.4s；战斗 → 蓝发「战」
3. 长按球 → 画布；连线小节点设秒数；节点「重试」填 0
4. 全局词：战斗/不点/必点各填真实画面文字，观察顺序与冷却
5. 认颜色节点：取色 → 区域点击
6. 画中画：手动开 → 回前台仍在 → 点 X 结束；设置里切「完整显示」与滑杆对比
7. 最大化启动 → 点还原 → 应为居中悬浮窗（不消失）
