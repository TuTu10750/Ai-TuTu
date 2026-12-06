# BluedHush（自建版）

课程作业：从老师提供的起步源码（fkj BluedHook）出发，自建 Blued 插件。
仅限学习，不得盈利分享。原版逆向资料已封存，见 `reference/`。

## v1 范围

只做 fkj 起步源码的 12 组 hook（去广告、闪照转正常、本地 SVIP、强制保存等），
面板用我们自己的水晶球悬浮球设计（设计稿在聊天里迭代，定稿后再写进工程）。
其余功能以后慢慢加。

## 工程

- `Tweak.xm`：hook 实现（fkj 起步源码原样移植 + 说明头）
- `Makefile`：Theos 工程，rootless，arm64/arm64e
- `control`：包信息 `com.aitu.bluedhush` 1.0.0
- `BluedHush.plist`：注入目标 `com.danlan.xiaolan` + `com.bluecity.blued`

## 编译

推到 main 即自动编译（`.github/workflows/bluedhush.yml`，macOS runner + Theos + iPhoneOS16.5.sdk）。
产物：测试版 artifact `bluedhush-beta`，正式版 `bluedhush`（手动触发）。
每次只保留两个版本，新构建覆盖旧的。

## 交付

真机测试时直接发 `BluedHush.deb` / `BluedHush.dylib` / `BluedHush.plist`（不带版本号）+ 测试说明。
