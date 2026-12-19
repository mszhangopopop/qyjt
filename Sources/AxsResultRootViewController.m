#import "AxsResultRootViewController.h"
#import "Snapper4Exports.h"

extern BOOL AxsGetPrefBool(NSString *key, BOOL defaultValue);

@implementation AxsResultRootViewController

- (BOOL)shouldAutorotate {
    return YES;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    if (!AxsGetPrefBool(kPrefLandscapeSupport, YES)) {
        return UIInterfaceOrientationMaskPortrait;
    }
    return UIInterfaceOrientationMaskAll;
}

- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];
    if (self.onTransitionToSize) {
        self.onTransitionToSize(size);
    }
}

@end
