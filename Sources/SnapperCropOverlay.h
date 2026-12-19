#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SnapperCropOverlay : NSObject
 {
    UIImage *tempFrozenImageOrNil;
}
@property (nonatomic, strong, nullable) UIImage *tempFrozenImageOrNil;

@end

NS_ASSUME_NONNULL_END
