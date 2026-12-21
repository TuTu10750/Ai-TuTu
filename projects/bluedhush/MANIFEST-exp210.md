# EXP210 (076ALBUMCITY210) 闪照/闪视频转换修正
- 用户澄清: "闪照转普通照片"是一等功能, 不能关; 视频是同一套逻辑搬运到视频 + 渲染首帧。仓库最初版本(4bcae927)记录了照片版可用写法。
- 原工程可用写法(照片 type24): type=2, content=decryptVideoUrl(contents), msgExtra={BLUEDHOOK_IS_SNAPIMG:1}(不保留原 extra, 不需要 cover)。
- 210:
  * 照片 24: 完全复刻原工程写法(已知可用)。
  * 视频 25/10: 解密 content; 仅当解出 http 才转换 type=5; extra 合并并只写入"解出且以http开头"的 videoCoverUrl; 打日志 v210 video convert content/cover/w/h 便于定位首帧/播放问题(不猜)。
  * 转换开关默认开(*_off 才关)。
