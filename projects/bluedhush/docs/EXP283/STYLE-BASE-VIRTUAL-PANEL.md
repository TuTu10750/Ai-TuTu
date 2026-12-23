# 风格底子 = 虚拟面板（Glass）样式 token
来源：自家 `BHVLocPanel.m` 实测实现（我们已上线的玻璃面板）。Muse 沿用这套“底子”，再铺到全 App。

## 玻璃材质（bhv_makeGlass）
- 首选：`UIGlassEffect`（style clear）。
- 兜底1：`UIBlurEffectStyleSystemUltraThinMaterialLight`。
- 兜底2（渐变反光）：叠三层白
  - 主体渐变：白 α0.30 / 0.10 / 0.20
  - 反光层：白 α0.28 / 0.00 / 0.14
  - tint：白 α0.20；整体 alpha 0.62
- 圆角：`radius`（卡片用 38）。

## 卡片（GlassCard）
- cornerRadius 38
- shadow：颜色 RGB(0.06,0.12,0.27)，opacity 0.42，offset (0,22)，radius 44

## 分段控件 / 地图 / 按钮
- 分段容器：白 α0.34，r18，border 白 α0.55 w1.0；指示器 白 α0.82 r14
- 地图：r26
- 主按钮：白 α0.92，r20，阴影 黑 α0.22 offset(0,6) radius9；文字 白0.14
- 确认按钮：白 α0.42，r23，border 白 α0.45 w1.5
- 图标按钮：白 α0.22，r17，border 白 α0.85 w1.0
- 开关轨道：白 α0.28，r=半高，border 白0.45α0.42 w1.4；旋钮 白 α0.97，border 白 α0.95；旋钮渐变 白1.0/0.8/0.8

## 高光/阴影细节
- 高光棱边 ring：白 α0.85 w1.2（警示态红 RGBA(1,0.43,0.43,0.42) w1.6；信息态蓝 RGBA(0.43,0.75,1,0.32) w3.2）
- 文字阴影：白，opacity 0.9，radius 6，offset(0,1)

## 设计原则
- 一切“半透明白 + 模糊 + 高光边 + 深蓝柔和阴影 + 大圆角”。
- 字号/对比度在玻璃上要够清（浅底用深字，深/图底用白字 α0.85+）。
