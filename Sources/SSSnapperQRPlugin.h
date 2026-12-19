#import "SSSnapperBuiltInPlugin.h"
#import <CoreImage/CoreImage.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSSnapperQRPlugin : SSSnapperBuiltInPlugin

- (void)processImage:(UIImage *)image;
- (nullable NSArray<CIFeature *> *)qrFeaturesInImage:(UIImage *)image;
- (NSInteger)cgImageOrientationFor:(NSInteger)orientation;
- (BOOL)isWeChatQRURL:(NSURL *)url;
- (void)fallbackCopyAndAlert:(NSString *)string;
- (void)showQRAlertWithTitle:(NSString *)title message:(nullable NSString *)message;

@end

NS_ASSUME_NONNULL_END
