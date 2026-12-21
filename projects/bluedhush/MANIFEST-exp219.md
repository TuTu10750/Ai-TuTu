# EXP219 (076ALBUMCITY219) 内联锚点=KG Label + 恢复表情隐藏(带CJK护栏)
- 218 真机: 属性没出现, 表情标签回来了。
- 原因1: 宿主信息行是多个小 Label(43 | 180 | CM | 86 | KG), 没有"同时含CM和KG"的单个 Label -> 218 的嗅探条件不成立。
- 原因2: 207 曾把 SWHideEmojiPills 整体停用 -> 表情 pill 重现。
- 219: ①内联锚点改为"文本含KG的那颗 Label"(没有则取信息行最右 Label), 追加 " 属性"; ②恢复 SWHideEmojiPills(保留 CJK/数字不隐藏的护栏, 只藏纯图片表情)。
