# MANIFEST EXP295

- 分支：`exp295-home-anchor-flex`
- 代码：`4766a139`
- 三件套（已部署 `546CB868-.../Tweaks/HushC`，旧 `d5e8c66...` 备份在 `BACKUP_before_EXP295_d5e8c66c.dylib`）：
  - `BluedHush.dylib` 2,642,264 B，SHA256 `c2fd8a922933845332a6445d4169eb2bff689125ba3b4abcc1e969be58913b0a`
  - `BluedHush.deb` 1,248,788 B，SHA256 `6f79892160043f4dfef6cc214c27ca130b6fa047ba52f12a1db93b4087b12024`
  - `BluedHush.plist` 76 B，SHA256 `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- 构建：`make package -j1 ARCHS=arm64 _THEOS_DARWIN_CAN_USE_MODULES=0`，Theos `/root/theos`，iOS SDK iPhoneOS16.5；dylib 内最高 tag `076ALBUMCITY295`。
- 设备遥测：当前进程 tag294；tag295 文件已在盘上，待 App 重启补三冷启与 home_hosts；详见 `EXP295-result.md` §1/§2。
