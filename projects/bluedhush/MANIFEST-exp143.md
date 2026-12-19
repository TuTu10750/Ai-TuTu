# EXP143 (076ALBUMCITY143)
- Base: EXP142 (源码 0568e064)；只改 `BHScreenshotFix.m`（+ `BHSpyWatch.m` 仅 SWTAG 142→143）
- 问题：聊天页系统截图空白。FLEX 视图层级实锤=聊天页有个**全屏空壳 `BDSecurityView`**（secure 层、无子视图、frame 0,0,440,956 盖在最上层），系统截图时把这块渲染成空白/黑，盖住下面聊天内容。
- 修法（BHScreenshotFix.m 新增 `sf_fixEmpty`）：hook `BDSecurityView layoutSubviews / didMoveToWindow / secure_updateSecure:`；截图开关开时，**若是空壳就把该 view `hidden=YES; alpha=0`**（聊天真实内容 BDMessageTableView 是它的兄弟节点、不受影响）；若之后变成有真实内容（私密照片/视频容器）则恢复 hidden/alpha，**不误伤安全容器**。
- 开关：`BHSwitch_screenshot_off`（BHAllKeys 默认 @YES，即默认开，无需手动开）。
- 铁律未破：只在 BDSecurityView 自身加/挂钩，不对 UIView 全局 method_setImplementation；secure_addSubview 内容转发未被吞（图片视频仍可点）。
- 日志：`[BHScreenshot] tag=076ALBUMCITY143 hide empty security overlay` / `restore security overlay`。
- Build: THEOS=/root/theos make package MODULESFLAGS= ARCHS=arm64 DEBUG=0 FINALPACKAGE=1 -j2 → 成功；tag 143=3 / 142=0
- Trio: deb 885420 sha `5fc3ee5e…35f06` | dylib 1259720 sha `c415084d…3f513f` | plist 76 sha `8c97ffce…d1b5`
- 待真机：聊天页截图能看到内容（不空白）；私聊图片/视频仍可点（未回归）；私密照片安全容器正常。
