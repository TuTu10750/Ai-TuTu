# EXP193 (076ALBUMCITY193)
- 基线 albumcity192。
- 192日志四层(关键): photowall 84/84 http=0, errCode -1005x63 / -999x20 / -1202x1 -> 自建请求未获任何 HTTP 响应(缺签名/被重置), 非空相册; pics_v2 load 29 pos; sniff hit=2.
- 修: 改用宿主签名接口 HomeDataProvider -getUserInformationWithUID:success:failure: (EXP134 已验证) 后台逐个取 profile, 解析 album 数组(pid/url/audit_status) -> 落 pics_v2; 并发<=2; 日志 v193 profile-album urls=N。
- 标签: 192 已停用两个隐藏器(原生标签恢复); 属性占身材位的对齐需宿主 frame 数值, 本轮不动布局只留证据(不猜)。
