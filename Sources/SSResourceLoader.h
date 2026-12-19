#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSResourceLoader : NSObject

+ (nullable UIImage *)imageNamed:(NSString *)name;
+ (nullable UIImage *)imageAtPath:(NSString *)path;
+ (CGFloat)scaleForPath:(NSString *)path;
+ (nullable NSString *)pathForAssetNamed:(NSString *)name inBundle:(NSBundle *)bundle;
+ (nullable UIImage *)actionImageNamed:(NSString *)name fallbackSystemName:(nullable NSString *)systemName;

@end

NS_ASSUME_NONNULL_END
