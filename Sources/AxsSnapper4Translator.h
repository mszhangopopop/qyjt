#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^AxsSnapper4TranslatorCompletion)(NSString * _Nullable translatedText, NSString * _Nullable engineDisplayName, NSError * _Nullable error);

@interface AxsSnapper4Translator : NSObject <UIAdaptivePresentationControllerDelegate>

@property (nonatomic, strong, nullable) NSURLSessionDataTask *axs_snapper4_task;
@property (nonatomic, assign) NSUInteger axs_snapper4_generation;
@property (nonatomic, strong, nullable) UIWindow *axs_snapper4_systemWindow;
@property (nonatomic, weak, nullable) UIWindow *axs_snapper4_previousKeyWindow;
@property (nonatomic, strong, nullable) UIViewController *axs_snapper4_systemSheet;

- (void)axs_snapper4_cancel;
- (NSInteger)axs_snapper4_engine;
- (NSString *)axs_snapper4_engineDisplayName;
- (BOOL)axs_snapper4_usesSystemTranslation;
- (BOOL)axs_snapper4_usesBaiduImageTranslation;
- (void)axs_snapper4_translateText:(NSString *)text fromController:(nullable UIViewController *)controller completion:(nullable AxsSnapper4TranslatorCompletion)completion;

+ (NSString *)axs_snapper4_normalizedLanguage:(nullable NSString *)language;

@end

NS_ASSUME_NONNULL_END
