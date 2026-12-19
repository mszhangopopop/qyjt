#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSScreenCaptureService : NSObject

+ (instancetype)sharedInstance;

- (nullable UIImage *)captureScreen;
- (nullable UIImage *)cropImage:(nullable UIImage *)image
                  selectionRect:(CGRect)selectionRect
                   canvasBounds:(CGRect)canvasBounds;

@end

NS_ASSUME_NONNULL_END
