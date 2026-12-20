# EXP163 manifest
base albumcity162 (21af456c) guard edits only, BHSpyWatch.m +BHOverlay.m, no feature deletion (6+ guard lines modified)
log BHOverlay-60580c94 11:30:45-49 crash in seconds, no images: refreshVisible=0 x1 (162 loop fixed), fetch161 x12 (9 urls=0, 1 urls=2 stored refresh matched 0), setUser x40, no strip/rowHeight log, last line album fetch
orig hush_album_pics_v2 census (desensitized): 300 cap uid->{u:[0..6 urls],t,f}, 256/300 u empty persisted negative cache; badge keys hush_album_locked/actual_<uid>
- A/B switches panel 相册 group default ON: 取图 BHSwitch_163_album_fetch / 相册条 _strip / 行高 _height
- fetch budget 30/min + queue cap 16 (162 queue over 114 merged users)
- album store serialized to main thread (sniff/fetch161 callbacks off-main race)
- cell assoc uid + deferred rowUid record + visible-cell fallback match (162 refreshVisible=0, +64 never)
- persistence aligned orig: Documents/hush_album_pics_v2.json same format, load init, save on change, cap 300 newest, u cap 6, empty persisted
tag 076ALBUMCITY163 delivery_check 163 PASS
deb 898306 sha256 377062ef01341c28988e122c668549e3feeabd93fc3cbbaddafe098407a2cf8c
dylib 1292840 sha256 05fcbd8b92860fa8d7bfe437b905d242598105d6e1f8f809f6af80dc25a0ca9e
plist 76 sha256 8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5
