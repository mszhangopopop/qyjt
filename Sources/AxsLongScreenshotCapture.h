#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "Snapper4Protocols.h"

@interface AxsLongScreenshotCapture : NSObject

@property (nonatomic, weak) id<AxsLongScreenshotCaptureDelegate> delegate;
@property (nonatomic, assign) BOOL isRunning;
@property (nonatomic, assign) NSInteger capturedFrameCount;
@property (nonatomic, strong) CADisplayLink *displayLink;
@property (nonatomic, assign) double maxDuration;
@property (nonatomic, assign) double startTime;
@property (nonatomic, assign) double lastCaptureTime;
@property (nonatomic, assign) double targetScale;

+ (double)currentCaptureScale;
+ (UIImage *)systemScreenshot;

- (void)startWithMaxDuration:(double)maxDuration;
- (void)stop;
- (void)captureFrame;
- (UIImage *)takeScreenshot;

@end
