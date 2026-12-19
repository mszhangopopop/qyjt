#import "Snapper3PluginManager.h"
#import "SSPluginRegistry.h"
#import "SSActionSettingsStore.h"
#import "Snapper4Exports.h"
#import "Snapper4Protocols.h"

@implementation Snapper3PluginManager

+ (instancetype)sharedInstance
{
    static Snapper3PluginManager *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}

- (instancetype)init
{
    self = [super init];
    if (self) {
        [[SSPluginRegistry sharedInstance] reset];
    }
    return self;
}

- (BOOL)isPluginEnabled:(id)plugin identifier:(NSString *)identifier
{
    if ([plugin conformsToProtocol:@protocol(ScreenshotPlugin)]) {
        SSActionSettingsStore *store = [SSActionSettingsStore sharedInstance];
        return [store isScreenshotPluginEnabled:identifier
                                   defaultValue:![plugin disabledInitially]];
    }
    if ([plugin conformsToProtocol:@protocol(Snapper3Plugin)]) {
        SSActionSettingsStore *store = [SSActionSettingsStore sharedInstance];
        return [store isActionEnabled:identifier
                         defaultValue:![plugin disabledInitially]];
    }
    NSString *key = [@"plugin-enabled-" stringByAppendingString:identifier];
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:@"com.jontelang.snapper3preferences"];
    id value = [defaults objectForKey:key];
    if (value == nil) {
        return ![plugin disabledInitially];
    }
    return [value boolValue];
}

- (void)registerPlugin:(id)plugin
{
    if (plugin == nil) {
        return;
    }
    NSString *identifier = [plugin pluginIdentifier];
    NSString *name = [plugin name];
    if (identifier.length == 0 || name.length == 0) {
        return;
    }
    @synchronized (self) {
        NSIndexSet *existingAll = [self.mutableAllPlugins indexesOfObjectsPassingTest:^BOOL(id candidate, NSUInteger idx, BOOL *stop) {
            return [[candidate pluginIdentifier] isEqualToString:identifier];
        }];
        if (existingAll.count > 0) {
            [self.mutableAllPlugins removeObjectsAtIndexes:existingAll];
        }
        NSIndexSet *existingEnabled = [self.mutablePlugins indexesOfObjectsPassingTest:^BOOL(id candidate, NSUInteger idx, BOOL *stop) {
            return [[candidate pluginIdentifier] isEqualToString:identifier];
        }];
        if (existingEnabled.count > 0) {
            [self.mutablePlugins removeObjectsAtIndexes:existingEnabled];
        }
        [self.mutableAllPlugins addObject:plugin];
        if ([self isPluginEnabled:plugin identifier:identifier]) {
            [self.mutablePlugins addObject:plugin];
        }
        [self sortPluginsLocked];
    }
    NSUInteger placements;
    if ([plugin respondsToSelector:@selector(ss_isBottomAction)] && [plugin ss_isBottomAction]) {
        placements = 2;
    } else if ([plugin respondsToSelector:@selector(isBottomPlugin)] && [plugin isBottomPlugin]) {
        placements = 2;
    } else {
        placements = 1;
    }
    [[SSPluginRegistry sharedInstance] upsertIdentifier:identifier
                                                   name:name
                                                   info:[plugin info]
                                         defaultEnabled:![plugin disabledInitially]
                                                builtIn:NO
                                             placements:placements
                                          screenshotAPI:[plugin conformsToProtocol:@protocol(ScreenshotPlugin)]];
    [[NSNotificationCenter defaultCenter] postNotificationName:SSPluginsDidChangeNotification object:self];
}

- (void)clear
{
    [super clear];
    [[SSPluginRegistry sharedInstance] reset];
}

@end
