#import "SSPackageIntegrityMonitor.h"
#import "Snapper4Exports.h"
#import <fcntl.h>
#import <unistd.h>

@implementation SSPackageIntegrityMonitor

+ (instancetype)sharedMonitor
{
    static SSPackageIntegrityMonitor *sharedMonitor = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedMonitor = [[self alloc] initPrivate];
    });
    return sharedMonitor;
}

- (instancetype)init
{
    return [SSPackageIntegrityMonitor sharedMonitor];
}

- (instancetype)initPrivate
{
    self = [super init];
    if (self) {
        _queue = dispatch_queue_create("com.axs.snapper4.integrity", NULL);
    }
    return self;
}

- (void)start
{
    @synchronized (self) {
        if (self.started) {
            return;
        }
        self.started = YES;
    }
    dispatch_async(self.queue, ^{
        [self scheduleValidation];
        [self armStatusWatcher];
    });
}

- (void)scheduleValidation
{
    self.validationGeneration += 1;
    NSUInteger generation = self.validationGeneration;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 750000000), self.queue, ^{
        if (generation == self.validationGeneration) {
            SSPackageIntegrityGuardIsAuthorized();
        }
    });
}

- (void)scheduleWatcherRearm
{
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 1000000000), self.queue, ^{
        [self armStatusWatcher];
    });
}

- (void)armStatusWatcher
{
    if (self.statusSource != nil || !SSPackageIntegrityGuardIsAuthorized()) {
        return;
    }
    NSString *statusPath = [@"/var/jb" stringByAppendingString:@"/var/lib/dpkg/status"];
    int fd = open(statusPath.fileSystemRepresentation, O_EVTONLY);
    if (fd < 0) {
        [self scheduleValidation];
        [self scheduleWatcherRearm];
        return;
    }
    dispatch_source_t source = dispatch_source_create(DISPATCH_SOURCE_TYPE_VNODE, (uintptr_t)fd, 0x7f, self.queue);
    if (source == nil) {
        close(fd);
        [self scheduleValidation];
        [self scheduleWatcherRearm];
        return;
    }
    self.statusSource = source;
    __weak SSPackageIntegrityMonitor *weakSelf = self;
    dispatch_source_set_event_handler(source, ^{
        SSPackageIntegrityMonitor *strongSelf = weakSelf;
        if (strongSelf != nil) {
            [strongSelf scheduleValidation];
            [strongSelf scheduleWatcherRearm];
        }
    });
    dispatch_source_set_cancel_handler(source, ^{
        close(fd);
    });
    dispatch_resume(source);
}

@end
