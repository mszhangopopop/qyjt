#import "SSSnapperQRPlugin.h"
#import "SSCoordinator.h"
#import <CoreImage/CoreImage.h>

@implementation SSSnapperQRPlugin

- (instancetype)init
{
    return [super initWithIdentifier:@"com.axs.snapper4.plugin.qr"
                                name:@"扫码"
                            iconName:@"action_qr"
                          actionKind:4
                              bottom:NO
                      defaultEnabled:YES
                                info:nil];
}

- (void)processImage:(UIImage *)image
{
    if (image == nil) {
        return;
    }
    NSArray *features = [self qrFeaturesInImage:image];
    if (features.count == 0) {
        UIImage *frozenImage = [[SSCoordinator sharedInstance] frozenSourceImage];
        if (frozenImage != nil && frozenImage != image) {
            features = [self qrFeaturesInImage:frozenImage];
        }
    }
    if (features.count == 0) {
        [self showQRAlertWithTitle:@"未检测到二维码"
                             message:@"请框选包含二维码的区域，或确保截图中包含清晰、完整的二维码。"];
        return;
    }
    CIQRCodeFeature *feature = [features firstObject];
    NSString *text = [feature.messageString
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (text.length == 0) {
        [self showQRAlertWithTitle:@"未检测到二维码" message:nil];
        return;
    }
    NSURL *url = [NSURL URLWithString:text];
    if (url == nil) {
        [UIPasteboard generalPasteboard].string = text;
        [self showQRAlertWithTitle:@"已复制内容" message:text];
        return;
    }
    NSURL *openURL = url;
    if ([self isWeChatQRURL:url]) {
        openURL = [NSURL URLWithString:@"weixin://"];
    }
    [[UIApplication sharedApplication] openURL:openURL
                                       options:@{}
                             completionHandler:^(BOOL success) {
        if (success) {
            return;
        }
        if (openURL == url) {
            [self fallbackCopyAndAlert:text];
        } else {
            [[UIApplication sharedApplication] openURL:url
                                               options:@{}
                                     completionHandler:^(BOOL retrySuccess) {
                if (!retrySuccess) {
                    [self fallbackCopyAndAlert:text];
                }
            }];
        }
    }];
}

- (NSArray<CIFeature *> *)qrFeaturesInImage:(UIImage *)image
{
    if (image == nil) {
        return @[];
    }
    CGImageRef cgImage = image.CGImage;
    if (cgImage == NULL) {
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:image.size];
        UIImage *rendered = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [image drawInRect:CGRectMake(0.0, 0.0, image.size.width, image.size.height)];
        }];
        cgImage = rendered.CGImage;
        if (cgImage == NULL) {
            return @[];
        }
    }
    CIImage *ciImage = [CIImage imageWithCGImage:cgImage];
    NSDictionary *options = @{CIDetectorImageOrientation: @([self cgImageOrientationFor:image.imageOrientation])};
    CIDetector *detector = [CIDetector detectorOfType:CIDetectorTypeQRCode
                                              context:nil
                                              options:@{CIDetectorAccuracy: CIDetectorAccuracyHigh}];
    NSArray *features = [detector featuresInImage:ciImage options:options];
    return features ?: @[];
}

- (NSInteger)cgImageOrientationFor:(NSInteger)orientation
{
    switch (orientation) {
        case 1: return 3;
        case 2: return 6;
        case 3: return 8;
        case 4: return 2;
        case 5: return 4;
        case 6: return 5;
        case 7: return 7;
        default: return 1;
    }
}

- (BOOL)isWeChatQRURL:(NSURL *)url
{
    NSString *scheme = [url.scheme lowercaseString];
    if ([scheme isEqualToString:@"wxp"]) {
        return YES;
    }
    if (![scheme isEqualToString:@"http"] && ![scheme isEqualToString:@"https"]) {
        return NO;
    }
    NSString *host = url.host ?: @"";
    return [host localizedCaseInsensitiveContainsString:@"wechat.com"] ||
           [host localizedCaseInsensitiveContainsString:@"weixin.qq.com"];
}

- (void)fallbackCopyAndAlert:(NSString *)string
{
    [UIPasteboard generalPasteboard].string = string;
    NSString *message = [NSString stringWithFormat:@"已复制到剪贴板：\n%@", string];
    [self showQRAlertWithTitle:@"无法打开链接" message:message];
}

- (void)showQRAlertWithTitle:(NSString *)title message:(NSString *)message
{
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
    UIWindow *keyWindow = [UIApplication sharedApplication].keyWindow;
    if (keyWindow == nil) {
        for (UIWindow *window in [UIApplication sharedApplication].windows) {
            if (window.isKeyWindow) {
                keyWindow = window;
                break;
            }
        }
    }
    UIViewController *presenter = keyWindow.rootViewController;
    while (presenter.presentedViewController != nil) {
        presenter = presenter.presentedViewController;
    }
    [presenter presentViewController:alert animated:YES completion:nil];
}

@end
