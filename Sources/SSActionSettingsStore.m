#import "SSActionSettingsStore.h"
#import "SSPluginRegistry.h"
#import "Snapper4Exports.h"
#import <CoreFoundation/CoreFoundation.h>

@implementation SSActionSettingsStore

+ (instancetype)sharedInstance
{
    static SSActionSettingsStore *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}

+ (BOOL)isBuiltInActionIdentifier:(NSString *)identifier
{
    static NSSet *builtInIdentifiers = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        builtInIdentifiers = [NSSet setWithArray:@[
            SSActionIdentifierCopy,
            SSActionIdentifierSave,
            SSActionIdentifierShare,
        ]];
    });
    return [builtInIdentifiers containsObject:identifier];
}

+ (BOOL)isScreenshotExtensionIdentifier:(NSString *)identifier
{
    return [identifier hasPrefix:@"com.axs.snapper4.extension."];
}

+ (BOOL)isScreenshotAPIPluginIdentifier:(NSString *)identifier
{
    for (NSDictionary *record in [[SSPluginRegistry sharedInstance] records]) {
        if ([record[SSPluginRecordIdentifierKey] isEqualToString:identifier]) {
            return [record[SSPluginRecordScreenshotAPIKey] boolValue];
        }
    }
    return NO;
}

- (NSUserDefaults *)currentDefaults
{
    return [[NSUserDefaults alloc] initWithSuiteName:SSPreferencesDomain];
}

- (NSArray<NSString *> *)storedOrderForKey:(NSString *)key
{
    id stored = [[self currentDefaults] objectForKey:key];
    NSMutableArray<NSString *> *order = [NSMutableArray array];
    if ([stored isKindOfClass:[NSArray class]]) {
        for (id entry in (NSArray *)stored) {
            if ([entry isKindOfClass:[NSString class]] && [(NSString *)entry length] > 0 &&
                ![order containsObject:entry]) {
                [order addObject:entry];
            }
        }
    }
    return order;
}

- (NSArray<NSString *> *)orderedIdentifiersForAvailableIdentifiers:(NSArray<NSString *> *)identifiers key:(NSString *)key
{
    NSOrderedSet<NSString *> *available = [NSOrderedSet orderedSetWithArray:identifiers ?: @[]];
    NSMutableArray<NSString *> *result = [NSMutableArray arrayWithCapacity:available.count];
    NSArray<NSString *> *stored = [self storedOrderForKey:key];
    if (stored.count == 0 && ![key isEqualToString:@"actionOrder"]) {
        stored = [self storedOrderForKey:@"actionOrder"];
    }
    for (NSString *identifier in stored) {
        if ([available containsObject:identifier]) {
            [result addObject:identifier];
        }
    }
    for (NSString *identifier in available) {
        if (identifier.length > 0 && ![result containsObject:identifier]) {
            [result addObject:identifier];
        }
    }
    return result;
}

- (void)setOrderedIdentifiers:(NSArray<NSString *> *)identifiers key:(NSString *)key
{
    NSMutableArray<NSString *> *sanitized = [NSMutableArray array];
    for (id entry in identifiers) {
        if ([entry isKindOfClass:[NSString class]] && [(NSString *)entry length] > 0 &&
            ![sanitized containsObject:entry]) {
            [sanitized addObject:entry];
        }
    }
    NSUserDefaults *defaults = [self currentDefaults];
    [defaults setObject:sanitized forKey:key];
    [defaults synchronize];
    [self postCurrentPreferencesChanged];
}

- (NSArray<NSString *> *)orderedIdentifiersForAvailableIdentifiers:(NSArray<NSString *> *)identifiers
{
    return [self orderedIdentifiersForAvailableIdentifiers:identifiers key:@"actionOrder"];
}

- (void)setOrderedActionIdentifiers:(NSArray<NSString *> *)identifiers
{
    [self setOrderedIdentifiers:identifiers key:@"actionOrder"];
}

- (NSArray<NSString *> *)orderedToolbarIdentifiersForAvailableIdentifiers:(NSArray<NSString *> *)identifiers
{
    return [self orderedIdentifiersForAvailableIdentifiers:identifiers key:@"toolbarActionOrder"];
}

- (void)setOrderedToolbarActionIdentifiers:(NSArray<NSString *> *)identifiers
{
    [self setOrderedIdentifiers:identifiers key:@"toolbarActionOrder"];
}

- (NSArray<NSString *> *)orderedBottomIdentifiersForAvailableIdentifiers:(NSArray<NSString *> *)identifiers
{
    return [self orderedIdentifiersForAvailableIdentifiers:identifiers key:@"bottomActionOrder"];
}

- (void)setOrderedBottomActionIdentifiers:(NSArray<NSString *> *)identifiers
{
    [self setOrderedIdentifiers:identifiers key:@"bottomActionOrder"];
}

- (BOOL)isBuiltInActionIdentifier:(NSString *)identifier
{
    return [SSActionSettingsStore isBuiltInActionIdentifier:identifier];
}

- (BOOL)isScreenshotExtensionIdentifier:(NSString *)identifier
{
    return [SSActionSettingsStore isScreenshotExtensionIdentifier:identifier];
}

- (BOOL)isScreenshotAPIPluginIdentifier:(NSString *)identifier
{
    return [SSActionSettingsStore isScreenshotAPIPluginIdentifier:identifier];
}

- (BOOL)isActionEnabled:(NSString *)identifier defaultValue:(BOOL)defaultValue
{
    if (identifier.length == 0) {
        return NO;
    }
    NSString *key = nil;
    NSString *suiteName = nil;
    if ([self isBuiltInActionIdentifier:identifier]) {
        key = [@"action-enabled-" stringByAppendingString:identifier];
        suiteName = SSPreferencesDomain;
    } else if ([self isScreenshotExtensionIdentifier:identifier]) {
        key = [@"extension-enabled-" stringByAppendingString:identifier];
        suiteName = SSPreferencesDomain;
    } else {
        key = [@"plugin-enabled-" stringByAppendingString:identifier];
        if (![identifier hasPrefix:@"com.axs.snapper4."] &&
            ![self isScreenshotAPIPluginIdentifier:identifier]) {
            suiteName = @"com.jontelang.snapper3preferences";
        } else {
            suiteName = SSPreferencesDomain;
        }
    }
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:suiteName];
    id value = [defaults objectForKey:key];
    if (value != nil) {
        return [value boolValue];
    }
    return defaultValue;
}

- (BOOL)isScreenshotPluginEnabled:(NSString *)identifier defaultValue:(BOOL)defaultValue
{
    if (identifier.length == 0) {
        return NO;
    }
    NSString *key = [@"plugin-enabled-" stringByAppendingString:identifier];
    id value = [[self currentDefaults] objectForKey:key];
    if (value != nil) {
        return [value boolValue];
    }
    return defaultValue;
}

- (void)setActionEnabled:(BOOL)enabled identifier:(NSString *)identifier
{
    if (identifier.length == 0) {
        return;
    }
    NSString *key = nil;
    NSString *suiteName = nil;
    BOOL postCurrent = NO;
    if ([self isBuiltInActionIdentifier:identifier]) {
        key = [@"action-enabled-" stringByAppendingString:identifier];
        suiteName = SSPreferencesDomain;
        postCurrent = YES;
    } else if ([self isScreenshotExtensionIdentifier:identifier]) {
        key = [@"extension-enabled-" stringByAppendingString:identifier];
        suiteName = SSPreferencesDomain;
        postCurrent = YES;
    } else {
        key = [@"plugin-enabled-" stringByAppendingString:identifier];
        if (![identifier hasPrefix:@"com.axs.snapper4."] &&
            ![self isScreenshotAPIPluginIdentifier:identifier]) {
            suiteName = @"com.jontelang.snapper3preferences";
        } else {
            suiteName = SSPreferencesDomain;
        }
    }
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:suiteName];
    [defaults setBool:enabled forKey:key];
    [defaults synchronize];
    if (postCurrent) {
        [self postCurrentPreferencesChanged];
    } else {
        CFNotificationCenterRef darwinCenter = CFNotificationCenterGetDarwinNotifyCenter();
        CFNotificationCenterPostNotification(darwinCenter,
                                             (__bridge CFStringRef)SSPluginPreferencesDidChangeNotification,
                                             NULL, NULL, true);
        CFNotificationCenterPostNotification(darwinCenter,
                                             CFSTR("com.jontelang.snapper3.reload.preferences"),
                                             NULL, NULL, true);
    }
}

- (void)postCurrentPreferencesChanged
{
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         (__bridge CFStringRef)SSPreferencesReloadNotification,
                                         NULL, NULL, true);
}

@end
