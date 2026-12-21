package com.bood.hook;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.DialogInterface;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.core.app.NotificationCompat;
import androidx.vectordrawable.graphics.drawable.PathInterpolatorCompat;
import com.bood.hook.Config;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.Reader;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.net.HttpURLConnection;
import java.net.URI;
import java.net.URL;
import java.net.URLConnection;
import java.util.concurrent.ConcurrentHashMap;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.concurrent.ThreadsKt;
import kotlin.io.CloseableKt;
import kotlin.io.TextStreamsKt;
import kotlin.jvm.functions.Function0;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.Charsets;
import kotlin.text.MatchResult;
import kotlin.text.Regex;
import kotlin.text.StringsKt;
import org.json.JSONArray;
import org.json.JSONObject;

/* compiled from: RealLocationHook.kt */
@Metadata(d1 = {"\u0000P\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0006\n\u0002\b\u0002\n\u0002\u0010\u000b\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\u0010\u000e\n\u0002\u0018\u0002\n\u0002\b\b\n\u0002\u0010\u0000\n\u0002\b\u0005\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\u0005\bÆ\u0002\u0018\u00002\u00020\u0001:\u0001'B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J0\u0010\u0010\u001a\u00020\u000f2\u0006\u0010\u0011\u001a\u00020\u000e2\u0006\u0010\u0012\u001a\u00020\u000e2\u0006\u0010\u0013\u001a\u00020\u00042\u0006\u0010\u0014\u001a\u00020\u00042\u0006\u0010\u0015\u001a\u00020\u0004H\u0002J\u0012\u0010\u0016\u001a\u0004\u0018\u00010\u000e2\u0006\u0010\u0017\u001a\u00020\u0018H\u0002J(\u0010\u0019\u001a\u00020\u00042\u0006\u0010\u0011\u001a\u00020\u000e2\u0006\u0010\u001a\u001a\u00020\u000e2\u0006\u0010\u001b\u001a\u00020\u00042\u0006\u0010\u001c\u001a\u00020\u0004H\u0002J\u0010\u0010\u001d\u001a\u00020\u001e2\u0006\u0010\u001f\u001a\u00020 H\u0016J4\u0010!\u001a\u00020\u001e2\u0006\u0010\"\u001a\u00020#2\u0006\u0010$\u001a\u00020\u00072\u0006\u0010%\u001a\u00020\u000e2\b\b\u0002\u0010\u001b\u001a\u00020\u00042\b\b\u0002\u0010\u001c\u001a\u00020\u0004H\u0002J \u0010&\u001a\u00020\u001e2\u0006\u0010\u0012\u001a\u00020\u000e2\u0006\u0010\u001b\u001a\u00020\u00042\u0006\u0010\u001c\u001a\u00020\u0004H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0007X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\b\u001a\u00020\tX\u0082\u0004¢\u0006\u0002\n\u0000R\u000e\u0010\n\u001a\u00020\u0004X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u000b\u001a\u00020\u0004X\u0082\u000e¢\u0006\u0002\n\u0000R\u001a\u0010\f\u001a\u000e\u0012\u0004\u0012\u00020\u000e\u0012\u0004\u0012\u00020\u000f0\rX\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006("}, d2 = {"Lcom/bood/hook/RealLocationHook;", "Lcom/bood/hook/BaseHook;", "()V", "backupLat", "", "backupLng", "isRealTrackingMapOpened", "", "mainHandler", "Landroid/os/Handler;", "sniffedLat", "sniffedLng", "trackCache", "Ljava/util/concurrent/ConcurrentHashMap;", "", "Lcom/bood/hook/RealLocationHook$TrackResult;", "doTrilaterationTracking", "uid", "token", "startLat", "startLng", "initialDist", "extractUid", "fragmentInstance", "", "fetchDynamicDistance", "myToken", "lat", "lng", "init", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "showResult", "activity", "Landroid/app/Activity;", "success", NotificationCompat.CATEGORY_MESSAGE, "updateLocation", "TrackResult", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class RealLocationHook implements BaseHook {
    private static double backupLat;
    private static double backupLng;
    private static boolean isRealTrackingMapOpened;
    private static volatile double sniffedLat;
    private static volatile double sniffedLng;
    public static final RealLocationHook INSTANCE = new RealLocationHook();
    private static final Handler mainHandler = new Handler(Looper.getMainLooper());
    private static final ConcurrentHashMap<String, TrackResult> trackCache = new ConcurrentHashMap<>();

    private RealLocationHook() {
    }

    /* compiled from: RealLocationHook.kt */
    @Metadata(d1 = {"\u0000&\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u000b\n\u0000\n\u0002\u0010\u000e\n\u0000\n\u0002\u0010\u0006\n\u0002\b\u0011\n\u0002\u0010\b\n\u0002\b\u0002\b\u0086\b\u0018\u00002\u00020\u0001B%\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\u0006\u0010\u0004\u001a\u00020\u0005\u0012\u0006\u0010\u0006\u001a\u00020\u0007\u0012\u0006\u0010\b\u001a\u00020\u0007¢\u0006\u0002\u0010\tJ\t\u0010\u0011\u001a\u00020\u0003HÆ\u0003J\t\u0010\u0012\u001a\u00020\u0005HÆ\u0003J\t\u0010\u0013\u001a\u00020\u0007HÆ\u0003J\t\u0010\u0014\u001a\u00020\u0007HÆ\u0003J1\u0010\u0015\u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\b\b\u0002\u0010\u0004\u001a\u00020\u00052\b\b\u0002\u0010\u0006\u001a\u00020\u00072\b\b\u0002\u0010\b\u001a\u00020\u0007HÆ\u0001J\u0013\u0010\u0016\u001a\u00020\u00032\b\u0010\u0017\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010\u0018\u001a\u00020\u0019HÖ\u0001J\t\u0010\u001a\u001a\u00020\u0005HÖ\u0001R\u0011\u0010\u0006\u001a\u00020\u0007¢\u0006\b\n\u0000\u001a\u0004\b\n\u0010\u000bR\u0011\u0010\b\u001a\u00020\u0007¢\u0006\b\n\u0000\u001a\u0004\b\f\u0010\u000bR\u0011\u0010\u0004\u001a\u00020\u0005¢\u0006\b\n\u0000\u001a\u0004\b\r\u0010\u000eR\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u000f\u0010\u0010¨\u0006\u001b"}, d2 = {"Lcom/bood/hook/RealLocationHook$TrackResult;", "", "success", "", NotificationCompat.CATEGORY_MESSAGE, "", "lat", "", "lng", "(ZLjava/lang/String;DD)V", "getLat", "()D", "getLng", "getMsg", "()Ljava/lang/String;", "getSuccess", "()Z", "component1", "component2", "component3", "component4", "copy", "equals", "other", "hashCode", "", "toString", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    public static final /* data */ class TrackResult {
        private final double lat;
        private final double lng;
        private final String msg;
        private final boolean success;

        public static /* synthetic */ TrackResult copy$default(TrackResult trackResult, boolean z, String str, double d, double d2, int i, Object obj) {
            if ((i & 1) != 0) {
                z = trackResult.success;
            }
            if ((i & 2) != 0) {
                str = trackResult.msg;
            }
            String str2 = str;
            if ((i & 4) != 0) {
                d = trackResult.lat;
            }
            double d3 = d;
            if ((i & 8) != 0) {
                d2 = trackResult.lng;
            }
            return trackResult.copy(z, str2, d3, d2);
        }

        /* renamed from: component1, reason: from getter */
        public final boolean getSuccess() {
            return this.success;
        }

        /* renamed from: component2, reason: from getter */
        public final String getMsg() {
            return this.msg;
        }

        /* renamed from: component3, reason: from getter */
        public final double getLat() {
            return this.lat;
        }

        /* renamed from: component4, reason: from getter */
        public final double getLng() {
            return this.lng;
        }

        public final TrackResult copy(boolean success, String msg, double lat, double lng) {
            Intrinsics.checkNotNullParameter(msg, "msg");
            return new TrackResult(success, msg, lat, lng);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof TrackResult)) {
                return false;
            }
            TrackResult trackResult = (TrackResult) other;
            return this.success == trackResult.success && Intrinsics.areEqual(this.msg, trackResult.msg) && Double.compare(this.lat, trackResult.lat) == 0 && Double.compare(this.lng, trackResult.lng) == 0;
        }

        public int hashCode() {
            return (((((Boolean.hashCode(this.success) * 31) + this.msg.hashCode()) * 31) + Double.hashCode(this.lat)) * 31) + Double.hashCode(this.lng);
        }

        public String toString() {
            return "TrackResult(success=" + this.success + ", msg=" + this.msg + ", lat=" + this.lat + ", lng=" + this.lng + ")";
        }

        public TrackResult(boolean z, String msg, double d, double d2) {
            Intrinsics.checkNotNullParameter(msg, "msg");
            this.success = z;
            this.msg = msg;
            this.lat = d;
            this.lng = d2;
        }

        public final double getLat() {
            return this.lat;
        }

        public final double getLng() {
            return this.lng;
        }

        public final String getMsg() {
            return this.msg;
        }

        public final boolean getSuccess() {
            return this.success;
        }
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            XC_MethodHook xC_MethodHook = new XC_MethodHook() { // from class: com.bood.hook.RealLocationHook$init$urlHook$1
                protected void afterHookedMethod(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    Object obj = param.args[0];
                    String str = obj instanceof String ? (String) obj : null;
                    if (str == null) {
                        return;
                    }
                    String str2 = str;
                    if (StringsKt.contains$default((CharSequence) str2, (CharSequence) "blued.cn", false, 2, (Object) null) && StringsKt.contains$default((CharSequence) str2, (CharSequence) "latitude=", false, 2, (Object) null) && StringsKt.contains$default((CharSequence) str2, (CharSequence) "longitude=", false, 2, (Object) null) && !StringsKt.contains$default((CharSequence) str2, (CharSequence) "llhook_ignore=1", false, 2, (Object) null)) {
                        try {
                            MatchResult find$default = Regex.find$default(new Regex("(?:latitude|lat)=([-\\d.]+)"), str, 0, 2, null);
                            MatchResult find$default2 = Regex.find$default(new Regex("(?:longitude|lon)=([-\\d.]+)"), str, 0, 2, null);
                            if (find$default == null || find$default2 == null) {
                                return;
                            }
                            RealLocationHook realLocationHook = RealLocationHook.INSTANCE;
                            RealLocationHook.sniffedLat = Double.parseDouble(find$default.getGroupValues().get(1));
                            RealLocationHook realLocationHook2 = RealLocationHook.INSTANCE;
                            RealLocationHook.sniffedLng = Double.parseDouble(find$default2.getGroupValues().get(1));
                        } catch (Throwable unused) {
                        }
                    }
                }
            };
            XposedBridge.hookAllConstructors(URL.class, xC_MethodHook);
            XposedBridge.hookAllConstructors(URI.class, xC_MethodHook);
        } catch (Throwable unused) {
        }
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.blued.android.core.ui.TerminalActivity");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.RealLocationHook$init$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "finish"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.RealLocationHook$init$2
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    boolean z;
                    double d;
                    double d2;
                    double d3;
                    double d4;
                    Intrinsics.checkNotNullParameter(param, "param");
                    z = RealLocationHook.isRealTrackingMapOpened;
                    if (z) {
                        RealLocationHook realLocationHook = RealLocationHook.INSTANCE;
                        RealLocationHook.isRealTrackingMapOpened = false;
                        Object obj = param.thisObject;
                        Intrinsics.checkNotNull(obj, "null cannot be cast to non-null type android.app.Activity");
                        Activity activity = (Activity) obj;
                        ClassLoader classLoader = activity.getClassLoader();
                        try {
                            Class findClass = XposedHelpers.findClass("com.soft.blued.ui.find.manager.MapFindManager", classLoader);
                            Object callStaticMethod = XposedHelpers.callStaticMethod(findClass, "a", new Object[0]);
                            Class findClass2 = XposedHelpers.findClass("com.soft.blued.ui.find.manager.MapFindManager$MapFindBean", classLoader);
                            Field[] declaredFields = findClass.getDeclaredFields();
                            Intrinsics.checkNotNullExpressionValue(declaredFields, "getDeclaredFields(...)");
                            for (Field field : declaredFields) {
                                field.setAccessible(true);
                                if (Intrinsics.areEqual(field.getType(), findClass2)) {
                                    field.set(callStaticMethod, null);
                                } else if (Intrinsics.areEqual(field.getType(), Boolean.TYPE) || Intrinsics.areEqual(field.getType(), Boolean.TYPE)) {
                                    field.set(callStaticMethod, false);
                                }
                            }
                        } catch (Throwable unused2) {
                        }
                        try {
                            XposedHelpers.callMethod(XposedHelpers.callStaticMethod(XposedHelpers.findClass("com.jeremyliao.liveeventbus.LiveEventBus", classLoader), "get", new Object[]{"map_find_click"}), "post", new Object[]{false});
                        } catch (Throwable unused3) {
                        }
                        final String authToken = Config.INSTANCE.getAuthToken(activity);
                        if (authToken.length() > 0) {
                            d = RealLocationHook.backupLat;
                            if (d == 0.0d) {
                                return;
                            }
                            d2 = RealLocationHook.backupLng;
                            if (d2 == 0.0d) {
                                return;
                            }
                            ThreadsKt.thread$default(false, false, null, null, 0, new Function0<Unit>() { // from class: com.bood.hook.RealLocationHook$init$2.1
                                /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                                {
                                    super(0);
                                }

                                @Override // kotlin.jvm.functions.Function0
                                public /* bridge */ /* synthetic */ Unit invoke() {
                                    invoke2();
                                    return Unit.INSTANCE;
                                }

                                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                                public final void invoke2() {
                                    double d5;
                                    double d6;
                                    try {
                                        URLConnection openConnection = new URL("https://argo.blued.cn/users/roam?llhook_ignore=1").openConnection();
                                        Intrinsics.checkNotNull(openConnection, "null cannot be cast to non-null type java.net.HttpURLConnection");
                                        HttpURLConnection httpURLConnection = (HttpURLConnection) openConnection;
                                        httpURLConnection.setRequestMethod("DELETE");
                                        httpURLConnection.setRequestProperty("authorization", authToken);
                                        httpURLConnection.setConnectTimeout(PathInterpolatorCompat.MAX_NUM_POINTS);
                                        InputStream inputStream = httpURLConnection.getInputStream();
                                        Intrinsics.checkNotNullExpressionValue(inputStream, "getInputStream(...)");
                                        Reader inputStreamReader = new InputStreamReader(inputStream, Charsets.UTF_8);
                                        TextStreamsKt.readText(inputStreamReader instanceof BufferedReader ? (BufferedReader) inputStreamReader : new BufferedReader(inputStreamReader, 8192));
                                    } catch (Throwable unused4) {
                                    }
                                    RealLocationHook realLocationHook2 = RealLocationHook.INSTANCE;
                                    String str = authToken;
                                    d5 = RealLocationHook.backupLat;
                                    d6 = RealLocationHook.backupLng;
                                    realLocationHook2.updateLocation(str, d5, d6);
                                }
                            }, 31, null);
                            try {
                                Class findClassIfExists = XposedHelpers.findClassIfExists(Config.TargetClasses.USER_INFO, classLoader);
                                if (findClassIfExists != null) {
                                    Object callMethod = XposedHelpers.callMethod(XposedHelpers.callStaticMethod(findClassIfExists, "getInstance", new Object[0]), "getLoginUserInfo", new Object[0]);
                                    d3 = RealLocationHook.backupLat;
                                    XposedHelpers.setObjectField(callMethod, "lat", String.valueOf(d3));
                                    d4 = RealLocationHook.backupLng;
                                    XposedHelpers.setObjectField(callMethod, "lon", String.valueOf(d4));
                                }
                            } catch (Throwable unused4) {
                            }
                            RealLocationHook realLocationHook2 = RealLocationHook.INSTANCE;
                            RealLocationHook.backupLat = 0.0d;
                            RealLocationHook realLocationHook3 = RealLocationHook.INSTANCE;
                            RealLocationHook.backupLng = 0.0d;
                        }
                    }
                }
            });
        } catch (Throwable unused2) {
        }
        try {
            Class<?> loadClass2 = lpparam.classLoader.loadClass(Config.TargetClasses.USER_INFO_FRAGMENT_NEW);
            Intrinsics.checkNotNull(loadClass2);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.RealLocationHook$init$3
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onResume"));
                }
            }), RealLocationHook$init$4.INSTANCE);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.RealLocationHook$init$5
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onPause"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.RealLocationHook$init$6
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam param) {
                    ViewGroup viewGroup;
                    View findViewWithTag;
                    Intrinsics.checkNotNullParameter(param, "param");
                    Object callMethod = XposedHelpers.callMethod(param.thisObject, "getActivity", new Object[0]);
                    Activity activity = callMethod instanceof Activity ? (Activity) callMethod : null;
                    if (activity == null || (viewGroup = (ViewGroup) activity.findViewById(android.R.id.content)) == null || (findViewWithTag = viewGroup.findViewWithTag("TrackBtnReal")) == null) {
                        return;
                    }
                    viewGroup.removeView(findViewWithTag);
                }
            });
        } catch (Exception unused3) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final String extractUid(Object fragmentInstance) {
        try {
            Field[] declaredFields = fragmentInstance.getClass().getDeclaredFields();
            Intrinsics.checkNotNullExpressionValue(declaredFields, "getDeclaredFields(...)");
            for (Field field : declaredFields) {
                boolean z = true;
                try {
                    field.setAccessible(true);
                    Object obj = field.get(fragmentInstance);
                    if (obj != null) {
                        Object objectField = XposedHelpers.getObjectField(obj, "uid");
                        String obj2 = objectField != null ? objectField.toString() : null;
                        String str = obj2;
                        if (str != null && str.length() != 0) {
                            z = false;
                        }
                        if (!z) {
                            return obj2;
                        }
                    }
                } catch (Throwable unused) {
                }
            }
            Object callMethod = XposedHelpers.callMethod(fragmentInstance, "getArguments", new Object[0]);
            Bundle bundle = callMethod instanceof Bundle ? (Bundle) callMethod : null;
            if (bundle != null) {
                String string = bundle.getString("uid");
                return string == null ? bundle.getString("user_id") : string;
            }
        } catch (Throwable unused2) {
        }
        return null;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void updateLocation(String token, double lat, double lng) {
        try {
            URLConnection openConnection = new URL("https://argo.blued.cn/users?sort_by=nearby&latitude=" + lat + "&longitude=" + lng + "&limit=1&llhook_ignore=1").openConnection();
            Intrinsics.checkNotNull(openConnection, "null cannot be cast to non-null type java.net.HttpURLConnection");
            HttpURLConnection httpURLConnection = (HttpURLConnection) openConnection;
            httpURLConnection.setRequestProperty("authorization", token);
            httpURLConnection.setRequestProperty("user-agent", "Mozilla/5.0 (Linux; U; Android 13; ...) app/1");
            httpURLConnection.setConnectTimeout(PathInterpolatorCompat.MAX_NUM_POINTS);
            InputStream inputStream = httpURLConnection.getInputStream();
            Intrinsics.checkNotNullExpressionValue(inputStream, "getInputStream(...)");
            Reader inputStreamReader = new InputStreamReader(inputStream, Charsets.UTF_8);
            BufferedReader bufferedReader = inputStreamReader instanceof BufferedReader ? (BufferedReader) inputStreamReader : new BufferedReader(inputStreamReader, 8192);
            try {
                TextStreamsKt.readText(bufferedReader);
                CloseableKt.closeFinally(bufferedReader, null);
            } finally {
            }
        } catch (Exception unused) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final double fetchDynamicDistance(String uid, String myToken, double lat, double lng) {
        try {
            updateLocation(myToken, lat, lng);
            Thread.sleep(200L);
            URLConnection openConnection = new URL("https://argo.blued.cn/users/" + uid + "/basic?llhook_ignore=1").openConnection();
            Intrinsics.checkNotNull(openConnection, "null cannot be cast to non-null type java.net.HttpURLConnection");
            HttpURLConnection httpURLConnection = (HttpURLConnection) openConnection;
            httpURLConnection.setRequestProperty("authorization", myToken);
            if (httpURLConnection.getResponseCode() == 200) {
                InputStream inputStream = httpURLConnection.getInputStream();
                Intrinsics.checkNotNullExpressionValue(inputStream, "getInputStream(...)");
                Reader inputStreamReader = new InputStreamReader(inputStream, Charsets.UTF_8);
                JSONArray optJSONArray = new JSONObject(TextStreamsKt.readText(inputStreamReader instanceof BufferedReader ? (BufferedReader) inputStreamReader : new BufferedReader(inputStreamReader, 8192))).optJSONArray("data");
                if (optJSONArray != null && optJSONArray.length() > 0) {
                    return optJSONArray.getJSONObject(0).optDouble("distance", -1.0d);
                }
            }
        } catch (Throwable unused) {
        }
        return -1.0d;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final TrackResult doTrilaterationTracking(String uid, String token, double startLat, double startLng, double initialDist) {
        if (initialDist < 0.01d) {
            return new TrackResult(true, "解算完成！目标就在你脚下！\n📍 " + startLat + ", " + startLng, startLat, startLng);
        }
        double fetchDynamicDistance = fetchDynamicDistance(uid, token, startLat, startLng + (initialDist / (Math.cos(Math.toRadians(startLat)) * 111.32d)));
        if (fetchDynamicDistance < 0.0d) {
            return new TrackResult(false, "定位失败", 0.0d, 0.0d);
        }
        double d = initialDist * initialDist;
        double d2 = ((d - (fetchDynamicDistance * fetchDynamicDistance)) + d) / (2 * initialDist);
        double d3 = d - (d2 * d2);
        if (d3 < 0.0d) {
            return new TrackResult(false, "定位失败", 0.0d, 0.0d);
        }
        double sqrt = Math.sqrt(d3);
        double cos = (d2 / (Math.cos(Math.toRadians(startLat)) * 111.32d)) + startLng;
        double d4 = sqrt / 111.32d;
        double d5 = startLat + d4;
        double d6 = startLat - d4;
        double fetchDynamicDistance2 = fetchDynamicDistance(uid, token, d5, cos);
        boolean z = false;
        if (0.0d <= fetchDynamicDistance2 && fetchDynamicDistance2 <= 0.05d) {
            z = true;
        }
        if (!z) {
            d5 = d6;
        }
        return new TrackResult(true, "定位完成！\n\n📍 纬度: " + d5 + "\n📍 经度: " + cos + "\n", d5, cos);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void showResult(final Activity activity, final boolean success, final String msg, final double lat, final double lng) {
        mainHandler.post(new Runnable() { // from class: com.bood.hook.RealLocationHook$$ExternalSyntheticLambda0
            @Override // java.lang.Runnable
            public final void run() {
                RealLocationHook.showResult$lambda$3(activity, success, msg, lat, lng);
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showResult$lambda$3(final Activity activity, boolean z, String msg, final double d, final double d2) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(msg, "$msg");
        Activity activity2 = activity;
        AlertDialog.Builder message = new AlertDialog.Builder(activity2, (activity.getResources().getConfiguration().uiMode & 48) == 32 ? android.R.style.Theme.DeviceDefault.Dialog.Alert : android.R.style.Theme.DeviceDefault.Light.Dialog.Alert).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, z ? "雷达锁定" : "雷达失效", z ? "已解算到目标雷达位置" : "暂未捕获目标信号")).setMessage(msg);
        if (z) {
            message.setPositiveButton("前往地图查看", new DialogInterface.OnClickListener() { // from class: com.bood.hook.RealLocationHook$$ExternalSyntheticLambda1
                @Override // android.content.DialogInterface.OnClickListener
                public final void onClick(DialogInterface dialogInterface, int i) {
                    RealLocationHook.showResult$lambda$3$lambda$1(activity, d, d2, dialogInterface, i);
                }
            });
            message.setNeutralButton("复制坐标", new DialogInterface.OnClickListener() { // from class: com.bood.hook.RealLocationHook$$ExternalSyntheticLambda2
                @Override // android.content.DialogInterface.OnClickListener
                public final void onClick(DialogInterface dialogInterface, int i) {
                    RealLocationHook.showResult$lambda$3$lambda$2(activity, d, d2, dialogInterface, i);
                }
            });
        }
        DialogTheme.INSTANCE.style(message.setNegativeButton("关闭", (DialogInterface.OnClickListener) null).show());
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showResult$lambda$3$lambda$1(Activity activity, double d, double d2, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        try {
            MapOverlay.INSTANCE.showMap(activity, d, d2);
        } catch (Exception unused) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showResult$lambda$3$lambda$2(Activity activity, double d, double d2, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Object systemService = activity.getSystemService("clipboard");
        Intrinsics.checkNotNull(systemService, "null cannot be cast to non-null type android.content.ClipboardManager");
        ((ClipboardManager) systemService).setPrimaryClip(ClipData.newPlainText("Loc", d + ", " + d2));
        Toast.makeText(activity, "坐标已复制", 0).show();
    }
}
