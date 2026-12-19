#import "SSSnapperBottomURLSchemePlugin.h"
#import "Snapper4Exports.h"

@implementation SSSnapperBottomURLSchemePlugin

- (instancetype)init
{
    return [super initWithIdentifier:@"com.axs.snapper4.plugin.urlscheme.bottom"
                                name:@"Axs-URL"
                            iconName:@"url"
                          actionKind:4
                              bottom:YES
                      defaultEnabled:NO
                                info:@"Saves the image, then opens the configured URL scheme."];
}

- (NSString *)configuredURLScheme
{
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:SSPreferencesDomain];
    [defaults synchronize];
    NSString *scheme = [defaults stringForKey:@"urlSchemeForBottomPlugin"];
    if (scheme.length == 0) {
        scheme = [defaults stringForKey:@"urlSchemeForPlugin"];
    }
    if (scheme.length == 0) {
        scheme = nil;
    }
    return scheme;
}

@end
