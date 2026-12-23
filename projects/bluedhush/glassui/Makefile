ARCHS = arm64 arm64e
TARGET := iphone:clang:latest:7.0
INSTALL_TARGET_PROCESSES = Blued
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = BluedGlassUI
BluedGlassUI_FILES = Tweak.xm
BluedGlassUI_CFLAGS = -fobjc-arc -Wno-unguarded-availability-new -Wno-deprecated-declarations
BluedGlassUI_FRAMEWORKS = UIKit QuartzCore CoreGraphics Foundation

include $(THEOS_MAKE_PATH)/tweak.mk

after-install::
	install.exec "killall -9 Blued || true"
