# MANIFEST-exp289（076ALBUMCITY289）2026-12-26

## 基线
- 从 `exp288-capsule-unify-album` @ `8e1ef9bc` 拉出（代码 `ce024787`）
- 本轮分支：`exp289-capsule-remote-fix`
- 任务书：`docs/taskbooks/TB-20261226-03-remote-verify-capsule-spacing-album.md`

## 本轮改动
1. **遥控器（新文件 `BHRemote.m` / `BHRemote.h` / `tools/bhremote.py`）**：
   - `BHRemoteStart()` 监听端口默认 8765（占用自动顺延，实际端口写 `/info`），支持 `/ping`、`/info`、`/screenshot`、`/tap`、`/swipe`、`/tree`、`/log`。
   - 开关 `BHSwitch_remote_control` 默认关（BHSettings 注册 `@NO`），开关打开才绑定端口；关闭后轮询线程关闭 listener。
   - 口令读 `NSUserDefaults BHRemoteToken`，不写死进仓；无口令时仅允许 127.0.0.1，局域网访问需口令。`/tree` 由 `BHRemoteTreeJSON()` 导出可见 cell 的 frame/cell_height/content_bottom/labels/strip/capsule。
2. **胶囊规格收紧**：`SW285BuildInlineCapsule` 分隔符由 `" · "` 改 `"·"`（无空格），字体固定 10pt、字色 white 0.30、高 14、圆角 3.5、左右 padding 4/4、底色 R243/G246/B255；属性仍是最后一项。
3. **旧属性段互斥**：`if(BHSwitchEnabled(BHKeyShowAttr) && !SW285AttrMergeOn())`，内联胶囊开启时不再并行绘制旧 `SW285MakeAttrSegment`，避免双段/断开。
4. **行距**：`g288NeedTotal` 在 `SWAlbumStore160` 更新 URL 时清空、进页清空；no-room 只记录本轮实测 `y+64+2`，不再永久只增。
5. **玻璃细节恢复**：胶囊内 `BHVLocMakeGlass` 三层 + `BHVLocApplyEdgeFringe` 红/蓝/白内环 + `SW284Sweep` 白 0→0.16→0；`g285GlassSkin/g285GlassMiss/g285Sweep` 进 summary。`SW284SkinInfo` 不再套整个 info 行，避免整行蓝块。
6. **探针**：`inline-capsule` 带 uid hash；`glass-capsule`；`[Album283] summary` 含 `fetchFail/empty`；`BHRemoteTreeJSON` 返回 frame 数字（供 `/tree`）。

## 构建
- 构建机 `sg-sgp08.altare.global:32641`，`THEOS=/root/theos`，命令 `make package -j1 ARCHS=arm64 _THEOS_DARWIN_CAN_USE_MODULES=0`
- 产物：
  - `BluedHush.dylib` 2,624,368 B，SHA256 `b08f07f7c13cfda9d28c90aa54ca3330b825173fc88a06bcac1129b1f9a8d23b`
  - `BluedHush.deb` 1,245,880 B，SHA256 `7b6fbdd90a7fd7e4d3d013a30c33a93577558ff107f94a4295825c9e7dc6a633`
  - `BluedHush.plist` 76 B，SHA256 `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`

## 基线计数（EXP287/288 真机，修复前）
- EXP287 00:10:00 `visible=15 cacheHit=1 fetchReq=4 fetchOk=4 fetchFail=0 empty=4 stripShow=0 stripSkip=7 thumbs=0 glassHit=7 glassMiss=0 sweep=7`
- EXP287 00:10:03 `visible=17 cacheHit=2 fetchReq=0 fetchOk=0 stripShow=0 stripSkip=12`
- 全日志 `no-room=22`、`no-urls=62`；典型 `height row base=80 add=64`、`strip-skip no-room cellH=144 y=103` / `cellH=167 y=114`。

## 真机待验
1. 遥控器开关打开后 `/ping`、`/info`、`/screenshot`、`/tap`、`/tree`、`/log` 连通，且关开关端口断开。
2. 每行一颗同规格紧凑浅蓝灰胶囊：无多余空格、宽高全行一致、无幽灵「1岁·1」、昵称都在。
3. 连续 10 行行高：没相册一致原间距，有相册=紧凑+64 且条在签名下方。
4. 相册真出图，stripShow>0；四层计数/skip 分布回写。
5. 玻璃三层/高光扫过只在胶囊，sweep>0；关玻璃开关无残留。
6. 背板水/点击波纹/边缘色散环确认未动，无回归；无痕不破。
