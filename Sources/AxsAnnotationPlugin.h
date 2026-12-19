#import "AxsAnnotationBasePlugin.h"

@interface AxsAnnotationPlugin : AxsAnnotationBasePlugin

- (NSString *)pluginIdentifier;
- (void)processImage:(UIImage *)image;

@end
