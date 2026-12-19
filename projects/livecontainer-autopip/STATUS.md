# STATUS — LiveContainer + AutoClick（PiP 强化版）

更新时间：2026-12-19 20:35 (+08:00)（PiP 干净版+方窗实验，待真机验收）
分支：`autoclick2`（源码；main 只有文档）
上一构建：run `50481782442` success（画中画放大滑杆版，真机发现胶囊黑框/漏宿主列表）
本轮构建：见本提交触发的 GitHub Actions run，产物名不变；真机验收前不要报已修好
产物名：`livecontainer-autopip-sidestore-ipa` → `LiveContainer+SideStore-AutoClickDemo.ipa`（约 23.9 MB）

## 画中画（PiP）当前行为（2026-12-19 干净版）
- **手动开启/结束**：只有点 dock 画中画图标（原生 Button）、PiP 左上 X、右上返回按钮才结束；回前台**不自动结束**
- 系统**禁止自动起 PiP**：`canStartPictureInPictureAutomaticallyFromInline = NO`
- 默认：小窗口，比例按客 App 内容，内容等比 fit 完整不裁、居中、随窗口 bounds（KVO）捏合适应；竖屏完整上限约 192×418（系统封顶，`preferredContentSize` 只定比例）
- 容器只放客 App live view、背景纯黑；删整窗背景截图（胶囊黑框/漏宿主列表来源）、删私有 KVC 探测、删镜像槽位进容器、tick 只做存活探针
- **放大滑杆已去除**，完整显示开关已去除，定死完整不裁；旧键 `LCPiPFullContent` / `LCPiPContentZoom` 不再读，残留值无害
- 方窗实验：单个 App 设置里「画中画方窗大画面（实验）」`LCPiPSquareExperiment.<bundleId>`，按 App、默认关；开后申请方形 418×418，内容仍 fit 居中、两边可能留黑边。guest 场景重排未做，不硬改 scene 尺寸；关掉恢复默认
- `live views attached` 日志改报总数（moved+already），已挂不再误报 0

## AutoClick 已实现
- 三态球（真实图，base64 内嵌）：常态黑发 / 查找金发 / 战斗蓝发；气焰脉动 + 三束火焰 + 闪电 + 命中爆气
- 手势：点=开关、长按=开画布、拖动=移动；互不误触
- 节点画布：底部第 1 步向上、连线中点小节点可设「上一节点点完等几秒」
- 节点设置：别名、完全/包含、区域、识别点/固定坐标/只等待/认颜色、X/Y 取点、顺序、等待、**重试(0=无限)**、成功/备用
- 全局词：战斗 / 不点 / 必点（必点按列表顺序优先，点过冷却，严格匹配不长句命中）
- 颜色识别：区域取色 → 找同色像素簇中心点击
- 屏幕取色/取点：面板隐藏 → 截图 → 点画面采样
- 性能：画面指纹跳过重复 OCR、自适应降频、后台无 PiP 暂停扫描

## 已知限制
1. PiP 窗口尺寸由系统决定，无法超过 418×418 方框；竖屏完整不裁上限约 192×418，方窗实验内容 fit 居中会留黑边（guest 重排未做）
2. 不开 PiP 时 guest 挂起后仍可能被系统回收；guest 侧不可用 beginBackgroundTask（会杀宿主）
3. OCR 对极花哨艺术字仍可能漏；精确模式比 Fast 慢
4. 设备上若存在旧版 AutoPiP 组件（日志 `autopip.log` 的 `background detected / start_pip`），会与当前逻辑冲突，需删除旧组件

## 禁止
- 不搬宿主/跨进程点击；不用 ReplayKit；不用定时点击；不用 UIControl sendActions 点 Unity

## 构建历史（近期）
| run | 内容 | 结果 |
|---|---|---|
| 本轮 | PiP 干净版：删背景截图/滑杆/完整开关/私有探测 + 方窗实验开关（按 App） | 见 Actions |
| 50481782442 | 画中画放大滑杆（裁切可调） | success（真机胶囊黑框） |
| 50477249058 | 内容随窗口 + 1.15 放大 | success |
| 50469933136 | 方形最大窗 418×418 + 黑底 | success |
| 50467056799 | 完整显示/大窗 双模式开关 | success |
| 50465778266 | dock 图标改 Button | success |
| 50464474236 | 比例 1.55 半屏 + 长按尝试 | success |
| 50462959572 | 严格内容比例 | success |
| 50433655163 | PiP 尺寸 85% | success |
