package com.bood.hook;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import androidx.constraintlayout.widget.ConstraintLayout;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import kotlin.Metadata;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;

/* compiled from: HidePurpleCardHook.kt */
@Metadata(d1 = {"\u0000(\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0010\u000b\n\u0000\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0006\u001a\u00020\u00072\u0006\u0010\b\u001a\u00020\tH\u0002J\u0010\u0010\n\u001a\u00020\u00072\u0006\u0010\b\u001a\u00020\tH\u0002J\u0010\u0010\u000b\u001a\u00020\u00072\u0006\u0010\b\u001a\u00020\tH\u0016J\b\u0010\f\u001a\u00020\rH\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000¨\u0006\u000e"}, d2 = {"Lcom/bood/hook/HidePurpleCardHook;", "Lcom/bood/hook/BaseHook;", "()V", "PREF_KEY", "", "TAG", "hookHelloStateDialogFragment", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "hookTransparentActivity", "init", "isEnabled", "", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class HidePurpleCardHook implements BaseHook {
    public static final HidePurpleCardHook INSTANCE = new HidePurpleCardHook();
    private static final String PREF_KEY = "switch_hide_purple_card";
    private static final String TAG = "【隐藏紫色卡片】";

    private HidePurpleCardHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        hookHelloStateDialogFragment(lpparam);
        hookTransparentActivity(lpparam);
        XposedBridge.log("【隐藏紫色卡片】 初始化完成");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final boolean isEnabled() {
        return Config.isFeatureEnabled$default(Config.INSTANCE, PREF_KEY, null, 2, null);
    }

    private final void hookHelloStateDialogFragment(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClass = XposedHelpers.findClass("com.soft.blued.ui.find.fragment.HelloStateDialogFragment", lpparam.classLoader);
            XposedBridge.hookAllMethods(findClass, "onCreateView", new XC_MethodHook() { // from class: com.bood.hook.HidePurpleCardHook$hookHelloStateDialogFragment$1
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    boolean isEnabled;
                    Intrinsics.checkNotNullParameter(param, "param");
                    try {
                        isEnabled = HidePurpleCardHook.INSTANCE.isEnabled();
                        if (isEnabled) {
                            XposedBridge.log("【隐藏紫色卡片】 拦截 HelloStateDialogFragment.onCreateView()");
                            param.setResult((Object) null);
                        }
                    } catch (Throwable th) {
                        XposedBridge.log("【隐藏紫色卡片】 onCreateView Hook异常: " + th.getMessage());
                    }
                }
            });
            XposedHelpers.findAndHookMethod(findClass, "onCreate", new Object[]{Bundle.class, new XC_MethodHook() { // from class: com.bood.hook.HidePurpleCardHook$hookHelloStateDialogFragment$2
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    boolean isEnabled;
                    Intrinsics.checkNotNullParameter(param, "param");
                    try {
                        isEnabled = HidePurpleCardHook.INSTANCE.isEnabled();
                        if (isEnabled) {
                            Object callMethod = XposedHelpers.callMethod(param.thisObject, "getActivity", new Object[0]);
                            Activity activity = callMethod instanceof Activity ? (Activity) callMethod : null;
                            if (activity != null) {
                                activity.finish();
                            }
                            XposedBridge.log("【隐藏紫色卡片】 拦截 HelloStateDialogFragment.onCreate()，关闭Activity");
                            param.setResult((Object) null);
                        }
                    } catch (Throwable th) {
                        XposedBridge.log("【隐藏紫色卡片】 onCreate Hook异常: " + th.getMessage());
                    }
                }
            }});
            XposedBridge.log("【隐藏紫色卡片】 Hook HelloStateDialogFragment 成功");
        } catch (Throwable th) {
            XposedBridge.log("【隐藏紫色卡片】 Hook HelloStateDialogFragment 失败：" + th);
        }
    }

    private final void hookTransparentActivity(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            XposedBridge.hookAllMethods(XposedHelpers.findClass("com.blued.android.core.ui.TransparentActivity", lpparam.classLoader), "onCreate", new XC_MethodHook() { // from class: com.bood.hook.HidePurpleCardHook$hookTransparentActivity$1
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    boolean isEnabled;
                    Intent intent;
                    Intrinsics.checkNotNullParameter(param, "param");
                    try {
                        isEnabled = HidePurpleCardHook.INSTANCE.isEnabled();
                        if (isEnabled) {
                            Object obj = param.thisObject;
                            Activity activity = obj instanceof Activity ? (Activity) obj : null;
                            if (activity == null || (intent = activity.getIntent()) == null) {
                                return;
                            }
                            String stringExtra = intent.getStringExtra("class_name");
                            boolean z = false;
                            if (stringExtra != null && StringsKt.contains$default((CharSequence) stringExtra, (CharSequence) "HelloStateDialogFragment", false, 2, (Object) null)) {
                                z = true;
                            }
                            if (z) {
                                XposedBridge.log("【隐藏紫色卡片】 拦截 TransparentActivity 启动 HelloStateDialogFragment");
                                activity.finish();
                                param.setResult((Object) null);
                            }
                        }
                    } catch (Throwable th) {
                        XposedBridge.log("【隐藏紫色卡片】 TransparentActivity Hook异常: " + th.getMessage());
                    }
                }
            });
            XposedBridge.log("【隐藏紫色卡片】 Hook TransparentActivity 成功");
        } catch (Throwable th) {
            XposedBridge.log("【隐藏紫色卡片】 Hook TransparentActivity 失败：" + th);
        }
    }
}
