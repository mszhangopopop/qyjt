#import "Preferences.h"

@interface AxsActionsListController : PSListController

- (BOOL)isBottomRecord:(NSDictionary *)record;
- (PSSpecifier *)orderLink:(NSString *)title detail:(Class)detailClass;
- (PSSpecifier *)urlSchemeSpecifierForKey:(NSString *)key placeholder:(NSString *)placeholder;
- (id)urlSchemeValue:(PSSpecifier *)specifier;
- (void)setUrlScheme:(id)value specifier:(PSSpecifier *)specifier;
- (PSSpecifier *)switchSpecifierForIdentifier:(NSString *)identifier title:(NSString *)title defaultEnabled:(BOOL)defaultEnabled;
- (id)actionEnabled:(PSSpecifier *)specifier;
- (void)setActionEnabled:(id)value specifier:(PSSpecifier *)specifier;

@end
