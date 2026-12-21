# EXP217 (076ALBUMCITY217) 属性 chip 字号/尺寸按原版量测
- 216 真机: 仍重叠、字号偏小(日志 font=7 pillH=15 -> 克隆到了过小的 KG 子标签)。
- 量测(原版截图 OCR, 1320宽 1pt≈3px): 原版属性文字高 29~46px(≈10~15pt), 信息行文字 34~38px(≈12pt) -> 属性字号≈12pt, pill 高≈22pt。
- 217: font=12, pillH=22, corner=11, x=KG右缘+6, y=信息行中心对齐; 动态 pill 若重叠则右移到 chip 之后; 日志 v217 attr-chip x/y/w/h/font/refH + dyn-pill shift。
