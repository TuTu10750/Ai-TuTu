# EXP170 manifest (076ALBUMCITY170)
Base: EXP169 albumcity169 19ef9359. Zero feature deletion, guard edits only.
Log BHOverlay-5edd213a: base captured 12:55:18 but photowall fetch=0 (pre-capture rows marked done, never retried; profile-visit sniff filled strips); thin strip first-frame (row map after height query); blank segment hidden but parent pill kept width (placeholder); signature empty segments; crash 12:56:19 dict mutated while enumerated.
Fixes: base capture/derive (any /ticktocks/ host, orig hooo template) retriggers visible rows; cellForRow hook records row map synchronously + deferred height refresh; strip reuse requires full height; blank segment collapses parent pill + shifts siblings; signature empty segments cleaned; persist iterates copies.
Trio: deb 907180 bc09aa52, dylib 1325992 a71f41a1, plist 76 8c97ffce. delivery_check 170 pass.
