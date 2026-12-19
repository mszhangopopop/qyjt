#import "AxsLongScreenshotCapture.h"
#import <CoreFoundation/CoreFoundation.h>
#import <dlfcn.h>

typedef CGImageRef (*AxsScreenImageFunction)(id target, SEL selector);

@interface AxsLongScreenshotCapture ()
+ (UIWindow *)_findTargetWindow;
+ (UIImage *)_fallbackScreenshot;
@end

@implementation AxsLongScreenshotCapture

- (void)startWithMaxDuration:(double)maxDuration
{
    if (self.isRunning) {
        return;
    }
    self.isRunning = YES;
    self.maxDuration = maxDuration;
    self.capturedFrameCount = 0;
    self.lastCaptureTime = 0;
    self.displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(captureFrame)];
    self.displayLink.preferredFramesPerSecond = 4;
    [self.displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    self.startTime = CACurrentMediaTime();
}

- (void)stop
{
    if (!self.isRunning) {
        return;
    }
    [self.displayLink invalidate];
    self.displayLink = nil;
    self.isRunning = NO;
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.delegate captureDidStop:self totalFrames:self.capturedFrameCount];
    });
}

- (void)captureFrame
{
    double now = CACurrentMediaTime();
    if (now - self.lastCaptureTime < 0.22) {
        return;
    }
    if (now - self.startTime < self.maxDuration && self.capturedFrameCount < 900) {
        self.lastCaptureTime = now;
        UIImage *frame = [self takeScreenshot];
        if (frame) {
            self.capturedFrameCount += 1;
            [self.delegate capture:self didCaptureFrame:frame atIndex:self.capturedFrameCount];
        }
        return;
    }
    [self stop];
}

- (UIImage *)takeScreenshot
{
    return [AxsLongScreenshotCapture systemScreenshot];
}

+ (double)currentCaptureScale
{
    double screenScale = MAX([UIScreen mainScreen].scale, 1.0);
    CFPreferencesAppSynchronize(CFSTR("com.axs.snapper4.prefs"));
    NSString *resolution = nil;
    CFTypeRef value = CFPreferencesCopyAppValue(CFSTR("LongScreenshotResolution"), CFSTR("com.axs.snapper4.prefs"));
    if (value) {
        if (CFGetTypeID(value) == CFStringGetTypeID()) {
            NSString *string = (__bridge NSString *)value;
            if (string.length != 0) {
                resolution = string;
            }
        }
        CFRelease(value);
    }
    if (!resolution) {
        resolution = @"low";
    }
    if ([resolution isEqualToString:@"medium"]) {
        return 1.5;
    }
    if ([resolution isEqualToString:@"high"]) {
        return 2.0;
    }
    if ([resolution isEqualToString:@"native"]) {
        return screenScale;
    }
    return 1.0;
}

+ (UIWindow *)_findTargetWindow
{
    UIWindow *keyWindow = [UIApplication sharedApplication].keyWindow;
    if (keyWindow && !keyWindow.hidden && keyWindow.alpha > 0.01 && keyWindow.bounds.size.width > 0) {
        NSString *className = NSStringFromClass([keyWindow class]);
        if (![className containsString:@"AxsLongScreenshotWindow"]) {
            return keyWindow;
        }
    }
    NSArray<UIWindow *> *windows = [UIApplication sharedApplication].windows;
    for (UIWindow *window in [windows reverseObjectEnumerator]) {
        if (window.hidden) {
            continue;
        }
        if (window.alpha < 0.01) {
            continue;
        }
        if (CGRectIsEmpty(window.bounds)) {
            continue;
        }
        NSString *className = NSStringFromClass([window class]);
        if ([className containsString:@"AxsLongScreenshotWindow"]) {
            continue;
        }
        if ([className containsString:@"SnapperWindow"]) {
            continue;
        }
        if (CGSizeEqualToSize(window.bounds.size, [UIScreen mainScreen].bounds.size)) {
            return window;
        }
    }
    return keyWindow;
}

+ (UIImage *)systemScreenshot
{
    static dispatch_once_t onceToken;
    static AxsScreenImageFunction screenImageFunction;
    dispatch_once(&onceToken, ^{
        screenImageFunction = (AxsScreenImageFunction)dlsym(RTLD_DEFAULT, "_UIGetScreenImage");
    });
    if (!screenImageFunction) {
        return [self _fallbackScreenshot];
    }
    CGImageRef screenImage = screenImageFunction(self, _cmd);
    if (!screenImage) {
        return [self _fallbackScreenshot];
    }
    if (CGImageGetWidth(screenImage) == 0 || CGImageGetHeight(screenImage) == 0) {
        CGImageRelease(screenImage);
        return nil;
    }
    CGSize screenSize = [UIScreen mainScreen].bounds.size;
    double scale = [self currentCaptureScale];
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = scale;
    format.opaque = YES;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(screenSize.width * scale, screenSize.height * scale) format:format];
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *rendererContext) {
        UIImage *captured = [UIImage imageWithCGImage:screenImage];
        [captured drawInRect:CGRectMake(0, 0, screenSize.width * scale, screenSize.height * scale)];
    }];
    CGImageRelease(screenImage);
    return image;
}

+ (UIImage *)_fallbackScreenshot
{
    CGRect screenBounds = [UIScreen mainScreen].bounds;
    UIWindow *window = [self _findTargetWindow];
    if (!window || window.hidden) {
        return nil;
    }
    double scale = [self currentCaptureScale];
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = scale;
    format.opaque = YES;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithBounds:screenBounds format:format];
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *rendererContext) {
        [[UIColor whiteColor] setFill];
        [rendererContext fillRect:screenBounds];
        [window drawViewHierarchyInRect:screenBounds afterScreenUpdates:NO];
    }];
    return image;
}

- (void)dealloc
{
    [self.displayLink invalidate];
}

@end
