#import "AxsTranslatePlugin.h"
#import "AxsResultWindow.h"
#import "AxsSnapper4Translator.h"
#import "AxsOCREngine.h"
#import "AxsTranslateEngine.h"
#import "AxsLanguageDetector.h"
#import "Snapper4Exports.h"

extern BOOL AxsGetPrefBool(NSString *key, BOOL defaultValue);
extern NSString *AxsGetPrefString(NSString *key, NSString *defaultValue);

@interface SSResourceLoader : NSObject
+ (UIImage *)actionImageNamed:(NSString *)name fallbackSystemName:(NSString *)systemName;
@end

@interface AxsTranslatePlugin ()
- (void)axs_snapper4_translateRecognizedText:(NSString *)text generation:(NSUInteger)generation;
- (void)axs_snapper4_translateBaiduImage:(UIImage *)image generation:(NSUInteger)generation;
@end

@implementation AxsTranslatePlugin

- (BOOL)removeSnapAfterProcessing {
    return YES;
}

- (UIImage *)image {
    return [SSResourceLoader actionImageNamed:@"trans" fallbackSystemName:@"character.book.closed"];
}

- (UIImage *)imageForMenuAndSettings {
    return [self image];
}

- (NSString *)pluginIdentifier {
    return @"com.axs.snapper4.translate";
}

- (BOOL)disabledInitially {
    return NO;
}

- (NSString *)name {
    return @"Axs-翻译";
}

- (void)processImage:(UIImage *)image {
    if (image && AxsGetPrefBool(kPrefPluginEnabled, YES)) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self.translator axs_snapper4_cancel];
            [AxsTranslateEngine cancelCurrentTask];
            if (!self.translator) {
                self.translator = [[AxsSnapper4Translator alloc] init];
            }
            NSUInteger generation = ++self.requestGeneration;
            AxsResultWindow *window = [AxsResultWindow ensuredWindowForMode:1 delegate:self storage:&_resultWindow];
            if ([self.translator axs_snapper4_usesBaiduImageTranslation]) {
                [self axs_snapper4_translateBaiduImage:image generation:generation];
                return;
            }
            NSString *token = AxsGetPrefString(kPrefOCRToken, @"");
            if (![AxsOCREngine usesAIModel]) {
                if (token.length == 0) {
                    [window showError:@"请在设置 → Snapper4 → AI服务 → 文字识别 (OCR) 中配置 API Token"];
                    return;
                }
            } else {
                if (AxsGetPrefString(kPrefAIAPIKey, @"").length == 0) {
                    [window showError:@"请在设置 → Snapper4 → AI服务 → AI互译与问答中配置 Base URL 和 API Key"];
                    return;
                }
            }
            [window showLoadingWithMessage:@"正在识别文字..."];
            [AxsOCREngine recognizeImage:image withToken:token completion:^(NSString *text, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (generation != self.requestGeneration) {
                        return;
                    }
                    if (error) {
                        [window showError:[NSString stringWithFormat:@"OCR 识别失败：%@", error.localizedDescription]];
                        return;
                    }
                    if (text.length == 0) {
                        [window showError:@"未识别到文字内容，无法翻译\n请确认截图包含清晰文字"];
                        return;
                    }
                    [self axs_snapper4_translateRecognizedText:text generation:generation];
                });
            }];
        });
    }
}

- (void)axs_snapper4_translateRecognizedText:(NSString *)text generation:(NSUInteger)generation {
    if (generation != self.requestGeneration) {
        return;
    }
    BOOL usesSystemTranslation = [self.translator axs_snapper4_usesSystemTranslation];
    AxsResultWindow *window = self.resultWindow;
    if (!usesSystemTranslation) {
        [window showLoadingWithMessage:[NSString stringWithFormat:@"%@中...", [self.translator axs_snapper4_engineDisplayName]]];
    } else {
        window.hidden = YES;
        window.resultDelegate = nil;
        self.resultWindow = nil;
    }
    [self.translator axs_snapper4_translateText:text fromController:nil completion:^(NSString *result, NSString *engineDisplayName, NSError *error) {
        if (generation == self.requestGeneration && (error || !usesSystemTranslation)) {
            AxsResultWindow *window = [AxsResultWindow ensuredWindowForMode:1 delegate:self storage:&_resultWindow];
            if (!error) {
                if (result.length == 0) {
                    [window showEmptyResult];
                } else {
                    [window showResult:result sourceText:text];
                }
            } else {
                [window showError:error.localizedDescription];
            }
        }
    }];
}

- (void)axs_snapper4_translateBaiduImage:(UIImage *)image generation:(NSUInteger)generation {
    NSString *appid = [AxsGetPrefString(kPrefBaiduTranslateAppID, @"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *appKey = [AxsGetPrefString(kPrefBaiduTranslateAppKey, @"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    AxsResultWindow *window = self.resultWindow;
    if (appid.length == 0 || appKey.length == 0) {
        [window showError:@"请在设置 → Snapper4 → AI服务 → 翻译中填写百度 AppID 和密钥"];
        return;
    }
    NSString *secondLanguage = [AxsSnapper4Translator axs_snapper4_normalizedLanguage:AxsGetPrefString(kPrefTranslateSecondLanguage, kDefaultSecondLanguage)];
    [window showLoadingWithMessage:@"正在使用百度图片翻译..."];
    NSDictionary<NSString *, NSString *> *languageMap = @{
        @"ar": @"ara",
        @"es": @"spa",
        @"fr": @"fra",
        @"ja": @"jp",
        @"ko": @"kor",
        @"vi": @"vie",
        @"zh-hant": @"cht",
    };
    NSString *toLang = languageMap[secondLanguage] ?: secondLanguage;
    [AxsTranslateEngine translateImage:image fromLang:@"auto" toLang:toLang appid:appid appKey:appKey completion:^(NSString *sumSrc, NSString *resultText, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (generation != self.requestGeneration) {
                return;
            }
            if (!error) {
                NSString *firstLanguage = [AxsSnapper4Translator axs_snapper4_normalizedLanguage:AxsGetPrefString(kPrefTranslateFirstLanguage, kDefaultFirstLanguage)];
                if ([firstLanguage isEqualToString:@"zh"] && [AxsLanguageDetector isPredominantlyChinese:sumSrc] && resultText.length > 0) {
                    [window showResult:resultText sourceText:sumSrc];
                } else if (sumSrc.length == 0) {
                    [window showEmptyResult];
                } else {
                    [self axs_snapper4_translateRecognizedText:sumSrc generation:generation];
                }
            } else {
                [window showError:error.localizedDescription];
            }
        });
    }];
}

- (void)resultWindowWillDismiss:(AxsResultWindow *)window {
    self.requestGeneration += 1;
    [AxsOCREngine cancelCurrentTask];
    [AxsTranslateEngine cancelCurrentTask];
    [self.translator axs_snapper4_cancel];
}

- (void)resultWindowDidDismiss:(AxsResultWindow *)window {
    if (self.resultWindow == window) {
        self.resultWindow = nil;
    }
}

@end
