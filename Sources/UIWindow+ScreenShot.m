#import "UIWindow+ScreenShot.h"
#import <math.h>

static BOOL SSScrollViewHasOverflowContent(UIView *view)
{
    if (![view isKindOfClass:[UIScrollView class]]) {
        return NO;
    }
    UIScrollView *scrollView = (UIScrollView *)view;
    return scrollView.contentSize.height > CGRectGetHeight(scrollView.bounds);
}

static UIScrollView *SSFindOverflowScrollView(UIView *view)
{
    if (SSScrollViewHasOverflowContent(view)) {
        return (UIScrollView *)view;
    }
    for (UIView *subview in view.subviews) {
        UIScrollView *found = SSFindOverflowScrollView(subview);
        if (SSScrollViewHasOverflowContent(found)) {
            return found;
        }
    }
    return nil;
}

static UIWebView *SSFindWebView(UIView *view)
{
    if ([view isKindOfClass:[UIWebView class]]) {
        return (UIWebView *)view;
    }
    for (UIView *subview in view.subviews) {
        UIWebView *found = SSFindWebView(subview);
        if (found != nil) {
            return found;
        }
    }
    return nil;
}

@implementation UIWindow (ScreenShot)

- (UIImage *)takeScreenShot
{
    UIGraphicsBeginImageContextWithOptions(self.bounds.size, self.isOpaque, 0.0);
    [self.layer renderInContext:UIGraphicsGetCurrentContext()];
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

- (UIImage *)takeFullScreenShot
{
    CGRect originalBounds = self.bounds;
    UIScrollView *scrollView = SSFindOverflowScrollView(self);
    UIWebView *webView = SSFindWebView(self);
    CGPoint savedOffset = CGPointZero;
    CGFloat contentHeight = 0.0;
    BOOL isTableView = NO;
    BOOL useHierarchyDrawing = NO;
    BOOL didExpand = NO;
    BOOL enterExpansionDirectly = NO;

    if (webView == nil) {
        isTableView = [scrollView isKindOfClass:[UITableView class]];
        if (scrollView == nil) {
            contentHeight = 0.0;
        } else {
            contentHeight = scrollView.contentSize.height +
                            (CGRectGetHeight(originalBounds) - CGRectGetHeight(scrollView.bounds));
            if (isTableView) {
                UIEdgeInsets insets = scrollView.adjustedContentInset;
                contentHeight += insets.top + insets.bottom;
            }
            savedOffset = scrollView.contentOffset;
        }
        contentHeight = MIN(contentHeight, 10000.0);
        if (contentHeight > CGRectGetHeight(originalBounds) && isTableView) {
            BOOL isRootPreferencesController = NO;
            if ([[[NSBundle mainBundle] bundleIdentifier] isEqualToString:@"com.apple.Preferences"] &&
                scrollView != nil) {
                UIResponder *responder = scrollView;
                while (responder != nil) {
                    if ([responder isKindOfClass:[UIViewController class]]) {
                        UIViewController *controller = (UIViewController *)responder;
                        UINavigationController *navigationController = controller.navigationController;
                        if (navigationController != nil &&
                            navigationController.topViewController == controller &&
                            navigationController.viewControllers.firstObject == controller) {
                            isRootPreferencesController = YES;
                        }
                        break;
                    }
                    responder = [responder nextResponder];
                }
            }
            useHierarchyDrawing = !isRootPreferencesController;
            enterExpansionDirectly = YES;
        }
    } else {
        contentHeight = (CGRectGetHeight(originalBounds) - CGRectGetHeight(webView.frame)) +
                        (CGFloat)[[webView stringByEvaluatingJavaScriptFromString:@"document.height"] floatValue];
        savedOffset = webView.scrollView.contentOffset;
        contentHeight = MIN(contentHeight, 10000.0);
    }

    if (enterExpansionDirectly || contentHeight > CGRectGetHeight(originalBounds)) {
        self.bounds = CGRectMake(originalBounds.origin.x, originalBounds.origin.y,
                                 originalBounds.size.width, contentHeight);
        [self layoutIfNeeded];
        [scrollView layoutIfNeeded];
        if (!isTableView) {
            didExpand = YES;
        } else {
            didExpand = YES;
            NSInteger iterations = 3;
            CGFloat currentHeight = contentHeight;
            while (YES) {
                UIEdgeInsets insets = scrollView.adjustedContentInset;
                [scrollView setContentOffset:CGPointMake(savedOffset.x, -insets.top) animated:NO];
                [scrollView layoutIfNeeded];
                UIEdgeInsets currentInsets = scrollView.adjustedContentInset;
                CGFloat contentSizeHeight = scrollView.contentSize.height;
                CGFloat boundsHeight = CGRectGetHeight(scrollView.bounds);
                if (iterations == 0) {
                    break;
                }
                CGFloat candidate = MIN(currentHeight + ceil(currentInsets.top + contentSizeHeight +
                                                             currentInsets.bottom - boundsHeight),
                                        10000.0);
                if (candidate <= currentHeight) {
                    break;
                }
                CGRect bounds = self.bounds;
                self.bounds = CGRectMake(bounds.origin.x, bounds.origin.y,
                                         bounds.size.width, candidate);
                [self layoutIfNeeded];
                [scrollView layoutIfNeeded];
                iterations -= 1;
                currentHeight = candidate;
            }
        }
    }

    CGSize size = self.bounds.size;
    UIGraphicsBeginImageContextWithOptions(size, self.isOpaque, 0.0);
    UIImage *image = nil;
    BOOL success = YES;
    if (useHierarchyDrawing) {
        success = [self drawViewHierarchyInRect:CGRectMake(0.0, 0.0, size.width, size.height)
                           afterScreenUpdates:YES];
    } else {
        [self.layer renderInContext:UIGraphicsGetCurrentContext()];
    }
    if (success) {
        image = UIGraphicsGetImageFromCurrentImageContext();
    }
    UIGraphicsEndImageContext();

    self.bounds = originalBounds;
    if (didExpand) {
        [self layoutIfNeeded];
    }
    if (webView == nil) {
        scrollView.contentOffset = savedOffset;
    } else {
        webView.scrollView.contentOffset = savedOffset;
    }
    return image;
}

@end
