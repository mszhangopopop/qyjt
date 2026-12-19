#import "SSActionProvider.h"
#import "SSAction.h"
#import "SSActionSettingsStore.h"
#import "SSPreferences.h"
#import "SSResourceLoader.h"
#import "Snapper4Exports.h"
#import "Snapper3PluginManager.h"
#import "Snapper4PluginManager.h"

@implementation SSActionProvider

+ (instancetype)sharedInstance
{
    static SSActionProvider *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}

- (UIImage *)actionImageNamed:(NSString *)name fallbackSystemName:(NSString *)systemName
{
    return [SSResourceLoader actionImageNamed:name fallbackSystemName:systemName];
}

- (BOOL)isBottomPlugin:(id<Snapper4Plugin>)plugin
{
    if (![plugin respondsToSelector:@selector(isBottomPlugin)]) {
        return NO;
    }
    return [plugin isBottomPlugin];
}

- (NSString *)toolbarTitleForPlugin:(id<Snapper4Plugin>)plugin
{
    if ([plugin respondsToSelector:@selector(toolbarTitle)]) {
        NSString *title = [plugin toolbarTitle];
        if (title.length > 0) {
            return title;
        }
    }
    static NSDictionary<NSString *, NSString *> *fallbackTitles = @{
        @"com.axs.snapper4.ai1": @"互译",
        @"com.axs.snapper4.ai2": @"问答",
        @"com.axs.snapper4.ocr": @"提字",
        @"com.axs.snapper4.plugin.long-screenshot": @"长图",
        @"com.axs.snapper4.plugin.qr": @"扫码",
        @"com.axs.snapper4.plugin.screenshot": @"截图",
        @"com.axs.snapper4.plugin.urlscheme": @"链接",
        @"com.axs.snapper4.plugin.urlscheme.bottom": @"链接",
        @"com.axs.snapper4.tag": @"标记",
        @"com.axs.snapper4.tag.bottom": @"标记",
        @"com.axs.snapper4.translate": @"翻译",
    };
    NSString *title = fallbackTitles[[plugin pluginIdentifier]];
    if (title == nil) {
        title = [plugin name];
    }
    return title;
}

- (SSAction *)actionForPlugin:(id<Snapper4Plugin>)plugin
{
    SSAction *action = [[SSAction alloc] init];
    action.plugin = plugin;
    action.identifier = [plugin pluginIdentifier];
    action.title = [self toolbarTitleForPlugin:plugin];
    action.image = [self iconForPlugin:plugin];
    action.kind = 4;
    return action;
}

- (UIImage *)iconForPlugin:(id<Snapper4Plugin>)plugin
{
    if ([[SSPreferences sharedInstance] iconLoadingEnabled]) {
        if ([plugin respondsToSelector:@selector(image)]) {
            UIImage *image = [plugin image];
            if (image != nil) {
                return image;
            }
        }
        if ([plugin respondsToSelector:@selector(imageForMenuAndSettings)]) {
            return [plugin imageForMenuAndSettings];
        }
    }
    return nil;
}

- (SSAction *)cancelAction
{
    SSAction *action = [[SSAction alloc] init];
    action.identifier = @"com.axs.snapper4.action.cancel";
    action.title = @"关闭";
    action.image = [self actionImageNamed:@"action_close" fallbackSystemName:@"xmark"];
    action.kind = 5;
    return action;
}

- (NSArray *)allRuntimePlugins
{
    NSMutableArray *plugins = [NSMutableArray array];
    [plugins addObjectsFromArray:[[Snapper4PluginManager sharedInstance] plugins]];
    [plugins addObjectsFromArray:[[Snapper3PluginManager sharedInstance] plugins]];
    return plugins;
}

- (NSArray<SSAction *> *)primaryActions
{
    NSMutableArray<SSAction *> *actions = [NSMutableArray array];
    [actions addObject:[self actionForBuiltInIdentifier:SSActionIdentifierCopy
                                                  title:@"复制"
                                                   icon:@"action_copy"
                                                   kind:1]];
    [actions addObject:[self actionForBuiltInIdentifier:SSActionIdentifierSave
                                                  title:@"保存"
                                                   icon:@"action_save"
                                                   kind:2]];
    [actions addObject:[self actionForBuiltInIdentifier:SSActionIdentifierShare
                                                  title:@"分享"
                                                   icon:@"action_share"
                                                   kind:3]];
    for (id<Snapper4Plugin> plugin in [self allRuntimePlugins]) {
        if (![self isBottomPlugin:plugin]) {
            [actions addObject:[self actionForPlugin:plugin]];
        }
    }
    [actions addObject:[self cancelAction]];
    return actions;
}

- (SSAction *)actionForBuiltInIdentifier:(NSString *)identifier
                                   title:(NSString *)title
                                    icon:(NSString *)icon
                                    kind:(NSInteger)kind
{
    SSAction *action = [[SSAction alloc] init];
    action.identifier = identifier;
    action.title = title;
    action.image = [self actionImageNamed:icon fallbackSystemName:icon];
    action.kind = kind;
    return action;
}

- (NSArray<SSAction *> *)bottomActions
{
    NSMutableArray<SSAction *> *actions = [NSMutableArray array];
    for (id<Snapper4Plugin> plugin in [self allRuntimePlugins]) {
        if ([self isBottomPlugin:plugin]) {
            [actions addObject:[self actionForPlugin:plugin]];
        }
    }
    return actions;
}

- (NSArray<SSAction *> *)orderedActions:(NSArray<SSAction *> *)actions bottom:(BOOL)bottom
{
    NSMutableArray<SSAction *> *result = [NSMutableArray array];
    NSMutableArray<NSString *> *identifiers = [NSMutableArray array];
    for (SSAction *action in actions) {
        [identifiers addObject:action.identifier];
    }
    SSActionSettingsStore *store = [SSActionSettingsStore sharedInstance];
    NSArray<NSString *> *orderedIdentifiers = bottom
        ? [store orderedBottomIdentifiersForAvailableIdentifiers:identifiers]
        : [store orderedToolbarIdentifiersForAvailableIdentifiers:identifiers];
    NSMutableDictionary<NSString *, SSAction *> *actionsByIdentifier = [NSMutableDictionary dictionary];
    for (SSAction *action in actions) {
        actionsByIdentifier[action.identifier] = action;
    }
    for (NSString *identifier in orderedIdentifiers) {
        SSAction *action = actionsByIdentifier[identifier];
        if (action != nil) {
            [result addObject:action];
        }
    }
    for (SSAction *action in actions) {
        if (![result containsObject:action]) {
            [result addObject:action];
        }
    }
    return result;
}

- (BOOL)isActionEnabledInSettings:(SSAction *)action
{
    if (action == nil) {
        return YES;
    }
    return [[SSActionSettingsStore sharedInstance] isActionEnabled:action.identifier defaultValue:YES];
}

- (NSArray<SSAction *> *)primaryActionsForMode:(NSInteger)mode hasSelection:(BOOL)hasSelection
{
    if (!hasSelection) {
        NSMutableArray<SSAction *> *enabled = [NSMutableArray array];
        for (SSAction *action in [self bottomActions]) {
            if ([self isActionEnabledInSettings:action]) {
                [enabled addObject:action];
            }
        }
        NSMutableArray<SSAction *> *result = [[self orderedActions:enabled bottom:YES] mutableCopy];
        SSAction *cancel = [self cancelAction];
        if (cancel != nil) {
            [result addObject:cancel];
        }
        return result;
    }

    NSArray<NSString *> *priorityIdentifiers = @[
        SSActionIdentifierSave,
        SSActionIdentifierCopy,
        SSActionIdentifierShare,
        @"com.axs.snapper4.plugin.qr",
        @"com.axs.snapper4.plugin.urlscheme",
    ];
    NSMutableDictionary<NSString *, SSAction *> *actionsByIdentifier = [NSMutableDictionary dictionary];
    for (SSAction *action in [self primaryActions]) {
        actionsByIdentifier[action.identifier] = action;
    }
    for (SSAction *action in [self bottomActions]) {
        actionsByIdentifier[action.identifier] = action;
    }
    NSMutableArray<SSAction *> *prioritized = [NSMutableArray array];
    for (NSString *identifier in priorityIdentifiers) {
        SSAction *action = actionsByIdentifier[identifier];
        if (action != nil && [self isActionEnabledInSettings:action]) {
            [prioritized addObject:action];
        }
    }
    NSMutableArray<SSAction *> *result = [[self orderedActions:prioritized bottom:NO] mutableCopy];
    NSMutableSet<NSString *> *includedIdentifiers = [NSMutableSet setWithArray:[result valueForKey:@"identifier"]];
    NSSet<NSString *> *excludedTitles = [NSSet setWithArray:@[
        @"保存", @"复制", @"分享", @"二维码", @"关闭", @"截图", @"URL 跳转",
        @"URL Scheme", @"Save", @"Copy", @"Share", @"QR Code", @"Close", @"Screenshot",
    ]];
    for (NSArray<SSAction *> *group in @[[self primaryActions]]) {
        for (SSAction *action in group) {
        if (action.kind == 4 &&
            ![includedIdentifiers containsObject:action.identifier] &&
            ![excludedTitles containsObject:action.title] &&
            [self isActionEnabledInSettings:action]) {
            [result addObject:action];
            [includedIdentifiers addObject:action.identifier];
        }
        }
    }
    result = [[self orderedActions:result bottom:NO] mutableCopy];
    SSAction *cancel = [self cancelAction];
    if (cancel != nil) {
        [result addObject:cancel];
    }
    return result;
}

@end
