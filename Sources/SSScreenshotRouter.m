#import "SSScreenshotRouter.h"
#import "SSCoordinator.h"
#import "SSPreferences.h"

@implementation SSScreenshotRouter

+ (instancetype)sharedInstance
{
    static SSScreenshotRouter *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}

- (NSInteger)routeSystemScreenshot
{
    SSCoordinator *coordinator = [SSCoordinator sharedInstance];
    BOOL interfaceActive = [coordinator isCaptureInterfaceActive];
    SSPreferences *preferences = [SSPreferences sharedInstance];
    if (!interfaceActive) {
        if ([preferences isEnabled] && [preferences homePowerMode] == 2) {
            [coordinator beginCaptureWithMode:3];
            return 3;
        }
    } else {
        if (![coordinator forcingNativeScreenshot]) {
            CGFloat delay = [preferences screenshotDelay];
            BOOL hasSelection = [coordinator captureInterfaceHasValidSelection];
            NSInteger result = 3;
            if (hasSelection && delay <= 0.0) {
                result = 1;
            }
            return result;
        }
    }
    return 0;
}

@end
