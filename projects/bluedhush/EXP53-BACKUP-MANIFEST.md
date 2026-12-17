# EXP53 备份清单（tag 076ALBUMCITY53）

基线 albumcity52。改动文件：BHCityRemove.m、BHOverlay.m、BHSecret.m、BHTarget.m（自动点赞异常修：探针钩 TGLikeEntry 对 NSString feed_id 调 longValue 抛异常，改 TGFeedHash 安全转换+探针永不阻断宿主调用，日志 v53 like probe 带 didCls/type/circle/imgCls）、BHVLocBar.m、BHVLocPanel.m、BHVirtualLocation.m、Tweak.xm（tag 52→53）。

三件套：BluedHush.deb 677412 B SHA256 6b34e454…；BluedHush.dylib 739600 B SHA256 59ad611b…；BluedHush.plist 76 B SHA256 8c97ffce…。base64 备份 TanTa bluedhush-exchange/backup-exp53/，还原 sha256 应与上一致。
