# AutoClick 构建记录（rebased）

## 分支
- `autoclick2`，基于最后有源码的提交 `2dd50e5`
- 已包含此前 44 个提交：PiP、虚拟屏幕、自适应缩放画面、拖动锁定比例、缩放后重启适配等
- AutoClick 代码提交 `e63d107`

## 产物
- `/var/minis/workspace/auto_pip/LiveContainer+SideStore-AutoClickDemo.ipa`
- SHA256：`c120001c0f40825c3f2125fa8c745f6f92cdeab76c24b069791a8b4dceb4afbc`

## 说明
- 之前误基于 `5dbe1ed`，缺少后面 44 个缩放/PiP 提交；本次已改基到 `2dd50e5`。
- 设置页同时保留：缩放后重启适配、自适应缩放画面、拖动锁定比例、虚拟屏幕尺寸跟随窗口。
- AutoClick 设置页只有总开关 + 查看日志；步骤在 App 内长按悬浮球配置。
