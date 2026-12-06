#import <Foundation/Foundation.h>
void HushInstallAntiRecallSnapshot(void);
void HushSnapCaptureMessage(id msg, NSString *sid);
void HushSnapCaptureArray(id arr, NSString *sid);
void HushSnapDiagEntry(const char *method, id msg, NSString *sid);
void HushSnapApplyBadge(id self);
id HushSnapKV(id target, NSString *key);
void HushSnapSetCurrentSid(NSString *sid);
NSString *HushSnapCurrentSid(void);
BOOL HushSnapSidValid(NSString *sid);
void HushSnapCaptureArrayAsync(id arr, NSString *sid);
void HushSnapDiagArrayAsync(const char *method, id arr, NSString *sid);
void HushSnapSetDbInstance(id db);
id HushSnapGetDbInstance(void);
void HushSnapCacheToken(id token);
id HushSnapGetTokenForSid(NSString *sid);
void HushSnapRecordRecallEvent(NSString *sid, NSString *msgId, int recallType);
BOOL HushSnapHasRecallEvent(NSString *sid, NSString *msgId);
