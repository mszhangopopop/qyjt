#import "AxsLongScreenshotWindow.h"
#import "Snapper4Exports.h"
#import <math.h>

@implementation AxsLongScreenshotWindow

- (instancetype)init
{
    UIWindowScene *scene = SSActiveWindowScene();
    if (scene) {
        self = [super initWithWindowScene:scene];
    } else {
        self = [super initWithFrame:[UIScreen mainScreen].bounds];
    }
    if (self) {
        self.windowLevel = UIWindowLevelStatusBar + 1.0;
        self.backgroundColor = [UIColor clearColor];
        self.userInteractionEnabled = YES;
        UIViewController *rootController = [[UIViewController alloc] init];
        rootController.view.backgroundColor = [UIColor clearColor];
        rootController.view.userInteractionEnabled = YES;
        self.rootViewController = rootController;
        [self setupUI];
        self.hidden = NO;
    }
    return self;
}

- (BOOL)canBecomeKeyWindow
{
    return NO;
}

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event
{
    CGPoint panelPoint = [self.panelView convertPoint:point fromView:self];
    return [self.panelView pointInside:panelPoint withEvent:event];
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event
{
    if (![self pointInside:point withEvent:event]) {
        return nil;
    }
    return [super hitTest:point withEvent:event];
}

- (void)setupUI
{
    UIView *rootView = self.rootViewController.view;
    UIEdgeInsets safeAreaInsets = [UIApplication sharedApplication].keyWindow.safeAreaInsets;
    CGFloat topInset = safeAreaInsets.top > 0 ? safeAreaInsets.top + 6.0 : 50.0;
    CGFloat trailingInset = safeAreaInsets.right > 0 ? safeAreaInsets.right + 8.0 : 10.0;

    self.panelView = [[UIView alloc] init];
    self.panelView.translatesAutoresizingMaskIntoConstraints = NO;
    self.panelView.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.85];
    self.panelView.layer.cornerRadius = 10.0;
    self.panelView.layer.masksToBounds = YES;
    [rootView addSubview:self.panelView];

    self.previewViewportW = 120.0;
    self.previewViewportH = 200.0;
    self.thumbWidth = 108.0;

    self.previewImageView = [[UIImageView alloc] init];
    self.previewImageView.translatesAutoresizingMaskIntoConstraints = NO;
    self.previewImageView.contentMode = UIViewContentModeScaleToFill;
    self.previewImageView.backgroundColor = [UIColor colorWithWhite:0.08 alpha:1.0];
    self.previewImageView.clipsToBounds = YES;
    [self.panelView addSubview:self.previewImageView];

    self.closeButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.closeButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.closeButton.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.55];
    self.closeButton.layer.cornerRadius = 10.0;
    [self.closeButton setTitle:@"✕" forState:UIControlStateNormal];
    [self.closeButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.closeButton.titleLabel.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightBold];
    [self.closeButton addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    self.closeButton.hidden = YES;
    [self.panelView addSubview:self.closeButton];

    self.actionBar = [[UIView alloc] init];
    self.actionBar.translatesAutoresizingMaskIntoConstraints = NO;
    self.actionBar.backgroundColor = [UIColor clearColor];
    [self.panelView addSubview:self.actionBar];

    self.progressView = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleBar];
    self.progressView.translatesAutoresizingMaskIntoConstraints = NO;
    self.progressView.progressTintColor = [UIColor colorWithRed:0.2 green:0.6 blue:1.0 alpha:1.0];
    self.progressView.trackTintColor = [UIColor colorWithWhite:0.2 alpha:1.0];
    self.progressView.hidden = YES;
    [self.actionBar addSubview:self.progressView];

    self.primaryButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.primaryButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.primaryButton.backgroundColor = [UIColor colorWithRed:1.0 green:0.3 blue:0.3 alpha:1.0];
    self.primaryButton.layer.cornerRadius = 6.0;
    self.primaryButton.titleLabel.font = [UIFont systemFontOfSize:9.0 weight:UIFontWeightSemibold];
    self.primaryButton.titleLabel.adjustsFontSizeToFitWidth = YES;
    self.primaryButton.titleLabel.minimumScaleFactor = 0.7;
    self.primaryButton.contentEdgeInsets = UIEdgeInsetsZero;
    [self.primaryButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.primaryButton addTarget:self action:@selector(primaryTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.actionBar addSubview:self.primaryButton];

    self.secondaryButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.secondaryButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.secondaryButton.backgroundColor = [UIColor colorWithRed:0.2 green:0.6 blue:1.0 alpha:1.0];
    self.secondaryButton.layer.cornerRadius = 6.0;
    self.secondaryButton.titleLabel.font = [UIFont systemFontOfSize:9.0 weight:UIFontWeightSemibold];
    self.secondaryButton.titleLabel.adjustsFontSizeToFitWidth = YES;
    self.secondaryButton.titleLabel.minimumScaleFactor = 0.7;
    self.secondaryButton.contentEdgeInsets = UIEdgeInsetsZero;
    [self.secondaryButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.secondaryButton addTarget:self action:@selector(secondaryTapped) forControlEvents:UIControlEventTouchUpInside];
    self.secondaryButton.hidden = YES;
    [self.actionBar addSubview:self.secondaryButton];

    self.primaryLeadingConstraint = [self.primaryButton.leadingAnchor constraintEqualToAnchor:self.actionBar.leadingAnchor constant:8.0];
    self.primaryCenterXConstraint = [self.primaryButton.centerXAnchor constraintEqualToAnchor:self.actionBar.centerXAnchor];
    NSArray<NSLayoutConstraint *> *constraints = @[
        [self.panelView.topAnchor constraintEqualToAnchor:rootView.topAnchor constant:topInset],
        [self.panelView.trailingAnchor constraintEqualToAnchor:rootView.trailingAnchor constant:-trailingInset],
        [self.panelView.widthAnchor constraintEqualToConstant:120.0],
        [self.panelView.heightAnchor constraintEqualToConstant:236.0],
        [self.previewImageView.topAnchor constraintEqualToAnchor:self.panelView.topAnchor],
        [self.previewImageView.leadingAnchor constraintEqualToAnchor:self.panelView.leadingAnchor],
        [self.previewImageView.trailingAnchor constraintEqualToAnchor:self.panelView.trailingAnchor],
        [self.previewImageView.bottomAnchor constraintEqualToAnchor:self.actionBar.topAnchor],
        [self.closeButton.topAnchor constraintEqualToAnchor:self.previewImageView.topAnchor constant:4.0],
        [self.closeButton.trailingAnchor constraintEqualToAnchor:self.previewImageView.trailingAnchor constant:-4.0],
        [self.closeButton.widthAnchor constraintEqualToConstant:20.0],
        [self.closeButton.heightAnchor constraintEqualToConstant:20.0],
        [self.actionBar.leadingAnchor constraintEqualToAnchor:self.panelView.leadingAnchor],
        [self.actionBar.trailingAnchor constraintEqualToAnchor:self.panelView.trailingAnchor],
        [self.actionBar.bottomAnchor constraintEqualToAnchor:self.panelView.bottomAnchor],
        [self.actionBar.heightAnchor constraintEqualToConstant:36.0],
        [self.progressView.leadingAnchor constraintEqualToAnchor:self.actionBar.leadingAnchor constant:6.0],
        [self.progressView.trailingAnchor constraintEqualToAnchor:self.actionBar.trailingAnchor constant:-6.0],
        [self.progressView.centerYAnchor constraintEqualToAnchor:self.actionBar.centerYAnchor],
        self.primaryLeadingConstraint,
        [self.primaryButton.centerYAnchor constraintEqualToAnchor:self.actionBar.centerYAnchor],
        [self.primaryButton.heightAnchor constraintEqualToConstant:28.0],
        [self.primaryButton.widthAnchor constraintEqualToConstant:50.0],
        self.primaryCenterXConstraint,
        [self.secondaryButton.trailingAnchor constraintEqualToAnchor:self.actionBar.trailingAnchor constant:-8.0],
        [self.secondaryButton.centerYAnchor constraintEqualToAnchor:self.actionBar.centerYAnchor],
        [self.secondaryButton.heightAnchor constraintEqualToConstant:28.0],
        [self.secondaryButton.widthAnchor constraintEqualToConstant:50.0],
    ];
    [NSLayoutConstraint activateConstraints:constraints];
    self.primaryCenterXConstraint.active = NO;
}

- (void)showCapturingState
{
    self.closeButton.hidden = YES;
    self.progressView.hidden = YES;
    self.primaryButton.hidden = NO;
    self.secondaryButton.hidden = YES;
    [self.primaryButton setTitle:@"停止" forState:UIControlStateNormal];
    self.primaryButton.backgroundColor = [UIColor colorWithRed:1.0 green:0.3 blue:0.3 alpha:1.0];
    [self setPrimaryButtonCentered:YES];
}

- (void)showStitchingState
{
    self.progressView.hidden = NO;
    self.progressView.progress = 0;
    self.closeButton.hidden = YES;
    self.primaryButton.hidden = YES;
    self.secondaryButton.hidden = YES;
}

- (void)showResultWithImage:(UIImage *)image
{
    self.progressView.hidden = YES;
    self.closeButton.hidden = NO;
    if ([image isKindOfClass:[UIImage class]]) {
        [self replacePreviewWithResult:image];
    }
    self.primaryButton.hidden = NO;
    self.secondaryButton.hidden = NO;
    [self.primaryButton setTitle:@"保存" forState:UIControlStateNormal];
    self.primaryButton.backgroundColor = [UIColor colorWithRed:0.2 green:0.6 blue:1.0 alpha:1.0];
    [self.secondaryButton setTitle:@"复制" forState:UIControlStateNormal];
    [self setPrimaryButtonCentered:NO];
}

- (void)showError:(id)error
{
    self.progressView.hidden = YES;
    self.closeButton.hidden = NO;
    self.primaryButton.hidden = YES;
    self.secondaryButton.hidden = YES;
}

- (void)showResultMessage:(NSString *)message
{
}

- (void)updateProgress:(double)progress
{
    double clamped = MIN(progress, 1.0);
    if (clamped < 0) {
        clamped = 0;
    }
    [self.progressView setProgress:(float)clamped animated:YES];
}

- (void)appendPreviewFrame:(UIImage *)frame
{
    if (!frame || ![frame isKindOfClass:[UIImage class]]) {
        return;
    }
    if (frame.size.height < 1.0 || frame.size.width < 1.0) {
        return;
    }
    double thumbHeight = self.thumbWidth * (frame.size.height / frame.size.width);
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1.0;
    format.opaque = YES;
    UIGraphicsImageRenderer *thumbRenderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(self.thumbWidth, thumbHeight) format:format];
    double capturedThumbHeight = thumbHeight;
    UIImage *thumb = [thumbRenderer imageWithActions:^(UIGraphicsImageRendererContext *rendererContext) {
        [frame drawInRect:CGRectMake(0, 0, self.thumbWidth, capturedThumbHeight)];
    }];
    if (!thumb) {
        return;
    }
    double totalHeight = thumb.size.height;
    if (self.accumulatedThumb) {
        totalHeight = self.accumulatedThumb.size.height + thumb.size.height;
    }
    UIGraphicsImageRenderer *stackRenderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(self.thumbWidth, totalHeight) format:format];
    UIImage *stacked = [stackRenderer imageWithActions:^(UIGraphicsImageRendererContext *rendererContext) {
        CGFloat offsetY = 0;
        if (self.accumulatedThumb) {
            [self.accumulatedThumb drawInRect:CGRectMake(0, 0, self.thumbWidth, self.accumulatedThumb.size.height)];
            offsetY = self.accumulatedThumb.size.height;
        }
        [thumb drawInRect:CGRectMake(0, offsetY, self.thumbWidth, thumb.size.height)];
    }];
    if (stacked) {
        self.accumulatedThumb = stacked;
        [self refreshAccumulatedPreview];
    }
}

- (void)refreshAccumulatedPreview
{
    if (!self.accumulatedThumb) {
        self.previewImageView.image = nil;
        return;
    }
    double viewportW = self.previewViewportW >= 1.0 ? self.previewViewportW : 120.0;
    double viewportH = self.previewViewportH >= 1.0 ? self.previewViewportH : 200.0;
    double scale = pow(viewportH / self.accumulatedThumb.size.height, 0.6);
    if (scale <= 0.05) {
        scale = 0.05;
    }
    if (scale > 1.0) {
        scale = 1.0;
    }
    double drawWidth = self.accumulatedThumb.size.width * scale;
    double drawHeight = self.accumulatedThumb.size.height * scale;
    double drawX = (viewportW - drawWidth) * 0.5;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1.0;
    format.opaque = YES;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(viewportW, viewportH) format:format];
    UIImage *preview = [renderer imageWithActions:^(UIGraphicsImageRendererContext *rendererContext) {
        [[UIColor colorWithWhite:0.08 alpha:1.0] setFill];
        [rendererContext fillRect:CGRectMake(0, 0, viewportW, viewportH)];
        [self.accumulatedThumb drawInRect:CGRectMake(drawX, 0, drawWidth, drawHeight)];
    }];
    self.previewImageView.image = preview;
    self.previewImageView.contentMode = UIViewContentModeScaleToFill;
}

- (void)replacePreviewWithResult:(UIImage *)image
{
    [self resetPreviewStack];
    double thumbHeight = self.thumbWidth * (image.size.height / image.size.width);
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1.0;
    format.opaque = YES;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(self.thumbWidth, thumbHeight) format:format];
    double capturedThumbHeight = thumbHeight;
    UIImage *thumb = [renderer imageWithActions:^(UIGraphicsImageRendererContext *rendererContext) {
        [image drawInRect:CGRectMake(0, 0, self.thumbWidth, capturedThumbHeight)];
    }];
    if (thumb) {
        image = thumb;
    }
    self.accumulatedThumb = image;
    [self refreshAccumulatedPreview];
}

- (void)resetPreviewStack
{
    self.accumulatedThumb = nil;
    self.previewImageView.image = nil;
}

- (void)dismissWindow
{
    self.hidden = YES;
    self.windowScene = nil;
}

- (void)primaryTapped
{
    NSString *title = [self.primaryButton titleForState:UIControlStateNormal];
    NSInteger action = [title containsString:@"停止"] ? 0 : 1;
    [self.actionDelegate screenshotWindow:self didTriggerAction:action];
}

- (void)secondaryTapped
{
    [self.actionDelegate screenshotWindow:self didTriggerAction:2];
}

- (void)closeTapped
{
    [self.actionDelegate screenshotWindow:self didTriggerAction:3];
}

- (void)setPrimaryButtonCentered:(BOOL)centered
{
    self.primaryLeadingConstraint.active = !centered;
    self.primaryCenterXConstraint.active = centered;
}

@end
