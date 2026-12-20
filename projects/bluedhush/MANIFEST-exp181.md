# EXP181 (076ALBUMCITY181)
- 基线 albumcity180 edff2938(真机=180,日志实锤)。
- A(证据充分,已实现): 扩展响应嗅探 AlbumSniff 三类回包 feed_pics(str URL数组)/album(dict pid,url,audit_status)/feed_pics_width；写 hush_album_pics_v2.json 持久化 {f,t,u} 300上限, u=[]负缓存；启动 load 到 gAlbumCache/gAlbumEmpty；日志 AlbumSniff hit key=… / feed_pics empty neg 对账。
- B(未证实): 行高规则沿用(无图紧凑/有图+88或64预留), 标签锚点/条尺寸未改(需原版截图或反汇编OriginalHush.dylib)。
- delivery_check 181 PASS; tag 181=6。
- 三件套 deb 917908 sha 2340f3d5…、dylib 1359804 sha 9bb722a1…、plist 76。
