ARCHS = armv7
TARGET := iphone:clang:9.3:6.0
_THEOS_PLATFORM_DPKG_DEB_COMPRESSION = gzip
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = HelloTweak
HelloTweak_FILES = Tweak.x
HelloTweak_FRAMEWORKS = UIKit
HelloTweak_CFLAGS = -fobjc-arc
HelloTweak_LDFLAGS = -Wl,-U,_memset

include $(THEOS_MAKE_PATH)/tweak.mk
SUBPROJECTS += HelloTweakPrefs
include $(THEOS_MAKE_PATH)/aggregate.mk
