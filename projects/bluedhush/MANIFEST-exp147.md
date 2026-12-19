# EXP147 (076ALBUMCITY147)
- Baseline: GitHub latest deliverable EXP144 albumcity144 254b48d7, redo on top.
- Rule: additions only, zero deletions. Diff vs baseline: BHSpyWatch.m +135/-0 only.
- BHScreenshotFix.m untouched (not in diff).
- Added: list album original sniff (personal_card_album/pics record, refresh visible, rowHeight +64, 6 thumbs 56h strip existing).
- Added: chat card v7 adjust (small text below nickname block left; pop square centered) via new timer section, old v5 code retained.
- Tag: SWTag147 string added, old SWTAG line retained.
- delivery_check147 pass. deb 887186B dylib 1259768B plist 76B.
- Verify on device: album images/no crash, chat small text position, square centered pop, old features no regression.
