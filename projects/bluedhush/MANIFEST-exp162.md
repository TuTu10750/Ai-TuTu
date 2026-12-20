# EXP162 manifest
base albumcity161 (ce9afe70) minimal guard edits only, BHSpyWatch.m +111/-14 (14 modified lines: guards/call-params, no feature deletion)
log BHOverlay-8142a3d4 11:03:56-11:04:00: refreshVisible=14/15 x6, setUser x86, fetch trigger x10, fetch161 x13, strip x9 in 4s, self-excitation loop to crash
orig hooo NearbyAlbum: photos updated refreshes matching uid visible row only (0 if not visible), no 1s full refresh
- SWRefreshUid162 matching-row only; store dispatch re-pointed; 1s tick full-refresh removed (drain safety only); SWRefreshVisible160 kept undeleted, marked unused
- fetch trigger once per uid (gAlbumReq162 incl. empty negative cache); inflight-full queued (gAlbumQueue162) drained on ok/fail/exception/tick, no setUser retrigger; switch re-open clears req/queue
- decorate strip/chip idempotent: cleanup+prepareForReuse preserve, key-check (uid+urls / uid+attr+anchor) reuse, mismatch/stale removed; SWAnchorChip same attr+anchor returns
- store equal-urls early return; screenshot line / chat card / dynamic pill untouched
tag 076ALBUMCITY162 delivery_check 162 PASS
deb 895616 sha256 340397463ad53c7118838f69544a3e12d600df017bfc8cb67075835a2eba19e7
dylib 1292768 sha256 7e6df0da5c191bc89d89aebf075ba9f3ed5b617685f78a1815565c5b2ffef6eb
plist 76 sha256 8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5
build: Altare make package MODULESFLAGS= ARCHS=arm64 DEBUG=0 FINALPACKAGE=1
