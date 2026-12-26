# 「我们的风格」标签 制作规范（照此文字可一模一样复刻）

> 主插件 BluedHush 的标签风格。列表 / 主页都用同一套。单位 pt（iOS 逻辑点）。

## A. 总览（两个元素）
1. **玻璃信息条**：一整条圆角胶囊，装 `年龄岁 · 身高cm · 体重kg · 身材 · 属性`。
2. **签名行**：玻璃条**下一行**的文字，无底色，字体+白色高光。

## B. 玻璃信息条（逐项实数）
- **形状**：单个 UILabel（圆角裁切）。高度 **18**；圆角 **7**（kCACornerCurveContinuous 连续曲率）；`clipsToBounds = YES`。
- **宽度**：文字宽 + **12**（左右各 6 内边距，文字居中）；即 `w = ceil(textWidth) + 12`。
- **底色填充**：RGBA(0.93, 0.95, 1.0, 0.90)（≈ rgba(237,242,255,0.90)，淡蓝白、微透）。
- **竖向渐变（凹凸/凸起感）**：CAGradientLayer 覆盖整块，颜色 **白 α0.60（顶） → 白 α0.12（底）**，locations 默认线性，startPoint(0,0) → endPoint(0,1)（上到下）；圆角 7。作用：上亮下暗 → 像凸起的玻璃。
- **边框**：宽 **1.0**，颜色 **纯白 α0.85**。
- **动态高光扫过**：一条 **宽=胶囊宽×50%**、高=18 的横向渐变条：颜色 **白 α0 → 白 α0.55 → 白 α0**，locations **0 / 0.5 / 1**，水平 startPoint(0,0) → endPoint(1,0)。
  - 动画：`position.x` 从 **-25%宽** 平移到 **125%宽**，时长 **2.2s**，线性(linear)，`repeatCount = 无限`；被胶囊圆角裁切。
- **文字**：
  - 字体 **11pt Regular**（UIFont systemFontOfSize:11 weight:Regular）
  - 颜色 **白 α0.33 灰 ≈ #545454**（UIColor colorWithWhite:0.33）
  - 单行、居中（NSTextAlignmentCenter）、无自身背景
- **内容与顺序（固定）**：`{年龄}岁 · {身高}cm · {体重}kg · {身材} · {属性}`
  - 分隔符 **" · "**（空格 + 中点 + 空格）
  - 值全部来自宿主**实时文字**（每次布局读取，不是写死）

层级顺序（从下到上）：底色填充 → 竖向渐变层 → 文字 → 动态高光条（最上，裁在圆角内）。文字必须在渐变之上、高光之下或之上都可，但高光不能盖住可读性（α≤0.55 窄条扫过即可）。

## C. 签名行（玻璃条下一行）
- **无底色**（backgroundColor = clear）。
- 字体 **11pt Regular**；颜色 **白 α0.35 灰 ≈ #595959**（colorWithWhite:0.35）。
- **白色高光**：`layer.shadowColor = 白`；`shadowOpacity = 0.9`；`shadowRadius = 2`；`shadowOffset = (0, 0.5)`。
- 位置：紧贴玻璃条**下方约 2~3pt**，左缘与玻璃条左缘对齐；内容为宿主签名原文（实时）。

## D. 布局与宿主关系
- 玻璃条的**竖直位置 = 原信息行同一水平线**；左缘 = 原信息行最左（或最右元素之后）。
- 原宿主信息行的**文字与小分隔图隐藏**（不隐藏其背景容器，避免背景消失/分层）。
- 属性若为空则不显示该段；整条为空则不画。

## E. 等价前端(CSS)实现（预览用，数值一致）
```css
.pill{
  display:inline-flex; align-items:center; height:18px; padding:0 6px;
  border:1px solid rgba(255,255,255,.85); border-radius:7px; overflow:hidden; position:relative;
  background-color: rgba(237,242,255,.90);
  background-image: linear-gradient(180deg, rgba(255,255,255,.60), rgba(255,255,255,.12));
  color:#545454; font:11px/18px -apple-system,system-ui; text-align:center; white-space:nowrap;
}
.pill::after{ content:""; position:absolute; top:0; height:100%; width:50%; left:-50%;
  background:linear-gradient(90deg, rgba(255,255,255,0), rgba(255,255,255,.55), rgba(255,255,255,0));
  animation: sweep 2.2s linear infinite; }
@keyframes sweep{ from{left:-50%} to{left:130%} }
.sig{ font:11px -apple-system,system-ui; color:#595959; text-shadow:0 .5px 2px rgba(255,255,255,.9); }
```

## F. 一句话记住
> 高18、圆角7、淡蓝白底(0.93/0.95/1/0.90)、上白0.6→下白0.12竖向渐变做凸起、1px 白0.85 边、11pt #545454 居中字、内容按 `年龄岁 · 身高cm · 体重kg · 身材 · 属性`；另有一条 50%宽白高光每 2.2 秒从左扫到右；下一行签名 11pt #595959 带白色高光无底。
