# MANIFEST EXP293

- 分支：`exp293-home-single-liquid-tag`
- 代码：`cc5ad794`
- 三件套（已部署 `546CB868-.../Tweaks/HushC`，旧 `70b94a23` 备份在 `BACKUP_before_EXP293_70b94a23.dylib`）：
  - `BluedHush.dylib` 2,642,488 B，SHA256 `ffd188ed6e34315c7212c1808543418dba008626e45f780f2270d963362a2237`
  - `BluedHush.deb` 1,247,658 B，SHA256 `bd850d853c3b2614b294d5bcca6728adc22da575454424df92f5e1e5837044c9`
  - `BluedHush.plist` 76 B，SHA256 `8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5`
- 构建：`make package -j1 ARCHS=arm64 _THEOS_DARWIN_CAN_USE_MODULES=0`，Theos `/root/theos`，iOS SDK iPhoneOS16.5；dylib 内最高 tag `076ALBUMCITY293`。
- 设备遥测：当前运行进程 tag292；EXP293 文件 tag293，待 App 重启后补 `/ping` 与主页四场景 tree。
