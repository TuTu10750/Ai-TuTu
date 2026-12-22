# 反汇编补遗 7 · 自研 arm64e 认证链式解码器 + Enhancer 方法级挖穿（2026-12-22 第八轮）

> 回答"继续挖"：**自写了 arm64e auth-chained 指针解码器**，把之前 r2 读不出的 **Enhancer 方法表全部解开**，并把它的相册条几何在二进制里实锤。

---

## 1. 自研解码器（突破点）
Enhancer 的 `__objc_classlist` 等指针是 **arm64e 认证链式指针**（形如 `0xC00d6ae1…`/`0x800d61f8…`），普通解析得到垃圾。解码规则（本脚本 `ench_dump.py` 实现）：
- 若 `bit63=1`（auth）：`bind=bit62`；非 bind 时 **target = 低 32 位 + 镜像基址**；
- 若 `bit63=0`：`target = 低43位`，`high8 = 43..50 位`；
- 用此规则解开 classlist → class_t → class_ro_t → baseMethods（相对方法列表 12 字节项）→ `selref`（同样按链式指针解码）。

**结果：Enhancer 61 个类全部解开，共 1113 个自有方法**（`raw/enh_methods_1113.txt`）。
方法数 Top：
```
  91  HeIsSpyStationView
  73  HeIsPhotoGalleryView
  73  HeIsMapViewController
  70  HeIsIdentifyBrowser
  56  HeIsHistorySnapOverlay
  54  HeIsFlipAvatarPage
  39  HeIsFlipProfileView
  34  HeIsTrackSheetVC
  32  HeIsSettingsViewController
  29  HeIsNearbyOnlineUIState
  29  HeIsTrackHelper
  26  HeIsIcebreakerBar
```

## 2. HeIsAlbumStripView 的 10 个方法（IMP）
```
initWithFrame:            0x35e70
configureWithURLs:        0x36004
heis_albumImageTapped:    0x367e0
scrollView                0x36908
setScrollView:            0x3691c
currentURLs               0x36930
setCurrentURLs:           0x36944
currentUser               0x36950
setCurrentUser:           0x36964
.cxx_destruct             0x36978
```
（注意：Enhancer 这个类也有 `configureWithURLs` + `scrollView` 属性，说明它内部同样是横向 scroll 容器 + 每格图片，只是外层用 collection/自定义布局承载。）

## 3. ★ Enhancer 相册条几何：二进制实锤（configureWithURLs 0x36200 起）
```
adrp/ldr ...
mov  x8, 0x404e000000000000  ; = 60.0  -> d9
fmov d9, x8
mov  x8, 0x404b000000000000  ; = 54.0  -> d8
fmov d8, x8
...
ucvtf d0, count
fmul d0, d0, d9              ; x = count × 60
fmov d1, 5.0                 ; y = 5
mov  v2.16b, v8 ; mov v3.16b, v8   ; w = h = 54
```
另：空态分支用 `64.0`（0x4050…，占位高度）。
→ **Enhancer 与 Hush 系完全相同：格子 54×54、步进 60、顶部 y=5**。**两套成品同一套几何标准**，可放心照抄。

## 4. 结论（可落地的最终数值）
- 相册条（两套成品一致）：**item 54×54，步进 60（间隔 6），顶部 5，圆角 8**
- 行高：`_HushNARowExtraHeight` 返回**条高**（>0.5 才加）
- 属性：roleLab **11pt / 高16 / 间距6**（+14/26 布局量）
- 闪视频：Sensitive cover hooks → 遍历视图 `setHidden:/setAlpha:` 去遮罩

## 5. 产出
- `反汇编补遗7-arm64e解码器与Enhancer方法级.md`（本文）
- `raw/enh_methods_1113.txt`（61类/1113方法全表）
- `raw/enh_strip_configure.asm`（Enhancer 相册条反汇编，含 60/54/5 实锤）

## 6. 沙盒存储
- 已清理 `/tmp`（jadx 105MB 包、解包目录、apk 副本），保持 20G 盘健康（详见提交说明）。
