#import "AxsSnapper4TranslationDismissObserver.h"

@implementation AxsSnapper4TranslationDismissObserver

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!self.axs_snapper4_sheet.presentingViewController && self.axs_snapper4_didDismiss) {
            self.axs_snapper4_didDismiss();
        }
    });
}

@end
