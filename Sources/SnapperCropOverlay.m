#import "SnapperCropOverlay.h"

@implementation SnapperCropOverlay

@synthesize tempFrozenImageOrNil;

- (instancetype)init
{
    self = [super init];
    if (self) {
        tempFrozenImageOrNil = nil;
    }
    return self;
}

@end
