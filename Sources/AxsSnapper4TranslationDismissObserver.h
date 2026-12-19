#import <UIKit/UIKit.h>

@interface AxsSnapper4TranslationDismissObserver : UIViewController

@property (nonatomic, weak) UIViewController *axs_snapper4_sheet;
@property (nonatomic, copy) void (^axs_snapper4_didDismiss)(void);

@end
