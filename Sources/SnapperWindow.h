#import <UIKit/UIKit.h>

@class SnapperCropOverlay;

NS_ASSUME_NONNULL_BEGIN

@interface SnapperWindow : UIWindow {
    SnapperCropOverlay *cropOverlay;
}

@property (nonatomic, strong) SnapperCropOverlay *cropOverlay;

- (void)showFreezeSnapper;

@end

NS_ASSUME_NONNULL_END
