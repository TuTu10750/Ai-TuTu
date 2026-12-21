# BluedHush 全量反汇编与功能证据总报告
> 生成：2026-12-22 · 范围：iOS 原版/成品/复刻 + 安卓原版源码 + 双沙盒数据 · 只读取证，不改任何插件代码

## 0. 执行摘要
- 本次把**能拿到的三端**都盘清了：iOS 原版二进制 `OriginalHush.dylib`（82 个 Hush 类 / 549 个 Hush 函数）、iOS 可读复刻 `BluedHushRE-recovered`（76 类）、**安卓原版 `com.bood.hook`（57 顶层类，约 45 个功能 Hook）**，以及我们现有 29 个模块 + `Tweak.xm`。
- 结论：**安卓原版是最完整的『功能清单』（57 类逐条可读）**；**iOS 原版 `OriginalHush.dylib` 是最权威的『实现证据』（类+符号+常量）**；两者与我们模块逐组高度重合。
- 属性标签、身边相册、闪视频 三个正在打的功能，都在 iOS 原版里找到了**确切机制/键名/常量**（见 §4）。

## 1. 证据来源清单
### 1.1 iOS 二进制（挂载 9134…/…/com.danlan.xiaolan.app/Frameworks）
| 文件 | 大小 | 角色 | 类/符号 |
|---|---|---|---|
| OriginalHush.dylib | 2,992,960 B | 原版（教师版） | **82 个 Hush 类 / 549 个 Hush 函数** |
| BluedHushRE.dylib | 193,792 B | 原版复刻构建 | r2 未解出 objc（chained fixups），以源码为准 |
| FakeTools.dylib | 17,418,768 B | 另一工具插件 | 91 个 objc 类 |

### 1.2 iOS 可读源码/档案
- `BluedHushRE-recovered/Classes/*.m`：**76 个类**（原版 5.19 复刻，可直接对照实现）。
- 我们：`Ai-TuTu/projects/bluedhush` **29 个模块 + Tweak.xm**（分支 227 个，最新 albumcity234）。
- `tweak-repro-bluedhush/docs`：STAGE1 静态分析、STAGE2 核心逻辑逆向、ORIGINAL-REVERSE/CONTRACT、evidence（track 模板/keys/orig-log-shapes）。

### 1.3 安卓原版源码（Ai-TuTu `projects/bluedhush/reference/android-original/`，commit d8be91e1）
- 「蓝」v4.0.1 / `com.bood.hook`，Xposed/LSPosed 模块，纯 Kotlin→jadx Java；**57 顶层类（约 45 个 *Hook 功能类）**。
- 作用域：`com.soft.blued`（普通版）、`com.danlan.xiaolan`（极速版）。

### 1.4 数据对照（双沙盒）
- `413EE…`：我们运行数据（BHOverlay-*.log、120159476DB.sqlite、FaceFile、BHCache）。
- `9134…/Data/…/Documents`：原版日志 `hooo` + 原版 JSON（hush_album_pics_v2 / hush_album_badge_v1 / hush_gallery_kv_v1 / hush_local_store_v1）。

## 2. 三端功能对照总表（核心）
> 安卓=功能清单（可读）；iOS=实现证据（类/符号）；我们=现状。

| 功能组 | 安卓原版 Hook | iOS 原版类/符号（证据） | 我们模块 | 状态 |
|---|---|---|---|---|
| 去广/净化 | AdsHook、CleanMinePageHook/Vip、HideDiscoverLayoutHook、HidePurpleCardHook、HideVoiceRoomLayoutHook、LiveBlockHook、FeedHook、SkipSplashHook、FastBootHook | （散在 HushPatch/宿主 hook） | BHTarget/BHCityRemove/BHWhite109Fix | 部分 |
| 消息·防撤回 | AntiRecallHook | —（iOS 未见独立防撤回类） | HushAntiRecall/HushAntiRecallSnapshot | 部分 |
| 偷偷看/去截屏 | ChatAdvanceHook（截屏方法已 EXCLUDED） | is_prohibit_chat_screenshot / BDSecurityView 链 | BHScreenshotFix | 已做解除(宿主级白屏限制仍在) |
| 注销/消失标记 | Ban2Hook、DeletedUserMarkHook | — | BHChatLiveFix(标记) | 部分 |
| 聊天备份/历史同步 | ChatBackupHelper、SyncHistoryHook、StableMessageHook | — | HushBackup | 部分 |
| 聊天探测 | ChatSpyHook(UserLeakedInfo) | — | BHSpyWatch(你瞅啥) | 已做 |
| 相册/私密照片 | ChatGalleryHook、PrivatePhotoHook、PrivateAlbumGrantHook、WatermarkHook | **HushGal*, HushNAStripView, HushNAViewer, _HushAlbumPics*/Badge*/CollectURLs/PhotowallBase** | BHSpyWatch/SWAlbum*/BHAlbumExtra,HushGallery,HushPrivacyAlbumGrantTap | **进行中(出图/行高)** |
| 属性/角色标签 | NearbyRoleHook、TagLayout | **roleLab / roleSpacingConstraintWidth / _HushApplyRoleToVisitorCell / _HushRoleDisplayText**（font=11） | BHSpyWatch(属性 chip) | **进行中(左右两模式)** |
| 追踪/探访 | [TrackHook/Physical* 已 EXCLUDED] | **HushStalk*, HushSpy*, HushVan*, HushVisitClearLP, HushTrackMapCardVC** | BHSpyWatch(你瞅咋滴)/HushStalk | 已做监控 |
| 虚拟定位/地图 | VirtualLocationHook、RealLocationHook、IpLocationHook、MapHelper/Overlay、MapHdAvatarHook | **HushGlass*, HushVLocPlainLocation, HushLocGestureTarget, HushLocationHistoryController** | BHVirtualLocation/BHVLoc* | 已定版(同参) |
| 授权/激活/VIP | VipHook（本地VIP） | **HushLicense, HushLicenseSessionDelegate, _HushActivation*, HushShowActivationUI** | HushLicense/HushUnlock/HushActivationUI | 部分 |
| 身边/筛选/自动化 | AutoVisitHook、SkipUsersHook/UserSkipAdapter、NearbyPeopleHook、BlacklistHook/QuickJump、ClearTagsCacheHook | HushNearby(NTFindTarget/SkipList/Form/FanPai) | HushNearby/BHSpyWatch | 进行中 |
| 主页/资料 | ProfileHook、ShareIDHook | HushCardHostVC / HushAuthorFooterView | BHChatLiveFix/BHAlbumExtra | 部分 |
| 风控/伪装 | DeviceSpoofHook、NetworkSpoofHook、EventTrackHook、TokenHook | HushRisk*（风险报告）/HushPatch | HushRisk/BHSecret | 部分 |
| 面板/设置/悬浮球 | ModuleSettingsHook、FloatingUI、DialogTheme、MainActivity | **HushSettingsPanel, HushFloatBall, HushModule*, HushSwitch*, HushWindowHelper** | BHOverlay/BHVLocPanel | 已做(7分类) |

## 3. iOS 原版 82 类按功能分组
```
[相册/私密照片] classes=20 symbols~=122
  HushBackupPickBridge, HushGalCell, HushGalController, HushGalHeaderView, HushGalPreviewPageVC, HushGalPreviewSource, HushGalPreviewVC, HushGalSection, HushGalTap, HushGalZipPickBridge, HushIconPicker, HushLocationPickerController, HushNAStripView, HushNAViewer, HushNMCardView, HushNMDeckController, HushNMDeckPage, HushNMPhotoViewer, HushNMWeakTableBox, HushaPhotoViewer
[属性/角色/标签] classes=1 symbols~=33
  HushPillButton
[追踪/探访/Stalk] classes=13 symbols~=59
  HushSpyCell, HushSpyListController, HushStalkAvatarView, HushStalkDetailController, HushStalkListController, HushStalkMaintCell, HushStalkTargetCell, HushTrackMapCardVC, HushTrackMarkerView, HushVanCell, HushVanTap, HushVanishedController, HushVisitClearLP
[虚拟定位/地图] classes=7 symbols~=55
  HushGlassBandView, HushGlassFaceView, HushGlassSwitch, HushGlassView, HushLocGestureTarget, HushLocationHistoryController, HushVLocPlainLocation
[授权/激活/VIP] classes=2 symbols~=18
  HushLicense, HushLicenseSessionDelegate
[面板/设置/UI] classes=21 symbols~=72
  HushAUTCapsule, HushActionItem, HushEntryButtonTarget, HushFloatBall, HushHostStyle, HushIconChoice, HushMenuCarrierButton, HushMenuLPDelegate, HushModuleDetailController, HushModuleEntry, HushModuleSection, HushNTEntryTap, HushNTFanPaiController, HushRiskCell, HushRiskSectionHeadView, HushSettingsPanel, HushSwitchCell, HushSwitchItem, HushTabLPContextMenu, HushTabLongPressSettings, HushWindowHelper
[宿主交互/基础] classes=3 symbols~=20
  HushConfig, HushLogger, HushPatch
[其他] HushAuthorFooterView, HushCardHostVC, HushNTCheckTap, HushNTFindTargetController, HushNTFormController, HushNTSkipListController, HushPrivacyNavController, HushQPBarView, HushQuickPhraseUI, HushRecallTapDelegate, HushRecallTapTarget, HushRiskListController, HushRiskReportController, HushTabLPTap, HushaState
```

## 4. iOS 关键逆向发现（带确切常量/键名/证据）
### 4.1 属性标签（roleLab 机制）★
- 键：**`roleLab`**、**`roleSpacingConstraintWidth`**（cfstring 0x246e18 / 0x246e58，仅 `_HushApplyRoleToVisitorCell` 引用 → 二者挂在 **cell** 上、KVC/关联）。
- 字号：反汇编 `fmov d0, 11.00000000` + `systemFontOfSize:` → **roleLab = 11pt**；label 用 initWithFrame 固定 rect 常量。
- 布局：`layoutSubviews` 后“角色/徽章随布局重摆”（hooo 日志原句）→ 即**Auto Layout 约束 + 重摆**，不是浮层自绘。
- 相关符号：`_HushRoleDisplayText`、`_HushRoleAttributedDisplay`、`_HushRoleFindInSamePage`、`_HushRoleMatchTagName`、`_HushRolePlaceAtHomeNickRight`、`_HushRoleExtraInfoText`、`_HushUserRoleRaw`、`_HushApplyRoleToHomeHeader`。
- 我们现状：EXP234，左上(显式约束)/右侧(锚 KG)两模式；**仍未 100% 原生**，应改为“把 roleLab 放进宿主约束体系、按 11pt + 附着表情槽位”。

### 4.2 身边相册（Album）★
- 符号族：`_HushAlbumPicsFor/Record/MarkFetched/MarkFailed/PhotowallBase/SetPhotowallBase/CollectURLs/PhotoURL/HighResolutionURL/PicUrl/CountFor/Version`；`_HushAlbumBadgeApply/IngestAndApply/IngestAndApplySized/SizeList/SizeSession/Image`；`_HushAlbumRecordActual/Declared/LockedFlag/LockedFromAlbum/LockedHint/HasLockInfo/HasLockedFlag/IsLockedFor`；`_HushAlbumRefreshVisibleBadges`、`_HushAlbumRejectedName`、`_HushAlbumUnlockTagSync`、`_HushAlbumDumpStore/IngestUser`。
- UI 类：`HushNAStripView`（相册条）、`HushNAViewer`（查看器）、`HushNMCardView/NMDeckController/NMDeckPage/NMPhotoViewer`（卡片/轮播）。
- 数据结构（原版 JSON 实测）：`hush_album_pics_v2`：dict 300 上限，键 uid，值 `{f,t,u}`/`{t,u}`，`u` 为图 URL 数组，**空 `[]`=负缓存**；`hush_album_badge_v1`：`actual_<uid>`/`locked_<uid>`/`.hintAt`/`declared_<uid>`；`hush_gallery_kv_v1`：`show_ids/names/chat_names/user_names`。
- 取图：**被动嗅探宿主回包**（photowall→feed_pics、/users/<uid>→album(pid,url,audit_status)、timeline→feed_pics_width）+ **主动批量取图**（pics_v2 t 分布有每分钟数十条的爆发）。

### 4.3 闪视频/私密内容（Sensitive）★
- 钩子：`_HushInstallSensitiveCellHooks`、`_HushInstallSensitiveCoverHooks`、`_HushInstallSensitiveAlertBlock`；`purify_sensitive`/告警屏蔽。
- 原版可用日志（hooo）：`cell=BDChatVideoCellPrivateOther`、`锚点=videoContainerView(135x240)`、`[Chat][回填] → <id>_<ts>_<n>.mp4`、`[Sensitive] 闪视频首帧已显示`。→ **不换 cell、原地解密 content/cover、由 videoContainerView 显示首帧**。
- 缺口：产出 hooo 那份“可用”的源码不在本库可检索范围（全分支无“回填/首帧已显示”串）。我们 EXP213 已照此思路实现（不换 type/cell、按 `||` 分段解密）并真机通过。

### 4.4 其他组（符号级证据）
- 追踪：`HushStalkAvatarView/StalkListController/StalkDetailController/StalkMaintCell/StalkTargetCell(StalkTapProxy)`、`HushSpyCell/SpyListController`、`HushVanCell/VanTap/VanishedController`、`HushVisitClearLP`、`HushTrackMapCardVC/TrackMarkerView`。
- 虚拟定位：`HushGlassView/Band/Face/Switch`、`HushVLocPlainLocation`、`HushLocGestureTarget`、`HushLocationHistoryController/PickerController`。
- 授权：`HushLicense/HushLicenseSessionDelegate`、`_HushActivation*`（GatedKeys/InterceptToggle/IsActive/StatusLine/DidChangeNotification）、`BELicenseHelper`。

关键 Hook 函数（14）：
```
HushApplyHostStyleToContent
HushApplyPanelRowMetrics
HushApplyRoleToHomeHeader
HushApplyRoleToVisitorCell
HushInstallSensitiveAlertBlock
HushInstallSensitiveCellHooks
HushInstallSensitiveCoverHooks
HushSetValueIfPossible
HushSettingsEntryOnViewDidLoad
HushSettingsEntryShouldZeroRow
HushSettingsPanelSectionsForModule
HushShowActivationUI
HushShowActivationUIWithCompletion
HushShowRiskReport
```

## 5. 安卓原版 57 类 → 功能（约 45 个 Hook）
> 依据 `docs/模块解析.md`（类名 + dex 中文文案双证）。分组见下：

| 组 | 类与功能 |
|---|---|
| 基础设施(7) | MainHook(入口) · BaseHook/GlobalHookManager · Config · ModuleSettingsHook · SettingsProvider · FloatingUI/DialogTheme/TagLayout · MainActivity |
| 去广净化(9) | AdsHook(启动/我的/访客/身边直播/Tab) · CleanMinePageHook · CleanMinePageVipHook · HideDiscoverLayoutHook · HidePurpleCardHook · HideVoiceRoomLayoutHook · LiveBlockHook · FeedHook · SkipSplashHook · FastBootHook |
| 消息聊天(9) | AntiRecallHook · ChatAdvanceHook(悄悄看+去截屏,截屏已剔除) · Ban2Hook(别想玩消失) · DeletedUserMarkHook · ChatBackupHelper · SyncHistoryHook · StableMessageHook · QuickPhraseHook · MessageTabLongPressHook · ChatSpyHook |
| 相册照片(4) | ChatGalleryHook(照片墙/闪照保存/ZIP/角色标签/悬浮卡) · PrivatePhotoHook · PrivateAlbumGrantHook · WatermarkHook |
| 定位追踪(8) | VirtualLocationHook · [TrackHook 已排除] · [PhysicalTracker* 已排除] · [CircleIntersectionLocator 已排除] · MapHelper/MapOverlay/[excluded] · MapHdAvatarHook · RealLocationHook · IpLocationHook |
| 身边筛选(7) | AutoVisitHook(寻找目标) · SkipUsersHook/UserSkipAdapter · NearbyPeopleHook · NearbyRoleHook(⚡角色) · BlacklistHook · BlacklistQuickJumpHook · ClearTagsCacheHook |
| 主页资料(3) | ProfileHook · ShareIDHook · VipHook |
| 伪装风控(4) | DeviceSpoofHook · NetworkSpoofHook · EventTrackHook · TokenHook |

## 6. 我们现状（29 模块）与差距
我们模块：BHAlbumExtra, BHChatLiveFix, BHCityAlbum, BHCityRemove, BHFlex, BHOverlay, BHPhotoIndexFix, BHProbeBundle, BHProbeP1, BHProbeRev26M, BHProbeRev27P1B, BHProbeRev28C3, BHProbeRev28F1, BHProbeRev28G2, BHProbeRev28P4, BHRemove, BHRemoveDelegatePatch, BHRemoveSweep, BHRev14Soulmate, BHScreenshotFix, BHSecret, BHSettings, BHSpyWatch, BHTarget, BHVLocBar, BHVLocPanel, BHVirtualLocation, BHWhite109Fix, FLEXI18N

| 我们模块 | 承载功能 | 对应原版证据 | 差距/待办 |
|---|---|---|---|
| BHSpyWatch | 身边列表/相册条/属性/你瞅啥/你瞅咋滴监控 | HushNAStripView/Album*/roleLab/Stalk* | 相册出图行高、属性像素级、监控轮询 |
| BHAlbumExtra | 隐私相册徽章/上锁 | _HushAlbumBadge*/RecordLocked* | badge 完整对齐 |
| BHVirtualLocation/BHVLoc* | 虚拟定位/玻璃面板 | HushGlass*/VLoc* | 已定版(同参) |
| BHScreenshotFix | 解除截图/录屏 | BDSecurityView/is_prohibit_chat_screenshot | 宿主窗口级白屏不可解(原版 iPhone 亦白) |
| BHOverlay | 分类面板 | HushSettingsPanel/Module* | 7分类已做 |
| BHTarget/BHCityRemove/BHWhite109Fix | 去广/去同城/白块 | AdsHook 等 | 按需补 |
| HushAntiRecall(+Snapshot) | 防撤回 | AntiRecallHook | 已做 |
| HushBackup | 聊天备份 | ChatBackupHelper | 部分 |
| HushRisk/BHSecret | 风控 | HushRisk* | 部分 |
| HushLicense/HushUnlock/HushActivationUI | 授权/VIP | HushLicense/_HushActivation* | 部分 |
| HushNearby | 寻找目标/跳过名单 | AutoVisitHook/SkipUsersHook/HushNT* | 部分 |

## 7. 缺口清单（必须如实标注）
1. **安卓 EXCLUDED**：`TrackHook`、`PhysicalTrackerHook`、`PhysicalTrackerOverlay`、`CircleIntersectionLocator`、`TrackingMapOverlay`、`LicenseBypassHook` 未反编译落盘；`ChatAdvanceHook` 的去截屏方法被剔除。
2. **iOS hooo 可用构建源码不在库**：`[Chat][回填]`/`[Sensitive] 闪视频首帧已显示` 的实现无法逐行对照（应以 OriginalHush 二进制 Sensitive 钩子为抄点）。
3. **BluedHushRE.dylib 的 objc 元数据**：r2 因 chained fixups 未解出（0 类），需 class-dump/解链后补；目前以 `BluedHushRE-recovered/Classes` 源码为准。
4. **属性/相册的精确 UI 数值**（行高增量、相册条 x/y/尺寸/圆角）：需继续反汇编 `HushNAStripView` 或取原版同屏截图量测。

## 8. 后续行动建议（按优先级）
1. **属性标签**：改为“`roleLab`(11pt) 放进宿主约束体系 + `roleSpacingConstraintWidth`”，默认左上/可选右侧；先做 A/B 开关，逐轮真机对比。（当前 EXP234 已具备两模式骨架）
2. **身边相册**：被动嗅探三类回包 + 主动批量 photowall（base+Authorization 直构，复用宿主 session 解 -1202）+ `pics_v2` 300/负缓存 + `badge`(actual/locked/declared/hintAt) + `gallery_kv`；行高“有图预留/无图紧凑、出条与预留同帧”。
3. **闪视频**：照 `_HushInstallSensitiveCoverHooks` + `BDChatVideoCellPrivateOther`，不换 type/cell、按 `||` 分段解密、只认 http cover。
4. **补齐其他功能**：按安卓 45 Hook 清单逐项对照（防撤回、照片墙、聊天备份、设备伪装、冷启动、快捷短语、IP 定位、黑名单跳转等 iOS 侧缺口）。

## 附录 A · iOS 原版 82 类全清单
```
HushAUTCapsule HushActionItem HushAuthorFooterView HushBackupPickBridge HushCardHostVC HushConfig HushEntryButtonTarget HushFloatBall HushGalCell HushGalController HushGalHeaderView HushGalPreviewPageVC HushGalPreviewSource HushGalPreviewVC HushGalSection HushGalTap HushGalZipPickBridge HushGlassBandView HushGlassFaceView HushGlassSwitch HushGlassView HushHostStyle HushIconChoice HushIconPicker HushLicense HushLicenseSessionDelegate HushLocGestureTarget HushLocationHistoryController HushLocationPickerController HushLogger HushMenuCarrierButton HushMenuLPDelegate HushModuleDetailController HushModuleEntry HushModuleSection HushNAStripView HushNAViewer HushNMCardView HushNMDeckController HushNMDeckPage HushNMPhotoViewer HushNMWeakTableBox HushNTCheckTap HushNTEntryTap HushNTFanPaiController HushNTFindTargetController HushNTFormController HushNTSkipListController HushPatch HushPillButton HushPrivacyNavController HushQPBarView HushQuickPhraseUI HushRecallTapDelegate HushRecallTapTarget HushRiskCell HushRiskListController HushRiskReportController HushRiskSectionHeadView HushSettingsPanel HushSpyCell HushSpyListController HushStalkAvatarView HushStalkDetailController HushStalkListController HushStalkMaintCell HushStalkTargetCell HushSwitchCell HushSwitchItem HushTabLPContextMenu HushTabLPTap HushTabLongPressSettings HushTrackMapCardVC HushTrackMarkerView HushVLocPlainLocation HushVanCell HushVanTap HushVanishedController HushVisitClearLP HushWindowHelper HushaPhotoViewer HushaState
```

## 附录 B · BluedHushRE-recovered 76 类
```
HushAUTCapsule HushActionItem HushAuthorFooterView HushConfig HushEntryButtonTarget HushFloatBall HushGalBackupCell HushGalBackupVC HushGalCell HushGalController HushGalHeaderView HushGalPreviewPageVC HushGalPreviewSource HushGalPreviewVC HushGalSection HushGalTap HushGalZipPickBridge HushHostStyle HushIconChoice HushIconPicker HushLicense HushLicenseSessionDelegate HushLocGestureTarget HushLocationHistoryController HushLocationPickerController HushLogger HushModuleDetailController HushModuleEntry HushModuleSection HushNAStripView HushNAViewer HushNMCardView HushNMDeckController HushNMDeckPage HushNMPhotoViewer HushNMWeakTableBox HushNTCheckTap HushNTEntryTap HushNTFanPaiController HushNTFindTargetController HushNTFormController HushNTSkipListController HushPatch HushPrivacyAlbumGrantTap HushPrivacyNavController HushQPBarView HushQuickPhraseUI HushRecallTapDelegate HushRecallTapTarget HushRiskCell HushRiskListController HushRiskReportController HushRiskTap HushSettingsPanel HushSpyCell HushSpyListController HushStalkAvatarView HushStalkDetailController HushStalkListController HushStalkMaintCell HushStalkTapProxy HushStalkTargetCell HushSwitchCell HushSwitchItem HushTabLPTap HushTabLongPressSettings HushTrackMapCardVC HushTrackMarkerView HushVLocPlainLocation HushVanCell HushVanTap HushVanishedController HushVisitClearLP HushWindowHelper HushaPhotoViewer HushaState
```

## 附录 C · 原始数据文件（同目录 raw/ 与 android/）
- raw/ios_binaries_inventory.txt、ios_classes.txt、originalhush_symbols.txt（549）、originalhush_strings.txt、ios_hook_functions.txt、ios_feature_groups.txt、recovered_classes.txt、our_modules.txt
- android/模块解析.md、模块索引.md、EXCLUDED.md
