#import "AxsWordTokenView.h"

@implementation AxsWordTokenView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.titleLabel.font = [UIFont systemFontOfSize:16.0];
        self.titleLabel.numberOfLines = 1;
        self.contentEdgeInsets = UIEdgeInsetsMake(4.0, 8.0, 4.0, 8.0);
        self.layer.cornerRadius = 6.0;
        self.clipsToBounds = YES;
        [self updateStyle];
        [self addTarget:self action:@selector(handleTap) forControlEvents:UIControlEventTouchUpInside];
    }
    return self;
}

- (void)setTokenSelected:(BOOL)tokenSelected {
    _tokenSelected = tokenSelected;
    [self updateStyle];
}

- (void)updateStyle {
    if (!self.tokenSelected) {
        self.backgroundColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
            if (traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark) {
                return [UIColor colorWithWhite:0.25 alpha:0.4];
            }
            return [UIColor colorWithWhite:0.92 alpha:1.0];
        }];
        [self setTitleColor:[UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
            if (traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark) {
                return [UIColor whiteColor];
            }
            return [UIColor blackColor];
        }] forState:UIControlStateNormal];
        self.layer.borderWidth = 0.0;
    } else {
        self.backgroundColor = [UIColor colorWithRed:0.2 green:0.6 blue:1.0 alpha:0.25];
        [self setTitleColor:[UIColor colorWithRed:0.15 green:0.45 blue:0.85 alpha:1.0] forState:UIControlStateNormal];
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = [UIColor colorWithRed:0.2 green:0.6 blue:1.0 alpha:0.5].CGColor;
    }
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    [self updateStyle];
}

- (void)handleTap {
    if (self.tapHandler) {
        self.tapHandler();
    }
}

@end
