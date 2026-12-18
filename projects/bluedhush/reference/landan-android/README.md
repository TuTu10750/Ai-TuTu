# 蓝(端午节版) 反编译工程（com.bood.hook / 4.0.1）

来源 APK：`蓝(端午节版).apk`（11,856,981 B，MD5 `fec5b9185dc2d21fc11a86ea7f5a97dd`）

## 一、APK 概况

| 项目 | 值 |
|---|---|
| 包名 | `com.bood.hook` |
| 版本 | versionName `4.0.1` / versionCode `4` |
| minSdk / targetSdk / compileSdk | 28 / 34 / 34 |
| 类型 | Xposed 模块（`assets/xposed_init` → `com.bood.hook.MainHook`） |
| Xposed 作用域 | `com.soft.blued`（Blued 普通版 7.37.8）、`com.danlan.xiaolan`（极速版 7.39.0） |
| 组件 | `SettingsProvider`（process `:settings`）、`MainActivity`（enabled=false）、androidx startup/profileinstaller |
| 构建链（APK 内元数据） | Gradle 8.4、AGP 8.1.4、Kotlin 1.9.22、Java 17 |
| 混淆 | 无（类名/方法名完整，`@Metadata` 可见 `app_release` 模块名） |
| 加固/壳 | 无；dex 只有 classes.dex + classes2.dex，无 .so |

## 二、工程结构

```
project/
├── settings.gradle.kts        # 仓库：google / mavenCentral / https://api.xposed.info/
├── build.gradle.kts           # AGP 8.1.4 + Kotlin 1.9.22
├── gradle.properties          # AndroidX、nonTransitiveRClass=false
├── gradlew / gradlew.bat / gradle/wrapper/   # Gradle 8.2 wrapper
├── app/
│   ├── build.gradle.kts       # namespace com.bood.hook，compileSdk 34，Java 17
│   ├── proguard-rules.pro
│   └── src/main/
│       ├── AndroidManifest.xml        # jadx 解码后的完整清单
│       ├── java/com/bood/hook/        # 94 个文件：App 全部业务代码（jadx 反编译，含 @Metadata）
│       ├── java/com/github/kyuubiran/ # EzXHelper 2.x（jitpack 2.x 分支已删，源码内联编译）
│       ├── res/                       # 仅 App 自有资源（已剔除与 AAR 重复的库资源）
│       └── assets/                    # xposed_init、dexopt baseline profile
└── tools/                     # 反编译修补脚本（可复现）
```

原始 jadx 完整导出（含全部库资源、库反编译源码）留在沙箱：
`/root/rev/landan/jadx_out/`；apktool 解包（smali + 全量 res）在 `/root/rev/landan/apktool_out/`。

## 三、依赖重建（全部来自 APK 内证据）

证据来源：`META-INF/*.version`、`kotlin-tooling-metadata.json`、`META-INF/com/android/build/gradle/app-metadata.properties`、dex 内常量（`ConstraintLayout-2.1.4`）。

| 依赖 | 版本 | 证据 |
|---|---|---|
| de.robv.android.xposed:api（compileOnly） | 82 | manifest `xposedminversion=93` + 232 处 `de.robv.android.xposed.*` 引用 |
| androidx.core:core-ktx / core | 1.13.1 | META-INF version 文件 |
| androidx.appcompat:appcompat | 1.6.1 | 同上 |
| androidx.activity:activity-ktx | 1.8.0 | 同上 |
| com.google.android.material:material | 1.11.0 | 同上 |
| androidx.constraintlayout:constraintlayout | 2.1.4 | dex 常量 `ConstraintLayout-2.1.4` |
| androidx.recyclerview | 1.1.0 | META-INF |
| androidx.cardview / coordinatorlayout / drawerlayout / dynamicanimation / viewpager2 / transition | 1.0.0 / 1.1.0 / 1.1.1 / 1.0.0 / 1.0.0 / 1.2.0 | META-INF |
| androidx.exifinterface / fragment | 1.3.6 / 1.3.6 | META-INF（Glide 4.16 依赖链） |
| androidx.lifecycle:* | 2.6.2 | 代码 API（version 文件未写具体值） |
| androidx.savedstate / startup-runtime / profileinstaller / emoji2 / tracing | 1.2.1 / 1.1.1 / 1.3.0 / 1.2.0 / 1.0.0 | META-INF |
| org.jetbrains.kotlinx:kotlinx-coroutines-android/core | 1.6.4 | META-INF |
| com.github.bumptech.glide:glide | 4.16.0 | Glide 4.16.0 的 exifinterface 1.3.6 / fragment 1.3.6 依赖链吻合 |
| Kotlin stdlib | 1.9.22 | kotlin-tooling-metadata.json（mv {1,9,0}） |
| EzXHelper 2.x | 内联源码 | `com.github.kyuubiran.ezxhelper.*`；jitpack `2.x` 分支已删除（404） |

## 四、反编译与修复记录

1. **jadx 1.5.1**（`--export-gradle --show-bad-code`）导出完整工程：Java 源码 + 解码后的 AndroidManifest.xml + 全部 150 个 res 目录（资源名由 public.xml 还原，文件名合法）。
2. **资源分离**：jadx 把库资源也导进了 `res/`。按 48 个 AAR 的 `R.txt` 过滤，只保留 App 自有资源（`ylm.png`、`ic_launcher*`、`backup_rules`、`data_extraction_rules`、`xposedscope` 数组、`AppTheme`、`app_name/module_name` 等），其余由 Gradle 依赖提供。
3. **代码修补**（脚本在 `tools/`）：
   - `??` 占位符 19 处（jadx 类型推断失败）→ 按上下文补类型；
   - `PhysicalTrackerHook$startVisualTracking$1$1.invoke()`（jadx 报 Method dump skipped）→ 按 smali 语义手工重建（追踪解算主流程）；
   - 字符串常量被替换成库符号（`TypedValues.*`、`NotificationCompat.CATEGORY_MESSAGE`、`MaterialCardViewHelper.DEFAULT_FADE_ANIM_DURATION`）→ 还原为字面量；
   - `@Metadata(xi = ...)` 引用私有/不存在类 → 删除 xi；
   - kotlin-metadata 插件产生的重复 getter → 去重；
   - Kotlin lambda 匿名类的 `{ super(N); }` 初始化块、`private` 跨类访问、`$default` 桥接调用 → 批量规范化。
4. **Gradle 骨架**：AGP 8.1.4 / Kotlin 1.9.22 / Gradle 8.2 wrapper，依赖全部能从 google/mavenCentral/api.xposed.info 解析。

## 五、构建验证结果（沙箱实测）

| 步骤 | 结果 |
|---|---|
| 依赖解析（含 Xposed API 82、Glide、Material、coroutines） | ✅ 通过 |
| `processReleaseManifest` / `processReleaseResources` | ✅ 通过 |
| `mergeReleaseResources`（App 资源 + AAR 资源合并编译） | ✅ 通过 |
| `compileReleaseJavaWithJavac` | ⚠️ 仍有 505 个 jadx 产物语义错误（详见下） |

残余错误分类（jadx 对 Kotlin 字节码的固有产物，非依赖问题）：
- `cannot find symbol` 172（寄存器变量 rN 丢失声明、匿名类 `INSTANCE`/`th` 等）
- `not an enclosing class` 77（`Function0.this` / `MapOps.this` 这类 Kotlin lambda 外层引用）
- `int cannot be dereferenced` 35、`Function cannot be inherited with different arguments` 20、`constructor Lambda cannot be applied` 9、`incompatible types` 等若干。

即：**资源、Manifest、依赖、Gradle 骨架已完整还原并通过构建前半段；Java 源码可读可查，但直接编译还需继续清理上述 jadx 伪代码**。

## 六、使用

```bash
# 用 Android Studio 直接 Open 本目录（需要 JDK 17 + Android SDK 34）
./gradlew :app:tasks
# 只验证资源与 Manifest（当前可通过）
./gradlew :app:processReleaseResources
```
