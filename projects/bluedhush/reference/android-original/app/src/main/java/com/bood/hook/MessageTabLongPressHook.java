package com.bood.hook;

import android.content.Context;
import android.os.Bundle;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.core.app.NotificationCompat;
import com.bood.hook.Config;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import java.lang.reflect.Modifier;
import java.util.Map;
import kotlin.Metadata;
import kotlin.jvm.internal.Intrinsics;

/* compiled from: MessageTabLongPressHook.kt */
@Metadata(d1 = {"\u0000.\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0010\u0000\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0007\n\u0002\u0018\u0002\n\u0002\b\u0003\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0018\u0010\u0005\u001a\u00020\u00062\u0006\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0002J\u001a\u0010\u000b\u001a\u00020\u00062\u0006\u0010\t\u001a\u00020\n2\b\u0010\u0007\u001a\u0004\u0018\u00010\bH\u0002J\u001a\u0010\f\u001a\u0004\u0018\u00010\b2\u0006\u0010\r\u001a\u00020\b2\u0006\u0010\u000e\u001a\u00020\u0004H\u0002J\u0012\u0010\u000f\u001a\u00020\u00062\b\u0010\u0007\u001a\u0004\u0018\u00010\bH\u0002J\u0010\u0010\u0010\u001a\u00020\u00062\u0006\u0010\u0011\u001a\u00020\u0012H\u0002J\u0010\u0010\u0013\u001a\u00020\u00062\u0006\u0010\u0011\u001a\u00020\u0012H\u0016J\u001c\u0010\u0014\u001a\u00020\u00062\u0006\u0010\t\u001a\u00020\n2\n\b\u0002\u0010\u0007\u001a\u0004\u0018\u00010\bH\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000¨\u0006\u0015"}, d2 = {"Lcom/bood/hook/MessageTabLongPressHook;", "Lcom/bood/hook/BaseHook;", "()V", "TAG", "", "addLongClickToMsgTab", "", "homeActivity", "", "context", "Landroid/content/Context;", "clearVisitorUnreadState", "getObjectFieldSafely", "instance", "fieldName", "hideMineTabDot", "hookHomeActivity", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "init", "jumpToTourist", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class MessageTabLongPressHook implements BaseHook {
    public static final MessageTabLongPressHook INSTANCE = new MessageTabLongPressHook();
    private static final String TAG = "llhook-MessageTabJump";

    private MessageTabLongPressHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            hookHomeActivity(lpparam);
            XposedBridge.log("llhook-MessageTabJump 初始化成功");
        } catch (Throwable th) {
            XposedBridge.log("llhook-MessageTabJump 初始化失败: " + th);
        }
    }

    private final void hookHomeActivity(XC_LoadPackage.LoadPackageParam lpparam) {
        Class findClassIfExists = XposedHelpers.findClassIfExists("com.soft.blued.ui.home.HomeActivity", lpparam.classLoader);
        if (findClassIfExists == null) {
            findClassIfExists = XposedHelpers.findClassIfExists("com.soft.blued.p1095ui.home.HomeActivity", lpparam.classLoader);
        }
        if (findClassIfExists == null) {
            return;
        }
        XposedHelpers.findAndHookMethod(findClassIfExists, "onCreate", new Object[]{Bundle.class, new MessageTabLongPressHook$hookHomeActivity$1()});
        XposedBridge.log("llhook-MessageTabJump Hook HomeActivity 成功");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void addLongClickToMsgTab(final Object homeActivity, final Context context) {
        try {
            Object objectFieldSafely = getObjectFieldSafely(homeActivity, "k");
            Map map = objectFieldSafely instanceof Map ? (Map) objectFieldSafely : null;
            if (map == null) {
                Object objectFieldSafely2 = getObjectFieldSafely(homeActivity, "f105365k");
                map = objectFieldSafely2 instanceof Map ? (Map) objectFieldSafely2 : null;
                if (map == null) {
                    return;
                }
            }
            Object obj = map.get(NotificationCompat.CATEGORY_MESSAGE);
            if (obj == null) {
                return;
            }
            Object objectFieldSafely3 = getObjectFieldSafely(obj, "a");
            ViewGroup viewGroup = objectFieldSafely3 instanceof ViewGroup ? (ViewGroup) objectFieldSafely3 : null;
            if (viewGroup == null) {
                Object objectFieldSafely4 = getObjectFieldSafely(obj, "f105407a");
                ViewGroup viewGroup2 = objectFieldSafely4 instanceof ViewGroup ? (ViewGroup) objectFieldSafely4 : null;
                if (viewGroup2 == null) {
                    return;
                } else {
                    viewGroup = viewGroup2;
                }
            }
            viewGroup.setOnLongClickListener(new View.OnLongClickListener() { // from class: com.bood.hook.MessageTabLongPressHook$$ExternalSyntheticLambda0
                @Override // android.view.View.OnLongClickListener
                public final boolean onLongClick(View view) {
                    boolean addLongClickToMsgTab$lambda$0;
                    addLongClickToMsgTab$lambda$0 = MessageTabLongPressHook.addLongClickToMsgTab$lambda$0(context, homeActivity, view);
                    return addLongClickToMsgTab$lambda$0;
                }
            });
            XposedBridge.log("llhook-MessageTabJump 已为 msg tab 添加长按跳转来访界面");
        } catch (Throwable th) {
            XposedBridge.log("llhook-MessageTabJump addLongClickToMsgTab 失败: " + th);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean addLongClickToMsgTab$lambda$0(Context context, Object homeActivity, View view) {
        Intrinsics.checkNotNullParameter(context, "$context");
        Intrinsics.checkNotNullParameter(homeActivity, "$homeActivity");
        try {
            INSTANCE.jumpToTourist(context, homeActivity);
            return true;
        } catch (Throwable th) {
            XposedBridge.log("llhook-MessageTabJump 跳转来访界面失败: " + th);
            return false;
        }
    }

    private final void clearVisitorUnreadState(Context context, Object homeActivity) {
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists(Config.TargetClasses.CHAT_MANAGER, context.getClassLoader());
            if (findClassIfExists != null) {
                Object callStaticMethod = XposedHelpers.callStaticMethod(findClassIfExists, "getInstance", new Object[0]);
                Class cls = Short.TYPE;
                Intrinsics.checkNotNull(cls);
                Class cls2 = Long.TYPE;
                Intrinsics.checkNotNull(cls2);
                Class cls3 = Boolean.TYPE;
                Intrinsics.checkNotNull(cls3);
                XposedHelpers.callMethod(callStaticMethod, "deleteSession", new Class[]{cls, cls2, cls3}, new Object[]{(short) 1, 4L, true});
                XposedBridge.log("llhook-MessageTabJump ChatManager.deleteSession(1, 4, true) 成功");
            }
        } catch (Throwable th) {
            XposedBridge.log("llhook-MessageTabJump ChatManager.deleteSession 失败: " + th);
        }
        try {
            Class findClassIfExists2 = XposedHelpers.findClassIfExists("com.jeremyliao.liveeventbus.LiveEventBus", context.getClassLoader());
            if (findClassIfExists2 != null) {
                XposedHelpers.callMethod(XposedHelpers.callStaticMethod(findClassIfExists2, "get", new Class[]{String.class}, new Object[]{"EVENT_HIDE_HOME_TAB_DOT"}), "post", new Object[]{"mine"});
                XposedBridge.log("llhook-MessageTabJump LiveEventBus hide mine tab dot 成功");
            }
        } catch (Throwable th2) {
            XposedBridge.log("llhook-MessageTabJump LiveEventBus 发送失败: " + th2);
        }
        hideMineTabDot(homeActivity);
    }

    private final void hideMineTabDot(Object homeActivity) {
        if (homeActivity == null) {
            return;
        }
        try {
            Object objectFieldSafely = getObjectFieldSafely(homeActivity, "k");
            View view = null;
            Map map = objectFieldSafely instanceof Map ? (Map) objectFieldSafely : null;
            if (map == null) {
                Object objectFieldSafely2 = getObjectFieldSafely(homeActivity, "f105365k");
                map = objectFieldSafely2 instanceof Map ? (Map) objectFieldSafely2 : null;
                if (map == null) {
                    return;
                }
            }
            Object obj = map.get("mine");
            if (obj == null) {
                return;
            }
            Object objectFieldSafely3 = getObjectFieldSafely(obj, "j");
            View view2 = objectFieldSafely3 instanceof View ? (View) objectFieldSafely3 : null;
            if (view2 == null) {
                Object objectFieldSafely4 = getObjectFieldSafely(obj, "f105416j");
                if (objectFieldSafely4 instanceof View) {
                    view = (View) objectFieldSafely4;
                }
            } else {
                view = view2;
            }
            if (view != null) {
                view.setVisibility(4);
                XposedBridge.log("llhook-MessageTabJump [策略5] 直接设置 mine tab dotView INVISIBLE 成功");
            } else {
                XposedBridge.log("llhook-MessageTabJump [策略5] 未找到 mine tab 红点 View");
            }
        } catch (Throwable th) {
            XposedBridge.log("llhook-MessageTabJump [策略5] 隐藏 mine tab 小红点失败: " + th);
        }
    }

    private final Object getObjectFieldSafely(Object instance, String fieldName) {
        try {
            return XposedHelpers.getObjectField(instance, fieldName);
        } catch (Throwable unused) {
            return null;
        }
    }

    static /* synthetic */ void jumpToTourist$default(MessageTabLongPressHook messageTabLongPressHook, Context context, Object obj, int i, Object obj2) {
        if ((i & 2) != 0) {
            obj = null;
        }
        messageTabLongPressHook.jumpToTourist(context, obj);
    }

    private final void jumpToTourist(Context context, Object homeActivity) {
        Method method;
        try {
            clearVisitorUnreadState(context, homeActivity);
            Class findClassIfExists = XposedHelpers.findClassIfExists("com.blued.android.core.ui.TerminalActivity", context.getClassLoader());
            if (findClassIfExists == null) {
                findClassIfExists = XposedHelpers.findClassIfExists("com.blued.android.core.p223ui.TerminalActivity", context.getClassLoader());
            }
            if (findClassIfExists == null) {
                throw new ClassNotFoundException("TerminalActivity not found");
            }
            XposedBridge.log("llhook-MessageTabJump 找到 TerminalActivity: " + findClassIfExists.getName());
            Class findClassIfExists2 = XposedHelpers.findClassIfExists("com.soft.blued.ui.find.fragment.VisitHistoryFragment", context.getClassLoader());
            if (findClassIfExists2 == null) {
                findClassIfExists2 = XposedHelpers.findClassIfExists("com.soft.blued.p1095ui.find.fragment.VisitHistoryFragment", context.getClassLoader());
            }
            if (findClassIfExists2 == null) {
                throw new ClassNotFoundException("VisitHistoryFragment not found");
            }
            XposedBridge.log("llhook-MessageTabJump 找到 VisitHistoryFragment: " + findClassIfExists2.getName());
            Method[] declaredMethods = findClassIfExists.getDeclaredMethods();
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
                XposedBridge.log("llhook-MessageTabJump 找到跳转方法: " + method3.getName());
                method3.setAccessible(true);
                method3.invoke(null, context, findClassIfExists2, null);
                XposedBridge.log("llhook-MessageTabJump 通过反射方法跳转成功");
                Toast.makeText(context, "跳转到来访界面", 0).show();
            }
        } catch (Throwable th) {
            XposedBridge.log("llhook-MessageTabJump jumpToTourist 全部方式失败: " + th);
            Toast.makeText(context, "跳转失败: " + th.getMessage(), 0).show();
        }
    }
}
