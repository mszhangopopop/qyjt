#import <Foundation/Foundation.h>

BOOL SSValidatePackageWithError(NSError **error);
BOOL SSPackageIntegrityGuardIsAuthorized(void);
void SSPackageIntegrityGuardSetAuthorized(BOOL authorized);
void SSPackageIntegrityGuardStartMonitoring(void);
