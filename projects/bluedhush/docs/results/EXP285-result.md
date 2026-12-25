# EXP285 结果（对应 TB-20261225-03）

- 分支 `exp285-album-tag-regression` @ `2740159d`；三件套 SHA：deb `b76cba7ab8cb94bbd33e6861ab1f5bd8aa1489c4a965595d5383bb8ca92c6698` / dylib `5446a46a6c5ce3f908177eec237c92f4f4475318011fda6828de809b7e7e8261` / plist `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- delivery_check：过（三件套齐全、命名 BluedHush.deb/.dylib/.plist、dylib 内最高 tag `076ALBUMCITY285`、SHA 与上述一致）

## 做了什么（逐件）

### ① ready 门控死锁修复（相册先回来）
- **门控改 URL**：`sw_rowHeight160` 的 `show` 从 `ready>0` 改回 `hasPics`（`gAlbumCache[uid].count>0`），有 URL 就加高 64；`g283ReadyCount` 只打印不再卡门。
- **建条不再等 ready**：`SW283AttachStrip` 原生分支删掉 `ready.count==0 -> return`。所有 URL 都建格：先 `SW284CachedImage` 查缓存，未命中直接 `SWLoadImageQ(iv,u,224)`（EXP283 已验的缩略图加载器）加载；图像到就显示，背景 `clearColor`，不排灰块。
- **自愈**：`g283StripFail` 增加 `g283StripFailTime`，no-room 最多封 2 秒自动过期重试，不永久封 uid。
- **y 量测**：`SW284ContentBottom` 只统计 `BDNearbyListPublicUserInfoView`/`BDNearbyInterestTagsView` 和 y28–90 的文字标签，夹在 80–200pt，避免头像/旧视图把条顶高。
- 保留 EXP284 原生 y 量测、SW194 队列/提速、条几何 54×54/步进60/顶5/圆角8/高64。

### ② 属性融入分段（不叠身材）
- `SW285MakeAttrSegment`：自绘属性段（高15、左侧5pt斜切、右侧4pt圆角），底色取锚段背景色（宿主实测 #F3F3F3 系），11pt #777 文字；作为 `BDNearbyListPublicUserInfoView` 的自然一段。
- 锚点顺序改为 `bodyPill ?: kg ?: emojiPill`（身材优先，没身材才 KG/体重）；`anchorSeg` 取段容器，`x=anchorSeg.maxX+6`，y 与段同高居中，不再把属性放在 KG 文字后压身材。
- `tag=13002` 属性段；复用前 `viewWithTag:13002` 移除旧段、`prepareForReuse` 隐藏，宽度不累加。
- `SW284HostAlreadyShowsRole` 保留（仅宿主真显示属性值才跳过），不把身材段当跳过理由。

### ③ 玻璃高光落到属性段
- `SW284SkinCapsule` 命中条件放宽：暗色半透明或浅色胶囊（`RGB>0.72`、非纯白、`alpha>0.01`），覆盖宿主 #F3F3F3 分段和 `tag=13002` 属性段；未命中打 `glass-miss cls/h/w/rgba`。
- 属性段同样走 `BHVLocMakeGlass` 三层（ultraThin α0.62 + 白渐变 0.30/0.10/0.20 + 反射带 0.28/0/0.14）+ `SW284Sweep`（白 0→0.16→0，clip 裁剪，不读 reduceMotion）。
- `g285GlassSkin/Miss/Sweep` 计数进 `[Album283] summary`。

### ④ 探针
- `role-seg attr= uid= anchorKind= anchorX= anchorW= segX= segW= capHost=` 前30行；`glass-skin hit=light/dark`、`glass-miss ...`。
- `[Album283] summary visible= cacheHit= fetchReq= fetchOk= stripShow= stripSkip= thumbs= glassHit= glassMiss= sweep=`。

### `projects/bluedhush/BHOverlay.m`
- 相册组增加 `BHSwitch_285_attr_merge`「属性段」（默认开），EXP284 四开关保留。

## 证据
- 任务书 §1 转录对账：截图 5 行叠字为「75/120CM/99KG 其匀称」「46/170CM/65KG 1匀称」「57/167CM/71KG 0微壮」「55/170CM/78KG 其匀称」「45/171CM/65KG 1匀称」；无属性行 40/175/63、49/171/87、57/180/78 干净；整页 8 人无相册条。本轮附件未落到本地 uploads，按任务书逐字转录核对（父级截图由主线程保管）。
- EXP284 根因：`sw_rowHeight160 show=ready>0` 与 `SW283AttachStrip ready.count==0 return` 形成自锁；`SW284CachedImage` 原始 URL key 不可靠；`SW284SkinCapsule` 只接受暗色半透明，宿主浅灰 #F3F3F3 全部 miss；锚点 `kg?:bodyPill` 优先 KG，+6 压身材。
- 原版条几何与玻璃参数沿用既有证据：54×54/步进60/顶5/圆角8/条高64；玻璃 ultraThin α0.62 + 白渐变 0.30/0.10/0.20 + 反射带 0.28/0/0.14；`BHSweep` 白 0→0.16→0。

## 真机待验（TB-03 §4）
1. 相册回来：有相册用户进身边页出图，条在签名下方、下一用户自然顶开、不压签名/星座/兴趣。
2. 属性不叠字：有身材行属性接身材段后，无身材行接体重/KG 段后。
3. 属性融入分段：属性段有同款斜切底，不是透明文字飘外面。
4. 玻璃高光：属性段有玻璃质感、高光扫过不扫出段外；关玻璃开关回普通分段底。
5. 无相册原间距紧凑；滚动不串人/不闪/不卡/不崩；复用宽度不累加。
6. 无痕不破；`[Album283] summary` 与 `role-seg`/`glass-skin`/`glass-miss` 日志可对上。

## 已知未修净 / 风险
- **未真机确认，不能写「修好」**；本轮只代表实现与编译完成。
- URL 门控确保行高/建条不再依赖图片缓存命中；但若 `SWLoadImageQ` 自身网络失败，格内会暂时空白（背景 clear，无灰块），需看后续缩略图是否补上。
- `SW284ContentBottom` 夹 80–200pt，若某机型签名/兴趣行高于 200 会被截断；日志 `height row`/`strip-show` 可核对。
- `SW285MakeAttrSegment` 底色取锚段背景，若宿主某皮肤在 layer 而非 backgroundColor，fallback #F3F3F3，可能与实际段色略差；真机看 `role-seg`/截图。
- `SW284HostAlreadyShowsRole` 仍是文本/可见性近似，不是原版全部内部 tag 逻辑；保留 `role-skip` 日志。
- 无痕仍只能爸爸真机访问记录验证。

## 真机结论（爸爸反馈后主线程回写）
待爸爸真机测试反馈。

## 下一轮建议（只建议，等主线程任务书）
- 若相册仍无条：看 `[Album283] summary stripShow/stripSkip`、`height row` 与 `cache-hit`；优先确认 `hasPics`/URL 是否为空，不再查 ready。
- 若属性仍叠：看 `role-seg anchorKind/anchorX/segX` 与 `v280 tree`，确认 bodyPill 的 superview 是否真实段容器。
- 若玻璃不命中：看 `glass-miss cls/h/w/rgba`，按实际颜色补 `lightCapsule` 阈值。
