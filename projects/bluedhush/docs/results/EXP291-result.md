# EXP291 结果（对应 TB-20261226-05）

- 分支 `exp291-capsule-original-home-cover` @ `b91772df`；三件套 SHA：deb `a5976add62d0066fbe61d61670db4f6c79553b4006cea28fe25b67bae9ff2b1a` / dylib `f752aa03e11e9c6fde5cb69fe907bd5c2fdcb05a23489a076bfa8cae78fcf94c` / plist `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- delivery_check：三件套命名/SHA/最高 tag `076ALBUMCITY291` 通过；遥控器 live 自测见下

## ① 遥控器实践自测（真实返回，不是转述）
当前运行进程仍是 EXP290（tag `076ALBUMCITY290`，尚未重启加载 EXP291），已用 `tools/bhremote.py` 真连 `127.0.0.1:8765`：
- `/ping`：`{"ok":1,"tag":"076ALBUMCITY290","enabled":1,"port":8765}`
- `/info`：`{"ok":1,"tag":"076ALBUMCITY290","port":8765,"scale":3.0,"width":440,"height":956,"token_set":0}`
- `/screenshot`：成功，文件 [current-nearby.png](minis://workspace/exp291/current-nearby.png)（身边页 1320×2868）
- `/tree`：成功，[current-tree.json](minis://workspace/exp291/current-tree.json)，14 个可见 cell；样例 row0 `frame={{0,140},{440,80}}`、`cell_height=80`、`content_bottom=80`、capsule `{{87,33.6667},{152,14}}`、文字 `75岁·120cm·99kg·匀称·其他`、`strip=nil`
- `/tap`：真实返回 `{"ok":1,"x":200,"y":180,"hit":"BDNearbyListPublicUserInfoView"}`；`{"ok":1,"x":220,"y":900,"hit":"UIButton"}`（旧 EXP290 handler 仅返回命中类，不会触发 cell didSelect；EXP291 已补 `tableView:didSelectRowAtIndexPath:` 派发，待重启后复测）
- `/swipe`：`{"ok":1,"swipe":"200,600 -> 200,400"}`
- `/log`：成功返回 BHOverlay.log 尾行（含 `strip-skip`/`height row`）
- 自测结论：遥控器端口/scale/screenshot/tree/tap/swipe/log 全部真实通；**EXP291 tag291 的新进程数字待爸爸重启 App 后补**（当前进程 tag290，不能冒充）。

## ② 气泡恢复「接手时刚好版」
- 原始常量出处：
  - `BHVLocPanel.m:186-337` `bhv_makeGlass`：ultraThin α0.62 + 白渐变 0.30/0.10/0.20 + 反射带 0.28/0/0.14；边缘色散红 1.6α0.42 / 蓝 3.2α0.32 / 白 1.2α0.85。
  - `glassui/Tweak.xm:31-137` `BHGlassCard` 同三层；`glassui/Tweak.xm:210-228` `BHSweep` 白 0→0.16→0。
  - 图3 实测量测（1320px/3x）：`29岁·176cm·70kg·其他` 文字框约 429×34px=143×11.5pt；`29岁`/胶囊为浅蓝灰圆角、点分隔带空格、字距舒展。
- 已恢复常量：`SW289MakeCapsule` 字体 **11pt Regular**、字色 **white 0.55**、高 **15**、圆角 **4**、左右 padding **7/7**、底 **R243/G246/B255**、文本用 **`" · "`（空格点空格）**；列表与主页共用。
- 玻璃/扫光：helper 内 `BHVLocMakeGlass(4)` + `BHVLocApplyEdgeFringe` + `SW284Sweep(cap)`；`g285GlassSkin/g285GlassMiss/g285Sweep` 进 summary。
- 当前 EXP290 实测（修前基线）：row0 capsule `{{87,33.67},{152,14}}`、文字无空格；图1/截图显示细描边小框。EXP291 改为 11/15/4/7+空格，待重启 tag291 后 `/tree` 复测。

## ③ 主页去宿主胶囊、原位覆盖
- `SWHomeRoleDraw` 新增 `SWHomeFindHostTag`：优先找 `_TtC5Blued25BDPersonInfoTagScrollView` / `_TtC5Blued19BDPersonInfoTagView`，命中后整组 `hidden=YES`；我们的 `tag=13003` 胶囊 frame 直接取宿主 tag frame 的 x/y（宽随文字），不再贴昵称右上。
- 模型：`sw_homeUpdate` 保存 `swHomeUser255`；`SWHomeRoleDraw` 读 `swHomeUser255`/`gInfoByUid266`/`gRoleByUid259`，并从宿主标签补年龄/身高/体重/身材，拼 `年龄岁 · 身高cm · 体重kg · 身材 · 属性`。
- 自己主页没有昵称/属性/宿主标签时不画；无属性时恢复 `swHomeHiddenHost` 并清掉旧胶囊。
- 旧 EXP290 主页问题实锤：图2 小框悬空在头像右上、宿主斜切标签仍在（见任务书 §0）；EXP291 通过隐藏宿主 tag + 取 tag frame 原位覆盖修，待真机/重启后 `/tree` 验证 `home-capsule` 与宿主 frame 差 ≤2pt。

## ④ 相册四层计数（EXP290 真机实际）
- EXP290 09:31:01 summary：`visible=12 cacheHit=3 fetchReq=4 fetchOk=4 fetchFail=0 empty=4 stripShow=0 stripSkip=9 thumbs=0 glassHit=7 glassMiss=0 sweep=7`
- `strip-skip no-room` 实例：`uid=81fd cellH=80 y=80 urls=4` → 后续 `cellH=146 y=104`、`height row base=80 add=66`；`uid=e135 cellH=144 y=103 urls=1` → `cellH=169 y=115`，证明行高与建条 bottom 不同源。
- EXP291：`g288NeedTotal` 更新/进页清空；no-room 记录 `y+64+2`；`SW284ContentBottom` 跳过自绘胶囊/玻璃；有 URL 必建条 + `SWLoadImageQ(u,224)`；summary 保留 `fetchFail/empty`。EXP291 新进程 summary 待重启后回写。

## ⑤ 细节对账表
| 细节 | 完整版证据 | 当前代码位置 | 丢失轮次 | EXP291 恢复 |
|---|---|---|---|---|
| 玻璃三层 | `BHVLocPanel.m:186-337`、`glassui/Tweak.xm:31-137` | `SW289MakeCapsule` 内 `BHVLocMakeGlass(4)` | EXP286 整行 → EXP287/288 收窄漏调 | 统一 helper 内恢复 |
| 高光扫过 | `glassui/Tweak.xm:210-228`；EXP287 summary `sweep=7→12` | `SW284Sweep(cap)` | EXP288 自绘胶囊漏调 | helper 内调用，`sweep` 计数 |
| 背板水 166×190/0.985/calm30 | `BHVLocPanel.m` `BHVLocMakeWaterView`；入口 §6 | 未改 `BHVLocPanel.m` | 无 | diff 不含该文件，冻结资产未动 |
| 点击波纹 26+i*6→148+i*34、radius10/strength14 | `BHVLocPanel.m` `BHVLocWaterRipple` | 未改 | 无 | 面板侧确认未动，不叠标签 |
| 边缘色散环 红1.6α0.42/蓝3.2α0.32/白1.2α0.85 | `BHVLocPanel.m` `bhv_applyEdgeFringe` | `SW289MakeCapsule` `BHVLocApplyEdgeFringe(glass,4)` | EXP288 收窄漏 | 已恢复 |
| glassHit/glassMiss/sweep | EXP287 `glassHit=7→12` | `g285GlassSkin/g285GlassMiss/g285Sweep` | EXP290 本轮数字只有旧 tag | helper 命中计数，summary 输出；新 tag 待重启 |
| 主页同风格 | `HushRolePlaceAtHomeNickRight` 证据、`BDPersonInfoTag*` | `SWHomeRoleDraw` + `SW289MakeCapsule` | 旧 `SWHomeRoleDraw` 只画灰底 UILabel | 宿主 tag 隐藏 + 原位 frame 覆盖 |

## ⑥ 证据
- `/screenshot` 当前身边页已保存；OCR 显示 `75岁·120cm·99kg·匀称·其他` 等胶囊文字，`/tree` 14 cells，row0 capsule 152×14 old style（EXP290），无 strip。
- EXP290 log summary 见 §④；`strip-skip no-room` 数字见 §④。
- 图3 旧风格目标：点数分隔带空格、舒展圆角、宽随文字；图2 主页小框悬空、宿主标签未去除；图1 列表细描边。
- `git diff --name-only exp290..exp291 -- BHVLocPanel.m BHVLocBar.m` 为空（水/波纹冻结资产未改）。

## 真机待验（TB-05 §2）
1. 重启 Blued 后 `/ping`/`/info` 显示 tag291、端口 8765；`/screenshot`/`/tree`/`/tap`/`/swipe`/`/log` 真实可用，tree 中胶囊/行高/相册条 frame 对账。
2. 列表+主页同一颗舒展胶囊：11pt/高15/圆角4/padding7+空格点分隔，玻璃三层+边缘色散+扫光可见，sweep>0。
3. 主页宿主 `BDPersonInfoTag*` 已隐藏，我们的胶囊 frame 与原宿主 frame x/y 差≤2pt，不飘不并存；自己主页不画。
4. 相册 stripShow>0，条 54×54/步进60/顶5/圆8/高64 在签名下方，下一用户顶开；无相册紧凑。
5. 昵称不丢、无幽灵、滚动复用不串不闪不崩；无痕、私聊/闪视频无回归。

## 已知未修净 / 风险
- **未真机确认，不报修好**；EXP291 新进程 tag291 的 live 自测/四层计数要爸爸重启 App 后补，当前 8765 服务仍是 EXP290 进程（tag290）。
- 主页 host tag 类名若有版本差异，`SWHomeFindHostTag` 回退到 `BDPersonInfoTagView`；若真机 home 不生效，看 `home-capsule` 日志 `host=nick` 即表示未命中。
- 胶囊固定 11pt/15/7；若图3实际更宽，按 `/tree` 实测微调，不再凭感觉。
- `SW289MakeCapsule` 每次创建玻璃层，主页 layout 重复调用可能重复建；已通过 tag13003 删除旧胶囊，后续若掉帧可改为复用视图。

## 真机结论（爸爸反馈后主线程回写）
待爸爸真机终验。

## 下一轮建议（只建议，等主线程任务书）
- 重启 App 后先 `/tree` 取 `home-capsule`/`inline-capsule` frame；主页若 `host=nick` 表示 `SWHomeFindHostTag` 未命中，按实际类名补。
- 相册 `stripShow` 若仍 0，按 summary `fetchOk/empty/cacheHit/no-room` 定层。
