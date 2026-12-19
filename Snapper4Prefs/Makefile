TARGET := iphone:clang:latest:14.0
ARCHS := arm64 arm64e
THEOS_PACKAGE_SCHEME ?= rootless
ifeq ($(THEOS_PACKAGE_SCHEME),)
override THEOS_PACKAGE_SCHEME := rootless
endif
export THEOS_PACKAGE_SCHEME

ifeq ($(THEOS),)
$(error THEOS is not set; install Theos and export THEOS)
endif
ifeq ($(wildcard $(THEOS)/vendor/mod/$(THEOS_PACKAGE_SCHEME))$(wildcard $(THEOS)/mod/$(THEOS_PACKAGE_SCHEME)),)
$(error package scheme "$(THEOS_PACKAGE_SCHEME)" not supported by this Theos; update Theos (roothide needs roothide/theos))
endif

SN_CLANG := $(shell xcrun -sdk iphoneos -f clang 2>/dev/null)
ifeq ($(SN_CLANG),)
SN_CLANG := clang
endif
SN_PAC_CFLAGS := $(shell $(SN_CLANG) -target arm64e-apple-ios14.0 -fptrauth-objc-isa -Werror=unused-command-line-argument -fsyntax-only -x objective-c /dev/null >/dev/null 2>&1 && echo -fptrauth-objc-isa) $(shell $(SN_CLANG) -target arm64e-apple-ios14.0 -fno-ptrauth-objc-class-ro -Werror=unused-command-line-argument -fsyntax-only -x objective-c /dev/null >/dev/null 2>&1 && echo -fno-ptrauth-objc-class-ro)

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME := Snapper4Prefs

Snapper4Prefs_FILES := AxsActionOrderListController.m \
	AxsActionsListController.m \
	AxsBottomOrderListController.m \
	AxsOrderListController.m \
	AxsPrefsStore.m \
	Snapper4AIServiceController.m \
	Snapper4DeepLinkPickerController.m \
	Snapper4IconThemeController.m \
	Snapper4PromptEditorController.m \
	Snapper4RootListController.m
Snapper4Prefs_CFLAGS := -fobjc-arc -Wno-error=deprecated-declarations $(SN_PAC_CFLAGS)
Snapper4Prefs_FRAMEWORKS := Foundation CoreFoundation UIKit CoreGraphics
Snapper4Prefs_PRIVATE_FRAMEWORKS := Preferences
Snapper4Prefs_INSTALL_PATH := /Library/PreferenceBundles

include $(THEOS_MAKE_PATH)/bundle.mk
