#import "AxsActionOrderListController.h"
#import "AxsPrefsStore.h"

@implementation AxsActionOrderListController

- (NSArray<NSString *> *)candidateIdentifiers {
    NSMutableArray<NSString *> *identifiers = [NSMutableArray arrayWithArray:@[
        @"com.axs.snapper4.action.save",
        @"com.axs.snapper4.action.copy",
        @"com.axs.snapper4.action.share",
    ]];
    for (NSDictionary *record in [[AxsPrefsStore sharedStore] registeredPlugins]) {
        BOOL isBottom = [record[@"bottom"] boolValue] || (([record[@"placements"] integerValue] >> 1) & 1);
        if (!isBottom) {
            NSString *identifier = record[@"identifier"];
            if (identifier.length != 0) {
                [identifiers addObject:identifier];
            }
        }
    }
    return identifiers;
}

- (NSString *)orderKey {
    return @"toolbarActionOrder";
}

- (NSString *)displayTitleForIdentifier:(NSString *)identifier {
    NSDictionary *builtinTitles = @{
        @"com.axs.snapper4.action.copy": @"复制",
        @"com.axs.snapper4.action.save": @"保存",
        @"com.axs.snapper4.action.share": @"分享",
    };
    NSString *title = builtinTitles[identifier];
    if (title.length == 0) {
        for (NSDictionary *record in [[AxsPrefsStore sharedStore] registeredPlugins]) {
            if ([record[@"identifier"] isEqualToString:identifier]) {
                title = record[@"name"];
                if (title.length != 0) {
                    return title;
                }
                break;
            }
        }
        title = [identifier lastPathComponent];
    }
    return title;
}

@end
