# EXP77 manifest
Visitor waveform chart + bottom white block removal. Arue: bottom white block remains, top visit-volume waveform not removed. FLEX WKCompositingView 410x112 in RecentlyVisitorViewController; log BHOverlay-5ddb4bbd.log BDVisitBottomView init->nil already, white block = table frame/inset reserving bottom.
Fix (layout events, no periodic sweep, gate no_visitor_ad): hide+collapse WKWebView chart container, shrink tableHeaderView by container height and reassign (chips/list move up, no gap); stretch visitorTable/visitTable to superview bottom, zero bottom content/scroll-indicator insets, hide plain white filler view at bottom. Log v77 chart/table/filler lines with ancestor chain.
Trio deb 790822 7c854b4a / dylib 940096 24a3df24 / plist 76 8c97ffce. Tag 076ALBUMCITY77=8, 76=0.
Files: BHChatLiveFix.m + 7 tag-bump files + this manifest.
