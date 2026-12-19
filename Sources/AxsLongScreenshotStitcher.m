#import "AxsLongScreenshotStitcher.h"
#import "AxsLongScreenshotMatcher.h"
#import "AxsLSMatchResult.h"
#import "AxsLSStitchResult.h"

@implementation AxsLongScreenshotStitcher

- (instancetype)init
{
    self = [super init];
    if (self) {
        _matcher = [[AxsLongScreenshotMatcher alloc] init];
    }
    return self;
}

- (void)stitchFrames:(NSArray<UIImage *> *)frames progress:(void (^)(double progress))progress completion:(void (^)(AxsLSStitchResult *result))completion
{
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        AxsLSStitchResult *result = [self performStitch:frames progress:progress];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(result);
            }
        });
    });
}

- (AxsLSStitchResult *)performStitch:(NSArray<UIImage *> *)frames progress:(void (^)(double progress))progress
{
    NSInteger totalCount = (NSInteger)frames.count;
    AxsLSStitchResult *result = [[AxsLSStitchResult alloc] init];
    result.totalFrameCount = totalCount;
    if (totalCount < 2) {
        result.stitchedImage = frames.firstObject;
        result.usedFrameCount = 1;
        return result;
    }
    UIImage *accumulated = frames[0];
    UIImage *previous = frames[0];
    NSInteger usedCount = 1;
    for (NSInteger index = 1; index < totalCount; index++) {
        @autoreleasepool {
            UIImage *current = frames[index];
            AxsLSMatchResult *match = [self.matcher matchCurrentFrame:current previousFrame:previous];
            if (match.direction != 2 && match.offset >= 1) {
                double currentHeight = current.size.height;
                double overlap = currentHeight > (double)match.offset ? (double)match.offset : currentHeight - 1.0;
                if (overlap >= currentHeight * 0.015) {
                    double previousHeight = previous.size.height;
                    NSInteger overlapRows = (NSInteger)overlap;
                    double currentHeightAgain = current.size.height;
                    double accumulatedHeight = accumulated.size.height;
                    double scale = current.scale;
                    double effectiveOverlap = MIN((double)MAX(overlapRows, 1), currentHeightAgain - 1.0);
                    double totalHeight = accumulatedHeight + effectiveOverlap;
                    double previousTop = MAX(accumulatedHeight - previousHeight, 0);
                    double halfNewContent = (currentHeightAgain - effectiveOverlap) * 0.5;
                    double drawY = previousTop + effectiveOverlap + halfNewContent;
                    double cropY = halfNewContent;
                    double cropHeight = currentHeightAgain - halfNewContent;
                    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
                    format.scale = scale;
                    format.opaque = YES;
                    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(accumulated.size.width, totalHeight) format:format];
                    UIImage *stitched = [renderer imageWithActions:^(UIGraphicsImageRendererContext *rendererContext) {
                        [[UIColor whiteColor] setFill];
                        [rendererContext fillRect:CGRectMake(0, 0, accumulated.size.width, totalHeight)];
                        [accumulated drawInRect:CGRectMake(0, 0, accumulated.size.width, accumulatedHeight)];
                        CGImageRef croppedImage = CGImageCreateWithImageInRect(current.CGImage, CGRectMake(0, scale * cropY, scale * current.size.width, scale * cropHeight));
                        if (!croppedImage) {
                            return;
                        }
                        UIImage *cropped = [UIImage imageWithCGImage:croppedImage scale:scale orientation:0];
                        [cropped drawInRect:CGRectMake(0, drawY, accumulated.size.width, cropHeight)];
                        CGImageRelease(croppedImage);
                    }];
                    if (stitched) {
                        usedCount += 1;
                        accumulated = stitched;
                        previous = current;
                        if (progress && index % 5 == 0) {
                            dispatch_async(dispatch_get_main_queue(), ^{
                                progress((double)index / (double)totalCount);
                            });
                        }
                    }
                }
            }
        }
    }
    result.stitchedImage = accumulated;
    result.usedFrameCount = usedCount;
    if (progress) {
        dispatch_async(dispatch_get_main_queue(), ^{
            progress(1.0);
        });
    }
    return result;
}

@end
