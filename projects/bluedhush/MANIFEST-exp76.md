# EXP76 manifest
Visitor top VIP cards unlock (经常看你16人/互相看过56人, badge may stay) + bottom mask source cut.
- BDPrivilegeService +canGotoSecondLevelViewWithPid: (B@:q) -> YES when no_visitor_ad/privilege_all/local_svip (orig imp 0x11c4a0 switch_local_vip -> 1)
- BDPrivilegeService +needToBuyPrivilege:sender: (v@:q@) intercepted, no buy UI
- BDVisitBottomView initWithFrame: -> nil when no_visitor_ad (orig imp 0x13aed4); layout/didMove hide backup. Dump frame(0,642,440,314) hidden=0.
- WKCompositingView 410x112 chart untouched. EXP73-75 mask/blur/chain kept.
Trio deb 788788 sha256 98e0bd408c75eb39c180a5e7b1e40de05280535f930b7b84ea676cc363267bfa / dylib 939888 sha256 0e9d184409bf51ff88de9aa35203be2ece4c235a844bbc6b41a34028b859bcb0 / plist 76 sha256 8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5
Tag 076ALBUMCITY76=8, 75=0. Build: make package FINALPACKAGE=1 ARCHS=arm64 ADDITIONAL_*FLAGS=-fno-modules
Files: BHChatLiveFix.m + 7 tag-bump (BHCityRemove.m Tweak.xm BHSecret.m BHVLocBar.m BHVLocPanel.m BHTarget.m BHVirtualLocation.m)
