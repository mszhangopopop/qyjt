#import "SSPackageIntegrity.h"
#import "Snapper4Exports.h"

@interface SSPackageIntegrityMonitor : NSObject
+ (instancetype)sharedMonitor;
- (void)start;
@end

BOOL SSPackageIntegrityGuardIsAuthorized(void) {
    return YES;
}

void SSPackageIntegrityGuardSetAuthorized(BOOL authorized) {
}

void SSPackageIntegrityGuardStartMonitoring(void) {
    [[SSPackageIntegrityMonitor sharedMonitor] start];
}

BOOL SSValidatePackageWithError(NSError **error) {
    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSString *prefix = @"";
    if ([fileManager fileExistsAtPath:[@"/var/jb" stringByAppendingString:@"/var/lib/dpkg/status"]]) {
        prefix = @"/var/jb";
    }
    NSString *statusPath = [prefix stringByAppendingString:@"/var/lib/dpkg/status"];
    NSString *statusContents = [NSString stringWithContentsOfFile:statusPath
                                                         encoding:NSUTF8StringEncoding
                                                            error:error];
    if (statusContents == nil) {
        return NO;
    }
    NSString *normalized = [statusContents stringByReplacingOccurrencesOfString:@"\r\n" withString:@"\n"];
    NSArray<NSString *> *paragraphs = [normalized componentsSeparatedByString:@"\n\n"];
    for (NSString *paragraph in paragraphs) {
        NSMutableDictionary *fields = [NSMutableDictionary dictionary];
        for (NSString *line in [paragraph componentsSeparatedByString:@"\n"]) {
            if ([line length] == 0) {
                continue;
            }
            NSRange separatorRange = [line rangeOfString:@":"];
            if (separatorRange.location == NSNotFound) {
                continue;
            }
            NSString *key = [line substringToIndex:separatorRange.location];
            NSString *value = [[line substringFromIndex:separatorRange.location + 1]
                stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            fields[key] = value;
        }
        NSString *package = fields[@"Package"];
        if (![package isEqualToString:SSPackageIntegrityExpectedPackageIdentifier]) {
            continue;
        }
        NSString *status = fields[@"Status"];
        if (![status isEqualToString:@"install ok installed"] &&
            ![status isEqualToString:@"hold ok installed"]) {
            if (error != NULL) {
                NSString *description = [NSString stringWithFormat:@"invalid package status: %@", status];
                *error = [NSError errorWithDomain:@"com.axs.snapper4.integrity"
                                             code:2
                                         userInfo:@{NSLocalizedDescriptionKey: description}];
            }
            return NO;
        }
        NSString *listPath = [prefix stringByAppendingString:@"/var/lib/dpkg/info/com.axs.snapper4.list"];
        BOOL listExists = [fileManager fileExistsAtPath:listPath];
        if (!listExists && error != NULL) {
            *error = [NSError errorWithDomain:@"com.axs.snapper4.integrity"
                                         code:3
                                     userInfo:@{NSLocalizedDescriptionKey: @"expected dpkg file list is missing"}];
        }
        return listExists;
    }
    if (error != NULL) {
        NSString *description = [NSString stringWithFormat:@"missing installed package record: %@",
                                 SSPackageIntegrityExpectedPackageIdentifier];
        *error = [NSError errorWithDomain:@"com.axs.snapper4.integrity"
                                     code:1
                                 userInfo:@{NSLocalizedDescriptionKey: description}];
    }
    return NO;
}
