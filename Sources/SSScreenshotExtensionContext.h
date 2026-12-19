#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSScreenshotExtensionContext : NSObject
 {
    BOOL _fullScreen;
    UIImage *_image;
    NSInteger _captureMode;
    CGRect _sourceRect;
    CGRect _canvasBounds;
}
@property (nonatomic, strong) UIImage *image;
@property (nonatomic, assign, getter=isFullScreen) BOOL fullScreen;
@property (nonatomic, assign) CGRect sourceRect;
@property (nonatomic, assign) CGRect canvasBounds;
@property (nonatomic, assign) NSInteger captureMode;

- (instancetype)initWithImage:(UIImage *)image
                   fullScreen:(BOOL)fullScreen
                   sourceRect:(CGRect)sourceRect
                 canvasBounds:(CGRect)canvasBounds
                  captureMode:(NSInteger)captureMode;

@end

NS_ASSUME_NONNULL_END
