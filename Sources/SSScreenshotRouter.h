#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSScreenshotRouter : NSObject

+ (instancetype)sharedInstance;

- (NSInteger)routeSystemScreenshot;

@end

NS_ASSUME_NONNULL_END
