# EXP222 (076ALBUMCITY222) 属性 label 并排放进 KG 的同一父容器
- 221 日志实锤: v220 attr-branch 命中、inline-attr KG -> KG 其他 写入成功 -> 但界面看不到: 因为宿主 "KG" 是独立的窄单位标签, 文本被截断/压没。
- 222: 不再改写宿主文本; 在 KG 的同一父容器里并排创建我们的 label(tag12902), frame=(KG.maxX+4, KG.y-2, 文本宽+12, KG高+4), 字体/颜色克隆 KG; 每次 layout 更新(=随布局重摆)。
- 日志 v222 chip-in-container x/y/w/h/font。
