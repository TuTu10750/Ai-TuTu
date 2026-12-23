# BluedHush EXP283 还原方案与 FLEX 实测规格
日期 2026-12-23。三块 UI 以原版运行时 FLEX 实测为准。复用 BHSpyWatch.m 现有函数，不新增并行路径、不造轮子。

## A 列表属性（身边）
容器 = BDNearbyListPublicUserInfoView 下 height15 且底色黑5%(0,0,0,0.05) 的 UIView。圆角4连续四角, 高15, 宽随内容上限168, 左右留白4, clipsToBounds=YES, Masonry约束(勿硬改 frame)。
属性标签 12pt / #777(0.466667) / 单行左对齐 / 透明底; leading=前一颗.trailing+2, top/bottom=容器。分隔图 6x15 nearby_list_age_height_weight_space_light。
复用 SWDecorateCellInner: 取该容器, addSubview 属性 label(tag HURO), 加约束并按需扩宽宽上限。禁止 contentView 顶层自绘, 禁止改宿主 frame。

## B 主页
容器 Blued.BDPersonInfoTagScrollView (UIScrollView) frame(15,0,302,18) 透明 clips=YES。标签为小药丸 12pt 白字a0.8 白底a0.1 高18 圆角4 间距6。属性接最后一颗同款。
复用 SWHomeRoleDraw: 加进该 ScrollView, 去掉 header 顶层自绘与猜昵称。

## C 私聊顶部资料行
单 UILabel 10pt 紫色 RGB(0.757,0.231,1)=#C13BFF 约2行 透明底 居中。文本 角色 · N岁 / Hcm Wkg / yyyy-MM-dd HH:mm。
复用 SWChatLineDraw 改样式与格式, uid 从 init 钩子取。

## D 复用原则
只改 SWDecorateCellInner / SWHomeRoleDraw / SWChatLineDraw 三处。layoutSubviews 只改 frame 或约束, 禁止 addSubview。每版: 编译 -> sha 核对 -> 覆盖 Tweaks/HushC/BluedHush.dylib -> 重启测。

## E 待真机微调
主页圆角暂4; 私聊对齐暂居中; 列表宽上限(扩哪条约束)需真机验证。

## F 交接与下一步
- 新会话先读本文件 + HANDOFF-2026-12-23.md + memory 2026-12-23 日志。
- 下一步: 按 A/B/C 改上述三处函数出 EXP283, 编译测试版; 每版更新本文件与 MANIFEST-exp283.md。
- 会话轮数铁律: 80 轮启动收尾, 90 轮冻结功能, 95 轮前完成 GitHub 推送与新会话交接。
- 预览: workspace/preview_blued.html (三块静态还原预览)。
