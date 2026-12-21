package com.bood.hook;

import androidx.constraintlayout.core.motion.utils.TypedValues;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.recyclerview.widget.ItemTouchHelper;
import com.bood.hook.Config;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Method;
import java.lang.reflect.Modifier;
import java.util.Iterator;
import java.util.List;
import kotlin.Metadata;
import kotlin.collections.CollectionsKt;
import kotlin.concurrent.ThreadsKt;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;

/* compiled from: SyncHistoryHook.kt */
@Metadata(d1 = {"\u0000D\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\f\n\u0002\u0010\u0002\n\u0000\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\b\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\u0004\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0016\u0010\u0011\u001a\b\u0012\u0002\b\u0003\u0018\u00010\b2\u0006\u0010\u0012\u001a\u00020\u0006H\u0002J.\u0010\u0013\u001a\u0004\u0018\u00010\f2\n\u0010\u0014\u001a\u0006\u0012\u0002\b\u00030\b2\n\u0010\u0015\u001a\u0006\u0012\u0002\b\u00030\b2\n\u0010\u0016\u001a\u0006\u0012\u0002\b\u00030\bH\u0002J\u0016\u0010\u0017\u001a\b\u0012\u0002\b\u0003\u0018\u00010\b2\u0006\u0010\u0012\u001a\u00020\u0006H\u0002J\"\u0010\u0018\u001a\u00020\u00192\b\u0010\u001a\u001a\u0004\u0018\u00010\u001b2\u0006\u0010\u001c\u001a\u00020\u001d2\u0006\u0010\u001e\u001a\u00020\u001dH\u0002J\u0010\u0010\u001f\u001a\u00020\u00192\u0006\u0010 \u001a\u00020!H\u0002J\u0010\u0010\"\u001a\u00020\u00192\u0006\u0010 \u001a\u00020!H\u0016J\u0010\u0010#\u001a\u00020\u00192\u0006\u0010\u0012\u001a\u00020\u0006H\u0002J\u0006\u0010$\u001a\u00020\u0019R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u0010\u0010\u0005\u001a\u0004\u0018\u00010\u0006X\u0082\u000e¢\u0006\u0002\n\u0000R\u0014\u0010\u0007\u001a\b\u0012\u0002\b\u0003\u0018\u00010\bX\u0082\u000e¢\u0006\u0002\n\u0000R\u0014\u0010\t\u001a\b\u0012\u0002\b\u0003\u0018\u00010\bX\u0082\u000e¢\u0006\u0002\n\u0000R\u0014\u0010\n\u001a\b\u0012\u0002\b\u0003\u0018\u00010\bX\u0082\u000e¢\u0006\u0002\n\u0000R\u0010\u0010\u000b\u001a\u0004\u0018\u00010\fX\u0082\u000e¢\u0006\u0002\n\u0000R\u0014\u0010\r\u001a\b\u0012\u0002\b\u0003\u0018\u00010\bX\u0082\u000e¢\u0006\u0002\n\u0000R\u0014\u0010\u000e\u001a\b\u0012\u0002\b\u0003\u0018\u00010\bX\u0082\u000e¢\u0006\u0002\n\u0000R\u0014\u0010\u000f\u001a\b\u0012\u0002\b\u0003\u0018\u00010\bX\u0082\u000e¢\u0006\u0002\n\u0000R\u0014\u0010\u0010\u001a\b\u0012\u0002\b\u0003\u0018\u00010\bX\u0082\u000e¢\u0006\u0002\n\u0000¨\u0006%"}, d2 = {"Lcom/bood/hook/SyncHistoryHook;", "Lcom/bood/hook/BaseHook;", "()V", "TAG", "", "appClassLoader", "Ljava/lang/ClassLoader;", "imClass", "Ljava/lang/Class;", "listenerClass", "syncErrorCodeClass", "syncMethod", "Ljava/lang/reflect/Method;", "syncOuterClass", "syncRequestClass", "syncResponseClass", "syncTypeClass", "findListenerClass", "classLoader", "findSyncMethod", "imClazz", "syncRequestClazz", "listenerClazz", "findSyncOuterClass", "handleSyncResponse", "", "response", "", "sessionType", "", "sessionId", "hookIMInit", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "init", "preloadClasses", "syncAllMessages", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class SyncHistoryHook implements BaseHook {
    public static final SyncHistoryHook INSTANCE = new SyncHistoryHook();
    private static final String TAG = "【历史同步】";
    private static ClassLoader appClassLoader;
    private static Class<?> imClass;
    private static Class<?> listenerClass;
    private static Class<?> syncErrorCodeClass;
    private static Method syncMethod;
    private static Class<?> syncOuterClass;
    private static Class<?> syncRequestClass;
    private static Class<?> syncResponseClass;
    private static Class<?> syncTypeClass;

    private SyncHistoryHook() {
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        appClassLoader = lpparam.classLoader;
        ClassLoader classLoader = lpparam.classLoader;
        Intrinsics.checkNotNullExpressionValue(classLoader, "classLoader");
        preloadClasses(classLoader);
        hookIMInit(lpparam);
        XposedBridge.log("【历史同步】 初始化完成");
    }

    private final void preloadClasses(ClassLoader classLoader) {
        try {
            Iterator it = CollectionsKt.listOf((Object[]) new String[]{"com.blued.android.module.p235im.C4874IM", "com.blued.android.module.im.C4874IM", "com.blued.android.module.im.IM", "com.blued.android.module.p235im.IM"}).iterator();
            while (true) {
                if (!it.hasNext()) {
                    break;
                }
                String str = (String) it.next();
                Class<?> findClassIfExists = XposedHelpers.findClassIfExists(str, classLoader);
                imClass = findClassIfExists;
                if (findClassIfExists != null) {
                    XposedBridge.log("【历史同步】 找到IM类: " + str);
                    break;
                }
            }
            Iterator it2 = CollectionsKt.listOf((Object[]) new String[]{"com.blued.p250im.sync.SyncOuterClass", "com.blued.im.sync.SyncOuterClass", "com.blued.p250im.sync.Sync", "com.blued.im.sync.Sync"}).iterator();
            while (true) {
                if (!it2.hasNext()) {
                    break;
                }
                String str2 = (String) it2.next();
                Class<?> findClassIfExists2 = XposedHelpers.findClassIfExists(str2, classLoader);
                syncOuterClass = findClassIfExists2;
                if (findClassIfExists2 != null) {
                    XposedBridge.log("【历史同步】 找到SyncOuter类: " + str2);
                    break;
                }
            }
            Class<?> cls = syncOuterClass;
            if (cls != null) {
                Intrinsics.checkNotNull(cls);
                String name = cls.getName();
                syncRequestClass = XposedHelpers.findClassIfExists(name + "$SyncRequest", classLoader);
                syncTypeClass = XposedHelpers.findClassIfExists(name + "$SyncType", classLoader);
                syncResponseClass = XposedHelpers.findClassIfExists(name + "$SyncResponse", classLoader);
                Class<?> cls2 = syncOuterClass;
                Intrinsics.checkNotNull(cls2);
                String name2 = cls2.getName();
                Intrinsics.checkNotNull(name2);
                Iterator it3 = CollectionsKt.listOf((Object[]) new String[]{StringsKt.substringBeforeLast$default(name2, '.', (String) null, 2, (Object) null) + ".SyncErrorCode$ErrorCode", "com.blued.p250im.sync.SyncErrorCode$ErrorCode", "com.blued.im.sync.SyncErrorCode$ErrorCode"}).iterator();
                while (true) {
                    if (!it3.hasNext()) {
                        break;
                    }
                    String str3 = (String) it3.next();
                    Class<?> findClassIfExists3 = XposedHelpers.findClassIfExists(str3, classLoader);
                    syncErrorCodeClass = findClassIfExists3;
                    if (findClassIfExists3 != null) {
                        XposedBridge.log("【历史同步】 找到SyncErrorCode类: " + str3);
                        break;
                    }
                }
            }
            Class<?> findListenerClass = findListenerClass(classLoader);
            listenerClass = findListenerClass;
            Class<?> cls3 = imClass;
            if (cls3 != null && syncRequestClass != null && findListenerClass != null) {
                Intrinsics.checkNotNull(cls3);
                Class<?> cls4 = syncRequestClass;
                Intrinsics.checkNotNull(cls4);
                Class<?> cls5 = listenerClass;
                Intrinsics.checkNotNull(cls5);
                syncMethod = findSyncMethod(cls3, cls4, cls5);
            }
            boolean z = imClass != null;
            boolean z2 = syncOuterClass != null;
            boolean z3 = syncRequestClass != null;
            boolean z4 = syncTypeClass != null;
            boolean z5 = listenerClass != null;
            Method method = syncMethod;
            XposedBridge.log("【历史同步】 类预加载完成: IM=" + z + ", SyncOuter=" + z2 + ", SyncRequest=" + z3 + ", SyncType=" + z4 + ", Listener=" + z5 + ", SyncMethod=" + (method != null) + "(" + (method != null ? method.getName() : null) + ")");
        } catch (Throwable th) {
            XposedBridge.log("【历史同步】 类预加载异常: " + th.getMessage());
        }
    }

    private final void hookIMInit(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Iterator it = CollectionsKt.listOf((Object[]) new String[]{"com.blued.android.module.p235im.C4874IM", "com.blued.android.module.im.C4874IM", "com.blued.android.module.im.IM", "com.blued.android.module.p235im.IM"}).iterator();
            Class cls = null;
            while (true) {
                if (!it.hasNext()) {
                    break;
                }
                String str = (String) it.next();
                Class findClassIfExists = XposedHelpers.findClassIfExists(str, lpparam.classLoader);
                if (findClassIfExists != null) {
                    XposedBridge.log("【历史同步】 找到IM类用于Hook: " + str);
                    cls = findClassIfExists;
                    break;
                }
                cls = findClassIfExists;
            }
            if (cls == null) {
                XposedBridge.log("【历史同步】 找不到IM类，跳过Hook");
            } else {
                XposedBridge.hookAllMethods(cls, "m26806a", new XC_MethodHook() { // from class: com.bood.hook.SyncHistoryHook$hookIMInit$1
                    protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                        Intrinsics.checkNotNullParameter(param, "param");
                        XposedBridge.log("【历史同步】 IM初始化完成，gRPC通道已建立");
                    }
                });
                XposedBridge.log("【历史同步】 Hook IM初始化 成功");
            }
        } catch (Throwable th) {
            XposedBridge.log("【历史同步】 Hook IM初始化 失败：" + th);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void handleSyncResponse(Object response, int sessionType, int sessionId) {
        Object newInstance;
        Object callStaticMethod;
        int i;
        int i2;
        Iterator it;
        Object obj;
        int i3;
        Long l;
        long longValue;
        long longValue2;
        String str;
        Integer num;
        int intValue;
        int intValue2;
        Double d;
        double doubleValue;
        int intValue3;
        Object obj2;
        Integer num2;
        int intValue4;
        String str2;
        int i4;
        Object obj3;
        Object callMethod;
        long j;
        Object callMethod2;
        int i5 = sessionId;
        try {
            if (response == null) {
                XposedBridge.log("【历史同步】 同步响应为null");
                return;
            }
            int i6 = 0;
            XposedHelpers.callMethod(response, "getError", new Object[0]);
            Object callMethod3 = XposedHelpers.callMethod(response, "getErrorValue", new Object[0]);
            Integer num3 = callMethod3 instanceof Integer ? (Integer) callMethod3 : null;
            int intValue5 = num3 != null ? num3.intValue() : -1;
            if (intValue5 != 0) {
                XposedBridge.log("【历史同步】 同步错误: errorValue=" + intValue5);
                return;
            }
            Object callMethod4 = XposedHelpers.callMethod(response, "getMessagesList", new Object[0]);
            List list = callMethod4 instanceof List ? (List) callMethod4 : null;
            if (list == null) {
                list = CollectionsKt.emptyList();
            }
            XposedBridge.log("【历史同步】 同步成功: 收到 " + list.size() + " 条消息");
            ClassLoader classLoader = appClassLoader;
            if (classLoader == null) {
                return;
            }
            Class findClassIfExists = XposedHelpers.findClassIfExists("com.blued.android.chat.utils.ChatHelper", classLoader);
            if (findClassIfExists != null) {
                newInstance = XposedHelpers.callStaticMethod(findClassIfExists, "getGson", new Object[0]);
            } else {
                Class findClassIfExists2 = XposedHelpers.findClassIfExists("com.google.gson.Gson", classLoader);
                newInstance = findClassIfExists2 != null ? findClassIfExists2.newInstance() : null;
            }
            Class findClassIfExists3 = XposedHelpers.findClassIfExists("com.blued.android.chat.ChatDBImpl", classLoader);
            Object newInstance2 = findClassIfExists3 != null ? findClassIfExists3.newInstance() : null;
            Class findClassIfExists4 = XposedHelpers.findClassIfExists("com.blued.android.chat.model.SyncChattingModel", classLoader);
            Iterator it2 = list.iterator();
            int i7 = 0;
            int i8 = 0;
            while (it2.hasNext()) {
                Object next = it2.next();
                try {
                    Object callMethod5 = XposedHelpers.callMethod(next, "getMsgId", new Object[i6]);
                    if (callMethod5 instanceof Long) {
                        try {
                            l = (Long) callMethod5;
                        } catch (Throwable unused) {
                            it = it2;
                            obj = newInstance;
                            i3 = i7;
                            i5 = sessionId;
                            newInstance = obj;
                            it2 = it;
                            i7 = i3;
                            i6 = 0;
                        }
                    } else {
                        l = null;
                    }
                    longValue = l != null ? l.longValue() : 0L;
                    Object callMethod6 = XposedHelpers.callMethod(next, "getTimestamp", new Object[i6]);
                    Long l2 = callMethod6 instanceof Long ? (Long) callMethod6 : null;
                    longValue2 = l2 != null ? l2.longValue() : 0L;
                    Object callMethod7 = XposedHelpers.callMethod(next, "getBody", new Object[i6]);
                    str = callMethod7 instanceof String ? (String) callMethod7 : null;
                    if (str == null) {
                        str = "";
                    }
                    it = it2;
                } catch (Throwable unused2) {
                    it = it2;
                }
                try {
                    Object callMethod8 = XposedHelpers.callMethod(next, "getSessionId", new Object[i6]);
                    if (callMethod8 instanceof Integer) {
                        try {
                            num = (Integer) callMethod8;
                        } catch (Throwable unused3) {
                            obj = newInstance;
                            i3 = i7;
                            i5 = sessionId;
                            newInstance = obj;
                            it2 = it;
                            i7 = i3;
                            i6 = 0;
                        }
                    } else {
                        num = null;
                    }
                    intValue = num != null ? num.intValue() : i6;
                    Object callMethod9 = XposedHelpers.callMethod(next, "getSessionType", new Object[i6]);
                    Integer num4 = callMethod9 instanceof Integer ? (Integer) callMethod9 : null;
                    intValue2 = num4 != null ? num4.intValue() : i6;
                    i3 = i7;
                    try {
                        Object callMethod10 = XposedHelpers.callMethod(next, "getDistance", new Object[i6]);
                        if (callMethod10 instanceof Double) {
                            try {
                                d = (Double) callMethod10;
                            } catch (Throwable unused4) {
                                obj = newInstance;
                                i5 = sessionId;
                                newInstance = obj;
                                it2 = it;
                                i7 = i3;
                                i6 = 0;
                            }
                        } else {
                            d = null;
                        }
                        doubleValue = d != null ? d.doubleValue() : 0.0d;
                        Object callMethod11 = XposedHelpers.callMethod(next, "getIsRead", new Object[i6]);
                        Integer num5 = callMethod11 instanceof Integer ? (Integer) callMethod11 : null;
                        intValue3 = num5 != null ? num5.intValue() : i6;
                        obj2 = newInstance2;
                        try {
                            Object callMethod12 = XposedHelpers.callMethod(next, "getIsDeleted", new Object[i6]);
                            if (callMethod12 instanceof Integer) {
                                try {
                                    num2 = (Integer) callMethod12;
                                } catch (Throwable unused5) {
                                    obj = newInstance;
                                    newInstance2 = obj2;
                                    i5 = sessionId;
                                    newInstance = obj;
                                    it2 = it;
                                    i7 = i3;
                                    i6 = 0;
                                }
                            } else {
                                num2 = null;
                            }
                            intValue4 = num2 != null ? num2.intValue() : i6;
                        } catch (Throwable unused6) {
                            obj = newInstance;
                        }
                    } catch (Throwable unused7) {
                        obj = newInstance;
                        i5 = sessionId;
                        newInstance = obj;
                        it2 = it;
                        i7 = i3;
                        i6 = 0;
                    }
                } catch (Throwable unused8) {
                    obj = newInstance;
                    i3 = i7;
                    i5 = sessionId;
                    newInstance = obj;
                    it2 = it;
                    i7 = i3;
                    i6 = 0;
                }
                if (i5 > 0 && intValue != i5) {
                    i8++;
                    XposedBridge.log("【历史同步】 跳过非目标消息: msgId=" + longValue + ", sessionId=" + intValue + " (目标: " + i5 + ")");
                    it2 = it;
                    i7 = i3;
                    newInstance2 = obj2;
                } else {
                    if (str.length() > 200) {
                        String substring = str.substring(i6, ItemTouchHelper.Callback.DEFAULT_DRAG_ANIMATION_DURATION);
                        Intrinsics.checkNotNullExpressionValue(substring, "substring(...)");
                        str2 = substring + "...";
                    } else {
                        str2 = str;
                    }
                    int i9 = i8;
                    long j2 = longValue2;
                    try {
                        i4 = i9;
                        try {
                            XposedBridge.log("【历史同步】 消息: msgId=" + longValue + ", sessionId=" + intValue + ", sessionType=" + intValue2 + ", timestamp=" + j2 + ", isDeleted=" + intValue4 + ", isRead=" + intValue3);
                            XposedBridge.log("【历史同步】 消息内容预览: " + str2);
                        } catch (Throwable unused9) {
                            obj = newInstance;
                            newInstance2 = obj2;
                            i8 = i4;
                            i5 = sessionId;
                            newInstance = obj;
                            it2 = it;
                            i7 = i3;
                            i6 = 0;
                        }
                    } catch (Throwable unused10) {
                        obj = newInstance;
                        i4 = i9;
                    }
                    if ((str.length() > 0) && newInstance != null && findClassIfExists4 != null) {
                        try {
                            callMethod = XposedHelpers.callMethod(newInstance, "fromJson", new Object[]{str, findClassIfExists4});
                        } catch (Throwable unused11) {
                            obj3 = newInstance;
                        }
                        if (callMethod != null) {
                            XposedHelpers.setIntField(callMethod, "sessionId", intValue);
                            XposedHelpers.setShortField(callMethod, "sessionType", (short) intValue2);
                            XposedHelpers.setLongField(callMethod, "msgId", longValue);
                            XposedHelpers.setLongField(callMethod, "timestamp", j2);
                            XposedHelpers.setDoubleField(callMethod, "distance", doubleValue);
                            long longField = XposedHelpers.getLongField(callMethod, TypedValues.TransitionType.S_FROM);
                            Object staticObjectField = XposedHelpers.getStaticObjectField(XposedHelpers.findClassIfExists(Config.TargetClasses.CHAT_MANAGER, classLoader), "userInfo");
                            if (staticObjectField != null) {
                                try {
                                    long longField2 = XposedHelpers.getLongField(staticObjectField, "uid");
                                    obj3 = newInstance;
                                    j = longField2;
                                } catch (Throwable unused12) {
                                    obj3 = newInstance;
                                    i7 = i3;
                                    newInstance2 = obj2;
                                }
                            } else {
                                obj3 = newInstance;
                                j = 0;
                            }
                            try {
                                XposedHelpers.setBooleanField(callMethod, "isRead", false);
                                XposedHelpers.setBooleanField(callMethod, "isDeleted", intValue4 == 1);
                                XposedBridge.log("【历史同步】 消息发送者: fromId=" + longField + ", 我的UID=" + j + ", 原始isRead=" + intValue3);
                                callMethod2 = XposedHelpers.callMethod(callMethod, "toChattingModel", new Object[0]);
                            } catch (Throwable unused13) {
                                newInstance2 = obj2;
                                i7 = i3;
                                i5 = sessionId;
                                newInstance = obj3;
                                it2 = it;
                                i8 = i4;
                                i6 = 0;
                            }
                            if (obj2 != null && callMethod2 != null) {
                                newInstance2 = obj2;
                                try {
                                    XposedHelpers.callMethod(newInstance2, "saveMessage", new Object[]{callMethod2});
                                    i7 = i3 + 1;
                                    try {
                                        XposedBridge.log("【历史同步】 已保存消息: msgId=" + longValue + ", sessionId=" + intValue);
                                    } catch (Throwable unused14) {
                                    }
                                } catch (Throwable unused15) {
                                    i7 = i3;
                                    i5 = sessionId;
                                    newInstance = obj3;
                                    it2 = it;
                                    i8 = i4;
                                    i6 = 0;
                                }
                                i5 = sessionId;
                                newInstance = obj3;
                                it2 = it;
                                i8 = i4;
                                i6 = 0;
                            }
                            newInstance2 = obj2;
                            i5 = sessionId;
                            newInstance = obj3;
                            it2 = it;
                            i7 = i3;
                            i8 = i4;
                            i6 = 0;
                        }
                    }
                    obj3 = newInstance;
                    newInstance2 = obj2;
                    i5 = sessionId;
                    newInstance = obj3;
                    it2 = it;
                    i7 = i3;
                    i8 = i4;
                    i6 = 0;
                }
            }
            int i10 = i7;
            XposedBridge.log("【历史同步】 本次保存了 " + i10 + " 条消息到数据库 (过滤了 " + i8 + " 条其他会话消息)");
            if (i10 > 0) {
                try {
                    Class findClassIfExists5 = XposedHelpers.findClassIfExists(Config.TargetClasses.CHAT_MANAGER, classLoader);
                    if (findClassIfExists5 != null && (callStaticMethod = XposedHelpers.callStaticMethod(findClassIfExists5, "getInstance", new Object[0])) != null) {
                        XposedHelpers.callMethod(callStaticMethod, "triggleSessionListNotify", new Object[0]);
                        XposedBridge.log("【历史同步】 已触发会话列表刷新");
                    }
                } catch (Throwable th) {
                    XposedBridge.log("【历史同步】 触发刷新异常: " + th.getMessage());
                }
            }
            Object callMethod13 = XposedHelpers.callMethod(response, "getContinue", new Object[0]);
            Integer num6 = callMethod13 instanceof Integer ? (Integer) callMethod13 : null;
            if (num6 != null) {
                i2 = num6.intValue();
                i = 1;
            } else {
                i = 1;
                i2 = 0;
            }
            if (i2 == i) {
                Object callMethod14 = XposedHelpers.callMethod(response, "getSyncLocalId", new Object[0]);
                Long l3 = callMethod14 instanceof Long ? (Long) callMethod14 : null;
                XposedBridge.log("【历史同步】 服务器指示还有更多数据，syncLocalId=" + (l3 != null ? l3.longValue() : 0L) + "（已停止，避免死循环）");
                return;
            }
            XposedBridge.log("【历史同步】 同步完成");
        } catch (Throwable th2) {
            XposedBridge.log("【历史同步】 处理同步响应异常: " + th2.getMessage());
            th2.printStackTrace();
        }
    }

    public final void syncAllMessages() {
        ClassLoader classLoader = appClassLoader;
        if (classLoader == null) {
            return;
        }
        ThreadsKt.thread$default(true, false, null, null, 0, new SyncHistoryHook$syncAllMessages$1(classLoader), 30, null);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final Class<?> findSyncOuterClass(ClassLoader classLoader) {
        for (String str : CollectionsKt.listOf((Object[]) new String[]{"com.blued.p250im.sync.SyncOuterClass", "com.blued.im.sync.SyncOuterClass", "com.blued.p250im.sync.Sync", "com.blued.im.sync.Sync"})) {
            Class<?> findClassIfExists = XposedHelpers.findClassIfExists(str, classLoader);
            if (findClassIfExists != null) {
                XposedBridge.log("【历史同步】 找到SyncOuter类: " + str);
                return findClassIfExists;
            }
        }
        XposedBridge.log("【历史同步】 未找到SyncOuterClass");
        return null;
    }

    private final Method findSyncMethod(Class<?> imClazz, Class<?> syncRequestClazz, Class<?> listenerClazz) {
        try {
            Method[] declaredMethods = imClazz.getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods, "getDeclaredMethods(...)");
            for (Method method : declaredMethods) {
                Class<?>[] parameterTypes = method.getParameterTypes();
                if (parameterTypes.length == 2 && Modifier.isStatic(method.getModifiers()) && parameterTypes[0].isAssignableFrom(syncRequestClazz) && parameterTypes[1].isAssignableFrom(listenerClazz)) {
                    XposedBridge.log("【历史同步】 通过签名找到同步方法: " + imClazz.getName() + "#" + method.getName() + "(" + parameterTypes[0].getName() + ", " + parameterTypes[1].getName() + ")");
                    method.setAccessible(true);
                    return method;
                }
            }
        } catch (Throwable th) {
            XposedBridge.log("【历史同步】 查找同步方法异常: " + th.getMessage());
        }
        XposedBridge.log("【历史同步】 未找到签名为 (SyncRequest, OnSyncFinishListener) 的静态方法");
        return null;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final Class<?> findListenerClass(ClassLoader classLoader) {
        for (String str : CollectionsKt.listOf((Object[]) new String[]{"com.blued.android.module.p235im.biz.sync.Sync$OnSyncFinishListener", "com.blued.android.module.im.biz.sync.Sync$OnSyncFinishListener", "com.blued.android.module.p235im.biz.sync.OnSyncFinishListener", "com.blued.android.module.im.biz.sync.OnSyncFinishListener"})) {
            Class<?> findClassIfExists = XposedHelpers.findClassIfExists(str, classLoader);
            if (findClassIfExists != null) {
                XposedBridge.log("【历史同步】 找到Listener类: " + str);
                return findClassIfExists;
            }
        }
        XposedBridge.log("【历史同步】 未找到OnSyncFinishListener类");
        return null;
    }
}
