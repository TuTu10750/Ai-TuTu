package com.bood.hook;

import androidx.constraintlayout.widget.ConstraintLayout;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.functions.Function2;
import kotlin.jvm.internal.Intrinsics;
import org.json.JSONObject;

/* compiled from: GlobalHookManager.kt */
@Metadata(d1 = {"\u00004\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0010!\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\u0010\u000e\n\u0002\u0018\u0002\n\u0002\b\f\n\u0002\u0018\u0002\n\u0000\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u001a\u0010\u0011\u001a\u00020\u00072\u0012\u0010\u0012\u001a\u000e\u0012\u0004\u0012\u00020\u0006\u0012\u0004\u0012\u00020\u00070\u0005J>\u0010\u0013\u001a\u00020\u000726\u0010\u0012\u001a2\u0012\u0013\u0012\u00110\n¢\u0006\f\b\u000b\u0012\b\b\f\u0012\u0004\b\b(\r\u0012\u0013\u0012\u00110\u0006¢\u0006\f\b\u000b\u0012\b\b\f\u0012\u0004\b\b(\u000e\u0012\u0004\u0012\u00020\u00070\tJ>\u0010\u0014\u001a\u00020\u000726\u0010\u0012\u001a2\u0012\u0013\u0012\u00110\n¢\u0006\f\b\u000b\u0012\b\b\f\u0012\u0004\b\b(\r\u0012\u0013\u0012\u00110\u0006¢\u0006\f\b\u000b\u0012\b\b\f\u0012\u0004\b\b(\u000e\u0012\u0004\u0012\u00020\u00070\tJ>\u0010\u0015\u001a\u00020\u000726\u0010\u0012\u001a2\u0012\u0013\u0012\u00110\n¢\u0006\f\b\u000b\u0012\b\b\f\u0012\u0004\b\b(\r\u0012\u0013\u0012\u00110\u0006¢\u0006\f\b\u000b\u0012\b\b\f\u0012\u0004\b\b(\u000e\u0012\u0004\u0012\u00020\u00070\tJ\u000e\u0010\u0016\u001a\u00020\u00072\u0006\u0010\u0017\u001a\u00020\u0018R \u0010\u0003\u001a\u0014\u0012\u0010\u0012\u000e\u0012\u0004\u0012\u00020\u0006\u0012\u0004\u0012\u00020\u00070\u00050\u0004X\u0082\u0004¢\u0006\u0002\n\u0000RD\u0010\b\u001a8\u00124\u00122\u0012\u0013\u0012\u00110\n¢\u0006\f\b\u000b\u0012\b\b\f\u0012\u0004\b\b(\r\u0012\u0013\u0012\u00110\u0006¢\u0006\f\b\u000b\u0012\b\b\f\u0012\u0004\b\b(\u000e\u0012\u0004\u0012\u00020\u00070\t0\u0004X\u0082\u0004¢\u0006\u0002\n\u0000RD\u0010\u000f\u001a8\u00124\u00122\u0012\u0013\u0012\u00110\n¢\u0006\f\b\u000b\u0012\b\b\f\u0012\u0004\b\b(\r\u0012\u0013\u0012\u00110\u0006¢\u0006\f\b\u000b\u0012\b\b\f\u0012\u0004\b\b(\u000e\u0012\u0004\u0012\u00020\u00070\t0\u0004X\u0082\u0004¢\u0006\u0002\n\u0000RD\u0010\u0010\u001a8\u00124\u00122\u0012\u0013\u0012\u00110\n¢\u0006\f\b\u000b\u0012\b\b\f\u0012\u0004\b\b(\r\u0012\u0013\u0012\u00110\u0006¢\u0006\f\b\u000b\u0012\b\b\f\u0012\u0004\b\b(\u000e\u0012\u0004\u0012\u00020\u00070\t0\u0004X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006\u0019"}, d2 = {"Lcom/bood/hook/GlobalHookManager;", "", "()V", "gsonBeforeInterceptors", "", "Lkotlin/Function1;", "Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;", "", "jsonGetIntInterceptors", "Lkotlin/Function2;", "", "Lkotlin/ParameterName;", "name", "key", "param", "jsonOptIntInterceptors", "jsonOptStringInterceptors", "addGsonBeforeInterceptor", "interceptor", "addJsonGetIntInterceptor", "addJsonOptIntInterceptor", "addJsonOptStringInterceptor", "initGlobalHooks", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class GlobalHookManager {
    public static final GlobalHookManager INSTANCE = new GlobalHookManager();
    private static final List<Function1<XC_MethodHook.MethodHookParam, Unit>> gsonBeforeInterceptors = new ArrayList();
    private static final List<Function2<String, XC_MethodHook.MethodHookParam, Unit>> jsonOptIntInterceptors = new ArrayList();
    private static final List<Function2<String, XC_MethodHook.MethodHookParam, Unit>> jsonGetIntInterceptors = new ArrayList();
    private static final List<Function2<String, XC_MethodHook.MethodHookParam, Unit>> jsonOptStringInterceptors = new ArrayList();

    private GlobalHookManager() {
    }

    public final void addGsonBeforeInterceptor(Function1<? super XC_MethodHook.MethodHookParam, Unit> interceptor) {
        Intrinsics.checkNotNullParameter(interceptor, "interceptor");
        gsonBeforeInterceptors.add(interceptor);
    }

    public final void addJsonOptIntInterceptor(Function2<? super String, ? super XC_MethodHook.MethodHookParam, Unit> interceptor) {
        Intrinsics.checkNotNullParameter(interceptor, "interceptor");
        jsonOptIntInterceptors.add(interceptor);
    }

    public final void addJsonGetIntInterceptor(Function2<? super String, ? super XC_MethodHook.MethodHookParam, Unit> interceptor) {
        Intrinsics.checkNotNullParameter(interceptor, "interceptor");
        jsonGetIntInterceptors.add(interceptor);
    }

    public final void addJsonOptStringInterceptor(Function2<? super String, ? super XC_MethodHook.MethodHookParam, Unit> interceptor) {
        Intrinsics.checkNotNullParameter(interceptor, "interceptor");
        jsonOptStringInterceptors.add(interceptor);
    }

    public final void initGlobalHooks(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists("com.google.gson.Gson", lpparam.classLoader);
            if (findClassIfExists != null) {
                XposedBridge.hookAllMethods(findClassIfExists, "fromJson", new XC_MethodHook() { // from class: com.bood.hook.GlobalHookManager$initGlobalHooks$1
                    protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                        List list;
                        Intrinsics.checkNotNullParameter(param, "param");
                        list = GlobalHookManager.gsonBeforeInterceptors;
                        Iterator it = list.iterator();
                        while (it.hasNext()) {
                            try {
                                ((Function1) it.next()).invoke(param);
                            } catch (Throwable unused) {
                            }
                        }
                    }
                });
            }
        } catch (Throwable unused) {
        }
        try {
            XposedBridge.hookAllMethods(JSONObject.class, "optInt", new XC_MethodHook() { // from class: com.bood.hook.GlobalHookManager$initGlobalHooks$2
                protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                    List list;
                    Intrinsics.checkNotNullParameter(param, "param");
                    Object obj = param.args[0];
                    String str = obj instanceof String ? (String) obj : null;
                    if (str == null) {
                        return;
                    }
                    list = GlobalHookManager.jsonOptIntInterceptors;
                    Iterator it = list.iterator();
                    while (it.hasNext()) {
                        try {
                            ((Function2) it.next()).invoke(str, param);
                        } catch (Throwable unused2) {
                        }
                    }
                }
            });
            XposedBridge.hookAllMethods(JSONObject.class, "getInt", new XC_MethodHook() { // from class: com.bood.hook.GlobalHookManager$initGlobalHooks$3
                protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                    List list;
                    Intrinsics.checkNotNullParameter(param, "param");
                    Object obj = param.args[0];
                    String str = obj instanceof String ? (String) obj : null;
                    if (str == null) {
                        return;
                    }
                    list = GlobalHookManager.jsonGetIntInterceptors;
                    Iterator it = list.iterator();
                    while (it.hasNext()) {
                        try {
                            ((Function2) it.next()).invoke(str, param);
                        } catch (Throwable unused2) {
                        }
                    }
                }
            });
            XposedBridge.hookAllMethods(JSONObject.class, "optString", new XC_MethodHook() { // from class: com.bood.hook.GlobalHookManager$initGlobalHooks$4
                protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                    List list;
                    Intrinsics.checkNotNullParameter(param, "param");
                    Object obj = param.args[0];
                    String str = obj instanceof String ? (String) obj : null;
                    if (str == null) {
                        return;
                    }
                    list = GlobalHookManager.jsonOptStringInterceptors;
                    Iterator it = list.iterator();
                    while (it.hasNext()) {
                        try {
                            ((Function2) it.next()).invoke(str, param);
                        } catch (Throwable unused2) {
                        }
                    }
                }
            });
        } catch (Throwable unused2) {
        }
    }
}
