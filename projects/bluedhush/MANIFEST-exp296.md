# MANIFEST EXP296

- 分支：`exp296-home-align-switch`
- 代码：`a8b40cf2`
- 三件套（部署 `22B880BD-4BDE-4799-B5E9-78F4C8F502A9/Tweaks/HushC`，旧 tag295 `1d0213e7` 备份在 `BACKUP_before_EXP296_1d0213e7.dylib`）：
  - `BluedHush.dylib` 2,642,368 B，SHA256 `001c09a3c78c1cd8a65917f7ae5851f8bb3f85d8eb5f9e4ba8e2f8e7137fdd1c`
  - `BluedHush.deb` 1,249,078 B，SHA256 `7c97873642c6bbd1dc6d7cc0c5dab740736c294f7a32999b061ca0a4f4cb171d`
  - `BluedHush.plist` 76 B，SHA256 `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- 构建：`make package -j1 ARCHS=arm64 _THEOS_DARWIN_CAN_USE_MODULES=0`，Theos `/root/theos`，iOS SDK iPhoneOS16.5；dylib 内最高 tag `076ALBUMCITY296`。
- 设备遥测：当前进程 tag295，tag296 文件已上盘；四项裁定见 `EXP296-result.md`。
