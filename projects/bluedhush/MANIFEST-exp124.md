# EXP124 MANIFEST (076ALBUMCITY124)

基线 albumcity123 a473933d。只动 BHChatLiveFix.m、BHWhite109Fix.m（tag），爸爸核心文件/定位/相册/痒了么/白块定版段未动。

1. 宿主「设置动态+筛选」图标源头去除：BDNearbyTopFixAtTheMomentView_V2 setHidden: 强制 YES、layout/didMove 隐藏兜底，BDNearbyTopFixView isAtTheMomentState_show_V2 门控返 NO；开关 BHSwitch_no_dating_banner（与扫藏同 key）。
2. 来访快照改 plist 手工序列化：UserVisitorData 无 encodeWithCoder:，旧 NSKeyedArchiver 每次失败（log a06ac5eb Code=4866）。runtime 导出 plist-safe ivar 存 Documents/BHVisitorSnap124.plist，恢复 KVC 重建；空状态视图（visitorNoDataView 等）源头隐藏。

三件套 deb 838952B sha256 a5fdf1dd…、dylib 1091808B sha256 8f3b13b8…、plist 76B，delivery_check 124 全过。沙盒提交 fe1d2398。
