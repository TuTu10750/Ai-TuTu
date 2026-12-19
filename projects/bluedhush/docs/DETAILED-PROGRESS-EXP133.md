# BluedHush 详细进展与对接文档（EXP116 接手 → EXP133，2026-12-19）

> Minis 接手先读：TanTa `bluedhush-exchange/HANDOFF.md` §1（当前状态）→ 本文档 → Ai-TuTu `albumcity133` 分支源码 `projects/bluedhush/`。读完向 Arue 复述当前任务、阶段、三条铁规则再动手。
> 铁规则：①先查原工程资料对照、再查 GitHub 类似项目、然后行动，不猜不推理，每实现点标证据；②交付前跑 delivery_check，不过不交付；③删文件/花 bolts/不可逆操作先问 Arue。

## 1. 接手点 EXP116（2026-12-19 13:18）

- Arue 把完整工程+成品+详细说明+最终结论推上 GitHub：Ai-TuTu 主线 `c24885e9`，最终结论 `0d072d5c`，完整工程 `45a0780e`，详细说明 `f3453215`，分支 `albumcity116` 已合并 main。
- 完整工程 `projects/bluedhush/`；源码包 `release/bluedhush-src-076ALBUMCITY116.tar.gz`（1.39MB）；成品在 Ai-TuTu `release/`，TanTa `bluedhush-exchange/builds/` 同步；说明 `release/README-076ALBUMCITY116.md`（216 行），TanTa `docs/TRACK-FEATURE-076ALBUMCITY116.md` 同步；结论 TanTa `results/album-city-116.md`。
- EXP116 成品 delivery_check 全过，tag `076ALBUMCITY116`；deb 902,014B、dylib 1,074,912B、plist 76B。
- Arue 手做部分原样留档：每轮 diff 对账确认其文件未动未少；要碰相连处先停下问 Arue。

## 2. 编译与交付规矩

- 编译线：Muse 直连 Altare 沙盒自编，`ssh -i ~/.ssh/id_ed25519 root@sg-sgp08.altare.global -p 32641`，工程沙盒 `~/Ai-TuTu`；连不上先查是否迁节点，不要重启沙盒。
- 编译参数：`export THEOS=/root/theos` 后 `make package MODULESFLAGS= ARCHS=arm64 DEBUG=0 FINALPACKAGE=1 -j2`（默认参数撞 clang 模块与 arm64e lipo 失败）。`-j1/-j2`，编前看 `memory.current`；磁盘超 85% 先清构建缓存和旧产物并报清理前后数字。
- 每轮三件套文件名不带版本号：`BluedHush.deb` / `BluedHush.dylib` / `BluedHush.plist`，本地 `~/workspace/your_files/album-city-NN/`。
- **交付硬规矩**：交付前跑 `~/workspace/goals/bluedhush/hidden_files/delivery_check.py <三件套目录> <轮次号>`，退出码 1 不交付（起因 EXP82 tag 没升、手动验漏）。不再人肉验 tag。
- 源码备份：Ai-TuTu `albumcityNN` 分支 `projects/bluedhush/`，只拷纯文本源码 + `MANIFEST-expNN.md`；snapshot 单批原始字节 ≤4MiB，推送后读回验证。
- HANDOFF 更新：先读 TanTa 线上版在其上改 §1，禁止本地旧版覆盖；推送后读回逐字节一致。
- Hook 纪律：新钩子首行入口日志；入口日志为 0 只查安装不改函数体；同一 selector 只装一套钩；写 replacement 前核 type encoding；日志命中不等于生效。
- 面板类先做聊天框互动预览给 Arue 体验确认，定版后交接附参考图+图纸说明（Minis 只看文字会猜）。

## 3. EXP117–133 逐轮进展

### EXP117（albumcity117 `31ce819d`，HANDOFF `11297fbb`）
Arue 四问题：在线按距离排序、来访加载不全、我查看过的人不刷新、主页相册小图压大图。改：online 时 list/grid 按 distance 稳定排序；访客链节流 0.12s、delay 0.45→0.08、退避 1.2→0.8；visitTable 强制 refreshVisit 8s 节流；相册高清选最大 imageView 藏小图。真机：未解决、启动变慢、排序未生效。

### EXP118（`c37db8e0`，HANDOFF `ea7811af`）
排序根因：parse 命中 online 但 setListArray/setGridArray 入口零触发，宿主绕 setter 写 ivar；改 parse 后原地排 listDataSources/gridDataSources + inputWithArray 双保险。启动慢：访客链 delay 0.08 请求/扫描/日志风暴，改 0.22 + 扫描 0.6s 节流。查看刷新改 willAppear+1s 强制。追踪图钉换用户头像（圆形白边红尾巴，只改图标）。真机：排序仍未生效、滑动白块+筛选闪现、来访要加载、图钉灰空、相册每划「加载失败」。

### EXP119（`42debb01`，HANDOFF `bc0cffeb`）
排序：parse 时数据未入、setter 被他钩覆盖；换显示层 getter `listArray`/`gridArray` + `objectsForListAdapter:` 返回排序副本。白块：`p_totalHeight ret=321` 只钳 277 漏钳，改 >140 钳 140。来访缓存优先合并快照。图钉全窗口搜左上圆形 ≥80px 真图。相册只重拉已加载降级图。真机：进身边页几秒闪退。

### EXP120（`26bcbb66`，HANDOFF `98e0a04e`）— 距离排序定版
闪退实锤：getter 返回不可变副本，宿主 `removeAllObjects` 崩（NSInvalidArgumentException），且宿主靠 getter 追加分页。改底层可变数组原地整表排序返回本体；翻页追加后整表重排，全量全局近到远（完善原版只有首几页有序），无距离排尾。**Arue 14:07 真机确认距离排序完成。**

### EXP121（`a2b3a97e`，HANDOFF `1ffc18f0`）— 定位不飘、相册无弹窗定版
虚拟定位漂移：自家只钩 latitude/longitude/p_saveLocation，真实 GPS 经 `BDLocationService locationManager:didUpdateLocations:`、cache getter、`CLLocationManager.location` 渗入；补齐应用层全链换虚拟值。相册弹窗：PhotoHQ sd_setImage 取消宿主加载致报错 toast，停重拉保留小图隐藏。来访快照落盘 Documents。**Arue 14:21 确认定位没飘、相册无失败提示，均定版。** 白块、来访加载仍在。

### EXP122（`474b3013`，HANDOFF `75b5e93e`）
白块实锤 `UIView (0,109,440,67)`：277=101+67(p_footerHeight)+59+50，footer 段即白段；`p_footerHeight` 源头归零、header 140→73、白视图塌陷隐藏。来访快照同步落盘+每次重试恢复+藏菊花。「痒了么？」闪现：身边 tab 在底下即显示、y 钳制、0.5s 保活。真机：白块没了、痒了么解决，但首个用户被挡大半。

### EXP123（`a473933d`，HANDOFF `ac396f36`）— 身边页无白块不裁切
header 73 使首行 y=73 被固定区（backing 到 140、筛选行 108–135）盖住；`WHITE_BLOCK_TARGET` 73→140 恢复，footer 归零与白视图塌陷保留。**Arue 14:48 确认无白块不裁切。** 宿主筛选图标滚动重现、来访仍加载。

### EXP124（`4b0288a1`，HANDOFF `d3a8e88d`）— 身边页定版
图标 `BDNearbyTopFixAtTheMomentView_V2` 源头强制隐藏（setHidden 强制 YES + `isAtTheMomentState_show_V2` 返 NO，开关 `BHSwitch_no_dating_banner`）。来访快照从未落盘实锤：模型不支持归档（encodeWithCoder unrecognized）；改手工序列化 plist-safe ivar 存 `Documents/BHVisitorSnap124.plist`，KVC 重建；空状态视图源头隐藏。**Arue 14:59 定版身边页**；来访仍要加载（恢复路径当时未验证）。

### EXP125（`262e1fa4`，HANDOFF `59991580`）
顶部条侧滑返回转场中提前出现：willAppear 立即显示；改 animated 延到 viewDidAppear，转场期入口/顶部条隐藏。真机：过窄，进主页提前消失、返回顿一下，Arue 要渐变动画。

### EXP126（`166c6587`，HANDOFF `bcd33fb2`）— 顶部渐变动画
transitionCoordinator 同步渐隐/渐显（alpha、scale 0.92、translateY -8），侧滑跟手 scrub、取消回弹，无 coordinator 兜底 0.35s，无视减弱动态；动画期保活/layout 让行（`gTopAnim`/`gBarAnim`，日志 `v126 entry/bar anim fade-in/out`）。待 Arue 真机确认手感（他随后转新功能，未反馈）。

### EXP127（`ae50e2e0`，HANDOFF `603edaba`）— 四功能首版
证据先行：四开关 key/默认全证实默认全关（`switch_spy_detect`/`switch_stalk`/`switch_spoof_lite`/`switch_nearby_album`），原版日志四功能零命中、安卓无对应类，按面板行为规格自研；证据档本地 `four-features-evidence.md`。实现新模块 `BHSpyWatch`：双面板（上你瞅啥下瞅你咋滴）警察小人入口、你瞅啥访客频次账本（`Documents/BHSpyLedger127.plist`，分/时/天窗口+阈值、降序、左滑移除、一键清空）、瞅你咋滴面板+名单本地增删+长按头像菜单、显示对方属性（增强分类开关）、身边列表相册（相册分类开关）、聊天顶部紫色三行资料卡；字段探针 dump 日志 `[BHSpy] v127 probe dump`。真机：面板乱高、材质不对、属性没出、入口滑动才出。

### EXP128（`b71fc428`，HANDOFF `30f18180`）
属性开关已开，dump 实锤 `_role=str1`，原值形扫描误命中 `_adm_type_source=0` 且改宿主标签致体型截断；改只取 `_role/role` 自家小标签贴后。入口只靠定时器+TopVC 判断，改钩身边 VC willAppear/layout 常驻。面板固定高+玻璃层固定 332×410 不缩放致奶白，改高度自适应+玻璃子视图跟随 bounds+遮罩全透明。真机：入口仍滑动才出、面板太高要居中、属性 -1 显示、动态标签盖属性、相册未实现。

### EXP129（`df0993b6`，HANDOFF `2c943a1f`）
入口 willAppear 零命中、TopVC 门控判错；改入口挂身边 VC 自身 view 同步常驻。双卡垂直居中压紧凑。`_role` 负值映射「其他」。属性开时隐藏「X条动态」标签。相册模型无 URL 且旧 strip 条件永不成立；改宿主 `+[BDHomeAlbumManager fecthAllPhotosWithPage:userId:success:failure:]` 节流拉取（3 并发、正负缓存）签名下缩略图条点大图，日志 `[BHSpy] v129 album fetch/urls`。真机：面板过窄、质感动效不像虚拟定位、属性标签飞。

### EXP130（`6a718e14`，HANDOFF `47cdb9b2`）— 面板虚拟定位同参
逐项同参虚拟定位定版（见 §4 对照表），`BHVLocPanel.h/.m` 仅新增导出 `BHVLocMakeGlassSwitch`/`BHVLocApplyTextShadow`，定版逻辑未改。属性标签飞实锤锚到昵称行（chipX=104，正常 223–234）；改挂 contentView、layout 后锚、锚点合理性校验、prepareForReuse/layoutSubviews 本类钩复用清除重锚。相册 fetch 零命中，加四开关状态日志 `[BHSpy] v130 switch state attr= album= spy= stalk=`，并发满排队重试。真机：开关要上标题右侧、表情标签去掉、长按没菜单、相册未实现。

### EXP131（`ab3ef847`，HANDOFF `76081794`）
日志 switch state `attr=1 album=0 spy=0 stalk=0`：相册开关关故 fetch 零命中，非拉取失败。面板开关移标题右侧删重复行卡高 -42；emoji 表情 pill 隐藏；长按改挂 cell contentView+主页 header、头像区 zone 门控、同时识别 delegate、attach/handler 入口日志，主页 uid 经 profile 缓存/ivar 扫描；相册开开关清负缓存+reload 即时拉取，page1 空重试 page0。真机：身边长按有菜单但松手进主页误触、主页长按没菜单。

### EXP132（`9012c48b`，HANDOFF `7cc15482`）
误触根因手势 cancelsTouchesInView=NO+同时识别松手穿透选中；改 cancelsTouchesInView=YES、delaysTouchesEnded=YES、同时识别仅限 pan，菜单期冻结 table allowsSelection+userInteraction，backdrop 点外关闭。主页头像门控从未匹配；改选 header 最大图片承载视图三处挂手势，attach 日志按 src 分计数。相册开关仍关。真机：表情动态 pill 还在。

### EXP133（`8e746ca6`，HANDOFF 已更新 §1）— 当前最新，待真机
图片型表情 pill（黄脸图无文字）漏藏；`SWHideEmojiPills` 扫 cell 子树认标签行带（y22–70、h12–32、x≥70），小 UIImageView/emoji-only 标签上溯 pill 容器整颗藏，容器有有意义文字不藏，复用恢复再判定，日志 `emoji pill hidden cls= frame= img=`。待真机：表情 pill 消失、不误伤、滚动不串、旧功能无回归。

## 4. 面板信息（双面板规格）

- 入口：顶部「交友」旁原同城位置警察小人线条图标（宿主扁平灰线+宿主蓝点缀：大盖帽、帽徽星、眉眼、肩章、领带、胸徽），进页常驻不靠滑动。
- 双卡独立不合并：上「你瞅啥？」（高频访问名单），下「瞅你咋滴！」（名单面板）；整体垂直居中、下卡离底栏；开关在标题右侧（标题+开关+徽标+关闭钮），无重复名称行。
- 你瞅啥：徽标「可疑 X / 共 Y」，统计窗口 [30][天] 内访问 ≥ [3] 次，数字可改、单位分→时→天循环；名单次数降序、点行进主页、左滑移除、一键清空；原版口径近 30 天记录 500 人可疑 3 人，分/时/天为自家扩展。
- 瞅你咋滴：访问间隔 [30][分] 可调、名单本地增删、长按头像（身边列表+主页）玻璃气泡菜单「瞅他（加入名单）/瞅你咋滴列表」加入；长按松手不穿透进主页。
- 材质动效与虚拟定位定版同参（EXP130 对照）：卡宽 332 钳 W-32、圆角 38、玻璃渐变/反射层跟随 bounds、红蓝边缘色散（粉色已去）、标题 18 Bold 白字阴影（opacity .9/r6）、关闭钮 34 玻璃圆钮、seg 胶囊 white .34/边 .55/r18/h36、玻璃开关 54×32 knob 弹簧 .30/.66 拨动水波 4 环、底部钮 h46/r23、展开弹簧 .42s damping .88 vel .25 scale .94→1 落地扫高光（下卡延迟 .09 错落）、收起 .35s easeIn scale .94、按压 down .10 scale .97/up .20 弹簧 .6、点卡水波 3 环、无视减弱动态。
- 分类球开关归属（现有七分类消息/去广/特权/相册/定位/增强/筛选，不新增悬浮球）：显示对方属性→增强，身边列表显示相册→相册，均默认关，拨动列表即时生效。
- 属性形态：列表标签行年龄/身高/体重/体型后补属性段（其他/1/0/0.5/side 等宿主隐藏值，`_role` 负值映射「其他」）；属性开时隐藏动态数标签与表情 pill；聊天窗口顶部紫色三行资料卡（属性·年龄 / 身高体重 / 日期时间）。
- 列表相册形态：所有用户相册签名下方横排缩略图条（约 6 张方图圆角）点开大图，无相册保持原样。
- 预览文件：本地 `~/workspace/your_files/spy-watch-preview/widget.html`（v13 定版聊天片段）+ 截图 preview-open/menu/list 等；TanTa `reference/exp133-panel/` 同步 widget 与截图说明。

## 5. 代码锚点

- `BHSpyWatch.m`：双面板、警察入口、你瞅啥账本、瞅你咋滴名单、长按菜单、属性 chip、相册条、表情 pill 隐藏、聊天资料卡；日志标记 `[BHSpy] vNNN …`（switch state / album fetch/urls / longpress attached/entry / emoji pill hidden / attr shown）。
- `BHChatLiveFix.m`：来访/查看页、访客链、在线距离排序（`[BHNearbySort]`，底层可变数组原地整表排序）、访客快照 `Documents/BHVisitorSnap124.plist`（`v124 snap persisted/restored`）。
- `BHWhite109Fix.m`：白块（`WHITE_BLOCK_TARGET=140`、p_footerHeight 归零、白视图塌陷）、TopFix 图标源头去除（开关 `BHSwitch_no_dating_banner`）。
- `BHTarget.m` 入口段 + `BHVLocBar.m`：顶部条/痒了么常驻、转场渐变（`gTopAnim`/`gBarAnim`）。
- `BHVLocPanel.m/.h`：虚拟定位面板（材质动效定版源）、追踪两面板、图钉头像；EXP130 新增导出 `BHVLocMakeGlassSwitch`/`BHVLocApplyTextShadow`。
- `BHVirtualLocation.m`：虚拟定位漂移修复（`[BHVLoc] v121 didUpdate replaced`）。
- `BHOverlay.m`：分类球七分类，定位组含虚拟+追踪›，筛选组痒了？。
- `Tweak.xm`：相册高清段（停重拉保留小图隐藏）等。
- 安卓原工程对照库本地 `~/workspace/bluedhush-work/android-original/`（55 类，34 类干净可对照，防撤回/别想玩消失/照片墙变形最重只看结构）；原版日志本地 `~/workspace/bluedhush-work/orig-log/`。

## 6. 状态总表

定版（Arue 真机确认，不回归）：距离排序（EXP120）、虚拟定位不飘（EXP121）、主页相册无加载失败弹窗（EXP121）、身边页无白块不裁切（EXP123）、身边页整体（EXP124）、痒了么常驻（EXP122）+顶部渐变动画（EXP126 待手感确认）、寻找目标+自动点赞（EXP60 完美）、同城源头去除、悄悄看、水波纹冻结、虚拟定位面板接受现状。
进行中待真机：双面板形态质感（EXP130 同参后未逐项确认）、你瞅啥名单累计（开关开+进访客页）、长按菜单身边防误触与主页出菜单（EXP132）、表情 pill 消失（EXP133）、属性段完整（已出，滚动不飞待确认）、列表相册（开关一直关着，打开后验 fetch/urls 出图）、聊天资料卡、来访加载一下（快照已落盘，恢复路径 restored 命中后是否仍转圈未闭合）、图钉真头像、查看页实时刷新。
下一步候选（Arue 未选不擅自开工）：跳过名单管理（推荐先做）、翻牌子列表过滤、防撤回先核实、别想玩消失/照片墙先确认证据。

## 7. 对接文件清单

- TanTa `bluedhush-exchange/HANDOFF.md`：唯一接手档案 §1 当前状态。
- TanTa `bluedhush-exchange/docs/DETAILED-PROGRESS-EXP133.md`：本文档。
- TanTa `bluedhush-exchange/reference/exp133-panel/`：预览 widget.html、截图（SVG 包裹）、README 说明。
- Ai-TuTu `albumcity133` 分支：源码 `projects/bluedhush/` + `MANIFEST-exp133.md` + 本文档 `projects/bluedhush/docs/DETAILED-PROGRESS-EXP133.md`。
- 成品三件套本地 `~/workspace/your_files/album-city-133/`。
