# LiveContainer + AutoClick — 工程交接（简版）

> 新会话先读 `AUTOCLICK_HANDOFF.md`（含完整清单）与 `PIP_NOTES.md`（画中画专项）。源码在 `autoclick2` 分支，`main` 仅文档。

## 0. 结论
- 项目：`projects/livecontainer-autopip`
- 源码分支：`autoclick2`
- 上一构建：run `50496222465` success（报大4倍，真机：仍167×363，报大证伪）
- 本轮：容器 PiP 跟随方向+尽量最大，构建见本提交 Actions run，产物名 `livecontainer-autopip-sidestore-ipa` 不变
- 真机验收前不要报已修好（验收清单见 PIP_NOTES）

## 1. 构建
- Workflow：`.github/workflows/livecontainer-autopip.yml`（macos-26）
- 触发：push `projects/livecontainer-autopip/**` 或 workflow_dispatch
- 本地无 Xcode；全部 GitHub Actions
- 文档：下载 artifact，同证书重签覆盖安装

## 2. 本轮（2026-12-19 22:23 容器 PiP 跟随方向+尽量最大）
- 这是容器画中画不是单 App 画中画；只能 dock 图标手动开，手动关三途径，回前台不结束保留
- 切后台绝不自动起：两条路停了无条件销毁 controller+清 displayingVC（全屏 source 时 canStart=NO 拦不住系统自动起）；prepare 预热改空操作、设置页 onChange 删；重试/KVO/单 App 延迟 start 加前台检查，后台放弃
- 跟随方向：preferred 比例按可见客窗并集矩形（单窗即主窗），PiP 开着每0.5s查比例、变超8%动态改报；等比 fit 完整不裁不变形，捏合 KVO 跟随。不强迫转向，GO Play 不动
- 删：整窗背景截图（胶囊黑框/漏宿主）、放大滑杆、完整显示开关、私有 KVC 探测、`controlsStyle`、镜像槽位进容器、tick 重摆
- `attachLiveViews` 返回已挂总数，DidStart 不再误判重试；bounds KVO 只注册一次、注销配对
- 大窗口：多任务设置页「跟随方向大窗口」单键 `LCPiPSquareExperiment` 默认开；开后 preferred 等比缩放到长边1099甜点档（506×1099 唯一到上限的报法，未证实因果），尽量最大；关时原尺寸小窗。报大1760已证无效不要再试。日志 `orientation(...)/orient= want= got=`
- 单 App 路补 willStart/didStart/willStop/didStop 日志（auto=0 + appState + want/got）
- dock 原生 Button、最大化还原兜底不动；AutoClick/窗口化四开关不动

## 3. 已排除的做法（不要再试）
- guest 侧 `beginBackgroundTask` 保活（会让宿主计数归零 → 整包被杀）
- 宿主侧长时后台任务保活（到期被系统终止）
- 私有 KVC 改 PiP 窗口尺寸（无对应键/ivar，GitHub 无成功实证）
- preferredContentSize 报大绝对值推上限（本机 A/B 证伪：440 与 1760 同 got167×363）

## 4. 交付要点
- 球默认「关」，手动点球启动
- 全局词：必点按列表顺序、点后冷却；短词（≤3）只认完全相等
- 重试填 0 = 无限，不跳备用
- 连线小节点 = 上一节点点完后等几秒

## A/B 第一步：preferred 只设一次（2026-12-20）
- 背景：旧版 want=506x1099 四次 got=192x418，现版同 want got=167x363。审计头号嫌疑：现版开窗前同值 preferredContentSize 设 3 次（arm + refresh(arm,force) + refresh(start,force)），旧版只设 1 次。
- 本轮只改这一变量：容器路 refresh 时 want 与当前 preferred 同值跳过设置（preferredSkippedSame 计数），方向/比例真变化时仍动态改报，跟随方向保留。开窗前 preferredSet 应为 1。
- 不恢复 controlsStyle、背景截图、滑杆、KVC；不改后台不自动起/手动开/回前台不结束。
- 真机同条件验收（单窗竖屏、手动开）：日志 didStart 看 preferredSet=1、preferredSkippedSame>=2、want=506x1099、got 是否回 192x418；若仍 167x363，下一步才单变量试 controlsStyle。

## A/B 第二步（2026-12-20）
AB1排除。本轮controlsStyle=@1+纯色占位层，保留preferred只设一次/跟随方向/后台不自动起。验got、X/返回控件。

## 2026-12-20 PiP 三件
比例档位/摇杆/无图标点返回已实施，验收：逐档开窗got、黑框铺满、X/返回消失、点画面回App结束、后台不自动起、回前台不结束。

摇杆语义已修复：自动铺满单独开关默认开，手动 ×1.00–×1.40 不许缩小于 fit，旧 zoom<1 迁自动；比例档位默认 3:4。验收不黑窗、铺满、点返回、后台不自动起。

## PiP 宽高分开调整（2026-12-20）
摇杆拆横向拉伸 ×1.00–×1.80、纵向拉伸 ×1.00–×1.40，只 PiP 期间生效；自动铺满开时横向自动拉到铺满窗口宽、纵向 ×1（非等比横向拉伸消黑框不裁切），手动滑杆禁用；关时两滑杆独立调。旧单滑杆存值迁移到横纵同值。两轴下限锁完整 fit。默认 3:4 档、controlsStyle=@2 无图标点返回、跟随方向、后台不自动起、手动开、回前台不结束保留。待真机验收。

## PiP 5:6 档（2026-12-20）
档位 0原比例/1稍宽/2宽/3=3:4/4=5:6(默认)/5=1:1方窗，默认 5:6 一次性迁移可切回。日志 tier/want/got。待真机验收。


## 2026-12-20 20:47 比例档位扩全（待真机验收）
- 爸爸：5:6 窗口确实大了点，想再长一点，并扩多几档宽版高版。
- 高版：原比例/2:3/3:4/4:5/5:6/6:7/1:1；宽版：7:6/6:5/5:4/4:3/3:2/16:9；旧稍宽/宽保留。
- 默认改 6:7 一次性迁移（LCPiPTier67Migrated），之后改档不再覆盖。宽版长边锁 1099。
- 保留宽高分开滑杆、自动铺满、controlsStyle=@2 无图标点返回、跟随方向、后台不自动起。

## 2026-12-20 21:06 窗口宽/高滑杆实时调比例（待真机验收）
窗口宽/高滑杆 LCPiPWindowW/H 各 0.40–1.80 步进 0.01，preferred 按宽/高比长边 1099；选档位同步滑杆、手动拖以滑杆为准；PiP 开着 tick 轮询存值动态改报，日志 wh/ratio/want/got。内容拉伸横 ×2.50、纵 ×2.00。保留自动铺满、controlsStyle=@2、跟随方向、后台不自动起。

## 2026-12-23 锁定捏大尺寸实验（待真机验收）
- 爸爸：双指捏着窗口几乎满屏，松手弹回固定最大档（got=332x363，wh1.40x1.53），捏着没法点返回，要锁住捏大尺寸。
- 设置加「锁定捏大尺寸（实验）」开关 LCPiPLockPinch 默认开。tick 15fps 轮询实际窗口 got，baseline 只取开窗稳定最大档、只升不随缩小下调（2026-12-23 真机 332x363 被 250x273/190x208 覆盖误 armed 已修），peak 须超 baseline 面积 12% 才 armed，松手回落到 peak 92% 以下首帧立刻按 peak 宽高比重报 preferredContentSize（长边 1099）并保持，tick 刷新不改回滑杆值；系统不跟 1s 后微调重报最多 3 次。日志 lock baseline/armed/attempt/giveup 带 peak/got/want。
- 点返回只认单指（numberOfTouchesRequired=1），双指捏不误触发，捏完单指点仍返回。
- 诚实标注实验：preferred 只定比例，系统天花板可能不跟，锁不住日志实锤。保留宽高滑杆、拉伸、档位、controlsStyle=@2、后台不自动起、手动开、回前台不结束。

## 后台保活（2026-12-23）
基线 d07d1655。LCKeepAlive 默认开（多任务设置「后台保活（实验）」），LCMirrorSession 区分 PiP 会话与保命链，LCMirrorLowPower 息屏降载。真机验：无 PiP 切后台挂机/Blued 收信息、挂 PiP 息屏 10/30 分钟 PID 不变、日志 keepalive renew/screen-off/foreground。未真机确认不报修好。

- 2026-12-23 杠杆实时同步：捏大过程 tick 实时写宽/高杠杆（范围扩 0.40-2.50）并按峰值比例重报 preferred，不等松手；日志 lever sync。真机日志 armed peak=440x481 多次无 attempt，松手检测未触发。preferred 只定比例，待真机验 got 是否停峰值。

- 定版：放到最大自动锁定不自动变小，参数以画中画捏出为准锁死；设置杠杆只读显示+解锁/重置按钮，不手动拉。
