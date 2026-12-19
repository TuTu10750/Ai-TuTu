# EXP130 (076ALBUMCITY130)
- Base: albumcity129 df0993b6; sandbox commit 6f0bd9c8
- Changed: BHSpyWatch.m, BHVLocPanel.h/.m (additive exports only: text shadow + glass switch)
- Panel: virtual-location exact params (332 card, radius 38, glass/fringe/water/sweep same source, gradient layers resized to bounds, spring 0.42/0.88/0.25 enter, 0.35 easeIn exit, press 0.10/0.20, seg capsule, confirm button, glass switch 54x32, tap ripple 3 / switch ripple 4); taller cards, centered pair
- Attr chip: contentView, layoutIfNeeded + anchor sanity (reject nickname-row anchors), prepareForReuse/layoutSubviews own-method hooks re-anchor, dynamic pill restored on reuse
- Album: log shows zero fetch hits (switch state now logged at install); inflight-full queue retry instead of dropping
- Trio: deb 868330 e19b1c9d, dylib 1193248 f96e58a6, plist 76; delivery_check 130 PASS
