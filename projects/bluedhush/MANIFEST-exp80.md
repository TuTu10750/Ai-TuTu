# EXP80 manifest (2026-12-18)

Tag: 076ALBUMCITY80. Only BHChatLiveFix.m changed vs EXP79.

## Feedback
Arue device EXP79: "少了很多访客，刷新只有几个，把查看页的推广卡片去掉".
Top block removal worked (list tops nav), visitor list only 6 after refresh;
visit page promo card BDVisitHeaderView 440x128.5 (会员专属/无痕访问 BLUED X
+ filter chips) to remove whole, no flash.

## Root cause (log BHOverlay-f46ec093)
Chain started fine both entries: 16:02:15 6->12->18, then procVisitors
argCount=6 full pages with after==before twice (host dedup via visitorsIDSet,
cursor not advanced under concurrent chain+scrollBottom+refresh triggers);
stall>=2 declared chainDead permanently for the appearance. Manual refresh
(MJRefresh 16:02:44/47/55) never reset it (only viewWillAppear did) and
chainDead blocked even scrollBottom loadMore (hundreds of blocked logs ate
the BH73Log 300 cap) -> refresh stuck at 6. Second entry refresh first-page
replace (before=0 after=6) interleaved mid-chain counted as stall.

## Fix
- Serialize loadMore: one in flight per list (4s guard, cleared in proc).
- Duplicate page (full arg, no growth) = retry with 1.2s backoff up to 6,
  then pause auto-chain only; scrollBottom re-kicks, refresh re-arms.
- True end only on empty page or partial page (arg < max increment).
- Refresh first-page replace (before=0, or shrink to <=6) resets chain state
  + snapshot; shrink to >6 keeps EXP78 merge-restore + pause.
- chainDead no longer blocks host pagination from scroll.
- v80 probe log: procVisitors/chain with page/visitorPage/visitPage/idSet
  counts (NSNumber integerValue; old BH74Count returned -1 for pages).
- BDVisitHeaderView source removal mirroring EXP79 BDVisitorTopView: hidden
  at creation, setHidden:/setFrame: forced, layout/didMove backup, sync
  collapse via _visitHeaderView ivar + visitTable.tableHeaderView in
  BH77FixVisitor + viewWillAppear-pre. Gate BHSwitch_no_visitor_ad.

Untouched: panel, target/auto-like, same-city, secretly-view, water ripple,
bottom fill, EXP79 top block, visitor merge-restore.

## Artifacts (~/workspace/your_files/album-city-80/)
- BluedHush.deb 796368 B sha256 e5b8547b...
- BluedHush.dylib 956896 B sha256 da8676ba... (tag 076ALBUMCITY80 strings-verified)
- BluedHush.plist 76 B sha256 8c97ffce...

Build: sandbox export THEOS=/root/theos; make package MODULESFLAGS=
ARCHS=arm64 DEBUG=0 FINALPACKAGE=1 -j2 (memory.current ~837MB, disk 29%).

Device check: visitor refresh reloads all (not stuck at 6), visit promo card
absent from first frame no flash, both lists top nav, no bottom white block.
Not confirmed fixed until Arue device test.
