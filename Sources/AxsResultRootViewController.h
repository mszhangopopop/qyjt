#import <UIKit/UIKit.h>

@interface AxsResultRootViewController : UIViewController

@property (nonatomic, copy) void (^onTransitionToSize)(CGSize size);

@end
