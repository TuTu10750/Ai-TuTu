# EXP131 (076ALBUMCITY131)
- Base: albumcity130 6a718e14; sandbox commit 6ca62eaf
- Changed: BHSpyWatch.m only (core files untouched, diff 1 file)
- Log evidence (BHOverlay-e5dffd4c): switch state attr=1 album=0 spy=0 stalk=0; zero longpress lines; zero album fetch (switch off)
- Panel: switch moved right of title, duplicate name switch row removed, card height -42
- Emoji pill in nearby tag row hidden (reuse-safe restore)
- Long press: was avatar-image-view only, swallowed, no logs; now cell contentView + home header zone-gated, simultaneous delegate, attach/handler entry logs; home uid via profile cache or header/VC ivar scan
- Album: switch was OFF in log; on-toggle clears empty cache + reloads nearby VC; fetch empty page1 retries page0 (selector enc v44 i16 page int, objc_meta)
- Trio: deb 870078 82c890c6, dylib 1209936 f62021d6, plist 76; delivery_check 131 PASS
