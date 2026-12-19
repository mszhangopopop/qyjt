#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

NS_ASSUME_NONNULL_BEGIN

@interface SSAction : NSObject
 {
    NSString *_identifier;
    NSString *_title;
    UIImage *_image;
    NSInteger _kind;
    id<Snapper4Plugin> _plugin;
    id _screenshotExtension;
}
@property (nonatomic, strong) NSString *identifier;
@property (nonatomic, strong) NSString *title;
@property (nonatomic, strong) UIImage *image;
@property (nonatomic, assign) NSInteger kind;
@property (nonatomic, strong) id<Snapper4Plugin> plugin;
@property (nonatomic, strong) id screenshotExtension;

@end

NS_ASSUME_NONNULL_END
