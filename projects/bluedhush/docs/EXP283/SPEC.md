# BluedHush EXP283 还原方案与 FLEX 实测规格（v2 修正版）
日期 2026-12-23。三块 UI 以原版运行时 FLEX 实测为准。复用 BHSpyWatch.m 现有函数，不新增并行、不造轮子。

## A 列表属性（身边）
结构 = 一整颗灰胶囊，字与字之间夹斜向分隔图。
- 容器 = BDNearbyListPublicUserInfoView 下、height15、底色黑5%(0,0,0,0.05) 的 UIView；圆角4连续四角、clipsToBounds=YES、Masonry约束、宽随内容上限168、左右留白4。
- 字：12pt / #777(0.466667) / 单行 / 左对齐 / 透明底。
- 分隔：6x15 斜向分隔图 `nearby_list_age_height_weight_space_light`，**纯白色，方向左下→右上（/）**。
- 属性=末尾一颗，与其余 label 同级同容器。

## B 主页
- 容器 Blued.BDPersonInfoTagScrollView (UIScrollView) frame(15,0,302,18) 透明 clips=YES。
- 结构 = 一整条带子：白底α0.1(1,1,1,0.1)、高18、字 12pt 白字α0.8(1,1,1,0.8)。
- 字间**也是斜向分隔，但线是灰色**。
- 属性=末尾一颗。

## C 私聊顶部资料行
单 UILabel 10pt 紫色 RGB(0.757,0.231,1)=#C13BFF 约2行 透明底 居中；文本 角色 · N岁 / Hcm Wkg / yyyy-MM-dd HH:mm。

## D 复用原则
只改 SWDecorateCellInner / SWHomeRoleDraw / SWChatLineDraw 三处。layoutSubviews 只改 frame 或约束，禁止 addSubview。每版: 编译 -> sha 核对 -> 覆盖 Tweaks/HushC/BluedHush.dylib -> 重启测。

## E 待真机微调
主页圆角暂4；私聊对齐暂居中；列表/主页斜杠精确长度与位置需真机比对。

## F 交接与下一步
- 新会话先读本文件 + HANDOFF-2026-12-23.md + memory 2026-12-23 日志。
- 下一步: 按 A/B/C 改三处函数出 EXP283；每版更新本文件与 MANIFEST-exp283.md。
- 会话轮数铁律: 80 轮收尾, 90 轮冻结功能, 95 轮前完成 GitHub 推送与交接。
- 预览: workspace/preview_blued.html。

## G 样式可配置（用户后续要换风格）
把 标签样式 抽成配置：底色、圆角、高、字号、字色、分隔线(颜色/方向/宽度)。属性 label 是自绘可任意改；年龄身高体重那排是宿主原生，换整体风格需我们接管重绘或用开关切换。后续换风格只改配置，不动结构。
