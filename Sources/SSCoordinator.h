#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

@class SSCaptureWindow;
@class SSCropOverlayController;
@class SSAction;

NS_ASSUME_NONNULL_BEGIN

@interface SSCoordinator : NSObject <SSCropOverlayControllerDelegate> {
    SSCaptureWindow *_captureWindow;
    SSCropOverlayController *_cropController;
    UIViewController *_extensionController;
    UIImage *_frozenSourceImage;
}

@property (nonatomic, strong, nullable) SSCaptureWindow *captureWindow;
@property (nonatomic, strong, nullable) SSCropOverlayController *cropController;
@property (nonatomic, strong, nullable) UIViewController *extensionController;
@property (nonatomic, strong, nullable) UIImage *frozenSourceImage;
@property (nonatomic, readonly, getter=isCaptureInterfaceActive) BOOL captureInterfaceActive;
@property (nonatomic, readonly) BOOL captureInterfaceHasValidSelection;
@property (nonatomic, assign) BOOL forcingNativeScreenshot;

+ (instancetype)sharedInstance;

- (void)beginCaptureWithMode:(NSInteger)mode;
- (void)cancelCaptureInterface;
- (void)dismissCaptureInterfaceBeforeNativeScreenshot;
- (void)scheduleCaptureInterfaceDismissalAfterNativeScreenshot;
- (void)handleBuiltInScreenshotAction:(SSAction *)action controller:(SSCropOverlayController *)controller;
- (void)performSystemScreenshotOrCopy:(BOOL)copyOnly;
- (void)performScreenshotExtension:(id)extension
                     forController:(SSCropOverlayController *)controller
                     selectionRect:(CGRect)selectionRect;
- (void)finishScreenshotExtensionWithOutput:(NSInteger)output
                                      image:(nullable UIImage *)image
                           editorController:(nullable UIViewController *)editorController;
- (BOOL)pluginHandlesActionBeforeCapture:(SSAction *)action;
- (BOOL)isSystemScreenshotAction:(SSAction *)action;
- (void)performSystemScreenshot;
- (void)performAction:(SSAction *)action withImage:(UIImage *)image selectionRect:(CGRect)selectionRect;
- (void)performPlugin:(id)plugin withImage:(UIImage *)image;

@end

NS_ASSUME_NONNULL_END
