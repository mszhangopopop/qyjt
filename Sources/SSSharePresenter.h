#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSSharePresenter : NSObject
 {
    UIWindow *_window;
    __weak UIWindow *_previousKeyWindow;
    UIViewController *_rootController;
    UIActivityViewController *_activityController;
    NSString *_temporaryFilePath;
}
@property (nonatomic, strong, nullable) UIWindow *window;
@property (nonatomic, weak, nullable) UIWindow *previousKeyWindow;
@property (nonatomic, strong, nullable) UIViewController *rootController;
@property (nonatomic, strong, nullable) UIActivityViewController *activityController;
@property (nonatomic, copy, nullable) NSString *temporaryFilePath;

+ (instancetype)sharedInstance;

- (void)presentImage:(UIImage *)image;
- (void)presentActivityItemAtPath:(NSString *)path;
- (void)finishPresentation;

@end

NS_ASSUME_NONNULL_END
