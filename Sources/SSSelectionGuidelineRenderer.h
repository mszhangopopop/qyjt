#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSSelectionGuidelineRenderer : NSObject

+ (void)drawGuidelinesInRect:(CGRect)rect context:(CGContextRef)context;

@end

NS_ASSUME_NONNULL_END
