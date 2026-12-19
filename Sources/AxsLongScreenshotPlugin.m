#import "AxsLongScreenshotPlugin.h"
#import "AxsLongScreenshotCapture.h"
#import "AxsLongScreenshotCoordinator.h"
#import "AxsBigShotResultWindow.h"
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>

@interface SSResourceLoader : NSObject
+ (UIImage *)actionImageNamed:(NSString *)name fallbackSystemName:(NSString *)fallbackSystemName;
@end

extern CFNotificationCenterRef CFNotificationCenterGetDistributedCenter(void);
extern NSString *AxsFrontMostAppBundleID(void);
extern UIImage *AxsSnapper3ScreenShot(void);

@interface AxsLongScreenshotPlugin () {
    AxsLongScreenshotCoordinator *_coordinator;
@public
    BOOL _bigShotWaiting;
@protected
    AxsBigShotResultWindow *_resultWindow;
    double _lastActionTime;
    BOOL _capturing;
}
- (void)_hideSnapperWindows;
- (void)_restoreSnapperWindows;
- (void)_presentResultWithImage:(UIImage *)image;
@end

static void AxsBigShotReplyCallback(CFNotificationCenterRef center, void *observer, CFNotificationName name, const void *object, CFDictionaryRef userInfo)
{
    AxsLongScreenshotPlugin *plugin = (__bridge AxsLongScreenshotPlugin *)observer;
    if (!plugin->_bigShotWaiting) {
        return;
    }
    plugin->_bigShotWaiting = NO;
    CFNotificationCenterRemoveObserver(CFNotificationCenterGetDistributedCenter(), observer, CFSTR("com.axs.snapper4.bigshot.reply"), NULL);
    NSData *imageData = [(__bridge NSDictionary *)userInfo objectForKey:@"image"];
    UIImage *image = imageData ? [UIImage imageWithData:imageData] : nil;
    [plugin _presentResultWithImage:image];
}

@implementation AxsLongScreenshotPlugin

- (BOOL)removeSnapAfterProcessing
{
    return YES;
}

- (UIImage *)image
{
    return [SSResourceLoader actionImageNamed:@"long" fallbackSystemName:@"rectangle.portrait.and.arrow.right"];
}

- (UIImage *)imageForMenuAndSettings
{
    return [self image];
}

- (NSString *)pluginIdentifier
{
    return @"com.axs.snapper4.plugin.long-screenshot";
}

- (BOOL)disabledInitially
{
    return NO;
}

- (NSString *)name
{
    return @"Axs-长截图";
}

- (BOOL)isBottomPlugin
{
    return YES;
}

- (BOOL)ss_handlesActionBarActionBeforeCapture
{
    return YES;
}

- (void)internal_doActionBarAction:(NSInteger)action
{
    CFPreferencesAppSynchronize(CFSTR("com.axs.snapper4.prefs"));
    NSString *mode = nil;
    CFTypeRef value = CFPreferencesCopyAppValue(CFSTR("LongScreenshotMode"), CFSTR("com.axs.snapper4.prefs"));
    if (value) {
        if (CFGetTypeID(value) == CFStringGetTypeID()) {
            NSString *string = (__bridge NSString *)value;
            if (string.length != 0) {
                mode = string;
            }
        }
        CFRelease(value);
    }
    if (!mode) {
        mode = @"stitch";
    }
    if ([mode isEqualToString:@"bigshot"]) {
        [self startBigShot];
        return;
    }
    double now = CACurrentMediaTime();
    if (now - _lastActionTime < 0.3) {
        return;
    }
    _lastActionTime = now;
    CFNotificationCenterPostNotification(CFNotificationCenterGetDistributedCenter(), CFSTR("com.jontelang.snapper3.closecrop"), NULL, NULL, true);
    if (!_capturing) {
        _capturing = YES;
        [self startStitchCaptureFlow];
        return;
    }
    _capturing = NO;
    if (_coordinator) {
        [_coordinator stopCapture];
        _coordinator = nil;
    }
}

- (void)startStitchCaptureFlow
{
    [self _hideSnapperWindows];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(150000000)), dispatch_get_main_queue(), ^{
        [self startStitchCapture];
    });
}

- (void)_hideSnapperWindows
{
    for (UIWindow *window in [UIApplication sharedApplication].windows) {
        if ([NSStringFromClass([window class]) isEqualToString:@"SnapperWindow"]) {
            window.hidden = YES;
        }
    }
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]]) {
            for (UIWindow *window in ((UIWindowScene *)scene).windows) {
                if ([NSStringFromClass([window class]) isEqualToString:@"SnapperWindow"]) {
                    window.hidden = YES;
                }
            }
        }
    }
}

- (void)_restoreSnapperWindows
{
    for (UIWindow *window in [UIApplication sharedApplication].windows) {
        if ([NSStringFromClass([window class]) isEqualToString:@"SnapperWindow"]) {
            window.hidden = NO;
        }
    }
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]]) {
            for (UIWindow *window in ((UIWindowScene *)scene).windows) {
                if ([NSStringFromClass([window class]) isEqualToString:@"SnapperWindow"]) {
                    window.hidden = NO;
                }
            }
        }
    }
}

- (void)startStitchCapture
{
    UIImage *screenshot = [AxsLongScreenshotCapture systemScreenshot];
    if (!screenshot) {
        return;
    }
    _coordinator = [[AxsLongScreenshotCoordinator alloc] initWithScreenshot:screenshot];
    __weak typeof(self) weakSelf = self;
    _coordinator.onDismiss = ^{
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) {
            return;
        }
        [strongSelf _restoreSnapperWindows];
        strongSelf->_capturing = NO;
        strongSelf->_coordinator = nil;
    };
    [_coordinator start];
}

- (void)startBigShot
{
    NSString *bundleID = AxsFrontMostAppBundleID();
    UIImage *screenshot = AxsSnapper3ScreenShot();
    _bigShotWaiting = YES;
    CFNotificationCenterAddObserver(CFNotificationCenterGetDistributedCenter(), (__bridge const void *)self, AxsBigShotReplyCallback, CFSTR("com.axs.snapper4.bigshot.reply"), NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
    NSDictionary *userInfo = @{@"bundle": bundleID ?: @""};
    CFNotificationCenterPostNotification(CFNotificationCenterGetDistributedCenter(), CFSTR("com.axs.snapper4.bigshot.request"), NULL, (__bridge CFDictionaryRef)userInfo, true);
    CFNotificationCenterPostNotification(CFNotificationCenterGetDistributedCenter(), CFSTR("com.jontelang.snapper3.closecrop"), NULL, NULL, true);
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2000000000)), dispatch_get_main_queue(), ^{
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf || !strongSelf->_bigShotWaiting) {
            return;
        }
        strongSelf->_bigShotWaiting = NO;
        CFNotificationCenterRemoveObserver(CFNotificationCenterGetDistributedCenter(), (__bridge const void *)strongSelf, CFSTR("com.axs.snapper4.bigshot.reply"), NULL);
        if (screenshot) {
            [strongSelf _presentResultWithImage:screenshot];
        }
    });
}

- (void)_presentResultWithImage:(UIImage *)image
{
    if (!image) {
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        AxsBigShotResultWindow *window = [[AxsBigShotResultWindow alloc] init];
        self->_resultWindow = window;
        window.actionDelegate = self;
        [window showResultWithImage:image];
    });
}

- (void)bigShotWindow:(AxsBigShotResultWindow *)window didTriggerAction:(NSInteger)action
{
    [_resultWindow dismissWindow];
    _resultWindow = nil;
}

@end
