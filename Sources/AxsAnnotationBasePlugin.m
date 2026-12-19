#import "AxsAnnotationBasePlugin.h"
#import "SSResourceLoader.h"

@implementation AxsAnnotationBasePlugin

- (BOOL)removeSnapAfterProcessing {
    return YES;
}

- (NSString *)pluginIdentifier {
    return @"com.axs.snapper4.tag";
}

- (UIImage *)image {
    return [SSResourceLoader actionImageNamed:@"tag" fallbackSystemName:@"square.and.pencil"];
}

- (UIImage *)imageForMenuAndSettings {
    return [self image];
}

- (BOOL)disabledInitially {
    return NO;
}

- (NSString *)name {
    return @"Axs-标记";
}

@end
