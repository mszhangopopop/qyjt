#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

@interface AxsAnnotationBasePlugin : NSObject <Snapper4Plugin>

- (BOOL)removeSnapAfterProcessing;
- (NSString *)pluginIdentifier;
- (UIImage *)image;
- (UIImage *)imageForMenuAndSettings;
- (BOOL)disabledInitially;
- (NSString *)name;

@end
