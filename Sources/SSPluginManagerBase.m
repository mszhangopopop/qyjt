#import "SSPluginManagerBase.h"
#import "Snapper4Exports.h"
#import "Snapper4Protocols.h"
#import <CoreFoundation/CoreFoundation.h>

static void SSPluginManagerBaseDarwinNotificationCallback(CFNotificationCenterRef center,
                                                          void *observer,
                                                          CFStringRef name,
                                                          const void *object,
                                                          CFDictionaryRef userInfo)
{
    [(__bridge SSPluginManagerBase *)observer reloadEnabledPlugins];
}

@implementation SSPluginManagerBase

- (instancetype)init
{
    self = [super init];
    if (self) {
        _mutablePlugins = [NSMutableArray array];
        _mutableAllPlugins = [NSMutableArray array];
        CFNotificationCenterRef darwinCenter = CFNotificationCenterGetDarwinNotifyCenter();
        CFNotificationCenterAddObserver(darwinCenter,
                                        (__bridge const void *)self,
                                        SSPluginManagerBaseDarwinNotificationCallback,
                                        (__bridge CFStringRef)SSPluginPreferencesDidChangeNotification,
                                        NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);
        CFNotificationCenterAddObserver(darwinCenter,
                                        (__bridge const void *)self,
                                        SSPluginManagerBaseDarwinNotificationCallback,
                                        (__bridge CFStringRef)SSPreferencesReloadNotification,
                                        NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);
    }
    return self;
}

- (NSArray *)plugins
{
    @synchronized (self) {
        return [self.mutablePlugins copy];
    }
}

- (NSArray *)allPlugins
{
    @synchronized (self) {
        return [self.mutableAllPlugins copy];
    }
}

- (void)reloadEnabledPlugins
{
    @synchronized (self) {
        [self.mutablePlugins removeAllObjects];
        for (id<Snapper4Plugin> plugin in self.mutableAllPlugins) {
            @try {
                NSString *identifier = [plugin pluginIdentifier];
                if (identifier.length > 0 && [self isPluginEnabled:plugin identifier:identifier]) {
                    [self.mutablePlugins addObject:plugin];
                }
            } @catch (NSException *exception) {
            }
        }
        [self sortPluginsLocked];
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:SSPluginsDidChangeNotification object:self];
}

- (void)sortPluginsLocked
{
    NSComparator comparator = ^NSComparisonResult(id<Snapper4Plugin> first, id<Snapper4Plugin> second) {
        return [[first name] localizedCaseInsensitiveCompare:[second name]];
    };
    [self.mutablePlugins sortUsingComparator:comparator];
    [self.mutableAllPlugins sortUsingComparator:comparator];
}

- (void)sortPlugins
{
    @synchronized (self) {
        [self sortPluginsLocked];
    }
}

- (void)clear
{
    @synchronized (self) {
        [self.mutablePlugins removeAllObjects];
        [self.mutableAllPlugins removeAllObjects];
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:SSPluginsDidChangeNotification object:self];
}

- (BOOL)isPluginEnabled:(id)plugin identifier:(NSString *)identifier
{
    return YES;
}

- (void)registerPlugin:(id)plugin
{
}

@end
