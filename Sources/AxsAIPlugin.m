#import "AxsAIPlugin.h"
#import "AxsAIStreamClient.h"
#import "SSResourceLoader.h"
#import "Snapper4Exports.h"

extern BOOL AxsGetPrefBool(NSString *key, BOOL defaultValue);
extern NSString *AxsGetPrefString(NSString *key, NSString *defaultValue);
extern NSData *AxsJPEGDataFromImage(UIImage *image, double maxLength);

@interface AxsResultWindow : UIWindow
+ (instancetype)ensuredWindowForMode:(NSInteger)mode delegate:(id<AxsResultWindowDelegate>)delegate storage:(AxsResultWindow * __strong *)storage;
- (void)showLoadingWithMessage:(NSString *)message;
- (void)showError:(NSString *)message;
- (void)showEmptyResult;
- (void)appendResult:(NSString *)text;
- (void)finishStreamingResult:(NSString *)text;
@end

@implementation AxsAIPlugin {
    AxsResultWindow *_resultWindow;
    NSInteger _toolIndex;
    AxsAIStreamClient *_streamClient;
}

- (instancetype)initWithToolIndex:(NSInteger)toolIndex {
    self = [super init];
    if (self) {
        _toolIndex = toolIndex;
    }
    return self;
}

- (BOOL)removeSnapAfterProcessing {
    return YES;
}

- (UIImage *)image {
    NSString *name = self.toolIndex == 0 ? @"huyi" : @"wenda";
    NSString *systemName = self.toolIndex == 0 ? @"sparkles" : @"questionmark.bubble";
    return [SSResourceLoader actionImageNamed:name fallbackSystemName:systemName];
}

- (UIImage *)imageForMenuAndSettings {
    return [self image];
}

- (NSString *)pluginIdentifier {
    return self.toolIndex == 0 ? @"com.axs.snapper4.ai1" : @"com.axs.snapper4.ai2";
}

- (BOOL)disabledInitially {
    return NO;
}

- (NSString *)name {
    return self.toolIndex == 0 ? @"Axs-互译" : @"Axs-问答";
}

- (void)processImage:(UIImage *)image {
    if (!image) {
        return;
    }
    if (!AxsGetPrefBool(kPrefPluginEnabled, YES)) {
        return;
    }
    NSString *baseURL = AxsGetPrefString(kPrefAIBaseURL, kDefaultAIBaseURL);
    NSString *apiKey = AxsGetPrefString(kPrefAIAPIKey, @"");
    NSString *model = AxsGetPrefString(kPrefAIModel, kDefaultAIModel);
    if (baseURL.length == 0 || apiKey.length == 0) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self showErrorWindow:@"请在设置中配置 AI API\n（设置 → Snapper4 → 扩展功能 → AI：Base URL + API Key）"];
        });
        return;
    }
    NSData *jpeg = AxsJPEGDataFromImage(image, 2097152.0);
    if (!jpeg) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self showErrorWindow:@"图片压缩失败"];
        });
        return;
    }
    if (self.toolIndex == 1 && AxsGetPrefBool(kPrefAIDialogMode, NO)) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self showQuestionInputDialogWithJpeg:jpeg baseURL:baseURL apiKey:apiKey model:model];
        });
        return;
    }
    NSString *promptKey = self.toolIndex == 0 ? kPrefAITool1Prompt : kPrefAITool2Prompt;
    NSString *promptDefault = self.toolIndex == 0 ? kDefaultAITool1Prompt : kDefaultAITool2Prompt;
    NSString *prompt = AxsGetPrefString(promptKey, promptDefault);
    [self startRequestWithJpeg:jpeg baseURL:baseURL apiKey:apiKey model:model prompt:prompt];
}

- (void)showQuestionInputDialogWithJpeg:(NSData *)jpeg baseURL:(NSString *)baseURL apiKey:(NSString *)apiKey model:(NSString *)model {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"对话问答"
                                                                     message:@"输入你的问题，AI 将结合区域截图内容进行分析回答"
                                                              preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.placeholder = @"请输入问题...";
        textField.clearButtonMode = UITextFieldViewModeWhileEditing;
        textField.keyboardType = UIKeyboardTypeDefault;
    }];
    __weak typeof(self) weakSelf = self;
    UIAlertAction *cancelAction = [UIAlertAction actionWithTitle:@"取消"
                                                             style:UIAlertActionStyleCancel
                                                           handler:^(UIAlertAction *action) {
        [weakSelf.streamClient cancel];
        weakSelf.streamClient = nil;
        weakSelf.resultWindow = nil;
    }];
    UIAlertAction *sendAction = [UIAlertAction actionWithTitle:@"发送"
                                                           style:UIAlertActionStyleDefault
                                                         handler:^(UIAlertAction *action) {
        NSString *text = alert.textFields.firstObject.text;
        text = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (text.length == 0) {
            text = @"";
        }
        NSString *prompt = AxsGetPrefString(kPrefAITool2Prompt, kDefaultAITool2Prompt);
        if (text.length != 0) {
            prompt = [prompt stringByAppendingFormat:@"\n\n用户针对截图的提问：%@", text];
        }
        [weakSelf startRequestWithJpeg:jpeg baseURL:baseURL apiKey:apiKey model:model prompt:prompt];
    }];
    [alert addAction:cancelAction];
    [alert addAction:sendAction];
    UIViewController *top = [self topMostViewController];
    if (!top) {
        NSString *prompt = AxsGetPrefString(kPrefAITool2Prompt, kDefaultAITool2Prompt);
        [self startRequestWithJpeg:jpeg baseURL:baseURL apiKey:apiKey model:model prompt:prompt];
    } else {
        [top presentViewController:alert animated:YES completion:nil];
    }
}

- (void)startRequestWithJpeg:(NSData *)jpeg baseURL:(NSString *)baseURL apiKey:(NSString *)apiKey model:(NSString *)model prompt:(NSString *)prompt {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self showLoadingWindow];
    });
    AxsAIStreamClient *client = [[AxsAIStreamClient alloc] init];
    client.sourceImageData = jpeg;
    self.streamClient = client;
    __weak typeof(self) weakSelf = self;
    [client requestWithBaseURL:baseURL apiKey:apiKey model:model prompt:prompt deltaHandler:^(NSString *delta) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf.resultWindow appendResult:delta];
        });
    } completion:^(NSString *resultText, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!error) {
                if (resultText.length == 0) {
                    [weakSelf showEmptyWindow];
                } else {
                    [weakSelf.resultWindow finishStreamingResult:resultText];
                }
            } else {
                [weakSelf showErrorWindow:error.localizedDescription];
            }
        });
    }];
}

- (UIViewController *)topMostViewController {
    UIWindow *window = [UIApplication sharedApplication].keyWindow;
    if (!window) {
        for (UIWindow *candidate in [UIApplication sharedApplication].windows) {
            if (candidate.isKeyWindow) {
                window = candidate;
                break;
            }
        }
    }
    UIViewController *controller = window.rootViewController;
    while (controller.presentedViewController) {
        controller = controller.presentedViewController;
    }
    return controller;
}

- (AxsResultWindow *)ensureResultWindow {
    NSInteger mode = self.toolIndex == 0 ? 2 : 3;
    return [AxsResultWindow ensuredWindowForMode:mode delegate:self storage:&_resultWindow];
}

- (void)showLoadingWindow {
    NSString *message = self.toolIndex == 0 ? @"AI 互译中..." : @"AI 问答中...";
    [[self ensureResultWindow] showLoadingWithMessage:message];
}

- (void)showErrorWindow:(NSString *)message {
    [[self ensureResultWindow] showError:message];
}

- (void)showEmptyWindow {
    [[self ensureResultWindow] showEmptyResult];
}

- (void)resultWindowDidDismiss:(AxsResultWindow *)window {
    [self.streamClient cancel];
    self.streamClient = nil;
    self.resultWindow = nil;
}

@end
