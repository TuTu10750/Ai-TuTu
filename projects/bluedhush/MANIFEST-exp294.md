# MANIFEST EXP294

- 分支：`exp294-crash-recovery-home`
- 代码：`37c48d66`
- 三件套（已部署 `546CB868-.../Tweaks/HushC`，旧 `516314cd` 备份在 `BACKUP_before_EXP294_516314cd.dylib`）：
  - `BluedHush.dylib` 2,642,560 B，SHA256 `d5e8c66cd73354fb71267d68160cfe639b266feeeef087722f9e8bd9717408a3`
  - `BluedHush.deb` 1,246,630 B，SHA256 `3fa71191bf698fd32a0fdd367d49233753e85beb3bf003d74cc25cd6884879ac`
  - `BluedHush.plist` 76 B，SHA256 `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- 构建：`make package -j1 ARCHS=arm64 _THEOS_DARWIN_CAN_USE_MODULES=0`，Theos `/root/theos`，iOS SDK iPhoneOS16.5；dylib 内最高 tag `076ALBUMCITY294`。
- 设备遥测：当前运行进程 tag293，tag294 文件已在盘上；详见 `EXP294-result.md` §1/§3。旧 `516314cd` 只作身份对照，未回滚。
