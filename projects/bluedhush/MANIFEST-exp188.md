# EXP188 (076ALBUMCITY188)
- 基线 albumcity187 a7b71059。
- 定版证据(数据路): 原版 hush_album_badge_v1 有 declared_<uid>(894)/actual_<uid>(891)/locked_<uid>(2292) 先验声明信号, 覆盖远大于 pics_v2(300/46正) -> 原版是【提前预留型】: 进页按先验信号预留行高, 取图只填条不改高。反汇编 chained fixups 未解(r2 -A 超时)已排除此路, 以数据键覆盖率+hooo 无逐行改高日志佐证。
- 实现: 模型声明有相册(count>0, 即使 urls=0)即 g188Declared -> 行高提前预留(declared||hasPics); 取图只填条。
- 标签仍缺真元凶(187后): SWHideEmojiPills 把 length<=4 非meaningful 标签当 emoji 隐藏 -> 肉壮/偏胖/其他/1 被吞。188: 含中文(CJK)标签一律不隐藏。
