#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

BOOL AxsGetPrefBool(NSString *key, BOOL defaultValue);
NSString *AxsGetPrefString(NSString *key, NSString *defaultValue);
double AxsGetPrefFloat(NSString *key, double defaultValue);
void AxsSetPrefBool(NSString *key, BOOL value);
void AxsSetPrefString(NSString *key, NSString *value);
void AxsSetPrefFloat(NSString *key, double value);

NSString *AxsMD5(NSString *string);
NSString *AxsMD5Data(NSData *data);
NSString *AxsBaiduSign(NSString *appid, NSString *query, NSString *salt, NSString *appKey);
NSString *AxsBaiduImageSign(NSString *appid, NSData *imageData, NSString *salt, NSString *cuid, NSString *mac, NSString *appKey);
NSData *AxsMultipartBody(NSString *boundary, NSDictionary *fields, NSData *fileData, NSString *fileFieldName, NSString *fileName, NSString *contentType);
void AxsCopyToPasteboard(NSString *string);
NSData *AxsJPEGDataFromImage(UIImage *image, double maxLength);
NSString *AxsFrontMostAppBundleID(void);
UIImage *AxsSnapper3ScreenShot(void);
