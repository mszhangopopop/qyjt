#import "SSScreenCaptureService.h"
#import <dlfcn.h>

typedef UIImage *(*SSCreateScreenUIImageFunction)(BOOL, SEL);

static SSCreateScreenUIImageFunction SSCreateScreenUIImageWithRotation = NULL;

@implementation SSScreenCaptureService

+ (instancetype)sharedInstance
{
    static SSScreenCaptureService *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}

- (UIImage *)captureScreen
{
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        void *handle = dlopen(NULL, RTLD_LAZY);
        if (handle != NULL) {
            SSCreateScreenUIImageWithRotation =
                (SSCreateScreenUIImageFunction)dlsym(handle, "_UICreateScreenUIImageWithRotation");
        }
    });
    if (SSCreateScreenUIImageWithRotation == NULL) {
        UIScreen *mainScreen = [UIScreen mainScreen];
        UIGraphicsBeginImageContextWithOptions(mainScreen.bounds.size, NO, mainScreen.scale);
        UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
        return image;
    }
    return SSCreateScreenUIImageWithRotation(YES, _cmd);
}

- (UIImage *)cropImage:(UIImage *)image
         selectionRect:(CGRect)selectionRect
          canvasBounds:(CGRect)canvasBounds
{
    if (image == nil) {
        return nil;
    }
    if (CGRectIsNull(selectionRect)) {
        return image;
    }
    if (CGRectIsEmpty(selectionRect)) {
        return image;
    }
    CGImageRef cgImage = image.CGImage;
    if (cgImage == NULL) {
        return image;
    }
    if (canvasBounds.size.width < 1.0 || canvasBounds.size.height < 1.0) {
        return image;
    }
    CGSize imageSize = image.size;
    if (imageSize.width < 1.0 || imageSize.height < 1.0) {
        return image;
    }
    CGFloat fitScale = canvasBounds.size.width / imageSize.width;
    if (canvasBounds.size.height / imageSize.height <= fitScale) {
        fitScale = canvasBounds.size.height / imageSize.height;
    }
    CGFloat scale = image.scale;
    if (scale <= 0.0) {
        scale = [UIScreen mainScreen].scale;
    }
    UIGraphicsBeginImageContextWithOptions(imageSize, NO, 0.0);
    [image drawInRect:CGRectMake(0.0, 0.0, imageSize.width, imageSize.height)];
    UIImage *normalizedImage = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    CGImageRef normalizedCGImage = normalizedImage.CGImage;
    if (normalizedCGImage == NULL) {
        return image;
    }
    size_t pixelWidth = CGImageGetWidth(normalizedCGImage);
    size_t pixelHeight = CGImageGetHeight(normalizedCGImage);
    if (pixelWidth == 0 || pixelHeight == 0) {
        return image;
    }
    CGFloat offsetX = (canvasBounds.size.width - fitScale * imageSize.width) * 0.5;
    CGFloat offsetY = (canvasBounds.size.height - fitScale * imageSize.height) * 0.5;
    CGRect fittedRect = CGRectMake(offsetX, offsetY,
                                   imageSize.width * fitScale, imageSize.height * fitScale);
    CGRect visibleRect = CGRectIntersection(selectionRect, fittedRect);
    if (CGRectIsEmpty(visibleRect)) {
        return nil;
    }
    CGRect pixelRect = CGRectMake(scale * ((visibleRect.origin.x - offsetX) / fitScale),
                                  scale * ((selectionRect.origin.y - offsetY) / fitScale),
                                  scale * (selectionRect.size.width / fitScale),
                                  scale * (selectionRect.size.height / fitScale));
    pixelRect = CGRectIntersection(pixelRect, CGRectMake(0.0, 0.0, (CGFloat)pixelWidth, (CGFloat)pixelHeight));
    if (CGRectIsEmpty(pixelRect)) {
        return nil;
    }
    CGImageRef croppedCGImage = CGImageCreateWithImageInRect(normalizedCGImage, pixelRect);
    if (croppedCGImage == NULL) {
        return nil;
    }
    UIImage *croppedImage = [UIImage imageWithCGImage:croppedCGImage scale:scale orientation:UIImageOrientationUp];
    CGImageRelease(croppedCGImage);
    return croppedImage;
}

@end
