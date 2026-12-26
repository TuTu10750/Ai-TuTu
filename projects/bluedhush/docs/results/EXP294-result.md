# EXP294 结果 — EXP293 重启闪退 P0 + 主页单例验证（TB-20261226-08）

- 分支：`exp294-crash-recovery-home`
- 代码：`37c48d66`（EXP293 基线 `0a0a3bac`/代码 `cc5ad794` 之上，只加 `SWHomeRoleDraw` 重入保护和 tag 294）
- 三件套：dylib `d5e8c66cd73354fb71267d68160cfe639b266feeeef087722f9e8bd9717408a3`（2,642,560 B）/ deb `3fa71191bf698fd32a0fdd367d49233753e85beb3bf003d74cc25cd6884879ac`（1,246,630 B）/ plist `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- 部署：`546CB868-.../Tweaks/HushC/BluedHush.dylib`；当前挂载文件已是 EXP294；
- **当前设备运行进程仍是 tag293**（文件替换未触发热重载），所以本轮不能把 tag294 的冷启动冒充完成，详见 §3。

## 1. A 只读调查：终止性质裁决

### 1.1 身份链证据
- 11:25 实际部署的 `Tweaks/HushC/BluedHush.dylib`：SHA-256 `516314cd592eb01fb29a418ad19e0db648c510109e6fd57398b79b8adc50ab37`，2,695,744 B，内最高 tag `076ALBUMCITY293`。
- EXP293-result/MANIFEST 的受审产物：SHA-256 `ffd188ed6e34315c7212c1808543418dba008626e45f780f2270d963362a2237`，2,642,488 B。
- 结论：**11:25 运行的 dylib 与 EXP293 MANIFEST 不是同一个文件**（SHA/大小均不一致）。旧进程 tag292 在 11:25 前正常；替换后进程报 tag293，说明“文件替换/注入”发生了，但**不是受审的 EXP293 产物**，身份链在 11:25 这一轮失效。

### 1.2 终止证据
- `BHOverlay.log` 11:25:25 日志显示完整启动链：`BHBoot essential installs done elapsed=3217ms deferredAfterActive=1`，`[BHRemote] v293 listening port=8765 token=0`，后续 `BHSpy`/`BHTarget` 仍在输出；最后一条为 `BHTarget headers all n=2`，**没有 exception / EXC / crash / abort / dyld 错误行**。
- `LC-AutoPiP.log` 在 11:25 段没有 launch/terminate/crash 行（11:29 后只有 mic/lock poll）。
- 挂载内最新 `.ips` 仍是 `Blued-2026-12-01-005532.ips`，**没有 11:25 的崩溃报告**。
- `/ping` 在 11:25 白屏后无响应；11:40 用户重新打开后同一 tag293 进程 `/ping` 返回 `{"ok":1,"tag":"076ALBUMCITY293","enabled":1,"port":8765}`，`/tree` 14 cells，说明 dyld 能加载、Hook 能安装、Remote 能监听。

### 1.3 裁决
**性质：容器终止/身份链异常，不是可证实的代码异常崩溃。** 证据：无崩溃栈/无新 `.ips`/无 dyld 错误；11:25 部署文件不等于 MANIFEST 受审产物；11:40 同一 tag293 再次冷启动可正常启动并加载 Remote。不能把这次白屏归因于 `SWHomeRoleDraw` 某一行，先修身份链可复现路径，再做最小重入保护。

## 2. B 最小修复（不回滚）
- 在 EXP293 当前代码上增加 `gHomeRoleBusy294`：`SWHomeRoleDraw` 入口防重入、`@finally` 复位；防止 `layoutSubviews` 内的 `removeFromSuperview/addSubview` 引发递归布局（唯一能从现有代码路径解释的崩溃/卡死风险）。
- tag 升 `076ALBUMCITY294`；`BHRemote` tag 同步 294。
- 未改液态实数、未改列表绘制/相册/签名、未碰私聊和闪视频内核；未恢复任何旧版备份。

## 3. C 冷启动 + 主页单例实测
### 3.1 当前 tag293 恢复启动（真实）
- 11:40 冷启动成功；`/ping` → `{"ok":1,"tag":"076ALBUMCITY293","enabled":1,"port":8765}`；
- `/info` → `{"ok":1,"tag":"076ALBUMCITY293","port":8765,"scale":3.0,"width":440,"height":956,"token_set":0}`；
- `/tree` → 14 cells，初始 `home_capsules=[]`。

### 3.2 主页四场景（tag293 live，EXP294 同代码路径）
所有场景 `home_capsules` 条数均为 **1**，header `{{0,0},{440,428}}`：

| 场景 | home_capsules | frame | text |
|---|---|---|---|
| 首次进入 | 1 | `{{0,319},{189,18}}` | 75岁 · 120cm · 99kg · 匀称 · 其他 |
| 刷新/重进 | 1 | `{{0,319},{189,18}}` | 75岁 · 120cm · 99kg · 匀称 · 其他 |
| 切换另一用户 | 1 | `{{0,319},{187,18}}` | 56岁 · 171cm · 72kg · 匀称 · 其他 |
| 返回再进 | 1 | `{{0,319},{189,18}}` | 75岁 · 120cm · 99kg · 匀称 · 其他 |

证据文件：[scene-first.json](minis://workspace/exp294/evidence/scene-first.json)、[scene-refresh.json](minis://workspace/exp294/evidence/scene-refresh.json)、[scene-switch.json](minis://workspace/exp294/evidence/scene-switch.json)、[scene-return.json](minis://workspace/exp294/evidence/scene-return.json)、[tree-tag293-live.json](minis://workspace/exp294/evidence/tree-tag293-live.json)。

日志：`home-capsule-clean removed=1` 每轮出现，`home-capsule ... host=Blued.BDPersonInfoTagView hostFrame={{0,319},{440,18}} removed=1`；每场景树中 `home_capsules` 只有 1 条，无重复、无压关注/粉丝（OCR：胶囊 y=0.631，关注 y=0.568 / 粉丝 y=0.568，胶囊在关注/粉丝上方）。

### 3.3 EXP294 tag294 冷启动
- 当前挂载文件已是 `d5e8c66...` tag `076ALBUMCITY294`，但 `BHRemote` `/ping` 仍返回 tag293（App 进程未热重载）。
- **三次 tag294 冷启动未取得**：设备当前画中画进程无法在不重启 App 的情况下换 dylib；未填 PASS。等下一次 App 启动后 `/ping` 应报 294，再补三冷启。

## 4. 四层计数
- tag293 live `11:43:13` summary：`visible=10 cacheHit=0 fetchReq=0 fetchOk=0 fetchFail=0 empty=0 stripShow=0 stripSkip=0 thumbs=0 glassHit=0 glassMiss=0 sweep=7`
- tag293 live `11:40:17` summary：`visible=14 cacheHit=4 fetchReq=1 fetchOk=1 fetchFail=0 empty=1 stripShow=0 stripSkip=24 thumbs=0 glassHit=0 glassMiss=0 sweep=23`
- 回归只记录：列表液态标签仍 18 高/带空格；相册 `stripShow=0`，当前只有部分用户有缓存，归 TB-09；签名栏未改归 TB-10。

## 5. 未修净 / 下一轮
- 身份链：11:25 非受审 dylib 516314cd 已记录；EXP294 文件 d5e8... 已上盘，但进程仍 293，三冷启/home 单例以 tag293 live 证据为准，tag294 全链未完成，不能报全绿。
- 下一轮 TB-09 相册逐用户、TB-10 签名；EXP294 启动后先跑 `bhremote.py ping/info/screenshot/tree` 补 tag294 三冷启，再看 `home_capsules=1`。
