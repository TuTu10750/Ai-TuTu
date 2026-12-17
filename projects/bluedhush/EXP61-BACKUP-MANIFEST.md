# EXP61 backup manifest
- Root cause: BHTargetInstall+BHVLocBarInstall were inside 1.5s ctor delay; first nearby appear missed, entry/bar hidden until tap/scroll layout (log 01:59:02 boot, first entry/bar 01:59:06 src=layout).
- Fix: both installs moved to ctor immediate (idempotent); DidBecomeActive + ctor-async one-shot ensure entry+bar; bar install/active ensure visible. No periodic inspection.
- Trio: deb 685738 sha256 7d412c1e… / dylib 773152 sha256 eeee346c… / plist 76 sha256 8c97ffce…
- tag61 strings=7 tag60=0, Mach-O arm64.
- Panel: interactive preview only, no panel code change this round.
