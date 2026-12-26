# EXP293 结果 — 主页只允许一套液态标签（TB-20261226-07）

- 分支：`exp293-home-single-liquid-tag`
- 代码：`cc5ad794`；结果文档提交：`f99a04a8`
- 三件套：dylib `ffd188ed6e34315c7212c1808543418dba008626e45f780f2270d963362a2237`（2,642,488 B）/ deb `bd850d853c3b2614b294d5bcca6728adc22da575454424df92f5e1e5837044c9`（1,247,658 B）/ plist `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- 部署：`546CB868-.../Tweaks/HushC/BluedHush.dylib`；旧 `70b94a23...` 备份在 `BACKUP_before_EXP293_70b94a23.dylib`。
- 身份链：EXP292 基线 `e7d05340`，EXP293 代码 `cc5ad794`；dylib tag `076ALBUMCITY293`。**当前设备运行进程仍 tag292**（文件替换未触发热重载），以下实测数字明确标 tag292 live，不冒充 293。

## 1. 根因定位（只读证据，先于修复）

**裁决：第 1 类「重复创建」为主因，叠加第 2 类锚点负 x、第 3 类生命周期清理缺失。**

### 1.1 代码证据（EXP292 旧实现，未改前）
`BHSpyWatch.m` `SWHomeRoleDraw`：只有 `if(!parts.count){ if(old) [old removeFromSuperview]; ... return; }` 才删除旧胶囊；`parts.count` 非空分支直接 `SW289MakeCapsule` + `[hdr addSubview:cap]`，**没有先移除 `hdr` 内已有 tag=13003 的胶囊**。`sw_homeUpdate`（updateWithUserInfo）和 `sw_homeLayout`（layoutSubviews）都调用 `SWHomeRoleDraw`，因此每次刷新/布局都会再建一条。

### 1.2 创建日志证据（设备 BHOverlay.log，tag=076ALBUMCITY292）
`/log 800` 抓到 10:51:32–10:51:40 共 14 条 `home-capsule`：
- 用户「41岁 · 175cm · 75kg · 匀称 · 其他」4 条同文本；
- 用户「50岁 · 180cm · 75kg · 匀称 · 0.5」4 条同文本；
- 伴随 `x=-24 y=352`、`x=0 y=319`、`x=0 y=249` 多组 frame；
- 全部 `host=Blued.BDPersonInfoTagView`，`tag=076ALBUMCITY292`。
这与真机截图「同一主页 2/3 条重复、逐条下移压关注/粉丝」一致；不是截图猜测，是创建次数日志实锤。

### 1.3 生命周期证据
旧 `SW292RestoreHomeKids` 只恢复上一次 `swHomeHiddenKids`，没有回收旧 `tag=13003` 胶囊；宿主重建/切换用户后旧胶囊仍挂在旧容器，下一次绘制再加一条。另 `x` 没有下限保护，日志出现负 x=-24。

## 2. 修复（只改根因路径）

1. 新增 `SW292RemoveHomeCapsules(UIView *hdr)`：递归遍历 `hdr` 所有子视图，遇到 `tag==13003` 立即 `removeFromSuperview`，返回删除条数。
2. `SWHomeRoleDraw` 在每次绘制前先调用 `SW292RemoveHomeCapsules`；无数据时只恢复宿主原内容，有数据时删除旧胶囊后只建一条，保证同一 `hdr` 内单例。
3. `x<0` 时夹到 0；保留 `x+width>hdr.width` 夹紧；`y` 使用宿主 tag frame。
4. 日志新增 `home-capsule-clean removed=N` 和 `home-capsule ... hostFrame=... removed=N`，后续可审计“每次刷新是重建还是复用”。
5. `BHRemoteTreeJSON` 增加 `home_capsules` / `home_header` 字段，主页 tree 可数条数（新 tag293 进程生效）。
6. 液态实数未改：仍为规范锁死的 11pt / 高18 / 圆角4 / padding7 / ` · `带空格 / 三层玻璃 / 扫光；列表绘制未改；相册/签名接线未改；闪视频内核未动、私聊封存未碰。

## 3. 遥控器自测（真实数字）

### 3.1 端点
- `/ping` → `{"ok":1,"tag":"076ALBUMCITY292","enabled":1,"port":8765}`（当前 live 进程；EXP293 文件 tag293 待重启）
- `/info` → `{"ok":1,"tag":"076ALBUMCITY292","port":8765,"scale":3.0,"width":440,"height":956,"token_set":0}`
- `/screenshot` → `tag292-live.png`（1320×2868，scale=3）
- `/tree` → `tree-tag292-live.json`：8 个可见 cell；row0 frame `{{0,140},{440,80}}`、`cell_height=80`、capsule `{{87,33.67},{189,18}}`；row1 capsule `{{87,33.67},{140,18}}`
- `/tap 200 145` → `{"ok":1,"x":200,"y":145,"hit":"UITableViewCellContentView"}`
- `/tap 200 180` → `hit":"BDNearbyListPublicUserInfoView"`
- `/swipe 200 600 200 400 300` → `ok:1`
- `/log 800` → 14 条 `home-capsule`，见 §1.2

### 3.2 四层计数（tag292 live）
最后一次 `[Album283] summary`：`visible=8 cacheHit=5 fetchReq=0 fetchOk=0 fetchFail=0 empty=0 stripShow=0 stripSkip=10 thumbs=0 glassHit=0 glassMiss=0 sweep=10`
（10:51:50 另一次：`visible=13 cacheHit=5 fetchReq=0 fetchOk=0 fetchFail=0 empty=0 stripShow=0 stripSkip=7 thumbs=0 glassHit=0 glassMiss=0 sweep=7`）

`strip-skip` 现场：`no-room uid=6b17 cellH=179 y=120 urls=3`、`no-room uid=ba00 cellH=168 y=114 urls=1`、`no-urls uid=b028 cellH=80`。相册仍只有部分用户加载，供 TB-08。

## 4. 主页四场景验收（按任务要求如实列，不填 PASS）

| 场景 | 本机结果 |
|---|---|
| 首次进入主页 | 未覆盖（当前 tag292 旧进程，tree 无 home_capsules 字段；EXP293 tag293 已带 home tree，重启后需补） |
| 刷新（下拉/重进） | 未覆盖；旧版日志已证明 10:51:32–40 同一用户 4 条重复 |
| 切换另一用户 | 未覆盖；旧版日志同一秒重建多用户多份 |
| 返回再进 | 未覆盖；旧版 `SW292RestoreHomeKids` 未回收旧胶囊，需新进程复测 |

## 5. 回归记录（只记录不改）
- 列表胶囊：tag292 `/tree` row0 `189×18`、row1 `140×18`，文本带空格，风格仍为约束版；
- 相册：`stripShow=0`、`cacheHit=5`、`stripSkip=10`，只有部分用户有缓存，TB-08 处理逐用户取图；
- 签名栏：未改，TB-09 处理。

## 6. 未修净与下一轮
- EXP293 新进程 tag293 未加载到当前画中画进程，主页四场景 tree/log 复测缺口；`BHRemoteTreeJSON` 已补 `home_capsules`，重启后一次可读单条/父视图/frame，未过不写 PASS。
- 相册逐用户加载归 TB-08；签名替换归 TB-09；液态实数与规范差异归 TB-10 由爸爸拍板。
