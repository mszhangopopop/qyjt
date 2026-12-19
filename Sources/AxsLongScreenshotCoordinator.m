#import "AxsLongScreenshotCoordinator.h"
#import "AxsLongScreenshotCapture.h"
#import "AxsLongScreenshotStitcher.h"
#import "AxsLongScreenshotWindow.h"
#import "AxsLSStitchResult.h"
#import <Photos/Photos.h>
#import <CoreGraphics/CoreGraphics.h>
#import <stdlib.h>

static uint8_t *AxsLSGrayThumbnail(UIImage *image)
{
    if (!image) {
        return NULL;
    }
    CGImageRef cgImage = image.CGImage;
    if (!cgImage) {
        return NULL;
    }
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceGray();
    uint8_t *data = malloc(0x100);
    if (!data) {
        CGColorSpaceRelease(colorSpace);
        return NULL;
    }
    CGContextRef context = CGBitmapContextCreate(data, 16, 16, 8, 16, colorSpace, 0);
    if (!context) {
        free(data);
        CGColorSpaceRelease(colorSpace);
        return NULL;
    }
    CGContextSetInterpolationQuality(context, kCGInterpolationMedium);
    CGContextDrawImage(context, CGRectMake(0, 0, 16, 16), cgImage);
    CGContextRelease(context);
    CGColorSpaceRelease(colorSpace);
    return data;
}

@implementation AxsLongScreenshotCoordinator

- (instancetype)initWithScreenshot:(UIImage *)screenshot
{
    self = [super init];
    if (self) {
        _initialScreenshot = screenshot;
        _capturedFrames = [NSMutableArray array];
        _state = 0;
    }
    return self;
}

- (void)start
{
    if (self.state != 0) {
        return;
    }
    self.screenshotWindow = [[AxsLongScreenshotWindow alloc] init];
    self.screenshotWindow.actionDelegate = self;
    [self.screenshotWindow appendPreviewFrame:self.initialScreenshot];
    [self.screenshotWindow showCapturingState];
    [self.capturedFrames addObject:self.initialScreenshot];
    self.lastPreviewFrame = self.initialScreenshot;
    self.state = 1;
    self.capture = [[AxsLongScreenshotCapture alloc] init];
    self.capture.delegate = self;
    self.captureStartTime = CACurrentMediaTime();
    [self.capture startWithMaxDuration:30.0];
}

- (void)capture:(AxsLongScreenshotCapture *)capture didCaptureFrame:(UIImage *)frame atIndex:(NSInteger)index
{
    if (self.state != 1) {
        return;
    }
    @synchronized (self.capturedFrames) {
        [self.capturedFrames addObject:frame];
    }
    UIImage *lastFrame = self.lastPreviewFrame;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INTERACTIVE, 0), ^{
        uint8_t *lastPixels = AxsLSGrayThumbnail(lastFrame);
        uint8_t *framePixels = AxsLSGrayThumbnail(frame);
        if (!lastPixels || !framePixels) {
            free(lastPixels);
            free(framePixels);
            return;
        }
        NSInteger sum = 0;
        for (NSInteger i = 0; i < 0x100; i++) {
            sum += labs((NSInteger)lastPixels[i] - (NSInteger)framePixels[i]);
        }
        free(lastPixels);
        free(framePixels);
        if ((double)sum * 0.00390625 >= 2.0) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (self.state == 1) {
                    [self.screenshotWindow appendPreviewFrame:frame];
                    self.lastPreviewFrame = frame;
                }
            });
        }
    });
    double scale = [AxsLongScreenshotCapture currentCaptureScale];
    NSUInteger keepCount = (NSUInteger)(200.0 / (scale * scale));
    if (keepCount < 0x15) {
        keepCount = 0x14;
    }
    if (self.capturedFrames.count > keepCount) {
        @synchronized (self.capturedFrames) {
            [self.capturedFrames removeObjectsInRange:NSMakeRange(1, self.capturedFrames.count - keepCount)];
        }
    }
}

- (void)capture:(AxsLongScreenshotCapture *)capture didFailWithError:(NSString *)error
{
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.screenshotWindow showError:error];
        self.state = 4;
    });
}

- (void)captureDidStop:(AxsLongScreenshotCapture *)capture totalFrames:(NSInteger)totalFrames
{
    [self startStitching];
}

- (void)startStitching
{
    if (self.state != 1) {
        return;
    }
    self.state = 2;
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.screenshotWindow showStitchingState];
    });
    NSArray<UIImage *> *frames = nil;
    @synchronized (self.capturedFrames) {
        frames = [self.capturedFrames copy];
    }
    if (frames.count < 2) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self.screenshotWindow showError:@"帧数不足，至少需要2帧"];
            self.state = 4;
        });
        return;
    }
    self.stitcher = [[AxsLongScreenshotStitcher alloc] init];
    __weak typeof(self) weakSelf = self;
    [self.stitcher stitchFrames:frames progress:^(double progress) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf.screenshotWindow updateProgress:progress];
        });
    } completion:^(AxsLSStitchResult *result) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) {
            return;
        }
        if (!result.stitchedImage) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [strongSelf.screenshotWindow showError:@"拼接失败，请重试"];
                strongSelf.state = 4;
            });
            return;
        }
        strongSelf.finalResult = result.stitchedImage;
        dispatch_async(dispatch_get_main_queue(), ^{
            strongSelf.state = 3;
            [strongSelf.screenshotWindow showResultWithImage:result.stitchedImage];
        });
    }];
}

- (void)screenshotWindow:(AxsLongScreenshotWindow *)window didTriggerAction:(NSInteger)action
{
    switch (action) {
        case 0:
            [self stopCapture];
            break;
        case 1:
            [self saveToPhotoLibrary];
            break;
        case 2:
            [self copyToClipboard];
            break;
        case 3:
            [self dismiss];
            break;
        default:
            break;
    }
}

- (void)stopCapture
{
    [self.capture stop];
}

- (void)saveToPhotoLibrary
{
    if (!self.finalResult) {
        return;
    }
    UIImage *image = self.finalResult;
    [[PHPhotoLibrary sharedPhotoLibrary] performChanges:^{
        [PHAssetChangeRequest creationRequestForAssetFromImage:image];
    } completionHandler:^(BOOL success, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!success) {
                [self.screenshotWindow showResultMessage:[NSString stringWithFormat:@"保存失败: %@", error.localizedDescription]];
                return;
            }
            [self.screenshotWindow showResultMessage:@"已保存到相册 ✓"];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [self dismiss];
            });
        });
    }];
}

- (void)copyToClipboard
{
    if (!self.finalResult) {
        return;
    }
    [UIPasteboard generalPasteboard].image = self.finalResult;
    [self.screenshotWindow showResultMessage:@"已复制到剪贴板 📋"];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self dismiss];
    });
}

- (void)dismiss
{
    [self.screenshotWindow dismissWindow];
    self.capture = nil;
    self.stitcher = nil;
    self.capturedFrames = nil;
    if (self.onDismiss) {
        self.onDismiss();
        self.onDismiss = nil;
    }
}

@end
