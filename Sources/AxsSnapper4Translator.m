#import "AxsSnapper4Translator.h"
#import "AxsSnapper4TranslationDismissObserver.h"
#import "Snapper4Exports.h"
#import <CommonCrypto/CommonDigest.h>
#import <NaturalLanguage/NaturalLanguage.h>
#import <dlfcn.h>

extern NSString *AxsGetPrefString(NSString *key, NSString *defaultValue);
extern BOOL AxsGetPrefBool(NSString *key, BOOL defaultValue);

@interface LTUITranslationViewController : UIViewController
+ (BOOL)isAvailable;
@property (nonatomic, copy) NSAttributedString *text;
@end

typedef void (^AxsSnapper4ChunkCompletion)(NSString * _Nullable result, NSError * _Nullable error);
typedef void (^AxsSnapper4ChunkExecutor)(NSString *chunk, AxsSnapper4ChunkCompletion chunkCompletion);
typedef void (^AxsSnapper4RequestCompletion)(NSDictionary * _Nullable json, NSInteger statusCode, NSError * _Nullable error);

@interface AxsSnapper4Translator ()
- (void)axs_snapper4_presentSystemTranslationForText:(NSString *)text fromController:(UIViewController *)controller completion:(void (^)(NSError * _Nullable error))completion;
- (void)axs_snapper4_releaseSystemWindow;
- (void)axs_snapper4_sendRequest:(NSURLRequest *)request completion:(AxsSnapper4RequestCompletion)completion;
- (void)axs_snapper4_translateInChunks:(NSArray<NSString *> *)chunks indexes:(NSMutableArray<NSString *> *)results executor:(AxsSnapper4ChunkExecutor)executor completion:(AxsSnapper4TranslatorCompletion)completion;
- (void)axs_snapper4_translateWithBaidu:(NSString *)text target:(NSString *)target completion:(AxsSnapper4TranslatorCompletion)completion;
- (NSString *)axs_snapper4_baiduMessageForCode:(NSString *)code fallback:(id)fallback;
- (void)axs_snapper4_translateWithYoudao:(NSString *)text target:(NSString *)target completion:(AxsSnapper4TranslatorCompletion)completion;
- (NSString *)axs_snapper4_youdaoMessageForCode:(NSString *)code;
- (void)axs_snapper4_translateWithDeepL:(NSString *)text target:(NSString *)target completion:(AxsSnapper4TranslatorCompletion)completion;
@end

static NSError *AxsSnapper4TranslatorError(NSInteger code, NSString *message) {
    return [NSError errorWithDomain:@"AxsSnapper4Translate" code:code userInfo:@{NSLocalizedDescriptionKey: message ?: @"翻译失败"}];
}

static NSString *AxsSnapper4PercentEncode(NSString *string) {
    static NSCharacterSet *allowedCharacters;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        allowedCharacters = [NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~"];
    });
    return [string stringByAddingPercentEncodingWithAllowedCharacters:allowedCharacters] ?: @"";
}

static NSString *AxsSnapper4HexString(const unsigned char *bytes, NSUInteger length) {
    NSMutableString *hex = [NSMutableString stringWithCapacity:length * 2];
    for (NSUInteger i = 0; i < length; i++) {
        [hex appendFormat:@"%02x", bytes[i]];
    }
    return hex;
}

static NSArray<NSString *> *AxsSnapper4TextChunks(NSString *text, NSUInteger limit) {
    NSMutableArray<NSString *> *chunks = [NSMutableArray array];
    NSUInteger length = text.length;
    if (length > 0) {
        NSUInteger start = 0;
        do {
            NSUInteger remaining = length - start;
            NSUInteger chunkLength = remaining < limit ? remaining : limit;
            NSUInteger end = start + chunkLength;
            if (end < length) {
                NSRange newlineRange = [text rangeOfString:@"\n" options:NSBackwardsSearch range:NSMakeRange(start, chunkLength)];
                if (newlineRange.location != NSNotFound) {
                    chunkLength = (newlineRange.location - start) + newlineRange.length;
                }
                unichar lastCharacter = [text characterAtIndex:start + chunkLength - 1];
                if ((lastCharacter & 0xfc00) == 0xd800) {
                    chunkLength -= 1;
                }
                end = start + chunkLength;
            }
            [chunks addObject:[text substringWithRange:NSMakeRange(start, chunkLength)]];
            start = end;
        } while (start < length);
    }
    if (chunks.count == 0) {
        return @[text ?: @""];
    }
    return chunks;
}

@implementation AxsSnapper4Translator

- (void)axs_snapper4_cancel {
    self.axs_snapper4_generation += 1;
    [self.axs_snapper4_task cancel];
    self.axs_snapper4_task = nil;
    if (self.axs_snapper4_systemSheet.presentingViewController) {
        [self.axs_snapper4_systemSheet dismissViewControllerAnimated:NO completion:nil];
    }
    [self axs_snapper4_releaseSystemWindow];
}

- (NSInteger)axs_snapper4_engine {
    NSString *engine = AxsGetPrefString(@"TranslationEngine", @"apple");
    if ([engine isEqualToString:@"baidu"]) {
        return 1;
    }
    if ([engine isEqualToString:@"youdao"]) {
        return 2;
    }
    if ([engine isEqualToString:@"deepl"]) {
        return 3;
    }
    return 0;
}

- (NSString *)axs_snapper4_engineDisplayName {
    switch ([self axs_snapper4_engine]) {
        case 1:
            return @"百度翻译";
        case 2:
            return @"有道翻译";
        case 3:
            return @"DeepL";
        default:
            return @"Apple 翻译";
    }
}

- (BOOL)axs_snapper4_usesSystemTranslation {
    return [self axs_snapper4_engine] == 0;
}

- (BOOL)axs_snapper4_usesBaiduImageTranslation {
    if ([self axs_snapper4_engine] == 1) {
        return AxsGetPrefBool(kPrefTranslateUseImageChannel, NO);
    }
    return NO;
}

+ (NSString *)axs_snapper4_normalizedLanguage:(NSString *)language {
    NSString *normalized = [(language ?: @"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].lowercaseString;
    if (normalized.length == 0) {
        return @"zh";
    }
    if ([normalized hasPrefix:@"zh-hant"] || [normalized hasPrefix:@"zh-tw"] || [normalized hasPrefix:@"zh-hk"] || [normalized isEqualToString:@"cht"]) {
        return @"zh-hant";
    }
    if ([normalized hasPrefix:@"zh"] || [normalized isEqualToString:@"chs"]) {
        return @"zh";
    }
    if ([normalized hasPrefix:@"en"]) {
        return @"en";
    }
    if ([normalized hasPrefix:@"ja"] || [normalized isEqualToString:@"jp"]) {
        return @"ja";
    }
    if ([normalized hasPrefix:@"ko"] || [normalized isEqualToString:@"kr"]) {
        return @"ko";
    }
    NSDictionary<NSString *, NSString *> *aliases = @{
        @"ara": @"ar",
        @"fra": @"fr",
        @"kor": @"ko",
        @"spa": @"es",
        @"vie": @"vi",
    };
    NSString *alias = aliases[normalized];
    if (alias) {
        return alias;
    }
    NSRange dashRange = [normalized rangeOfString:@"-"];
    if (dashRange.location != NSNotFound) {
        return [normalized substringToIndex:dashRange.location];
    }
    return normalized;
}

- (void)axs_snapper4_translateText:(NSString *)text fromController:(UIViewController *)controller completion:(AxsSnapper4TranslatorCompletion)completion {
    [self axs_snapper4_cancel];
    NSUInteger generation = self.axs_snapper4_generation;
    AxsSnapper4TranslatorCompletion wrapper = ^(NSString *translatedText, NSString *engineDisplayName, NSError *error) {
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (generation == self.axs_snapper4_generation) {
                    completion(translatedText, engineDisplayName, error);
                }
            });
        }
    };
    NSString *trimmedText = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmedText.length == 0) {
        wrapper(nil, nil, AxsSnapper4TranslatorError(1, @"没有可翻译的文本"));
        return;
    }
    NSString *engineDisplayName = [self axs_snapper4_engineDisplayName];
    NSInteger engine = [self axs_snapper4_engine];
    if (engine == 0) {
        [self axs_snapper4_presentSystemTranslationForText:trimmedText fromController:controller completion:^(NSError *error) {
            wrapper(nil, error ? nil : engineDisplayName, error);
        }];
        return;
    }
    NSString *firstLanguage = [AxsSnapper4Translator axs_snapper4_normalizedLanguage:AxsGetPrefString(kPrefTranslateFirstLanguage, kDefaultFirstLanguage)];
    NSString *secondLanguage = [AxsSnapper4Translator axs_snapper4_normalizedLanguage:AxsGetPrefString(kPrefTranslateSecondLanguage, kDefaultSecondLanguage)];
    NSString *dominantLanguage = [NLLanguageRecognizer dominantLanguageForString:trimmedText];
    if (dominantLanguage.length == 0 || [dominantLanguage isEqualToString:NLLanguageUndetermined]) {
        wrapper(nil, nil, AxsSnapper4TranslatorError(6, @"无法识别原文语言"));
        return;
    }
    NSString *sourceLanguage = [AxsSnapper4Translator axs_snapper4_normalizedLanguage:dominantLanguage];
    NSString *targetLanguage = [sourceLanguage isEqualToString:firstLanguage] ? secondLanguage : firstLanguage;
    if ([targetLanguage isEqualToString:firstLanguage] && [firstLanguage isEqualToString:secondLanguage]) {
        wrapper(nil, nil, AxsSnapper4TranslatorError(6, @"请在设置中选择不同的翻译语言"));
        return;
    }
    if (engine == 3) {
        [self axs_snapper4_translateWithDeepL:trimmedText target:targetLanguage completion:wrapper];
    } else if (engine == 2) {
        [self axs_snapper4_translateWithYoudao:trimmedText target:targetLanguage completion:wrapper];
    } else if (engine == 1) {
        [self axs_snapper4_translateWithBaidu:trimmedText target:targetLanguage completion:wrapper];
    }
}

- (void)axs_snapper4_presentSystemTranslationForText:(NSString *)text fromController:(UIViewController *)controller completion:(void (^)(NSError * _Nullable))completion {
    NSUInteger generation = self.axs_snapper4_generation;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (generation != self.axs_snapper4_generation) {
            return;
        }
        static void *frameworkHandle;
        static dispatch_once_t onceToken;
        dispatch_once(&onceToken, ^{
            frameworkHandle = dlopen("/System/Library/PrivateFrameworks/TranslationUIServices.framework/TranslationUIServices", RTLD_LAZY);
        });
        Class sheetClass = NSClassFromString(@"LTUITranslationViewController");
        if (!frameworkHandle || !sheetClass || ![sheetClass respondsToSelector:@selector(isAvailable)] || ![sheetClass isAvailable]) {
            completion(AxsSnapper4TranslatorError(7, @"系统翻译面板不可用"));
            return;
        }
        UIViewController *presenter = controller;
        if (presenter.viewIfLoaded.window == nil) {
            UIWindowScene *scene = SSActiveWindowScene();
            UIWindow *window;
            CGRect frame;
            if (scene) {
                window = [[UIWindow alloc] initWithWindowScene:scene];
                frame = scene.coordinateSpace.bounds;
            } else {
                window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
                frame = [UIScreen mainScreen].bounds;
            }
            window.frame = frame;
            window.windowLevel = SSOverlayWindowLevel() + 1.0;
            window.backgroundColor = [UIColor clearColor];
            NSArray<UIWindow *> *windows = scene ? scene.windows : [UIApplication sharedApplication].windows;
            for (UIWindow *candidate in windows) {
                if (candidate.isKeyWindow && !candidate.isHidden) {
                    self.axs_snapper4_previousKeyWindow = candidate;
                    break;
                }
            }
            UIViewController *rootViewController = [[UIViewController alloc] init];
            rootViewController.view.backgroundColor = [UIColor clearColor];
            window.rootViewController = rootViewController;
            self.axs_snapper4_systemWindow = window;
            [window makeKeyAndVisible];
            presenter = rootViewController;
        }
        while (presenter.presentedViewController) {
            presenter = presenter.presentedViewController;
        }
        if (presenter.viewIfLoaded.window == nil || presenter.isBeingDismissed || presenter.isBeingPresented) {
            [self axs_snapper4_releaseSystemWindow];
            completion(AxsSnapper4TranslatorError(7, @"当前界面无法打开系统翻译面板"));
            return;
        }
        LTUITranslationViewController *sheet = [[sheetClass alloc] init];
        if (!sheet) {
            [self axs_snapper4_releaseSystemWindow];
            completion(AxsSnapper4TranslatorError(7, @"无法创建系统翻译面板"));
            return;
        }
        sheet.text = [[NSAttributedString alloc] initWithString:text];
        self.axs_snapper4_systemSheet = sheet;
        __weak typeof(self) weakSelf = self;
        __weak LTUITranslationViewController *weakSheet = sheet;
        AxsSnapper4TranslationDismissObserver *observer = [[AxsSnapper4TranslationDismissObserver alloc] init];
        observer.axs_snapper4_sheet = sheet;
        observer.axs_snapper4_didDismiss = ^{
            __strong typeof(weakSelf) self = weakSelf;
            if (self.axs_snapper4_systemSheet == weakSheet) {
                [self axs_snapper4_releaseSystemWindow];
            }
        };
        [sheet addChildViewController:observer];
        observer.view.frame = CGRectZero;
        [sheet.view addSubview:observer.view];
        [observer didMoveToParentViewController:sheet];
        sheet.presentationController.delegate = self;
        if (sheet.popoverPresentationController) {
            sheet.popoverPresentationController.sourceView = presenter.view;
            CGRect bounds = presenter.view.bounds;
            sheet.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds), 1, 1);
        }
        [presenter presentViewController:sheet animated:YES completion:^{
            sheet.presentationController.delegate = self;
            completion(nil);
        }];
    });
}

- (void)presentationControllerDidDismiss:(UIPresentationController *)presentationController {
    if (presentationController.presentedViewController == self.axs_snapper4_systemSheet) {
        [self axs_snapper4_releaseSystemWindow];
    }
}

- (void)axs_snapper4_releaseSystemWindow {
    UIWindow *window = self.axs_snapper4_systemWindow;
    BOOL wasKeyWindow = window.isKeyWindow;
    window.hidden = YES;
    window.rootViewController = nil;
    self.axs_snapper4_systemWindow = nil;
    self.axs_snapper4_systemSheet = nil;
    if (wasKeyWindow && self.axs_snapper4_previousKeyWindow && !self.axs_snapper4_previousKeyWindow.isHidden) {
        [self.axs_snapper4_previousKeyWindow makeKeyWindow];
    }
    self.axs_snapper4_previousKeyWindow = nil;
}

- (void)axs_snapper4_sendRequest:(NSURLRequest *)request completion:(AxsSnapper4RequestCompletion)completion {
    NSUInteger generation = self.axs_snapper4_generation;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (generation != self.axs_snapper4_generation) {
                return;
            }
            self.axs_snapper4_task = nil;
            if (error) {
                completion(nil, 0, AxsSnapper4TranslatorError(3, [NSString stringWithFormat:@"网络请求失败：%@", error.localizedDescription ?: @"未知错误"]));
                return;
            }
            NSInteger statusCode = [(NSHTTPURLResponse *)response statusCode];
            if (data.length == 0) {
                completion(nil, statusCode, AxsSnapper4TranslatorError(6, @"翻译服务无响应，请检查网络"));
                return;
            }
            id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            if (![json isKindOfClass:[NSDictionary class]]) {
                NSString *message = statusCode == 403 ? @"翻译服务被拦截（HTTP 403），请换网络或检查代理" : [NSString stringWithFormat:@"翻译返回格式异常（HTTP %ld）", (long)statusCode];
                completion(nil, statusCode, AxsSnapper4TranslatorError(5, message));
                return;
            }
            NSDictionary *dictionary = json;
            if (statusCode >= 200 && statusCode < 300) {
                completion(dictionary, statusCode, nil);
                return;
            }
            NSString *message = [dictionary[@"message"] isKindOfClass:[NSString class]] ? dictionary[@"message"] : nil;
            if (!message) {
                message = [NSString stringWithFormat:@"翻译服务请求失败（HTTP %ld）", (long)statusCode];
            }
            completion(nil, statusCode, AxsSnapper4TranslatorError(6, message));
        });
    }];
    self.axs_snapper4_task = task;
    [task resume];
}

- (void)axs_snapper4_translateInChunks:(NSArray<NSString *> *)chunks indexes:(NSMutableArray<NSString *> *)results executor:(AxsSnapper4ChunkExecutor)executor completion:(AxsSnapper4TranslatorCompletion)completion {
    if (results.count < chunks.count) {
        NSString *chunk = chunks[results.count];
        executor(chunk, ^(NSString *result, NSError *error) {
            if (error) {
                completion(nil, nil, error);
                return;
            }
            NSString *sourceChunk = chunks[results.count];
            if ([sourceChunk hasSuffix:@"\n"] && ![result hasSuffix:@"\n"]) {
                result = [(result ?: @"") stringByAppendingString:@"\n"];
            }
            [results addObject:result ?: @""];
            [self axs_snapper4_translateInChunks:chunks indexes:results executor:executor completion:completion];
        });
    } else {
        completion([results componentsJoinedByString:@""], [self axs_snapper4_engineDisplayName], nil);
    }
}

- (void)axs_snapper4_translateWithBaidu:(NSString *)text target:(NSString *)target completion:(AxsSnapper4TranslatorCompletion)completion {
    NSString *appID = [AxsGetPrefString(kPrefBaiduTranslateAppID, @"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *appKey = [AxsGetPrefString(kPrefBaiduTranslateAppKey, @"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (appID.length == 0 || appKey.length == 0) {
        completion(nil, nil, AxsSnapper4TranslatorError(2, @"未填写百度翻译配置（AppID / 密钥），不是智能云 OCR 的 Key"));
        return;
    }
    NSDictionary<NSString *, NSString *> *languageMap = @{
        @"ar": @"ara",
        @"de": @"de",
        @"en": @"en",
        @"es": @"spa",
        @"fr": @"fra",
        @"id": @"id",
        @"it": @"it",
        @"ja": @"jp",
        @"ko": @"kor",
        @"nl": @"nl",
        @"pl": @"pl",
        @"pt": @"pt",
        @"ru": @"ru",
        @"th": @"th",
        @"tr": @"tr",
        @"vi": @"vie",
        @"zh": @"zh",
        @"zh-hant": @"cht",
    };
    NSString *baiduTarget = languageMap[target];
    if (baiduTarget.length == 0) {
        completion(nil, nil, AxsSnapper4TranslatorError(6, [NSString stringWithFormat:@"百度翻译不支持目标语言：%@", target]));
        return;
    }
    NSArray<NSString *> *chunks = AxsSnapper4TextChunks(text, 3000);
    __weak typeof(self) weakSelf = self;
    [self axs_snapper4_translateInChunks:chunks indexes:[NSMutableArray array] executor:^(NSString *chunk, AxsSnapper4ChunkCompletion chunkCompletion) {
        NSString *salt = [NSString stringWithFormat:@"%u", 100000 + arc4random_uniform(900000)];
        NSString *signSource = [NSString stringWithFormat:@"%@%@%@%@", appID, chunk, salt, appKey];
        NSData *signData = [signSource dataUsingEncoding:NSUTF8StringEncoding];
        unsigned char digest[CC_MD5_DIGEST_LENGTH];
        CC_MD5(signData.bytes, (CC_LONG)signData.length, digest);
        NSString *sign = AxsSnapper4HexString(digest, CC_MD5_DIGEST_LENGTH);
        NSString *body = [NSString stringWithFormat:@"q=%@&from=auto&to=%@&appid=%@&salt=%@&sign=%@", AxsSnapper4PercentEncode(chunk), AxsSnapper4PercentEncode(baiduTarget), AxsSnapper4PercentEncode(appID), AxsSnapper4PercentEncode(salt), AxsSnapper4PercentEncode(sign)];
        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"https://fanyi-api.baidu.com/api/trans/vip/translate"]];
        request.HTTPMethod = @"POST";
        request.timeoutInterval = 18;
        [request setValue:@"application/x-www-form-urlencoded" forHTTPHeaderField:@"Content-Type"];
        request.HTTPBody = [body dataUsingEncoding:NSUTF8StringEncoding];
        [weakSelf axs_snapper4_sendRequest:request completion:^(NSDictionary *json, NSInteger statusCode, NSError *error) {
            if (error) {
                chunkCompletion(nil, error);
                return;
            }
            id code = json[@"error_code"];
            if (code && code != [NSNull null] && ![@[@"0", @"52000"] containsObject:[code description]]) {
                chunkCompletion(nil, AxsSnapper4TranslatorError(6, [weakSelf axs_snapper4_baiduMessageForCode:[code description] fallback:json[@"error_msg"]]));
                return;
            }
            NSArray *transResult = [json[@"trans_result"] isKindOfClass:[NSArray class]] ? json[@"trans_result"] : nil;
            if (transResult.count == 0) {
                chunkCompletion(nil, AxsSnapper4TranslatorError(5, @"百度翻译解析异常"));
                return;
            }
            NSMutableArray<NSString *> *parts = [NSMutableArray array];
            for (id item in transResult) {
                if ([item isKindOfClass:[NSDictionary class]]) {
                    id dst = item[@"dst"];
                    if ([dst isKindOfClass:[NSString class]]) {
                        [parts addObject:dst];
                    }
                }
            }
            if (parts.count == 0) {
                chunkCompletion(nil, AxsSnapper4TranslatorError(5, @"百度翻译未返回译文"));
                return;
            }
            chunkCompletion([parts componentsJoinedByString:@"\n"], nil);
        }];
    } completion:completion];
}

- (NSString *)axs_snapper4_baiduMessageForCode:(NSString *)code fallback:(id)fallback {
    NSDictionary<NSString *, NSString *> *messages = @{
        @"52001": @"百度翻译超时，请稍后重试",
        @"52002": @"百度翻译系统错误，请稍后重试",
        @"52003": @"百度翻译未授权：AppID 未开通通用文本翻译，或填成了智能云 OCR 的 Key",
        @"54000": @"百度翻译参数为空",
        @"54001": @"百度翻译签名错误 54001：AppID / 密钥不对，或粘贴带了隐藏字符",
        @"54003": @"百度翻译频率受限（标准版 QPS=1），请稍后再试",
        @"54004": @"百度翻译余额不足，请到控制台充值",
        @"54005": @"百度翻译长文本请求过于频繁，请稍后再试",
        @"54006": @"翻译文本过长（单次最多 6000 字符）",
        @"58000": @"客户端 IP 被限制，请到百度翻译控制台把服务器 IP 留空",
        @"58001": @"不支持的翻译语言方向",
        @"58002": @"百度翻译服务已关闭，请到控制台开启",
        @"90107": @"百度翻译认证未通过或未生效，请到控制台查看认证进度",
    };
    NSString *message = messages[code];
    if (message.length > 0) {
        return message;
    }
    if ([fallback isKindOfClass:[NSString class]] && [(NSString *)fallback length] > 0) {
        return [NSString stringWithFormat:@"百度翻译失败（%@）：%@", code, fallback];
    }
    return [NSString stringWithFormat:@"百度翻译失败（错误码 %@）", code];
}

- (void)axs_snapper4_translateWithYoudao:(NSString *)text target:(NSString *)target completion:(AxsSnapper4TranslatorCompletion)completion {
    NSString *appKey = [AxsGetPrefString(@"TranslationYoudaoAppKey", @"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *appSecret = [AxsGetPrefString(@"TranslationYoudaoAppSecret", @"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (appKey.length == 0 || appSecret.length == 0) {
        completion(nil, nil, AxsSnapper4TranslatorError(2, @"未填写有道翻译配置（AppKey / AppSecret）"));
        return;
    }
    NSDictionary<NSString *, NSString *> *languageMap = @{
        @"ar": @"ar",
        @"de": @"de",
        @"en": @"en",
        @"es": @"es",
        @"fr": @"fr",
        @"id": @"id",
        @"it": @"it",
        @"ja": @"ja",
        @"ko": @"ko",
        @"nl": @"nl",
        @"pl": @"pl",
        @"pt": @"pt",
        @"ru": @"ru",
        @"th": @"th",
        @"tr": @"tr",
        @"vi": @"vi",
        @"zh": @"zh-CHS",
        @"zh-hant": @"zh-CHT",
    };
    NSString *youdaoTarget = languageMap[target];
    if (youdaoTarget.length == 0) {
        completion(nil, nil, AxsSnapper4TranslatorError(6, [NSString stringWithFormat:@"有道翻译不支持目标语言：%@", target]));
        return;
    }
    NSArray<NSString *> *chunks = AxsSnapper4TextChunks(text, 4000);
    __weak typeof(self) weakSelf = self;
    [self axs_snapper4_translateInChunks:chunks indexes:[NSMutableArray array] executor:^(NSString *chunk, AxsSnapper4ChunkCompletion chunkCompletion) {
        NSString *salt = [[NSUUID UUID] UUIDString];
        NSString *curtime = [NSString stringWithFormat:@"%ld", (long)[[NSDate date] timeIntervalSince1970]];
        NSString *input = chunk;
        if (chunk.length > 20) {
            input = [NSString stringWithFormat:@"%@%lu%@", [chunk substringToIndex:10], (unsigned long)chunk.length, [chunk substringFromIndex:chunk.length - 10]];
        }
        NSString *signSource = [NSString stringWithFormat:@"%@%@%@%@%@", appKey, input, salt, curtime, appSecret];
        NSData *signData = [signSource dataUsingEncoding:NSUTF8StringEncoding];
        unsigned char digest[CC_SHA256_DIGEST_LENGTH];
        CC_SHA256(signData.bytes, (CC_LONG)signData.length, digest);
        NSString *sign = AxsSnapper4HexString(digest, CC_SHA256_DIGEST_LENGTH);
        NSString *body = [NSString stringWithFormat:@"q=%@&from=auto&to=%@&appKey=%@&salt=%@&sign=%@&signType=v3&curtime=%@", AxsSnapper4PercentEncode(chunk), AxsSnapper4PercentEncode(youdaoTarget), AxsSnapper4PercentEncode(appKey), AxsSnapper4PercentEncode(salt), AxsSnapper4PercentEncode(sign), AxsSnapper4PercentEncode(curtime)];
        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"https://openapi.youdao.com/api"]];
        request.HTTPMethod = @"POST";
        request.timeoutInterval = 18;
        [request setValue:@"application/x-www-form-urlencoded" forHTTPHeaderField:@"Content-Type"];
        request.HTTPBody = [body dataUsingEncoding:NSUTF8StringEncoding];
        [weakSelf axs_snapper4_sendRequest:request completion:^(NSDictionary *json, NSInteger statusCode, NSError *error) {
            if (error) {
                chunkCompletion(nil, error);
                return;
            }
            id rawCode = json[@"errorCode"];
            NSString *code = [rawCode isKindOfClass:[NSNumber class]] ? [(NSNumber *)rawCode stringValue] : [rawCode description];
            if (code.length == 0 || [code isEqualToString:@"0"]) {
                NSArray *translation = [json[@"translation"] isKindOfClass:[NSArray class]] ? json[@"translation"] : nil;
                NSMutableArray<NSString *> *parts = [NSMutableArray array];
                if (translation.count > 0) {
                    for (id item in translation) {
                        if ([item isKindOfClass:[NSString class]] && [(NSString *)item length] > 0) {
                            [parts addObject:item];
                        }
                    }
                }
                if (parts.count == 0) {
                    chunkCompletion(nil, AxsSnapper4TranslatorError(5, @"有道翻译未返回译文"));
                    return;
                }
                chunkCompletion([parts componentsJoinedByString:@"\n"], nil);
                return;
            }
            chunkCompletion(nil, AxsSnapper4TranslatorError(6, [weakSelf axs_snapper4_youdaoMessageForCode:code]));
        }];
    } completion:completion];
}

- (NSString *)axs_snapper4_youdaoMessageForCode:(NSString *)code {
    NSDictionary<NSString *, NSString *> *messages = @{
        @"101": @"有道翻译缺少必填参数",
        @"102": @"有道翻译不支持该语言方向",
        @"103": @"有道翻译文本过长，请分段后再试",
        @"108": @"有道翻译应用 ID 无效，请核对 AppKey",
        @"110": @"有道翻译无相关权限，请确认已开通文本翻译",
        @"202": @"有道翻译签名校验失败，请核对 AppSecret",
        @"206": @"有道翻译时间戳无效，请检查系统时间",
        @"207": @"有道翻译重放请求，请重试",
        @"301": @"有道翻译服务已欠费",
        @"302": @"有道翻译余额不足",
        @"303": @"有道翻译并发数超出限制，请稍后再试",
        @"401": @"有道翻译账户已关闭",
        @"411": @"有道翻译访问频率受限，请稍后再试",
    };
    NSString *message = messages[code];
    if (message) {
        return message;
    }
    return [NSString stringWithFormat:@"有道翻译失败（错误码 %@）", code];
}

- (void)axs_snapper4_translateWithDeepL:(NSString *)text target:(NSString *)target completion:(AxsSnapper4TranslatorCompletion)completion {
    NSString *authKey = [AxsGetPrefString(@"TranslationDeepLKey", @"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (authKey.length == 0) {
        completion(nil, nil, AxsSnapper4TranslatorError(2, @"未填写 DeepL Auth Key"));
        return;
    }
    NSDictionary<NSString *, NSString *> *languageMap = @{
        @"bg": @"BG",
        @"cs": @"CS",
        @"da": @"DA",
        @"de": @"DE",
        @"el": @"EL",
        @"en": @"EN",
        @"es": @"ES",
        @"et": @"ET",
        @"fi": @"FI",
        @"fr": @"FR",
        @"hu": @"HU",
        @"id": @"ID",
        @"it": @"IT",
        @"ja": @"JA",
        @"ko": @"KO",
        @"lt": @"LT",
        @"lv": @"LV",
        @"nb": @"NB",
        @"nl": @"NL",
        @"pl": @"PL",
        @"pt": @"PT-PT",
        @"ro": @"RO",
        @"ru": @"RU",
        @"sk": @"SK",
        @"sl": @"SL",
        @"sv": @"SV",
        @"tr": @"TR",
        @"uk": @"UK",
        @"zh": @"ZH",
        @"zh-hant": @"ZH",
    };
    NSString *deeplTarget = languageMap[target];
    if (deeplTarget.length == 0) {
        completion(nil, nil, AxsSnapper4TranslatorError(6, [NSString stringWithFormat:@"DeepL 不支持目标语言：%@", target]));
        return;
    }
    NSString *endpoint = [authKey hasSuffix:@":fx"] ? @"https://api-free.deepl.com/v2/translate" : @"https://api.deepl.com/v2/translate";
    NSArray<NSString *> *chunks = AxsSnapper4TextChunks(text, 4000);
    __weak typeof(self) weakSelf = self;
    [self axs_snapper4_translateInChunks:chunks indexes:[NSMutableArray array] executor:^(NSString *chunk, AxsSnapper4ChunkCompletion chunkCompletion) {
        NSDictionary *payload = @{
            @"text": @[chunk],
            @"target_lang": deeplTarget,
            @"preserve_formatting": @YES,
            @"split_sentences": @"nonewlines",
        };
        NSData *bodyData = [NSJSONSerialization dataWithJSONObject:payload options:0 error:nil];
        if (!bodyData) {
            chunkCompletion(nil, AxsSnapper4TranslatorError(5, @"DeepL 请求构造失败"));
            return;
        }
        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:endpoint]];
        request.HTTPMethod = @"POST";
        request.timeoutInterval = 18;
        [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
        [request setValue:[NSString stringWithFormat:@"DeepL-Auth-Key %@", authKey] forHTTPHeaderField:@"Authorization"];
        request.HTTPBody = bodyData;
        [weakSelf axs_snapper4_sendRequest:request completion:^(NSDictionary *json, NSInteger statusCode, NSError *error) {
            if (error) {
                if (statusCode == 456) {
                    chunkCompletion(nil, AxsSnapper4TranslatorError(6, @"DeepL 额度已用完"));
                } else if (statusCode == 429) {
                    chunkCompletion(nil, AxsSnapper4TranslatorError(6, @"DeepL 请求过于频繁，请稍后再试"));
                } else if (statusCode == 403) {
                    chunkCompletion(nil, AxsSnapper4TranslatorError(6, @"DeepL 认证失败，请核对 Auth Key"));
                } else {
                    chunkCompletion(nil, error);
                }
                return;
            }
            NSString *message = [json[@"message"] isKindOfClass:[NSString class]] ? json[@"message"] : nil;
            if (message.length > 0) {
                chunkCompletion(nil, AxsSnapper4TranslatorError(6, [NSString stringWithFormat:@"DeepL：%@", message]));
                return;
            }
            NSArray *translations = [json[@"translations"] isKindOfClass:[NSArray class]] ? json[@"translations"] : nil;
            if (translations.count == 0) {
                chunkCompletion(nil, AxsSnapper4TranslatorError(5, @"DeepL 解析异常"));
                return;
            }
            NSMutableArray<NSString *> *parts = [NSMutableArray array];
            for (id item in translations) {
                if ([item isKindOfClass:[NSDictionary class]]) {
                    id translated = item[@"text"];
                    if ([translated isKindOfClass:[NSString class]] && [(NSString *)translated length] > 0) {
                        [parts addObject:translated];
                    }
                }
            }
            if (parts.count == 0) {
                chunkCompletion(nil, AxsSnapper4TranslatorError(5, @"DeepL 未返回译文"));
                return;
            }
            chunkCompletion([parts componentsJoinedByString:@"\n"], nil);
        }];
    } completion:completion];
}

@end
