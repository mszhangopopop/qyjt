#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

extern NSString * const SSPreferencesDomain;
extern NSString * const SSPreferencesReloadNotification;
extern NSString * const SSPreferencesDidReloadNotification;
extern NSString * const SSPluginRegistryDomain;
extern NSString * const SSPluginRegistryDidChangeNotification;
extern NSString * const SSPluginPreferencesDidChangeNotification;
extern NSString * const SSPluginsDidChangeNotification;
extern NSString * const SSScreenshotExtensionsDidChangeNotification;

extern NSString * const SSPluginRecordIdentifierKey;
extern NSString * const SSPluginRecordNameKey;
extern NSString * const SSPluginRecordBuiltInKey;
extern NSString * const SSPluginRecordDefaultEnabledKey;
extern NSString * const SSPluginRecordPlacementsKey;
extern NSString * const SSPluginRecordInfoKey;
extern NSString * const SSPluginRecordScreenshotAPIKey;
extern NSString * const SSPluginRecordBottomKey;

extern NSString * const SSActionIdentifierCopy;
extern NSString * const SSActionIdentifierSave;
extern NSString * const SSActionIdentifierShare;

extern NSString * const SSPackageIntegrityDidInvalidateNotification;
extern NSString * const SSPackageIntegrityExpectedPackageIdentifier;
BOOL SSValidatePackageWithError(NSError **error);
BOOL SSPackageIntegrityGuardIsAuthorized(void);
void SSPackageIntegrityGuardSetAuthorized(BOOL authorized);
void SSPackageIntegrityGuardStartMonitoring(void);

UIWindowScene *SSActiveWindowScene(void);
NSString *SSLocalizedText(NSString *text);
UIWindowLevel SSOverlayWindowLevel(void);
NSString *SSSnapper4ResourcesBundlePath(void);

extern NSString * const kAxsPrefsDomain;
extern NSString * const kPrefPluginEnabled;
extern NSString * const kPrefAnnotationMoveEnabled;
extern NSString * const kPrefVolDownFreeze;
extern NSString * const kPrefAutoTokenize;
extern NSString * const kPrefLandscapeSupport;
extern NSString * const kPrefAnnotationColorHex;
extern NSString * const kPrefAnnotationLineWidth;
extern NSString * const kPrefSileoLongPressEnabled;
extern NSString * const kPrefSileoTranslationProvider;
extern NSString * const kPrefAIBaseURL;
extern NSString * const kPrefAIAPIKey;
extern NSString * const kPrefAIModel;
extern NSString * const kPrefAIDialogMode;
extern NSString * const kPrefAITool1Prompt;
extern NSString * const kPrefAITool2Prompt;
extern NSString * const kPrefOCRToken;
extern NSString * const kPrefOCRModel;
extern NSString * const kPrefOCRAIModel;
extern NSString * const kPrefOCRPrompt;
extern NSString * const kPrefTranslateFirstLanguage;
extern NSString * const kPrefTranslateSecondLanguage;
extern NSString * const kPrefTranslateUseImageChannel;
extern NSString * const kPrefBaiduTranslateAppID;
extern NSString * const kPrefBaiduTranslateAppKey;

extern NSString * const kDefaultAIBaseURL;
extern NSString * const kDefaultAIModel;
extern NSString * const kDefaultAITool1Prompt;
extern NSString * const kDefaultAITool2Prompt;
extern NSString * const kDefaultOCRModel;
extern NSString * const kDefaultOCRAIModel;
extern NSString * const kDefaultOCRPrompt;
extern NSString * const kDefaultFirstLanguage;
extern NSString * const kDefaultSecondLanguage;
extern NSString * const kDefaultSileoTranslationProvider;

extern NSString * const kOCRMODELPPOCRv6;
extern NSString * const kOCRMODELPaddleVL;
extern NSString * const kOCRMODELAI;

extern NSString * const kBaiduTranslateTextURL;
extern NSString * const kBaiduTranslatePictureURL;
extern NSString * const kPaddleOCRApiURL;

extern const double kOCRPollInterval;
extern const NSInteger kOCRPollMaxAttempts;
extern const double kTranslateTimeout;
