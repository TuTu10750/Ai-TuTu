# EXP187 (076ALBUMCITY187)
- 基线 albumcity186 ae76ff38。
- 吞标签根因(186): SWAnchorChip 把宿主整条信息行按" / "截断成 base -> 身材/角色后续分段被丢(l.text=base)。187: inline 模式不再截断、不 append、只移除旧浮chip, 保留宿主原生信息行(含身材/属性/数字)。
- 不出图自锁: 186 行高只认 g186StripOk(条真上过), 但条高需行高才建 -> 自锁不预留不出条。187 恢复 hasPics(有图即预留)。
- A/B: BHSwitch_186_inline_attr 关=宿主原排版(标签齐), 开=内联(标签齐)。
