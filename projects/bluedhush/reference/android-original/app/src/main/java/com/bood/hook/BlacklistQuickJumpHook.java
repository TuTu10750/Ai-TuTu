package com.bood.hook;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.lang.reflect.Modifier;
import java.util.Map;
import kotlin.Metadata;
import kotlin.jvm.internal.Intrinsics;
import kotlin.jvm.internal.Ref;

/* compiled from: BlacklistQuickJumpHook.kt */
@Metadata(d1 = {"\u00004\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0010\u0000\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\u0003\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0018\u0010\u0005\u001a\u00020\u00062\u0006\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0002J\u0012\u0010\u000b\u001a\u0004\u0018\u00010\f2\u0006\u0010\t\u001a\u00020\nH\u0002J\u0010\u0010\r\u001a\u00020\u00062\u0006\u0010\u000e\u001a\u00020\u000fH\u0002J\u0010\u0010\u0010\u001a\u00020\u00062\u0006\u0010\u000e\u001a\u00020\u000fH\u0016J\u0010\u0010\u0011\u001a\u00020\u00062\u0006\u0010\t\u001a\u00020\nH\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000¨\u0006\u0012"}, d2 = {"Lcom/bood/hook/BlacklistQuickJumpHook;", "Lcom/bood/hook/BaseHook;", "()V", "TAG", "", "addLongClickToMineTab", "", "homeActivity", "", "context", "Landroid/content/Context;", "findTopActivity", "Landroid/app/Activity;", "hookHomeActivity", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "init", "jumpToBlacklist", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class BlacklistQuickJumpHook implements BaseHook {
    public static final BlacklistQuickJumpHook INSTANCE = new BlacklistQuickJumpHook();
    private static final String TAG = "llhook-BlacklistJump";

    private BlacklistQuickJumpHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            hookHomeActivity(lpparam);
            XposedBridge.log("llhook-BlacklistJump 初始化成功");
        } catch (Throwable th) {
            XposedBridge.log("llhook-BlacklistJump 初始化失败: " + th);
        }
    }

    private final void hookHomeActivity(XC_LoadPackage.LoadPackageParam lpparam) {
        XposedHelpers.findAndHookMethod(XposedHelpers.findClass("com.soft.blued.ui.home.HomeActivity", lpparam.classLoader), "onCreate", new Object[]{Bundle.class, new BlacklistQuickJumpHook$hookHomeActivity$1()});
        XposedBridge.log("llhook-BlacklistJump Hook HomeActivity 成功");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void addLongClickToMineTab(Object homeActivity, final Context context) {
        Object obj;
        try {
            Object objectField = XposedHelpers.getObjectField(homeActivity, "k");
            Map map = objectField instanceof Map ? (Map) objectField : null;
            if (map == null || (obj = map.get("mine")) == null) {
                return;
            }
            Object objectField2 = XposedHelpers.getObjectField(obj, "a");
            ViewGroup viewGroup = objectField2 instanceof ViewGroup ? (ViewGroup) objectField2 : null;
            if (viewGroup == null) {
                return;
            }
            viewGroup.setOnLongClickListener(new View.OnLongClickListener() { // from class: com.bood.hook.BlacklistQuickJumpHook$$ExternalSyntheticLambda0
                @Override // android.view.View.OnLongClickListener
                public final boolean onLongClick(View view) {
                    boolean addLongClickToMineTab$lambda$0;
                    addLongClickToMineTab$lambda$0 = BlacklistQuickJumpHook.addLongClickToMineTab$lambda$0(context, view);
                    return addLongClickToMineTab$lambda$0;
                }
            });
            final Ref.LongRef longRef = new Ref.LongRef();
            viewGroup.setOnTouchListener(new View.OnTouchListener() { // from class: com.bood.hook.BlacklistQuickJumpHook$$ExternalSyntheticLambda1
                @Override // android.view.View.OnTouchListener
                public final boolean onTouch(View view, MotionEvent motionEvent) {
                    boolean addLongClickToMineTab$lambda$2;
                    addLongClickToMineTab$lambda$2 = BlacklistQuickJumpHook.addLongClickToMineTab$lambda$2(Ref.LongRef.this, context, view, motionEvent);
                    return addLongClickToMineTab$lambda$2;
                }
            });
            XposedBridge.log("llhook-BlacklistJump 已为 mine tab 添加长按跳转黑名单");
        } catch (Throwable th) {
            XposedBridge.log("llhook-BlacklistJump addLongClickToMineTab 失败: " + th);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean addLongClickToMineTab$lambda$0(Context context, View view) {
        Intrinsics.checkNotNullParameter(context, "$context");
        try {
            Config.INSTANCE.invalidateCache();
            if (!Config.INSTANCE.isFeatureEnabled("switch_blacklist_quick_jump", context)) {
                return false;
            }
            INSTANCE.jumpToBlacklist(context);
            return true;
        } catch (Throwable th) {
            XposedBridge.log("llhook-BlacklistJump 跳转黑名单失败: " + th);
            return false;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean addLongClickToMineTab$lambda$2(Ref.LongRef lastClickTime, Context context, View view, MotionEvent motionEvent) {
        Intrinsics.checkNotNullParameter(lastClickTime, "$lastClickTime");
        Intrinsics.checkNotNullParameter(context, "$context");
        boolean z = true;
        if (motionEvent.getAction() == 1) {
            long currentTimeMillis = System.currentTimeMillis();
            if (currentTimeMillis - lastClickTime.element < 400) {
                try {
                    final boolean isFeatureEnabled = Config.INSTANCE.isFeatureEnabled("switch_floating_ui", context);
                    Config config = Config.INSTANCE;
                    if (isFeatureEnabled) {
                        z = false;
                    }
                    config.setFeatureEnabled("switch_floating_ui", z, context);
                    Config.INSTANCE.invalidateCache();
                    Toast.makeText(context, "悬浮窗已".concat(!isFeatureEnabled ? "开启" : "关闭"), 0).show();
                    final Activity findTopActivity = INSTANCE.findTopActivity(context);
                    if (findTopActivity != null) {
                        findTopActivity.runOnUiThread(new Runnable() { // from class: com.bood.hook.BlacklistQuickJumpHook$$ExternalSyntheticLambda2
                            @Override // java.lang.Runnable
                            public final void run() {
                                BlacklistQuickJumpHook.addLongClickToMineTab$lambda$2$lambda$1(findTopActivity, isFeatureEnabled);
                            }
                        });
                    }
                } catch (Throwable unused) {
                }
            }
            lastClickTime.element = currentTimeMillis;
        }
        return false;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void addLongClickToMineTab$lambda$2$lambda$1(Activity activity, boolean z) {
        FloatingUI.INSTANCE.toggleFloatingButton(activity, !z);
    }

    private final void jumpToBlacklist(Context context) {
        Method method;
        try {
            Class findClass = XposedHelpers.findClass("com.blued.android.core.ui.TerminalActivity", context.getClassLoader());
            Class findClass2 = XposedHelpers.findClass("com.soft.blued.ui.setting.fragment.BlacklistFragment", context.getClassLoader());
            Method[] declaredMethods = findClass.getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods, "getDeclaredMethods(...)");
            Method[] methodArr = declaredMethods;
            int length = methodArr.length;
            int i = 0;
            while (true) {
                if (i >= length) {
                    method = null;
                    break;
                }
                method = methodArr[i];
                Method method2 = method;
                if (Modifier.isStatic(method2.getModifiers()) && method2.getParameterTypes().length == 3 && Intrinsics.areEqual(method2.getParameterTypes()[0], Context.class) && Intrinsics.areEqual(method2.getParameterTypes()[1], Class.class) && Intrinsics.areEqual(method2.getParameterTypes()[2], Bundle.class) && Intrinsics.areEqual(method2.getReturnType(), Void.TYPE)) {
                    break;
                } else {
                    i++;
                }
            }
            Method method3 = method;
            if (method3 != null) {
                method3.setAccessible(true);
                method3.invoke(null, context, findClass2, null);
                Toast.makeText(context, "跳转到黑名单", 0).show();
            } else {
                Intent intent = new Intent(context, (Class<?>) findClass);
                intent.putExtra("fragment_class", findClass2.getName());
                intent.addFlags(268435456);
                context.startActivity(intent);
                Toast.makeText(context, "跳转到黑名单", 0).show();
            }
        } catch (Throwable th) {
            XposedBridge.log("llhook-BlacklistJump jumpToBlacklist 失败: " + th);
            try {
                Intent intent2 = new Intent();
                intent2.setClassName(context, "com.blued.android.core.ui.TerminalActivity");
                intent2.putExtra("fragment_class", "com.soft.blued.ui.setting.fragment.BlacklistFragment");
                intent2.addFlags(268435456);
                context.startActivity(intent2);
                Toast.makeText(context, "跳转到黑名单", 0).show();
            } catch (Throwable th2) {
                XposedBridge.log("llhook-BlacklistJump jumpToBlacklist 降级也失败: " + th2);
                Toast.makeText(context, "跳转失败: " + th2.getMessage(), 0).show();
            }
        }
    }

    private final Activity findTopActivity(Context context) {
        try {
            Class<?> cls = Class.forName("android.app.ActivityThread");
            Object invoke = cls.getMethod("currentActivityThread", new Class[0]).invoke(null, new Object[0]);
            Field declaredField = cls.getDeclaredField("mActivities");
            declaredField.setAccessible(true);
            Object obj = declaredField.get(invoke);
            Intrinsics.checkNotNull(obj, "null cannot be cast to non-null type kotlin.collections.Map<*, *>");
            for (Object obj2 : ((Map) obj).values()) {
                if (obj2 != null) {
                    Field declaredField2 = obj2.getClass().getDeclaredField("activity");
                    declaredField2.setAccessible(true);
                    Object obj3 = declaredField2.get(obj2);
                    Activity activity = obj3 instanceof Activity ? (Activity) obj3 : null;
                    if (activity != null && !activity.isFinishing() && Intrinsics.areEqual(activity.getPackageName(), context.getPackageName())) {
                        return activity;
                    }
                }
            }
        } catch (Throwable unused) {
        }
        return null;
    }
}
