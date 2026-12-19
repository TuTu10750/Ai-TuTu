# EXP133 (076ALBUMCITY133)
- Base: albumcity132 9012c48b; sandbox commit 532cee3f
- Changed: BHSpyWatch.m only (core files untouched, diff 1 file)
- Evidence: dad screenshot 2026-12-19 17:01, nearby tag row body tag followed by image emoji pill (yellow face, no text label); EXP131 only hid text-emoji labels (length<=4 + surrogate/symbol ranges) so image-type pill survived
- Fix: SWHideEmojiPills scans cell subviews; tag-row band only (y 22-70, h 12-32, x>=70, right edge excludes Hi button); candidate = small UIImageView (<=36) with image or emoji/attachment-only label text; ascend to pill container (w<=96,h<=34, stop before tag-row container); hide root only if no meaningful text inside (digits/letters/CJK) so info pill, attr chip (tag 12901), dynamic-count pill never touched; signature row (y>70) and nickname badges (y<22) excluded
- Reuse: restore marked pills first each decorate + prepareForReuse restore, re-evaluate current content; cell layoutSubviews re-hides after host layout; log "emoji pill hidden cls= frame= img="
- Trio: deb 871424 3296ae24, dylib 1209952 c3f5270b, plist 76; delivery_check 133 PASS
