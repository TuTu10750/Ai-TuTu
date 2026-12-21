package com.bood.hook;

import androidx.constraintlayout.widget.ConstraintLayout;
import com.bood.hook.AutoVisitHook;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.util.LinkedHashMap;
import java.util.Map;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;
import org.json.JSONArray;
import org.json.JSONObject;

/* compiled from: AutoVisitHook.kt */
@Metadata(d1 = {"\u0000T\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\t\n\u0002\u0010%\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0010\u000b\n\u0002\b\u0004\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0006\n\u0002\b\u0002\n\u0002\u0010\t\n\u0002\b\u0002\n\u0002\u0010\b\n\u0002\b\u0004\bÆ\u0002\u0018\u00002\u00020\u0001:\u0001)B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0017\u001a\u00020\u00182\u0006\u0010\u0019\u001a\u00020\u001aH\u0016J\b\u0010\u001b\u001a\u00020\u0018H\u0002J>\u0010\u001c\u001a\u00020\u00182\u0006\u0010\u001d\u001a\u00020\u001e2\u0006\u0010\u001f\u001a\u00020 2\u0006\u0010!\u001a\u00020 2\u0006\u0010\"\u001a\u00020#2\u0006\u0010$\u001a\u00020#2\u0006\u0010%\u001a\u00020&2\u0006\u0010'\u001a\u00020\u0013J\u0006\u0010(\u001a\u00020\u0018R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u001a\u0010\u0005\u001a\u00020\u0004X\u0086\u000e¢\u0006\u000e\n\u0000\u001a\u0004\b\u0006\u0010\u0007\"\u0004\b\b\u0010\tR\u001a\u0010\n\u001a\u00020\u0004X\u0086\u000e¢\u0006\u000e\n\u0000\u001a\u0004\b\u000b\u0010\u0007\"\u0004\b\f\u0010\tR\u001d\u0010\r\u001a\u000e\u0012\u0004\u0012\u00020\u0004\u0012\u0004\u0012\u00020\u000f0\u000e¢\u0006\b\n\u0000\u001a\u0004\b\u0010\u0010\u0011R\u001a\u0010\u0012\u001a\u00020\u0013X\u0086\u000e¢\u0006\u000e\n\u0000\u001a\u0004\b\u0012\u0010\u0014\"\u0004\b\u0015\u0010\u0016¨\u0006*"}, d2 = {"Lcom/bood/hook/AutoVisitHook;", "Lcom/bood/hook/BaseHook;", "()V", "TAG", "", "cachedToken", "getCachedToken", "()Ljava/lang/String;", "setCachedToken", "(Ljava/lang/String;)V", "cachedUserAgent", "getCachedUserAgent", "setCachedUserAgent", "cachedUsers", "", "Lcom/bood/hook/AutoVisitHook$TargetUser;", "getCachedUsers", "()Ljava/util/Map;", "isVisiting", "", "()Z", "setVisiting", "(Z)V", "init", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "refreshCacheFromAdapter", "startAutoVisit", "activity", "Landroid/app/Activity;", "minDistance", "", "maxDistance", "delayMin", "", "delayMax", "maxCount", "", "onlineOnly", "stopAutoVisit", "TargetUser", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class AutoVisitHook implements BaseHook {
    private static final String TAG = "AutoVisitHook";
    private static volatile boolean isVisiting;
    public static final AutoVisitHook INSTANCE = new AutoVisitHook();
    private static final Map<String, TargetUser> cachedUsers = new LinkedHashMap();
    private static String cachedToken = "";
    private static String cachedUserAgent = "Mozilla/5.0 (Linux; U; Android 13; Build/TKQ1.220829.002) Android/300237_0.23.7_2842_0221 app/1";

    private AutoVisitHook() {
    }

    /* compiled from: AutoVisitHook.kt */
    @Metadata(d1 = {"\u00000\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u000e\n\u0002\b\u0002\n\u0002\u0010\u0006\n\u0000\n\u0002\u0010\t\n\u0002\b\u000e\n\u0002\u0010\u000b\n\u0002\b\u0002\n\u0002\u0010\b\n\u0002\b\u0002\b\u0086\b\u0018\u00002\u00020\u0001B%\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\u0006\u0010\u0004\u001a\u00020\u0003\u0012\u0006\u0010\u0005\u001a\u00020\u0006\u0012\u0006\u0010\u0007\u001a\u00020\b¢\u0006\u0002\u0010\tJ\t\u0010\u0011\u001a\u00020\u0003HÆ\u0003J\t\u0010\u0012\u001a\u00020\u0003HÆ\u0003J\t\u0010\u0013\u001a\u00020\u0006HÆ\u0003J\t\u0010\u0014\u001a\u00020\bHÆ\u0003J1\u0010\u0015\u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\b\b\u0002\u0010\u0004\u001a\u00020\u00032\b\b\u0002\u0010\u0005\u001a\u00020\u00062\b\b\u0002\u0010\u0007\u001a\u00020\bHÆ\u0001J\u0013\u0010\u0016\u001a\u00020\u00172\b\u0010\u0018\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010\u0019\u001a\u00020\u001aHÖ\u0001J\t\u0010\u001b\u001a\u00020\u0003HÖ\u0001R\u0011\u0010\u0005\u001a\u00020\u0006¢\u0006\b\n\u0000\u001a\u0004\b\n\u0010\u000bR\u0011\u0010\u0007\u001a\u00020\b¢\u0006\b\n\u0000\u001a\u0004\b\f\u0010\rR\u0011\u0010\u0004\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u000e\u0010\u000fR\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u0010\u0010\u000f¨\u0006\u001c"}, d2 = {"Lcom/bood/hook/AutoVisitHook$TargetUser;", "", "uid", "", "name", "distance", "", "lastOperate", "", "(Ljava/lang/String;Ljava/lang/String;DJ)V", "getDistance", "()D", "getLastOperate", "()J", "getName", "()Ljava/lang/String;", "getUid", "component1", "component2", "component3", "component4", "copy", "equals", "", "other", "hashCode", "", "toString", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    public static final /* data */ class TargetUser {
        private final double distance;
        private final long lastOperate;
        private final String name;
        private final String uid;

        public static /* synthetic */ TargetUser copy$default(TargetUser targetUser, String str, String str2, double d, long j, int i, Object obj) {
            if ((i & 1) != 0) {
                str = targetUser.uid;
            }
            if ((i & 2) != 0) {
                str2 = targetUser.name;
            }
            String str3 = str2;
            if ((i & 4) != 0) {
                d = targetUser.distance;
            }
            double d2 = d;
            if ((i & 8) != 0) {
                j = targetUser.lastOperate;
            }
            return targetUser.copy(str, str3, d2, j);
        }

        /* renamed from: component1, reason: from getter */
        public final String getUid() {
            return this.uid;
        }

        /* renamed from: component2, reason: from getter */
        public final String getName() {
            return this.name;
        }

        /* renamed from: component3, reason: from getter */
        public final double getDistance() {
            return this.distance;
        }

        /* renamed from: component4, reason: from getter */
        public final long getLastOperate() {
            return this.lastOperate;
        }

        public final TargetUser copy(String uid, String name, double distance, long lastOperate) {
            Intrinsics.checkNotNullParameter(uid, "uid");
            Intrinsics.checkNotNullParameter(name, "name");
            return new TargetUser(uid, name, distance, lastOperate);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof TargetUser)) {
                return false;
            }
            TargetUser targetUser = (TargetUser) other;
            return Intrinsics.areEqual(this.uid, targetUser.uid) && Intrinsics.areEqual(this.name, targetUser.name) && Double.compare(this.distance, targetUser.distance) == 0 && this.lastOperate == targetUser.lastOperate;
        }

        public int hashCode() {
            return (((((this.uid.hashCode() * 31) + this.name.hashCode()) * 31) + Double.hashCode(this.distance)) * 31) + Long.hashCode(this.lastOperate);
        }

        public String toString() {
            return "TargetUser(uid=" + this.uid + ", name=" + this.name + ", distance=" + this.distance + ", lastOperate=" + this.lastOperate + ")";
        }

        public TargetUser(String uid, String name, double d, long j) {
            Intrinsics.checkNotNullParameter(uid, "uid");
            Intrinsics.checkNotNullParameter(name, "name");
            this.uid = uid;
            this.name = name;
            this.distance = d;
            this.lastOperate = j;
        }

        public final double getDistance() {
            return this.distance;
        }

        public final long getLastOperate() {
            return this.lastOperate;
        }

        public final String getName() {
            return this.name;
        }

        public final String getUid() {
            return this.uid;
        }
    }

    public final Map<String, TargetUser> getCachedUsers() {
        return cachedUsers;
    }

    public final String getCachedToken() {
        return cachedToken;
    }

    public final void setCachedToken(String str) {
        Intrinsics.checkNotNullParameter(str, "<set-?>");
        cachedToken = str;
    }

    public final String getCachedUserAgent() {
        return cachedUserAgent;
    }

    public final void setCachedUserAgent(String str) {
        Intrinsics.checkNotNullParameter(str, "<set-?>");
        cachedUserAgent = str;
    }

    public final boolean isVisiting() {
        return isVisiting;
    }

    public final void setVisiting(boolean z) {
        isVisiting = z;
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        GlobalHookManager.INSTANCE.addGsonBeforeInterceptor(new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.AutoVisitHook$init$1
            @Override // kotlin.jvm.functions.Function1
            public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                invoke2(methodHookParam);
                return Unit.INSTANCE;
            }

            /* renamed from: invoke, reason: avoid collision after fix types in other method */
            public final void invoke2(XC_MethodHook.MethodHookParam param) {
                Intrinsics.checkNotNullParameter(param, "param");
                Object obj = param.args[0];
                String str = obj instanceof String ? (String) obj : null;
                if (str == null) {
                    return;
                }
                String str2 = str;
                if (StringsKt.contains$default((CharSequence) str2, (CharSequence) "\"data\":[{", false, 2, (Object) null) && StringsKt.contains$default((CharSequence) str2, (CharSequence) "\"uid\"", false, 2, (Object) null) && StringsKt.contains$default((CharSequence) str2, (CharSequence) "\"distance\"", false, 2, (Object) null)) {
                    try {
                        JSONArray optJSONArray = new JSONObject(str).optJSONArray("data");
                        if (optJSONArray != null) {
                            int length = optJSONArray.length();
                            for (int i = 0; i < length; i++) {
                                JSONObject optJSONObject = optJSONArray.optJSONObject(i);
                                if (optJSONObject != null) {
                                    String optString = optJSONObject.optString("uid", "");
                                    String optString2 = optJSONObject.optString("name", "");
                                    String optString3 = optJSONObject.optString("distance", "99999");
                                    Intrinsics.checkNotNull(optString3);
                                    Double doubleOrNull = StringsKt.toDoubleOrNull(optString3);
                                    double doubleValue = doubleOrNull != null ? doubleOrNull.doubleValue() : 99999.0d;
                                    String optString4 = optJSONObject.optString("last_operate", "0");
                                    Intrinsics.checkNotNull(optString4);
                                    Long longOrNull = StringsKt.toLongOrNull(optString4);
                                    long longValue = longOrNull != null ? longOrNull.longValue() : optJSONObject.optLong("last_operate", 0L);
                                    Intrinsics.checkNotNull(optString);
                                    boolean z = true;
                                    if (optString.length() > 0) {
                                        Intrinsics.checkNotNull(optString2);
                                        if (optString2.length() <= 0) {
                                            z = false;
                                        }
                                        if (z) {
                                            AutoVisitHook.INSTANCE.getCachedUsers().put(optString, new AutoVisitHook.TargetUser(optString, optString2, doubleValue, longValue));
                                        }
                                    }
                                }
                            }
                        }
                    } catch (Throwable unused) {
                    }
                }
            }
        });
        XC_MethodHook xC_MethodHook = new XC_MethodHook() { // from class: com.bood.hook.AutoVisitHook$init$okHttpHook$1
            protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                Intrinsics.checkNotNullParameter(param, "param");
                Object obj = param.args[0];
                String str = obj instanceof String ? (String) obj : null;
                if (str == null) {
                    return;
                }
                Object obj2 = param.args[1];
                String str2 = obj2 instanceof String ? (String) obj2 : null;
                if (str2 == null) {
                    return;
                }
                if (StringsKt.equals(str, "authorization", true) && StringsKt.startsWith$default(str2, "Basic ", false, 2, (Object) null)) {
                    AutoVisitHook.INSTANCE.setCachedToken(str2);
                } else if (StringsKt.equals(str, "user-agent", true)) {
                    AutoVisitHook.INSTANCE.setCachedUserAgent(str2);
                }
            }
        };
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists("okhttp3.Request$Builder", lpparam.classLoader);
            if (findClassIfExists != null) {
                XposedBridge.hookAllMethods(findClassIfExists, "header", xC_MethodHook);
                XposedBridge.hookAllMethods(findClassIfExists, "addHeader", xC_MethodHook);
            }
        } catch (Throwable unused) {
        }
    }

    /* JADX WARN: Removed duplicated region for block: B:33:0x00ca A[SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:37:0x0078 A[SYNTHETIC] */
    /* JADX WARN: Type inference failed for: r0v7, types: [T, java.util.List] */
    /* JADX WARN: Type inference failed for: r9v2, types: [T, java.util.List] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final void startAutoVisit(android.app.Activity r18, double r19, double r21, long r23, long r25, int r27, boolean r28) {
        /*
            Method dump skipped, instructions count: 346
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AutoVisitHook.startAutoVisit(android.app.Activity, double, double, long, long, int, boolean):void");
    }

    public final void stopAutoVisit() {
        isVisiting = false;
    }

    /* JADX WARN: Removed duplicated region for block: B:120:0x00d6  */
    /* JADX WARN: Removed duplicated region for block: B:125:0x00c3  */
    /* JADX WARN: Removed duplicated region for block: B:127:0x00c6  */
    /* JADX WARN: Removed duplicated region for block: B:52:0x00d3 A[Catch: all -> 0x0196, TryCatch #3 {all -> 0x0196, blocks: (B:3:0x0002, B:7:0x000b, B:15:0x002a, B:20:0x003c, B:22:0x0044, B:24:0x004c, B:26:0x0059, B:28:0x005e, B:30:0x0068, B:32:0x0071, B:34:0x007b, B:36:0x0082, B:40:0x0085, B:42:0x008a, B:46:0x00a8, B:50:0x00c7, B:52:0x00d3, B:55:0x00da, B:58:0x00e1, B:59:0x00ea, B:61:0x00f0, B:69:0x00fe, B:71:0x0108, B:74:0x010f, B:76:0x0119, B:79:0x0121, B:81:0x012b, B:84:0x0133, B:86:0x0139, B:98:0x0163, B:117:0x0171, B:122:0x00b5), top: B:2:0x0002 }] */
    /* JADX WARN: Removed duplicated region for block: B:54:0x00d9 A[ADDED_TO_REGION, RETURN] */
    /* JADX WARN: Removed duplicated region for block: B:55:0x00da A[Catch: all -> 0x0196, TryCatch #3 {all -> 0x0196, blocks: (B:3:0x0002, B:7:0x000b, B:15:0x002a, B:20:0x003c, B:22:0x0044, B:24:0x004c, B:26:0x0059, B:28:0x005e, B:30:0x0068, B:32:0x0071, B:34:0x007b, B:36:0x0082, B:40:0x0085, B:42:0x008a, B:46:0x00a8, B:50:0x00c7, B:52:0x00d3, B:55:0x00da, B:58:0x00e1, B:59:0x00ea, B:61:0x00f0, B:69:0x00fe, B:71:0x0108, B:74:0x010f, B:76:0x0119, B:79:0x0121, B:81:0x012b, B:84:0x0133, B:86:0x0139, B:98:0x0163, B:117:0x0171, B:122:0x00b5), top: B:2:0x0002 }] */
    /* JADX WARN: Removed duplicated region for block: B:61:0x00f0 A[Catch: all -> 0x0196, TRY_LEAVE, TryCatch #3 {all -> 0x0196, blocks: (B:3:0x0002, B:7:0x000b, B:15:0x002a, B:20:0x003c, B:22:0x0044, B:24:0x004c, B:26:0x0059, B:28:0x005e, B:30:0x0068, B:32:0x0071, B:34:0x007b, B:36:0x0082, B:40:0x0085, B:42:0x008a, B:46:0x00a8, B:50:0x00c7, B:52:0x00d3, B:55:0x00da, B:58:0x00e1, B:59:0x00ea, B:61:0x00f0, B:69:0x00fe, B:71:0x0108, B:74:0x010f, B:76:0x0119, B:79:0x0121, B:81:0x012b, B:84:0x0133, B:86:0x0139, B:98:0x0163, B:117:0x0171, B:122:0x00b5), top: B:2:0x0002 }] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    private final void refreshCacheFromAdapter() {
        /*
            Method dump skipped, instructions count: 431
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.AutoVisitHook.refreshCacheFromAdapter():void");
    }
}
