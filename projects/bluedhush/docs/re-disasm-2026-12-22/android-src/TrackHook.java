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
import java.net.URL;
import java.net.URLConnection;
import java.util.Arrays;
import java.util.concurrent.ConcurrentHashMap;
import kotlin.Metadata;
import kotlin.Pair;
import kotlin.Unit;
import kotlin.concurrent.ThreadsKt;
import kotlin.io.CloseableKt;
import kotlin.io.TextStreamsKt;
import kotlin.jvm.functions.Function0;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.DefaultConstructorMarker;
import kotlin.jvm.internal.Intrinsics;
import kotlin.jvm.internal.StringCompanionObject;
import kotlin.text.Charsets;
import kotlin.text.StringsKt;
import org.json.JSONArray;
import org.json.JSONObject;

/* compiled from: TrackHook.kt */
@Metadata(d1 = {"\u0000\\\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0006\n\u0002\b\u0002\n\u0002\u0010\u000b\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\u0010\u000e\n\u0002\u0018\u0002\n\u0002\b\t\n\u0002\u0010\u0000\n\u0002\b\u0006\n\u0002\u0018\u0002\n\u0002\b\u0004\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\b\bÆ\u0002\u0018\u00002\u00020\u0001:\u000201B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J8\u0010\u000e\u001a\u00020\r2\u0006\u0010\u000f\u001a\u00020\f2\u0006\u0010\u0010\u001a\u00020\f2\u0006\u0010\u0011\u001a\u00020\u00042\u0006\u0010\u0012\u001a\u00020\u00042\u0006\u0010\u0013\u001a\u00020\u00042\u0006\u0010\u0014\u001a\u00020\u0007H\u0002J\u0012\u0010\u0015\u001a\u0004\u0018\u00010\f2\u0006\u0010\u0016\u001a\u00020\u0017H\u0002J8\u0010\u0018\u001a\u00020\u00042\u0006\u0010\u000f\u001a\u00020\f2\u0006\u0010\u0019\u001a\u00020\f2\u0006\u0010\u001a\u001a\u00020\u00042\u0006\u0010\u001b\u001a\u00020\u00042\u0006\u0010\u0014\u001a\u00020\u00072\u0006\u0010\u001c\u001a\u00020\u0004H\u0002J6\u0010\u001d\u001a\u0010\u0012\u0004\u0012\u00020\u0004\u0012\u0004\u0012\u00020\u0004\u0018\u00010\u001e2\u0006\u0010\u001f\u001a\u00020\f2\u0006\u0010\u0010\u001a\u00020\f2\u0006\u0010 \u001a\u00020\u00042\u0006\u0010!\u001a\u00020\u0004H\u0002J\u0018\u0010\"\u001a\u00020#2\u0006\u0010\u000f\u001a\u00020\f2\u0006\u0010\u0019\u001a\u00020\fH\u0002J\u0010\u0010$\u001a\u00020%2\u0006\u0010&\u001a\u00020'H\u0016J4\u0010(\u001a\u00020%2\u0006\u0010)\u001a\u00020*2\u0006\u0010+\u001a\u00020\u00072\u0006\u0010,\u001a\u00020\f2\b\b\u0002\u0010-\u001a\u00020\u00042\b\b\u0002\u0010.\u001a\u00020\u0004H\u0002J \u0010/\u001a\u00020%2\u0006\u0010\u0010\u001a\u00020\f2\u0006\u0010-\u001a\u00020\u00042\u0006\u0010.\u001a\u00020\u0004H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0007X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\b\u001a\u00020\tX\u0082\u0004¢\u0006\u0002\n\u0000R\u001a\u0010\n\u001a\u000e\u0012\u0004\u0012\u00020\f\u0012\u0004\u0012\u00020\r0\u000bX\u0082\u0004¢\u0006\u0002\n\u0000¨\u00062"}, d2 = {"Lcom/bood/hook/TrackHook;", "Lcom/bood/hook/BaseHook;", "()V", "backupLat", "", "backupLng", "isTrackingMapOpened", "", "mainHandler", "Landroid/os/Handler;", "trackCache", "Ljava/util/concurrent/ConcurrentHashMap;", "", "Lcom/bood/hook/TrackHook$TrackResult;", "doMathTrackingSilent", "uid", "token", "initialLat", "initialLng", "initialDist", "isHidden", "extractUid", "fragmentInstance", "", "fetchDynamicDistance", "myToken", "fakeLat", "fakeLng", "approxR", "fetchExactMapLocation", "Lkotlin/Pair;", "targetUid", "approxLat", "approxLng", "getInitialDistanceInfo", "Lcom/bood/hook/TrackHook$TargetInfo;", "init", "", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "showResult", "activity", "Landroid/app/Activity;", "success", NotificationCompat.CATEGORY_MESSAGE, "lat", "lng", "updateMyServerLocation", "TargetInfo", "TrackResult", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: classes.dex */
public final class TrackHook implements BaseHook {
    private static double backupLat;
    private static double backupLng;
    private static boolean isTrackingMapOpened;
    public static final TrackHook INSTANCE = new TrackHook();
    private static final Handler mainHandler = new Handler(Looper.getMainLooper());
    private static final ConcurrentHashMap<String, TrackResult> trackCache = new ConcurrentHashMap<>();

    private TrackHook() {
    }

    /* compiled from: TrackHook.kt */
    @Metadata(d1 = {"\u0000&\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u000b\n\u0000\n\u0002\u0010\u000e\n\u0000\n\u0002\u0010\u0006\n\u0002\b\u001d\n\u0002\u0010\b\n\u0002\b\u0002\b\u0086\b\u0018\u00002\u00020\u0001B=\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\u0006\u0010\u0004\u001a\u00020\u0005\u0012\u0006\u0010\u0006\u001a\u00020\u0007\u0012\u0006\u0010\b\u001a\u00020\u0007\u0012\n\b\u0002\u0010\t\u001a\u0004\u0018\u00010\u0007\u0012\n\b\u0002\u0010\n\u001a\u0004\u0018\u00010\u0007¢\u0006\u0002\u0010\u000bJ\t\u0010\u001a\u001a\u00020\u0003HÆ\u0003J\t\u0010\u001b\u001a\u00020\u0005HÆ\u0003J\t\u0010\u001c\u001a\u00020\u0007HÆ\u0003J\t\u0010\u001d\u001a\u00020\u0007HÆ\u0003J\u0010\u0010\u001e\u001a\u0004\u0018\u00010\u0007HÆ\u0003¢\u0006\u0002\u0010\rJ\u0010\u0010\u001f\u001a\u0004\u0018\u00010\u0007HÆ\u0003¢\u0006\u0002\u0010\rJN\u0010 \u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\b\b\u0002\u0010\u0004\u001a\u00020\u00052\b\b\u0002\u0010\u0006\u001a\u00020\u00072\b\b\u0002\u0010\b\u001a\u00020\u00072\n\b\u0002\u0010\t\u001a\u0004\u0018\u00010\u00072\n\b\u0002\u0010\n\u001a\u0004\u0018\u00010\u0007HÆ\u0001¢\u0006\u0002\u0010!J\u0013\u0010\"\u001a\u00020\u00032\b\u0010#\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010$\u001a\u00020%HÖ\u0001J\t\u0010&\u001a\u00020\u0005HÖ\u0001R\u001e\u0010\t\u001a\u0004\u0018\u00010\u0007X\u0086\u000e¢\u0006\u0010\n\u0002\u0010\u0010\u001a\u0004\b\f\u0010\r\"\u0004\b\u000e\u0010\u000fR\u001e\u0010\n\u001a\u0004\u0018\u00010\u0007X\u0086\u000e¢\u0006\u0010\n\u0002\u0010\u0010\u001a\u0004\b\u0011\u0010\r\"\u0004\b\u0012\u0010\u000fR\u0011\u0010\u0006\u001a\u00020\u0007¢\u0006\b\n\u0000\u001a\u0004\b\u0013\u0010\u0014R\u0011\u0010\b\u001a\u00020\u0007¢\u0006\b\n\u0000\u001a\u0004\b\u0015\u0010\u0014R\u0011\u0010\u0004\u001a\u00020\u0005¢\u0006\b\n\u0000\u001a\u0004\b\u0016\u0010\u0017R\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u0018\u0010\u0019¨\u0006'"}, d2 = {"Lcom/bood/hook/TrackHook$TrackResult;", "", "success", "", NotificationCompat.CATEGORY_MESSAGE, "", "lat", "", "lng", "exactLat", "exactLng", "(ZLjava/lang/String;DDLjava/lang/Double;Ljava/lang/Double;)V", "getExactLat", "()Ljava/lang/Double;", "setExactLat", "(Ljava/lang/Double;)V", "Ljava/lang/Double;", "getExactLng", "setExactLng", "getLat", "()D", "getLng", "getMsg", "()Ljava/lang/String;", "getSuccess", "()Z", "component1", "component2", "component3", "component4", "component5", "component6", "copy", "(ZLjava/lang/String;DDLjava/lang/Double;Ljava/lang/Double;)Lcom/bood/hook/TrackHook$TrackResult;", "equals", "other", "hashCode", "", "toString", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    /* loaded from: classes.dex */
    public static final /* data */ class TrackResult {
        private Double exactLat;
        private Double exactLng;
        private final double lat;
        private final double lng;
        private final String msg;
        private final boolean success;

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

        /* renamed from: component5, reason: from getter */
        public final Double getExactLat() {
            return this.exactLat;
        }

        /* renamed from: component6, reason: from getter */
        public final Double getExactLng() {
            return this.exactLng;
        }

        public final TrackResult copy(boolean success, String msg, double lat, double lng, Double exactLat, Double exactLng) {
            Intrinsics.checkNotNullParameter(msg, "msg");
            return new TrackResult(success, msg, lat, lng, exactLat, exactLng);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof TrackResult)) {
                return false;
            }
            TrackResult trackResult = (TrackResult) other;
            return this.success == trackResult.success && Intrinsics.areEqual(this.msg, trackResult.msg) && Double.compare(this.lat, trackResult.lat) == 0 && Double.compare(this.lng, trackResult.lng) == 0 && Intrinsics.areEqual((Object) this.exactLat, (Object) trackResult.exactLat) && Intrinsics.areEqual((Object) this.exactLng, (Object) trackResult.exactLng);
        }

        public int hashCode() {
            int hashCode = ((((((Boolean.hashCode(this.success) * 31) + this.msg.hashCode()) * 31) + Double.hashCode(this.lat)) * 31) + Double.hashCode(this.lng)) * 31;
            Double d = this.exactLat;
            int hashCode2 = (hashCode + (d == null ? 0 : d.hashCode())) * 31;
            Double d2 = this.exactLng;
            return hashCode2 + (d2 != null ? d2.hashCode() : 0);
        }

        public String toString() {
            return "TrackResult(success=" + this.success + ", msg=" + this.msg + ", lat=" + this.lat + ", lng=" + this.lng + ", exactLat=" + this.exactLat + ", exactLng=" + this.exactLng + ")";
        }

        public TrackResult(boolean z, String msg, double d, double d2, Double d3, Double d4) {
            Intrinsics.checkNotNullParameter(msg, "msg");
            this.success = z;
            this.msg = msg;
            this.lat = d;
            this.lng = d2;
            this.exactLat = d3;
            this.exactLng = d4;
        }

        public /* synthetic */ TrackResult(boolean z, String str, double d, double d2, Double d3, Double d4, int i, DefaultConstructorMarker defaultConstructorMarker) {
            this(z, str, d, d2, (i & 16) != 0 ? null : d3, (i & 32) != 0 ? null : d4);
        }

        public final boolean getSuccess() {
            return this.success;
        }

        public final String getMsg() {
            return this.msg;
        }

        public final double getLat() {
            return this.lat;
        }

        public final double getLng() {
            return this.lng;
        }

        public final Double getExactLat() {
            return this.exactLat;
        }

        public final void setExactLat(Double d) {
            this.exactLat = d;
        }

        public final Double getExactLng() {
            return this.exactLng;
        }

        public final void setExactLng(Double d) {
            this.exactLng = d;
        }
    }

    /* compiled from: TrackHook.kt */
    @Metadata(d1 = {"\u0000&\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u0006\n\u0000\n\u0002\u0010\u000b\n\u0000\n\u0002\u0010\u000e\n\u0002\b\r\n\u0002\u0010\b\n\u0002\b\u0002\b\u0086\b\u0018\u00002\u00020\u0001B\u001d\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\u0006\u0010\u0004\u001a\u00020\u0005\u0012\u0006\u0010\u0006\u001a\u00020\u0007¢\u0006\u0002\u0010\bJ\t\u0010\u000e\u001a\u00020\u0003HÆ\u0003J\t\u0010\u000f\u001a\u00020\u0005HÆ\u0003J\t\u0010\u0010\u001a\u00020\u0007HÆ\u0003J'\u0010\u0011\u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\b\b\u0002\u0010\u0004\u001a\u00020\u00052\b\b\u0002\u0010\u0006\u001a\u00020\u0007HÆ\u0001J\u0013\u0010\u0012\u001a\u00020\u00052\b\u0010\u0013\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010\u0014\u001a\u00020\u0015HÖ\u0001J\t\u0010\u0016\u001a\u00020\u0007HÖ\u0001R\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\t\u0010\nR\u0011\u0010\u0004\u001a\u00020\u0005¢\u0006\b\n\u0000\u001a\u0004\b\u0004\u0010\u000bR\u0011\u0010\u0006\u001a\u00020\u0007¢\u0006\b\n\u0000\u001a\u0004\b\f\u0010\r¨\u0006\u0017"}, d2 = {"Lcom/bood/hook/TrackHook$TargetInfo;", "", "dist", "", "isHidden", "", "location", "", "(DZLjava/lang/String;)V", "getDist", "()D", "()Z", "getLocation", "()Ljava/lang/String;", "component1", "component2", "component3", "copy", "equals", "other", "hashCode", "", "toString", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    /* loaded from: classes.dex */
    public static final /* data */ class TargetInfo {
        private final double dist;
        private final boolean isHidden;
        private final String location;

        public static /* synthetic */ TargetInfo copy$default(TargetInfo targetInfo, double d, boolean z, String str, int i, Object obj) {
            if ((i & 1) != 0) {
                d = targetInfo.dist;
            }
            if ((i & 2) != 0) {
                z = targetInfo.isHidden;
            }
            if ((i & 4) != 0) {
                str = targetInfo.location;
            }
            return targetInfo.copy(d, z, str);
        }

        /* renamed from: component1, reason: from getter */
        public final double getDist() {
            return this.dist;
        }

        /* renamed from: component2, reason: from getter */
        public final boolean getIsHidden() {
            return this.isHidden;
        }

        /* renamed from: component3, reason: from getter */
        public final String getLocation() {
            return this.location;
        }

        public final TargetInfo copy(double dist, boolean isHidden, String location) {
            Intrinsics.checkNotNullParameter(location, "location");
            return new TargetInfo(dist, isHidden, location);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof TargetInfo)) {
                return false;
            }
            TargetInfo targetInfo = (TargetInfo) other;
            return Double.compare(this.dist, targetInfo.dist) == 0 && this.isHidden == targetInfo.isHidden && Intrinsics.areEqual(this.location, targetInfo.location);
        }

        public int hashCode() {
            return (((Double.hashCode(this.dist) * 31) + Boolean.hashCode(this.isHidden)) * 31) + this.location.hashCode();
        }

        public String toString() {
            return "TargetInfo(dist=" + this.dist + ", isHidden=" + this.isHidden + ", location=" + this.location + ")";
        }

        public TargetInfo(double d, boolean z, String location) {
            Intrinsics.checkNotNullParameter(location, "location");
            this.dist = d;
            this.isHidden = z;
            this.location = location;
        }

        public final double getDist() {
            return this.dist;
        }

        public final String getLocation() {
            return this.location;
        }

        public final boolean isHidden() {
            return this.isHidden;
        }
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            XposedBridge.hookAllConstructors(lpparam.classLoader.loadClass("com.amap.api.maps.model.LatLng"), new XC_MethodHook() { // from class: com.bood.hook.TrackHook$init$1
                protected void beforeHookedMethod(XC_MethodHook.MethodHookParam param) {
                    Intrinsics.checkNotNullParameter(param, "param");
                    if (param.args.length >= 2) {
                        Object obj = param.args[0];
                        Double d = obj instanceof Double ? (Double) obj : null;
                        if (d != null) {
                            double doubleValue = d.doubleValue();
                            Object obj2 = param.args[1];
                            Double d2 = obj2 instanceof Double ? (Double) obj2 : null;
                            if (d2 != null) {
                                double doubleValue2 = d2.doubleValue();
                                if (Math.abs(doubleValue) <= 90.0d || Math.abs(doubleValue2) > 90.0d) {
                                    return;
                                }
                                param.args[0] = Double.valueOf(doubleValue2);
                                param.args[1] = Double.valueOf(doubleValue);
                            }
                        }
                    }
                }
            });
        } catch (Throwable unused) {
        }
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.blued.android.core.ui.TerminalActivity");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.TrackHook$init$2
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "finish"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.TrackHook$init$3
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
                    z = TrackHook.isTrackingMapOpened;
                    if (z) {
                        TrackHook trackHook = TrackHook.INSTANCE;
                        TrackHook.isTrackingMapOpened = false;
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
                        } catch (Throwable th) {
                            th.printStackTrace();
                        }
                        try {
                            XposedHelpers.callMethod(XposedHelpers.callStaticMethod(XposedHelpers.findClass("com.jeremyliao.liveeventbus.LiveEventBus", classLoader), "get", new Object[]{"map_find_click"}), "post", new Object[]{false});
                        } catch (Throwable unused2) {
                        }
                        d = TrackHook.backupLat;
                        if (d == 0.0d) {
                            return;
                        }
                        d2 = TrackHook.backupLng;
                        if (d2 == 0.0d) {
                            return;
                        }
                        final String authToken = Config.INSTANCE.getAuthToken(activity);
                        if (authToken.length() > 0) {
                            ThreadsKt.thread$default(false, false, null, null, 0, new Function0<Unit>() { // from class: com.bood.hook.TrackHook$init$3.1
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
                                        URLConnection openConnection = new URL("https://argo.blued.cn/users/roam").openConnection();
                                        Intrinsics.checkNotNull(openConnection, "null cannot be cast to non-null type java.net.HttpURLConnection");
                                        HttpURLConnection httpURLConnection = (HttpURLConnection) openConnection;
                                        httpURLConnection.setRequestMethod("DELETE");
                                        httpURLConnection.setRequestProperty("authorization", authToken);
                                        httpURLConnection.setRequestProperty("user-agent", "Mozilla/5.0 (Linux; U; Android 13; ...) Android/300237_0.23.7_2842_0221 app/1");
                                        httpURLConnection.setConnectTimeout(PathInterpolatorCompat.MAX_NUM_POINTS);
                                        InputStream inputStream = httpURLConnection.getInputStream();
                                        Intrinsics.checkNotNullExpressionValue(inputStream, "getInputStream(...)");
                                        Reader inputStreamReader = new InputStreamReader(inputStream, Charsets.UTF_8);
                                        TextStreamsKt.readText(inputStreamReader instanceof BufferedReader ? (BufferedReader) inputStreamReader : new BufferedReader(inputStreamReader, 8192));
                                    } catch (Throwable unused3) {
                                    }
                                    TrackHook trackHook2 = TrackHook.INSTANCE;
                                    String str = authToken;
                                    d5 = TrackHook.backupLat;
                                    d6 = TrackHook.backupLng;
                                    trackHook2.updateMyServerLocation(str, d5, d6);
                                }
                            }, 31, null);
                        }
                        try {
                            Class findClassIfExists = XposedHelpers.findClassIfExists(Config.TargetClasses.USER_INFO, classLoader);
                            if (findClassIfExists != null) {
                                Object callMethod = XposedHelpers.callMethod(XposedHelpers.callStaticMethod(findClassIfExists, "getInstance", new Object[0]), "getLoginUserInfo", new Object[0]);
                                d3 = TrackHook.backupLat;
                                XposedHelpers.setObjectField(callMethod, "lat", String.valueOf(d3));
                                d4 = TrackHook.backupLng;
                                XposedHelpers.setObjectField(callMethod, "lon", String.valueOf(d4));
                            }
                        } catch (Throwable unused3) {
                        }
                    }
                }
            });
        } catch (Throwable unused2) {
        }
        try {
            Class<?> loadClass2 = lpparam.classLoader.loadClass(Config.TargetClasses.USER_INFO_FRAGMENT_NEW);
            Intrinsics.checkNotNull(loadClass2);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.TrackHook$init$4
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onResume"));
                }
            }), TrackHook$init$5.INSTANCE);
            try {
                HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.TrackHook$init$6
                    @Override // kotlin.jvm.functions.Function1
                    public final Boolean invoke(Method findMethod) {
                        Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                        return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onPause"));
                    }
                }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.TrackHook$init$7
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
                        if (activity == null || (viewGroup = (ViewGroup) activity.findViewById(android.R.id.content)) == null || (findViewWithTag = viewGroup.findViewWithTag("TrackBtn")) == null) {
                            return;
                        }
                        viewGroup.removeView(findViewWithTag);
                    }
                });
            } catch (Throwable unused3) {
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final String extractUid(Object fragmentInstance) {
        try {
            Field[] declaredFields = fragmentInstance.getClass().getDeclaredFields();
            Intrinsics.checkNotNull(declaredFields);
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
    /* JADX WARN: Can't wrap try/catch for region: R(19:1|2|3|4|(9:57|58|(2:94|95)(1:60)|61|62|63|64|65|(19:69|70|71|72|(1:74)(1:79)|75|76|7|8|(1:10)|(3:49|50|(4:52|42|43|44))|12|13|14|15|(8:17|(1:19)(1:41)|20|21|22|23|24|(2:28|29))|42|43|44))|6|7|8|(0)|(0)|12|13|14|15|(0)|42|43|44|(3:(0)|(1:36)|(1:89))) */
    /* JADX WARN: Code restructure failed: missing block: B:46:0x018e, code lost:
    
        r9 = r8;
        r12 = r14;
        r10 = r16;
     */
    /* JADX WARN: Code restructure failed: missing block: B:56:0x018c, code lost:
    
        r16 = r2;
     */
    /* JADX WARN: Multi-variable type inference failed */
    /* JADX WARN: Removed duplicated region for block: B:10:0x00e0  */
    /* JADX WARN: Removed duplicated region for block: B:17:0x0133 A[Catch: all -> 0x018e, TryCatch #11 {all -> 0x018e, blocks: (B:15:0x00fa, B:17:0x0133, B:19:0x0147, B:20:0x0152, B:24:0x015e, B:26:0x016c, B:28:0x0172, B:39:0x0185, B:40:0x0188, B:41:0x014a, B:22:0x0154, B:34:0x0182), top: B:14:0x00fa, inners: #0, #3 }] */
    /* JADX WARN: Removed duplicated region for block: B:49:0x00e3 A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /* JADX WARN: Type inference failed for: r12v5, types: [java.io.Reader] */
    /* JADX WARN: Type inference failed for: r2v0, types: [java.lang.String] */
    /* JADX WARN: Type inference failed for: r2v17, types: [java.io.Reader] */
    /* JADX WARN: Type inference failed for: r2v23 */
    /* JADX WARN: Type inference failed for: r2v4 */
    /* JADX WARN: Type inference failed for: r2v5 */
    /* JADX WARN: Type inference failed for: r2v6 */
    /* JADX WARN: Type inference failed for: r2v7 */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final com.bood.hook.TrackHook.TargetInfo getInitialDistanceInfo(java.lang.String r21, java.lang.String r22) {
        /*
            Method dump skipped, instructions count: 417
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.TrackHook.getInitialDistanceInfo(java.lang.String, java.lang.String):com.bood.hook.TrackHook$TargetInfo");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void updateMyServerLocation(String token, double lat, double lng) {
        try {
            URLConnection openConnection = new URL("https://argo.blued.cn/users?sort_by=nearby&latitude=" + lat + "&longitude=" + lng + "&limit=1").openConnection();
            Intrinsics.checkNotNull(openConnection, "null cannot be cast to non-null type java.net.HttpURLConnection");
            HttpURLConnection httpURLConnection = (HttpURLConnection) openConnection;
            httpURLConnection.setRequestMethod("GET");
            httpURLConnection.setRequestProperty("authorization", token);
            httpURLConnection.setRequestProperty("user-agent", "Mozilla/5.0 (Linux; U; Android 13; ...) Android/300237_0.23.7_2842_0221 app/1");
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
    public final Pair<Double, Double> fetchExactMapLocation(String targetUid, String token, double approxLat, double approxLng) {
        JSONObject optJSONObject;
        String str;
        try {
            URLConnection openConnection = new URL("https://social.blued.cn/users/avatar_map/index").openConnection();
            Intrinsics.checkNotNull(openConnection, "null cannot be cast to non-null type java.net.HttpURLConnection");
            HttpURLConnection httpURLConnection = (HttpURLConnection) openConnection;
            httpURLConnection.setRequestMethod("POST");
            httpURLConnection.setRequestProperty("authorization", token);
            httpURLConnection.setRequestProperty("Content-Type", "application/json; charset=utf-8");
            httpURLConnection.setRequestProperty("user-agent", "Mozilla/5.0 (Linux; U; Android 13; ...) Android/300237_0.23.7_2842_0221 app/1");
            httpURLConnection.setDoOutput(true);
            httpURLConnection.setConnectTimeout(5000);
            String str2 = "optString(...)";
            JSONObject jSONObject = new JSONObject();
            JSONObject jSONObject2 = new JSONObject();
            jSONObject2.put("altitude", 0.0d);
            jSONObject2.put("latitude", approxLat);
            jSONObject2.put("longitude", approxLng);
            Unit unit = Unit.INSTANCE;
            jSONObject.put("self_location", jSONObject2);
            jSONObject.put("zoom_scale", "0.5");
            JSONObject jSONObject3 = new JSONObject();
            jSONObject3.put("altitude", 0.0d);
            jSONObject3.put("latitude", approxLat + 0.02d);
            jSONObject3.put("longitude", approxLng - 0.02d);
            Unit unit2 = Unit.INSTANCE;
            jSONObject.put("a", jSONObject3);
            JSONObject jSONObject4 = new JSONObject();
            jSONObject4.put("altitude", 0.0d);
            jSONObject4.put("latitude", approxLat - 0.02d);
            jSONObject4.put("longitude", 0.02d + approxLng);
            Unit unit3 = Unit.INSTANCE;
            jSONObject.put("b", jSONObject4);
            jSONObject.put("avatar_span", "57");
            BufferedReader outputStream = httpURLConnection.getOutputStream();
            try {
                String jSONObject5 = jSONObject.toString();
                Intrinsics.checkNotNullExpressionValue(jSONObject5, "toString(...)");
                byte[] bytes = jSONObject5.getBytes(Charsets.UTF_8);
                Intrinsics.checkNotNullExpressionValue(bytes, "getBytes(...)");
                outputStream.write(bytes);
                Unit unit4 = Unit.INSTANCE;
                CloseableKt.closeFinally(outputStream, null);
                if (httpURLConnection.getResponseCode() != 200) {
                    return null;
                }
                InputStream inputStream = httpURLConnection.getInputStream();
                Intrinsics.checkNotNullExpressionValue(inputStream, "getInputStream(...)");
                Reader inputStreamReader = new InputStreamReader(inputStream, Charsets.UTF_8);
                outputStream = inputStreamReader instanceof BufferedReader ? (BufferedReader) inputStreamReader : new BufferedReader(inputStreamReader, 8192);
                try {
                    String readText = TextStreamsKt.readText(outputStream);
                    CloseableKt.closeFinally(outputStream, null);
                    JSONArray optJSONArray = new JSONObject(readText).optJSONArray("data");
                    if (optJSONArray == null) {
                        return null;
                    }
                    int length = optJSONArray.length();
                    int i = 0;
                    while (i < length) {
                        JSONObject optJSONObject2 = optJSONArray.optJSONObject(i);
                        if (optJSONObject2 != null && Intrinsics.areEqual(optJSONObject2.optString("uid"), targetUid) && (optJSONObject = optJSONObject2.optJSONObject("location")) != null) {
                            String optString = optJSONObject.optString("latitude");
                            str = str2;
                            Intrinsics.checkNotNullExpressionValue(optString, str);
                            Double doubleOrNull = StringsKt.toDoubleOrNull(optString);
                            String optString2 = optJSONObject.optString("longitude");
                            Intrinsics.checkNotNullExpressionValue(optString2, str);
                            Double doubleOrNull2 = StringsKt.toDoubleOrNull(optString2);
                            if (doubleOrNull != null && doubleOrNull2 != null) {
                                return new Pair<>(doubleOrNull, doubleOrNull2);
                            }
                            i++;
                            str2 = str;
                        }
                        str = str2;
                        i++;
                        str2 = str;
                    }
                    return null;
                } finally {
                }
            } finally {
            }
        } catch (Exception unused) {
            return null;
        }
    }

    /* JADX WARN: Removed duplicated region for block: B:21:0x00b5 A[Catch: all -> 0x015e, TryCatch #0 {all -> 0x015e, blocks: (B:3:0x0010, B:6:0x002f, B:8:0x0062, B:10:0x0078, B:11:0x0083, B:13:0x0092, B:15:0x0098, B:21:0x00b5, B:22:0x00bc, B:24:0x0109, B:26:0x0120, B:27:0x012b, B:29:0x013a, B:31:0x0141, B:36:0x0148, B:39:0x0154, B:46:0x0123, B:49:0x007b), top: B:2:0x0010 }] */
    /* JADX WARN: Removed duplicated region for block: B:24:0x0109 A[Catch: all -> 0x015e, TryCatch #0 {all -> 0x015e, blocks: (B:3:0x0010, B:6:0x002f, B:8:0x0062, B:10:0x0078, B:11:0x0083, B:13:0x0092, B:15:0x0098, B:21:0x00b5, B:22:0x00bc, B:24:0x0109, B:26:0x0120, B:27:0x012b, B:29:0x013a, B:31:0x0141, B:36:0x0148, B:39:0x0154, B:46:0x0123, B:49:0x007b), top: B:2:0x0010 }] */
    /* JADX WARN: Removed duplicated region for block: B:47:0x015e A[ORIG_RETURN, RETURN] */
    /* JADX WARN: Removed duplicated region for block: B:48:0x00ba  */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    private final double fetchDynamicDistance(java.lang.String r19, java.lang.String r20, double r21, double r23, boolean r25, double r26) {
        /*
            Method dump skipped, instructions count: 353
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.TrackHook.fetchDynamicDistance(java.lang.String, java.lang.String, double, double, boolean, double):double");
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: String concatenation convert failed
    jadx.core.utils.exceptions.JadxRuntimeException: Can't remove SSA var: r8v7 java.lang.String, still in use, count: 1, list:
      (r8v7 java.lang.String) from STR_CONCAT (r4v19 java.lang.String) = 
      (r8v7 java.lang.String)
      (wrap:java.lang.String:0x0258: INVOKE 
      (wrap:java.lang.StringBuilder:0x0254: INVOKE 
      (wrap:java.lang.StringBuilder:0x0250: INVOKE (r5v4 java.lang.StringBuilder), (r4v14 java.lang.String) VIRTUAL call: java.lang.StringBuilder.append(java.lang.String):java.lang.StringBuilder A[MD:(java.lang.String):java.lang.StringBuilder (c), WRAPPED])
      ("米
    ")
     VIRTUAL call: java.lang.StringBuilder.append(java.lang.String):java.lang.StringBuilder A[MD:(java.lang.String):java.lang.StringBuilder (c), WRAPPED])
     VIRTUAL call: java.lang.StringBuilder.toString():java.lang.String A[MD:():java.lang.String (c), WRAPPED])
     A[MD:():java.lang.String (c), SYNTHETIC]
    	at jadx.core.utils.InsnRemover.removeSsaVar(InsnRemover.java:151)
    	at jadx.core.utils.InsnRemover.unbindResult(InsnRemover.java:116)
    	at jadx.core.utils.InsnRemover.unbindInsn(InsnRemover.java:80)
    	at jadx.core.utils.InsnRemover.unbindArgUsage(InsnRemover.java:163)
    	at jadx.core.utils.InsnRemover.unbindAllArgs(InsnRemover.java:95)
    	at jadx.core.utils.InsnRemover.unbindInsn(InsnRemover.java:79)
    	at jadx.core.utils.InsnRemover.unbindArgUsage(InsnRemover.java:163)
    	at jadx.core.utils.InsnRemover.unbindAllArgs(InsnRemover.java:95)
    	at jadx.core.utils.InsnRemover.unbindInsn(InsnRemover.java:79)
    	at jadx.core.utils.InsnRemover.unbindArgUsage(InsnRemover.java:163)
    	at jadx.core.utils.InsnRemover.unbindAllArgs(InsnRemover.java:95)
    	at jadx.core.utils.InsnRemover.unbindInsn(InsnRemover.java:79)
    	at jadx.core.utils.InsnRemover.unbindArgUsage(InsnRemover.java:163)
    	at jadx.core.utils.InsnRemover.unbindAllArgs(InsnRemover.java:95)
    	at jadx.core.utils.InsnRemover.unbindInsn(InsnRemover.java:79)
    	at jadx.core.utils.InsnRemover.unbindArgUsage(InsnRemover.java:163)
    	at jadx.core.utils.InsnRemover.unbindAllArgs(InsnRemover.java:95)
    	at jadx.core.utils.InsnRemover.unbindInsn(InsnRemover.java:79)
    	at jadx.core.utils.InsnRemover.unbindArgUsage(InsnRemover.java:163)
    	at jadx.core.utils.InsnRemover.unbindAllArgs(InsnRemover.java:95)
    	at jadx.core.utils.InsnRemover.unbindInsn(InsnRemover.java:79)
    	at jadx.core.utils.InsnRemover.unbindArgUsage(InsnRemover.java:163)
    	at jadx.core.utils.InsnRemover.unbindAllArgs(InsnRemover.java:95)
    	at jadx.core.utils.InsnRemover.unbindInsn(InsnRemover.java:79)
    	at jadx.core.utils.InsnRemover.unbindArgUsage(InsnRemover.java:163)
    	at jadx.core.utils.InsnRemover.unbindAllArgs(InsnRemover.java:95)
    	at jadx.core.utils.InsnRemover.unbindInsn(InsnRemover.java:79)
    	at jadx.core.utils.InsnRemover.unbindArgUsage(InsnRemover.java:163)
    	at jadx.core.utils.InsnRemover.unbindAllArgs(InsnRemover.java:95)
    	at jadx.core.dex.visitors.SimplifyVisitor.removeStringBuilderInsns(SimplifyVisitor.java:495)
    	at jadx.core.dex.visitors.SimplifyVisitor.convertStringBuilderChain(SimplifyVisitor.java:422)
    	at jadx.core.dex.visitors.SimplifyVisitor.convertInvoke(SimplifyVisitor.java:314)
    	at jadx.core.dex.visitors.SimplifyVisitor.simplifyInsn(SimplifyVisitor.java:145)
    	at jadx.core.dex.visitors.SimplifyVisitor.simplifyArgs(SimplifyVisitor.java:114)
    	at jadx.core.dex.visitors.SimplifyVisitor.simplifyInsn(SimplifyVisitor.java:132)
    	at jadx.core.dex.visitors.SimplifyVisitor.simplifyArgs(SimplifyVisitor.java:114)
    	at jadx.core.dex.visitors.SimplifyVisitor.simplifyInsn(SimplifyVisitor.java:132)
    	at jadx.core.dex.visitors.SimplifyVisitor.simplifyBlock(SimplifyVisitor.java:86)
    	at jadx.core.dex.visitors.SimplifyVisitor.visit(SimplifyVisitor.java:71)
     */
    public final TrackResult doMathTrackingSilent(String uid, String token, double initialLat, double initialLng, double initialDist, boolean isHidden) {
        String format;
        StringBuilder sb;
        String str;
        String format2;
        StringBuilder sb2;
        double d = initialLat;
        double d2 = initialLng;
        double d3 = initialDist;
        int i = 0;
        while (true) {
            double d4 = 20.0d;
            if (d3 <= 20.0d || i >= 2) {
                break;
            }
            if (d3 > 1000.0d) {
                d4 = 50.0d;
            } else if (d3 <= 500.0d) {
                d4 = 10.0d;
            }
            double d5 = d4;
            double d6 = d2;
            double fetchDynamicDistance = fetchDynamicDistance(uid, token, d + (d5 / 111.32d), d2, isHidden, d3);
            if (fetchDynamicDistance < 0.0d) {
                return new TrackResult(false, "解算失败", 0.0d, 0.0d, null, null, 48, null);
            }
            double fetchDynamicDistance2 = fetchDynamicDistance(uid, token, d, d6 + (d5 / (Math.cos(Math.toRadians(d)) * 111.32d)), isHidden, d3);
            if (fetchDynamicDistance2 < 0.0d) {
                return new TrackResult(false, "解算失败", 0.0d, 0.0d, null, null, 48, null);
            }
            double d7 = d3 * d3;
            double d8 = d5 * d5;
            double d9 = 2 * d5;
            d += (((d7 - (fetchDynamicDistance * fetchDynamicDistance)) + d8) / d9) / 111.32d;
            double cos = d6 + ((((d7 - (fetchDynamicDistance2 * fetchDynamicDistance2)) + d8) / d9) / (Math.cos(Math.toRadians(d)) * 111.32d));
            double fetchDynamicDistance3 = fetchDynamicDistance(uid, token, d, cos, isHidden, 0.0d);
            if (fetchDynamicDistance3 < 0.0d) {
                return new TrackResult(false, "解算失败", 0.0d, 0.0d, null, null, 48, null);
            }
            i++;
            d2 = cos;
            d3 = fetchDynamicDistance3;
        }
        if (d3 < 0.01d) {
            return new TrackResult(true, (isHidden ? "正在解算\n" : "") + "解算成功\n\n📍 纬度: " + d + "\n📍 经度: " + d2 + "\n\n误差: 仅 " + d3 + "km", d, d2, null, null, 48, null);
        }
        double d10 = d;
        double d11 = d3 > 2.0d ? 1.0d : 0.5d * d3;
        double d12 = d2;
        double fetchDynamicDistance4 = fetchDynamicDistance(uid, token, d10 + (d11 / 111.32d), d2, isHidden, d3);
        if (fetchDynamicDistance4 < 0.0d) {
            return new TrackResult(false, "解算失败(北向)", 0.0d, 0.0d, null, null, 48, null);
        }
        double fetchDynamicDistance5 = fetchDynamicDistance(uid, token, d10, d12 + (d11 / (Math.cos(Math.toRadians(d10)) * 111.32d)), isHidden, d3);
        if (fetchDynamicDistance5 < 0.0d) {
            return new TrackResult(false, "解算失败(东向)", 0.0d, 0.0d, null, null, 48, null);
        }
        double d13 = d3 * d3;
        double d14 = d11 * d11;
        double d15 = 2 * d11;
        double d16 = ((d13 - (fetchDynamicDistance5 * fetchDynamicDistance5)) + d14) / d15;
        double d17 = d10 + ((((d13 - (fetchDynamicDistance4 * fetchDynamicDistance4)) + d14) / d15) / 111.32d);
        double cos2 = d12 + (d16 / (Math.cos(Math.toRadians(d10)) * 111.32d));
        double cos3 = (cos2 - initialLng) * 111.32d * Math.cos(Math.toRadians(initialLat));
        double d18 = (d17 - initialLat) * 111.32d;
        if (cos3 > 0.0d) {
            StringCompanionObject stringCompanionObject = StringCompanionObject.INSTANCE;
            format = String.format("%.0f", Arrays.copyOf(new Object[]{Double.valueOf(cos3 * 1000)}, 1));
            Intrinsics.checkNotNullExpressionValue(format, "format(...)");
            sb = new StringBuilder("向东偏: ");
        } else {
            StringCompanionObject stringCompanionObject2 = StringCompanionObject.INSTANCE;
            format = String.format("%.0f", Arrays.copyOf(new Object[]{Double.valueOf((-cos3) * 1000)}, 1));
            Intrinsics.checkNotNullExpressionValue(format, "format(...)");
            sb = new StringBuilder("向西偏: ");
        }
        String str2 = str + sb.append(format).append("米\n").toString();
        if (d18 > 0.0d) {
            StringCompanionObject stringCompanionObject3 = StringCompanionObject.INSTANCE;
            format2 = String.format("%.0f", Arrays.copyOf(new Object[]{Double.valueOf(d18 * 1000)}, 1));
            Intrinsics.checkNotNullExpressionValue(format2, "format(...)");
            sb2 = new StringBuilder("向北偏: ");
        } else {
            StringCompanionObject stringCompanionObject4 = StringCompanionObject.INSTANCE;
            format2 = String.format("%.0f", Arrays.copyOf(new Object[]{Double.valueOf((-d18) * 1000)}, 1));
            Intrinsics.checkNotNullExpressionValue(format2, "format(...)");
            sb2 = new StringBuilder("向南偏: ");
        }
        return new TrackResult(true, new StringBuilder().append(isHidden ? "正在解算\n" : "").append("解算完成！\n\n📍 纬度: ").append(d17).append("\n📍 经度: ").append(cos2).append("\n\n[相对你的距离]\n").append(str2 + sb2.append(format2).append("米").toString()).toString(), d17, cos2, null, null, 48, null);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void showResult(final Activity activity, final boolean success, final String msg, final double lat, final double lng) {
        mainHandler.post(new Runnable() { // from class: com.bood.hook.TrackHook$$ExternalSyntheticLambda0
            @Override // java.lang.Runnable
            public final void run() {
                TrackHook.showResult$lambda$12(success, activity, msg, lat, lng);
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showResult$lambda$12(boolean z, final Activity activity, String msg, final double d, final double d2) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(msg, "$msg");
        if (z) {
            Activity activity2 = activity;
            DialogTheme.INSTANCE.style(new AlertDialog.Builder(activity2, (activity.getResources().getConfiguration().uiMode & 48) == 32 ? android.R.style.Theme.DeviceDefault.Dialog.Alert : android.R.style.Theme.DeviceDefault.Light.Dialog.Alert).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "位置锁定成功", "已解算到目标坐标")).setMessage(msg).setPositiveButton("前往外置地图", new DialogInterface.OnClickListener() { // from class: com.bood.hook.TrackHook$$ExternalSyntheticLambda1
                @Override // android.content.DialogInterface.OnClickListener
                public final void onClick(DialogInterface dialogInterface, int i) {
                    TrackHook.showResult$lambda$12$lambda$9(activity, d, d2, dialogInterface, i);
                }
            }).setNeutralButton("复制坐标", new DialogInterface.OnClickListener() { // from class: com.bood.hook.TrackHook$$ExternalSyntheticLambda2
                @Override // android.content.DialogInterface.OnClickListener
                public final void onClick(DialogInterface dialogInterface, int i) {
                    TrackHook.showResult$lambda$12$lambda$10(activity, d, d2, dialogInterface, i);
                }
            }).setNegativeButton("关闭", (DialogInterface.OnClickListener) null).show());
        } else {
            Toast.makeText(activity, "追踪失败: " + msg, 1).show();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showResult$lambda$12$lambda$9(Activity activity, double d, double d2, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        try {
            MapOverlay.INSTANCE.showMap(activity, d, d2);
        } catch (Exception unused) {
            Toast.makeText(activity, "外置地图唤起失败！", 1).show();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showResult$lambda$12$lambda$10(Activity activity, double d, double d2, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Object systemService = activity.getSystemService("clipboard");
        Intrinsics.checkNotNull(systemService, "null cannot be cast to non-null type android.content.ClipboardManager");
        ((ClipboardManager) systemService).setPrimaryClip(ClipData.newPlainText("Location", d + ", " + d2));
        Toast.makeText(activity, "坐标已复制", 0).show();
    }
}
