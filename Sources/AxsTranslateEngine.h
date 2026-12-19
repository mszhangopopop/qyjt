#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

typedef void (^AxsTranslateTextCompletionHandler)(NSString *translatedText, NSError *error);
typedef void (^AxsTranslateImageCompletionHandler)(NSString *sourceText, NSString *translatedText, NSError *error);

@interface AxsTranslateEngine : NSObject

+ (void)translateText:(NSString *)text fromLang:(NSString *)fromLang toLang:(NSString *)toLang appid:(NSString *)appid appKey:(NSString *)appKey completion:(AxsTranslateTextCompletionHandler)completion;
+ (void)translateImage:(UIImage *)image fromLang:(NSString *)fromLang toLang:(NSString *)toLang appid:(NSString *)appid appKey:(NSString *)appKey completion:(AxsTranslateImageCompletionHandler)completion;
+ (void)cancelCurrentTask;

@end
