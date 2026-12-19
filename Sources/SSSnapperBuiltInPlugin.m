#import "SSSnapperBuiltInPlugin.h"
#import "SSResourceLoader.h"

@implementation SSSnapperBuiltInPlugin

- (instancetype)initWithIdentifier:(NSString *)identifier
                              name:(NSString *)name
                          iconName:(NSString *)iconName
                        actionKind:(NSInteger)actionKind
                            bottom:(BOOL)bottom
                    defaultEnabled:(BOOL)defaultEnabled
                              info:(NSString *)info
{
    self = [super init];
    if (self) {
        _identifier = [identifier copy];
        _displayName = [name copy];
        _iconName = [iconName copy];
        _displayInfo = [info copy];
        _actionKind = actionKind;
        _bottom = bottom;
        _defaultEnabled = defaultEnabled;
    }
    return self;
}

- (BOOL)removeSnapAfterProcessing
{
    return NO;
}

- (UIImage *)image
{
    return [SSResourceLoader imageNamed:self.iconName];
}

- (UIImage *)imageForMenuAndSettings
{
    return [SSResourceLoader imageNamed:self.iconName];
}

- (NSString *)pluginIdentifier
{
    return self.identifier;
}

- (BOOL)shouldRegister
{
    return YES;
}

- (BOOL)showInSettings
{
    return YES;
}

- (BOOL)disabledInitially
{
    return !self.defaultEnabled;
}

- (NSString *)name
{
    return self.displayName;
}

- (NSString *)info
{
    return self.displayInfo;
}

- (NSString *)tweakIdentifier
{
    return self.identifier;
}

- (NSString *)email
{
    return nil;
}

- (NSString *)twitter
{
    return nil;
}

- (NSString *)website
{
    return nil;
}

- (NSInteger)ss_actionKind
{
    return self.actionKind;
}

- (BOOL)ss_isBottomAction
{
    return self.bottom;
}

- (BOOL)isBottomPlugin
{
    return self.bottom;
}

- (BOOL)ss_isBuiltInAction
{
    return YES;
}

@end
