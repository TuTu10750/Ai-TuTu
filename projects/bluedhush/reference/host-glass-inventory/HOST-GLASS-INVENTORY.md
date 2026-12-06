# HOST-GLASS-INVENTORY · Blued 7.50.3 主界面液态玻璃化只读清点

- 目标 App：Blued X（上小蓝遇见有趣的人）7.50.3，`com.danlan.xiaolan`
- 样本：`Blued X-上小蓝遇见有趣的人_7.50.3_decrypted.ipa`（仅解包读取，未改包、未编译、未真机运行）
- 构建信息：`DTSDKName=iphoneos26.2`、`DTPlatformVersion=26.2`、`MinimumOSVersion=13`、`DTXcode=2630`
- 可执行文件：`Payload/Blued.app/Blued`，161,699,808 字节，ObjC 类 14,839 个
- 分析方式：Mach-O 只读解析（`__objc_classlist` / `__objc_selrefs` / `__objc_classrefs` / `__objc_stubs` / dyld bind）+ arm64 反汇编（capstone）逐方法取选择器、类引用、字符串；nib 仅做类名扫描
- 证据分级：**✅ 已证实**＝二进制里有直接证据（ivar 类型 / 选择器调用 / 符号）；**⚠️ 未证实**＝推断或样本未覆盖

> 本文只回答“现状是什么、能不能垫玻璃、大概多难”，不含实现代码；宿主文件零改动。

---

## 0. 一句话结论

**主界面没有任何一处已经在用液态玻璃。** 整个 App 里 `UIGlassEffect` / `UIGlassContainerEffect` 只在 Lynx 渲染引擎的 `LynxUIBlurView` 里出现（✅ 已证实），主 Tab 的底栏、导航栏、身边、消息、我的、弹窗、悬浮全部是**纯色 / 图片 / 渐变 / 传统 UIBlurEffect** 四类背景。七个面**都能垫** `UIVisualEffectView + UIGlassEffect`（iOS 26+），但底栏/导航/弹窗/悬浮是低成本，身边/消息/我的是中高成本（卡片不透明，必须先做透明化）。

---

## 1. 总表（按面）

| # | 面 | 主要类（方法数） | 背景怎么画 | 现有磨砂 | 能否垫液态玻璃 | 难度 | 证据 |
|---|---|---|---|---|---|---|---|
| 1 | 底栏 | `BluedBaseTabbarController`(6) / `BluedTabBar`(96) / `BDTabBarItem`(78) | UITabBar 外观清零 + 自定义底栏纯色 `ColorMid01` + 1px 分隔线 `ColorMid11_05` | 无 | **能**：底栏背景色位置插玻璃，图标文字不动 | 低 | ✅ |
| 2 | 导航栏 | `BluedBaseViewController`(81) / `BDNavigationBarBaseView`(48) / `BDNewNavigationView`(46) / `BDCustomNavigationView`(36) | 主 Tab：纯色 `Color_B`；登录/设置：白色 + `UIVisualEffectView` 磨砂；附近/消息：`ColorMid01` + `CAGradientLayer`；我的：渐变层 | **部分有**（仅 `BDNavigationBarBaseView`，非主 Tab） | **能**：磨砂导航直接换 `UIGlassEffect`；纯色/渐变导航在 index 0 插玻璃 | 低-中 | ✅ |
| 3 | 身边列表 | `BDNearbyBViewController`(389) / `BDNearbyMakeFriendsController`(171) / `BDNearbyGridView`(86) / `BDNearbyBigGridCell`(26) / `BDNearbyMenu`(42) | 页面继承纯色 `Color_C`；网格卡片 `contentView` 纯色 `Color_B`；头像底部 `CAGradientLayer`；筛选菜单表 `Color_HomePageList`；空态背景图 | 无 | **能**，但卡片不透明，必须先把 cell/contentView 改透明，玻璃放列表容器背后 | 中-高 | ✅（卡片/菜单）/ ⚠️（页面底色是否被单独改过） |
| 4 | 聊天列表 + 消息页 | `BDSessionPageController`(75) / `BDSessionViewController`(402) / `BDSessionCell`(173) / `BDMessageViewController`(598) | 列表：表 + cell 纯色 `ColorMid01`；消息页：`UIImageView` 聊天背景（可换图）+ 表透明/`Color_C` | 无 | **能**：列表清空表/cell 背景；消息页玻璃可替代或叠在背景图下，表已透明 | 中 | ✅ |
| 5 | 我的页面 | `BDMineViewController2`(50，实际 Tab) / `BDMineViewController`(56) / `BDMineHeaderView`(93) | 纯色 `ColorMid01`（旧版 `Color_B`）+ `CAGradientLayer` 底层 + 头部 VIP 渐变卡 | 无 | **能**：玻璃放最底层，渐变层改半透明或移除 | 中 | ✅ |
| 6 | 弹窗 / 菜单 / 底部 Sheet | `BDActionSheet`(60) / `BDBasePopupController`(10) / `BDBasePopupView`(6) / `BDFollowSheetView`(44) / `BDAlertSheetViewController`(23) | 遮罩 `colorWithRed:a` / `colorWithWhite:alpha:`；内容纯色 `Color_B` / `Color_HomePageList`；圆角 mask | 无 | **能**：只换内容容器背景，遮罩保持 | 低 | ✅ |
| 7 | 悬浮按钮 / 浮层 | `BDSignFloatWindow`(41) / `BDHomeBottomFloatingBar`(30) / `BDBaseFloatingLayerView`(18) / `BDNearbyFloatingLayerView`(33) | 签到窗 `clear` + `contentView` 十六进制色；底部条纯图片；广告浮层 `imageView` + 遮罩按钮 | 无 | **能**：`contentView` 背景换玻璃，尺寸小、影响面小 | 低 | ✅ |

---

## 2. 逐面证据

### 2.1 底栏（UITabBar + 宿主自定义底栏）

**类与关系**
- `BluedBaseTabbarController`：`UITabBarController` 子类，全 App 主容器（`AppDelegateModel.mainTabBarController`）。✅
- `BluedTabBar`：宿主自己的底栏视图，`AppDelegateModel` 持有 `_tabbarView`，并 `mainTabBarController.tabBar addSubview:` 塞进系统 UITabBar 里。✅
- `BDTabBarItem`：单个 item，从 `BDTabBarItem.nib` 加载，图标/选中图标/动画图/角标都在这里。✅
- `BDTabBarConfig`：纯配置类，0 方法。✅

**背景怎么画（✅ 已证实）**
- `BluedBaseTabbarController.viewDidLoad`：取 `tabBar.standardAppearance` → copy → `clearColor` 生成图片 → `setBackgroundImage:`；再 `clearColor` → `setShadowImage:`。**系统 UITabBar 背景和阴影被清空**。
- `BluedTabBar.initWithIsTouristsMode:`：`ColorMid01` → `setBackgroundColor:`，随后 `addTopSeparateLine`。
- `BluedTabBar.addTopSeparateLine`：`ColorMid11_05` → `CGColor` → `layer addSublayer:`，即 1px 顶部分隔线。
- `BluedTabBar.p_changeTheme`：`ColorMid01` → `dynamicView setBackgroundColor:`，跟随主题切换。
- 结论：**纯色主题色 + 分隔线**；没有图片背景、没有磨砂。

**能不能垫玻璃 / 难度**
- 能。`BluedTabBar` 是普通 UIView，背景色位置插 `UIVisualEffectView(UIGlassEffect)` 到 index 0，item 图标/文字保持在上层即可；UITabBar 本身已透明，不会挡。
- 难度：**低**。唯一注意点：底栏下方是内容页，玻璃要能采样到内容，内容页根部不能有不透明大底。

---

### 2.2 导航栏

宿主有两套导航实现，主 Tab 和登录/设置不是同一套：

| 实现 | 使用方 | 背景 | 磨砂 | 证据 |
|---|---|---|---|---|
| `BluedBaseViewController` 的 `navigationView`（普通 UIView） | 主 Tab 根 VC：`BDNearbyBViewController`、`BDSessionViewController`、`BDMessageViewController`、`BDSessionPageController` 等 152 个子类 | `Color_C` 页面底 + `Color_B` 导航底 + `Color_Y` 状态栏底 | 无 | ✅ |
| `BDNavigationBarBaseView` | `BDCommonBaseViewController`（仅 7 个子类：登录/国家码/设置类） | `whiteColor` 底 + `UIVisualEffectView`（`effectWithStyle:` + `initWithEffect:` + `setAlpha:`） | **有** | ✅ |
| `BDNewNavigationView` | 附近页、消息 Tab 容器 | `ColorMid01` + `bgView` + `bgMaskView` + `CAGradientLayer`（`_gradientLayer` / `_bgLayer`） | 无（渐变） | ✅ |
| `BDCustomNavigationView` / `BDMineTransNavView` | 我的页 | `CAGradientLayer` 插到 index 0 + 透明 collectionView | 无（渐变） | ✅ |

**关键证据**
- `BluedBaseViewController.viewDidLoad`：`Color_C` → `view setBackgroundColor:`；`Color_B` → `navigationView setBackgroundColor:`；`Color_Y` 状态栏视图。✅
- `BDNavigationBarBaseView.p_navBaseViewConfig`：`whiteColor` → `setBackgroundColor:`；`effectWithStyle:` → `initWithEffect:` → `setAlpha:` → `addSubview:`；ivar `_mEffectView @"UIVisualEffectView"`、`_mNeedBlur B`。✅
- `BDNewNavigationView.setupUI`：`ColorMid01` → `setBackgroundColor:`；`bgView` / `bgMaskView` / `gradientLayer` 逐层 addSubview；`layoutSubviews` 里设置 `bgLayer setLocations:`。✅
- `BDCustomNavigationView.setupViews`：`gradientLayer` 插入 index 0，collectionView `clearColor`。✅
- 主 Tab 根 VC 全部 `setNavigationBarHidden:YES`（`AppDelegateModel.p_setMainTabBarControllersForNormal:`），所以看到的是上面这套自定义导航。✅

**能不能垫玻璃 / 难度**
- `BDNavigationBarBaseView`：**最容易**，现成 `UIVisualEffectView`，把 `UIBlurEffect` 换成 `UIGlassEffect` 即可（iOS 26+ 判断）。
- `BluedBaseViewController` 纯色导航：在 `navigationView` index 0 插玻璃，保留标题/左右按钮。
- `BDNewNavigationView` / `BDCustomNavigationView`：玻璃放 index 0，渐变层改半透明或去掉，否则玻璃被渐变盖住。
- 难度：**低-中**（渐变导航要处理层次）。

---

### 2.3 身边列表（附近的人 网格/列表）

**类结构（✅）**
- `BDNearbyBViewController`（389 方法）：身边 Tab 根 VC，继承 `BluedBaseViewController`。
  - 子页：`_aroundChildVC @"BDNearbyMakeFriendsController"`（交友）、`_meetingChildVC @"BDNearbyDynamicPageViewController"`（动态）、`_groupChildVC @"BDNearbyGroupBViewController"`（群组）。
  - 导航：`_newNavigationView @"BDNewNavigationView"`、`_navigationBgView0/1 @"UIView"`、`_navigationHeader @"BDNavigationHeader"`。
- `BDNearbyMakeFriendsController`（171）：交友列表容器，`p_setupUI` 里加 `subPageVC`；空态用 `bgImageView` + `imageNamed:` + `Color_L` 文案。
- `BDNearbyGridView`（86）：单个头像网格，`avatarImageView` + `gradientImageView` + `_gradientImageViewLayer @"CAGradientLayer"`（头像底部渐变）+ 在线/直播/距离/标签。
- `BDNearbyBigGridCell`（26）：四宫格容器，`awakeFromNib` 里 `contentView` 设 `Color_B`。
- `BDNearbyListTableViewCell`（32）：列表样式，nib 加载 + 用户信息子视图。
- `BDNearbyMenu`（42）：筛选下拉菜单，`tableView` 设 `Color_HomePageList`。

**背景结论**
- 页面本身没有在 `viewDidLoad`/`p_initUI` 里设整页背景色，继承 `BluedBaseViewController` 的 `Color_C`（✅ 调用链）；导航区 `clearColor` + 渐变（✅）。
- 网格卡片是**不透明纯色 `Color_B`**（✅）；列表 cell 自身未设背景，内容子视图另算（⚠️ 具体子视图底色未逐个数）。
- `isClearBackgroundColor` 属性存在（✅ ivar/property），但样本里没找到调用点（⚠️ 用途未证实，可能给“身边页背景”开关预留）。

**能不能垫玻璃 / 难度**
- 能。玻璃放在列表容器/滚动视图背后，但**必须先把 `BDNearbyBigGridCell.contentView`、`BDNearbyGridView` 自身背景改透明**，否则玻璃完全被卡片盖住。
- 难度：**中-高**。卡片数量多、头像渐变/标签/直播态都在卡片内，透明化后要重新做对比度和描边。

---

### 2.4 聊天列表与消息页

**聊天列表（消息 Tab）**
- `BDSessionPageController`（75）：消息 Tab 容器，`BDNewNavigationView` + `mScrollView` + 子 VC `BDSessionViewController`。✅
- `BDSessionViewController`（402）：会话列表，`viewDidLoad` 里 `mainTableView` 设 `ColorMid01`，注册 `BDSessionCell`。✅
- `BDSessionCell`（173）：`p_setupUI` 第一句就是 `ColorMid01` → `setBackgroundColor:`。✅
- `BDSessionBackgroundManager` / `BDSessionBackgroundCell`：会话背景管理（设置页用），说明宿主已有“聊天背景”能力。✅（类存在）/ ⚠️（主列表是否也套背景图未证实）

**消息页（单聊）**
- `BDMessageViewController`（598）：`initWithSessionType:sessionId:...`，`_mainTableView @"BDMessageTableView"`，`_keyBoard @"ChatKeyBoardModel"`。✅
- 背景：`_sessionBackgroundView @"UIImageView"`（✅ ivar）；`viewDidLoad` 里 `clearColor` → `sessionBackgroundView setBackgroundColor:`，再 `insertSubview:belowSubview:` 到表下面；`viewWillAppear` 里按会话 `setImage:`（自定义聊天背景）。✅
- 表：临时会话 `clearColor`，普通会话 `Color_C`。✅

**能不能垫玻璃 / 难度**
- 列表：清空 `mainTableView` 和 `BDSessionCell` 的背景，玻璃垫在表后面；难度 **中**。
- 消息页：表已经是透明/可透明，玻璃可以替代 `sessionBackgroundView` 或垫在它下面；输入框、键盘、底部工具条要单独处理；难度 **中**。
- 注意：聊天背景图是产品功能，玻璃化不能直接删掉 `sessionBackgroundView`，要做“玻璃底 + 可选图片叠加”的兼容。

---

### 2.5 我的页面

- 实际 Tab 使用的是 `BDMineViewController2`（`AppDelegateModel._mineViewController3` 的类型就是它，命名有历史包袱）。✅
- `BDMineViewController2.setupUI`：`ColorMid01` → `view setBackgroundColor:`；`collectionView` + `navView @"BDMineTransNavView"`；ivar `_bgGradientLayer @"CAGradientLayer"`。✅
- 旧版 `BDMineViewController.viewDidLoad`：`Color_B` → view；`collectionView clearColor`；`_layer @"CAGradientLayer"` 插到 index 0。✅
- `BDMineHeaderView`（93）：头像/资料/统计/VIP 卡；`p_setupVipCardData:` 里对 `bVipDetailView` 设 `Color_X`，VIP 卡用渐变层（`removeFromSuperlayer` + 重新加）。✅

**能不能垫玻璃 / 难度**
- 能。玻璃放页面最底层（`view` index 0），渐变层改半透明或去掉；collectionView 及 header 卡片要不透明，玻璃只在卡片缝隙/页面边缘透出。
- 难度：**中**（渐变层和头部卡片层次多）。

---

### 2.6 弹窗、菜单、底部弹出层（Sheet）

| 类 | 背景 | 证据 |
|---|---|---|
| `BDActionSheet`(60) | 自身 `clearColor`；`backgroundView` 用 `colorWithRed:green:blue:alpha:` + `setAlpha:` 做遮罩；`contentView` 用 `Color_B`；圆角用 `bezierPathWithRoundedRect` + `layer.mask` | ✅ |
| `BDBasePopupController`(10) | `setupSubviews`：`colorWithWhite:alpha:` → `view setBackgroundColor:`（半透明遮罩） | ✅ |
| `BDBasePopupView`(6) | `initWithFrame:`：`colorWithWhite:alpha:` → 自身背景 | ✅ |
| `BDFollowSheetView`(44) | `awakeFromNib`：`Color_B` → `mainView` | ✅ |
| `BDNearbyMenu`(42) | `tableView` → `Color_HomePageList` | ✅ |
| `BDAlertSheetViewController`(23) | `UITableView` 承载选项 | ✅ |

**能不能垫玻璃 / 难度**
- 能。只换 `contentView` / `mainView` 的背景，遮罩层保持半透明黑/白不动；圆角 mask 继续用。
- 难度：**低**。弹窗是独立小容器，玻璃采样的是弹窗后面的页面，效果最明显。

---

### 2.7 悬浮按钮 / 浮层

| 类 | 形态 | 背景 | 证据 |
|---|---|---|---|
| `BDSignFloatWindow`(41) | 独立 `UIWindow`（`setWindowLevel:`、`setRootViewController:`），签到/看视频任务浮窗 | 自身 `clearColor`；`contentView` 用 `bd_colorWithHexStr:alpha:`；`bd_addRoundedCorners:` | ✅ |
| `BDHomeBottomFloatingBar`(30) | 首页底部悬浮条（关注/发布/聊天三个入口） | 纯图片按钮，无背景色调用 | ✅ |
| `BDBaseFloatingLayerView`(18) | 广告浮层基类 | `imageView` + `maskBtn`，图片本身是背景 | ✅ |
| `BDNearbyFloatingLayerView`(33) | 身边页浮层 | `imageView` + `maskBtn` + `vipBtn`，图片背景 | ✅ |

**能不能垫玻璃 / 难度**
- 能。`BDSignFloatWindow.contentView` 和浮层容器换成玻璃；纯图片浮层（`BDBaseFloatingLayerView`）需要把图片改成内容图、背景交给玻璃。
- 难度：**低**（面积小、层级浅）。

---

## 3. 全 App 的“玻璃能力”现状

- 二进制链接了 `UIGlassEffect`、`UIGlassContainerEffect`（✅ 符号表）。
- 唯一使用点：`LynxUIBlurView`（Lynx 渲染引擎的模糊视图）：
  - 属性 `glassStyle` / `glassTintColor` / `glassInteractive`（✅）
  - `createEffectForCurrentMode`：`glassStyle` → `effectWithStyle:` → `setInteractive:` → `setTintColor:` → `createGlassContainerEffect`（✅）
  - `createGlassContainerEffect`：`new` + `spacing` + `setSpacing:`（✅）
- 2,001 个 UI 相关类（44,169 个方法）的逐方法扫描里，没有发现主界面类加载 `UIGlassEffect` 类引用（✅ 抽样；755 个类有玻璃/模糊/背景类选择器命中记录）。走 `effectWithStyle:`（即 `UIVisualEffectView` + `UIBlurEffect` 路径）的只有 `BDNavigationBarBaseView`、`BDMapBlurBaseView`、`BDChatImageCell`、`BDChatVideoCell`、`BDStarRateAlertView`、`BDChatInfoCardView`、`ZXSDKAlertView`、`LynxUIBlurView` 等少数类（✅ 选择器证据）。
- nib 里只有 3 个包含 `UIVisualEffectView`：`BDChatExchangePhotoContentView.nib`、`BDCircleFounditionApplyJoinView.nib`、`BDSuperExposureHeaderCell.nib`，都不是主界面（✅）。
- ⚠️ 未证实：14,839 个类的**全量**交叉引用（本次只对 2,001 个 UI 相关类（44,169 个方法）做了逐方法类引用扫描；其余 12,838 个非 UI 类/工具类未逐一扫）。

---

## 4. 改造优先级建议（只排序，不含代码）

1. **弹窗/Sheet/悬浮**：容器独立、背景单一，先做能快速看到玻璃效果，风险最低。
2. **底栏**：系统 UITabBar 已透明，只需换 `BluedTabBar` 背景，影响面可控。
3. **导航栏**：`BDNavigationBarBaseView` 直接换 effect；`BluedBaseViewController` 纯色导航插玻璃。
4. **消息页**：表已透明，玻璃可替代/叠加背景图，注意输入区。
5. **聊天列表**：清 cell 背景，玻璃垫表后。
6. **我的**：先处理渐变层和头部卡片，再垫玻璃。
7. **身边**：最后做，卡片最多、透明化改动最大。

---

## 5. 未闭合项（明确标注）

1. `ColorMid01` / `Color_B` / `Color_C` / `Color_L` / `Color_HomePageList` 等主题色的**具体 RGB/深浅模式值**未取值（需要运行时或主题表，未证实）。
2. `BDNearbyBViewController.isClearBackgroundColor` 的调用方/用途未找到（⚠️ 可能是“身边页背景”开关的预留）。
3. `BDSessionBackgroundManager` 在主会话列表是否也生效未证实（目前只确认消息页 `sessionBackgroundView` 会换图）。
4. 2,001 个 UI 相关类之外的 12,838 个类未做 `UIGlassEffect` 全量交叉引用（⚠️）。
5. 所有结论来自静态反汇编，**未做真机/模拟器渲染验证**；玻璃叠加后的实际对比度、性能、滚动掉帧未测。
6. `BluedTabBar` 的 item 图标来自主题配置（`normalImages`/`selectedImages`/`animationImages`），具体资源名未逐个列出（⚠️）。

---

## 6. 附件

- `class-inventory.csv`：39 个关键类的 surface / role / super / 方法数 / 关键 ivar / 选择器证据 / 类证据
- `class-family-inventory.txt`：386 个相关类族（TabBar / Navigation / Nearby / Session / Mine / Popup / Float）的 super 与方法数
- `selectors-glass-blur.txt`：glass / blur / effect / background 相关选择器全量摘录（420 行）
- `evidence/01-tabbar.txt` ~ `08-lynx-glass.txt`：逐方法调用链原始证据
