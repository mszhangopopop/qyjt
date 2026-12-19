#import "SSSelectionGuidelineRenderer.h"

@implementation SSSelectionGuidelineRenderer

+ (void)drawGuidelinesInRect:(CGRect)rect context:(CGContextRef)context
{
    CGContextSaveGState(context);
    CGContextSetStrokeColorWithColor(context, [UIColor colorWithWhite:1.0 alpha:0.35].CGColor);
    CGContextSetLineWidth(context, 0.5);
    CGContextBeginPath(context);
    for (CGFloat fraction = 1.0; fraction <= 2.0; fraction += 1.0) {
        CGFloat x = CGRectGetMinX(rect) + (CGRectGetWidth(rect) * fraction) / 3.0;
        CGContextMoveToPoint(context, x, CGRectGetMinY(rect));
        CGContextAddLineToPoint(context, x, CGRectGetMaxY(rect));
        CGFloat y = CGRectGetMinY(rect) + (CGRectGetHeight(rect) * fraction) / 3.0;
        CGContextMoveToPoint(context, CGRectGetMinX(rect), y);
        CGContextAddLineToPoint(context, CGRectGetMaxX(rect), y);
    }
    CGContextStrokePath(context);
    CGContextRestoreGState(context);
}

@end
