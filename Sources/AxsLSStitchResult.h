#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@interface AxsLSStitchResult : NSObject

@property (nonatomic, strong) UIImage *stitchedImage;
@property (nonatomic, assign) NSInteger usedFrameCount;
@property (nonatomic, assign) NSInteger totalFrameCount;

@end
