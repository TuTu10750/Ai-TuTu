# EXP278 (076ALBUMCITY278) 2026-12-23
- 根因: layoutSubviews 里残留 EXP221/222 旧块(DFS+tag12902 chip) 与 decorate 的 roleLab 并存 → 位置错/时有时无/慢
- 改为: layout 只做轻量重定位(用 assoc swAnchorView253 + roleLab), 无 DFS/不建视图; attr 空则隐藏
