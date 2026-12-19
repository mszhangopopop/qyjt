#import "SSSharePresenter.h"
#import "Snapper4Exports.h"

@implementation SSSharePresenter

+ (instancetype)sharedInstance
{
    static SSSharePresenter *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}

- (void)presentImage:(UIImage *)image
{
    if (image == nil) {
        return;
    }
    NSString *fileName = [NSString stringWithFormat:@"Screenshot-Action-%@.png", [[NSUUID UUID] UUIDString]];
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:fileName];
    NSData *data = UIImagePNGRepresentation(image);
    if ([data writeToFile:path atomically:YES]) {
        [self presentActivityItemAtPath:path];
    }
}

- (void)presentActivityItemAtPath:(NSString *)path
{
    self.temporaryFilePath = path;
    UIWindow *keyWindow = nil;
    UIWindowScene *scene = SSActiveWindowScene();
    if (scene != nil) {
        for (UIWindow *window in scene.windows) {
            if (window.isKeyWindow) {
                keyWindow = window;
                break;
            }
        }
    }
    self.previousKeyWindow = keyWindow;

    UIWindow *window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    window.windowLevel = SSOverlayWindowLevel();
    if (window.windowScene == nil) {
        window.windowScene = SSActiveWindowScene();
    }
    window.rootViewController = [[UIViewController alloc] init];
    self.window = window;
    self.rootController = window.rootViewController;

    NSURL *fileURL = [NSURL fileURLWithPath:path];
    UIActivityViewController *activityController =
        [[UIActivityViewController alloc] initWithActivityItems:@[fileURL] applicationActivities:nil];
    activityController.completionWithItemsHandler =
        ^(UIActivityType activityType, BOOL completed, NSArray *returnedItems, NSError *activityError) {
            [self finishPresentation];
        };
    self.activityController = activityController;
    window.hidden = NO;
    [window.rootViewController presentViewController:activityController animated:YES completion:nil];
}

- (void)finishPresentation
{
    [self.activityController dismissViewControllerAnimated:YES completion:^{
        self.window.hidden = YES;
        self.window = nil;
        self.rootController = nil;
        self.activityController = nil;
        if (self.temporaryFilePath != nil) {
            [[NSFileManager defaultManager] removeItemAtPath:self.temporaryFilePath error:nil];
            self.temporaryFilePath = nil;
        }
        [self.previousKeyWindow makeKeyWindow];
        self.previousKeyWindow = nil;
    }];
}

@end
