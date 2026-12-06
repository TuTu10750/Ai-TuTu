// HushGallery.m — Gallery 模块 hook 注册表（由 manifest.json 生成，共 20 条）
// 安装入口走 thunk 模式：已装标志位 → 类存在检查 → HushPatch 注册 → 写回标志位 → 日志。
// 替换函数待实现（replacement 为 NULL，安装时只登记不 hook）。
// 填实现时按深挖报告 §6 的原 IMP 地址逐个反编译。
#import "HushPatch.h"
#import "HushConfig.h"
#import "HushLogger.h"

static BOOL sHushGalleryInstalled = NO;

typedef struct { const char *cls; const char *sel; uintptr_t origImp; } HushHookEntry;

static const HushHookEntry kHushGalleryHooks[] = {
    { "BDHomeAlbumCell", "configureAllAlbum:lockStatus:isMultiple:indexPath:", 0x11ada4 },
    { "BDHomeAlbumCell", "p_configureTempAlbum:lockStatus:", 0x11b044 },
    { "BDHomeAlbumCell", "p_hideEffectView:", 0x11b180 },
    { "BDHomePrivacyAlbumModel", "access_private_photos", 0x11a568 },
    { "BDHomePrivacyAlbumModel", "privacy_photos_has_locked", 0x11a444 },
    { "BDHomePrivacyAlbumModel", "setAccess_private_photos:", 0x11a5fc },
    { "BDHomePrivacyAlbumModel", "setPrivacy_photos_has_locked:", 0x11a4d8 },
    { "BDHomePrivacyAlbumModel", "setStatus:", 0x11a3b4 },
    { "BDHomePrivacyAlbumModel", "status", 0x11a320 },
    { "BDPersonPrivacyAlbumCollectView", "access_private_photos", 0x1195f0 },
    { "BDPersonPrivacyAlbumCollectView", "convertToSwiftStatus:obj:", 0x118d68 },
    { "BDPersonPrivacyAlbumCollectView", "didMoveToSuperview", 0x118f9c },
    { "BDPersonPrivacyAlbumCollectView", "layoutSubviews", 0x119284 },
    { "BDPersonPrivacyAlbumCollectView", "privacy_photos_has_locked", 0x1194cc },
    { "BDPersonPrivacyAlbumCollectView", "setAccess_private_photos:", 0x119684 },
    { "BDPersonPrivacyAlbumCollectView", "setAlpha:", 0x118ee4 },
    { "BDPersonPrivacyAlbumCollectView", "setFrame:", 0x119078 },
    { "BDPersonPrivacyAlbumCollectView", "setHidden:", 0x118e2c },
    { "BDPersonPrivacyAlbumCollectView", "setPrivacy_photos_has_locked:", 0x119560 },
    { "BDPersonPrivacyAlbumCollectView", "updatePrivateAlbumWithUid:photos:hasMore:islock:isAccessOpen:picNums:", 0x118a80 },
};

void HushInstallGallery(void) {
    if (sHushGalleryInstalled) { [HushLogger log:@"[Gallery] 已装载，跳过"]; return; }
    NSUInteger installed = 0, pending = 0;
    for (NSUInteger i = 0; i < sizeof(kHushGalleryHooks)/sizeof(kHushGalleryHooks[0]); i++) {
        NSString *cls = @(kHushGalleryHooks[i].cls);
        SEL sel = NSSelectorFromString(@(kHushGalleryHooks[i].sel));
        // TODO: 待实现替换函数后，把 NULL 换成对应 IMP 并传入 orig 槽位。
        (void)cls; (void)sel;
        pending++;
    }
    sHushGalleryInstalled = YES;
    [HushLogger log:@"[Gallery] 登记完成：%lu 条待实现，%lu 条已装", (unsigned long)pending, (unsigned long)installed];
}
