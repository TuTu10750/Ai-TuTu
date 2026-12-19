# EXP157 (076ALBUMCITY157)
- 复刻 EXP6 机制: secure_updateSecure return + mHackView nil + secure_addSubview 全不转发(block ALL) + EXP12 is_prohibit=0。base albumcity145(稳定)。
- 目的: 按用户要求用 EXP6 那套宿主防截图解除机制重测；确认截图是否恢复。风险: 内容也可能经 secure_addSubview 被吞->图片视频点不了(EXP12曾为此改为转发)。
