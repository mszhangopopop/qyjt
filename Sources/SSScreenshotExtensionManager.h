#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSScreenshotExtensionManager : NSObject
 {
    NSMutableArray *_mutableExtensions;
    NSMutableArray *_mutableAllExtensions;
}
@property (nonatomic, strong) NSMutableArray *mutableExtensions;
@property (nonatomic, strong) NSMutableArray *mutableAllExtensions;
@property (nonatomic, readonly) NSArray *extensions;
@property (nonatomic, readonly) NSArray *allExtensions;

+ (instancetype)sharedInstance;

- (BOOL)isExtensionEnabled:(id)extension;
- (void)publishRegistryRecordForExtension:(id)extension;
- (void)publishAllRegistryRecords;
- (void)actionRegistryWasRebuilt:(NSNotification *)notification;
- (void)registerExtension:(id)extension;
- (void)reloadEnabledExtensions;
- (nullable id)extensionWithIdentifier:(NSString *)identifier;

@end

NS_ASSUME_NONNULL_END
