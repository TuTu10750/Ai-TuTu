# EXP138 (076ALBUMCITY138)
- Base: EXP137; 只改 BHSpyWatch.m
- 两个改动:
  1) 浮窗进主页时自动收面板: 点浮窗标题「名字 ›」→ 关浮窗 + 收起面板 + 进主页。新增 hook BDNearbyBViewController viewWillDisappear → SWPanelHideKeepWanted(离开身边页收面板); viewWillAppear → 若之前开着(gPanelWanted)则恢复面板。真正实现"进主页收面板, 回身边页才开面板"。
  2) 位置显示清洗: 根因=资料 `_location` 本身就是距离串("17.92 km")或地名("广东 深圳")，`_ip_location`=IP位置("上海"). 之前混了身边距离"d:19.74"与资料"loc:..."两个来源→乱。现统一用资料单源, 归一成 human 串: 距离→"17.92km 上海"; 地名→"广东 深圳 亚洲 日本"; 事件描述改 `位置:17.92km 上海`(不再 d:/loc: 箭头)。token 用 km 保留1位+ip 去重。
- 位置频率: 不可见按访问间隔拉资料; 在线/改名仍实时(身边/主页一看到就记)。
- Build 成功 tag138=1/137=0
- Trio: deb 880942 sha 6cbc78df…82cdc | dylib 1243176 sha 4eb348a8…fe7a1 | plist 76
- 待真机: 浮窗点名字进主页面板自动收起, 返回身边页面板恢复; 位置记录显示"位置:X.XXkm IP位置"清晰不串; 旧功能无回归
