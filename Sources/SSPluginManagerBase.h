#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSPluginManagerBase : NSObject
 {
    NSMutableArray *_mutablePlugins;
    NSMutableArray *_mutableAllPlugins;
}
@property (nonatomic, strong) NSMutableArray *mutablePlugins;
@property (nonatomic, strong) NSMutableArray *mutableAllPlugins;
@property (nonatomic, readonly) NSArray *plugins;
@property (nonatomic, readonly) NSArray *allPlugins;

- (void)reloadEnabledPlugins;
- (void)sortPluginsLocked;
- (void)sortPlugins;
- (void)clear;
- (BOOL)isPluginEnabled:(id)plugin identifier:(NSString *)identifier;
- (void)registerPlugin:(id)plugin;

@end

NS_ASSUME_NONNULL_END
