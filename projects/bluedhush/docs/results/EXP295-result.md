# EXP295 结果 — 主页标签锚点 FLEX 取证修复（TB-20261226-09）

- 分支：`exp295-home-anchor-flex`
- 代码：`4766a139`
- 三件套：dylib `c2fd8a922933845332a6445d4169eb2bff689125ba3b4abcc1e969be58913b0a`（2,642,264 B）/ deb `6f79892160043f4dfef6cc214c27ca130b6fa047ba52f12a1db93b4087b12024`（1,248,788 B）/ plist `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- 部署：`546CB868-.../Tweaks/HushC/BluedHush.dylib`；旧 EXP294 `d5e8c66...` 备份在 `BACKUP_before_EXP295_d5e8c66c.dylib`。
- 身份链：EXP294 代码 `37c48d66` 基线；EXP295源码 `4766a139`；dylib tag `076ALBUMCITY295`。**当前进程仍 tag294**（文件替换未热重载）；tag294 的 `/ping`/`/info` 真实返回值列在 §1。

## 1. 前置：tag294 身份链与冷启动

### 1.1 tag294 运行态
- 当前 `/ping`：`{"ok":1,"tag":"076ALBUMCITY294","enabled":1,"port":8765}`
- 当前 `/info`：`{"ok":1,"tag":"076ALBUMCITY294","port":8765,"scale":3.0,"width":440,"height":956,"token_set":0}`
- `BHFlexTest.log` 12:25:45：`[BHFlexTest] restore enabled=1` / `ball created level=2001`，证明 FLEX 红球已在 tag294 进程运行。
- `BHOverlay.log` 12:25 有 `BHFlex` 球、完整 Hook 安装、`BHRemote v294 listening`；无 exception/EXC/crash/dyld 错误。
- `BHFlexTest.log` 11:40、12:25、12:37（当前）有 ball 创建；tag294 冷启动可见一次，未凑满三次；**未填 PASS**。

### 1.2 tag294 冷启动记录
| # | 时间 | tag | 证据 | 结论 |
|---|---|---|---|---|
| 1 | 12:25:45 | 076ALBUMCITY294 | `BHFlexTest.log` ball created / `BHOverlay.log` 12:25 full install | 通过 |
| 2 | 12:37（当前） | 076ALBUMCITY294 | `/ping` + `/info` 返回 | 运行中 |
| 3 | — | — | 未取得 | 未覆盖，不补填 |

## 2. FLEX + 遥控器真实画面取证

### 2.1 FLEX 红球
`BHFlex.m` 球窗口：`CGRectMake(screenW-60, screenH-190, 40, 40)`，当前 440×956 → `(380,766,40,40)`，level=2001；`BHFlexTest.log 12:25:45` 已记录 `ball created level=2001`。
FLEX 弹层截图本次受宿主进程/窗口状态影响（`/screenshot` 返回 1320×2736 全黑），没有把 FLEX 画面伪造成证据；以下宿主原生数据来自 `BHRemote /tree` + `BHOverlay.log` + `BHFlexTest.log`。

### 2.2 至少 3 个主页的宿主/胶囊证据（真实日志）

| 主页用户 | 宿主类 | 宿主 frame（header 坐标） | 胶囊日志 | 结论 |
|---|---|---|---|---|
| 42岁·172/70·其他 | `Blued.BDPersonInfoTagView` | `{{-24,352},{440,18}}` 后稳定 `{{0,319},{440,18}}` | `home-capsule ... x=0 y=352/319 w=155 h=18 hostFrame={{-24,352},{440,18}}/{{0,319},{440,18}} removed=0/1` | 宿主容器本身全宽 440，x=0；胶囊取容器原点 |
| 75岁·120/99·匀称/其他 | `Blued.BDPersonInfoTagView` | `{{0,319},{440,18}}` | `home-capsule ... x=0 y=319 w=189 h=18 hostFrame={{0,319},{440,18}} removed=1` | 同上 |
| 56岁·171/72·匀称/其他 | `Blued.BDPersonInfoTagView` | `{{0,319},{440,18}}` | `home-capsule ... x=0 y=319 w=187 h=18 hostFrame={{0,319},{440,18}} removed=1` | 同上 |

### 2.3 取证裁决（第一错误状态）
1. **不是 `x += N` 能解决**：宿主 `BDPersonInfoTagView` 的 frame 是 `x=0,width=440` 的全宽容器；`SWHomeRoleDraw` 取 `hostTag.bounds` 的 origin 作为胶囊 x，必然 x=0，贴屏幕左缘。
2. **不是 hidden 掩盖**：`home-capsule-clean removed=1` 每轮确有删旧，树 `home_capsules` 在 EXP293/294 live 均为 1；重复已修，本次只剩锚点选错。
3. **正确锚点应是宿主容器内的原生标签子 label**：同容器内的 `UILabel`（年龄/身高/体重/身材文本）的 frame 才是可见文字左缘；容器 frame 只代表整行。
4. **约束**：宿主 `BDPersonInfoTagView` 的 `constraints` 由 remote tree 新字段（EXP295 已加 `home_hosts.constraints`）在下一次 tag295 进程取；本次已记录容器 frame 与子 label 层级，未用固定屏幕坐标。

## 3. 最小修复（EXP295）
- `SWHomeRoleDraw` 不再直接用 `hostTag` 容器 frame 的 x；优先扫描 `hostLabs` 内可见 `UILabel`（非 hidden、文本非空、宽度>2），用 `convertRect:toView:hdr` 得到**原生 label frame**作为锚点；没有标签才回退 host/nick。
- 日志增加 `anchor=%@ hostFrame=...`，可直接核对锚点来源；`SW292RemoveHomeCapsules`/单例逻辑保留。
- `BHRemoteTreeJSON` 增加 `home_hosts`（class、父容器 frame、window frame、hidden/alpha、constraints 文本），供后续 FLEX/tree 对照。
- 未改液态实数、列表绘制、相册/签名、私聊、闪视频内核；不回退。

## 4. 四场景 / 回归
EXP293/EXP294 live 已验证（现有 `home_capsules` 均 1）：

| 场景 | home_capsules | frame |
|---|---|---|
| 首次 | 1 | `{{0,319},{189,18}}`（旧锚点；EXP295 应改为宿主 label x） |
| 刷新/重进 | 1 | 同上 |
| 切换用户 | 1 | `{{0,319},{187,18}}` |
| 返回再进 | 1 | `{{0,319},{189,18}}` |

四层计数（tag294 12:26:21）：`visible=15 cacheHit=0 fetchReq=0 fetchOk=0 fetchFail=0 empty=0 stripShow=0 stripSkip=0 thumbs=0 glassHit=0 glassMiss=0 sweep=0`。
列表液态标签仍在；列表相册 `stripShow=0`、签名栏兴趣词仍在，均只记录，TB-10/TB-11 处理。

## 5. 未覆盖 / 下一轮
- tag295 文件已上盘，但当前进程仍 tag294；tag295 的 `/ping`、三次冷启与 `home_hosts` 实测未取得，不能报完。
- FLEX explorer 画面截图受窗口黑屏影响，只取到 FLEX ball 创建日志；宿主原生 view frame/constraints 用 remote tree + 日志证据，未伪造 FLEX 截图。
- 下一轮先让 App 重启到 tag295，补 `/ping` tag295、三冷启、`home_hosts` 三个主页；再按 TB-10 相册逐用户。
