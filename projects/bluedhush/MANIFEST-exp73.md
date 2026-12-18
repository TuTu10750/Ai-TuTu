# EXP73 manifest
Base: albumcity72 ec0a62532ba19b5288b24331fae818cab076ef0a
Changes:
- BHChatLiveFix.m: home status guide hide-only (no collapse/superview hide) to fill blue gap + restore follow/fans; visitor unlock p_needToBuyVip->NO, BDUserVisitorCell setShowBlur/showBlur->NO, mask image (440x314) + vip footer removal. Gate BHSwitch_no_visitor_ad.
- Tag bump 076ALBUMCITY72->73 in BHCityRemove.m BHSecret.m BHTarget.m BHVLocBar.m BHVLocPanel.m BHVirtualLocation.m Tweak.xm
Build: ARCHS=arm64 ADDITIONAL_*FLAGS=-fno-modules make package FINALPACKAGE=1
Trio: deb 787288 sha256 1258f16c2ac4aa4d71fdf91271983e9f9e537a5614fc29b2c5e7db3e18552013; dylib 923336 sha256 0cf493e8a9fc9256c488b761ed8d77c2d961159c1b19ffdd8b44809c9c5e0785 Mach-O arm64; plist 76 sha256 8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5
strings tag73=8 tag72=0. Awaiting device.
