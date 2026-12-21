package com.bood.hook;

import android.content.Context;
import android.view.View;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.core.app.NotificationCompat;
import com.bood.hook.Config;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.List;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: CleanMinePageHook.kt */
@Metadata(d1 = {"\u00004\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010!\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0000\n\u0002\b\u0006\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0002J\u0012\u0010\u000b\u001a\u0004\u0018\u00010\f2\u0006\u0010\r\u001a\u00020\u000eH\u0002J\u0010\u0010\u000f\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0002J\u0010\u0010\u0010\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0016J\u0010\u0010\u0011\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0002J\u0010\u0010\u0012\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0002J\u0010\u0010\u0013\u001a\u00020\b2\u0006\u0010\r\u001a\u00020\u000eH\u0002R\u0018\u0010\u0003\u001a\f\u0012\b\u0012\u00060\u0005R\u00020\u00060\u0004X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006\u0014"}, d2 = {"Lcom/bood/hook/CleanMinePageHook;", "Lcom/bood/hook/BaseHook;", "()V", "hooks", "", "Lde/robv/android/xposed/XC_MethodHook$Unhook;", "Lde/robv/android/xposed/XC_MethodHook;", "cleanMinePage", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "getView", "Landroid/view/View;", "thisObject", "", "hideViewsAfterGetViewBinding", "init", "nullifyFieldsBeforeMinePageModelUpdate", "preventAdModelInitialization", "setViewsGone", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class CleanMinePageHook implements BaseHook {
    public static final CleanMinePageHook INSTANCE = new CleanMinePageHook();
    private static final List<XC_MethodHook.Unhook> hooks = new ArrayList();

    private CleanMinePageHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            cleanMinePage(lpparam);
        } catch (Throwable th) {
            XposedBridge.log("CleanMinePageHook init error: " + th.getMessage());
        }
    }

    private final void cleanMinePage(XC_LoadPackage.LoadPackageParam lpparam) {
        preventAdModelInitialization(lpparam);
        hideViewsAfterGetViewBinding(lpparam);
        nullifyFieldsBeforeMinePageModelUpdate(lpparam);
    }

    private final void preventAdModelInitialization(XC_LoadPackage.LoadPackageParam lpparam) {
        final Class findClassIfExists;
        try {
            Class findClassIfExists2 = XposedHelpers.findClassIfExists("com.soft.blued.ui.mine.vm.MineViewModel", lpparam.classLoader);
            if (findClassIfExists2 == null || (findClassIfExists = XposedHelpers.findClassIfExists("com.blued.android.core.ui.ActivityFragmentActive", lpparam.classLoader)) == null) {
                return;
            }
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(findClassIfExists2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.CleanMinePageHook$preventAdModelInitialization$1
                /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                {
                    super(1);
                }

                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "d") && findMethod.getParameterTypes().length == 1 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], findClassIfExists)) {
                        z = true;
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.CleanMinePageHook$preventAdModelInitialization$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_clean_mine_page", null, 2, null)) {
                        param.setResult((Object) null);
                    }
                }
            });
        } catch (Throwable unused) {
        }
    }

    private final void hideViewsAfterGetViewBinding(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists(Config.TargetClasses.MINE_NEW_FRAGMENT, lpparam.classLoader);
            if (findClassIfExists == null) {
                return;
            }
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(findClassIfExists, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.CleanMinePageHook$hideViewsAfterGetViewBinding$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "p")) {
                        Class<?>[] parameterTypes = findMethod.getParameterTypes();
                        Intrinsics.checkNotNullExpressionValue(parameterTypes, "getParameterTypes(...)");
                        if (parameterTypes.length == 0) {
                            z = true;
                        }
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.CleanMinePageHook$hideViewsAfterGetViewBinding$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_clean_mine_page", null, 2, null)) {
                        CleanMinePageHook cleanMinePageHook = CleanMinePageHook.INSTANCE;
                        Object thisObject = param.thisObject;
                        Intrinsics.checkNotNullExpressionValue(thisObject, "thisObject");
                        cleanMinePageHook.setViewsGone(thisObject);
                    }
                }
            });
        } catch (Throwable unused) {
        }
    }

    private final void nullifyFieldsBeforeMinePageModelUpdate(XC_LoadPackage.LoadPackageParam lpparam) {
        final Class findClassIfExists;
        try {
            Class findClassIfExists2 = XposedHelpers.findClassIfExists(Config.TargetClasses.MINE_NEW_FRAGMENT, lpparam.classLoader);
            if (findClassIfExists2 == null || (findClassIfExists = XposedHelpers.findClassIfExists(Config.TargetClasses.MINE_PAGE_MODEL, lpparam.classLoader)) == null) {
                return;
            }
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(findClassIfExists2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.CleanMinePageHook$nullifyFieldsBeforeMinePageModelUpdate$1
                /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                {
                    super(1);
                }

                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "a") && findMethod.getParameterTypes().length == 1 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], findClassIfExists)) {
                        z = true;
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.CleanMinePageHook$nullifyFieldsBeforeMinePageModelUpdate$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_clean_mine_page", null, 2, null)) {
                        Object obj = param.args[0];
                        if (obj == null) {
                            return;
                        }
                        String[] strArr = {"anchor", "banner", "emotions", "healthy", "healthy_ad", "healthy_banner", NotificationCompat.CATEGORY_SERVICE};
                        for (int i = 0; i < 7; i++) {
                            try {
                                XposedHelpers.setObjectField(obj, strArr[i], (Object) null);
                            } catch (Throwable unused) {
                            }
                        }
                        CleanMinePageHook cleanMinePageHook = CleanMinePageHook.INSTANCE;
                        Object thisObject = param.thisObject;
                        Intrinsics.checkNotNullExpressionValue(thisObject, "thisObject");
                        cleanMinePageHook.setViewsGone(thisObject);
                    }
                }
            });
        } catch (Throwable unused) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void setViewsGone(Object thisObject) {
        View findViewById;
        try {
            View view = getView(thisObject);
            if (view == null) {
                return;
            }
            Context context = view.getContext();
            String[] strArr = {"ll_beans", "ll_live", "ll_yy", "ll_other", "rv_resource_promotion"};
            for (int i = 0; i < 5; i++) {
                try {
                    int identifier = context.getResources().getIdentifier(strArr[i], "id", context.getPackageName());
                    if (identifier != 0 && (findViewById = view.findViewById(identifier)) != null) {
                        findViewById.setVisibility(8);
                    }
                } catch (Throwable unused) {
                }
            }
        } catch (Throwable unused2) {
        }
    }

    private final View getView(Object thisObject) {
        try {
            Object callMethod = XposedHelpers.callMethod(thisObject, "getView", new Object[0]);
            if (callMethod instanceof View) {
                return (View) callMethod;
            }
            return null;
        } catch (Throwable unused) {
            return null;
        }
    }
}
