#import "SnapperWindow.h"
#import "SnapperCropOverlay.h"
#import "SSCoordinator.h"

@implementation SnapperWindow

@synthesize cropOverlay;

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        cropOverlay = [[SnapperCropOverlay alloc] init];
    }
    return self;
}

- (void)showFreezeSnapper
{
    [[SSCoordinator sharedInstance] beginCaptureWithMode:3];
}

@end
