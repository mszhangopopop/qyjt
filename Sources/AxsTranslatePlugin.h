#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

@class AxsResultWindow;
@class AxsSnapper4Translator;

@interface AxsTranslatePlugin : NSObject <Snapper4Plugin, AxsResultWindowDelegate>

@property (nonatomic, strong) AxsResultWindow *resultWindow;
@property (nonatomic, strong) AxsSnapper4Translator *translator;
@property (nonatomic, assign) NSUInteger requestGeneration;

@end
