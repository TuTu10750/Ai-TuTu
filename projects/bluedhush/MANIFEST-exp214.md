# EXP214 (076ALBUMCITY214) 属性标签: 恢复自绘(EXP130 历史可用做法)
- 用户提供的制作过程链: EXP127 探针->dump 出 `_role=str1` 为真字段; EXP128 只取 _role, 不动宿主标签, 自绘小标签贴信息行; EXP129 负值->其他, 正值原样; EXP130 修锚定。
- 40+ 轮后: 198 误判"宿主自绘"而停止画 chip -> 属性彻底消失(宿主其实把属性隐藏)。
- 214: ①去掉 198 的 early return, 恢复自绘 chip(tag12901, font12/secondaryLabel/7%底/corner); ②无身材 pill 时以信息行 KG 为锚 -> 属性落身材位对齐; ③日志 v214 attr-chip。
- SWAttrOf 保持 EXP128/129 逻辑(_role/role, 负值->其他)。
