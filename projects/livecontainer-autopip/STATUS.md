# STATUS — LiveContainer AutoClick

更新时间：2026-12-07 21:23 (+08:00)
分支：`autoclick2`（源码）
基于：`2dd50e5`
AutoClick 代码：`b668a0c`
最新构建：run `47807597695` success

## 最新产物
- 名称：`livecontainer-autopip-sidestore-ipa`
- 本地：`/var/minis/workspace/auto_pip/LiveContainer+SideStore-AutoClickDemo.ipa`
- SHA256：`24caee1ec1275f81d825dfb6ea1afccc4de0587a6505115cc06198cfc3e4afa1`
- 大小：约 23.8 MB

## 已实现
- 单 App 总开关 + 查看日志
- 手动启动悬浮球：40px 卡通脸、开/关/战徽章、眨眼/微笑/浮动
- 节点画布：底部第 1 步向上延展、默认最小居中
- 节点设置：别名、exact/contains、区域、文字中心/固定坐标/只等待、X/Y 取点、重试、order、成功/备用小卡片
- 方案：命名/新建/切换/重命名/删除（二次确认）/循环次数
- 引擎：跳过扫描所有节点、允许回退、2s 同节点冷却、防 self-next
- 战斗模式：Enemy Skill / TURN / DAMAGES 入口，4s 轻量检测，结算/非战斗立即退出
- 共享日志 `LCAutoClickSharedLog`

## 已知问题
1. 后台被杀：LiveProcess App Extension 普通后台无保活；建议开 PiP + 修复后台任务标识符。
2. OCR 偶发漏识艺术字。
3. 画布/方案 UI 待真机继续细调。
4. `main` 只有文档，源码在 `autoclick2`。

## 禁止
- 不搬宿主/跨进程点击
- 不用 ReplayKit
- 不用定时点击
- 不用 UIControl sendActions 点 Unity