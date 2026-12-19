#import "SnapperWindow.h"

NS_ASSUME_NONNULL_BEGIN

@interface SSCaptureWindow : SnapperWindow {
    __weak UIViewController *_captureController;
}

@property (nonatomic, weak, nullable) UIViewController *captureController;

- (void)attachCaptureController:(UIViewController *)controller;
- (void)detachCaptureController:(UIViewController *)controller;

@end

NS_ASSUME_NONNULL_END
