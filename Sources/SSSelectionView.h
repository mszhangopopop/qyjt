#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

@class SSSelectionChromeView;

NS_ASSUME_NONNULL_BEGIN

@interface SSSelectionView : UIView {
    __weak id<SSSelectionViewDelegate> _delegate;
    NSInteger _dragMode;
    SSSelectionChromeView *_chromeView;
    CGPoint _dragStart;
    CGRect _selectionRect;
    CGRect _dragStartRect;
}

@property (nonatomic, assign) CGPoint dragStart;
@property (nonatomic, assign) CGRect dragStartRect;
@property (nonatomic, assign) NSInteger dragMode;
@property (nonatomic, strong, nullable) SSSelectionChromeView *chromeView;
@property (nonatomic, weak, nullable) id<SSSelectionViewDelegate> delegate;
@property (nonatomic, assign) CGRect selectionRect;

- (BOOL)point:(CGPoint)point nearPoint:(CGPoint)otherPoint;
- (BOOL)point:(CGPoint)point nearHorizontalEdge:(CGFloat)edge inRect:(CGRect)rect;
- (BOOL)point:(CGPoint)point nearVerticalEdge:(CGFloat)edge inRect:(CGRect)rect;
- (NSInteger)dragModeForPoint:(CGPoint)point;
- (CGPoint)pointSnappedToBoundsIfNecessary:(CGPoint)point;
- (CGRect)movedRectForPoint:(CGPoint)point;
- (CGRect)rectFromFixedPoint:(CGPoint)fixedPoint toPoint:(CGPoint)point;
- (CGRect)updatedRectForPoint:(CGPoint)point;
- (void)beginSelectionInteractionAtPoint:(CGPoint)point;
- (void)updateSelectionInteractionAtPoint:(CGPoint)point final:(BOOL)final;

@end

NS_ASSUME_NONNULL_END
