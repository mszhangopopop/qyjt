#import "AxsOCRPlugin.h"
#import "AxsResultWindow.h"
#import "AxsOCREngine.h"
#import "Snapper4Exports.h"

extern BOOL AxsGetPrefBool(NSString *key, BOOL defaultValue);
extern NSString *AxsGetPrefString(NSString *key, NSString *defaultValue);

@interface SSResourceLoader : NSObject
+ (UIImage *)actionImageNamed:(NSString *)name fallbackSystemName:(NSString *)systemName;
@end

@implementation AxsOCRPlugin

- (BOOL)removeSnapAfterProcessing {
    return YES;
}

- (UIImage *)image {
    return [SSResourceLoader actionImageNamed:@"ocr" fallbackSystemName:@"text.viewfinder"];
}

- (UIImage *)imageForMenuAndSettings {
    return [self image];
}

- (NSString *)pluginIdentifier {
    return @"com.axs.snapper4.ocr";
}

- (BOOL)disabledInitially {
    return NO;
}

- (NSString *)name {
    return @"Axs-OCR";
}

- (void)processImage:(UIImage *)image {
    if (!image) {
        return;
    }
    NSString *token = AxsGetPrefString(kPrefOCRToken, @"");
    if (![AxsOCREngine usesAIModel]) {
        if (token.length == 0) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [self showErrorWindow:@"请在设置中配置 PaddleOCR API Token\n（设置 → AxsOCR → API Token）"];
            });
            return;
        }
    } else if (AxsGetPrefString(kPrefAIAPIKey, @"").length == 0) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self showErrorWindow:@"请在设置中配置 AI 服务\n（设置 → AI服务 → AI互译与问答：Base URL + API Key）"];
        });
        return;
    }
    if (!AxsGetPrefBool(kPrefPluginEnabled, YES)) {
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        [self showLoadingWindow];
    });
    [AxsOCREngine recognizeImage:image withToken:token completion:^(NSString *text, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) {
                [self showErrorWindow:error.localizedDescription];
            } else if (text.length == 0) {
                [self showEmptyWindow];
            } else {
                [self showResultWindow:text];
            }
        });
    }];
}

- (void)showLoadingWindow {
    AxsResultWindow *window = [AxsResultWindow ensuredWindowForMode:0 delegate:self storage:&_resultWindow];
    [window showLoadingWithMessage:@"正在识别文字..."];
}

- (void)showErrorWindow:(NSString *)message {
    AxsResultWindow *window = [AxsResultWindow ensuredWindowForMode:0 delegate:self storage:&_resultWindow];
    [window showError:message];
}

- (void)showEmptyWindow {
    AxsResultWindow *window = [AxsResultWindow ensuredWindowForMode:0 delegate:self storage:&_resultWindow];
    [window showEmptyResult];
}

- (void)showResultWindow:(NSString *)text {
    AxsResultWindow *window = [AxsResultWindow ensuredWindowForMode:0 delegate:self storage:&_resultWindow];
    [window showResult:text];
}

- (void)resultWindowDidDismiss:(AxsResultWindow *)window {
    [AxsOCREngine cancelCurrentTask];
    self.resultWindow = nil;
}

@end
