#import "SSSelectionView.h"
#import "SSSelectionChromeView.h"
#import <math.h>

@implementation SSSelectionView

@synthesize selectionRect = _selectionRect;
@synthesize delegate = _delegate;
@synthesize dragMode = _dragMode;
@synthesize chromeView = _chromeView;
@synthesize dragStart = _dragStart;
@synthesize dragStartRect = _dragStartRect;

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _selectionRect = CGRectNull;
        _dragMode = 0;
        _dragStart = CGPointZero;
        _dragStartRect = CGRectNull;
        _chromeView = [[SSSelectionChromeView alloc] initWithFrame:self.bounds];
        _chromeView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self addSubview:_chromeView];
    }
    return self;
}

- (void)setSelectionRect:(CGRect)selectionRect
{
    _selectionRect = selectionRect;
    self.chromeView.selectionRect = selectionRect;
    [self setNeedsDisplay];
}

- (BOOL)point:(CGPoint)point nearPoint:(CGPoint)otherPoint
{
    return hypot(point.x - otherPoint.x, point.y - otherPoint.y) < 12.0;
}

- (BOOL)point:(CGPoint)point nearHorizontalEdge:(CGFloat)edge inRect:(CGRect)rect
{
    if (fabs(point.y - edge) >= 12.0) {
        return NO;
    }
    if (point.x < CGRectGetMinX(rect) - 12.0) {
        return NO;
    }
    return point.x <= CGRectGetMaxX(rect) + 12.0;
}

- (BOOL)point:(CGPoint)point nearVerticalEdge:(CGFloat)edge inRect:(CGRect)rect
{
    if (fabs(point.x - edge) >= 12.0) {
        return NO;
    }
    if (point.y < CGRectGetMinY(rect) - 12.0) {
        return NO;
    }
    return point.y <= CGRectGetMaxY(rect) + 12.0;
}

- (NSInteger)dragModeForPoint:(CGPoint)point
{
    CGRect rect = self.selectionRect;
    if (CGRectIsNull(rect) || CGRectIsEmpty(rect)) {
        return 0;
    }
    if ([self point:point nearPoint:CGPointMake(CGRectGetMinX(rect), CGRectGetMinY(rect))]) {
        return 2;
    }
    if ([self point:point nearPoint:CGPointMake(CGRectGetMaxX(rect), CGRectGetMinY(rect))]) {
        return 4;
    }
    if ([self point:point nearPoint:CGPointMake(CGRectGetMinX(rect), CGRectGetMaxY(rect))]) {
        return 8;
    }
    if ([self point:point nearPoint:CGPointMake(CGRectGetMaxX(rect), CGRectGetMaxY(rect))]) {
        return 6;
    }
    if ([self point:point nearHorizontalEdge:CGRectGetMinY(rect) inRect:rect]) {
        return 3;
    }
    if ([self point:point nearHorizontalEdge:CGRectGetMaxY(rect) inRect:rect]) {
        return 7;
    }
    if ([self point:point nearVerticalEdge:CGRectGetMinX(rect) inRect:rect]) {
        return 9;
    }
    if ([self point:point nearVerticalEdge:CGRectGetMaxX(rect) inRect:rect]) {
        return 5;
    }
    return CGRectContainsPoint(rect, point) ? 1 : 0;
}

- (CGPoint)pointSnappedToBoundsIfNecessary:(CGPoint)point
{
    CGRect bounds = self.bounds;
    CGFloat x = point.x;
    if (CGRectGetMaxX(bounds) <= x) {
        x = CGRectGetMaxX(bounds);
    }
    if (x <= CGRectGetMinX(bounds)) {
        x = CGRectGetMinX(bounds);
    }
    CGFloat y = point.y;
    if (CGRectGetMaxY(bounds) <= y) {
        y = CGRectGetMaxY(bounds);
    }
    if (y <= CGRectGetMinY(bounds)) {
        y = CGRectGetMinY(bounds);
    }
    return CGPointMake(x, y);
}

- (CGRect)movedRectForPoint:(CGPoint)point
{
    CGRect startRect = self.dragStartRect;
    CGFloat x = (point.x - self.dragStart.x) + startRect.origin.x;
    CGFloat y = (point.y - self.dragStart.y) + startRect.origin.y;
    CGFloat maxX = CGRectGetWidth(self.bounds) - CGRectGetWidth(startRect);
    if (maxX <= x) {
        x = maxX;
    }
    if (x <= 0.0) {
        x = 0.0;
    }
    CGFloat maxY = CGRectGetHeight(self.bounds) - CGRectGetHeight(startRect);
    if (maxY <= y) {
        y = maxY;
    }
    if (y <= 0.0) {
        y = 0.0;
    }
    return CGRectMake(x, y, startRect.size.width, startRect.size.height);
}

- (CGRect)rectFromFixedPoint:(CGPoint)fixedPoint toPoint:(CGPoint)point
{
    return CGRectStandardize(CGRectMake(fixedPoint.x, fixedPoint.y,
                                        point.x - fixedPoint.x, point.y - fixedPoint.y));
}

- (CGRect)updatedRectForPoint:(CGPoint)point
{
    CGRect startRect = self.dragStartRect;
    if (CGRectIsNull(startRect)) {
        return CGRectNull;
    }
    switch (self.dragMode) {
        case 1:
            return [self movedRectForPoint:point];
        case 2:
            return [self rectFromFixedPoint:CGPointMake(CGRectGetMaxX(startRect), CGRectGetMaxY(startRect))
                                    toPoint:point];
        case 4:
            return [self rectFromFixedPoint:CGPointMake(CGRectGetMinX(startRect), CGRectGetMaxY(startRect))
                                    toPoint:point];
        case 8:
            return [self rectFromFixedPoint:CGPointMake(CGRectGetMaxX(startRect), CGRectGetMinY(startRect))
                                    toPoint:point];
        case 6:
            return [self rectFromFixedPoint:CGPointMake(CGRectGetMinX(startRect), CGRectGetMinY(startRect))
                                    toPoint:point];
        case 3: {
            CGRect rect = [self rectFromFixedPoint:CGPointMake(CGRectGetMaxX(startRect), CGRectGetMaxY(startRect))
                                           toPoint:point];
            return CGRectMake(CGRectGetMinX(startRect), rect.origin.y,
                              CGRectGetWidth(startRect), rect.size.height);
        }
        case 7: {
            CGRect rect = [self rectFromFixedPoint:CGPointMake(CGRectGetMinX(startRect), CGRectGetMinY(startRect))
                                           toPoint:point];
            return CGRectMake(CGRectGetMinX(startRect), rect.origin.y,
                              CGRectGetWidth(startRect), rect.size.height);
        }
        case 5: {
            CGRect rect = [self rectFromFixedPoint:CGPointMake(CGRectGetMinX(startRect), CGRectGetMinY(startRect))
                                           toPoint:point];
            return CGRectMake(rect.origin.x, CGRectGetMinY(startRect),
                              rect.size.width, CGRectGetHeight(startRect));
        }
        case 9: {
            CGRect rect = [self rectFromFixedPoint:CGPointMake(CGRectGetMaxX(startRect), CGRectGetMaxY(startRect))
                                           toPoint:point];
            return CGRectMake(rect.origin.x, CGRectGetMinY(startRect),
                              rect.size.width, CGRectGetHeight(startRect));
        }
        default:
            return startRect;
    }
}

- (void)beginSelectionInteractionAtPoint:(CGPoint)point
{
    self.dragMode = [self dragModeForPoint:point];
    if (self.dragMode == 0) {
        _selectionRect = CGRectMake(point.x, point.y, 0.0, 0.0);
    }
    self.dragStart = point;
    self.dragStartRect = self.selectionRect;
}

- (void)updateSelectionInteractionAtPoint:(CGPoint)point final:(BOOL)final
{
    CGPoint snapped = [self pointSnappedToBoundsIfNecessary:point];
    CGRect rect = [self updatedRectForPoint:snapped];
    if (self.dragMode == 0) {
        rect = CGRectStandardize(CGRectMake(self.dragStart.x, self.dragStart.y,
                                            snapped.x - self.dragStart.x,
                                            snapped.y - self.dragStart.y));
    }
    if (!CGRectIsNull(rect)) {
        self.selectionRect = rect;
    }
    if ([self.delegate respondsToSelector:@selector(selectionView:didChangeSelection:final:)]) {
        [self.delegate selectionView:self didChangeSelection:self.selectionRect final:final];
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
    UITouch *touch = [touches anyObject];
    [self beginSelectionInteractionAtPoint:[touch locationInView:self]];
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
    UITouch *touch = [touches anyObject];
    [self updateSelectionInteractionAtPoint:[touch locationInView:self] final:NO];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
    UITouch *touch = [touches anyObject];
    [self updateSelectionInteractionAtPoint:[touch locationInView:self] final:YES];
}

@end
