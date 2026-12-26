# MANIFEST-exp291（076ALBUMCITY291）2026-12-26

## 基线
- 从 `exp290-capsule-unify-home-remote` @ `a0031af3` 拉出（代码 `3dc31a66`）
- 本轮分支：`exp291-capsule-original-home-cover`
- 任务书：`docs/taskbooks/TB-20261226-05-capsule-original-home-cover-remote-practice.md`

## 本轮改动
1. **气泡恢复接手时刚好版**：`SW289MakeCapsule` 由 10pt/14/3.5/padding4 改回 **11pt Regular、字色 white 0.55、高15、圆角4、padding7/7、底色 R243/G246/B255**；分隔符恢复 **`" · "`**（空格点空格）。列表 `SW285BuildInlineCapsule` 与主页 `SWHomeRoleDraw` 共用。
2. **玻璃/扫光**：helper 内 `BHVLocMakeGlass(4)` 三层 + `BHVLocApplyEdgeFringe(glass,4)` + `SW284Sweep(cap)`；计数 `g285GlassSkin/g285GlassMiss/g285Sweep`。
3. **主页原位覆盖**：新增 `SWHomeFindHostTag`，优先匹配 `_TtC5Blued25BDPersonInfoTagScrollView` / `_TtC5Blued19BDPersonInfoTagView`；命中后 `hidden=YES`，`tag=13003` 胶囊 frame 取其 x/y，宽随文字；`sw_homeUpdate` 保存 `swHomeUser255`，从模型/`gInfoByUid266`/`gRoleByUid259`/宿主标签补年龄身高体重身材属性；自己主页无数据不画。
4. **行距/相册**：`g288NeedTotal` 在 URL 更新/进页清空，no-room 记录 `y+64+2`；`SW284ContentBottom` 跳过自绘胶囊/玻璃 tag；有 URL 必建条，`SWLoadImageQ(u,224)` 兜底，summary 保留 `fetchFail/empty`。
5. **遥控器**：`BHRemote.m/.h` + `tools/bhremote.py`；端口默认 8765（自动顺延），端点 `/ping /info /screenshot /tap /swipe /tree /log`；`/tap` 增加 UITableViewCell → `tableView:didSelectRowAtIndexPath:` 派发；开关 `BHSwitch_remote_control` 默认关，口令 `NSUserDefaults BHRemoteToken` 不写死。
6. **探针**：`inline-capsule`/`home-capsule` 带 uid/host；`glass-capsule`；`[Album283] summary` 含 `fetchFail/empty`。

## 构建
- 构建机 `sg-sgp08.altare.global:32641`，`THEOS=/root/theos`
- 命令 `make package -j1 ARCHS=arm64 _THEOS_DARWIN_CAN_USE_MODULES=0`
- 产物：
  - `BluedHush.dylib` 2,623,984 B，SHA256 `f752aa03e11e9c6fde5cb69fe907bd5c2fdcb05a23489a076bfa8cae78fcf94c`
  - `BluedHush.deb` 1,244,978 B，SHA256 `a5976add62d0066fbe61d61670db4f6c79553b4006cea28fe25b67bae9ff2b1a`
  - `BluedHush.plist` 76 B，SHA256 `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`

## 遥控器 live 自测（当前进程 tag290，EXP290）
- `/ping` `{"ok":1,"tag":"076ALBUMCITY290","enabled":1,"port":8765}`
- `/info` `{"ok":1,"tag":"076ALBUMCITY290","port":8765,"scale":3.0,"width":440,"height":956,"token_set":0}`
- `/screenshot` 成功 [current-nearby.png](minis://workspace/exp291/current-nearby.png)
- `/tree` 成功 [current-tree.json](minis://workspace/exp291/current-tree.json)，14 cells；row0 `frame={{0,140},{440,80}}`、`cell_height=80`、`content_bottom=80`、capsule `{{87,33.67},{152,14}}`、`strip=nil`
- `/tap` `{"ok":1,"x":200,"y":180,"hit":"BDNearbyListPublicUserInfoView"}`；`/swipe`/`/log` 均返回成功
- EXP291 tag291 新进程自测待重启 App 后补，不能拿旧 tag290 冒充。

## 真机待验
1. 重启后 `/ping` tag291、`/info` port/scale、screenshot/tree/tap/swipe/log 全部真实可用。
2. 列表+主页同款舒展胶囊（11pt/15/4/7+空格点分隔），玻璃三层/边缘色散/高光可见，sweep>0。
3. 主页宿主 `BDPersonInfoTag*` 隐藏，我们的胶囊与原宿主 frame x/y 差 ≤2pt，不飘不并存；自己主页不画。
4. 相册 stripShow>0，四层计数/skip 回写，用户间隔统一紧凑。
5. 无幽灵、昵称不丢、无痕、私聊/闪视频无回归。
