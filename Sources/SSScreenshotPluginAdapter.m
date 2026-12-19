#import "SSScreenshotPluginAdapter.h"
#import "SSScreenshotExtensionContext.h"

@implementation SSScreenshotPluginAdapter

- (instancetype)initWithPlugin:(id<ScreenshotPlugin>)plugin
{
    self = [super init];
    if (self) {
        _plugin = plugin;
    }
    return self;
}

- (BOOL)removeSnapAfterProcessing
{
    return NO;
}

- (UIImage *)image
{
    return [self.plugin image];
}

- (UIImage *)imageForMenuAndSettings
{
    return [self.plugin image];
}

- (NSString *)pluginIdentifier
{
    return [self.plugin identifier];
}

- (BOOL)shouldRegister
{
    if (![self.plugin respondsToSelector:@selector(shouldRegister)]) {
        return YES;
    }
    return [self.plugin shouldRegister];
}

- (BOOL)showInSettings
{
    if (![self.plugin respondsToSelector:@selector(showInSettings)]) {
        return YES;
    }
    return [self.plugin showInSettings];
}

- (BOOL)disabledInitially
{
    if (![self.plugin respondsToSelector:@selector(disabledInitially)]) {
        return NO;
    }
    return [self.plugin disabledInitially];
}

- (NSString *)name
{
    return [self.plugin name];
}

- (NSString *)info
{
    return nil;
}

- (NSString *)tweakIdentifier
{
    return [self.plugin identifier];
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

- (void)processImage:(UIImage *)image
{
    if ([self.plugin respondsToSelector:@selector(processImage:)]) {
        [(id)self.plugin processImage:image];
    } else if ([self.plugin respondsToSelector:@selector(performWithContext:completion:)]) {
        SSScreenshotExtensionContext *context =
            [[SSScreenshotExtensionContext alloc] initWithImage:image
                                                     fullScreen:NO
                                                     sourceRect:CGRectZero
                                                   canvasBounds:CGRectZero
                                                    captureMode:0];
        [self.plugin performWithContext:context completion:^(BOOL success, NSError *error) {
        }];
    }
}

- (BOOL)isBottomPlugin
{
    if (![self.plugin respondsToSelector:@selector(isBottomPlugin)]) {
        return NO;
    }
    return [self.plugin isBottomPlugin];
}

- (BOOL)ss_handlesActionBarActionBeforeCapture
{
    if (![self.plugin respondsToSelector:@selector(ss_handlesActionBarActionBeforeCapture)]) {
        return NO;
    }
    return [(id)self.plugin ss_handlesActionBarActionBeforeCapture];
}

- (void)internal_doActionBarAction:(NSInteger)action
{
    if (![self.plugin respondsToSelector:@selector(internal_doActionBarAction:)]) {
        return;
    }
    [(id)self.plugin internal_doActionBarAction:action];
}

- (BOOL)ss_isScreenshotAPIPlugin
{
    return YES;
}

@end
