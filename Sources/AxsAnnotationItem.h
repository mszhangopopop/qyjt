#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@interface AxsAnnotationItem : NSObject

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

- (instancetype)initWithType:(NSInteger)type startPoint:(CGPoint)startPoint endPoint:(CGPoint)endPoint color:(UIColor *)color lineWidth:(CGFloat)lineWidth;
+ (instancetype)textItemWithText:(NSString *)text atPoint:(CGPoint)point color:(UIColor *)color fontSize:(CGFloat)fontSize showBackground:(BOOL)showBackground showBorder:(BOOL)showBorder showShadow:(BOOL)showShadow;

@end
