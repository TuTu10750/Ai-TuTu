# EXP206 (076ALBUMCITY206) 修闪视频 + 拨开宿主隐藏的属性
- 闪视频坏(封面没了/点开一直加载): 我们的 SWHideEmojiPills 会把信息行内小 UIImageView(闪视频首帧封面)当表情 pill 隐藏 -> 206: 绝不隐藏任何 UIImageView。
- 属性: 宿主原生隐藏; 206 不再自绘, 改为在信息行(y20~70)里找到 hidden 且文本是 1/0/0.5/0.75/其他 的 UILabel -> hidden=NO, 让宿主渲染排版。日志 v206 attr-unhide。
- 行高不干预。
