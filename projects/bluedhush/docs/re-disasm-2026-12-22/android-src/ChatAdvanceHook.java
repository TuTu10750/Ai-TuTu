package com.bood.hook;

import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.Config;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XC_MethodReplacement;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import java.util.ArrayList;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;

/* compiled from: ChatAdvanceHook.kt */
@Metadata(d1 = {"\u0000\u001a\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0003\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0003\u001a\u00020\u00042\u0006\u0010\u0005\u001a\u00020\u0006H\u0002J\u0010\u0010\u0007\u001a\u00020\u00042\u0006\u0010\u0005\u001a\u00020\u0006H\u0002J\u0010\u0010\b\u001a\u00020\u00042\u0006\u0010\u0005\u001a\u00020\u0006H\u0016¨\u0006\t"}, d2 = {"Lcom/bood/hook/ChatAdvanceHook;", "Lcom/bood/hook/BaseHook;", "()V", "hookReadReceipt", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "hookScreenshotProtection", "init", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: classes.dex */
public final class ChatAdvanceHook implements BaseHook {
    public static final ChatAdvanceHook INSTANCE = new ChatAdvanceHook();

    private ChatAdvanceHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        hookReadReceipt(lpparam);
        hookScreenshotProtection(lpparam);
    }

    private final void hookReadReceipt(XC_LoadPackage.LoadPackageParam lpparam) {
        final Class<?> cls;
        String[] strArr = {"com.blued.android.module.im.biz.receipt.ReceiptRead", "com.blued.android.module.p235im.biz.receipt.ReceiptRead"};
        int i = 0;
        while (true) {
            if (i >= 2) {
                cls = null;
                break;
            }
            try {
                cls = lpparam.classLoader.loadClass(strArr[i]);
            } catch (Throwable unused) {
                cls = null;
            }
            if (cls != null) {
                break;
            } else {
                i++;
            }
        }
        if (cls == null) {
            XposedBridge.log("llhook-ChatAdvance: 未找到 ReceiptRead 类，悄悄查看 hook 失败");
            return;
        }
        XposedBridge.log("llhook-ChatAdvance: ReceiptRead = " + cls.getName());
        Class<? super Object> superclass = cls.getSuperclass();
        if (superclass != null) {
            String name = superclass.getName();
            Intrinsics.checkNotNullExpressionValue(name, "getName(...)");
            if (StringsKt.contains$default((CharSequence) name, (CharSequence) "GrpcUnaryCall", false, 2, (Object) null)) {
                XposedBridge.log("llhook-ChatAdvance: GrpcUnaryCall = " + superclass.getName());
                Method[] declaredMethods = superclass.getDeclaredMethods();
                Intrinsics.checkNotNullExpressionValue(declaredMethods, "getDeclaredMethods(...)");
                Method[] methodArr = declaredMethods;
                ArrayList arrayList = new ArrayList();
                int length = methodArr.length;
                int i2 = 0;
                while (true) {
                    if (i2 >= length) {
                        break;
                    }
                    Method method = methodArr[i2];
                    Class<?>[] parameterTypes = method.getParameterTypes();
                    if (parameterTypes.length == 2 && Intrinsics.areEqual(parameterTypes[0].getName(), "com.google.protobuf.GeneratedMessageV3") && parameterTypes[1].isInterface()) {
                        arrayList.add(method);
                    }
                    i2++;
                }
                ArrayList<Method> arrayList2 = arrayList;
                if (arrayList2.isEmpty()) {
                    XposedBridge.log("llhook-ChatAdvance: 在 GrpcUnaryCall 中未找到 send 方法");
                    return;
                }
                for (Method method2 : arrayList2) {
                    try {
                        XposedBridge.hookMethod(method2, new XC_MethodReplacement() { // from class: com.bood.hook.ChatAdvanceHook$hookReadReceipt$1
                            protected Object replaceHookedMethod(XC_MethodHook.MethodHookParam param) {
                                Intrinsics.checkNotNullParameter(param, "param");
                                Object obj = param.thisObject;
                                if (obj == null) {
                                    return null;
                                }
                                if (cls.isInstance(obj) && Config.isFeatureEnabled$default(Config.INSTANCE, "switch_read_receipt", null, 2, null)) {
                                    return null;
                                }
                                return XposedBridge.invokeOriginalMethod(param.method, param.thisObject, param.args);
                            }
                        });
                        XposedBridge.log("llhook-ChatAdvance: 已 hook " + superclass.getName() + "." + method2.getName() + "(GeneratedMessageV3, " + method2.getParameterTypes()[1].getName() + ")");
                    } catch (Throwable th) {
                        XposedBridge.log("llhook-ChatAdvance: hook GrpcUnaryCall." + method2.getName() + " 失败: " + th.getMessage());
                    }
                }
                return;
            }
        }
        XposedBridge.log("llhook-ChatAdvance: 找不到 GrpcUnaryCall 父类，superclass=" + (superclass != null ? superclass.getName() : null));
    }

    private final void hookScreenshotProtection(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass(Config.TargetClasses.MSG_CHATTING_FRAGMENT);
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.ChatAdvanceHook$hookScreenshotProtection$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "c") && findMethod.getParameterTypes().length == 1 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], Boolean.TYPE)) {
                        z = true;
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.ChatAdvanceHook$hookScreenshotProtection$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_screenshot", null, 2, null)) {
                        Object obj = param.args[0];
                        Boolean bool = obj instanceof Boolean ? (Boolean) obj : null;
                        if (bool == null || !bool.booleanValue()) {
                            return;
                        }
                        param.args[0] = false;
                    }
                }
            });
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
}
