#import "Snapper4RootListController.h"
#import "Snapper4DeepLinkPickerController.h"
#import <CoreFoundation/CoreFoundation.h>

@implementation Snapper4RootListController

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshLongShotVisibility];
}

- (void)refreshLongShotVisibility {
    _specifiers = nil;
    [self reloadSpecifiers];
}

- (NSArray *)specifiers {
    if (_specifiers == nil) {
        _specifiers = [[self loadSpecifiersFromPlistName:@"Root" target:self] mutableCopy];
        NSString *mode = [self readValueForKey:@"LongScreenshotMode" fallback:@"stitch"];
        if ([mode isEqualToString:@"bigshot"]) {
            for (PSSpecifier *specifier in _specifiers) {
                if ([[specifier propertyForKey:@"key"] isEqualToString:@"LongScreenshotResolution"]) {
                    [_specifiers removeObject:specifier];
                    break;
                }
            }
        }
        [self addAboutGroup];
    }
    return _specifiers;
}

- (void)addAboutGroup {
    PSSpecifier *group = [PSSpecifier groupSpecifierWithName:@"关于我们"];
    [_specifiers addObject:group];
    [_specifiers addObject:[self aboutButton:@"Sileo 越狱源" action:@selector(openSileoRepo)]];
    [_specifiers addObject:[self aboutButton:@"TG 分享频道" action:@selector(openTelegramChannel)]];
}

- (PSSpecifier *)aboutButton:(NSString *)title action:(SEL)action {
    PSSpecifier *specifier = [PSSpecifier preferenceSpecifierNamed:title
                                                              target:self
                                                                 set:nil
                                                                 get:nil
                                                              detail:nil
                                                                cell:PSButtonCell
                                                                edit:nil];
    [specifier setButtonAction:action];
    return specifier;
}

- (void)openURL:(NSURL *)url fallback:(NSURL *)fallback {
    UIApplication *application = [UIApplication sharedApplication];
    if (url == nil) {
        if (fallback != nil) {
            [application openURL:fallback options:@{} completionHandler:nil];
        }
        return;
    }
    [application openURL:url options:@{} completionHandler:^(BOOL success) {
        if (!success && fallback != nil) {
            [application openURL:fallback options:@{} completionHandler:nil];
        }
    }];
}

- (void)openSileoRepo {
    NSString *encoded = [@"https://iosdumpzzz.github.io/iosdump.repo" stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"sileo://source/%@", encoded]];
    if (url == nil) {
        url = [NSURL URLWithString:[NSString stringWithFormat:@"sileo://add-source?source=%@", encoded ?: @"https://iosdumpzzz.github.io/iosdump.repo"]];
    }
    [self openURL:url fallback:[NSURL URLWithString:@"https://iosdumpzzz.github.io/iosdump.repo"]];
}

- (void)openTelegramChannel {
    [self openURL:[NSURL URLWithString:@"tg://resolve?domain=iosdumpzzz"]
         fallback:[NSURL URLWithString:@"https://t.me/iosdumpzzz"]];
}

- (void)showURLDeepLinks {
    Snapper4DeepLinkPickerController *picker = [[Snapper4DeepLinkPickerController alloc] init];
    UINavigationController *navigationController = [[UINavigationController alloc] initWithRootViewController:picker];
    navigationController.modalPresentationStyle = UIModalPresentationPageSheet;
    if (@available(iOS 15.0, *)) {
        UISheetPresentationController *sheet = navigationController.sheetPresentationController;
        sheet.detents = @[ [UISheetPresentationControllerDetent mediumDetent] ];
        sheet.prefersGrabberVisible = YES;
        sheet.prefersScrollingExpandsWhenScrolledToEdge = NO;
    }
    [self presentViewController:navigationController animated:YES completion:nil];
}

- (id)readValueForKey:(NSString *)key fallback:(id)fallback {
    CFPreferencesAppSynchronize(CFSTR("com.axs.snapper4.prefs"));
    CFTypeRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key, CFSTR("com.axs.snapper4.prefs"));
    if (value != NULL) {
        if (CFGetTypeID(value) == CFStringGetTypeID()) {
            NSString *string = CFBridgingRelease(value);
            if (string.length != 0) {
                return string;
            }
            return fallback;
        }
        CFRelease(value);
    }
    return fallback;
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    [super setPreferenceValue:value specifier:specifier];
    NSString *notification = specifier.properties[@"PostNotification"];
    if (notification.length != 0) {
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                             (__bridge CFStringRef)notification,
                                             NULL, NULL, true);
    }
    if ([[specifier propertyForKey:@"key"] isEqualToString:@"LongScreenshotMode"]) {
        [self refreshLongShotVisibility];
    }
}

@end
