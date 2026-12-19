#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

@class SSAction;

NS_ASSUME_NONNULL_BEGIN

@interface SSCropToolbarView : UIView <UIScrollViewDelegate> {
    __weak id<SSCropToolbarViewDelegate> _delegate;
    UIView *_backgroundView;
    UIScrollView *_scrollView;
    NSArray *_actions;
    NSArray *_buttons;
    NSArray *_separators;
    UIButton *_fixedCancelButton;
    UIView *_fixedCancelSeparator;
    double _contentWidth;
}

@property (nonatomic, strong, nullable) UIView *backgroundView;
@property (nonatomic, strong, nullable) UIScrollView *scrollView;
@property (nonatomic, copy, nullable) NSArray<SSAction *> *actions;
@property (nonatomic, copy, nullable) NSArray *buttons;
@property (nonatomic, copy, nullable) NSArray *separators;
@property (nonatomic, strong, nullable) UIButton *fixedCancelButton;
@property (nonatomic, strong, nullable) UIView *fixedCancelSeparator;
@property (nonatomic, weak, nullable) id<SSCropToolbarViewDelegate> delegate;
@property (nonatomic, strong, nullable) SSAction *fixedCancelAction;
@property (nonatomic, assign) CGFloat layoutButtonWidth;
@property (nonatomic, assign) CGFloat layoutButtonHeight;

+ (BOOL)fixedCancelEnabled;

- (CGSize)preferredSizeForMaximumWidth:(CGFloat)maximumWidth;
- (UIColor *)toolbarBackgroundColor;
- (void)layoutBar;
- (nullable UIImage *)normalizedActionImage:(UIImage *)image maxDimension:(CGFloat)maxDimension;
- (void)actionPressed:(UIButton *)sender;
- (void)fixedCancelPressed:(UIButton *)sender;
- (void)triggerHapticFeedback;

@end

NS_ASSUME_NONNULL_END
