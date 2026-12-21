package com.bood.hook;

import android.graphics.Bitmap;
import android.util.Log;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.core.app.NotificationCompat;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import java.util.LinkedHashSet;
import java.util.Set;
import kotlin.Metadata;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: MapHdAvatarHook.kt */
@Metadata(d1 = {"\u0000,\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0000\n\u0002\u0010#\n\u0000\n\u0002\u0010\u000b\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0006\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\t\u001a\u00020\n2\u0006\u0010\u000b\u001a\u00020\fH\u0002J\u0010\u0010\r\u001a\u00020\n2\u0006\u0010\u000b\u001a\u00020\fH\u0002J\u0010\u0010\u000e\u001a\u00020\n2\u0006\u0010\u000b\u001a\u00020\fH\u0002J\u0010\u0010\u000f\u001a\u00020\n2\u0006\u0010\u000b\u001a\u00020\fH\u0016J\u0010\u0010\u0010\u001a\u00020\n2\u0006\u0010\u0011\u001a\u00020\u0004H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u0014\u0010\u0005\u001a\b\u0012\u0004\u0012\u00020\u00040\u0006X\u0082\u0004¢\u0006\u0002\n\u0000R\u000e\u0010\u0007\u001a\u00020\bX\u0082\u000e¢\u0006\u0002\n\u0000¨\u0006\u0012"}, d2 = {"Lcom/bood/hook/MapHdAvatarHook;", "Lcom/bood/hook/BaseHook;", "()V", "TAG", "", "hookStatus", "", "inMapPage", "", "hookBlurTransformation", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "hookFastBlur", "hookMapFragmentLifecycle", "init", "log", NotificationCompat.CATEGORY_MESSAGE, "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class MapHdAvatarHook implements BaseHook {
    private static final String TAG = "llhook-MapHdAvatar";
    private static volatile boolean inMapPage;
    public static final MapHdAvatarHook INSTANCE = new MapHdAvatarHook();
    private static final Set<String> hookStatus = new LinkedHashSet();

    private MapHdAvatarHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        log("开始初始化（仅客户端模糊拦截，服务端模糊无法绕过）");
        hookMapFragmentLifecycle(lpparam);
        hookBlurTransformation(lpparam);
        hookFastBlur(lpparam);
        log("初始化完成，已注册策略: " + hookStatus);
        log("注意：服务端根据VIP token返回fuzzy_前缀的模糊头像URL，客户端无法绕过");
    }

    private final void hookMapFragmentLifecycle(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class findClass = XposedHelpers.findClass("com.soft.blued.ui.find.fragment.FindSearchMapFragment", lpparam.classLoader);
            XposedHelpers.findAndHookMethod(findClass, "onResume", new Object[]{new XC_MethodHook() { // from class: com.bood.hook.MapHdAvatarHook$hookMapFragmentLifecycle$1
                protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    MapHdAvatarHook mapHdAvatarHook = MapHdAvatarHook.INSTANCE;
                    MapHdAvatarHook.inMapPage = true;
                    MapHdAvatarHook.INSTANCE.log("进入地图页面");
                }
            }});
            XposedHelpers.findAndHookMethod(findClass, "onStop", new Object[]{new XC_MethodHook() { // from class: com.bood.hook.MapHdAvatarHook$hookMapFragmentLifecycle$2
                protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    MapHdAvatarHook mapHdAvatarHook = MapHdAvatarHook.INSTANCE;
                    MapHdAvatarHook.inMapPage = false;
                    MapHdAvatarHook.INSTANCE.log("离开地图页面");
                }
            }});
            hookStatus.add("生命周期");
        } catch (Throwable th) {
            log("生命周期Hook注册失败: " + th);
        }
    }

    private final void hookBlurTransformation(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Method[] declaredMethods = XposedHelpers.findClass("com.blued.android.core.image.transform.BlurTransformation", lpparam.classLoader).getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods, "getDeclaredMethods(...)");
            for (Method method : declaredMethods) {
                if (Intrinsics.areEqual(method.getName(), "transform") && method.getParameterTypes().length == 4) {
                    XposedBridge.hookMethod(method, new XC_MethodHook() { // from class: com.bood.hook.MapHdAvatarHook$hookBlurTransformation$1
                        protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                            boolean z;
                            Intrinsics.checkNotNullParameter(param, "param");
                            z = MapHdAvatarHook.inMapPage;
                            if (z) {
                                Object obj = param.args[1];
                                Bitmap bitmap = obj instanceof Bitmap ? (Bitmap) obj : null;
                                if (bitmap == null) {
                                    return;
                                }
                                param.setResult(bitmap);
                                MapHdAvatarHook.INSTANCE.log("BlurTransformation已拦截");
                            }
                        }
                    });
                }
            }
            hookStatus.add("BlurTransformation");
        } catch (Throwable th) {
            log("策略(BlurTransformation)注册失败: " + th);
        }
    }

    private final void hookFastBlur(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Method[] declaredMethods = XposedHelpers.findClass("com.blued.android.core.image.util.FastBlur", lpparam.classLoader).getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods, "getDeclaredMethods(...)");
            for (Method method : declaredMethods) {
                Class<?>[] parameterTypes = method.getParameterTypes();
                if (parameterTypes.length == 3 && Intrinsics.areEqual(parameterTypes[0], Bitmap.class) && Intrinsics.areEqual(parameterTypes[1], Integer.TYPE) && Intrinsics.areEqual(parameterTypes[2], Boolean.TYPE)) {
                    XposedBridge.hookMethod(method, new XC_MethodHook() { // from class: com.bood.hook.MapHdAvatarHook$hookFastBlur$1
                        protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                            boolean z;
                            Intrinsics.checkNotNullParameter(param, "param");
                            z = MapHdAvatarHook.inMapPage;
                            if (z) {
                                Object obj = param.args[0];
                                Intrinsics.checkNotNull(obj, "null cannot be cast to non-null type android.graphics.Bitmap");
                                Bitmap bitmap = (Bitmap) obj;
                                Object obj2 = param.args[2];
                                Intrinsics.checkNotNull(obj2, "null cannot be cast to non-null type kotlin.Boolean");
                                if (!((Boolean) obj2).booleanValue()) {
                                    bitmap = bitmap.copy(bitmap.getConfig(), true);
                                }
                                param.setResult(bitmap);
                                MapHdAvatarHook.INSTANCE.log("FastBlur已拦截");
                            }
                        }
                    });
                }
            }
            hookStatus.add("FastBlur");
        } catch (Throwable th) {
            log("策略(FastBlur)注册失败: " + th);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void log(String msg) {
        XposedBridge.log("llhook-MapHdAvatar " + msg);
        Log.d(TAG, msg);
    }
}
