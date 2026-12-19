#import "AxsVolDownFreeze.h"
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

extern void MSHookMessageEx(Class targetClass, SEL selector, IMP replacement, IMP *original);

extern __attribute__((visibility("hidden"))) id AxsVolDownFreezeSnapperWindowInitWithFrame(id self, SEL _cmd, CGRect frame);
extern __attribute__((visibility("hidden"))) void (*AxsVolDownFreezeSnapperWindowOriginalInitWithFrame)(id, SEL, CGRect);
extern __attribute__((visibility("hidden"))) void AxsVolDownFreezeVolumeButtonDown(id self, SEL _cmd, BOOL increase, NSInteger modifiers);
extern __attribute__((visibility("hidden"))) void (*AxsVolDownFreezeVolumeButtonDownOriginal)(id, SEL, BOOL, NSInteger);
extern __attribute__((visibility("hidden"))) void AxsVolDownFreezeVolumeButtonUp(id self, SEL _cmd, BOOL increase);
extern __attribute__((visibility("hidden"))) void (*AxsVolDownFreezeVolumeButtonUpOriginal)(id, SEL, BOOL);

static BOOL AxsVolDownFreezeWindowHookInstalling;
static NSInteger AxsVolDownFreezeWindowHookRetryCount;
static BOOL AxsVolDownFreezeInstalling;
static NSInteger AxsVolDownFreezeRetryCount;

@implementation AxsVolDownFreeze

+ (void)installWindowHook {
    if (AxsVolDownFreezeWindowHookInstalling) {
        return;
    }
    AxsVolDownFreezeWindowHookInstalling = YES;
    Class windowClass = NSClassFromString(@"SnapperWindow");
    if (!windowClass) {
        if (AxsVolDownFreezeWindowHookRetryCount < 20) {
            AxsVolDownFreezeWindowHookRetryCount += 1;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                AxsVolDownFreezeWindowHookInstalling = NO;
                [self installWindowHook];
            });
            return;
        }
        AxsVolDownFreezeWindowHookInstalling = NO;
        AxsVolDownFreezeWindowHookRetryCount = 0;
        return;
    }
    SEL selector = sel_registerName("initWithFrame:");
    if (class_getInstanceMethod(windowClass, selector)) {
        MSHookMessageEx(windowClass, selector, (IMP)AxsVolDownFreezeSnapperWindowInitWithFrame, (IMP *)&AxsVolDownFreezeSnapperWindowOriginalInitWithFrame);
        return;
    }
}

+ (void)install {
    if (AxsVolDownFreezeInstalling) {
        return;
    }
    AxsVolDownFreezeInstalling = YES;
    [self installWindowHook];
    Class actionsClass = NSClassFromString(@"SBVolumeHardwareButtonActions");
    if (!actionsClass) {
        if (AxsVolDownFreezeRetryCount < 10) {
            AxsVolDownFreezeRetryCount += 1;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                AxsVolDownFreezeInstalling = NO;
                [self install];
            });
            return;
        }
        AxsVolDownFreezeInstalling = NO;
        AxsVolDownFreezeRetryCount = 0;
        return;
    }
    SEL downSelector = sel_registerName("_handleVolumeButtonDownForIncrease:modifiers:");
    SEL upSelector = sel_registerName("_handleVolumeButtonUpForIncrease:");
    if (class_getInstanceMethod(actionsClass, downSelector) && class_getInstanceMethod(actionsClass, upSelector)) {
        MSHookMessageEx(actionsClass, downSelector, (IMP)AxsVolDownFreezeVolumeButtonDown, (IMP *)&AxsVolDownFreezeVolumeButtonDownOriginal);
        MSHookMessageEx(actionsClass, upSelector, (IMP)AxsVolDownFreezeVolumeButtonUp, (IMP *)&AxsVolDownFreezeVolumeButtonUpOriginal);
        return;
    }
}

@end
