# EXP283 实施计划（已批准开工）
日期 2026-12-23。本版**只做「身边页」+ 两个球**。效果以实机为准，HTML 预览不作标准。

## 目标
1. **身边页**：浅色「全液态玻璃」改造。**插件层实现，绝不动宿主原生控件**。
   - 复用面板原班代码：`bhv_makeGlass(radius)`、`BHVWaterView`(水波 rippleAt/splashAt)、`BHVGlassSwitch`，尺寸/颜色常量照抄。
   - 封装为公共 `BHGlassKit`（玻璃/水波/开关/按压）。
2. **新增「UI」分流球**：独立悬浮球，标题“UI”，点开进入 UI/玻璃风格控制（先占位面板，后续接样式配置）。
3. **功能球命名**：功能球标题 = **当前生效面板名**（虚拟定位生效→“虚拟定位/定位”；追踪→“追踪”）。哪个面板生效就叫什么。

## 复用地基（严格 1:1，不重写）
- 玻璃：`bhv_makeGlass`（UIGlassEffect→blur→渐变反光三级降级；圆角38；白内高光；蓝红细边；深蓝柔和阴影）
- 水波：`BHVWaterView`（白环 26→148 三段 + 灰影 + 高度场水光）
- 开关：`BHVGlassSwitch`（轨道白.28 / 旋钮白.97 / spring 0.66）
- 按压：scale0.94 / alpha0.86 / spring

## 落地文件
- 新增 `BHGlassKit.{h,m}`：公共玻璃/水波/开关/按压。
- 改 `BHOverlay.m`：`BHCategoryBall` 增加 `UI` 球；功能球标题随生效面板命名。
- 身边页玻璃：**插件浮层**（overlay），叠加玻璃行卡/标签/顶栏/底栏，不改宿主 cell。

## 验证
1. 编译 dylib → sha 核对 → 覆盖 `Tweaks/HushC/BluedHush.dylib` → 用户在 LiveContainer 重启测。
2. 只验收身边页；其它页下一版。
3. **效果以实机为准**。

## 风险
- 宿主旧 SDK，真玻璃会渲染发白 → 沿用 clear→blur→渐变 三级降级（面板已验证可行）。
- 多个悬浮球防重叠：沿用现有 tick 物理避让逻辑。
