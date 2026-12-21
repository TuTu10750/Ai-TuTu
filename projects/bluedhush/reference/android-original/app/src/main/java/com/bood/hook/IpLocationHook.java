package com.bood.hook;

import android.app.Application;
import android.content.SharedPreferences;
import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.Config;
import com.bumptech.glide.load.Key;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.net.URLDecoder;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Iterator;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import kotlin.Metadata;
import kotlin.collections.ArraysKt;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.Charsets;
import kotlin.text.StringsKt;
import org.json.JSONArray;
import org.json.JSONObject;

/* compiled from: IpLocationHook.kt */
@Metadata(d1 = {"\u0000f\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\t\n\u0000\n\u0002\u0010\u0011\n\u0002\u0010\u000e\n\u0002\b\u0005\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u000b\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0010\u0000\n\u0002\b\u0006\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0005\n\u0002\u0018\u0002\n\u0002\b\u0013\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010 \n\u0002\b\u000b\bÆ\u0002\u0018\u00002\u00020\u0001:\u0001EB\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0012\u0010\u0013\u001a\u00020\u00142\b\u0010\u0015\u001a\u0004\u0018\u00010\u0016H\u0002J\u0010\u0010\u0017\u001a\u00020\u00142\u0006\u0010\u0015\u001a\u00020\u0016H\u0002J\u0014\u0010\u0018\u001a\u0004\u0018\u00010\u00102\b\u0010\u0019\u001a\u0004\u0018\u00010\u0016H\u0002J\u0012\u0010\u001a\u001a\u0004\u0018\u00010\u00072\u0006\u0010\u001b\u001a\u00020\u0007H\u0002J\u001e\u0010\u001c\u001a\u0004\u0018\u00010\u001d2\n\u0010\u001e\u001a\u0006\u0012\u0002\b\u00030\u001f2\u0006\u0010 \u001a\u00020\u0007H\u0002J\u0010\u0010!\u001a\u00020\u00142\u0006\u0010\"\u001a\u00020\u0007H\u0002J\u0010\u0010#\u001a\u00020\u00142\u0006\u0010$\u001a\u00020%H\u0002J\u0010\u0010&\u001a\u00020\u00142\u0006\u0010$\u001a\u00020%H\u0002J\u0010\u0010'\u001a\u00020\u00142\u0006\u0010$\u001a\u00020%H\u0002J\u0010\u0010(\u001a\u00020\u00142\u0006\u0010$\u001a\u00020%H\u0002J\u0010\u0010)\u001a\u00020\u00142\u0006\u0010$\u001a\u00020%H\u0002J\u0010\u0010*\u001a\u00020\u00142\u0006\u0010$\u001a\u00020%H\u0016J\u0012\u0010+\u001a\u00020\u00122\b\u0010,\u001a\u0004\u0018\u00010\u0016H\u0002J\u0012\u0010-\u001a\u00020\u00122\b\u0010,\u001a\u0004\u0018\u00010\u0016H\u0002J\u0012\u0010.\u001a\u00020\u00122\b\u0010,\u001a\u0004\u0018\u00010\u0016H\u0002J\u0010\u0010/\u001a\u00020\u00122\u0006\u00100\u001a\u00020\u0007H\u0002J\u0010\u00101\u001a\u00020\u00142\u0006\u00102\u001a\u00020\u0010H\u0002J\u0010\u00103\u001a\u00020\u00122\u0006\u00104\u001a\u00020\u0016H\u0002J\u0018\u00105\u001a\u00020\u00142\u0006\u0010\u0015\u001a\u00020\u00162\u0006\u00106\u001a\u00020\u0007H\u0002J&\u00107\u001a\u00020\u00142\u0006\u00106\u001a\u00020\u00072\u0006\u00108\u001a\u0002092\f\u0010:\u001a\b\u0012\u0004\u0012\u00020\u00070;H\u0002J\u0018\u0010<\u001a\u00020\u00142\u0006\u00106\u001a\u00020\u00072\u0006\u0010=\u001a\u00020\u000eH\u0002J\u001a\u0010>\u001a\u0004\u0018\u00010\u00162\u0006\u0010\u0015\u001a\u00020\u00162\u0006\u0010 \u001a\u00020\u0007H\u0002J\u0010\u0010?\u001a\u00020\u00142\u0006\u0010\u0015\u001a\u00020\u0016H\u0002J\u0010\u0010@\u001a\u00020\u00142\u0006\u0010A\u001a\u00020\u0016H\u0002J \u0010B\u001a\u00020\u00142\u0006\u0010\u0015\u001a\u00020\u00162\u0006\u0010C\u001a\u00020\u00072\u0006\u0010D\u001a\u00020\u0007H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u0016\u0010\u0005\u001a\b\u0012\u0004\u0012\u00020\u00070\u0006X\u0082\u0004¢\u0006\u0004\n\u0002\u0010\bR\u000e\u0010\t\u001a\u00020\u0007X\u0082T¢\u0006\u0002\n\u0000R\u0016\u0010\n\u001a\b\u0012\u0004\u0012\u00020\u00070\u0006X\u0082\u0004¢\u0006\u0004\n\u0002\u0010\bR\u000e\u0010\u000b\u001a\u00020\u0007X\u0082T¢\u0006\u0002\n\u0000R\u001a\u0010\f\u001a\u000e\u0012\u0004\u0012\u00020\u0007\u0012\u0004\u0012\u00020\u000e0\rX\u0082\u0004¢\u0006\u0002\n\u0000R\u0010\u0010\u000f\u001a\u0004\u0018\u00010\u0010X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0011\u001a\u00020\u0012X\u0082\u000e¢\u0006\u0002\n\u0000¨\u0006F"}, d2 = {"Lcom/bood/hook/IpLocationHook;", "Lcom/bood/hook/BaseHook;", "()V", "CACHE_TTL_MS", "", "ENTITY_CLASSES", "", "", "[Ljava/lang/String;", "PREF_NAME", "SUPPLEMENT_FIELDS", "TAG", "cache", "Ljava/util/concurrent/ConcurrentHashMap;", "Lcom/bood/hook/IpLocationHook$Snapshot;", "prefs", "Landroid/content/SharedPreferences;", "prefsLoaded", "", "applyToEntity", "", "entity", "", "captureFromShareEntity", "ensurePrefs", "any", "extractUidFromUrl", "url", "findField", "Ljava/lang/reflect/Field;", "clazz", "Ljava/lang/Class;", "name", "handleDecryptedJson", "plain", "hookBluedUIHttpResponse", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "hookShareToMsgEntity", "hookUserInfoFragment", "hookV1AesCrypto", "hookV2AesCryptor", "init", "isEmptyJsonValue", "v", "isEntityFieldEmpty", "isRoleEmpty", "isUidValid", "s", "loadAllFromPrefs", "sp", "matchesEntityClass", "obj", "mergeFromCache", "uid", "mergeIntoCache", "src", "Lorg/json/JSONObject;", "keys", "", "persistSnapshot", "snap", "readField", "suppressTagsType", "walkAndCache", "node", "writeStringField", "fieldName", "value", "Snapshot", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class IpLocationHook implements BaseHook {
    private static final long CACHE_TTL_MS = 259200000;
    private static final String PREF_NAME = "ip_location_cache_v1";
    private static final String TAG = "IpLocationHook";
    private static volatile SharedPreferences prefs;
    private static volatile boolean prefsLoaded;
    public static final IpLocationHook INSTANCE = new IpLocationHook();
    private static final String[] ENTITY_CLASSES = {"com.blued.android.module.common.user.model.UserInfoEntity", "com.soft.blued.ui.user.model.UserInfoEntity", "com.blued.community.model.BluedIngSelfFeed", "com.blued.community.ui.comment.model.FeedComment", "com.blued.community.ui.event.model.EventDetailsModel"};
    private static final String[] SUPPLEMENT_FIELDS = {"ip_location", "description", "imprint", "role"};
    private static final ConcurrentHashMap<String, Snapshot> cache = new ConcurrentHashMap<>();

    private IpLocationHook() {
    }

    /* compiled from: IpLocationHook.kt */
    @Metadata(d1 = {"\u0000,\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\t\n\u0000\n\u0002\u0018\u0002\n\u0002\b\t\n\u0002\u0010\u000b\n\u0002\b\u0002\n\u0002\u0010\b\n\u0000\n\u0002\u0010\u000e\n\u0000\b\u0082\b\u0018\u00002\u00020\u0001B\u0015\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\u0006\u0010\u0004\u001a\u00020\u0005¢\u0006\u0002\u0010\u0006J\t\u0010\u000b\u001a\u00020\u0003HÆ\u0003J\t\u0010\f\u001a\u00020\u0005HÆ\u0003J\u001d\u0010\r\u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\b\b\u0002\u0010\u0004\u001a\u00020\u0005HÆ\u0001J\u0013\u0010\u000e\u001a\u00020\u000f2\b\u0010\u0010\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010\u0011\u001a\u00020\u0012HÖ\u0001J\t\u0010\u0013\u001a\u00020\u0014HÖ\u0001R\u0011\u0010\u0004\u001a\u00020\u0005¢\u0006\b\n\u0000\u001a\u0004\b\u0007\u0010\bR\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\t\u0010\n¨\u0006\u0015"}, d2 = {"Lcom/bood/hook/IpLocationHook$Snapshot;", "", "timestamp", "", "data", "Lorg/json/JSONObject;", "(JLorg/json/JSONObject;)V", "getData", "()Lorg/json/JSONObject;", "getTimestamp", "()J", "component1", "component2", "copy", "equals", "", "other", "hashCode", "", "toString", "", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    private static final /* data */ class Snapshot {
        private final JSONObject data;
        private final long timestamp;

        public static /* synthetic */ Snapshot copy$default(Snapshot snapshot, long j, JSONObject jSONObject, int i, Object obj) {
            if ((i & 1) != 0) {
                j = snapshot.timestamp;
            }
            if ((i & 2) != 0) {
                jSONObject = snapshot.data;
            }
            return snapshot.copy(j, jSONObject);
        }

        /* renamed from: component1, reason: from getter */
        public final long getTimestamp() {
            return this.timestamp;
        }

        /* renamed from: component2, reason: from getter */
        public final JSONObject getData() {
            return this.data;
        }

        public final Snapshot copy(long timestamp, JSONObject data) {
            Intrinsics.checkNotNullParameter(data, "data");
            return new Snapshot(timestamp, data);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof Snapshot)) {
                return false;
            }
            Snapshot snapshot = (Snapshot) other;
            return this.timestamp == snapshot.timestamp && Intrinsics.areEqual(this.data, snapshot.data);
        }

        public int hashCode() {
            return (Long.hashCode(this.timestamp) * 31) + this.data.hashCode();
        }

        public String toString() {
            return "Snapshot(timestamp=" + this.timestamp + ", data=" + this.data + ")";
        }

        public Snapshot(long j, JSONObject data) {
            Intrinsics.checkNotNullParameter(data, "data");
            this.timestamp = j;
            this.data = data;
        }

        public final JSONObject getData() {
            return this.data;
        }

        public final long getTimestamp() {
            return this.timestamp;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Removed duplicated region for block: B:15:0x002d A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final android.content.SharedPreferences ensurePrefs(java.lang.Object r5) {
        /*
            r4 = this;
            android.content.SharedPreferences r0 = com.bood.hook.IpLocationHook.prefs
            if (r0 == 0) goto L7
            android.content.SharedPreferences r5 = com.bood.hook.IpLocationHook.prefs
            return r5
        L7:
            r0 = 0
            r1 = 0
            boolean r2 = r5 instanceof android.content.Context     // Catch: java.lang.Throwable -> L2b
            if (r2 == 0) goto L10
            android.content.Context r5 = (android.content.Context) r5     // Catch: java.lang.Throwable -> L2b
            goto L2a
        L10:
            java.lang.String r5 = "android.app.ActivityThread"
            java.lang.Class r5 = java.lang.Class.forName(r5)     // Catch: java.lang.Throwable -> L2b
            java.lang.String r2 = "currentApplication"
            java.lang.Class[] r3 = new java.lang.Class[r0]     // Catch: java.lang.Throwable -> L2b
            java.lang.reflect.Method r5 = r5.getMethod(r2, r3)     // Catch: java.lang.Throwable -> L2b
            java.lang.Object[] r2 = new java.lang.Object[r0]     // Catch: java.lang.Throwable -> L2b
            java.lang.Object r5 = r5.invoke(r1, r2)     // Catch: java.lang.Throwable -> L2b
            boolean r2 = r5 instanceof android.content.Context     // Catch: java.lang.Throwable -> L2b
            if (r2 == 0) goto L2b
            android.content.Context r5 = (android.content.Context) r5     // Catch: java.lang.Throwable -> L2b
        L2a:
            r1 = r5
        L2b:
            if (r1 == 0) goto L46
            android.content.Context r5 = r1.getApplicationContext()     // Catch: java.lang.Throwable -> L46
            java.lang.String r1 = "ip_location_cache_v1"
            android.content.SharedPreferences r5 = r5.getSharedPreferences(r1, r0)     // Catch: java.lang.Throwable -> L46
            com.bood.hook.IpLocationHook.prefs = r5     // Catch: java.lang.Throwable -> L46
            boolean r0 = com.bood.hook.IpLocationHook.prefsLoaded     // Catch: java.lang.Throwable -> L46
            if (r0 != 0) goto L46
            r0 = 1
            com.bood.hook.IpLocationHook.prefsLoaded = r0     // Catch: java.lang.Throwable -> L46
            kotlin.jvm.internal.Intrinsics.checkNotNull(r5)     // Catch: java.lang.Throwable -> L46
            r4.loadAllFromPrefs(r5)     // Catch: java.lang.Throwable -> L46
        L46:
            android.content.SharedPreferences r5 = com.bood.hook.IpLocationHook.prefs
            return r5
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.IpLocationHook.ensurePrefs(java.lang.Object):android.content.SharedPreferences");
    }

    private final void loadAllFromPrefs(SharedPreferences sp) {
        try {
            long currentTimeMillis = System.currentTimeMillis();
            Map<String, ?> all = sp.getAll();
            Intrinsics.checkNotNullExpressionValue(all, "getAll(...)");
            for (Map.Entry<String, ?> entry : all.entrySet()) {
                String key = entry.getKey();
                Object value = entry.getValue();
                if (value instanceof String) {
                    try {
                        JSONObject jSONObject = new JSONObject((String) value);
                        long optLong = jSONObject.optLong("__t", 0L);
                        if (optLong > 0 && currentTimeMillis - optLong <= CACHE_TTL_MS) {
                            JSONObject optJSONObject = jSONObject.optJSONObject("d");
                            if (optJSONObject != null) {
                                ConcurrentHashMap<String, Snapshot> concurrentHashMap = cache;
                                Intrinsics.checkNotNull(key);
                                concurrentHashMap.put(key, new Snapshot(optLong, optJSONObject));
                            }
                        }
                        sp.edit().remove(key).apply();
                    } catch (Throwable unused) {
                    }
                }
            }
        } catch (Throwable unused2) {
        }
    }

    private final void persistSnapshot(String uid, Snapshot snap) {
        SharedPreferences sharedPreferences = prefs;
        if (sharedPreferences == null) {
            return;
        }
        try {
            sharedPreferences.edit().putString(uid, new JSONObject().put("__t", snap.getTimestamp()).put("d", snap.getData()).toString()).apply();
        } catch (Throwable unused) {
        }
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            XposedBridge.hookAllMethods(Application.class, "attach", new XC_MethodHook() { // from class: com.bood.hook.IpLocationHook$init$1
                protected void afterHookedMethod(XC_MethodHook.MethodHookParam p) {
                    Intrinsics.checkNotNullParameter(p, "p");
                    IpLocationHook ipLocationHook = IpLocationHook.INSTANCE;
                    Object[] args = p.args;
                    Intrinsics.checkNotNullExpressionValue(args, "args");
                    ipLocationHook.ensurePrefs(ArraysKt.firstOrNull(args));
                }
            });
        } catch (Throwable unused) {
        }
        hookV1AesCrypto(lpparam);
        hookV2AesCryptor(lpparam);
        hookBluedUIHttpResponse(lpparam);
        hookShareToMsgEntity(lpparam);
        hookUserInfoFragment(lpparam);
    }

    private final void hookV1AesCrypto(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Method[] declaredMethods = lpparam.classLoader.loadClass("com.blued.android.framework.utils.AesCrypto").getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods, "getDeclaredMethods(...)");
            for (Method method : declaredMethods) {
                if (method.getParameterTypes().length == 1 && Intrinsics.areEqual(method.getParameterTypes()[0], String.class) && Intrinsics.areEqual(method.getReturnType(), String.class)) {
                    XposedBridge.hookMethod(method, new XC_MethodHook() { // from class: com.bood.hook.IpLocationHook$hookV1AesCrypto$1
                        protected void afterHookedMethod(XC_MethodHook.MethodHookParam p) {
                            Intrinsics.checkNotNullParameter(p, "p");
                            Object result = p.getResult();
                            String str = result instanceof String ? (String) result : null;
                            if (str == null) {
                                return;
                            }
                            IpLocationHook.INSTANCE.handleDecryptedJson(str);
                        }
                    });
                }
            }
        } catch (Throwable unused) {
        }
    }

    private final void hookV2AesCryptor(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            XposedHelpers.findAndHookMethod(lpparam.classLoader.loadClass("com.danlan.android.security.AesCryptor"), "aesDecryptByteArry", new Object[]{byte[].class, String.class, byte[].class, new XC_MethodHook() { // from class: com.bood.hook.IpLocationHook$hookV2AesCryptor$1
                protected void afterHookedMethod(XC_MethodHook.MethodHookParam p) {
                    Intrinsics.checkNotNullParameter(p, "p");
                    Object result = p.getResult();
                    byte[] bArr = result instanceof byte[] ? (byte[]) result : null;
                    if (bArr == null) {
                        return;
                    }
                    try {
                        IpLocationHook.INSTANCE.handleDecryptedJson(new String(bArr, Charsets.UTF_8));
                    } catch (Throwable unused) {
                    }
                }
            }});
        } catch (Throwable unused) {
        }
    }

    private final void hookBluedUIHttpResponse(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            XposedBridge.hookAllMethods(lpparam.classLoader.loadClass("com.blued.android.framework.http.BluedUIHttpResponse"), "parseData", new XC_MethodHook() { // from class: com.bood.hook.IpLocationHook$hookBluedUIHttpResponse$1
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam p) {
                    Intrinsics.checkNotNullParameter(p, "p");
                    Object[] args = p.args;
                    Intrinsics.checkNotNullExpressionValue(args, "args");
                    Object firstOrNull = ArraysKt.firstOrNull(args);
                    String str = firstOrNull instanceof String ? (String) firstOrNull : null;
                    if (str == null) {
                        return;
                    }
                    IpLocationHook.INSTANCE.handleDecryptedJson(str);
                }
            });
        } catch (Throwable unused) {
        }
    }

    private final void hookShareToMsgEntity(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Method[] declaredMethods = lpparam.classLoader.loadClass(Config.TargetClasses.CHAT_HELPER_V4).getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods, "getDeclaredMethods(...)");
            for (Method method : declaredMethods) {
                Class<?> returnType = method.getReturnType();
                if (Intrinsics.areEqual(returnType.getName(), "com.soft.blued.ui.msg.model.ShareToMsgEntity") || Intrinsics.areEqual(returnType.getSimpleName(), "ShareToMsgEntity")) {
                    XposedBridge.hookMethod(method, new XC_MethodHook() { // from class: com.bood.hook.IpLocationHook$hookShareToMsgEntity$1
                        protected void afterHookedMethod(XC_MethodHook.MethodHookParam p) {
                            Intrinsics.checkNotNullParameter(p, "p");
                            Object result = p.getResult();
                            if (result == null) {
                                return;
                            }
                            IpLocationHook.INSTANCE.captureFromShareEntity(result);
                        }
                    });
                }
            }
        } catch (Throwable unused) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void captureFromShareEntity(Object entity) {
        String extractUidFromUrl;
        Object readField;
        try {
            Object readField2 = readField(entity, "url");
            String str = readField2 instanceof String ? (String) readField2 : null;
            if (str == null) {
                return;
            }
            boolean z = true;
            if ((str.length() == 0) || (extractUidFromUrl = extractUidFromUrl(str)) == null || !isUidValid(extractUidFromUrl) || (readField = readField(entity, "shareUserInfo")) == null) {
                return;
            }
            JSONObject jSONObject = new JSONObject();
            Object readField3 = readField(readField, "role");
            String str2 = readField3 instanceof String ? (String) readField3 : null;
            if (str2 != null) {
                if (!(str2.length() > 0)) {
                    str2 = null;
                }
                if (str2 != null) {
                    jSONObject.put("role", str2);
                }
            }
            Object readField4 = readField(entity, "description");
            String str3 = readField4 instanceof String ? (String) readField4 : null;
            if (str3 != null) {
                if (str3.length() <= 0) {
                    z = false;
                }
                String str4 = z ? str3 : null;
                if (str4 != null) {
                    jSONObject.put("description", str4);
                }
            }
            if (jSONObject.length() == 0) {
                return;
            }
            ArrayList arrayList = new ArrayList();
            Iterator<String> keys = jSONObject.keys();
            while (keys.hasNext()) {
                String next = keys.next();
                Intrinsics.checkNotNullExpressionValue(next, "next(...)");
                arrayList.add(next);
            }
            mergeIntoCache(extractUidFromUrl, jSONObject, arrayList);
        } catch (Throwable unused) {
        }
    }

    private final String extractUidFromUrl(String url) {
        String substringAfter;
        try {
            substringAfter = StringsKt.substringAfter(url, "?", "");
        } catch (Throwable unused) {
        }
        if (substringAfter.length() == 0) {
            return null;
        }
        for (String str : StringsKt.split$default((CharSequence) substringAfter, new String[]{"&"}, false, 0, 6, (Object) null)) {
            int indexOf$default = StringsKt.indexOf$default((CharSequence) str, "=", 0, false, 6, (Object) null);
            if (indexOf$default > 0) {
                String substring = str.substring(0, indexOf$default);
                Intrinsics.checkNotNullExpressionValue(substring, "substring(...)");
                if (Intrinsics.areEqual(substring, "uid") || Intrinsics.areEqual(substring, "target_uid")) {
                    String substring2 = str.substring(indexOf$default + 1);
                    Intrinsics.checkNotNullExpressionValue(substring2, "substring(...)");
                    String decode = URLDecoder.decode(substring2, Key.STRING_CHARSET_NAME);
                    Intrinsics.checkNotNullExpressionValue(decode, "decode(...)");
                    return StringsKt.trim((CharSequence) decode).toString();
                }
            }
        }
        return null;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void handleDecryptedJson(String plain) {
        Object jSONObject;
        String str = plain;
        boolean z = true;
        if ((str.length() == 0) || plain.length() < 16) {
            return;
        }
        if (StringsKt.contains$default((CharSequence) str, (CharSequence) "\"uid\"", false, 2, (Object) null) || StringsKt.contains$default((CharSequence) str, (CharSequence) "\"target_uid\"", false, 2, (Object) null)) {
            String[] strArr = SUPPLEMENT_FIELDS;
            int length = strArr.length;
            int i = 0;
            while (true) {
                if (i >= length) {
                    break;
                }
                if (StringsKt.contains$default((CharSequence) str, (CharSequence) ("\"" + strArr[i] + "\""), false, 2, (Object) null)) {
                    z = false;
                    break;
                }
                i++;
            }
            if (z) {
                return;
            }
            try {
                if (StringsKt.startsWith$default(StringsKt.trim((CharSequence) plain).toString(), "[", false, 2, (Object) null)) {
                    jSONObject = new JSONArray(plain);
                } else if (!StringsKt.startsWith$default(StringsKt.trim((CharSequence) plain).toString(), "{", false, 2, (Object) null)) {
                    return;
                } else {
                    jSONObject = new JSONObject(plain);
                }
                walkAndCache(jSONObject);
            } catch (Throwable unused) {
            }
        }
    }

    private final void walkAndCache(Object node) {
        String str;
        String obj;
        int i = 0;
        if (node instanceof JSONObject) {
            JSONObject jSONObject = (JSONObject) node;
            Object opt = jSONObject.opt("uid");
            String str2 = null;
            if (opt == null || (str = opt.toString()) == null || !INSTANCE.isUidValid(str)) {
                str = null;
            }
            Object opt2 = jSONObject.opt("target_uid");
            if (opt2 != null && (obj = opt2.toString()) != null && INSTANCE.isUidValid(obj)) {
                str2 = obj;
            }
            String[] strArr = SUPPLEMENT_FIELDS;
            ArrayList arrayList = new ArrayList();
            int length = strArr.length;
            while (i < length) {
                String str3 = strArr[i];
                if (jSONObject.has(str3)) {
                    arrayList.add(str3);
                }
                i++;
            }
            ArrayList arrayList2 = arrayList;
            if (!arrayList2.isEmpty()) {
                if (str == null) {
                    str = str2;
                }
                if (str != null) {
                    mergeIntoCache(str, jSONObject, arrayList2);
                }
            }
            Iterator<String> keys = jSONObject.keys();
            while (keys.hasNext()) {
                Object opt3 = jSONObject.opt(keys.next());
                if (opt3 != null && ((opt3 instanceof JSONObject) || (opt3 instanceof JSONArray))) {
                    walkAndCache(opt3);
                }
            }
            return;
        }
        if (node instanceof JSONArray) {
            JSONArray jSONArray = (JSONArray) node;
            int length2 = jSONArray.length();
            while (i < length2) {
                Object opt4 = jSONArray.opt(i);
                if (opt4 != null && ((opt4 instanceof JSONObject) || (opt4 instanceof JSONArray))) {
                    walkAndCache(opt4);
                }
                i++;
            }
        }
    }

    private final boolean isUidValid(String s) {
        boolean z;
        String str = s;
        if ((str.length() > 0) && !Intrinsics.areEqual(s, "0") && !Intrinsics.areEqual(s, "null")) {
            int i = 0;
            while (true) {
                if (i >= str.length()) {
                    z = true;
                    break;
                }
                if (!Character.isDigit(str.charAt(i))) {
                    z = false;
                    break;
                }
                i++;
            }
            if (z) {
                return true;
            }
        }
        return false;
    }

    /* JADX WARN: Code restructure failed: missing block: B:10:0x002a, code lost:
    
        if (r2 != null) goto L15;
     */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    private final void mergeIntoCache(java.lang.String r11, org.json.JSONObject r12, java.util.List<java.lang.String> r13) {
        /*
            r10 = this;
            long r0 = java.lang.System.currentTimeMillis()
            java.util.concurrent.ConcurrentHashMap<java.lang.String, com.bood.hook.IpLocationHook$Snapshot> r2 = com.bood.hook.IpLocationHook.cache
            java.lang.Object r2 = r2.get(r11)
            com.bood.hook.IpLocationHook$Snapshot r2 = (com.bood.hook.IpLocationHook.Snapshot) r2
            r3 = 1
            r4 = 0
            if (r2 == 0) goto L2c
            long r5 = r2.getTimestamp()
            long r5 = r0 - r5
            r7 = 259200000(0xf731400, double:1.280618154E-315)
            int r5 = (r5 > r7 ? 1 : (r5 == r7 ? 0 : -1))
            if (r5 >= 0) goto L1f
            r5 = r3
            goto L20
        L1f:
            r5 = r4
        L20:
            if (r5 == 0) goto L23
            goto L24
        L23:
            r2 = 0
        L24:
            if (r2 == 0) goto L2c
            org.json.JSONObject r2 = r2.getData()
            if (r2 != 0) goto L31
        L2c:
            org.json.JSONObject r2 = new org.json.JSONObject
            r2.<init>()
        L31:
            java.util.Iterator r13 = r13.iterator()
        L35:
            boolean r5 = r13.hasNext()
            if (r5 == 0) goto La3
            java.lang.Object r5 = r13.next()
            java.lang.String r5 = (java.lang.String) r5
            java.lang.Object r6 = r12.opt(r5)
            if (r6 == 0) goto L35
            java.lang.Object r7 = org.json.JSONObject.NULL
            if (r6 != r7) goto L4c
            goto L35
        L4c:
            boolean r7 = r10.isEmptyJsonValue(r6)
            if (r7 != 0) goto L35
            java.lang.String r7 = "role"
            boolean r8 = kotlin.jvm.internal.Intrinsics.areEqual(r5, r7)
            if (r8 == 0) goto L7e
            java.lang.String r8 = r6.toString()
            boolean r8 = r10.isRoleEmpty(r8)
            if (r8 == 0) goto L7e
            java.lang.Object r8 = r2.opt(r5)
            if (r8 == 0) goto L7e
            java.lang.Object r9 = org.json.JSONObject.NULL
            if (r8 == r9) goto L7e
            boolean r9 = r10.isEmptyJsonValue(r8)
            if (r9 != 0) goto L7e
            java.lang.String r8 = r8.toString()
            boolean r8 = r10.isRoleEmpty(r8)
            if (r8 == 0) goto L35
        L7e:
            java.lang.Object r8 = r2.opt(r5)
            if (r8 == 0) goto L9e
            java.lang.Object r9 = org.json.JSONObject.NULL
            if (r8 == r9) goto L9e
            boolean r9 = r10.isEmptyJsonValue(r8)
            if (r9 != 0) goto L9e
            boolean r7 = kotlin.jvm.internal.Intrinsics.areEqual(r5, r7)
            if (r7 == 0) goto L35
            java.lang.String r7 = r8.toString()
            boolean r7 = r10.isRoleEmpty(r7)
            if (r7 == 0) goto L35
        L9e:
            r2.put(r5, r6)
            r4 = r3
            goto L35
        La3:
            if (r4 == 0) goto Lb4
            com.bood.hook.IpLocationHook$Snapshot r12 = new com.bood.hook.IpLocationHook$Snapshot
            r12.<init>(r0, r2)
            java.util.concurrent.ConcurrentHashMap<java.lang.String, com.bood.hook.IpLocationHook$Snapshot> r13 = com.bood.hook.IpLocationHook.cache
            java.util.Map r13 = (java.util.Map) r13
            r13.put(r11, r12)
            r10.persistSnapshot(r11, r12)
        Lb4:
            return
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.IpLocationHook.mergeIntoCache(java.lang.String, org.json.JSONObject, java.util.List):void");
    }

    private final boolean isEmptyJsonValue(Object v) {
        if (v == null || Intrinsics.areEqual(v, JSONObject.NULL)) {
            return true;
        }
        if (v instanceof String) {
            if (((CharSequence) v).length() == 0) {
                return true;
            }
        } else if (v instanceof JSONArray) {
            if (((JSONArray) v).length() == 0) {
                return true;
            }
        } else if ((v instanceof JSONObject) && ((JSONObject) v).length() == 0) {
            return true;
        }
        return false;
    }

    private final void hookUserInfoFragment(XC_LoadPackage.LoadPackageParam lpparam) {
        Class<?> cls;
        try {
            cls = lpparam.classLoader.loadClass(Config.TargetClasses.USER_INFO_FRAGMENT_NEW);
        } catch (Throwable unused) {
            cls = null;
        }
        if (cls != null) {
            try {
                XposedBridge.hookAllMethods(cls, "c", new XC_MethodHook() { // from class: com.bood.hook.IpLocationHook$hookUserInfoFragment$1
                    protected void beforeHookedMethod(XC_MethodHook.MethodHookParam p) {
                        Intrinsics.checkNotNullParameter(p, "p");
                        Object[] args = p.args;
                        Intrinsics.checkNotNullExpressionValue(args, "args");
                        if (args.length == 0) {
                            return;
                        }
                        IpLocationHook.INSTANCE.applyToEntity(p.args[0]);
                    }
                });
            } catch (Throwable unused2) {
            }
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void applyToEntity(Object entity) {
        if (entity != null && matchesEntityClass(entity)) {
            String str = null;
            try {
                Object objectField = XposedHelpers.getObjectField(entity, "uid");
                if (objectField instanceof String) {
                    str = (String) objectField;
                }
            } catch (Throwable unused) {
            }
            if (str == null) {
                return;
            }
            try {
                if (isUidValid(str)) {
                    suppressTagsType(entity);
                    mergeFromCache(entity, str);
                }
            } catch (Throwable unused2) {
            }
        }
    }

    private final void mergeFromCache(Object entity, String uid) {
        Object opt;
        long currentTimeMillis = System.currentTimeMillis();
        Snapshot snapshot = cache.get(uid);
        if (snapshot != null) {
            if (!(currentTimeMillis - snapshot.getTimestamp() < CACHE_TTL_MS)) {
                snapshot = null;
            }
            if (snapshot == null) {
                return;
            }
            for (String str : SUPPLEMENT_FIELDS) {
                Object readField = readField(entity, str);
                if ((Intrinsics.areEqual(str, "role") ? isRoleEmpty(readField) : isEntityFieldEmpty(readField)) && (opt = snapshot.getData().opt(str)) != null && !isEmptyJsonValue(opt) && (!Intrinsics.areEqual(str, "role") || !isRoleEmpty(opt.toString()))) {
                    writeStringField(entity, str, opt.toString());
                }
            }
        }
    }

    private final boolean isRoleEmpty(Object v) {
        String obj;
        String obj2;
        if (v == null || (obj = v.toString()) == null || (obj2 = StringsKt.trim((CharSequence) obj).toString()) == null) {
            return true;
        }
        return (obj2.length() == 0) || Intrinsics.areEqual(obj2, "-1") || Intrinsics.areEqual(obj2, "null");
    }

    private final void suppressTagsType(Object entity) {
        Field findField;
        try {
            Object readField = readField(entity, "tags");
            if (readField == null || (findField = findField(readField.getClass(), "type")) == null) {
                return;
            }
            findField.setAccessible(true);
            Object obj = findField.get(readField);
            if (obj == null) {
                return;
            }
            if ((obj instanceof Collection) && ((Collection) obj).isEmpty()) {
                return;
            }
            findField.set(readField, new ArrayList());
        } catch (Throwable unused) {
        }
    }

    private final void writeStringField(Object entity, String fieldName, String value) {
        try {
            Field findField = findField(entity.getClass(), fieldName);
            if (findField == null) {
                return;
            }
            findField.setAccessible(true);
            if (Intrinsics.areEqual(findField.getType(), String.class)) {
                findField.set(entity, value);
            }
        } catch (Throwable unused) {
        }
    }

    private final Field findField(Class<?> clazz, String name) {
        while (clazz != null) {
            try {
                return clazz.getDeclaredField(name);
            } catch (Throwable unused) {
                clazz = clazz.getSuperclass();
            }
        }
        return null;
    }

    private final Object readField(Object entity, String name) {
        try {
            Field findField = findField(entity.getClass(), name);
            if (findField == null) {
                return null;
            }
            findField.setAccessible(true);
            return findField.get(entity);
        } catch (Throwable unused) {
            return null;
        }
    }

    private final boolean isEntityFieldEmpty(Object v) {
        if (v == null) {
            return true;
        }
        if (v instanceof String) {
            if (((CharSequence) v).length() == 0) {
                return true;
            }
        } else if (v instanceof Collection) {
            return ((Collection) v).isEmpty();
        }
        return false;
    }

    private final boolean matchesEntityClass(Object obj) {
        boolean z;
        String name = obj.getClass().getName();
        String[] strArr = ENTITY_CLASSES;
        int length = strArr.length;
        int i = 0;
        while (true) {
            if (i >= length) {
                z = false;
                break;
            }
            if (Intrinsics.areEqual(strArr[i], name)) {
                z = true;
                break;
            }
            i++;
        }
        return z || findField(obj.getClass(), "ip_location") != null;
    }
}
