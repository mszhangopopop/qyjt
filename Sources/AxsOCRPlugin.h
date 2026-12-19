#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

@class AxsResultWindow;

@interface AxsOCRPlugin : NSObject <Snapper4Plugin, AxsResultWindowDelegate>

@property (nonatomic, strong) AxsResultWindow *resultWindow;

- (void)showLoadingWindow;
- (void)showErrorWindow:(NSString *)message;
- (void)showEmptyWindow;
- (void)showResultWindow:(NSString *)text;

@end
