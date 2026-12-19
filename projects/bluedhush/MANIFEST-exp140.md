# EXP140 MANIFEST
- tag 076ALBUMCITY140, only BHSpyWatch.m changed, core untouched
- ips 21:22:18 = EXP139-previous crash (procLaunch 21:21:53), not 21:33 round
- log f9e6f496: album fetch empty NSArray descLen=3 urls=0, page0 retry storm, ends 21:33:40 in setUser
- fix: SWIvars object-type ivars only; empty fetch mark-empty no retry; inflight 1; userId NSNumber
- delivery_check 140 PASS deb 884580 dylib 1259640 plist 76
