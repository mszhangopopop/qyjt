#import "Preferences.h"

@interface Snapper4AIServiceController : PSListController

- (void)openTokenHelp;
- (void)openTranslateHelp;
- (void)axs_snapper4_openYoudaoTranslateHelp;
- (void)axs_snapper4_openDeepLTranslateHelp;
- (void)openAIHelp;
- (void)fetchAIModels;
- (void)fetchOCRAIModels;
- (NSArray<NSString *> *)visionFirstOrder:(NSArray<NSString *> *)models;
- (void)fetchModelsWithCompletion:(void (^)(NSArray<NSString *> *models, NSError *error))completion;
- (id)readAIValue:(NSString *)key fallback:(id)fallback;
- (void)chooseAIModel:(NSArray<NSString *> *)models forKey:(NSString *)key title:(NSString *)title;
- (void)updateOCRModelFooter;
- (void)writeAIValue:(id)value forKey:(NSString *)key;
- (void)showAIMessage:(NSString *)message;
- (void)editAITool1Prompt;
- (void)editAITool2Prompt;
- (void)editOCRPrompt;
- (void)pushPromptEditorWithTitle:(NSString *)title prefKey:(NSString *)prefKey defaultText:(NSString *)defaultText;

@end
