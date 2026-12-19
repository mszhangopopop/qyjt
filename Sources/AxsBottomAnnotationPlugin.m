#import "AxsBottomAnnotationPlugin.h"
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>

extern UIImage *AxsSnapper3ScreenShot(void);
extern NSString *AxsFrontMostAppBundleID(void);
extern CFNotificationCenterRef CFNotificationCenterGetDistributedCenter(void);

@interface AxsAnnotationViewController : UIViewController
- (void)showAnnotationWindowWithImage:(UIImage *)image;
@end

@interface AxsBottomAnnotationPlugin () {
@public
    BOOL _tagShotWaiting;
}
- (void)_presentAnnotationWithImage:(UIImage *)image;
@end

static void AxsBottomAnnotationPluginHandleTagShotReply(AxsBottomAnnotationPlugin *plugin, NSDictionary *userInfo) {
    if (!plugin->_tagShotWaiting) {
        return;
    }
    plugin->_tagShotWaiting = NO;
    CFNotificationCenterRemoveObserver(CFNotificationCenterGetDistributedCenter(),
                                       (__bridge const void *)plugin,
                                       CFSTR("com.axs.snapper4.tagshot.reply"),
                                       NULL);
    NSData *imageData = [userInfo objectForKey:@"image"];
    UIImage *image = imageData ? [UIImage imageWithData:imageData] : nil;
    [plugin _presentAnnotationWithImage:image];
}

static void AxsBottomAnnotationPluginTagShotReplyCallback(CFNotificationCenterRef center, void *observer, CFNotificationName name, const void *object, CFDictionaryRef userInfo) {
    AxsBottomAnnotationPlugin *plugin = (__bridge AxsBottomAnnotationPlugin *)observer;
    AxsBottomAnnotationPluginHandleTagShotReply(plugin, (__bridge NSDictionary *)userInfo);
}

@implementation AxsBottomAnnotationPlugin

- (NSString *)pluginIdentifier {
    return @"com.axs.snapper4.tag.bottom";
}

- (BOOL)isBottomPlugin {
    return YES;
}

- (BOOL)ss_handlesActionBarActionBeforeCapture {
    return YES;
}

- (void)internal_doActionBarAction:(NSInteger)action {
    UIImage *image = AxsSnapper3ScreenShot();
    if (!image) {
        NSString *bundleID = AxsFrontMostAppBundleID();
        _tagShotWaiting = YES;
        CFNotificationCenterAddObserver(CFNotificationCenterGetDistributedCenter(),
                                        (__bridge const void *)self,
                                        AxsBottomAnnotationPluginTagShotReplyCallback,
                                        CFSTR("com.axs.snapper4.tagshot.reply"),
                                        NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);
        NSDictionary *userInfo = @{@"bundle": bundleID ?: @""};
        CFNotificationCenterPostNotification(CFNotificationCenterGetDistributedCenter(),
                                             CFSTR("com.axs.snapper4.tagshot.request"),
                                             NULL,
                                             (__bridge CFDictionaryRef)userInfo,
                                             true);
        CFNotificationCenterPostNotification(CFNotificationCenterGetDistributedCenter(),
                                             CFSTR("com.jontelang.snapper3.closecrop"),
                                             NULL,
                                             NULL,
                                             true);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 10000000000), dispatch_get_main_queue(), ^{
            if (!self->_tagShotWaiting) {
                return;
            }
            self->_tagShotWaiting = NO;
            CFNotificationCenterRemoveObserver(CFNotificationCenterGetDistributedCenter(),
                                               (__bridge const void *)self,
                                               CFSTR("com.axs.snapper4.tagshot.reply"),
                                               NULL);
        });
    } else {
        [self _presentAnnotationWithImage:image];
        CFNotificationCenterPostNotification(CFNotificationCenterGetDistributedCenter(),
                                             CFSTR("com.jontelang.snapper3.closecrop"),
                                             NULL,
                                             NULL,
                                             true);
    }
}

- (void)_presentAnnotationWithImage:(UIImage *)image {
    if (!image) {
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        AxsAnnotationViewController *controller = [[AxsAnnotationViewController alloc] init];
        [controller showAnnotationWindowWithImage:image];
    });
}

@end
