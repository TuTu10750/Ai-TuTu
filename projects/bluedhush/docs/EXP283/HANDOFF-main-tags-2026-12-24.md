# BluedHush 标签(属性/签名/卡片) 交接文档 — 主插件（2026-12-24）

> 新会话先读本文件 + EXP283/SPEC.md + 本仓 handoff-2026-12-23 分支。

## 1. 当前产物
- 主插件工程：`projects/bluedhush/`（TWEAK_NAME=BluedHush，Theos）
- 关键源文件：`BHSpyWatch.m`（标签/主页/私聊/玻璃逻辑都在此）
- 最近构建：v299，dylib sha `b6115f3d…`（1,393,xxx B）
- 部署：`<挂载>/Tweaks/HushC/BluedHush.dylib`（+ BluedHush.plist）
- 挂载 UUID 会变，用 `ls /var/minis/mounts/` 找最新；当前 `0B286C17-1EAF-4149-9515-7F525B60CB30`
- 构建机：`sg-sgp08.altare.global:32641`（altare-run 技能）
- 源码已推：分支 `handoff-2026-12-23`，`projects/bluedhush/BHSpyWatch.m`

## 2. 构建/部署命令
```
cd /root/Ai-TuTu/projects/bluedhush
export THEOS=/root/theos
rm -rf .theos
make package MODULESFLAGS= ARCHS=arm64 DEBUG=0 FINALPACKAGE=1
# 产物 .theos/obj/arm64/BluedHush.dylib
scp -O -P 32641 root@sg-sgp08.altare.global:.../.theos/obj/arm64/BluedHush.dylib <挂载>/Tweaks/HushC/BluedHush.dylib
```
坑：构建日志里 `.Td error opening` 是并发无害警告；务必确认 dylib 生成再部署；改源码后可用 `grep` 在源码确认改动真存在（曾出现以为改了没编进去）。

## 3. 已实现（列表）
- `SWDecorateCellInner` 内：**递归 DFS** 找信息胶囊容器（黑5%底、高≈15），**整颗 hidden=YES**，用**自绘一整条胶囊**显示：按 x 序 `年龄岁 · 身高cm · 体重kg · 身材 · 属性`。
- 胶囊样式：白系玻璃（背景 0.93/0.95/1 α.90）+ 圆角7 + 白边 + **竖向渐变(上白0.6→下0.12) 凹凸 + 白高光斜扫(2.4s 循环)**。
- 上屏时机：`prepareForReuse` 与 `didMoveToWindow` 里**只做隐藏宿主胶囊**（轻操作），`setUser` 里重绘；避免卡触摸。
- 列表“签名”样式：找 content 内最长非数字文字 label → 字体11+白高光阴影、无底。

## 4. 已实现（主页）
- `sw_homeLayout` 里：找 `PersonInfoTagScrollView`（类名匹配）→ 取**同一水平带(±24)**的标签文字 → 白名单过滤（纯数字/身材词/在线·离线·活跃·分钟·小时·刚刚/km·公里/市·区·路·街·省）→ 隐藏这些 label + 小分隔图（**不藏容器/背景**）→ 用同一套玻璃胶囊重绘，末尾接属性。
- 定位/在线等**每次布局实时读宿主文字**（非死值）。
- 主页签名：找最长非数字 label，移到胶囊下一行，字体11+白高光无底。

## 5. 已实现（私聊）
- 顶部资料行三行：`角色·年龄` / `Hcm Wkg` / `时间`，紫色 #C13BFF、居中、加宽。
- 依赖 `gRoleByUid259`(属性缓存) 与 `gInfoByUid266`(年龄/身高/体重缓存)，均在列表 decorate 时写入。

## 6. 已知问题（下一会话优先修）
1. **启动仍短暂原生**：didMove/prepare 隐藏仍不够早；可在近页 `viewWillAppear/viewDidAppear` 对可见 cell 统一先隐藏胶囊。
2. **主页签名没显示**：当前“最长非数字 label”策略在主页可能选不到（或被宿主 hidden/被胶囊覆盖）；应改为：定位宿主签名 label（已知位置在信息行下一行），unhide + 移到胶囊下方 + 上色。
3. **位置/在线保密(隐藏)时气泡失效**：宿主把定位/在线 label 设为 hidden 或无文字 → 我们 whitelist 收不到、重铸为空/漏盖。需：检测 privacy 时用占位或读取其它字段，且确保**仍隐藏宿主原排**避免露出原生。
4. **列表签名没出现**：列表签名 label 可能被“隐藏宿主胶囊”误伤或识别不到；需在隐藏胶囊后单独保留/找签名。
5. **单用户卡片要液态化**：整张 cell 做玻璃卡（浅蓝玻璃+白高光+白边+圆角+扫光），参考 `glassui` 独立插件的 BHGlassCard/BHTintCard 做法（`projects/bluedhush/glassui/Tweak.xm`）。

## 7. 关键铁律
- 宿主白底：玻璃必须有可见 tint/边框/渐变，否则隐形或白屏；整页压玻璃会白屏（已弃）。
- 不改宿主控件本体/宽度约束；只 addSubview 覆盖 + 隐藏原 label。
- `layoutSubviews` 只改 frame/尺寸，禁止在里面 addSubview（会重入闪退）。
- reduceMotion 不门控效果。
- 每次真机 A/B；坏了修不整包回退。

## 8. 相关文档（handoff-2026-12-23）
- `docs/EXP283/SPEC.md`（三块结构+FLEX实测）
- `docs/EXP283/STYLE-BASE-VIRTUAL-PANEL.md`（虚拟面板玻璃/水波/开关 真实参数）
- `docs/EXP283/HANDOFF-glassui-2026-12-23.md`（独立玻璃 UI 插件）
- 本文件 `docs/EXP283/HANDOFF-main-tags-2026-12-24.md`
