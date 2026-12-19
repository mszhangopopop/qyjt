#import "AxsAnnotationCanvas.h"
#import "Snapper4Exports.h"
#import <math.h>
#import <stdlib.h>
#import <string.h>

extern BOOL AxsGetPrefBool(NSString *key, BOOL defaultValue);

@interface AxsAnnotationItem : NSObject
- (instancetype)initWithType:(NSInteger)type startPoint:(CGPoint)startPoint endPoint:(CGPoint)endPoint color:(UIColor *)color lineWidth:(CGFloat)lineWidth;
@property (nonatomic, assign) NSInteger type;
@property (nonatomic, assign) CGPoint startPoint;
@property (nonatomic, assign) CGPoint endPoint;
@property (nonatomic, strong) UIColor *color;
@property (nonatomic, assign) CGFloat lineWidth;
@property (nonatomic, strong) NSMutableArray *points;
@property (nonatomic, copy) NSString *text;
@property (nonatomic, assign) CGFloat fontSize;
@property (nonatomic, assign) BOOL showBackground;
@property (nonatomic, assign) BOOL showBorder;
@property (nonatomic, assign) BOOL showShadow;
@end

@interface AxsAnnotationCanvas () {
    char *_mosaicPixels;
    NSInteger _mosaicW;
    NSInteger _mosaicH;
}
@end

@implementation AxsAnnotationCanvas

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.userInteractionEnabled = YES;
        self.multipleTouchEnabled = NO;
        _items = [NSMutableArray array];
        _drawMode = 0;
        _strokeColor = [UIColor colorWithRed:0.9215686274509803 green:0.30196078431372547 blue:0.23921568627450981 alpha:1.0];
        _lineWidth = 4.0;
        _mosaicWidth = 20.0;
    }
    return self;
}

- (void)dealloc {
    if (_mosaicPixels) {
        free(_mosaicPixels);
        _mosaicPixels = NULL;
    }
}

- (void)setSourceImage:(UIImage *)sourceImage {
    _sourceImage = sourceImage;
    [self rebuildMosaicSampler];
}

- (void)rebuildMosaicSampler {
    if (_mosaicPixels) {
        free(_mosaicPixels);
        _mosaicPixels = NULL;
    }
    _mosaicW = 0;
    _mosaicH = 0;
    if (_sourceImage) {
        CGSize size = _sourceImage.size;
        if (size.width >= 1.0 && size.height >= 1.0) {
            NSInteger w = (NSInteger)(size.width * 0.125);
            if (w < 2) {
                w = 1;
            }
            _mosaicW = w;
            NSInteger h = (NSInteger)(size.height * 0.125);
            if (h < 2) {
                h = 1;
            }
            _mosaicH = h;
            CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
            char *pixels = malloc(_mosaicW * 4 * _mosaicH);
            if (pixels) {
                CGContextRef ctx = CGBitmapContextCreate(pixels, _mosaicW, _mosaicH, 8, _mosaicW * 4, colorSpace, kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
                if (!ctx) {
                    free(pixels);
                } else {
                    CGContextSetInterpolationQuality(ctx, kCGInterpolationLow);
                    CGContextDrawImage(ctx, CGRectMake(0, 0, _mosaicW, _mosaicH), _sourceImage.CGImage);
                    CGContextRelease(ctx);
                    _mosaicPixels = pixels;
                }
            }
            CGColorSpaceRelease(colorSpace);
        }
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    UITouch *touch = [touches anyObject];
    CGPoint point = [touch locationInView:self];
    BOOL moveEnabled = AxsGetPrefBool(kPrefAnnotationMoveEnabled, YES);
    if (!moveEnabled && self.drawMode != 6) {
        self.hitItemAtStart = [self itemAtPoint:point];
        self.hitStartPoint = point;
        self.selectedItem = nil;
        self.currentStart = point;
        self.currentEnd = point;
        _isDrawing = YES;
        if (self.drawMode == 8 || self.drawMode == 3) {
            self.currentPoints = [NSMutableArray array];
            [self.currentPoints addObject:[NSValue valueWithCGPoint:point]];
        }
        return;
    }
    AxsAnnotationItem *item = [self itemAtPoint:point];
    if (!item) {
        if (self.drawMode != 6) {
            if (!moveEnabled) {
                self.hitItemAtStart = [self itemAtPoint:point];
            } else {
                self.hitItemAtStart = nil;
            }
            self.hitStartPoint = point;
            self.selectedItem = nil;
            self.currentStart = point;
            self.currentEnd = point;
            _isDrawing = YES;
            if (self.drawMode == 8 || self.drawMode == 3) {
                self.currentPoints = [NSMutableArray array];
                [self.currentPoints addObject:[NSValue valueWithCGPoint:point]];
            }
        } else {
            self.selectedItem = nil;
            self.hitItemAtStart = nil;
            self.dragging = NO;
        }
    } else {
        self.selectedItem = item;
        self.hitItemAtStart = nil;
        self.dragOffset = CGPointMake(item.startPoint.x - point.x, item.startPoint.y - point.y);
        self.dragStartPoint = point;
        self.dragging = NO;
    }
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    UITouch *touch = [touches anyObject];
    CGPoint point = [touch locationInView:self];
    if (self.selectedItem) {
        if (!self.dragging) {
            CGFloat dx = point.x - self.dragStartPoint.x;
            CGFloat dy = point.y - self.dragStartPoint.y;
            if (dx * dx + dy * dy >= 100.0) {
                BOOL dragging = YES;
                if (!AxsGetPrefBool(kPrefAnnotationMoveEnabled, YES)) {
                    dragging = (self.selectedItem.type == 6);
                }
                self.dragging = dragging;
            }
        }
        if (self.dragging) {
            CGPoint delta = CGPointMake(point.x + self.dragOffset.x - self.selectedItem.startPoint.x,
                                        point.y + self.dragOffset.y - self.selectedItem.startPoint.y);
            [self moveItem:self.selectedItem byDelta:delta];
            [self setNeedsDisplay];
            return;
        }
    }
    if (!_isDrawing) {
        return;
    }
    if (self.drawMode == 8 || self.drawMode == 3) {
        [self.currentPoints addObject:[NSValue valueWithCGPoint:point]];
    } else {
        self.currentEnd = point;
    }
    [self setNeedsDisplay];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    UITouch *touch = [touches anyObject];
    CGPoint point = [touch locationInView:self];
    if (self.drawMode == 6) {
        if (!self.dragging) {
            if (!self.selectedItem) {
                if (self.onTextTap) {
                    self.onTextTap(point);
                }
                return;
            }
            self.dragging = NO;
        } else {
            if (!self.selectedItem) {
                if (self.onTextTap) {
                    self.onTextTap(point);
                }
                return;
            }
            CGPoint delta = CGPointMake(point.x + self.dragOffset.x - self.selectedItem.startPoint.x,
                                        point.y + self.dragOffset.y - self.selectedItem.startPoint.y);
            [self moveItem:self.selectedItem byDelta:delta];
            self.dragging = NO;
            [self setNeedsDisplay];
        }
        if (self.onTextSelect) {
            self.onTextSelect(self.selectedItem);
        }
        if (self.onItemSelect) {
            self.onItemSelect(self.selectedItem);
        }
        return;
    }
    if (!self.selectedItem) {
        if (self.hitItemAtStart) {
            AxsAnnotationItem *hitItem = self.hitItemAtStart;
            self.hitItemAtStart = nil;
            CGFloat dx = point.x - self.hitStartPoint.x;
            CGFloat dy = point.y - self.hitStartPoint.y;
            if (dx * dx + dy * dy < 100.0) {
                self.dragging = NO;
                _isDrawing = NO;
                self.currentPoints = nil;
                [self setNeedsDisplay];
                if (self.onItemSelect) {
                    self.onItemSelect(hitItem);
                }
                return;
            }
        }
        if (!_isDrawing) {
            return;
        }
        if (self.drawMode == 8 || self.drawMode == 3) {
            _isDrawing = NO;
            if (self.currentPoints.count < 2) {
                self.currentPoints = nil;
                return;
            }
            CGPoint first = [self.currentPoints.firstObject CGPointValue];
            CGPoint last = [self.currentPoints.lastObject CGPointValue];
            CGFloat width = (self.drawMode == 8) ? self.mosaicWidth : self.lineWidth;
            AxsAnnotationItem *item = [[AxsAnnotationItem alloc] initWithType:self.drawMode startPoint:first endPoint:last color:self.strokeColor lineWidth:width];
            item.points = self.currentPoints;
            [self.items addObject:item];
            self.currentPoints = nil;
        } else {
            self.currentEnd = point;
            _isDrawing = NO;
            CGFloat dx = point.x - self.currentStart.x;
            CGFloat dy = point.y - self.currentStart.y;
            if (sqrt(dx * dx + dy * dy) < 5.0) {
                return;
            }
            AxsAnnotationItem *item = [[AxsAnnotationItem alloc] initWithType:self.drawMode startPoint:self.currentStart endPoint:self.currentEnd color:self.strokeColor lineWidth:self.lineWidth];
            [self.items addObject:item];
        }
        [self setNeedsDisplay];
        return;
    }
    self.dragging = NO;
    if (self.onItemSelect) {
        self.onItemSelect(self.selectedItem);
    }
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    _isDrawing = NO;
    self.currentPoints = nil;
    self.dragging = NO;
    self.selectedItem = nil;
    self.hitItemAtStart = nil;
    [self setNeedsDisplay];
}

- (void)undo {
    if (self.items.count == 0) {
        return;
    }
    [self.items removeLastObject];
    [self setNeedsDisplay];
}

- (void)clearAll {
    if (self.items.count == 0) {
        return;
    }
    [self.items removeAllObjects];
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) {
        return;
    }
    NSMutableArray *highlights = [NSMutableArray array];
    NSMutableArray *others = [NSMutableArray array];
    for (AxsAnnotationItem *item in self.items) {
        if (item.type == 7) {
            [highlights addObject:item];
        } else {
            [others addObject:item];
        }
    }
    AxsAnnotationItem *previewItem = nil;
    BOOL previewHandled = NO;
    if (self.isDrawing && self.drawMode != 3 && self.drawMode != 8) {
        previewItem = [[AxsAnnotationItem alloc] initWithType:self.drawMode startPoint:self.currentStart endPoint:self.currentEnd color:self.strokeColor lineWidth:self.lineWidth];
        if (self.drawMode == 7) {
            [highlights addObject:previewItem];
            previewHandled = YES;
        }
    }
    [self drawHighlights:highlights inContext:ctx];
    for (AxsAnnotationItem *item in others) {
        [self drawItem:item inContext:ctx];
    }
    if (self.isDrawing && (self.drawMode == 8 || self.drawMode == 3)) {
        if (self.currentPoints.count > 1) {
            if (self.drawMode == 8) {
                [self drawMosaicStrokeWithPoints:self.currentPoints lineWidth:self.mosaicWidth inContext:ctx];
            } else {
                [self drawFreeDrawPath:self.currentPoints color:self.strokeColor lineWidth:self.lineWidth inContext:ctx];
            }
            return;
        }
    }
    if (!previewItem) {
        previewHandled = YES;
    }
    if (!previewHandled) {
        [self drawItem:previewItem inContext:ctx];
    }
}

- (void)drawItem:(AxsAnnotationItem *)item inContext:(CGContextRef)ctx {
    switch (item.type) {
        case 0:
            [self drawArrowFrom:item.startPoint to:item.endPoint color:item.color lineWidth:item.lineWidth inContext:ctx];
            break;
        case 1:
            [self drawRectStrokeFrom:item.startPoint to:item.endPoint color:item.color lineWidth:item.lineWidth inContext:ctx];
            break;
        case 2:
            [self drawRectFillFrom:item.startPoint to:item.endPoint color:item.color inContext:ctx];
            break;
        case 3:
            [self drawFreeDrawPath:item.points color:item.color lineWidth:item.lineWidth inContext:ctx];
            break;
        case 4:
            [self drawEllipseStrokeFrom:item.startPoint to:item.endPoint color:item.color lineWidth:item.lineWidth inContext:ctx];
            break;
        case 5:
            [self drawEllipseFillFrom:item.startPoint to:item.endPoint color:item.color inContext:ctx];
            break;
        case 6:
            [self drawTextItem:item inContext:ctx];
            break;
        case 8:
            [self drawMosaicStrokeWithPoints:item.points lineWidth:item.lineWidth inContext:ctx];
            break;
        case 9:
            [self drawHighlightFillFrom:item.startPoint to:item.endPoint color:item.color inContext:ctx];
            break;
        default:
            break;
    }
}

- (void)drawFreeDrawPath:(NSArray *)points color:(UIColor *)color lineWidth:(CGFloat)lineWidth inContext:(CGContextRef)ctx {
    if (points.count > 1) {
        CGContextSaveGState(ctx);
        [color setStroke];
        CGContextSetLineWidth(ctx, lineWidth);
        CGContextSetLineCap(ctx, kCGLineCapRound);
        CGContextSetLineJoin(ctx, kCGLineJoinRound);
        CGPoint first = [points.firstObject CGPointValue];
        CGContextBeginPath(ctx);
        CGContextMoveToPoint(ctx, first.x, first.y);
        for (NSUInteger i = 1; i < points.count; i++) {
            CGPoint point = [points[i] CGPointValue];
            CGContextAddLineToPoint(ctx, point.x, point.y);
        }
        CGContextStrokePath(ctx);
        CGContextRestoreGState(ctx);
    }
}

- (void)drawArrowFrom:(CGPoint)from to:(CGPoint)to color:(UIColor *)color lineWidth:(CGFloat)lineWidth inContext:(CGContextRef)ctx {
    double angle = atan2(to.y - from.y, to.x - from.x) + M_PI;
    CGPoint head1 = CGPointMake(to.x + cos(angle - M_PI / 6.0) * 16.0, to.y + sin(angle - M_PI / 6.0) * 16.0);
    CGPoint head2 = CGPointMake(to.x + cos(angle + M_PI / 6.0) * 16.0, to.y + sin(angle + M_PI / 6.0) * 16.0);
    CGContextSaveGState(ctx);
    [color setStroke];
    CGContextSetLineWidth(ctx, lineWidth);
    CGContextSetLineCap(ctx, kCGLineCapRound);
    CGContextSetLineJoin(ctx, kCGLineJoinRound);
    CGContextBeginPath(ctx);
    CGContextMoveToPoint(ctx, from.x, from.y);
    CGContextAddLineToPoint(ctx, to.x, to.y);
    CGContextMoveToPoint(ctx, to.x, to.y);
    CGContextAddLineToPoint(ctx, head1.x, head1.y);
    CGContextMoveToPoint(ctx, to.x, to.y);
    CGContextAddLineToPoint(ctx, head2.x, head2.y);
    CGContextStrokePath(ctx);
    CGContextRestoreGState(ctx);
}

- (void)drawRectStrokeFrom:(CGPoint)from to:(CGPoint)to color:(UIColor *)color lineWidth:(CGFloat)lineWidth inContext:(CGContextRef)ctx {
    CGRect rect = [self rectFromPoints:from end:to];
    CGContextSaveGState(ctx);
    [color setStroke];
    CGContextSetLineWidth(ctx, lineWidth);
    CGContextStrokeRect(ctx, rect);
    CGContextRestoreGState(ctx);
}

- (void)drawRectFillFrom:(CGPoint)from to:(CGPoint)to color:(UIColor *)color inContext:(CGContextRef)ctx {
    CGRect rect = [self rectFromPoints:from end:to];
    CGContextSaveGState(ctx);
    [color setFill];
    CGContextFillRect(ctx, rect);
    [[UIColor whiteColor] setStroke];
    CGContextSetLineWidth(ctx, 1.0);
    CGContextStrokeRect(ctx, rect);
    CGContextRestoreGState(ctx);
}

- (void)drawEllipseStrokeFrom:(CGPoint)from to:(CGPoint)to color:(UIColor *)color lineWidth:(CGFloat)lineWidth inContext:(CGContextRef)ctx {
    CGRect rect = [self rectFromPoints:from end:to];
    if (rect.size.width >= 1.0 && rect.size.height >= 1.0) {
        CGContextSaveGState(ctx);
        [color setStroke];
        CGContextSetLineWidth(ctx, lineWidth);
        CGContextSetLineCap(ctx, kCGLineCapRound);
        CGContextSetLineJoin(ctx, kCGLineJoinRound);
        CGContextAddEllipseInRect(ctx, rect);
        CGContextStrokePath(ctx);
        CGContextRestoreGState(ctx);
    }
}

- (void)drawEllipseFillFrom:(CGPoint)from to:(CGPoint)to color:(UIColor *)color inContext:(CGContextRef)ctx {
    CGRect rect = [self rectFromPoints:from end:to];
    if (rect.size.width >= 1.0 && rect.size.height >= 1.0) {
        CGContextSaveGState(ctx);
        [color setFill];
        CGContextAddEllipseInRect(ctx, rect);
        CGContextFillPath(ctx);
        [[UIColor whiteColor] setStroke];
        CGContextSetLineWidth(ctx, 1.0);
        CGContextAddEllipseInRect(ctx, rect);
        CGContextStrokePath(ctx);
        CGContextRestoreGState(ctx);
    }
}

- (void)drawHighlights:(NSArray *)highlights inContext:(CGContextRef)ctx {
    if (highlights.count == 0) {
        return;
    }
    NSMutableArray *rects = [NSMutableArray array];
    for (AxsAnnotationItem *item in highlights) {
        CGRect rect = [self rectFromPoints:item.startPoint end:item.endPoint];
        if (rect.size.width >= 1.0 && rect.size.height >= 1.0) {
            [rects addObject:[NSValue valueWithCGRect:rect]];
        }
    }
    if (rects.count != 0) {
        CGContextSaveGState(ctx);
        CGContextSetFillColorWithColor(ctx, [[UIColor blackColor] colorWithAlphaComponent:0.6].CGColor);
        UIBezierPath *path = [UIBezierPath bezierPathWithRect:self.bounds];
        path.usesEvenOddFillRule = YES;
        for (NSValue *value in rects) {
            [path appendPath:[UIBezierPath bezierPathWithRoundedRect:value.CGRectValue cornerRadius:12.0]];
        }
        [path fill];
        CGContextRestoreGState(ctx);
    }
}

- (void)drawHighlightFillFrom:(CGPoint)from to:(CGPoint)to color:(UIColor *)color inContext:(CGContextRef)ctx {
    CGRect rect = [self rectFromPoints:from end:to];
    if (rect.size.width >= 1.0 && rect.size.height >= 1.0) {
        CGContextSaveGState(ctx);
        CGFloat red = 1.0;
        CGFloat green = 0.85;
        CGFloat blue = 0.0;
        CGFloat alpha = 1.0;
        if ([color respondsToSelector:@selector(getRed:green:blue:alpha:)]) {
            [color getRed:&red green:&green blue:&blue alpha:&alpha];
        }
        CGRect insetRect = CGRectInset(rect, 0.75, 0.75);
        UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:insetRect cornerRadius:12.0];
        [[UIColor colorWithRed:red green:green blue:blue alpha:0.35] setFill];
        [path fill];
        CGContextRestoreGState(ctx);
    }
}

- (void)drawMosaicStrokeWithPoints:(NSArray *)points lineWidth:(CGFloat)lineWidth inContext:(CGContextRef)ctx {
    if (points.count <= 1) {
        return;
    }
    if (!self.sourceImage || !_mosaicPixels) {
        CGContextSaveGState(ctx);
        [[[UIColor whiteColor] colorWithAlphaComponent:0.5] setFill];
        for (NSValue *value in points) {
            CGPoint point = value.CGPointValue;
            CGContextFillEllipseInRect(ctx, CGRectMake(point.x - lineWidth * 0.5, point.y - lineWidth * 0.5, lineWidth, lineWidth));
        }
        CGContextRestoreGState(ctx);
        return;
    }
    CGFloat size = MIN(MAX(lineWidth, 6.0), 60.0);
    CGRect displayRect = [self imageDisplayRect];
    if (displayRect.size.width < 1.0 || displayRect.size.height < 1.0) {
        return;
    }
    NSMutableArray *sampled = [NSMutableArray array];
    for (NSUInteger i = 0; i < points.count; i++) {
        if (sampled.count == 0) {
            [sampled addObject:points[i]];
        } else {
            CGPoint point = [points[i] CGPointValue];
            CGPoint last = [sampled.lastObject CGPointValue];
            CGFloat dx = point.x - last.x;
            CGFloat dy = point.y - last.y;
            if (sqrt(dx * dx + dy * dy) >= size * 0.5) {
                [sampled addObject:points[i]];
            }
        }
    }
    if (sampled.count != 0) {
        CGContextSaveGState(ctx);
        CGFloat scaleX = (CGFloat)_mosaicW / displayRect.size.width;
        CGFloat scaleY = (CGFloat)_mosaicH / displayRect.size.height;
        for (NSValue *value in sampled) {
            CGPoint point = value.CGPointValue;
            CGFloat rectX = point.x - size * 0.5;
            CGFloat rectY = point.y - size * 0.5;
            NSInteger px = (NSInteger)(scaleX * (rectX - displayRect.origin.x));
            NSInteger py = (NSInteger)(scaleY * (rectY - displayRect.origin.y));
            if (px < 0) {
                px = 0;
            }
            if (_mosaicW <= px) {
                px = _mosaicW - 1;
            }
            if (py < 0) {
                py = 0;
            }
            if (_mosaicH <= py) {
                py = _mosaicH - 1;
            }
            const unsigned char *pixel = (const unsigned char *)_mosaicPixels + (px + (_mosaicH - 1 - py) * _mosaicW) * 4;
            UIColor *color = [UIColor colorWithRed:pixel[0] / 255.0 green:pixel[1] / 255.0 blue:pixel[2] / 255.0 alpha:pixel[3] / 255.0];
            [color setFill];
            CGContextFillRect(ctx, CGRectMake(rectX, rectY, size, size));
        }
        CGContextRestoreGState(ctx);
    }
}

- (CGRect)textBoundsForItem:(AxsAnnotationItem *)item {
    NSString *text = item.text;
    if (text.length == 0) {
        return CGRectZero;
    }
    UIFont *font = [UIFont boldSystemFontOfSize:item.fontSize];
    NSMutableParagraphStyle *style = [[NSMutableParagraphStyle alloc] init];
    style.alignment = NSTextAlignmentCenter;
    NSDictionary *attrs = @{NSFontAttributeName: font, NSParagraphStyleAttributeName: style};
    CGRect bounds = [text boundingRectWithSize:CGSizeMake(DBL_MAX, DBL_MAX) options:NSStringDrawingUsesLineFragmentOrigin attributes:attrs context:nil];
    CGFloat width = bounds.size.width + item.fontSize * 0.35 * 2.0;
    CGFloat height = bounds.size.height + item.fontSize * 0.35 * 2.0;
    return CGRectMake(item.startPoint.x - width * 0.5, item.startPoint.y - height * 0.5, width, height);
}

- (double)pointToSegmentDistance:(CGPoint)point a:(CGPoint)a b:(CGPoint)b {
    double dx = b.x - a.x;
    double dy = b.y - a.y;
    double lengthSquared = dx * dx + dy * dy;
    if (lengthSquared < 1e-06) {
        return hypot(point.x - a.x, point.y - a.y);
    }
    double t = ((point.x - a.x) * dx + (point.y - a.y) * dy) / lengthSquared;
    if (t > 1.0) {
        t = 1.0;
    }
    if (t <= 0.0) {
        t = 0.0;
    }
    return hypot(point.x - (a.x + dx * t), point.y - (a.y + dy * t));
}

- (AxsAnnotationItem *)itemAtPoint:(CGPoint)point {
    NSInteger count = (NSInteger)self.items.count;
    if (count > 0) {
        for (NSInteger i = count - 1; i >= 0; i--) {
            AxsAnnotationItem *item = self.items[i];
            if ([self hitTestItem:item atPoint:point]) {
                return item;
            }
        }
    }
    return nil;
}

- (BOOL)hitTestItem:(AxsAnnotationItem *)item atPoint:(CGPoint)point {
    switch (item.type) {
        case 0: {
            CGFloat threshold = 20.0;
            if (item.lineWidth * 0.5 >= 8.0) {
                threshold = item.lineWidth * 0.5 + 12.0;
            }
            double distance = [self pointToSegmentDistance:point a:item.startPoint b:item.endPoint];
            return distance <= threshold;
        }
        case 1:
        case 2:
        case 7:
        case 9: {
            CGRect rect = [self rectFromPoints:item.startPoint end:item.endPoint];
            return CGRectContainsPoint(CGRectInset(rect, -12.0, -12.0), point);
        }
        case 3:
        case 8: {
            CGFloat threshold = 20.0;
            if (item.lineWidth * 0.5 >= 8.0) {
                threshold = item.lineWidth * 0.5 + 12.0;
            }
            NSArray *points = item.points;
            if (points.count == 1) {
                CGPoint single = [points.firstObject CGPointValue];
                return hypot(point.x - single.x, point.y - single.y) <= threshold;
            }
            if (points.count < 2) {
                return NO;
            }
            for (NSUInteger i = 1; i < points.count; i++) {
                CGPoint previous = [points[i - 1] CGPointValue];
                CGPoint current = [points[i] CGPointValue];
                if ([self pointToSegmentDistance:point a:previous b:current] <= threshold) {
                    return YES;
                }
            }
            return NO;
        }
        case 4:
        case 5: {
            CGRect rect = [self rectFromPoints:item.startPoint end:item.endPoint];
            if (rect.size.width < 1.0 || rect.size.height < 1.0) {
                return NO;
            }
            double dx = (point.x - CGRectGetMidX(rect)) / (rect.size.width * 0.5 + 12.0);
            double dy = (point.y - CGRectGetMidY(rect)) / (rect.size.height * 0.5 + 12.0);
            return dx * dx + dy * dy <= 1.0;
        }
        case 6: {
            CGRect bounds = [self textBoundsForItem:item];
            return CGRectContainsPoint(CGRectInset(bounds, -12.0, -12.0), point);
        }
        default:
            return NO;
    }
}

- (void)moveItem:(AxsAnnotationItem *)item byDelta:(CGPoint)delta {
    item.startPoint = CGPointMake(item.startPoint.x + delta.x, item.startPoint.y + delta.y);
    item.endPoint = CGPointMake(item.endPoint.x + delta.x, item.endPoint.y + delta.y);
    if (item.points.count != 0) {
        NSMutableArray *movedPoints = [NSMutableArray arrayWithCapacity:item.points.count];
        for (NSValue *value in item.points) {
            CGPoint point = value.CGPointValue;
            [movedPoints addObject:[NSValue valueWithCGPoint:CGPointMake(point.x + delta.x, point.y + delta.y)]];
        }
        item.points = movedPoints;
    }
}

- (void)updateFontSizeForItem:(AxsAnnotationItem *)item fontSize:(CGFloat)fontSize {
    if (item && item.type == 6) {
        item.fontSize = MIN(MAX(fontSize, 8.0), 200.0);
        [self setNeedsDisplay];
    }
}

- (void)drawTextItem:(AxsAnnotationItem *)item inContext:(CGContextRef)ctx {
    NSString *text = item.text;
    if (text.length == 0) {
        return;
    }
    UIFont *font = [UIFont boldSystemFontOfSize:item.fontSize];
    NSMutableParagraphStyle *style = [[NSMutableParagraphStyle alloc] init];
    style.alignment = NSTextAlignmentCenter;
    NSMutableDictionary *attrs = [NSMutableDictionary dictionary];
    attrs[NSFontAttributeName] = font;
    attrs[NSForegroundColorAttributeName] = item.color;
    attrs[NSParagraphStyleAttributeName] = style;
    CGRect bounds = [text boundingRectWithSize:CGSizeMake(DBL_MAX, DBL_MAX) options:NSStringDrawingUsesLineFragmentOrigin attributes:attrs context:nil];
    CGFloat padding = item.fontSize * 0.35;
    CGFloat width = bounds.size.width + padding * 2.0;
    CGFloat height = bounds.size.height + padding * 2.0;
    CGFloat originX = item.startPoint.x - width * 0.5;
    CGFloat originY = item.startPoint.y - height * 0.5;
    CGContextSaveGState(ctx);
    if (item.showBackground) {
        UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(originX, originY, width, height) cornerRadius:6.0];
        [[[UIColor blackColor] colorWithAlphaComponent:0.5] setFill];
        [path fill];
    }
    CGRect textRect = CGRectMake(originX + padding, originY + padding, bounds.size.width, bounds.size.height);
    if (item.showBorder) {
        NSMutableDictionary *blackStrokeAttrs = [attrs mutableCopy];
        blackStrokeAttrs[NSStrokeColorAttributeName] = [UIColor blackColor];
        blackStrokeAttrs[NSStrokeWidthAttributeName] = @(item.fontSize * -0.16);
        [text drawInRect:textRect withAttributes:blackStrokeAttrs];
        NSMutableDictionary *whiteStrokeAttrs = [attrs mutableCopy];
        whiteStrokeAttrs[NSStrokeColorAttributeName] = [UIColor whiteColor];
        whiteStrokeAttrs[NSStrokeWidthAttributeName] = @(item.fontSize * -0.07);
        [text drawInRect:textRect withAttributes:whiteStrokeAttrs];
    }
    if (item.showShadow) {
        CGContextSetShadowWithColor(ctx, CGSizeMake(0, 1.0), 2.0, [UIColor blackColor].CGColor);
    }
    [text drawInRect:textRect withAttributes:attrs];
    CGContextRestoreGState(ctx);
}

- (CGRect)rectFromPoints:(CGPoint)start end:(CGPoint)end {
    return CGRectMake(MIN(start.x, end.x), MIN(start.y, end.y), fabs(end.x - start.x), fabs(end.y - start.y));
}

- (CGRect)imageDisplayRect {
    if (!self.sourceImage) {
        return self.bounds;
    }
    CGSize imageSize = self.sourceImage.size;
    CGRect bounds = self.bounds;
    if (bounds.size.width == 0.0 || bounds.size.height == 0.0) {
        return CGRectZero;
    }
    double aspect = imageSize.width / imageSize.height;
    if (aspect <= bounds.size.width / bounds.size.height) {
        double width = aspect * bounds.size.height;
        return CGRectMake((bounds.size.width - width) * 0.5, 0.0, width, bounds.size.height);
    } else {
        double height = bounds.size.width / aspect;
        return CGRectMake(0.0, (bounds.size.height - height) * 0.5, bounds.size.width, height);
    }
}

- (UIImage *)renderedImage {
    if (!self.sourceImage) {
        return nil;
    }
    CGSize size = self.sourceImage.size;
    CGRect displayRect = [self imageDisplayRect];
    UIGraphicsBeginImageContextWithOptions(size, YES, self.sourceImage.scale);
    [self.sourceImage drawInRect:CGRectMake(0, 0, size.width, size.height)];
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (ctx) {
        CGContextSaveGState(ctx);
        CGFloat scaleX = size.width / displayRect.size.width;
        CGFloat scaleY = size.height / displayRect.size.height;
        CGContextTranslateCTM(ctx, -(displayRect.origin.x * scaleX), -(displayRect.origin.y * scaleY));
        CGContextScaleCTM(ctx, scaleX, scaleY);
        NSMutableArray *highlights = [NSMutableArray array];
        for (AxsAnnotationItem *item in self.items) {
            if (item.type == 7) {
                [highlights addObject:item];
            }
        }
        [self drawHighlights:highlights inContext:ctx];
        for (AxsAnnotationItem *item in self.items) {
            if (item.type != 7) {
                [self drawItem:item inContext:ctx];
            }
        }
        CGContextRestoreGState(ctx);
    }
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

@end
