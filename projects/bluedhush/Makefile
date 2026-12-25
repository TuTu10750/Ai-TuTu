ARCHS = arm64 arm64e
TARGET := iphone:clang:latest:7.0
INSTALL_TARGET_PROCESSES = Blued
THEOS_PACKAGE_SCHEME=rootless


ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
THEOS_PACKAGE_DIR = rootless
else ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
THEOS_PACKAGE_DIR = roothide
else
THEOS_PACKAGE_DIR = rootful
endif


include $(THEOS)/makefiles/common.mk

TWEAK_NAME = BluedHush

BluedHush_FILES = Tweak.xm BHSettings.m BHOverlay.m BHRemove.m BHRemoveDelegatePatch.m BHRemoveSweep.m BHRev14Soulmate.m BHFlex.m FLEXI18N.m BHProbeP1.m BHProbeBundle.m BHChatLiveFix.m BHProbeRev26M.m BHProbeRev27P1B.m BHProbeRev28F1.m BHProbeRev28G2.m BHProbeRev28C3.m BHProbeRev28P4.m BHWhite109Fix.m BHCityAlbum.m BHCityRemove.m BHAlbumExtra.m BHScreenshotFix.m BHPhotoIndexFix.m BHVirtualLocation.m BHVLocPanel.m BHVLocBar.m BHSecret.m BHFlashFree.m BHPrivacyReveal.m BHForceVerify.m BHListAlbum.m BHTarget.m BHSpyWatch.m
BluedHush_CFLAGS = -fobjc-arc -Wno-unguarded-availability-new -Wno-deprecated-declarations
BluedHush_FRAMEWORKS = UIKit QuartzCore CoreGraphics Foundation MapKit CoreLocation ImageIO

include $(THEOS_MAKE_PATH)/tweak.mk

clean::
	@echo -e "\033[31m==>\033[0m Cleaning packages…"
	@rm -rf .theos $(THEOS_PACKAGE_DIR)

# REV22：FLEX 融合——libFLEX 与主 dylib 同目录（候选 A 的 dladdr 拼路径），7 份 LICENSE 附包
before-package::
	mkdir -p "$(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries"
	cp vendor/libFLEX.dylib "$(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries/libFLEX.dylib"
	mkdir -p "$(THEOS_STAGING_DIR)/usr/share/doc/com.aitu.bluedhush"
	cp vendor/licenses/* "$(THEOS_STAGING_DIR)/usr/share/doc/com.aitu.bluedhush/"
