#pragma mark - skip list manager + install

static void BHTGShowSkipManager(void) {
    NSArray *list = BHTGArray(kTGSkipList);
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"跳过名单管理"
                                                               message:[NSString stringWithFormat:@"共 %lu 人 · 点一行移除；清空/导入导出在下方", (unsigned long)list.count]
                                                        preferredStyle:UIAlertControllerStyleActionSheet];
    NSInteger n = 0;
    for (NSDictionary *d in list) {
        if (n++ >= 8) break;
        NSString *uid = [d[@"uid"] description] ?: @"";
        NSString *name = [d[@"name"] description] ?: @"";
        if (!name.length) name = [NSString stringWithFormat:@"ID: %@", uid];
        [ac addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"移除 %@", name]
                                               style:UIAlertActionStyleDestructive
                                             handler:^(UIAlertAction *a) {
            BHTGSkipListRemove(uid);
            BHTGRefreshCounts();
            BHLog(@"[BHTarget] v33 skip removed uidHash=%04lx", (unsigned long)(uid.hash & 0xffff));
        }]];
    }
    [ac addAction:[UIAlertAction actionWithTitle:@"导入" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        UIViewController *top = BHTGTopVC();
        UIAlertController *in = [UIAlertController alertControllerWithTitle:@"导入跳过名单" message:@"一行一个：ID,昵称" preferredStyle:UIAlertControllerStyleAlert];
        [in addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"123456,昵称"; }];
        [in addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        [in addAction:[UIAlertAction actionWithTitle:@"导入" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
            NSString *txt = in.textFields.firstObject.text ?: @"";
            NSArray *lines = [txt componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
            for (NSString *ln in lines) {
                NSArray *p = [ln componentsSeparatedByString:@","];
                if (p.count >= 1 && [p[0] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]].length)
                    BHTGSkipListAdd([p[0] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]],
                                    p.count > 1 ? p[1] : @"");
            }
            BHTGRefreshCounts();
        }]];
        [top presentViewController:in animated:YES completion:nil];
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"导出" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSMutableString *out = [NSMutableString string];
        for (NSDictionary *d in BHTGArray(kTGSkipList)) {
            [out appendFormat:@"%@,%@\n", [d[@"uid"] description] ?: @"", [d[@"name"] description] ?: @""];
        }
        [UIPasteboard generalPasteboard].string = out;
        BHLog(@"[BHTarget] v33 skip exported count=%lu", (unsigned long)BHTGArray(kTGSkipList).count);
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"清空" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        BHTGSaveArray(kTGSkipList, @[]);
        BHTGRefreshCounts();
        BHLog(@"[BHTarget] v33 skip cleared");
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
    [BHTGTopVC() presentViewController:ac animated:YES completion:nil];
}

void BHTGSkipManagerAction(void);
void BHTGSkipManagerAction(void) { BHTGShowSkipManager(); }

#pragma mark - block hook（主页 🚫 加名单）

static void (*origTGOnBlock)(id, SEL, id);
static void BHTGOnBlock(id self, SEL _cmd, id sender) {
    NSString *uid = BHTGStr(self, @[ @"uid", @"userId", @"targetUid" ]);
    if (!uid.length) {
        @try { id u = [self valueForKey:@"userInfo"]; uid = BHTGStr(u, @[ @"target_uid", @"uid", @"user_id" ]); } @catch (__unused NSException *e) {}
    }
    BHLog(@"[BHTarget] v33 block hook entry uid=%@", uid.length ? [NSString stringWithFormat:@"%04lx", (unsigned long)(uid.hash & 0xffff)] : @"-");
    if (uid.length) BHTGSkipListAdd(uid, nil);
    if (origTGOnBlock) ((void (*)(id, SEL, id))origTGOnBlock)(self, _cmd, sender);
}

#pragma mark - install

static void BHTGProbe(const char *clsName, const char *selName, BOOL isClass) {
    Class cls = objc_getClass(clsName);
    SEL sel = NSSelectorFromString([NSString stringWithUTF8String:selName]);
    Method m = cls ? (isClass ? class_getClassMethod(cls, sel) : class_getInstanceMethod(cls, sel)) : NULL;
    BHLog(@"[BHTarget] v33 probe %s.%s class=%d exists=%d enc=%s",
          clsName, selName, isClass ? 1 : 0, m ? 1 : 0, m ? method_getTypeEncoding(m) : "-");
}

void BHTargetInstall(void) {
    if (gTGInstalled) return;
    gTGInstalled = YES;
    BHLog(@"[BHTarget] v33 install build=076ALBUMCITY33");

    NSDictionary *defs = @{
        kTGLimit: @100000, kTGInterval: @1500,
        kTGSkipVisitedVal: @24, kTGSkipVisitedUnit: @1,
        kTGSkipManual: @NO, kTGSilent: @YES, kTGSkipShadow: @NO,
        kTGOnlineVal: @30, kTGOnlineUnit: @0,
        kTGLikeOn: @YES, kTGLikeVal: @1, kTGLikeUnit: @1,
        kTGSkipList: @[], kTGVisitedAuto: @{}, kTGVisitedManual: @{}, kTGLikeTimes: @{},
        @"BHFindSkipVisitedOn": @YES, @"BHFindSkipShadowOn": @NO, @"BHFindOnlineOn": @NO
    };
    [[NSUserDefaults standardUserDefaults] registerDefaults:defs];

    // 探针（只探三件事：列表/点赞请求/已赞判断）
    BHTGProbe("BDNearbyBViewController", "viewDidAppear:", NO);
    BHTGProbe("BDNearbyListTableViewCell", "setUser:", NO);
    BHTGProbe("BDDynamicHttpRequest", "markLikedForDynamicWithID:type:isFromCircle:img_id:success:failure:", NO);
    BHTGProbe("BDDynamicCell", "zanPressed:isDouble:", NO);
    BHTGProbe("BDHomePageBlockController", "onBlock:", NO);
    BHTGProbe("BDUserInfoRequest", "requestArgument", NO);

    // 自动点赞探针：手动点赞时记录出口/成功/失败（只读行为，不改请求）
    Class dcls = objc_getClass("BDDynamicHttpRequest");
    SEL dsel = NSSelectorFromString(@"markLikedForDynamicWithID:type:isFromCircle:img_id:success:failure:");
    if (dcls) {
        Method m = class_getInstanceMethod(dcls, dsel);
        if (m) {
            origMarkLiked = (void *)method_setImplementation(m, (IMP)BHTGMarkLikedEntry);
            BHLog(@"[BHTarget] v33 hook like probe ok=1");
        }
    }
    // 主页 🚫
    Class bcls = objc_getClass("BDHomePageBlockController");
    SEL bsel = NSSelectorFromString(@"onBlock:");
    if (bcls) {
        Method m = class_getInstanceMethod(bcls, bsel);
        if (m) {
            origTGOnBlock = (void *)method_setImplementation(m, (IMP)BHTGOnBlock);
            BHLog(@"[BHTarget] v33 hook block ok=1");
        }
    }

    // 入口
    gTGEntry = [[BHTGEntryView alloc] initWithFrame:CGRectMake(0, 0, 96, 32)];
    UIWindow *kw = [UIApplication sharedApplication].keyWindow;
    if (kw) { gTGEntryHost = kw; [kw addSubview:gTGEntry]; }
    gTGEntry.hidden = YES;
    [gTGEntryTimer invalidate];
    gTGEntryTimer = [NSTimer timerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *t) { BHTGEntryTick(); }];
    [[NSRunLoop mainRunLoop] addTimer:gTGEntryTimer forMode:NSRunLoopCommonModes];
    BHTargetRefreshEntry();
    BHLog(@"[BHTarget] v33 install done entry=1");
}