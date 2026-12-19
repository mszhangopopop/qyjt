#import "AxsAnnotationViewController.h"
#import "AxsAnnotationCanvas.h"
#import "Snapper4Exports.h"
#import <Photos/Photos.h>

extern NSString *AxsGetPrefString(NSString *key, NSString *defaultValue);
extern double AxsGetPrefFloat(NSString *key, double defaultValue);
extern void AxsSetPrefString(NSString *key, NSString *value);
extern void AxsSetPrefFloat(NSString *key, double value);

@interface AxsAnnotationItem : NSObject
+ (instancetype)textItemWithText:(NSString *)text atPoint:(CGPoint)point color:(UIColor *)color fontSize:(CGFloat)fontSize showBackground:(BOOL)showBackground showBorder:(BOOL)showBorder showShadow:(BOOL)showShadow;
@property (nonatomic, assign) NSInteger type;
@property (nonatomic, strong) UIColor *color;
@property (nonatomic, assign) CGFloat lineWidth;
@property (nonatomic, assign) CGFloat fontSize;
@end

@interface AxsColorPickerView : UIView
@property (nonatomic, weak) UIColor *selectedColor;
@property (nonatomic, assign) CGFloat lineWidth;
@property (nonatomic, copy) void (^colorSelected)(UIColor *color);
@property (nonatomic, copy) void (^lineWidthSelected)(CGFloat lineWidth);
@end

@interface AxsTextInputWindow : UIWindow
+ (instancetype)inputWindowWithScene:(UIWindowScene *)scene;
- (void)presentWithCompletion:(void (^)(NSString *text))completion;
- (void)dismissInput;
@end

@implementation AxsAnnotationViewController

- (void)showAnnotationWindowWithImage:(UIImage *)image {
    if (!image) {
        return;
    }
    UIWindow *window = nil;
    UIWindowScene *scene = SSActiveWindowScene();
    if (scene) {
        window = [[UIWindow alloc] initWithWindowScene:scene];
    }
    if (!window) {
        window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    }
    window.frame = UIScreen.mainScreen.bounds;
    window.windowLevel = UIWindowLevelAlert + 1.0;
    window.backgroundColor = [UIColor blackColor];
    window.rootViewController = self;
    [window makeKeyAndVisible];
    self.annoWindow = window;
    self.imageView.image = image;
    self.canvas.sourceImage = image;
    self.colorPicker.selectedColor = self.canvas.strokeColor;
    self.colorPicker.lineWidth = self.canvas.lineWidth;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    [self setupViews];
    [self setupToolbar];
    [self setupAboutButton];
}

- (void)setupViews {
    self.imageView = [[UIImageView alloc] init];
    self.imageView.contentMode = UIViewContentModeScaleAspectFit;
    self.imageView.backgroundColor = [UIColor blackColor];
    [self.view addSubview:self.imageView];

    self.canvas = [[AxsAnnotationCanvas alloc] initWithFrame:self.view.bounds];

    NSString *hexString = AxsGetPrefString(kPrefAnnotationColorHex, nil);
    UIColor *color = nil;
    if (hexString.length >= 6) {
        unsigned int hexValue = 0;
        NSScanner *scanner = [NSScanner scannerWithString:hexString];
        [scanner scanHexInt:&hexValue];
        color = [UIColor colorWithRed:(double)((hexValue >> 16) & 0xff) / 255.0
                                green:(double)((hexValue >> 8) & 0xff) / 255.0
                                 blue:(double)(hexValue & 0xff) / 255.0
                                alpha:1.0];
    }
    if (color == nil) {
        color = [UIColor colorWithRed:0.9215686274509803 green:0.30196078431372547 blue:0.23921568627450981 alpha:1.0];
    }
    self.canvas.strokeColor = color;
    self.canvas.lineWidth = AxsGetPrefFloat(kPrefAnnotationLineWidth, 4.0);
    self.canvas.drawMode = 0;

    __weak typeof(self) weakSelf = self;
    self.canvas.onTextTap = ^(CGPoint point) {
        [weakSelf showTextInputAtPoint:point];
    };
    self.canvas.onTextSelect = ^(AxsAnnotationItem *item) {
        [weakSelf showFontSliderForItem:item];
    };
    self.canvas.onItemSelect = ^(AxsAnnotationItem *item) {
        [weakSelf selectAnnotationItem:item];
    };
    [self.view addSubview:self.canvas];

    self.colorPicker = [[AxsColorPickerView alloc] initWithFrame:CGRectZero];
    self.colorPickerVisible = NO;
    self.colorPicker.lineWidth = self.canvas.lineWidth;
    self.colorPicker.colorSelected = ^(UIColor *selectedColor) {
        weakSelf.canvas.strokeColor = selectedColor;
        if (weakSelf.selectedItem) {
            weakSelf.selectedItem.color = selectedColor;
            [weakSelf.canvas setNeedsDisplay];
        }
        NSString *hex;
        if (!selectedColor) {
            hex = @"EB4D3D";
        } else {
            CGFloat red = 0;
            CGFloat green = 0;
            CGFloat blue = 0;
            CGFloat alpha = 0;
            [selectedColor getRed:&red green:&green blue:&blue alpha:&alpha];
            hex = [NSString stringWithFormat:@"%02X%02X%02X",
                   (int)(red * 255.0 + 0.5), (int)(green * 255.0 + 0.5), (int)(blue * 255.0 + 0.5)];
        }
        AxsSetPrefString(kPrefAnnotationColorHex, hex);
        [weakSelf updateModeButtons];
    };
    self.colorPicker.lineWidthSelected = ^(CGFloat lineWidth) {
        weakSelf.canvas.lineWidth = lineWidth;
        if (weakSelf.selectedItem && [weakSelf itemSupportsLineWidth:weakSelf.selectedItem]) {
            weakSelf.selectedItem.lineWidth = lineWidth;
            [weakSelf.canvas setNeedsDisplay];
        }
        AxsSetPrefFloat(kPrefAnnotationLineWidth, lineWidth);
    };
    [self.view addSubview:self.colorPicker];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGRect bounds = self.view.bounds;
    self.imageView.frame = bounds;
    self.canvas.frame = bounds;
    CGFloat toolbarWidth = bounds.size.width - 24.0;
    CGFloat toolbarX = MIN(self.toolbarOffset.x + 12.0, bounds.size.width - toolbarWidth - 8.0);
    if (toolbarX <= 8.0) {
        toolbarX = 8.0;
    }
    CGFloat toolbarY = MIN((bounds.size.height - 104.0 - 32.0 - [self safeBottom]) + self.toolbarOffset.y,
                           (bounds.size.height - 104.0 - [self safeBottom]) - 8.0);
    if (toolbarY <= [self safeTop] + 20.0) {
        toolbarY = [self safeTop] + 20.0;
    }
    self.toolbar.frame = CGRectMake(toolbarX, toolbarY, toolbarWidth, 104.0);
    self.colorPicker.frame = CGRectMake(toolbarX + (toolbarWidth - self.colorPicker.bounds.size.width) * 0.5,
                                        toolbarY - self.colorPicker.bounds.size.height - 8.0,
                                        self.colorPicker.bounds.size.width,
                                        self.colorPicker.bounds.size.height);
    self.colorPicker.hidden = !self.colorPickerVisible;
    self.aboutBtn.frame = CGRectMake(14.0, [self safeTop] + 10.0, 26.0, 26.0);
    if (self.aboutOverlay) {
        self.aboutOverlay.frame = bounds;
    }
    [self layoutButtons];
    [self.view bringSubviewToFront:self.aboutBtn];
}

- (CGFloat)safeTop {
    return self.view.safeAreaInsets.top;
}

- (CGFloat)safeBottom {
    return self.view.safeAreaInsets.bottom;
}

- (void)setupAboutButton {
    self.aboutBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:18.0 weight:UIImageSymbolWeightMedium];
    [self.aboutBtn setImage:[UIImage systemImageNamed:@"info.circle.fill" withConfiguration:config] forState:UIControlStateNormal];
    self.aboutBtn.tintColor = [[UIColor whiteColor] colorWithAlphaComponent:0.55];
    [self.aboutBtn addTarget:self action:@selector(showAboutPanel) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.aboutBtn];
}

- (void)showAboutPanel {
    if (self.aboutOverlay) {
        [self hideAboutPanel];
        return;
    }
    CGRect bounds = self.view.bounds;
    _aboutOverlay = [[UIView alloc] initWithFrame:bounds];
    _aboutOverlay.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.5];
    [_aboutOverlay addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(hideAboutPanel)]];
    [self.view addSubview:_aboutOverlay];

    CGFloat panelWidth = bounds.size.width - 48.0;
    _aboutPanel = [[UIView alloc] init];
    _aboutPanel.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.92];
    _aboutPanel.layer.cornerRadius = 16.0;
    _aboutPanel.clipsToBounds = YES;
    _aboutPanel.frame = CGRectMake((bounds.size.width - panelWidth) * 0.5, (bounds.size.height - 420.0) * 0.5, panelWidth, 420.0);
    [_aboutOverlay addSubview:_aboutPanel];

    UIScrollView *scrollView = [[UIScrollView alloc] initWithFrame:_aboutPanel.bounds];
    scrollView.showsVerticalScrollIndicator = NO;
    [_aboutPanel addSubview:scrollView];

    CGFloat contentWidth = panelWidth - 40.0;
    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 24.0, contentWidth, 28.0)];
    titleLabel.text = @"关于我们";
    titleLabel.textColor = [UIColor whiteColor];
    titleLabel.font = [UIFont boldSystemFontOfSize:22.0];
    titleLabel.textAlignment = NSTextAlignmentCenter;
    [scrollView addSubview:titleLabel];

    UIView *separator = [[UIView alloc] initWithFrame:CGRectMake(20.0, 64.0, contentWidth, 1.0)];
    separator.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.2];
    [scrollView addSubview:separator];

    NSArray *links = @[@"Sileo 越狱源", @"TG 分享频道"];
    CGFloat contentHeight;
    if (links.count < 1) {
        contentHeight = 96.0;
    } else {
        CGFloat y = 80.0;
        for (NSInteger i = 0; i < (NSInteger)links.count; i++) {
            UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
            button.frame = CGRectMake(20.0, y, contentWidth, 36.0);
            [button setTitle:links[i] forState:UIControlStateNormal];
            button.titleLabel.font = [UIFont systemFontOfSize:14.0];
            button.tintColor = [UIColor colorWithRed:0.1568627450980392 green:0.37254901960784315 blue:0.9568627450980393 alpha:1.0];
            button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
            button.tag = i;
            [button addTarget:self action:@selector(openLink:) forControlEvents:UIControlEventTouchUpInside];
            [scrollView addSubview:button];
            y += 42.0;
        }
        contentHeight = y + 16.0;
    }
    scrollView.contentSize = CGSizeMake(panelWidth, contentHeight);
    _aboutPanel.alpha = 0;
    _aboutPanel.transform = CGAffineTransformMakeScale(0.9, 0.9);
    [UIView animateWithDuration:0.25 animations:^{
        self->_aboutPanel.alpha = 1.0;
        self->_aboutPanel.transform = CGAffineTransformIdentity;
    }];
}

- (void)hideAboutPanel {
    [UIView animateWithDuration:0.2 animations:^{
        self->_aboutPanel.alpha = 0;
        self->_aboutOverlay.alpha = 0;
    } completion:^(BOOL finished) {
        [self->_aboutPanel removeFromSuperview];
        self->_aboutPanel = nil;
        [self->_aboutOverlay removeFromSuperview];
        self->_aboutOverlay = nil;
    }];
}

- (void)setupToolbar {
    self.toolbar = [[UIView alloc] init];
    UIColor *background = [UIColor colorWithRed:0.16470588235294117 green:0.16470588235294117 blue:0.19607843137254902 alpha:1.0];
    self.toolbar.backgroundColor = [background colorWithAlphaComponent:0.9];
    self.toolbar.layer.cornerRadius = 20.0;
    self.toolbar.clipsToBounds = YES;
    [self.view addSubview:self.toolbar];

    self.arrowBtn = [self btn:@"arrow.up.right" sel:@selector(setArrowMode)];
    self.freeDrawBtn = [self btn:@"scribble.variable" sel:@selector(setFreeDrawMode)];
    self.textBtn = [self btn:@"textformat" sel:@selector(setTextMode)];
    self.rectBtn = [self btn:@"rectangle" sel:@selector(setRectMode)];
    self.ellipseBtn = [self btn:@"circle" sel:@selector(setEllipseMode)];
    self.highlightBtn = [self btn:@"highlighter" sel:@selector(setHighlightMode)];
    self.mosaicBtn = [self btn:@"square.grid.3x3.fill" sel:@selector(setMosaicMode)];
    self.colorBtn = [self btn:@"paintpalette" sel:@selector(toggleColorPicker)];
    self.undoBtn = [self btn:@"arrow.uturn.backward" sel:@selector(undoAction)];
    self.clearAllBtn = [self btn:@"trash" sel:@selector(clearAllAction)];
    self.saveBtn = [self btn:@"square.and.arrow.down" sel:@selector(saveToAlbum)];
    self.clipboardBtn = [self btn:@"doc.on.doc" sel:@selector(copyToClipboard)];
    self.cancelBtn = [self btn:@"xmark" sel:@selector(cancelAction)];
    self.cancelBtn.tintColor = [UIColor systemRedColor];
    [self updateModeButtons];

    self.toolbarLongPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleToolbarLongPress:)];
    self.toolbarLongPress.minimumPressDuration = 0.3;
    self.toolbarLongPress.delegate = self;
    [self.toolbar addGestureRecognizer:self.toolbarLongPress];
}

- (UIButton *)btn:(NSString *)name sel:(SEL)sel {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:18.0 weight:UIImageSymbolWeightMedium];
    [button setImage:[UIImage systemImageNamed:name withConfiguration:config] forState:UIControlStateNormal];
    button.tintColor = [UIColor whiteColor];
    [button addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
    [self.toolbar addSubview:button];
    return button;
}

- (void)layoutButtons {
    CGFloat width = self.toolbar.bounds.size.width;
    NSArray *firstRow = @[self.arrowBtn, self.freeDrawBtn, self.textBtn, self.rectBtn, self.ellipseBtn, self.highlightBtn, self.mosaicBtn];
    NSArray *secondRow = @[self.colorBtn, self.undoBtn, self.clearAllBtn, self.saveBtn, self.clipboardBtn, self.cancelBtn];
    [self layoutRow:firstRow centerY:24.0 width:width];
    [self layoutRow:secondRow centerY:80.0 width:width];
}

- (void)layoutRow:(NSArray *)buttons centerY:(CGFloat)centerY width:(CGFloat)width {
    NSInteger count = (NSInteger)buttons.count;
    if (count > 0) {
        double spacing = ((width - 48.0) - (double)count * 36.0) / (double)(count - 1);
        double step = 36.0;
        if (spacing >= 0.0) {
            step = spacing + 36.0;
        }
        for (NSInteger i = 0; i < count; i++) {
            UIButton *button = buttons[i];
            button.frame = CGRectMake(step * (double)i + 24.0, centerY - 18.0, 36.0, 36.0);
        }
    }
}

- (void)handleToolbarLongPress:(UILongPressGestureRecognizer *)gesture {
    CGPoint point = [gesture locationInView:self.view];
    if (gesture.state == UIGestureRecognizerStateChanged) {
        self.toolbarOffset = CGPointMake(self.toolbarDragStartOffset.x + (point.x - self.toolbarDragStartPoint.x),
                                         self.toolbarDragStartOffset.y + (point.y - self.toolbarDragStartPoint.y));
        [self applyToolbarFrameWithOffset];
    } else if (gesture.state == UIGestureRecognizerStateBegan) {
        self.toolbarDragStartOffset = self.toolbarOffset;
        self.toolbarDragStartPoint = point;
    }
}

- (void)applyToolbarFrameWithOffset {
    CGRect bounds = self.view.bounds;
    CGFloat toolbarWidth = bounds.size.width - 24.0;
    CGFloat toolbarX = MIN(self.toolbarOffset.x + 12.0, bounds.size.width - toolbarWidth - 8.0);
    if (toolbarX <= 8.0) {
        toolbarX = 8.0;
    }
    CGFloat toolbarY = MIN((bounds.size.height - 104.0 - 32.0 - [self safeBottom]) + self.toolbarOffset.y,
                           (bounds.size.height - 104.0 - [self safeBottom]) - 8.0);
    if (toolbarY <= [self safeTop] + 20.0) {
        toolbarY = [self safeTop] + 20.0;
    }
    self.toolbar.frame = CGRectMake(toolbarX, toolbarY, toolbarWidth, 104.0);
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    if (gestureRecognizer == self.toolbarLongPress) {
        CGPoint point = [touch locationInView:self.toolbar];
        for (UIView *subview in self.toolbar.subviews) {
            if ([subview isKindOfClass:[UIButton class]] && CGRectContainsPoint(subview.frame, point)) {
                return NO;
            }
        }
    }
    return YES;
}

- (void)updateModeButtons {
    UIColor *activeColor = self.canvas.strokeColor;
    UIColor *inactiveColor = [[UIColor whiteColor] colorWithAlphaComponent:0.4];
    self.colorBtn.layer.borderWidth = 0;
    self.colorBtn.tintColor = self.canvas.strokeColor;
    self.arrowBtn.tintColor = self.canvas.drawMode == 0 ? activeColor : inactiveColor;
    self.freeDrawBtn.tintColor = self.canvas.drawMode == 3 ? activeColor : inactiveColor;
    self.rectBtn.tintColor = (self.canvas.drawMode == 1 || self.canvas.drawMode == 2) ? activeColor : inactiveColor;
    self.ellipseBtn.tintColor = (self.canvas.drawMode == 4 || self.canvas.drawMode == 5) ? activeColor : inactiveColor;
    self.highlightBtn.tintColor = (self.canvas.drawMode == 7 || self.canvas.drawMode == 9) ? activeColor : inactiveColor;
    self.mosaicBtn.tintColor = self.canvas.drawMode == 8 ? activeColor : inactiveColor;
    self.textBtn.tintColor = self.canvas.drawMode == 6 ? activeColor : inactiveColor;
}

- (void)toggleColorPicker {
    _colorPickerVisible = !_colorPickerVisible;
    [UIView animateWithDuration:0.25 animations:^{
        self->_colorPicker.hidden = !self->_colorPickerVisible;
    }];
    [self updateModeButtons];
}

- (void)hidePicker {
    if (self.colorPickerVisible) {
        self.colorPickerVisible = NO;
        self.colorPicker.hidden = YES;
    }
    self.selectedItem = nil;
    [self hideFontSlider];
    [self hideMosaicSlider];
}

- (BOOL)itemSupportsLineWidth:(AxsAnnotationItem *)item {
    switch (item.type) {
        case 0:
        case 1:
        case 3:
        case 4:
        case 8:
            return YES;
        default:
            return NO;
    }
}

- (void)selectAnnotationItem:(AxsAnnotationItem *)item {
    if (!item) {
        return;
    }
    self.selectedItem = item;
    self.colorPicker.selectedColor = item.color;
    if ([self itemSupportsLineWidth:item]) {
        self.colorPicker.lineWidth = item.lineWidth;
    } else {
        self.colorPicker.lineWidth = self.canvas.lineWidth;
    }
    self.colorPickerVisible = YES;
    self.colorPicker.hidden = NO;
    [self.view bringSubviewToFront:self.colorPicker];
    [self updateModeButtons];
}

- (void)setArrowMode {
    self.canvas.drawMode = 0;
    [self updateModeButtons];
    [self hidePicker];
}

- (void)setFreeDrawMode {
    self.canvas.drawMode = 3;
    [self updateModeButtons];
    [self hidePicker];
}

- (void)setRectMode {
    NSInteger mode = self.canvas.drawMode;
    if (mode != 1) {
        self.canvas.drawMode = 1;
    } else {
        self.canvas.drawMode = 2;
    }
    self.rectFilled = (mode == 1);
    [self updateRectIcon];
    [self updateModeButtons];
    [self hidePicker];
}

- (void)setEllipseMode {
    NSInteger mode = self.canvas.drawMode;
    if (mode != 4) {
        self.canvas.drawMode = 4;
    } else {
        self.canvas.drawMode = 5;
    }
    self.ellipseFilled = (mode == 4);
    [self updateEllipseIcon];
    [self updateModeButtons];
    [self hidePicker];
}

- (void)setHighlightMode {
    self.canvas.drawMode = (self.canvas.drawMode == 7) ? 9 : 7;
    [self updateHighlightIcon];
    [self updateModeButtons];
    [self hidePicker];
}

- (void)updateHighlightIcon {
    NSString *name = self.canvas.drawMode == 9 ? @"paintbrush.fill" : @"highlighter";
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:18.0 weight:UIImageSymbolWeightMedium];
    [self.highlightBtn setImage:[UIImage systemImageNamed:name withConfiguration:config] forState:UIControlStateNormal];
}

- (void)setMosaicMode {
    self.canvas.drawMode = 8;
    [self updateModeButtons];
    [self hidePicker];
    [self showMosaicSlider];
}

- (void)updateRectIcon {
    NSString *name = self.rectFilled ? @"rectangle.fill" : @"rectangle";
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:18.0 weight:UIImageSymbolWeightMedium];
    [self.rectBtn setImage:[UIImage systemImageNamed:name withConfiguration:config] forState:UIControlStateNormal];
}

- (void)updateEllipseIcon {
    NSString *name = self.ellipseFilled ? @"circle.fill" : @"circle";
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:18.0 weight:UIImageSymbolWeightMedium];
    [self.ellipseBtn setImage:[UIImage systemImageNamed:name withConfiguration:config] forState:UIControlStateNormal];
}

- (void)setTextMode {
    self.canvas.drawMode = 6;
    [self updateModeButtons];
    [self hidePicker];
    [self toast:@"点击图片位置输入文字"];
}

- (void)showTextInputAtPoint:(CGPoint)point {
    if (self.textInputWindow) {
        [self.textInputWindow dismissInput];
        self.textInputWindow = nil;
    }
    [self hideFontSlider];
    self.textAnchorPoint = point;
    self.textInputWindow = [AxsTextInputWindow inputWindowWithScene:self.annoWindow.windowScene];
    __weak typeof(self) weakSelf = self;
    [self.textInputWindow presentWithCompletion:^(NSString *text) {
        [weakSelf handleTextInputResult:text];
    }];
}

- (void)handleTextInputResult:(NSString *)text {
    self.textInputWindow = nil;
    if (text.length != 0) {
        AxsAnnotationItem *item = [AxsAnnotationItem textItemWithText:text atPoint:self.textAnchorPoint color:self.canvas.strokeColor fontSize:50.0 showBackground:NO showBorder:YES showShadow:YES];
        [self.canvas.items addObject:item];
        [self.canvas setNeedsDisplay];
        [self toast:@"已添加文字，继续点击或切换工具"];
    }
}

- (void)showFontSliderForItem:(AxsAnnotationItem *)item {
    if (!item) {
        return;
    }
    self.editingTextItem = item;
    if (!self.fontSliderPanel) {
        [self buildFontSliderPanel];
    }
    [self.fontSlider setValue:(float)item.fontSize animated:NO];
    self.fontSliderValueLabel.text = [NSString stringWithFormat:@"%.0f", item.fontSize];
    self.fontSliderPanel.hidden = NO;
    [self.view bringSubviewToFront:self.fontSliderPanel];
    [self.view bringSubviewToFront:self.aboutBtn];
}

- (void)buildSliderPanel:(UIView *__strong *)panel slider:(UISlider *__strong *)slider valueLabel:(UILabel *__strong *)valueLabel min:(double)min max:(double)max action:(SEL)action {
    CGFloat panelWidth = self.view.bounds.size.width - 96.0;
    UIView *panelView = [[UIView alloc] initWithFrame:CGRectMake((self.view.bounds.size.width - panelWidth) * 0.5, 90.0, panelWidth, 44.0)];
    UIColor *background = [UIColor colorWithRed:0.16470588235294117 green:0.16470588235294117 blue:0.19607843137254902 alpha:1.0];
    panelView.backgroundColor = [background colorWithAlphaComponent:0.95];
    panelView.layer.cornerRadius = 14.0;
    panelView.clipsToBounds = YES;
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(16.0, 12.0, 48.0, 20.0)];
    label.textColor = [UIColor whiteColor];
    label.font = [UIFont boldSystemFontOfSize:16.0];
    [panelView addSubview:label];
    UISlider *sliderView = [[UISlider alloc] initWithFrame:CGRectMake(70.0, 12.0, panelWidth - 86.0, 20.0)];
    sliderView.minimumValue = (float)min;
    sliderView.maximumValue = (float)max;
    sliderView.continuous = YES;
    sliderView.tintColor = [UIColor colorWithRed:0.1568627450980392 green:0.37254901960784315 blue:0.9568627450980393 alpha:1.0];
    [sliderView addTarget:self action:action forControlEvents:UIControlEventValueChanged];
    [panelView addSubview:sliderView];
    [self.view addSubview:panelView];
    panelView.hidden = YES;
    if (panel) {
        *panel = panelView;
    }
    if (slider) {
        *slider = sliderView;
    }
    if (valueLabel) {
        *valueLabel = label;
    }
}

- (void)buildFontSliderPanel {
    [self buildSliderPanel:&_fontSliderPanel slider:&_fontSlider valueLabel:&_fontSliderValueLabel min:8.0 max:120.0 action:@selector(fontSliderChanged:)];
}

- (void)fontSliderChanged:(UISlider *)sender {
    self.fontSliderValueLabel.text = [NSString stringWithFormat:@"%.0f", (double)sender.value];
    [self.canvas updateFontSizeForItem:self.editingTextItem fontSize:(double)sender.value];
}

- (void)hideFontSlider {
    self.fontSliderPanel.hidden = YES;
    self.editingTextItem = nil;
}

- (void)showMosaicSlider {
    if (!self.mosaicSliderPanel) {
        [self buildMosaicSliderPanel];
    }
    [self.mosaicSlider setValue:(float)self.canvas.mosaicWidth animated:NO];
    self.mosaicSliderValueLabel.text = [NSString stringWithFormat:@"%.0f", self.canvas.mosaicWidth];
    self.mosaicSliderPanel.hidden = NO;
    [self.view bringSubviewToFront:self.mosaicSliderPanel];
    [self.view bringSubviewToFront:self.aboutBtn];
}

- (void)buildMosaicSliderPanel {
    [self buildSliderPanel:&_mosaicSliderPanel slider:&_mosaicSlider valueLabel:&_mosaicSliderValueLabel min:8.0 max:60.0 action:@selector(mosaicSliderChanged:)];
}

- (void)mosaicSliderChanged:(UISlider *)sender {
    self.mosaicSliderValueLabel.text = [NSString stringWithFormat:@"%.0f", (double)sender.value];
    self.canvas.mosaicWidth = (double)sender.value;
    [self.canvas setNeedsDisplay];
}

- (void)hideMosaicSlider {
    self.mosaicSliderPanel.hidden = YES;
}

- (void)undoAction {
    [self.canvas undo];
    if (self.selectedItem && ![self.canvas.items containsObject:self.selectedItem]) {
        [self hidePicker];
    }
}

- (void)clearAllAction {
    [self.canvas clearAll];
    [self hidePicker];
    [self toast:@"已清除全部标注"];
}

- (void)saveToAlbum {
    UIImage *image = self.canvas.renderedImage;
    if (!image) {
        [self toast:@"无内容可保存"];
        return;
    }
    if (![PHPhotoLibrary class]) {
        UIImageWriteToSavedPhotosAlbum(image, self, @selector(img:err:ctx:), NULL);
        return;
    }
    [PHPhotoLibrary requestAuthorization:^(PHAuthorizationStatus status) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (status == PHAuthorizationStatusAuthorized || status == PHAuthorizationStatusLimited) {
                [[PHPhotoLibrary sharedPhotoLibrary] performChanges:^{
                    [PHAssetChangeRequest creationRequestForAssetFromImage:image];
                } completionHandler:^(BOOL success, NSError *error) {
                    dispatch_async(dispatch_get_main_queue(), ^{
                        if (success) {
                            [self toast:@"已保存到相册"];
                            [self hapticTap];
                            [self cancelAction];
                        } else {
                            UIImageWriteToSavedPhotosAlbum(image, self, @selector(img:err:ctx:), NULL);
                        }
                    });
                }];
            } else {
                [self toast:@"无相册权限"];
            }
        });
    }];
}

- (void)img:(UIImage *)image err:(NSError *)error ctx:(void *)context {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!error) {
            [self toast:@"已保存到相册"];
            [self hapticTap];
            [self cancelAction];
        } else {
            [self toast:@"保存失败"];
        }
    });
}

- (void)copyToClipboard {
    UIImage *image = self.canvas.renderedImage;
    if (!image) {
        [self toast:@"无内容可复制"];
        return;
    }
    UIPasteboard.generalPasteboard.image = image;
    [self hapticTap];
    [self toast:@"已复制到剪贴板"];
    [self cancelAction];
}

- (void)cancelAction {
    if (self.textInputWindow) {
        [self.textInputWindow dismissInput];
        self.textInputWindow = nil;
    }
    self.annoWindow.hidden = YES;
    self.annoWindow.rootViewController = nil;
    self.annoWindow = nil;
}

- (void)hapticTap {
    UIImpactFeedbackGenerator *generator = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [generator prepare];
    [generator impactOccurred];
}

- (void)toast:(NSString *)text {
    if (_toastLabel) {
        [_toastLabel removeFromSuperview];
        _toastLabel = nil;
    }
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.textColor = [UIColor whiteColor];
    label.textAlignment = NSTextAlignmentCenter;
    label.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightMedium];
    label.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.75];
    label.layer.cornerRadius = 10.0;
    label.clipsToBounds = YES;
    CGSize size = [text sizeWithAttributes:@{NSFontAttributeName: label.font}];
    label.frame = CGRectMake(0, 0, size.width + 40.0, size.height + 20.0);
    label.center = CGPointMake(CGRectGetWidth(self.view.bounds) * 0.5, CGRectGetHeight(self.view.bounds) * 0.35);
    [self.view addSubview:label];
    _toastLabel = label;
    label.alpha = 0;
    [UIView animateWithDuration:0.2 animations:^{
        label.alpha = 1.0;
    } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.3 delay:1.2 options:0 animations:^{
            label.alpha = 0;
        } completion:^(BOOL finished) {
            [label removeFromSuperview];
            if (self->_toastLabel == label) {
                self->_toastLabel = nil;
            }
        }];
    }];
}

- (void)openURL:(NSURL *)url fallback:(NSURL *)fallback {
    UIApplication *application = UIApplication.sharedApplication;
    if (!url) {
        if (fallback) {
            [application openURL:fallback options:@{} completionHandler:nil];
        }
        return;
    }
    [application openURL:url options:@{} completionHandler:^(BOOL success) {
        if (!success && fallback) {
            [application openURL:fallback options:@{} completionHandler:nil];
        }
    }];
}

- (void)openLink:(UIButton *)sender {
    switch (sender.tag) {
        case 0: {
            NSString *encoded = [@"https://iosdumpzzz.github.io/iosdump.repo" stringByAddingPercentEncodingWithAllowedCharacters:NSCharacterSet.URLQueryAllowedCharacterSet];
            NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"sileo://source/%@", encoded]];
            if (!url) {
                url = [NSURL URLWithString:[NSString stringWithFormat:@"sileo://add-source?source=%@", encoded]];
            }
            [self openURL:url fallback:[NSURL URLWithString:@"https://iosdumpzzz.github.io/iosdump.repo"]];
            break;
        }
        case 1:
            [self openURL:[NSURL URLWithString:@"tg://resolve?domain=iosdumpzzz"]
                 fallback:[NSURL URLWithString:@"https://t.me/iosdumpzzz"]];
            break;
        default:
            break;
    }
    [self hideAboutPanel];
}

@end
