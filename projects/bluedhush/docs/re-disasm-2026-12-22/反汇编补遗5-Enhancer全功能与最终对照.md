# 反汇编补遗 5 · 全部挖穿：Enhancer 全套功能键 + 两处“底”结论（2026-12-22 第六轮）

---

## 1. BluedEnhancer 2.21.1 的全功能开关（`HeIs*Enabled`，共 70 项）
```
HeIsBypassVertifyEnabled
HeIsChatHeaderInfoEnabled
HeIsChatQuickAlbumEnabled
HeIsChatQuickPhraseEnabled
HeIsDeFuzzAvatarEnabled
HeIsDisablePluginDetectEnabled
HeIsEnhanceProfileEnabled
HeIsFlashTextToNormalEnabled
HeIsFlipModeEnabled
HeIsFloatingSettingsEnabled
HeIsListRoleTagEnabled
HeIsLocalVIPEnabled
HeIsMapAvatarClearEnabled
HeIsNearbyAlbumEnabled
HeIsNearbyColumnsEnabled
HeIsNearbyDefaultDistanceEnabled
HeIsNearbyOnlineEnabled
HeIsNoCallHeaderEnabled
HeIsNoChatBigEmojiEnabled
HeIsNoChatSafeTipEnabled
HeIsNoChatScreenshotLimitEnabled
HeIsNoFloatingAdEnabled
HeIsNoFollowCardEnabled
HeIsNoHeartProgressEnabled
HeIsNoLiveRecommendEnabled
HeIsNoMatchEmojiBarEnabled
HeIsNoMsgSafetyTipEnabled
HeIsNoNearbyBannerEnabled
HeIsNoPassByTipEnabled
HeIsNoPullRefreshAdEnabled
HeIsNoRecallEnabled
HeIsNoRegionTabEnabled
HeIsNoSceneMatchEnabled
HeIsNoSensitivePhotoAlertEnabled
HeIsNoSuperCallBannerEnabled
HeIsNoTabDiscoverEnabled
HeIsNoTabLiveEnabled
HeIsNoWatermarkEnabled
HeIsNoWelcomeH5PopEnabled
HeIsPhotoGalleryEnabled
HeIsPhotoIdentifyEnabled
HeIsPrivacyAlbumEnabled
HeIsProfileNoteEnabled
HeIsQuickNoteEnabled
HeIsRemoveAllAdsEnabled
HeIsRemoveHealthServiceCardEnabled
HeIsRemoveLiveServiceCardEnabled
HeIsRemoveMineBannerEnabled
HeIsRemoveMineServiceCardEnabled
HeIsRemoveMineVipEntryEnabled
HeIsRemoveMineWalletEnabled
HeIsRemoveNearbyLiveEnabled
HeIsRemoveOtherServiceCardEnabled
HeIsRoleFilterEnabled
HeIsShowHistorySnapEnabled
HeIsShowRealDistanceEnabled
HeIsShowRealIPLocationEnabled
HeIsShowRealOnlineEnabled
HeIsSnapImgToNormalEnabled
HeIsSnapVideoToNormalEnabled
HeIsSpoofBundleVideoEnabled
HeIsSpyStationEnabled
HeIsTrackPhysicalEnabled
HeIsTrackUserEnabled
HeIsUnblockAlbumSaveEnabled
HeIsUnlockVisitDeleteEnabled
HeIsUnlockVisitorEnabled
HeIsViewBlockedProfileEnabled
HeIsVirtualLocationEnabled
HeIsWeChatTextBubbleEnabled
```
→ 这款成品（第二套实现）覆盖：身边相册/列布局/在线/默认距离、聊天快捷相册/快捷短语/备份、翻转模式(Flip)/翻转相册轮播、主页增强、本地 VIP、去广告/去悬浮广告、去聊天气泡大表情/安全提示/截屏限制、插件检测绕过、验证绕过、头像去模糊、地图头像清除、列表角色标签等。

## 2. Enhancer 相册实现架构（挖到类/属性/手势级）
- 属性（runtime 类型）：`_strip` = **UICollectionView**、`_viewer` = **UIViewController(weak)**
- 相关类：`HeIsAlbumStripView`、`HeIsCardAlbumStripView`（卡片条）、`HeIsAlbumViewerController`（查看器）、`HeIsAlbumViewerPanDelegate`、`HeIsFlipPhotoCarousel`（翻转轮播）、`HeIsFlipPhotoProgress`、`HeIsGallerySortTarget/SearchTarget`
- 手势：`HeIsAlbumDoubleTap:`、`HeIsAlbumPan:`、`HeIsAlbumPinch:`（双击 / 拖动 / 缩放）
- 存储：`AlbumCache.plist`
→ **实现差异**：Hush 系用 `UIScrollView` + 手算 frame（54×54/步进60/圆角8/顶5）；**Enhancer 用 `UICollectionView` + 自定义布局 + 手势**。要"完美显示 + 点击滑动"，Enhancer 的 collection 方案更接近原生滚动体验，值得抄结构。

## 3. 行高机制 —— 已到“底”（结论不变，补强证据）
- `_HushNARowExtraHeight`：返回**相册条自身高度**（>0.5 才加，上限计数 39），非固定值。
- `purify.nearby.heightForRow` 该字符串在整个二进制中**没有任何指针引用（0 处）** → 它是**配置面板里声明的键**，运行逻辑不读它；真正行高走“条高”函数。
→ 行高这条**已经挖穿**：**先建条→取条高→加到行高**。

## 4. 5.19.4 `HushNAStripView` 二进制结构（诚实交代边界）
- 解析该类 `class_ro_t`：`baseMethods = null` → **本类方法表为空，方法实现位于 category / 相对方法列表**（chained fixups + 相对列表，普通解析器读不到）。
- 但几何常量在二进制 `__const` 中各有 1 处：`54.0`、`8.0`、`5.0`（`60.0` 未以独立 double 出现，疑由 54+6 计算或存为整型）。
- 结合 `BluedHushRE-recovered`（5.19 同族源码）`HushNAStripView.m` 内嵌原始反汇编：**54×54 / 步进60 / 圆角8 / 顶5 / 间隔6** 可信且一致。
→ 该项“挖到可挖的底”：**源码级数值确定**；再往二进制逐条，需要“脱链+category 方法表”专用的 class-dump 工具，普通 r2 在 chained fixups 上受限。

## 5. 三成品最终对照
| 维度 | Hush 5.19 | Hush 5.19.4 | Enhancer 2.21.1 |
|---|---|---|---|
| 类数 | 76 | 82 | 61(HeIs*) |
| 开关 | 96 | 101 | 70 个 HeIs*Enabled |
| 相册条实现 | UIScrollView 手算 | UIScrollView 手算 | UICollectionView + 自定义布局 |
| 手势 | 点击 | 点击 | 双击/拖动/缩放 |
| 行高 | 条高动态 | 条高动态 | （UICollectionView 自定布局） |

## 6. 归档
`raw/enh_switch_keys.txt`（70）· `raw/enh_all_symbols.txt` · `raw/narow_extra.asm` · `raw/role_refresh_info_row.asm` · `raw/cover_core.asm` · 以及前几轮 `orig_switch_keys/purify/hush_storage`。

## 7. 最终缺口（只剩“工具受限”类，非内容缺失）
1. chained-fixups 下的 category 方法体逐条（HushNAStripView 等）——需 class-dump/脱链表工具，r2 受限。
2. jadx 个别 `Method not decompiled`（安卓大方法）——需逐类 `--show-bad-code`。
以上均属“已定位、可继续但需换工具”，不是未挖到的未知功能。
