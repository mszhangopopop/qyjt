#import "AxsPrefsStore.h"
#import <CoreFoundation/CoreFoundation.h>

@implementation AxsPrefsStore

+ (instancetype)sharedStore {
    static AxsPrefsStore *sharedStore = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedStore = [[self alloc] init];
    });
    return sharedStore;
}

- (NSUserDefaults *)defaults {
    return [[NSUserDefaults alloc] initWithSuiteName:@"com.axs.snapper4.prefs"];
}

- (NSString *)prefixAndSuiteForIdentifier:(NSString *)identifier suite:(NSString **)suite {
    NSString *prefix = nil;
    NSString *suiteName = @"com.axs.snapper4.prefs";
    if ([identifier hasPrefix:@"com.axs.snapper4.action."]) {
        prefix = @"action-enabled-";
    } else if ([identifier hasPrefix:@"com.axs.snapper4.extension."]) {
        prefix = @"extension-enabled-";
    } else if ([identifier hasPrefix:@"com.axs.snapper4."]) {
        prefix = @"plugin-enabled-";
    } else {
        prefix = @"plugin-enabled-";
        suiteName = @"com.jontelang.snapper3preferences";
        for (NSDictionary *record in [self registeredPlugins]) {
            if ([record[@"identifier"] isEqualToString:identifier] && [record[@"stayShotAPI"] boolValue]) {
                suiteName = @"com.axs.snapper4.prefs";
                break;
            }
        }
    }
    if (suite != NULL) {
        *suite = suiteName;
    }
    return prefix;
}

- (BOOL)isActionEnabled:(NSString *)identifier defaultValue:(BOOL)defaultValue {
    if (identifier.length == 0) {
        return NO;
    }
    NSString *suiteName = nil;
    NSString *prefix = [self prefixAndSuiteForIdentifier:identifier suite:&suiteName];
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:suiteName];
    id value = [defaults objectForKey:[prefix stringByAppendingString:identifier]];
    if (value != nil) {
        return [value boolValue];
    }
    return defaultValue;
}

- (void)setActionEnabled:(BOOL)enabled identifier:(NSString *)identifier {
    if (identifier.length == 0) {
        return;
    }
    NSString *suiteName = nil;
    NSString *prefix = [self prefixAndSuiteForIdentifier:identifier suite:&suiteName];
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:suiteName];
    [defaults setBool:enabled forKey:[prefix stringByAppendingString:identifier]];
    [defaults synchronize];
    [self postReload];
}

- (NSArray<NSString *> *)orderedIdentifiersForAvailableIdentifiers:(NSArray<NSString *> *)availableIdentifiers key:(NSString *)key {
    NSMutableArray<NSString *> *ordered = [NSMutableArray array];
    NSArray *saved = [[self defaults] arrayForKey:key];
    for (NSString *identifier in saved) {
        if ([availableIdentifiers containsObject:identifier] && ![ordered containsObject:identifier]) {
            [ordered addObject:identifier];
        }
    }
    for (NSString *identifier in availableIdentifiers) {
        if (identifier.length != 0 && ![ordered containsObject:identifier]) {
            [ordered addObject:identifier];
        }
    }
    return ordered;
}

- (void)setOrderedIdentifiers:(NSArray<NSString *> *)identifiers key:(NSString *)key {
    NSUserDefaults *defaults = [self defaults];
    [defaults setObject:identifiers forKey:key];
    [defaults synchronize];
    [self postReload];
}

- (NSArray<NSDictionary *> *)registeredPlugins {
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:@"com.axs.snapper4.plugins"];
    id stored = [defaults objectForKey:@"registeredPlugins"];
    if (![stored isKindOfClass:[NSArray class]]) {
        return @[];
    }
    NSMutableArray<NSDictionary *> *plugins = [NSMutableArray array];
    for (id record in (NSArray *)stored) {
        if ([record isKindOfClass:[NSDictionary class]]) {
            NSString *identifier = record[@"identifier"];
            NSString *name = record[@"name"];
            if (identifier.length != 0 && name.length != 0) {
                [plugins addObject:record];
            }
        }
    }
    return plugins;
}

- (void)postReload {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR("com.axs.snapper4.prefs/reload"),
                                         NULL, NULL, true);
}

@end
