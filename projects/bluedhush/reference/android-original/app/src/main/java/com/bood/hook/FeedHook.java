package com.bood.hook;

import androidx.constraintlayout.widget.ConstraintLayout;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.util.concurrent.ConcurrentHashMap;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: FeedHook.kt */
@Metadata(d1 = {"\u0000&\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\u0010\u000e\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0016R\u001c\u0010\u0003\u001a\u0010\u0012\u0004\u0012\u00020\u0005\u0012\u0006\u0012\u0004\u0018\u00010\u00060\u0004X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006\u000b"}, d2 = {"Lcom/bood/hook/FeedHook;", "Lcom/bood/hook/BaseHook;", "()V", "fieldCache", "Ljava/util/concurrent/ConcurrentHashMap;", "", "Ljava/lang/reflect/Field;", "init", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class FeedHook implements BaseHook {
    public static final FeedHook INSTANCE = new FeedHook();
    private static final ConcurrentHashMap<String, Field> fieldCache = new ConcurrentHashMap<>();

    private FeedHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.chad.library.adapter.base.BaseQuickAdapter");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.FeedHook$init$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onBindViewHolder") && findMethod.getParameterTypes().length == 2);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.FeedHook$init$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    ConcurrentHashMap concurrentHashMap;
                    ConcurrentHashMap concurrentHashMap2;
                    Field field;
                    ConcurrentHashMap concurrentHashMap3;
                    Field field2;
                    Intrinsics.checkNotNullParameter(param, "param");
                    try {
                        Object obj = param.thisObject;
                        Object obj2 = param.args[1];
                        Intrinsics.checkNotNull(obj2, "null cannot be cast to non-null type kotlin.Int");
                        Object callMethod = XposedHelpers.callMethod(obj, "getItem", new Object[]{Integer.valueOf(((Integer) obj2).intValue())});
                        if (callMethod == null) {
                            return;
                        }
                        Class<?> cls = callMethod.getClass();
                        String name = cls.getName();
                        Field field3 = null;
                        try {
                            concurrentHashMap3 = FeedHook.fieldCache;
                            ConcurrentHashMap concurrentHashMap4 = concurrentHashMap3;
                            String str = name + "_hideDist";
                            Object obj3 = concurrentHashMap4.get(str);
                            Object obj4 = obj3;
                            if (obj3 == null) {
                                try {
                                    Field declaredField = cls.getDeclaredField("is_hide_distance");
                                    declaredField.setAccessible(true);
                                    field2 = declaredField;
                                } catch (Throwable unused) {
                                    field2 = null;
                                }
                                Object putIfAbsent = concurrentHashMap4.putIfAbsent(str, field2);
                                obj4 = putIfAbsent == null ? field2 : putIfAbsent;
                            }
                            Field field4 = (Field) obj4;
                            if (field4 != null && field4.getInt(callMethod) == 1) {
                                field4.setInt(callMethod, 0);
                            }
                        } catch (Throwable unused2) {
                        }
                        try {
                            concurrentHashMap2 = FeedHook.fieldCache;
                            ConcurrentHashMap concurrentHashMap5 = concurrentHashMap2;
                            String str2 = name + "_hideTime";
                            Object obj5 = concurrentHashMap5.get(str2);
                            Object obj6 = obj5;
                            if (obj5 == null) {
                                try {
                                    Field declaredField2 = cls.getDeclaredField("is_hide_last_operate");
                                    declaredField2.setAccessible(true);
                                    field = declaredField2;
                                } catch (Throwable unused3) {
                                    field = null;
                                }
                                Object putIfAbsent2 = concurrentHashMap5.putIfAbsent(str2, field);
                                obj6 = putIfAbsent2 == null ? field : putIfAbsent2;
                            }
                            Field field5 = (Field) obj6;
                            if (field5 != null && field5.getInt(callMethod) == 1) {
                                field5.setInt(callMethod, 0);
                            }
                        } catch (Throwable unused4) {
                        }
                        concurrentHashMap = FeedHook.fieldCache;
                        ConcurrentHashMap concurrentHashMap6 = concurrentHashMap;
                        String str3 = name + "_isAds";
                        Object obj7 = concurrentHashMap6.get(str3);
                        if (obj7 == null) {
                            try {
                                Field declaredField3 = cls.getDeclaredField("is_ads");
                                declaredField3.setAccessible(true);
                                field3 = declaredField3;
                            } catch (Throwable unused5) {
                            }
                            Object putIfAbsent3 = concurrentHashMap6.putIfAbsent(str3, field3);
                            obj7 = putIfAbsent3 == null ? field3 : putIfAbsent3;
                        }
                        Field field6 = (Field) obj7;
                        if (field6 == null || field6.getInt(callMethod) != 1) {
                            return;
                        }
                        field6.setInt(callMethod, 0);
                    } catch (Throwable unused6) {
                    }
                }
            });
        } catch (Throwable th) {
            th.printStackTrace();
        }
    }
}
