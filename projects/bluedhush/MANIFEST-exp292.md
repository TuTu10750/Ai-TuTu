# MANIFEST EXP292

- 分支：`exp292-liquid-tag-remote-selfloop`
- 代码：`f7ddf7c6`
- 三件套（已部署 `546CB868-.../Tweaks/HushC`，旧 `f752aa03` 备份在 `BACKUP_before_EXP292_f752aa03.dylib`）：
  - `BluedHush.dylib` 2,625,144 B，SHA256 `70b94a239fe79a5769596ee63f81bea510f529e24b80c6509a73e09d05586594`
  - `BluedHush.deb` 1,246,450 B，SHA256 `d4534c76601043d5cdafbe294f84e88a3d221a2617f11c694dc462e67833d1ff`
  - `BluedHush.plist` 76 B，SHA256 `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- 构建：`make package -j1 ARCHS=arm64 _THEOS_DARWIN_CAN_USE_MODULES=0`，Theos `/root/theos`，iOS SDK iPhoneOS16.5；dylib 内最高 tag `076ALBUMCITY292`。
- 设备遥测：当前运行进程仍 tag291，部署文件 tag292；详见 `EXP292-result.md` §2。
