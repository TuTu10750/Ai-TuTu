ARCHS = arm64
PACKAGE_VERSION = 1.0.0-3
TARGET := iphone:clang:latest:7.0
INSTALL_TARGET_PROCESSES = Blued
THEOS_PACKAGE_SCHEME = rootless

ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
THEOS_PACKAGE_DIR = rootless
else ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
THEOS_PACKAGE_DIR = roothide
else
THEOS_PACKAGE_DIR = rootful
endif

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = FLEXTest

FLEXTest_FILES = Tweak.xm FLEXI18N.m
FLEXTest_CFLAGS = -fobjc-arc -Wno-unguarded-availability-new -Wno-deprecated-declarations
FLEXTest_FRAMEWORKS = UIKit Foundation CoreGraphics

include $(THEOS_MAKE_PATH)/tweak.mk

# 包内容：测试 tweak dylib（Theos 默认装到 Library/MobileSubstrate/DynamicLibraries）
#        + libFLEX.dylib 副本（与候选 A 同目录：DynamicLibraries/libFLEX.dylib）
#        + 7 份 LICENSE（FLEX 主 LICENSE + 6 份第三方）
before-package::
	mkdir -p "$(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries"
	cp vendor/libFLEX.dylib "$(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries/libFLEX.dylib"
	mkdir -p "$(THEOS_STAGING_DIR)/usr/share/doc/com.aitu.bluedhush.flextest"
	cp vendor/licenses/* "$(THEOS_STAGING_DIR)/usr/share/doc/com.aitu.bluedhush.flextest/"
