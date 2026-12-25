# EXP284 结果（对应 TB-20261225-02）

- 分支 `exp284-album-native-glass` @ `7448395d`；三件套 SHA：deb `b5cb5f5d9a1386309cdf78aa59e7f8b356d171db8f4f485a6b73b170ed63f2b7` / dylib `8edf1fb7f486411a2b869c5516e528781a74e4f51b83ab016205e1bdff7e3f70` / plist `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- delivery_check：过（三件套齐全、命名 BluedHush.deb/.dylib/.plist、dylib 内最高 tag `076ALBUMCITY284`、SHA 与上述一致）

## 做了什么（diff 要点，逐文件）

### `projects/bluedhush/BHSpyWatch.m`（+约350 行）
1. **相册条原生化**：`SW284ContentBottom` 扫宿主 `contentView` 可见子视图（跳过 tag 12701/12703/13001 与全尺寸背景），条 y=`max(80, contentBottom+1)`；`SW284LayoutStrip` 在 cell layout 只重定位，不 addSubview；`sw_prepareReuse` 清旧条；行高用 `g283ReadyCount` + `g283ContentBottom` 算 `need=stripTop+64`，无就绪图不预留；开关 `BHSwitch_284_native_strip`（默认开）。
2. **加载提速/无灰占位**：`SW284CachedImage` 同步查 SDImageCache（memory/disk/cache）；`SW284EnsureThumb` 用 SDWebImageManager 拉缩略图，只有成功拿到 `UIImage` 的 URL 才建格，未取到不建格、不排灰块；每来一张更新 `g283ReadyCount` 并走既有 `SWRefreshUid162` 合并刷新。`SW194FetchAlbumPriority` fast 开时 inflight 上限 2→4，失败重试仍 4/8/12s；开关 `BHSwitch_284_fast_fetch`（默认开）。
3. **玻璃标签+高光扫过**：`SW284SkinCapsule` 对 `BDNearbyListPublicUserInfoView` 的灰胶囊加蓝色基底（0.62/0.74/0.95 α0.55）+ `BHVLocMakeGlass` 三层（ultraThin α0.62、白渐变 0.30/0.10/0.20、反射带 0.28/0/0.14）+ 白边；`SW284Sweep` 复刻 glassui `BHSweep` 白光 0→0.16→0、clip 裁剪，不读取 reduceMotion；`sw_infoSetUser284` 二次皮肤，`SW284UnskinInfo` 关闭恢复；开关 `BHSwitch_284_glass_tag`（默认开）。
4. **标签错位修**：`SW284HostAlreadyShowsRole` 检查宿主 y28–82 可见 UILabel 的 text/isHidden/alpha；宿主已显示则隐藏自绘并打 `role-skip host-shows`；自绘锚点 `convertRect` 到 `capHost`，x 改 `anchor.maxX+6`；开关 `BHSwitch_284_tag_fix`（默认开）。
5. **面板**：`BHOverlay.m` 相册组新增「原生条 / 提速 / 玻璃标签 / 标签修」四项。

### `projects/bluedhush/BHOverlay.m`
- 仅新增上述四个面板开关键，未改其他分组。

## 证据
- EXP283 真机日志（设备 18:42）：`height row=0 uidHash=62a4 base=80 add=64`；大量 `strip-skip reason=no-urls cellH=80`，验证行高/空占位层。
- 两张截图对照（OCR+像素灰块）：`photo_2DF05EB2.png` 灰块 162×162px（54pt）带 y1081–1243（2格）、1753–1915（1格）、2185–2347（3格）；`photo_CFBBD564.png` y1107–1269（3格）、1779–1941（4格）；灰块与「其偏瘦/其称」文字重叠，确认任务书 §1 转录。
- 原版 `OriginalHush.dylib` `HushNAStripView -configureWithURLs:` 54/60/5/8/64 常量（EXP283 已完成反汇编）；`HushNAStripView` 自身高 64。
- `glassui/Tweak.xm`：`BHGlassCard` 三层与 `BHSweep` 参数；主插件 `BHVLocPanel` 已导出同源 `BHVLocMakeGlass`，直接复用未重写。
- 设备当前 EXP283 dylib `30ce724c…` 备份于 delivery；本轮部署 SHA `8edf1fb7…`，切换正常。

## 真机待验项（爸爸照任务书 §4 八项）
1. 有相册用户条在签名下方独立一排，签名/星座/兴趣文字完整不被压。
2. 下一个用户被自然顶开，条与下一行间距自然，无生硬留白/顶位。
3. 无灰占位块大片排队：取到才列，未取到不占位。
4. 加载体感明显快于 EXP283：首屏缓存即出图，无缓存取到一个出一个，滚动新行不久等。
5. 玻璃标签回来：信息行属性标签有玻璃质感，高光扫过可见且不扫出标签外；关玻璃开关回透明形态。
6. 标签不错位不叠字：宿主已显示时自绘让位，信息行尾干净。
7. 没相册用户原间距紧凑不回归；滚动不串人、不闪、不卡、不崩。
8. 访问记录无新增（无痕）；日志 summary 与画/跳过判断可对上。

## 已知未修净 / 风险
- **未真机确认，不能写「修好」**；本结果只代表实现与编译完成。
- 原生条依赖 `SDImageCache`/`SDWebImageManager` 的缩略图缓存命中率；若日志 `thumb-fail` 多，需主线程看具体 `err=`，不猜缓存层。
- `SW284ContentBottom` 以宿主可见子视图量测，若某些机型/签名字体行超出预估，条 y/cellH 以 `[Album284] strip-show`/`[Album283] height` 日志为准。
- 玻璃皮肤对每个 capsule 创建 blur/gradient，属性能敏感层；若列表滚动掉帧，可先关 `BHSwitch_284_glass_tag` 验证是否玻璃层。
- 标签已显示判断目前只做文本/可见性/位置范围，不等同原版 0x31e5c 的全部内部 tag 细节；日志 `role-skip host-shows` 可追踪，真机有误跳请按具体 label 文本回报。
- 无痕只代码侧未新增访问动作，仍需爸爸真机看访问记录。

## 真机结论（爸爸反馈后主线程回写）
待爸爸真机测试反馈。

## 下一轮建议（只建议，等主线程任务书）
- 若 `strip-show` 出现但条仍有空白/错位：先看 `[Album284] thumb-ok/thumb-fail` 与 `cellH/y`，按 `SW284ContentBottom` 和 `SW283_BASE_H` 实测调整。
- 若玻璃标签遮挡文字：检查 `glass-skin` 的 `w/h/r`，并关玻璃开关做 A/B，确认是否只影响皮肤层。
- 若标签仍叠：看 `role-skip` 是否命中，若无命中则按 `v280 tree` 的标签 y 范围和 attr 值再扩判定。
