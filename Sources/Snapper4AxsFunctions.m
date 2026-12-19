#import "Snapper4AxsFunctions.h"
#import "Snapper4Exports.h"
#import <CommonCrypto/CommonDigest.h>
#import <objc/message.h>
#import <objc/runtime.h>

static void AxsPostPrefsSavedNotification(void) {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR("com.axs.snapper4.prefs/saved"),
                                         NULL, NULL, true);
}

BOOL AxsGetPrefBool(NSString *key, BOOL defaultValue) {
    CFPreferencesAppSynchronize((__bridge CFStringRef)kAxsPrefsDomain);
    CFTypeRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key,
                                                (__bridge CFStringRef)kAxsPrefsDomain);
    if (value != NULL) {
        if (CFGetTypeID(value) == CFBooleanGetTypeID()) {
            BOOL result = CFBooleanGetValue((CFBooleanRef)value);
            CFRelease(value);
            return result;
        }
        if (CFGetTypeID(value) == CFNumberGetTypeID()) {
            int numberValue = 0;
            CFNumberGetValue((CFNumberRef)value, kCFNumberIntType, &numberValue);
            CFRelease(value);
            return numberValue != 0;
        }
        CFRelease(value);
    }
    return defaultValue;
}

NSString *AxsGetPrefString(NSString *key, NSString *defaultValue) {
    CFPreferencesAppSynchronize((__bridge CFStringRef)kAxsPrefsDomain);
    CFTypeRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key,
                                                (__bridge CFStringRef)kAxsPrefsDomain);
    if (value != NULL) {
        if (CFGetTypeID(value) == CFStringGetTypeID()) {
            return (__bridge_transfer NSString *)value;
        }
        CFRelease(value);
    }
    return defaultValue;
}

double AxsGetPrefFloat(NSString *key, double defaultValue) {
    CFPreferencesAppSynchronize((__bridge CFStringRef)kAxsPrefsDomain);
    CFTypeRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key,
                                                (__bridge CFStringRef)kAxsPrefsDomain);
    double result = defaultValue;
    if (value != NULL) {
        if (CFGetTypeID(value) == CFNumberGetTypeID()) {
            double numberValue = 0;
            CFNumberGetValue((CFNumberRef)value, kCFNumberDoubleType, &numberValue);
            result = numberValue;
        }
        CFRelease(value);
    }
    return result;
}

void AxsSetPrefBool(NSString *key, BOOL value) {
    CFPreferencesSetAppValue((__bridge CFStringRef)key,
                             value ? kCFBooleanTrue : kCFBooleanFalse,
                             (__bridge CFStringRef)kAxsPrefsDomain);
    CFPreferencesAppSynchronize((__bridge CFStringRef)kAxsPrefsDomain);
    AxsPostPrefsSavedNotification();
}

void AxsSetPrefString(NSString *key, NSString *value) {
    CFPreferencesSetAppValue((__bridge CFStringRef)key,
                             (__bridge CFStringRef)value,
                             (__bridge CFStringRef)kAxsPrefsDomain);
    CFPreferencesAppSynchronize((__bridge CFStringRef)kAxsPrefsDomain);
    AxsPostPrefsSavedNotification();
}

void AxsSetPrefFloat(NSString *key, double value) {
    CFNumberRef number = CFNumberCreate(NULL, kCFNumberDoubleType, &value);
    CFPreferencesSetAppValue((__bridge CFStringRef)key, number,
                             (__bridge CFStringRef)kAxsPrefsDomain);
    if (number != NULL) {
        CFRelease(number);
    }
    CFPreferencesAppSynchronize((__bridge CFStringRef)kAxsPrefsDomain);
    AxsPostPrefsSavedNotification();
}

static NSString *AxsMD5DigestString(const unsigned char *digest) {
    NSMutableString *result = [NSMutableString stringWithCapacity:32];
    for (NSInteger i = 0; i < 16; i++) {
        [result appendFormat:@"%02x", digest[i]];
    }
    return result;
}

NSString *AxsMD5(NSString *string) {
    const char *utf8String = [string UTF8String];
    unsigned char digest[16];
    CC_MD5(utf8String, (CC_LONG)strlen(utf8String), digest);
    return AxsMD5DigestString(digest);
}

NSString *AxsMD5Data(NSData *data) {
    unsigned char digest[16];
    CC_MD5([data bytes], (CC_LONG)[data length], digest);
    return AxsMD5DigestString(digest);
}

NSString *AxsBaiduSign(NSString *appid, NSString *query, NSString *salt, NSString *appKey) {
    NSString *joined = [NSString stringWithFormat:@"%@%@%@%@", appid, query, salt, appKey];
    return AxsMD5(joined);
}

NSString *AxsBaiduImageSign(NSString *appid, NSData *imageData, NSString *salt, NSString *cuid, NSString *mac, NSString *appKey) {
    NSString *imageMD5 = AxsMD5Data(imageData);
    NSString *joined = [NSString stringWithFormat:@"%@%@%@%@%@%@", appid, imageMD5, salt, cuid, mac, appKey];
    return AxsMD5(joined);
}

NSData *AxsMultipartBody(NSString *boundary, NSDictionary *fields, NSData *fileData, NSString *fileFieldName, NSString *fileName, NSString *contentType) {
    NSMutableData *body = [NSMutableData data];
    [fields enumerateKeysAndObjectsUsingBlock:(void (^)(id, id, BOOL *))^(NSString *key, NSString *value) {
        NSString *header = [NSString stringWithFormat:@"--%@\r\n", boundary];
        [body appendData:[header dataUsingEncoding:NSUTF8StringEncoding]];
        NSString *fieldPart = [NSString stringWithFormat:@"Content-Disposition: form-data; name=\"%@\"\r\n\r\n%@\r\n", key, value];
        [body appendData:[fieldPart dataUsingEncoding:NSUTF8StringEncoding]];
    }];
    if ([fileData length] != 0) {
        NSString *header = [NSString stringWithFormat:@"--%@\r\n", boundary];
        [body appendData:[header dataUsingEncoding:NSUTF8StringEncoding]];
        NSString *disposition = [NSString stringWithFormat:@"Content-Disposition: form-data; name=\"%@\"; filename=\"%@\"\r\n", fileFieldName, fileName];
        [body appendData:[disposition dataUsingEncoding:NSUTF8StringEncoding]];
        NSString *typeHeader = [NSString stringWithFormat:@"Content-Type: %@\r\n\r\n", contentType];
        [body appendData:[typeHeader dataUsingEncoding:NSUTF8StringEncoding]];
        [body appendData:fileData];
        [body appendData:[@"\r\n" dataUsingEncoding:NSUTF8StringEncoding]];
    }
    NSString *footer = [NSString stringWithFormat:@"--%@--\r\n", boundary];
    [body appendData:[footer dataUsingEncoding:NSUTF8StringEncoding]];
    return body;
}

void AxsCopyToPasteboard(NSString *string) {
    if ([string length] != 0) {
        [UIPasteboard generalPasteboard].string = string;
    }
}

NSData *AxsJPEGDataFromImage(UIImage *image, double maxLength) {
    if (image == nil) {
        return nil;
    }
    double quality = 0.85;
    NSData *data = UIImageJPEGRepresentation(image, quality);
    if (data == nil) {
        return nil;
    }
    while ((double)[data length] > maxLength && quality > 0.1) {
        quality -= 0.1;
        data = UIImageJPEGRepresentation(image, quality);
    }
    return data;
}

NSString *AxsFrontMostAppBundleID(void) {
    UIApplication *application = [UIApplication sharedApplication];
    SEL frontMostSelector = NSSelectorFromString(@"_accessibilityFrontMostApplication");
    if ([application respondsToSelector:frontMostSelector]) {
        id frontMostApplication = ((id (*)(id, SEL))objc_msgSend)(application, frontMostSelector);
        if (frontMostApplication != nil && [frontMostApplication respondsToSelector:@selector(bundleIdentifier)]) {
            NSString *bundleIdentifier = [frontMostApplication bundleIdentifier];
            if ([bundleIdentifier length] != 0) {
                return bundleIdentifier;
            }
        }
    }
    return @"com.apple.springboard";
}

UIImage *AxsSnapper3ScreenShot(void) {
    Class snapperWindowClass = NSClassFromString(@"SnapperWindow");
    if (snapperWindowClass == Nil) {
        return nil;
    }
    for (UIWindow *window in [[UIApplication sharedApplication] windows]) {
        if (![window isKindOfClass:snapperWindowClass]) {
            continue;
        }
        Ivar cropOverlayIvar = class_getInstanceVariable([window class], "cropOverlay");
        if (cropOverlayIvar == NULL) {
            continue;
        }
        id cropOverlay = object_getIvar(window, cropOverlayIvar);
        if (cropOverlay == nil) {
            continue;
        }
        Ivar imageIvar = class_getInstanceVariable([cropOverlay class], "tempFrozenImageOrNil");
        if (imageIvar == NULL) {
            continue;
        }
        id image = object_getIvar(cropOverlay, imageIvar);
        if ([image isKindOfClass:[UIImage class]]) {
            return image;
        }
    }
    return nil;
}
