#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSActionSettingsStore : NSObject

+ (instancetype)sharedInstance;
+ (BOOL)isBuiltInActionIdentifier:(NSString *)identifier;
+ (BOOL)isScreenshotExtensionIdentifier:(NSString *)identifier;
+ (BOOL)isScreenshotAPIPluginIdentifier:(NSString *)identifier;

- (NSUserDefaults *)currentDefaults;
- (nullable NSArray<NSString *> *)storedOrderForKey:(NSString *)key;
- (NSArray<NSString *> *)orderedIdentifiersForAvailableIdentifiers:(NSArray<NSString *> *)identifiers key:(NSString *)key;
- (void)setOrderedIdentifiers:(NSArray<NSString *> *)identifiers key:(NSString *)key;
- (NSArray<NSString *> *)orderedIdentifiersForAvailableIdentifiers:(NSArray<NSString *> *)identifiers;
- (void)setOrderedActionIdentifiers:(NSArray<NSString *> *)identifiers;
- (NSArray<NSString *> *)orderedToolbarIdentifiersForAvailableIdentifiers:(NSArray<NSString *> *)identifiers;
- (void)setOrderedToolbarActionIdentifiers:(NSArray<NSString *> *)identifiers;
- (NSArray<NSString *> *)orderedBottomIdentifiersForAvailableIdentifiers:(NSArray<NSString *> *)identifiers;
- (void)setOrderedBottomActionIdentifiers:(NSArray<NSString *> *)identifiers;
- (BOOL)isBuiltInActionIdentifier:(NSString *)identifier;
- (BOOL)isScreenshotExtensionIdentifier:(NSString *)identifier;
- (BOOL)isScreenshotAPIPluginIdentifier:(NSString *)identifier;
- (BOOL)isActionEnabled:(NSString *)identifier defaultValue:(BOOL)defaultValue;
- (BOOL)isScreenshotPluginEnabled:(NSString *)identifier defaultValue:(BOOL)defaultValue;
- (void)setActionEnabled:(BOOL)enabled identifier:(NSString *)identifier;
- (void)postCurrentPreferencesChanged;

@end

NS_ASSUME_NONNULL_END
