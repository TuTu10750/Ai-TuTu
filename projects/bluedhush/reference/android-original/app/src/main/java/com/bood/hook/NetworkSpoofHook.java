package com.bood.hook;

import androidx.constraintlayout.widget.ConstraintLayout;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.Regex;
import kotlin.text.StringsKt;

/* compiled from: NetworkSpoofHook.kt */
@Metadata(d1 = {"\u0000,\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0000\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u000b\n\u0002\b\u0002\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0003\u001a\u00020\u00042\u0006\u0010\u0005\u001a\u00020\u0006H\u0002J\u0010\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0016J\u0010\u0010\u000b\u001a\u00020\f2\u0006\u0010\r\u001a\u00020\u0004H\u0002¨\u0006\u000e"}, d2 = {"Lcom/bood/hook/NetworkSpoofHook;", "Lcom/bood/hook/BaseHook;", "()V", "getRequestUrl", "", "builder", "", "init", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "shouldSpoofUrl", "", "url", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class NetworkSpoofHook implements BaseHook {
    public static final NetworkSpoofHook INSTANCE = new NetworkSpoofHook();

    private NetworkSpoofHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("okhttp3.Request$Builder");
            final NetworkSpoofHook$init$hookLogic$1 networkSpoofHook$init$hookLogic$1 = new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.NetworkSpoofHook$init$hookLogic$1
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    String requestUrl;
                    boolean shouldSpoofUrl;
                    Intrinsics.checkNotNullParameter(param, "param");
                    Object obj = param.args[0];
                    String str = obj instanceof String ? (String) obj : null;
                    Object obj2 = param.args[1];
                    String str2 = obj2 instanceof String ? (String) obj2 : null;
                    if (str == null || str2 == null) {
                        return;
                    }
                    if (StringsKt.equals(str, "User-Agent", true) || StringsKt.equals(str, "ua", true)) {
                        String str3 = str2;
                        if (StringsKt.contains$default((CharSequence) str3, (CharSequence) "app/1", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) str3, (CharSequence) "app/7", false, 2, (Object) null)) {
                            NetworkSpoofHook networkSpoofHook = NetworkSpoofHook.INSTANCE;
                            Object thisObject = param.thisObject;
                            Intrinsics.checkNotNullExpressionValue(thisObject, "thisObject");
                            requestUrl = networkSpoofHook.getRequestUrl(thisObject);
                            shouldSpoofUrl = NetworkSpoofHook.INSTANCE.shouldSpoofUrl(requestUrl);
                            if (shouldSpoofUrl) {
                                param.args[1] = new Regex("app/[17]").replace(str3, "app/0");
                            }
                        }
                    }
                }
            };
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.NetworkSpoofHook$init$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "header") && findMethod.getParameterTypes().length == 2);
                }
            }), (Function1<? super XC_MethodHook.MethodHookParam, Unit>) new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.NetworkSpoofHook$init$2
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
                public final void invoke2(XC_MethodHook.MethodHookParam it) {
                    Intrinsics.checkNotNullParameter(it, "it");
                    networkSpoofHook$init$hookLogic$1.invoke(it);
                }
            });
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.NetworkSpoofHook$init$3
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "addHeader") && findMethod.getParameterTypes().length == 2);
                }
            }), (Function1<? super XC_MethodHook.MethodHookParam, Unit>) new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.NetworkSpoofHook$init$4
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
                public final void invoke2(XC_MethodHook.MethodHookParam it) {
                    Intrinsics.checkNotNullParameter(it, "it");
                    networkSpoofHook$init$hookLogic$1.invoke(it);
                }
            });
        } catch (Throwable unused) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final String getRequestUrl(Object builder) {
        try {
            Field declaredField = builder.getClass().getDeclaredField("url");
            declaredField.setAccessible(true);
            Object obj = declaredField.get(builder);
            if (obj == null) {
                return "";
            }
            String obj2 = obj.toString();
            return obj2 == null ? "" : obj2;
        } catch (Throwable unused) {
            return "";
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final boolean shouldSpoofUrl(String url) {
        String str = url;
        if ((str.length() == 0) || StringsKt.contains$default((CharSequence) str, (CharSequence) "llhook_supplement=1", false, 2, (Object) null)) {
            return false;
        }
        if (new Regex("/users/\\d+(?:\\?|$)").containsMatchIn(str) && StringsKt.contains$default((CharSequence) str, (CharSequence) "is_call=", false, 2, (Object) null)) {
            return false;
        }
        return StringsKt.contains$default((CharSequence) str, (CharSequence) "/users/", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) str, (CharSequence) "/users?", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) str, (CharSequence) "/users/nearby", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) str, (CharSequence) "/users/recommend", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) str, (CharSequence) "/users/tags", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) str, (CharSequence) "/users/new_face", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) str, (CharSequence) "/feed", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) str, (CharSequence) "/photo", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) str, (CharSequence) "/album", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) str, (CharSequence) "/profile", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) str, (CharSequence) "/live", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) str, (CharSequence) "/group", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) str, (CharSequence) "/explore", false, 2, (Object) null);
    }
}
