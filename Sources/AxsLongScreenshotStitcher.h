#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@class AxsLongScreenshotMatcher;
@class AxsLSStitchResult;

@interface AxsLongScreenshotStitcher : NSObject

@property (nonatomic, strong) AxsLongScreenshotMatcher *matcher;

- (void)stitchFrames:(NSArray<UIImage *> *)frames progress:(void (^)(double progress))progress completion:(void (^)(AxsLSStitchResult *result))completion;
- (AxsLSStitchResult *)performStitch:(NSArray<UIImage *> *)frames progress:(void (^)(double progress))progress;

@end
