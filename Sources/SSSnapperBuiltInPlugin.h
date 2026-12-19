#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

NS_ASSUME_NONNULL_BEGIN

@interface SSSnapperBuiltInPlugin : NSObject <Snapper4Plugin>
 {
    BOOL _bottom;
    BOOL _defaultEnabled;
    NSString *_identifier;
    NSString *_displayName;
    NSString *_iconName;
    NSString *_displayInfo;
    NSInteger _actionKind;
}
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *displayName;
@property (nonatomic, copy, nullable) NSString *iconName;
@property (nonatomic, copy, nullable) NSString *displayInfo;
@property (nonatomic, assign) NSInteger actionKind;
@property (nonatomic, assign) BOOL bottom;
@property (nonatomic, assign) BOOL defaultEnabled;

- (instancetype)initWithIdentifier:(NSString *)identifier
                              name:(NSString *)name
                          iconName:(nullable NSString *)iconName
                        actionKind:(NSInteger)actionKind
                            bottom:(BOOL)bottom
                    defaultEnabled:(BOOL)defaultEnabled
                              info:(nullable NSString *)info;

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
- (NSInteger)ss_actionKind;
- (BOOL)ss_isBottomAction;
- (BOOL)isBottomPlugin;
- (BOOL)ss_isBuiltInAction;

@end

NS_ASSUME_NONNULL_END
