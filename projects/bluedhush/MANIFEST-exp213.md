# EXP213 (076ALBUMCITY213) 照 OriginalHush: 视频保留 PrivateOther cell, 原地修 content/cover
- 取证(子代理+原版日志 hooo): 原版可用 = cell BDChatVideoCellPrivateOther + videoContainerView 首帧 + [Chat][回填] mp4; 不换 cell/type。
- 我们基线(180=212 同一份 sha1 71a34cf27cdd) 反而把视频改成 type5 换普通 cell, 且整串解密破坏 || 结构、BHMediaCacheFetch 改 file:// -> 首帧空/播放失败。
- 213(最小改, 照原版思路):
  1) 视频(25/10 或 videoExtra) 推送/渲染都【不换 type、不换 cell】。
  2) 原地修消息 BH213FixMessage: content 按 "||" 分段解密并保留段结构; videoCoverUrl 解成 http。
  3) 视频不再走 BHMediaCacheFetch(避免 file:// 污染)。
  4) 封面钩子扩到 BDChatVideoCellPrivateOther; 入口先原地修消息; 打 v213 fix/HIT 日志。
  5) 照片(24) 逻辑不变。
