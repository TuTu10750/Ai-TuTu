# MANIFEST-exp284（076ALBUMCITY284）2026-12-25

## 基线
- 从 `exp283-album-strip-fix` @ `5ec140fe` 拉出（EXP283 代码 `425e31d6`）
- 本轮分支：`exp284-album-native-glass`
- 任务书：`docs/taskbooks/TB-20261225-02-album-native-glass-tags.md`

## 本轮改动（`projects/bluedhush/BHSpyWatch.m` + `BHOverlay.m`）
1. **相册条原生化（`BHSwitch_284_native_strip` 默认开）**：
   - 新增 `SW284ContentBottom` 量测宿主 contentView 内可见文字/信息行底部（跳过自己的条/角标/属性 label），条 y = `max(80, contentBottom+1)`，不再用 `cellH-64` 硬钉行底。
   - 行高由 `SW283AttachStrip` 的原生分支按“已就绪缩略图”驱动：`sw_rowHeight160` 使用 `g283ReadyCount` 与 `g283ContentBottom` 算 `need = stripTop + 64`，行高按内容自然顶开；无就绪图不预留。
   - `SW284LayoutStrip` 在 `BDNearbyListTableViewCell layoutSubviews` 中只重定位已有条，不 addSubview（守 `layoutSubviews 不 addSubview` 铁律）。
   - `sw_prepareReuse` 移除旧条，防复用残留。
2. **无灰占位 / 缩略图先行（`BHSwitch_284_fast_fetch` 默认开）**：
   - 新 `SW284CachedImage` 同步查 `SDImageCache` 的 `imageFromCacheForKey:`/memory/disk；命中直接建格。
   - 未命中走 `SDWebImageManager loadImageWithURL:options:progress:completed:` 获取缩略图；只有拿到 `UIImage` 的 URL 才建格，未取到不建格、不排灰块；`g283ReadyCount` 随完成更新并 `SWRefreshUid162` 合并刷新。
   - `SW194FetchAlbumPriority` 在 fast 开关开时 inflight 上限 4（未开仍 2）；队列仍去重、可见插队、失败最多 3 次（4/8/12s）。
3. **玻璃标签 + 高光扫过（`BHSwitch_284_glass_tag` 默认开）**：
   - 新 `SW284SkinCapsule` 对 `BDNearbyListPublicUserInfoView` 内的灰色胶囊套玻璃：蓝色基底（0.62/0.74/0.95 α0.55）+ `BHVLocMakeGlass` 三层（ultraThin α0.62、白渐变 0.30/0.10/0.20、反射带 0.28/0/0.14）+ 白边；`SW284Sweep` 按 glassui `BHSweep` 白光 0→0.16→0、clip 裁剪，减弱动态不门控。
   - `sw_infoSetUser284` 在 `setUser:` 后异步/0.06s 二次皮肤，`SW284UnskinInfo` 关开关恢复原胶囊底色。
   - 只作用于列表信息视图，不动主页头部/私聊顶部。
4. **标签错位修（`BHSwitch_284_tag_fix` 默认开）**：
   - 新增 `SW284HostAlreadyShowsRole`：遍历宿主 `cell` 内 y28–82 的可见 UILabel，文本等于/包含属性值视为宿主已显示，自绘 `roleLab` 隐藏并日志 `role-skip host-shows`。
   - 锚点统一 `anchorView convertRect:toView:capHost`，x 改 `anchor.maxX+6`（原版常量），不再用内容坐标误算。
5. **开关**：面板「相册」组新增 原生条 / 提速 / 玻璃标签 / 标签修 四个独立键。

## 证据
- `OriginalHush.dylib` `HushNAStripView -configureWithURLs:`：54/60/5/8/64 常量（EXP283 已反汇编）。
- `glassui/Tweak.xm`：`BHGlassCard` 三层参数、`BHSweep` 白光参数；本实现用主插件 `BHVLocMakeGlass`（与 BHVLocPanel §玻璃同源）复用三层，未重写近似参数。
- 两张真机截图 `photo_2DF05EB2.png` / `photo_CFBBD564.png`：OCR/像素扫描确认灰块 162×162px（54pt）成排：图1 行带 y1081–1243（2格）、1753–1915（1格）、2185–2347（3格）；图2 y1107–1269（3格）、1779–1941（4格）；灰块与“其偏瘦/其称”等文字重叠，验证任务书 §1 转录。
- EXP283 真机日志：`height row=0 base=80 add=64`，且大量 `strip-skip no-urls cellH=80`；本轮以 ready-count / content-bottom 重新驱动行高。

## 构建
- 构建机 `sg-sgp08.altare.global:32641`，`/root/Ai-TuTu/projects/bluedhush`，`THEOS=/root/theos`
- 命令 `make package -j1 ARCHS=arm64 _THEOS_DARWIN_CAN_USE_MODULES=0`
- 产物：
  - `BluedHush.dylib` 2,581,992 B，SHA256 `8edf1fb7f486411a2b869c5516e528781a74e4f51b83ab016205e1bdff7e3f70`
  - `BluedHush.deb` 1,232,690 B，SHA256 `b5cb5f5d9a1386309cdf78aa59e7f8b356d171db8f4f485a6b73b170ed63f2b7`
  - `BluedHush.plist` 76 B，SHA256 `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`

## 真机待验（任务书 §4 八项）
1. 有相册用户条在签名下方独立一排，签名/星座/兴趣文字完整不被压。
2. 下一个用户自然顶开，条与下一行间距自然，无生硬留白/顶位。
3. 无灰占位块；取到才列，未取到不占位。
4. 加载体感明显快于 EXP283：首屏缓存即出图，无缓存取到一个出一个，滚动新行不久等。
5. 玻璃标签可见、高光扫过不扫出标签；关玻璃开关回透明形态。
6. 标签不错位不叠字，宿主已显示时自绘让位。
7. 无相册用户原间距紧凑；滚动不串人、不闪、不卡、不崩。
8. 访问记录无新增（无痕）；日志 `[Album283] summary` 与画/跳过判断可对上。
