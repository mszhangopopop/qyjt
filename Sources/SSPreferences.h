#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSPreferences : NSObject {
    BOOL _enabled;
    NSInteger _homePowerMode;
    NSTimeInterval _screenshotDelay;
}

@property (nonatomic, assign, getter=isEnabled) BOOL enabled;
@property (nonatomic, assign) BOOL iconLoadingEnabled;
@property (nonatomic, copy, nullable) NSString *iconThemeFolder;
@property (nonatomic, assign) NSInteger homePowerMode;
@property (nonatomic, assign) NSTimeInterval screenshotDelay;

+ (instancetype)sharedInstance;

- (instancetype)initPrivate;
- (void)reload;
- (id)valueForKey:(NSString *)key
          current:(NSUserDefaults *)current
           legacy:(NSUserDefaults *)legacy;

@end

NS_ASSUME_NONNULL_END
