# MANIFEST-exp286（076ALBUMCITY286）2026-12-25

## 基线
- 从 `exp285-album-tag-regression` @ `c4a3ccdf` 拉出（代码 `b6feda6c`）
- 本轮分支：`exp286-album-tag-continuous`
- 任务书：`docs/taskbooks/TB-20261225-04-album-tag-continuous-fix.md`

## 本轮改动（`projects/bluedhush/BHSpyWatch.m`；`BHOverlay.m` 沿用 EXP285 属性段开关）
1. **相册真出图（URL 门控）**：
   - `sw_rowHeight160` 的 `show` 固定为 `hasPics`（`gAlbumCache[uid].count>0`）；`g283ReadyCount` 只日志，不再影响行高。
   - `SW283AttachStrip` 原生分支：有 URL 就建条，所有格先 `SW284CachedImage`，未命中直接 `SWLoadImageQ(iv,u,224)`（EXP283 已验证缩略图链路），不依赖 SDImageCache/manager，不排灰块。
   - `SW284ContentBottom` 只量 `BDNearbyListPublicUserInfoView`/`BDNearbyInterestTagsView` 和 y28–70 标签，返回夹 80pt；`y=MAX(80,bottom)`，行高 `need=MAX(80,bottom)+64`，行高/建条同源同值。
   - `g283StripFail` 2s 过期；no-room 分支每秒主动 `SWRefreshUid162(uid)`（清 `g283RefreshAsked`），不再等滚动/重进。
2. **属性段连贯拼接**：`SW285MakeAttrSegment` 高15、左斜5pt、右圆4pt；底色 fallback 从旧 #F3F3F3 改为截图实测 **RGB(220,228,244)**，字色/字体取锚段 UILabel 实际值；锚点 `bodyPill ?: kg ?: emojiPill`，`SW285SegmentContainerForLabel` 解析真实段容器；x=`anchorSeg.maxX-5.0`（斜切咬合，不是 +6）；`tag=13002` 复用移除，`prepareForReuse` 隐藏。
3. **玻璃高光套整条**：`SW285SkinRow` 扫 `BDNearbyListPublicUserInfoView` 内所有分段，按联合 frame 加一层蓝色底 `tag=88010` + `BHVLocMakeGlass` 三层 `tag=88014` + `SW284Sweep` 整行扫光；所有分段背景统一 clear，关闭开关 `SW285UnskinRow`/`SW284UnskinInfo` 恢复原底色。命中/未命中计数进 summary。
4. **探针**：`role-seg` 打 `anchorKind/anchorX/anchorW/segX/segW/capHost`；`glass-row`/`glass-skin`/`glass-miss`；summary 含 `visible/cacheHit/fetchReq/fetchOk/stripShow/stripSkip/thumbs/glassHit/glassMiss/sweep`。

## 构建
- 构建机 `sg-sgp08.altare.global:32641`，`/root/Ai-TuTu/projects/bluedhush`，`THEOS=/root/theos`
- 命令 `make package -j1 ARCHS=arm64 _THEOS_DARWIN_CAN_USE_MODULES=0`
- 产物：
  - `BluedHush.dylib` 2,598,152 B，SHA256 `e3223b5fa0b9aa789f59570a1d7f0ac53a9652c9ae58ac7dcf0e0b0c85db2499`
  - `BluedHush.deb` 1,235,138 B，SHA256 `0f1f8c373ca30a5de056d5968d841924a4be07f2575c4f139e44cb71cc1fcdf6`
  - `BluedHush.plist` 76 B，SHA256 `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`

## EXP285 真机四层基线（用于修门控，来自设备 BHOverlay.log 20:43）
- `[Album283] summary` 20:43:43：`visible=11 cacheHit=3 fetchReq=2 fetchOk=2 stripShow=0 stripSkip=14 thumbs=0 glassHit=8 glassMiss=2689 sweep=75`
- 20:43:32：`visible=15 cacheHit=2 fetchReq=0 fetchOk=0 stripShow=0 stripSkip=7 thumbs=0 glassHit=1 glassMiss=1296 sweep=68`
- 全日志计数：`fetch-req=3`、`fetch-resp=2`、`cache-hit=16`、`strip-show=0`、`strip-skip=63`（`no-room=16`、`no-urls=47`、`switch-off=0`、`no-ready=0`）、`role-seg=30`、`glass-skin=108`、`glass-miss=12`；典型 `no-room cellH=145 y=97/104/112/116`，是 bottom 量测大于首轮预留导致的循环。

## 真机待验（TB-04 §3）
1. 相册真出图；条在签名下方、下一用户自然顶开、不压字、无灰块。
2. 无相册原间距紧凑。
3. 属性段与主分段零空隙、同款底；数字/其他/偏0/偏1 全有底。
4. 玻璃质感+高光整条；关玻璃开关回普通分段底。
5. 不叠字；滚动不串不闪不卡不崩；复用宽度不累加。
6. 四层计数+skip 原因分布+glassHit/Miss 与真机现象对账。
7. 无痕不破；主页/私聊/闪视频无回归。
