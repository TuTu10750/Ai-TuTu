# EXP167 (base EXP166 albumcity166)
Log BHOverlay-930a3efe: nearby crash ~3s. photowall base=0, fetch161 urls=4 then log ends; zero record/dual/badge/strip logs -> crash layer fetch extraction/merge-refresh, not badge. Suspect EXP166 extract depth4->6 walking all object ivars.
Fix: extraction visited+node budget 400+album-shaped ivar filter (keeps _dynamic->_feed_pics), main-serial extraction, refresh coalesce/defer 0.15s, base=0 MarkPw non-empty so Decide completes, dual A/B BHSwitch_167_album_dual default ON (panel album group).
Orig alignment (dad-confirmed orig log): row height orig 80, add only on cache-cell判定 hit; verify visible cell uid matches row uid before +88.
Orig data census desensitized: pics 300 (44 pics/256 empty), badge 6366 keys. Dad 12:09 log Panel/Purify/FindTarget = original build, not our BHOverlay.
Device: nearby no crash, dual pics merge, locked badge; if crash, panel album group kill 双源 then 取图/相册条/行高 one by one. Log v167 dual=1.
