#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSPluginRegistry : NSObject

@property (nonatomic, readonly) NSArray<NSDictionary *> *records;

+ (instancetype)sharedInstance;

- (NSUserDefaults *)defaults;
- (NSArray<NSDictionary *> *)recordsLocked;
- (void)notifyChanged;
- (void)reset;
- (void)upsertIdentifier:(NSString *)identifier
                    name:(nullable NSString *)name
                    info:(nullable NSString *)info
          defaultEnabled:(BOOL)defaultEnabled;
- (void)upsertIdentifier:(NSString *)identifier
                    name:(nullable NSString *)name
                    info:(nullable NSString *)info
          defaultEnabled:(BOOL)defaultEnabled
                 builtIn:(BOOL)builtIn;
- (void)upsertIdentifier:(NSString *)identifier
                    name:(nullable NSString *)name
                    info:(nullable NSString *)info
          defaultEnabled:(BOOL)defaultEnabled
                 builtIn:(BOOL)builtIn
                  bottom:(BOOL)bottom;
- (void)upsertIdentifier:(NSString *)identifier
                    name:(nullable NSString *)name
                    info:(nullable NSString *)info
          defaultEnabled:(BOOL)defaultEnabled
                 builtIn:(BOOL)builtIn
              placements:(NSUInteger)placements;
- (void)upsertIdentifier:(NSString *)identifier
                    name:(nullable NSString *)name
                    info:(nullable NSString *)info
          defaultEnabled:(BOOL)defaultEnabled
                 builtIn:(BOOL)builtIn
              placements:(NSUInteger)placements
           screenshotAPI:(BOOL)screenshotAPI;

@end

NS_ASSUME_NONNULL_END
