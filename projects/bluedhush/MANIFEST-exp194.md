# EXP194 (076ALBUMCITY194)
- 193真机: profileFetch cls=UserInformation _album=arr0 -> getInformationWithUID 不含相册(193 empty 1/1); photowall 60/60 http=0 仍 -1005.
- 原版证据(hooo): [AlbumSniff] /users/<uid>?is_living=false&from=online... key=album(pid,url,audit_status); [Album] 相册接口 uid picNums=6 实收=6.
- 194: 改走 UserHTTPRequest -getUserInfoWithUserid:fromSourse:isLiving:isVip:success:failure: (宿主签名, 即原版相册接口); 并发<=2; 解析 album 数组; 日志 v194 album-api urls=N cls=. 同时停用必失败的自建 photowall(v194 photowall-off).
- 表情标签: 恢复隐藏器, 但含中文/数字的标签绝不隐藏(修192 后表情回归 + 不吞肉壮/其他/1)。
