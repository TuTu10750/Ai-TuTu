# BluedHush 液态玻璃 UI 改造 · 交接文档（glassui 独立插件）
时间 2026-12-23 21:50。分支 `handoff-2026-12-23`。新会话先读本文件即可接着干。

## 0 一句话现状
独立插件 **BluedGlassUI** 迭代到 **v0.8**（每行=液态玻璃卡）。面板液态效果用户已认可“对”；标签玻璃已生效；行卡玻璃 v0.8 首上，待真机截图确认；整页压玻璃=白屏已弃。**所有效果参数以本文与 `EXP283/SPEC.md` 三件源码实数为准，一字不改。**

## 1 工程
- 独立 Theos 工程（先独立对原生调，后并入总插件）：`projects/bluedhush/glassui/`
- 文件：`Makefile` / `control` / `BluedGlassUI.plist` / `Tweak.xm`（单文件实现一切）
- Makefile：`TWEAK_NAME=BluedGlassUI`，`-fobjc-arc`，FRAMEWORKS `UIKit QuartzCore CoreGraphics Foundation`，TARGET iphone:clang，ARCHS arm64 arm64e
- plist Filter（关键）：`Bundles = com.danlan.xiaolan, com.danlan.xiaolanLL, com.bluecity.blued`

## 2 构建 / 部署（照抄）
- 构建机：Altare 沙箱 `sg-sgp08.altare.global:32641`（root），用 `sh /var/minis/skills/altare-run/scripts/altare-run.sh "<cmd>"`
- 构建：
```
cd /root/Ai-TuTu && git fetch -q origin handoff-2026-12-23 && git checkout origin/handoff-2026-12-23 -- projects/bluedhush/glassui
cd projects/bluedhush/glassui && export THEOS=/root/theos && rm -rf .theos && make package MODULESFLAGS= ARCHS=arm64 DEBUG=0 FINALPACKAGE=1
# 产物 .theos/obj/arm64/BluedGlassUI.dylib
```
- 部署：`scp -O -P 32641 root@sg-sgp08.altare.global:/root/Ai-TuTu/projects/bluedhush/glassui/.theos/obj/arm64/BluedGlassUI.dylib  <挂载>/Tweaks/HushC/BluedGlassUI.dylib`
- ⚠ **挂载 UUID 每次重挂会变**：`ls /var/minis/mounts/` 找当前挂载根（本次为 `0B286C17-1EAF-4149-9515-7F525B60CB30`），不要写死旧 UUID。
- ⚠ **必须先确认编译成功再 scp**（`test -f dylib && echo BUILD_OK`），否则会把旧 dylib 当新版部署（已踩坑）。
- ⚠ 改完源码要确认**真进了编译**：`strings .theos/obj/arm64/BluedGlassUI.dylib | grep '<日志关键字>'`（已踩：改了没进编译白跑）。

## 3 Tweak.xm 结构（单文件）
- `GFLog` 写 `Documents/glassui.log`（App 容器，便于远程看）
- `BHGlassCard(radius)`：三层降级玻璃 = blur(ultraThinMaterialLight) α0.62 + 白渐变 tint(0.30/0.10/0.20, start(0,0)→end(0.75,1)) + 反射(0.28/0/0.14, (0,0)→(1,1)) + **红1.6/蓝3.2/白1.2 三环**
- `BHWaterView`：heightfield **GW166×GH190** 双缓冲、阻尼 **0.985**、`shade=(L-R)*1.5+(U-D)*2.1`、白高光 alpha=min(165,shade*125)/灰120 alpha=min(52,-shade*46)、**calm30 停**、`disturbAt:radius:strength:` 比例映射
- `BHRipple(card,water,pt,rings)`：白环 **26+i*6→148+i*34**、**0.72+i*0.12s**、delay i*0.06、border3 白.95、阴影 white .32/.55/3/(0,1)、alpha .95-i*.12→0；扰动 r10 s14 + (p.x-26,p.y-18) r8 s6
- `BHSweep(card,radius)`：高光条 0.5 卡宽、0.5s 线性、白 0→.16→0、**必须套 clip**（clip 圆角=卡圆角+continuous+clipsToBounds）
- `BHGlassSwitch 54×32`：轨白.28/border1.4 white.45a.42/内环1.2 white.95/旋钮白.97 shadow(.25/.22/4/(0,2))；拨动 spring .30 d.66 v.6；`UIImpactFeedback light`
- `BHGlassPanel`：面板 **332×300**；进场 spring .42 d.88 v.25 + sweep；出场 .35 easeIn scale.94 alpha0；点空白=3环、开关/完成=4环；手势 `cancelsTouchesInView=NO`
- `BHUIEntryBall`：右侧「UI」球（蓝边、玻璃），点开面板
- 身边页标签：`BHSwizzle` hook `BDNearbyListPublicUserInfoView.layoutSubviews` → `BHSkinInfo` **DFS 全层**找灰胶囊(高10–22、黑5%底) → `BHSkinCapsule` 刷玻璃（蓝 .62/.74/.95 a.55 + 白高光 + 白边1.2）
- 行卡：`BHPageSwizzle` hook `BDNearbyListTableViewCell.layoutSubviews` → `BHTintCard` **每行一张浅蓝玻璃卡**（.72/.80/.95 a.45 + 白高光 + 白边 + 阴影，r18，inset 10/8），点行 4 环
- ctor 日志仍写 `v0.7.0`（没随版本改，别以它判断版本）

## 4 已验证 / 当前状态
- ✅ 面板液态（水体/三层/三环/水波/扫光/开关）：用户认可“效果对”
- ✅ 标签玻璃：已生效（v0.6 蓝玻璃）
- ◻ 行卡玻璃：v0.8 首上（浅蓝玻璃卡+白高光+白边+阴影+点行水波），**待用户真机截图确认**（颜色深淡/圆角/缝隙）
- ✗ 整页压玻璃：白屏（白上白），已弃；全页假水膜：太假，已弃

## 5 关键踩坑（务必看）
1. **宿主是白底**：玻璃叠白 = 白屏/隐形。整页不能压玻璃；只能逐部件上，且玻璃要有**可见 tint(浅蓝)** 或给深色底。
2. 不要整页清底 + 转白字（会导致深色文字看不见、整页发白）。
3. filter 必须含 `com.danlan.xiaolanLL`（LiveContainer 测试包名），否则插件不加载。
4. 编译失败时 scp 会部署旧 dylib → **先 BUILD_OK 再传**。
5. 源码改动要 `strings` 校验日志串确认进了编译。
6. WebView 预览塞实时水体/多层 blur 会**卡死**；预览只做静态/轻量。
7. reduceMotion **不门控**效果（只 log）。
8. 挂载 UUID 每次变。
9. LiveContainer 内录屏是正常的（非防录），但发给 Minis 建议用**普通截图**（录屏抽帧发灰、看不清）。

## 6 测试链路
- 测试 App：`com.danlan.xiaolanLL`；注入目录 `Tweaks/HushC/`（放 `BluedGlassUI.dylib` + `BluedGlassUI.plist`）
- 纯原生测试：把 `BluedHush.dylib`、`libFLEX.dylib` 改名 `.disabled`
- 日志：`Data/Application/40E6820E-3246-4EAD-B001-13FEFC69CF89/Documents/glassui.log`
- 关键日志：`ctor` / `swizzled info layout` / `swizzled cell layout` / `info scan visited skinned` / `skinned capsule` / `row card glass` / `page overlay off` / `ball added`

## 7 下一步 / 待办
1. 等用户发**身边页截图**，按截图确认行卡玻璃（颜色深浅/圆角/缝隙）并微调
2. **顶栏 / 底部 Tab 也玻璃化**（同样：白底需浅蓝 tint，避免白屏）
3. 三块统一：列表(白底→浅蓝玻璃卡)、主页(照片底→可真玻璃)、私聊(紫字保留)
4. 效果参数严格按 `EXP283/SPEC.md` 三件，一字不改
5. 用户流程：**先可交互预览→用户定版→附图逐字转录→落代码→真机 A/B→坏关开关不回滚整包**
6. 会话轮数铁律：80 轮收尾 / 90 冻结功能 / 95 轮前推送交接
7. 收口后并入总插件（BluedHush）

## 8 相关文档（同分支 handoff-2026-12-23）
- `docs/EXP283/SPEC.md`（三块结构 + FLEX 实测 + 样式配置）
- `docs/EXP283/LIQUID-GLASS-BRIEF.md`（全 App 玻璃需求）
- `docs/EXP283/STYLE-BASE-VIRTUAL-PANEL.md`（虚拟面板 token + 组件 + 点击效果实数）
- `docs/EXP283/APP-SCREENS.md`（441 页面清单）
- `docs/EXP283/IMPL-PLAN.md`（实施计划 + 标签玻璃化）
- 本文件 `docs/EXP283/HANDOFF-glassui-2026-12-23.md`

## 9 当前产物
- v0.8 dylib sha256 `c8c65d4f0a33e0ece2c75e144a7239b8801b4791734d7c144249ecdbf988ca2c`（88KB 级别，已部署 Tweaks/HushC）
- 源码已在分支 `handoff-2026-12-23`（projects/bluedhush/glassui）
