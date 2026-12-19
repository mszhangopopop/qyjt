#import "AxsAnnotationPlugin.h"

@interface AxsAnnotationViewController : UIViewController
- (void)showAnnotationWindowWithImage:(UIImage *)image;
@end

@implementation AxsAnnotationPlugin

- (NSString *)pluginIdentifier {
    return @"com.axs.snapper4.tag";
}

- (void)processImage:(UIImage *)image {
    if (!image) {
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        AxsAnnotationViewController *controller = [[AxsAnnotationViewController alloc] init];
        [controller showAnnotationWindowWithImage:image];
    });
}

@end
