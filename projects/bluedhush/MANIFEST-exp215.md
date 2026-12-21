# EXP215 (076ALBUMCITY215) 属性 chip: decorate 当场绘制
- 214 真机: attr hit 有(_role=0/-1), 但无 v214 attr-chip 日志 -> chip 没画出来。
- 原因: decorate 里 EXP204 遗留块把 tag12901 的 chip 删掉; 只有 layout 里才画, 而 layout 可能不再触发(或先后次序抢掉)。
- 215: decorate 里(已 layoutIfNeeded) 直接调用 SWAnchorChip 按 EXP130 方式画 chip; 不再删除。
