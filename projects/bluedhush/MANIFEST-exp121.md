# EXP121 MANIFEST (076ALBUMCITY121)

Base: albumcity120 26bcbb66. Changed files only; core files untouched (diff-checked).

- BHVirtualLocation.m: close app-layer location chain (BDLocationService
  locationManager:didUpdateLocations: replaced with virtual, p_getCacheLatitude/
  Longitude virtual, p_reverseGeocodeLocation: virtual input,
  CLLocationManager.location virtual when delegate is BDLocationService).
  Drift root cause: real GPS leaked via didUpdate/cache/manager paths.
- Tweak.xm: PhotoHQ stops sd_setImage reload (cancelled host load -> load-failed
  toast every swipe; host already loads original). Thumb-hide kept.
- BHChatLiveFix.m: visitor snapshot persisted to Documents and restored
  cache-first on willAppear (cold entry no longer empty/loading).

Delivery: album-city-121 three-piece, delivery_check 121 PASS
deb 836794B sha256 8a574e73, dylib 1091712B sha256 71d6b909, plist 76B.
