#import "SSCoordinator.h"
#import "SSAction.h"
#import "SSCaptureWindow.h"
#import "SSCropOverlayController.h"
#import "SSPreferences.h"
#import "SSScreenCaptureService.h"
#import "SSScreenshotExtensionContext.h"
#import "SSSharePresenter.h"
#import "Snapper4Exports.h"
#import "SnapperCropOverlay.h"

@implementation SSCoordinator {
    BOOL _forcingNativeScreenshot;
}

@synthesize captureWindow = _captureWindow;
@synthesize cropController = _cropController;
@synthesize extensionController = _extensionController;
@synthesize frozenSourceImage = _frozenSourceImage;
@synthesize forcingNativeScreenshot = _forcingNativeScreenshot;

- (instancetype)init {
    self = [super init];
    return self;
}

+ (instancetype)sharedInstance
{
    static SSCoordinator *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}

- (BOOL)isCaptureInterfaceActive
{
    if (self.captureWindow == nil) {
        return NO;
    }
    return !self.captureWindow.isHidden;
}

- (BOOL)captureInterfaceHasValidSelection
{
    if ([self isCaptureInterfaceActive] && self.cropController != nil) {
        CGRect rect = self.cropController.selectionRect;
        if (!CGRectIsNull(rect)) {
            return !CGRectIsEmpty(rect);
        }
    }
    return NO;
}

- (void)beginCaptureWithMode:(NSInteger)mode
{
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([self isCaptureInterfaceActive]) {
            [self cancelCaptureInterface];
        }
        if (![SSPreferences sharedInstance].enabled) {
            return;
        }
        UIImage *image = [[SSScreenCaptureService sharedInstance] captureScreen];
        if (image != nil) {
            self.frozenSourceImage = image;
            SSCropOverlayController *controller = [[SSCropOverlayController alloc] initWithMode:mode
                                                                                      frozenImage:image];
            controller.delegate = self;
            self.cropController = controller;
            SSCaptureWindow *window = [[SSCaptureWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
            [window attachCaptureController:controller];
            self.captureWindow = window;
            window.cropOverlay.tempFrozenImageOrNil = image;
        }
    });
}

- (void)cancelCaptureInterface
{
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.captureWindow detachCaptureController:self.cropController];
        self.captureWindow = nil;
        self.cropController = nil;
        self.frozenSourceImage = nil;
    });
}

- (void)dismissCaptureInterfaceBeforeNativeScreenshot
{
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.captureWindow detachCaptureController:self.cropController];
        self.captureWindow = nil;
    });
}

- (void)scheduleCaptureInterfaceDismissalAfterNativeScreenshot
{
    NSTimeInterval delay = [SSPreferences sharedInstance].screenshotDelay;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * (double)NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [weakSelf dismissCaptureInterfaceBeforeNativeScreenshot];
    });
}

- (void)cropOverlayControllerDidCancel:(SSCropOverlayController *)controller
{
    [self cancelCaptureInterface];
}

- (void)cropOverlayControllerDidRequestSystemScreenshot:(SSCropOverlayController *)controller
{
    [self dismissCaptureInterfaceBeforeNativeScreenshot];
}

- (void)cropOverlayController:(SSCropOverlayController *)controller
               selectedRect:(CGRect)rect
                     action:(SSAction *)action
{
    if (action.kind == 5) {
        [self cancelCaptureInterface];
        return;
    }
    if ([self isSystemScreenshotAction:action]) {
        [self handleBuiltInScreenshotAction:action controller:controller];
        return;
    }
    UIImage *croppedImage = [[SSScreenCaptureService sharedInstance] cropImage:self.frozenSourceImage
                                                                 selectionRect:rect
                                                                  canvasBounds:controller.view.bounds];
    if (croppedImage == nil) {
        return;
    }
    if (![self pluginHandlesActionBeforeCapture:action]) {
        [self dismissCaptureInterfaceBeforeNativeScreenshot];
        __weak typeof(self) weakSelf = self;
        NSTimeInterval delay = [SSPreferences sharedInstance].screenshotDelay;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * (double)NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [weakSelf performAction:action withImage:croppedImage selectionRect:rect];
        });
    } else {
        [self performAction:action withImage:croppedImage selectionRect:rect];
        [self cancelCaptureInterface];
    }
}

- (void)handleBuiltInScreenshotAction:(SSAction *)action controller:(SSCropOverlayController *)controller
{
    SSPreferences *preferences = [SSPreferences sharedInstance];
    NSInteger homePowerMode = preferences.homePowerMode;
    NSTimeInterval delay = preferences.screenshotDelay;
    BOOL hasSelection = [self captureInterfaceHasValidSelection];
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:SSPreferencesDomain];
    BOOL copyOnly = [defaults boolForKey:@"screenshotCopyOnly"];
    if (homePowerMode == 1) {
        if (delay <= 0.0) {
            [self performSystemScreenshotOrCopy:copyOnly];
            [self scheduleCaptureInterfaceDismissalAfterNativeScreenshot];
        } else {
            [self dismissCaptureInterfaceBeforeNativeScreenshot];
            __weak typeof(self) weakSelf = self;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * (double)NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                [weakSelf performSystemScreenshotOrCopy:copyOnly];
                [weakSelf cancelCaptureInterface];
            });
        }
        return;
    }
    UIImage *image = nil;
    if (!hasSelection) {
        image = self.frozenSourceImage;
    } else {
        image = [[SSScreenCaptureService sharedInstance] cropImage:self.frozenSourceImage
                                                     selectionRect:controller.selectionRect
                                                      canvasBounds:controller.view.bounds];
    }
    if (image != nil) {
        id plugin = action.plugin;
        if (plugin == nil) {
            if (!copyOnly) {
                UIImageWriteToSavedPhotosAlbum(image, nil, NULL, NULL);
            } else {
                [UIPasteboard generalPasteboard].image = image;
            }
        } else {
            [self performPlugin:plugin withImage:image];
        }
    }
    [self cancelCaptureInterface];
}

- (void)performSystemScreenshotOrCopy:(BOOL)copyOnly
{
    if (!copyOnly) {
        [self performSystemScreenshot];
        return;
    }
    UIImage *image = [[SSScreenCaptureService sharedInstance] captureScreen];
    if (image != nil) {
        [UIPasteboard generalPasteboard].image = image;
    }
}

- (void)performScreenshotExtension:(id)extension
                     forController:(SSCropOverlayController *)controller
                     selectionRect:(CGRect)selectionRect
{
    if (extension == nil) {
        return;
    }
    if ([extension respondsToSelector:@selector(editorControllerForContext:)]) {
        SSScreenshotExtensionContext *context =
            [[SSScreenshotExtensionContext alloc] initWithImage:self.frozenSourceImage
                                                     fullScreen:NO
                                                   sourceRect:selectionRect
                                                 canvasBounds:controller.view.bounds
                                                  captureMode:self.cropController.mode];
        UIViewController *editor = [extension editorControllerForContext:context];
        if (editor != nil) {
            self.extensionController = editor;
            [controller presentViewController:editor animated:YES completion:nil];
        }
    } else if ([extension respondsToSelector:@selector(performWithContext:completion:)]) {
        SSScreenshotExtensionContext *context =
            [[SSScreenshotExtensionContext alloc] initWithImage:self.frozenSourceImage
                                                     fullScreen:NO
                                                   sourceRect:selectionRect
                                                 canvasBounds:controller.view.bounds
                                                  captureMode:self.cropController.mode];
        [extension performWithContext:context completion:^(BOOL success, NSError *error) {
            if (!success) {
                return;
            }
            [self cancelCaptureInterface];
        }];
    }
}

- (void)finishScreenshotExtensionWithOutput:(NSInteger)output
                                      image:(UIImage *)image
                           editorController:(UIViewController *)editorController
{
    [editorController dismissViewControllerAnimated:YES completion:nil];
    self.extensionController = nil;
    [self cancelCaptureInterface];
}

- (BOOL)pluginHandlesActionBeforeCapture:(SSAction *)action
{
    id plugin = action.plugin;
    if (plugin != nil &&
        [plugin respondsToSelector:@selector(ss_handlesActionBarActionBeforeCapture)]) {
        return [(id)plugin ss_handlesActionBarActionBeforeCapture];
    }
    return NO;
}

- (BOOL)isSystemScreenshotAction:(SSAction *)action
{
    id plugin = action.plugin;
    if (plugin != nil && [plugin respondsToSelector:@selector(pluginIdentifier)]) {
        return [[plugin pluginIdentifier] isEqualToString:@"com.axs.snapper4.plugin.screenshot"];
    }
    return NO;
}

- (void)performSystemScreenshot
{
    UIApplication *application = [UIApplication sharedApplication];
    self.forcingNativeScreenshot = YES;
    @try {
        if ([application respondsToSelector:@selector(takeScreenshot)]) {
            [application performSelector:@selector(takeScreenshot)];
        } else if ([application respondsToSelector:@selector(screenshotManager)]) {
            id manager = [application performSelector:@selector(screenshotManager)];
            if (manager != nil &&
                [manager respondsToSelector:@selector(saveScreenshotToCameraRollWithCompletion:)]) {
                [manager performSelector:@selector(saveScreenshotToCameraRollWithCompletion:) withObject:nil];
            }
        }
    } @catch (NSException *exception) {
    } @finally {
        self.forcingNativeScreenshot = NO;
    }
}

- (void)performAction:(SSAction *)action withImage:(UIImage *)image selectionRect:(CGRect)selectionRect
{
    if (action == nil || image == nil) {
        return;
    }
    id plugin = action.plugin;
    if (plugin == nil) {
        if (action.kind == 3) {
            [[SSSharePresenter sharedInstance] presentImage:image];
        } else if (action.kind == 2) {
            UIImageWriteToSavedPhotosAlbum(image, nil, NULL, NULL);
        } else if (action.kind == 1) {
            [UIPasteboard generalPasteboard].image = image;
        }
    } else {
        [self performPlugin:plugin withImage:image];
        if ([(id)plugin removeSnapAfterProcessing]) {
            [self cancelCaptureInterface];
        }
    }
}

- (void)performPlugin:(id)plugin withImage:(UIImage *)image
{
    @try {
        if ([plugin respondsToSelector:@selector(processImage:)]) {
            [plugin processImage:image];
        } else if ([plugin respondsToSelector:@selector(internal_doActionBarAction:)]) {
            [(id)plugin internal_doActionBarAction:0];
        }
        if ([(id)plugin removeSnapAfterProcessing]) {
            [self cancelCaptureInterface];
        }
    } @catch (NSException *exception) {
    }
}

@end
