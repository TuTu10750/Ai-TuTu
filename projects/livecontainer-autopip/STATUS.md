# STATUS — LiveContainer + AutoClick（PiP 强化版）

更新时间：2026-12-19 22:23 (+08:00)（容器 PiP：跟随方向+尽量最大，待真机验收）
分支：`autoclick2`（源码；main 只有文档）
上一构建：run `50496222465` success（等比报大4倍，真机反馈：want=1760x3824 仍 got=167x363 细条，报大证伪）
本轮构建：见本提交触发的 GitHub Actions run，产物名不变；真机验收前不要报已修好
产物名：`livecontainer-autopip-sidestore-ipa` → `LiveContainer+SideStore-AutoClickDemo.ipa`（约 23.9 MB）

## 容器画中画（PiP）当前行为（2026-12-19 22:23）
- 这是 LiveContainer **容器**画中画（dock 图标手动开，装多任务宿主里的客窗），不是单个 App 的画中画；单 App 路是原版标题菜单那条
- **只能手动开**：点 dock 画中画图标（原生 Button）才开；手动关三途径：dock 图标、PiP 左上 X、右上返回按钮；回前台**不自动结束**
- **切后台绝不自动起**：video-call 型 PiP 的 source view 全屏时 `canStart...=NO` 拦不住系统自动起（只管 inline），治本是停了无条件销毁 controller+清 displayingVC、删预热 arm、重试/KVO/单 App 延迟 start 加前台检查；`canStart...=NO` 保留作保险不靠它
- **跟随方向**：比例按客窗当前实际内容矩形（可见客窗并集，单窗即主窗）报，竖屏报竖、横屏报横；PiP 开着时每 0.5s 检查比例，变化超 8% 动态改报 preferredContentSize（B站 feed 竖→播视频横自动横宽）；内容等比 fit 完整不裁不变形，捏合 KVO 跟随。不强迫 App 转向、不改 guest scene 方向，GO Play 不动
- 容器只放客 App live view、背景纯黑；删整窗背景截图（胶囊黑框/漏宿主列表来源）、删私有 KVC 探测、删镜像槽位进容器、tick 只做存活探针
- **放大滑杆已去除**，完整显示开关已去除，定死完整不裁；旧键 `LCPiPFullContent` / `LCPiPContentZoom` 不再读，残留值无害
- 大窗口：多任务设置页「容器画中画跟随方向大窗口」宿主级单键 `LCPiPSquareExperiment`（键保留兼容已开），**默认开**；开后 preferred 尺寸等比缩放到长边 1099 甜点档再报（竖屏 440×956→506×1099，唯一拿到上限 got=192×418 的报法；横屏→1099×506），尽量保持系统支持的最大尺寸。未证实甜点是 want 功劳还是捏合记忆，开窗仍可能是系统默认档 167×363、捏合才到上限 418，不承诺欺骗系统。关掉按内容原尺寸报恢复小窗。单 App 路不读此键
- 窗口大小口径：preferredContentSize 只报比例（GitHub/原版/Apple 证据 + 本机 A/B：want440 与 want1760 同 got167×363），窗口系统定，高度/宽度封顶约 418。日志 `orientation(...): portrait/landscape rect= aspect= large= want= got=` + didStart `orient= want= got= scale=`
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
1. PiP 窗口尺寸由系统决定，高度/宽度封顶约 418；开窗是系统默认档（竖屏 167×363），捏合才到上限（192×418），无合法/私有路开窗即上限
2. 不开 PiP 时 guest 挂起后仍可能被系统回收；guest 侧不可用 beginBackgroundTask（会杀宿主）
3. OCR 对极花哨艺术字仍可能漏；精确模式比 Fast 慢
4. 设备上若存在旧版 AutoPiP 组件（日志 `autopip.log` 的 `background detected / start_pip`），会与当前逻辑冲突，需删除旧组件

## 禁止
- 不搬宿主/跨进程点击；不用 ReplayKit；不用定时点击；不用 UIControl sendActions 点 Unity

## 构建历史（近期）
| run | 内容 | 结果 |
|---|---|---|
| 本轮 | 容器 PiP：跟随方向+尽量最大（客窗矩形比例、长边1099甜点档、动态改报） | 见 Actions |
| 50496222465 | 容器 PiP：等比报大4倍 | success（真机：仍167×363细条） |
| 50493590055 | 容器 PiP：3:4 拉伸填满 | success（真机：高度没加高、变形） |
| 50491674449 | 容器 PiP：后台不自动起+方窗宿主级 | success（真机：方框黑边/竖形太小） |
| 50488081476 | PiP 干净版+方窗按 App | success（真机：后台自动起/窗口没变大） |
| 50481782442 | 画中画放大滑杆（裁切可调） | success（真机胶囊黑框） |
| 50477249058 | 内容随窗口 + 1.15 放大 | success |
| 50469933136 | 方形最大窗 418×418 + 黑底 | success |
| 50467056799 | 完整显示/大窗 双模式开关 | success |
| 50465778266 | dock 图标改 Button | success |
| 50464474236 | 比例 1.55 半屏 + 长按尝试 | success |
| 50462959572 | 严格内容比例 | success |
| 50433655163 | PiP 尺寸 85% | success |

## A/B 第一步：preferred 只设一次（2026-12-20）
- 背景：旧版 want=506x1099 四次 got=192x418，现版同 want got=167x363。审计头号嫌疑：现版开窗前同值 preferredContentSize 设 3 次（arm + refresh(arm,force) + refresh(start,force)），旧版只设 1 次。
- 本轮只改这一变量：容器路 refresh 时 want 与当前 preferred 同值跳过设置（preferredSkippedSame 计数），方向/比例真变化时仍动态改报，跟随方向保留。开窗前 preferredSet 应为 1。
- 不恢复 controlsStyle、背景截图、滑杆、KVC；不改后台不自动起/手动开/回前台不结束。
- 真机同条件验收（单窗竖屏、手动开）：日志 didStart 看 preferredSet=1、preferredSkippedSame>=2、want=506x1099、got 是否回 192x418；若仍 167x363，下一步才单变量试 controlsStyle。

## A/B 第二步（2026-12-20）
AB1 preferred只设一次真机仍167x363，变量排除。本轮恢复controlsStyle=@1（arm后，日志controlsStyle set ok/fail）+容器纯色占位层铺满440x956（live views之下，不截图无胶囊）。风险：controlsStyle可能影响PiP控件，须验X/返回。看got是否回192x418。

## 2026-12-20 PiP 更大窗口+摇杆+无图标点返回
- 比例档位开关 LCPiPAspectTier：0原比例0.46/1稍宽0.55(默认)/2宽0.65/3=3:4 0.75，竖屏preferred按档位报，横屏跟随方向。
- 摇杆 LCPiPZoom：0自动铺满(默认，只PiP期间容器transform)，>0为fit倍数，结束恢复，容器内不受影响。
- controlsStyle @2藏全部控件(含X/返回，iOS16+多源证据；@1只藏播放控件)，点PiP画面手势restore+stop。
- 放大后系统记最大档下次默认最大（爸爸真机确认）；窗口再大靠比例档位，系统上限不变。

## 2026-12-20 PiP 摇杆缩放语义修复
- 真机问题：摇杆滑杆 0~1.6、0=自动，存值 ×0.05 被当字面倍数，PiP 全黑内容缩成中间小条。
- 修复：自动铺满改单独开关 LCPiPZoomAuto（默认开）；手动滑杆只许 ×1.00–×1.40，缩放下限锁死完整 fit，任何存值不许缩得更小。
- 旧存值迁移：zoom<1（含 0/0.05/0.30）迁为自动，防升级后黑窗；zoom>1.4 钳到 1.4。
- 比例档位默认改 3:4（got=272x363 面积最大；稍宽档 200x363 已证更小），旧存值一次性迁移，档位开关保留。
- 保留 controlsStyle=@2 无图标点返回、跟随方向、后台不自动起、手动开、回前台不结束。

## PiP 宽高分开调整（2026-12-20）
摇杆拆横向拉伸 ×1.00–×1.80、纵向拉伸 ×1.00–×1.40，只 PiP 期间生效；自动铺满开时横向自动拉到铺满窗口宽、纵向 ×1（非等比横向拉伸消黑框不裁切），手动滑杆禁用；关时两滑杆独立调。旧单滑杆存值迁移到横纵同值。两轴下限锁完整 fit。默认 3:4 档、controlsStyle=@2 无图标点返回、跟随方向、后台不自动起、手动开、回前台不结束保留。待真机验收。

## PiP 5:6 档（2026-12-20）
宽高分开调整真机可信（横向×1.55纵向×1.00铺满无黑框）后，比例档位加 5:6（0.833，tier=4）与 1:1 方窗（tier=5）两档，默认改 5:6 一次性迁移（LCPiPTier56Migrated），档位开关保留可切回 3:4 等。日志 tier/want/got。宽高分开滑杆、自动铺满、controlsStyle=@2 无图标点返回、跟随方向、后台不自动起保留。待真机验收 5:6/方窗 got 尺寸。


## 2026-12-20 20:47 比例档位扩全（待真机验收）
- 爸爸：5:6 窗口确实大了点，想再长一点，并扩多几档宽版高版。
- 高版：原比例/2:3/3:4/4:5/5:6/6:7/1:1；宽版：7:6/6:5/5:4/4:3/3:2/16:9；旧稍宽/宽保留。
- 默认改 6:7 一次性迁移（LCPiPTier67Migrated），之后改档不再覆盖。宽版长边锁 1099。
- 保留宽高分开滑杆、自动铺满、controlsStyle=@2 无图标点返回、跟随方向、后台不自动起。

## 2026-12-20 21:06 窗口宽/高滑杆实时调比例（待真机验收）
- 爸爸：6:7 宽度合适但窗口高度不够，加画中画宽/高滑杆实时调整比例；内容横竖拉伸摇杆数据加大。
- 设置加窗口宽 LCPiPWindowW / 窗口高 LCPiPWindowH 两滑杆，各 0.40–1.80 步进 0.01，显示数值与当前比例约分；preferred 按宽/高比报、长边 1099。档位 Picker 保留，选档同步宽高滑杆，手动拖后以滑杆为准。
- 实时：PiP 开着 tick 每 0.5s 轮询存值，want 变了动态改报 preferredContentSize，日志 orientation 带 wh/ratio/want/got，试系统窗口跟不跟变。
- 内容拉伸加大：横向 ×1.00–×2.50、纵向 ×1.00–×2.00。文案区分窗口比例滑杆 vs 内容拉伸滑杆。
- 保留自动铺满、controlsStyle=@2 无图标点返回、跟随方向、后台不自动起、手动开、回前台不结束。

## 2026-12-23 锁定捏大尺寸实验（待真机验收）
- 爸爸：双指捏着窗口几乎满屏，松手弹回固定最大档（got=332x363，wh1.40x1.53），捏着没法点返回，要锁住捏大尺寸。
- 设置加「锁定捏大尺寸（实验）」开关 LCPiPLockPinch 默认开。tick 15fps 轮询实际窗口 got，baseline 只取开窗稳定最大档、只升不随缩小下调（2026-12-23 真机 332x363 被 250x273/190x208 覆盖误 armed 已修），peak 须超 baseline 面积 12% 才 armed，松手回落到 peak 92% 以下首帧立刻按 peak 宽高比重报 preferredContentSize（长边 1099）并保持，tick 刷新不改回滑杆值；系统不跟 1s 后微调重报最多 3 次。日志 lock baseline/armed/attempt/giveup 带 peak/got/want。
- 点返回只认单指（numberOfTouchesRequired=1），双指捏不误触发，捏完单指点仍返回。
- 诚实标注实验：preferred 只定比例，系统天花板可能不跟，锁不住日志实锤。保留宽高滑杆、拉伸、档位、controlsStyle=@2、后台不自动起、手动开、回前台不结束。

## 后台保活降载（2026-12-23）
- 无 PiP 保命开关 LCKeepAlive 默认开：关 PiP 不断客体续命链，低频续期 backgroundTask（提前 10s 续，不等过期竞速）；切后台不自动起 PiP 不变。
- 降载：客体镜像亮屏 PiP 18→12fps，息屏/无 PiP 1fps 256px 心跳帧；宿主 tick 15→10fps，探针 2→5s，息屏跳过锁定/方向轮询且不解码帧。
- memory warning：宿主清帧缓存，客体 malloc pressure relief。
- 诊断：日志 keepalive 事件带 host/guest PID、footprint、续命事件、息屏/亮屏/前后台。
- 诚实边界：概率改善不保证常驻，耗电增加；画面不能停靠客体继续执行，截图心跳只是证明活着。

- 2026-12-23 杠杆实时同步：捏大过程 tick 实时写宽/高杠杆（范围扩 0.40-2.50）并按峰值比例重报 preferred，不等松手；日志 lever sync。真机日志 armed peak=440x481 多次无 attempt，松手检测未触发。preferred 只定比例，待真机验 got 是否停峰值。

- 定版：放到最大自动锁定不自动变小，参数以画中画捏出为准锁死；设置杠杆只读显示+解锁/重置按钮，不手动拉。

- 麦克风代录 E0+E1 探针（2026-12-24）：开关 LCMicProbe 默认关（多任务设置「麦克风代录探针」）。客体 LivePlugIn 只记录不替换：AVAudioSession category/激活/权限、AVAudioRecorder、AVAudioEngine、AudioQueueNewInput/Start、AudioComponentInstanceNew（type/subtype，VoiceProcessing 定层）、AudioUnitInitialize/Start/SetProperty，日志经共享 defaults 转打 LC-AutoPiP.log 的 mic guest 行。宿主 PiPManager 主进程 AVAudioEngine 采集，PCM 写 AppGroup mic-probe-ring.pcm 环形 4MB，每 2s 打 mic host capture sr/rms/peak/bytes；关开关停录恢复 Playback。真机测：开探针→多任务开微信按住语音、再视频通话说话，Blued 同样各一次→拉 LC-AutoPiP.log 看 mic guest/mic host 行。E2 语音消息 shim、E3 通话 shim 未做。

- 全局美颜 E0+E1（2026-12-24）：美颜相机全套分组（美肤磨皮/美白/红润/锐化、五官大眼/瘦鼻、脸型瘦脸/小头/下巴、高级自然滤镜/背景虚化）+镜头镜像，开关 LCBeautyEnabled/LCBeautyMirror 默认关，参数 LCBeauty* 0-1。E0 探针共用 LCMicProbe 开关记录 output/delegate/帧格式/预览路，日志 beauty 行经共享 defaults 转打。E1 单应用 hook AVCaptureVideoDataOutput delegate 代理帧回调：CI 高反差磨皮（MetalPetal/YUCI 同算法 CI 等价链，未引新依赖）+美白红润锐化，Vision 76 点 10Hz warp 瘦脸大眼瘦鼻下巴，人像分割背景虚化，镜像翻转；处理失败直通原帧。多任务扩展无摄像头，等代采骨架复用。真机测：设置开全局美颜→单应用模式开微信视频通话看对方画面与本地预览、调滑杆、开镜像确认左右、切前后摄；探针开时拉 LC-AutoPiP.log 看 beauty 行。

- 虚拟视频 E1+E2（2026-12-24）：开关 LCVCamEnabled 默认关（多任务设置「虚拟视频」+选文件入口+缩放三档 LCVCamMode 0填满裁边/1完整黑边/2拉伸铺满）。设置页选视频拷进 AppGroup 共享容器 vcam-video.<ext>，文件名存 LCVCamFileName。单应用客体帧回调换帧：AVAssetReader 按原帧像素格式（BGRA/420v/420f）解码只取像素、preferredTransform 摆正、三档缩放对齐原帧尺寸、用原帧 PTS/duration 重打包，播完重建 reader 循环（日志 vcam loop）；美颜开时作用在虚拟帧上。预览同步：PreviewLayer 叠黑遮罩+AVSampleBufferDisplayLayer 同一路帧 enqueue，关开关隐藏。无文件/解码失败直通真帧不崩。多任务泵模式（E4）未做，扩展无真帧回调时不生效。真机测：设置选竖屏视频→开虚拟视频→单应用微信视频通话看对方画面/本地预览/循环点/三档缩放/切前后摄，关开关恢复真画面；探针开时日志 vcam reader/loop/preview。

- 2026-12-24 麦克风转发 E2：开关 LCMicRelay 默认关；宿主 PCM 写 AppGroup mic-relay-ring.bin 环形缓冲，客体假 AVAudioRecorder/AudioQueue 喂宿主 PCM 先通语音消息，通话 VoiceProcessing 只探针记录。待真机验。
