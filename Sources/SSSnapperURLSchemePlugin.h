#import "SSSnapperBuiltInPlugin.h"

NS_ASSUME_NONNULL_BEGIN

@interface SSSnapperURLSchemePlugin : SSSnapperBuiltInPlugin

- (nullable NSString *)configuredURLScheme;
- (void)processImage:(UIImage *)image;

@end

NS_ASSUME_NONNULL_END
