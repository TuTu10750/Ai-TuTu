# EXP283 结果（对应 TB-20261225-01）

- 分支 `exp283-album-strip-fix` @ `425e31d6`；三件套 SHA：deb `61bc704e09a25d927bb83565b04881bcccc25454ebe802839a8658ac4168f41e` / dylib `a51c5a5407f87c65ab8bb5bde77def9805456e0951d6bf7ec3df3ffcabcb5707` / plist `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- delivery_check：过（三件套齐全、命名 BluedHush.deb/.dylib/.plist、dylib 内最高 tag `076ALBUMCITY283`、SHA 与上述一致）

## 做了什么（diff 要点，逐文件）

### `projects/bluedhush/BHSpyWatch.m`（唯一代码改动，+238/−124）
1. **四层计数探针 `[Album283]`**：
   - L1 `fetch-req n= uidHash= src=album194 queue= inflight=`（排队时 `state=queue`）
   - L2 `fetch-resp n= uidHash= urls= empty= failCls=`
   - L3 `cache-hit n= uidHash= urls= src=pics_v2|model|sniff|album194`
   - L4 `strip-show n= uidHash= urls= cellH= y=` / `strip-skip reason=no-room|no-urls|switch-off cellH= y=`
   - 进页 `summary visible= cacheHit= fetchReq= fetchOk= stripShow= stripSkip=`（2.5s/8s 各一行）
2. **行高接回**：`sw_rowHeight160` 把 EXP197 的 `if(0)` 恢复为条件加高：总开关 && `BHSwitch_163_album_height` && `BHSwitch_163_album_strip` && 该行 uid 缓存 `urls.count>0`，加高量 = 条自身高 **64pt**；无图/未取/负缓存原高。条建不出时写 `g283StripFail`，下次行高查询回滚原高（EXP196 空白顶位防复发）。
3. **取图队列**：`SW194FetchAlbum` 改为 `SW194FetchAlbumPriority`；inflight 上限 2，超过入队不丢弃；`g194Queue`/`g194Queued` 去重；可见行 `front=YES` 插队；失败/异常最多 3 次重试，退避 4s/8s/12s，不负缓存；空结果才负缓存。装饰处每行无图入队 + `SW171ProactiveVisible` 可见行兜底共用同一队列。
4. **photowall 死路**：`SW165PhotowallFetch` 无模板/无请求/负缓存时不再 `return YES`；`SWFetchAlbumPage` 双源关分支在 photowall 未发时落到 `SW194FetchAlbumPriority`。`BHSwitch_167_album_dual` 保持默认 NO。
5. **条几何原版化**：缩略图 54×54、步进 60、顶 5、圆角 8、间隔 6、条自身高 64、最多 6 张；条 `x=87`、宽 `cellW-95`、展开行 `y=cellH-64`。`SW166Badge` 门限改 144、`hasStrip` 时 y=cellH-16。
6. **过滤器**：`SWAlbumStore160` 记录 `g283CacheSrc`；`SW163LoadPersisted` 记 `pics_v2`；`SWAlbumURLs` 记 `model`；`SW194` 记 `album194`。
7. **行高目标类**：原版 `HushNearby.m` 注册表证实 `BDNearbyMakeFriendsSubPageController -tableView:heightForRowAtIndexPath:`（0x139e9c）和 `-tableView:cellForRowAtIndexPath:`（0x139a00）；constructor 显式安装该类的行高/cellForRow 钩子，动态安装只允许类名含 `Nearby` 且排除 `Menu`/`TopFix`，避免装到 `BDNearbyMenu` 筛选表。

## 证据
- 原版 `OriginalHush.dylib` SHA256 `faba6aec494070fad3bd402de159842b93472da6e7f52fc6f4d9c443ca7d717c` 的 `HushNAStripView -configureWithURLs:` 反汇编实数：`fmov 60.0`、`fmov 54.0`、`fmov 5.0`、`fmov 8.0`、`fmov 64.0`；内容宽 `count*60-6+12`。
- 原版 `HushNearby.m` hook 注册表两处方法地址（见上）；`_HushNARowExtraHeight` 返回条自身高度 >0.5 才加高。
- 现状源码实查：`sw_rowHeight160` 原 `if(0)`；`SW194FetchAlbum` 原 `g194Inflight>=2` 直接 return；`SW165PhotowallFetch` 无模板 return YES；旧条几何 48/54/x87/stripH48。
- 测试机 `hush_album_pics_v2.json`：300 条全部有图（300 with pics），可用于“缓存命中即出图”真机验证。
- 旧设备 dylib（v12 交接）SHA `4bf1a9d3e8f29077d8bf168420546aac6ff92c67953431ea498d6949ea422824` 已备份；本轮部署 SHA `a51c5a54...`，SHA 变化正常。

## 真机待验项（爸爸照着验）
1. 进身边页第一时间：此前缓存过的用户签名下方立即出 54×54 方图，不等滚动。
2. 无缓存用户：后台逐个取，取到一个出一个，不进主页。
3. 没相册用户：原间距紧凑，无空白预留/顶位。
4. 有相册行：54×54 方图一排，间距均匀，不压签名/标签。
5. 滚动上下：不串人、不闪烁、不卡、不崩。
6. 访问记录：对方访客/访问记录无新增（无痕）。
7. 日志：`[Album283] summary` 能对上 visible/cacheHit/fetchReq/fetchOk/stripShow/stripSkip；关 height 子开关回紧凑原样，关总开关条全撤。

## 已知未修净 / 风险
- **未真机确认，不能写「修好」**；本结果只代表实现与编译完成。
- `SW194` 宿主签名接口真机成功率未知；若 L2 全 `failCls`，按日志报主线程，不猜接口。
- 条 `x=87` 沿用既有实测；原版 x 未重新量，实际 y/cellH 以 `[Album283] strip-show` 日志为准，若偏可下一轮按日志微调。
- 锁定角标位置只做门限/高度跟随，未单独复测；不影响本任务出图验收。
- 无痕只能爸爸真机看访问记录，代码侧未新增模拟进主页/访客接口动作。
- 300 条缓存里都是 `u` 非空，若某用户实际无公开相册但缓存有旧图，会按缓存出图；以真实数据为准。

## 真机结论（爸爸反馈后主线程回写）
待爸爸真机测试反馈。

## 下一轮建议（只建议，等主线程任务书）
- 若 L4 大量 `strip-skip reason=no-room`：先看 `[Album283] height` 是否出现、`cellH` 是否到 144，再核对行高目标 delegate。
- 若 L1=0：查总开关/`BHSwitch_163_album_fetch` 与装饰触发；若 L1>0、L2 全 fail：报 `failCls` 给主线程定接口层。
- 若出图但位置偏：按 `strip-show` 的 `cellH/y` 实数微调 `SW180StripY`（本轮不改标签三处）。
