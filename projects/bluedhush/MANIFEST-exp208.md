# EXP208 (076ALBUMCITY208) 闪视频转换总开关(默认关) + 属性unhide开启
- 207(emoji隐藏全停)闪视频仍坏 -> 真凶=Tweak.xm 里"闪照/闪视频转普通消息"逻辑: GJIMSessionService 推送分流 与 UITableViewCell 渲染分流(type24/25/10→5/2, 解密 videoCoverUrl + setVideoURL), 解密/替换失败 -> 首帧封面丢、点开不能播。
- 208: 加 BHSnapConvertOn() 总开关(默认NO) -> 默认不做转换, 保留宿主原生闪视频(封面+播放)。两处分流都加 gate。
- 同时重新开启 属性unhide(独立功能), 让属性由宿主渲染。
- emoji隐藏器仍全停(207)。
