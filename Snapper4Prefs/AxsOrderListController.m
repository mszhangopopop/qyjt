#import "AxsOrderListController.h"
#import "AxsPrefsStore.h"

@implementation AxsOrderListController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.identifiers = [[AxsPrefsStore sharedStore] orderedIdentifiersForAvailableIdentifiers:[self candidateIdentifiers] key:[self orderKey]];
    self.orderTableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleGrouped];
    self.orderTableView.dataSource = self;
    self.orderTableView.delegate = self;
    [self.orderTableView setEditing:YES];
    self.orderTableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.orderTableView];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.orderTableView setEditing:YES animated:NO];
    [self.orderTableView reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)self.identifiers.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return 44.0;
}

- (CGFloat)tableView:(UITableView *)tableView estimatedHeightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return 44.0;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell"];
    if (cell == nil) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"cell"];
    }
    NSString *identifier = self.identifiers[indexPath.row];
    cell.textLabel.text = [self displayTitleForIdentifier:identifier];
    cell.showsReorderControl = YES;
    return cell;
}

- (BOOL)tableView:(UITableView *)tableView canMoveRowAtIndexPath:(NSIndexPath *)indexPath {
    return YES;
}

- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath {
    return YES;
}

- (UITableViewCellEditingStyle)tableView:(UITableView *)tableView editingStyleForRowAtIndexPath:(NSIndexPath *)indexPath {
    return UITableViewCellEditingStyleNone;
}

- (BOOL)tableView:(UITableView *)tableView shouldIndentWhileEditingRowAtIndexPath:(NSIndexPath *)indexPath {
    return NO;
}

- (NSIndexPath *)tableView:(UITableView *)tableView targetIndexPathForMoveFromRowAtIndexPath:(NSIndexPath *)sourceIndexPath toProposedIndexPath:(NSIndexPath *)proposedDestinationIndexPath {
    return proposedDestinationIndexPath;
}

- (void)tableView:(UITableView *)tableView moveRowAtIndexPath:(NSIndexPath *)sourceIndexPath toIndexPath:(NSIndexPath *)destinationIndexPath {
    NSMutableArray *identifiers = [self.identifiers mutableCopy];
    NSString *identifier = identifiers[sourceIndexPath.row];
    [identifiers removeObjectAtIndex:sourceIndexPath.row];
    [identifiers insertObject:identifier atIndex:destinationIndexPath.row];
    self.identifiers = identifiers;
    [[AxsPrefsStore sharedStore] setOrderedIdentifiers:identifiers key:[self orderKey]];
}

- (NSArray<NSString *> *)candidateIdentifiers {
    return @[];
}

- (NSString *)orderKey {
    return @"";
}

- (NSString *)displayTitleForIdentifier:(NSString *)identifier {
    return identifier;
}

@end
