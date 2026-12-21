# EXP195 (076ALBUMCITY195)
- 194真机: v194 album-api 无任何日志 -> 取图函数未被调用(proactive 未触达); 且 cellH=80 stripY=92 -> 条永远无空间(191 行高不干预与条绘制冲突) -> 相册不出图。
- 195: ①行高: 缓存真有图 +72 预留(条才有空间), 无图行 80 紧凑(不预留不空白) ②cell 装饰处每行无图即调用 SW194FetchAlbum(宿主详情接口) ③proactive 入口日志 v195 proactive enter vc/win 确认是否在跑 ④保留表情隐藏器(含中文/数字不隐藏)。
- 待真机: v195 proactive enter / v195 rowHeight +72 / v194 album-api urls=N。
