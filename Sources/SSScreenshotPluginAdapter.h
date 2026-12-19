#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

NS_ASSUME_NONNULL_BEGIN

@interface SSScreenshotPluginAdapter : NSObject <Snapper3Plugin>
 {
    id<ScreenshotPlugin> _plugin;
}
@property (nonatomic, readonly) id<ScreenshotPlugin> plugin;

- (instancetype)initWithPlugin:(id<ScreenshotPlugin>)plugin;

- (BOOL)removeSnapAfterProcessing;
- (nullable UIImage *)image;
- (nullable UIImage *)imageForMenuAndSettings;
- (NSString *)pluginIdentifier;
- (BOOL)shouldRegister;
- (BOOL)showInSettings;
- (BOOL)disabledInitially;
- (NSString *)name;
- (nullable NSString *)info;
- (nullable NSString *)tweakIdentifier;
- (nullable NSString *)email;
- (nullable NSString *)twitter;
- (nullable NSString *)website;
- (void)processImage:(UIImage *)image;
- (BOOL)isBottomPlugin;
- (BOOL)ss_handlesActionBarActionBeforeCapture;
- (void)internal_doActionBarAction:(NSInteger)action;
- (BOOL)ss_isScreenshotAPIPlugin;

@end

NS_ASSUME_NONNULL_END
