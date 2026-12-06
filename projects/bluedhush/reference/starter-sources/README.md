# starter-sources — 老师起步源码与相关材料（文本源码，分类封存）

来源：Arue 2026-12-05 上传的 10 份 zip（batch1 + batch2），2026-12-06 整理归类。
只收文本源码；二进制一律不在仓库里（见 injection-packs/INVENTORY.md，只记清单不存文件）。

## 目录

- fkj-bluedhook-main/（5 文件）—— **新搭建的底子**。fkj，Theos，2026-03-03，com.fkj.bluedhook v0.0.1，单个 Tweak.xm，12 组 hook（防撤回、闪照、去广告、本地 VIP、强制保存等）。老师布置的起步源码，新工程以它为底。
- fkj-bluedmap/（6 文件）—— fkj 的姐妹工程「Blued」，2026-03-31，只有 SVGA 动画拦截（BDSVGAAnimationView 三条 + SVGAPlayer），对应净化里的动画广告位。
- u0x01-bluedhook/（20 文件）—— 2021 年原祖，CaptainHook，u0x01，只有防撤回 + 闪照 2 个 hook；fkj 就是把它翻成 Logos 再加 10 组。bluedhook2-main.zip 与它是同一份（只改了顶层目录名），不重复存。
- android-xposed/ —— 安卓同名 Xposed 项目，与 iOS 插件无关，只作旁证：
  - lack-bluedhook-master/（20 文件，me.lack，v3.2）
  - conch-bluedhook-master_2/（55 文件，com.conch，Kotlin，2019）
- app-hook/（53 文件）—— 通用 Swift 内购/收据绕过框架（Satella + Jinx），零 Blued 引用；BluedHush 的授权是卡密不是 StoreKit，用不上，最多当 Swift hook 手法参考。
- surge-scripts/（38 文件）—— Surge 代理脚本集，4 个 Blued 脚本全是 jsjiami.cn.v7 加密混淆，网络层改写不是原生 hook，先放着。
- injection-packs/INVENTORY.md —— 两份注入包 zip（Blued.zip、Blued-460860a1.zip）里的 8 个 dylib 清单（文件名、大小、SHA-256），二进制本身不在仓库。

## 排除的二进制（共 12 个，不在仓库）

- 8 个注入包 dylib（见 INVENTORY.md）
- u0x01 的 bluedhook.dylib（SHA 78a896c0…）
- APP_Hook 的 ldid、lzma 两个可执行文件
- 安卓项目的 gradle-wrapper.jar 与 15 个 png 图标

## 说明

- 老师代号 fkj / heis / icraze / xuuz / eric 都是同一个人。
- 新工程的底子是 fkj-bluedhook-main/，等 Arue 说“开始行动”后再把它提到 projects/bluedhush/ 根目录搭工程。
