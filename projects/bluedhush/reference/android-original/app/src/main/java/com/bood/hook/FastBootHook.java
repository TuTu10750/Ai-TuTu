package com.bood.hook;

import androidx.constraintlayout.widget.ConstraintLayout;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import java.util.Iterator;
import java.util.List;
import kotlin.Metadata;
import kotlin.collections.CollectionsKt;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;

/* compiled from: FastBootHook.kt */
@Metadata(d1 = {"\u00006\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010 \n\u0002\u0010\u000e\n\u0002\b\u0003\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0010\u000b\n\u0002\b\u0002\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\b\u001a\u00020\t2\u0006\u0010\n\u001a\u00020\u000bH\u0002J\u0014\u0010\f\u001a\u00020\t2\n\u0010\r\u001a\u0006\u0012\u0002\b\u00030\u000eH\u0002J\u0010\u0010\u000f\u001a\u00020\t2\u0006\u0010\n\u001a\u00020\u000bH\u0002J\u0010\u0010\u0010\u001a\u00020\t2\u0006\u0010\n\u001a\u00020\u000bH\u0016J\u0010\u0010\u0011\u001a\u00020\u00122\u0006\u0010\u0013\u001a\u00020\u0005H\u0002R\u0014\u0010\u0003\u001a\b\u0012\u0004\u0012\u00020\u00050\u0004X\u0082\u0004¢\u0006\u0002\n\u0000R\u0014\u0010\u0006\u001a\b\u0012\u0004\u0012\u00020\u00050\u0004X\u0082\u0004¢\u0006\u0002\n\u0000R\u000e\u0010\u0007\u001a\u00020\u0005X\u0082T¢\u0006\u0002\n\u0000¨\u0006\u0014"}, d2 = {"Lcom/bood/hook/FastBootHook;", "Lcom/bood/hook/BaseHook;", "()V", "KEEP_KEYWORDS", "", "", "SKIP_KEYWORDS", "TAG", "hookAdSdkInit", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "hookOnBuild", "builderClass", "Ljava/lang/Class;", "hookTaskListBuilder", "init", "shouldSkip", "", "name", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class FastBootHook implements BaseHook {
    private static final String TAG = "【冷启动加速】";
    public static final FastBootHook INSTANCE = new FastBootHook();
    private static final List<String> SKIP_KEYWORDS = CollectionsKt.listOf((Object[]) new String[]{"穿山甲", "广点通", "百度SDK", "oppoSDK", "TopOn", "KS_SDK", "KsAdSDK", "HWAD", "XIAOMI", "微盟", "YouZan", "友盟", "BluedAPM", "激活统计", "页面时长", "Bugly", "blued-crash-report", "自研设备指纹SDK", "设备标识", "Patch更新", "zego", "腾讯一键登录", "requestLoginSplash"});
    private static final List<String> KEEP_KEYWORDS = CollectionsKt.listOf((Object[]) new String[]{"BluedConfig", "hookSP", "refreshUserInfo", "connectIm", "initDeepLink", "AsyncTask", "WebView", "其他模块", "推送"});

    private FastBootHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        hookTaskListBuilder(lpparam);
        hookAdSdkInit(lpparam);
    }

    private final void hookTaskListBuilder(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class<?> findClassIfExists = XposedHelpers.findClassIfExists("com.soft.blued.app.InitTaskUtil$1", lpparam.classLoader);
            if (findClassIfExists == null) {
                FastBootHook fastBootHook = this;
                XposedBridge.log("【冷启动加速】 未找到 InitTaskUtil$1，尝试通过接口扫描");
                Class<?> loadClass = lpparam.classLoader.loadClass("com.blued.android.framework.init.InitTaskManager$OnTaskListBuilder");
                Iterator it = CollectionsKt.listOf((Object[]) new String[]{"com.soft.blued.app.InitTaskUtil$1", "com.soft.blued.app.InitTaskUtil$Companion"}).iterator();
                while (it.hasNext()) {
                    Class<?> findClassIfExists2 = XposedHelpers.findClassIfExists((String) it.next(), lpparam.classLoader);
                    if (findClassIfExists2 != null && loadClass.isAssignableFrom(findClassIfExists2)) {
                        hookOnBuild(findClassIfExists2);
                        return;
                    }
                }
                return;
            }
            hookOnBuild(findClassIfExists);
        } catch (Throwable th) {
            XposedBridge.log("【冷启动加速】 Hook OnTaskListBuilder 失败: " + th.getMessage());
        }
    }

    private final void hookOnBuild(Class<?> builderClass) {
        Method method;
        try {
            Method[] declaredMethods = builderClass.getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods, "getDeclaredMethods(...)");
            Method[] methodArr = declaredMethods;
            int length = methodArr.length;
            int i = 0;
            while (true) {
                if (i >= length) {
                    method = null;
                    break;
                }
                method = methodArr[i];
                Method method2 = method;
                if (Intrinsics.areEqual(method2.getName(), "onBuild") && method2.getParameterTypes().length == 2) {
                    break;
                } else {
                    i++;
                }
            }
            Method method3 = method;
            if (method3 == null) {
                return;
            }
            XposedBridge.hookMethod(method3, new XC_MethodHook() { // from class: com.bood.hook.FastBootHook$hookOnBuild$1
                /* JADX WARN: Removed duplicated region for block: B:20:0x004d A[SYNTHETIC] */
                /* JADX WARN: Removed duplicated region for block: B:28:0x002d A[SYNTHETIC] */
                /*
                    Code decompiled incorrectly, please refer to instructions dump.
                    To view partially-correct add '--show-bad-code' argument
                */
                protected void afterHookedMethod(de.robv.android.xposed.XC_MethodHook.MethodHookParam r8) {
                    /*
                        r7 = this;
                        java.lang.String r0 = "param"
                        kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r8, r0)
                        com.bood.hook.Config r0 = com.bood.hook.Config.INSTANCE
                        r1 = 2
                        java.lang.String r2 = "switch_remove_ads"
                        r3 = 0
                        boolean r0 = com.bood.hook.Config.isFeatureEnabled$default(r0, r2, r3, r1, r3)
                        if (r0 != 0) goto L12
                        return
                    L12:
                        java.lang.Object[] r8 = r8.args
                        r0 = 1
                        r8 = r8[r0]
                        boolean r0 = r8 instanceof java.util.ArrayList
                        if (r0 == 0) goto L1e
                        java.util.ArrayList r8 = (java.util.ArrayList) r8
                        goto L1f
                    L1e:
                        r8 = r3
                    L1f:
                        if (r8 != 0) goto L22
                        return
                    L22:
                        java.util.Iterator r0 = r8.iterator()
                        java.lang.String r1 = "iterator(...)"
                        kotlin.jvm.internal.Intrinsics.checkNotNullExpressionValue(r0, r1)
                        r1 = 0
                        r2 = r1
                    L2d:
                        boolean r4 = r0.hasNext()
                        if (r4 == 0) goto L6e
                        java.lang.Object r4 = r0.next()
                        if (r4 != 0) goto L3a
                        goto L2d
                    L3a:
                        java.lang.String r5 = "a"
                        java.lang.Object[] r6 = new java.lang.Object[r1]     // Catch: java.lang.Throwable -> L49
                        java.lang.Object r4 = de.robv.android.xposed.XposedHelpers.callMethod(r4, r5, r6)     // Catch: java.lang.Throwable -> L49
                        boolean r5 = r4 instanceof java.lang.String     // Catch: java.lang.Throwable -> L49
                        if (r5 == 0) goto L49
                        java.lang.String r4 = (java.lang.String) r4     // Catch: java.lang.Throwable -> L49
                        goto L4a
                    L49:
                        r4 = r3
                    L4a:
                        if (r4 != 0) goto L4d
                        goto L2d
                    L4d:
                        com.bood.hook.FastBootHook r5 = com.bood.hook.FastBootHook.INSTANCE
                        boolean r5 = com.bood.hook.FastBootHook.access$shouldSkip(r5, r4)
                        if (r5 == 0) goto L2d
                        r0.remove()
                        int r2 = r2 + 1
                        java.lang.StringBuilder r5 = new java.lang.StringBuilder
                        java.lang.String r6 = "【冷启动加速】 过滤初始化任务: "
                        r5.<init>(r6)
                        java.lang.StringBuilder r4 = r5.append(r4)
                        java.lang.String r4 = r4.toString()
                        de.robv.android.xposed.XposedBridge.log(r4)
                        goto L2d
                    L6e:
                        if (r2 <= 0) goto L97
                        int r8 = r8.size()
                        java.lang.StringBuilder r0 = new java.lang.StringBuilder
                        java.lang.String r1 = "【冷启动加速】 共过滤 "
                        r0.<init>(r1)
                        java.lang.StringBuilder r0 = r0.append(r2)
                        java.lang.String r1 = " 个任务，剩余 "
                        java.lang.StringBuilder r0 = r0.append(r1)
                        java.lang.StringBuilder r8 = r0.append(r8)
                        java.lang.String r0 = " 个"
                        java.lang.StringBuilder r8 = r8.append(r0)
                        java.lang.String r8 = r8.toString()
                        de.robv.android.xposed.XposedBridge.log(r8)
                    L97:
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.FastBootHook$hookOnBuild$1.afterHookedMethod(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            });
            XposedBridge.log("【冷启动加速】 Hook " + builderClass.getName() + ".onBuild 成功");
        } catch (Throwable th) {
            XposedBridge.log("【冷启动加速】 hookOnBuild 失败: " + th.getMessage());
        }
    }

    private final void hookAdSdkInit(XC_LoadPackage.LoadPackageParam lpparam) {
        int i;
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists("com.soft.blued.app.InitTaskUtil", lpparam.classLoader);
            if (findClassIfExists == null) {
                FastBootHook fastBootHook = this;
                XposedBridge.log("【冷启动加速】 未找到 InitTaskUtil 类");
                return;
            }
            try {
                XposedBridge.hookAllMethods(findClassIfExists, "initAdSDKAll", new XC_MethodHook() { // from class: com.bood.hook.FastBootHook$hookAdSdkInit$1
                    protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                            param.setResult((Object) null);
                            XposedBridge.log("【冷启动加速】 跳过 InitTaskUtil.initAdSDKAll（省 ~686ms）");
                        }
                    }
                });
                i = 1;
            } catch (Throwable unused) {
                i = 0;
            }
            Iterator it = CollectionsKt.listOf((Object[]) new String[]{"initGDT", "initTXSDK", "initBDSDK", "initKSSDK", "initHWADSDK", "initXIAOMISDK", "initOPPOAdSDK", "initTopOnAdSDK"}).iterator();
            while (it.hasNext()) {
                try {
                    XposedBridge.hookAllMethods(findClassIfExists, (String) it.next(), new XC_MethodHook() { // from class: com.bood.hook.FastBootHook$hookAdSdkInit$2
                        protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                            Intrinsics.checkNotNullParameter(param, "param");
                            if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                                param.setResult((Object) null);
                            }
                        }
                    });
                    i++;
                } catch (Throwable unused2) {
                }
            }
            XposedBridge.log("【冷启动加速】 Hook InitTaskUtil 广告SDK方法成功（" + i + " 个方法）");
        } catch (Throwable th) {
            XposedBridge.log("【冷启动加速】 Hook InitTaskUtil 失败: " + th.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final boolean shouldSkip(String name) {
        Iterator<String> it = KEEP_KEYWORDS.iterator();
        while (it.hasNext()) {
            if (StringsKt.contains((CharSequence) name, (CharSequence) it.next(), true)) {
                return false;
            }
        }
        Iterator<String> it2 = SKIP_KEYWORDS.iterator();
        while (it2.hasNext()) {
            if (StringsKt.contains((CharSequence) name, (CharSequence) it2.next(), true)) {
                return true;
            }
        }
        return false;
    }
}
