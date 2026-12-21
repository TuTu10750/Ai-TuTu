package com.bood.hook;

import android.app.Activity;
import android.app.AlertDialog;
import android.app.AndroidAppHelper;
import android.content.Context;
import android.content.DialogInterface;
import android.content.SharedPreferences;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.core.app.NotificationCompat;
import com.bood.hook.Config;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.Regex;
import org.json.JSONObject;

/* compiled from: PrivateAlbumGrantHook.kt */
@Metadata(d1 = {"\u0000L\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\t\n\u0000\n\u0002\u0010\u000e\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0002\b\t\n\u0002\u0010\u000b\n\u0002\b\u0006\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\u0002\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u000e\u001a\u00020\u000f2\u0006\u0010\u0010\u001a\u00020\bH\u0002J\u0010\u0010\u0011\u001a\u00020\u000f2\u0006\u0010\u0010\u001a\u00020\bH\u0002J \u0010\u0012\u001a\u00020\u000f2\u0006\u0010\u0010\u001a\u00020\b2\u0006\u0010\u0013\u001a\u00020\u00062\u0006\u0010\u0014\u001a\u00020\u0006H\u0002J \u0010\u0015\u001a\u00020\u000f2\u0006\u0010\u0010\u001a\u00020\b2\u0006\u0010\u0013\u001a\u00020\u00062\u0006\u0010\u0014\u001a\u00020\u0006H\u0002J\u0010\u0010\u0016\u001a\u00020\u000f2\u0006\u0010\u0010\u001a\u00020\bH\u0002J \u0010\u0017\u001a\u00020\u000f2\u0006\u0010\u0010\u001a\u00020\b2\u0006\u0010\u0013\u001a\u00020\u00062\u0006\u0010\u0018\u001a\u00020\u0019H\u0002J\b\u0010\u001a\u001a\u00020\u0006H\u0002J\n\u0010\u001b\u001a\u0004\u0018\u00010\u0006H\u0002J\n\u0010\u001c\u001a\u0004\u0018\u00010\u0006H\u0002J\n\u0010\u001d\u001a\u0004\u0018\u00010\u0006H\u0002J\u0010\u0010\u001e\u001a\u00020\u000f2\u0006\u0010\u001f\u001a\u00020 H\u0002J\u0010\u0010!\u001a\u00020\u000f2\u0006\u0010\u001f\u001a\u00020 H\u0016J\u0010\u0010\"\u001a\u00020\u00192\u0006\u0010#\u001a\u00020$H\u0002J\u0010\u0010%\u001a\u00020\u000f2\u0006\u0010\u0010\u001a\u00020\bH\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0006X\u0082T¢\u0006\u0002\n\u0000R\u0010\u0010\u0007\u001a\u0004\u0018\u00010\bX\u0082\u000e¢\u0006\u0002\n\u0000R\u0010\u0010\t\u001a\u0004\u0018\u00010\nX\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u000b\u001a\u00020\u0004X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\f\u001a\u00020\rX\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006&"}, d2 = {"Lcom/bood/hook/PrivateAlbumGrantHook;", "Lcom/bood/hook/BaseHook;", "()V", "DOUBLE_CLICK_INTERVAL", "", "TAG", "", "currentActivity", "Landroid/app/Activity;", "currentFragmentInstance", "", "lastGiftClickTime", "mainHandler", "Landroid/os/Handler;", "bindGiftDoubleClick", "", "activity", "confirmCleanAllAuthorized", "confirmGrantAlbum", "targetUid", "targetName", "confirmRevokeAlbum", "executeCleanAllAuthorized", "executeGrantAlbum", "grant", "", "extractTargetName", "extractTargetUid", "getCurrentUid", "getUidFromPrefs", "hookChatFragment", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "init", "isDarkMode", "context", "Landroid/content/Context;", "showActionMenu", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class PrivateAlbumGrantHook implements BaseHook {
    private static final long DOUBLE_CLICK_INTERVAL = 350;
    private static final String TAG = "llhook-PrivateAlbumGrant";
    private static volatile Activity currentActivity;
    private static volatile Object currentFragmentInstance;
    private static long lastGiftClickTime;
    public static final PrivateAlbumGrantHook INSTANCE = new PrivateAlbumGrantHook();
    private static final Handler mainHandler = new Handler(Looper.getMainLooper());

    private PrivateAlbumGrantHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            hookChatFragment(lpparam);
            XposedBridge.log("llhook-PrivateAlbumGrant: PrivateAlbumGrantHook 初始化成功");
        } catch (Throwable th) {
            XposedBridge.log("llhook-PrivateAlbumGrant: 初始化失败: " + th.getMessage());
        }
    }

    private final void hookChatFragment(XC_LoadPackage.LoadPackageParam lpparam) {
        Class<?> loadClass = lpparam.classLoader.loadClass(Config.TargetClasses.MSG_CHATTING_FRAGMENT);
        Intrinsics.checkNotNull(loadClass);
        HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.PrivateAlbumGrantHook$hookChatFragment$1
            @Override // kotlin.jvm.functions.Function1
            public final Boolean invoke(Method findMethod) {
                Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onResume"));
            }
        }), PrivateAlbumGrantHook$hookChatFragment$2.INSTANCE);
        HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.PrivateAlbumGrantHook$hookChatFragment$3
            @Override // kotlin.jvm.functions.Function1
            public final Boolean invoke(Method findMethod) {
                Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onPause"));
            }
        }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.PrivateAlbumGrantHook$hookChatFragment$4
            @Override // kotlin.jvm.functions.Function1
            public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                invoke2(methodHookParam);
                return Unit.INSTANCE;
            }

            /* renamed from: invoke, reason: avoid collision after fix types in other method */
            public final void invoke2(XC_MethodHook.MethodHookParam it) {
                Intrinsics.checkNotNullParameter(it, "it");
                PrivateAlbumGrantHook privateAlbumGrantHook = PrivateAlbumGrantHook.INSTANCE;
                PrivateAlbumGrantHook.currentFragmentInstance = null;
                PrivateAlbumGrantHook privateAlbumGrantHook2 = PrivateAlbumGrantHook.INSTANCE;
                PrivateAlbumGrantHook.currentActivity = null;
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void bindGiftDoubleClick(final Activity activity) {
        ViewGroup viewGroup = (ViewGroup) activity.findViewById(android.R.id.content);
        if (viewGroup == null) {
            return;
        }
        int identifier = activity.getResources().getIdentifier("bt_gift", "id", activity.getPackageName());
        if (identifier == 0) {
            XposedBridge.log("llhook-PrivateAlbumGrant: 未找到 bt_gift 资源ID");
            return;
        }
        View findViewById = viewGroup.findViewById(identifier);
        if (findViewById == null) {
            XposedBridge.log("llhook-PrivateAlbumGrant: 未找到 bt_gift 视图");
            return;
        }
        if (Intrinsics.areEqual(findViewById.getTag(2131361944), "clean_bound")) {
            return;
        }
        findViewById.setTag(2131361944, "clean_bound");
        final View.OnClickListener onClickListener = null;
        try {
            Field declaredField = View.class.getDeclaredField("mListenerInfo");
            declaredField.setAccessible(true);
            Object obj = declaredField.get(findViewById);
            if (obj != null) {
                Field declaredField2 = obj.getClass().getDeclaredField("mOnClickListener");
                declaredField2.setAccessible(true);
                Object obj2 = declaredField2.get(obj);
                if (obj2 instanceof View.OnClickListener) {
                    onClickListener = (View.OnClickListener) obj2;
                }
            }
        } catch (Throwable th) {
            XposedBridge.log("llhook-PrivateAlbumGrant: 获取bt_gift原始监听器失败: " + th.getMessage());
        }
        findViewById.setOnLongClickListener(new View.OnLongClickListener() { // from class: com.bood.hook.PrivateAlbumGrantHook$$ExternalSyntheticLambda8
            @Override // android.view.View.OnLongClickListener
            public final boolean onLongClick(View view) {
                boolean bindGiftDoubleClick$lambda$1;
                bindGiftDoubleClick$lambda$1 = PrivateAlbumGrantHook.bindGiftDoubleClick$lambda$1(activity, view);
                return bindGiftDoubleClick$lambda$1;
            }
        });
        findViewById.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.PrivateAlbumGrantHook$$ExternalSyntheticLambda9
            @Override // android.view.View.OnClickListener
            public final void onClick(View view) {
                PrivateAlbumGrantHook.bindGiftDoubleClick$lambda$3(activity, onClickListener, view);
            }
        });
        XposedBridge.log("llhook-PrivateAlbumGrant: bt_gift 已绑定（长按=相册菜单，双击=清空可见用户）");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean bindGiftDoubleClick$lambda$1(Activity activity, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        INSTANCE.showActionMenu(activity);
        return true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void bindGiftDoubleClick$lambda$3(Activity activity, final View.OnClickListener onClickListener, final View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        final long currentTimeMillis = System.currentTimeMillis();
        if (currentTimeMillis - lastGiftClickTime < DOUBLE_CLICK_INTERVAL) {
            PrivateAlbumGrantHook privateAlbumGrantHook = INSTANCE;
            lastGiftClickTime = 0L;
            privateAlbumGrantHook.confirmCleanAllAuthorized(activity);
        } else {
            lastGiftClickTime = currentTimeMillis;
            mainHandler.postDelayed(new Runnable() { // from class: com.bood.hook.PrivateAlbumGrantHook$$ExternalSyntheticLambda2
                @Override // java.lang.Runnable
                public final void run() {
                    PrivateAlbumGrantHook.bindGiftDoubleClick$lambda$3$lambda$2(currentTimeMillis, onClickListener, view);
                }
            }, DOUBLE_CLICK_INTERVAL);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void bindGiftDoubleClick$lambda$3$lambda$2(long j, View.OnClickListener onClickListener, View view) {
        if (lastGiftClickTime != j || onClickListener == null) {
            return;
        }
        onClickListener.onClick(view);
    }

    private final void confirmCleanAllAuthorized(Activity activity) {
        executeCleanAllAuthorized(activity);
    }

    private final void executeCleanAllAuthorized(final Activity activity) {
        final String currentUid = getCurrentUid();
        String str = currentUid;
        if (str == null || str.length() == 0) {
            Toast.makeText(activity, "获取自己的UID失败，请确保已登录", 0).show();
            return;
        }
        final String authToken$default = Config.getAuthToken$default(Config.INSTANCE, null, 1, null);
        if (authToken$default.length() == 0) {
            Toast.makeText(activity, "获取认证Token失败，请先打开任意页面刷新Token", 0).show();
        } else {
            new Thread(new Runnable() { // from class: com.bood.hook.PrivateAlbumGrantHook$$ExternalSyntheticLambda5
                @Override // java.lang.Runnable
                public final void run() {
                    PrivateAlbumGrantHook.executeCleanAllAuthorized$lambda$8(currentUid, authToken$default, activity);
                }
            }).start();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Code restructure failed: missing block: B:42:0x00e2, code lost:
    
        if (r8 == null) goto L41;
     */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public static final void executeCleanAllAuthorized$lambda$8(java.lang.String r7, java.lang.String r8, final android.app.Activity r9) {
        /*
            Method dump skipped, instructions count: 312
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.PrivateAlbumGrantHook.executeCleanAllAuthorized$lambda$8(java.lang.String, java.lang.String, android.app.Activity):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void executeCleanAllAuthorized$lambda$8$lambda$6(int i, Activity activity, String responseBody) {
        String str;
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(responseBody, "$responseBody");
        if (200 <= i && i < 300) {
            Toast.makeText(activity, "✅ 已清空所有可见用户", 0).show();
            return;
        }
        try {
            JSONObject jSONObject = new JSONObject(responseBody);
            str = jSONObject.optString("message", jSONObject.optString(NotificationCompat.CATEGORY_MESSAGE, "未知错误"));
        } catch (Throwable unused) {
            str = "HTTP " + i;
        }
        Toast.makeText(activity, "❌ 清空失败: " + str, 1).show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void executeCleanAllAuthorized$lambda$8$lambda$7(Activity activity, Throwable e) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(e, "$e");
        Toast.makeText(activity, "❌ 网络请求失败: " + e.getMessage(), 1).show();
    }

    private final boolean isDarkMode(Context context) {
        return (context.getResources().getConfiguration().uiMode & 48) == 32;
    }

    private final void showActionMenu(final Activity activity) {
        final String extractTargetUid = extractTargetUid();
        final String extractTargetName = extractTargetName();
        String str = extractTargetUid;
        if (str == null || str.length() == 0) {
            Toast.makeText(activity, "无法获取当前聊天对象UID", 0).show();
        } else {
            Activity activity2 = activity;
            DialogTheme.INSTANCE.style(new AlertDialog.Builder(activity2, isDarkMode(activity2) ? android.R.style.Theme.DeviceDefault.Dialog.Alert : android.R.style.Theme.DeviceDefault.Light.Dialog.Alert).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "隐私相册", "管理对当前对象的相册授权")).setItems(new String[]{"一键开放相册给 " + extractTargetName, "一键关闭相册给 " + extractTargetName}, new DialogInterface.OnClickListener() { // from class: com.bood.hook.PrivateAlbumGrantHook$$ExternalSyntheticLambda3
                @Override // android.content.DialogInterface.OnClickListener
                public final void onClick(DialogInterface dialogInterface, int i) {
                    PrivateAlbumGrantHook.showActionMenu$lambda$9(activity, extractTargetUid, extractTargetName, dialogInterface, i);
                }
            }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showActionMenu$lambda$9(Activity activity, String str, String targetName, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(targetName, "$targetName");
        if (i == 0) {
            INSTANCE.confirmGrantAlbum(activity, str, targetName);
        } else {
            if (i != 1) {
                return;
            }
            INSTANCE.confirmRevokeAlbum(activity, str, targetName);
        }
    }

    private final void confirmGrantAlbum(Activity activity, String targetUid, String targetName) {
        executeGrantAlbum(activity, targetUid, true);
    }

    private final void confirmRevokeAlbum(Activity activity, String targetUid, String targetName) {
        executeGrantAlbum(activity, targetUid, false);
    }

    private final void executeGrantAlbum(final Activity activity, final String targetUid, final boolean grant) {
        final String currentUid = getCurrentUid();
        String str = currentUid;
        if (str == null || str.length() == 0) {
            Toast.makeText(activity, "获取自己的UID失败，请确保已登录", 0).show();
            return;
        }
        final String authToken$default = Config.getAuthToken$default(Config.INSTANCE, null, 1, null);
        if (authToken$default.length() == 0) {
            Toast.makeText(activity, "获取认证Token失败，请先打开任意页面刷新Token", 0).show();
        } else {
            final String str2 = grant ? "开放" : "关闭";
            new Thread(new Runnable() { // from class: com.bood.hook.PrivateAlbumGrantHook$$ExternalSyntheticLambda4
                @Override // java.lang.Runnable
                public final void run() {
                    PrivateAlbumGrantHook.executeGrantAlbum$lambda$15(grant, currentUid, targetUid, str2, authToken$default, activity);
                }
            }).start();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Code restructure failed: missing block: B:44:0x010c, code lost:
    
        if (r6 == null) goto L44;
     */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public static final void executeGrantAlbum$lambda$15(boolean r5, java.lang.String r6, java.lang.String r7, final java.lang.String r8, java.lang.String r9, final android.app.Activity r10) {
        /*
            Method dump skipped, instructions count: 374
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.PrivateAlbumGrantHook.executeGrantAlbum$lambda$15(boolean, java.lang.String, java.lang.String, java.lang.String, java.lang.String, android.app.Activity):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void executeGrantAlbum$lambda$15$lambda$13(int i, Activity activity, String actionText, String responseBody) {
        String str;
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(actionText, "$actionText");
        Intrinsics.checkNotNullParameter(responseBody, "$responseBody");
        if (200 <= i && i < 300) {
            Toast.makeText(activity, "✅ 已成功" + actionText + "相册给对方", 0).show();
            return;
        }
        try {
            JSONObject jSONObject = new JSONObject(responseBody);
            str = jSONObject.optString("message", jSONObject.optString(NotificationCompat.CATEGORY_MESSAGE, "未知错误"));
        } catch (Throwable unused) {
            str = "HTTP " + i;
        }
        Toast.makeText(activity, "❌ " + actionText + "相册失败: " + str, 1).show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void executeGrantAlbum$lambda$15$lambda$14(Activity activity, Throwable e) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(e, "$e");
        Toast.makeText(activity, "❌ 网络请求失败: " + e.getMessage(), 1).show();
    }

    /* JADX WARN: Removed duplicated region for block: B:73:0x0134 A[Catch: all -> 0x016d, TryCatch #2 {all -> 0x016d, blocks: (B:60:0x010d, B:66:0x0123, B:68:0x0128, B:73:0x0134, B:75:0x013a, B:77:0x0148), top: B:59:0x010d }] */
    /* JADX WARN: Removed duplicated region for block: B:84:0x016d A[ADDED_TO_REGION, SYNTHETIC] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    private final java.lang.String extractTargetUid() {
        /*
            Method dump skipped, instructions count: 392
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.PrivateAlbumGrantHook.extractTargetUid():java.lang.String");
    }

    /* JADX WARN: Can't wrap try/catch for region: R(11:97|98|99|100|(6:118|119|120|121|122|(2:124|96))(1:102)|103|104|(3:106|107|(3:109|112|113)(2:114|96))|115|107|(0)(0)) */
    /* JADX WARN: Can't wrap try/catch for region: R(15:5|(2:6|7)|(12:9|10|(3:176|177|(2:179|180)(3:181|(3:184|(3:186|187|188)(1:189)|182)|190))|12|(8:14|15|16|(13:22|(1:24)|26|27|(12:30|31|33|34|35|36|37|(3:39|(1:41)(1:74)|(8:46|47|48|49|(6:51|52|53|54|(4:58|59|61|62)|65)|70|71|65))|75|76|65|28)|83|84|85|86|(9:88|89|90|91|(11:97|98|99|100|(6:118|119|120|121|122|(2:124|96))(1:102)|103|104|(3:106|107|(3:109|112|113)(2:114|96))|115|107|(0)(0))|93|94|95|96)|132|133|(2:135|136)(2:137|21))|18|19|20|21)|142|143|144|145|(10:149|150|(5:152|(1:168)|(1:167)(1:161)|162|(2:164|165))|170|(1:154)|168|(1:157)|167|162|(0))|172|173)|194|10|(0)|12|(0)|142|143|144|145|(11:147|149|150|(0)|170|(0)|168|(0)|167|162|(0))|172|173) */
    /* JADX WARN: Code restructure failed: missing block: B:174:0x02db, code lost:
    
        r0 = th;
     */
    /* JADX WARN: Code restructure failed: missing block: B:25:0x00f7, code lost:
    
        if (kotlin.text.StringsKt.contains(r14, "MsgChatting", r10) != false) goto L35;
     */
    /* JADX WARN: Removed duplicated region for block: B:109:0x021c A[Catch: all -> 0x0243, TRY_LEAVE, TryCatch #1 {all -> 0x0243, blocks: (B:122:0x0201, B:107:0x0216, B:109:0x021c), top: B:121:0x0201 }] */
    /* JADX WARN: Removed duplicated region for block: B:114:0x0243 A[SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:14:0x00b8 A[Catch: all -> 0x02dd, TRY_LEAVE, TryCatch #15 {all -> 0x02dd, blocks: (B:177:0x0025, B:179:0x0031, B:181:0x0045, B:182:0x006f, B:184:0x0075, B:187:0x0085, B:12:0x00a9, B:14:0x00b8), top: B:176:0x0025 }] */
    /* JADX WARN: Removed duplicated region for block: B:152:0x028c A[Catch: all -> 0x028f, TRY_LEAVE, TryCatch #8 {all -> 0x028f, blocks: (B:150:0x027f, B:152:0x028c), top: B:149:0x027f }] */
    /* JADX WARN: Removed duplicated region for block: B:154:0x0292 A[Catch: all -> 0x02db, TRY_ENTER, TryCatch #14 {all -> 0x02db, blocks: (B:145:0x0269, B:147:0x026d, B:154:0x0292, B:157:0x02a3, B:159:0x02a9, B:161:0x02af, B:162:0x02bb, B:164:0x02c1, B:168:0x029a), top: B:144:0x0269 }] */
    /* JADX WARN: Removed duplicated region for block: B:157:0x02a3 A[Catch: all -> 0x02db, TryCatch #14 {all -> 0x02db, blocks: (B:145:0x0269, B:147:0x026d, B:154:0x0292, B:157:0x02a3, B:159:0x02a9, B:161:0x02af, B:162:0x02bb, B:164:0x02c1, B:168:0x029a), top: B:144:0x0269 }] */
    /* JADX WARN: Removed duplicated region for block: B:164:0x02c1 A[Catch: all -> 0x02db, TRY_LEAVE, TryCatch #14 {all -> 0x02db, blocks: (B:145:0x0269, B:147:0x026d, B:154:0x0292, B:157:0x02a3, B:159:0x02a9, B:161:0x02af, B:162:0x02bb, B:164:0x02c1, B:168:0x029a), top: B:144:0x0269 }] */
    /* JADX WARN: Removed duplicated region for block: B:176:0x0025 A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    private final java.lang.String extractTargetName() {
        /*
            Method dump skipped, instructions count: 764
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.PrivateAlbumGrantHook.extractTargetName():java.lang.String");
    }

    private static final boolean extractTargetName$isValidName(String str) {
        String str2 = str;
        return ((str2 == null || str2.length() == 0) || str.length() >= 50 || Intrinsics.areEqual(str, "私聊页") || new Regex("\\d+").matches(str2)) ? false : true;
    }

    private final String getCurrentUid() {
        Class<?> cls;
        try {
            Class<?> loadClass = AndroidAppHelper.currentApplication().getClassLoader().loadClass(Config.TargetClasses.USER_INFO);
            Object invoke = loadClass.getDeclaredMethod("getLoginUserInfo", new Class[0]).invoke(loadClass.getDeclaredMethod("getInstance", new Class[0]).invoke(null, new Object[0]), new Object[0]);
            Field declaredField = (invoke == null || (cls = invoke.getClass()) == null) ? null : cls.getDeclaredField("uid");
            if (declaredField != null) {
                declaredField.setAccessible(true);
            }
            Object obj = declaredField != null ? declaredField.get(invoke) : null;
            if (obj instanceof Long) {
                if (((Number) obj).longValue() > 0) {
                    return String.valueOf(((Number) obj).longValue());
                }
                return null;
            }
            if (obj instanceof String) {
                if (((CharSequence) obj).length() > 0) {
                    return (String) obj;
                }
                return null;
            }
            if (obj != null) {
                return obj.toString();
            }
            return null;
        } catch (Throwable th) {
            XposedBridge.log("llhook-PrivateAlbumGrant: 获取自身 UID 失败: " + th.getMessage());
            return getUidFromPrefs();
        }
    }

    private final String getUidFromPrefs() {
        try {
            SharedPreferences sharedPreferences = AndroidAppHelper.currentApplication().getSharedPreferences("user_info", 0);
            String string = sharedPreferences.getString("uid", "");
            if (string == null) {
                string = String.valueOf(sharedPreferences.getLong("uid", 0L));
            }
            Intrinsics.checkNotNull(string);
            if (!(string.length() > 0)) {
                return null;
            }
            if (Intrinsics.areEqual(string, "0")) {
                return null;
            }
            return string;
        } catch (Throwable unused) {
            return null;
        }
    }
}
