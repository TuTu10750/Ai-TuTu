# EXP74 manifest
Visitor full load: p_needToBuyVip is void (enc v16@0:8, EXP73 B@: install=0 in log BHOverlay-374fe531.log).
Orig switch_visitor_unlock disasm: intercept p_needToBuyVip -> loadMoreVisitor (no buy UI);
scrollViewDidScroll near bottom -> loadMoreVisitor/loadMoreVisit by table;
p_processWithNewVisitors:/p_processWithNewVisits: chain next page until count stalls.
EXP74 implements that form + viewDidAppear kick. Mask/blur/footer removal from EXP73 kept.
Trio deb 788036 / dylib 939800 / plist 76, tag 076ALBUMCITY74=8, 73=0.
Files: BHChatLiveFix.m (logic) + 7 tag-bump files + this manifest.
