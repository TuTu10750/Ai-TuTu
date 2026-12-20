# EXP160 (076ALBUMCITY160)
- Baseline: EXP159 FINAL albumcity159 233f16ec. Additions only, zero deletions: BHSpyWatch.m +151/-0.
- Added: list album original sniff (personal_card_album/pics record, refresh visible rows), silent fetch trigger (existing BDHomeAlbumManager path, throttled), row height +64 via class_addMethod override on table delegate class (EXP147 SWHookOwn skipped not-own-method; inherited IMP kept as orig, superclass untouched).
- Evidence: orig log AlbumSniff pics photowall; NearbyAlbum silent-fetch record/refresh/rowHeight+64. No evidence: persistence, lock-field (unchanged from EXP147 note).
- Chat small text: confirmed v5 in baseline retained; v7 unconfirmed, NOT added.
- Screenshot-blank line closed (host-level), untouched.
- delivery_check 160 pass. deb 889000B sha256 fab8441b6931ef64396f25947debf9469e46390322c58274e7f3c3a5aecb7527; dylib 1276224B sha256 b5628ffefce097b6308c4f1309576616d4a242c14f33ec12d0abf45f745909a6; plist 76B sha256 8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5.
- Verify on device: nearby album strip images/no crash, row height +64 no overlap, log AlbumSniff hit / album fetch urls / rowHeight +64 / refreshVisible, chat small text v5 unchanged, old features no regression.
