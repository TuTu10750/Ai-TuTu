# EXP184 (076ALBUMCITY184) 相册第一时间+标签收紧
- 基线 albumcity183 591641ab。
- 后台逐个取图主线: 确认 SW171ProactiveVisible 在 1s 定时器+进页触发；182 SW165PhotowallFetch(base+Authorization 直构 photowall)为实际取图路径; 嗅探仅辅助。负缓存 300/{f,t,u} 保留。
- 标签收紧(最小实验,开关 BHSwitch_184_tag_tight 默认开): SW184TightenTrailing 同行隐藏末尾分隔细线(|/·/空白/宽度<=2 divider, 且 x>信息条右缘), chip 同行紧贴 bestR 右端。原版数值未挖出=实验,未写死为原版值。
- 未动: 白块定版/header/bd_statusBar_H/contentInset/行高口径(80/+88/+64)。
