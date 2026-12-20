# EXP183 (076ALBUMCITY183) 紧急保宿主
- 基线 albumcity182 cde566c4。P0: delegate 嗅探原回调**先行原样调用**；嗅探仅对 photowall/profile/timeline 目标 URL 做有界拷贝(memcpy级, 2MB上限, 超限丢弃)，JSON解析/普查/落盘移出回调线程到串行队列；异常全兜底；orig 通过 class 链查找保证必调(修182 map miss 吞宿主回调)。
- 加 A/B 开关 BHSwitch_182_delegate_sniff(面板相册组「嗅探」默认开)；主动取图受 BHSwitch_163_album_fetch 独立门控。日志 v183 sniff hit/drop/pass。
- 白块回归点: 182 delegate 包装 map[key]未命中(宿主 delegate 实为子类/键不符)时未调 orig -> 宿主 URLSession 回调被吞 -> 卡加载/白块/刷新停滞。183 改 class 链查找+orig先行，恢复宿主回调。
