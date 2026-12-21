# EXP211 (076ALBUMCITY211) 闪视频按 || 分段解密
- 证据(Tweak.xm 注释 + objc): 宿主 BDDestoryChatCell -setupData 把 message.content 按 "||" 切开, 再读 msgExtra video_width/height/videoCoverUrl, 最后 setVideoURL:。
- 210 把 content 直接替换成单个明文 mp4 -> 破坏 "||" 结构 -> 首帧/播放坏。
- 211: 视频路径新增 BHSnapDecryptContentSegs: 按 "||" 分段, 每段非 http 则 decryptVideoUrl, 再 join("||"); 日志 v211 content/cover/w/h/segs。照片24 逻辑不变。
