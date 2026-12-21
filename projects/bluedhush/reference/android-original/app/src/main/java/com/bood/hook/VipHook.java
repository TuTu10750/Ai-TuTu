package com.bood.hook;

import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.Config;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.util.List;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.collections.CollectionsKt;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.functions.Function2;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.Regex;

/* compiled from: VipHook.kt */
@Metadata(d1 = {"\u0000\u001c\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\u0003\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\b\u0010\u0003\u001a\u00020\u0004H\u0002J\u0010\u0010\u0005\u001a\u00020\u00042\u0006\u0010\u0006\u001a\u00020\u0007H\u0002J\u0010\u0010\b\u001a\u00020\u00042\u0006\u0010\u0006\u001a\u00020\u0007H\u0002J\u0010\u0010\t\u001a\u00020\u00042\u0006\u0010\u0006\u001a\u00020\u0007H\u0016¨\u0006\n"}, d2 = {"Lcom/bood/hook/VipHook;", "Lcom/bood/hook/BaseHook;", "()V", "hookJsonResponses", "", "hookLoginResult", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "hookUserInfo", "init", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class VipHook implements BaseHook {
    public static final VipHook INSTANCE = new VipHook();

    private VipHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        hookLoginResult(lpparam);
        hookUserInfo(lpparam);
        hookJsonResponses();
    }

    private final void hookLoginResult(XC_LoadPackage.LoadPackageParam lpparam) {
        Class findClassIfExists;
        try {
            findClassIfExists = XposedHelpers.findClassIfExists(Config.TargetClasses.USER_INFO, lpparam.classLoader);
        } catch (Throwable unused) {
        }
        if (findClassIfExists == null) {
            return;
        }
        XposedBridge.hookAllMethods(findClassIfExists, "getLoginUserInfo", new XC_MethodHook() { // from class: com.bood.hook.VipHook$hookLoginResult$1
            protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                Intrinsics.checkNotNullParameter(param, "param");
                Object result = param.getResult();
                if (result != null && Config.isFeatureEnabled$default(Config.INSTANCE, "switch_local_vip", null, 2, null)) {
                    try {
                        XposedHelpers.setIntField(result, "vip_grade", 2);
                        XposedHelpers.setIntField(result, "is_vip_annual", 1);
                        XposedHelpers.setIntField(result, "vip_exp_lvl", 8);
                        XposedHelpers.setIntField(result, "vbadge", 4);
                    } catch (Throwable unused2) {
                    }
                }
            }
        });
        try {
            Class findClassIfExists2 = XposedHelpers.findClassIfExists("com.blued.android.module.common.user.model.LoginResult", lpparam.classLoader);
            if (findClassIfExists2 == null) {
                return;
            }
            XposedBridge.hookAllConstructors(findClassIfExists2, new XC_MethodHook() { // from class: com.bood.hook.VipHook$hookLoginResult$2
                protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_local_vip", null, 2, null)) {
                        Object obj = param.thisObject;
                        try {
                            XposedHelpers.setIntField(obj, "vip_grade", 2);
                            XposedHelpers.setIntField(obj, "is_vip_annual", 1);
                        } catch (Throwable unused2) {
                        }
                    }
                }
            });
        } catch (Throwable unused2) {
        }
    }

    private final void hookUserInfo(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists(Config.TargetClasses.USER_INFO, lpparam.classLoader);
            if (findClassIfExists == null) {
                return;
            }
            XposedBridge.hookAllMethods(findClassIfExists, "getLoginUserInfo", new XC_MethodHook() { // from class: com.bood.hook.VipHook$hookUserInfo$1
                protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    Object result = param.getResult();
                    if (result != null && Config.isFeatureEnabled$default(Config.INSTANCE, "switch_local_vip", null, 2, null)) {
                        try {
                            XposedHelpers.setIntField(result, "vip_grade", 2);
                            XposedHelpers.setIntField(result, "is_vip_annual", 1);
                            XposedHelpers.setIntField(result, "vip_exp_lvl", 8);
                            XposedHelpers.setIntField(result, "vbadge", 4);
                        } catch (Throwable unused) {
                        }
                    }
                }
            });
        } catch (Throwable unused) {
        }
    }

    private final void hookJsonResponses() {
        final List listOf = CollectionsKt.listOf((Object[]) new String[]{"is_advanced_filter", "is_vip_filter", "is_filter_vip", "is_svip", "is_vip", "is_show_vip_page", "is_filter_ads"});
        GlobalHookManager.INSTANCE.addGsonBeforeInterceptor(new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VipHook$hookJsonResponses$1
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
                Object obj = param.args[0];
                String str = obj instanceof String ? (String) obj : null;
                if (str != null && Config.isFeatureEnabled$default(Config.INSTANCE, "switch_local_vip", null, 2, null)) {
                    String str2 = str;
                    for (String str3 : listOf) {
                        str2 = new Regex("\"" + str3 + "\"\\s*:\\s*\"0\"").replace(new Regex("\"" + str3 + "\"\\s*:\\s*0").replace(str2, "\"" + str3 + "\":1"), "\"" + str3 + "\":\"1\"");
                    }
                    if (str2 != str) {
                        param.args[0] = str2;
                    }
                }
            }
        });
        GlobalHookManager.INSTANCE.addJsonOptIntInterceptor(new Function2<String, XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VipHook$hookJsonResponses$2
            /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
            {
                super(2);
            }

            @Override // kotlin.jvm.functions.Function2
            public /* bridge */ /* synthetic */ Unit invoke(String str, XC_MethodHook.MethodHookParam methodHookParam) {
                invoke2(str, methodHookParam);
                return Unit.INSTANCE;
            }

            /* renamed from: invoke, reason: avoid collision after fix types in other method */
            public final void invoke2(String key, XC_MethodHook.MethodHookParam param) {
                Intrinsics.checkNotNullParameter(key, "key");
                Intrinsics.checkNotNullParameter(param, "param");
                if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_local_vip", null, 2, null) && listOf.contains(key)) {
                    param.setResult(1);
                }
            }
        });
        GlobalHookManager.INSTANCE.addJsonGetIntInterceptor(new Function2<String, XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VipHook$hookJsonResponses$3
            /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
            {
                super(2);
            }

            @Override // kotlin.jvm.functions.Function2
            public /* bridge */ /* synthetic */ Unit invoke(String str, XC_MethodHook.MethodHookParam methodHookParam) {
                invoke2(str, methodHookParam);
                return Unit.INSTANCE;
            }

            /* renamed from: invoke, reason: avoid collision after fix types in other method */
            public final void invoke2(String key, XC_MethodHook.MethodHookParam param) {
                Intrinsics.checkNotNullParameter(key, "key");
                Intrinsics.checkNotNullParameter(param, "param");
                if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_local_vip", null, 2, null) && listOf.contains(key)) {
                    param.setResult(1);
                }
            }
        });
        GlobalHookManager.INSTANCE.addJsonOptStringInterceptor(new Function2<String, XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.VipHook$hookJsonResponses$4
            /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
            {
                super(2);
            }

            @Override // kotlin.jvm.functions.Function2
            public /* bridge */ /* synthetic */ Unit invoke(String str, XC_MethodHook.MethodHookParam methodHookParam) {
                invoke2(str, methodHookParam);
                return Unit.INSTANCE;
            }

            /* renamed from: invoke, reason: avoid collision after fix types in other method */
            public final void invoke2(String key, XC_MethodHook.MethodHookParam param) {
                Intrinsics.checkNotNullParameter(key, "key");
                Intrinsics.checkNotNullParameter(param, "param");
                if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_local_vip", null, 2, null) && listOf.contains(key) && Intrinsics.areEqual(param.getResult(), "0")) {
                    param.setResult("1");
                }
            }
        });
    }
}
