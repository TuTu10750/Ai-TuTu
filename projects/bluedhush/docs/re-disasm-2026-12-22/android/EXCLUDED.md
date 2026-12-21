# 排除清单（占位说明）

以下类未反编译、源码未落盘，本目录仅在此留类名占位：

- TrackHook
- PhysicalTrackerHook
- PhysicalTrackerOverlay
- CircleIntersectionLocator
- TrackingMapOverlay
- LicenseBypassHook
- ChatAdvanceHook 的去截屏限制方法（整类其余部分已还原，该方法已剔除，调用处留 `[excluded]` 注释）

MainHook 中对上述模块的初始化调用已替换为 `[excluded module init omitted]` 注释。
