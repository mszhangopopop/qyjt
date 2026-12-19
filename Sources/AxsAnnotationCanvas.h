#import <UIKit/UIKit.h>

@class AxsAnnotationItem;

@interface AxsAnnotationCanvas : UIView

@property (nonatomic, strong) UIImage *sourceImage;
@property (nonatomic, strong) NSMutableArray *items;
@property (nonatomic, assign) NSInteger drawMode;
@property (nonatomic, strong) UIColor *strokeColor;
@property (nonatomic, assign) CGFloat lineWidth;
@property (nonatomic, assign) CGFloat mosaicWidth;
@property (nonatomic, assign, readonly) BOOL isDrawing;
@property (nonatomic, copy) void (^onTextTap)(CGPoint point);
@property (nonatomic, copy) void (^onTextSelect)(AxsAnnotationItem *item);
@property (nonatomic, copy) void (^onItemSelect)(AxsAnnotationItem *item);
@property (nonatomic, assign) CGPoint currentStart;
@property (nonatomic, assign) CGPoint currentEnd;
@property (nonatomic, strong) NSMutableArray *currentPoints;
@property (nonatomic, strong) AxsAnnotationItem *selectedItem;
@property (nonatomic, assign) BOOL dragging;
@property (nonatomic, assign) CGPoint dragOffset;
@property (nonatomic, assign) CGPoint dragStartPoint;
@property (nonatomic, weak) AxsAnnotationItem *hitItemAtStart;
@property (nonatomic, assign) CGPoint hitStartPoint;

- (void)rebuildMosaicSampler;
- (void)undo;
- (void)clearAll;
- (void)drawItem:(AxsAnnotationItem *)item inContext:(CGContextRef)ctx;
- (void)drawFreeDrawPath:(NSArray *)points color:(UIColor *)color lineWidth:(CGFloat)lineWidth inContext:(CGContextRef)ctx;
- (void)drawArrowFrom:(CGPoint)from to:(CGPoint)to color:(UIColor *)color lineWidth:(CGFloat)lineWidth inContext:(CGContextRef)ctx;
- (void)drawRectStrokeFrom:(CGPoint)from to:(CGPoint)to color:(UIColor *)color lineWidth:(CGFloat)lineWidth inContext:(CGContextRef)ctx;
- (void)drawRectFillFrom:(CGPoint)from to:(CGPoint)to color:(UIColor *)color inContext:(CGContextRef)ctx;
- (void)drawEllipseStrokeFrom:(CGPoint)from to:(CGPoint)to color:(UIColor *)color lineWidth:(CGFloat)lineWidth inContext:(CGContextRef)ctx;
- (void)drawEllipseFillFrom:(CGPoint)from to:(CGPoint)to color:(UIColor *)color inContext:(CGContextRef)ctx;
- (void)drawHighlights:(NSArray *)highlights inContext:(CGContextRef)ctx;
- (void)drawHighlightFillFrom:(CGPoint)from to:(CGPoint)to color:(UIColor *)color inContext:(CGContextRef)ctx;
- (void)drawMosaicStrokeWithPoints:(NSArray *)points lineWidth:(CGFloat)lineWidth inContext:(CGContextRef)ctx;
- (CGRect)textBoundsForItem:(AxsAnnotationItem *)item;
- (double)pointToSegmentDistance:(CGPoint)point a:(CGPoint)a b:(CGPoint)b;
- (AxsAnnotationItem *)itemAtPoint:(CGPoint)point;
- (BOOL)hitTestItem:(AxsAnnotationItem *)item atPoint:(CGPoint)point;
- (void)moveItem:(AxsAnnotationItem *)item byDelta:(CGPoint)delta;
- (void)updateFontSizeForItem:(AxsAnnotationItem *)item fontSize:(CGFloat)fontSize;
- (void)drawTextItem:(AxsAnnotationItem *)item inContext:(CGContextRef)ctx;
- (CGRect)rectFromPoints:(CGPoint)start end:(CGPoint)end;
- (CGRect)imageDisplayRect;
- (UIImage *)renderedImage;

@end
