#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

@class AxsLongScreenshotCapture;
@class AxsLongScreenshotStitcher;
@class AxsLongScreenshotWindow;

@interface AxsLongScreenshotCoordinator : NSObject <AxsLongScreenshotCaptureDelegate, AxsLongScreenshotWindowDelegate>

@property (nonatomic, copy) void (^onDismiss)(void);
@property (nonatomic, strong) UIImage *initialScreenshot;
@property (nonatomic, strong) AxsLongScreenshotWindow *screenshotWindow;
@property (nonatomic, strong) AxsLongScreenshotCapture *capture;
@property (nonatomic, strong) AxsLongScreenshotStitcher *stitcher;
@property (nonatomic, strong) UIImage *lastPreviewFrame;
@property (nonatomic, strong) NSMutableArray<UIImage *> *capturedFrames;
@property (nonatomic, strong) UIImage *finalResult;
@property (nonatomic, assign) NSInteger state;
@property (nonatomic, assign) double captureStartTime;

- (instancetype)initWithScreenshot:(UIImage *)screenshot;
- (void)start;
- (void)startStitching;
- (void)stopCapture;
- (void)saveToPhotoLibrary;
- (void)copyToClipboard;
- (void)dismiss;

@end
