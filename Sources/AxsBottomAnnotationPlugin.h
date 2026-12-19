#import "AxsAnnotationBasePlugin.h"

@interface AxsBottomAnnotationPlugin : AxsAnnotationBasePlugin

- (NSString *)pluginIdentifier;
- (BOOL)isBottomPlugin;
- (BOOL)ss_handlesActionBarActionBeforeCapture;
- (void)internal_doActionBarAction:(NSInteger)action;
- (void)_presentAnnotationWithImage:(UIImage *)image;

@end
