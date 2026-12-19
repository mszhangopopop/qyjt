#import "SSScreenshotExtensionContext.h"

@implementation SSScreenshotExtensionContext

- (instancetype)initWithImage:(UIImage *)image
                   fullScreen:(BOOL)fullScreen
                   sourceRect:(CGRect)sourceRect
                 canvasBounds:(CGRect)canvasBounds
                  captureMode:(NSInteger)captureMode
{
    self = [super init];
    if (self) {
        _image = image;
        _fullScreen = fullScreen;
        _sourceRect = sourceRect;
        _canvasBounds = canvasBounds;
        _captureMode = captureMode;
    }
    return self;
}

@end
