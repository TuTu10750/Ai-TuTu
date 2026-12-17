# EXP58 backup manifest (tag 076ALBUMCITY58)
- Dynamic: BDDynamicHttpRequest sharedInstance (class table line 7239) instead of alloc/init; fetch attempts uidStr page0/1, NSNumber page0/1 until dynamics found; dynHint logged. Verify: iliked==1 after resp200 counts, -999 liked-count sentinel no longer vetoes (EXP57 log verify iliked=1 liked=-999->-999 unconfirmed).
- Candidates: adapter captured in insert hook, listArray+gridArray merged into pool (EXP57 log adapter list=66 grid=22 but users=26); scan-select first unvisited, gSessionVisited across restarts (clear on long-press clear), bounded pagefill retries x8. No periodic sweep.
- Recommend banner: BHRemove table+collection cell text-match 想要聊天/此刻在线/等你say -> NearbyAd markTarget, event-driven.
- Build: make package ARCHS=arm64 MODULESFLAGS= FINALPACKAGE=1 (Theos -fmodules breaks SDK16.5 C++ headers).
- Trio: deb 681590 sha256 6afbb00a.., dylib 740088 sha256 3969f0bf.., plist 76 sha256 8c97ffce.. tag58=7 tag57=0.
