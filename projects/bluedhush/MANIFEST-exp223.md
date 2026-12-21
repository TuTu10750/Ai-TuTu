# EXP223 (076ALBUMCITY223) 属性 label 在 decorate 当场创建(容器内)
- 222 真机: 无 v222 日志 -> 那段在 sw_cellLayout 里没被执行(宿主未再触发 layout / attr 关联时序)。
- 223: 把"在 KG 同一父容器并排加属性 label(tag12902)"移到 decorate(已证明每行都跑, 有 v220 attr-branch 日志), 直接创建/更新; 不改宿主文本。
- 日志 v223 attr-branch + v223 chip-in-container x/y/w/h/font。
