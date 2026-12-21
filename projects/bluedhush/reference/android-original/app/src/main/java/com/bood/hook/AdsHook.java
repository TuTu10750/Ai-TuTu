package com.bood.hook;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewTreeObserver;
import androidx.collection.ArrayMap;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.core.app.NotificationCompat;
import com.bood.hook.Config;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: AdsHook.kt */
@Metadata(d1 = {"\u0000H\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\u0010\b\n\u0002\u0010\u000b\n\u0000\n\u0002\u0010\u000e\n\u0002\u0010 \n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\b\n\u0002\u0018\u0002\n\u0000\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\n\u001a\u00020\u000b2\u0006\u0010\f\u001a\u00020\rH\u0002J\u0012\u0010\u000e\u001a\u00020\u00052\b\u0010\u000f\u001a\u0004\u0018\u00010\u0010H\u0002J\u0010\u0010\u0011\u001a\u00020\u000b2\u0006\u0010\u0012\u001a\u00020\u0013H\u0002J\u0010\u0010\u0014\u001a\u00020\u000b2\u0006\u0010\f\u001a\u00020\rH\u0002J\u0010\u0010\u0015\u001a\u00020\u000b2\u0006\u0010\f\u001a\u00020\rH\u0002J\u0010\u0010\u0016\u001a\u00020\u000b2\u0006\u0010\f\u001a\u00020\rH\u0002J\u0010\u0010\u0017\u001a\u00020\u000b2\u0006\u0010\f\u001a\u00020\rH\u0002J\u0010\u0010\u0018\u001a\u00020\u000b2\u0006\u0010\f\u001a\u00020\rH\u0002J\u0010\u0010\u0019\u001a\u00020\u000b2\u0006\u0010\f\u001a\u00020\rH\u0016J\u0010\u0010\u001a\u001a\u00020\u000b2\u0006\u0010\u001b\u001a\u00020\u001cH\u0002R\u001a\u0010\u0003\u001a\u000e\u0012\u0004\u0012\u00020\u0005\u0012\u0004\u0012\u00020\u00060\u0004X\u0082\u0004¢\u0006\u0002\n\u0000R\u001e\u0010\u0007\u001a\u0012\u0012\u0004\u0012\u00020\b\u0012\b\u0012\u0006\u0012\u0002\b\u00030\t0\u0004X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006\u001d"}, d2 = {"Lcom/bood/hook/AdsHook;", "Lcom/bood/hook/BaseHook;", "()V", "scannedViews", "Ljava/util/concurrent/ConcurrentHashMap;", "", "", "visitorFilteredList", "", "", "disableADsByConfig", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "getIsAdsField", "obj", "", "hideMineViewsSafely", "fragmentView", "Landroid/view/View;", "hookMineAds", "hookNearbyLiveAds", "hookSplashAds", "hookTabAdsAndLive", "hookVisitorAds", "init", "scanAndCrushLiveRecommend", "viewGroup", "Landroid/view/ViewGroup;", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class AdsHook implements BaseHook {
    public static final AdsHook INSTANCE = new AdsHook();
    private static final ConcurrentHashMap<String, List<?>> visitorFilteredList = new ConcurrentHashMap<>();
    private static final ConcurrentHashMap<Integer, Boolean> scannedViews = new ConcurrentHashMap<>();

    private AdsHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        disableADsByConfig(lpparam);
        hookSplashAds(lpparam);
        hookTabAdsAndLive(lpparam);
        hookNearbyLiveAds(lpparam);
        hookMineAds(lpparam);
        hookVisitorAds(lpparam);
    }

    private final void disableADsByConfig(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.blued.android.config.FlexDebugSevConfig");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AdsHook$disableADsByConfig$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "b")) {
                        Class<?>[] parameterTypes = findMethod.getParameterTypes();
                        Intrinsics.checkNotNullExpressionValue(parameterTypes, "getParameterTypes(...)");
                        if (parameterTypes.length == 0) {
                            z = true;
                        }
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AdsHook$disableADsByConfig$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Object result;
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null) && (result = param.getResult()) != null) {
                        String[] strArr = {"android_forbidden_splash_ad", "android_forbidden_banner1_ad", "android_forbidden_banner2_ad", "android_forbidden_origin_ad"};
                        for (int i = 0; i < 4; i++) {
                            try {
                                XposedHelpers.setObjectField(result, strArr[i], 1);
                            } catch (Throwable unused) {
                            }
                        }
                    }
                }
            });
        } catch (Throwable unused) {
        }
        try {
            Class<?> loadClass2 = lpparam.classLoader.loadClass("com.soft.blued.utils.AdDownloadManager");
            Intrinsics.checkNotNull(loadClass2);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AdsHook$disableADsByConfig$3
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "a")) {
                        Class<?>[] parameterTypes = findMethod.getParameterTypes();
                        Intrinsics.checkNotNullExpressionValue(parameterTypes, "getParameterTypes(...)");
                        if (parameterTypes.length == 0) {
                            z = true;
                        }
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AdsHook$disableADsByConfig$4
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                        param.setResult((Object) null);
                    }
                }
            });
        } catch (Throwable unused2) {
        }
        try {
            Class<?> loadClass3 = lpparam.classLoader.loadClass("com.soft.blued.http.LoginRegisterHttpUtils");
            final Class<?> loadClass4 = lpparam.classLoader.loadClass("com.blued.android.framework.http.BluedUIHttpResponse");
            final Class<?> loadClass5 = lpparam.classLoader.loadClass("com.blued.android.core.net.IRequestHost");
            Intrinsics.checkNotNull(loadClass3);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass3, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AdsHook$disableADsByConfig$5
                /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                {
                    super(1);
                }

                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "a") && findMethod.getParameterTypes().length == 5 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], Context.class) && Intrinsics.areEqual(findMethod.getParameterTypes()[1], String.class) && Intrinsics.areEqual(findMethod.getParameterTypes()[2], loadClass4) && Intrinsics.areEqual(findMethod.getParameterTypes()[3], String.class) && Intrinsics.areEqual(findMethod.getParameterTypes()[4], loadClass5)) {
                        z = true;
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AdsHook$disableADsByConfig$6
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                        param.args[2] = null;
                        param.args[4] = null;
                    }
                }
            });
        } catch (Throwable unused3) {
        }
        try {
            Class<?> loadClass6 = lpparam.classLoader.loadClass("com.soft.blued.utils.ADUtils");
            Intrinsics.checkNotNull(loadClass6);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass6, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AdsHook$disableADsByConfig$7
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "a") && findMethod.getParameterTypes().length == 3 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], Map.class) && Intrinsics.areEqual(findMethod.getParameterTypes()[1], String.class) && Intrinsics.areEqual(findMethod.getParameterTypes()[2], Boolean.TYPE)) {
                        z = true;
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AdsHook$disableADsByConfig$8
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                        param.setResult(new ArrayMap());
                    }
                }
            });
        } catch (Throwable unused4) {
        }
    }

    private final void hookSplashAds(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.blued.android.core.ui.TerminalActivity");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AdsHook$hookSplashAds$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "f")) {
                        Class<?>[] parameterTypes = findMethod.getParameterTypes();
                        Intrinsics.checkNotNullExpressionValue(parameterTypes, "getParameterTypes(...)");
                        if (parameterTypes.length == 0) {
                            z = true;
                        }
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AdsHook$hookSplashAds$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                        Object obj = param.thisObject;
                        Intrinsics.checkNotNull(obj, "null cannot be cast to non-null type android.app.Activity");
                        Activity activity = (Activity) obj;
                        String stringExtra = activity.getIntent().getStringExtra("arg_fragment_class_name");
                        if (Intrinsics.areEqual(stringExtra, "com.soft.blued.ui.welcome.SerialSplashFragment") || Intrinsics.areEqual(stringExtra, "com.soft.blued.ui.welcome.WelcomeFragment")) {
                            Intent intent = new Intent();
                            intent.setClassName(activity, "com.soft.blued.ui.home.HomeActivity");
                            if (activity.getIntent().getExtras() != null) {
                                Bundle extras = activity.getIntent().getExtras();
                                Intrinsics.checkNotNull(extras);
                                intent.putExtras(extras);
                            }
                            activity.startActivity(intent);
                            activity.finish();
                            param.setResult((Object) null);
                        }
                    }
                }
            });
        } catch (Throwable unused) {
        }
        try {
            Class<?> loadClass2 = lpparam.classLoader.loadClass("com.soft.blued.ui.welcome.SerialSplashFragment");
            try {
                Intrinsics.checkNotNull(loadClass2);
                HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AdsHook$hookSplashAds$3
                    @Override // kotlin.jvm.functions.Function1
                    public final Boolean invoke(Method findMethod) {
                        Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                        return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onResume"));
                    }
                }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AdsHook$hookSplashAds$4
                    @Override // kotlin.jvm.functions.Function1
                    public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                        invoke2(methodHookParam);
                        return Unit.INSTANCE;
                    }

                    /* renamed from: invoke, reason: avoid collision after fix types in other method */
                    public final void invoke2(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                            try {
                                XposedHelpers.callMethod(param.thisObject, "w", new Object[0]);
                            } catch (Throwable unused2) {
                            }
                        }
                    }
                });
            } catch (Throwable unused2) {
            }
            try {
                Intrinsics.checkNotNull(loadClass2);
                HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AdsHook$hookSplashAds$5
                    @Override // kotlin.jvm.functions.Function1
                    public final Boolean invoke(Method findMethod) {
                        Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                        boolean z = false;
                        if (Intrinsics.areEqual(findMethod.getName(), "d") && findMethod.getParameterTypes().length == 1 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], String.class)) {
                            z = true;
                        }
                        return Boolean.valueOf(z);
                    }
                }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AdsHook$hookSplashAds$6
                    @Override // kotlin.jvm.functions.Function1
                    public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                        invoke2(methodHookParam);
                        return Unit.INSTANCE;
                    }

                    /* renamed from: invoke, reason: avoid collision after fix types in other method */
                    public final void invoke2(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                            XposedHelpers.callMethod(param.thisObject, "w", new Object[0]);
                            param.setResult((Object) null);
                        }
                    }
                });
            } catch (Throwable unused3) {
            }
            Intrinsics.checkNotNull(loadClass2);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AdsHook$hookSplashAds$7
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "z")) {
                        Class<?>[] parameterTypes = findMethod.getParameterTypes();
                        Intrinsics.checkNotNullExpressionValue(parameterTypes, "getParameterTypes(...)");
                        if (parameterTypes.length == 0) {
                            z = true;
                        }
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AdsHook$hookSplashAds$8
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                        Object objectField = XposedHelpers.getObjectField(param.thisObject, "z");
                        List list = objectField instanceof List ? (List) objectField : null;
                        if (list != null) {
                            list.clear();
                        }
                        XposedHelpers.callMethod(param.thisObject, "w", new Object[0]);
                    }
                }
            });
        } catch (Throwable unused4) {
        }
    }

    private final void hookTabAdsAndLive(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.soft.blued.ui.home.HomeActivity");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AdsHook$hookTabAdsAndLive$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onResume"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AdsHook$hookTabAdsAndLive$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    View findViewById;
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                        Object obj = param.thisObject;
                        Intrinsics.checkNotNull(obj, "null cannot be cast to non-null type android.app.Activity");
                        Activity activity = (Activity) obj;
                        String[] strArr = {"layout_live", "nav_live", "bottom_nav_live", "live_badge_container", "tv_live", "iv_live"};
                        for (int i = 0; i < 6; i++) {
                            int identifier = activity.getResources().getIdentifier(strArr[i], "id", activity.getPackageName());
                            if (identifier != 0 && (findViewById = activity.findViewById(identifier)) != null) {
                                Intrinsics.checkNotNull(findViewById);
                                findViewById.setVisibility(8);
                                ViewGroup.LayoutParams layoutParams = findViewById.getLayoutParams();
                                if (layoutParams != null && layoutParams.width != 0) {
                                    layoutParams.width = 0;
                                    findViewById.setLayoutParams(layoutParams);
                                }
                            }
                        }
                    }
                }
            });
        } catch (Exception unused) {
        }
    }

    private final void hookNearbyLiveAds(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("androidx.fragment.app.Fragment");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AdsHook$hookNearbyLiveAds$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "onViewCreated") && findMethod.getParameterTypes().length == 2 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], View.class)) {
                        z = true;
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AdsHook$hookNearbyLiveAds$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    ConcurrentHashMap concurrentHashMap;
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                        Object obj = param.args[0];
                        final View view = obj instanceof View ? (View) obj : null;
                        if (view != null && (view instanceof ViewGroup)) {
                            concurrentHashMap = AdsHook.scannedViews;
                            if (concurrentHashMap.containsKey(Integer.valueOf(view.hashCode()))) {
                                return;
                            }
                            ((ViewGroup) view).getViewTreeObserver().addOnGlobalLayoutListener(new ViewTreeObserver.OnGlobalLayoutListener() { // from class: com.bood.hook.AdsHook$hookNearbyLiveAds$2.1
                                @Override // android.view.ViewTreeObserver.OnGlobalLayoutListener
                                public void onGlobalLayout() {
                                    ConcurrentHashMap concurrentHashMap2;
                                    try {
                                        ((ViewGroup) view).getViewTreeObserver().removeOnGlobalLayoutListener(this);
                                    } catch (Throwable unused) {
                                    }
                                    concurrentHashMap2 = AdsHook.scannedViews;
                                    concurrentHashMap2.put(Integer.valueOf(view.hashCode()), true);
                                    AdsHook.INSTANCE.scanAndCrushLiveRecommend((ViewGroup) view);
                                }
                            });
                        }
                    }
                }
            });
        } catch (Exception unused) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Removed duplicated region for block: B:21:0x005a A[Catch: Exception -> 0x00ec, TryCatch #0 {Exception -> 0x00ec, blocks: (B:2:0x0000, B:4:0x0008, B:6:0x0010, B:15:0x0030, B:19:0x0051, B:21:0x005a, B:23:0x0060, B:29:0x0080, B:31:0x0089, B:32:0x008f, B:34:0x0093, B:35:0x0097, B:37:0x00a7, B:39:0x00b4, B:41:0x00be, B:46:0x00c4, B:48:0x00cc, B:50:0x00d5, B:52:0x00d9, B:25:0x0079, B:62:0x003a, B:66:0x0045, B:70:0x00df, B:72:0x00e3), top: B:1:0x0000 }] */
    /* JADX WARN: Removed duplicated region for block: B:23:0x0060 A[Catch: Exception -> 0x00ec, TryCatch #0 {Exception -> 0x00ec, blocks: (B:2:0x0000, B:4:0x0008, B:6:0x0010, B:15:0x0030, B:19:0x0051, B:21:0x005a, B:23:0x0060, B:29:0x0080, B:31:0x0089, B:32:0x008f, B:34:0x0093, B:35:0x0097, B:37:0x00a7, B:39:0x00b4, B:41:0x00be, B:46:0x00c4, B:48:0x00cc, B:50:0x00d5, B:52:0x00d9, B:25:0x0079, B:62:0x003a, B:66:0x0045, B:70:0x00df, B:72:0x00e3), top: B:1:0x0000 }] */
    /* JADX WARN: Removed duplicated region for block: B:29:0x0080 A[Catch: Exception -> 0x00ec, TryCatch #0 {Exception -> 0x00ec, blocks: (B:2:0x0000, B:4:0x0008, B:6:0x0010, B:15:0x0030, B:19:0x0051, B:21:0x005a, B:23:0x0060, B:29:0x0080, B:31:0x0089, B:32:0x008f, B:34:0x0093, B:35:0x0097, B:37:0x00a7, B:39:0x00b4, B:41:0x00be, B:46:0x00c4, B:48:0x00cc, B:50:0x00d5, B:52:0x00d9, B:25:0x0079, B:62:0x003a, B:66:0x0045, B:70:0x00df, B:72:0x00e3), top: B:1:0x0000 }] */
    /* JADX WARN: Removed duplicated region for block: B:46:0x00c4 A[Catch: Exception -> 0x00ec, TryCatch #0 {Exception -> 0x00ec, blocks: (B:2:0x0000, B:4:0x0008, B:6:0x0010, B:15:0x0030, B:19:0x0051, B:21:0x005a, B:23:0x0060, B:29:0x0080, B:31:0x0089, B:32:0x008f, B:34:0x0093, B:35:0x0097, B:37:0x00a7, B:39:0x00b4, B:41:0x00be, B:46:0x00c4, B:48:0x00cc, B:50:0x00d5, B:52:0x00d9, B:25:0x0079, B:62:0x003a, B:66:0x0045, B:70:0x00df, B:72:0x00e3), top: B:1:0x0000 }] */
    /* JADX WARN: Removed duplicated region for block: B:57:0x00e8 A[ADDED_TO_REGION, SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:58:0x007d A[SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:60:0x005d  */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final void scanAndCrushLiveRecommend(android.view.ViewGroup r13) {
        /*
            Method dump skipped, instructions count: 237
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AdsHook.scanAndCrushLiveRecommend(android.view.ViewGroup):void");
    }

    private final void hookMineAds(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass(Config.TargetClasses.MINE_NEW_FRAGMENT);
            final Class<?> loadClass2 = lpparam.classLoader.loadClass(Config.TargetClasses.MINE_PAGE_MODEL);
            try {
                Intrinsics.checkNotNull(loadClass);
                HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AdsHook$hookMineAds$1
                    @Override // kotlin.jvm.functions.Function1
                    public final Boolean invoke(Method findMethod) {
                        Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                        boolean z = false;
                        if (Intrinsics.areEqual(findMethod.getName(), "onViewCreated") && findMethod.getParameterTypes().length == 2 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], View.class)) {
                            z = true;
                        }
                        return Boolean.valueOf(z);
                    }
                }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AdsHook$hookMineAds$2
                    @Override // kotlin.jvm.functions.Function1
                    public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                        invoke2(methodHookParam);
                        return Unit.INSTANCE;
                    }

                    /* renamed from: invoke, reason: avoid collision after fix types in other method */
                    public final void invoke2(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                            Object obj = param.args[0];
                            View view = obj instanceof View ? (View) obj : null;
                            if (view == null) {
                                return;
                            }
                            AdsHook.INSTANCE.hideMineViewsSafely(view);
                        }
                    }
                });
            } catch (Exception unused) {
            }
            try {
                Intrinsics.checkNotNull(loadClass);
                HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AdsHook$hookMineAds$3
                    @Override // kotlin.jvm.functions.Function1
                    public final Boolean invoke(Method findMethod) {
                        Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                        return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onResume"));
                    }
                }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AdsHook$hookMineAds$4
                    @Override // kotlin.jvm.functions.Function1
                    public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                        invoke2(methodHookParam);
                        return Unit.INSTANCE;
                    }

                    /* renamed from: invoke, reason: avoid collision after fix types in other method */
                    public final void invoke2(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        View view = null;
                        if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                            try {
                                Object callMethod = XposedHelpers.callMethod(param.thisObject, "getView", new Object[0]);
                                if (callMethod instanceof View) {
                                    view = (View) callMethod;
                                }
                            } catch (Exception unused2) {
                            }
                            if (view != null) {
                                AdsHook.INSTANCE.hideMineViewsSafely(view);
                            }
                        }
                    }
                });
            } catch (Exception unused2) {
            }
            Intrinsics.checkNotNull(loadClass);
            Method findMethod = MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AdsHook$hookMineAds$targetMethod$1
                /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                {
                    super(1);
                }

                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod2) {
                    Intrinsics.checkNotNullParameter(findMethod2, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod2.getName(), "a") && findMethod2.getParameterTypes().length == 1 && Intrinsics.areEqual(findMethod2.getParameterTypes()[0], loadClass2)) {
                        z = true;
                    }
                    return Boolean.valueOf(z);
                }
            });
            HookUtilsKt.hookBefore(findMethod, new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AdsHook$hookMineAds$5
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                        Object obj = param.args[0];
                        if (obj != null) {
                            String[] strArr = {"anchor", "banner", "emotions", "healthy", "healthy_ad", "healthy_banner", NotificationCompat.CATEGORY_SERVICE, "vip_broadcast"};
                            for (int i = 0; i < 8; i++) {
                                try {
                                    XposedHelpers.setObjectField(obj, strArr[i], (Object) null);
                                } catch (Exception unused3) {
                                }
                            }
                        }
                    }
                }
            });
            HookUtilsKt.hookAfter(findMethod, new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AdsHook$hookMineAds$6
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    View view = null;
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                        try {
                            Object callMethod = XposedHelpers.callMethod(param.thisObject, "getView", new Object[0]);
                            if (callMethod instanceof View) {
                                view = (View) callMethod;
                            }
                        } catch (Exception unused3) {
                        }
                        if (view != null) {
                            AdsHook.INSTANCE.hideMineViewsSafely(view);
                        }
                    }
                }
            });
        } catch (Exception unused3) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void hideMineViewsSafely(View fragmentView) {
        View findViewById;
        try {
            Context context = fragmentView.getContext();
            String[] strArr = {"ll_beans", "ll_live", "ll_yy", "ll_other"};
            for (int i = 0; i < 4; i++) {
                int identifier = context.getResources().getIdentifier(strArr[i], "id", context.getPackageName());
                if (identifier != 0 && (findViewById = fragmentView.findViewById(identifier)) != null) {
                    Intrinsics.checkNotNull(findViewById);
                    findViewById.setVisibility(8);
                    ViewGroup.LayoutParams layoutParams = findViewById.getLayoutParams();
                    if (layoutParams != null && layoutParams.height != 0) {
                        layoutParams.height = 0;
                        findViewById.setLayoutParams(layoutParams);
                    }
                }
            }
        } catch (Exception unused) {
        }
    }

    private final void hookVisitorAds(XC_LoadPackage.LoadPackageParam lpparam) {
        String[] strArr = {Config.TargetClasses.VISITOR_LIST_ADAPTER, Config.TargetClasses.VISITOR_LIST_RECYCLE_VIEW_ADAPTER};
        for (int i = 0; i < 2; i++) {
            final String str = strArr[i];
            try {
                Class<?> loadClass = lpparam.classLoader.loadClass(str);
                Intrinsics.checkNotNull(loadClass);
                XposedBridge.hookMethod(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AdsHook$hookVisitorAds$1$targetMethod$1
                    @Override // kotlin.jvm.functions.Function1
                    public final Boolean invoke(Method findMethod) {
                        Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                        boolean z = false;
                        if (Intrinsics.areEqual(findMethod.getName(), "a") && findMethod.getParameterTypes().length == 2 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], List.class) && Intrinsics.areEqual(findMethod.getParameterTypes()[1], Integer.TYPE)) {
                            z = true;
                        }
                        return Boolean.valueOf(z);
                    }
                }), new XC_MethodHook() { // from class: com.bood.hook.AdsHook$hookVisitorAds$1$1
                    protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                        ConcurrentHashMap concurrentHashMap;
                        ConcurrentHashMap concurrentHashMap2;
                        int isAdsField;
                        Intrinsics.checkNotNullParameter(param, "param");
                        try {
                            Object obj = param.args[0];
                            Intrinsics.checkNotNull(obj, "null cannot be cast to non-null type kotlin.collections.List<*>");
                            List list = (List) obj;
                            if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_remove_ads", null, 2, null)) {
                                concurrentHashMap2 = AdsHook.visitorFilteredList;
                                ConcurrentHashMap concurrentHashMap3 = concurrentHashMap2;
                                String str2 = str;
                                ArrayList arrayList = new ArrayList();
                                for (Object obj2 : list) {
                                    isAdsField = AdsHook.INSTANCE.getIsAdsField(obj2);
                                    boolean z = true;
                                    if (isAdsField == 1) {
                                        z = false;
                                    }
                                    if (z) {
                                        arrayList.add(obj2);
                                    }
                                }
                                concurrentHashMap3.put(str2, arrayList);
                                return;
                            }
                            concurrentHashMap = AdsHook.visitorFilteredList;
                            concurrentHashMap.put(str, list);
                        } catch (Throwable unused) {
                        }
                    }

                    protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                        ConcurrentHashMap concurrentHashMap;
                        Intrinsics.checkNotNullParameter(param, "param");
                        concurrentHashMap = AdsHook.visitorFilteredList;
                        List list = (List) concurrentHashMap.get(str);
                        if (list == null) {
                            return;
                        }
                        try {
                            if (Intrinsics.areEqual(str, Config.TargetClasses.VISITOR_LIST_ADAPTER)) {
                                XposedHelpers.setObjectField(param.thisObject, "j", list);
                            } else {
                                XposedHelpers.callMethod(param.thisObject, "setNewData", new Object[]{list});
                            }
                            XposedHelpers.callMethod(param.thisObject, "notifyDataSetChanged", new Object[0]);
                        } catch (Throwable unused) {
                        }
                    }
                });
            } catch (Exception unused) {
            }
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final int getIsAdsField(Object obj) {
        if (obj == null) {
            return 0;
        }
        try {
            for (Class<?> cls = obj.getClass(); cls != null; cls = cls.getSuperclass()) {
                try {
                    Field declaredField = cls.getDeclaredField("is_ads");
                    declaredField.setAccessible(true);
                    Object obj2 = declaredField.get(obj);
                    if (obj2 instanceof Integer) {
                        Intrinsics.checkNotNull(obj2);
                        return ((Number) obj2).intValue();
                    }
                    if (obj2 instanceof Number) {
                        return ((Number) obj2).intValue();
                    }
                    return 0;
                } catch (NoSuchFieldException unused) {
                }
            }
        } catch (Throwable unused2) {
        }
        return 0;
    }
}
