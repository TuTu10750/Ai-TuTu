# EXP139 (076ALBUMCITY139)
- Only BHSpyWatch.m changed vs EXP138; core files untouched (git diff verified).
- Album crash fix: log 3b434f53 fetch ok NSArray descLen=260 but urls=0, page1->page0 retry storm, log ends mid-storm. Fix: safe URL extraction (URL-shaped keys only, no full ivar scan), relative URLs accepted, nonempty-unparsed marked empty (no retry), inflight 3->2, decorate skips scan when pending/empty. Log: album unparsed elemCls=.
- Chat card v5: nickname-side 3-line purple text, tap popover avatar+3 lines+media grid (peer images/video covers from visible cells), right floating-ball gutter, attr switch gated. Log: v139 chat pop media=.
- Screenshot blank: not touched per dad instruction.
- deb 884838B sha256 47db368e, dylib 1259648B sha256 a0d101b9, plist 76B. delivery_check 139 PASS.
