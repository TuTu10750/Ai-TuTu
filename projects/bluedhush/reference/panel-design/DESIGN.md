# BluedHush 面板设计（DESIGN.md · PANEL-REGROUP-20261209 更新）

> 注：任务书里的 `~/workspace/bluedhush-design/DESIGN.md` 在本会话的机器与沙箱上都不存在，
> 本文件建在仓库内 `projects/bluedhush/reference/panel-design/DESIGN.md`，作为可审的设计底稿。

## 面板结构

- 主面板：5 个分类球（消息 / 去广 / 特权 / 相册 / 增强），点分类球展开该分类下的功能球。
- 分类球标签 ≤2 字；功能球 48pt，展开半径按球数走：`n >= 7` → 110pt，否则 100pt。
- 展开动效 520ms / 45ms 延迟 / Q 弹曲线；舞台边缘夹回左右 28px、上下 28px。本轮均不动。

## 去广分类（本轮：13 个单开关 → 6 个页面球）

| # | 页面球（2 字） | 包含的底层开关 key |
|---|---|---|
| 1 | 身边 | `BHSwitch_no_nearby_ad`、`BHSwitch_no_dating_banner`、`BHSwitch_no_carousel`、`BHSwitch_no_nearby_list_ad` |
| 2 | 聊天 | `BHSwitch_no_official_acct`、`BHSwitch_no_call_module`、`BHSwitch_no_session_call_card`、`BHSwitch_no_chat_heart` |
| 3 | 我的 | `BHSwitch_no_mine_vip`、`BHSwitch_no_mine_service` |
| 4 | 访客 | `BHSwitch_no_visitor_ad` |
| 5 | 开屏 | `BHSwitch_no_splash` |
| 6 | 底栏 | `BHSwitch_clean_tabbar` |

- 页面球点击：该组未全开 → 整组全开；已全开 → 整组全关（不出现“只开其中一个”）。
- 页面球状态：整组全开才亮（内圆点满 + 1.06 倍），无半开态。
- 底层 `BHSwitch_*` key 不改名、不迁移；`BHAllKeys()` 不变；各 hook 读取的 key 与合并前逐字节一致。
- 6 个球走 `n < 7` 分支（半径 100pt），弧距约 105pt，不再叠球。

## 其余分类（本轮不动）

- 消息：防撤、标签
- 特权：SVIP、全开
- 相册：保存
- 增强：轨迹、调试（`BHSwitch_flex_debug`，默认关）

## 明确不动

- 颜色 / 字号 / 圆角 / 动效 token
- 白块相关代码（header 277 现状）
- FLEX 相关（默认关、网络监听强制关）
