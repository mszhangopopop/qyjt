#import "Preferences.h"

@interface AxsOrderListController : PSViewController <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic, strong) UITableView *orderTableView;
@property (nonatomic, strong) NSArray<NSString *> *identifiers;

- (NSArray<NSString *> *)candidateIdentifiers;
- (NSString *)orderKey;
- (NSString *)displayTitleForIdentifier:(NSString *)identifier;

@end
