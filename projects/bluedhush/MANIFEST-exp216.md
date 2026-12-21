# EXP216 (076ALBUMCITY216) 属性 chip: 克隆宿主 pill 样式 + 与动态数避让
- 原版证据(OriginalHush 字符串): `role` / `roleLab` / `roleSpacingConstraintWidth` / `RoleRaw`; hooo 日志: `[ProfileIntel] 附近列表 layoutSubviews 已挂（角色/徽章随布局重摆）` -> 原版=自建 roleLab + 约束、随布局重摆(不是宿主原生自绘)。
- 215 真机: chip 出现但重叠/不对齐。
- 216: ①字体/高度/圆角/底色全部克隆宿主信息 pill(KG 那颗); ②x=KG 右缘+6, y=该 pill 的 y; ③若与 "N条动态" pill 重叠, 把动态 pill 右移 chip 宽度(角色/徽章重摆); ④日志 v216 attr-chip x/y/w/h/font/pillH + dyn-pill shift。
