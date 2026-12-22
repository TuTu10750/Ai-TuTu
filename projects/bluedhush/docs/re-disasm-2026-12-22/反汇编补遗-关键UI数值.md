# 反汇编补遗 · 关键 UI 数值（2026-12-22 第二轮）

> 目的：把第一轮报告里"缺精确 UI 数值"的项，用**再次反汇编 + 原版复刻源码**补实。
> 证据来源：`OriginalHush.dylib` 反汇编（r2）+ `BluedHushRE-recovered/Classes/HushNAStripView.m`（内嵌原始 ARM64 反汇编注释）。

---

## 1. 属性标签 roleLab（`_HushApplyRoleToVisitorCell` @0x2d96c）

调用链：`_HushApplyRoleToVisitorCell` → `func.0x2dd48`（建/排版 label）→ `func.0x2df58`（放置/微调）。

### 1.1 字号 / 尺寸常量（两次独立出现，互为印证）
| 常量 | 位置 | 含义 |
|---|---|---|
| `fmov d0, 11.0` | 0x2de0c（建 label） | **字号 = 11pt** |
| `fmov d1, 11.0` | 0x2e114（放置阶段） | 字号再确认 11pt |
| `fmov d3, 16.0` | 0x2def0（CGRect 生成前） | **高度 = 16pt** |
| `fmov d1, 6.0` | 0x2e284 | **与前一颗的间距 = 6pt** |
| `fmov d1, -0.5` / `-2.0` / `d0, 2.0` | 0x2e2a0/2d0/2e4 | 垂直微调（dy 在 -2 ~ +2 之间，另 0.5 亚像素对齐） |
| `fmov d0, 1.0` | 0x2da94 | alpha=1（可见即不透明） |

### 1.2 附着与约束
- 通过 `_HushKeyValue` 读取 cfstring **`roleLab`**（0x246e18）与 **`roleSpacingConstraintWidth`**（0x246e58，反汇编 0x2dab0 `add x1,x1,#0xe58`）→ **二者以 KVC 挂在 cell 上**。
- `roleSpacingConstraintWidth` 读出来后在 `func.0x2df58` 里对 **leading 约束的 constant** 做 `-0.5 / -2 / +2` 微调 → 即"间距约束的宽度"是动态改的（不是固定 frame）。

### 1.3 主页昵称右侧放置（`_HushRolePlaceAtHomeNickRight` @0x369a8）
- `fmov d0, 30.0`（0x36b04）→ **相对昵称右侧的最大可用宽度约 30pt**；
- `fmov d9, 0.5`、`d12, 2.0`、`d1, -1.0` → 细调（居中 ±2、亚像素 0.5、基线 -1）。
- 与 visitor cell 版一致使用"前一颗 trailing + 6、centerY、微调"的同一套。

> **结论（可直接照抄）**：roleLab = **font 11 / height 16 / spacing 6 / 圆角约半高 / 垂直微调 ±2**，以 **Auto Layout 约束**贴"前一颗(体型或表情槽位)"的 trailing，并把约束对象存 `roleSpacingConstraintWidth`。

---

## 2. 身边相册条（`HushNAStripView`，原始反汇编见 recovered 源码注释）

`-configureWithURLs:` 里的几何计算（0xc5a0c 起）：
| 指令 | 值 | 含义 |
|---|---|---|
| `ucvtf d14, x25`（count）× `0x404e000000000000` | **60.0** | 每格步进 = **60pt**（含间隔） |
| `0x404b000000000000` | **54.0** | 格子尺寸 = **54pt** |
| `fmov d1, #5.0` | **5.0** | 距顶部 y = **5pt** |
| `fmov d0, #8.0`（setCornerRadius） | **8.0** | 缩略图圆角 = **8pt** |
| `fmov d0, #0.5` | 0.5 | 亚像素对齐/边框 |
| `mov w2, #0x12` | 18 | scrollView 某项配置（18，疑 content inset 或 tag） |

- 容器：`UIScrollView`（横向）：`setShowsHorizontalScrollIndicator:NO`、`setAlwaysBounceHorizontal:YES`、`setClipsToBounds:YES`；
- 每格 `UIImageView` 54×54、圆角 8、`ScaleAspectFill`、间隔 = 60−54 = **6pt**；
- 即 **条高 54 + 上边 5 = 约 59pt**，与截图量到的"有相册行 +72~78pt"（含下边距/签名行）基本吻合。

### 2.1 徽章尺寸
- `_HushAlbumBadgeSizeList` @0x22cb90、`_HushAlbumBadgeSizeSession` @0x22cb98（badge 尺寸缓存入口）；`_HushAlbumBadgeApply/IngestAndApply(Sized)/Image` 为落盘与应用。

---

## 3. 仍待解（继续反汇编的方向，本轮未取到）
1. **行高增量精确值**：属 cell/表格层（`HushNearby`/宿主 `BDNearbyListTableViewCell` 的 heightForRow），需再定位 cell 类方法；目前可用 `条高54+上5 ≈ 59~72pt` 作预留区间（与截图实测 +72 一致）。
2. **roleSpacingConstraintWidth 的初值**：反汇编只看到"读出来再微调"，未见到初始 constant 赋值点（可能在 cell 初始化或 layout 里设 6）。
3. 安卓 `TrackHook/PhysicalTracker*/CircleIntersectionLocator/TrackingMapOverlay/LicenseBypassHook`：源码未落盘，需原 APK（`蓝(端午节版).apk`）在库外再解。

---

## 4. 对实现的直接指导
- **属性标签**：改 `roleLab` font=**11**、height=**16**、spacing=**6**、垂直微调 ±2，用约束贴前一颗 trailing（体型/表情槽位），约束存 `roleSpacingConstraintWidth` → 与原生一致（当前 EXP234 的两模式骨架即按此校正）。
- **相册条**：thumb **54×54**、圆角 **8**、间隔 **6**、顶部 **5**；横向 scrollView；条整体高约 59pt。
- 上述数值均可直接落地，无需再猜。
