# EXP288 结果（对应 TB-20261226-01）

- 分支 `exp288-capsule-unify-album` @ `ce024787`；三件套 SHA：deb `63c5115f9dae977bffe4443e50b84c71b5fe0793dbc571339c884f9c991032a7` / dylib `a0c50f6b0252732b7feaba6d383b3639dbe39c8e7022ad82534437398900f889` / plist `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- delivery_check：过（三件套齐全、命名 BluedHush.deb/.dylib/.plist、dylib 内最高 tag `076ALBUMCITY288`、SHA 与上述一致）

## 做了什么（逐件）

### ① 一颗胶囊统一规格
- `SW285BuildInlineCapsule` 取数范围从整个 `content` 收窄到 `BDNearbyListPublicUserInfoView` 内 y20–45 的标签。
- 新增 `SW288ExactNumber`：支持 `CM/KG/岁` 后缀，提取纯数字后按量级校验：年龄 18–99、身高 120–220、体重 30–200；徽标/动态数/年份等如「1」因年龄越界不认，识别不到年龄直接不建胶囊，宿主原行显示。
- 固定规格：字体 `systemFontOfSize:11 weight:UIFontWeightRegular`、字色 `white:0.28`、高 15、圆角 4、左右 padding 7、底色 R243/G246/B255 alpha1；不再用 `ref.font/ref.textColor`，消除大小不一/底色深浅。
- 属性作为最后一个 ` · ` 分段，顺序年龄岁/身高cm/体重kg/身材/属性；缺失项不补空点。

### ② 复用清理、昵称不丢
- `SW285ResetInlineCapsule` 每次移除 `tag=88030` 自绘胶囊与 `tag=88010/88014/88013` 残留玻璃层，恢复 `sw285InlineHidden` 全部视图并清空 `sw285Segs`；`prepareForReuse` 先调用清理。
- 隐藏只针对本次识别出的宿主信息数字/身材 label 和其段容器，不再按 y 带无差别隐藏；昵称 label 不进 `hostLabels/hostSegs`。`inline-capsule` 日志带 uid hash，复用可对账文本。

### ③ 行距统一
- `SW284ContentBottom` 跳过所有自绘 tag（88030/88031/88010/88014/88013/88011/88012），只量宿主文字底部；没相册行不额外加高。
- 新增 `g288NeedTotal`：no-room 时记录 `y+64+2` 精确需求，行高下次直接采用；修 EXP287 `cellH=144 y=103`/`cellH=167 y=114` 10–15pt 永远差一截的循环。

### ④ 相册计数定层
- `SW283AttachStrip` 有 URL 必建条；`SW284CachedImage` 未命中走 `SWLoadImageQ(u,224)`；SW194 队列/重试保留；summary 回写 `fetchReq/fetchOk/fetchFail/empty/stripShow/stripSkip/thumbs/glassHit/glassMiss/sweep`。

### ⑤ 玻璃 A/B
- 玻璃改为只画在自绘胶囊内部：`SW285BuildInlineCapsule` 在 `BHSwitch_284_glass_tag` 开时给 `tag=88030` 胶囊加 `BHVLocMakeGlass` 和 `SW284Sweep`，`glass-capsule` 日志；`SW284SkinInfo` 不再给整个 info view 套行玻璃；关玻璃时胶囊仍保留 R243/G246/B255. 推荐真机第一轮先关 `BHSwitch_284_glass_tag` 验布局 ①②③，再开玻璃验 ⑥。

## 本轮四层计数（EXP287 真机实际日志，修复前基线）
设备 `BHOverlay.log` 00:09–00:10（EXP287 运行时 `SWLog284` 仍写 tag 284，新构建 EXP288 已改为 tag 288）：
- `[Album283] summary` 00:10:00：`visible=15 cacheHit=1 fetchReq=4 fetchOk=4 fetchFail=0 empty=4 stripShow=0 stripSkip=7 thumbs=0 glassHit=7 glassMiss=0 sweep=7`
- 00:10:03：`visible=17 cacheHit=2 fetchReq=0 fetchOk=0 fetchFail=0 empty=0 stripShow=0 stripSkip=12 thumbs=0 glassHit=12 glassMiss=0 sweep=12`
- 全日志：`fetch-req=6`、`fetch-resp=1`、`cache-hit=20`、`strip-show=0`、`strip-skip` 原因分布 `no-room=22`、`no-urls=62`（`switch-off=0`、`no-ready=0`）
- `height row` 多为 `base=80 add=64`；no-room：`cellH=144 y=103`、`cellH=167 y=114`，需 167/178 才够 64 条，证实行高需求要按 no-room 实测补。
- `glass-capsule` 在 EXP287 旧版为 0（旧版 `SW284SkinInfo` 的 `glass-row` 命中 7/12 但只是整行旧逻辑）；EXP288 改为胶囊内玻璃后由 `g285GlassSkin/g285Sweep` 计入 summary。

**EXP288 本轮计数**：代码已埋 tag 288 summary/glass/role 探针；部署后设备尚未进入身边页（最新设备 log 仍停在 00:10），未产生 EXP288 实机数字，需爸爸首次进身边页后按 `[Album283] summary` 原样回写；不拿旧基线冒充本轮。

## 证据
- 三张截图 OCR/像素对账：
  - 图1：多数正常胶囊 `52岁 · 167cm · 60kg · 匀称 · 其他`；小字行 `40岁 · 179cm · 70kg · 1`，字高/宽度明显小。
  - 图2：幽灵胶囊 `1岁 · 1` 位于昵称位置（y0.61），其下仍有宿主 `53 / 170CM 60KG` 分段；昵称缺失。
  - 图3：幽灵 `1岁 · 1`（y0.83）后宿主 `41 179CM 75KG` 仍在；另有 52/57/48/40 等正常胶囊。
- 代码实锤：`SW285BuildInlineCapsule` 原 `stack` 根为 `content`（整个 cell），纯数字/y28–55 即认年龄；`font=ref.font`；隐藏按 y 带无差别；`SW284ContentBottom` 不跳 88030/88010；`SW283AttachStrip` no-room 仅记录不调整 `g288NeedTotal`。
- 原版条几何 54×54/步进60/顶5/圆角8/条高64；玻璃三层 ultraThin α0.62 + 白渐变 0.30/0.10/0.20 + 反射带 0.28/0/0.14；`BHSweep` 白 0→0.16→0。

## A/B 结论（本轮代码）
- `BHSwitch_284_glass_tag` 关：胶囊仍是固定 R243/G246/B255 普通胶囊，仅玻璃层不创建；可单验 ①②③④。
- `BHSwitch_285_attr_merge` 关：不建自绘胶囊，宿主原信息行原样显示。
- `BHSwitch_163_album_strip` 关：不建条不行高，可单验行距。
- `BHSwitch_163_album_fetch` 关：只用缓存，验缓存命中行是否出图。

## 真机待验（TB-01 §3）
1. 每行一颗同字号同高同底色同圆角浅蓝灰胶囊，点分隔内联，宽随文字、左对齐。
2. 无「1岁·1」幽灵胶囊，无胶囊与宿主分段上下并存。
3. 昵称每行都在，滚动复用不丢、不串胶囊文本。
4. 行距统一紧凑，签名/兴趣无底色。
5. 有相册用户进身边页出图，条在签名下方、下一用户自然顶开、不压字、无灰块。
6. 玻璃+高光只在胶囊上；关玻璃开关回普通胶囊无残留。
7. 四层计数+skip 原因+glass 日志对账；无痕不破；主页/私聊/闪视频无回归。

## 已知未修净 / 风险
- **未真机确认，不能写「修好」**；EXP288 本轮真机计数需首次进身边页后回写。
- 年龄/身高/体重识别按量级，若宿主某行年龄缺失或单位直接拼在 label 里（如 `170CM`）已支持；若三段被合并成一个 label（如 `170CM60KG`）无法拆分，宁可不建胶囊，宿主原行保留。
- `SW285BuildInlineCapsule` 固定 11pt，若某机型宿主信息行实际字高更大，可能与图2有细微字号差；`inline-capsule` 可看文本/宽度。
- 行高 `g288NeedTotal` 只增不减到下一次缓存更新/重进页；若签名变短可能多留少量空白，实际以 `height row`/`strip-show` 对账。
- 玻璃在胶囊内部，整条高光只覆盖胶囊 15pt 高；关玻璃时无玻璃层，符合 A/B。
- 无痕只能爸爸真机看访问记录。

## 真机结论（爸爸反馈后主线程回写）
待爸爸真机测试反馈。

## 下一轮建议（只建议，等主线程任务书）
- 若仍有幽灵胶囊：看 `inline-capsule` 文本和 `SW288ExactNumber` 对应 label，优先确认 `info` 视图内是否有年份/徽标落在 y20–45。
- 若胶囊大小仍不一：看 `inline-capsule` 宽度和 `glass-capsule`，确认 `font` 固定是否被宿主改回；本轮已不读 ref.font。
- 若相册仍无：看 EXP288 新 summary `fetchReq/fetchOk/fetchFail/empty/cacheHit/stripShow/stripSkip` 与 `height row`/`strip-show`；`no-room` 已按 `g288NeedTotal` 补，若仍 no-room 则 post `y`/`cellH`。
