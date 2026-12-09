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

BluedHush_FILES = Tweak.xm BHSettings.m BHOverlay.m BHRemove.m BHRemoveDelegatePatch.m BHRemoveSweep.m BHRev14Soulmate.m BHProbeP1.m BHProbeBundle.m
BluedHush_CFLAGS = -fobjc-arc -Wno-unguarded-availability-new -Wno-deprecated-declarations
BluedHush_FRAMEWORKS = UIKit QuartzCore CoreGraphics Foundation

include $(THEOS_MAKE_PATH)/tweak.mk

clean::
	@echo -e "\033[31m==>\033[0m Cleaning packages…"
	@rm -rf .theos $(THEOS_PACKAGE_DIR)
