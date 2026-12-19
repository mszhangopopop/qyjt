#import "SSCropOverlayController.h"
#import "SSSelectionView.h"
#import "SSCropToolbarView.h"
#import "SSActionProvider.h"
#import "SSCoordinator.h"
#import "Snapper4Exports.h"

@implementation SSCropOverlayController

@synthesize delegate = _delegate;
@synthesize mode = _mode;
@synthesize frozenImage = _frozenImage;
@synthesize frozenImageView = _frozenImageView;
@synthesize selectionView = _selectionView;
@synthesize toolbarView = _toolbarView;
@synthesize bottomToolbar = _bottomToolbar;
@synthesize actionProvider = _actionProvider;

- (instancetype)initWithMode:(NSInteger)mode frozenImage:(UIImage *)frozenImage
{
    self = [super init];
    if (self) {
        _mode = mode;
        _frozenImage = frozenImage;
        _actionProvider = [SSActionProvider sharedInstance];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(pluginsDidChange:)
                                                     name:SSPluginsDidChangeNotification
                                                   object:nil];
    }
    return self;
}

- (void)dealloc
{
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)loadView
{
    UIView *view = [[UIView alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.view = view;
    self.view.backgroundColor = [UIColor blackColor];

    UIImageView *frozenImageView = [[UIImageView alloc] initWithFrame:self.view.bounds];
    frozenImageView.contentMode = UIViewContentModeScaleAspectFit;
    frozenImageView.image = _frozenImage;
    [self.view addSubview:frozenImageView];
    _frozenImageView = frozenImageView;

    _selectionView = [[SSSelectionView alloc] initWithFrame:self.view.bounds];
    _selectionView.delegate = self;
    [self.view addSubview:_selectionView];

    CGRect bounds = self.view.bounds;
    _toolbarView = [[SSCropToolbarView alloc] initWithFrame:CGRectMake(0.0, CGRectGetHeight(bounds) - 110.0,
                                                                       CGRectGetWidth(bounds), 54.0)];
    _toolbarView.delegate = self;
    _toolbarView.hidden = YES;
    [self.view addSubview:_toolbarView];

    _bottomToolbar = [[SSCropToolbarView alloc] initWithFrame:CGRectMake(0.0, CGRectGetHeight(bounds) - 56.0,
                                                                          CGRectGetWidth(bounds), 54.0)];
    _bottomToolbar.delegate = self;
    [self.view addSubview:_bottomToolbar];

    [self reloadActions];
}

- (void)viewDidLayoutSubviews
{
    [super viewDidLayoutSubviews];
    self.frozenImageView.frame = self.view.bounds;
    self.selectionView.frame = self.view.bounds;
    CGRect bounds = self.view.bounds;
    self.bottomToolbar.frame = CGRectMake(0.0, CGRectGetHeight(bounds) - 56.0, CGRectGetWidth(bounds), 54.0);
    [self updateToolbarFrameForSelection:self.selectionRect];
    [self.view bringSubviewToFront:self.toolbarView];
    [self.view bringSubviewToFront:self.bottomToolbar];
}

- (CGRect)selectionRect
{
    return self.selectionView.selectionRect;
}

- (void)reloadActions
{
    BOOL noSelection = CGRectIsNull(self.selectionRect);
    self.bottomToolbar.actions = [self.actionProvider primaryActionsForMode:self.mode hasSelection:NO];
    self.toolbarView.actions = [self.actionProvider primaryActionsForMode:self.mode hasSelection:YES];
    self.toolbarView.hidden = noSelection;
    if (!noSelection) {
        [self updateToolbarFrameForSelection:self.selectionRect];
    }
}

- (void)pluginsDidChange:(NSNotification *)notification
{
    [self reloadActions];
}

- (CGFloat)minimumToolbarY
{
    return 140.0;
}

- (void)updateToolbarFrameForSelection:(CGRect)selectionRect
{
    if (CGRectIsNull(selectionRect)) {
        return;
    }
    CGFloat y = MAX([self minimumToolbarY], CGRectGetMaxY(selectionRect) + 8.0);
    CGFloat limit = (CGRectGetHeight(self.view.bounds) - 56.0) - CGRectGetHeight(self.toolbarView.frame) - 8.0;
    if (limit <= y) {
        y = limit;
    }
    self.toolbarView.frame = CGRectMake(0.0, y, CGRectGetWidth(self.view.bounds), 54.0);
}

- (void)selectionView:(SSSelectionView *)selectionView didChangeSelection:(CGRect)selection final:(BOOL)final
{
    [self updateToolbarFrameForSelection:selection];
    if (!final) {
        return;
    }
    [self reloadActions];
}

- (void)performAction:(SSAction *)action
{
    if ([self.delegate respondsToSelector:@selector(cropOverlayController:selectedRect:action:)]) {
        [self.delegate cropOverlayController:self selectedRect:self.selectionRect action:action];
    }
}

- (BOOL)pluginHandlesActionBeforeCapture:(SSAction *)action
{
    return [[SSCoordinator sharedInstance] pluginHandlesActionBeforeCapture:action];
}

- (void)cropToolbarView:(SSCropToolbarView *)view didSelectAction:(SSAction *)action
{
    [self performAction:action];
}

- (BOOL)prefersStatusBarHidden
{
    return YES;
}

- (BOOL)shouldAutorotate
{
    return NO;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations
{
    return UIInterfaceOrientationMaskPortrait;
}

@end
