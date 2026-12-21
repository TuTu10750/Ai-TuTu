package com.bood.hook;

import android.app.Activity;
import android.content.Intent;
import android.os.Handler;
import android.os.Looper;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.Config;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Field;
import java.lang.reflect.Modifier;
import kotlin.Lazy;
import kotlin.LazyKt;
import kotlin.Metadata;
import kotlin.jvm.functions.Function0;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: SkipSplashHook.kt */
@Metadata(d1 = {"\u00006\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0000\n\u0002\u0010\u000b\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0005\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\u0005\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\r\u001a\u00020\u000e2\u0006\u0010\u000f\u001a\u00020\u0010H\u0002J\u0010\u0010\u0011\u001a\u00020\u000e2\u0006\u0010\u0012\u001a\u00020\u0013H\u0002J\u0010\u0010\u0014\u001a\u00020\u000e2\u0006\u0010\u0012\u001a\u00020\u0013H\u0002J\u0010\u0010\u0015\u001a\u00020\u000e2\u0006\u0010\u0012\u001a\u00020\u0013H\u0002J\u0010\u0010\u0016\u001a\u00020\u000e2\u0006\u0010\u0012\u001a\u00020\u0013H\u0002J\u0010\u0010\u0017\u001a\u00020\u000e2\u0006\u0010\u0012\u001a\u00020\u0013H\u0016R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0006X\u0082\u000e¢\u0006\u0002\n\u0000R\u001b\u0010\u0007\u001a\u00020\b8BX\u0082\u0084\u0002¢\u0006\f\n\u0004\b\u000b\u0010\f\u001a\u0004\b\t\u0010\n¨\u0006\u0018"}, d2 = {"Lcom/bood/hook/SkipSplashHook;", "Lcom/bood/hook/BaseHook;", "()V", "TAG", "", "hasSkipSplash", "", "mainHandler", "Landroid/os/Handler;", "getMainHandler", "()Landroid/os/Handler;", "mainHandler$delegate", "Lkotlin/Lazy;", "goToHome", "", "activity", "Landroid/app/Activity;", "hookBluedAppHandoverListener", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "hookFirstActivityCheckGoingTo", "hookWelcomeFragmentCompanion", "hookWelcomeFragmentNew", "init", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class SkipSplashHook implements BaseHook {
    private static final String TAG = "【跳过启动页】";
    private static boolean hasSkipSplash;
    public static final SkipSplashHook INSTANCE = new SkipSplashHook();

    /* renamed from: mainHandler$delegate, reason: from kotlin metadata */
    private static final Lazy mainHandler = LazyKt.lazy(new Function0<Handler>() { // from class: com.bood.hook.SkipSplashHook$mainHandler$2
        /* JADX WARN: Can't rename method to resolve collision */
        @Override // kotlin.jvm.functions.Function0
        public final Handler invoke() {
            return new Handler(Looper.getMainLooper());
        }
    });

    private SkipSplashHook() {
    }

    private final Handler getMainHandler() {
        return (Handler) mainHandler.getValue();
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        hookFirstActivityCheckGoingTo(lpparam);
        hookWelcomeFragmentCompanion(lpparam);
        hookWelcomeFragmentNew(lpparam);
        hookBluedAppHandoverListener(lpparam);
        XposedBridge.log("【跳过启动页】 初始化完成");
    }

    /* JADX WARN: Removed duplicated region for block: B:22:0x005d A[Catch: all -> 0x0089, LOOP:0: B:10:0x0023->B:22:0x005d, LOOP_END, TryCatch #0 {all -> 0x0089, blocks: (B:2:0x0000, B:4:0x000a, B:8:0x0015, B:12:0x0027, B:14:0x0036, B:16:0x003e, B:18:0x004c, B:25:0x0061, B:27:0x0065, B:29:0x0078, B:22:0x005d), top: B:1:0x0000 }] */
    /* JADX WARN: Removed duplicated region for block: B:23:0x005c A[SYNTHETIC] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    private final void hookFirstActivityCheckGoingTo(de.robv.android.xposed.callbacks.XC_LoadPackage.LoadPackageParam r11) {
        /*
            r10 = this;
            java.lang.String r0 = "com.soft.blued.ui.welcome.FirstActivity"
            java.lang.ClassLoader r1 = r11.classLoader     // Catch: java.lang.Throwable -> L89
            java.lang.Class r0 = de.robv.android.xposed.XposedHelpers.findClassIfExists(r0, r1)     // Catch: java.lang.Throwable -> L89
            if (r0 != 0) goto L12
            java.lang.String r0 = "com.soft.blued.p1095ui.welcome.FirstActivity"
            java.lang.ClassLoader r11 = r11.classLoader     // Catch: java.lang.Throwable -> L89
            java.lang.Class r0 = de.robv.android.xposed.XposedHelpers.findClassIfExists(r0, r11)     // Catch: java.lang.Throwable -> L89
        L12:
            if (r0 != 0) goto L15
            return
        L15:
            java.lang.reflect.Method[] r11 = r0.getDeclaredMethods()     // Catch: java.lang.Throwable -> L89
            java.lang.String r1 = "getDeclaredMethods(...)"
            kotlin.jvm.internal.Intrinsics.checkNotNullExpressionValue(r11, r1)     // Catch: java.lang.Throwable -> L89
            java.lang.Object[] r11 = (java.lang.Object[]) r11     // Catch: java.lang.Throwable -> L89
            int r1 = r11.length     // Catch: java.lang.Throwable -> L89
            r2 = 0
            r3 = r2
        L23:
            java.lang.String r4 = "b"
            if (r3 >= r1) goto L60
            r5 = r11[r3]     // Catch: java.lang.Throwable -> L89
            r6 = r5
            java.lang.reflect.Method r6 = (java.lang.reflect.Method) r6     // Catch: java.lang.Throwable -> L89
            java.lang.String r7 = r6.getName()     // Catch: java.lang.Throwable -> L89
            boolean r7 = kotlin.jvm.internal.Intrinsics.areEqual(r7, r4)     // Catch: java.lang.Throwable -> L89
            if (r7 == 0) goto L59
            java.lang.Class[] r7 = r6.getParameterTypes()     // Catch: java.lang.Throwable -> L89
            int r7 = r7.length     // Catch: java.lang.Throwable -> L89
            r8 = 1
            if (r7 != r8) goto L59
            java.lang.Class[] r7 = r6.getParameterTypes()     // Catch: java.lang.Throwable -> L89
            r7 = r7[r2]     // Catch: java.lang.Throwable -> L89
            java.lang.Class<android.content.Context> r9 = android.content.Context.class
            boolean r7 = kotlin.jvm.internal.Intrinsics.areEqual(r7, r9)     // Catch: java.lang.Throwable -> L89
            if (r7 == 0) goto L59
            java.lang.Class r6 = r6.getReturnType()     // Catch: java.lang.Throwable -> L89
            java.lang.Class r7 = java.lang.Void.TYPE     // Catch: java.lang.Throwable -> L89
            boolean r6 = kotlin.jvm.internal.Intrinsics.areEqual(r6, r7)     // Catch: java.lang.Throwable -> L89
            if (r6 == 0) goto L59
            goto L5a
        L59:
            r8 = r2
        L5a:
            if (r8 == 0) goto L5d
            goto L61
        L5d:
            int r3 = r3 + 1
            goto L23
        L60:
            r5 = 0
        L61:
            java.lang.reflect.Method r5 = (java.lang.reflect.Method) r5     // Catch: java.lang.Throwable -> L89
            if (r5 == 0) goto L78
            java.lang.reflect.Member r5 = (java.lang.reflect.Member) r5     // Catch: java.lang.Throwable -> L89
            com.bood.hook.SkipSplashHook$hookFirstActivityCheckGoingTo$1 r11 = new com.bood.hook.SkipSplashHook$hookFirstActivityCheckGoingTo$1     // Catch: java.lang.Throwable -> L89
            r11.<init>()     // Catch: java.lang.Throwable -> L89
            de.robv.android.xposed.XC_MethodHook r11 = (de.robv.android.xposed.XC_MethodHook) r11     // Catch: java.lang.Throwable -> L89
            de.robv.android.xposed.XposedBridge.hookMethod(r5, r11)     // Catch: java.lang.Throwable -> L89
            java.lang.String r11 = "【跳过启动页】 Hook FirstActivity.checkGoingTo 成功"
            de.robv.android.xposed.XposedBridge.log(r11)     // Catch: java.lang.Throwable -> L89
            goto L9d
        L78:
            com.bood.hook.SkipSplashHook$hookFirstActivityCheckGoingTo$2 r11 = new com.bood.hook.SkipSplashHook$hookFirstActivityCheckGoingTo$2     // Catch: java.lang.Throwable -> L89
            r11.<init>()     // Catch: java.lang.Throwable -> L89
            de.robv.android.xposed.XC_MethodHook r11 = (de.robv.android.xposed.XC_MethodHook) r11     // Catch: java.lang.Throwable -> L89
            de.robv.android.xposed.XposedBridge.hookAllMethods(r0, r4, r11)     // Catch: java.lang.Throwable -> L89
            java.lang.String r11 = "【跳过启动页】 Hook FirstActivity.checkGoingTo 降级成功"
            de.robv.android.xposed.XposedBridge.log(r11)     // Catch: java.lang.Throwable -> L89
            goto L9d
        L89:
            r11 = move-exception
            java.lang.StringBuilder r0 = new java.lang.StringBuilder
            java.lang.String r1 = "【跳过启动页】 Hook FirstActivity.checkGoingTo 失败: "
            r0.<init>(r1)
            java.lang.StringBuilder r11 = r0.append(r11)
            java.lang.String r11 = r11.toString()
            de.robv.android.xposed.XposedBridge.log(r11)
        L9d:
            return
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.SkipSplashHook.hookFirstActivityCheckGoingTo(de.robv.android.xposed.callbacks.XC_LoadPackage$LoadPackageParam):void");
    }

    private final void hookWelcomeFragmentCompanion(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists("com.soft.blued.ui.welcome.WelcomeActivity", lpparam.classLoader);
            if (findClassIfExists == null) {
                findClassIfExists = XposedHelpers.findClassIfExists("com.soft.blued.p1095ui.welcome.WelcomeActivity", lpparam.classLoader);
            }
            if (findClassIfExists == null) {
                return;
            }
            XposedBridge.hookAllMethods(findClassIfExists, "onCreate", new XC_MethodHook() { // from class: com.bood.hook.SkipSplashHook$hookWelcomeFragmentCompanion$1
                protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                    boolean z;
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                        z = SkipSplashHook.hasSkipSplash;
                        if (z) {
                            return;
                        }
                        SkipSplashHook skipSplashHook = SkipSplashHook.INSTANCE;
                        SkipSplashHook.hasSkipSplash = true;
                        Object obj = param.thisObject;
                        Activity activity = obj instanceof Activity ? (Activity) obj : null;
                        if (activity == null) {
                            return;
                        }
                        XposedBridge.log("【跳过启动页】 检测到 WelcomeActivity，直接跳转首页");
                        SkipSplashHook.INSTANCE.goToHome(activity);
                    }
                }
            });
            XposedBridge.log("【跳过启动页】 Hook WelcomeActivity.onCreate 成功");
        } catch (Throwable th) {
            XposedBridge.log("【跳过启动页】 Hook WelcomeActivity.onCreate 失败: " + th);
        }
    }

    private final void hookWelcomeFragmentNew(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists("com.soft.blued.ui.welcome.WelcomeFragmentNew", lpparam.classLoader);
            if (findClassIfExists == null) {
                findClassIfExists = XposedHelpers.findClassIfExists("com.soft.blued.p1095ui.welcome.WelcomeFragmentNew", lpparam.classLoader);
            }
            if (findClassIfExists == null) {
                return;
            }
            XposedBridge.hookAllMethods(findClassIfExists, "onActivityCreated", new XC_MethodHook() { // from class: com.bood.hook.SkipSplashHook$hookWelcomeFragmentNew$1
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    boolean z;
                    Intrinsics.checkNotNullParameter(param, "param");
                    Activity activity = null;
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                        param.setResult((Object) null);
                        try {
                            Object callMethod = XposedHelpers.callMethod(param.thisObject, "getActivity", new Object[0]);
                            if (callMethod instanceof Activity) {
                                activity = (Activity) callMethod;
                            }
                        } catch (Throwable unused) {
                        }
                        if (activity == null) {
                            return;
                        }
                        z = SkipSplashHook.hasSkipSplash;
                        if (z) {
                            try {
                                activity.finish();
                            } catch (Throwable unused2) {
                            }
                        } else {
                            SkipSplashHook skipSplashHook = SkipSplashHook.INSTANCE;
                            SkipSplashHook.hasSkipSplash = true;
                            XposedBridge.log("【跳过启动页】 拦截 WelcomeFragmentNew.onActivityCreated，立即跳首页（跳过 5 秒广告等待）");
                            SkipSplashHook.INSTANCE.goToHome(activity);
                        }
                    }
                }
            });
            XposedBridge.log("【跳过启动页】 Hook WelcomeFragmentNew.onActivityCreated 成功");
        } catch (Throwable th) {
            XposedBridge.log("【跳过启动页】 Hook WelcomeFragmentNew.onActivityCreated 失败: " + th);
        }
    }

    private final void hookBluedAppHandoverListener(final XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists("com.soft.blued.app.BluedAppHandoverListener", lpparam.classLoader);
            if (findClassIfExists == null) {
                return;
            }
            XposedBridge.hookAllMethods(findClassIfExists, "onAppFore", new XC_MethodHook() { // from class: com.bood.hook.SkipSplashHook$hookBluedAppHandoverListener$1
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    Class<?> cls;
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                        SkipSplashHook skipSplashHook = SkipSplashHook.INSTANCE;
                        SkipSplashHook.hasSkipSplash = false;
                        try {
                            cls = lpparam.classLoader.loadClass("com.soft.blued.ui.welcome.WelcomeFragment");
                        } catch (Throwable unused) {
                            cls = null;
                        }
                        if (cls == null) {
                            try {
                                cls = lpparam.classLoader.loadClass("com.soft.blued.p1095ui.welcome.WelcomeFragment");
                            } catch (Throwable unused2) {
                            }
                        }
                        if (cls != null) {
                            try {
                                Field[] declaredFields = cls.getDeclaredFields();
                                Intrinsics.checkNotNullExpressionValue(declaredFields, "getDeclaredFields(...)");
                                for (Field field : declaredFields) {
                                    if (Intrinsics.areEqual(field.getType(), Boolean.TYPE) && Modifier.isStatic(field.getModifiers())) {
                                        field.setAccessible(true);
                                        field.set(null, true);
                                    }
                                }
                                XposedBridge.log("【跳过启动页】 拦截 onAppFore 中的 WelcomeFragment 显示");
                            } catch (Throwable th) {
                                XposedBridge.log("【跳过启动页】 onAppFore 设置 isShowing 失败: " + th.getMessage());
                            }
                        }
                    }
                }
            });
            XposedBridge.log("【跳过启动页】 Hook BluedAppHandoverListener.onAppFore 成功");
        } catch (Throwable th) {
            XposedBridge.log("【跳过启动页】 Hook BluedAppHandoverListener 失败: " + th);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void goToHome(final Activity activity) {
        getMainHandler().post(new Runnable() { // from class: com.bood.hook.SkipSplashHook$$ExternalSyntheticLambda0
            @Override // java.lang.Runnable
            public final void run() {
                SkipSplashHook.goToHome$lambda$1(activity);
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void goToHome$lambda$1(Activity activity) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        try {
            Object callMethod = XposedHelpers.callMethod(XposedHelpers.callStaticMethod(activity.getClassLoader().loadClass(Config.TargetClasses.USER_INFO), "getInstance", new Object[0]), "isLogin", new Object[0]);
            Boolean bool = callMethod instanceof Boolean ? (Boolean) callMethod : null;
            if (!(bool != null ? bool.booleanValue() : false)) {
                Intent intent = new Intent(activity, activity.getClassLoader().loadClass("com.soft.blued.ui.login_register.SignInActivity"));
                intent.setFlags(335544320);
                activity.startActivity(intent);
            } else {
                Intent intent2 = new Intent();
                intent2.setClassName(activity, "com.soft.blued.ui.home.HomeActivity");
                intent2.setFlags(335544320);
                activity.startActivity(intent2);
            }
            try {
                XposedHelpers.callMethod(XposedHelpers.callStaticMethod(activity.getClassLoader().loadClass("com.jeremyliao.liveeventbus.LiveEventBus"), "get", new Object[]{"EVENT_SPLASH_DISMISS"}), "post", new Object[]{true});
            } catch (Throwable unused) {
            }
            activity.finish();
            try {
                int identifier = activity.getResources().getIdentifier("activity_switch_none", "anim", activity.getPackageName());
                if (identifier != 0) {
                    activity.overridePendingTransition(identifier, identifier);
                }
            } catch (Throwable unused2) {
            }
        } catch (Throwable th) {
            XposedBridge.log("【跳过启动页】 goToHome 异常: " + th.getMessage());
            try {
                Intent intent3 = new Intent();
                intent3.setClassName(activity, "com.soft.blued.ui.home.HomeActivity");
                intent3.setFlags(335544320);
                activity.startActivity(intent3);
                activity.finish();
            } catch (Throwable th2) {
                XposedBridge.log("【跳过启动页】 goToHome 降级跳转也失败: " + th2.getMessage());
            }
        }
    }
}
