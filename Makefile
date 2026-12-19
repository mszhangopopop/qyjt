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

INSTALL_TARGET_PROCESSES := SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME := Snapper4

Snapper4_FILES := Sources/AxsAIPlugin.m \
	Sources/AxsAIStreamClient.m \
	Sources/AxsAnnotationBasePlugin.m \
	Sources/AxsAnnotationCanvas.m \
	Sources/AxsAnnotationItem.m \
	Sources/AxsAnnotationPlugin.m \
	Sources/AxsAnnotationViewController.m \
	Sources/AxsBigShotResultWindow.m \
	Sources/AxsBottomAnnotationPlugin.m \
	Sources/AxsColorPickerView.m \
	Sources/AxsLSMatchResult.m \
	Sources/AxsLSStitchResult.m \
	Sources/AxsLanguageDetector.m \
	Sources/AxsLoadingView.m \
	Sources/AxsLongScreenshotCapture.m \
	Sources/AxsLongScreenshotCoordinator.m \
	Sources/AxsLongScreenshotMatcher.m \
	Sources/AxsLongScreenshotPlugin.m \
	Sources/AxsLongScreenshotStitcher.m \
	Sources/AxsLongScreenshotWindow.m \
	Sources/AxsOCREngine.m \
	Sources/AxsOCRPlugin.m \
	Sources/AxsResultRootViewController.m \
	Sources/AxsResultWindow.m \
	Sources/AxsSileoGestureTarget.m \
	Sources/AxsSileoResultDelegate.m \
	Sources/AxsSileoTranslate.m \
	Sources/AxsSnapper4TranslationDismissObserver.m \
	Sources/AxsSnapper4Translator.m \
	Sources/AxsTextInputWindow.m \
	Sources/AxsTranslateEngine.m \
	Sources/AxsTranslatePlugin.m \
	Sources/AxsVolDownFreeze.m \
	Sources/AxsWordSelectionView.m \
	Sources/AxsWordTokenView.m \
	Sources/SSAction.m \
	Sources/SSActionProvider.m \
	Sources/SSActionSettingsStore.m \
	Sources/SSCaptureWindow.m \
	Sources/SSCoordinator.m \
	Sources/SSCropOverlayController.m \
	Sources/SSCropToolbarView.m \
	Sources/SSPackageIntegrity.m \
	Sources/SSPackageIntegrityMonitor.m \
	Sources/SSPluginManagerBase.m \
	Sources/SSPluginRegistry.m \
	Sources/SSPreferences.m \
	Sources/SSResourceLoader.m \
	Sources/SSScreenCaptureService.m \
	Sources/SSScreenshotExtensionContext.m \
	Sources/SSScreenshotExtensionManager.m \
	Sources/SSScreenshotPluginAdapter.m \
	Sources/SSScreenshotRouter.m \
	Sources/SSSelectionChromeView.m \
	Sources/SSSelectionGuidelineRenderer.m \
	Sources/SSSelectionView.m \
	Sources/SSSharePresenter.m \
	Sources/SSSnapperBottomURLSchemePlugin.m \
	Sources/SSSnapperBuiltInPlugin.m \
	Sources/SSSnapperBuiltInPluginRegistrar.m \
	Sources/SSSnapperQRPlugin.m \
	Sources/SSSnapperScreenshotPlugin.m \
	Sources/SSSnapperURLSchemePlugin.m \
	Sources/SSUtilities.m \
	Sources/ScreenshotAPI.m \
	Sources/Snapper3PluginManager.m \
	Sources/Snapper4AxsFunctions.m \
	Sources/Snapper4Constants.m \
	Sources/Snapper4Entry.m \
	Sources/Snapper4PluginManager.m \
	Sources/SnapperCropOverlay.m \
	Sources/SnapperWindow.m \
	Sources/UIWindow+ScreenShot.m
Snapper4_CFLAGS := -fobjc-arc -Wno-error=deprecated-declarations $(SN_PAC_CFLAGS)
Snapper4_CXXFLAGS := -fobjc-arc -Wno-error=deprecated-declarations $(SN_PAC_CFLAGS)
Snapper4_FRAMEWORKS := Foundation CoreFoundation UIKit CoreGraphics Photos QuartzCore Accelerate Security WebKit AudioToolbox CoreImage NaturalLanguage
Snapper4_EXTRA_FRAMEWORKS := CydiaSubstrate

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += Snapper4Prefs
include $(THEOS_MAKE_PATH)/aggregate.mk

