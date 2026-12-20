# EXP166 (base EXP165 albumcity165)
Dad: privacy album too. Orig badge census: hush_album_locked_<uid> 2290 (924=1/1366=0), actual/declared ~890, .hintAt; pics u<=6. Homepage badge finalized: single centered blue label under album row, raw islock!=0 only.
Log dump: privacy elem BDOpenedPrivacyAlbum->_dynamic->_feed_pics arr1; extract depth cap4 missed urls -> cap6.
Fix: photowall public + BDHomeAlbumManager privacy both fetch (sequential chain), merge dedupe cap6 in store, negative cache only both sources truly empty (locked also not empty), pre-166 single-source negatives cleared for dual recheck.
Locked badge in list: orig keys read/written (raw islock/picNums from updatePrivateAlbum, opened pics locked=0), single centered under strip (+16 row) or strip zone.
Device check: opened privacy pics merge into strip; locked user badge shows, not blank-negative; log v166 dual done/both sources empty/locked badge.
