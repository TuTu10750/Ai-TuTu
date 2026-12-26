# MANIFEST-exp290（076ALBUMCITY290）2026-12-26

## 基线
- 从 `exp289-capsule-remote-fix` @ `5f02056c` 继续（其代码已在远端分支，`git ls-remote` 可查；EXP290 在其上融合主页）
- 本轮分支：`exp290-capsule-unify-home-remote`
- 任务书：`docs/taskbooks/TB-20261226-04-capsule-unify-home-remote-selftest.md`

## 本轮改动
1. **列表+主页共用胶囊**：新增 `SW289MakeCapsule()` 唯一绘制函数（10pt、字色 0.30、高 14、圆角 3.5、padding 4/4、底色 R243/G246/B255、玻璃三层+边缘色散+扫光）；`SW285BuildInlineCapsule` 与 `SWHomeRoleDraw` 都调用它，不再两处各写一份。
2. **主页生效**：`SWHomeRoleDraw` 重写为读取 `swHomeUser255` 模型 / `gInfoByUid266` / `gRoleByUid259`，拼 `年龄岁·身高cm·体重kg·身材·属性`，贴 nickLabel 右侧，自己主页（无 nick/attr/info）不画；`sw_homeUpdate` 保存 `swHomeUser255`。
3. **胶囊收紧**：分隔符 `"·"` 无空格；固定 10pt/高14/圆角3.5/padding4；旧 `SW285MakeAttrSegment` 在内联胶囊开启时由 `!SW285AttrMergeOn()` 互斥，不双段。
4. **行距**：`g288NeedTotal` 在 URL 更新/进页清空；no-room 记录本轮 `y+64+2`；`SW284ContentBottom` 跳过自绘胶囊/玻璃 tag。
5. **相册**：保留有 URL 必建条、`SWLoadImageQ` 兜底、SW194 队列；summary 回写 fetch/empty/strip/skip/thumbs。
6. **遥控器**：`BHRemote.m/.h`、`tools/bhremote.py`，端口 8765（自动顺延），`/ping /info /screenshot /tap /swipe /tree /log`；开关 `BHSwitch_remote_control` 默认关，脚本/端口从 NSUserDefaults，无口令默认仅 loopback；`BHRemoteTreeJSON` 输出 cell/capsule/strip frame。

## 构建
- 构建机 `sg-sgp08.altare.global:32641`，`THEOS=/root/theos`，`make package -j1 ARCHS=arm64 _THEOS_DARWIN_CAN_USE_MODULES=0`
- 产物：
  - `BluedHush.dylib` 2,623,392 B，SHA256 `c7c961346d05d2ffb53499e4113c22a7ea225d99ce1cc736b7f8108a86f663b0`
  - `BluedHush.deb` 1,244,090 B，SHA256 `4793bc5f74041e9ccee76e09e5ce18e9a758a07f76c233b4644ca19f95126d45`
  - `BluedHush.plist` 76 B，SHA256 `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`

## 基线计数（EXP287/288 真机，修复前）
- EXP287 00:10:00：`visible=15 cacheHit=1 fetchReq=4 fetchOk=4 fetchFail=0 empty=4 stripShow=0 stripSkip=7 thumbs=0 glassHit=7 glassMiss=0 sweep=7`
- 00:10:03：`visible=17 cacheHit=2 fetchReq=0 fetchOk=0 stripShow=0 stripSkip=12`
- 全日志：`no-room=22`、`no-urls=62`；`height row base=80 add=64`、`no-room cellH=144 y=103` / `cellH=167 y=114`。
- EXP290 本轮 summary 探针已埋；真机数字待 App 启动后回写。

## 真机待验
1. 遥控器开关开：`/ping`、`/info`、`/screenshot`、`/tap`、`/tree`、`/log` 连通；关端口断开。
2. 列表与主页胶囊同一形状/同字号/同高/同玻璃细节；主页非自己主页生效、贴昵称右。
3. 连续 10 行行高一致；有相册=紧凑+64，条在签名下方；无相册不预留。
4. 相册 `stripShow>0`，四层计数/skip 回写。
5. 玻璃三层/边缘色散/高光只在胶囊，sweep>0；关玻璃无残留；无痕、私聊/闪视频无回归。
