package com.bood.hook;

import android.app.AndroidAppHelper;
import android.app.Application;
import android.location.Location;
import android.net.wifi.WifiInfo;
import android.net.wifi.WifiManager;
import android.telephony.TelephonyManager;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Constructor;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.Locale;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.collections.CollectionsKt;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;

/* compiled from: VirtualLocationHook.kt */
@Metadata(d1 = {"\u0000\u0018\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0003\u001a\u00020\u00042\u0006\u0010\u0005\u001a\u00020\u0006H\u0016¨\u0006\u0007"}, d2 = {"Lcom/bood/hook/VirtualLocationHook;", "Lcom/bood/hook/BaseHook;", "()V", "init", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class VirtualLocationHook implements BaseHook {
    public static final VirtualLocationHook INSTANCE = new VirtualLocationHook();

    private VirtualLocationHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        final VirtualLocationHook$init$polluteLocation$1 virtualLocationHook$init$polluteLocation$1 = new Function1<Object, Unit>() { // from class: com.bood.hook.VirtualLocationHook$init$polluteLocation$1
            @Override // kotlin.jvm.functions.Function1
            public /* bridge */ /* synthetic */ Unit invoke(Object obj) {
                invoke2(obj);
                return Unit.INSTANCE;
            }

            /* renamed from: invoke, reason: avoid collision after fix types in other method */
            public final void invoke2(Object obj) {
                boolean z;
                Intrinsics.checkNotNullParameter(obj, "obj");
                try {
                    Application currentApplication = AndroidAppHelper.currentApplication();
                    if (currentApplication == null || !Config.INSTANCE.isFeatureEnabled("switch_virtual_location", currentApplication)) {
                        return;
                    }
                    double customLat = Config.INSTANCE.getCustomLat(currentApplication);
                    double customLng = Config.INSTANCE.getCustomLng(currentApplication);
                    boolean z2 = true;
                    try {
                        obj.getClass().getMethod("setLatitude", Double.TYPE).invoke(obj, Double.valueOf(customLat));
                    } catch (Exception unused) {
                    }
                    try {
                        obj.getClass().getMethod("setLongitude", Double.TYPE).invoke(obj, Double.valueOf(customLng));
                    } catch (Exception unused2) {
                    }
                    Class<?> cls = obj.getClass();
                    while (cls != null) {
                        if (Intrinsics.areEqual(cls, Object.class)) {
                            return;
                        }
                        Field[] declaredFields = cls.getDeclaredFields();
                        Intrinsics.checkNotNullExpressionValue(declaredFields, "getDeclaredFields(...)");
                        int length = declaredFields.length;
                        int i = 0;
                        while (i < length) {
                            Field field = declaredFields[i];
                            String name = field.getName();
                            Intrinsics.checkNotNullExpressionValue(name, "getName(...)");
                            String lowerCase = name.toLowerCase(Locale.ROOT);
                            Intrinsics.checkNotNullExpressionValue(lowerCase, "toLowerCase(...)");
                            Field[] fieldArr = declaredFields;
                            if ((StringsKt.contains$default((CharSequence) lowerCase, (CharSequence) "lat", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) lowerCase, (CharSequence) "lng", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) lowerCase, (CharSequence) "lon", false, 2, (Object) null)) && (Intrinsics.areEqual(field.getType(), Double.TYPE) || Intrinsics.areEqual(field.getType(), Double.TYPE))) {
                                z = true;
                                try {
                                    field.setAccessible(true);
                                    if (StringsKt.contains$default((CharSequence) lowerCase, (CharSequence) "lat", false, 2, (Object) null)) {
                                        field.set(obj, Double.valueOf(customLat));
                                    } else {
                                        field.set(obj, Double.valueOf(customLng));
                                    }
                                } catch (Exception unused3) {
                                }
                            } else {
                                z = true;
                            }
                            i++;
                            z2 = z;
                            declaredFields = fieldArr;
                        }
                        boolean z3 = z2;
                        cls = cls.getSuperclass();
                        z2 = z3;
                    }
                } catch (Exception unused4) {
                }
            }
        };
        try {
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(WifiManager.class, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.VirtualLocationHook$init$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "getScanResults"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VirtualLocationHook$init$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    Application currentApplication = AndroidAppHelper.currentApplication();
                    if (currentApplication == null || !Config.INSTANCE.isFeatureEnabled("switch_virtual_location", currentApplication)) {
                        return;
                    }
                    param.setResult(new ArrayList());
                }
            });
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(WifiInfo.class, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.VirtualLocationHook$init$3
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "getBSSID"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VirtualLocationHook$init$4
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    Application currentApplication = AndroidAppHelper.currentApplication();
                    if (currentApplication == null || !Config.INSTANCE.isFeatureEnabled("switch_virtual_location", currentApplication)) {
                        return;
                    }
                    param.setResult("00:00:00:00:00:00");
                }
            });
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(WifiInfo.class, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.VirtualLocationHook$init$5
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "getMacAddress"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VirtualLocationHook$init$6
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    Application currentApplication = AndroidAppHelper.currentApplication();
                    if (currentApplication == null || !Config.INSTANCE.isFeatureEnabled("switch_virtual_location", currentApplication)) {
                        return;
                    }
                    param.setResult("00:00:00:00:00:00");
                }
            });
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(TelephonyManager.class, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.VirtualLocationHook$init$7
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "getAllCellInfo"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VirtualLocationHook$init$8
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    Application currentApplication = AndroidAppHelper.currentApplication();
                    if (currentApplication == null || !Config.INSTANCE.isFeatureEnabled("switch_virtual_location", currentApplication)) {
                        return;
                    }
                    param.setResult(new ArrayList());
                }
            });
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(TelephonyManager.class, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.VirtualLocationHook$init$9
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "getCellLocation"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VirtualLocationHook$init$10
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    Application currentApplication = AndroidAppHelper.currentApplication();
                    if (currentApplication == null || !Config.INSTANCE.isFeatureEnabled("switch_virtual_location", currentApplication)) {
                        return;
                    }
                    param.setResult((Object) null);
                }
            });
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(TelephonyManager.class, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.VirtualLocationHook$init$11
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "getNeighboringCellInfo"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VirtualLocationHook$init$12
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    Application currentApplication = AndroidAppHelper.currentApplication();
                    if (currentApplication == null || !Config.INSTANCE.isFeatureEnabled("switch_virtual_location", currentApplication)) {
                        return;
                    }
                    param.setResult(new ArrayList());
                }
            });
        } catch (Exception unused) {
        }
        try {
            Constructor<?>[] constructors = Location.class.getConstructors();
            Intrinsics.checkNotNullExpressionValue(constructors, "getConstructors(...)");
            for (Constructor<?> constructor : constructors) {
                XposedBridge.hookMethod(constructor, new XC_MethodHook() { // from class: com.bood.hook.VirtualLocationHook$init$13
                    protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        Function1<Object, Unit> function1 = virtualLocationHook$init$polluteLocation$1;
                        Object thisObject = param.thisObject;
                        Intrinsics.checkNotNullExpressionValue(thisObject, "thisObject");
                        function1.invoke(thisObject);
                    }
                });
            }
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(Location.class, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.VirtualLocationHook$init$14
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "getLatitude"));
                }
            }), (Function1<? super XC_MethodHook.MethodHookParam, Unit>) new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VirtualLocationHook$init$15
                /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                {
                    super(1);
                }

                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    Application currentApplication = AndroidAppHelper.currentApplication();
                    if (currentApplication != null) {
                        Application application = currentApplication;
                        if (Config.INSTANCE.isFeatureEnabled("switch_virtual_location", application)) {
                            param.setResult(Double.valueOf(Config.INSTANCE.getCustomLat(application)));
                            Function1<Object, Unit> function1 = virtualLocationHook$init$polluteLocation$1;
                            Object thisObject = param.thisObject;
                            Intrinsics.checkNotNullExpressionValue(thisObject, "thisObject");
                            function1.invoke(thisObject);
                        }
                    }
                }
            });
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(Location.class, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.VirtualLocationHook$init$16
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "getLongitude"));
                }
            }), (Function1<? super XC_MethodHook.MethodHookParam, Unit>) new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VirtualLocationHook$init$17
                /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                {
                    super(1);
                }

                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    Application currentApplication = AndroidAppHelper.currentApplication();
                    if (currentApplication != null) {
                        Application application = currentApplication;
                        if (Config.INSTANCE.isFeatureEnabled("switch_virtual_location", application)) {
                            param.setResult(Double.valueOf(Config.INSTANCE.getCustomLng(application)));
                            Function1<Object, Unit> function1 = virtualLocationHook$init$polluteLocation$1;
                            Object thisObject = param.thisObject;
                            Intrinsics.checkNotNullExpressionValue(thisObject, "thisObject");
                            function1.invoke(thisObject);
                        }
                    }
                }
            });
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(Location.class, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.VirtualLocationHook$init$18
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "set"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VirtualLocationHook$init$19
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    Application currentApplication = AndroidAppHelper.currentApplication();
                    if (currentApplication != null) {
                        Application application = currentApplication;
                        if (Config.INSTANCE.isFeatureEnabled("switch_virtual_location", application)) {
                            Object obj = param.args[0];
                            Intrinsics.checkNotNull(obj, "null cannot be cast to non-null type android.location.Location");
                            Location location = (Location) obj;
                            location.setLatitude(Config.INSTANCE.getCustomLat(application));
                            location.setLongitude(Config.INSTANCE.getCustomLng(application));
                        }
                    }
                }
            });
        } catch (Exception unused2) {
        }
        Iterator it = CollectionsKt.listOf((Object[]) new String[]{"com.amap.api.location.AMapLocation", "com.tencent.map.geolocation.TencentLocation", "com.baidu.location.BDLocation"}).iterator();
        while (it.hasNext()) {
            try {
                Class<?> loadClass = lpparam.classLoader.loadClass((String) it.next());
                Constructor<?>[] constructors2 = loadClass.getConstructors();
                Intrinsics.checkNotNullExpressionValue(constructors2, "getConstructors(...)");
                for (Constructor<?> constructor2 : constructors2) {
                    XposedBridge.hookMethod(constructor2, new XC_MethodHook() { // from class: com.bood.hook.VirtualLocationHook$init$20
                        protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                            Intrinsics.checkNotNullParameter(param, "param");
                            Function1<Object, Unit> function1 = virtualLocationHook$init$polluteLocation$1;
                            Object thisObject = param.thisObject;
                            Intrinsics.checkNotNullExpressionValue(thisObject, "thisObject");
                            function1.invoke(thisObject);
                        }
                    });
                }
                Intrinsics.checkNotNull(loadClass);
                HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.VirtualLocationHook$init$21
                    @Override // kotlin.jvm.functions.Function1
                    public final Boolean invoke(Method findMethod) {
                        Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                        return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "getLatitude"));
                    }
                }), (Function1<? super XC_MethodHook.MethodHookParam, Unit>) new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VirtualLocationHook$init$22
                    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                    {
                        super(1);
                    }

                    @Override // kotlin.jvm.functions.Function1
                    public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                        invoke2(methodHookParam);
                        return Unit.INSTANCE;
                    }

                    /* renamed from: invoke, reason: avoid collision after fix types in other method */
                    public final void invoke2(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        Application currentApplication = AndroidAppHelper.currentApplication();
                        if (currentApplication != null) {
                            Application application = currentApplication;
                            if (Config.INSTANCE.isFeatureEnabled("switch_virtual_location", application)) {
                                param.setResult(Double.valueOf(Config.INSTANCE.getCustomLat(application)));
                                Function1<Object, Unit> function1 = virtualLocationHook$init$polluteLocation$1;
                                Object thisObject = param.thisObject;
                                Intrinsics.checkNotNullExpressionValue(thisObject, "thisObject");
                                function1.invoke(thisObject);
                            }
                        }
                    }
                });
                HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.VirtualLocationHook$init$23
                    @Override // kotlin.jvm.functions.Function1
                    public final Boolean invoke(Method findMethod) {
                        Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                        return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "getLongitude"));
                    }
                }), (Function1<? super XC_MethodHook.MethodHookParam, Unit>) new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VirtualLocationHook$init$24
                    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                    {
                        super(1);
                    }

                    @Override // kotlin.jvm.functions.Function1
                    public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                        invoke2(methodHookParam);
                        return Unit.INSTANCE;
                    }

                    /* renamed from: invoke, reason: avoid collision after fix types in other method */
                    public final void invoke2(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        Application currentApplication = AndroidAppHelper.currentApplication();
                        if (currentApplication != null) {
                            Application application = currentApplication;
                            if (Config.INSTANCE.isFeatureEnabled("switch_virtual_location", application)) {
                                param.setResult(Double.valueOf(Config.INSTANCE.getCustomLng(application)));
                                Function1<Object, Unit> function1 = virtualLocationHook$init$polluteLocation$1;
                                Object thisObject = param.thisObject;
                                Intrinsics.checkNotNullExpressionValue(thisObject, "thisObject");
                                function1.invoke(thisObject);
                            }
                        }
                    }
                });
            } catch (Exception unused3) {
            }
        }
    }
}
