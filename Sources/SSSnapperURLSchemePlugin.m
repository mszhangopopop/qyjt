#import "SSSnapperURLSchemePlugin.h"
#import "Snapper4Exports.h"

@interface UIApplication (SSSnapperURLSchemePrivate)
- (BOOL)applicationOpenURL:(NSURL *)url;
@end

@implementation SSSnapperURLSchemePlugin

- (instancetype)init
{
    return [super initWithIdentifier:@"com.axs.snapper4.plugin.urlscheme"
                                name:@"Axs-URL"
                            iconName:@"action_urlscheme"
                          actionKind:4
                              bottom:NO
                      defaultEnabled:NO
                                info:@"Saves the image, then opens the configured URL scheme."];
}

- (NSString *)configuredURLScheme
{
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:SSPreferencesDomain];
    return [defaults stringForKey:@"urlSchemeForPlugin"];
}

- (void)processImage:(UIImage *)image
{
    if (image == nil) {
        return;
    }
    NSString *scheme = [[self configuredURLScheme]
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSURL *url = nil;
    if (scheme.length == 0) {
        url = nil;
    } else {
        if (![scheme containsString:@":"]) {
            scheme = [scheme stringByAppendingString:@":"];
        }
        url = [NSURL URLWithString:scheme];
    }
    if (url != nil) {
        UIImageWriteToSavedPhotosAlbum(image, nil, NULL, NULL);
        UIApplication *application = [UIApplication sharedApplication];
        if ([application respondsToSelector:@selector(applicationOpenURL:)]) {
            [application applicationOpenURL:url];
        } else {
            [application openURL:url options:@{} completionHandler:nil];
        }
    }
}

@end
