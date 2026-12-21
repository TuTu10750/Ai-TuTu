# EXP233 (076ALBUMCITY233) fix anchor never contentView (caused top-left 0,0)
# 232 log: mode=0 anchor=UITableViewCellContentView 0,0 -> body/emoji anchor was resolved to their superview==contentView, pinning roleLab at 0,0 (left-top).
# 233: body/emoji anchor use the label/image itself; if anchor resolves to contentView fallback to KG.
