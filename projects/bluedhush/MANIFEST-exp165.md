# EXP165 (base EXP164 albumcity164)
Log BHOverlay-6d90e820 + FLEX: strip (76,84,356,56) over signature, infoView (87,41.7,353,61) bottom 102.7; rowHeight +64 fired rows 0/1/8.
Fix1: row +88, strip anchored y=108, strip only cellH>=164.
Only-first-pics: queue/drain/budget worked (16 fetch161 inflight=2, no defer), 15/16 urls=0 = privacy fetch wrong source. Orig hooo silent fetch = ticktocks/users/N/photowall, feed_pics, dynamics discarded.
Fix2: capture photowall base template from host request (persisted NSUserDefaults), silent fetch with captured headers, cap 6, empty=true-empty.
Crash: last line entry setUser after AlbumPics record photos=7 (refresh reloadRows reentry).
Fix3: begin/endUpdates height only + direct strip build, no reloadRows; store cap 6.
No deletions of features; guard edits only.
Device check: strip below signature no overlap; photowall fetch urls>0 for album users (base captured after any profile photowall request, persisted after); no crash on new pics; log v165.
