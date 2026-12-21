# EXP220 (076ALBUMCITY220) 表情 pill 再隐藏 + 属性链路诊断
- 219 真机: 属性仍未出现, 表情仍在。
- 表情原因: 206 为救闪视频封面改成"绝不隐藏任何 UIImageView" -> 纯图片表情 pill 也被放行。220: 只对"小 pill 容器(40x40 内)里的图片"隐藏, 大头像/封面不动。
- 属性原因未定: 220 在 attr 分支加诊断: v220 attr-branch uid/attr/labels、v220 attr-no-anchor、v220 inline-attr old->new; 用于定位是"分支没进/锚点没找到/追加被覆盖"。
