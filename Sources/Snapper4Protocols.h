#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@class AxsResultWindow;
@class AxsLongScreenshotCapture;
@class AxsLongScreenshotWindow;
@class AxsBigShotResultWindow;
@class SSScreenshotExtensionContext;
@class SSCropOverlayController;
@class SSSelectionView;
@class SSCropToolbarView;
@class SSAction;

@protocol AxsResultWindowDelegate <NSObject>
@optional
- (void)resultWindowWillDismiss:(AxsResultWindow *)window;
- (void)resultWindowDidDismiss:(AxsResultWindow *)window;
@end

@protocol Snapper4Plugin <NSObject>
- (NSString *)pluginIdentifier;
- (NSString *)name;
- (UIImage *)image;
@optional
- (NSString *)toolbarTitle;
- (UIImage *)imageForMenuAndSettings;
- (BOOL)isBottomPlugin;
- (BOOL)shouldRegister;
- (BOOL)disabledInitially;
- (BOOL)removeSnapAfterProcessing;
- (BOOL)ss_handlesActionBarActionBeforeCapture;
- (void)processImage:(UIImage *)image;
- (void)internal_doActionBarAction:(NSInteger)action;
@end

@protocol ScreenshotPlugin <NSObject>
- (NSString *)identifier;
- (NSString *)name;
- (UIImage *)image;
@optional
- (BOOL)shouldRegister;
- (BOOL)showInSettings;
- (BOOL)disabledInitially;
- (BOOL)isBottomPlugin;
- (NSInteger)placement;
- (void)performWithContext:(SSScreenshotExtensionContext *)context completion:(void (^)(BOOL success, NSError *error))completion;
- (UIViewController *)editorControllerForContext:(SSScreenshotExtensionContext *)context;
@end

@protocol Snapper3Plugin <Snapper4Plugin>
@optional
- (BOOL)showInSettings;
- (NSString *)info;
- (NSString *)tweakIdentifier;
- (NSString *)email;
- (NSString *)twitter;
- (NSString *)website;
- (NSInteger)ss_actionKind;
- (BOOL)ss_isBottomAction;
- (BOOL)ss_isBuiltInAction;
- (BOOL)ss_isScreenshotAPIPlugin;
- (NSInteger)ss_screenshotPluginPlacement;
@end

@protocol AxsLongScreenshotCaptureDelegate <NSObject>
- (void)capture:(AxsLongScreenshotCapture *)capture didCaptureFrame:(UIImage *)frame atIndex:(NSInteger)index;
- (void)capture:(AxsLongScreenshotCapture *)capture didFailWithError:(NSString *)error;
- (void)captureDidStop:(AxsLongScreenshotCapture *)capture totalFrames:(NSInteger)totalFrames;
@end

@protocol AxsLongScreenshotWindowDelegate <NSObject>
- (void)screenshotWindow:(AxsLongScreenshotWindow *)window didTriggerAction:(NSInteger)action;
@end

@protocol AxsBigShotResultWindowDelegate <NSObject>
- (void)bigShotWindow:(id)window didTriggerAction:(NSInteger)action;
@end

@protocol SSCropOverlayControllerDelegate <NSObject>
@optional
- (void)cropOverlayControllerDidCancel:(SSCropOverlayController *)controller;
- (void)cropOverlayControllerDidRequestSystemScreenshot:(SSCropOverlayController *)controller;
- (void)cropOverlayController:(SSCropOverlayController *)controller selectedRect:(CGRect)rect action:(SSAction *)action;
@end

@protocol SSSelectionViewDelegate <NSObject>
@optional
- (void)selectionView:(SSSelectionView *)view didChangeSelection:(CGRect)rect final:(BOOL)final;
@end

@protocol SSCropToolbarViewDelegate <NSObject>
@optional
- (void)cropToolbarView:(SSCropToolbarView *)view didSelectAction:(SSAction *)action;
@end
