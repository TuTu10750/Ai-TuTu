package com.bood.hook;

import android.app.AndroidAppHelper;
import android.app.Application;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.Config;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import java.util.ArrayList;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: PrivatePhotoHook.kt */
@Metadata(d1 = {"\u0000\u001e\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\t\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0005\u001a\u00020\u00062\u0006\u0010\u0007\u001a\u00020\bH\u0016R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082\u000e¢\u0006\u0002\n\u0000¨\u0006\t"}, d2 = {"Lcom/bood/hook/PrivatePhotoHook;", "Lcom/bood/hook/BaseHook;", "()V", "lastToastTime", "", "init", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class PrivatePhotoHook implements BaseHook {
    public static final PrivatePhotoHook INSTANCE = new PrivatePhotoHook();
    private static long lastToastTime;

    private PrivatePhotoHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            Method[] declaredMethods = lpparam.classLoader.loadClass(Config.TargetClasses.PRIVATE_PHOTO).getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods, "getDeclaredMethods(...)");
            ArrayList<Method> arrayList = new ArrayList();
            for (Method method : declaredMethods) {
                if (Intrinsics.areEqual(method.getName(), "a")) {
                    arrayList.add(method);
                }
            }
            for (Method method2 : arrayList) {
                Intrinsics.checkNotNull(method2);
                HookUtilsKt.hookBefore(method2, new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.PrivatePhotoHook$init$2$1
                    @Override // kotlin.jvm.functions.Function1
                    public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                        invoke2(methodHookParam);
                        return Unit.INSTANCE;
                    }

                    /* renamed from: invoke, reason: avoid collision after fix types in other method */
                    public final void invoke2(XC_MethodHook.MethodHookParam param) {
                        Object obj;
                        long j;
                        Intrinsics.checkNotNullParameter(param, "param");
                        if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_private_photo", null, 2, null) && param.args != null && param.args.length >= 2 && (obj = param.args[1]) != null) {
                            try {
                                try {
                                    XposedHelpers.setIntField(obj, "applyStatus", 0);
                                    long currentTimeMillis = System.currentTimeMillis();
                                    j = PrivatePhotoHook.lastToastTime;
                                    if (currentTimeMillis - j > 2000) {
                                        PrivatePhotoHook privatePhotoHook = PrivatePhotoHook.INSTANCE;
                                        PrivatePhotoHook.lastToastTime = currentTimeMillis;
                                        Application currentApplication = AndroidAppHelper.currentApplication();
                                        if (currentApplication != null) {
                                            Toast.makeText(currentApplication, "已解锁", 0).show();
                                        }
                                    }
                                } catch (Exception unused) {
                                }
                            } catch (Exception unused2) {
                                XposedHelpers.setObjectField(obj, "applyStatus", 0);
                            }
                        }
                    }
                });
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
}
