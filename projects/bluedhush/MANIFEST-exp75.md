# EXP75 manifest
Visitor first-load fix. Log BHOverlay-22822659.log: loadMoreVisitor fired at visitor=0 (scrollBottom during first load) poisoning page cursor; stuck empty/refreshing, chain stalled at 6. Visit chain loaded 20/page fine.
Fix: never loadMore before first page (count<=0 skip), scroll requires contentSize>bounds, viewDidAppear no kick, chain state reset on viewWillAppear, separate visitor/visit rounds, stall limit 3, chain log adds visitorPage/visitPage.
Trio deb 787604 d8727ec0 / dylib 939808 f1bde824 / plist 76 8c97ffce. Tag 076ALBUMCITY75=8, 74=0.
Files: BHChatLiveFix.m + 7 tag-bump files + this manifest.
