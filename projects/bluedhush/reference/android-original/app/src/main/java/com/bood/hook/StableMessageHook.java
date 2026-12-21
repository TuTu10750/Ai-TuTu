package com.bood.hook;

import android.os.Handler;
import android.os.Looper;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.Config;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.concurrent.ThreadsKt;
import kotlin.jvm.functions.Function0;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: StableMessageHook.kt */
@Metadata(d1 = {"\u0000>\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u000b\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\u0006\n\u0002\u0018\u0002\n\u0002\b\u0002\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\b\u0010\r\u001a\u00020\u000eH\u0002J\b\u0010\u000f\u001a\u00020\u000eH\u0002J\u0010\u0010\u0010\u001a\u00020\u000e2\u0006\u0010\u0011\u001a\u00020\u0012H\u0002J\u0010\u0010\u0013\u001a\u00020\u000e2\u0006\u0010\u0011\u001a\u00020\u0012H\u0002J\u0010\u0010\u0014\u001a\u00020\u000e2\u0006\u0010\u0011\u001a\u00020\u0012H\u0002J\u0010\u0010\u0015\u001a\u00020\u000e2\u0006\u0010\u0011\u001a\u00020\u0012H\u0002J\u0010\u0010\u0016\u001a\u00020\u000e2\u0006\u0010\u0011\u001a\u00020\u0012H\u0016J\u0010\u0010\u0017\u001a\u00020\u000e2\u0006\u0010\u0018\u001a\u00020\u0019H\u0002J\b\u0010\u001a\u001a\u00020\u000eH\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u0010\u0010\u0007\u001a\u0004\u0018\u00010\bX\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\t\u001a\u00020\nX\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u000b\u001a\u00020\fX\u0082\u000e¢\u0006\u0002\n\u0000¨\u0006\u001b"}, d2 = {"Lcom/bood/hook/StableMessageHook;", "Lcom/bood/hook/BaseHook;", "()V", "KEY_HEARTBEAT_OPTIMIZED", "", "PREFS_NAME", "TAG", "connectionCheckRunnable", "Ljava/lang/Runnable;", "isMonitoring", "", "mainHandler", "Landroid/os/Handler;", "checkAndReconnect", "", "forceReconnectAndRefresh", "hookChatManagerStart", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "hookConnectorResume", "hookHeartBeat", "hookSessionRefresh", "init", "refreshSessionList", "classLoader", "Ljava/lang/ClassLoader;", "startConnectionMonitoring", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class StableMessageHook implements BaseHook {
    private static final String KEY_HEARTBEAT_OPTIMIZED = "heartbeat_optimized";
    private static final String PREFS_NAME = "llhook_stable_msg";
    private static final String TAG = "【稳定消息接收】";
    private static Runnable connectionCheckRunnable;
    private static boolean isMonitoring;
    public static final StableMessageHook INSTANCE = new StableMessageHook();
    private static Handler mainHandler = new Handler(Looper.getMainLooper());

    private StableMessageHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        hookHeartBeat(lpparam);
        hookConnectorResume(lpparam);
        hookChatManagerStart(lpparam);
        hookSessionRefresh(lpparam);
        XposedBridge.log("【稳定消息接收】 初始化完成");
    }

    private final void hookHeartBeat(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists("com.blued.android.chat.core.worker.heart.Heart", lpparam.classLoader);
            if (findClassIfExists == null) {
                XposedBridge.log("【稳定消息接收】 Heart类不存在");
            } else {
                XposedBridge.hookAllMethods(findClassIfExists, "getHeartFreq", new XC_MethodHook() { // from class: com.bood.hook.StableMessageHook$hookHeartBeat$1
                    protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        try {
                            if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_stable_message", null, 2, null)) {
                                Object obj = param.args[0];
                                Boolean bool = obj instanceof Boolean ? (Boolean) obj : null;
                                if (bool != null) {
                                    boolean booleanValue = bool.booleanValue();
                                    Object result = param.getResult();
                                    Short sh = result instanceof Short ? (Short) result : null;
                                    if (sh != null) {
                                        short shortValue = sh.shortValue();
                                        short s = booleanValue ? (short) 15 : (short) 90;
                                        if (shortValue != s) {
                                            param.setResult(Short.valueOf(s));
                                            XposedBridge.log("【稳定消息接收】 优化心跳间隔: " + booleanValue + "模式 " + ((int) shortValue) + "秒 → " + ((int) s) + "秒");
                                        }
                                    }
                                }
                            }
                        } catch (Throwable th) {
                            XposedBridge.log("【稳定消息接收】 心跳优化异常: " + th.getMessage());
                        }
                    }
                });
                XposedBridge.log("【稳定消息接收】 Hook 心跳频率 成功");
            }
        } catch (Throwable th) {
            XposedBridge.log("【稳定消息接收】 Hook 心跳频率 失败：" + th);
        }
    }

    private final void hookConnectorResume(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists("com.blued.android.chat.core.worker.Connector", lpparam.classLoader);
            if (findClassIfExists == null) {
                XposedBridge.log("【稳定消息接收】 Connector类不存在");
            } else {
                XposedBridge.hookAllMethods(findClassIfExists, "resume", new StableMessageHook$hookConnectorResume$1());
                XposedBridge.log("【稳定消息接收】 Hook Connector.resume 成功");
            }
        } catch (Throwable th) {
            XposedBridge.log("【稳定消息接收】 Hook Connector.resume 失败：" + th);
        }
    }

    private final void hookChatManagerStart(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists(Config.TargetClasses.CHAT_MANAGER, lpparam.classLoader);
            if (findClassIfExists == null) {
                XposedBridge.log("【稳定消息接收】 ChatManager类不存在");
            } else {
                XposedBridge.hookAllMethods(findClassIfExists, "start", new XC_MethodHook() { // from class: com.bood.hook.StableMessageHook$hookChatManagerStart$1
                    protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        try {
                            if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_stable_message", null, 2, null)) {
                                XposedBridge.log("【稳定消息接收】 IM连接启动，启动连接监控");
                                StableMessageHook.INSTANCE.startConnectionMonitoring();
                            }
                        } catch (Throwable th) {
                            XposedBridge.log("【稳定消息接收】 ChatManager.start Hook异常: " + th.getMessage());
                        }
                    }
                });
                XposedBridge.log("【稳定消息接收】 Hook ChatManager.start 成功");
            }
        } catch (Throwable th) {
            XposedBridge.log("【稳定消息接收】 Hook ChatManager.start 失败：" + th);
        }
    }

    private final void hookSessionRefresh(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists("com.blued.android.module.chat.manager.SessionDataManager", lpparam.classLoader);
            if (findClassIfExists == null) {
                XposedBridge.log("【稳定消息接收】 SessionDataManager类不存在");
                return;
            }
            String[] strArr = {"loadSessions", "getSessionList", "refreshSessions"};
            for (int i = 0; i < 3; i++) {
                final String str = strArr[i];
                try {
                    XposedBridge.hookAllMethods(findClassIfExists, str, new XC_MethodHook() { // from class: com.bood.hook.StableMessageHook$hookSessionRefresh$1
                        protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                            Intrinsics.checkNotNullParameter(param, "param");
                            try {
                                if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_stable_message", null, 2, null)) {
                                    XposedBridge.log("【稳定消息接收】 会话列表刷新: " + str);
                                }
                            } catch (Throwable unused) {
                            }
                        }
                    });
                } catch (Throwable unused) {
                }
            }
            XposedBridge.log("【稳定消息接收】 Hook SessionDataManager 刷新 成功");
        } catch (Throwable th) {
            XposedBridge.log("【稳定消息接收】 Hook SessionDataManager 刷新 失败：" + th);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void forceReconnectAndRefresh() {
        ThreadsKt.thread$default(true, false, null, null, 0, new Function0<Unit>() { // from class: com.bood.hook.StableMessageHook$forceReconnectAndRefresh$1
            @Override // kotlin.jvm.functions.Function0
            public /* bridge */ /* synthetic */ Unit invoke() {
                invoke2();
                return Unit.INSTANCE;
            }

            /* JADX WARN: Removed duplicated region for block: B:13:0x0043 A[Catch: all -> 0x005e, TRY_ENTER, TryCatch #1 {all -> 0x005e, blocks: (B:2:0x0000, B:13:0x0043, B:14:0x0055), top: B:1:0x0000 }] */
            /* renamed from: invoke, reason: avoid collision after fix types in other method */
            /*
                Code decompiled incorrectly, please refer to instructions dump.
                To view partially-correct add '--show-bad-code' argument
            */
            public final void invoke2() {
                /*
                    r6 = this;
                    android.app.Application r0 = android.app.AndroidAppHelper.currentApplication()     // Catch: java.lang.Throwable -> L5e
                    java.lang.ClassLoader r0 = r0.getClassLoader()     // Catch: java.lang.Throwable -> L5e
                    java.lang.String r1 = "com.blued.android.chat.ChatManager"
                    java.lang.Class r1 = r0.loadClass(r1)     // Catch: java.lang.Throwable -> L5e
                    java.lang.String r2 = "getInstance"
                    r3 = 0
                    java.lang.Object[] r4 = new java.lang.Object[r3]     // Catch: java.lang.Throwable -> L5e
                    java.lang.Object r1 = de.robv.android.xposed.XposedHelpers.callStaticMethod(r1, r2, r4)     // Catch: java.lang.Throwable -> L5e
                    java.lang.String r2 = "connector"
                    java.lang.Object r1 = de.robv.android.xposed.XposedHelpers.getObjectField(r1, r2)     // Catch: java.lang.Throwable -> L5e
                    java.lang.String r2 = "linker"
                    java.lang.Object r2 = de.robv.android.xposed.XposedHelpers.getObjectField(r1, r2)     // Catch: java.lang.Throwable -> L40
                    java.lang.String r4 = "getState"
                    java.lang.Object[] r5 = new java.lang.Object[r3]     // Catch: java.lang.Throwable -> L40
                    java.lang.Object r2 = de.robv.android.xposed.XposedHelpers.callMethod(r2, r4, r5)     // Catch: java.lang.Throwable -> L40
                    boolean r4 = r2 instanceof java.lang.Integer     // Catch: java.lang.Throwable -> L40
                    if (r4 == 0) goto L32
                    java.lang.Integer r2 = (java.lang.Integer) r2     // Catch: java.lang.Throwable -> L40
                    goto L33
                L32:
                    r2 = 0
                L33:
                    if (r2 == 0) goto L3a
                    int r2 = r2.intValue()     // Catch: java.lang.Throwable -> L40
                    goto L3b
                L3a:
                    r2 = -1
                L3b:
                    r4 = 3
                    if (r2 != r4) goto L40
                    r2 = 1
                    goto L41
                L40:
                    r2 = r3
                L41:
                    if (r2 != 0) goto L55
                    java.lang.String r2 = "【稳定消息接收】 连接已断开，触发重连"
                    de.robv.android.xposed.XposedBridge.log(r2)     // Catch: java.lang.Throwable -> L5e
                    java.lang.String r2 = "resume"
                    java.lang.Object[] r3 = new java.lang.Object[r3]     // Catch: java.lang.Throwable -> L5e
                    de.robv.android.xposed.XposedHelpers.callMethod(r1, r2, r3)     // Catch: java.lang.Throwable -> L5e
                    r1 = 2000(0x7d0, double:9.88E-321)
                    java.lang.Thread.sleep(r1)     // Catch: java.lang.Throwable -> L5e
                L55:
                    com.bood.hook.StableMessageHook r1 = com.bood.hook.StableMessageHook.INSTANCE     // Catch: java.lang.Throwable -> L5e
                    kotlin.jvm.internal.Intrinsics.checkNotNull(r0)     // Catch: java.lang.Throwable -> L5e
                    com.bood.hook.StableMessageHook.access$refreshSessionList(r1, r0)     // Catch: java.lang.Throwable -> L5e
                    goto L76
                L5e:
                    r0 = move-exception
                    java.lang.String r0 = r0.getMessage()
                    java.lang.StringBuilder r1 = new java.lang.StringBuilder
                    java.lang.String r2 = "【稳定消息接收】 强制重连异常: "
                    r1.<init>(r2)
                    java.lang.StringBuilder r0 = r1.append(r0)
                    java.lang.String r0 = r0.toString()
                    de.robv.android.xposed.XposedBridge.log(r0)
                L76:
                    return
                */
                throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.StableMessageHook$forceReconnectAndRefresh$1.invoke2():void");
            }
        }, 30, null);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void refreshSessionList(ClassLoader classLoader) {
        try {
            XposedHelpers.callMethod(XposedHelpers.callStaticMethod(classLoader.loadClass(Config.TargetClasses.CHAT_MANAGER), "getInstance", new Object[0]), "triggleSessionListNotify", new Object[0]);
            XposedBridge.log("【稳定消息接收】 已触发会话列表刷新");
        } catch (Throwable th) {
            XposedBridge.log("【稳定消息接收】 刷新会话列表异常: " + th.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void startConnectionMonitoring() {
        if (isMonitoring) {
            return;
        }
        isMonitoring = true;
        Runnable runnable = new Runnable() { // from class: com.bood.hook.StableMessageHook$startConnectionMonitoring$1
            @Override // java.lang.Runnable
            public void run() {
                Handler handler;
                Handler handler2;
                Handler handler3;
                try {
                    if (!Config.isFeatureEnabled$default(Config.INSTANCE, "switch_stable_message", null, 2, null)) {
                        handler3 = StableMessageHook.mainHandler;
                        handler3.postDelayed(this, 60000L);
                    } else {
                        StableMessageHook.INSTANCE.checkAndReconnect();
                        handler2 = StableMessageHook.mainHandler;
                        handler2.postDelayed(this, 60000L);
                    }
                } catch (Throwable th) {
                    XposedBridge.log("【稳定消息接收】 连接监控异常: " + th.getMessage());
                    handler = StableMessageHook.mainHandler;
                    handler.postDelayed(this, 60000L);
                }
            }
        };
        connectionCheckRunnable = runnable;
        Handler handler = mainHandler;
        Intrinsics.checkNotNull(runnable);
        handler.postDelayed(runnable, 60000L);
        XposedBridge.log("【稳定消息接收】 连接监控已启动");
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Removed duplicated region for block: B:17:0x0046 A[Catch: all -> 0x0060, TRY_ENTER, TRY_LEAVE, TryCatch #0 {all -> 0x0060, blocks: (B:2:0x0000, B:6:0x0007, B:17:0x0046), top: B:1:0x0000 }] */
    /* JADX WARN: Removed duplicated region for block: B:20:? A[RETURN, SYNTHETIC] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final void checkAndReconnect() {
        /*
            r6 = this;
            android.app.Application r0 = android.app.AndroidAppHelper.currentApplication()     // Catch: java.lang.Throwable -> L60
            if (r0 != 0) goto L7
            return
        L7:
            java.lang.ClassLoader r0 = r0.getClassLoader()     // Catch: java.lang.Throwable -> L60
            java.lang.String r1 = "com.blued.android.chat.ChatManager"
            java.lang.Class r1 = r0.loadClass(r1)     // Catch: java.lang.Throwable -> L60
            java.lang.String r2 = "getInstance"
            r3 = 0
            java.lang.Object[] r4 = new java.lang.Object[r3]     // Catch: java.lang.Throwable -> L60
            java.lang.Object r1 = de.robv.android.xposed.XposedHelpers.callStaticMethod(r1, r2, r4)     // Catch: java.lang.Throwable -> L60
            java.lang.String r2 = "connector"
            java.lang.Object r1 = de.robv.android.xposed.XposedHelpers.getObjectField(r1, r2)     // Catch: java.lang.Throwable -> L60
            java.lang.String r2 = "linker"
            java.lang.Object r2 = de.robv.android.xposed.XposedHelpers.getObjectField(r1, r2)     // Catch: java.lang.Throwable -> L43
            java.lang.String r4 = "getState"
            java.lang.Object[] r5 = new java.lang.Object[r3]     // Catch: java.lang.Throwable -> L43
            java.lang.Object r2 = de.robv.android.xposed.XposedHelpers.callMethod(r2, r4, r5)     // Catch: java.lang.Throwable -> L43
            boolean r4 = r2 instanceof java.lang.Integer     // Catch: java.lang.Throwable -> L43
            if (r4 == 0) goto L35
            java.lang.Integer r2 = (java.lang.Integer) r2     // Catch: java.lang.Throwable -> L43
            goto L36
        L35:
            r2 = 0
        L36:
            if (r2 == 0) goto L3d
            int r2 = r2.intValue()     // Catch: java.lang.Throwable -> L43
            goto L3e
        L3d:
            r2 = -1
        L3e:
            r4 = 3
            if (r2 != r4) goto L43
            r2 = 1
            goto L44
        L43:
            r2 = r3
        L44:
            if (r2 != 0) goto L78
            java.lang.String r2 = "【稳定消息接收】 检测到连接断开，自动重连"
            de.robv.android.xposed.XposedBridge.log(r2)     // Catch: java.lang.Throwable -> L60
            java.lang.String r2 = "resume"
            java.lang.Object[] r3 = new java.lang.Object[r3]     // Catch: java.lang.Throwable -> L60
            de.robv.android.xposed.XposedHelpers.callMethod(r1, r2, r3)     // Catch: java.lang.Throwable -> L60
            android.os.Handler r1 = com.bood.hook.StableMessageHook.mainHandler     // Catch: java.lang.Throwable -> L60
            com.bood.hook.StableMessageHook$$ExternalSyntheticLambda0 r2 = new com.bood.hook.StableMessageHook$$ExternalSyntheticLambda0     // Catch: java.lang.Throwable -> L60
            r2.<init>()     // Catch: java.lang.Throwable -> L60
            r3 = 2000(0x7d0, double:9.88E-321)
            r1.postDelayed(r2, r3)     // Catch: java.lang.Throwable -> L60
            goto L78
        L60:
            r0 = move-exception
            java.lang.String r0 = r0.getMessage()
            java.lang.StringBuilder r1 = new java.lang.StringBuilder
            java.lang.String r2 = "【稳定消息接收】 检查连接状态异常: "
            r1.<init>(r2)
            java.lang.StringBuilder r0 = r1.append(r0)
            java.lang.String r0 = r0.toString()
            de.robv.android.xposed.XposedBridge.log(r0)
        L78:
            return
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.StableMessageHook.checkAndReconnect():void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void checkAndReconnect$lambda$0(ClassLoader classLoader) {
        try {
            StableMessageHook stableMessageHook = INSTANCE;
            Intrinsics.checkNotNull(classLoader);
            stableMessageHook.refreshSessionList(classLoader);
        } catch (Throwable th) {
            XposedBridge.log("【稳定消息接收】 重连后刷新会话异常: " + th.getMessage());
        }
    }
}
