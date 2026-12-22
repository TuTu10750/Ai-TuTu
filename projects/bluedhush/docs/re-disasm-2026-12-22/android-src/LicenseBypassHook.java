package com.bood.hook;

import android.util.Log;
import android.view.View;
import android.widget.TextView;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import java.util.ArrayList;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;

/* compiled from: LicenseBypassHook.kt */
@Metadata(d1 = {"\u0000\u0018\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0003\u001a\u00020\u00042\u0006\u0010\u0005\u001a\u00020\u0006H\u0016¨\u0006\u0007"}, d2 = {"Lcom/bood/hook/LicenseBypassHook;", "Lcom/bood/hook/BaseHook;", "()V", "init", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: classes.dex */
public final class LicenseBypassHook implements BaseHook {
    public static final LicenseBypassHook INSTANCE = new LicenseBypassHook();

    private LicenseBypassHook() {
    }

    /* JADX WARN: Removed duplicated region for block: B:12:0x0048 A[Catch: all -> 0x0070, TryCatch #1 {all -> 0x0070, blocks: (B:3:0x0009, B:5:0x0025, B:7:0x0036, B:12:0x0048, B:14:0x004b, B:18:0x004e, B:19:0x0056, B:21:0x005c), top: B:2:0x0009 }] */
    /* JADX WARN: Removed duplicated region for block: B:15:0x004b A[SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:32:0x00b8 A[Catch: all -> 0x00e0, TryCatch #0 {all -> 0x00e0, blocks: (B:23:0x0079, B:25:0x0095, B:27:0x00a6, B:32:0x00b8, B:34:0x00bb, B:38:0x00be, B:39:0x00c6, B:41:0x00cc), top: B:22:0x0079 }] */
    /* JADX WARN: Removed duplicated region for block: B:35:0x00bb A[SYNTHETIC] */
    @Override // com.bood.hook.BaseHook
    /*
        Code decompiled incorrectly, please refer to instructions dump.
    */
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        boolean z;
        boolean z2;
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            Method[] declaredMethods = lpparam.classLoader.loadClass("com.blued.android.module.external_sense_library.utils.STLicenseUtils").getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods, "getDeclaredMethods(...)");
            ArrayList<Method> arrayList = new ArrayList();
            for (Method method : declaredMethods) {
                Method method2 = method;
                if (!Intrinsics.areEqual(method2.getReturnType(), Boolean.TYPE) && !Intrinsics.areEqual(method2.getReturnType(), Boolean.TYPE)) {
                    z2 = false;
                    if (!z2) {
                        arrayList.add(method);
                    }
                }
                z2 = true;
                if (!z2) {
                }
            }
            for (final Method method3 : arrayList) {
                Intrinsics.checkNotNull(method3);
                HookUtilsKt.hookBefore(method3, (Function1<? super XC_MethodHook.MethodHookParam, Unit>) new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.LicenseBypassHook$init$2$1
                    /* JADX INFO: Access modifiers changed from: package-private */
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
                        param.setResult(true);
                        Log.d("BluedHook", "🔥 成功绕过商汤 SDK 签名/License 校验: " + method3.getName());
                    }
                });
            }
        } catch (Throwable th) {
            Log.e("BluedHook", "商汤 License 绕过失败", th);
        }
        try {
            Method[] declaredMethods2 = lpparam.classLoader.loadClass("com.qiniu.pili.droid.shortvideo.PLShortVideoEnv").getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods2, "getDeclaredMethods(...)");
            ArrayList<Method> arrayList2 = new ArrayList();
            for (Method method4 : declaredMethods2) {
                Method method5 = method4;
                if (!Intrinsics.areEqual(method5.getReturnType(), Boolean.TYPE) && !Intrinsics.areEqual(method5.getReturnType(), Boolean.TYPE)) {
                    z = false;
                    if (!z) {
                        arrayList2.add(method4);
                    }
                }
                z = true;
                if (!z) {
                }
            }
            for (final Method method6 : arrayList2) {
                Intrinsics.checkNotNull(method6);
                HookUtilsKt.hookBefore(method6, (Function1<? super XC_MethodHook.MethodHookParam, Unit>) new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.LicenseBypassHook$init$4$1
                    /* JADX INFO: Access modifiers changed from: package-private */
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
                        param.setResult(true);
                        Log.d("BluedHook", "🔥 成功绕过七牛云 SDK License 校验: " + method6.getName());
                    }
                });
            }
        } catch (Throwable unused) {
        }
        try {
            Method[] declaredMethods3 = lpparam.classLoader.loadClass("android.widget.Toast").getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods3, "getDeclaredMethods(...)");
            ArrayList<Method> arrayList3 = new ArrayList();
            for (Method method7 : declaredMethods3) {
                if (Intrinsics.areEqual(method7.getName(), "show")) {
                    arrayList3.add(method7);
                }
            }
            for (Method method8 : arrayList3) {
                Intrinsics.checkNotNull(method8);
                HookUtilsKt.hookBefore(method8, new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.LicenseBypassHook$init$6$1
                    @Override // kotlin.jvm.functions.Function1
                    public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                        invoke2(methodHookParam);
                        return Unit.INSTANCE;
                    }

                    /* renamed from: invoke, reason: avoid collision after fix types in other method */
                    public final void invoke2(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        Object obj = param.thisObject;
                        Toast toast = obj instanceof Toast ? (Toast) obj : null;
                        View view = toast != null ? toast.getView() : null;
                        if ((view instanceof TextView) && StringsKt.contains$default((CharSequence) ((TextView) view).getText().toString(), (CharSequence) "license", false, 2, (Object) null)) {
                            param.setResult((Object) null);
                        }
                    }
                });
            }
        } catch (Throwable unused2) {
        }
    }
}
