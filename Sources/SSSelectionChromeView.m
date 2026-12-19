#import "SSSelectionChromeView.h"
#import "SSSelectionGuidelineRenderer.h"

@implementation SSSelectionChromeView

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        _selectionRect = CGRectNull;
        _selectionMask = [CAShapeLayer layer];
        _selectionMask.frame = self.bounds;
        _selectionMask.fillRule = kCAFillRuleEvenOdd;
        _selectionMask.fillColor = [UIColor colorWithWhite:0.0 alpha:0.45].CGColor;
        [self.layer addSublayer:_selectionMask];
    }
    return self;
}

- (void)layoutSubviews
{
    [super layoutSubviews];
    self.selectionMask.frame = self.bounds;
    [self updateSelectionMask];
}

- (void)setSelectionRect:(CGRect)selectionRect
{
    _selectionRect = selectionRect;
    [self updateSelectionMask];
    [self setNeedsDisplay];
}

- (void)updateSelectionMask
{
    if (CGRectIsNull(self.selectionRect)) {
        self.selectionMask.path = NULL;
        return;
    }
    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:0.0];
    [path appendPath:[UIBezierPath bezierPathWithRect:self.selectionRect]];
    path.usesEvenOddFillRule = YES;
    self.selectionMask.path = path.CGPath;
}

- (void)drawRect:(CGRect)rect
{
    if (CGRectIsNull(self.selectionRect)) {
        return;
    }
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGContextSaveGState(context);
    CGContextSetStrokeColorWithColor(context, [UIColor whiteColor].CGColor);
    CGContextSetLineWidth(context, 1.0);
    CGContextStrokeRect(context, self.selectionRect);
    [SSSelectionGuidelineRenderer drawGuidelinesInRect:self.selectionRect context:context];
    CGContextRestoreGState(context);
}

@end
