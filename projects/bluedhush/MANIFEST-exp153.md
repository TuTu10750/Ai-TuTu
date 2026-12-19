# EXP153 (076ALBUMCITY153)
- Base EXP152。
- 证据: EXP152 真机 realHack=UITextField、secureTextEntry 已为 NO（非安全框）但截图仍白 → 试隐藏真 hack view(UITextField 遮挡层)，内容在 weakContent 不受影响。
- 改动: BHScreenshotFix sf152_scan 里对 realHack(UIView) 隐藏 hidden=YES/alpha=0；BHSpyWatch SWTAG→153。
- 待真机: 聊天截图不空白；若屏幕变白说明 hack=内容，回退。
