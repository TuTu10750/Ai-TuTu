@import UniformTypeIdentifiers;
#import "LCSharedUtils.h"
#import "UIKitPrivate.h"
#import "../LiveContainer/utils.h"
#import "../LiveContainer/FoundationPrivate.h"


BOOL fixFilePicker;
// mac146 强制证据双写:mac104状态账只走NSLog,evidence四份全0,
// 开关生没生效证明不了。同步写共享区+客体Documents,不节流。
static void LCPickerEvidence105(NSString *detail) {
    NSString *line = [NSString stringWithFormat:
        @"mac146 evidence t=%.3f app=%@ kind=fix-file-picker %@\n",
        [NSDate date].timeIntervalSince1970,
        NSUserDefaults.lcGuestAppId ?: @"-", detail ?: @""];
    NSLog(@"[LC] %@", line);
    NSMutableArray<NSString *> *paths = [NSMutableArray array];
    NSString *group = [NSUserDefaults lcAppGroupPath];
    if (group.length)
        [paths addObject:[group stringByAppendingPathComponent:@"ferris-evidence.log"]];
    NSString *docs = [NSSearchPathForDirectoriesInDomains(
        NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    if (docs.length)
        [paths addObject:[docs stringByAppendingPathComponent:@"ferris-evidence.log"]];
    for (NSString *path in paths) {
        NSFileManager *fm = [NSFileManager defaultManager];
        if (![fm fileExistsAtPath:path])
            [fm createFileAtPath:path contents:nil attributes:nil];
        NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
        if (!fh) continue;
        @try { [fh seekToEndOfFile];
               [fh writeData:[line dataUsingEncoding:NSUTF8StringEncoding]]; }
        @catch (__unused NSException *e) {}
        [fh closeFile];
    }
}
__attribute__((constructor))
static void NSFMGuestHooksInit() {
    if(!NSUserDefaults.lcGuestAppId) return;
    // mac146收敛:选择器单开新版FixFilePicker,legacy强拷贝回原版
    // 默认关(双开对照基线消失无法二分),显式开才开。
    id legacy106 = NSUserDefaults.guestAppInfo[@"doSymlinkInbox"];
    fixFilePicker = legacy106 && [legacy106 boolValue];
    
    swizzle(UIDocumentPickerViewController.class, @selector(initForOpeningContentTypes:asCopy:), @selector(hook_initForOpeningContentTypes:asCopy:));
    swizzle(UIDocumentPickerViewController.class, @selector(initWithDocumentTypes:inMode:), @selector(hook_initWithDocumentTypes:inMode:));
    swizzle(UIDocumentBrowserViewController.class, @selector(initForOpeningContentTypes:), @selector(hook_initForOpeningContentTypes));
    swizzleClassMethod(UTType.class, @selector(typeWithIdentifier:), @selector(hook_typeWithIdentifier:));
    if (fixFilePicker) {
        swizzle(NSURL.class, @selector(startAccessingSecurityScopedResource), @selector(hook_startAccessingSecurityScopedResource));
        swizzle(UIDocumentPickerViewController.class, @selector(setAllowsMultipleSelection:), @selector(hook_setAllowsMultipleSelection:));
    }
    id fixNew104 = NSUserDefaults.guestAppInfo[@"fixFilePickerNew"];
    BOOL fixNewOn104 = !fixNew104 || [fixNew104 boolValue]; // mac146 未设默认开
    BOOL hook105 = NO;
    if (fixNewOn104 || NSUserDefaults.isSideStore) {
        hook105 = DOCConfiguration.class != nil;
        if (hook105)
            swizzle(DOCConfiguration.class, @selector(setHostIdentifier:), @selector(hook_setHostIdentifier:));
    }
    // mac146 启动强制记:开关显式值/默认/legacy/钩子装没装/DOC类在不在
    LCPickerEvidence105([NSString stringWithFormat:
        @"what=startup new=%d explicit=%d explicitVal=%d legacy=%d sidestore=%d hookInstalled=%d docClass=%@ guestInfoKeys=%lu",
        fixNewOn104 ? 1 : 0, fixNew104 ? 1 : 0,
        fixNew104 ? ([fixNew104 boolValue] ? 1 : 0) : -1,
        fixFilePicker ? 1 : 0, NSUserDefaults.isSideStore ? 1 : 0,
        hook105 ? 1 : 0,
        DOCConfiguration.class ? NSStringFromClass(DOCConfiguration.class) : @"nil",
        (unsigned long)NSUserDefaults.guestAppInfo.count]);

}

@implementation UIDocumentPickerViewController(LiveContainerHook)

- (instancetype)hook_initForOpeningContentTypes:(NSArray<UTType *> *)contentTypes asCopy:(BOOL)asCopy {
    LCPickerEvidence105([NSString stringWithFormat:
        @"what=picker-init asCopy=%d legacy=%d types=%lu",
        asCopy ? 1 : 0, fixFilePicker ? 1 : 0,
        (unsigned long)contentTypes.count]);
    
    // prevent crash when selecting only folder
    BOOL shouldMultiselect = NO;
    if (fixFilePicker && [contentTypes count] == 1 && contentTypes[0] == UTTypeFolder) {
        shouldMultiselect = YES;
    }
    
    // if app is going to choose any unrecognized file type, then we replace it with @[UTTypeItem, UTTypeFolder];
    NSArray<UTType *> * contentTypesNew = @[UTTypeItem, UTTypeFolder];
    

    
    if(fixFilePicker) {
        UIDocumentPickerViewController* ans = [self hook_initForOpeningContentTypes:contentTypesNew asCopy:YES];
        if(shouldMultiselect) {
            [ans hook_setAllowsMultipleSelection:YES];
        }
        return ans;
    } else {
        return [self hook_initForOpeningContentTypes:contentTypesNew asCopy:asCopy];
    }
}

- (instancetype)hook_initWithDocumentTypes:(NSArray<UTType *> *)contentTypes inMode:(NSUInteger)mode {
    return [self initForOpeningContentTypes:contentTypes asCopy:(mode == 1 ? NO : YES)];
}

- (void)hook_setAllowsMultipleSelection:(BOOL)allowsMultipleSelection {
    if([self allowsMultipleSelection]) {
        return;
    }
    [self hook_setAllowsMultipleSelection:YES];
}

@end


@implementation UIDocumentBrowserViewController(LiveContainerHook)

- (instancetype)hook_initForOpeningContentTypes:(NSArray<UTType *> *)contentTypes {
    NSArray<UTType *> * contentTypesNew = @[UTTypeItem, UTTypeFolder];
    return [self hook_initForOpeningContentTypes:contentTypesNew];
}

@end


@implementation NSURL(LiveContainerHook)

- (BOOL)hook_startAccessingSecurityScopedResource {
    [self hook_startAccessingSecurityScopedResource];
    return YES;
}

@end

@implementation UTType(LiveContainerHook)

+(instancetype)hook_typeWithIdentifier:(NSString*)identifier {
    UTType* ans = [UTType hook_typeWithIdentifier:identifier];
    // imported / exported TypeWithIdentifier calls ___UTGetDeclarationStatusFromInfoPlist which directly creates types without tags from Info.plist
    if(ans) {
        return ans;
    } else if((ans = [UTType exportedTypeWithIdentifier:identifier])) {
        return ans;
    } else {
        return [UTType importedTypeWithIdentifier:identifier];
    }
}

@end


@implementation DOCConfiguration(LiveContainerHook)

- (void)hook_setHostIdentifier:(NSString *)ignored {
    LCPickerEvidence105([NSString stringWithFormat:
        @"what=set-host-id-enter ignored=%@", ignored ?: @"nil"]);
    CFErrorRef error = NULL;
    void* taskSelf = SecTaskCreateFromSelf(NULL);
    CFTypeRef value = SecTaskCopyValueForEntitlement(taskSelf, CFSTR("application-identifier"), &error);
    CFRelease(taskSelf);
    if (value) {
        NSString *entStr = (__bridge NSString *)value;
        CFRelease(value);
        NSRange dotRange = [entStr rangeOfString:@"."];
        if (dotRange.location != NSNotFound) {
               NSString *result = [entStr substringFromIndex:dotRange.location + 1];
            LCPickerEvidence105([NSString stringWithFormat:
                @"what=set-host-id-applied hostId=%@", result]);
            [self hook_setHostIdentifier:result];
        } else {
            LCPickerEvidence105([NSString stringWithFormat:
                @"what=set-host-id-applied hostId=%@", entStr]);
            [self hook_setHostIdentifier:entStr];
        }
    } else if (error) {
        NSLog(@"Error fetching entitlement: %@", error);
        CFRelease(error);
        [self hook_setHostIdentifier:ignored];
    }
}

@end

// mac146 retrigger queue
// mac146 retrigger queue

// mac146 retrigger queue
// mac146 retrigger 2
// mac146 retrigger 3
// mac146 retrigger 4
// mac146 retrigger queue
// mac146 retrigger 2 queue

// mac146 retrigger queue
