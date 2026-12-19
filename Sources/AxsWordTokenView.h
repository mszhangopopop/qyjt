#import <UIKit/UIKit.h>

@interface AxsWordTokenView : UIButton

@property (nonatomic) NSRange tokenRange;
@property (nonatomic) NSUInteger tokenIndex;
@property (nonatomic) BOOL tokenSelected;
@property (nonatomic, copy) void (^tapHandler)(void);

- (void)updateStyle;

@end
