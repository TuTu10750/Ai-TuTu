# EXP120 (076ALBUMCITY120)

热修 EXP119 身边页闪退 + 在线页全量全局距离排序。

## 根因（日志 BHOverlay-1dcb9872）
- `[BHNearbySort] v119 listArray n=60 sorted` 后 `NSInvalidArgumentException -[__NSArrayI_Transfer removeAllObjects]`：显示层 getter 返回不可变排序副本，宿主对它 removeAllObjects 崩；宿主还靠 getter 追加分页，副本会丢宿主修改。
- sorted first=0 last=-1：first 为 %.0f 四舍五入（约 0.4km），last 为无距离项排尾，非解析错误；本轮日志改打前三距离 %.3f 与 have 计数核实。

## 改动（只动 BHChatLiveFix.m 排序段，BHVLocPanel.m/Tweak.xm 仅 tag 119→120）
- getter/objectsForListAdapter：底层可变数组原地整表排序并返回本体，宿主增删/追加分页不丢、不崩；不可变输入返回全新 NSMutableArray 副本，缓存只存排序结果不外借。
- 全量全局排序：原版（安卓 NearbyPeopleHook）锁服务端 sort_by（distance/online），只有首几页有序、翻页乱；本轮每次翻页追加后 count/first/mid/last 变化使缓存失效，整表重排，下滑多页仍严格近到远，无距离排尾。
- tag 076ALBUMCITY120。

## 验收
- delivery_check.py 120 全过：deb 834914B、dylib 1091432B、plist 76B，最高 tag 076ALBUMCITY120。
- 待真机：进身边页不闪退、在线页严格近到远、翻页下滑多页排序不乱、日志 v120 sorted d0<d1<d2、旧功能无回归。
