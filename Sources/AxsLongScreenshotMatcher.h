#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@class AxsLSMatchResult;

@interface AxsLongScreenshotMatcher : NSObject

- (AxsLSMatchResult *)matchCurrentFrame:(UIImage *)currentFrame previousFrame:(UIImage *)previousFrame;

@end
