package com.bood.hook;

import android.app.AndroidAppHelper;
import android.app.Application;
import android.content.Context;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.view.View;
import android.view.ViewGroup;
import android.widget.LinearLayout;
import android.widget.TextView;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.core.view.GravityCompat;
import com.bood.hook.Config;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.lang.reflect.Modifier;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;
import java.util.Map;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.collections.CollectionsKt;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;
import org.json.JSONObject;

/* compiled from: AntiRecallHook.kt */
@Metadata(d1 = {"\u0000z\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\t\n\u0000\n\u0002\u0010\u000e\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010 \n\u0002\b\u0002\n\u0002\u0010\u000b\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0010\b\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0007\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0004\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\n\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0005\n\u0002\u0010\u0000\n\u0000\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\b\u0010\u0012\u001a\u00020\u0013H\u0002J\u0018\u0010\u0014\u001a\u00020\u00152\u0006\u0010\u0016\u001a\u00020\u00172\u0006\u0010\u0018\u001a\u00020\u0019H\u0002J\u001a\u0010\u001a\u001a\u0004\u0018\u00010\u001b2\u0006\u0010\u001c\u001a\u00020\u001b2\u0006\u0010\u001d\u001a\u00020\u0006H\u0002J\u0010\u0010\u001e\u001a\u00020\u00042\u0006\u0010\u001f\u001a\u00020 H\u0002J\u0010\u0010!\u001a\u00020\u00132\u0006\u0010\"\u001a\u00020#H\u0002J\u0014\u0010$\u001a\u00020\u00132\n\u0010%\u001a\u0006\u0012\u0002\b\u00030\tH\u0002J\u0014\u0010&\u001a\u00020\u00132\n\u0010%\u001a\u0006\u0012\u0002\b\u00030\tH\u0002J\u0010\u0010'\u001a\u00020\u00132\u0006\u0010\"\u001a\u00020#H\u0002J\u0010\u0010(\u001a\u00020\u00132\u0006\u0010\"\u001a\u00020#H\u0002J\u0010\u0010)\u001a\u00020\u00132\u0006\u0010\"\u001a\u00020#H\u0002J\u0010\u0010*\u001a\u00020\u00132\u0006\u0010\"\u001a\u00020#H\u0016J\u0010\u0010+\u001a\u00020\u00112\u0006\u0010,\u001a\u00020\u0004H\u0002J\u0012\u0010-\u001a\u0004\u0018\u00010.2\u0006\u0010,\u001a\u00020\u0004H\u0002J\u0018\u0010/\u001a\u0002002\u0006\u0010\u0016\u001a\u00020\u00172\u0006\u00101\u001a\u00020\u0006H\u0002J\u0018\u00102\u001a\u0002002\u0006\u0010\u0016\u001a\u00020\u00172\u0006\u00101\u001a\u00020\u0006H\u0002J\u0010\u00103\u001a\u00020\u00132\u0006\u0010,\u001a\u00020\u0004H\u0002J\u0010\u00104\u001a\u00020\u00132\u0006\u00105\u001a\u000206H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0006X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0007\u001a\u00020\u0006X\u0082T¢\u0006\u0002\n\u0000R\u0014\u0010\b\u001a\b\u0012\u0002\b\u0003\u0018\u00010\tX\u0082\u000e¢\u0006\u0002\n\u0000R\u0010\u0010\n\u001a\u0004\u0018\u00010\u000bX\u0082\u000e¢\u0006\u0002\n\u0000R\u0010\u0010\f\u001a\u0004\u0018\u00010\u000bX\u0082\u000e¢\u0006\u0002\n\u0000R\u0016\u0010\r\u001a\n\u0012\u0004\u0012\u00020\u000b\u0018\u00010\u000eX\u0082\u000e¢\u0006\u0002\n\u0000R\u0010\u0010\u000f\u001a\u0004\u0018\u00010\u000bX\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0010\u001a\u00020\u0011X\u0082\u000e¢\u0006\u0002\n\u0000¨\u00067"}, d2 = {"Lcom/bood/hook/AntiRecallHook;", "Lcom/bood/hook/BaseHook;", "()V", "MAX_SNAPSHOT_AGE_MS", "", "SNAPSHOT_PREFS", "", "TAG", "cachedChatHelperClass", "Ljava/lang/Class;", "cachedDecodeMethodA", "Ljava/lang/reflect/Method;", "cachedDecodeMethodB", "cachedFallbackMethods", "", "cachedStaticGetter", "isDBProtectionHooked", "", "cleanupOldSnapshots", "", "dp2px", "", "context", "Landroid/content/Context;", "dp", "", "findViewByName", "Landroid/view/ViewGroup;", "root", "name", "getCurrentUserId", "classLoader", "Ljava/lang/ClassLoader;", "hookChattingUI", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "hookDatabaseInsert", "chatManagerClass", "hookDatabaseProtection", "hookDatabaseRecall", "hookDeleteRetractAck", "hookFlashPhotoBypass", "init", "isProtected", "msgId", "loadSnapshot", "Lorg/json/JSONObject;", "makeBurnTextView", "Landroid/widget/TextView;", "text", "makeCommonTextView", "markProtected", "saveSnapshot", "pushMsgPackage", "", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class AntiRecallHook implements BaseHook {
    public static final AntiRecallHook INSTANCE = new AntiRecallHook();
    private static final long MAX_SNAPSHOT_AGE_MS = 604800000;
    private static final String SNAPSHOT_PREFS = "llhook_anti_recall_v2";
    private static final String TAG = "【防撤回】";
    private static Class<?> cachedChatHelperClass;
    private static Method cachedDecodeMethodA;
    private static Method cachedDecodeMethodB;
    private static List<Method> cachedFallbackMethods;
    private static Method cachedStaticGetter;
    private static volatile boolean isDBProtectionHooked;

    private AntiRecallHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        hookDatabaseRecall(lpparam);
        hookDeleteRetractAck(lpparam);
        hookFlashPhotoBypass(lpparam);
        hookChattingUI(lpparam);
        cleanupOldSnapshots();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final long getCurrentUserId(ClassLoader classLoader) {
        try {
            Object staticObjectField = XposedHelpers.getStaticObjectField(classLoader.loadClass(Config.TargetClasses.CHAT_MANAGER), "userInfo");
            if (staticObjectField == null) {
                return 0L;
            }
            return XposedHelpers.getLongField(staticObjectField, "uid");
        } catch (Throwable unused) {
            return 0L;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Can't wrap try/catch for region: R(19:0|1|2|3|4|5|6|7|8|9|(7:11|12|13|14|15|16|(1:18)(4:20|(1:22)(1:51)|23|(12:28|29|(2:31|32)|34|35|36|37|(1:39)(1:47)|40|(1:42)(1:46)|43|44)(1:27)))|55|12|13|14|15|16|(0)(0)|(1:(0))) */
    /* JADX WARN: Code restructure failed: missing block: B:53:0x004a, code lost:
    
        r21 = "fromId";
        r22 = r9;
        r3 = 0;
     */
    /* JADX WARN: Removed duplicated region for block: B:18:0x0056 A[RETURN] */
    /* JADX WARN: Removed duplicated region for block: B:20:0x0057 A[Catch: all -> 0x00f6, TryCatch #1 {all -> 0x00f6, blocks: (B:3:0x0014, B:16:0x0050, B:20:0x0057, B:22:0x0063, B:36:0x0090, B:40:0x00b1, B:43:0x00be, B:49:0x008c, B:35:0x0087), top: B:2:0x0014, inners: #5 }] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final void saveSnapshot(java.lang.Object r32) {
        /*
            Method dump skipped, instructions count: 247
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook.saveSnapshot(java.lang.Object):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final JSONObject loadSnapshot(long msgId) {
        String string;
        Application currentApplication = AndroidAppHelper.currentApplication();
        if (currentApplication == null || (string = currentApplication.getSharedPreferences(SNAPSHOT_PREFS, 0).getString("msg_" + msgId, null)) == null) {
            return null;
        }
        try {
            return new JSONObject(string);
        } catch (Throwable unused) {
            return null;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void markProtected(long msgId) {
        Application currentApplication = AndroidAppHelper.currentApplication();
        if (currentApplication == null) {
            return;
        }
        currentApplication.getSharedPreferences(SNAPSHOT_PREFS, 0).edit().putBoolean("protected_" + msgId, true).putLong("protected_time_" + msgId, System.currentTimeMillis()).apply();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final boolean isProtected(long msgId) {
        Application currentApplication = AndroidAppHelper.currentApplication();
        if (currentApplication == null) {
            return false;
        }
        return currentApplication.getSharedPreferences(SNAPSHOT_PREFS, 0).getBoolean("protected_" + msgId, false);
    }

    private final void cleanupOldSnapshots() {
        try {
            Application currentApplication = AndroidAppHelper.currentApplication();
            if (currentApplication == null) {
                return;
            }
            SharedPreferences sharedPreferences = currentApplication.getSharedPreferences(SNAPSHOT_PREFS, 0);
            long currentTimeMillis = System.currentTimeMillis();
            SharedPreferences.Editor edit = sharedPreferences.edit();
            Map<String, ?> all = sharedPreferences.getAll();
            Intrinsics.checkNotNullExpressionValue(all, "getAll(...)");
            int i = 0;
            for (Map.Entry<String, ?> entry : all.entrySet()) {
                String key = entry.getKey();
                Object value = entry.getValue();
                Intrinsics.checkNotNull(key);
                if (StringsKt.startsWith$default(key, "msg_", false, 2, (Object) null)) {
                    try {
                        Intrinsics.checkNotNull(value, "null cannot be cast to non-null type kotlin.String");
                        long optLong = new JSONObject((String) value).optLong("saveTime", 0L);
                        if (optLong > 0 && currentTimeMillis - optLong > MAX_SNAPSHOT_AGE_MS) {
                            edit.remove(key);
                        }
                    } catch (Throwable unused) {
                    }
                } else if (StringsKt.startsWith$default(key, "protected_time_", false, 2, (Object) null)) {
                    Long l = value instanceof Long ? (Long) value : null;
                    long longValue = l != null ? l.longValue() : 0L;
                    if (longValue > 0 && currentTimeMillis - longValue > MAX_SNAPSHOT_AGE_MS) {
                        String removePrefix = StringsKt.removePrefix(key, (CharSequence) "protected_time_");
                        edit.remove(key);
                        edit.remove("protected_" + removePrefix);
                    }
                }
                i++;
            }
            if (i > 0) {
                edit.apply();
            }
        } catch (Throwable unused2) {
        }
    }

    private final void hookDatabaseRecall(final XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            final Class<?> loadClass = lpparam.classLoader.loadClass(Config.TargetClasses.PUSH_MSG_PACKAGE);
            Class<?> loadClass2 = lpparam.classLoader.loadClass(Config.TargetClasses.CHAT_WORKER);
            final Class<?> loadClass3 = lpparam.classLoader.loadClass(Config.TargetClasses.CHAT_MANAGER);
            Intrinsics.checkNotNull(loadClass2);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AntiRecallHook$hookDatabaseRecall$1
                /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                {
                    super(1);
                }

                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "receiveOrderMessage") && findMethod.getParameterTypes().length == 1 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], loadClass)) {
                        z = true;
                    }
                    return Boolean.valueOf(z);
                }
            }), (Function1<? super XC_MethodHook.MethodHookParam, Unit>) new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AntiRecallHook$hookDatabaseRecall$2
                /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                {
                    super(1);
                }

                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* JADX WARN: Can't wrap try/catch for region: R(14:131|(1:133)(1:158)|(2:154|155)|135|136|(8:138|(1:140)|141|142|(1:144)(1:149)|145|146|147)|152|(0)|141|142|(0)(0)|145|146|147) */
                /* JADX WARN: Removed duplicated region for block: B:111:0x016d A[SYNTHETIC] */
                /* JADX WARN: Removed duplicated region for block: B:140:0x028a  */
                /* JADX WARN: Removed duplicated region for block: B:144:0x02a0 A[Catch: all -> 0x02b6, TryCatch #11 {all -> 0x02b6, blocks: (B:142:0x028c, B:144:0x02a0, B:145:0x02ab, B:149:0x02a6), top: B:141:0x028c }] */
                /* JADX WARN: Removed duplicated region for block: B:149:0x02a6 A[Catch: all -> 0x02b6, TryCatch #11 {all -> 0x02b6, blocks: (B:142:0x028c, B:144:0x02a0, B:145:0x02ab, B:149:0x02a6), top: B:141:0x028c }] */
                /* JADX WARN: Removed duplicated region for block: B:62:0x0192 A[SYNTHETIC] */
                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                /*
                    Code decompiled incorrectly, please refer to instructions dump.
                    To view partially-correct add '--show-bad-code' argument
                */
                public final void invoke2(de.robv.android.xposed.XC_MethodHook.MethodHookParam r27) {
                    /*
                        Method dump skipped, instructions count: 756
                        To view this dump add '--comments-level debug' option
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookDatabaseRecall$2.invoke2(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            });
            try {
                if (XposedHelpers.getStaticObjectField(loadClass3, "dbOperImpl") == null || isDBProtectionHooked) {
                    return;
                }
                Intrinsics.checkNotNull(loadClass3);
                hookDatabaseProtection(loadClass3);
                hookDatabaseInsert(loadClass3);
                isDBProtectionHooked = true;
            } catch (Throwable unused) {
            }
        } catch (Throwable th) {
            th.printStackTrace();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void hookDatabaseProtection(Class<?> chatManagerClass) {
        Object staticObjectField = XposedHelpers.getStaticObjectField(chatManagerClass, "dbOperImpl");
        if (staticObjectField == null) {
            return;
        }
        Class<?> cls = staticObjectField.getClass();
        try {
            XposedBridge.hookAllMethods(cls, "updateChattingModel", new XC_MethodHook() { // from class: com.bood.hook.AntiRecallHook$hookDatabaseProtection$1
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    boolean isProtected;
                    Field findFieldIfExists;
                    Intrinsics.checkNotNullParameter(param, "param");
                    Object[] args = param.args;
                    Intrinsics.checkNotNullExpressionValue(args, "args");
                    for (Object obj : args) {
                        if (obj != null) {
                            try {
                                Field findFieldIfExists2 = XposedHelpers.findFieldIfExists(obj.getClass(), "msgId");
                                if (findFieldIfExists2 != null) {
                                    Object obj2 = findFieldIfExists2.get(obj);
                                    Number number = obj2 instanceof Number ? (Number) obj2 : null;
                                    if (number != null) {
                                        long longValue = number.longValue();
                                        isProtected = AntiRecallHook.INSTANCE.isProtected(longValue);
                                        if (isProtected && (findFieldIfExists = XposedHelpers.findFieldIfExists(obj.getClass(), "msgType")) != null) {
                                            Object obj3 = findFieldIfExists.get(obj);
                                            Number number2 = obj3 instanceof Number ? (Number) obj3 : null;
                                            if (number2 != null && number2.intValue() == 55) {
                                                param.setResult((Object) null);
                                                XposedBridge.log("【防撤回】 拦截数据库撤回覆盖: msgId=" + longValue);
                                                return;
                                            }
                                        }
                                    } else {
                                        continue;
                                    }
                                }
                            } catch (Throwable unused) {
                                continue;
                            }
                        }
                    }
                }
            });
        } catch (Throwable unused) {
        }
        Iterator it = CollectionsKt.listOf((Object[]) new String[]{"deleteMsg", "deleteMessage", "removeMsg", "removeMessage"}).iterator();
        while (it.hasNext()) {
            try {
                XposedBridge.hookAllMethods(cls, (String) it.next(), new XC_MethodHook() { // from class: com.bood.hook.AntiRecallHook$hookDatabaseProtection$2
                    protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                        boolean isProtected;
                        boolean isProtected2;
                        Intrinsics.checkNotNullParameter(param, "param");
                        Object[] args = param.args;
                        Intrinsics.checkNotNullExpressionValue(args, "args");
                        for (Object obj : args) {
                            if (obj != null) {
                                Field findFieldIfExists = XposedHelpers.findFieldIfExists(obj.getClass(), "msgId");
                                if (findFieldIfExists != null) {
                                    Object obj2 = findFieldIfExists.get(obj);
                                    Number number = obj2 instanceof Number ? (Number) obj2 : null;
                                    if (number != null) {
                                        isProtected2 = AntiRecallHook.INSTANCE.isProtected(number.longValue());
                                        if (isProtected2) {
                                            param.setResult((Object) null);
                                            return;
                                        }
                                    } else {
                                        continue;
                                    }
                                }
                                if (obj instanceof Long) {
                                    Number number2 = (Number) obj;
                                    if (number2.longValue() > 0) {
                                        isProtected = AntiRecallHook.INSTANCE.isProtected(number2.longValue());
                                        if (isProtected) {
                                            param.setResult((Object) null);
                                            return;
                                        }
                                    } else {
                                        continue;
                                    }
                                } else {
                                    continue;
                                }
                            }
                        }
                    }
                });
            } catch (Throwable unused2) {
            }
        }
    }

    /* JADX WARN: Removed duplicated region for block: B:12:0x004a A[Catch: all -> 0x005e, LOOP:0: B:3:0x001e->B:12:0x004a, LOOP_END, TryCatch #0 {all -> 0x005e, blocks: (B:2:0x0000, B:4:0x0020, B:6:0x0031, B:8:0x0039, B:15:0x004e, B:17:0x0052, B:12:0x004a), top: B:1:0x0000 }] */
    /* JADX WARN: Removed duplicated region for block: B:13:0x0049 A[SYNTHETIC] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    private final void hookDeleteRetractAck(final de.robv.android.xposed.callbacks.XC_LoadPackage.LoadPackageParam r10) {
        /*
            r9 = this;
            java.lang.ClassLoader r0 = r10.classLoader     // Catch: java.lang.Throwable -> L5e
            java.lang.String r1 = "com.blued.android.chat.core.worker.chat.Chat"
            java.lang.Class r0 = r0.loadClass(r1)     // Catch: java.lang.Throwable -> L5e
            java.lang.ClassLoader r1 = r10.classLoader     // Catch: java.lang.Throwable -> L5e
            java.lang.String r2 = "com.blued.android.chat.core.pack.DeleteRetractMessagePackage"
            java.lang.Class r1 = r1.loadClass(r2)     // Catch: java.lang.Throwable -> L5e
            java.lang.reflect.Method[] r0 = r0.getDeclaredMethods()     // Catch: java.lang.Throwable -> L5e
            java.lang.String r2 = "getDeclaredMethods(...)"
            kotlin.jvm.internal.Intrinsics.checkNotNullExpressionValue(r0, r2)     // Catch: java.lang.Throwable -> L5e
            java.lang.Object[] r0 = (java.lang.Object[]) r0     // Catch: java.lang.Throwable -> L5e
            int r2 = r0.length     // Catch: java.lang.Throwable -> L5e
            r3 = 0
            r4 = r3
        L1e:
            if (r4 >= r2) goto L4d
            r5 = r0[r4]     // Catch: java.lang.Throwable -> L5e
            r6 = r5
            java.lang.reflect.Method r6 = (java.lang.reflect.Method) r6     // Catch: java.lang.Throwable -> L5e
            java.lang.String r7 = r6.getName()     // Catch: java.lang.Throwable -> L5e
            java.lang.String r8 = "recvDeleteRetractAckPackage"
            boolean r7 = kotlin.jvm.internal.Intrinsics.areEqual(r7, r8)     // Catch: java.lang.Throwable -> L5e
            if (r7 == 0) goto L46
            java.lang.Class[] r7 = r6.getParameterTypes()     // Catch: java.lang.Throwable -> L5e
            int r7 = r7.length     // Catch: java.lang.Throwable -> L5e
            r8 = 1
            if (r7 != r8) goto L46
            java.lang.Class[] r6 = r6.getParameterTypes()     // Catch: java.lang.Throwable -> L5e
            r6 = r6[r3]     // Catch: java.lang.Throwable -> L5e
            boolean r6 = kotlin.jvm.internal.Intrinsics.areEqual(r6, r1)     // Catch: java.lang.Throwable -> L5e
            if (r6 == 0) goto L46
            goto L47
        L46:
            r8 = r3
        L47:
            if (r8 == 0) goto L4a
            goto L4e
        L4a:
            int r4 = r4 + 1
            goto L1e
        L4d:
            r5 = 0
        L4e:
            java.lang.reflect.Method r5 = (java.lang.reflect.Method) r5     // Catch: java.lang.Throwable -> L5e
            if (r5 == 0) goto L5e
            java.lang.reflect.Member r5 = (java.lang.reflect.Member) r5     // Catch: java.lang.Throwable -> L5e
            com.bood.hook.AntiRecallHook$hookDeleteRetractAck$2$1 r0 = new com.bood.hook.AntiRecallHook$hookDeleteRetractAck$2$1     // Catch: java.lang.Throwable -> L5e
            r0.<init>()     // Catch: java.lang.Throwable -> L5e
            de.robv.android.xposed.XC_MethodHook r0 = (de.robv.android.xposed.XC_MethodHook) r0     // Catch: java.lang.Throwable -> L5e
            de.robv.android.xposed.XposedBridge.hookMethod(r5, r0)     // Catch: java.lang.Throwable -> L5e
        L5e:
            return
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook.hookDeleteRetractAck(de.robv.android.xposed.callbacks.XC_LoadPackage$LoadPackageParam):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void hookDatabaseInsert(Class<?> chatManagerClass) {
        final long j;
        Object staticObjectField = XposedHelpers.getStaticObjectField(chatManagerClass, "dbOperImpl");
        if (staticObjectField == null) {
            return;
        }
        Class<?> cls = staticObjectField.getClass();
        try {
            j = XposedHelpers.getLongField(XposedHelpers.getStaticObjectField(chatManagerClass, "userInfo"), "uid");
        } catch (Throwable unused) {
            j = 0;
        }
        try {
            XposedBridge.hookAllMethods(cls, "insertChattingData", new XC_MethodHook() { // from class: com.bood.hook.AntiRecallHook$hookDatabaseInsert$1
                /* JADX WARN: Can't wrap try/catch for region: R(25:5|6|7|8|9|(1:11)(1:54)|(1:13)|(3:15|16|(1:18))|(3:20|21|(5:25|26|27|28|(7:35|(1:37)(1:47)|(1:39)|40|41|42|43)(1:48))(1:24))|52|21|(0)|25|26|27|28|(1:30)|33|35|(0)(0)|(0)|40|41|42|43) */
                /* JADX WARN: Can't wrap try/catch for region: R(27:5|6|7|8|9|(1:11)(1:54)|(1:13)|15|16|(1:18)|(3:20|21|(5:25|26|27|28|(7:35|(1:37)(1:47)|(1:39)|40|41|42|43)(1:48))(1:24))|52|21|(0)|25|26|27|28|(1:30)|33|35|(0)(0)|(0)|40|41|42|43) */
                /* JADX WARN: Code restructure failed: missing block: B:50:0x0056, code lost:
                
                    r8 = 0;
                 */
                /* JADX WARN: Removed duplicated region for block: B:37:0x0085  */
                /* JADX WARN: Removed duplicated region for block: B:39:0x0089 A[Catch: all -> 0x0094, TRY_LEAVE, TryCatch #1 {all -> 0x0094, blocks: (B:6:0x001a, B:28:0x0057, B:33:0x0062, B:35:0x006a, B:39:0x0089, B:42:0x008f), top: B:5:0x001a }] */
                /* JADX WARN: Removed duplicated region for block: B:47:0x0086  */
                /*
                    Code decompiled incorrectly, please refer to instructions dump.
                    To view partially-correct add '--show-bad-code' argument
                */
                protected void beforeHookedMethod(de.robv.android.xposed.XC_MethodHook.MethodHookParam r13) {
                    /*
                        r12 = this;
                        java.lang.String r0 = "msgContent"
                        java.lang.String r1 = "isDeleted"
                        java.lang.String r2 = "msgType"
                        java.lang.String r3 = "param"
                        kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r13, r3)
                        java.lang.Object[] r13 = r13.args
                        java.lang.String r3 = "args"
                        kotlin.jvm.internal.Intrinsics.checkNotNullExpressionValue(r13, r3)
                        r3 = 0
                        java.lang.Object r13 = kotlin.collections.ArraysKt.getOrNull(r13, r3)
                        if (r13 != 0) goto L1a
                        return
                    L1a:
                        java.lang.String r4 = "msgId"
                        long r4 = de.robv.android.xposed.XposedHelpers.getLongField(r13, r4)     // Catch: java.lang.Throwable -> L94
                        r6 = 0
                        r7 = -1
                        java.lang.Object r8 = de.robv.android.xposed.XposedHelpers.getObjectField(r13, r2)     // Catch: java.lang.Throwable -> L34
                        boolean r9 = r8 instanceof java.lang.Number     // Catch: java.lang.Throwable -> L34
                        if (r9 == 0) goto L2d
                        java.lang.Number r8 = (java.lang.Number) r8     // Catch: java.lang.Throwable -> L34
                        goto L2e
                    L2d:
                        r8 = r6
                    L2e:
                        if (r8 == 0) goto L34
                        int r7 = r8.intValue()     // Catch: java.lang.Throwable -> L34
                    L34:
                        java.lang.Object r8 = de.robv.android.xposed.XposedHelpers.getObjectField(r13, r1)     // Catch: java.lang.Throwable -> L46
                        boolean r9 = r8 instanceof java.lang.Boolean     // Catch: java.lang.Throwable -> L46
                        if (r9 == 0) goto L3f
                        r6 = r8
                        java.lang.Boolean r6 = (java.lang.Boolean) r6     // Catch: java.lang.Throwable -> L46
                    L3f:
                        if (r6 == 0) goto L46
                        boolean r6 = r6.booleanValue()     // Catch: java.lang.Throwable -> L46
                        goto L47
                    L46:
                        r6 = r3
                    L47:
                        r8 = 55
                        if (r7 == r8) goto L4d
                        if (r6 == 0) goto L94
                    L4d:
                        r6 = 0
                        java.lang.String r8 = "fromId"
                        long r8 = de.robv.android.xposed.XposedHelpers.getLongField(r13, r8)     // Catch: java.lang.Throwable -> L56
                        goto L57
                    L56:
                        r8 = r6
                    L57:
                        long r10 = r1     // Catch: java.lang.Throwable -> L94
                        int r6 = (r10 > r6 ? 1 : (r10 == r6 ? 0 : -1))
                        if (r6 == 0) goto L62
                        int r6 = (r8 > r10 ? 1 : (r8 == r10 ? 0 : -1))
                        if (r6 != 0) goto L62
                        return
                    L62:
                        com.bood.hook.AntiRecallHook r6 = com.bood.hook.AntiRecallHook.INSTANCE     // Catch: java.lang.Throwable -> L94
                        org.json.JSONObject r6 = com.bood.hook.AntiRecallHook.access$loadSnapshot(r6, r4)     // Catch: java.lang.Throwable -> L94
                        if (r6 == 0) goto L94
                        r7 = 1
                        int r8 = r6.optInt(r2, r7)     // Catch: java.lang.Throwable -> L94
                        short r8 = (short) r8     // Catch: java.lang.Throwable -> L94
                        de.robv.android.xposed.XposedHelpers.setShortField(r13, r2, r8)     // Catch: java.lang.Throwable -> L94
                        java.lang.String r2 = ""
                        java.lang.String r2 = r6.optString(r0, r2)     // Catch: java.lang.Throwable -> L94
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r2)     // Catch: java.lang.Throwable -> L94
                        r6 = r2
                        java.lang.CharSequence r6 = (java.lang.CharSequence) r6     // Catch: java.lang.Throwable -> L94
                        int r6 = r6.length()     // Catch: java.lang.Throwable -> L94
                        if (r6 <= 0) goto L86
                        goto L87
                    L86:
                        r7 = r3
                    L87:
                        if (r7 == 0) goto L8c
                        de.robv.android.xposed.XposedHelpers.setObjectField(r13, r0, r2)     // Catch: java.lang.Throwable -> L94
                    L8c:
                        de.robv.android.xposed.XposedHelpers.setBooleanField(r13, r1, r3)     // Catch: java.lang.Throwable -> L8f
                    L8f:
                        com.bood.hook.AntiRecallHook r13 = com.bood.hook.AntiRecallHook.INSTANCE     // Catch: java.lang.Throwable -> L94
                        com.bood.hook.AntiRecallHook.access$markProtected(r13, r4)     // Catch: java.lang.Throwable -> L94
                    L94:
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookDatabaseInsert$1.beforeHookedMethod(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            });
        } catch (Throwable unused2) {
        }
        try {
            XposedBridge.hookAllMethods(cls, "insertMsgList", new XC_MethodHook() { // from class: com.bood.hook.AntiRecallHook$hookDatabaseInsert$2
                /* JADX WARN: Can't wrap try/catch for region: R(20:12|13|15|16|17|18|(1:20)(1:70)|(1:22)|(3:23|24|(1:26)(1:67))|(3:28|29|(5:33|34|35|36|(2:41|(8:43|44|(1:46)(1:56)|(1:48)|49|50|51|52)(1:57))(3:58|59|60))(1:64))|66|29|(1:32)(1:65)|33|34|35|36|(2:38|40)(1:61)|41|(0)(0)) */
                /* JADX WARN: Code restructure failed: missing block: B:63:0x006f, code lost:
                
                    r10 = 0;
                 */
                /* JADX WARN: Removed duplicated region for block: B:43:0x0083 A[SYNTHETIC] */
                /* JADX WARN: Removed duplicated region for block: B:57:0x0027 A[SYNTHETIC] */
                /*
                    Code decompiled incorrectly, please refer to instructions dump.
                    To view partially-correct add '--show-bad-code' argument
                */
                protected void beforeHookedMethod(de.robv.android.xposed.XC_MethodHook.MethodHookParam r15) {
                    /*
                        r14 = this;
                        java.lang.String r0 = "msgContent"
                        java.lang.String r1 = "isDeleted"
                        java.lang.String r2 = "msgType"
                        java.lang.String r3 = "param"
                        kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r15, r3)
                        java.lang.Object[] r15 = r15.args
                        java.lang.String r3 = "args"
                        kotlin.jvm.internal.Intrinsics.checkNotNullExpressionValue(r15, r3)
                        r3 = 0
                        java.lang.Object r15 = kotlin.collections.ArraysKt.getOrNull(r15, r3)
                        boolean r4 = r15 instanceof java.util.List
                        r5 = 0
                        if (r4 == 0) goto L1f
                        java.util.List r15 = (java.util.List) r15
                        goto L20
                    L1f:
                        r15 = r5
                    L20:
                        if (r15 != 0) goto L23
                        return
                    L23:
                        java.util.Iterator r15 = r15.iterator()
                    L27:
                        boolean r4 = r15.hasNext()
                        if (r4 == 0) goto Laf
                        java.lang.Object r4 = r15.next()
                        if (r4 == 0) goto L27
                        java.lang.String r6 = "msgId"
                        long r6 = de.robv.android.xposed.XposedHelpers.getLongField(r4, r6)     // Catch: java.lang.Throwable -> L27
                        r8 = -1
                        java.lang.Object r9 = de.robv.android.xposed.XposedHelpers.getObjectField(r4, r2)     // Catch: java.lang.Throwable -> L4c
                        boolean r10 = r9 instanceof java.lang.Number     // Catch: java.lang.Throwable -> L4c
                        if (r10 == 0) goto L45
                        java.lang.Number r9 = (java.lang.Number) r9     // Catch: java.lang.Throwable -> L4c
                        goto L46
                    L45:
                        r9 = r5
                    L46:
                        if (r9 == 0) goto L4c
                        int r8 = r9.intValue()     // Catch: java.lang.Throwable -> L4c
                    L4c:
                        java.lang.Object r9 = de.robv.android.xposed.XposedHelpers.getObjectField(r4, r1)     // Catch: java.lang.Throwable -> L5f
                        boolean r10 = r9 instanceof java.lang.Boolean     // Catch: java.lang.Throwable -> L5f
                        if (r10 == 0) goto L57
                        java.lang.Boolean r9 = (java.lang.Boolean) r9     // Catch: java.lang.Throwable -> L5f
                        goto L58
                    L57:
                        r9 = r5
                    L58:
                        if (r9 == 0) goto L5f
                        boolean r9 = r9.booleanValue()     // Catch: java.lang.Throwable -> L5f
                        goto L60
                    L5f:
                        r9 = r3
                    L60:
                        r10 = 55
                        if (r8 == r10) goto L66
                        if (r9 == 0) goto L27
                    L66:
                        r8 = 0
                        java.lang.String r10 = "fromId"
                        long r10 = de.robv.android.xposed.XposedHelpers.getLongField(r4, r10)     // Catch: java.lang.Throwable -> L6f
                        goto L70
                    L6f:
                        r10 = r8
                    L70:
                        long r12 = r1     // Catch: java.lang.Throwable -> L27
                        int r8 = (r12 > r8 ? 1 : (r12 == r8 ? 0 : -1))
                        if (r8 == 0) goto L7b
                        int r8 = (r10 > r12 ? 1 : (r10 == r12 ? 0 : -1))
                        if (r8 != 0) goto L7b
                        goto L27
                    L7b:
                        com.bood.hook.AntiRecallHook r8 = com.bood.hook.AntiRecallHook.INSTANCE     // Catch: java.lang.Throwable -> L27
                        org.json.JSONObject r8 = com.bood.hook.AntiRecallHook.access$loadSnapshot(r8, r6)     // Catch: java.lang.Throwable -> L27
                        if (r8 == 0) goto L27
                        r9 = 1
                        int r10 = r8.optInt(r2, r9)     // Catch: java.lang.Throwable -> L27
                        short r10 = (short) r10     // Catch: java.lang.Throwable -> L27
                        de.robv.android.xposed.XposedHelpers.setShortField(r4, r2, r10)     // Catch: java.lang.Throwable -> L27
                        java.lang.String r10 = ""
                        java.lang.String r8 = r8.optString(r0, r10)     // Catch: java.lang.Throwable -> L27
                        kotlin.jvm.internal.Intrinsics.checkNotNull(r8)     // Catch: java.lang.Throwable -> L27
                        r10 = r8
                        java.lang.CharSequence r10 = (java.lang.CharSequence) r10     // Catch: java.lang.Throwable -> L27
                        int r10 = r10.length()     // Catch: java.lang.Throwable -> L27
                        if (r10 <= 0) goto L9f
                        goto La0
                    L9f:
                        r9 = r3
                    La0:
                        if (r9 == 0) goto La5
                        de.robv.android.xposed.XposedHelpers.setObjectField(r4, r0, r8)     // Catch: java.lang.Throwable -> L27
                    La5:
                        de.robv.android.xposed.XposedHelpers.setBooleanField(r4, r1, r3)     // Catch: java.lang.Throwable -> La8
                    La8:
                        com.bood.hook.AntiRecallHook r4 = com.bood.hook.AntiRecallHook.INSTANCE     // Catch: java.lang.Throwable -> L27
                        com.bood.hook.AntiRecallHook.access$markProtected(r4, r6)     // Catch: java.lang.Throwable -> L27
                        goto L27
                    Laf:
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookDatabaseInsert$2.beforeHookedMethod(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            });
        } catch (Throwable unused3) {
        }
    }

    private final void hookFlashPhotoBypass(XC_LoadPackage.LoadPackageParam lpparam) {
        Class<?> cls;
        Method method;
        Method method2;
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass(Config.TargetClasses.MSG_CHATTING_PRESENT);
            Class<?> loadClass2 = lpparam.classLoader.loadClass(Config.TargetClasses.CHAT_HELPER_V4);
            cachedChatHelperClass = loadClass2;
            Method[] declaredMethods = loadClass2.getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods, "getDeclaredMethods(...)");
            int length = declaredMethods.length;
            int i = 0;
            while (true) {
                if (i >= length) {
                    break;
                }
                Method method3 = declaredMethods[i];
                if (Modifier.isStatic(method3.getModifiers()) && Intrinsics.areEqual(method3.getReturnType(), loadClass2)) {
                    Class<?>[] parameterTypes = method3.getParameterTypes();
                    Intrinsics.checkNotNullExpressionValue(parameterTypes, "getParameterTypes(...)");
                    if (parameterTypes.length == 0) {
                        method3.setAccessible(true);
                        cachedStaticGetter = method3;
                        break;
                    }
                }
                i++;
            }
            Method method4 = null;
            try {
                try {
                    cls = lpparam.classLoader.loadClass("com.blued.android.chat.model.ChattingModel");
                } catch (Throwable unused) {
                    cls = null;
                }
            } catch (Throwable unused2) {
                cls = lpparam.classLoader.loadClass("com.blued.android.chat.core.worker.chat.model.MsgChattingModel");
            }
            if (cls == null) {
                return;
            }
            Method[] declaredMethods2 = loadClass2.getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods2, "getDeclaredMethods(...)");
            Method[] methodArr = declaredMethods2;
            int length2 = methodArr.length;
            int i2 = 0;
            while (true) {
                if (i2 >= length2) {
                    method = null;
                    break;
                }
                method = methodArr[i2];
                Method method5 = method;
                if (method5.getParameterTypes().length == 1 && Intrinsics.areEqual(method5.getParameterTypes()[0], cls) && Intrinsics.areEqual(method5.getReturnType(), String.class)) {
                    break;
                } else {
                    i2++;
                }
            }
            Method method6 = method;
            if (method6 != null) {
                method6.setAccessible(true);
            } else {
                method6 = null;
            }
            cachedDecodeMethodA = method6;
            Method[] declaredMethods3 = loadClass2.getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods3, "getDeclaredMethods(...)");
            Method[] methodArr2 = declaredMethods3;
            int length3 = methodArr2.length;
            int i3 = 0;
            while (true) {
                if (i3 >= length3) {
                    method2 = null;
                    break;
                }
                method2 = methodArr2[i3];
                Method method7 = method2;
                if (method7.getParameterTypes().length == 1 && Intrinsics.areEqual(method7.getParameterTypes()[0], cls) && Intrinsics.areEqual(method7.getReturnType(), String.class) && !Intrinsics.areEqual(method7, cachedDecodeMethodA)) {
                    break;
                } else {
                    i3++;
                }
            }
            Method method8 = method2;
            if (method8 != null) {
                method8.setAccessible(true);
                method4 = method8;
            }
            cachedDecodeMethodB = method4;
            Method[] declaredMethods4 = loadClass2.getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods4, "getDeclaredMethods(...)");
            ArrayList arrayList = new ArrayList();
            for (Method method9 : declaredMethods4) {
                Method method10 = method9;
                if (method10.getParameterTypes().length == 1 && Intrinsics.areEqual(method10.getParameterTypes()[0], cls) && Intrinsics.areEqual(method10.getReturnType(), String.class)) {
                    arrayList.add(method9);
                }
            }
            ArrayList arrayList2 = arrayList;
            Iterator it = arrayList2.iterator();
            while (it.hasNext()) {
                ((Method) it.next()).setAccessible(true);
            }
            cachedFallbackMethods = arrayList2;
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.AntiRecallHook$hookFlashPhotoBypass$7
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    boolean z = false;
                    if (Intrinsics.areEqual(findMethod.getName(), "onMsgDataChanged") && findMethod.getParameterTypes().length == 1 && Intrinsics.areEqual(findMethod.getParameterTypes()[0], List.class)) {
                        z = true;
                    }
                    return Boolean.valueOf(z);
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AntiRecallHook$hookFlashPhotoBypass$8
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* JADX WARN: Removed duplicated region for block: B:111:0x0028 A[SYNTHETIC] */
                /* JADX WARN: Removed duplicated region for block: B:112:0x00b7  */
                /* JADX WARN: Removed duplicated region for block: B:38:0x008a  */
                /* JADX WARN: Removed duplicated region for block: B:50:0x00b5  */
                /* JADX WARN: Removed duplicated region for block: B:52:0x00ba  */
                /* JADX WARN: Removed duplicated region for block: B:65:0x0104  */
                /* JADX WARN: Removed duplicated region for block: B:69:0x0110 A[SYNTHETIC] */
                /* JADX WARN: Removed duplicated region for block: B:82:0x00c8 A[ADDED_TO_REGION, SYNTHETIC] */
                /* JADX WARN: Removed duplicated region for block: B:92:0x0133  */
                /* JADX WARN: Removed duplicated region for block: B:94:0x0136 A[SYNTHETIC] */
                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                /*
                    Code decompiled incorrectly, please refer to instructions dump.
                    To view partially-correct add '--show-bad-code' argument
                */
                public final void invoke2(de.robv.android.xposed.XC_MethodHook.MethodHookParam r15) {
                    /*
                        Method dump skipped, instructions count: 384
                        To view this dump add '--comments-level debug' option
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookFlashPhotoBypass$8.invoke2(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            });
            try {
                Class<?> loadClass3 = lpparam.classLoader.loadClass("com.soft.blued.ui.msg.model.FlashNumberModel");
                Method[] declaredMethods5 = lpparam.classLoader.loadClass("com.soft.blued.ui.msg.manager.FlashPhotoManager").getDeclaredMethods();
                Intrinsics.checkNotNullExpressionValue(declaredMethods5, "getDeclaredMethods(...)");
                ArrayList<Method> arrayList3 = new ArrayList();
                for (Method method11 : declaredMethods5) {
                    if (Intrinsics.areEqual(method11.getReturnType(), loadClass3)) {
                        arrayList3.add(method11);
                    }
                }
                for (Method method12 : arrayList3) {
                    Intrinsics.checkNotNull(method12);
                    HookUtilsKt.hookAfter(method12, new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AntiRecallHook$hookFlashPhotoBypass$10$1
                        @Override // kotlin.jvm.functions.Function1
                        public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                            invoke2(methodHookParam);
                            return Unit.INSTANCE;
                        }

                        /* renamed from: invoke, reason: avoid collision after fix types in other method */
                        public final void invoke2(XC_MethodHook.MethodHookParam param) {
                            Object result;
                            Intrinsics.checkNotNullParameter(param, "param");
                            if (Config.isFeatureEnabled$default(Config.INSTANCE, "switch_flash_photo", null, 2, null) && (result = param.getResult()) != null) {
                                try {
                                    XposedHelpers.setObjectField(result, "flash_left_times", 99);
                                    XposedHelpers.setObjectField(result, "stimulate_flash", 0);
                                    XposedHelpers.setObjectField(result, "is_vip", 1);
                                    XposedHelpers.setObjectField(result, "flash_prompt", "");
                                } catch (Throwable unused3) {
                                }
                            }
                        }
                    });
                }
            } catch (Throwable unused3) {
            }
        } catch (Throwable th) {
            th.printStackTrace();
        }
    }

    /* JADX WARN: Removed duplicated region for block: B:14:0x0074 A[Catch: all -> 0x0095, LOOP:0: B:7:0x002a->B:14:0x0074, LOOP_END, TryCatch #1 {all -> 0x0095, blocks: (B:2:0x0000, B:6:0x001c, B:8:0x002c, B:10:0x003d, B:14:0x0074, B:24:0x0049, B:26:0x0051, B:30:0x0062, B:17:0x0077, B:19:0x007b, B:20:0x0082), top: B:1:0x0000 }] */
    /* JADX WARN: Removed duplicated region for block: B:15:0x0072 A[SYNTHETIC] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    private final void hookChattingUI(de.robv.android.xposed.callbacks.XC_LoadPackage.LoadPackageParam r11) {
        /*
            r10 = this;
            java.lang.ClassLoader r0 = r11.classLoader     // Catch: java.lang.Throwable -> L95
            java.lang.String r1 = "com.soft.blued.ui.msg.adapter.MsgChattingAdapter"
            java.lang.Class r0 = r0.loadClass(r1)     // Catch: java.lang.Throwable -> L95
            r1 = 0
            java.lang.ClassLoader r2 = r11.classLoader     // Catch: java.lang.Throwable -> L12
            java.lang.String r3 = "com.blued.android.chat.model.ChattingModel"
            java.lang.Class r11 = r2.loadClass(r3)     // Catch: java.lang.Throwable -> L12
            goto L1c
        L12:
            java.lang.ClassLoader r11 = r11.classLoader     // Catch: java.lang.Throwable -> L1b
            java.lang.String r2 = "com.blued.android.chat.core.worker.chat.model.MsgChattingModel"
            java.lang.Class r11 = r11.loadClass(r2)     // Catch: java.lang.Throwable -> L1b
            goto L1c
        L1b:
            r11 = r1
        L1c:
            java.lang.reflect.Method[] r2 = r0.getDeclaredMethods()     // Catch: java.lang.Throwable -> L95
            java.lang.String r3 = "getDeclaredMethods(...)"
            kotlin.jvm.internal.Intrinsics.checkNotNullExpressionValue(r2, r3)     // Catch: java.lang.Throwable -> L95
            java.lang.Object[] r2 = (java.lang.Object[]) r2     // Catch: java.lang.Throwable -> L95
            int r3 = r2.length     // Catch: java.lang.Throwable -> L95
            r4 = 0
            r5 = r4
        L2a:
            if (r5 >= r3) goto L77
            r6 = r2[r5]     // Catch: java.lang.Throwable -> L95
            r7 = r6
            java.lang.reflect.Method r7 = (java.lang.reflect.Method) r7     // Catch: java.lang.Throwable -> L95
            java.lang.String r8 = r7.getName()     // Catch: java.lang.Throwable -> L95
            java.lang.String r9 = "b"
            boolean r8 = kotlin.jvm.internal.Intrinsics.areEqual(r8, r9)     // Catch: java.lang.Throwable -> L95
            if (r8 != 0) goto L49
            java.lang.String r8 = r7.getName()     // Catch: java.lang.Throwable -> L95
            java.lang.String r9 = "a"
            boolean r8 = kotlin.jvm.internal.Intrinsics.areEqual(r8, r9)     // Catch: java.lang.Throwable -> L95
            if (r8 == 0) goto L6f
        L49:
            java.lang.Class[] r8 = r7.getParameterTypes()     // Catch: java.lang.Throwable -> L95
            int r8 = r8.length     // Catch: java.lang.Throwable -> L95
            r9 = 2
            if (r8 != r9) goto L6f
            java.lang.Class[] r8 = r7.getParameterTypes()     // Catch: java.lang.Throwable -> L95
            r8 = r8[r4]     // Catch: java.lang.Throwable -> L95
            java.lang.Class<android.view.View> r9 = android.view.View.class
            boolean r8 = kotlin.jvm.internal.Intrinsics.areEqual(r8, r9)     // Catch: java.lang.Throwable -> L95
            if (r8 == 0) goto L6f
            r8 = 1
            if (r11 == 0) goto L70
            java.lang.Class[] r7 = r7.getParameterTypes()     // Catch: java.lang.Throwable -> L95
            r7 = r7[r8]     // Catch: java.lang.Throwable -> L95
            boolean r7 = kotlin.jvm.internal.Intrinsics.areEqual(r7, r11)     // Catch: java.lang.Throwable -> L95
            if (r7 == 0) goto L6f
            goto L70
        L6f:
            r8 = r4
        L70:
            if (r8 == 0) goto L74
            r1 = r6
            goto L77
        L74:
            int r5 = r5 + 1
            goto L2a
        L77:
            java.lang.reflect.Method r1 = (java.lang.reflect.Method) r1     // Catch: java.lang.Throwable -> L95
            if (r1 == 0) goto L82
            com.bood.hook.AntiRecallHook$hookChattingUI$2$1 r11 = new kotlin.jvm.functions.Function1<de.robv.android.xposed.XC_MethodHook.MethodHookParam, kotlin.Unit>() { // from class: com.bood.hook.AntiRecallHook$hookChattingUI$2$1
                static {
                    /*
                        com.bood.hook.AntiRecallHook$hookChattingUI$2$1 r0 = new com.bood.hook.AntiRecallHook$hookChattingUI$2$1
                        r0.<init>()
                        
                        // error: 0x0005: SPUT (r0 I:com.bood.hook.AntiRecallHook$hookChattingUI$2$1) com.bood.hook.AntiRecallHook$hookChattingUI$2$1.INSTANCE com.bood.hook.AntiRecallHook$hookChattingUI$2$1
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookChattingUI$2$1.<clinit>():void");
                }

                {
                    /*
                        r1 = this;
                        r0 = 1
                        r1.<init>(r0)
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookChattingUI$2$1.<init>():void");
                }

                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ kotlin.Unit invoke(de.robv.android.xposed.XC_MethodHook.MethodHookParam r1) {
                    /*
                        r0 = this;
                        de.robv.android.xposed.XC_MethodHook$MethodHookParam r1 = (de.robv.android.xposed.XC_MethodHook.MethodHookParam) r1
                        r0.invoke2(r1)
                        kotlin.Unit r1 = kotlin.Unit.INSTANCE
                        return r1
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookChattingUI$2$1.invoke(java.lang.Object):java.lang.Object");
                }

                /* JADX WARN: Can't wrap try/catch for region: R(14:(4:12|13|(1:15)(1:77)|(1:17)(1:76))|18|(1:73)(1:20)|(11:71|72|(1:28)|29|(1:31)(1:68)|32|33|(1:35)(1:66)|36|(1:41)|(1:(4:54|(1:56)(1:59)|57|58)(2:60|61))(1:(2:63|64)(1:65)))|23|(2:25|28)|29|(0)(0)|32|33|(0)(0)|36|(2:38|41)|(0)(0)) */
                /* JADX WARN: Code restructure failed: missing block: B:44:0x009f, code lost:
                
                    if (kotlin.text.StringsKt.contains$default((java.lang.CharSequence) r11, (java.lang.CharSequence) "llhook_anti_recall", false, 2, (java.lang.Object) null) == false) goto L64;
                 */
                /* JADX WARN: Code restructure failed: missing block: B:46:0x00aa, code lost:
                
                    if (new org.json.JSONObject(r11).optBoolean("llhook_anti_recall", false) == false) goto L64;
                 */
                /* JADX WARN: Code restructure failed: missing block: B:47:0x00ac, code lost:
                
                    if (r1 != null) goto L62;
                 */
                /* JADX WARN: Code restructure failed: missing block: B:48:0x00ae, code lost:
                
                    r11 = "已拦截撤回";
                 */
                /* JADX WARN: Code restructure failed: missing block: B:49:0x00b1, code lost:
                
                    r1 = r11;
                 */
                /* JADX WARN: Code restructure failed: missing block: B:50:0x00b3, code lost:
                
                    r11 = r1 + " | 已拦截撤回";
                 */
                /* JADX WARN: Code restructure failed: missing block: B:74:0x004a, code lost:
                
                    if (r6.intValue() != 2) goto L27;
                 */
                /* JADX WARN: Removed duplicated region for block: B:31:0x0074 A[Catch: all -> 0x00fe, TRY_LEAVE, TryCatch #2 {all -> 0x00fe, blocks: (B:3:0x0009, B:5:0x0013, B:9:0x001a, B:25:0x005c, B:29:0x0068, B:31:0x0074, B:56:0x00cf, B:57:0x00ea, B:59:0x00dd, B:60:0x00f0, B:63:0x00fa, B:69:0x004f, B:73:0x0046, B:79:0x003e, B:13:0x0022, B:15:0x002c, B:17:0x0032), top: B:2:0x0009, inners: #1 }] */
                /* JADX WARN: Removed duplicated region for block: B:35:0x0082 A[Catch: all -> 0x00c7, TryCatch #0 {all -> 0x00c7, blocks: (B:33:0x0078, B:35:0x0082, B:36:0x0086, B:38:0x008b, B:43:0x0095, B:45:0x00a1, B:50:0x00b3), top: B:32:0x0078 }] */
                /* JADX WARN: Removed duplicated region for block: B:53:0x00c9  */
                /* JADX WARN: Removed duplicated region for block: B:62:0x00f8  */
                /* JADX WARN: Removed duplicated region for block: B:66:0x0085  */
                /* JADX WARN: Removed duplicated region for block: B:68:0x0077  */
                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                /*
                    Code decompiled incorrectly, please refer to instructions dump.
                    To view partially-correct add '--show-bad-code' argument
                */
                public final void invoke2(de.robv.android.xposed.XC_MethodHook.MethodHookParam r11) {
                    /*
                        Method dump skipped, instructions count: 259
                        To view this dump add '--comments-level debug' option
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookChattingUI$2$1.invoke2(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            }     // Catch: java.lang.Throwable -> L95
            kotlin.jvm.functions.Function1 r11 = (kotlin.jvm.functions.Function1) r11     // Catch: java.lang.Throwable -> L95
            com.github.kyuubiran.ezxhelper.utils.HookUtilsKt.hookAfter(r1, r11)     // Catch: java.lang.Throwable -> L95
        L82:
            kotlin.jvm.internal.Intrinsics.checkNotNull(r0)     // Catch: java.lang.Throwable -> L95
            com.bood.hook.AntiRecallHook$hookChattingUI$3 r11 = new kotlin.jvm.functions.Function1<java.lang.reflect.Method, java.lang.Boolean>() { // from class: com.bood.hook.AntiRecallHook$hookChattingUI$3
                static {
                    /*
                        com.bood.hook.AntiRecallHook$hookChattingUI$3 r0 = new com.bood.hook.AntiRecallHook$hookChattingUI$3
                        r0.<init>()
                        
                        // error: 0x0005: SPUT (r0 I:com.bood.hook.AntiRecallHook$hookChattingUI$3) com.bood.hook.AntiRecallHook$hookChattingUI$3.INSTANCE com.bood.hook.AntiRecallHook$hookChattingUI$3
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookChattingUI$3.<clinit>():void");
                }

                {
                    /*
                        r1 = this;
                        r0 = 1
                        r1.<init>(r0)
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookChattingUI$3.<init>():void");
                }

                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ java.lang.Boolean invoke(java.lang.reflect.Method r1) {
                    /*
                        r0 = this;
                        java.lang.reflect.Method r1 = (java.lang.reflect.Method) r1
                        java.lang.Boolean r1 = r0.invoke(r1)
                        return r1
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookChattingUI$3.invoke(java.lang.Object):java.lang.Object");
                }

                @Override // kotlin.jvm.functions.Function1
                public final java.lang.Boolean invoke(java.lang.reflect.Method r5) {
                    /*
                        r4 = this;
                        java.lang.String r0 = "$this$findMethod"
                        kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r5, r0)
                        java.lang.String r0 = r5.getName()
                        java.lang.String r1 = "a"
                        boolean r0 = kotlin.jvm.internal.Intrinsics.areEqual(r0, r1)
                        r1 = 0
                        if (r0 == 0) goto L47
                        java.lang.Class[] r0 = r5.getParameterTypes()
                        int r0 = r0.length
                        r2 = 3
                        if (r0 != r2) goto L47
                        java.lang.Class[] r0 = r5.getParameterTypes()
                        r0 = r0[r1]
                        java.lang.Class r2 = java.lang.Integer.TYPE
                        boolean r0 = kotlin.jvm.internal.Intrinsics.areEqual(r0, r2)
                        if (r0 == 0) goto L47
                        java.lang.Class[] r0 = r5.getParameterTypes()
                        r2 = 1
                        r0 = r0[r2]
                        java.lang.Class<android.view.View> r3 = android.view.View.class
                        boolean r0 = kotlin.jvm.internal.Intrinsics.areEqual(r0, r3)
                        if (r0 == 0) goto L47
                        java.lang.Class[] r5 = r5.getParameterTypes()
                        r0 = 2
                        r5 = r5[r0]
                        java.lang.Class<android.view.ViewGroup> r0 = android.view.ViewGroup.class
                        boolean r5 = kotlin.jvm.internal.Intrinsics.areEqual(r5, r0)
                        if (r5 == 0) goto L47
                        r1 = r2
                    L47:
                        java.lang.Boolean r5 = java.lang.Boolean.valueOf(r1)
                        return r5
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookChattingUI$3.invoke(java.lang.reflect.Method):java.lang.Boolean");
                }
            }     // Catch: java.lang.Throwable -> L95
            kotlin.jvm.functions.Function1 r11 = (kotlin.jvm.functions.Function1) r11     // Catch: java.lang.Throwable -> L95
            java.lang.reflect.Method r11 = com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt.findMethod(r0, r4, r11)     // Catch: java.lang.Throwable -> L95
            com.bood.hook.AntiRecallHook$hookChattingUI$4 r0 = new kotlin.jvm.functions.Function1<de.robv.android.xposed.XC_MethodHook.MethodHookParam, kotlin.Unit>() { // from class: com.bood.hook.AntiRecallHook$hookChattingUI$4
                static {
                    /*
                        com.bood.hook.AntiRecallHook$hookChattingUI$4 r0 = new com.bood.hook.AntiRecallHook$hookChattingUI$4
                        r0.<init>()
                        
                        // error: 0x0005: SPUT (r0 I:com.bood.hook.AntiRecallHook$hookChattingUI$4) com.bood.hook.AntiRecallHook$hookChattingUI$4.INSTANCE com.bood.hook.AntiRecallHook$hookChattingUI$4
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookChattingUI$4.<clinit>():void");
                }

                {
                    /*
                        r1 = this;
                        r0 = 1
                        r1.<init>(r0)
                        return
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookChattingUI$4.<init>():void");
                }

                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ kotlin.Unit invoke(de.robv.android.xposed.XC_MethodHook.MethodHookParam r1) {
                    /*
                        r0 = this;
                        de.robv.android.xposed.XC_MethodHook$MethodHookParam r1 = (de.robv.android.xposed.XC_MethodHook.MethodHookParam) r1
                        r0.invoke2(r1)
                        kotlin.Unit r1 = kotlin.Unit.INSTANCE
                        return r1
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookChattingUI$4.invoke(java.lang.Object):java.lang.Object");
                }

                /* JADX WARN: Removed duplicated region for block: B:41:0x009f  */
                /* JADX WARN: Removed duplicated region for block: B:43:0x00a4 A[Catch: all -> 0x00b8, TRY_LEAVE, TryCatch #0 {all -> 0x00b8, blocks: (B:26:0x0066, B:28:0x0070, B:29:0x0074, B:31:0x0079, B:36:0x0085, B:38:0x0092, B:43:0x00a4), top: B:25:0x0066 }] */
                /* JADX WARN: Removed duplicated region for block: B:46:0x00ba  */
                /* JADX WARN: Removed duplicated region for block: B:53:0x0108  */
                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                /*
                    Code decompiled incorrectly, please refer to instructions dump.
                    To view partially-correct add '--show-bad-code' argument
                */
                public final void invoke2(de.robv.android.xposed.XC_MethodHook.MethodHookParam r12) {
                    /*
                        Method dump skipped, instructions count: 271
                        To view this dump add '--comments-level debug' option
                    */
                    throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook$hookChattingUI$4.invoke2(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                }
            }     // Catch: java.lang.Throwable -> L95
            kotlin.jvm.functions.Function1 r0 = (kotlin.jvm.functions.Function1) r0     // Catch: java.lang.Throwable -> L95
            com.github.kyuubiran.ezxhelper.utils.HookUtilsKt.hookAfter(r11, r0)     // Catch: java.lang.Throwable -> L95
            goto L99
        L95:
            r11 = move-exception
            r11.printStackTrace()
        L99:
            return
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AntiRecallHook.hookChattingUI(de.robv.android.xposed.callbacks.XC_LoadPackage$LoadPackageParam):void");
    }

    static /* synthetic */ ViewGroup findViewByName$find$default(String str, View view, int i, int i2, Object obj) {
        if ((i2 & 4) != 0) {
            i = 0;
        }
        return findViewByName$find(str, view, i);
    }

    private static final ViewGroup findViewByName$find(String str, View view, int i) {
        if (i <= 10 && (view instanceof ViewGroup)) {
            ViewGroup viewGroup = (ViewGroup) view;
            int id = viewGroup.getId();
            if (id != -1) {
                try {
                    if (Intrinsics.areEqual(((ViewGroup) view).getResources().getResourceEntryName(id), str)) {
                        return (ViewGroup) view;
                    }
                } catch (Throwable unused) {
                }
            }
            int childCount = viewGroup.getChildCount();
            for (int i2 = 0; i2 < childCount; i2++) {
                View childAt = viewGroup.getChildAt(i2);
                Intrinsics.checkNotNullExpressionValue(childAt, "getChildAt(...)");
                ViewGroup findViewByName$find = findViewByName$find(str, childAt, i + 1);
                if (findViewByName$find != null) {
                    return findViewByName$find;
                }
            }
        }
        return null;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final ViewGroup findViewByName(ViewGroup root, String name) {
        return findViewByName$find$default(name, root, 0, 4, null);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final TextView makeBurnTextView(Context context, String text) {
        TextView textView = new TextView(context);
        textView.setTag("fuck_blued_notify");
        textView.setTextSize(10.0f);
        textView.setText(text);
        textView.setTextColor(-1);
        textView.setGravity(GravityCompat.START);
        AntiRecallHook antiRecallHook = INSTANCE;
        textView.setPadding(antiRecallHook.dp2px(context, 8.0f), antiRecallHook.dp2px(context, 4.0f), antiRecallHook.dp2px(context, 8.0f), antiRecallHook.dp2px(context, 4.0f));
        LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(-2, -2);
        layoutParams.setMargins(antiRecallHook.dp2px(context, 8.0f), antiRecallHook.dp2px(context, 8.0f), antiRecallHook.dp2px(context, 8.0f), antiRecallHook.dp2px(context, 8.0f));
        textView.setLayoutParams(layoutParams);
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setColor(Color.parseColor("#407EFD"));
        gradientDrawable.setAlpha(255);
        gradientDrawable.setCornerRadius(12.0f);
        textView.setBackgroundDrawable(gradientDrawable);
        return textView;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final TextView makeCommonTextView(Context context, String text) {
        TextView textView = new TextView(context);
        textView.setTag("fuck_blued_notify");
        textView.setTextSize(11.0f);
        textView.setText(text);
        textView.setTextColor(Color.parseColor("#A3A3A3"));
        textView.setGravity(GravityCompat.START);
        AntiRecallHook antiRecallHook = INSTANCE;
        textView.setPadding(antiRecallHook.dp2px(context, 30.0f), 0, antiRecallHook.dp2px(context, 20.0f), antiRecallHook.dp2px(context, 10.0f));
        LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(-1, -2);
        layoutParams.setMargins(antiRecallHook.dp2px(context, 162.0f), -antiRecallHook.dp2px(context, 10.0f), 0, 0);
        textView.setLayoutParams(layoutParams);
        return textView;
    }

    private final int dp2px(Context context, float dp) {
        return (int) ((dp * context.getResources().getDisplayMetrics().density) + 0.5f);
    }
}
