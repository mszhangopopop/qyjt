#import "Snapper4DeepLinkPickerController.h"

static NSArray<NSArray<NSDictionary *> *> *Snapper4DeepLinkSections(void) {
    return @[
        @[
            @{ @"name": @"Sn4插件截图", @"url": @"prefs:root=snapper4_freeze" },
            @{ @"name": @"Sn4长截图", @"url": @"prefs:root=snapper4_long" },
            @{ @"name": @"仅截屏套壳", @"url": @"prefs:root=screenshot-shell" },
            @{ @"name": @"仅截图水印", @"url": @"prefs:root=screenshot-watermark" },
            @{ @"name": @"截屏套壳+水印", @"url": @"prefs:root=screenshot-both" },
        ],
        @[
            @{ @"name": @"关闭截屏自动美化", @"url": @"prefs:root=screenshot-off" },
            @{ @"name": @"仅录屏套壳", @"url": @"prefs:root=recording-shell" },
            @{ @"name": @"仅录屏水印", @"url": @"prefs:root=recording-watermark" },
            @{ @"name": @"录屏套壳+水印", @"url": @"prefs:root=recording-both" },
            @{ @"name": @"关闭录屏自动美化", @"url": @"prefs:root=recording-off" },
        ],
    ];
}

@implementation Snapper4DeepLinkPickerController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemGroupedBackgroundColor];
    self.title = @"URL 触发链接";
    UIBarButtonItem *closeItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(closePressed)];
    self.navigationItem.rightBarButtonItem = closeItem;
    UITableView *tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    tableView.translatesAutoresizingMaskIntoConstraints = NO;
    tableView.delegate = self;
    tableView.dataSource = self;
    tableView.rowHeight = 52.0;
    tableView.sectionFooterHeight = UITableViewAutomaticDimension;
    [self.view addSubview:tableView];
    self.tableView = tableView;
    [NSLayoutConstraint activateConstraints:@[
        [tableView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [tableView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
    ]];
}

- (void)closePressed {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)Snapper4DeepLinkSections()[section].count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    static NSString *const titles[] = {
        @"截屏动作档（点按手势 = 立即截取当前屏幕并按所选模式出图）",
        @"开关档（切换全局自动处理状态）",
    };
    return titles[section];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"SSDeepLinkCell"];
    if (cell == nil) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"SSDeepLinkCell"];
    }
    NSDictionary *item = Snapper4DeepLinkSections()[indexPath.section][indexPath.row];
    cell.textLabel.text = item[@"name"];
    cell.textLabel.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightMedium];
    cell.textLabel.textColor = [UIColor labelColor];
    cell.detailTextLabel.text = item[@"url"];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:13.0];
    cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
    return cell;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 1) {
        return @"点击条目即复制对应链接，再到 SquidGesture Pro 等手势插件中配置动作即可触发。";
    }
    return nil;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *item = Snapper4DeepLinkSections()[indexPath.section][indexPath.row];
    NSString *url = item[@"url"];
    [UIPasteboard generalPasteboard].string = url;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"已复制到剪贴板" message:url preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
