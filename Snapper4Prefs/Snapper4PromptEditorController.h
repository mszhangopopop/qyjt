#import <UIKit/UIKit.h>

@interface Snapper4PromptEditorController : UIViewController <UITextViewDelegate>

@property (nonatomic, copy) NSString *prefKey;
@property (nonatomic, copy) NSString *domain;
@property (nonatomic, copy) NSString *defaultText;
@property (nonatomic, strong) UITextView *textView;

- (instancetype)initWithTitle:(NSString *)title prefKey:(NSString *)prefKey domain:(NSString *)domain defaultText:(NSString *)defaultText;
- (void)saveTapped;
- (void)resetTapped;
- (void)keyboardWillChange:(NSNotification *)notification;
- (NSString *)readValueForKey:(NSString *)key;
- (void)writeValue:(NSString *)value forKey:(NSString *)key;

@end
