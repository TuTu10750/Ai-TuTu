# TB-20261225-01 先修列表相册出图（身边页相册条不出图）

- 状态：待执行
- 基线：分支 `albumcity282` @ `d3e6b891`（文档头；代码基线 `3c4ad84b`，其下 `8dbae4c7` EXP282 最终源码/标签修正版）；构建轮次 EXP283，新分支 `exp283-album-strip-fix`（从 albumcity282 头拉）
- 上一轮：无 TB 任务书。爸爸 2026-12-25 16:55 拍板「先修列表相册，它刚做了一大半了，目前还是不出图」——相册为本轮唯一解封项；全 App 液态风格顺延，未开工。

## 0. 证据锚点（先对照再动手，2026-12-25 主线程深读源码内容核实）

### 0.1 爸爸确认的规格（不许改口径）
- 老师原版取图：后台一个一个访问用户，取到才加载到身边页显示；完善后后台取图**不出现访问记录（无痕）**。嗅探只作辅助，不是主线。
- 间距：**没有相册的用户按原间距紧凑排；有相册的用户才额外预留相册位置**。
- 原版形态：年龄/身高/体重/身材/角色/数字同一信息行分隔符内联，动态数单独一颗；有相册时签名下方一排方图。
- 进身边页第一时间出图（缓存命中即出，取到即刷新可见行）。

### 0.2 原版硬证据（HANDOFF-2026-12-23 §4，别重挖）
- 相册条 `HushNAStripView -configureWithURLs:`：**54×54、步进 60、顶 5、圆角 8、间隔 6**。
- 行高 `_HushNARowExtraHeight` 返回**相册条自身高度**（>0.5 才加）→ 行高 = 原高 + 条高，非硬编码常数。
- 持久化 `hush_album_pics_v2` {f,t,u}，300 上限，u=[] 负缓存（EXP181 已落地）。
- 原版取图接口证据（hooo 日志）：`[AlbumSniff] /users/<uid>?is_living=false&from=online&is_call=0&is_live_flow=1… key=album`（dict: pid,url,audit_status）；`[Album] 相册接口 uid picNums=6 实收=6`。

### 0.3 现状代码实查（albumcity282，BHSpyWatch.m）——不出图的层已定位
1. **行高层（主因，证据闭环）**：`sw_rowHeight160` 里加高整段被 `if(0)` 关死（EXP197「行高一律不干预」），行高永远原高 ≈80pt。而建条两处都要求空间：装饰处 `cell.bounds.size.height-y < stripH+4` 直接 skip（v191 skip-strip no-room），`SW165Strip` 要求 cellH≥164、重试要求 ≥140。**80pt 行永远建不出条**——缓存里有图也出不了。EXP195 本已修「缓存真有图 +72 预留」，EXP196 真机发现有缓存行不建条却被 +72 顶位（排序错乱+空白），EXP197 为恢复列表把预留全撤，撤过头且此后 198–282 全在打标签，相册再没人接。**本轮就是把 EXP195 的正确一半接回来、把 EXP196 的翻车一半堵死。**
2. **取图层（次因）**：主线已切宿主签名接口 `SW194FetchAlbum`（UserHTTPRequest `getUserInfoWithUserid:fromSourse:isLiving:isVip:success:failure:`，即原版相册接口同源；EXP193 证 HomeDataProvider 不含相册、EXP194 证自建 photowall 84/84 http=0 -1005 缺签名）。但 `g194Inflight>=2` 时**直接 return 丢弃、无队列**：首屏十几行同时触发只有 2 个真发，其余靠滚动/装饰重触发碰运气。EXP196 真机 v194 album-api 零日志、EXP195 靠装饰处每行调用才接上触发。
3. **取图死路（次因）**：`SW165PhotowallFetch` 模板未捕获/已停用时仍 `return YES`，`SWFetchAlbumPage` 双源关时见 YES 即返回——photowall 死路把兜底链一起堵死，uid 被标记后不再重试（仅 removeObject gAlbumReq162，无人再触发）。
4. **条几何不对齐原版**：现条 48×48、步进 54、x=87、stripH=48；原版 54×54、步进 60、顶 5、间隔 6。出图后须按原版常量对齐（x 位置以签名/头像对齐实测为准，日志量测后定，不猜）。
5. **开关现状**：总开关 `BHKeyNearbyAlbum`（BHSwitch_nearby_album）默认关（原版默认全关，爸爸面板开）；A/B 子开关 `BHSwitch_163_album_fetch/strip/height` 默认开（nil→YES）；双源 `BHSwitch_167_album_dual` 默认关且 BHSettings 每次启动强制写 NO——本轮保持双源关（原版列表=公开相册+角标），不许顺手打开。
6. 未知项（探针先行，不许推理补齐）：SW194 接口当前真机成功率/返回 album 数组实收数；无痕是否成立（访问记录出现与否只能爸爸真机看）；条 x 起点与签名左缘对齐值。

## 1. 目标（一句话可验收）

身边页进页第一时间：有相册的用户签名下方出 54×54 方图一排（缓存命中即出、后台逐个取到即刷新），没相册的用户原间距紧凑排不留空白，全程无访问记录，滚动不闪不串不崩。

## 2. 做法（逐件，参数实数）

### 2.1 四层计数探针一次补齐（先于一切修法，同轮交付）
统一前缀 `[Album283]`，每层计数+采样日志，uid 只打 hash 后 4 位，不打完整 uid/URL：
- L1 请求发出：`fetch-req n= uidHash= src=album194|sniff|cache queue= inflight=`
- L2 响应解析：`fetch-resp n= uidHash= urls= empty= failCls=`（失败/空/有图三态分开，失败不许记负缓存）
- L3 缓存命中：`cache-hit n= uidHash= urls= src=pics_v2|model|sniff`；负缓存命中单独计数
- L4 条显示：`strip-show n= uidHash= urls= cellH= y=`；建不出时 `strip-skip reason=no-room|no-urls|switch-off cellH= y=`（reason 枚举写死，不许笼统 skip）
- 进页汇总一行：`summary visible= cacheHit= fetchReq= fetchOk= stripShow= stripSkip=`，爸爸发日志回来一眼定层。

### 2.2 行高（接回 EXP195 正确一半，堵死 EXP196 翻车）
- `sw_rowHeight160` 恢复加高，条件写死三条全满足才加：总开关开 && 行高子开关开 && **该行 uid 缓存真有图（urls.count>0）**。加高量 = 条高（54+顶5+底余量，按 §0.2 行高=条高；具体值以条 frame 实测为准写入 MANIFEST，不许拍 72/88 旧数）。
- 没图/未取到/负缓存行：一律原高，零预留（爸爸间距口径）。
- EXP196 翻车根因是「有缓存却不建条还预留」——本轮建条与预留必须同条件：预留了就必须建条，建条失败（strip-skip）必须回滚该行预留并打日志，不许留空白顶位。
- 行高里不许调 cellForRowAtIndexPath（EXP168 闪退铁律），只用 row→uid 映射；映射陈旧（复用串行）时以 cell associated uid 复核，复核不过不加高。
- 取图完成刷新可见行走既有合并刷新（SWRefreshUid162 0.5s 合并窗），不许逐 uid begin/endUpdates 风暴。

### 2.3 取图（后台逐个访问、无痕、嗅探辅助）
- 主线只用 SW194 宿主签名接口（原版相册接口同源），**补队列**：inflight 上限保持 ≤2（原版逐个访问节奏），超限进队列排队、完成一个补一个，可见行优先；不许再 return 丢弃。队列去重，uid 已缓存/已负缓存不入队。
- 触发点：装饰处每行无图即入队（EXP195 已接）+ proactive 可见扫描兜底，两处共用同一队列不重复发。
- 解析走既有 SW193WalkAlbum（album 数组 pid/url/audit_status），落 pics_v2 持久化；真空才负缓存，失败/异常不负缓存可重试（重试上限与退避写进 MANIFEST）。
- photowall 自建请求路保持停用（84/84 -1005 实证），但修死路：`SW165PhotowallFetch` 未真发请求时不许 return YES 堵兜底；双源保持关。
- 嗅探（AlbumSniff）保持辅助：命中即入库刷新，不作主线、不因嗅探零命中判无相册。
- 无痕验收靠爸爸真机看访问记录；代码侧不许新增任何会留痕的访问动作（不模拟点进主页、不调访客类接口）。

### 2.4 条显示（按原版常量）
- 条几何改原版：54×54、步进 60、顶 5、圆角 8、间隔 6；最多 6 张（原版 picNums 实收 6、pics u≤6）。
- 条挂签名下方；无签名行按信息行下方（SW180StripY 既有逻辑可复用，y 值日志量测后写入 MANIFEST）。
- 图片加载走既有 SWLoadStrip173（缩略图先行+原图升级、并发闸门），不许全尺寸无闸门解码（EXP174 闪退）。
- 复用防串：条 key 含 uid+urls 指纹（既有 swStripKey162），cell 复用 uid 变了立即撤旧条；滚动不闪（同 key 不重建）。
- 隐私角标既有逻辑（SW166Badge）保持，位置随新条高对齐，不改判定（raw islock）。

## 3. 禁区

- **标签三处封存不碰**（列表拼接/主页头部/私聊顶部，8dbae4c7 修正版现状原样保留，diff 对账零改动）。
- **闪视频内核禁止再改**（EXP213 定版，Tweak.xm 该段零改动）。
- 已定版不回归：身边页整体（无白块不裁切/距离排序/定位不飘/主页相册无加载失败/「痒了么？」不闪现）、寻找目标+自动点赞、悄悄看两开关 OR、隐私相册 islock 保持 1、保存无水印、虚拟定位/水波纹冻结、表情 pill 隐藏 EXP220、聊天截图空白宿主级不作待修。
- 双源（privacy merge）保持关；不许恢复 declared 预留（EXP188/189 翻车）；不许统一行高（EXP173 已被爸爸口径取代）。
- 分工边界不碰：定位追踪、定时访问+距离监控、防截图绕过内核。
- 沙盒可挂载查证据对照，SHA 变化正常；原版资料/截图不推 GitHub，附图爸爸手动附。

## 4. 开关与 A/B

- 总开关 BHKeyNearbyAlbum 不变（爸爸面板控制）。
- 子开关沿用 163 三件（fetch/strip/height 独立可关），本轮新增队列/新行高逻辑挂 height/fetch 子开关下，关子开关即回 EXP282 行为（不出条但列表正常），作 A/B 对照与止损。
- 真机 A/B：同列表 height 开/关对比间距与出图；fetch 开/关对比缓存命中出图 vs 新取图出图。

## 5. 验收清单（真机逐项，爸爸照着验）

1. 进身边页第一时间：此前取到过的用户（缓存）签名下方立即出方图，不等滚动。
2. 新用户（无缓存）：后台逐个取，取到一个出一个，不用点进主页。
3. 没相册用户：原间距紧凑排，无空白预留、无顶位错乱。
4. 有相册行：54×54 方图一排在签名下方，间距均匀，不压签名/标签。
5. 滚动上下：图不串人、不闪烁消失、列表不卡不崩。
6. 访问记录：对方访客/访问记录里无新增（无痕成立）。
7. 日志四层计数齐：summary 一行能对上 visible/cacheHit/fetchOk/stripShow。
8. 关 height 子开关：列表恢复紧凑原样；关总开关：相册条全撤、列表原样。

翻车对照：
- 有缓存不出条 → L4 strip-skip reason 看 no-room（行高没加）还是 no-urls（缓存没读到）
- 全员不出图且 L1=0 → 触发没接上/总开关没开；L1 有 L2 全 fail → 接口/签名层，报 failCls 不许猜
- 空白顶位 → 预留与建条条件不一致，按 §2.2 回滚逻辑查
- 排序错乱 → row→uid 映射陈旧，查复核逻辑
- 闪退 → 先看是否行高调 cellForRow、layout 里 addSubview、图片无闸门解码三条铁律被破

## 6. 回写要求

- 结果 `docs/results/EXP283-result.md` + `MANIFEST-exp283.md` + 更新 HANDOFF-INDEX §1（基线头/上一轮结论/下一步），与代码同批推仓，分支 `exp283-album-strip-fix`。
- 结果写清：四层计数实测、行高加高量实数、条几何量测、真机待验项、已知未修净。未真机确认不许写「修好」。
- 交付三件套 BluedHush.deb/.dylib/.plist 同名覆盖，delivery_check 等价自检（tag 升 EXP283/命名/SHA）过了才交付，交付物随消息直接给爸爸。
- 爸爸真机结论发主线程后，主线程回写 result「真机结论」节 + 入口 §1，再出下一份任务书。
