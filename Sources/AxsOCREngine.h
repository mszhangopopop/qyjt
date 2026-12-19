#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

typedef void (^AxsOCRCompletionHandler)(NSString *text, NSError *error);

@interface AxsOCREngine : NSObject

+ (BOOL)usesAIModel;
+ (void)recognizeImage:(UIImage *)image withToken:(NSString *)token completion:(AxsOCRCompletionHandler)completion;
+ (void)cancelCurrentTask;

@end
