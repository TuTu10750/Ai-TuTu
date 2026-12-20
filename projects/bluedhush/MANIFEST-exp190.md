# EXP190 (076ALBUMCITY190)
- 基线 albumcity189 2a1c112e。
- 空白加重根因: 189 的开关 BHSwitch_189_declared_reserve 加进 BHAllKeys 后默认注册为 YES -> declared 预留实际默认开(声明≠有图) -> 空白更重。190 彻底移除 declared 判断, 行高只认 hasPics(缓存真有图)。
- 另加回收: decorate 有图后 4s 若仍无条(strip-ok 不在) -> 记 g190Reclaimed 并刷新该行 -> 行高回 80, 空白回收; 上条成功即移出。日志 v190 reclaim-reserve。
- 标签: 合并窗口从 信息行+34px 放宽到 +80px(宿主身材/属性在下一行小标签), 以便并入内联。
