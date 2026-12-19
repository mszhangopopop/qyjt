#import "AxsBigShotResultWindow.h"
#import "Snapper4Exports.h"
#import <Photos/Photos.h>

@implementation AxsBigShotResultWindow

- (instancetype)init
{
    UIWindowScene *scene = SSActiveWindowScene();
    if (scene) {
        self = [super initWithWindowScene:scene];
    } else {
        self = [super initWithFrame:[UIScreen mainScreen].bounds];
    }
    if (self) {
        self.windowLevel = UIWindowLevelAlert + 1.0;
        self.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.5];
        [self setupUI];
        self.hidden = NO;
    }
    return self;
}

- (void)setupUI
{
    CGSize screenSize = [UIScreen mainScreen].bounds.size;
    self.panelView = [[UIView alloc] initWithFrame:CGRectMake((screenSize.width - 300.0) * 0.5, (screenSize.height - 500.0) * 0.5, 300.0, 500.0)];
    self.panelView.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.9];
    self.panelView.layer.cornerRadius = 14.0;
    self.panelView.layer.masksToBounds = YES;
    [self addSubview:self.panelView];

    self.closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.closeBtn.frame = CGRectMake(260.0, 8.0, 32.0, 32.0);
    [self.closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    self.closeBtn.titleLabel.font = [UIFont systemFontOfSize:18.0 weight:UIFontWeightBold];
    [self.closeBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.closeBtn addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:self.closeBtn];

    self.scrollView = [[UIScrollView alloc] initWithFrame:CGRectMake(8.0, 44.0, 284.0, 396.0)];
    self.scrollView.backgroundColor = [UIColor colorWithWhite:0.1 alpha:1.0];
    self.scrollView.layer.cornerRadius = 6.0;
    [self.panelView addSubview:self.scrollView];

    self.imageView = [[UIImageView alloc] init];
    self.imageView.contentMode = UIViewContentModeScaleAspectFill;
    [self.scrollView addSubview:self.imageView];

    self.saveBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.saveBtn.frame = CGRectMake(20.0, 448.0, 120.0, 36.0);
    self.saveBtn.backgroundColor = [UIColor colorWithRed:0.2 green:0.6 blue:1.0 alpha:1.0];
    self.saveBtn.layer.cornerRadius = 8.0;
    [self.saveBtn setTitle:@"保存" forState:UIControlStateNormal];
    [self.saveBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.saveBtn.titleLabel.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightMedium];
    [self.saveBtn addTarget:self action:@selector(saveTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:self.saveBtn];

    self.clipboardButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.clipboardButton.frame = CGRectMake(160.0, 448.0, 120.0, 36.0);
    self.clipboardButton.backgroundColor = [UIColor colorWithRed:0.3 green:0.7 blue:0.3 alpha:1.0];
    self.clipboardButton.layer.cornerRadius = 8.0;
    [self.clipboardButton setTitle:@"复制" forState:UIControlStateNormal];
    [self.clipboardButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.clipboardButton.titleLabel.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightMedium];
    [self.clipboardButton addTarget:self action:@selector(copyTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:self.clipboardButton];
}

- (void)showResultWithImage:(UIImage *)image
{
    self.resultImage = image;
    self.imageView.image = image;
    CGFloat scrollWidth = self.scrollView.bounds.size.width;
    CGFloat height = image.size.height * (scrollWidth / image.size.width);
    self.imageView.frame = CGRectMake(0, 0, scrollWidth, height);
    self.scrollView.contentSize = CGSizeMake(scrollWidth, height);
}

- (void)dismissWindow
{
    self.hidden = YES;
    self.windowScene = nil;
}

- (void)saveTapped
{
    if (!self.resultImage) {
        return;
    }
    UIImage *image = self.resultImage;
    [[PHPhotoLibrary sharedPhotoLibrary] performChanges:^{
        [PHAssetChangeRequest creationRequestForAssetFromImage:image];
    } completionHandler:^(BOOL success, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (success) {
                [self dismissWindow];
            }
        });
    }];
    [self.actionDelegate bigShotWindow:self didTriggerAction:1];
}

- (void)copyTapped
{
    if (!self.resultImage) {
        return;
    }
    [UIPasteboard generalPasteboard].image = self.resultImage;
    [self dismissWindow];
    [self.actionDelegate bigShotWindow:self didTriggerAction:2];
}

- (void)closeTapped
{
    [self dismissWindow];
    [self.actionDelegate bigShotWindow:self didTriggerAction:3];
}

@end
