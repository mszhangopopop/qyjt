#import <UIKit/UIKit.h>

@interface Snapper4DeepLinkPickerController : UIViewController <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic, strong) UITableView *tableView;

- (void)closePressed;

@end
