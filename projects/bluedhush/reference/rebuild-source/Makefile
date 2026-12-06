# BluedHush 复刻工程 — Theos Makefile
# 用法（沙盒/有 Theos 的机器上）：
#   export THEOS=/path/to/theos
#   make package
# 本机（Linux 虚拟机）因 theos 检出未通过执行风险检查，暂不编译；
# 见 BluedHush-工程骨架说明-2026-11-30.md 的工具链一节。

ARCHS = arm64
TARGET := iphone:clang:latest:15.0
THEOS_PACKAGE_SCHEME = rootless

INSTALL_TARGET_PROCESSES = Blued

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = BluedHush

BluedHush_FILES = Tweak.x \
	HushKeys.m HushConfig.m HushPatch.m HushLogger.m HushLicense.m \
	HushFloatBall.m HushSettingsPanel.m HushSettingsModels.m HushActivationUI.m HushClasses.m HushAntiRecallSnapshot.m \
	Modules/HushAntiRecall.m Modules/HushGallery.m Modules/HushLocation.m \
	Modules/HushStalk.m Modules/HushSpy.m Modules/HushNearby.m \
	Modules/HushPurify.m Modules/HushUnlock.m Modules/HushPrivacy.m \
	Modules/HushBackup.m Modules/HushRisk.m

BluedHush_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-error=nullability-completeness -Wno-error
BluedHush_FRAMEWORKS = Foundation UIKit CoreLocation CoreGraphics Photos \
	AVFoundation QuickLook Security QuartzCore ImageIO CoreMedia MapKit
BluedHush_PRIVATE_FRAMEWORKS = ChatKit
BluedHush_LIBRARIES = substrate sqlite3 z

include $(THEOS_MAKE_PATH)/tweak.mk
