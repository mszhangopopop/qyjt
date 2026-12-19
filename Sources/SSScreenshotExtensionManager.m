#import "SSScreenshotExtensionManager.h"
#import "SSActionSettingsStore.h"
#import "SSPluginRegistry.h"
#import "Snapper4Exports.h"

@interface NSObject (SSScreenshotExtensionInformal)
- (NSString *)identifier;
- (NSString *)name;
- (NSString *)subtitle;
- (NSInteger)placement;
@end

@implementation SSScreenshotExtensionManager

+ (instancetype)sharedInstance
{
    static SSScreenshotExtensionManager *sharedInstance = nil;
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
        _mutableExtensions = [NSMutableArray array];
        _mutableAllExtensions = [NSMutableArray array];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(actionRegistryWasRebuilt:)
                                                     name:SSPluginsDidChangeNotification
                                                   object:nil];
    }
    return self;
}

- (NSArray *)extensions
{
    return [self.mutableExtensions copy];
}

- (NSArray *)allExtensions
{
    return [self.mutableAllExtensions copy];
}

- (BOOL)isExtensionEnabled:(id)extension
{
    return [[SSActionSettingsStore sharedInstance] isActionEnabled:[extension identifier] defaultValue:YES];
}

- (void)publishRegistryRecordForExtension:(id)extension
{
    id info = nil;
    if ([extension respondsToSelector:@selector(subtitle)]) {
        info = [extension subtitle];
    }
    NSUInteger placements = 1;
    if ([extension respondsToSelector:@selector(placement)]) {
        placements = [extension placement] != 0 ? 2 : 1;
    }
    [[SSPluginRegistry sharedInstance] upsertIdentifier:[extension identifier]
                                                   name:[extension name]
                                                   info:info
                                         defaultEnabled:YES
                                                builtIn:NO
                                             placements:placements
                                          screenshotAPI:NO];
}

- (void)publishAllRegistryRecords
{
    for (id extension in [self allExtensions]) {
        [self publishRegistryRecordForExtension:extension];
    }
}

- (void)actionRegistryWasRebuilt:(NSNotification *)notification
{
    [self reloadEnabledExtensions];
}

- (void)registerExtension:(id)extension
{
    if (extension == nil) {
        return;
    }
    NSString *identifier = [extension identifier];
    NSString *name = [extension name];
    if (identifier.length == 0 || name.length == 0) {
        return;
    }
    @synchronized (self) {
        NSIndexSet *existingAll = [self.mutableAllExtensions indexesOfObjectsPassingTest:^BOOL(id candidate, NSUInteger idx, BOOL *stop) {
            return [[candidate identifier] isEqualToString:identifier];
        }];
        if (existingAll.count > 0) {
            [self.mutableAllExtensions removeObjectsAtIndexes:existingAll];
        }
        NSIndexSet *existingEnabled = [self.mutableExtensions indexesOfObjectsPassingTest:^BOOL(id candidate, NSUInteger idx, BOOL *stop) {
            return [[candidate identifier] isEqualToString:identifier];
        }];
        if (existingEnabled.count > 0) {
            [self.mutableExtensions removeObjectsAtIndexes:existingEnabled];
        }
        [self.mutableAllExtensions addObject:extension];
        if ([self isExtensionEnabled:extension]) {
            [self.mutableExtensions addObject:extension];
        }
    }
    [self publishRegistryRecordForExtension:extension];
    [[NSNotificationCenter defaultCenter] postNotificationName:SSScreenshotExtensionsDidChangeNotification object:self];
}

- (void)reloadEnabledExtensions
{
    @synchronized (self) {
        [self.mutableExtensions removeAllObjects];
        for (id extension in self.mutableAllExtensions) {
            if ([self isExtensionEnabled:extension]) {
                [self.mutableExtensions addObject:extension];
            }
        }
    }
    [self publishAllRegistryRecords];
    [[NSNotificationCenter defaultCenter] postNotificationName:SSScreenshotExtensionsDidChangeNotification object:self];
}

- (id)extensionWithIdentifier:(NSString *)identifier
{
    for (id extension in [self allExtensions]) {
        if ([[extension identifier] isEqualToString:identifier]) {
            return extension;
        }
    }
    return nil;
}

@end
