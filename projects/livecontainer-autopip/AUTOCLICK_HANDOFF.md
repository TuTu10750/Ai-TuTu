# AutoClick 交接（2026-12-07 21:23）

> 重要：`main` 分支只保留文档；**完整源码在 `autoclick2` 分支**。新会话先 `git switch autoclick2`，不要从 `main` 编译。

## 0. 一眼状态
- 分支：`autoclick2`
- 基于最后一份含完整源码的提交：`2dd50e5`（已包含前面 44 个缩放 / PiP / 虚拟屏幕 / 重启适配提交）
- AutoClick 代码提交：`b668a0c`
- 交接文档提交：`36932b7`
- 最新构建 run：`48006613933`
- 产物：`/var/minis/workspace/auto_pip/LiveContainer+SideStore-AutoClickDemo.ipa`
- SHA256：`c5b5a750c04e6263726b5e3e9c039b50122d4d8647e63e0e58282ab29065e742`
- 构建 workflow：`.github/workflows/livecontainer-autopip.yml`（macos-26）

## 1. 用户需求（不要偏离）
- 单 App（Dokkan Battle，`jp.co.bandainamcogames.BNGI0221`）内的 AutoClick。
- 基于画面识别数字/文字/图标；不要定时点击、不要录制回放、不要宿主跨进程、不要 ReplayKit、不要 UIControl sendActions 去点 Unity。
- 悬浮球交互；设置加到单 App 设置页；节点画布支持多步、分支、方案、循环。
- 后台保活只是调查项，未做保活改造。

## 2. 架构与文件
- `TweakLoader/LCAutoClick.h/.m`：悬浮球、画面截图、Vision OCR、树状引擎、HID 点击、battleMode、共享日志。
- `TweakLoader/LCAutoClickCanvas.h/.m`：节点画布、节点设置、节点跳转卡片、方案面板、计划循环。
- `LiveContainerSwiftUI/Models/LCAppInfo.h/.m`：`LCAutoClickEnabled` 总开关。
- `LiveContainerSwiftUI/Models/LCAppModel.swift`：`uiAutoClickEnabled`。
- `LiveContainerSwiftUI/Views/AppList/AppSettings/LCAppSettingsView.swift`：单 App「画面识别自动点击」开关 + 查看日志。
- `LiveContainer.xcodeproj/project.pbxproj`：TweakLoader membership 加入 `LCAutoClick.m`、`LCAutoClickCanvas.m`；链接 Vision、QuartzCore。

## 3. 数据键
- `LCAutoClickEnabled`（LCAppInfo.plist）：单 App 总开关。
- `LCAutoClickPlanStore`（NSUserDefaults JSON）：
  ```
  {"plans":[{"id":"...","name":"方案名","loop":0,"tree":{"root":"s0","nodes":[...]}}],"active":"..."}
  ```
- 节点字段：`id/type/title/aliases/match/region/action/wait/retry/order/x/y/xpct/ypct/next/failNext`。
- `type`: `find`（OCR）/`tap`（固定坐标直接点）/`wait`（只等待）。
- `match`: `exact` / `contains`。
- `region`: `full/top/middle/bottom`。
- 旧 `LCAutoClickRuntimeSteps` / `LCAutoClickTree` 会迁移成直线树。
- 共享日志键：`LCAutoClickSharedLog`（app group，带 bundle id）。

## 4. 引擎关键行为
- 默认**手动启动**：设置页只出球，球默认「关」，单击才启动。
- 截图：`drawViewHierarchyInRect`，`afterScreenUpdates:NO`；纯黑才降级 `YES`；2x scale 提升小字 OCR。
- OCR：Vision accurate，`zh-Hant/zh-Hans/ja-JP/en-US`，`topCandidates`，置信度 0.15，最小字高 1.2%。
- 匹配：繁简/日文归一（戰/戦→战、乙→z 等），短目标只完全相等，长目标允许前缀/包含。
- 跳过：每次 OCR 扫描所有 find 节点，按 `order` 加权（高 order 优先，区域内加分），选当前画面最靠后的可见节点；支持回退到早步骤。
- 点击：FingerTap 同参 HID 事件（`IOHIDEventCreateDigitizerEvent` / `FingerEvent` / `BKSHIDEventSetDigitizerInfo` / `_enqueueHIDEvent:`），文字中心坐标需除以 2x 截图比例。
- 连续同节点点击有 2 秒冷却；`next` 指向自己会跳过。
- 循环：plan `loop`，0 无限，>0 轮次；回到 root 算一轮，达到次数自动停。
- 战斗模式：
  - 入口：`ENEMY`+`SKILL`、`TURN`、`NEXT CHARACTER`、`DAMAGES`、`K.O.`、`MENU`+`DOKKAN`、`MENU`+`HP`。
  - 暂停找下一步；每 **4 秒**才轻量检查一次。
  - 结算 `CONGRATULATIONS/過關時間` 或明确非战斗页（出发/故事/队伍/商店/ENEMY LV/GO TO NEXT LEVEL）立即退出；不确定最多 4 次后退出。

## 5. 画布 / 方案 UI
- 默认最小缩放居中；双指放大；面板最大 270×390，圆角+渐变标题。
- 节点 110×50，右上角 order；从底部第 1 步向上延展。
- 节点设置：别名、完全/包含、区域、识别后点/直接点坐标/只等待、X/Y%、从当前画面取点、等待、重试、第几步、成功下一节点、备用节点。
- 成功/备用改为节点小卡片选择，不再轮换。
- 方案面板：新建方案 / 重命名当前 / 删除当前（二次确认）/ 存循环；当前方案 ✓。
- 画布主按钮「保存」；关闭也自动保存；保存后不自动开始。
- 球：40px 圆 + 右侧开/关/战徽章；卡通金发脸、眨眼、微笑、浮动、光环。

## 6. 构建/交付
```
git fetch
git switch autoclick2
# GitHub Actions: push 到 projects/livecontainer-autopip/** 触发
# 本地无 Xcode，必须走 Actions
```
- 构建脚本：`projects/livecontainer-autopip/scripts/build-full.sh`。
- 产物名固定：`livecontainer-autopip-sidestore-ipa`。
- 最新成功 run：`48006613933`。
- 覆盖安装必须用与 LiveContainer 相同证书重签。

## 7. 已知问题 / 下一步
1. OCR 对发光/艺术字仍偶发漏识；已用 2x、语言纠正、繁简归一、多候选。下一步可加模板匹配/固定坐标兜底。
2. 战斗识别：Enemy Skill 入口已加；仍可能出现极端帧漏识，可继续加视觉条（HP/ATK 区域颜色）判定。
3. 后台被杀：`LiveProcess` 是 App Extension；只有 PiP 镜像时 `LCRenewGuestBackgroundTask` 有 backgroundTask。`Dead10ccFix` 只修数据保护终止。`increased-memory-limit` 可能重签丢失。建议开「切后台自动画中画」+「修复后台任务标识符」，不能保证 100%。
4. `autoclick2` 与 `main` 分支结构不同；main 只有 docs，源码必须从 autoclick2 取。
5. 计划方案/节点画布第一次真机验证中，若布局挤压可调 `layoutTree` 和面板尺寸。

## 8. 测试清单
1. 安装、重签。
2. 单 App 设置页开总开关，重启 App；球显示「关」。
3. 长按球开画布：最小居中、第 1 步在底部。
4. 节点设置别名/区域/固定坐标；每节点「测一测」。
5. 保存/关闭不自动跑；点球启动。
6. 战前 Enemy Skill/战斗：球变「战」，不找下一步；结算自动恢复。
7. 方案循环 0/1/2 验证。
8. 异常时看「查看 AutoClick 日志」，重点 `engine start nodes=...`、`tree no match ... seen=...`、`battle ...`。