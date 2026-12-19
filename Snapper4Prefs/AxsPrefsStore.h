#import <Foundation/Foundation.h>

@interface AxsPrefsStore : NSObject

+ (instancetype)sharedStore;

- (NSUserDefaults *)defaults;
- (NSString *)prefixAndSuiteForIdentifier:(NSString *)identifier suite:(NSString **)suite;
- (BOOL)isActionEnabled:(NSString *)identifier defaultValue:(BOOL)defaultValue;
- (void)setActionEnabled:(BOOL)enabled identifier:(NSString *)identifier;
- (NSArray<NSString *> *)orderedIdentifiersForAvailableIdentifiers:(NSArray<NSString *> *)availableIdentifiers key:(NSString *)key;
- (void)setOrderedIdentifiers:(NSArray<NSString *> *)identifiers key:(NSString *)key;
- (NSArray<NSDictionary *> *)registeredPlugins;
- (void)postReload;

@end
