package com.bood.hook;

import android.content.Context;
import android.view.View;
import androidx.constraintlayout.widget.ConstraintLayout;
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

/* compiled from: CleanMinePageVipHook.kt */
@Metadata(d1 = {"\u00004\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010!\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0000\n\u0002\b\u0005\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0002J\u0012\u0010\u000b\u001a\u0004\u0018\u00010\f2\u0006\u0010\r\u001a\u00020\u000eH\u0002J\u0010\u0010\u000f\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0002J\u0010\u0010\u0010\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0016J\u0010\u0010\u0011\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0002J\u0010\u0010\u0012\u001a\u00020\b2\u0006\u0010\r\u001a\u00020\u000eH\u0002R\u0018\u0010\u0003\u001a\f\u0012\b\u0012\u00060\u0005R\u00020\u00060\u0004X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006\u0013"}, d2 = {"Lcom/bood/hook/CleanMinePageVipHook;", "Lcom/bood/hook/BaseHook;", "()V", "hooks", "", "Lde/robv/android/xposed/XC_MethodHook$Unhook;", "Lde/robv/android/xposed/XC_MethodHook;", "cleanMinePageVip", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "getView", "Landroid/view/View;", "thisObject", "", "hideViewsAfterGetViewBinding", "init", "nullifyFieldsBeforeMinePageModelUpdate", "setViewsGone", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class CleanMinePageVipHook implements BaseHook {
    public static final CleanMinePageVipHook INSTANCE = new CleanMinePageVipHook();
    private static final List<XC_MethodHook.Unhook> hooks = new ArrayList();

    private CleanMinePageVipHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            cleanMinePageVip(lpparam);
        } catch (Throwable th) {
            XposedBridge.log("CleanMinePageVipHook init error: " + th.getMessage());
        }
    }

    private final void cleanMinePageVip(XC_LoadPackage.LoadPackageParam lpparam) {
        hideViewsAfterGetViewBinding(lpparam);
        nullifyFieldsBeforeMinePageModelUpdate(lpparam);
    }

    private final void hideViewsAfterGetViewBinding(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists(Config.TargetClasses.MINE_NEW_FRAGMENT, lpparam.classLoader);
            if (findClassIfExists == null) {
                return;
            }
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(findClassIfExists, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.CleanMinePageVipHook$hideViewsAfterGetViewBinding$1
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
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.CleanMinePageVipHook$hideViewsAfterGetViewBinding$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_hide_vip_section", null, 2, null)) {
                        CleanMinePageVipHook cleanMinePageVipHook = CleanMinePageVipHook.INSTANCE;
                        Object thisObject = param.thisObject;
                        Intrinsics.checkNotNullExpressionValue(thisObject, "thisObject");
                        cleanMinePageVipHook.setViewsGone(thisObject);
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
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(findClassIfExists2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.CleanMinePageVipHook$nullifyFieldsBeforeMinePageModelUpdate$1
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
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.CleanMinePageVipHook$nullifyFieldsBeforeMinePageModelUpdate$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    Object obj;
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_hide_vip_section", null, 2, null) && (obj = param.args[0]) != null) {
                        try {
                            XposedHelpers.setObjectField(obj, "vip_broadcast", (Object) null);
                        } catch (Throwable unused) {
                        }
                        CleanMinePageVipHook cleanMinePageVipHook = CleanMinePageVipHook.INSTANCE;
                        Object thisObject = param.thisObject;
                        Intrinsics.checkNotNullExpressionValue(thisObject, "thisObject");
                        cleanMinePageVipHook.setViewsGone(thisObject);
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
            int identifier = context.getResources().getIdentifier("card_vip", "id", context.getPackageName());
            if (identifier != 0 && (findViewById = view.findViewById(identifier)) != null) {
                findViewById.setVisibility(8);
            }
        } catch (Throwable unused) {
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
