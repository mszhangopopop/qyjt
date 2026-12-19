#import "Snapper4Exports.h"

UIWindowLevel SSOverlayWindowLevel(void) {
    return UIWindowLevelAlert + 1.0;
}

UIWindowScene *SSActiveWindowScene(void) {
    for (UIScene *scene in [[UIApplication sharedApplication] connectedScenes]) {
        if (![scene isKindOfClass:[UIWindowScene class]]) {
            continue;
        }
        NSString *persistentIdentifier = scene.session.persistentIdentifier;
        if ([persistentIdentifier isEqualToString:@"com.apple.springboard"]) {
            return (UIWindowScene *)scene;
        }
    }
    for (UIScene *scene in [[UIApplication sharedApplication] connectedScenes]) {
        if (![scene isKindOfClass:[UIWindowScene class]]) {
            continue;
        }
        NSString *persistentIdentifier = scene.session.persistentIdentifier;
        if (![persistentIdentifier containsString:@"SystemAperture"] &&
            scene.activationState == UISceneActivationStateForegroundActive) {
            return (UIWindowScene *)scene;
        }
    }
    for (UIScene *scene in [[UIApplication sharedApplication] connectedScenes]) {
        if ([scene isKindOfClass:[UIWindowScene class]]) {
            return (UIWindowScene *)scene;
        }
    }
    return nil;
}

NSString *SSSnapper4ResourcesBundlePath(void) {
    static NSString *cachedPath = nil;
    if ([cachedPath length] == 0) {
        NSFileManager *fileManager = [NSFileManager defaultManager];
        @synchronized (fileManager) {
            if ([cachedPath length] == 0) {
                NSString *bundleComponent = @"Library/Application Support/Snapper4/Snapper4Resources.bundle";
                for (NSString *prefix in @[@"/", @"/var/jb"]) {
                    NSString *candidate = [prefix stringByAppendingPathComponent:bundleComponent];
                    BOOL isDirectory = NO;
                    if ([fileManager fileExistsAtPath:candidate isDirectory:&isDirectory] && isDirectory) {
                        cachedPath = [candidate copy];
                        return cachedPath;
                    }
                }
                for (NSString *prefix in @[@"/var/containers/Bundle/Application", @"/var"]) {
                    NSArray<NSString *> *entries = [fileManager contentsOfDirectoryAtPath:prefix error:nil];
                    for (NSString *entry in entries) {
                        if (![entry hasPrefix:@".jbroot"] && ![entry hasPrefix:@"jbroot"]) {
                            continue;
                        }
                        NSString *candidate = [[prefix stringByAppendingPathComponent:entry]
                            stringByAppendingPathComponent:bundleComponent];
                        BOOL isDirectory = NO;
                        if ([fileManager fileExistsAtPath:candidate isDirectory:&isDirectory] && isDirectory) {
                            cachedPath = [candidate copy];
                            return cachedPath;
                        }
                    }
                }
            }
        }
    }
    return cachedPath;
}

NSString *SSLocalizedText(NSString *text) {
    if (text == nil) {
        return nil;
    }
    static NSBundle *resourcesBundle = nil;
    if (resourcesBundle == nil) {
        NSString *bundlePath = SSSnapper4ResourcesBundlePath();
        if (bundlePath != nil) {
            resourcesBundle = [NSBundle bundleWithPath:bundlePath];
        }
        if (resourcesBundle == nil) {
            return text;
        }
    }
    NSString *localized = [resourcesBundle localizedStringForKey:text value:text table:nil];
    if (localized != nil) {
        return localized;
    }
    return text;
}
