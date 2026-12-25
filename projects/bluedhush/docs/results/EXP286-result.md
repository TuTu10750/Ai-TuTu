# EXP286 结果（对应 TB-20261225-04）

- 分支 `exp286-album-tag-continuous` @ `07e1b045`；三件套 SHA：deb `0f1f8c373ca30a5de056d5968d841924a4be07f2575c4f139e44cb71cc1fcdf6` / dylib `e3223b5fa0b9aa789f59570a1d7f0ac53a9652c9ae58ac7dcf0e0b0c85db2499` / plist `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- delivery_check：过（三件套齐全、命名 BluedHush.deb/.dylib/.plist、dylib 内最高 tag `076ALBUMCITY286`、SHA 与上述一致）

## 做了什么（逐件）

### ① 相册真出图（URL 门控）
- `sw_rowHeight160` 的 `show` 固定为 `hasPics`（有缓存 URL 即加高 64），`g283ReadyCount` 仅日志不再决定行高/建条。
- `SW283AttachStrip` 原生分支：所有 URL 都建格，先 `SW284CachedImage`，未命中直接 `SWLoadImageQ(iv,u,224)` 缩略图加载；不依赖 SDWebImageManager，不排灰块。
- `SW284ContentBottom` 只量信息视图/兴趣视图/y28–70 标签，返回夹 80pt；`y=MAX(80,bottom)`、`need=MAX(80,bottom)+64`，行高与建条同源。
- `g283StripFail` 2s 过期；no-room 每秒主动 `SWRefreshUid162` 并清 `g283RefreshAsked`，不靠滚动/重进。

### ② 属性段连贯拼接
- `SW285MakeAttrSegment`：高15、左斜5pt、右圆4pt；底色 fallback 改为截图实测 **RGB(220,228,244)**，字体/字色取锚段 UILabel；`tag=13002` 复用清理。
- 锚点 `bodyPill ?: kg ?: emojiPill`；`SW285SegmentContainerForLabel` 解析真实段容器（防止锚到 `BDNearbyListPublicUserInfoView` 本体）；x=`anchorSeg.maxX-5.0`（斜切咬合，替代 +6 空隙）；`role-seg` 日志打 `anchorKind/anchorX/anchorW/segX/segW/capHost`。
- `SW284HostAlreadyShowsRole` 保留（仅宿主真显示属性值跳过），不把身材段当跳过。

### ③ 玻璃+高光套整条
- `SW285SkinRow` 找信息视图内所有分段（含 `tag=13002` attr 段），取联合 frame 加一整层蓝色底 `tag=88010` + `BHVLocMakeGlass` 三层 `tag=88014`；所有分段背景统一 clear，`SW284Sweep` 在整条上扫光（白 0→0.16→0，clip 不越界，不读 reduceMotion）。
- 关闭玻璃开关走 `SW285UnskinRow`/`SW284UnskinInfo` 恢复各段原底色；`g285GlassSkin/Miss/Sweep` 进 `[Album283] summary`。

### ④ 探针
- `[Album283] summary` 含 `visible/cacheHit/fetchReq/fetchOk/stripShow/stripSkip/thumbs/glassHit/glassMiss/sweep`；`strip-skip` 保留 `no-urls|no-room|switch-off` 原因，`glass-skin/glass-miss` 保留命中/未命中原因；`role-seg` 前30行。

## EXP285 真机四层计数（修复前基线，来自设备 `BHOverlay.log` 20:43）
- 20:43:43：`visible=11 cacheHit=3 fetchReq=2 fetchOk=2 stripShow=0 stripSkip=14 thumbs=0 glassHit=8 glassMiss=2689 sweep=75`
- 20:43:32：`visible=15 cacheHit=2 fetchReq=0 fetchOk=0 stripShow=0 stripSkip=7 thumbs=0 glassHit=1 glassMiss=1296 sweep=68`
- 全日志：`fetch-req=3`、`fetch-resp=2`、`cache-hit=16`、`strip-show=0`、`strip-skip=63`（`no-room=16`、`no-urls=47`、`switch-off=0`、`no-ready=0`）、`role-seg=30`、`glass-skin=108`、`glass-miss=12`
- 典型 `no-room`：`cellH=145 y=97/104/112/116`；说明 bottom 量测大于首轮预留，正是本轮修的同源问题。

## 证据
- 任务书 §1 三张截图逐字转录：图1「70/180CM/81KG/匀称」后空一截小段「0.5」、多处数字段断开、「其他」无底飘外；图2 同样；图3 EXP284 对照「其匀称/1匀称/0微壮」叠字；两张整页无相册条、行高紧凑。已在 pixel/OCR 上核对截图对应分段颜色与位置（host 分段底色 RGB(220,228,244)）。
- EXP285 真实日志：`role-seg` 多数 `anchorX=131/133`、`segX=139/141`（+6 空隙），`height row base=80 add=65/81`，`strip-skip no-room cellH=145 y=97/104/112/116`，`cache-hit=16` 但 `strip-show=0`，说明取图有缓存、卡在 no-room 与属性断点；不是取图层全断。
- 原版条几何 54×54/步进60/顶5/圆角8/条高64；玻璃三层 ultraThin α0.62 + 白渐变 0.30/0.10/0.20 + 反射带 0.28/0/0.14；`BHSweep` 白 0→0.16→0。

## 真机待验（TB-04 §3）
1. 相册真出：有相册用户进身边页出图，条在签名下方、下一用户自然顶开、不压字、无灰块。
2. 无相册用户原间距紧凑，不预留空行。
3. 属性段与主分段零空隙咬合，数字/其他/偏0偏1 全部有底同款。
4. 玻璃质感+高光扫过整条；关玻璃开关回普通分段底。
5. 不叠字：属性不压身材/体重；滚动复用不串不闪不卡不崩，宽度不累加。
6. 四层计数+skip 原因分布+glassHit/Miss 与真机现象对账。
7. 无痕不破；主页/私聊/闪视频无回归。

## 已知未修净 / 风险
- **未真机确认，不能写「修好」**；本轮代码已编译，EXP286 真机新计数待爸爸测试回写。
- `SW284ContentBottom` 目前夹 80pt（按宿主 base 80）；若某机型实际签名/兴趣行超过 80，需要按 `height row`/`strip-show` 日志再调。
- `SW285SkinRow` 整条玻璃联合 frame 按分段（含 attr 段）计算；若宿主某皮肤无 backgroundColor 只画 layer，fallback 颜色可能略差，日志 `glass-row`/`glass-miss` 可追踪。
- `SW285SegmentContainerForLabel` 对极端复用层级可能仍回退到信息视图本体，日志 `anchorKind/capHost` 会暴露；本轮已修正本体的 capHost 和 x 计算。
- 无痕只能爸爸真机看访问记录。

## 真机结论（爸爸反馈后主线程回写）
待爸爸真机测试反馈。

## 下一轮建议（只建议，等主线程任务书）
- 若仍无条：先看 `[Album283] summary` 的 `stripShow/stripSkip` 与 `cache-hit/height row`，确认是否 no-room；本轮 no-room 会主动刷新，若仍有 `cellH=80` 说明行高 map/开关层问题。
- 若属性仍断开：看 `role-seg` 的 `anchorKind/anchorX/segX/capHost`，按真实层级修 `SW285SegmentContainerForLabel`。
- 若玻璃整条不对：看 `glass-row` 的 `x/y/w/h/segs` 与 `glass-miss`，按实际 segment union 调整。
