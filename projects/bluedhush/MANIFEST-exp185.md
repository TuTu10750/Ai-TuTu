# EXP185 (076ALBUMCITY185)
- 基线 albumcity184 337a6b60(含EXP185任务书)。
- 四层对账(184日志BHOverlay_16): sniff hooked didRecv=84/didComplete=105, hit=6 drop=0 pass=6, AlbumSniff hit=0(关键词未命中); 主线 photowall 4并发+4排队, 全部 done urls=0 http=0 err=1 errCode=-1202(证书不受信任); pics_v2 load 26 pos/0 neg; 上条 cellH=80 stripY=92(strip在cell外->看不见).
- 修1(请求层): 捕获并复用宿主 NSURLSession(g185Session) 替代 sharedSession(默认ATS不信任该host) -> 修-1202; 日志 v185 session-reuse.
- 修2(上条层/行高): 仅 hasPics 才 +72pt 预留(原版参考图量测 无相册≈240px/80pt, 有相册458/475px=>+72~78pt, 统一72); 隐私徽章行不再撑高; 开关 BHSwitch_185_row_uniform 默认开.
- 修3(标签): 参考图实锤 174cM/ 75KG/其他 同行紧贴 -> chip 锚到文本末尾(lr.x+textW+4)而非容器右缘(原来偏46pt); 空尾巴同隐藏. 开关 BHSwitch_184_tag_tight.
- 未动: 白块定版/header/bd_statusBar_H/contentInset/delegate P0.
