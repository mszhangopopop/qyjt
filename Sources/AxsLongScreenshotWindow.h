#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

@interface AxsLongScreenshotWindow : UIWindow

@property (nonatomic, weak) id<AxsLongScreenshotWindowDelegate> actionDelegate;
@property (nonatomic, strong) UIView *panelView;
@property (nonatomic, strong) UIImageView *previewImageView;
@property (nonatomic, strong) UIImage *accumulatedThumb;
@property (nonatomic, assign) double thumbWidth;
@property (nonatomic, assign) double previewViewportW;
@property (nonatomic, assign) double previewViewportH;
@property (nonatomic, strong) UIButton *closeButton;
@property (nonatomic, strong) UIView *actionBar;
@property (nonatomic, strong) UIButton *primaryButton;
@property (nonatomic, strong) UIButton *secondaryButton;
@property (nonatomic, strong) UIProgressView *progressView;
@property (nonatomic, strong) NSLayoutConstraint *primaryLeadingConstraint;
@property (nonatomic, strong) NSLayoutConstraint *primaryCenterXConstraint;

- (void)setupUI;
- (void)showCapturingState;
- (void)showStitchingState;
- (void)showResultWithImage:(UIImage *)image;
- (void)showError:(id)error;
- (void)showResultMessage:(NSString *)message;
- (void)updateProgress:(double)progress;
- (void)appendPreviewFrame:(UIImage *)frame;
- (void)refreshAccumulatedPreview;
- (void)replacePreviewWithResult:(UIImage *)image;
- (void)resetPreviewStack;
- (void)dismissWindow;
- (void)primaryTapped;
- (void)secondaryTapped;
- (void)closeTapped;
- (void)setPrimaryButtonCentered:(BOOL)centered;

@end
