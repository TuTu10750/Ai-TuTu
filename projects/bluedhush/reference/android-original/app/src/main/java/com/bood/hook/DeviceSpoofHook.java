package com.bood.hook;

import android.util.Log;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import java.util.UUID;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;

/* compiled from: DeviceSpoofHook.kt */
@Metadata(d1 = {"\u0000\u0018\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0003\u001a\u00020\u00042\u0006\u0010\u0005\u001a\u00020\u0006H\u0016¨\u0006\u0007"}, d2 = {"Lcom/bood/hook/DeviceSpoofHook;", "Lcom/bood/hook/BaseHook;", "()V", "init", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class DeviceSpoofHook implements BaseHook {
    public static final DeviceSpoofHook INSTANCE = new DeviceSpoofHook();

    private DeviceSpoofHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.ishumei.smantifraud.SmAntiFraud");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.DeviceSpoofHook$init$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "getDeviceId"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.DeviceSpoofHook$init$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_device_empty", null, 2, null)) {
                        param.setResult("");
                        Log.d("BluedHook", "🛡️ 数美 DeviceId -> 已强制置空");
                        return;
                    }
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_device_fake", null, 2, null)) {
                        Object result = param.getResult();
                        String str = result instanceof String ? (String) result : null;
                        String str2 = str;
                        if ((str2 == null || str2.length() == 0) || str.length() <= 10) {
                            return;
                        }
                        String uuid = UUID.randomUUID().toString();
                        Intrinsics.checkNotNullExpressionValue(uuid, "toString(...)");
                        String take = StringsKt.take(StringsKt.replace$default(uuid, "-", "", false, 4, (Object) null), 8);
                        String substring = str.substring(0, str.length() - 8);
                        Intrinsics.checkNotNullExpressionValue(substring, "substring(...)");
                        String str3 = substring + take;
                        param.setResult(str3);
                        Log.d("BluedHook", "🎭 数美 DeviceId -> 成功伪装: " + str3);
                    }
                }
            });
        } catch (Throwable unused) {
        }
        try {
            Class<?> loadClass2 = lpparam.classLoader.loadClass("com.blued.android.module.device_identity.library.BluedDeviceIdentity");
            Intrinsics.checkNotNull(loadClass2);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.DeviceSpoofHook$init$3
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "k")) {
                        Class<?>[] parameterTypes = findMethod.getParameterTypes();
                        Intrinsics.checkNotNullExpressionValue(parameterTypes, "getParameterTypes(...)");
                        if (parameterTypes.length == 0) {
                            z = true;
                        }
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.DeviceSpoofHook$init$4
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_device_empty", null, 2, null)) {
                        param.setResult("");
                        Log.d("BluedHook", "🛡️ SM_OAID -> 已强制置空");
                        return;
                    }
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_device_fake", null, 2, null)) {
                        Object result = param.getResult();
                        String str = result instanceof String ? (String) result : null;
                        String str2 = str;
                        if (!(str2 == null || str2.length() == 0) && str.length() > 8) {
                            String uuid = UUID.randomUUID().toString();
                            Intrinsics.checkNotNullExpressionValue(uuid, "toString(...)");
                            String take = StringsKt.take(StringsKt.replace$default(uuid, "-", "", false, 4, (Object) null), 6);
                            String substring = str.substring(0, str.length() - 6);
                            Intrinsics.checkNotNullExpressionValue(substring, "substring(...)");
                            String str3 = substring + take;
                            param.setResult(str3);
                            Log.d("BluedHook", "🎭 SM_OAID -> 成功伪装: " + str3);
                            return;
                        }
                        String uuid2 = UUID.randomUUID().toString();
                        Intrinsics.checkNotNullExpressionValue(uuid2, "toString(...)");
                        param.setResult(StringsKt.take(StringsKt.replace$default(uuid2, "-", "", false, 4, (Object) null), 16) + "0000000000000000");
                    }
                }
            });
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.DeviceSpoofHook$init$5
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "a") && findMethod.getParameterTypes().length == 2 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], String.class) && Intrinsics.areEqual(findMethod.getParameterTypes()[1], String.class)) {
                        z = true;
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.DeviceSpoofHook$init$6
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_device_intercept", null, 2, null)) {
                        param.setResult((Object) null);
                        Log.d("BluedHook", "⛔ 已强行阻断设备码上传！拦截类型: " + param.args[0] + ", ID: " + param.args[1]);
                    }
                }
            });
        } catch (Throwable unused2) {
        }
    }
}
