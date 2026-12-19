#import <UIKit/UIKit.h>
#import "Snapper4Protocols.h"

@class SSSelectionView;
@class SSCropToolbarView;
@class SSActionProvider;
@class SSAction;

NS_ASSUME_NONNULL_BEGIN

@interface SSCropOverlayController : UIViewController <SSSelectionViewDelegate, SSCropToolbarViewDelegate> {
    __weak id<SSCropOverlayControllerDelegate> _delegate;
    NSInteger _mode;
    UIImage *_frozenImage;
    __weak UIImageView *_frozenImageView;
    SSSelectionView *_selectionView;
    SSCropToolbarView *_toolbarView;
    SSCropToolbarView *_bottomToolbar;
    SSActionProvider *_actionProvider;
}

@property (nonatomic, assign) NSInteger mode;
@property (nonatomic, strong, nullable) UIImage *frozenImage;
@property (nonatomic, weak, nullable) UIImageView *frozenImageView;
@property (nonatomic, strong, nullable) SSSelectionView *selectionView;
@property (nonatomic, strong, nullable) SSCropToolbarView *toolbarView;
@property (nonatomic, strong, nullable) SSCropToolbarView *bottomToolbar;
@property (nonatomic, strong, nullable) SSActionProvider *actionProvider;
@property (nonatomic, weak, nullable) id<SSCropOverlayControllerDelegate> delegate;
@property (nonatomic, readonly) CGRect selectionRect;

- (instancetype)initWithMode:(NSInteger)mode frozenImage:(nullable UIImage *)frozenImage;

- (void)reloadActions;
- (void)pluginsDidChange:(NSNotification *)notification;
- (CGFloat)minimumToolbarY;
- (void)updateToolbarFrameForSelection:(CGRect)selectionRect;
- (void)performAction:(SSAction *)action;
- (BOOL)pluginHandlesActionBeforeCapture:(SSAction *)action;

@end

NS_ASSUME_NONNULL_END
