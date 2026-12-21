ARCHS = arm64
PACKAGE_VERSION = 1.0.0
TARGET := iphone:clang:latest:12.0
THEOS_PACKAGE_SCHEME = rootless
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = FlexUniversal
FlexUniversal_FILES = FlexUniversal.m FLEXI18N.m
FlexUniversal_CFLAGS = -fobjc-arc -Wno-unguarded-availability-new -Wno-deprecated-declarations
FlexUniversal_FRAMEWORKS = UIKit Foundation CoreGraphics
include $(THEOS_MAKE_PATH)/tweak.mk
before-package::
	mkdir -p "$(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries"
	cp vendor/libFLEX.dylib "$(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries/libFLEX.dylib"
