#import "AxsSileoGestureTarget.h"
#import "AxsResultWindow.h"
#import "AxsSnapper4Translator.h"
#import "Snapper4Exports.h"

extern BOOL AxsGetPrefBool(NSString *key, BOOL defaultValue);
extern NSString *AxsGetPrefString(NSString *key, NSString *defaultValue);

extern __attribute__((visibility("hidden"))) AxsResultWindow *AxsSileoSharedResultWindow;
extern __attribute__((visibility("hidden"))) AxsSnapper4Translator *AxsSileoSharedTranslator;
@class AxsAIStreamClient;
extern __attribute__((visibility("hidden"))) AxsAIStreamClient *AxsSileoSharedAIClient;
extern __attribute__((visibility("hidden"))) AxsResultWindow *AxsSileoResultWindowWithMode(NSInteger mode);

@interface AxsAIStreamClient : NSObject
- (void)cancel;
- (void)requestTextWithBaseURL:(NSString *)baseURL apiKey:(NSString *)apiKey model:(NSString *)model prompt:(NSString *)prompt userText:(NSString *)userText deltaHandler:(void (^)(NSString *delta))deltaHandler completion:(void (^)(NSString *text, NSError *error))completion;
@end

@implementation AxsSileoGestureTarget

- (instancetype)initWithView:(UIView *)view {
    self = [super init];
    if (self) {
        _view = view;
    }
    return self;
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateBegan) {
        return;
    }
    UIView *view = self.view;
    if (!view || !AxsGetPrefBool(kPrefSileoLongPressEnabled, YES)) {
        return;
    }
    NSString *text = view.accessibilityLabel;
    if (text.length == 0) {
        NSAttributedString *attributedText = view.accessibilityAttributedLabel;
        if (attributedText.length == 0) {
            NSMutableString *collectedText = [NSMutableString string];
            for (UIView *subview in view.subviews) {
                NSString *subviewText = nil;
                if ([subview isKindOfClass:[UILabel class]]) {
                    subviewText = [(UILabel *)subview text];
                } else if ([subview isKindOfClass:[UITextView class]]) {
                    subviewText = [(UITextView *)subview text];
                }
                if (subviewText.length != 0) {
                    if (collectedText.length != 0) {
                        [collectedText appendString:@"\n"];
                    }
                    [collectedText appendString:subviewText];
                }
            }
            text = collectedText.length != 0 ? [collectedText copy] : nil;
        } else {
            text = attributedText.string;
        }
    }
    text = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (text.length == 0) {
        return;
    }
    NSString *provider = AxsGetPrefString(kPrefSileoTranslationProvider, kDefaultSileoTranslationProvider);
    [AxsSileoSharedTranslator axs_snapper4_cancel];
    [AxsSileoSharedAIClient cancel];
    if (![provider isEqualToString:@"ai"]) {
        UIViewController *rootViewController = view.window.rootViewController;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!AxsSileoSharedTranslator) {
                AxsSileoSharedTranslator = [[AxsSnapper4Translator alloc] init];
            }
            BOOL usesSystemTranslation = [AxsSileoSharedTranslator axs_snapper4_usesSystemTranslation];
            if (!usesSystemTranslation) {
                [AxsSileoResultWindowWithMode(1) showLoadingWithMessage:@"正在翻译..."];
            } else {
                AxsSileoSharedResultWindow.hidden = YES;
                AxsSileoSharedResultWindow.resultDelegate = nil;
                AxsSileoSharedResultWindow = nil;
            }
            [AxsSileoSharedTranslator axs_snapper4_translateText:text fromController:rootViewController completion:^(NSString *result, NSString *engineDisplayName, NSError *error) {
                if (error || !usesSystemTranslation) {
                    AxsResultWindow *window = AxsSileoResultWindowWithMode(1);
                    if (!error) {
                        if (result.length == 0) {
                            if (!usesSystemTranslation) {
                                [window showEmptyResult];
                            }
                        } else {
                            [window showResult:result sourceText:text];
                        }
                    } else {
                        [window showError:error.localizedDescription];
                    }
                }
            }];
        });
    } else {
        NSString *baseURL = AxsGetPrefString(kPrefAIBaseURL, kDefaultAIBaseURL);
        NSString *apiKey = AxsGetPrefString(kPrefAIAPIKey, @"");
        NSString *model = AxsGetPrefString(kPrefAIModel, kDefaultAIModel);
        if (baseURL.length == 0 || apiKey.length == 0) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [AxsSileoResultWindowWithMode(2) showError:@"请在设置中配置 AI API\n（设置 → Snapper4 → 扩展功能 → AI）"];
            });
        } else {
            NSString *prompt = AxsGetPrefString(kPrefAITool1Prompt, kDefaultAITool1Prompt);
            dispatch_async(dispatch_get_main_queue(), ^{
                [AxsSileoResultWindowWithMode(2) showLoadingWithMessage:@"AI 翻译中..."];
            });
            AxsSileoSharedAIClient = [[AxsAIStreamClient alloc] init];
            [AxsSileoSharedAIClient requestTextWithBaseURL:baseURL apiKey:apiKey model:model prompt:prompt userText:text deltaHandler:^(NSString *delta) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [AxsSileoResultWindowWithMode(2) appendResult:delta];
                });
            } completion:^(NSString *resultText, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    AxsResultWindow *window = AxsSileoResultWindowWithMode(2);
                    if (!error) {
                        if (resultText.length == 0) {
                            [window showEmptyResult];
                        } else {
                            [window finishStreamingResult:resultText];
                        }
                    } else {
                        [window showError:error.localizedDescription];
                    }
                });
            }];
        }
    }
}

@end
