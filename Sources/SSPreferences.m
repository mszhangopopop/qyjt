#import "SSPreferences.h"
#import "Snapper4Exports.h"
#import <CoreFoundation/CoreFoundation.h>

static void SSPreferencesDarwinNotificationCallback(CFNotificationCenterRef center,
                                                    void *observer,
                                                    CFStringRef name,
                                                    const void *object,
                                                    CFDictionaryRef userInfo)
{
    [(__bridge SSPreferences *)observer reload];
}

@implementation SSPreferences {
    BOOL _iconLoadingEnabled;
    NSString *_iconThemeFolder;
}

@synthesize enabled = _enabled;
@synthesize homePowerMode = _homePowerMode;
@synthesize screenshotDelay = _screenshotDelay;
@synthesize iconLoadingEnabled = _iconLoadingEnabled;
@synthesize iconThemeFolder = _iconThemeFolder;

+ (instancetype)sharedInstance
{
    static SSPreferences *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] initPrivate];
    });
    return sharedInstance;
}

- (instancetype)init
{
    return [SSPreferences sharedInstance];
}

- (instancetype)initPrivate
{
    self = [super init];
    if (self) {
        [self reload];
        CFNotificationCenterRef darwinCenter = CFNotificationCenterGetDarwinNotifyCenter();
        CFNotificationCenterAddObserver(darwinCenter,
                                        (__bridge const void *)self,
                                        SSPreferencesDarwinNotificationCallback,
                                        (__bridge CFStringRef)SSPreferencesReloadNotification,
                                        NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);
        CFNotificationCenterAddObserver(darwinCenter,
                                        (__bridge const void *)self,
                                        SSPreferencesDarwinNotificationCallback,
                                        CFSTR("com.jontelang.snapper3.reload.preferences"),
                                        NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);
    }
    return self;
}

- (id)valueForKey:(NSString *)key current:(NSUserDefaults *)current legacy:(NSUserDefaults *)legacy
{
    id value = [current objectForKey:key];
    if (value == nil) {
        value = [legacy objectForKey:key];
    }
    return value;
}

- (void)reload
{
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:SSPreferencesDomain];
    NSUserDefaults *legacyDefaults = [[NSUserDefaults alloc] initWithSuiteName:@"com.jontelang.snapper3preferences"];

    id enabledValue = [defaults objectForKey:@"enabled"];
    self.enabled = enabledValue == nil ? YES : [enabledValue boolValue];

    self.iconLoadingEnabled = [defaults boolForKey:@"iconLoadingEnabled"];

    id folderValue = [defaults objectForKey:@"iconThemeFolder"];
    NSString *folder = nil;
    if ([folderValue isKindOfClass:[NSString class]]) {
        folder = [folderValue stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    }
    if (folder.length == 0 || [folder containsString:@"/"] || [folder containsString:@".."]) {
        folder = nil;
    }
    self.iconThemeFolder = folder;

    id modeValue = [defaults objectForKey:@"homePowerMode"];
    if (modeValue == nil) {
        self.homePowerMode = 1;
        [defaults setInteger:1 forKey:@"homePowerMode"];
        [defaults synchronize];
    } else {
        NSInteger mode = [modeValue integerValue];
        if (mode != 1 && mode != 2) {
            mode = 1;
        }
        self.homePowerMode = mode;
    }

    id delayValue = [self valueForKey:@"screenshotDelay" current:defaults legacy:legacyDefaults];
    NSTimeInterval delay = delayValue == nil ? 0.05 : [delayValue doubleValue];
    self.screenshotDelay = MIN(MAX(delay, 0.0), 1.0);

    [[NSNotificationCenter defaultCenter] postNotificationName:SSPreferencesDidReloadNotification object:self];
}

@end
