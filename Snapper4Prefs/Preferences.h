#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, PSSpecifierCellType) {
    PSStaticTextCell = 0,
    PSLinkCell = 1,
    PSLinkListCell = 2,
    PSListItemCell = 3,
    PSTitleValueCell = 4,
    PSSliderCell = 5,
    PSSwitchCell = 6,
    PSControlCell = 7,
    PSEditTextCell = 8,
    PSSegmentCell = 9,
    PSGiantIconCell = 10,
    PSGiantCell = 11,
    PSProgressCell = 12,
    PSButtonCell = 13,
    PSSecureEditTextCell = 14,
};

@interface PSSpecifier : NSObject
@property (nonatomic, strong) NSDictionary *properties;
+ (instancetype)groupSpecifierWithName:(NSString *)name;
+ (instancetype)preferenceSpecifierNamed:(NSString *)name
                                   target:(id)target
                                      set:(SEL)setSelector
                                      get:(SEL)getSelector
                                   detail:(Class)detailClass
                                     cell:(PSSpecifierCellType)cellType
                                     edit:(Class)editClass;
- (void)setButtonAction:(SEL)action;
- (void)setProperty:(id)property forKey:(NSString *)key;
- (id)propertyForKey:(NSString *)key;
- (NSString *)identifier;
@end

@interface PSViewController : UIViewController
@end

@interface PSListController : PSViewController {
    NSMutableArray *_specifiers;
}
- (NSArray *)specifiers;
- (void)reloadSpecifiers;
- (NSArray *)loadSpecifiersFromPlistName:(NSString *)plistName target:(id)target;
- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier;
@end
