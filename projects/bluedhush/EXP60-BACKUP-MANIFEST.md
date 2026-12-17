# EXP60 backup manifest (076ALBUMCITY60)
Base: albumcity59. Changed: BHTarget.m BHCityRemove.m Tweak.xm BHSecret.m BHVLocBar.m BHVLocPanel.m BHVirtualLocation.m (tag bump in last four).
- Like: iliked=1 host failure callback -> verify same feed, iliked==1 confirmed success.
- Visited cooldown: skip-visited default-on migration, field/unit tap no toggle, seed session from BHFindVisitedAuto within window, record at dispatch.
- Same-city source: BHCityRemoveInstall in ctor immediately (was 1.5s delayed), addChildViewController subclass override blocks BDNearbyDynamicPageViewController, p_addChildViewControllers purge, localIndexTab filter.
Trio: deb 686384 sha256 021ed9c5, dylib 773128 sha256 261b3242, plist 76 sha256 8c97ffce. tag60 strings=7 tag59=0.
