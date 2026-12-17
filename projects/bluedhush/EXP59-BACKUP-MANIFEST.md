# EXP59 backup manifest (tag 076ALBUMCITY59)
Changed vs albumcity58: BHCityRemove.m BHSecret.m BHTarget.m BHVLocBar.m BHVLocPanel.m BHVirtualLocation.m (tag bump in last four; logic in BHTarget+BHCityRemove).
Trio: deb 683302 sha256 39b8875bb8df1327f6b1e7ccd735a899175dcc0671cdd7a5bcb53b155d0df718 / dylib 756536 sha256 fca9326df3c30bc1e93a48a320d49f01ffdbe40b1ba687a985706aa5f632f0e2 / plist 76 sha256 8c97ffce1adcec7c29106f5b4bcea8bbb633a6202b4eb52bef54217f727dd1b5.
Compile: make package ARCHS=arm64 MODULESFLAGS= FINALPACKAGE=1 -j2 EXIT=0. tag59 strings=7 tag58=0.
