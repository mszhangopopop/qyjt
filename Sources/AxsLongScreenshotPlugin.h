#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

@class AxsBigShotResultWindow;

@interface AxsLongScreenshotPlugin : NSObject <Snapper4Plugin, AxsBigShotResultWindowDelegate>

- (void)startStitchCaptureFlow;
- (void)startStitchCapture;
- (void)startBigShot;

@end
