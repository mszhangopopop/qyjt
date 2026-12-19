#import <UIKit/UIKit.h>

@interface AxsColorPickerView : UIView

@property (nonatomic, copy) void (^colorSelected)(UIColor *color);
@property (nonatomic, copy) void (^lineWidthSelected)(CGFloat lineWidth);
@property (nonatomic, weak) UIColor *selectedColor;
@property (nonatomic, assign) CGFloat lineWidth;
@property (nonatomic, strong) NSArray *swatches;
@property (nonatomic, strong) NSArray *presetColors;
@property (nonatomic, strong) UILabel *widthLabel;
@property (nonatomic, strong) UISlider *widthSlider;
@property (nonatomic, strong) UILabel *widthValueLabel;

- (void)setupColors;
- (void)setupWidthSlider;
- (void)widthChanged:(UISlider *)slider;
- (void)updateWidthValueLabel;
- (void)swatchTapped:(UITapGestureRecognizer *)gesture;

@end
