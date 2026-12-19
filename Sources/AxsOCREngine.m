#import "AxsOCREngine.h"
#import "Snapper4Exports.h"

extern NSString *AxsGetPrefString(NSString *key, NSString *defaultValue);
extern NSData *AxsJPEGDataFromImage(UIImage *image, double maxBytes);
extern NSData *AxsMultipartBody(NSString *boundary, NSDictionary *fields, NSData *fileData, NSString *fileFieldName, NSString *fileName, NSString *mimeType);

@interface AxsAIStreamClient : NSObject
@property (nonatomic, strong) NSData *sourceImageData;
- (void)cancel;
- (void)requestWithBaseURL:(NSString *)baseURL apiKey:(NSString *)apiKey model:(NSString *)model prompt:(NSString *)prompt deltaHandler:(void (^)(NSString *delta))deltaHandler completion:(void (^)(NSString *text, NSError *error))completion;
@end

@interface AxsOCREngine ()

+ (void)recognizeWithAI:(UIImage *)image completion:(AxsOCRCompletionHandler)completion;
+ (void)submit:(NSData *)data token:(NSString *)token model:(NSString *)model completion:(void (^)(NSString *jobId, NSError *error))completion;
+ (NSError *)axs_snapper4_submissionError:(NSDictionary *)responseObject status:(NSInteger)status model:(NSString *)model;
+ (void)poll:(NSString *)jobId token:(NSString *)token model:(NSString *)model attempts:(NSInteger)attempts completion:(AxsOCRCompletionHandler)completion;
+ (void)download:(NSString *)urlString model:(NSString *)model completion:(AxsOCRCompletionHandler)completion;
+ (NSString *)parse:(NSData *)data model:(NSString *)model;
+ (NSString *)clean:(NSString *)text;
+ (NSError *)err:(NSInteger)code msg:(NSString *)message;

@end

static NSURLSessionDataTask *AxsOCRCurrentTask;
static AxsAIStreamClient *AxsOCRCurrentAIClient;

@implementation AxsOCREngine

+ (BOOL)usesAIModel {
    return [AxsGetPrefString(kPrefOCRModel, kDefaultOCRModel) isEqualToString:kOCRMODELAI];
}

+ (void)recognizeImage:(UIImage *)image withToken:(NSString *)token completion:(AxsOCRCompletionHandler)completion {
    NSString *trimmedToken = [token stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!image) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(nil, [NSError errorWithDomain:@"AxsOCREngine" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"图片为空"}]);
            }
        });
        return;
    }
    NSString *model = AxsGetPrefString(kPrefOCRModel, kDefaultOCRModel);
    if ([model isEqualToString:kOCRMODELAI]) {
        [self recognizeWithAI:image completion:completion];
        return;
    }
    if (trimmedToken.length == 0) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(nil, [NSError errorWithDomain:@"AxsOCREngine" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"图片或 Token 为空"}]);
            }
        });
        return;
    }
    NSData *data = AxsJPEGDataFromImage(image, 2097152.0);
    if (!data) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(nil, [NSError errorWithDomain:@"AxsOCREngine" code:-2 userInfo:@{NSLocalizedDescriptionKey: @"图片压缩失败"}]);
            }
        });
        return;
    }
    [self submit:data token:trimmedToken model:model completion:^(NSString *jobId, NSError *error) {
        if (!error) {
            [self poll:jobId token:trimmedToken model:model attempts:0 completion:completion];
        } else {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) {
                    completion(nil, error);
                }
            });
        }
    }];
}

+ (void)cancelCurrentTask {
    if (AxsOCRCurrentTask) {
        [AxsOCRCurrentTask cancel];
        AxsOCRCurrentTask = nil;
    }
    if (AxsOCRCurrentAIClient) {
        [AxsOCRCurrentAIClient cancel];
        AxsOCRCurrentAIClient = nil;
    }
}

+ (void)recognizeWithAI:(UIImage *)image completion:(AxsOCRCompletionHandler)completion {
    void (^reportError)(NSInteger, NSString *) = ^(NSInteger code, NSString *message) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(nil, [NSError errorWithDomain:@"AxsOCREngine" code:code userInfo:@{NSLocalizedDescriptionKey: message}]);
            }
        });
    };
    NSString *baseURL = AxsGetPrefString(kPrefAIBaseURL, kDefaultAIBaseURL);
    NSString *apiKey = AxsGetPrefString(kPrefAIAPIKey, @"");
    NSString *model = AxsGetPrefString(kPrefOCRAIModel, kDefaultOCRAIModel);
    NSString *prompt = AxsGetPrefString(kPrefOCRPrompt, kDefaultOCRPrompt);
    if (baseURL.length == 0 || apiKey.length == 0) {
        reportError(-1, @"未配置 AI 服务（请在设置中填写 API Base URL + API Key）");
        return;
    }
    if (model.length == 0) {
        model = kDefaultOCRAIModel;
    }
    if (prompt.length == 0) {
        prompt = kDefaultOCRPrompt;
    }
    NSData *data = AxsJPEGDataFromImage(image, 1572864.0);
    if (!data) {
        reportError(-2, @"图片压缩失败");
        return;
    }
    AxsAIStreamClient *client = [[AxsAIStreamClient alloc] init];
    client.sourceImageData = data;
    AxsOCRCurrentAIClient = client;
    [client requestWithBaseURL:baseURL apiKey:apiKey model:model prompt:prompt deltaHandler:nil completion:^(NSString *text, NSError *error) {
        AxsOCRCurrentAIClient = nil;
        if (!error) {
            NSString *cleanedText = [self clean:text];
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) {
                    completion(cleanedText, nil);
                }
            });
        } else {
            reportError(error.code, error.localizedDescription);
        }
    }];
}

+ (void)submit:(NSData *)data token:(NSString *)token model:(NSString *)model completion:(void (^)(NSString *jobId, NSError *error))completion {
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:kPaddleOCRApiURL]];
    request.HTTPMethod = @"POST";
    [request setValue:[NSString stringWithFormat:@"Bearer %@", token] forHTTPHeaderField:@"Authorization"];
    request.timeoutInterval = 30.0;
    NSString *boundary = [NSString stringWithFormat:@"----Boundary%u%u", arc4random(), arc4random()];
    [request setValue:[NSString stringWithFormat:@"multipart/form-data; boundary=%@", boundary] forHTTPHeaderField:@"Content-Type"];
    NSMutableDictionary *fields = [NSMutableDictionary dictionary];
    fields[@"model"] = model;
    if (![model isEqualToString:kOCRMODELPaddleVL]) {
        NSData *payloadData = [NSJSONSerialization dataWithJSONObject:@{@"useDocOrientationClassify": @NO, @"useDocUnwarping": @NO, @"useTextlineOrientation": @NO} options:0 error:nil];
        if (!payloadData) {
            fields[@"optionalPayload"] = @"{}";
        } else {
            fields[@"optionalPayload"] = [[NSString alloc] initWithData:payloadData encoding:NSUTF8StringEncoding];
        }
    } else {
        fields[@"useDocOrientationClassify"] = @"false";
        fields[@"useDocUnwarping"] = @"false";
    }
    request.HTTPBody = AxsMultipartBody(boundary, fields, data, @"file", @"ocr.jpg", @"image/jpeg");
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData *responseData, NSURLResponse *response, NSError *error) {
        if (error) {
            if (completion) {
                completion(nil, error);
            }
            return;
        }
        id parsed = nil;
        if (responseData.length != 0) {
            parsed = [NSJSONSerialization JSONObjectWithData:responseData options:0 error:nil];
        }
        NSDictionary *json = [parsed isKindOfClass:[NSDictionary class]] ? parsed : @{};
        NSDictionary *dataDictionary = [json[@"data"] isKindOfClass:[NSDictionary class]] ? json[@"data"] : @{};
        NSString *jobId = dataDictionary[@"jobId"];
        NSInteger status = [(NSHTTPURLResponse *)response statusCode];
        if (status > 199 && status < 300 && [jobId isKindOfClass:[NSString class]] && jobId.length != 0) {
            if (completion) {
                completion(jobId, nil);
            }
        } else if (completion) {
            completion(nil, [self axs_snapper4_submissionError:json status:status model:model]);
        }
    }];
    AxsOCRCurrentTask = task;
    [task resume];
}

+ (NSError *)axs_snapper4_submissionError:(NSDictionary *)responseObject status:(NSInteger)status model:(NSString *)model {
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    NSDictionary *dataDictionary = responseObject[@"data"];
    if (![dataDictionary isKindOfClass:[NSDictionary class]]) {
        dataDictionary = @{};
    }
    NSArray<NSDictionary *> *candidates = @[responseObject, dataDictionary];
    NSArray<NSString *> *messageKeys = @[@"msg", @"message", @"errorMsg", @"error_msg", @"detail"];
    for (NSDictionary *candidate in candidates) {
        for (NSString *key in messageKeys) {
            id value = candidate[key];
            if ([value isKindOfClass:[NSString class]] && [value length] != 0 && ![parts containsObject:value]) {
                [parts addObject:value];
            }
        }
    }
    if (parts.count == 0) {
        [parts addObject:responseObject.count == 0 ? @"服务返回空响应或非 JSON 数据" : @"响应中未返回有效的 data.jobId"];
    }
    id errorCode = responseObject[@"errorCode"];
    if (!errorCode) {
        errorCode = responseObject[@"error_code"];
    }
    if (!errorCode) {
        errorCode = responseObject[@"code"];
    }
    if ([errorCode isKindOfClass:[NSString class]] || [errorCode isKindOfClass:[NSNumber class]]) {
        [parts addObject:[NSString stringWithFormat:@"服务错误码：%@", errorCode]];
    }
    if (status == 401 || status == 403) {
        [parts addObject:@"请检查 PaddleOCR API Token 及模型访问权限（不是百度翻译密钥）"];
    } else if (status == 429) {
        [parts addObject:@"请检查服务额度或稍后重试"];
    }
    NSString *message = [NSString stringWithFormat:@"PaddleOCR 提交失败（HTTP %ld，模型 %@）\n%@", (long)status, model, [parts componentsJoinedByString:@"\n"]];
    return [self err:status msg:message];
}

+ (void)poll:(NSString *)jobId token:(NSString *)token model:(NSString *)model attempts:(NSInteger)attempts completion:(AxsOCRCompletionHandler)completion {
    if (attempts >= kOCRPollMaxAttempts) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(nil, [self err:-5 msg:@"OCR 超时"]);
            }
        });
        return;
    }
    int64_t delay = 0;
    if (attempts != 0) {
        delay = (int64_t)(kOCRPollInterval * 1000000000.0);
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, delay), dispatch_get_global_queue(0, 0), ^{
        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:[NSString stringWithFormat:@"%@/%@", kPaddleOCRApiURL, jobId]]];
        [request setValue:[NSString stringWithFormat:@"Bearer %@", token] forHTTPHeaderField:@"Authorization"];
        request.timeoutInterval = 15.0;
        NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData *responseData, NSURLResponse *response, NSError *error) {
            if (!responseData || error) {
                [self poll:jobId token:token model:model attempts:attempts + 1 completion:completion];
                return;
            }
            NSDictionary *json = [NSJSONSerialization JSONObjectWithData:responseData options:0 error:nil];
            if (!json) {
                [self poll:jobId token:token model:model attempts:attempts + 1 completion:completion];
                return;
            }
            NSString *state = json[@"data"][@"state"];
            if ([state isEqualToString:@"done"]) {
                NSString *jsonUrl = json[@"data"][@"resultUrl"][@"jsonUrl"];
                if (jsonUrl.length == 0) {
                    dispatch_async(dispatch_get_main_queue(), ^{
                        if (completion) {
                            completion(nil, [self err:-6 msg:@"URL 为空"]);
                        }
                    });
                } else {
                    [self download:jsonUrl model:model completion:completion];
                }
            } else if ([state isEqualToString:@"failed"]) {
                NSString *errorMessage = json[@"data"][@"errorMsg"] ?: @"OCR 失败";
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (completion) {
                        completion(nil, [self err:-7 msg:errorMessage]);
                    }
                });
            } else {
                [self poll:jobId token:token model:model attempts:attempts + 1 completion:completion];
            }
        }];
        AxsOCRCurrentTask = task;
        [task resume];
    });
}

+ (void)download:(NSString *)urlString model:(NSString *)model completion:(AxsOCRCompletionHandler)completion {
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:urlString]];
    request.timeoutInterval = 30.0;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData *responseData, NSURLResponse *response, NSError *error) {
        if (!responseData || error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) {
                    completion(nil, error);
                }
            });
        } else {
            NSString *text = [self parse:responseData model:model];
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) {
                    completion(text, nil);
                }
            });
        }
    }];
    AxsOCRCurrentTask = task;
    [task resume];
}

+ (NSString *)parse:(NSData *)data model:(NSString *)model {
    NSString *rawText = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (rawText.length == 0) {
        return @"";
    }
    NSMutableString *result = [NSMutableString string];
    for (NSString *line in [rawText componentsSeparatedByString:@"\n"]) {
        NSString *trimmedLine = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (trimmedLine.length == 0) {
            continue;
        }
        NSData *lineData = [trimmedLine dataUsingEncoding:NSUTF8StringEncoding];
        NSDictionary *lineObject = [NSJSONSerialization JSONObjectWithData:lineData options:0 error:nil];
        NSDictionary *resultDictionary = lineObject[@"result"];
        if (![resultDictionary isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        if (![model isEqualToString:kOCRMODELPaddleVL]) {
            NSArray *ocrResults = resultDictionary[@"ocrResults"];
            if ([ocrResults isKindOfClass:[NSArray class]]) {
                for (NSDictionary *entry in ocrResults) {
                    NSDictionary *prunedResult = entry[@"prunedResult"];
                    if (![prunedResult isKindOfClass:[NSDictionary class]]) {
                        continue;
                    }
                    NSArray *recognizedTexts = prunedResult[@"rec_texts"];
                    if (![recognizedTexts isKindOfClass:[NSArray class]]) {
                        continue;
                    }
                    for (id recognizedText in recognizedTexts) {
                        if ([recognizedText isKindOfClass:[NSString class]] && [recognizedText length] != 0) {
                            [result appendString:recognizedText];
                            [result appendString:@"\n"];
                        }
                    }
                }
            }
        } else {
            NSArray *layoutResults = resultDictionary[@"layoutParsingResults"];
            if ([layoutResults isKindOfClass:[NSArray class]]) {
                for (NSDictionary *entry in layoutResults) {
                    NSString *markdownText = entry[@"markdown"][@"text"];
                    if ([markdownText isKindOfClass:[NSString class]] && markdownText.length != 0) {
                        [result appendString:markdownText];
                        [result appendString:@"\n"];
                    }
                }
            }
        }
    }
    return [self clean:result];
}

+ (NSString *)clean:(NSString *)text {
    if (text.length == 0) {
        return @"";
    }
    NSMutableString *result = [text mutableCopy];
    NSArray<NSArray<NSString *> *> *replacements = @[
        @[@"<div[^>]*>\\s*<img[^>]*>\\s*<\\/div>", @""],
        @[@"<img[^>]*>", @""],
        @[@"<[^>]+>", @""],
        @[@"(?m)^\\s{0,3}#{1,6}\\s*", @""],
        @[@"(?m)^\\s*```[a-zA-Z0-9]*\\s*$", @""],
        @[@"`", @""],
        @[@"(?m)^\\s*[-*_]{3,}\\s*$", @""],
        @[@"&nbsp;", @" "],
        @[@"&lt;", @"<"],
        @[@"&gt;", @">"],
        @[@"&amp;", @"&"],
        @[@"[ \\t]+\\n", @"\n"],
        @[@"\\n{3,}", @"\n\n"],
    ];
    for (NSArray<NSString *> *replacement in replacements) {
        NSRegularExpression *expression = [NSRegularExpression regularExpressionWithPattern:replacement[0] options:0 error:nil];
        NSString *replaced = [expression stringByReplacingMatchesInString:result options:0 range:NSMakeRange(0, result.length) withTemplate:replacement[1]];
        [result setString:replaced];
    }
    NSString *trimmed = [result stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return trimmed ?: @"";
}

+ (NSError *)err:(NSInteger)code msg:(NSString *)message {
    return [NSError errorWithDomain:@"AxsOCREngine" code:code userInfo:@{NSLocalizedDescriptionKey: message}];
}

@end
