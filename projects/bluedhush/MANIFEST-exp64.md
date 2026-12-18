# EXP64 manifest
tag 076ALBUMCITY64
- Panel: 278x334, grid 112x44 gap14x7, unified baselines (title y6, sub y25, numeric y22, value+unit right row y5, like baseline y9-11), monospaced digits, shadow container + thick material white0.30, card border contrast, press alpha feedback, ripple gray-under+white core, surf gray-edge+white band (visible on light bg, no blue, reduce-motion ungated)
- Launch: LaunchView showWaitingLogoView suppressed + removeWaitingLogoView/splashUseFinish at ctor (no_splash gate; evidence objc_meta LaunchView methods, original purify_splash_ad=开屏广告与启动图)
- Boot speed: essential installs dispatch_async (was 1.5s), probes deferred 5s, diagnostics 8s/12s, BHBoot timing logs
trio sha256: deb b77864b0e073c60fb1bd84131ee5c40697e151f66f53370a2be36726fda2dcae dylib 15b1297adf3c8ee74902707f71516b28e18cc3cd25b36006f2cec845c6bb74dc plist 8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5
