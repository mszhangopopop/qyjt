#import "SSCropToolbarView.h"
#import "SSAction.h"
#import "Snapper4Exports.h"

@implementation SSCropToolbarView {
    SSAction *_fixedCancelAction;
    CGFloat _layoutButtonWidth;
    CGFloat _layoutButtonHeight;
}

@synthesize actions = _actions;
@synthesize delegate = _delegate;
@synthesize backgroundView = _backgroundView;
@synthesize scrollView = _scrollView;
@synthesize buttons = _buttons;
@synthesize separators = _separators;
@synthesize fixedCancelButton = _fixedCancelButton;
@synthesize fixedCancelSeparator = _fixedCancelSeparator;
@synthesize fixedCancelAction = _fixedCancelAction;
@synthesize layoutButtonWidth = _layoutButtonWidth;
@synthesize layoutButtonHeight = _layoutButtonHeight;

+ (BOOL)fixedCancelEnabled
{
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:SSPreferencesDomain];
    return [defaults boolForKey:@"ToolbarFixedCancel"];
}

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _backgroundView = [[UIView alloc] initWithFrame:self.bounds];
        _backgroundView.backgroundColor = [self toolbarBackgroundColor];
        _backgroundView.layer.cornerRadius = 12.0;
        _backgroundView.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner |
                                              kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner;
        [self addSubview:_backgroundView];

        _scrollView = [[UIScrollView alloc] initWithFrame:self.bounds];
        _scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _scrollView.showsHorizontalScrollIndicator = NO;
        _scrollView.bounces = NO;
        _scrollView.scrollEnabled = YES;
        _scrollView.delaysContentTouches = YES;
        _scrollView.canCancelContentTouches = YES;
        _scrollView.backgroundColor = [UIColor clearColor];
        _scrollView.delegate = self;
        [self addSubview:_scrollView];

        _actions = @[];
        _buttons = @[];
        _separators = @[];
        self.actions = @[];
    }
    return self;
}

- (CGSize)preferredSizeForMaximumWidth:(CGFloat)maximumWidth
{
    return CGSizeMake(maximumWidth, 54.0);
}

- (UIColor *)toolbarBackgroundColor
{
    if (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark) {
        return [UIColor colorWithWhite:0.08 alpha:0.92];
    }
    return [UIColor colorWithWhite:0.2 alpha:0.9];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection
{
    [super traitCollectionDidChange:previousTraitCollection];
    if (previousTraitCollection != nil &&
        self.traitCollection.userInterfaceStyle != previousTraitCollection.userInterfaceStyle) {
        self.backgroundView.backgroundColor = [self toolbarBackgroundColor];
    }
}

- (void)setActions:(NSArray<SSAction *> *)actions
{
    _actions = [actions copy];
    for (UIView *subview in self.scrollView.subviews) {
        [subview removeFromSuperview];
    }
    [self.fixedCancelButton removeFromSuperview];
    self.fixedCancelButton = nil;
    [self.fixedCancelSeparator removeFromSuperview];
    self.fixedCancelSeparator = nil;
    self.fixedCancelAction = nil;
    self.layoutButtonWidth = 0.0;
    self.layoutButtonHeight = 0.0;

    NSArray<SSAction *> *effectiveActions = actions;
    SSAction *lastAction = [actions lastObject];
    if (lastAction.kind == 5 && actions.count > 1 && [[self class] fixedCancelEnabled]) {
        self.fixedCancelAction = lastAction;
        effectiveActions = [actions subarrayWithRange:NSMakeRange(0, actions.count - 1)];
    }

    NSMutableArray *buttons = [NSMutableArray array];
    NSMutableArray *separators = [NSMutableArray array];
    NSMutableArray *allButtons = [NSMutableArray array];
    CGFloat maxWidth = 36.0;
    CGFloat maxHeight = 36.0;
    if (effectiveActions.count == 0) {
        maxWidth = 42.0;
    } else {
        for (SSAction *action in effectiveActions) {
            UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
            button.userInteractionEnabled = YES;
            button.exclusiveTouch = YES;
            if (action.image == nil) {
                [button setTitle:SSLocalizedText(action.title) forState:UIControlStateNormal];
                button.titleLabel.font = [UIFont systemFontOfSize:16.0];
            } else {
                UIImage *image = [self normalizedActionImage:action.image maxDimension:40.0];
                if (image.renderingMode != UIImageRenderingModeAlwaysOriginal) {
                    image = [image imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
                }
                [button setImage:image forState:UIControlStateNormal];
                [button setTitle:nil forState:UIControlStateNormal];
            }
            button.tintColor = [UIColor whiteColor];
            button.tag = (NSInteger)[effectiveActions indexOfObject:action];
            [button addTarget:self action:@selector(actionPressed:) forControlEvents:UIControlEventTouchUpInside];
            [button sizeToFit];
            maxWidth = MAX(button.bounds.size.width, maxWidth);
            maxHeight = MAX(button.bounds.size.height, maxHeight);
            [allButtons addObject:button];
            [buttons addObject:button];
        }
        maxWidth += 6.0;
    }
    self.layoutButtonWidth = MIN(MAX(42.0, maxWidth), 46.0);
    self.layoutButtonHeight = MIN(MAX(36.0, maxHeight), 50.0);

    if (self.fixedCancelAction != nil) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        button.exclusiveTouch = YES;
        if (self.fixedCancelAction.image == nil) {
            [button setTitle:SSLocalizedText(self.fixedCancelAction.title) forState:UIControlStateNormal];
            button.titleLabel.font = [UIFont systemFontOfSize:16.0];
        } else {
            UIImage *image = [self normalizedActionImage:self.fixedCancelAction.image maxDimension:40.0];
            if (image.renderingMode != UIImageRenderingModeAlwaysOriginal) {
                image = [image imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
            }
            [button setImage:image forState:UIControlStateNormal];
            [button setTitle:nil forState:UIControlStateNormal];
        }
        button.tintColor = [UIColor whiteColor];
        [button addTarget:self action:@selector(fixedCancelPressed:) forControlEvents:UIControlEventTouchUpInside];
        [button sizeToFit];
        self.fixedCancelButton = button;

        UIView *separator = [[UIView alloc] init];
        separator.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.25];
        self.fixedCancelSeparator = separator;
        [self addSubview:self.fixedCancelSeparator];
        [self addSubview:self.fixedCancelButton];
    }

    for (UIButton *button in allButtons) {
        [self.scrollView addSubview:button];
    }
    self.buttons = buttons;
    self.separators = separators;
    [self layoutBar];
}

- (void)layoutBar
{
    CGFloat buttonWidth = self.layoutButtonWidth > 0.0 ? self.layoutButtonWidth : 42.0;
    CGFloat buttonHeight = self.layoutButtonHeight > 0.0 ? self.layoutButtonHeight : 36.0;
    CGFloat boundsWidth = CGRectGetWidth(self.bounds);
    CGFloat available = MIN(boundsWidth, 350.0);
    CGFloat usable = available > 0.0 ? available : 0.0;

    NSUInteger totalCount = self.buttons.count + (self.fixedCancelButton != nil ? 1 : 0);
    CGFloat fixedExtra = 0.0;
    if (self.fixedCancelButton != nil && self.buttons.count != 0) {
        fixedExtra = 4.0;
    }
    if (totalCount != 0 && available > 0.0) {
        double slots = (usable + 4.0 - fixedExtra) / (buttonWidth + 4.0);
        if (slots <= 1.0) {
            slots = 1.0;
        }
        NSUInteger visible = totalCount;
        if ((NSUInteger)(long)slots <= totalCount) {
            visible = (NSUInteger)(long)slots;
        }
        if (visible > 6) {
            visible = 7;
        }
        if (visible < totalCount) {
            buttonWidth = (usable + (double)(visible - 1) * -4.0 - fixedExtra) / (double)visible;
            if (buttonWidth <= 0.0) {
                buttonWidth = 0.0;
            }
        }
    }

    CGFloat x = 0.0;
    for (UIButton *button in self.buttons) {
        button.frame = CGRectMake(x, (54.0 - buttonHeight) * 0.5, buttonWidth, buttonHeight);
        x += buttonWidth + 4.0;
    }
    CGFloat contentWidth = self.buttons.count == 0 ? -4.0 : x - 4.0;
    CGFloat scrollContentWidth = self.buttons.count != 0 ? contentWidth : 0.0;
    CGFloat fixedWidth = self.fixedCancelButton != nil ? buttonWidth + 8.0 : 0.0;

    CGFloat totalWidth;
    if (self.buttons.count == 0) {
        totalWidth = self.fixedCancelAction != nil ? MIN(fixedWidth, usable) : 0.0;
    } else {
        totalWidth = MIN(scrollContentWidth + fixedWidth, usable);
    }
    CGFloat scrollWidth = 0.0;
    if (totalWidth - fixedWidth >= 0.0 && self.buttons.count != 0) {
        scrollWidth = totalWidth - fixedWidth;
    }
    CGFloat originX = (boundsWidth - totalWidth) * 0.5;

    self.scrollView.frame = CGRectMake(originX, 0.0, scrollWidth, CGRectGetHeight(self.bounds));
    self.scrollView.contentSize = CGSizeMake(scrollContentWidth, 54.0);
    self.backgroundView.frame = CGRectMake(originX, 4.0, totalWidth, 46.0);
    self.backgroundView.layer.cornerRadius = 12.0;
    self.backgroundView.backgroundColor = [self toolbarBackgroundColor];

    if (self.fixedCancelButton != nil) {
        CGFloat fixedX = scrollWidth + originX + 8.0;
        self.fixedCancelButton.frame = CGRectMake(fixedX, (54.0 - buttonHeight) * 0.5, buttonWidth, buttonHeight);
        if (self.fixedCancelSeparator != nil) {
            self.fixedCancelSeparator.frame = CGRectMake(fixedX - 5.0, 15.0, 0.5, 24.0);
        }
        [self bringSubviewToFront:self.fixedCancelButton];
        [self bringSubviewToFront:self.fixedCancelSeparator];
    }
}

- (UIImage *)normalizedActionImage:(UIImage *)image maxDimension:(CGFloat)maxDimension
{
    if (image == nil) {
        return nil;
    }
    CGSize size = image.size;
    BOOL exceeds = NO;
    if (size.width > maxDimension) {
        exceeds = YES;
    } else if (size.height > maxDimension) {
        exceeds = YES;
    }
    if (exceeds) {
        CGFloat largest = MAX(size.width, size.height);
        NSInteger newWidth = (NSInteger)(size.width * (maxDimension / largest));
        NSInteger newHeight = (NSInteger)(size.height * (maxDimension / largest));
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(newWidth, newHeight), NO, 0.0);
        [image drawInRect:CGRectMake(0.0, 0.0, newWidth, newHeight)];
        UIImage *newImage = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
        if (newImage != nil) {
            image = newImage;
        }
    }
    return image;
}

- (void)actionPressed:(UIButton *)sender
{
    [self triggerHapticFeedback];
    NSInteger tag = sender.tag;
    if (tag >= 0 && tag < (NSInteger)self.actions.count) {
        SSAction *action = self.actions[(NSUInteger)tag];
        if ([self.delegate respondsToSelector:@selector(cropToolbarView:didSelectAction:)]) {
            [self.delegate cropToolbarView:self didSelectAction:action];
        }
    }
}

- (void)fixedCancelPressed:(UIButton *)sender
{
    [self triggerHapticFeedback];
    if (self.fixedCancelAction != nil &&
        [self.delegate respondsToSelector:@selector(cropToolbarView:didSelectAction:)]) {
        [self.delegate cropToolbarView:self didSelectAction:self.fixedCancelAction];
    }
}

- (void)triggerHapticFeedback
{
    UIImpactFeedbackGenerator *generator = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
    [generator prepare];
    [generator impactOccurred];
}

- (void)layoutSubviews
{
    [super layoutSubviews];
    [self layoutBar];
}

@end
