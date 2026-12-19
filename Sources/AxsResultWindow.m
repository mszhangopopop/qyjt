#import "AxsResultWindow.h"
#import "AxsResultRootViewController.h"
#import "AxsWordSelectionView.h"
#import "Snapper4Exports.h"

extern BOOL AxsGetPrefBool(NSString *key, BOOL defaultValue);
extern void AxsSetPrefBool(NSString *key, BOOL value);
extern void AxsCopyToPasteboard(NSString *text);

@interface AxsLoadingView : UIView
- (void)setMessage:(NSString *)message;
- (void)startAnimating;
- (void)stopAnimating;
@end

@interface AxsResultWindow ()

- (void)setupViews;
- (void)setupGestures;
- (void)copyTapped;
- (void)toggleTapped;
- (void)autoTokenizeTapped;
- (void)updateAutoTokenizeButtonStyle;
- (void)triggerSuccessHaptic;
- (void)dimmingViewTapped;
- (void)handleSheetPan:(UIPanGestureRecognizer *)gesture;
- (void)animateToHeight:(CGFloat)height;
- (void)handleRotationToSize:(CGSize)size;
- (void)layoutContent:(CGFloat)height;

@end

@implementation AxsResultWindow

+ (instancetype)ensuredWindowForMode:(NSInteger)mode delegate:(id<AxsResultWindowDelegate>)delegate storage:(AxsResultWindow * __strong *)storage {
    if (!*storage) {
        *storage = [[self alloc] init];
        (*storage).mode = mode;
        (*storage).resultDelegate = delegate;
    }
    return *storage;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.windowLevel = UIWindowLevelAlert + 1.0;
        self.backgroundColor = [UIColor clearColor];
        self.hidden = YES;
        _autoTokenize = AxsGetPrefBool(kPrefAutoTokenize, YES);
        _sheetHeight = frame.size.height * 0.55;
        [self setupViews];
        [self setupGestures];
    }
    return self;
}

- (instancetype)init {
    UIWindowScene *windowScene = SSActiveWindowScene();
    if (!windowScene) {
        return [self initWithFrame:[UIScreen mainScreen].bounds];
    }
    self = [super initWithWindowScene:windowScene];
    if (self) {
        self.frame = windowScene.coordinateSpace.bounds;
        self.windowLevel = UIWindowLevelAlert + 1.0;
        self.backgroundColor = [UIColor clearColor];
        self.hidden = YES;
        _autoTokenize = AxsGetPrefBool(kPrefAutoTokenize, YES);
        _sheetHeight = windowScene.coordinateSpace.bounds.size.height * 0.55;
        [self setupViews];
        [self setupGestures];
    }
    return self;
}

- (BOOL)canBecomeKeyWindow {
    return YES;
}

- (void)setupViews {
    CGFloat width = self.bounds.size.width;
    CGFloat height = self.bounds.size.height;
    if (!self.rootVC) {
        AxsResultRootViewController *rootViewController = [[AxsResultRootViewController alloc] init];
        rootViewController.view.frame = self.bounds;
        rootViewController.view.backgroundColor = [UIColor clearColor];
        __weak typeof(self) weakSelf = self;
        rootViewController.onTransitionToSize = ^(CGSize size) {
            [weakSelf handleRotationToSize:size];
        };
        self.rootVC = rootViewController;
        self.rootViewController = rootViewController;
    }
    UIView *rootView = self.rootVC.view;

    self.dimmingView = [[UIControl alloc] initWithFrame:self.bounds];
    self.dimmingView.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.0];
    self.dimmingView.alpha = 0.0;
    [self.dimmingView addTarget:self action:@selector(dimmingViewTapped) forControlEvents:UIControlEventTouchDown];
    [rootView addSubview:self.dimmingView];

    self.sheetContainer = [[UIView alloc] initWithFrame:CGRectMake(0.0, height, width, self.sheetHeight)];
    self.sheetContainer.backgroundColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
        return [UIColor colorWithWhite:traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.12 : 0.98 alpha:1.0];
    }];
    self.sheetContainer.layer.cornerRadius = 20.0;
    self.sheetContainer.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
    self.sheetContainer.layer.masksToBounds = YES;
    [rootView addSubview:self.sheetContainer];

    self.handleBar = [[UIView alloc] initWithFrame:CGRectMake((width - 40.0) * 0.5, 8.0, 40.0, 5.0)];
    self.handleBar.backgroundColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
        return [UIColor colorWithWhite:traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.4 : 0.75 alpha:1.0];
    }];
    self.handleBar.layer.cornerRadius = 2.5;
    [self.sheetContainer addSubview:self.handleBar];

    self.topBar = [[UIView alloc] initWithFrame:CGRectMake(0.0, 18.0, width, 50.0)];
    [self.sheetContainer addSubview:self.topBar];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(60.0, 10.0, width - 120.0, 30.0)];
    self.titleLabel.font = [UIFont systemFontOfSize:17.0 weight:UIFontWeightSemibold];
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    self.titleLabel.textColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
        return traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor whiteColor] : [UIColor blackColor];
    }];
    [self.topBar addSubview:self.titleLabel];

    self.pasteBoardCopyButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.pasteBoardCopyButton.frame = CGRectMake(width - 50.0, 12.0, 30.0, 26.0);
    [self.pasteBoardCopyButton setImage:[UIImage systemImageNamed:@"doc.on.doc"] forState:UIControlStateNormal];
    self.pasteBoardCopyButton.tintColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
        return [UIColor colorWithWhite:traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.85 : 0.3 alpha:1.0];
    }];
    [self.pasteBoardCopyButton addTarget:self action:@selector(copyTapped) forControlEvents:UIControlEventTouchUpInside];
    self.pasteBoardCopyButton.hidden = YES;
    [self.topBar addSubview:self.pasteBoardCopyButton];

    self.toggleButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.toggleButton.frame = CGRectMake(width - 100.0, 12.0, 30.0, 26.0);
    [self.toggleButton setImage:[UIImage systemImageNamed:@"arrow.left.arrow.right"] forState:UIControlStateNormal];
    self.toggleButton.tintColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
        return [UIColor colorWithWhite:traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.85 : 0.3 alpha:1.0];
    }];
    [self.toggleButton addTarget:self action:@selector(toggleTapped) forControlEvents:UIControlEventTouchUpInside];
    self.toggleButton.hidden = YES;
    [self.topBar addSubview:self.toggleButton];

    self.autoTokenizeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.autoTokenizeButton.frame = CGRectMake(50.0, 10.0, 44.0, 30.0);
    self.autoTokenizeButton.titleLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightMedium];
    [self.autoTokenizeButton setTitle:@"分词" forState:UIControlStateNormal];
    [self.autoTokenizeButton addTarget:self action:@selector(autoTokenizeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.topBar addSubview:self.autoTokenizeButton];
    [self updateAutoTokenizeButtonStyle];

    self.closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.closeButton.frame = CGRectMake(15.0, 12.0, 30.0, 26.0);
    [self.closeButton setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
    self.closeButton.tintColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
        return [UIColor colorWithWhite:traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.85 : 0.3 alpha:1.0];
    }];
    [self.closeButton addTarget:self action:@selector(dismiss) forControlEvents:UIControlEventTouchUpInside];
    [self.topBar addSubview:self.closeButton];

    CGFloat contentHeight = self.sheetHeight - 68.0 - 20.0;

    self.loadingView = [[AxsLoadingView alloc] init];
    self.loadingView.center = CGPointMake(width * 0.5, contentHeight * 0.5 + 68.0);
    self.loadingView.hidden = YES;
    [self.sheetContainer addSubview:self.loadingView];

    self.wordSelectionView = [[AxsWordSelectionView alloc] initWithFrame:CGRectMake(4.0, 68.0, width - 8.0, contentHeight)];
    self.wordSelectionView.hidden = YES;
    self.wordSelectionView.backgroundColor = [UIColor clearColor];
    __weak typeof(self) weakSelf = self;
    self.wordSelectionView.selectionChangedHandler = ^(NSString *selectedText) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (selectedText.length == 0) {
            strongSelf.pasteBoardCopyButton.hidden = strongSelf.fullResultText.length == 0;
        } else {
            strongSelf.pasteBoardCopyButton.hidden = NO;
        }
    };
    [self.sheetContainer addSubview:self.wordSelectionView];

    self.streamingTextView = [[UITextView alloc] initWithFrame:CGRectMake(8.0, 68.0, width - 16.0, contentHeight)];
    self.streamingTextView.hidden = YES;
    self.streamingTextView.editable = NO;
    self.streamingTextView.selectable = YES;
    self.streamingTextView.font = [UIFont systemFontOfSize:16.0];
    self.streamingTextView.backgroundColor = [UIColor clearColor];
    self.streamingTextView.textColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
        return traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor whiteColor] : [UIColor blackColor];
    }];
    self.streamingTextView.textContainerInset = UIEdgeInsetsMake(8.0, 8.0, 8.0, 8.0);
    self.streamingTextView.delegate = self;
    if (@available(iOS 16.0, *)) {
        UIEditMenuInteraction *editMenuInteraction = [[UIEditMenuInteraction alloc] initWithDelegate:self];
        [self.streamingTextView addInteraction:editMenuInteraction];
    }
    [self.sheetContainer addSubview:self.streamingTextView];

    self.emptyLabel = [[UILabel alloc] initWithFrame:CGRectMake(30.0, 68.0, width - 60.0, contentHeight)];
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyLabel.font = [UIFont systemFontOfSize:15.0];
    self.emptyLabel.numberOfLines = 0;
    self.emptyLabel.textColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
        return [UIColor colorWithWhite:traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.55 : 0.45 alpha:1.0];
    }];
    self.emptyLabel.hidden = YES;
    [self.sheetContainer addSubview:self.emptyLabel];
}

- (void)setupGestures {
    self.panGesture = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleSheetPan:)];
    [self.topBar addGestureRecognizer:self.panGesture];
    UIPanGestureRecognizer *handleBarPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleSheetPan:)];
    [self.handleBar addGestureRecognizer:handleBarPan];
}

- (void)setMode:(NSInteger)mode {
    _mode = mode;
    switch (mode) {
        case 0:
            self.titleLabel.text = @"文字识别";
            break;
        case 1:
            self.titleLabel.text = @"翻译结果";
            break;
        case 2:
            self.titleLabel.text = @"AI 互译";
            break;
        case 3:
            self.titleLabel.text = @"AI 问答";
            break;
        default:
            break;
    }
}

- (void)show {
    self.hidden = NO;
    [self makeKeyAndVisible];
    CGFloat height = self.bounds.size.height;
    self.sheetContainer.frame = CGRectMake(0.0, height, self.bounds.size.width, self.sheetHeight);
    self.dimmingView.alpha = 0.0;
    [UIView animateWithDuration:0.35 delay:0.0 usingSpringWithDamping:0.85 initialSpringVelocity:0.5 options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.sheetContainer.frame = CGRectMake(0.0, self.bounds.size.height - self.sheetHeight, self.bounds.size.width, self.sheetHeight);
        self.dimmingView.alpha = 0.4;
    } completion:nil];
}

- (void)dismiss {
    if ([self.resultDelegate respondsToSelector:@selector(resultWindowWillDismiss:)]) {
        [self.resultDelegate resultWindowWillDismiss:self];
    }
    [UIView animateWithDuration:0.3 delay:0.0 options:UIViewAnimationOptionCurveEaseIn animations:^{
        self.sheetContainer.frame = CGRectMake(0.0, self.bounds.size.height, self.bounds.size.width, self.sheetHeight);
        self.dimmingView.alpha = 0.0;
    } completion:^(BOOL finished) {
        self.hidden = YES;
        if ([self.resultDelegate respondsToSelector:@selector(resultWindowDidDismiss:)]) {
            [self.resultDelegate resultWindowDidDismiss:self];
        }
    }];
}

- (void)showLoadingWithMessage:(NSString *)message {
    [self.loadingView setMessage:message];
    self.loadingView.hidden = NO;
    self.wordSelectionView.hidden = YES;
    self.streamingTextView.hidden = YES;
    self.emptyLabel.hidden = YES;
    self.pasteBoardCopyButton.hidden = YES;
    self.toggleButton.hidden = YES;
    self.autoTokenizeButton.hidden = YES;
    [self.loadingView startAnimating];
    [self show];
}

- (void)showEmptyResult {
    [self.loadingView stopAnimating];
    self.loadingView.hidden = YES;
    self.wordSelectionView.hidden = YES;
    self.streamingTextView.hidden = YES;
    self.emptyLabel.hidden = NO;
    self.pasteBoardCopyButton.hidden = YES;
    self.toggleButton.hidden = YES;
    self.autoTokenizeButton.hidden = YES;
    if (self.mode == 0) {
        self.emptyLabel.text = @"未识别到文字\n请确认图片包含清晰文字内容";
    } else if (self.mode == 2 || self.mode == 3) {
        self.emptyLabel.text = @"AI 结果为空\n请重试或检查 API 配置";
    } else {
        self.emptyLabel.text = @"翻译结果为空\n请重试或检查 API 配置";
    }
    if (!self.hidden) {
        return;
    }
    [self show];
}

- (void)showError:(NSString *)message {
    [self.loadingView stopAnimating];
    self.loadingView.hidden = YES;
    self.wordSelectionView.hidden = YES;
    self.streamingTextView.hidden = YES;
    self.emptyLabel.hidden = NO;
    self.pasteBoardCopyButton.hidden = YES;
    self.toggleButton.hidden = YES;
    self.autoTokenizeButton.hidden = YES;
    self.emptyLabel.text = message ?: @"发生未知错误";
    if (!self.hidden) {
        return;
    }
    [self show];
}

- (void)showResult:(NSString *)result {
    [self showResult:result sourceText:nil];
}

- (void)showResult:(NSString *)result sourceText:(NSString *)sourceText {
    [self.loadingView stopAnimating];
    self.loadingView.hidden = YES;
    self.emptyLabel.hidden = YES;
    self.streamingTextView.hidden = YES;
    self.showingResult = YES;
    self.fullResultText = result;
    self.fullSourceText = sourceText.length != 0 ? sourceText : nil;
    self.showingTranslatedText = YES;
    if (result.length == 0) {
        self.wordSelectionView.hidden = YES;
        self.streamingTextView.hidden = YES;
        self.emptyLabel.hidden = NO;
        self.pasteBoardCopyButton.hidden = YES;
        self.toggleButton.hidden = YES;
        self.autoTokenizeButton.hidden = YES;
        self.emptyLabel.text = self.mode != 0 ? @"翻译结果为空" : @"未识别到文字";
    } else if (!self.autoTokenize) {
        self.wordSelectionView.hidden = YES;
        self.streamingTextView.hidden = NO;
        self.streamingTextView.text = result;
        [self.streamingTextView scrollRangeToVisible:NSMakeRange(0, 0)];
        self.pasteBoardCopyButton.hidden = NO;
        self.autoTokenizeButton.hidden = NO;
        self.toggleButton.hidden = self.fullSourceText.length == 0;
    } else {
        self.wordSelectionView.hidden = NO;
        self.streamingTextView.hidden = YES;
        self.pasteBoardCopyButton.hidden = NO;
        self.autoTokenizeButton.hidden = NO;
        self.toggleButton.hidden = self.fullSourceText.length == 0;
        [self.wordSelectionView setFullText:result];
        [self.wordSelectionView resetSelection];
    }
    if (self.hidden) {
        [self show];
    }
}

- (void)appendResult:(NSString *)text {
    if (text.length == 0) {
        return;
    }
    [self.loadingView stopAnimating];
    self.loadingView.hidden = YES;
    self.emptyLabel.hidden = YES;
    self.wordSelectionView.hidden = YES;
    self.toggleButton.hidden = YES;
    self.streamingTextView.hidden = NO;
    self.pasteBoardCopyButton.hidden = NO;
    if (self.hidden) {
        self.fullResultText = @"";
        self.showingResult = YES;
        [self show];
    }
    NSString *newText = [(self.streamingTextView.text ?: @"") stringByAppendingString:text];
    self.streamingTextView.text = newText;
    self.fullResultText = newText;
    [self.streamingTextView scrollRangeToVisible:NSMakeRange(newText.length, 0)];
}

- (void)finishStreamingResult:(NSString *)text {
    if (!text) {
        self.fullResultText = self.streamingTextView.text;
    } else {
        self.fullResultText = text;
    }
    self.showingResult = YES;
    self.fullSourceText = nil;
    self.showingTranslatedText = YES;
    if (self.fullResultText.length == 0) {
        self.streamingTextView.hidden = YES;
        self.pasteBoardCopyButton.hidden = YES;
        return;
    }
    self.loadingView.hidden = YES;
    self.emptyLabel.hidden = YES;
    self.pasteBoardCopyButton.hidden = NO;
    self.toggleButton.hidden = YES;
    self.autoTokenizeButton.hidden = NO;
    if (!self.autoTokenize) {
        self.streamingTextView.hidden = NO;
        self.wordSelectionView.hidden = YES;
        self.streamingTextView.text = self.fullResultText;
    } else {
        self.streamingTextView.hidden = YES;
        self.wordSelectionView.hidden = NO;
        [self.wordSelectionView setFullText:self.fullResultText];
        [self.wordSelectionView resetSelection];
    }
}

- (void)textViewDidChangeSelection:(UITextView *)textView {
    if (textView == self.streamingTextView && textView.selectedRange.length != 0) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(150 * NSEC_PER_MSEC)), dispatch_get_main_queue(), ^{
            if (!textView.selectedTextRange) {
                return;
            }
            [textView becomeFirstResponder];
            if (@available(iOS 16.0, *)) {
                CGRect rect = [textView firstRectForRange:textView.selectedTextRange];
                if (CGRectIsNull(rect)) {
                    return;
                }
                for (id<UIInteraction> interaction in textView.interactions) {
                    if ([interaction isKindOfClass:[UIEditMenuInteraction class]]) {
                        UIEditMenuConfiguration *configuration = [UIEditMenuConfiguration configurationWithIdentifier:nil sourcePoint:CGPointMake(CGRectGetMidX(rect), CGRectGetMidY(rect))];
                        [(UIEditMenuInteraction *)interaction presentEditMenuWithConfiguration:configuration];
                    }
                }
            }
        });
    }
}

- (UIMenu *)editMenuInteraction:(UIEditMenuInteraction *)interaction menuForConfiguration:(UIEditMenuConfiguration *)configuration suggestedActions:(NSArray<UIMenuElement *> *)suggestedActions API_AVAILABLE(ios(16.0)) {
    return [UIMenu menuWithChildren:suggestedActions];
}

- (void)copyTapped {
    NSString *selectedText = self.wordSelectionView.selectedText;
    NSString *text = self.showingTranslatedText ? self.fullResultText : self.fullSourceText;
    if (text.length == 0) {
        text = self.fullResultText;
    }
    if (selectedText.length != 0) {
        text = selectedText;
    }
    AxsCopyToPasteboard(text);
    [self triggerSuccessHaptic];
    [UIView animateWithDuration:0.15 animations:^{
        self.pasteBoardCopyButton.transform = CGAffineTransformMakeScale(1.3, 1.3);
    } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.15 animations:^{
            self.pasteBoardCopyButton.transform = CGAffineTransformIdentity;
        }];
    }];
    [self dismiss];
}

- (void)toggleTapped {
    if (self.fullSourceText.length == 0) {
        return;
    }
    self.showingTranslatedText = !self.showingTranslatedText;
    NSString *text = self.showingTranslatedText ? self.fullResultText : self.fullSourceText;
    self.titleLabel.text = self.showingTranslatedText ? @"翻译结果" : @"原文";
    if (!self.autoTokenize) {
        self.streamingTextView.text = text;
        [self.streamingTextView scrollRangeToVisible:NSMakeRange(0, 0)];
    } else {
        [self.wordSelectionView setFullText:text];
        [self.wordSelectionView resetSelection];
    }
    [self triggerSuccessHaptic];
}

- (void)autoTokenizeTapped {
    self.autoTokenize = !self.autoTokenize;
    AxsSetPrefBool(kPrefAutoTokenize, self.autoTokenize);
    [self updateAutoTokenizeButtonStyle];
    if (self.showingResult && self.fullResultText.length != 0) {
        NSString *text = self.showingTranslatedText ? self.fullResultText : (self.fullSourceText ?: self.fullResultText);
        if (!self.autoTokenize) {
            self.wordSelectionView.hidden = YES;
            self.streamingTextView.hidden = NO;
            self.streamingTextView.text = text;
            [self.streamingTextView scrollRangeToVisible:NSMakeRange(0, 0)];
        } else {
            self.streamingTextView.hidden = YES;
            self.wordSelectionView.hidden = NO;
            [self.wordSelectionView setFullText:text];
            [self.wordSelectionView resetSelection];
        }
    }
    [self triggerSuccessHaptic];
}

- (void)updateAutoTokenizeButtonStyle {
    UIColor *accentColor = [UIColor colorWithRed:0.1568627450980392 green:0.37254901960784315 blue:244.0 / 255.0 alpha:1.0];
    UIColor *normalColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
        return [UIColor colorWithWhite:traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.85 : 0.3 alpha:1.0];
    }];
    self.autoTokenizeButton.tintColor = self.autoTokenize ? accentColor : normalColor;
    [self.autoTokenizeButton setTitleColor:self.autoTokenize ? accentColor : normalColor forState:UIControlStateNormal];
}

- (void)triggerSuccessHaptic {
    UIImpactFeedbackGenerator *impactGenerator = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
    [impactGenerator prepare];
    [impactGenerator impactOccurred];
    UINotificationFeedbackGenerator *notificationGenerator = [UINotificationFeedbackGenerator new];
    [notificationGenerator notificationOccurred:UINotificationFeedbackTypeSuccess];
}

- (void)dimmingViewTapped {
    [self dismiss];
}

- (void)handleSheetPan:(UIPanGestureRecognizer *)gesture {
    CGFloat translationY = [gesture translationInView:self].y;
    CGFloat velocityY = [gesture velocityInView:self].y;
    CGFloat height = self.bounds.size.height;
    CGFloat maxSheetHeight = height * 0.85;
    UIGestureRecognizerState state = gesture.state;
    if (state == UIGestureRecognizerStateEnded || state == UIGestureRecognizerStateCancelled) {
        CGFloat currentOriginY = self.sheetContainer.frame.origin.y;
        if (velocityY <= 1200.0 && currentOriginY <= height * 0.6) {
            if (velocityY < -800.0) {
                [self animateToHeight:maxSheetHeight];
                self.sheetHeight = maxSheetHeight;
            } else {
                self.sheetHeight = height - currentOriginY;
            }
        } else {
            [self dismiss];
        }
        return;
    }
    if (state == UIGestureRecognizerStateChanged) {
        CGFloat minOriginY = height - maxSheetHeight;
        CGFloat rawOriginY = self.initialSheetOriginY + translationY;
        CGFloat originY = rawOriginY;
        if (rawOriginY < minOriginY) {
            originY = minOriginY + (rawOriginY - minOriginY) * 0.3;
        }
        originY = MIN(originY, height + height * -0.2);
        CGRect frame = self.sheetContainer.frame;
        self.sheetContainer.frame = CGRectMake(frame.origin.x, originY, frame.size.width, height - originY);
        [self layoutContent:height - originY];
        return;
    }
    if (state == UIGestureRecognizerStateBegan) {
        self.initialSheetOriginY = self.sheetContainer.frame.origin.y;
    }
}

- (void)animateToHeight:(CGFloat)height {
    CGFloat boundsHeight = self.bounds.size.height;
    [UIView animateWithDuration:0.3 delay:0.0 usingSpringWithDamping:0.8 initialSpringVelocity:0.3 options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.sheetContainer.frame = CGRectMake(0.0, boundsHeight - height, self.bounds.size.width, height);
        [self layoutContent:height];
    } completion:nil];
}

- (void)handleRotationToSize:(CGSize)size {
    CGFloat oldHeight = self.bounds.size.height;
    CGFloat ratio = 0.55;
    if (oldHeight > 0.0) {
        CGFloat currentRatio = self.sheetHeight / oldHeight;
        if (currentRatio >= 0.2) {
            ratio = currentRatio;
        }
    }
    BOOL wasHidden = self.hidden;
    self.frame = CGRectMake(0.0, 0.0, size.width, size.height);
    self.rootVC.view.frame = self.bounds;
    self.dimmingView.frame = self.bounds;
    self.sheetHeight = size.height * ratio;
    self.sheetContainer.frame = CGRectMake(0.0, size.height - self.sheetHeight, size.width, self.sheetHeight);
    self.handleBar.frame = CGRectMake((size.width - 40.0) * 0.5, 8.0, 40.0, 5.0);
    self.topBar.frame = CGRectMake(0.0, 18.0, size.width, 50.0);
    self.titleLabel.frame = CGRectMake(60.0, 10.0, size.width - 120.0, 30.0);
    self.pasteBoardCopyButton.frame = CGRectMake(size.width - 50.0, 12.0, 30.0, 26.0);
    self.toggleButton.frame = CGRectMake(size.width - 100.0, 12.0, 30.0, 26.0);
    [self layoutContent:self.sheetHeight];
    if (!wasHidden) {
        self.sheetContainer.frame = CGRectMake(0.0, size.height - self.sheetHeight, size.width, self.sheetHeight);
    }
}

- (void)layoutContent:(CGFloat)height {
    CGFloat contentHeight = MAX(height - 68.0 - 20.0, 50.0);
    self.wordSelectionView.frame = CGRectMake(4.0, 68.0, self.bounds.size.width - 8.0, contentHeight);
    self.streamingTextView.frame = CGRectMake(8.0, 68.0, self.bounds.size.width - 16.0, contentHeight);
    self.loadingView.center = CGPointMake(self.bounds.size.width * 0.5, contentHeight * 0.5 + 68.0);
    self.emptyLabel.frame = CGRectMake(30.0, 68.0, self.bounds.size.width - 60.0, contentHeight);
}

@end
