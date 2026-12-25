# MANIFEST-exp287（076ALBUMCITY287）2026-12-25

## 基线
- 从 `exp286-album-tag-continuous` @ `e79b78b5` 拉出（代码 `ab4b0dc9`+`07e1b045`）
- 本轮分支：`exp287-capsule-glass-album`
- 任务书：`docs/taskbooks/TB-20261225-05-capsule-glass-album-fix.md`

## 本轮改动（`projects/bluedhush/BHSpyWatch.m`）
1. **玻璃只套信息胶囊**：`SW285SkinRow` 只在 `BDNearbyListPublicUserInfoView` 的 y20–45 信息行范围内收集可见分段，跳过签名/兴趣/动态 pill；联合 frame 严格落在信息行高度。`SW284SkinInfo` 改走整条行胶囊皮肤，不再按整个 info view 全扫。
2. **属性内联点分隔**：新增 `SW285BuildInlineCapsule`：从宿主信息行收集年龄/身高/体重/身材/`SWAttrOf`，生成 `29岁 · 176cm · 70kg · 匀称 · 其他` 一颗浅蓝灰胶囊（实测底色 R243/G246/B255，圆角4，高15），宽度随文字；隐藏原宿主信息行分段，属性成为胶囊最后一项，不再独立段/不断开。`SW285ResetInlineCapsule` 在复用/关闭时恢复宿主原行。
3. **行距紧凑**：行高只由相册有无决定，未改无相册行高；`SW284ContentBottom` 量测 y28–95 真实文字底部，不硬夹 80；条 y=`MAX(80,bottom)`、行高 `need=MAX(80,bottom)+64` 同源；no-room 主动刷新每次1s、`g283StripFail` 2s 自愈。
4. **相册取图**：`SW283AttachStrip` 对全部 URL 建格（先 `SW284CachedImage`，未命中 `SWLoadImageQ(u,224)`）；缓存有 URL 即行高预留，负缓存只真空写入；SW194 队列保留。
5. **探针**：`inline-capsule`、`role-seg`、`glass-row`、`glass-skin/glass-miss`、`[Album283] summary`（含 `fetchFail/empty` 扩展字段）；`SW283Summary` 汇总四层与 skip 原因。

## 构建
- 构建机 `sg-sgp08.altare.global:32641`，`/root/Ai-TuTu/projects/bluedhush`，`THEOS=/root/theos`
- 命令 `make package -j1 ARCHS=arm64 _THEOS_DARWIN_CAN_USE_MODULES=0`
- 产物：
  - `BluedHush.dylib` 2,598,640 B，SHA256 `3f70ae6701094acca49f50459aaf9beb51723f48d74df32dbe85f74407bcabd6`
  - `BluedHush.deb` 1,237,918 B，SHA256 `f379c79b688bca7d6697f00e9975f8dba3a807063b4de24a6ef7c176a2725c9f`
  - `BluedHush.plist` 76 B，SHA256 `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`

## EXP286 真机计数基线（用于本轮定位）
- 设备 `BHOverlay.log` 22:52（tag 284）：`[Album283] summary visible=13 cacheHit=16 fetchReq=9 fetchOk=10 stripShow=0 stripSkip=38 thumbs=0 glassHit=4 glassMiss=0 sweep=34`；该次 `strip-skip` 59 次（`no-room=22`、`no-urls=37`）；`glass-row x=0 y=1 w=338 h=56 segs=6/7/8` 证明玻璃扫到整行（h56 > 胶囊15）。
- EXP287 真机新计数待首次进身边页后按同格式回写（代码已埋 tag 287 summary/glass/role 探针）。

## 真机待验（TB-05 §3）
1. 信息行一颗浅蓝灰胶囊，点分隔「年龄岁 · 身高cm · 体重kg · 身材 · 属性」，宽度随文字、左对齐。
2. 玻璃/高光只在胶囊上；关玻璃开关恢复普通胶囊。
3. 属性不叠、不飘、不无底；数字/其他/偏0/偏1 同款。
4. 签名/兴趣无底色，没相册行距紧凑。
5. 有相册用户进身边页出图，条在签名下方、下一用户自然顶开、不压字、无灰块。
6. 滚动复用不串不闪不卡不崩，胶囊宽不累加。
7. 四层计数+skip 原因+glass 日志对账；无痕不破；主页/私聊/闪视频无回归。
