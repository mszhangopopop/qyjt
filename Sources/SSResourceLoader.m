#import "SSResourceLoader.h"
#import "SSPreferences.h"
#import "Snapper4Exports.h"

@implementation SSResourceLoader

+ (UIImage *)imageNamed:(NSString *)name
{
    if (![[SSPreferences sharedInstance] iconLoadingEnabled]) {
        return nil;
    }
    static NSBundle *resourcesBundle = nil;
    if (resourcesBundle == nil) {
        NSString *bundlePath = SSSnapper4ResourcesBundlePath();
        if (bundlePath != nil) {
            resourcesBundle = [NSBundle bundleWithPath:bundlePath];
        }
        if (resourcesBundle == nil) {
            return nil;
        }
    }
    NSString *path = [self pathForAssetNamed:name inBundle:resourcesBundle];
    if (path == nil) {
        return nil;
    }
    return [self imageAtPath:path];
}

+ (UIImage *)imageAtPath:(NSString *)path
{
    UIImage *image = [UIImage imageWithContentsOfFile:path];
    if (image == nil) {
        return nil;
    }
    return [UIImage imageWithCGImage:image.CGImage
                               scale:[self scaleForPath:path]
                         orientation:image.imageOrientation];
}

+ (CGFloat)scaleForPath:(NSString *)path
{
    NSString *lastComponent = [path lastPathComponent];
    if ([lastComponent containsString:@"@3x"]) {
        return 3.0;
    }
    if ([lastComponent containsString:@"@2x"]) {
        return 2.0;
    }
    return 1.0;
}

+ (NSString *)pathForAssetNamed:(NSString *)name inBundle:(NSBundle *)bundle
{
    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSArray<NSString *> *candidates = @[
        [NSString stringWithFormat:@"%@.png", name],
        [NSString stringWithFormat:@"%@@2x.png", name],
        [NSString stringWithFormat:@"%@@3x.png", name],
    ];
    NSString *themeFolder = [[SSPreferences sharedInstance] iconThemeFolder];
    if (themeFolder.length > 0) {
        NSString *themeDirectory = [[bundle bundlePath] stringByAppendingPathComponent:@"diyicon"];
        themeDirectory = [themeDirectory stringByAppendingPathComponent:themeFolder];
        for (NSString *candidate in candidates) {
            NSString *path = [themeDirectory stringByAppendingPathComponent:candidate];
            if ([fileManager fileExistsAtPath:path]) {
                return path;
            }
        }
    }
    for (NSString *candidate in candidates) {
        NSString *path = [[bundle bundlePath] stringByAppendingPathComponent:candidate];
        if ([fileManager fileExistsAtPath:path]) {
            return path;
        }
    }
    return nil;
}

+ (UIImage *)actionImageNamed:(NSString *)name fallbackSystemName:(NSString *)systemName
{
    return [self imageNamed:name];
}

@end
