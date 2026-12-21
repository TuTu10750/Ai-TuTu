package com.bood.hook;

import android.app.AndroidAppHelper;
import android.app.Application;
import androidx.constraintlayout.widget.ConstraintLayout;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import kotlin.Metadata;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;

/* compiled from: TokenHook.kt */
@Metadata(d1 = {"\u0000\u0018\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0003\u001a\u00020\u00042\u0006\u0010\u0005\u001a\u00020\u0006H\u0016¨\u0006\u0007"}, d2 = {"Lcom/bood/hook/TokenHook;", "Lcom/bood/hook/BaseHook;", "()V", "init", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class TokenHook implements BaseHook {
    public static final TokenHook INSTANCE = new TokenHook();

    private TokenHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            Class findClass = XposedHelpers.findClass("okhttp3.Request$Builder", lpparam.classLoader);
            XC_MethodHook xC_MethodHook = new XC_MethodHook() { // from class: com.bood.hook.TokenHook$init$hookLogic$1
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    Object obj = param.args[0];
                    String str = obj instanceof String ? (String) obj : null;
                    if (str == null) {
                        return;
                    }
                    Object obj2 = param.args[1];
                    String str2 = obj2 instanceof String ? (String) obj2 : null;
                    if (str2 != null && StringsKt.equals(str, "authorization", true)) {
                        Application currentApplication = AndroidAppHelper.currentApplication();
                        String authToken = Config.INSTANCE.getAuthToken(currentApplication);
                        if (!(str2.length() > 0) || Intrinsics.areEqual(str2, authToken)) {
                            return;
                        }
                        Config.INSTANCE.setAuthToken(str2, currentApplication);
                        XposedBridge.log("llhook: 成功截获并保存最新 Authorization -> " + StringsKt.take(str2, 15) + "...");
                    }
                }
            };
            XposedHelpers.findAndHookMethod(findClass, "header", new Object[]{String.class, String.class, xC_MethodHook});
            XposedHelpers.findAndHookMethod(findClass, "addHeader", new Object[]{String.class, String.class, xC_MethodHook});
        } catch (Throwable th) {
            XposedBridge.log("llhook: 拦截 Token 失败 -> " + th.getMessage());
        }
    }
}
