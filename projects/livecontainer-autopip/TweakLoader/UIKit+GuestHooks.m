@import UIKit;
#import "LCSharedUtils.h"
#import "UIKitPrivate.h"
#import "../LiveContainer/utils.h"
#import <LocalAuthentication/LocalAuthentication.h>
#import "Localization.h"

UIInterfaceOrientation LCOrientationLock = UIInterfaceOrientationUnknown;
NSMutableArray<NSString*>* LCSupportedUrlSchemes = nil;
BOOL launchURLProcessed = NO;

__attribute__((constructor))
static void UIKitGuestHooksInit() {
    if(!NSUserDefaults.lcGuestAppId) return;
    swizzle(UIApplication.class, @selector(_applicationOpenURLAction:payload:origin:), @selector(hook__applicationOpenURLAction:payload:origin:));
    swizzle(UIApplication.class, @selector(_connectUISceneFromFBSScene:transitionContext:), @selector(hook__connectUISceneFromFBSScene:transitionContext:));
    swizzle(UIApplication.class, @selector(openURL:options:completionHandler:), @selector(hook_openURL:options:completionHandler:));
    swizzle(UIApplication.class, @selector(canOpenURL:), @selector(hook_canOpenURL:));
    swizzle(UIApplication.class, @selector(setDelegate:), @selector(hook_setDelegate:));
    swizzle(UIScene.class, @selector(scene:didReceiveActions:fromTransitionContext:), @selector(hook_scene:didReceiveActions:fromTransitionContext:));
    swizzle(UIScene.class, @selector(openURL:options:completionHandler:), @selector(hook_openURL:options:completionHandler:));
    NSInteger LCOrientationLockDirection = [NSUserDefaults.guestAppInfo[@"LCOrientationLock"] integerValue];
    if(LCOrientationLockDirection != 0 && [UIDevice.currentDevice userInterfaceIdiom] == UIUserInterfaceIdiomPhone) {
        switch (LCOrientationLockDirection) {
            case 1:
                LCOrientationLock = UIInterfaceOrientationLandscapeRight;
                break;
            case 2:
                LCOrientationLock = UIInterfaceOrientationPortrait;
                break;
            default:
                break;
        }
        if(!NSUserDefaults.isLiveProcess && LCOrientationLock != UIInterfaceOrientationUnknown) {
//            swizzle(UIApplication.class, @selector(_handleDelegateCallbacksWithOptions:isSuspended:restoreState:), @selector(hook__handleDelegateCallbacksWithOptions:isSuspended:restoreState:));
            swizzle(FBSSceneParameters.class, @selector(initWithXPCDictionary:), @selector(hook_initWithXPCDictionary:));
            swizzle(UIViewController.class, @selector(__supportedInterfaceOrientations), @selector(hook___supportedInterfaceOrientations));
            swizzle(UIViewController.class, @selector(shouldAutorotateToInterfaceOrientation:), @selector(hook_shouldAutorotateToInterfaceOrientation:));
            swizzle(UIWindow.class, @selector(setAutorotates:forceUpdateInterfaceOrientation:), @selector(hook_setAutorotates:forceUpdateInterfaceOrientation:));
        }

    }
}

NSString* findDefaultContainerWithBundleId(NSString* bundleId) {
    // find app's default container
    NSString *appGroupPath = [NSUserDefaults lcAppGroupPath];
    NSString* appGroupFolder = [appGroupPath stringByAppendingPathComponent:@"LiveContainer"];
    
    NSString* bundleInfoPath = [NSString stringWithFormat:@"%@/Applications/%@/LCAppInfo.plist", appGroupFolder, bundleId];
    NSDictionary* infoDict = [NSDictionary dictionaryWithContentsOfFile:bundleInfoPath];
    if(!infoDict) {
        NSString* lcDocFolder = [[NSString stringWithUTF8String:getenv("LC_HOME_PATH")] stringByAppendingPathComponent:@"Documents"];
        
        bundleInfoPath = [NSString stringWithFormat:@"%@/Applications/%@/LCAppInfo.plist", lcDocFolder, bundleId];
        infoDict = [NSDictionary dictionaryWithContentsOfFile:bundleInfoPath];
    }
    
    return infoDict[@"LCDataUUID"];
}

void forEachInstalledNotCurrentLC(BOOL isFree, void (^block)(NSString* scheme, BOOL* isBreak)) {
    for(NSString* scheme in [NSClassFromString(@"LCSharedUtils") lcUrlSchemes]) {
        if([scheme isEqualToString:NSUserDefaults.lcAppUrlScheme]) {
            continue;
        }
        BOOL isInstalled = [UIApplication.sharedApplication canOpenURL:[NSURL URLWithString: [NSString stringWithFormat: @"%@://", scheme]]];
        if(!isInstalled) {
            continue;
        }
        BOOL isBreak = false;
        if(isFree && [NSClassFromString(@"LCSharedUtils") isLCSchemeInUse:scheme]) {
            continue;
        }
        block(scheme, &isBreak);
        if(isBreak) {
            return;
        }
    }
}

void LCShowSwitchAppConfirmation(NSURL *url, NSString* bundleId, bool isSharedApp) {
    NSURLComponents* newUrlComp = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
    
    // check if there's any free LiveContainer to run the app
    if(isSharedApp) {
        __block BOOL anotherLCLaunched = false;
        forEachInstalledNotCurrentLC(YES, ^(NSString * scheme, BOOL* isBreak) {
            newUrlComp.scheme = scheme;
            [UIApplication.sharedApplication openURL:newUrlComp.URL options:@{} completionHandler:nil];
            *isBreak = YES;
            anotherLCLaunched = YES;
            return;
        });
        if(anotherLCLaunched) {
            return;
        }
    }
    
    // if LCSwitchAppWithoutAsking is enabled we directly open the app in current lc
    if ([NSUserDefaults.lcUserDefaults boolForKey:@"LCSwitchAppWithoutAsking"]) {
        [NSClassFromString(@"LCSharedUtils") launchToGuestAppWithURL:url];
        return;
    }

    NSString *message = [@"lc.guestTweak.appSwitchTip %@" localizeWithFormat:bundleId];
    UIWindow *window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"LiveContainer" message:message preferredStyle:UIAlertControllerStyleAlert];
    UIAlertAction* okAction = [UIAlertAction actionWithTitle:@"lc.common.ok".loc style:UIAlertActionStyleDefault handler:^(UIAlertAction * action) {
        [NSUserDefaults.lcUserDefaults setBool:NO forKey:@"LCOpenSideStore"];
        [NSClassFromString(@"LCSharedUtils") launchToGuestAppWithURL:url];
        window.windowScene = nil;
    }];
    [alert addAction:okAction];
    
    if(isSharedApp) {
        forEachInstalledNotCurrentLC(NO, ^(NSString * scheme, BOOL* isBreak) {
            UIAlertAction* openlcAction = [UIAlertAction actionWithTitle:[@"lc.guestTweak.openInLc %@" localizeWithFormat:scheme] style:UIAlertActionStyleDefault handler:^(UIAlertAction * action) {
                newUrlComp.scheme = scheme;
                [UIApplication.sharedApplication openURL:newUrlComp.URL options:@{} completionHandler:nil];
                window.windowScene = nil;
            }];
            [alert addAction:openlcAction];
        });
    }
    
    UIAlertAction* cancelAction = [UIAlertAction actionWithTitle:@"lc.common.cancel".loc style:UIAlertActionStyleCancel handler:^(UIAlertAction * action) {
        window.windowScene = nil;
    }];
    [alert addAction:cancelAction];
    window.rootViewController = [UIViewController new];
    window.windowLevel = UIApplication.sharedApplication.windows.lastObject.windowLevel + 1;
    window.windowScene = (id)UIApplication.sharedApplication.connectedScenes.anyObject;
    [window makeKeyAndVisible];
    [window.rootViewController presentViewController:alert animated:YES completion:nil];
    objc_setAssociatedObject(alert, @"window", window, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

void LCShowAlert(NSString* message) {
    UIWindow *window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"LiveContainer" message:message preferredStyle:UIAlertControllerStyleAlert];
    UIAlertAction* okAction = [UIAlertAction actionWithTitle:@"lc.common.ok".loc style:UIAlertActionStyleDefault handler:^(UIAlertAction * action) {
        window.windowScene = nil;
    }];
    [alert addAction:okAction];
    window.rootViewController = [UIViewController new];
    window.windowLevel = UIApplication.sharedApplication.windows.lastObject.windowLevel + 1;
    window.windowScene = (id)UIApplication.sharedApplication.connectedScenes.anyObject;
    [window makeKeyAndVisible];
    [window.rootViewController presentViewController:alert animated:YES completion:nil];
    objc_setAssociatedObject(alert, @"window", window, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

void LCShowAppNotFoundAlert(NSString* bundleId) {
    LCShowAlert([@"lc.guestTweak.error.bundleNotFound %@" localizeWithFormat: bundleId]);
}

void openUniversalLink(NSString* decodedUrl) {
    NSURL* urlToOpen = [NSURL URLWithString: decodedUrl];
    if(![urlToOpen.scheme isEqualToString:@"https"] && ![urlToOpen.scheme isEqualToString:@"http"]) {
        NSData *data = [decodedUrl dataUsingEncoding:NSUTF8StringEncoding];
        NSString *encodedUrl = [data base64EncodedStringWithOptions:0];
        
        NSString* finalUrl = [NSString stringWithFormat:@"%@://open-url?url=%@", NSUserDefaults.lcAppUrlScheme, encodedUrl];
        NSURL* url = [NSURL URLWithString: finalUrl];
        
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        return;
    }
    
    UIActivityContinuationManager* uacm = [[UIApplication sharedApplication] _getActivityContinuationManager];
    NSUserActivity* activity = [[NSUserActivity alloc] initWithActivityType:NSUserActivityTypeBrowsingWeb];
    activity.webpageURL = urlToOpen;
    NSDictionary* dict = @{
        @"UIApplicationLaunchOptionsUserActivityKey": activity,
        @"UICanvasConnectionOptionsUserActivityKey": activity,
        @"UIApplicationLaunchOptionsUserActivityIdentifierKey": NSUUID.UUID.UUIDString,
        @"UINSUserActivitySourceApplicationKey": @"com.apple.mobilesafari",
        @"UIApplicationLaunchOptionsUserActivityTypeKey": NSUserActivityTypeBrowsingWeb,
        @"_UISceneConnectionOptionsUserActivityTypeKey": NSUserActivityTypeBrowsingWeb,
        @"_UISceneConnectionOptionsUserActivityKey": activity,
        @"UICanvasConnectionOptionsUserActivityTypeKey": NSUserActivityTypeBrowsingWeb
    };
    
    [uacm handleActivityContinuation:dict isSuspended:nil];
}

void LCOpenWebPage(NSString* webPageUrlString, NSString* originalUrl) {
    if ([NSUserDefaults.lcUserDefaults boolForKey:@"LCOpenWebPageWithoutAsking"]) {
        openUniversalLink(webPageUrlString);
        return;
    }
    
    NSURLComponents* newUrlComp = [NSURLComponents componentsWithString:originalUrl];
    __block BOOL anotherLCLaunched = false;
    forEachInstalledNotCurrentLC(YES, ^(NSString * scheme, BOOL* isBreak) {
        newUrlComp.scheme = scheme;
        [UIApplication.sharedApplication openURL:newUrlComp.URL options:@{} completionHandler:nil];
        *isBreak = YES;
        anotherLCLaunched = YES;
        return;
    });
    if(anotherLCLaunched) {
        return;
    }
    
    NSString *message = @"lc.guestTweak.openWebPageTip".loc;
    UIWindow *window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"LiveContainer" message:message preferredStyle:UIAlertControllerStyleAlert];
    UIAlertAction* okAction = [UIAlertAction actionWithTitle:@"lc.common.ok".loc style:UIAlertActionStyleDefault handler:^(UIAlertAction * action) {
        [NSClassFromString(@"LCSharedUtils") setWebPageUrlForNextLaunch:webPageUrlString];
        [NSClassFromString(@"LCSharedUtils") launchToGuestAppWithClassicMode:0];
    }];
    [alert addAction:okAction];
    UIAlertAction* openNowAction = [UIAlertAction actionWithTitle:@"lc.guestTweak.openInCurrentApp".loc style:UIAlertActionStyleDefault handler:^(UIAlertAction * action) {
        openUniversalLink(webPageUrlString);
        window.windowScene = nil;
    }];

    forEachInstalledNotCurrentLC(NO, ^(NSString * scheme, BOOL* isBreak) {
        UIAlertAction* openlc2Action = [UIAlertAction actionWithTitle:[@"lc.guestTweak.openInLc %@" localizeWithFormat:scheme] style:UIAlertActionStyleDefault handler:^(UIAlertAction * action) {
            newUrlComp.scheme = scheme;
            [UIApplication.sharedApplication openURL:newUrlComp.URL options:@{} completionHandler:nil];
            window.windowScene = nil;
        }];
        [alert addAction:openlc2Action];
    });
    
    [alert addAction:openNowAction];
    UIAlertAction* cancelAction = [UIAlertAction actionWithTitle:@"lc.common.cancel".loc style:UIAlertActionStyleCancel handler:^(UIAlertAction * action) {
        window.windowScene = nil;
    }];
    [alert addAction:cancelAction];
    window.rootViewController = [UIViewController new];
    window.windowLevel = UIApplication.sharedApplication.windows.lastObject.windowLevel + 1;
    window.windowScene = (id)UIApplication.sharedApplication.connectedScenes.anyObject;
    [window makeKeyAndVisible];
    [window.rootViewController presentViewController:alert animated:YES completion:nil];
    objc_setAssociatedObject(alert, @"window", window, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    

}

void LCOpenSideStoreURL(NSURL* sidestoreUrl) {
    if ([NSUserDefaults.lcUserDefaults boolForKey:@"LCSwitchAppWithoutAsking"]) {
        [NSUserDefaults.lcUserDefaults setObject:sidestoreUrl.absoluteString forKey:@"launchAppUrlScheme"];
        [NSUserDefaults.lcUserDefaults setObject:@"builtinSideStore" forKey:@"selected"];
        [NSClassFromString(@"LCSharedUtils") launchToGuestAppWithClassicMode:0];
    }
    NSString *message = [@"lc.guestTweak.appSwitchTip %@" localizeWithFormat:@"SideStore"];
    UIWindow *window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"LiveContainer" message:message preferredStyle:UIAlertControllerStyleAlert];
    UIAlertAction* okAction = [UIAlertAction actionWithTitle:@"lc.common.ok".loc style:UIAlertActionStyleDefault handler:^(UIAlertAction * action) {
        [NSUserDefaults.lcUserDefaults setObject:sidestoreUrl.absoluteString forKey:@"launchAppUrlScheme"];
        [NSUserDefaults.lcUserDefaults setObject:@"builtinSideStore" forKey:@"selected"];
        [NSClassFromString(@"LCSharedUtils") launchToGuestAppWithClassicMode:0];
    }];
    [alert addAction:okAction];
    
    UIAlertAction* cancelAction = [UIAlertAction actionWithTitle:@"lc.common.cancel".loc style:UIAlertActionStyleCancel handler:^(UIAlertAction * action) {
        window.windowScene = nil;
    }];
    [alert addAction:cancelAction];
    window.rootViewController = [UIViewController new];
    window.windowLevel = UIApplication.sharedApplication.windows.lastObject.windowLevel + 1;
    window.windowScene = (id)UIApplication.sharedApplication.connectedScenes.anyObject;
    [window makeKeyAndVisible];
    [window.rootViewController presentViewController:alert animated:YES completion:nil];
    objc_setAssociatedObject(alert, @"window", window, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    
}

void authenticateUser(void (^completion)(BOOL success, NSError *error)) {
    LAContext *context = [[LAContext alloc] init];
    NSError *error = nil;

    if ([context canEvaluatePolicy:LAPolicyDeviceOwnerAuthentication error:&error]) {
        NSString *reason = @"lc.utils.requireAuthentication".loc;

        // Evaluate the policy for both biometric and passcode authentication
        [context evaluatePolicy:LAPolicyDeviceOwnerAuthentication
                localizedReason:reason
                          reply:^(BOOL success, NSError * _Nullable evaluationError) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (success) {
                    completion(YES, nil);
                } else {
                    completion(NO, evaluationError);
                }
            });
        }];
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{
            if([error code] == LAErrorPasscodeNotSet) {
                completion(YES, nil);
            } else {
                completion(NO, error);
            }
        });
    }
}

void handleLiveContainerLaunch(NSString* bundleName, NSString* containerFolderName, NSURL* url) {
    // check if there are other LCs is running this app
        NSString* runningLC = [NSClassFromString(@"LCSharedUtils") getContainerUsingLCSchemeWithFolderName:containerFolderName];
        // the app is running in an lc, that lc is not me, also is not my avatar
        if(runningLC) {
            if([runningLC hasSuffix:@"liveprocess"]) {
                runningLC = runningLC.stringByDeletingPathExtension;
            }
            NSString* urlStr = [NSString stringWithFormat:@"%@://livecontainer-launch?bundle-name=%@&container-folder-name=%@", runningLC, bundleName, containerFolderName];
            [UIApplication.sharedApplication openURL:[NSURL URLWithString:urlStr] options:@{} completionHandler:nil];
            return;
        }
        
        bool isSharedApp = false;
        NSBundle* bundle = [NSClassFromString(@"LCSharedUtils") findBundleWithBundleId: bundleName isSharedAppOut:&isSharedApp];
        NSDictionary* lcAppInfo;
        if(bundle) {
            lcAppInfo = [NSDictionary dictionaryWithContentsOfURL:[bundle URLForResource:@"LCAppInfo" withExtension:@"plist"]];
        }
        
        if(!bundle || ([lcAppInfo[@"isHidden"] boolValue] && [NSUserDefaults.lcSharedDefaults boolForKey:@"LCStrictHiding"])) {
            LCShowAppNotFoundAlert(bundleName);
        } else if ([lcAppInfo[@"isLocked"] boolValue]) {
            // need authentication
            authenticateUser(^(BOOL success, NSError *error) {
                if (success) {
                    LCShowSwitchAppConfirmation(url, bundleName, isSharedApp);
                } else {
                    if ([error.domain isEqualToString:LAErrorDomain]) {
                        if (error.code != LAErrorUserCancel) {
                            NSLog(@"[LC] Authentication Error: %@", error.localizedDescription);
                        }
                    } else {
                        NSLog(@"[LC] Authentication Error: %@", error.localizedDescription);
                    }
                }
            });
        } else {
            LCShowSwitchAppConfirmation(url, bundleName, isSharedApp);
        }
    
}

BOOL shouldRedirectOpenURLToHost(NSURL* url) {
    NSUserDefaults *ud = NSUserDefaults.lcSharedDefaults;
    return NSUserDefaults.isLiveProcess &&
    [ud boolForKey:@"LCRedirectURLToHost"] &&
    [[ud arrayForKey:@"LCGuestURLSchemes"] containsObject:url.scheme];
}
BOOL canAppOpenItself(NSURL* url) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSDictionary *infoDictionary = [[NSBundle mainBundle] infoDictionary];
        NSArray *urlTypes = [infoDictionary objectForKey:@"CFBundleURLTypes"];
        LCSupportedUrlSchemes = [[NSMutableArray alloc] init];
        for (NSDictionary *urlType in urlTypes) {
            NSArray *schemes = [urlType objectForKey:@"CFBundleURLSchemes"];
            for(NSString* scheme in schemes) {
                [LCSupportedUrlSchemes addObject:[scheme lowercaseString]];
            }
        }
    });
    return [LCSupportedUrlSchemes containsObject:[url.scheme lowercaseString]];
}

typedef NS_ENUM(NSInteger, LCControlAppURLHandling) {
    LCControlAppURLHandlingPassThrough,
    LCControlAppURLHandlingReplaceURL,
    LCControlAppURLHandlingStop,
};

static NSString* LCDecodedURLStringFromControlURL(NSURL *url) {
    NSURLComponents* lcUrl = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
    NSString* realUrlEncoded = nil;
    for(NSURLQueryItem *queryItem in lcUrl.queryItems) {
        if([queryItem.name isEqualToString:@"url"]) {
            realUrlEncoded = queryItem.value;
            break;
        }
    }
    if(!realUrlEncoded) {
        realUrlEncoded = lcUrl.queryItems.firstObject.value;
    }
    if(!realUrlEncoded) {
        return nil;
    }
    NSData *decodedData = [[NSData alloc] initWithBase64EncodedString:realUrlEncoded options:0];
    if(!decodedData) {
        return nil;
    }
    return [[NSString alloc] initWithData:decodedData encoding:NSUTF8StringEncoding];
}

static void resolveLaunchExtensionFileBookmark(void) {
    NSData* bookmarkData = [NSUserDefaults.lcSharedDefaults dataForKey:@"LCLaunchExtensionFileBookmark"];
    if(!bookmarkData) {
        return;
    }
    BOOL isStale = NO;
    NSError* error = nil;
    NSURL* resolvedURL = [NSURL URLByResolvingBookmarkData:bookmarkData
                                                   options:(1UL << 10)
                                             relativeToURL:nil
                                       bookmarkDataIsStale:&isStale
                                                     error:&error];
    if(!resolvedURL) {
        NSLog(@"[LC] Failed to resolve shared file bookmark: %@", error.localizedDescription);
    }
    [NSUserDefaults.lcSharedDefaults removeObjectForKey:@"LCLaunchExtensionFileBookmark"];
    
}

static LCControlAppURLHandling LCHandleControlAppURL(NSURL *url, NSString** modifiedURLStr) {
    if(!url || url.isFileURL) {
        return LCControlAppURLHandlingPassThrough;
    }

    // pass through sidestore urls
    if(NSUserDefaults.isSideStore && ![url.scheme isEqualToString:@"livecontainer"]) {
        return LCControlAppURLHandlingPassThrough;
    }

    if([url.scheme isEqualToString:@"sidestore"]) {
        LCOpenSideStoreURL(url);
        return LCControlAppURLHandlingStop;
    }

    NSString *lcScheme = NSUserDefaults.lcAppUrlScheme;
    // pass through any url that should not be handled by current lc
    if(![url.scheme isEqualToString:lcScheme]) {
        return LCControlAppURLHandlingPassThrough;
    }
    NSString* urlHost = url.host;
    
    if([urlHost isEqualToString:@"livecontainer-relaunch"]) {
        return LCControlAppURLHandlingStop;
    }
    
    if([urlHost isEqualToString:@"livecontainer-launch"]) {
        // If it's not current app, then switch, otherwise check if we need to open the url
        NSString* bundleName = nil;
        NSString* openUrl = nil;
        NSString* containerFolderName = nil;
        NSURLComponents* components = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
        for (NSURLQueryItem* queryItem in components.queryItems) {
            if ([queryItem.name isEqualToString:@"bundle-name"]) {
                bundleName = queryItem.value;
            } else if ([queryItem.name isEqualToString:@"open-url"]) {
                NSData *decodedData = [[NSData alloc] initWithBase64EncodedString:queryItem.value options:0];
                openUrl = [[NSString alloc] initWithData:decodedData encoding:NSUTF8StringEncoding];
            } else if ([queryItem.name isEqualToString:@"container-folder-name"]) {
                containerFolderName = queryItem.value;
            }
        }
        
        // launch to LiveContainerUI
        if([bundleName isEqualToString:@"ui"]) {
            LCShowSwitchAppConfirmation(url, @"LiveContainer", false);
            return LCControlAppURLHandlingStop;
        }
        
        NSString* containerId = [NSString stringWithUTF8String:getenv("HOME")].lastPathComponent;
        if(!containerFolderName) {
            containerFolderName = findDefaultContainerWithBundleId(bundleName);
        }
        // current bundlename and container folder name matches OR sidestore is running and we are launching builtinSideStore
        if (([bundleName isEqualToString:NSBundle.mainBundle.bundlePath.lastPathComponent] && [containerId isEqualToString:containerFolderName]) ||
            (NSUserDefaults.isSideStore && [bundleName isEqualToString:@"builtinSideStore"])) {
            if(openUrl) {
                if([openUrl hasPrefix:@"file:"]) {
                    resolveLaunchExtensionFileBookmark();
                    *modifiedURLStr = openUrl;
                    return LCControlAppURLHandlingReplaceURL;
                } else {
                    openUniversalLink(openUrl);
                }
            }
        } else {
            if([bundleName isEqualToString:@"builtinSideStore"]) {
                LCShowSwitchAppConfirmation(url, @"SideStore", NO);
                return LCControlAppURLHandlingStop;
            }
            handleLiveContainerLaunch(bundleName, containerFolderName, url);
        }
        
        return LCControlAppURLHandlingStop;
    }

    if([urlHost isEqualToString:@"open-web-page"]) {
        NSString *decodedUrl = LCDecodedURLStringFromControlURL(url);
        if(decodedUrl) {
            LCOpenWebPage(decodedUrl, url.absoluteString);
        }
        return LCControlAppURLHandlingStop;
    }

    if([urlHost isEqualToString:@"open-url"]) {
        NSString *decodedUrl = LCDecodedURLStringFromControlURL(url);
        if(!decodedUrl) {
            return LCControlAppURLHandlingStop;
        }
        // it's a Universal link, let's call -[UIActivityContinuationManager handleActivityContinuation:isSuspended:]
        if([decodedUrl hasPrefix:@"https"]) {
            openUniversalLink(decodedUrl);
            return LCControlAppURLHandlingStop;
        }
        *modifiedURLStr = decodedUrl;
        return LCControlAppURLHandlingReplaceURL;
    }

    if([urlHost isEqualToString:@"install"]) {
        LCShowAlert(@"lc.guestTweak.restartToInstall".loc);
        return LCControlAppURLHandlingStop;
    }

    return LCControlAppURLHandlingStop;
}

// Handler for AppDelegate
@implementation UIApplication(LiveContainerHook)
- (void)hook__applicationOpenURLAction:(id)action payload:(NSDictionary *)payload origin:(id)origin {
    NSURL *url = [NSURL URLWithString:payload[UIApplicationLaunchOptionsURLKey]];
    NSString* replacementURLString = nil;
    LCControlAppURLHandling decision = LCHandleControlAppURL(url, &replacementURLString);
    if(decision == LCControlAppURLHandlingStop) {
        return;
    }
    if(decision == LCControlAppURLHandlingReplaceURL) {
        NSMutableDictionary* newPayload = [payload mutableCopy];
        newPayload[UIApplicationLaunchOptionsURLKey] = replacementURLString;
        [self hook__applicationOpenURLAction:action payload:newPayload origin:origin];
        return;
    }
    [self hook__applicationOpenURLAction:action payload:payload origin:origin];
}

- (void)hook__connectUISceneFromFBSScene:(id)scene transitionContext:(UIApplicationSceneTransitionContext*)context {
#if !TARGET_OS_MACCATALYST
    NSString* decodedUrlStr = launchURLProcessed ? nil : NSUserDefaults.lcLaunchURL;
    launchURLProcessed = YES;
    NSString* urlStr;
        
    if(!decodedUrlStr && context.payload && (urlStr = context.payload[UIApplicationLaunchOptionsURLKey])) {
        do {
            if([urlStr hasPrefix:[NSString stringWithFormat: @"%@://open-url", NSUserDefaults.lcAppUrlScheme]]) {
                NSURLComponents* lcUrl = [NSURLComponents componentsWithString:urlStr];
                NSString* realUrlEncoded = lcUrl.queryItems[0].value;
                if(!realUrlEncoded) break;
                // Convert the base64 encoded url into String
                NSData *decodedData = [[NSData alloc] initWithBase64EncodedString:realUrlEncoded options:0];
                decodedUrlStr = [[NSString alloc] initWithData:decodedData encoding:NSUTF8StringEncoding];
            } else if([urlStr hasPrefix:NSUserDefaults.lcAppUrlScheme]) {
                context.payload = nil;
                context.actions = nil;
            }
        } while (0);
    }
    
    do {
        if(!decodedUrlStr) break;
        NSURL* decodedUrl = [NSURL URLWithString:decodedUrlStr];
        if(decodedUrl.isFileURL) {
            resolveLaunchExtensionFileBookmark();
        }
        
        NSMutableDictionary* newDict = [context.payload mutableCopy];
        if(!newDict) newDict = [NSMutableDictionary new];
        newDict[UIApplicationLaunchOptionsURLKey] = decodedUrlStr;
        context.payload = newDict;
        
        
        UIOpenURLAction *urlAction = nil;
        for (id obj in context.actions.allObjects) {
            if ([obj isKindOfClass:UIOpenURLAction.class]) {
                urlAction = obj;
                break;
            }
        }
        
        NSMutableSet *newActions = context.actions.mutableCopy;
        if(newActions && urlAction) {
            [newActions removeObject:urlAction];
        }
        if(!newActions) newActions = [NSMutableSet new];
        
        UIOpenURLAction *newUrlAction = [[UIOpenURLAction alloc] initWithURL:decodedUrl];
        [newActions addObject:newUrlAction];
        context.actions = newActions;
        
    } while(0);
    
#endif
    [self hook__connectUISceneFromFBSScene:scene transitionContext:context];
}

-(BOOL)hook__handleDelegateCallbacksWithOptions:(id)arg1 isSuspended:(BOOL)arg2 restoreState:(BOOL)arg3 {
    BOOL ans = [self hook__handleDelegateCallbacksWithOptions:arg1 isSuspended:arg2 restoreState:arg3];
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
//        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            LSApplicationWorkspace* workspace = [objc_lookUpClass("LSApplicationWorkspace") defaultWorkspace];
            [workspace openApplicationWithBundleID:@"com.apple.springboard"];
            [workspace openApplicationWithBundleID:NSUserDefaults.lcMainBundle.bundleIdentifier];
        });

    });


    return ans;
}

- (void)hook_openURL:(NSURL *)url options:(NSDictionary<NSString *,id> *)options completionHandler:(void (^)(_Bool))completion {
    if(NSUserDefaults.isSideStore && ![url.scheme isEqualToString:@"livecontainer"]) {
        [self hook_openURL:url options:options completionHandler:completion];
        return;
    }
    
    BOOL openSelf = canAppOpenItself(url);
    BOOL redirectToHost = shouldRedirectOpenURLToHost(url);;
    if(openSelf || redirectToHost) {
        NSString* schemeToUse = openSelf ? NSUserDefaults.lcAppUrlScheme : @"livecontainer";
        NSData *data = [url.absoluteString dataUsingEncoding:NSUTF8StringEncoding];
        NSString *encodedUrl = [data base64EncodedStringWithOptions:0];
        NSString* finalUrlStr = [NSString stringWithFormat:@"%@://open-url?url=%@", schemeToUse, encodedUrl];
        NSURL* finalUrl = [NSURL URLWithString:finalUrlStr];
        [self hook_openURL:finalUrl options:options completionHandler:completion];
    } else {
        [self hook_openURL:url options:options completionHandler:completion];
    }
}
- (BOOL)hook_canOpenURL:(NSURL *) url {
    return canAppOpenItself(url) || shouldRedirectOpenURLToHost(url) || [self hook_canOpenURL:url];
}

- (void)hook_setDelegate:(id<UIApplicationDelegate>)delegate {
    if(![delegate respondsToSelector:@selector(application:configurationForConnectingSceneSession:options:)]) {
        // Fix old apps black screen when UIApplicationSupportsMultipleScenes is YES
        swizzle(UIWindow.class, @selector(makeKeyAndVisible), @selector(hook_makeKeyAndVisible));
        swizzle(UIScreen.class, @selector(bounds), @selector(hook_screenBounds));
        swizzle(UIScreen.class, @selector(nativeBounds), @selector(hook_screenNativeBounds));
        swizzle(UIWindow.class, @selector(makeKeyWindow), @selector(hook_makeKeyWindow));
        swizzle(UIWindow.class, @selector(setHidden:), @selector(hook_setHidden:));
        // Fix apps that do not support UISceneDelegate getting 0 status bar frame
        swizzle(UIApplication.class, @selector(statusBarFrame), @selector(hook_statusBarFrame));
    }
    [self hook_setDelegate:delegate];
}

// Per-app "virtual screen": apps such as bilibili compute their player layout from
// UIScreen.main.bounds, which is process wide and unaffected by scene settings. The
// host writes the window size into the app group; we answer UIScreen with it.
// TweakLoader is not linked against LCSharedUtils; look the class up at runtime.
static NSString *LCGuestAppGroupID(void) {
    Class cls = NSClassFromString(@"LCSharedUtils");
    if (cls && [cls respondsToSelector:@selector(appGroupID)]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
        return [cls performSelector:@selector(appGroupID)];
#pragma clang diagnostic pop
    }
    return nil;
}

static BOOL LCVirtualScreenSize(CGSize *outSize) {
    NSString *group = LCGuestAppGroupID();
    if (!group.length) return NO;
    NSString *bundleId = [NSBundle mainBundle].bundleIdentifier ?: @"";
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:group];
    double width = [defaults doubleForKey:[@"LCVirtualScreenW." stringByAppendingString:bundleId]];
    double height = [defaults doubleForKey:[@"LCVirtualScreenH." stringByAppendingString:bundleId]];
    if (width < 50 || height < 50) return NO;
    if (outSize) *outSize = CGSizeMake(width, height);
    return YES;
}

+ (BOOL)_wantsApplicationBehaviorAsExtension {
    // Fix LiveProcess: Make _UIApplicationWantsExtensionBehavior return NO so delegate code runs in the run loop
    return YES;
}

- (CGRect)hook_statusBarFrame {
    UIStatusBarManager* manager = [(UIWindowScene*)(UIApplication.sharedApplication.connectedScenes.anyObject) statusBarManager];
    if(manager) {
        return manager.statusBarFrame;
    } else {
        return [self hook_statusBarFrame];
    }
}

@end

// Handler for SceneDelegate
@implementation UIScreen(LiveContainerHook)

- (CGRect)hook_screenBounds {
    CGSize size = CGSizeZero;
    if (LCVirtualScreenSize(&size)) return CGRectMake(0, 0, size.width, size.height);
    return [self hook_screenBounds];
}

- (CGRect)hook_screenNativeBounds {
    CGSize size = CGSizeZero;
    if (LCVirtualScreenSize(&size)) {
        CGFloat scale = UIScreen.mainScreen.scale > 0 ? UIScreen.mainScreen.scale : 3.0;
        return CGRectMake(0, 0, size.width * scale, size.height * scale);
    }
    return [self hook_screenNativeBounds];
}

@end

@implementation UIScene(LiveContainerHook)
- (void)hook_scene:(id)scene didReceiveActions:(NSSet *)actions fromTransitionContext:(id)context {
    UIOpenURLAction *urlAction = nil;
    for (id obj in actions.allObjects) {
        if ([obj isKindOfClass:UIOpenURLAction.class]) {
            urlAction = obj;
            break;
        }
    }

    if(!urlAction) {
        [self hook_scene:scene didReceiveActions:actions fromTransitionContext:context];
        return;
    }
    NSString* replacementURLString = nil;
    LCControlAppURLHandling decision = LCHandleControlAppURL(urlAction.url, &replacementURLString);
    if(decision == LCControlAppURLHandlingStop) {
        return;
    }
    if(decision == LCControlAppURLHandlingReplaceURL) {
        NSURL* finalURL = [NSURL URLWithString:replacementURLString];
        if(!finalURL) {
            return;
        }
        NSMutableSet *newActions = actions.mutableCopy;
        [newActions removeObject:urlAction];
        UIOpenURLAction *newUrlAction = [[UIOpenURLAction alloc] initWithURL:finalURL];
        [newActions addObject:newUrlAction];
        [self hook_scene:scene didReceiveActions:newActions fromTransitionContext:context];
        return;
    }
    [self hook_scene:scene didReceiveActions:actions fromTransitionContext:context];
}

- (void)hook_openURL:(NSURL *)url options:(UISceneOpenExternalURLOptions *)options completionHandler:(void (^)(BOOL success))completion {
    BOOL openSelf = canAppOpenItself(url);
    BOOL redirectToHost = shouldRedirectOpenURLToHost(url);
    if(openSelf || redirectToHost) {
        NSString* schemeToUse = openSelf ? NSUserDefaults.lcAppUrlScheme : @"livecontainer";
        NSData *data = [url.absoluteString dataUsingEncoding:NSUTF8StringEncoding];
        NSString *encodedUrl = [data base64EncodedStringWithOptions:0];
        NSString* finalUrlStr = [NSString stringWithFormat:@"%@://open-url?url=%@", schemeToUse, encodedUrl];
        NSURL* finalUrl = [NSURL URLWithString:finalUrlStr];
        [self hook_openURL:finalUrl options:options completionHandler:completion];
    } else {
        [self hook_openURL:url options:options completionHandler:completion];
    }
}
@end

@implementation FBSSceneParameters(LiveContainerHook)
- (instancetype)hook_initWithXPCDictionary:(NSDictionary*)dict {

    FBSSceneParameters* ans = [self hook_initWithXPCDictionary:dict];
    UIMutableApplicationSceneSettings* settings = [ans.settings mutableCopy];
    UIMutableApplicationSceneClientSettings* clientSettings = [ans.clientSettings mutableCopy];
    [settings setInterfaceOrientation:LCOrientationLock];
    [clientSettings setInterfaceOrientation:LCOrientationLock];
    ans.settings = settings;
    ans.clientSettings = clientSettings;
    return ans;
}
@end



@implementation UIViewController(LiveContainerHook)

- (UIInterfaceOrientationMask)hook___supportedInterfaceOrientations {
    if(LCOrientationLock == UIInterfaceOrientationLandscapeRight) {
        return UIInterfaceOrientationMaskLandscape;
    } else {
        return UIInterfaceOrientationMaskPortrait;
    }

}

- (BOOL)hook_shouldAutorotateToInterfaceOrientation:(NSInteger)orientation {
    return YES;
}

@end

@implementation UIWindow(hook)
- (void)hook_setAutorotates:(BOOL)autorotates forceUpdateInterfaceOrientation:(BOOL)force {
    [self hook_setAutorotates:YES forceUpdateInterfaceOrientation:YES];
}

- (void)hook_makeKeyAndVisible {
    [self updateWindowScene];
    [self hook_makeKeyAndVisible];
}
- (void)hook_makeKeyWindow {
    [self updateWindowScene];
    [self hook_makeKeyWindow];
}
- (void)hook_resignKeyWindow {
    [self updateWindowScene];
    [self hook_resignKeyWindow];
}
- (void)hook_setHidden:(BOOL)hidden {
    [self updateWindowScene];
    [self hook_setHidden:hidden];
}
- (void)updateWindowScene {
    for(UIWindowScene *windowScene in UIApplication.sharedApplication.connectedScenes) {
        if(!self.windowScene && self.screen == windowScene.screen) {
            self.windowScene = windowScene;
            break;
        }
    }
}
@end

// ===== LCBeauty 全局美颜（美颜相机全套 E0+E1，2026-12-24）=====
// E0 探针：与麦克风探针共用 LCMicProbe 开关，记录 output/delegate/帧格式/预览路。
// E1 单应用：hook AVCaptureVideoDataOutput delegate，帧回调内 CI 高反差磨皮
// （YUCI/MetalPetal 同算法的 CI 等价链，项目未引 MetalPetal 依赖故不整引）
// +美白/红润/锐化，Vision 76 点 warp 瘦脸/大眼/瘦鼻/下巴，镜头镜像，
// 人像分割背景虚化。参数 LCBeauty* 存 appGroup，设置页四组滑杆，默认全关。
// 多任务扩展进程无摄像头，本层只在单应用（宿主进程）生效；多任务等代采骨架。
#import <AVFoundation/AVFoundation.h>
#import <CoreImage/CoreImage.h>
#import <Vision/Vision.h>
#import <CoreMedia/CoreMedia.h>
#include <math.h>
#include <unistd.h>

static NSUserDefaults *LCBeautyDefaults(void) { return NSUserDefaults.lcSharedDefaults; }
static BOOL LCBeautyOn(void) { return [LCBeautyDefaults() boolForKey:@"LCBeautyEnabled"]; }
static BOOL LCVCamOn(void) { return [LCBeautyDefaults() boolForKey:@"LCVCamEnabled"]; }
static BOOL LCBeautyProbeOn(void) { return [LCBeautyDefaults() boolForKey:@"LCMicProbe"] || LCBeautyOn() || LCVCamOn(); }
static double LCBeautyParam(NSString *k) {
    double v = [LCBeautyDefaults() doubleForKey:k];
    return v < 0 ? 0 : (v > 1 ? 1 : v);
}
// 统一探针日志（2026-12-24）：客体直写 AppGroup 共享文件 guest-probe.log，
// 宿主 PiPManager 按偏移合并进 LC-AutoPiP.log；defaults 转打保留作兜底。
// 开关值/安装无条件留痕，不再被探针开关门控吞掉。
static void LCGuestProbeAppend(NSString *line) {
    @synchronized ([NSUserDefaults class]) {
        NSString *group = [NSUserDefaults lcAppGroupPath];
        if (!group.length) return;
        NSString *path = [group stringByAppendingPathComponent:@"guest-probe.log"];
        NSFileManager *fm = [NSFileManager defaultManager];
        NSDictionary *attr = [fm attributesOfItemAtPath:path error:nil];
        if ([attr fileSize] > 512 * 1024) [fm removeItemAtPath:path error:nil];
        if (![fm fileExistsAtPath:path]) [fm createFileAtPath:path contents:nil attributes:nil];
        NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
        if (!fh) return;
        @try {
            [fh seekToEndOfFile];
            NSString *full = [NSString stringWithFormat:@"[guest pid=%d %@] %@\n",
                getpid(), NSUserDefaults.lcGuestAppId ?: @"-", line];
            [fh writeData:[full dataUsingEncoding:NSUTF8StringEncoding]];
        } @catch (__unused NSException *e) {}
        [fh closeFile];
    }
}
static void LCBeautyLog(NSString *fmt, ...) {
    va_list ap; va_start(ap, fmt);
    NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:ap];
    va_end(ap);
    NSLog(@"[LCBeauty] %@", msg);
    LCGuestProbeAppend([NSString stringWithFormat:@"beauty %@", msg]);
    NSUserDefaults *d = LCBeautyDefaults();
    NSMutableArray *log = [[d arrayForKey:@"LCMicProbeGuestLog"] mutableCopy] ?: [NSMutableArray array];
    [log addObject:[NSString stringWithFormat:@"beauty %@", msg]];
    while (log.count > 200) [log removeObjectAtIndex:0];
    [d setObject:log forKey:@"LCMicProbeGuestLog"];
}

static void LCVCamPreviewEnqueue(CMSampleBufferRef sb);
@interface LCBeautyProxy : NSObject <AVCaptureVideoDataOutputSampleBufferDelegate>
@property (nonatomic, weak) id<AVCaptureVideoDataOutputSampleBufferDelegate> target;
@property (nonatomic, strong) CIContext *ctx;
@property (nonatomic, strong) VNDetectFaceLandmarksRequest *faceReq;
@property (nonatomic, strong) VNGeneratePersonSegmentationRequest *segReq;
@property (nonatomic) NSTimeInterval lastFaceAt;
@property (nonatomic, strong) NSArray *lastFaces;
@property (nonatomic) BOOL loggedFrame;
@property (nonatomic, strong) AVAssetReader *vcamReader;
@property (nonatomic, strong) AVAssetReaderTrackOutput *vcamOutput;
@property (nonatomic, copy) NSString *vcamPath;
@property (nonatomic) OSType vcamFmt;
@property (nonatomic) NSUInteger vcamLoops;
@property (nonatomic) BOOL vcamLogged;
@end

@implementation LCBeautyProxy
- (instancetype)init {
    if ((self = [super init])) {
        _ctx = [CIContext contextWithOptions:@{kCIContextWorkingColorSpace: [NSNull null]}];
        _faceReq = [VNDetectFaceLandmarksRequest new];
        if (@available(iOS 15.0, *)) {
            _segReq = [VNGeneratePersonSegmentationRequest new];
            _segReq.qualityLevel = VNGeneratePersonSegmentationRequestQualityLevelBalanced;
            _segReq.outputPixelFormat = kCVPixelFormatType_OneComponent8;
        }
    }
    return self;
}
- (id)forwardingTargetForSelector:(SEL)s { return self.target; }
- (BOOL)respondsToSelector:(SEL)s {
    return [super respondsToSelector:s] || [self.target respondsToSelector:s];
}

- (CIImage *)warpImage:(CIImage *)img faces:(NSArray<VNFaceObservation *> *)faces
                  slim:(double)slim eye:(double)eye nose:(double)nose chin:(double)chin {
    if (!faces.count || (slim <= 0.01 && eye <= 0.01 && nose <= 0.01 && chin <= 0.01)) return img;
    static CIWarpKernel *kernel = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSString *src = @"kernel vec2 warp(sampler src, vec2 c, float rx, float ry, float slim, vec2 el, vec2 er, float eye, vec2 nc, float nose, vec2 chinP, float chin) {"
            " vec2 p = destCoord(); vec2 d = p - c;"
            " float nx = d.x / max(rx, 1.0); float ny = d.y / max(ry, 1.0);"
            " float fall = clamp(1.0 - (nx*nx + ny*ny), 0.0, 1.0);"
            " p.x += d.x * slim * 0.18 * fall;"
            " vec2 dl = p - el; float fl = clamp(1.0 - dot(dl,dl) / (rx*rx*0.09), 0.0, 1.0); p -= dl * eye * 0.25 * fl;"
            " vec2 dr = p - er; float fr = clamp(1.0 - dot(dr,dr) / (rx*rx*0.09), 0.0, 1.0); p -= dr * eye * 0.25 * fr;"
            " vec2 dn = p - nc; float fn = clamp(1.0 - dot(dn,dn) / (rx*rx*0.04), 0.0, 1.0); p.x += dn.x * nose * 0.15 * fn;"
            " vec2 dc = p - chinP; float fc = clamp(1.0 - dot(dc,dc) / (rx*rx*0.16), 0.0, 1.0); p.y += chin * ry * 0.06 * fc;"
            " return p; }";
        kernel = [CIWarpKernel kernelWithString:src];
    });
    if (!kernel) return img;
    CGRect ext = img.extent;
    for (VNFaceObservation *face in faces) {
        CGRect bb = VNImageRectForNormalizedRect(face.boundingBox, ext.size.width, ext.size.height);
        CGPoint c = CGPointMake(CGRectGetMidX(bb), CGRectGetMidY(bb));
        CGPoint el = c, er = c, nc = c, chinP = CGPointMake(c.x, CGRectGetMinY(bb));
        VNFaceLandmarks2D *lm = face.landmarks;
        if (lm.leftEye.pointCount) { CGPoint p = [lm.leftEye normalizedPoints][0];
            el = CGPointMake(ext.size.width * p.x, ext.size.height * p.y); }
        if (lm.rightEye.pointCount) { CGPoint p = [lm.rightEye normalizedPoints][0];
            er = CGPointMake(ext.size.width * p.x, ext.size.height * p.y); }
        if (lm.nose.pointCount) { CGPoint p = [lm.nose normalizedPoints][lm.nose.pointCount / 2];
            nc = CGPointMake(ext.size.width * p.x, ext.size.height * p.y); }
        if (lm.faceContour.pointCount) { CGPoint p = [lm.faceContour normalizedPoints][lm.faceContour.pointCount / 2];
            chinP = CGPointMake(ext.size.width * p.x, ext.size.height * p.y); }
        img = [kernel applyWithExtent:ext roiCallback:^CGRect(int i, CGRect r) { return CGRectInset(r, -64, -64); }
            inputImage:img arguments:@[[CIVector vectorWithCGPoint:c],
                @(bb.size.width / 2), @(bb.size.height / 2), @(slim),
                [CIVector vectorWithCGPoint:el], [CIVector vectorWithCGPoint:er], @(eye),
                [CIVector vectorWithCGPoint:nc], @(nose),
                [CIVector vectorWithCGPoint:chinP], @(chin)]];
        if (!img) return nil;
    }
    return img;
}

// ===== LCVCam 虚拟视频 E1+E2（2026-12-24）=====
// 单应用帧回调换帧：AVAssetReader 读 AppGroup 共享容器 vcam-video.<ext>，
// 按原帧像素格式解码、只取像素、用原帧 PTS/duration 重打包（process 尾部统一），
// 播完重建 reader 循环；fill/fit/stretch 三档缩放对齐原帧尺寸。
// 美颜开时作用在文件帧上（虚拟帧先换、美颜后加工）。多任务泵模式未做（E4）。
- (NSString *)vcamFilePath {
    NSString *name = [LCBeautyDefaults() stringForKey:@"LCVCamFileName"];
    NSString *group = [NSUserDefaults lcAppGroupPath];
    if (!group.length) return nil;
    // 首选 key 对齐的 vcam-video.<ext>；key 为空/旧值无扩展名时扫共享容器
    // 任意 vcam-video.* 兜底，避免相册导入写了文件客体却找不到。
    if (name.length) {
        NSString *ext = name.pathExtension.length ? name.pathExtension : @"mp4";
        NSString *p = [group stringByAppendingPathComponent:
            [NSString stringWithFormat:@"vcam-video.%@", ext]];
        if ([NSFileManager.defaultManager fileExistsAtPath:p]) return p;
    }
    for (NSString *f in [NSFileManager.defaultManager contentsOfDirectoryAtPath:group error:nil] ?: @[]) {
        if ([f hasPrefix:@"vcam-video."])
            return [group stringByAppendingPathComponent:f];
    }
    return nil;
}
// 共享 reader 状态：Blued 反复重建 output/delegate、proxy 跟着新建，
// 实例级 reader 每 2 秒从头重建（2026-12-24 日志实锤）帧永远在开头/白。
// 改类级共享，只在播完 EOF 或换文件/格式时重建。
static AVAssetReader *LCVCamSharedReader = nil;
static AVAssetReaderTrackOutput *LCVCamSharedOutput = nil;
static NSString *LCVCamSharedPath = nil;
static OSType LCVCamSharedFmt = 0;
static CIImage *LCVCamLastGood = nil;
static NSLock *LCVCamLock = nil;
- (BOOL)vcamRebuildReaderForFormat:(OSType)fmt {
    NSString *path = LCVCamSharedPath ?: [self vcamFilePath];
    if (!path || ![NSFileManager.defaultManager fileExistsAtPath:path]) {
        if (!self.vcamLogged) { self.vcamLogged = YES;
            LCBeautyLog(@"vcam no file path=%@", path ?: @"-"); }
        return NO;
    }
    LCVCamSharedPath = path; self.vcamPath = path;
    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:[NSURL fileURLWithPath:path] options:nil];
    AVAssetTrack *track = [asset tracksWithMediaType:AVMediaTypeVideo].firstObject;
    if (!track) { LCBeautyLog(@"vcam no video track %@", path.lastPathComponent); return NO; }
    NSError *err = nil;
    AVAssetReader *reader = [[AVAssetReader alloc] initWithAsset:asset error:&err];
    if (!reader) { LCBeautyLog(@"vcam reader err %@", err.localizedDescription); return NO; }
    (void)fmt; // 恒 BGRA 解码：双输出 420f/420v 交替曾让共享 reader 每帧重建狂刷 loop
    OSType outFmt = kCVPixelFormatType_32BGRA;
    AVAssetReaderTrackOutput *output = [[AVAssetReaderTrackOutput alloc]
        initWithTrack:track outputSettings:@{(id)kCVPixelBufferPixelFormatTypeKey: @(outFmt)}];
    output.alwaysCopiesSampleData = NO;
    if (![reader canAddOutput:output]) return NO;
    [reader addOutput:output];
    if (![reader startReading]) {
        LCBeautyLog(@"vcam startReading fail %@", reader.error.localizedDescription);
        return NO;
    }
    LCVCamSharedReader = reader; LCVCamSharedOutput = output; LCVCamSharedFmt = fmt;
    self.vcamReader = reader; self.vcamOutput = output; self.vcamFmt = fmt;
    {
        LCBeautyLog(@"vcam reader %@ fmt=%c%c%c%c track=%.0fx%.0f",
            path.lastPathComponent, (char)(outFmt >> 24), (char)(outFmt >> 16),
            (char)(outFmt >> 8), (char)outFmt,
            track.naturalSize.width, track.naturalSize.height); }
    return YES;
}
- (CIImage *)vcamNextImageWidth:(size_t)w height:(size_t)h format:(OSType)fmt {
    if (!LCVCamLock) LCVCamLock = [NSLock new];
    [LCVCamLock lock];
    CIImage *result = [self vcamNextImageLockedWidth:w height:h format:fmt];
    [LCVCamLock unlock];
    return result;
}
- (CIImage *)vcamNextImageLockedWidth:(size_t)w height:(size_t)h format:(OSType)fmt {
    NSString *path = [self vcamFilePath];
    if (!path) return LCVCamLastGood;
    if (!LCVCamSharedReader || ![LCVCamSharedPath isEqualToString:path]) {
        LCVCamSharedReader = nil; LCVCamSharedOutput = nil; LCVCamSharedPath = path;
        if (![self vcamRebuildReaderForFormat:fmt]) return LCVCamLastGood;
    }
    self.vcamOutput = LCVCamSharedOutput;
    CMSampleBufferRef fsb = [LCVCamSharedOutput copyNextSampleBuffer];
    if (!fsb) { // 播完才重建 reader 循环；重建/取帧失败用上一好帧，不白
        self.vcamLoops++;
        LCBeautyLog(@"vcam loop %lu", (unsigned long)self.vcamLoops);
        if (![self vcamRebuildReaderForFormat:fmt]) return LCVCamLastGood;
        self.vcamOutput = LCVCamSharedOutput;
        fsb = [LCVCamSharedOutput copyNextSampleBuffer];
        if (!fsb) return LCVCamLastGood;
    }
    CVPixelBufferRef fpb = CMSampleBufferGetImageBuffer(fsb);
    CIImage *img = fpb ? [CIImage imageWithCVPixelBuffer:fpb] : nil;
    if (!img) { CFRelease(fsb); return nil; }
    // 文件方向摆正（preferredTransform），再按三档对齐原帧尺寸
    AVAssetTrack *track = self.vcamOutput.track;
    CGAffineTransform pt = track.preferredTransform;
    if (!CGAffineTransformIsIdentity(pt)) {
        img = [img imageByApplyingTransform:pt];
        img = [img imageByApplyingTransform:
            CGAffineTransformMakeTranslation(-img.extent.origin.x, -img.extent.origin.y)];
    }
    CGRect src = img.extent;
    if (src.size.width < 1 || src.size.height < 1) { CFRelease(fsb); return nil; }
    NSInteger mode = [LCBeautyDefaults() integerForKey:@"LCVCamMode"]; // 0 fill 1 fit 2 stretch
    CGFloat sx = (CGFloat)w / src.size.width, sy = (CGFloat)h / src.size.height;
    CIImage *out = nil;
    if (mode == 2) {
        out = [img imageByApplyingTransform:CGAffineTransformMakeScale(sx, sy)];
    } else {
        CGFloat scale = (mode == 1) ? MIN(sx, sy) : MAX(sx, sy);
        CIImage *scaled = [img imageByApplyingTransform:CGAffineTransformMakeScale(scale, scale)];
        CGFloat dx = ((CGFloat)w - scaled.extent.size.width) / 2 - scaled.extent.origin.x;
        CGFloat dy = ((CGFloat)h - scaled.extent.size.height) / 2 - scaled.extent.origin.y;
        scaled = [scaled imageByApplyingTransform:CGAffineTransformMakeTranslation(dx, dy)];
        if (mode == 1) { // fit 黑边
            CIImage *black = [[CIImage imageWithColor:[CIColor blackColor]]
                imageByCroppingToRect:CGRectMake(0, 0, w, h)];
            out = [scaled imageByCompositingOverImage:black];
        } else {
            out = scaled;
        }
    }
    out = [out imageByCroppingToRect:CGRectMake(0, 0, w, h)];
    CFRelease(fsb);
    if (out && !CGRectIsEmpty(out.extent)) LCVCamLastGood = out;
    return out ?: LCVCamLastGood;
}

- (CMSampleBufferRef)process:(CMSampleBufferRef)sb {
    CVPixelBufferRef pb = CMSampleBufferGetImageBuffer(sb);
    if (!pb) return sb;
    OSType fmt = CVPixelBufferGetPixelFormatType(pb);
    size_t w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb);
    if (!self.loggedFrame) {
        self.loggedFrame = YES;
        LCBeautyLog(@"frame fmt=%c%c%c%c %zux%zu beauty=%d mirror=%d",
            (char)(fmt >> 24), (char)(fmt >> 16), (char)(fmt >> 8), (char)fmt, w, h,
            LCBeautyOn(), [LCBeautyDefaults() boolForKey:@"LCBeautyMirror"]);
    }
    BOOL beauty = LCBeautyOn(), vcam = LCVCamOn();
    if (!beauty && !vcam) return sb;
    @try {
        CIImage *img = nil;
        if (vcam) img = [self vcamNextImageWidth:w height:h format:fmt];
        else img = [CIImage imageWithCVPixelBuffer:pb]; // 美颜单独开也要加工原帧（旧码 img=nil 直通，美颜永不生效）
        if (!img) return sb; // 虚拟帧取不到直通原帧，绝不加工出白帧
        double smooth = beauty ? LCBeautyParam(@"LCBeautySmooth") : 0;
        double white = beauty ? LCBeautyParam(@"LCBeautyWhiten") : 0;
        double rosy = beauty ? LCBeautyParam(@"LCBeautyRosy") : 0;
        double sharp = beauty ? LCBeautyParam(@"LCBeautySharpen") : 0;
        double filterAmt = beauty ? LCBeautyParam(@"LCBeautyFilter") : 0;
        if (smooth > 0.01) { // 磨皮=原图与模糊图混合：out=img*(1-k)+blur*k，旧公式加0.5偏置整帧洗白
            double k = smooth * 0.65;
            CIImage *blur = [img imageByApplyingFilter:@"CIGaussianBlur"
                withInputParameters:@{kCIInputRadiusKey: @(2.0 + smooth * 6.0)}];
            blur = [blur imageByCroppingToRect:img.extent];
            CIImage *a = [img imageByApplyingFilter:@"CIColorMatrix" withInputParameters:@{
                @"inputRVector": [CIVector vectorWithX:1-k Y:0 Z:0 W:0],
                @"inputGVector": [CIVector vectorWithX:0 Y:1-k Z:0 W:0],
                @"inputBVector": [CIVector vectorWithX:0 Y:0 Z:1-k W:0]}];
            CIImage *b = [blur imageByApplyingFilter:@"CIColorMatrix" withInputParameters:@{
                @"inputRVector": [CIVector vectorWithX:k Y:0 Z:0 W:0],
                @"inputGVector": [CIVector vectorWithX:0 Y:k Z:0 W:0],
                @"inputBVector": [CIVector vectorWithX:0 Y:0 Z:k W:0]}];
            CIImage *mixed = [a imageByApplyingFilter:@"CIAdditionCompositing"
                withInputParameters:@{kCIInputBackgroundImageKey: b}];
            if (mixed) img = [mixed imageByCroppingToRect:img.extent];
        }
        if (white > 0.01 || rosy > 0.01 || filterAmt > 0.01) {
            img = [img imageByApplyingFilter:@"CIColorControls" withInputParameters:@{
                kCIInputBrightnessKey: @(white * 0.12 + filterAmt * 0.04),
                kCIInputSaturationKey: @(1.0 + rosy * 0.25 + filterAmt * 0.15),
                kCIInputContrastKey: @(1.0 + filterAmt * 0.08)}];
            if (rosy > 0.01) img = [img imageByApplyingFilter:@"CIColorMatrix"
                withInputParameters:@{@"inputBiasVector":
                    [CIVector vectorWithX:rosy * 0.04 Y:0 Z:-rosy * 0.02 W:0]}];
        }
        double slim = beauty ? LCBeautyParam(@"LCBeautySlim") : 0;
        double eye = beauty ? LCBeautyParam(@"LCBeautyEye") : 0;
        double nose = beauty ? LCBeautyParam(@"LCBeautyNose") : 0;
        double chin = beauty ? LCBeautyParam(@"LCBeautyChin") : 0;
        double head = beauty ? LCBeautyParam(@"LCBeautyHead") : 0;
        if (slim > 0.01 || eye > 0.01 || nose > 0.01 || chin > 0.01 || head > 0.01) {
            NSTimeInterval now = CACurrentMediaTime();
            if (now - self.lastFaceAt > 0.1) { // 点位 10Hz 更新，不堵帧
                self.lastFaceAt = now;
                VNImageRequestHandler *req = [[VNImageRequestHandler alloc]
                    initWithCVPixelBuffer:pb options:@{}];
                if ([req performRequests:@[self.faceReq] error:nil])
                    self.lastFaces = self.faceReq.results;
            }
            CIImage *warped = [self warpImage:img faces:self.lastFaces
                slim:slim + head * 0.5 eye:eye nose:nose chin:chin];
            if (warped) img = warped;
        }
        double bgBlur = beauty ? LCBeautyParam(@"LCBeautyBgBlur") : 0;
        if (bgBlur > 0.01 && self.segReq) {
            VNImageRequestHandler *req = [[VNImageRequestHandler alloc]
                initWithCVPixelBuffer:pb options:@{}];
            if ([req performRequests:@[self.segReq] error:nil] && self.segReq.results.count) {
                CVPixelBufferRef maskPb = self.segReq.results.firstObject.pixelBuffer;
                CIImage *mask = [[CIImage imageWithCVPixelBuffer:maskPb]
                    imageByApplyingTransform:CGAffineTransformMakeScale(
                        img.extent.size.width / CVPixelBufferGetWidth(maskPb),
                        img.extent.size.height / CVPixelBufferGetHeight(maskPb))];
                CIImage *blurred = [[img imageByApplyingFilter:@"CIGaussianBlur"
                    withInputParameters:@{kCIInputRadiusKey: @(bgBlur * 24.0)}]
                    imageByCroppingToRect:img.extent];
                img = [img imageByApplyingFilter:@"CIBlendWithMask" withInputParameters:@{
                    kCIInputBackgroundImageKey: blurred, kCIInputMaskImageKey: mask}];
            }
        }
        if (sharp > 0.01) img = [img imageByApplyingFilter:@"CISharpenLuminance"
            withInputParameters:@{kCIInputSharpnessKey: @(sharp * 1.2)}];
        if ([LCBeautyDefaults() boolForKey:@"LCBeautyMirror"]) {
            img = [img imageByApplyingTransform:CGAffineTransformMake(-1, 0, 0, 1, img.extent.size.width, 0)];
        }
        // 白画面守卫：extent 异常/非有限直通原帧；输出同格式同尺寸，
        // 拷贝源帧色彩附件（YCbCrMatrix/Primaries/Transfer），缺附件时
        // YUV 被按错色彩空间解读正是白/灰画面常见根因。
        CGRect ext = img.extent;
        if (CGRectIsEmpty(ext) || CGRectIsInfinite(ext) ||
            !isfinite(ext.size.width) || !isfinite(ext.size.height)) {
            LCBeautyLog(@"frame guard extent invalid %@ -> passthrough", NSStringFromCGRect(ext));
            return sb;
        }
        img = [[img imageByApplyingTransform:CGAffineTransformMakeTranslation(-ext.origin.x, -ext.origin.y)]
               imageByCroppingToRect:CGRectMake(0, 0, w, h)];
        CVPixelBufferRef out = NULL;
        NSDictionary *attrs = @{(id)kCVPixelBufferIOSurfacePropertiesKey: @{}};
        if (CVPixelBufferCreate(kCFAllocatorDefault, w, h, fmt,
                (__bridge CFDictionaryRef)attrs, &out) != kCVReturnSuccess || !out) {
            LCBeautyLog(@"frame guard create fail fmt=%c%c%c%c %zux%zu -> passthrough",
                (char)(fmt >> 24), (char)(fmt >> 16), (char)(fmt >> 8), (char)fmt, w, h);
            return sb;
        }
        CFDictionaryRef attach = CVBufferCopyAttachments(pb, kCVAttachmentMode_ShouldPropagate);
        if (attach) { CVBufferSetAttachments(out, attach, kCVAttachmentMode_ShouldPropagate); CFRelease(attach); }
        [self.ctx render:img toCVPixelBuffer:out bounds:CGRectMake(0, 0, w, h) colorSpace:nil];
        if (!self.vcamLogged) {
            self.vcamLogged = YES;
            { // 中心像素采样：白屏定层（Y=235/UV=128 或 BGRA 全255 即帧本身白）
                CVPixelBufferLockBaseAddress(out, kCVPixelBufferLock_ReadOnly);
                NSString *px = @"-";
                if (CVPixelBufferIsPlanar(out)) {
                    uint8_t *y = CVPixelBufferGetBaseAddressOfPlane(out, 0);
                    uint8_t *uv = CVPixelBufferGetBaseAddressOfPlane(out, 1);
                    size_t yr = CVPixelBufferGetBytesPerRowOfPlane(out, 0);
                    size_t ur = CVPixelBufferGetBytesPerRowOfPlane(out, 1);
                    if (y && uv) px = [NSString stringWithFormat:@"Y=%u UV=%u,%u",
                        y[(h/2)*yr + w/2], uv[(h/4)*ur + (w/2 & ~1)], uv[(h/4)*ur + (w/2 & ~1) + 1]];
                } else {
                    uint8_t *b = CVPixelBufferGetBaseAddress(out);
                    size_t r = CVPixelBufferGetBytesPerRow(out);
                    if (b) { uint8_t *c = b + (h/2)*r + (w/2)*4;
                        px = [NSString stringWithFormat:@"BGRA=%u,%u,%u,%u", c[0], c[1], c[2], c[3]]; }
                }
                CVPixelBufferUnlockBaseAddress(out, kCVPixelBufferLock_ReadOnly);
                LCBeautyLog(@"frame px %@ beauty=%d vcam=%d", px, beauty, vcam);
            }
            LCBeautyLog(@"frame out fmt=%c%c%c%c %zux%zu attach=%d beauty=%d vcam=%d",
                (char)(CVPixelBufferGetPixelFormatType(out) >> 24),
                (char)(CVPixelBufferGetPixelFormatType(out) >> 16),
                (char)(CVPixelBufferGetPixelFormatType(out) >> 8),
                (char)CVPixelBufferGetPixelFormatType(out),
                CVPixelBufferGetWidth(out), CVPixelBufferGetHeight(out),
                attach != NULL, beauty, vcam);
        }
        CMVideoFormatDescriptionRef desc = NULL;
        CMVideoFormatDescriptionCreateForImageBuffer(kCFAllocatorDefault, out, &desc);
        CMSampleTimingInfo timing; CMSampleBufferGetSampleTimingInfo(sb, 0, &timing);
        CMSampleBufferRef outSb = NULL;
        CMSampleBufferCreateReadyWithImageBuffer(kCFAllocatorDefault, out, desc, &timing, &outSb);
        if (desc) CFRelease(desc);
        CVPixelBufferRelease(out);
        if (outSb && vcam) LCVCamPreviewEnqueue(outSb);
        return outSb ?: sb;
    } @catch (NSException *e) {
        LCBeautyLog(@"process exception %@", e.reason);
        return sb;
    }
}

- (void)captureOutput:(AVCaptureOutput *)output didOutputSampleBuffer:(CMSampleBufferRef)sb
       fromConnection:(AVCaptureConnection *)conn {
    CMSampleBufferRef out = [self process:sb];
    if ([self.target respondsToSelector:@selector(captureOutput:didOutputSampleBuffer:fromConnection:)])
        [self.target captureOutput:output didOutputSampleBuffer:out fromConnection:conn];
    if (out != sb) CFRelease(out);
}
- (void)captureOutput:(AVCaptureOutput *)output didDropSampleBuffer:(CMSampleBufferRef)sb
       fromConnection:(AVCaptureConnection *)conn {
    if ([self.target respondsToSelector:@selector(captureOutput:didDropSampleBuffer:fromConnection:)])
        [self.target captureOutput:output didDropSampleBuffer:sb fromConnection:conn];
}
@end


// 预览同步：PreviewLayer 直出形态叠黑遮罩 + AVSampleBufferDisplayLayer，
// 同一路虚拟帧 enqueue；客体自渲染形态预览同源自动一致，叠层无害（同画面）。
static NSMutableArray *LCVCamPreviewLayers = nil;
static NSLock *LCVCamPreviewLock = nil;
static void LCVCamPreviewRegister(AVCaptureVideoPreviewLayer *layer) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        LCVCamPreviewLayers = [NSMutableArray array];
        LCVCamPreviewLock = [NSLock new];
    });
    AVSampleBufferDisplayLayer *disp = [AVSampleBufferDisplayLayer layer];
    disp.videoGravity = AVLayerVideoGravityResizeAspectFill;
    disp.backgroundColor = [UIColor clearColor].CGColor; // 未出帧不遮挡真预览，防白/黑屏
    disp.hidden = YES;
    disp.name = @"LCVCamPreview";
    [layer addSublayer:disp];
    [LCVCamPreviewLock lock];
    [LCVCamPreviewLayers addObject:[NSValue valueWithNonretainedObject:disp]];
    [LCVCamPreviewLock unlock];
    LCBeautyLog(@"vcam preview overlay added");
}
static void LCVCamPreviewEnqueue(CMSampleBufferRef sb) {
    if (!LCVCamPreviewLayers) return;
    [LCVCamPreviewLock lock];
    NSArray *vals = [LCVCamPreviewLayers copy];
    [LCVCamPreviewLock unlock];
    for (NSValue *v in vals) {
        AVSampleBufferDisplayLayer *disp = v.nonretainedObjectValue;
        if (!disp || !disp.superlayer) continue;
        if (!LCVCamOn()) {
            dispatch_async(dispatch_get_main_queue(), ^{ disp.hidden = YES; [disp flush]; });
            continue;
        }
        if (disp.status == AVQueuedSampleBufferRenderingStatusFailed) [disp flush];
        [disp enqueueSampleBuffer:sb];
        // 首帧成功入队后才显示叠层；无文件/未出帧时保持隐藏，真预览原样。
        dispatch_async(dispatch_get_main_queue(), ^{
            disp.frame = disp.superlayer.bounds;
            disp.hidden = NO;
        });
    }
}

static NSMutableDictionary *LCBeautyProxies = nil;
@interface AVCaptureVideoDataOutput (LCBeauty)
- (void)lc_setSampleBufferDelegate:(id<AVCaptureVideoDataOutputSampleBufferDelegate>)d queue:(dispatch_queue_t)q;
@end
@implementation AVCaptureVideoDataOutput (LCBeauty)
- (void)lc_setSampleBufferDelegate:(id<AVCaptureVideoDataOutputSampleBufferDelegate>)d queue:(dispatch_queue_t)q {
    if (d && ![d isKindOfClass:LCBeautyProxy.class]) { // 恒装代理，开关逐帧判断，运行中开美颜/虚拟视频即生效
        LCBeautyLog(@"output=%@ delegate=%@ settings=%@ liveProcess=%d",
            NSStringFromClass(self.class), NSStringFromClass([d class]),
            self.videoSettings, NSUserDefaults.isLiveProcess);
        LCBeautyProxy *proxy = [LCBeautyProxy new];
        proxy.target = d;
        if (!LCBeautyProxies) LCBeautyProxies = [NSMutableDictionary dictionary];
        LCBeautyProxies[[NSValue valueWithNonretainedObject:self]] = proxy;
        [self lc_setSampleBufferDelegate:proxy queue:q];
        return;
    }
    [self lc_setSampleBufferDelegate:d queue:q];
}
@end

@interface AVCaptureVideoPreviewLayer (LCBeauty)
- (instancetype)lc_initWithSession:(AVCaptureSession *)s;
@end
@implementation AVCaptureVideoPreviewLayer (LCBeauty)
- (instancetype)lc_initWithSession:(AVCaptureSession *)s {
    LCBeautyLog(@"previewLayer init session=%@ outputs=%lu", NSStringFromClass([s class]),
        (unsigned long)s.outputs.count);
    AVCaptureVideoPreviewLayer *layer = [self lc_initWithSession:s];
    if (layer) LCVCamPreviewRegister(layer);
    return layer;
}
@end


// ===== 美颜悬浮球（2026-12-24）：LCBeautyBall 开后客体内浮球，点开面板调参，
// 实时写共享 key，帧处理逐帧读 LCBeautyParam 即时生效；关开关球消失。=====
static UIButton *LCBeautyBallBtn = nil;
static UIView *LCBeautyPanel = nil;
static BOOL LCBeautyBallOn(void) { return [LCBeautyDefaults() boolForKey:@"LCBeautyBall"]; }
static UIWindow *LCBeautyKeyWindow(void) {
    for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
        if (![sc isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *w in ((UIWindowScene *)sc).windows) if (w.isKeyWindow) return w;
    }
    return UIApplication.sharedApplication.windows.firstObject;
}
@interface LCBeautyBallCtl : NSObject
@end
@implementation LCBeautyBallCtl
+ (instancetype)shared { static LCBeautyBallCtl *c; static dispatch_once_t t; dispatch_once(&t, ^{ c = [self new]; }); return c; }
- (void)drag:(UIPanGestureRecognizer *)gr {
    UIView *v = gr.view; CGPoint p = [gr translationInView:v.superview];
    v.center = CGPointMake(v.center.x + p.x, v.center.y + p.y);
    [gr setTranslation:CGPointZero inView:v.superview];
    if (LCBeautyPanel && !LCBeautyPanel.hidden) [self layoutPanel];
}
- (void)layoutPanel {
    UIWindow *w = LCBeautyKeyWindow(); if (!w || !LCBeautyPanel) return;
    CGFloat pw = MIN(300, w.bounds.size.width - 24), ph = MIN(460, w.bounds.size.height - 120);
    CGFloat x = MIN(MAX(12, LCBeautyBallBtn.center.x - pw / 2), w.bounds.size.width - pw - 12);
    CGFloat y = LCBeautyBallBtn.center.y + 36;
    if (y + ph > w.bounds.size.height - 12) y = MAX(12, LCBeautyBallBtn.center.y - ph - 36);
    LCBeautyPanel.frame = CGRectMake(x, y, pw, ph);
}
- (void)sliderChanged:(UISlider *)sl {
    NSArray *keys = @[@"LCBeautySmooth",@"LCBeautyWhiten",@"LCBeautyRosy",@"LCBeautySharpen",
        @"LCBeautyEye",@"LCBeautyNose",@"LCBeautySlim",@"LCBeautyHead",@"LCBeautyChin",
        @"LCBeautyFilter",@"LCBeautyBgBlur"];
    if (sl.tag < 0 || sl.tag >= (NSInteger)keys.count) return;
    [LCBeautyDefaults() setDouble:sl.value forKey:keys[sl.tag]];
    UILabel *val = [LCBeautyPanel viewWithTag:1000 + sl.tag];
    if (val) val.text = [NSString stringWithFormat:@"%.0f", sl.value * 100];
}
- (void)switchChanged:(UISwitch *)sw {
    NSString *k = sw.tag == 2000 ? @"LCBeautyEnabled" : @"LCBeautyMirror";
    [LCBeautyDefaults() setBool:sw.on forKey:k];
    LCBeautyLog(@"ball %@=%d", k, sw.on);
}
- (UIView *)buildPanel {
    UIView *panel = [UIView new];
    panel.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.92];
    panel.layer.cornerRadius = 16; panel.clipsToBounds = YES;
    UIScrollView *scroll = [UIScrollView new];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [panel addSubview:scroll];
    NSArray *names = @[@"磨皮",@"美白",@"红润",@"锐化",@"大眼",@"瘦鼻",@"瘦脸",@"小头",@"下巴",@"自然滤镜",@"背景虚化"];
    NSArray *keys = @[@"LCBeautySmooth",@"LCBeautyWhiten",@"LCBeautyRosy",@"LCBeautySharpen",
        @"LCBeautyEye",@"LCBeautyNose",@"LCBeautySlim",@"LCBeautyHead",@"LCBeautyChin",
        @"LCBeautyFilter",@"LCBeautyBgBlur"];
    CGFloat y = 10, W = 300;
    for (NSInteger i = 0; i < 2; i++) {
        UILabel *lab = [[UILabel alloc] initWithFrame:CGRectMake(14, y, 160, 28)];
        lab.text = i == 0 ? @"全局美颜" : @"镜头镜像";
        lab.textColor = UIColor.whiteColor; lab.font = [UIFont systemFontOfSize:14];
        [scroll addSubview:lab];
        UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(W - 66, y, 52, 28)];
        sw.tag = 2000 + i;
        sw.on = [LCBeautyDefaults() boolForKey:i == 0 ? @"LCBeautyEnabled" : @"LCBeautyMirror"];
        [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        [scroll addSubview:sw]; y += 38;
    }
    for (NSInteger i = 0; i < (NSInteger)names.count; i++) {
        UILabel *lab = [[UILabel alloc] initWithFrame:CGRectMake(14, y, 64, 24)];
        lab.text = names[i]; lab.textColor = UIColor.whiteColor;
        lab.font = [UIFont systemFontOfSize:13]; [scroll addSubview:lab];
        UISlider *sl = [[UISlider alloc] initWithFrame:CGRectMake(80, y, W - 126, 24)];
        sl.minimumValue = 0; sl.maximumValue = 1; sl.tag = i;
        sl.value = LCBeautyParam(keys[i]);
        [sl addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
        [scroll addSubview:sl];
        UILabel *val = [[UILabel alloc] initWithFrame:CGRectMake(W - 42, y, 34, 24)];
        val.tag = 1000 + i; val.textColor = UIColor.whiteColor;
        val.font = [UIFont systemFontOfSize:12]; val.textAlignment = NSTextAlignmentRight;
        val.text = [NSString stringWithFormat:@"%.0f", sl.value * 100];
        [scroll addSubview:val]; y += 34;
    }
    scroll.contentSize = CGSizeMake(W, y + 8);
    return panel;
}
- (void)tapBall {
    UIWindow *w = LCBeautyKeyWindow(); if (!w) return;
    if (!LCBeautyPanel) { LCBeautyPanel = [self buildPanel]; }
    if (LCBeautyPanel.hidden || !LCBeautyPanel.superview) {
        // 每次打开重建，滑杆值与设置页最新值对齐
        [LCBeautyPanel removeFromSuperview]; LCBeautyPanel = [self buildPanel];
        [w addSubview:LCBeautyPanel]; LCBeautyPanel.hidden = NO; [self layoutPanel];
    } else LCBeautyPanel.hidden = YES;
}
- (void)poll {
    if (!LCBeautyBallOn()) {
        [LCBeautyBallBtn removeFromSuperview]; LCBeautyBallBtn = nil;
        [LCBeautyPanel removeFromSuperview]; LCBeautyPanel = nil;
        return;
    }
    UIWindow *w = LCBeautyKeyWindow(); if (!w) return;
    if (!LCBeautyBallBtn) {
        LCBeautyBallBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        LCBeautyBallBtn.frame = CGRectMake(w.bounds.size.width - 72, w.bounds.size.height * 0.4, 56, 56);
        LCBeautyBallBtn.backgroundColor = [UIColor colorWithRed:0.95 green:0.35 blue:0.55 alpha:0.92];
        LCBeautyBallBtn.layer.cornerRadius = 28;
        [LCBeautyBallBtn setTitle:@"美颜" forState:UIControlStateNormal];
        LCBeautyBallBtn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
        [LCBeautyBallBtn addTarget:self action:@selector(tapBall) forControlEvents:UIControlEventTouchUpInside];
        [LCBeautyBallBtn addGestureRecognizer:[[UIPanGestureRecognizer alloc]
            initWithTarget:self action:@selector(drag:)]];
        LCBeautyLog(@"ball shown");
    }
    if (LCBeautyBallBtn.superview != w) [w addSubview:LCBeautyBallBtn];
    [w bringSubviewToFront:LCBeautyBallBtn];
    if (LCBeautyPanel && !LCBeautyPanel.hidden) [w bringSubviewToFront:LCBeautyPanel];
}
@end
static void LCBeautyBallStart(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:YES block:^(__unused NSTimer *t) {
            [LCBeautyBallCtl.shared poll];
        }];
    });
}

__attribute__((constructor))
static void LCBeautyInit(void) {
    if (!NSUserDefaults.lcGuestAppId) return;
    swizzle(AVCaptureVideoDataOutput.class,
        @selector(setSampleBufferDelegate:queue:),
        @selector(lc_setSampleBufferDelegate:queue:));
    swizzle(AVCaptureVideoPreviewLayer.class,
        @selector(initWithSession:), @selector(lc_initWithSession:));
    LCBeautyLog(@"hooks installed liveProcess=%d beauty=%d vcam=%d probe=%d mirror=%d suite=%@ groupPath=%@",
        NSUserDefaults.isLiveProcess, LCBeautyOn(), LCVCamOn(),
        [LCBeautyDefaults() boolForKey:@"LCMicProbe"],
        [LCBeautyDefaults() boolForKey:@"LCBeautyMirror"],
        LCGuestAppGroupID() ?: @"-", [NSUserDefaults lcAppGroupPath] ?: @"-");
    LCBeautyBallStart();
}
