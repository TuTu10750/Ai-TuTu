# EXP143 076ALBUMCITY143
- 列表相册按原版对照重写：数据源 personal_card_album（原版日志 AlbumSniff + objc_meta SearchUsersData），去掉逐 cell BDHomeAlbumManager fetch（原版无此路径，EXP139-142 闪退链），缩略图 56/最多6（原版行高+64、截图约6张）
- 关注卡去除保留；核心文件未动；只动 BHSpyWatch.m
- deb 884910 sha256 5443308c / dylib 1259672 sha256 ebd39238 / plist 76
- delivery_check 143 全过
