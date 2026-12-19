# EXP129 (076ALBUMCITY129)
- Entry button lives in nearby VC view (willAppear/layout), no TopVC gate.
- Dual panels vertically centered, compact heights.
- role -1/-2 mapped to 其他, never bare negative.
- Dynamic-count pill hidden while show-attr on.
- Album: nearby model has no photo URLs (dump); fetch via
  +[BDHomeAlbumManager fecthAllPhotosWithPage:userId:success:failure:]
  throttled (3 inflight), cache +/-, strip under signature, tap big view.
- Only BHSpyWatch.m changed; core/finalized segments untouched.
- delivery_check 129 PASS. deb 865644B ba8dcc01, dylib 1193088B d5a4b7f4, plist 76B.
