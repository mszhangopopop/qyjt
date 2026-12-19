#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSSelectionChromeView : UIView
 {
    CAShapeLayer *_selectionMask;
    CGRect _selectionRect;
}
@property (nonatomic, strong, nullable) CAShapeLayer *selectionMask;
@property (nonatomic, assign) CGRect selectionRect;

- (void)updateSelectionMask;

@end

NS_ASSUME_NONNULL_END
