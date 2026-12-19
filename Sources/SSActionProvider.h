#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

@class SSAction;

NS_ASSUME_NONNULL_BEGIN

@interface SSActionProvider : NSObject

+ (instancetype)sharedInstance;

- (nullable UIImage *)actionImageNamed:(NSString *)name fallbackSystemName:(nullable NSString *)systemName;
- (BOOL)isBottomPlugin:(id<Snapper4Plugin>)plugin;
- (nullable NSString *)toolbarTitleForPlugin:(id<Snapper4Plugin>)plugin;
- (nullable SSAction *)actionForPlugin:(id<Snapper4Plugin>)plugin;
- (nullable UIImage *)iconForPlugin:(id<Snapper4Plugin>)plugin;
- (SSAction *)cancelAction;
- (NSArray *)allRuntimePlugins;
- (NSArray<SSAction *> *)primaryActions;
- (SSAction *)actionForBuiltInIdentifier:(NSString *)identifier
                                   title:(NSString *)title
                                    icon:(nullable NSString *)icon
                                    kind:(NSInteger)kind;
- (NSArray<SSAction *> *)bottomActions;
- (NSArray<SSAction *> *)orderedActions:(NSArray<SSAction *> *)actions bottom:(BOOL)bottom;
- (BOOL)isActionEnabledInSettings:(SSAction *)action;
- (NSArray<SSAction *> *)primaryActionsForMode:(NSInteger)mode hasSelection:(BOOL)hasSelection;

@end

NS_ASSUME_NONNULL_END
