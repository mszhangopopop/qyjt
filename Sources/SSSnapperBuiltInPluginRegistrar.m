#import "SSSnapperBuiltInPluginRegistrar.h"
#import "SSSnapperQRPlugin.h"
#import "SSSnapperScreenshotPlugin.h"
#import "SSSnapperURLSchemePlugin.h"
#import "SSSnapperBottomURLSchemePlugin.h"
#import "Snapper4PluginManager.h"

@implementation SSSnapperBuiltInPluginRegistrar

+ (void)registerBuiltInPlugins
{
    Snapper4PluginManager *manager = [Snapper4PluginManager sharedInstance];
    [manager registerPlugin:[[SSSnapperQRPlugin alloc] init]];
    [manager registerPlugin:[[SSSnapperScreenshotPlugin alloc] init]];
    [manager registerPlugin:[[SSSnapperURLSchemePlugin alloc] init]];
    [manager registerPlugin:[[SSSnapperBottomURLSchemePlugin alloc] init]];
}

@end
