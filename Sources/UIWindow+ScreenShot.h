#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface UIWindow (ScreenShot)

- (nullable UIImage *)takeScreenShot;
- (nullable UIImage *)takeFullScreenShot;

@end

NS_ASSUME_NONNULL_END
