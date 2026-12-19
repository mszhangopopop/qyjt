#import "AxsAIStreamClient.h"

@implementation AxsAIStreamClient {
    NSData *_sourceImageData;
    NSURLSession *_session;
    NSURLSessionDataTask *_task;
    NSMutableData *_lineBuffer;
    NSMutableString *_resultText;
    AxsAIStreamDeltaHandler _deltaHandler;
    AxsAIStreamCompletionHandler _completionHandler;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _lineBuffer = [NSMutableData data];
        _resultText = [NSMutableString string];
    }
    return self;
}

- (void)requestWithBaseURL:(NSString *)baseURL apiKey:(NSString *)apiKey model:(NSString *)model prompt:(NSString *)prompt deltaHandler:(AxsAIStreamDeltaHandler)deltaHandler completion:(AxsAIStreamCompletionHandler)completion {
    self.deltaHandler = deltaHandler;
    self.completionHandler = completion;
    [self.resultText setString:@""];
    if (!self.sourceImageData || baseURL.length == 0 || apiKey.length == 0 || model.length == 0) {
        NSError *error = [NSError errorWithDomain:@"AxsAIStreamClient"
                                             code:-1
                                         userInfo:@{NSLocalizedDescriptionKey: @"AI 配置不完整（缺少 API Key / 模型 / 图片）"}];
        [self finishWithError:error];
        return;
    }
    NSString *base64 = [self.sourceImageData base64EncodedStringWithOptions:0];
    NSString *dataURL = [NSString stringWithFormat:@"data:%@;base64,%@", @"image/jpeg", base64];
    NSDictionary *textPart = @{@"type": @"text", @"text": prompt ?: @""};
    NSDictionary *imagePart = @{@"type": @"image_url", @"image_url": @{@"url": dataURL}};
    NSDictionary *message = @{@"role": @"user", @"content": @[textPart, imagePart]};
    [self sendMessages:@[message] baseURL:baseURL apiKey:apiKey model:model];
}

- (void)requestTextWithBaseURL:(NSString *)baseURL apiKey:(NSString *)apiKey model:(NSString *)model prompt:(NSString *)prompt userText:(NSString *)userText deltaHandler:(AxsAIStreamDeltaHandler)deltaHandler completion:(AxsAIStreamCompletionHandler)completion {
    self.deltaHandler = deltaHandler;
    self.completionHandler = completion;
    [self.resultText setString:@""];
    if (baseURL.length == 0 || apiKey.length == 0 || model.length == 0 || userText.length == 0) {
        NSError *error = [NSError errorWithDomain:@"AxsAIStreamClient"
                                             code:-1
                                         userInfo:@{NSLocalizedDescriptionKey: @"AI 配置不完整（缺少 API Key / 模型 / 文本）"}];
        [self finishWithError:error];
        return;
    }
    NSString *content = [NSString stringWithFormat:@"%@\n\n待处理内容：\n%@", prompt, userText];
    NSDictionary *message = @{@"role": @"user", @"content": content};
    [self sendMessages:@[message] baseURL:baseURL apiKey:apiKey model:model];
}

- (void)sendMessages:(NSArray *)messages baseURL:(NSString *)baseURL apiKey:(NSString *)apiKey model:(NSString *)model {
    NSMutableDictionary *body = [@{@"model": model, @"messages": messages, @"stream": @YES} mutableCopy];
    if ([baseURL.lowercaseString containsString:@"aliyuncs.com"]) {
        body[@"enable_thinking"] = @NO;
    }
    NSError *serializationError = nil;
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:body options:0 error:&serializationError];
    if (!jsonData) {
        NSError *error = [NSError errorWithDomain:@"AxsAIStreamClient"
                                             code:-2
                                         userInfo:@{NSLocalizedDescriptionKey: @"请求体序列化失败"}];
        [self finishWithError:error];
        return;
    }
    NSString *trimmedBaseURL = baseURL;
    while (trimmedBaseURL.length != 0 && [trimmedBaseURL hasSuffix:@"/"]) {
        trimmedBaseURL = [trimmedBaseURL substringToIndex:trimmedBaseURL.length - 1];
    }
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"%@/chat/completions", trimmedBaseURL]];
    if (!url) {
        NSError *error = [NSError errorWithDomain:@"AxsAIStreamClient"
                                             code:-3
                                         userInfo:@{NSLocalizedDescriptionKey: @"API 地址无效"}];
        [self finishWithError:error];
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.HTTPMethod = @"POST";
    [request setValue:[NSString stringWithFormat:@"Bearer %@", apiKey] forHTTPHeaderField:@"Authorization"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"text/event-stream" forHTTPHeaderField:@"Accept"];
    request.HTTPBody = jsonData;
    request.timeoutInterval = 120.0;
    NSURLSessionConfiguration *configuration = [NSURLSessionConfiguration defaultSessionConfiguration];
    configuration.timeoutIntervalForRequest = 120.0;
    self.session = [NSURLSession sessionWithConfiguration:configuration delegate:self delegateQueue:nil];
    self.task = [self.session dataTaskWithRequest:request];
    [self.task resume];
}

- (void)cancel {
    if (self.task) {
        [self.task cancel];
        self.task = nil;
    }
    if (!self.session) {
        return;
    }
    [self.session invalidateAndCancel];
    self.session = nil;
}

- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)dataTask didReceiveResponse:(NSURLResponse *)response completionHandler:(void (^)(NSURLSessionResponseDisposition))completionHandler {
    completionHandler(NSURLSessionResponseAllow);
}

- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)dataTask didReceiveData:(NSData *)data {
    [self appendData:data];
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    if (!error) {
        [self consumeCompleteLines];
        error = nil;
    } else if (error.code == -999) {
        return;
    }
    [self finishWithError:error];
}

- (void)appendData:(NSData *)data {
    [self.lineBuffer appendData:data];
    [self consumeCompleteLines];
}

- (void)consumeCompleteLines {
    NSData *newline = [NSData dataWithBytes:"\n" length:1];
    while (YES) {
        NSRange range = [self.lineBuffer rangeOfData:newline options:0 range:NSMakeRange(0, self.lineBuffer.length)];
        if (range.location == NSNotFound) {
            break;
        }
        NSData *lineData = [self.lineBuffer subdataWithRange:NSMakeRange(0, range.location)];
        [self.lineBuffer replaceBytesInRange:NSMakeRange(0, range.location + 1) withBytes:NULL length:0];
        [self consumeSSELineData:lineData];
    }
}

- (void)consumeSSELineData:(NSData *)data {
    NSString *line = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!line) {
        return;
    }
    line = [line stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"\r"]];
    if (line.length == 0) {
        return;
    }
    if ([line hasPrefix:@":"]) {
        return;
    }
    if (![line hasPrefix:@"data:"]) {
        return;
    }
    NSString *payload = [line substringFromIndex:5];
    payload = [payload stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    if (payload.length == 0) {
        return;
    }
    if ([payload isEqualToString:@"[DONE]"]) {
        return;
    }
    [self parseSSEPayload:payload];
}

- (void)parseSSEPayload:(NSString *)payload {
    NSData *data = [payload dataUsingEncoding:NSUTF8StringEncoding];
    NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (!json) {
        return;
    }
    NSString *text = nil;
    id choices = json[@"choices"];
    if ([choices isKindOfClass:[NSArray class]] && [choices count] != 0) {
        NSDictionary *firstChoice = [choices firstObject];
        id delta = firstChoice[@"delta"];
        if ([delta isKindOfClass:[NSDictionary class]]) {
            id content = delta[@"content"];
            if ([content isKindOfClass:[NSString class]] && [content length] != 0) {
                text = content;
            } else {
                id deltaText = delta[@"text"];
                if ([deltaText isKindOfClass:[NSString class]] && [deltaText length] != 0) {
                    text = deltaText;
                }
            }
        }
        if (!text) {
            id message = firstChoice[@"message"];
            if ([message isKindOfClass:[NSDictionary class]]) {
                id content = message[@"content"];
                if ([content isKindOfClass:[NSString class]] && [content length] != 0) {
                    text = content;
                }
            }
        }
    }
    if (!text) {
        id output = json[@"output"];
        if ([output isKindOfClass:[NSDictionary class]]) {
            id outputText = output[@"text"];
            if ([outputText isKindOfClass:[NSString class]] && [outputText length] != 0) {
                text = outputText;
            }
        }
    }
    if (!text) {
        id outputText = json[@"output_text"];
        if ([outputText isKindOfClass:[NSString class]] && [outputText length] != 0) {
            text = outputText;
        }
    }
    if (!text) {
        return;
    }
    [self.resultText appendString:text];
    if (self.deltaHandler) {
        self.deltaHandler(text);
    }
}

- (void)finishWithError:(NSError *)error {
    NSString *result = [self.resultText copy];
    if (self.completionHandler) {
        self.completionHandler(result, error);
    }
    self.task = nil;
    self.session = nil;
}

+ (void)fetchModelsWithBaseURL:(NSString *)baseURL apiKey:(NSString *)apiKey completion:(AxsAIModelsCompletionHandler)completion {
    if (baseURL.length == 0 || apiKey.length == 0) {
        if (completion) {
            NSError *error = [NSError errorWithDomain:@"AxsAIStreamClient"
                                                 code:-4
                                             userInfo:@{NSLocalizedDescriptionKey: @"请先填写 API Base URL 和 API Key"}];
            completion(nil, error);
        }
        return;
    }
    NSString *trimmedBaseURL = baseURL;
    while (trimmedBaseURL.length != 0 && [trimmedBaseURL hasSuffix:@"/"]) {
        trimmedBaseURL = [trimmedBaseURL substringToIndex:trimmedBaseURL.length - 1];
    }
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"%@/models", trimmedBaseURL]];
    if (!url) {
        if (completion) {
            NSError *error = [NSError errorWithDomain:@"AxsAIStreamClient"
                                                 code:-5
                                             userInfo:@{NSLocalizedDescriptionKey: @"API 地址无效"}];
            completion(nil, error);
        }
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.HTTPMethod = @"GET";
    [request setValue:[NSString stringWithFormat:@"Bearer %@", apiKey] forHTTPHeaderField:@"Authorization"];
    request.timeoutInterval = 30.0;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) {
                if (completion) {
                    completion(nil, error);
                }
                return;
            }
            NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            id dataList = json[@"data"];
            NSMutableArray<NSString *> *modelIDs = [NSMutableArray array];
            if ([dataList isKindOfClass:[NSArray class]]) {
                for (id item in dataList) {
                    id modelID = item[@"id"];
                    if ([modelID isKindOfClass:[NSString class]] && [modelID length] != 0) {
                        [modelIDs addObject:modelID];
                    }
                }
            }
            if (completion) {
                completion(modelIDs, nil);
            }
        });
    }];
    [task resume];
}

@end
