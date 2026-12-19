# EXP146 列表相册一比一抄原版 (076ALBUMCITY146)
只动 BHSpyWatch.m；核心文件未动；EXP145 空白修复保留。

## 原版对照表（逐条证据，无证据标无）
| 项 | 原版证据 | EXP146 实现 |
|---|---|---|
| 嗅探回包 | hooo AlbumSniff 473行/hooo.1 804行，每回包打 URL，无照片数组/★带照片数组 | NSURLSession dataTask completion 包装，字节预筛后解析 |
| users列表照片 | hooo.1 ★2条 key=personal_card_album 首元素 __NSCFString（字符串数组） | 递归找 personal_card_album+同级uid入库 |
| photowall照片 | hooo:8115 ★ key=pics 首元素 keys=pid,url,audit_status，URL .../users/<uid>/photowall?page=1&size=20 | pics[].url，uid取URL路径 |
| 入库 | hooo:8116 AlbumPics 记录 uid 照片2张；8192 静默取数入库 照片=2 | 内存 uid->urls（持久化方式无证据） |
| 刷新 | 8118/8193 照片已更新刷新可见行0个；8035 返回列表重配可见行9个相册条 | 入库后 reload 可见行 |
| 行高 | 8182 行高表更新 row=9 增量=64.0 请表格重算 | heightForRow +64（own-method才钩，日志 nearby.heightForRow） |
| 缩略图形态 | 爸爸原版截图转录：签名下横排约6张方图圆角 | 56高条最多6张（既有） |
| 上锁不显示 | 面板文案 p1:178 上锁的不显示；判定字段无证据（pics仅audit_status） | 无证据不判定，按爸爸口径全显示 |
| 静默取数触发 | 仅日志名，触发条件无证据 | 不主动取数，只嗅探宿主回包 |
| 安卓对照 | 无对应类（four-features-evidence） | 无 |
| 模型字段 | objc_meta-7.50.3:19318/19327 SearchUsersData super_call_album/personal_card_album | 既有模型读保留兜底 |

三件套 deb 886474B sha256 6c851778… dylib 1259712B sha256 24707978… plist 76B
delivery_check146 全过。待真机：AlbumSniff hit/AlbumPics record 日志、列表出图、行高+64、聊天我的不空白。
