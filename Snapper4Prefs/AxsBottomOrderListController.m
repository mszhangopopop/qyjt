#import "AxsBottomOrderListController.h"
#import "AxsPrefsStore.h"

@implementation AxsBottomOrderListController

- (NSArray<NSString *> *)candidateIdentifiers {
    NSMutableArray<NSString *> *identifiers = [NSMutableArray array];
    for (NSDictionary *record in [[AxsPrefsStore sharedStore] registeredPlugins]) {
        BOOL isBottom = [record[@"bottom"] boolValue] || (([record[@"placements"] integerValue] >> 1) & 1);
        if (isBottom) {
            NSString *identifier = record[@"identifier"];
            if (identifier.length != 0) {
                [identifiers addObject:identifier];
            }
        }
    }
    return identifiers;
}

- (NSString *)orderKey {
    return @"bottomActionOrder";
}

- (NSString *)displayTitleForIdentifier:(NSString *)identifier {
    NSDictionary *builtinTitles = @{
        @"com.axs.snapper4.plugin.screenshot": @"截图",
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
