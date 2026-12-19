#import <Foundation/Foundation.h>

typedef void (^AxsAIStreamDeltaHandler)(NSString *delta);
typedef void (^AxsAIStreamCompletionHandler)(NSString *resultText, NSError *error);
typedef void (^AxsAIModelsCompletionHandler)(NSArray<NSString *> *modelIDs, NSError *error);

@interface AxsAIStreamClient : NSObject <NSURLSessionDataDelegate>

@property (nonatomic, strong) NSData *sourceImageData;
@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, strong) NSURLSessionDataTask *task;
@property (nonatomic, strong) NSMutableData *lineBuffer;
@property (nonatomic, strong) NSMutableString *resultText;
@property (nonatomic, copy) AxsAIStreamDeltaHandler deltaHandler;
@property (nonatomic, copy) AxsAIStreamCompletionHandler completionHandler;

+ (void)fetchModelsWithBaseURL:(NSString *)baseURL apiKey:(NSString *)apiKey completion:(AxsAIModelsCompletionHandler)completion;

- (void)requestWithBaseURL:(NSString *)baseURL apiKey:(NSString *)apiKey model:(NSString *)model prompt:(NSString *)prompt deltaHandler:(AxsAIStreamDeltaHandler)deltaHandler completion:(AxsAIStreamCompletionHandler)completion;
- (void)requestTextWithBaseURL:(NSString *)baseURL apiKey:(NSString *)apiKey model:(NSString *)model prompt:(NSString *)prompt userText:(NSString *)userText deltaHandler:(AxsAIStreamDeltaHandler)deltaHandler completion:(AxsAIStreamCompletionHandler)completion;
- (void)sendMessages:(NSArray *)messages baseURL:(NSString *)baseURL apiKey:(NSString *)apiKey model:(NSString *)model;
- (void)cancel;
- (void)appendData:(NSData *)data;
- (void)consumeCompleteLines;
- (void)consumeSSELineData:(NSData *)data;
- (void)parseSSEPayload:(NSString *)payload;
- (void)finishWithError:(NSError *)error;

@end
