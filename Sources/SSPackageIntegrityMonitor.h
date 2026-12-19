#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>

NS_ASSUME_NONNULL_BEGIN

@interface SSPackageIntegrityMonitor : NSObject
 {
    BOOL _started;
    dispatch_queue_t _queue;
    dispatch_source_t _statusSource;
    NSUInteger _validationGeneration;
}
@property (nonatomic, strong) dispatch_queue_t queue;
@property (nonatomic, strong, nullable) dispatch_source_t statusSource;
@property (nonatomic, assign) NSUInteger validationGeneration;
@property (nonatomic, assign) BOOL started;

+ (instancetype)sharedMonitor;

- (instancetype)initPrivate;
- (void)start;
- (void)scheduleValidation;
- (void)scheduleWatcherRearm;
- (void)armStatusWatcher;

@end

NS_ASSUME_NONNULL_END
