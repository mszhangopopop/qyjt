#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

@class AxsLoadingView;
@class AxsWordSelectionView;

@interface AxsResultWindow : UIWindow <UITextViewDelegate, UIEditMenuInteractionDelegate>

@property (nonatomic, weak) id<AxsResultWindowDelegate> resultDelegate;
@property (nonatomic) NSInteger mode;
@property (nonatomic) BOOL autoTokenize;
@property (nonatomic, strong) UIViewController *rootVC;
@property (nonatomic, strong) UIView *sheetContainer;
@property (nonatomic, strong) UIView *handleBar;
@property (nonatomic, strong) UIControl *dimmingView;
@property (nonatomic, strong) UIView *topBar;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *pasteBoardCopyButton;
@property (nonatomic, strong) UIButton *toggleButton;
@property (nonatomic, strong) UIButton *closeButton;
@property (nonatomic, strong) UIButton *autoTokenizeButton;
@property (nonatomic, strong) AxsLoadingView *loadingView;
@property (nonatomic, strong) AxsWordSelectionView *wordSelectionView;
@property (nonatomic, strong) UITextView *streamingTextView;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, strong) UIPanGestureRecognizer *panGesture;
@property (nonatomic) CGFloat sheetHeight;
@property (nonatomic) CGFloat initialSheetOriginY;
@property (nonatomic) BOOL showingResult;
@property (nonatomic, copy) NSString *fullResultText;
@property (nonatomic, copy) NSString *fullSourceText;
@property (nonatomic) BOOL showingTranslatedText;

+ (instancetype)ensuredWindowForMode:(NSInteger)mode delegate:(id<AxsResultWindowDelegate>)delegate storage:(AxsResultWindow * __strong *)storage;

- (void)show;
- (void)dismiss;
- (void)showLoadingWithMessage:(NSString *)message;
- (void)showEmptyResult;
- (void)showError:(NSString *)message;
- (void)showResult:(NSString *)result;
- (void)showResult:(NSString *)result sourceText:(NSString *)sourceText;
- (void)appendResult:(NSString *)text;
- (void)finishStreamingResult:(NSString *)text;

@end
