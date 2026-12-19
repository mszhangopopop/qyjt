#import <UIKit/UIKit.h>

@interface AxsLoadingView : UIView

@property (nonatomic, strong) UILabel *messageLabel;
@property (nonatomic, strong) NSMutableArray *dots;
@property (nonatomic, assign, getter=isAnimating) BOOL animating;

- (void)setupView;
- (void)setMessage:(NSString *)message;
- (void)startAnimating;
- (void)stopAnimating;
- (void)addBounceAnimation:(UIView *)view delay:(CFTimeInterval)delay;

@end
