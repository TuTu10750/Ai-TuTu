# EXP145 (076ALBUMCITY145)
- Base: EXP144；只改 `BHScreenshotFix.m`（`BHSpyWatch.m` 仅 SWTAG 144→145）。
- 回归根因：EXP143 的 `sf_fixEmpty`「空壳 BDSecurityView 就隐藏」一刀切，把**身边 / 聊天列表 / 我的等页面里承载内容的 BDSecurityView 也隐藏了** → 那些列表全空白。真机 22:47 日志实锤：`hide empty security overlay` 起步风暴（n 递增到 1800+），与 `restore` 反复抖。
- 修复：`sf_fixEmpty` 增加 `sf_ownerVC`（顺 nextResponder 找所属 VC）；**只有所属 VC 是聊天会话页**（类名含 `Chat` 且不含 `List`/`Session`，如 `PrivateChatViewController`）才隐藏空壳；其它页一律不动（若之前误隐藏则恢复）。且每个实例只隐藏一次（associated flag），不再反复 toggle → 不再布局风暴。
- 效果：身边 / 聊天 / 我的列表恢复正常显示；聊天页截图仍去空壳（不空白）。
- Build: `THEOS=/root/theos make package MODULESFLAGS= ARCHS=arm64 DEBUG=0 FINALPACKAGE=1 -j2` 成功；tag `076ALBUMCITY145`。
- Trio: deb 886824 sha `b2dce94f…` | dylib 1259768 sha `4414322b…` | plist 76 sha `8c97ffce…`。
- 待真机：身边/聊天/我的列表恢复正常；聊天页系统截图不空白；私密相册正常；无回归。
