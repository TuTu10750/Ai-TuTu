# EXP152 (076ALBUMCITY152)
- Base: EXP150/151 探针线；本轮加「真·安全文本框」修复（复刻原版）。
- 关键证据：原版插件 `BluedHush_unlocked.dylib` 含字符串 `isSecureTextEntry` / `setSecureTextEntry:` / `BDSecurityView` / `mHackView` → 原版是靠 **secureTextEntry 关掉安全文本框**来解除截图保护的。
- 我们此前错在哪：①`mHackView` getter 恒返 nil（把自己的眼睛蒙了），真正的 hack view 从没拿到；②窗口 sweep 只认 `UITextField` 类且 `secureTF_off=0`，实际安全文本框可能不是标准 UITextField / 就在被置 nil 的 mHackView 里。
- 修法：`object_getIvar` 直接读 `BDSecurityView` 的 `_mHackView/_mWeakContent/_mRootLayer` 及**所有对象 ivar**（绕开 getter 覆盖），递归对任何 `respondsToSelector(isSecureTextEntry)` 且为 YES 的对象调用 `setSecureTextEntry:NO`；hook `setup / secure_updateSecure: / layoutSubviews` 反复兜；日志 `realHack=… secureTextEntry OFF`。
- Build: `THEOS=/root/theos make package MODULESFLAGS= ARCHS=arm64 DEBUG=0 FINALPACKAGE=1 -j2` 成功；tag `076ALBUMCITY152`。
- Trio: deb 887304 sha `a9e3282e…` | dylib 1259856 sha `da66fe69…` | plist 76 sha `8c97ffce…`。
- 待真机：聊天页系统截图不空白；回传 `tag=076ALBUMCITY152 realHack=… / secureTextEntry OFF …` 日志确认命中。