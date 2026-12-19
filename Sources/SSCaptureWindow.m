#import "SSCaptureWindow.h"
#import "Snapper4Exports.h"

@implementation SSCaptureWindow

@synthesize captureController = _captureController;

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        self.windowLevel = SSOverlayWindowLevel();
        self.backgroundColor = [UIColor clearColor];
        if (self.windowScene == nil) {
            self.windowScene = SSActiveWindowScene();
        }
    }
    return self;
}

- (void)attachCaptureController:(UIViewController *)controller
{
    self.captureController = controller;
    self.rootViewController = controller;
    self.hidden = NO;
}

- (void)detachCaptureController:(UIViewController *)controller
{
    if (self.captureController == controller) {
        self.captureController = nil;
        self.rootViewController = nil;
        self.hidden = YES;
    }
}

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event
{
    return YES;
}

- (BOOL)_canAffectStatusBarAppearance
{
    return YES;
}

@end
