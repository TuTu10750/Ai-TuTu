package com.bood.hook;

import androidx.constraintlayout.widget.ConstraintLayout;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Field;
import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Method;
import kotlin.Metadata;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;

/* compiled from: ClearTagsCacheHook.kt */
@Metadata(d1 = {"\u00000\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0002\b\u0002\n\u0002\u0010\u0003\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0000\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\b\u0010\t\u001a\u00020\nH\u0002J\u0010\u0010\u000b\u001a\u00020\u00042\u0006\u0010\f\u001a\u00020\rH\u0002J\u0010\u0010\u000e\u001a\u00020\n2\u0006\u0010\u000f\u001a\u00020\u0010H\u0016R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u0010\u0010\u0007\u001a\u0004\u0018\u00010\bX\u0082\u000e¢\u0006\u0002\n\u0000¨\u0006\u0011"}, d2 = {"Lcom/bood/hook/ClearTagsCacheHook;", "Lcom/bood/hook/BaseHook;", "()V", "KEY_TAGS_DATA", "", "KEY_TAGS_UPDATE_DAY", "TAG", "classLoader", "Ljava/lang/ClassLoader;", "clearTagsManagerCache", "", "getRootCause", "e", "", "init", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class ClearTagsCacheHook implements BaseHook {
    public static final ClearTagsCacheHook INSTANCE = new ClearTagsCacheHook();
    private static final String KEY_TAGS_DATA = "user_tags_data";
    private static final String KEY_TAGS_UPDATE_DAY = "user_tags_update_day";
    private static final String TAG = "llhook-ClearTagsCache";
    private static ClassLoader classLoader;

    private ClearTagsCacheHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            classLoader = lpparam.classLoader;
            Class<?> loadClass = lpparam.classLoader.loadClass("android.app.Application");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.ClearTagsCacheHook$init$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onCreate"));
                }
            }), ClearTagsCacheHook$init$2.INSTANCE);
            XposedBridge.log("llhook-ClearTagsCache: 标签缓存清除模块已部署！");
        } catch (Throwable th) {
            XposedBridge.log("llhook-ClearTagsCache: 标签缓存清除模块加载失败: " + getRootCause(th));
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final String getRootCause(Throwable e) {
        Class<?> cls;
        if (e instanceof InvocationTargetException) {
            e = e.getCause();
        }
        return ((e == null || (cls = e.getClass()) == null) ? null : cls.getSimpleName()) + ": " + (e != null ? e.getMessage() : null);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void clearTagsManagerCache() {
        Field field;
        ClassLoader classLoader2 = classLoader;
        Class<?> loadClass = classLoader2 != null ? classLoader2.loadClass("com.blued.android.module.common.user.TagsManager") : null;
        if (loadClass == null) {
            XposedBridge.log("llhook-ClearTagsCache: 未找到TagsManager类");
            return;
        }
        Field[] declaredFields = loadClass.getDeclaredFields();
        Intrinsics.checkNotNullExpressionValue(declaredFields, "getDeclaredFields(...)");
        int length = declaredFields.length;
        int i = 0;
        while (true) {
            if (i >= length) {
                field = null;
                break;
            }
            field = declaredFields[i];
            if (Intrinsics.areEqual(field.getType(), loadClass)) {
                break;
            } else {
                i++;
            }
        }
        if (field == null) {
            XposedBridge.log("llhook-ClearTagsCache: 未找到TagsManager单例字段");
            return;
        }
        field.setAccessible(true);
        if (field.get(null) == null) {
            XposedBridge.log("llhook-ClearTagsCache: TagsManager实例为空");
            return;
        }
        Field[] declaredFields2 = loadClass.getDeclaredFields();
        Intrinsics.checkNotNullExpressionValue(declaredFields2, "getDeclaredFields(...)");
        Field field2 = null;
        for (Field field3 : declaredFields2) {
            String name = field3.getType().getName();
            Intrinsics.checkNotNull(name);
            if (!StringsKt.contains$default((CharSequence) name, (CharSequence) "UserTagAll", false, 2, (Object) null) && ((Intrinsics.areEqual(field3.getType(), Long.TYPE) || Intrinsics.areEqual(field3.getType(), Long.TYPE)) && !Intrinsics.areEqual(field3.getName(), "serialVersionUID"))) {
                field2 = field3;
            }
        }
        if (field2 != null) {
            field2.setAccessible(true);
            Object obj = field2.get(null);
            field2.set(null, 0L);
            XposedBridge.log("llhook-ClearTagsCache: 已重置更新时间戳字段: " + field2.getName() + " (旧值: " + obj + ")");
            XposedBridge.log("llhook-ClearTagsCache: 已完成，TagsManager将在下次访问时自动刷新标签数据");
            return;
        }
        XposedBridge.log("llhook-ClearTagsCache: 未找到更新时间戳字段");
    }
}
