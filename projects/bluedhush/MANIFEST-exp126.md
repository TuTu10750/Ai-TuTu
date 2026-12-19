# EXP126 (076ALBUMCITY126)

Top bar (virtual-location bar + 痒了么 entry) fade+shrink synced to nav
transition, replacing EXP125 hard hide-until-didAppear (vanished too early
on push, popped in late on pop).

- push (nearby willDisappear animated): animateAlongsideTransition
  alpha 1->0, scale 1->0.92, translateY 0->-8
- pop (nearby willAppear animated): alpha 0->1, shrink->identity;
  interactive swipe scrubs, cancel restores pre-transition state
- no coordinator fallback: 0.35s ease-in-out UIView animation
- keep-alive/layout/hard show-hide paths stand down while animating
  (gTopAnim / gBarAnim); cold start / tab switch direct show, no anim
- reduce-motion not gated

Changed: BHTarget.m (entry anim + hooks), BHVLocBar.m
(BHVLocBarAnimateTop + guards), BHChatLiveFix.m / BHWhite109Fix.m
(tag 125->126 only). Core files untouched.

Trio: deb 841194B sha256 97b3b68e…, dylib 1108408B sha256 931a1575…,
plist 76B. delivery_check 126 pass. Sandbox commit 5cba936b.
Awaiting device verification.
