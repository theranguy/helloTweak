ARCHS = armv7
TARGET := iphone:clang:9.3:6.0

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = HelloTweakPrefs

HelloTweakPrefs_FILES = HTRootListController.m
HelloTweakPrefs_FRAMEWORKS = UIKit
HelloTweakPrefs_PRIVATE_FRAMEWORKS = Preferences
HelloTweakPrefs_INSTALL_PATH = /Library/PreferenceBundles
HelloTweakPrefs_CFLAGS = -fobjc-arc -fno-modules
HelloTweakPrefs_USE_MODULES = 0
HelloTweakPrefs_LDFLAGS = -Wl,-U,_memset

include $(THEOS_MAKE_PATH)/bundle.mk
