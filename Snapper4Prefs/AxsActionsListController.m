#import "AxsActionsListController.h"
#import "AxsPrefsStore.h"
#import "AxsActionOrderListController.h"
#import "AxsBottomOrderListController.h"

@implementation AxsActionsListController

- (NSArray *)specifiers {
    if (_specifiers == nil) {
        NSMutableArray *specifiers = [NSMutableArray array];
        NSArray *plugins = [[AxsPrefsStore sharedStore] registeredPlugins];
        NSDictionary *snapper3Titles = @{
            @"com.axs.snapper4.plugin.qr": @"二维码",
            @"com.axs.snapper4.plugin.screenshot": @"截图",
            @"com.axs.snapper4.plugin.urlscheme": @"URL 跳转",
        };
        [specifiers addObject:[PSSpecifier groupSpecifierWithName:@"区域截图工具栏"]];
        NSArray *builtinActions = @[
            @{ @"id": @"com.axs.snapper4.action.save", @"name": @"保存" },
            @{ @"id": @"com.axs.snapper4.action.copy", @"name": @"复制" },
            @{ @"id": @"com.axs.snapper4.action.share", @"name": @"分享" },
        ];
        for (NSDictionary *action in builtinActions) {
            [specifiers addObject:[self switchSpecifierForIdentifier:action[@"id"] title:action[@"name"] defaultEnabled:YES]];
        }
        BOOL urlSchemeEnabled = [[AxsPrefsStore sharedStore] isActionEnabled:@"com.axs.snapper4.plugin.urlscheme" defaultValue:NO];
        for (NSDictionary *record in plugins) {
            if ([self isBottomRecord:record]) {
                continue;
            }
            NSString *identifier = record[@"identifier"];
            NSString *title = nil;
            if ([identifier hasPrefix:@"com.jontelang.snapper3.plugin."]) {
                title = snapper3Titles[identifier];
            }
            if (title == nil) {
                title = record[@"name"];
            }
            [specifiers addObject:[self switchSpecifierForIdentifier:identifier title:title defaultEnabled:[record[@"defaultEnabled"] boolValue]]];
            if ([identifier isEqualToString:@"com.axs.snapper4.plugin.urlscheme"] && urlSchemeEnabled) {
                [specifiers addObject:[self urlSchemeSpecifierForKey:@"urlSchemeForPlugin" placeholder:@"输入要跳转的链接"]];
            }
        }
        [specifiers addObject:[self orderLink:@"区域截图工具栏排序" detail:[AxsActionOrderListController class]]];
        [specifiers addObject:[PSSpecifier groupSpecifierWithName:@"底部工具栏"]];
        BOOL bottomUrlSchemeEnabled = [[AxsPrefsStore sharedStore] isActionEnabled:@"com.axs.snapper4.plugin.urlscheme.bottom" defaultValue:NO];
        for (NSDictionary *record in plugins) {
            if (![self isBottomRecord:record]) {
                continue;
            }
            NSString *identifier = record[@"identifier"];
            NSString *title = nil;
            if ([identifier hasPrefix:@"com.jontelang.snapper3.plugin."]) {
                title = snapper3Titles[identifier];
            }
            if (title == nil) {
                title = record[@"name"];
            }
            [specifiers addObject:[self switchSpecifierForIdentifier:identifier title:title defaultEnabled:[record[@"defaultEnabled"] boolValue]]];
            if ([identifier isEqualToString:@"com.axs.snapper4.plugin.urlscheme.bottom"] && bottomUrlSchemeEnabled) {
                [specifiers addObject:[self urlSchemeSpecifierForKey:@"urlSchemeForBottomPlugin" placeholder:@"留空则沿用区域工具栏链接"]];
            }
        }
        [specifiers addObject:[self orderLink:@"底部工具栏排序" detail:[AxsBottomOrderListController class]]];
        _specifiers = specifiers;
    }
    return _specifiers;
}

- (BOOL)isBottomRecord:(NSDictionary *)record {
    if ([record[@"bottom"] boolValue]) {
        return YES;
    }
    return ([record[@"placements"] integerValue] >> 1) & 1;
}

- (PSSpecifier *)orderLink:(NSString *)title detail:(Class)detailClass {
    return [PSSpecifier preferenceSpecifierNamed:title
                                          target:self
                                             set:nil
                                             get:nil
                                          detail:detailClass
                                            cell:PSLinkCell
                                            edit:nil];
}

- (PSSpecifier *)urlSchemeSpecifierForKey:(NSString *)key placeholder:(NSString *)placeholder {
    PSSpecifier *specifier = [PSSpecifier preferenceSpecifierNamed:@"自定义URL链接"
                                                              target:self
                                                                 set:@selector(setUrlScheme:specifier:)
                                                                 get:@selector(urlSchemeValue:)
                                                              detail:nil
                                                                cell:PSEditTextCell
                                                                edit:nil];
    [specifier setProperty:@"com.axs.snapper4.prefs" forKey:@"defaults"];
    [specifier setProperty:key forKey:@"key"];
    [specifier setProperty:@"" forKey:@"default"];
    [specifier setProperty:placeholder forKey:@"placeholder"];
    [specifier setProperty:@(UIKeyboardTypeURL) forKey:@"keyboardType"];
    [specifier setProperty:@(NSTextAlignmentLeft) forKey:@"textAlignment"];
    [specifier setProperty:@(UITextAutocorrectionTypeNo) forKey:@"autoCorrectionType"];
    return specifier;
}

- (id)urlSchemeValue:(PSSpecifier *)specifier {
    NSString *key = specifier.properties[@"key"];
    if (key == nil) {
        key = @"urlSchemeForPlugin";
    }
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:@"com.axs.snapper4.prefs"];
    NSString *value = [defaults stringForKey:key];
    if (value.length == 0) {
        value = specifier.properties[@"default"];
    }
    if (value == nil) {
        value = @"";
    }
    return value;
}

- (void)setUrlScheme:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = specifier.properties[@"key"];
    if (key == nil) {
        key = @"urlSchemeForPlugin";
    }
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:@"com.axs.snapper4.prefs"];
    [defaults setObject:value forKey:key];
    [defaults synchronize];
    [[AxsPrefsStore sharedStore] postReload];
}

- (PSSpecifier *)switchSpecifierForIdentifier:(NSString *)identifier title:(NSString *)title defaultEnabled:(BOOL)defaultEnabled {
    PSSpecifier *specifier = [PSSpecifier preferenceSpecifierNamed:title
                                                              target:self
                                                                 set:@selector(setActionEnabled:specifier:)
                                                                 get:@selector(actionEnabled:)
                                                              detail:nil
                                                                cell:PSSwitchCell
                                                                edit:nil];
    [specifier setProperty:identifier forKey:@"identifier"];
    [specifier setProperty:@(defaultEnabled) forKey:@"default"];
    [specifier setProperty:@"com.axs.snapper4.prefs" forKey:@"defaults"];
    return specifier;
}

- (id)actionEnabled:(PSSpecifier *)specifier {
    BOOL defaultValue = [specifier.properties[@"default"] boolValue];
    BOOL enabled = [[AxsPrefsStore sharedStore] isActionEnabled:specifier.properties[@"identifier"] defaultValue:defaultValue];
    return @(enabled);
}

- (void)setActionEnabled:(id)value specifier:(PSSpecifier *)specifier {
    NSString *identifier = specifier.properties[@"identifier"];
    [[AxsPrefsStore sharedStore] setActionEnabled:[value boolValue] identifier:identifier];
    if ([identifier isEqualToString:@"com.axs.snapper4.plugin.urlscheme"] ||
        [identifier isEqualToString:@"com.axs.snapper4.plugin.urlscheme.bottom"]) {
        _specifiers = nil;
        [self reloadSpecifiers];
    }
}

@end
