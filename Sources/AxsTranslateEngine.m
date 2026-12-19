#import "AxsTranslateEngine.h"
#import "Snapper4Exports.h"

extern NSData *AxsJPEGDataFromImage(UIImage *image, double maxBytes);
extern NSData *AxsMultipartBody(NSString *boundary, NSDictionary *fields, NSData *fileData, NSString *fileFieldName, NSString *fileName, NSString *mimeType);
extern NSString *AxsBaiduSign(NSString *appid, NSString *query, NSString *salt, NSString *appKey);
extern NSString *AxsBaiduImageSign(NSString *appid, NSData *imageData, NSString *salt, NSString *cuid, NSString *mac, NSString *appKey);

static NSURLSessionDataTask *AxsTranslateCurrentTask;

@implementation AxsTranslateEngine

+ (void)translateText:(NSString *)text fromLang:(NSString *)fromLang toLang:(NSString *)toLang appid:(NSString *)appid appKey:(NSString *)appKey completion:(AxsTranslateTextCompletionHandler)completion {
    if (text.length == 0 || appid.length == 0 || appKey.length == 0) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(nil, [NSError errorWithDomain:@"AxsTranslateEngine" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"参数不完整"}]);
            }
        });
        return;
    }
    NSString *salt = [NSString stringWithFormat:@"%u", arc4random()];
    NSString *sign = AxsBaiduSign(appid, text, salt, appKey);
    NSString *encodedText = [text stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
    NSString *from = fromLang.length > 0 ? fromLang : @"auto";
    NSString *to = toLang.length > 0 ? toLang : @"en";
    NSString *bodyString = [NSString stringWithFormat:@"q=%@&from=%@&to=%@&appid=%@&salt=%@&sign=%@", encodedText, from, to, appid, salt, sign];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:kBaiduTranslateTextURL]];
    request.HTTPMethod = @"POST";
    request.HTTPBody = [bodyString dataUsingEncoding:NSUTF8StringEncoding];
    [request setValue:@"application/x-www-form-urlencoded" forHTTPHeaderField:@"Content-Type"];
    request.timeoutInterval = kTranslateTimeout;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) {
                    completion(nil, error);
                }
            });
            return;
        }
        if (!data) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) {
                    completion(nil, [NSError errorWithDomain:@"AxsTranslateEngine" code:-2 userInfo:@{NSLocalizedDescriptionKey: @"无响应"}]);
                }
            });
            return;
        }
        NSString *rawString = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (!json) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) {
                    completion(nil, [NSError errorWithDomain:@"AxsTranslateEngine" code:-3 userInfo:@{NSLocalizedDescriptionKey: rawString}]);
                }
            });
            return;
        }
        id errorCode = json[@"error_code"];
        if (errorCode && ![errorCode isKindOfClass:[NSNull class]]) {
            if ([errorCode isKindOfClass:[NSNumber class]]) {
                errorCode = [errorCode stringValue];
            }
            if (![errorCode isEqualToString:@"52000"]) {
                NSString *message = json[@"error_msg"] ?: rawString;
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (completion) {
                        completion(nil, [NSError errorWithDomain:@"AxsTranslateEngine" code:[errorCode integerValue] userInfo:@{NSLocalizedDescriptionKey: message}]);
                    }
                });
                return;
            }
        }
        NSArray *transResult = json[@"trans_result"];
        if (![transResult isKindOfClass:[NSArray class]] || transResult.count == 0) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) {
                    completion(nil, [NSError errorWithDomain:@"AxsTranslateEngine" code:-4 userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"结果为空\n%@", rawString]}]);
                }
            });
            return;
        }
        NSMutableString *result = [NSMutableString string];
        for (NSDictionary *entry in transResult) {
            id dst = entry[@"dst"];
            if ([dst isKindOfClass:[NSString class]]) {
                [result appendString:dst];
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(result.length != 0 ? result : nil, nil);
            }
        });
    }];
    AxsTranslateCurrentTask = task;
    [task resume];
}

+ (void)translateImage:(UIImage *)image fromLang:(NSString *)fromLang toLang:(NSString *)toLang appid:(NSString *)appid appKey:(NSString *)appKey completion:(AxsTranslateImageCompletionHandler)completion {
    if (!image || appid.length == 0 || appKey.length == 0) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(nil, nil, [NSError errorWithDomain:@"AxsTranslateEngine" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"图片翻译参数不完整"}]);
            }
        });
        return;
    }
    NSString *from = fromLang.length != 0 ? fromLang : @"auto";
    NSString *to = toLang.length != 0 ? toLang : @"en";
    NSData *imageData = AxsJPEGDataFromImage(image, 2097152.0);
    if (!imageData) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(nil, nil, [NSError errorWithDomain:@"AxsTranslateEngine" code:-2 userInfo:@{NSLocalizedDescriptionKey: @"图片压缩失败"}]);
            }
        });
        return;
    }
    NSString *salt = [NSString stringWithFormat:@"%u", arc4random()];
    NSString *sign = AxsBaiduImageSign(appid, imageData, salt, @"APICUID", @"mac", appKey);
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:kBaiduTranslatePictureURL]];
    request.HTTPMethod = @"POST";
    request.timeoutInterval = 30.0;
    NSString *boundary = [NSString stringWithFormat:@"----AxsBoundary%u%u", arc4random(), arc4random()];
    [request setValue:[NSString stringWithFormat:@"multipart/form-data; boundary=%@", boundary] forHTTPHeaderField:@"Content-Type"];
    NSDictionary *fields = @{
        @"from": from,
        @"to": to,
        @"appid": appid,
        @"salt": salt,
        @"cuid": @"APICUID",
        @"mac": @"mac",
        @"sign": sign,
        @"version": @"3",
        @"paste": @"1",
    };
    request.HTTPBody = AxsMultipartBody(boundary, fields, imageData, @"image", @"translate.jpg", @"image/jpeg");
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) {
                    completion(nil, nil, error);
                }
            });
            return;
        }
        if (!data) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) {
                    completion(nil, nil, [NSError errorWithDomain:@"AxsTranslateEngine" code:-5 userInfo:@{NSLocalizedDescriptionKey: @"无响应"}]);
                }
            });
            return;
        }
        NSString *rawString = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (!json) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) {
                    completion(nil, nil, [NSError errorWithDomain:@"AxsTranslateEngine" code:-6 userInfo:@{NSLocalizedDescriptionKey: rawString}]);
                }
            });
            return;
        }
        id errorCode = json[@"error_code"];
        if (!errorCode) {
            errorCode = json[@"errno"];
        }
        if (errorCode && ![errorCode isKindOfClass:[NSNull class]]) {
            if ([errorCode isKindOfClass:[NSNumber class]]) {
                errorCode = [errorCode stringValue];
            }
            if (![errorCode isEqualToString:@"0"] && ![errorCode isEqualToString:@"52000"]) {
                NSString *message = json[@"error_msg"];
                if (!message) {
                    message = json[@"errmsg"] ?: rawString;
                }
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (completion) {
                        completion(nil, nil, [NSError errorWithDomain:@"AxsTranslateEngine" code:[errorCode integerValue] userInfo:@{NSLocalizedDescriptionKey: message}]);
                    }
                });
                return;
            }
        }
        NSDictionary *dataDictionary = json[@"data"];
        NSString *sumSrc = dataDictionary[@"sumSrc"];
        if (![sumSrc isKindOfClass:[NSString class]]) {
            sumSrc = nil;
        }
        NSString *sumDst = dataDictionary[@"sumDst"];
        if (![sumDst isKindOfClass:[NSString class]]) {
            sumDst = nil;
        }
        NSString *resultText = sumDst ?: sumSrc;
        if (resultText.length == 0) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) {
                    completion(nil, nil, [NSError errorWithDomain:@"AxsTranslateEngine" code:-7 userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"图片翻译结果为空\n%@", rawString]}]);
                }
            });
            return;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(sumSrc, resultText, nil);
            }
        });
    }];
    AxsTranslateCurrentTask = task;
    [task resume];
}

+ (void)cancelCurrentTask {
    if (!AxsTranslateCurrentTask) {
        return;
    }
    [AxsTranslateCurrentTask cancel];
    AxsTranslateCurrentTask = nil;
}

@end
