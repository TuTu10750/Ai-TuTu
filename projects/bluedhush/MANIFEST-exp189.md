# EXP189 (076ALBUMCITY189)
- 基线 albumcity188 6445aecc。
- 回收误预留: 188 declared预判命中大量无图用户->纯空白。189: declared预留改为独立开关 BHSwitch_189_declared_reserve 默认关; 行高只认 hasPics(缓存真有图)+72。无图行紧凑, 取图空/失败/负缓存不预留。
- 标签内联: 00:32图见身材(成熟稳重等)/属性在独立小标签行。189 inline模式把信息行附近同行小标签(≤6字 CJK/纯数字, 排除cm/kg/条动态/签名类)并入信息行文本 /值, 并隐藏这些小标签(复用还原); 日志 v189 inline-merge text hid.
- 未动白块/header/delegate P0/session复用/限流.
