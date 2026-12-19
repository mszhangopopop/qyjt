#import "Preferences.h"

@class Snapper4DeepLinkPickerController;

@interface Snapper4RootListController : PSListController

- (void)refreshLongShotVisibility;
- (void)addAboutGroup;
- (PSSpecifier *)aboutButton:(NSString *)title action:(SEL)action;
- (void)openURL:(NSURL *)url fallback:(NSURL *)fallback;
- (void)openSileoRepo;
- (void)openTelegramChannel;
- (void)showURLDeepLinks;
- (id)readValueForKey:(NSString *)key fallback:(id)fallback;

@end
