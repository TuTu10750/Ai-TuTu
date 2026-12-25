# MANIFEST-exp285（076ALBUMCITY285）2026-12-25

## 基线
- 从 `exp284-album-native-glass` @ `7c63fc2b` 拉出（代码 `7448395d`）
- 本轮分支：`exp285-album-tag-regression`
- 任务书：`docs/taskbooks/TB-20261225-03-album-tag-regression-fix.md`

## 本轮改动（`projects/bluedhush/BHSpyWatch.m` + `BHOverlay.m`）
1. **ready 门控死锁修复（`BHSwitch_284_native_strip`）**：
   - `sw_rowHeight160` 改回 **URL 数门控**：`show = hasPics`（缓存有 URL 就加高 64），`g283ReadyCount` 只作日志/辅助，不再决定行高或建条。这是 EXP283 已验证出的可靠出图条件，但保留 EXP284 原生 y 量测。
   - `SW283AttachStrip` 原生分支删掉 `ready.count==0 -> return`：有 URL 就建条；每格先查 `SW284CachedImage`，未命中直接用已验证的 `SWLoadImageQ(iv,u,224)` 缩略图加载（不再依赖 SDWebImageManager 或原始 URL 缓存 key），图像到即显示，背景 clear 不排灰块。
   - `g283StripFail` 从永久封行改为时间戳 `g283StripFailTime`：no-room 最多封 2 秒后自动清除重试，不永久消失。
   - `SW284ContentBottom` 改为按 `BDNearbyListPublicUserInfoView` / `BDNearbyInterestTagsView` / y28–90 文字标签量测并夹到 80..200pt，避免头像/旧视图把条 y 顶高。
2. **属性融入分段（`BHSwitch_285_attr_merge` 默认开）**：
   - `SW285MakeAttrSegment` 自绘属性段：高 15、左侧 5pt 斜切、右侧圆角，底色取锚段背景（实测宿主 #F3F3F3 系），文字 11pt #777，作为信息行自然多出的一段。
   - 锚点改为 `bodyPill ?: kg ?: emojiPill`，`anchorSeg` 取对应段容器；`x = anchorSeg.maxX + 6`，y 与分段同高居中；不再优先 KG 文字导致压身材。
   - 属性段加在 `BDNearbyListPublicUserInfoView` 同一父容器，复用 cell 时 `viewWithTag:13002` 移除旧段，`prepareForReuse` 隐藏旧段，不累加。
   - `SW284HostAlreadyShowsRole` 保留原意，仅宿主真显示属性值才跳过。
3. **玻璃命中修复（`BHSwitch_284_glass_tag`）**：
   - `SW284SkinCapsule` 命中条件从「只有暗色半透明」放宽到「暗色或浅色胶囊（RGB>0.72、非纯白、alpha>0.01）」，专门覆盖 #F3F3F3 宿主段和自绘属性段；日志 `glass-skin hit=light/dark`、`glass-miss cls/h/w/rgba`。
   - 属性段 `tag=13002` 也进入 `SW284SkinInfo` 扫描，玻璃三层+`BHSweep` 直接落在属性段上；`g285GlassSkin/Miss/Sweep` 计数并进 `[Album283] summary`。
4. **探针**：`role-seg attr= uid= anchorKind= anchorX= anchorW= segX= segW= capHost=` 前 30 行；`glass-skin`/`glass-miss`；四层 summary 增 `glassHit/glassMiss/sweep`。

## 构建
- 构建机 `sg-sgp08.altare.global:32641`，`/root/Ai-TuTu/projects/bluedhush`，`THEOS=/root/theos`
- 命令 `make package -j1 ARCHS=arm64 _THEOS_DARWIN_CAN_USE_MODULES=0`
- 产物：
  - `BluedHush.dylib` 2,581,432 B，SHA256 `952403680992e6a5617b51a21a1d983aea74b23cd86ebf3e4e02e030a0490878`
  - `BluedHush.deb` 1,232,620 B，SHA256 `8891550b20575152aabadbe904116a3d3413f258d0d1b622df09bfabb034bb5c`
  - `BluedHush.plist` 76 B，SHA256 `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`

## 真机待验（TB-03 §4）
1. 相册修好出图：进身边页有相册用户出图，条在签名下方、下一用户自然顶开、不压签名/星座/兴趣。
2. 属性不叠字：有身材行属性排身材段之后，没身材行接体重段后。
3. 属性融入分段：属性段有同款斜切底，不是透明文字。
4. 玻璃高光可见：属性段玻璃/扫光，关开关回普通分段底。
5. 无相册原间距紧凑；滚动不串不闪不卡不崩；复用不累加。
6. 无痕不破；`[Album283] summary` 四层+锚点+玻璃计数可对账。
