#import "ScreenshotAPI.h"
#import "SSScreenshotPluginAdapter.h"
#import "Snapper4Exports.h"
#import "Snapper3PluginManager.h"

@implementation ScreenshotAPI

+ (instancetype)sharedAPI
{
    static ScreenshotAPI *sharedAPI = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedAPI = [[self alloc] init];
    });
    return sharedAPI;
}

- (instancetype)init
{
    self = [super init];
    if (self) {
        _pluginAdapters = [NSMutableDictionary dictionary];
    }
    return self;
}

- (BOOL)registerPlugin:(id<ScreenshotPlugin>)plugin
{
    if (plugin == nil || !SSPackageIntegrityGuardIsAuthorized()) {
        return NO;
    }
    NSString *identifier = [plugin identifier];
    NSString *name = [plugin name];
    UIImage *image = [plugin image];
    if (identifier.length == 0) {
        return NO;
    }
    if (name.length == 0) {
        return NO;
    }
    if (image == nil) {
        return NO;
    }
    if ([plugin respondsToSelector:@selector(shouldRegister)] && ![plugin shouldRegister]) {
        return NO;
    }
    SSScreenshotPluginAdapter *adapter = [[SSScreenshotPluginAdapter alloc] initWithPlugin:plugin];
    self.pluginAdapters[identifier] = adapter;
    [[Snapper3PluginManager sharedInstance] registerPlugin:adapter];
    return YES;
}

@end
