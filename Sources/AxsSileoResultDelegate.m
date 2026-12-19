#import "AxsSileoResultDelegate.h"
#import "AxsResultWindow.h"
#import "AxsSnapper4Translator.h"

@interface AxsAIStreamClient : NSObject
- (void)cancel;
@end

extern __attribute__((visibility("hidden"))) AxsResultWindow *AxsSileoSharedResultWindow;
extern __attribute__((visibility("hidden"))) AxsSnapper4Translator *AxsSileoSharedTranslator;
extern __attribute__((visibility("hidden"))) AxsAIStreamClient *AxsSileoSharedAIClient;

@implementation AxsSileoResultDelegate

- (void)resultWindowWillDismiss:(AxsResultWindow *)window {
    [AxsSileoSharedTranslator axs_snapper4_cancel];
    [AxsSileoSharedAIClient cancel];
}

- (void)resultWindowDidDismiss:(AxsResultWindow *)window {
    [AxsSileoSharedAIClient cancel];
    AxsSileoSharedAIClient = nil;
    AxsSileoSharedResultWindow = nil;
}

@end
