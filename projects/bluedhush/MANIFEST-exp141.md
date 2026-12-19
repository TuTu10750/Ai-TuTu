# EXP141 (076ALBUMCITY141)
- Crash evidence log e8b54b74: NSInvalidArgumentException -[__NSCFNumber isEqualToString:] after album fetch; EXP140 NSNumber userId was wrong, host expects NSString.
- Fix: userId back to NSString; empty page1 -> one bounded page0 probe, then mark-empty (no storm). Original spec: nearby list unlocked album thumbnails (four-features-evidence).
- Only BHSpyWatch.m changed; core untouched.
- deb 884768B ebadd398 / dylib 1259656B 427dc289 / plist 76B; delivery_check 141 PASS.
