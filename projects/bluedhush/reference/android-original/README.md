# 安卓原工程还原（「蓝」v4.0.1 / com.bood.hook）

本地原版资料库，不推任何公开仓库。2026-12-19 由 APK 反编译还原。

## 来源
- APK：蓝(端午节版).apk，11,856,981 B，sha256 `ef6de9277de69336cdbb8537b7670babc00b0e2c6add4061f037324cd24e6988`
- 模块盘点：`docs/模块解析.md`；类分组索引：`docs/模块索引.md`
- 排除清单：`EXCLUDED.md`（定位追踪组与去截屏方法未解、未落盘）

## 还原方法
- Altare 沙盒 jadx 1.5.1，per-dex（只解 classes.dex；classes2.dex 几乎全是
  kotlinx-coroutines 库，未解），堆上限 1.5G，逐顶层类 `--single-class`
  反编译自有包 `com.bood.hook`，第三方库不落源码。
- apktool 2.7.0 解资源/Manifest；只保留自有资源（图标、xposedscope 数组、
  app_name），库资源（约 1000 个文件）未入库，靠 Gradle 依赖还原。
- 工程骨架照 APK 内证据重建：Gradle 8.4 / AGP 8.1.4 / Kotlin 1.9.22 /
  Java 17，compileSdk 34、minSdk 28、targetSdk 34、versionCode 4、
  versionName 4.0.1；依赖版本取 APK 内 `META-INF/*.version`，
  无版本文件的（Glide、EzXHelper、Xposed API）在 `app/build.gradle` 标注推断。

## 结构
```
settings.gradle / build.gradle / gradle.properties
app/build.gradle
app/src/main/AndroidManifest.xml   apktool 解码后清理版
app/src/main/assets/xposed_init    入口 com.bood.hook.MainHook
app/src/main/java/com/bood/hook/   55 个顶层类（.java，含内部类）
app/src/main/res/                  自有资源 16 个文件
docs/模块解析.md / docs/模块索引.md
EXCLUDED.md
```

## 还原程度（重要）
- 源码是 jadx 输出的 **Java 形态**，原工程是 Kotlin：类名、方法名、字符串、
  控制流基本保留，`@Metadata` 注解原样在文件头，可对照还原 Kotlin 写法；
  协程、lambda、默认参数会变形为合成类与 `$default` 方法。
- **不可还原**：注释、原局部变量名、原文件组织（原包单包扁平，顶层类与
  文件的对应是推断）、构建脚本原文、签名与混淆配置。
- **变形标记**：21 个文件含 jadx 的 `Code decompiled incorrectly` /
  `Method not decompiled` 标记（共 52+70 处），这些方法 jadx 没解干净，
  引用前须逐处核对字节码逻辑，不能直接照抄。
- 生成类 `R` 未还原（构建时生成）；报告里提到的 QuickPhraseHook 在 dex
  顶层类表中不存在，未还原。
- 未验证可重新编译：骨架与依赖为重建推断，源码为反编译 Java，
  要编过需人工修复变形处与依赖坐标。
