package com.bood.hook;

import android.app.AndroidAppHelper;
import android.util.Log;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: BlacklistHook.kt */
@Metadata(d1 = {"\u0000$\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0000\n\u0002\u0010\u000b\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0016R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0006X\u0082\u000e¢\u0006\u0002\n\u0000¨\u0006\u000b"}, d2 = {"Lcom/bood/hook/BlacklistHook;", "Lcom/bood/hook/BaseHook;", "()V", "TAG", "", "hasShownToast", "", "init", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class BlacklistHook implements BaseHook {
    public static final BlacklistHook INSTANCE = new BlacklistHook();
    private static final String TAG = "BlacklistHook";
    private static boolean hasShownToast;

    private BlacklistHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.soft.blued.ui.user.presenter.UserInfoNewPresenter");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.BlacklistHook$init$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "h")) {
                        Class<?>[] parameterTypes = findMethod.getParameterTypes();
                        Intrinsics.checkNotNullExpressionValue(parameterTypes, "getParameterTypes(...)");
                        if (parameterTypes.length == 0) {
                            z = true;
                        }
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.BlacklistHook$init$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    boolean z;
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_blacklist_unlock", null, 2, null)) {
                        Object result = param.getResult();
                        Boolean bool = result instanceof Boolean ? (Boolean) result : null;
                        if (bool == null || !bool.booleanValue()) {
                            return;
                        }
                        Object additionalInstanceField = XposedHelpers.getAdditionalInstanceField(param.thisObject, "forceUnlockBlackLimitations");
                        Boolean bool2 = additionalInstanceField instanceof Boolean ? (Boolean) additionalInstanceField : null;
                        if (!(bool2 != null ? bool2.booleanValue() : false)) {
                            XposedHelpers.setAdditionalInstanceField(param.thisObject, "forceUnlockBlackLimitations", true);
                            z = BlacklistHook.hasShownToast;
                            if (!z) {
                                BlacklistHook blacklistHook = BlacklistHook.INSTANCE;
                                BlacklistHook.hasShownToast = true;
                                Toast.makeText(AndroidAppHelper.currentApplication(), "已解除被拉黑查看资料限制", 0).show();
                            }
                        }
                        param.setResult(false);
                    }
                }
            });
        } catch (Throwable th) {
            Log.e(TAG, "Failed to hook BlacklistHook", th);
        }
    }
}
