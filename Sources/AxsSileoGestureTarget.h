#import <UIKit/UIKit.h>

@interface AxsSileoGestureTarget : NSObject

@property (nonatomic, weak) UIView *view;

- (instancetype)initWithView:(UIView *)view;
- (void)handleLongPress:(UILongPressGestureRecognizer *)gesture;

@end
