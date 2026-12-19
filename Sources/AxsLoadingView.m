#import "AxsLoadingView.h"
#import <QuartzCore/QuartzCore.h>

@implementation AxsLoadingView {
    BOOL _animating;
    UILabel *_messageLabel;
    NSMutableArray *_dots;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupView];
    }
    return self;
}

- (instancetype)init {
    return [self initWithFrame:CGRectMake(0.0, 0.0, 200.0, 80.0)];
}

- (void)setupView {
    self.backgroundColor = [UIColor clearColor];
    self.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    _dots = [NSMutableArray array];
    CGFloat width = self.bounds.size.width;
    for (NSInteger i = 0; i < 3; i++) {
        UIView *dot = [[UIView alloc] initWithFrame:CGRectMake((width - 46.0) * 0.5 + i * 18.0, 20.0, 10.0, 10.0)];
        dot.backgroundColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
            CGFloat white = traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.85 : 0.35;
            return [UIColor colorWithWhite:white alpha:1.0];
        }];
        dot.layer.cornerRadius = 5.0;
        dot.layer.masksToBounds = YES;
        [self addSubview:dot];
        [_dots addObject:dot];
    }
    _messageLabel = [[UILabel alloc] initWithFrame:CGRectMake(10.0, 45.0, width - 20.0, 25.0)];
    _messageLabel.textAlignment = NSTextAlignmentCenter;
    _messageLabel.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightMedium];
    _messageLabel.textColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
        CGFloat white = traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.75 : 0.45;
        return [UIColor colorWithWhite:white alpha:1.0];
    }];
    _messageLabel.text = @"处理中...";
    [self addSubview:_messageLabel];
}

- (void)setMessage:(NSString *)message {
    self.messageLabel.text = message ?: @"处理中...";
}

- (void)startAnimating {
    if (self.isAnimating) {
        return;
    }
    self.animating = YES;
    for (NSUInteger i = 0; i < self.dots.count; i++) {
        [self addBounceAnimation:self.dots[i] delay:(CFTimeInterval)i * 0.15];
    }
}

- (void)stopAnimating {
    self.animating = NO;
    for (UIView *dot in self.dots) {
        [dot.layer removeAllAnimations];
    }
}

- (void)addBounceAnimation:(UIView *)view delay:(CFTimeInterval)delay {
    CAKeyframeAnimation *bounceY = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.y"];
    bounceY.values = @[@0, @-12, @0, @4, @0];
    bounceY.keyTimes = @[@0.0, @0.25, @0.5, @0.75, @1.0];
    bounceY.timingFunctions = @[
        [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut],
        [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn],
        [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut],
        [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn],
    ];
    bounceY.duration = 1.2;
    bounceY.beginTime = CACurrentMediaTime() + delay;
    bounceY.repeatCount = HUGE_VALF;
    bounceY.removedOnCompletion = NO;
    bounceY.fillMode = kCAFillModeForwards;

    CAKeyframeAnimation *bounceScale = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
    bounceScale.values = @[@1.0, @1.3, @1.0, @0.85, @1.0];
    bounceScale.keyTimes = @[@0.0, @0.25, @0.5, @0.75, @1.0];
    bounceScale.timingFunctions = @[
        [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut],
        [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn],
        [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut],
        [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn],
    ];
    bounceScale.duration = 1.2;
    bounceScale.beginTime = CACurrentMediaTime() + delay;
    bounceScale.repeatCount = HUGE_VALF;
    bounceScale.removedOnCompletion = NO;
    bounceScale.fillMode = kCAFillModeForwards;

    [view.layer addAnimation:bounceY forKey:@"dots.bounce.y"];
    [view.layer addAnimation:bounceScale forKey:@"dots.bounce.scale"];
}

@end
