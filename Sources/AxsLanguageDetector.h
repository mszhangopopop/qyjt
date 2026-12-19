#import <Foundation/Foundation.h>

@interface AxsLanguageDetector : NSObject

+ (double)chineseTokenRatioForText:(NSString *)text;
+ (BOOL)isPredominantlyChinese:(NSString *)text;
+ (NSString *)targetLanguageForText:(NSString *)text firstLang:(NSString *)firstLang secondLang:(NSString *)secondLang;

@end
