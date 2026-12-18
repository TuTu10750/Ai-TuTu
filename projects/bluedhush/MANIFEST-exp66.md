# EXP66 manifest
tag 076ALBUMCITY66
- Panel: BHVLocMakeGlass/BHVLocApplyEdgeFringe exported from BHVLocPanel (bhv_makeGlass ultraThin alpha0.62 + grad 0.30/0.10/0.20 + reflect 0.28/0/0.14), BHTarget uses same; UIGlassEffect removed from target panel (old-SDK host renders opaque white).
- Launch: BDColdLaunchLoadingView init/didMoveToWindow hidden+remove; shouldShowColdLaunchLoadingForIdentifier: runtime-installed -> NO if present (original purify ON returns NO).
- Trio: deb 691190 sha256 255da8dc3a63a52adbd3b5c4b8b6925763004f930e8ef373df1b1ebb47d1a65d; dylib 790432 e7e5e3d48d755aafe3349f9af60ec6a280d9c2b47ca3b2177695a03692aaf038; plist 76 8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5
