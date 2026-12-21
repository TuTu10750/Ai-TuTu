# EXP221 (076ALBUMCITY221) 属性内联改到"宿主排版之后"
- 220 真机: 表情已修复; 属性仍未出现(未提供日志)。
- 判断: decorate 里写入的文本会被宿主 layout 阶段改回原样(我们写早了)。
- 221: 在 sw_cellLayout(orig 之后) 再做一次内联追加: 找信息行 KG 那颗 Label(否则最右), text = 原文本 + " " + attr; 存 sw218orig 供复用还原; 日志 v221 layout-inline / layout-no-anchor。
