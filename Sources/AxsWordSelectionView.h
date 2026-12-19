#import <UIKit/UIKit.h>


@interface AxsWordSelectionView : UIScrollView

@property (nonatomic, copy, readonly) NSString *selectedText;
@property (nonatomic, copy) void (^selectionChangedHandler)(NSString *selectedText);

- (void)setFullText:(NSString *)fullText;
- (void)resetSelection;

@end
