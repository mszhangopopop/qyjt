#import "AxsColorPickerView.h"

@implementation AxsColorPickerView {
    void (^_colorSelected)(UIColor *color);
    void (^_lineWidthSelected)(CGFloat lineWidth);
    __weak UIColor *_selectedColor;
    CGFloat _lineWidth;
    NSArray *_swatches;
    NSArray *_presetColors;
    UILabel *_widthLabel;
    UISlider *_widthSlider;
    UILabel *_widthValueLabel;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        UIColor *background = [UIColor colorWithRed:0.16470588235294117 green:0.16470588235294117 blue:0.19607843137254902 alpha:1.0];
        self.backgroundColor = [background colorWithAlphaComponent:0.92];
        self.layer.cornerRadius = 12.0;
        self.clipsToBounds = YES;
        _presetColors = @[
            [UIColor colorWithRed:0.9215686274509803 green:0.30196078431372547 blue:0.23921568627450981 alpha:1.0],
            [UIColor yellowColor],
            [UIColor colorWithRed:0.1568627450980392 green:0.37254901960784315 blue:0.9568627450980393 alpha:1.0],
            [UIColor colorWithRed:0.39215686274509803 green:0.7686274509803922 blue:0.4 alpha:1.0],
            [UIColor whiteColor],
            [UIColor blackColor],
        ];
        _lineWidth = 4.0;
        [self setupColors];
        [self setupWidthSlider];
    }
    return self;
}

- (void)setupColors {
    for (UIView *swatch in _swatches) {
        [swatch removeFromSuperview];
    }
    NSMutableArray *swatches = [NSMutableArray arrayWithCapacity:_presetColors.count];
    CGFloat x = 12.0;
    for (NSUInteger i = 0; i < _presetColors.count; i++) {
        UIView *swatch = [[UIView alloc] initWithFrame:CGRectMake(x, 6.0, 26.0, 26.0)];
        swatch.backgroundColor = _presetColors[i];
        swatch.layer.cornerRadius = 13.0;
        swatch.layer.borderWidth = 2.0;
        swatch.layer.borderColor = [UIColor whiteColor].CGColor;
        swatch.tag = (NSInteger)i;
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(swatchTapped:)];
        [swatch addGestureRecognizer:tap];
        [self addSubview:swatch];
        [swatches addObject:swatch];
        x += 36.0;
    }
    _swatches = [swatches copy];
    _selectedColor = _presetColors[0];
    if (_swatches.count != 0) {
        UIView *first = _swatches[0];
        first.layer.borderColor = [UIColor whiteColor].CGColor;
        first.layer.borderWidth = 3.0;
    }
}

- (void)setupWidthSlider {
    _widthLabel = [[UILabel alloc] initWithFrame:CGRectMake(12.0, 38.0, 36.0, 24.0)];
    _widthLabel.text = @"粗细";
    _widthLabel.textColor = [UIColor whiteColor];
    _widthLabel.font = [UIFont systemFontOfSize:12.0];
    [self addSubview:_widthLabel];

    _widthValueLabel = [[UILabel alloc] initWithFrame:CGRectMake(184.0, 38.0, 34.0, 24.0)];
    _widthValueLabel.textColor = [UIColor whiteColor];
    _widthValueLabel.font = [UIFont monospacedDigitSystemFontOfSize:12.0 weight:UIFontWeightMedium];
    _widthValueLabel.textAlignment = NSTextAlignmentRight;
    [self addSubview:_widthValueLabel];

    _widthSlider = [[UISlider alloc] initWithFrame:CGRectMake(54.0, 38.0, 124.0, 24.0)];
    _widthSlider.minimumValue = 1.0;
    _widthSlider.maximumValue = 20.0;
    _widthSlider.value = (float)_lineWidth;
    _widthSlider.minimumTrackTintColor = [UIColor whiteColor];
    _widthSlider.maximumTrackTintColor = [[UIColor whiteColor] colorWithAlphaComponent:0.3];
    _widthSlider.thumbTintColor = [UIColor whiteColor];
    [_widthSlider addTarget:self action:@selector(widthChanged:) forControlEvents:UIControlEventValueChanged];
    [self addSubview:_widthSlider];

    CGRect frame = self.frame;
    self.frame = CGRectMake(frame.origin.x, frame.origin.y, 230.0, 80.0);
    [self updateWidthValueLabel];
}

- (void)widthChanged:(UISlider *)slider {
    _lineWidth = slider.value;
    [self updateWidthValueLabel];
    if (self.lineWidthSelected) {
        self.lineWidthSelected(_lineWidth);
    }
}

- (void)updateWidthValueLabel {
    _widthValueLabel.text = [NSString stringWithFormat:@"%.0f", _lineWidth];
}

- (void)setLineWidth:(CGFloat)lineWidth {
    _lineWidth = lineWidth;
    if (_widthSlider) {
        _widthSlider.value = (float)lineWidth;
    }
    [self updateWidthValueLabel];
}

- (void)setSelectedColor:(UIColor *)selectedColor {
    _selectedColor = selectedColor;
    if (!selectedColor) {
        return;
    }
    if (_swatches.count == 0) {
        return;
    }
    NSInteger matchedIndex = NSNotFound;
    for (NSUInteger i = 0; i < _presetColors.count; i++) {
        CGFloat r1 = 0, g1 = 0, b1 = 0, a1 = 0;
        CGFloat r2 = 0, g2 = 0, b2 = 0, a2 = 0;
        [_presetColors[i] getRed:&r1 green:&g1 blue:&b1 alpha:&a1];
        [selectedColor getRed:&r2 green:&g2 blue:&b2 alpha:&a2];
        if (fabs(r1 - r2) < 0.01 && fabs(g1 - g2) < 0.01 && fabs(b1 - b2) < 0.01) {
            matchedIndex = (NSInteger)i;
            break;
        }
    }
    for (NSUInteger i = 0; i < _swatches.count; i++) {
        UIView *swatch = _swatches[i];
        UIColor *border = (NSInteger)i == matchedIndex ? [UIColor whiteColor] : [[UIColor whiteColor] colorWithAlphaComponent:0.4];
        swatch.layer.borderColor = border.CGColor;
        swatch.layer.borderWidth = (NSInteger)i == matchedIndex ? 3.0 : 2.0;
    }
}

- (void)swatchTapped:(UITapGestureRecognizer *)gesture {
    NSInteger index = gesture.view.tag;
    if (index < 0) {
        return;
    }
    if (index >= (NSInteger)_presetColors.count) {
        return;
    }
    _selectedColor = _presetColors[index];
    for (NSUInteger i = 0; i < _swatches.count; i++) {
        UIView *swatch = _swatches[i];
        UIColor *border = (NSInteger)i == index ? [UIColor whiteColor] : [[UIColor whiteColor] colorWithAlphaComponent:0.4];
        swatch.layer.borderColor = border.CGColor;
        swatch.layer.borderWidth = (NSInteger)i == index ? 3.0 : 2.0;
    }
    if (self.colorSelected) {
        self.colorSelected(_selectedColor);
    }
}

@end
