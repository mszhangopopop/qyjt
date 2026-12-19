#import "SSPluginRegistry.h"
#import "Snapper4Exports.h"
#import <CoreFoundation/CoreFoundation.h>

@implementation SSPluginRegistry

+ (instancetype)sharedInstance
{
    static SSPluginRegistry *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}

- (NSUserDefaults *)defaults
{
    return [[NSUserDefaults alloc] initWithSuiteName:SSPluginRegistryDomain];
}

- (NSArray<NSDictionary *> *)recordsLocked
{
    id stored = [[self defaults] objectForKey:@"registeredPlugins"];
    if (![stored isKindOfClass:[NSArray class]]) {
        return @[];
    }
    NSMutableArray<NSDictionary *> *records = [NSMutableArray array];
    for (id entry in (NSArray *)stored) {
        if (![entry isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSDictionary *record = (NSDictionary *)entry;
        id identifier = record[SSPluginRecordIdentifierKey];
        id name = record[SSPluginRecordNameKey];
        if (![identifier isKindOfClass:[NSString class]] || [(NSString *)identifier length] == 0) {
            continue;
        }
        if (![name isKindOfClass:[NSString class]] || [(NSString *)name length] == 0) {
            continue;
        }
        [records addObject:[record copy]];
    }
    return records;
}

- (NSArray<NSDictionary *> *)records
{
    @synchronized (self) {
        return [self recordsLocked];
    }
}

- (void)notifyChanged
{
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         (__bridge CFStringRef)SSPluginRegistryDidChangeNotification,
                                         NULL, NULL, true);
}

- (void)reset
{
    @synchronized (self) {
        NSUserDefaults *defaults = [self defaults];
        [defaults removeObjectForKey:@"registeredPlugins"];
        [defaults synchronize];
    }
    [self notifyChanged];
}

- (void)upsertIdentifier:(NSString *)identifier
                    name:(NSString *)name
                    info:(NSString *)info
          defaultEnabled:(BOOL)defaultEnabled
{
    [self upsertIdentifier:identifier
                      name:name
                      info:info
            defaultEnabled:defaultEnabled
                   builtIn:NO
                placements:1
             screenshotAPI:NO];
}

- (void)upsertIdentifier:(NSString *)identifier
                    name:(NSString *)name
                    info:(NSString *)info
          defaultEnabled:(BOOL)defaultEnabled
                 builtIn:(BOOL)builtIn
{
    [self upsertIdentifier:identifier
                      name:name
                      info:info
            defaultEnabled:defaultEnabled
                   builtIn:builtIn
                placements:1
             screenshotAPI:NO];
}

- (void)upsertIdentifier:(NSString *)identifier
                    name:(NSString *)name
                    info:(NSString *)info
          defaultEnabled:(BOOL)defaultEnabled
                 builtIn:(BOOL)builtIn
                  bottom:(BOOL)bottom
{
    [self upsertIdentifier:identifier
                      name:name
                      info:info
            defaultEnabled:defaultEnabled
                   builtIn:builtIn
                placements:bottom ? 2 : 1
             screenshotAPI:NO];
}

- (void)upsertIdentifier:(NSString *)identifier
                    name:(NSString *)name
                    info:(NSString *)info
          defaultEnabled:(BOOL)defaultEnabled
                 builtIn:(BOOL)builtIn
              placements:(NSUInteger)placements
{
    [self upsertIdentifier:identifier
                      name:name
                      info:info
            defaultEnabled:defaultEnabled
                   builtIn:builtIn
                placements:placements
             screenshotAPI:NO];
}

- (void)upsertIdentifier:(NSString *)identifier
                    name:(NSString *)name
                    info:(NSString *)info
          defaultEnabled:(BOOL)defaultEnabled
                 builtIn:(BOOL)builtIn
              placements:(NSUInteger)placements
           screenshotAPI:(BOOL)screenshotAPI
{
    if (identifier.length == 0 || name.length == 0) {
        return;
    }
    @synchronized (self) {
        NSMutableArray *records = [[self recordsLocked] mutableCopy];
        NSIndexSet *existing = [records indexesOfObjectsPassingTest:^BOOL(NSDictionary *record, NSUInteger idx, BOOL *stop) {
            return [record[SSPluginRecordIdentifierKey] isEqualToString:identifier];
        }];
        if (existing.count > 0) {
            [records removeObjectsAtIndexes:existing];
        }
        NSMutableDictionary *record = [NSMutableDictionary dictionaryWithObjects:@[
            identifier,
            name,
            @(defaultEnabled),
            @(builtIn),
            @((BOOL)((placements >> 1) & 1)),
            @(placements & 3),
            @(screenshotAPI),
        ] forKeys:@[
            SSPluginRecordIdentifierKey,
            SSPluginRecordNameKey,
            SSPluginRecordDefaultEnabledKey,
            SSPluginRecordBuiltInKey,
            SSPluginRecordBottomKey,
            SSPluginRecordPlacementsKey,
            SSPluginRecordScreenshotAPIKey,
        ]];
        if ([info length] > 0) {
            record[SSPluginRecordInfoKey] = info;
        }
        [records addObject:[record copy]];
        NSUserDefaults *defaults = [self defaults];
        [defaults setObject:records forKey:@"registeredPlugins"];
        [defaults synchronize];
    }
    [self notifyChanged];
}

@end
