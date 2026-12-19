# EXP144 (076ALBUMCITY144)
- Base: albumcity143；只改 `BHOverlay.m`（分类球分组）；`BHSpyWatch.m` 仅 SWTAG 143→144。
- 改动：把「截图」功能球从「相册」分类**移到「消息」分类**（同一个开关 `BHKeyScreenshotOff` = `BHSwitch_screenshot_off`）。
  - 消息组 items 追加：`@{ @"key": BHKeyScreenshotOff, @"short": @"截图" }`
  - 相册组删除原 `截图` 项（避免两处重复；如需相册也保留可回退）
- 效果：点「消息」分类球 → 看到 防撤 / 标签 / 截图 三个开关；截图开关=解除截图保护 + EXP143 聊天页空壳 BDSecurityView 遮罩修复（同一开关，默认开）。
- Build: `THEOS=/root/theos make package MODULESFLAGS= ARCHS=arm64 DEBUG=0 FINALPACKAGE=1 -j2` 成功；tag `076ALBUMCITY144`。
- Trio: deb 884202 sha `2d31ea32…` | dylib 1259672 sha `7a0d8ddc…` | plist 76 sha `8c97ffce…`。
- 待真机：消息分类球里出现「截图」功能球，点击切换生效；相册球不再重复出现截图。
