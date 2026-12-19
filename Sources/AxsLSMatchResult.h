#import <Foundation/Foundation.h>

@interface AxsLSMatchResult : NSObject

@property (nonatomic, assign) NSInteger offset;
@property (nonatomic, assign) double confidence;
@property (nonatomic, assign) double overlapSADPerPixel;
@property (nonatomic, copy) NSString *strategy;
@property (nonatomic, assign) NSInteger direction;

@end
