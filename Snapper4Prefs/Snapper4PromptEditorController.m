#import "Snapper4PromptEditorController.h"
#import <CoreFoundation/CoreFoundation.h>

@implementation Snapper4PromptEditorController

- (instancetype)initWithTitle:(NSString *)title prefKey:(NSString *)prefKey domain:(NSString *)domain defaultText:(NSString *)defaultText {
    self = [super init];
    if (self) {
        self.title = title;
        _prefKey = [prefKey copy];
        _domain = [domain copy];
        _defaultText = [defaultText copy];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    UIColor *backgroundColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
        return traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor blackColor] : [UIColor whiteColor];
    }];
    UIColor *textColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
        return traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor whiteColor] : [UIColor blackColor];
    }];
    self.view.backgroundColor = backgroundColor;
    UIBarButtonItem *resetItem = [[UIBarButtonItem alloc] initWithTitle:@"重置" style:UIBarButtonItemStylePlain target:self action:@selector(resetTapped)];
    UIBarButtonItem *saveItem = [[UIBarButtonItem alloc] initWithTitle:@"保存" style:UIBarButtonItemStyleDone target:self action:@selector(saveTapped)];
    self.navigationItem.rightBarButtonItems = @[ saveItem, resetItem ];
    self.textView = [[UITextView alloc] initWithFrame:self.view.bounds];
    self.textView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.textView.font = [UIFont systemFontOfSize:16.0];
    self.textView.textColor = textColor;
    self.textView.backgroundColor = backgroundColor;
    self.textView.textContainerInset = UIEdgeInsetsMake(16.0, 12.0, 16.0, 12.0);
    self.textView.autocorrectionType = UITextAutocorrectionTypeNo;
    self.textView.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.textView.alwaysBounceVertical = YES;
    self.textView.delegate = self;
    [self.view addSubview:self.textView];
    NSString *value = [self readValueForKey:self.prefKey];
    if (value == nil) {
        value = self.defaultText;
    }
    self.textView.text = value;
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(keyboardWillChange:)
                                                 name:UIKeyboardWillChangeFrameNotification
                                               object:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)saveTapped {
    NSString *text = [self.textView.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (text.length != 0) {
        [self writeValue:text forKey:self.prefKey];
    }
    if (self.navigationController.viewControllers.count < 2) {
        [self dismissViewControllerAnimated:YES completion:nil];
    } else {
        [self.navigationController popViewControllerAnimated:YES];
    }
}

- (void)resetTapped {
    self.textView.text = self.defaultText;
}

- (void)keyboardWillChange:(NSNotification *)notification {
    CGRect keyboardFrame = [notification.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect convertedFrame = [self.view convertRect:keyboardFrame fromView:nil];
    CGFloat bottom = 0;
    if (convertedFrame.origin.y < self.view.bounds.size.height) {
        bottom = self.view.bounds.size.height - convertedFrame.origin.y;
    }
    UIEdgeInsets insets = self.textView.contentInset;
    insets.bottom = bottom;
    self.textView.contentInset = insets;
    self.textView.verticalScrollIndicatorInsets = insets;
}

- (NSString *)readValueForKey:(NSString *)key {
    CFPreferencesAppSynchronize((__bridge CFStringRef)self.domain);
    CFTypeRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key, (__bridge CFStringRef)self.domain);
    if (value != NULL) {
        if (CFGetTypeID(value) == CFStringGetTypeID()) {
            NSString *string = CFBridgingRelease(value);
            if (string.length != 0) {
                return string;
            }
            return nil;
        }
        CFRelease(value);
    }
    return nil;
}

- (void)writeValue:(NSString *)value forKey:(NSString *)key {
    CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)value, (__bridge CFStringRef)self.domain);
    CFPreferencesAppSynchronize((__bridge CFStringRef)self.domain);
    NSString *notification = [NSString stringWithFormat:@"%@/saved", self.domain];
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         (__bridge CFStringRef)notification,
                                         NULL, NULL, true);
}

@end
