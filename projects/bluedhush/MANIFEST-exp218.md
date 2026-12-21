# EXP218 (076ALBUMCITY218) 属性走"同图层内联"
- 用户观察: 原版属性像"同一个图层"(不是浮层)。原版符号 roleLab/roleSpacingConstraintWidth 也说明它是把 role 放进同一容器并按约束排。
- 217 仍然是浮动 chip -> 必然和宿主布局错位/重叠。
- 218: 直接把属性文本追加到宿主信息行(含 CM 且含 KG 的那个 UILabel)的末尾: `44 178CM 92KG 微壮 0.5` -> 由宿主自己排版, 天然同层、零重叠、字号与原生一致。
  * 存 sw218orig, prepareForReuse 还原, 防复用串位。
  * 不再画任何 chip。
