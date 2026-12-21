# EXP201 (076ALBUMCITY201) 空白pill分支加中文护栏
- 200 未生效原因: 真正隐藏身材的是 SWHideEmojiPills 后半段"空白 pill 容器"分支(hasContent 只认 SWTextMeaningful/图片, 中文短标签被判无内容 -> v.hidden=YES)。200 只给 root/divider 两处加了 CJK 护栏, 漏了这处。
- 201: 该分支 v.hidden=YES 前加 `if(SW200HasCJK(v)) continue;` -> 含中文(微壮/匀称/成熟稳重...)的 pill 不再被当空白隐藏。
- 行高不干预、chip 不画不变。
