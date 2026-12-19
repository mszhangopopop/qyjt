#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

@class AxsResultWindow;
@class AxsAIStreamClient;

@interface AxsAIPlugin : NSObject <AxsResultWindowDelegate, Snapper4Plugin>

@property (nonatomic, strong) AxsResultWindow *resultWindow;
@property (nonatomic, assign) NSInteger toolIndex;
@property (nonatomic, strong) AxsAIStreamClient *streamClient;

- (instancetype)initWithToolIndex:(NSInteger)toolIndex;
- (BOOL)removeSnapAfterProcessing;
- (UIImage *)image;
- (UIImage *)imageForMenuAndSettings;
- (NSString *)pluginIdentifier;
- (BOOL)disabledInitially;
- (NSString *)name;
- (void)processImage:(UIImage *)image;
- (void)showQuestionInputDialogWithJpeg:(NSData *)jpeg baseURL:(NSString *)baseURL apiKey:(NSString *)apiKey model:(NSString *)model;
- (void)startRequestWithJpeg:(NSData *)jpeg baseURL:(NSString *)baseURL apiKey:(NSString *)apiKey model:(NSString *)model prompt:(NSString *)prompt;
- (UIViewController *)topMostViewController;
- (AxsResultWindow *)ensureResultWindow;
- (void)showLoadingWindow;
- (void)showErrorWindow:(NSString *)message;
- (void)showEmptyWindow;
- (void)resultWindowDidDismiss:(AxsResultWindow *)window;

@end
