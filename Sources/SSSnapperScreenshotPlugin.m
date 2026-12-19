#import "SSSnapperScreenshotPlugin.h"
#import "Snapper4Exports.h"

@implementation SSSnapperScreenshotPlugin

- (instancetype)init
{
    return [super initWithIdentifier:@"com.axs.snapper4.plugin.screenshot"
                                name:@"截图"
                            iconName:@"action_screenshot"
                          actionKind:6
                              bottom:YES
                      defaultEnabled:YES
                                info:nil];
}

- (void)processImage:(UIImage *)image
{
    if (image == nil) {
        return;
    }
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:SSPreferencesDomain];
    if (![defaults boolForKey:@"screenshotCopyOnly"]) {
        UIImageWriteToSavedPhotosAlbum(image, nil, NULL, NULL);
    } else {
        [UIPasteboard generalPasteboard].image = image;
    }
}

@end
