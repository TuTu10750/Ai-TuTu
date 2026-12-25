# EXP287 结果（对应 TB-20261225-05）

- 分支 `exp287-capsule-glass-album` @ `01247e2a`；三件套 SHA：deb `06fa0900c9dcb96a50baac11843e0d7da789e1ca6e8963e3706868bf94225e7a` / dylib `5d436751bac0a827d45b373f6104df87434f31c1b4fa75ac40b1fddbeb8764cf` / plist `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- delivery_check：过（三件套齐全、命名 BluedHush.deb/.dylib/.plist、dylib 内最高 tag `076ALBUMCITY287`、SHA 与上述一致）

## 做了什么（逐件）

### ① 玻璃只套信息胶囊
- `SW285SkinRow` 改为只在 `BDNearbyListPublicUserInfoView` 的 **y20–45 信息行范围**收集可见分段，跳过签名/兴趣/动态 pill/昵称；联合 frame 限制在信息行，日志 `glass-row x/y/w/h/segs`；不再套整个 info view。
- `SW285IsRowSegment` 跳过 hidden/alpha<0.02；`sw285Segs` 关联列表在 `SW285UnskinRow` 清空；自定义内联胶囊 `tag=88030` 作为唯一 skin 目标。

### ② 属性内联点分隔（图2规格）
- 新增 `SW285BuildInlineCapsule`：从宿主信息行 y28–55 收集年龄/身高/体重数字、body 标签和 `SWAttrOf`，拼成 `"年龄岁 · 身高cm · 体重kg · 身材 · 属性"`（点分隔），绘一颗浅蓝灰胶囊（实测 R243/G246/B255，高15，圆角4，宽随文字），作为信息行唯一显示；原宿主信息行分段隐藏，不漂浮、不独立成段。
- `SW285ResetInlineCapsule` 在 `prepareForReuse`/构建前恢复宿主原行；自定义胶囊在复用时可移除重建，宽度不累加。
- `SW285SegmentContainerForLabel` 仍保留并在日志输出真实 `capHost/anchorX/anchorW/segX/segW`，用于核对锚段层级；`SW284HostAlreadyShowsRole` 保留。

### ③ 行距紧凑 + 相册出图
- `SW284ContentBottom` 量测 y28–95 可见文字底部，不硬夹 80；`y=MAX(80,bottom)`、`need=MAX(80,bottom)+64` 同源同值；无相册行完全不加高。
- `SW283AttachStrip` 所有 URL 建格：`SW284CachedImage` 未命中直接 `SWLoadImageQ(u,224)`；有 URL 必预留；no-room 每次1s主动刷新、`g283StripFail` 2s 自愈；负缓存只真空写。
- `SW194` 队列/重试保留。

### ④ 探针
- `inline-capsule`、`role-seg`、`glass-row`、`glass-skin/glass-miss`、`[Album283] summary`；summary 字段 `visible/cacheHit/fetchReq/fetchOk/stripShow/stripSkip/thumbs/glassHit/glassMiss/sweep`。

## 四层计数（EXP286 真机基线 → EXP287 本轮待验）
- **EXP286 真机本轮计数（设备 BHOverlay.log 22:52，tag=076ALBUMCITY284）**：
  - `[Album283] summary` 22:52:24：`visible=13 cacheHit=16 fetchReq=9 fetchOk=10 stripShow=0 stripSkip=38 thumbs=0 glassHit=4 glassMiss=0 sweep=34`
  - 该次 run `strip-skip` 全量 59 次：`no-room=22`、`no-urls=37`、`switch-off=0`、`no-ready=0`；`cache-hit=16`、`strip-show=0`
  - 日志 `glass-row x=0 y=1 w=338 h=56 segs=6/7/8` 证明当时玻璃联合 frame 高 56（超过胶囊 15），即 EXP286 灾难版根因。
- **EXP287 本轮计数**：设备当前最新 `BHOverlay.log` 是 22:52:38（tag 284）；EXP287 部署后尚未产生新 run（App 没进入身边页），不能把旧数字冒充本轮。代码已埋同格式 summary/glass/role 探针，爸爸首次进身边页即会写 `tag=076ALBUMCITY287` 的本轮四层计数；届时主线程可按 `[Album283] summary` 原样回写。

## 证据
- 两张真机截图 OCR/像素对账：图2正确规格 `29岁 · 176cm · 70kg · 其他` / `26岁 · 170cm · 85kg · 0.5` / `26岁 · 183cm · 60kg · 精壮 · 0.75` 等为单颗点分隔胶囊；图1 EXP286 是整行蓝块+属性飘远+行距乱。采样图2胶囊底色约 RGB(243,246,255)，图1蓝块约 RGB(220,228,244)，本轮把胶囊底色改用前者、玻璃只做信息行。
- EXP286 真机日志 `role-seg anchorX=131/133 segX=139/141` 显示 +6 空隙；`height row base=80 add=65/81` 与 `strip-skip no-room cellH=145 y=97/104/112/116` 证明 bottom/预留不同源；本轮按 `y=MAX(80,bottom)`/`need=...` 同源修。
- 原版条几何 54×54/步进60/顶5/圆角8/条高64；`BHSweep` 白 0→0.16→0；无痕取图限制沿用。

## 真机待验（TB-05 §3）
1. 信息行一颗浅蓝灰胶囊，点分隔「年龄岁 · 身高cm · 体重kg · 身材 · 属性」，宽随文字、左对齐。
2. 玻璃质感+高光只在胶囊上；关玻璃开关回普通胶囊无残留。
3. 属性不叠、不飘、不无底；数字/其他/偏0/偏1 同款。
4. 签名/兴趣无底色，无相册行距紧凑。
5. 有相册用户进身边页出图，条在签名下方、下一用户自然顶开、不压字、无灰块。
6. 滚动复用不串不闪不卡不崩，胶囊宽度不累加。
7. 四层计数+skip 原因+glass 日志对账；无痕不破；主页/私聊/闪视频无回归。

## 已知未修净 / 风险
- **未真机确认，不能写「修好」**；EXP287 本轮真机计数待爸爸测试回写。
- 自定义内联胶囊依赖宿主信息行标签可读（年龄/身高/体重/body），若某行标签缺失则只显示已有项；`inline-capsule` 日志可看实际文本。
- `SW284ContentBottom` 量测到 y95，签名/兴趣行变化可能改变 bottom；若真机 `height row`/`strip-show` 仍有 no-room，按日志继续调（不硬夹 80）。
- 玻璃只套信息胶囊，若宿主行有多个重叠 capsule，`glass-row` 的 `segs`/`w/h` 会暴露；签名/兴趣未命中即不套。
- 无痕只能爸爸真机看访问记录。

## 真机结论（爸爸反馈后主线程回写）
待爸爸真机测试反馈。

## 下一轮建议（只建议，等主线程任务书）
- 若相册仍无：先看 EXP287 新 `[Album283] summary` 的 `fetchReq/fetchOk/cacheHit/stripShow/stripSkip` 与 `strip-skip` 原因；`cacheHit>0` 但 `stripShow=0` 就查 `height row`/`no-room` 与 `SW284ContentBottom` 实测。
- 若属性仍不对：看 `inline-capsule` 文本与 `role-seg anchorX/anchorW/segX`，确认年龄/身高/体重标签排序与 body/attr 拼接。
- 若玻璃仍大片：看 `glass-row` 的 `segs/w/h` 是否超过信息行（y20–45），按日志缩窄扫描。
