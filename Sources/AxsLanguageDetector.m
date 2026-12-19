#import "AxsLanguageDetector.h"

@implementation AxsLanguageDetector

+ (double)chineseTokenRatioForText:(NSString *)text {
    NSUInteger length = [text length];
    if (length == 0) {
        return 0.0;
    }
    unichar characters[length];
    [text getCharacters:characters range:NSMakeRange(0, length)];
    NSUInteger chineseCount = 0;
    NSUInteger letterCount = 0;
    NSUInteger i = 0;
    while (i < length) {
        unichar c = characters[i];
        uint32_t masked = c & 0xfc00;
        if (masked != 0xdc00) {
            if (masked == 0xd800) {
                i += 1;
            } else if ((((uint32_t)c - 0x4e00) >> 9 < 0x29) || (((uint32_t)c - 0x3400) >> 6 < 0x67)) {
                chineseCount += 1;
            } else if (((uint32_t)(c & 0xffdf) - 0x41) < 0x1a) {
                letterCount += 1;
            }
        }
        i += 1;
    }
    if (chineseCount + letterCount == 0) {
        return 0.0;
    }
    return (double)chineseCount / (double)(chineseCount + letterCount);
}

+ (BOOL)isPredominantlyChinese:(NSString *)text {
    return [self chineseTokenRatioForText:text] >= 0.5;
}

+ (NSString *)targetLanguageForText:(NSString *)text firstLang:(NSString *)firstLang secondLang:(NSString *)secondLang {
    BOOL chinese = [self isPredominantlyChinese:text];
    NSString *first = firstLang ?: @"zh";
    NSString *second = secondLang ?: @"en";
    return chinese ? second : first;
}

@end
