#import "Snapper4IconThemeController.h"
#import <CoreFoundation/CoreFoundation.h>

static NSString *SSSnapper4ResourcesBundlePath(void) {
    static NSString *cachedPath = nil;
    if (cachedPath.length == 0) {
        NSFileManager *fileManager = [NSFileManager defaultManager];
        NSString *relativePath = @"Library/Application Support/Snapper4/Snapper4Resources.bundle";
        for (NSString *prefix in @[ @"/", @"/var/jb" ]) {
            NSString *candidate = [prefix stringByAppendingPathComponent:relativePath];
            BOOL isDirectory = NO;
            if ([fileManager fileExistsAtPath:candidate isDirectory:&isDirectory] && isDirectory) {
                cachedPath = [candidate copy];
                break;
            }
        }
        if (cachedPath == nil) {
            for (NSString *root in @[ @"/var/containers/Bundle/Application", @"/var" ]) {
                for (NSString *entry in [fileManager contentsOfDirectoryAtPath:root error:nil]) {
                    if ([entry hasPrefix:@".jbroot"] || [entry hasPrefix:@"jbroot"]) {
                        NSString *candidate = [[root stringByAppendingPathComponent:entry] stringByAppendingPathComponent:relativePath];
                        BOOL isDirectory = NO;
                        if ([fileManager fileExistsAtPath:candidate isDirectory:&isDirectory] && isDirectory) {
                            cachedPath = [candidate copy];
                            break;
                        }
                    }
                }
                if (cachedPath != nil) {
                    break;
                }
            }
        }
    }
    return cachedPath;
}

static NSString *SSDiyIconDirectoryPath(void) {
    NSString *bundlePath = SSSnapper4ResourcesBundlePath();
    if (bundlePath.length == 0) {
        return nil;
    }
    return [bundlePath stringByAppendingPathComponent:@"diyicon"];
}

static NSString *SSCurrentIconThemeFolder(void) {
    CFPreferencesAppSynchronize(CFSTR("com.axs.snapper4.prefs"));
    CFTypeRef value = CFPreferencesCopyAppValue(CFSTR("iconThemeFolder"), CFSTR("com.axs.snapper4.prefs"));
    NSString *folder = nil;
    if (value != NULL) {
        if (CFGetTypeID(value) == CFStringGetTypeID()) {
            folder = CFBridgingRelease(value);
        } else {
            CFRelease(value);
        }
    }
    if (folder.length == 0) {
        return nil;
    }
    return folder;
}

static void SSWriteIconPreference(NSString *key, id value) {
    CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)value, CFSTR("com.axs.snapper4.prefs"));
    CFPreferencesAppSynchronize(CFSTR("com.axs.snapper4.prefs"));
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR("com.axs.snapper4.prefs/reload"),
                                         NULL, NULL, true);
}

@implementation Snapper4IconThemeController {
    UITableView *_themeTableView;
    NSArray<NSString *> *_folders;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"工具栏图标切换";
    self.view.backgroundColor = [UIColor systemGroupedBackgroundColor];
    _themeTableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleInsetGrouped];
    _themeTableView.dataSource = self;
    _themeTableView.delegate = self;
    _themeTableView.rowHeight = UITableViewAutomaticDimension;
    _themeTableView.estimatedRowHeight = 44.0;
    _themeTableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:_themeTableView];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    NSString *directory = SSDiyIconDirectoryPath();
    if (directory.length == 0) {
        _folders = @[];
    } else {
        NSFileManager *fileManager = [NSFileManager defaultManager];
        NSMutableArray<NSString *> *folders = [NSMutableArray array];
        for (NSString *entry in [fileManager contentsOfDirectoryAtPath:directory error:nil]) {
            if (![entry hasPrefix:@"."]) {
                BOOL isDirectory = NO;
                NSString *path = [directory stringByAppendingPathComponent:entry];
                if ([fileManager fileExistsAtPath:path isDirectory:&isDirectory] && isDirectory) {
                    [folders addObject:entry];
                }
            }
        }
        _folders = [folders sortedArrayUsingSelector:@selector(localizedStandardCompare:)];
    }
    [_themeTableView reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)_folders.count + 3;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return @"工具栏图标切换";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    return @"1、在diyicon文件夹里面创建子文件夹，然后把整套图标素材放进去。\n2、插件面板选择即可立即生效，无需注销或重启。\n3、某个素材缺失时自动回落到插件内置图标；要恢复原样请选「默认图标」。\n4、图标加载开关未启用时，采用文字显示";
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.row == 0) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"SSIconLoadingSwitchCell"];
        if (cell == nil) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"SSIconLoadingSwitchCell"];
            UISwitch *toggle = [[UISwitch alloc] init];
            [toggle addTarget:self action:@selector(ss_iconLoadingChanged:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = toggle;
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
        }
        cell.textLabel.text = @"启用图标加载";
        CFPreferencesAppSynchronize(CFSTR("com.axs.snapper4.prefs"));
        BOOL enabled = CFPreferencesGetAppBooleanValue(CFSTR("iconLoadingEnabled"), CFSTR("com.axs.snapper4.prefs"), NULL);
        [(UISwitch *)cell.accessoryView setOn:enabled != 0];
        return cell;
    }
    NSInteger rowCount = [self tableView:tableView numberOfRowsInSection:indexPath.section];
    if (indexPath.row == rowCount - 1) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"SSIconThemeActionCell"];
        if (cell == nil) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"SSIconThemeActionCell"];
        }
        cell.textLabel.text = @"打开素材目录";
        cell.textLabel.font = [UIFont systemFontOfSize:17.0];
        cell.textLabel.textColor = [UIColor systemBlueColor];
        cell.textLabel.numberOfLines = 1;
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
        cell.accessoryType = UITableViewCellAccessoryNone;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        return cell;
    }
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"SSIconThemeCell"];
    if (cell == nil) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"SSIconThemeCell"];
    }
    NSString *current = SSCurrentIconThemeFolder();
    NSString *folder = nil;
    NSString *title = nil;
    if (indexPath.row == 1) {
        title = @"默认图标";
    } else {
        folder = _folders[indexPath.row - 2];
        title = folder;
    }
    cell.textLabel.text = title;
    BOOL selected = [current isEqualToString:folder];
    if (indexPath.row == 1 && current == nil) {
        selected = YES;
    }
    cell.accessoryType = selected ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    cell.textLabel.font = [UIFont systemFontOfSize:17.0];
    cell.textLabel.textColor = [UIColor labelColor];
    cell.textLabel.numberOfLines = 1;
    cell.textLabel.textAlignment = NSTextAlignmentLeft;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    return cell;
}

- (void)ss_iconLoadingChanged:(UISwitch *)sender {
    SSWriteIconPreference(@"iconLoadingEnabled", @(sender.isOn));
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.row == 0) {
        return;
    }
    NSInteger rowCount = [self tableView:tableView numberOfRowsInSection:indexPath.section];
    if (indexPath.row == rowCount - 1) {
        [self openDiyDirectoryInFilza];
        return;
    }
    NSString *folder = nil;
    if (indexPath.row != 1) {
        folder = _folders[indexPath.row - 2];
    }
    NSString *current = SSCurrentIconThemeFolder();
    if (![current isEqualToString:folder] && (folder != nil || current != nil)) {
        SSWriteIconPreference(@"iconThemeFolder", folder);
        [tableView reloadData];
    }
}

- (void)openDiyDirectoryInFilza {
    UIApplication *application = [UIApplication sharedApplication];
    NSURL *filzaURL = [NSURL URLWithString:@"filza://"];
    NSString *directory = SSDiyIconDirectoryPath();
    NSString *encoded = nil;
    if (directory.length != 0) {
        encoded = [directory stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLPathAllowedCharacterSet]];
    }
    if (encoded.length != 0) {
        NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"filza://view%@", encoded]];
        if (url != nil) {
            [application openURL:url options:@{} completionHandler:^(BOOL success) {
                if (!success && filzaURL != nil) {
                    [application openURL:filzaURL options:@{} completionHandler:nil];
                }
            }];
            return;
        }
    }
    if (filzaURL != nil) {
        [application openURL:filzaURL options:@{} completionHandler:nil];
    }
}

@end
