# EXP132 (076ALBUMCITY132)
- Base: albumcity131 ab3ef847; sandbox commit 630b8943
- Changed: BHSpyWatch.m only (core files untouched, diff 1 file)
- Log evidence (BHOverlay-f01e51ee): switch state attr=1 album=0 spy=0 stalk=0 (album still OFF, no fetch); nearby longpress menu show then state=3 then BDHomePageHeaderView layout (release fell through to cell selection -> homepage); homepage header layout hits but no home attach log (shared log cap eaten by cell) and avatar gate w>=56/x<60 never matched
- Fix 1: longpress cancelsTouchesInView=YES, delaysTouchesEnded=YES, simultaneous only with pan; menu show freezes host table selection+interaction until menu closes (tap item/backdrop/timeout restores); full-screen backdrop captures outside taps
- Fix 2: homepage avatar = largest image-bearing view (UIImageView/UIButton w,h>=40, header y<220), attach header zone + avatar superview zone + avatar itself; per-src attach log counters; no-avatar diagnostic log with candidate count
- Trio: deb 871310 ac4ab317, dylib 1209952 d98c12ef, plist 76; delivery_check 132 PASS
