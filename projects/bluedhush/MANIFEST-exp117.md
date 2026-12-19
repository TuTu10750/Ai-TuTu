# EXP117 MANIFEST (076ALBUMCITY117)

基线: Ai-TuTu main c24885e9 / EXP116。只动 BHChatLiveFix.m、Tweak.xm 两文件，爸爸手做部分未动（diff 对账）。

1. 身边页在线筛选按距离近到远: BDNearbyMakeFriendsSubPageManager p_parseWithModel:offset:isCached:sortType: 记录 sortType; sortType 含 online 时 BDNearbyDataAdapter setListArray:/setGridArray: 按 UserBasic distance 稳定排序 (证据 objc_meta-7.50.3)。
2. 来访页加载丝滑: 访客/查看链共享 0.45s 节流改为分列表 0.12s, chain delay 0.45->0.08, 重试退避 1.2->0.8; 每列表 in-flight 串行护栏不变。
3. 我查看过的人实时刷新: visitTable 首次可见时强制 refreshVisit (objc_meta v16@0:8), 每 appearance 一次 + 8s 节流。
4. 相册小图叠大图: BHPhotoHQ 首个匹配选到 48x48 缩略图并把 !original 灌进小图 (日志 d79e9b6d img=48x48 degraded=1); 改选最大 imageView, 小缩略图隐藏, 小 frame 不灌图, psf 不再 unhide 小图。

验收: delivery_check.py album-city-117 117 全过 (tag 076ALBUMCITY117)。
待真机: 在线排序日志 [BHNearbySort] sorted, 访客进入即全, 查看页刷新, 相册翻页无小图。
