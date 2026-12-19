#import "AxsSileoTranslate.h"
#import "AxsResultWindow.h"
#import "AxsSileoGestureTarget.h"
#import "AxsSileoResultDelegate.h"
#import <objc/runtime.h>

extern void MSHookMessageEx(Class targetClass, SEL selector, IMP replacement, IMP *original);

@class AxsSnapper4Translator;
@class AxsAIStreamClient;

__attribute__((visibility("hidden"))) AxsResultWindow *AxsSileoSharedResultWindow;
__attribute__((visibility("hidden"))) AxsSnapper4Translator *AxsSileoSharedTranslator;
__attribute__((visibility("hidden"))) AxsAIStreamClient *AxsSileoSharedAIClient;

static AxsSileoResultDelegate *AxsSileoSharedResultDelegate;
static dispatch_once_t AxsSileoSharedResultDelegateOnceToken;

__attribute__((visibility("hidden"))) AxsResultWindow *AxsSileoResultWindowWithMode(NSInteger mode) {
    if (!AxsSileoSharedResultWindow) {
        AxsSileoSharedResultWindow = [[AxsResultWindow alloc] init];
        dispatch_once(&AxsSileoSharedResultDelegateOnceToken, ^{
            AxsSileoSharedResultDelegate = [[AxsSileoResultDelegate alloc] init];
        });
        AxsSileoSharedResultWindow.resultDelegate = AxsSileoSharedResultDelegate;
    }
    AxsSileoSharedResultWindow.mode = mode;
    return AxsSileoSharedResultWindow;
}

static BOOL AxsSileoInstallInProgress;
static NSInteger AxsSileoInstallRetryCount;
static void (*AxsSileoOriginalDidMoveToWindow)(id, SEL);
static char AxsSileoGestureTargetAssociationKey;

static void AxsSileoHookedDidMoveToWindow(id self, SEL _cmd) {
    if (AxsSileoOriginalDidMoveToWindow) {
        AxsSileoOriginalDidMoveToWindow(self, _cmd);
    }
    if (self && [(UIView *)self window] &&
        !objc_getAssociatedObject(self, &AxsSileoGestureTargetAssociationKey)) {
        AxsSileoGestureTarget *target = [[AxsSileoGestureTarget alloc] initWithView:(UIView *)self];
        objc_setAssociatedObject(self, &AxsSileoGestureTargetAssociationKey, target, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:target action:@selector(handleLongPress:)];
        longPress.minimumPressDuration = 0.5;
        [(UIView *)self addGestureRecognizer:longPress];
        [(UIView *)self setUserInteractionEnabled:YES];
    }
}

@implementation AxsSileoTranslate

+ (void)install {
    if (AxsSileoInstallInProgress) {
        return;
    }
    AxsSileoInstallInProgress = YES;
    Class renderViewClass = NSClassFromString(@"Sileo.CSTextRenderView");
    if (!renderViewClass) {
        if (AxsSileoInstallRetryCount < 30) {
            AxsSileoInstallRetryCount += 1;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                AxsSileoInstallInProgress = NO;
                [self install];
            });
            return;
        }
        AxsSileoInstallInProgress = NO;
        AxsSileoInstallRetryCount = 0;
        return;
    }
    AxsSileoInstallRetryCount = 0;
    SEL selector = sel_registerName("didMoveToWindow");
    if (class_getInstanceMethod(renderViewClass, selector)) {
        MSHookMessageEx(renderViewClass, selector, (IMP)AxsSileoHookedDidMoveToWindow, (IMP *)&AxsSileoOriginalDidMoveToWindow);
        return;
    }
    AxsSileoInstallInProgress = NO;
}

@end
