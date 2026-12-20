# EXP186 (076ALBUMCITY186)
- 基线 albumcity185 72e18f55。
- 修1 间距误判: 行高 +72 只认 g186StripOk(条真上过的uid)，无图/未取到/负缓存/仅徽章一律原高; 上条后 add+refresh 一次; 日志 v186 strip-ok.
- 修2 标签: 原版参考图实锤 174cM/ 75KG/其他 同一行文本内 -> 开关 BHSwitch_186_inline_attr 默认开, 把属性并入信息行文本(/属性), 复用还原, 不再另画右浮chip.
- 未动: 白块定版/header/bd_statusBar_H/contentInset/delegate P0/宿主session复用.
