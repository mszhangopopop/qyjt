#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <AudioToolbox/AudioToolbox.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import "Snapper4Exports.h"
#import "SSPackageIntegrity.h"
#import "Snapper4AxsFunctions.h"

extern void MSHookMessageEx(Class _class, SEL message, IMP hook, IMP *old);
extern CFNotificationCenterRef CFNotificationCenterGetDistributedCenter(void);

@interface SSCoordinator : NSObject
+ (instancetype)sharedInstance;
- (void)beginCaptureWithMode:(NSInteger)mode;
- (void)cancelCaptureInterface;
- (void)scheduleCaptureInterfaceDismissalAfterNativeScreenshot;
- (UIImage *)frozenSourceImage;
@end

@interface SSPreferences : NSObject
+ (instancetype)sharedInstance;
- (BOOL)isEnabled;
@end

@interface SSScreenshotRouter : NSObject
+ (instancetype)sharedInstance;
- (NSInteger)routeSystemScreenshot;
@end

@interface SSPluginManagerBase : NSObject
- (NSArray *)allPlugins;
@end

@interface Snapper4PluginManager : SSPluginManagerBase
+ (instancetype)sharedInstance;
- (void)registerPlugin:(id)plugin;
@end

@interface Snapper3PluginManager : NSObject
+ (instancetype)sharedInstance;
@end

@interface SSScreenshotExtensionManager : NSObject
+ (instancetype)sharedInstance;
@end

@interface ScreenshotAPI : NSObject
+ (instancetype)sharedAPI;
@end

@interface SSSnapperBuiltInPluginRegistrar : NSObject
+ (void)registerBuiltInPlugins;
@end

@interface AxsSileoTranslate : NSObject
+ (void)install;
@end

@interface AxsVolDownFreeze : NSObject
+ (void)install;
@end

@interface AxsSileoGestureTarget : NSObject
- (instancetype)initWithView:(UIView *)view;
@end

@interface AxsAIPlugin : NSObject
- (instancetype)initWithToolIndex:(NSInteger)toolIndex;
@end

@interface AxsBottomAnnotationPlugin : NSObject
@end

@interface AxsAnnotationPlugin : NSObject
@end

@interface AxsLongScreenshotPlugin : NSObject
@end

@interface AxsOCRPlugin : NSObject
@end

@interface AxsTranslatePlugin : NSObject
@end

@interface UIWindow (Snapper4Screenshot)
- (UIImage *)takeFullScreenShot;
- (UIImage *)takeScreenShot;
@end

static void (*OrigTakeScreenshotAndEdit)(id, SEL, id);
static void (*OrigApplicationOpenURL)(id, SEL, NSURL *, id, BOOL, id, id, BOOL, id);
__attribute__((visibility("hidden"))) id (*AxsVolDownFreezeSnapperWindowOriginalInitWithFrame)(id, SEL, CGRect);
__attribute__((visibility("hidden"))) void (*AxsVolDownFreezeVolumeButtonDownOriginal)(id, SEL, BOOL, NSInteger);
__attribute__((visibility("hidden"))) void (*AxsVolDownFreezeVolumeButtonUpOriginal)(id, SEL, BOOL);

static dispatch_block_t PendingVolDownFreezeBlock;
static BOOL VolDownFreezeCallInProgress;
static id CurrentSnapperWindow;

static void HookTakeScreenshotAndEdit(id self, SEL _cmd, id object) {
    if (!SSPackageIntegrityGuardIsAuthorized()) {
        OrigTakeScreenshotAndEdit(self, _cmd, object);
        return;
    }
    NSInteger route = [[SSScreenshotRouter sharedInstance] routeSystemScreenshot];
    if (route == 1) {
        OrigTakeScreenshotAndEdit(self, _cmd, object);
        [[SSCoordinator sharedInstance] scheduleCaptureInterfaceDismissalAfterNativeScreenshot];
    } else if (route == 0) {
        OrigTakeScreenshotAndEdit(self, _cmd, object);
    }
}

static void HookApplicationOpenURL(id self, SEL _cmd, NSURL *url, id application, BOOL animating, id activationSettings, id origin, BOOL notifyLSOnFailure, id result) {
    NSString *urlString = [[url absoluteString] lowercaseString];
    BOOL isFreezeLink = [urlString containsString:@"snapper4_freeze"];
    BOOL isLongLink = [urlString containsString:@"snapper4_long"];
    if ([urlString length] == 0 || (!isFreezeLink && !isLongLink)) {
        if (OrigApplicationOpenURL != NULL) {
            OrigApplicationOpenURL(self, _cmd, url, application, animating, activationSettings, origin, notifyLSOnFailure, result);
        }
        return;
    }
    if (![[SSPreferences sharedInstance] isEnabled]) {
        return;
    }
    NSString *mode = isLongLink ? @"long" : @"freeze";
    if ([mode isEqualToString:@"freeze"]) {
        [[SSCoordinator sharedInstance] beginCaptureWithMode:3];
        return;
    }
    if ([mode isEqualToString:@"long"]) {
        NSArray *plugins = [[Snapper4PluginManager sharedInstance] allPlugins];
        for (id plugin in plugins) {
            NSString *identifier = ((NSString *(*)(id, SEL))objc_msgSend)(plugin, @selector(pluginIdentifier));
            if (![identifier isEqualToString:@"com.axs.snapper4.plugin.long-screenshot"]) {
                continue;
            }
            SEL actionSelector = @selector(internal_doActionBarAction:);
            if ([plugin respondsToSelector:actionSelector]) {
                ((void (*)(id, SEL, NSInteger))objc_msgSend)(plugin, actionSelector, 0);
            }
            break;
        }
    }
}

__attribute__((visibility("hidden"))) id AxsVolDownFreezeSnapperWindowInitWithFrame(id self, SEL _cmd, CGRect frame) {
    id result = AxsVolDownFreezeSnapperWindowOriginalInitWithFrame(self, _cmd, frame);
    if (result != nil) {
        CurrentSnapperWindow = result;
    }
    return result;
}

__attribute__((visibility("hidden"))) void AxsVolDownFreezeVolumeButtonDown(id self, SEL _cmd, BOOL increase, NSInteger modifiers) {
    if (!increase) {
        BOOL enabled = AxsGetPrefBool(kPrefPluginEnabled, YES);
        BOOL freezeEnabled = enabled && AxsGetPrefBool(kPrefVolDownFreeze, YES);
        if (enabled && freezeEnabled && !VolDownFreezeCallInProgress) {
            PendingVolDownFreezeBlock = dispatch_block_create(0, ^{
                SEL showFreezeSelector = sel_registerName("showFreezeSnapper");
                if (CurrentSnapperWindow != nil &&
                    [CurrentSnapperWindow respondsToSelector:showFreezeSelector]) {
                    ((void (*)(id, SEL))objc_msgSend)(CurrentSnapperWindow, showFreezeSelector);
                } else {
                    [[SSCoordinator sharedInstance] beginCaptureWithMode:3];
                }
                AudioServicesPlaySystemSound(1519);
                PendingVolDownFreezeBlock = nil;
            });
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 200000000),
                           dispatch_get_main_queue(), PendingVolDownFreezeBlock);
            return;
        }
        if (AxsVolDownFreezeVolumeButtonDownOriginal == NULL) {
            return;
        }
        AxsVolDownFreezeVolumeButtonDownOriginal(self, _cmd, NO, modifiers);
        return;
    }
    if (AxsVolDownFreezeVolumeButtonDownOriginal == NULL) {
        return;
    }
    AxsVolDownFreezeVolumeButtonDownOriginal(self, _cmd, YES, modifiers);
}

__attribute__((visibility("hidden"))) void AxsVolDownFreezeVolumeButtonUp(id self, SEL _cmd, BOOL increase) {
    if (!increase) {
        BOOL enabled = AxsGetPrefBool(kPrefPluginEnabled, YES);
        BOOL freezeEnabled = enabled && AxsGetPrefBool(kPrefVolDownFreeze, YES);
        if (enabled && freezeEnabled) {
            if (PendingVolDownFreezeBlock != nil) {
                dispatch_block_cancel(PendingVolDownFreezeBlock);
                PendingVolDownFreezeBlock = nil;
                VolDownFreezeCallInProgress = YES;
                if (AxsVolDownFreezeVolumeButtonDownOriginal != NULL) {
                    AxsVolDownFreezeVolumeButtonDownOriginal(self, _cmd, NO, 0);
                }
                if (AxsVolDownFreezeVolumeButtonUpOriginal != NULL) {
                    AxsVolDownFreezeVolumeButtonUpOriginal(self, _cmd, NO);
                }
                VolDownFreezeCallInProgress = NO;
                return;
            }
            if (AxsVolDownFreezeVolumeButtonUpOriginal == NULL) {
                return;
            }
            AxsVolDownFreezeVolumeButtonUpOriginal(self, _cmd, NO);
            return;
        }
        if (AxsVolDownFreezeVolumeButtonUpOriginal == NULL) {
            return;
        }
        AxsVolDownFreezeVolumeButtonUpOriginal(self, _cmd, NO);
        return;
    }
    if (AxsVolDownFreezeVolumeButtonUpOriginal == NULL) {
        return;
    }
    AxsVolDownFreezeVolumeButtonUpOriginal(self, _cmd, YES);
}

static void PostFrozenImageReply(NSString *replyName) {
    UIImage *image = [[SSCoordinator sharedInstance] frozenSourceImage];
    if (image == nil) {
        return;
    }
    NSData *pngData = UIImagePNGRepresentation(image);
    if (pngData == nil) {
        return;
    }
    NSDictionary *userInfo = @{@"image": pngData};
    CFNotificationCenterPostNotification(CFNotificationCenterGetDistributedCenter(),
                                         (__bridge CFStringRef)replyName, NULL,
                                         (__bridge CFDictionaryRef)userInfo, true);
}

static void ReplyWithScreenshot(NSString *replyName, BOOL fullScreen) {
    UIWindow *keyWindow = [[UIApplication sharedApplication] keyWindow];
    UIImage *image = fullScreen ? [keyWindow takeFullScreenShot] : [keyWindow takeScreenShot];
    if (image == nil) {
        return;
    }
    NSData *pngData = UIImagePNGRepresentation(image);
    NSDictionary *userInfo = @{@"image": pngData ?: [NSData data]};
    CFNotificationCenterPostNotification(CFNotificationCenterGetDistributedCenter(),
                                         (__bridge CFStringRef)replyName, NULL,
                                         (__bridge CFDictionaryRef)userInfo, true);
}

static void PrefsSavedCallback(CFNotificationCenterRef center, void *observer, CFStringRef name,
                               const void *object, CFDictionaryRef userInfo) {
    CFPreferencesAppSynchronize(CFSTR("com.axs.snapper4.prefs"));
}

static void SpringBoardLaunchedCallback(CFNotificationCenterRef center, void *observer, CFStringRef name,
                                        const void *object, CFDictionaryRef userInfo) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2000000000), dispatch_get_main_queue(), ^{
        Snapper4PluginManager *manager = [Snapper4PluginManager sharedInstance];
        [manager registerPlugin:[[AxsBottomAnnotationPlugin alloc] init]];
        [manager registerPlugin:[[AxsAnnotationPlugin alloc] init]];
        [manager registerPlugin:[[AxsLongScreenshotPlugin alloc] init]];
        [manager registerPlugin:[[AxsOCRPlugin alloc] init]];
        [manager registerPlugin:[[AxsTranslatePlugin alloc] init]];
        [manager registerPlugin:[[AxsAIPlugin alloc] initWithToolIndex:0]];
        [manager registerPlugin:[[AxsAIPlugin alloc] initWithToolIndex:1]];
    });
}

static void BigShotRequestCallback(CFNotificationCenterRef center, void *observer, CFStringRef name,
                                   const void *object, CFDictionaryRef userInfo) {
    NSString *bundle = [(__bridge NSDictionary *)userInfo objectForKey:@"bundle"];
    NSString *ownBundle = [[NSBundle mainBundle] bundleIdentifier];
    if ([bundle isEqualToString:ownBundle]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            ReplyWithScreenshot(@"com.axs.snapper4.bigshot.reply", YES);
        });
    }
}

static void TagShotRequestCallback(CFNotificationCenterRef center, void *observer, CFStringRef name,
                                   const void *object, CFDictionaryRef userInfo) {
    NSString *bundle = [(__bridge NSDictionary *)userInfo objectForKey:@"bundle"];
    NSString *ownBundle = [[NSBundle mainBundle] bundleIdentifier];
    if ([bundle isEqualToString:ownBundle]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            ReplyWithScreenshot(@"com.axs.snapper4.tagshot.reply", NO);
        });
    }
}

static void TagShotReplyCallback(CFNotificationCenterRef center, void *observer, CFStringRef name,
                                 const void *object, CFDictionaryRef userInfo) {
    PostFrozenImageReply(@"com.axs.snapper4.tagshot.reply");
}

static void BigShotReplyCallback(CFNotificationCenterRef center, void *observer, CFStringRef name,
                                 const void *object, CFDictionaryRef userInfo) {
    PostFrozenImageReply(@"com.axs.snapper4.bigshot.reply");
}

static void CloseCropCallback(CFNotificationCenterRef center, void *observer, CFStringRef name,
                              const void *object, CFDictionaryRef userInfo) {
    dispatch_async(dispatch_get_main_queue(), ^{
        [[SSCoordinator sharedInstance] cancelCaptureInterface];
    });
}

__attribute__((constructor)) static void Snapper4MainConstructor(void) {
    NSString *bundleIdentifier = [[NSBundle mainBundle] bundleIdentifier];
    if ([bundleIdentifier isEqualToString:@"org.coolstar.SileoStore"]) {
        [AxsSileoTranslate install];
        return;
    }
    if ([bundleIdentifier isEqualToString:@"com.apple.springboard"]) {
        Class springBoardClass = objc_getClass("SpringBoard");
        MSHookMessageEx(springBoardClass, sel_registerName("_takeScreenshotAndEdit:"),
                        (IMP)HookTakeScreenshotAndEdit, (IMP *)&OrigTakeScreenshotAndEdit);
        SEL openURLSelector = sel_registerName("applicationOpenURL:withApplication:animating:activationSettings:origin:notifyLSOnFailure:withResult:");
        if (class_getInstanceMethod(springBoardClass, openURLSelector) != NULL) {
            MSHookMessageEx(springBoardClass, openURLSelector,
                            (IMP)HookApplicationOpenURL, (IMP *)&OrigApplicationOpenURL);
        }
        [[NSNotificationCenter defaultCenter] addObserverForName:SSPackageIntegrityDidInvalidateNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *notification) {
            [[SSCoordinator sharedInstance] cancelCaptureInterface];
        }];
        SSPackageIntegrityGuardStartMonitoring();
        [SSPreferences sharedInstance];
        [Snapper3PluginManager sharedInstance];
        [SSScreenshotExtensionManager sharedInstance];
        [ScreenshotAPI sharedAPI];
        [SSSnapperBuiltInPluginRegistrar registerBuiltInPlugins];
        [AxsVolDownFreeze install];
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
                                        PrefsSavedCallback, CFSTR("com.axs.snapper4.prefs/saved"),
                                        NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
                                        SpringBoardLaunchedCallback, CFSTR("SBSpringBoardDidLaunchNotification"),
                                        NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
    } else {
        CFNotificationCenterAddObserver(CFNotificationCenterGetDistributedCenter(), NULL,
                                        BigShotRequestCallback, CFSTR("com.axs.snapper4.bigshot.request"),
                                        NULL, CFNotificationSuspensionBehaviorCoalesce);
        CFNotificationCenterAddObserver(CFNotificationCenterGetDistributedCenter(), NULL,
                                        TagShotRequestCallback, CFSTR("com.axs.snapper4.tagshot.request"),
                                        NULL, CFNotificationSuspensionBehaviorCoalesce);
    }
}

__attribute__((constructor)) static void Snapper4ReplyConstructor(void) {
    CFNotificationCenterRef center = CFNotificationCenterGetDistributedCenter();
    CFNotificationCenterAddObserver(center, NULL, TagShotReplyCallback,
                                    CFSTR("com.axs.snapper4.tagshot.request"), NULL,
                                    CFNotificationSuspensionBehaviorDeliverImmediately);
    CFNotificationCenterAddObserver(center, NULL, BigShotReplyCallback,
                                    CFSTR("com.axs.snapper4.bigshot.request"), NULL,
                                    CFNotificationSuspensionBehaviorDeliverImmediately);
    CFNotificationCenterAddObserver(center, NULL, CloseCropCallback,
                                    CFSTR("com.jontelang.snapper3.closecrop"), NULL,
                                    CFNotificationSuspensionBehaviorDeliverImmediately);
}
