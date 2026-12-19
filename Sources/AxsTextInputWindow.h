#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface AxsTextInputWindow : UIWindow <UITextFieldDelegate>

@property (nonatomic, strong, nullable) UIView *panel;
@property (nonatomic, strong, nullable) UITextField *textField;
@property (nonatomic, copy, nullable) void (^completion)(NSString * _Nullable text);

+ (instancetype)inputWindowWithScene:(nullable UIWindowScene *)scene;
- (void)presentWithCompletion:(void (^)(NSString * _Nullable text))completion;

@end

NS_ASSUME_NONNULL_END
