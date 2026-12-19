#import "AxsAnnotationItem.h"

@implementation AxsAnnotationItem {
    BOOL _showBackground;
    BOOL _showBorder;
    BOOL _showShadow;
    NSInteger _type;
    UIColor *_color;
    CGFloat _lineWidth;
    NSMutableArray *_points;
    NSString *_text;
    CGFloat _fontSize;
    CGPoint _startPoint;
    CGPoint _endPoint;
}

- (instancetype)initWithType:(NSInteger)type startPoint:(CGPoint)startPoint endPoint:(CGPoint)endPoint color:(UIColor *)color lineWidth:(CGFloat)lineWidth {
    self = [super init];
    if (self) {
        _type = type;
        _startPoint = startPoint;
        _endPoint = endPoint;
        _color = color;
        _lineWidth = lineWidth;
        _fontSize = 50.0;
    }
    return self;
}

+ (instancetype)textItemWithText:(NSString *)text atPoint:(CGPoint)point color:(UIColor *)color fontSize:(CGFloat)fontSize showBackground:(BOOL)showBackground showBorder:(BOOL)showBorder showShadow:(BOOL)showShadow {
    AxsAnnotationItem *item = [[AxsAnnotationItem alloc] initWithType:6 startPoint:point endPoint:point color:color lineWidth:0.0];
    item.text = text ?: @"";
    if (fontSize <= 0.0) {
        fontSize = 50.0;
    }
    item.fontSize = fontSize;
    item.showBackground = showBackground;
    item.showBorder = showBorder;
    item.showShadow = showShadow;
    return item;
}

@end
