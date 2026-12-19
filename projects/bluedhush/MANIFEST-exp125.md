# MANIFEST EXP125 (076ALBUMCITY125)

- BHTarget.m entry segment: TGRefreshEntryIn hides entry while nearby transitionCoordinator active (EXP122 underneath-show re-showed over homepage mid pop-transition, nav top already nearby at transition start); TGNearWill animated=YES defers top show to viewDidAppear (log: top show src=willAppear during swipe-back). Non-animated willAppear (cold start/tab) unchanged.
- BHVLocBar.m: bhv_visibility returns hide reason=transition while nearby transitionCoordinator active (own overlay excepted); BHVLocBarShowInWindow unconditional path gated on same reason. Bar re-shows at viewDidAppear/keep-alive.
- BHChatLiveFix.m / BHWhite109Fix.m: tag 124->125 only.
- Dad core files untouched; nearby定版/定位/相册段 untouched.
- Visitor evidence (log de4b3ff6): v124 snap restore empty once (first entry, new format), then snap persisted n=6..60 success; no restored hit yet this log.
