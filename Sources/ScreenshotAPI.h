#import <Foundation/Foundation.h>
#import "Snapper4Protocols.h"

NS_ASSUME_NONNULL_BEGIN

@interface ScreenshotAPI : NSObject
 {
    NSMutableDictionary *_pluginAdapters;
}
@property (nonatomic, strong) NSMutableDictionary *pluginAdapters;

+ (instancetype)sharedAPI;

- (BOOL)registerPlugin:(id<ScreenshotPlugin>)plugin;

@end

NS_ASSUME_NONNULL_END
