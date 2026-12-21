# EXP192 (076ALBUMCITY192)
- 基线 albumcity191。
- 191真机: 间距正常, 但身材/属性标签没了、属性错位。
- 根因(对照原版): 我们两段装饰把宿主原生标签删了: ①SWHideEmojiPills 把<=4字非meaningful(肉壮/偏胖/匀称/其他)当emoji隐藏 ②SW184TightenTrailing 误藏同行小标签。原版=同一条内联分段(42/ 174CM/ 80KG/肉壮/ 0.5)。
- 192: 两个函数入口直接return停用, 保留宿主原生标签渲染(不改文本/不隐藏)。
- 相册: 191 skip-strip no-room 保留(放不下才画); 相册未加载待日志四层。
