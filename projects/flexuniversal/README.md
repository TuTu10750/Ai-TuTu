# FlexUniversal

通用 FLEX 球包装：注任意 App 自动出红球，点球 toggle 汉化 FLEX 界面，球可拖动。
复用 projects/flextest 的红球 + dlopen + FLEXI18N 汉化（363 条），剥宿主专属逻辑：
不认 bundleId（plist Filter 为 com.apple.UIKit）、不依赖宿主特有类、异常全吞。

- `FlexUniversal.m` constructor 延迟等 scene 就绪（重试约 60s + UISceneDidActivate 触发）建球；
  点球 dlopen 同目录 `libFLEX.dylib`（兜底 /Library/Application Support/FLEXLoader/），
  失败球变灰显示 ERR 并写 Documents/FlexUniversal.log，不静默。
- libFLEX.dylib 本体不重编不改动（基线 1,571,988 B，SHA256 ba7db9da…），
  编译前放 vendor/libFLEX.dylib，deb 打包时与包装同目录装入 DynamicLibraries。
- 编译：THEOS=~/theos make package FINALPACKAGE=1 ARCHS=arm64（Altare 沙盒已验通过）。
- 未真机确认。验收：注任意 App 出红球、点球出汉化 FLEX、再点关、拖动不卡宿主。

## 单文件版 FlexBall.dylib（LiveContainer 用）

爸爸要求两文件整合、LiveContainer 只认 dylib 不认 deb：`Makefile.single`
把 FLEX 上游源码（63a6f58，与 libFLEX 基线同版，沙盒 `~/flex-src` 175 个源文件）
与包装 `FlexUniversal.m` + `FLEXI18N.m` 一起静态编进单个 `FlexBall.dylib`，
无 libFLEX 外部依赖。`FlexUniversal.m` 已加判断：FLEXManager 类已在进程内
（单文件版）就跳过 dlopen；两件套版行为不变。
编译：`cp Makefile.single Makefile && THEOS=/root/theos make package FINALPACKAGE=1 ARCHS=arm64 ADDITIONAL_CFLAGS=-fno-modules ADDITIONAL_OBJCCFLAGS=-fno-modules`
产物 1,590,016 B，SHA256 8df4e762…，arm64，5 个 constructor，strings 无 Blued 限制。
交付 `your_files/flex-universal-single/`（FlexBall.dylib + 说明.txt）。未真机确认。
