#import "AxsTextInputWindow.h"
#import "Snapper4Exports.h"

@interface AxsTextInputWindow ()
- (void)buildPanel;
- (void)handleConfirm;
- (void)handleCancel;
- (void)dismissInput;
@end

@implementation AxsTextInputWindow

+ (instancetype)inputWindowWithScene:(UIWindowScene *)scene {
    UIWindowScene *windowScene = scene ?: SSActiveWindowScene();
    AxsTextInputWindow *window = nil;
    if (windowScene) {
        window = [[self alloc] initWithWindowScene:windowScene];
    }
    if (!window) {
        window = [[self alloc] initWithFrame:[UIScreen mainScreen].bounds];
    }
    window.frame = [UIScreen mainScreen].bounds;
    window.windowLevel = UIWindowLevelAlert + 2.0;
    window.backgroundColor = [UIColor clearColor];
    window.hidden = NO;
    UIViewController *rootViewController = [[UIViewController alloc] init];
    rootViewController.view.backgroundColor = [UIColor clearColor];
    window.rootViewController = rootViewController;
    return window;
}

- (void)presentWithCompletion:(void (^)(NSString * _Nullable))completion {
    self.completion = completion;
    [self makeKeyAndVisible];
    UIView *rootView = self.rootViewController.view;
    if (!self.panel) {
        [self buildPanel];
    }
    if (self.panel.superview != rootView) {
        [rootView addSubview:self.panel];
    }
    CGFloat screenWidth = [UIScreen mainScreen].bounds.size.width;
    CGFloat panelX = MAX(12.0, (screenWidth - 280.0) * 0.5);
    self.panel.frame = CGRectMake(panelX, 60, 280, 128);
    self.panel.alpha = 0;
    self.panel.transform = CGAffineTransformMakeScale(0.9, 0.9);
    [UIView animateWithDuration:0.2 animations:^{
        self.panel.alpha = 1;
        self.panel.transform = CGAffineTransformIdentity;
    }];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 150000000), dispatch_get_main_queue(), ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (self && !self.isHidden) {
            [self makeKeyAndVisible];
            [self.textField becomeFirstResponder];
        }
    });
}

- (void)buildPanel {
    UIView *panel = [[UIView alloc] init];
    _panel = panel;
    UIColor *panelColor = [UIColor colorWithRed:0.16470588235294117 green:0.16470588235294117 blue:0.19607843137254902 alpha:1.0];
    panel.backgroundColor = [panelColor colorWithAlphaComponent:0.97];
    panel.layer.cornerRadius = 16;
    panel.clipsToBounds = YES;

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 12, 280, 18)];
    titleLabel.text = @"文字标注";
    titleLabel.textAlignment = NSTextAlignmentCenter;
    titleLabel.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.5];
    titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [panel addSubview:titleLabel];

    UITextField *textField = [[UITextField alloc] initWithFrame:CGRectMake(16, 36, 248, 44)];
    _textField = textField;
    textField.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.35];
    textField.textColor = [UIColor whiteColor];
    textField.font = [UIFont systemFontOfSize:17];
    textField.layer.cornerRadius = 10;
    textField.clipsToBounds = YES;
    textField.placeholder = @"输入文字";
    textField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"输入文字" attributes:@{NSForegroundColorAttributeName: [[UIColor whiteColor] colorWithAlphaComponent:0.35]}];
    textField.autocorrectionType = UITextAutocorrectionTypeNo;
    textField.spellCheckingType = UITextSpellCheckingTypeNo;
    textField.returnKeyType = UIReturnKeyDone;
    textField.delegate = self;
    textField.clearButtonMode = UITextFieldViewModeWhileEditing;
    textField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 1)];
    textField.leftViewMode = UITextFieldViewModeAlways;
    textField.rightView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 1)];
    textField.rightViewMode = UITextFieldViewModeAlways;
    [panel addSubview:textField];

    UIView *horizontalSeparator = [[UIView alloc] initWithFrame:CGRectMake(0, 80, 280, 0.5)];
    horizontalSeparator.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.15];
    [panel addSubview:horizontalSeparator];

    UIButton *cancelButton = [UIButton buttonWithType:UIButtonTypeSystem];
    cancelButton.frame = CGRectMake(0, 80, 140, 48);
    [cancelButton setTitle:@"取消" forState:UIControlStateNormal];
    cancelButton.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightRegular];
    cancelButton.tintColor = [UIColor systemRedColor];
    [cancelButton addTarget:self action:@selector(handleCancel) forControlEvents:UIControlEventTouchUpInside];
    [panel addSubview:cancelButton];

    UIView *verticalSeparator = [[UIView alloc] initWithFrame:CGRectMake(139.75, 90, 0.5, 28)];
    verticalSeparator.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.15];
    [panel addSubview:verticalSeparator];

    UIButton *confirmButton = [UIButton buttonWithType:UIButtonTypeSystem];
    confirmButton.frame = CGRectMake(140, 80, 140, 48);
    [confirmButton setTitle:@"确认" forState:UIControlStateNormal];
    confirmButton.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    confirmButton.tintColor = [UIColor systemBlueColor];
    [confirmButton addTarget:self action:@selector(handleConfirm) forControlEvents:UIControlEventTouchUpInside];
    [panel addSubview:confirmButton];
}

- (void)handleConfirm {
    NSString *text = [self.textField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    void (^completion)(NSString *) = self.completion;
    [self dismissInput];
    NSString *result = text.length > 0 ? text : nil;
    if (completion) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 300000000), dispatch_get_main_queue(), ^{
            completion(result);
        });
    }
}

- (void)handleCancel {
    void (^completion)(NSString *) = self.completion;
    [self dismissInput];
    if (completion) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 300000000), dispatch_get_main_queue(), ^{
            completion(nil);
        });
    }
}

- (void)dismissInput {
    if (self.textField.isFirstResponder) {
        [self.textField resignFirstResponder];
    }
    [self.textField endEditing:YES];
    [self.panel removeFromSuperview];
    self.completion = nil;
    self.hidden = YES;
    self.rootViewController = nil;
    _panel = nil;
    _textField = nil;
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self handleConfirm];
    return NO;
}

@end
