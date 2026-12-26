# EXP296 结果 — 主页标签对齐昵称正下方 + 开关全自动验证 + 相册/签名诊断（TB-20261226-10）

- 分支：`exp296-home-align-switch`
- 代码：`a8b40cf2`
- 三件套：dylib `001c09a3c78c1cd8a65917f7ae5851f8bb3f85d8eb5f9e4ba8e2f8e7137fdd1c`（2,642,368 B）/ deb `7c97873642c6bbd1dc6d7cc0c5dab740736c294f7a32999b061ca0a4f4cb171d`（1,249,078 B）/ plist `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- 部署：当前挂载 `22B880BD-4BDE-4799-B5E9-78F4C8F502A9/Tweaks/HushC/BluedHush.dylib`；旧 tag295 `1d0213e7...` 备份在 `BACKUP_before_EXP296_1d0213e7.dylib`。
- 实机当前进程 tag295；EXP296 文件 tag296 未热重载，不能把 tag296 冷启冒充完成。

## 四项裁定表（分别裁定，不混报）

| 项 | 裁定 | 证据 |
|---|---|---|
| ① EXP295 身份链 | **FAIL/缺账** | EXP295 分支 `exp295-home-anchor-flex` @ `eb3ae780` 有 result/MANIFEST，产物 `c2fd8a92...`；但当前设备 tag295 实际 dylib `1d0213e7d87fde4735a53660e3f46f4895b9958053dd2443f6ceed1369a5ec9e`（2,695,520 B）≠ `c2fd8a92...`（2,642,264 B）；`BHFlexTest.log 13:37:34` 只有 ball created。三次 tag295 冷启未取得，未填 PASS。 |
| ② 主页标签 FLEX 取证对齐 | **FAIL/未完成** | tag295 日志真实原文：`home-capsule '43岁 · 172cm · 90kg · 其他' x=187 ... anchor=刚刚 hostFrame={{187,342},{28,18}}`；另一个 `anchor=IP 上海 hostFrame={{385,343},{40,17}}`。证明 EXP295 的“第一可见 UILabel”选中了顶部时间/IP 标签，不是年龄/身高/体重；胶囊被推到 x=187/246，正是图1贴右根因。EXP296 已改成只选含“岁”/CM/KG/身材的宿主原生 label；tag296 尚未加载。 |
| ③ 功能开关 | **PARTIAL（key 真实/当前全开；开前关后对照未做）** | 真实 key：`BHSwitch_show_attr=True`、`BHSwitch_nearby_album=True`、`BHSwitch_list_album=True`、`BHSwitch_167_album_dual=True`、`BHSwitch_remote_control=True`、`BHSwitch_flex_debug=True`、`BHSwitch_reveal_privacy=True`（来源 `com.danlan.xiaolanLL.plist`，见 `switch-values.txt`）；tag295 `liquid-capsule/inline-capsule` 日志证明标签实际绘制，但本次未制造关→开对照，不能算完整生效证明。 |
| ④ 相册/签名诊断 | **FAIL（只诊断）** | tag295: `[Album283] summary visible=13 cacheHit=0 fetchReq=0 fetchOk=0 fetchFail=0 empty=0 stripShow=0 stripSkip=0 thumbs=0...`；`strip=nil`，无相册条；列表签名仍是兴趣词栏，未接线。只给 TB-11 定位，不实现。 |

## 1. ② 主页证据与修复
### 1.1 FLEX/遥控器证据
- `BHFlexTest.log` 13:37:34：`restore enabled=1`、`ball created level=2001`，FLEX 红球存在；`BHFlex.m` 球 frame `(screenW-60,screenH-190,40,40)`。
- 宿主类：`Blued.BDPersonInfoTagView`；tag295 三条真实日志：
  - `43岁 · 172cm · 90kg · 其他`：`anchor=刚刚`，`hostFrame={{187,342},{28,18}}`，胶囊 x=187；
  - `43岁 · 172cm · 90kg · 偏胖 · 其他`：`anchor=IP 上海`，`hostFrame={{385,343},{40,17}}`，胶囊 x=246/225；
  - `home-capsule-clean removed=1`，单例正常但选错 label。
- 第一个错误状态：`SW295FindHomeAnchorLabel` 取 `hostLabs` 第一条可见 UILabel，命中顶部“刚刚/IP 上海”而非年龄/身高/体重文本；这是锚点选择错误，不是 `x += N` 可修。
- 目标按图3：昵称正下方、左缘与昵称/头像同左距；EXP296 改为优先选 `岁`/`CM`/`KG`/身材 label，取其 `convertRect` frame。

### 1.2 修复 diff 要点
- `SW295FindHomeAnchorLabel` 只返回 age（含“岁”）优先、其次 CM/KG、再身材 label；跳过“刚刚/IP 上海”。
- `SWHomeRoleDraw` 使用该 label frame；日志保留 `anchor=... hostFrame=...`；单例 `home-capsule-clean` 与 `home_hosts` 逻辑不删。
- 未改液态实数、列表绘制、相册/签名接线、私聊、闪视频内核；不回退。

## 2. ③ 开关清单与验证
| key | 当前值 | 控制 |
|---|---|---|
| `BHSwitch_show_attr` | True | 主页/列表属性标签 |
| `BHSwitch_nearby_album` | True | 身边相册总开关 |
| `BHSwitch_list_album` | True | 列表相册 |
| `BHSwitch_167_album_dual` | True | 双源相册 |
| `BHSwitch_remote_control` | True | 遥控器 |
| `BHSwitch_flex_debug` | True | FLEX 球 |
| `BHSwitch_reveal_privacy` | True | 破保密 |

打开前后对照：tag295 `/tree` 有 `liquid-capsule`/`inline-capsule`，`home-capsule` 日志有胶囊；说明 `show_attr` 与标签链路实际生效。相册 `stripShow=0` 不是开关问题（三相关键均为 True），是取图/建条层未通，见 §3。

## 3. ④ 相册/签名诊断（只诊断）
- 相册：tag295 `[Album283] summary visible=13 cacheHit=0 fetchReq=0 fetchOk=0 fetchFail=0 empty=0 stripShow=0 stripSkip=0 thumbs=0 glassHit=0 glassMiss=0 sweep=0`；日志 `strip=nil` 或 `strip-skip reason=no-urls`，当前页无 `strip` 视图；第一错误层=取图/URL 未到或建条未触发，不是显示层（hidden/frame 未见条）。
- 签名：列表兴趣词栏原样（`情绪稳定/短发/...)`，未见宿主签名控件替换；本轮不接线，TB-11 定位需查 `BDNearbyListPublicUserInfoView` 内标签资料区类名/父视图及宿主签名字段。
- 对照唯一加载正确用户形态：曾见 `stripShow=1` 的用户行有 54×54 方图、下一位自动下移；其他用户 `strip=nil`，待 TB-11 按用户取图/建条/复用链修复。

## 4. 未覆盖 / 下一步
- tag296 当前未加载（进程 tag295），三次 tag296 冷启、四场景×三类用户 `home_capsules=1`/frame 对账未取得，不得报通过。
- EXP295 设备 hash `1d0213...` 与分支产物 `c2fd8a92...` 不一致，身份链先 FAIL；主线程按 §1 先补账，再在 tag296 重启后取证。
- 相册/签名归 TB-11；液态终验 TB-12。
