#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

@interface AxsBigShotResultWindow : UIWindow

@property (nonatomic, weak) id<AxsBigShotResultWindowDelegate> actionDelegate;
@property (nonatomic, strong) UIView *panelView;
@property (nonatomic, strong) UIImageView *imageView;
@property (nonatomic, strong) UIButton *closeBtn;
@property (nonatomic, strong) UIButton *saveBtn;
@property (nonatomic, strong) UIButton *clipboardButton;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIImage *resultImage;

- (void)setupUI;
- (void)showResultWithImage:(UIImage *)image;
- (void)dismissWindow;
- (void)saveTapped;
- (void)copyTapped;
- (void)closeTapped;

@end
