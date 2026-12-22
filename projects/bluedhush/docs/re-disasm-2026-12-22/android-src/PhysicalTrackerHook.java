package com.bood.hook;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.DialogInterface;
import android.graphics.Color;
import android.graphics.drawable.Drawable;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewParent;
import android.widget.FrameLayout;
import android.widget.TextView;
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
import java.util.Iterator;
import java.util.concurrent.ConcurrentHashMap;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.collections.CollectionsKt;
import kotlin.concurrent.ThreadsKt;
import kotlin.io.CloseableKt;
import kotlin.io.TextStreamsKt;
import kotlin.jvm.functions.Function0;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.ranges.RangesKt;
import kotlin.sequences.SequencesKt;
import kotlin.text.Charsets;
import kotlin.text.StringsKt;

/* compiled from: PhysicalTrackerHook.kt */
@Metadata(d1 = {"\u0000Z\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0006\n\u0002\b\u0002\n\u0002\u0010\u000b\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\u0010\u000e\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0000\n\u0002\b\b\n\u0002\u0018\u0002\n\u0002\b\n\n\u0002\u0010\u0007\n\u0002\b\u0003\bÆ\u0002\u0018\u00002\u00020\u0001:\u0001,B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u000e\u001a\u00020\u000f2\u0006\u0010\u0010\u001a\u00020\u0011H\u0002J \u0010\u0012\u001a\u00020\u00072\u0006\u0010\u0013\u001a\u00020\u00142\u0006\u0010\u0015\u001a\u00020\u00162\u0006\u0010\u0010\u001a\u00020\u0011H\u0002J\u0012\u0010\u0017\u001a\u0004\u0018\u00010\f2\u0006\u0010\u0015\u001a\u00020\u0016H\u0002J(\u0010\u0018\u001a\u00020\u00042\u0006\u0010\u0019\u001a\u00020\f2\u0006\u0010\u001a\u001a\u00020\f2\u0006\u0010\u001b\u001a\u00020\u00042\u0006\u0010\u001c\u001a\u00020\u0004H\u0002J\u0010\u0010\u001d\u001a\u00020\u000f2\u0006\u0010\u001e\u001a\u00020\u001fH\u0016J \u0010 \u001a\u00020\u000f2\u0006\u0010\u0013\u001a\u00020\u00142\u0006\u0010!\u001a\u00020\u00042\u0006\u0010\"\u001a\u00020\u0004H\u0002J\u001a\u0010#\u001a\u00020\u000f2\u0006\u0010\u0013\u001a\u00020\u00142\b\u0010\u0019\u001a\u0004\u0018\u00010\fH\u0002J4\u0010$\u001a\u00020\u000f2\u0006\u0010\u0013\u001a\u00020\u00142\u0006\u0010%\u001a\u00020\u00072\u0006\u0010&\u001a\u00020\f2\b\b\u0002\u0010\u001b\u001a\u00020\u00042\b\b\u0002\u0010\u001c\u001a\u00020\u0004H\u0002J\u0018\u0010'\u001a\u00020\u000f2\u0006\u0010\u0013\u001a\u00020\u00142\u0006\u0010\u0019\u001a\u00020\fH\u0002J \u0010(\u001a\u00020\u000f2\u0006\u0010\u001a\u001a\u00020\f2\u0006\u0010\u001b\u001a\u00020\u00042\u0006\u0010\u001c\u001a\u00020\u0004H\u0002J\u0010\u0010)\u001a\u00020*2\u0006\u0010+\u001a\u00020\u0004H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0007X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\b\u001a\u00020\tX\u0082\u0004¢\u0006\u0002\n\u0000R\u001a\u0010\n\u001a\u000e\u0012\u0004\u0012\u00020\f\u0012\u0004\u0012\u00020\r0\u000bX\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006-"}, d2 = {"Lcom/bood/hook/PhysicalTrackerHook;", "Lcom/bood/hook/BaseHook;", "()V", "backupLat", "", "backupLng", "isPhysMapOpened", "", "mainHandler", "Landroid/os/Handler;", "physTrackCache", "Ljava/util/concurrent/ConcurrentHashMap;", "", "Lcom/bood/hook/PhysicalTrackerHook$PhysTrackResult;", "applyFloatingStyle", "", "button", "Landroid/widget/TextView;", "attachButtonLeftToFollow", "activity", "Landroid/app/Activity;", "fragmentInstance", "", "extractUid", "fetchDynamicDistance", "uid", "token", "lat", "lng", "init", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "jumpToOfficialMap", "targetLat", "targetLng", "showActionMenu", "showResult", "success", NotificationCompat.CATEGORY_MESSAGE, "startVisualTracking", "updateServerLocation", "zoomForDist", "", "distKm", "PhysTrackResult", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: classes.dex */
public final class PhysicalTrackerHook implements BaseHook {
    private static double backupLat;
    private static double backupLng;
    private static boolean isPhysMapOpened;
    public static final PhysicalTrackerHook INSTANCE = new PhysicalTrackerHook();
    private static final Handler mainHandler = new Handler(Looper.getMainLooper());
    private static final ConcurrentHashMap<String, PhysTrackResult> physTrackCache = new ConcurrentHashMap<>();

    private PhysicalTrackerHook() {
    }

    /* compiled from: PhysicalTrackerHook.kt */
    @Metadata(d1 = {"\u0000&\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u000b\n\u0000\n\u0002\u0010\u000e\n\u0000\n\u0002\u0010\u0006\n\u0002\b\u0014\n\u0002\u0010\b\n\u0002\b\u0002\b\u0086\b\u0018\u00002\u00020\u0001B-\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\u0006\u0010\u0004\u001a\u00020\u0005\u0012\u0006\u0010\u0006\u001a\u00020\u0007\u0012\u0006\u0010\b\u001a\u00020\u0007\u0012\u0006\u0010\t\u001a\u00020\u0007¢\u0006\u0002\u0010\nJ\t\u0010\u0013\u001a\u00020\u0003HÆ\u0003J\t\u0010\u0014\u001a\u00020\u0005HÆ\u0003J\t\u0010\u0015\u001a\u00020\u0007HÆ\u0003J\t\u0010\u0016\u001a\u00020\u0007HÆ\u0003J\t\u0010\u0017\u001a\u00020\u0007HÆ\u0003J;\u0010\u0018\u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\b\b\u0002\u0010\u0004\u001a\u00020\u00052\b\b\u0002\u0010\u0006\u001a\u00020\u00072\b\b\u0002\u0010\b\u001a\u00020\u00072\b\b\u0002\u0010\t\u001a\u00020\u0007HÆ\u0001J\u0013\u0010\u0019\u001a\u00020\u00032\b\u0010\u001a\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010\u001b\u001a\u00020\u001cHÖ\u0001J\t\u0010\u001d\u001a\u00020\u0005HÖ\u0001R\u0011\u0010\t\u001a\u00020\u0007¢\u0006\b\n\u0000\u001a\u0004\b\u000b\u0010\fR\u0011\u0010\u0006\u001a\u00020\u0007¢\u0006\b\n\u0000\u001a\u0004\b\r\u0010\fR\u0011\u0010\b\u001a\u00020\u0007¢\u0006\b\n\u0000\u001a\u0004\b\u000e\u0010\fR\u0011\u0010\u0004\u001a\u00020\u0005¢\u0006\b\n\u0000\u001a\u0004\b\u000f\u0010\u0010R\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u0011\u0010\u0012¨\u0006\u001e"}, d2 = {"Lcom/bood/hook/PhysicalTrackerHook$PhysTrackResult;", "", "success", "", NotificationCompat.CATEGORY_MESSAGE, "", "lat", "", "lng", "finalDist", "(ZLjava/lang/String;DDD)V", "getFinalDist", "()D", "getLat", "getLng", "getMsg", "()Ljava/lang/String;", "getSuccess", "()Z", "component1", "component2", "component3", "component4", "component5", "copy", "equals", "other", "hashCode", "", "toString", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    /* loaded from: classes.dex */
    public static final /* data */ class PhysTrackResult {
        private final double finalDist;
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
        public final double getFinalDist() {
            return this.finalDist;
        }

        public final PhysTrackResult copy(boolean success, String msg, double lat, double lng, double finalDist) {
            Intrinsics.checkNotNullParameter(msg, "msg");
            return new PhysTrackResult(success, msg, lat, lng, finalDist);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof PhysTrackResult)) {
                return false;
            }
            PhysTrackResult physTrackResult = (PhysTrackResult) other;
            return this.success == physTrackResult.success && Intrinsics.areEqual(this.msg, physTrackResult.msg) && Double.compare(this.lat, physTrackResult.lat) == 0 && Double.compare(this.lng, physTrackResult.lng) == 0 && Double.compare(this.finalDist, physTrackResult.finalDist) == 0;
        }

        public int hashCode() {
            return (((((((Boolean.hashCode(this.success) * 31) + this.msg.hashCode()) * 31) + Double.hashCode(this.lat)) * 31) + Double.hashCode(this.lng)) * 31) + Double.hashCode(this.finalDist);
        }

        public String toString() {
            return "PhysTrackResult(success=" + this.success + ", msg=" + this.msg + ", lat=" + this.lat + ", lng=" + this.lng + ", finalDist=" + this.finalDist + ")";
        }

        public PhysTrackResult(boolean z, String msg, double d, double d2, double d3) {
            Intrinsics.checkNotNullParameter(msg, "msg");
            this.success = z;
            this.msg = msg;
            this.lat = d;
            this.lng = d2;
            this.finalDist = d3;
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

        public final double getFinalDist() {
            return this.finalDist;
        }
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass("com.blued.android.core.ui.TerminalActivity");
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.PhysicalTrackerHook$init$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "finish"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.PhysicalTrackerHook$init$2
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
                    z = PhysicalTrackerHook.isPhysMapOpened;
                    if (z) {
                        PhysicalTrackerHook physicalTrackerHook = PhysicalTrackerHook.INSTANCE;
                        PhysicalTrackerHook.isPhysMapOpened = false;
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
                        } catch (Throwable unused) {
                        }
                        try {
                            XposedHelpers.callMethod(XposedHelpers.callStaticMethod(XposedHelpers.findClass("com.jeremyliao.liveeventbus.LiveEventBus", classLoader), "get", new Object[]{"map_find_click"}), "post", new Object[]{false});
                        } catch (Throwable unused2) {
                        }
                        final String authToken = Config.INSTANCE.getAuthToken(activity);
                        if (authToken.length() > 0) {
                            d = PhysicalTrackerHook.backupLat;
                            if (d == 0.0d) {
                                return;
                            }
                            d2 = PhysicalTrackerHook.backupLng;
                            if (d2 == 0.0d) {
                                return;
                            }
                            ThreadsKt.thread$default(false, false, null, null, 0, new Function0<Unit>() { // from class: com.bood.hook.PhysicalTrackerHook$init$2.1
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
                                    } catch (Throwable unused3) {
                                    }
                                    PhysicalTrackerHook physicalTrackerHook2 = PhysicalTrackerHook.INSTANCE;
                                    String str = authToken;
                                    d5 = PhysicalTrackerHook.backupLat;
                                    d6 = PhysicalTrackerHook.backupLng;
                                    physicalTrackerHook2.updateServerLocation(str, d5, d6);
                                }
                            }, 31, null);
                            try {
                                Class findClassIfExists = XposedHelpers.findClassIfExists(Config.TargetClasses.USER_INFO, classLoader);
                                if (findClassIfExists != null) {
                                    Object callMethod = XposedHelpers.callMethod(XposedHelpers.callStaticMethod(findClassIfExists, "getInstance", new Object[0]), "getLoginUserInfo", new Object[0]);
                                    d3 = PhysicalTrackerHook.backupLat;
                                    XposedHelpers.setObjectField(callMethod, "lat", String.valueOf(d3));
                                    d4 = PhysicalTrackerHook.backupLng;
                                    XposedHelpers.setObjectField(callMethod, "lon", String.valueOf(d4));
                                }
                            } catch (Throwable unused3) {
                            }
                            PhysicalTrackerHook physicalTrackerHook2 = PhysicalTrackerHook.INSTANCE;
                            PhysicalTrackerHook.backupLat = 0.0d;
                            PhysicalTrackerHook physicalTrackerHook3 = PhysicalTrackerHook.INSTANCE;
                            PhysicalTrackerHook.backupLng = 0.0d;
                        }
                    }
                }
            });
        } catch (Throwable unused) {
        }
        try {
            Class<?> loadClass2 = lpparam.classLoader.loadClass(Config.TargetClasses.USER_INFO_FRAGMENT_NEW);
            Intrinsics.checkNotNull(loadClass2);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.PhysicalTrackerHook$init$3
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onResume"));
                }
            }), PhysicalTrackerHook$init$4.INSTANCE);
            HookUtilsKt.hookBefore(MethodUtilsKt.findMethod(loadClass2, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.PhysicalTrackerHook$init$5
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onPause"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.PhysicalTrackerHook$init$6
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
                    if (activity == null || (viewGroup = (ViewGroup) activity.findViewById(android.R.id.content)) == null || (findViewWithTag = viewGroup.findViewWithTag("PhysTrackBtn")) == null) {
                        return;
                    }
                    ViewParent parent = findViewWithTag.getParent();
                    ViewGroup viewGroup2 = parent instanceof ViewGroup ? (ViewGroup) parent : null;
                    if (viewGroup2 != null) {
                        viewGroup2.removeView(findViewWithTag);
                    }
                }
            });
        } catch (Throwable th) {
            XposedBridge.log("llhook: PhysicalTrackerHook 初始化失败: " + th.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void applyFloatingStyle(TextView button) {
        button.setPadding(50, 20, 50, 20);
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setColor(Color.parseColor("#E65100"));
        gradientDrawable.setCornerRadius(50.0f);
        gradientDrawable.setStroke(2, -1);
        button.setBackground(gradientDrawable);
        FrameLayout.LayoutParams layoutParams = new FrameLayout.LayoutParams(-2, -2);
        layoutParams.gravity = 8388661;
        layoutParams.topMargin = 400;
        layoutParams.setMarginEnd(40);
        button.setLayoutParams(layoutParams);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final boolean attachButtonLeftToFollow(Activity activity, Object fragmentInstance, TextView button) {
        int identifier;
        final ViewGroup viewGroup;
        Object obj;
        int identifier2;
        View findViewById;
        ViewGroup.MarginLayoutParams marginLayoutParams;
        GradientDrawable gradientDrawable;
        Drawable.ConstantState constantState;
        Drawable newDrawable;
        try {
            Object objectField = XposedHelpers.getObjectField(fragmentInstance, "b");
            ViewGroup viewGroup2 = objectField instanceof ViewGroup ? (ViewGroup) objectField : null;
            if (viewGroup2 == null || (identifier = activity.getResources().getIdentifier("fl_buttons", "id", activity.getPackageName())) == 0 || (viewGroup = (ViewGroup) viewGroup2.findViewById(identifier)) == null) {
                return false;
            }
            Iterator it = SequencesKt.mapNotNull(CollectionsKt.asSequence(RangesKt.until(0, viewGroup.getChildCount())), new Function1<Integer, ViewGroup>() { // from class: com.bood.hook.PhysicalTrackerHook$attachButtonLeftToFollow$rightActionRow$1
                /* JADX INFO: Access modifiers changed from: package-private */
                /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
                {
                    super(1);
                }

                public final ViewGroup invoke(int i) {
                    View childAt = viewGroup.getChildAt(i);
                    if (childAt instanceof ViewGroup) {
                        return (ViewGroup) childAt;
                    }
                    return null;
                }

                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ ViewGroup invoke(Integer num) {
                    return invoke(num.intValue());
                }
            }).iterator();
            while (true) {
                if (!it.hasNext()) {
                    obj = null;
                    break;
                }
                obj = it.next();
                ViewGroup viewGroup3 = (ViewGroup) obj;
                int identifier3 = activity.getResources().getIdentifier("stv_follow_button", "id", activity.getPackageName());
                if ((identifier3 == 0 || viewGroup3.findViewById(identifier3) == null) ? false : true) {
                    break;
                }
            }
            ViewGroup viewGroup4 = (ViewGroup) obj;
            if (viewGroup4 == null || (identifier2 = activity.getResources().getIdentifier("stv_follow_button", "id", activity.getPackageName())) == 0 || (findViewById = viewGroup4.findViewById(identifier2)) == null) {
                return false;
            }
            ViewGroup.LayoutParams layoutParams = findViewById.getLayoutParams();
            ViewGroup.MarginLayoutParams marginLayoutParams2 = layoutParams instanceof ViewGroup.MarginLayoutParams ? (ViewGroup.MarginLayoutParams) layoutParams : null;
            if (marginLayoutParams2 != null) {
                marginLayoutParams = new ViewGroup.MarginLayoutParams(marginLayoutParams2);
            } else {
                marginLayoutParams = new ViewGroup.MarginLayoutParams(-2, -2);
            }
            button.setLayoutParams(marginLayoutParams);
            Drawable background = findViewById.getBackground();
            if (background == null || (constantState = background.getConstantState()) == null || (newDrawable = constantState.newDrawable()) == null || (gradientDrawable = newDrawable.mutate()) == null) {
                GradientDrawable gradientDrawable2 = new GradientDrawable();
                gradientDrawable2.setColor(Color.parseColor("#66FFFFFF"));
                gradientDrawable2.setCornerRadius(32.0f);
                gradientDrawable = gradientDrawable2;
            }
            if (gradientDrawable instanceof GradientDrawable) {
                ((GradientDrawable) gradientDrawable).setStroke(1, Color.parseColor("#33FFB74D"));
            }
            gradientDrawable.setAlpha(245);
            button.setBackground(gradientDrawable);
            if (findViewById instanceof TextView) {
                button.setTextSize(0, ((TextView) findViewById).getTextSize());
                button.setPadding(((TextView) findViewById).getPaddingLeft(), ((TextView) findViewById).getPaddingTop(), ((TextView) findViewById).getPaddingRight(), ((TextView) findViewById).getPaddingBottom());
            } else {
                button.setPadding(24, 10, 24, 10);
            }
            int indexOfChild = viewGroup4.indexOfChild(findViewById);
            if (indexOfChild >= 0) {
                viewGroup4.addView(button, indexOfChild);
            } else {
                viewGroup4.addView(button, 0);
            }
            return true;
        } catch (Throwable unused) {
            return false;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Code restructure failed: missing block: B:18:0x0061, code lost:
    
        if ((r7.element == 0.0d) != false) goto L87;
     */
    /* JADX WARN: Code restructure failed: missing block: B:26:0x00a4, code lost:
    
        if ((r7.element == 0.0d) != false) goto L93;
     */
    /* JADX WARN: Code restructure failed: missing block: B:34:0x011f, code lost:
    
        if ((r7.element == 0.0d) != false) goto L81;
     */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final void startVisualTracking(final android.app.Activity r15, final java.lang.String r16) {
        /*
            Method dump skipped, instructions count: 332
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.PhysicalTrackerHook.startVisualTracking(android.app.Activity, java.lang.String):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final float zoomForDist(double distKm) {
        if (distKm >= 2000.0d) {
            return 3.0f;
        }
        if (distKm <= 0.01d) {
            return 18.0f;
        }
        return (float) RangesKt.coerceIn(18 - (Math.log(distKm) / Math.log(2.0d)), 3.0d, 18.0d);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void showActionMenu(final Activity activity, final String uid) {
        Activity activity2 = activity;
        DialogTheme.INSTANCE.style(new AlertDialog.Builder(activity2, (activity.getResources().getConfiguration().uiMode & 48) == 32 ? android.R.style.Theme.DeviceDefault.Dialog.Alert : android.R.style.Theme.DeviceDefault.Light.Dialog.Alert).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "物理追踪操作", "请选择对当前目标的操作")).setItems(new String[]{"查看定位结果", "空降官方地图", "复制坐标", "清除缓存"}, new DialogInterface.OnClickListener() { // from class: com.bood.hook.PhysicalTrackerHook$$ExternalSyntheticLambda0
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i) {
                PhysicalTrackerHook.showActionMenu$lambda$4(uid, activity, dialogInterface, i);
            }
        }).setNegativeButton("关闭", (DialogInterface.OnClickListener) null).show());
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showActionMenu$lambda$4(String str, Activity activity, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        if (i == 0) {
            if (str != null) {
                PhysTrackResult physTrackResult = physTrackCache.get(str);
                if (physTrackResult != null) {
                    INSTANCE.showResult(activity, physTrackResult.getSuccess(), physTrackResult.getMsg(), physTrackResult.getLat(), physTrackResult.getLng());
                    return;
                } else {
                    Toast.makeText(activity, "正在解算中...", 0).show();
                    return;
                }
            }
            return;
        }
        if (i == 1) {
            if (str != null) {
                PhysTrackResult physTrackResult2 = physTrackCache.get(str);
                if (physTrackResult2 != null && physTrackResult2.getSuccess()) {
                    INSTANCE.jumpToOfficialMap(activity, physTrackResult2.getLat(), physTrackResult2.getLng());
                    return;
                } else {
                    Toast.makeText(activity, "请等待定位完成", 0).show();
                    return;
                }
            }
            return;
        }
        if (i != 2) {
            if (i != 3) {
                return;
            }
            physTrackCache.clear();
            Toast.makeText(activity, "缓存已清除", 0).show();
            return;
        }
        if (str != null) {
            PhysTrackResult physTrackResult3 = physTrackCache.get(str);
            if (physTrackResult3 != null && physTrackResult3.getSuccess()) {
                Object systemService = activity.getSystemService("clipboard");
                Intrinsics.checkNotNull(systemService, "null cannot be cast to non-null type android.content.ClipboardManager");
                ((ClipboardManager) systemService).setPrimaryClip(ClipData.newPlainText("PhysTrack", physTrackResult3.getLat() + ", " + physTrackResult3.getLng()));
                Toast.makeText(activity, "坐标已复制", 0).show();
                return;
            }
            Toast.makeText(activity, "尚无有效坐标", 0).show();
        }
    }

    private final void jumpToOfficialMap(Activity activity, double targetLat, double targetLng) {
        String obj;
        Double doubleOrNull;
        String obj2;
        Double doubleOrNull2;
        try {
            Class findClassIfExists = XposedHelpers.findClassIfExists(Config.TargetClasses.USER_INFO, activity.getClassLoader());
            if (findClassIfExists != null) {
                Object callMethod = XposedHelpers.callMethod(XposedHelpers.callStaticMethod(findClassIfExists, "getInstance", new Object[0]), "getLoginUserInfo", new Object[0]);
                Object objectField = XposedHelpers.getObjectField(callMethod, "lat");
                double d = 0.0d;
                backupLat = (objectField == null || (obj2 = objectField.toString()) == null || (doubleOrNull2 = StringsKt.toDoubleOrNull(obj2)) == null) ? 0.0d : doubleOrNull2.doubleValue();
                Object objectField2 = XposedHelpers.getObjectField(callMethod, "lon");
                if (objectField2 != null && (obj = objectField2.toString()) != null && (doubleOrNull = StringsKt.toDoubleOrNull(obj)) != null) {
                    d = doubleOrNull.doubleValue();
                }
                backupLng = d;
            }
        } catch (Throwable unused) {
        }
        try {
            ThreadsKt.thread$default(false, false, null, null, 0, new PhysicalTrackerHook$jumpToOfficialMap$1(activity, targetLat, targetLng), 31, null);
        } catch (Throwable th) {
            Toast.makeText(activity, "空降失败: " + th.getMessage(), 0).show();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void updateServerLocation(String token, double lat, double lng) {
        try {
            URLConnection openConnection = new URL("https://argo.blued.cn/users?sort_by=nearby&latitude=" + lat + "&longitude=" + lng + "&limit=1&llhook_ignore=1").openConnection();
            Intrinsics.checkNotNull(openConnection, "null cannot be cast to non-null type java.net.HttpURLConnection");
            HttpURLConnection httpURLConnection = (HttpURLConnection) openConnection;
            httpURLConnection.setRequestMethod("GET");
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
        } catch (Throwable unused) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Removed duplicated region for block: B:21:0x00fe A[Catch: all -> 0x0152, TryCatch #0 {all -> 0x0152, blocks: (B:3:0x001d, B:6:0x0064, B:8:0x007a, B:9:0x0083, B:11:0x0092, B:13:0x0098, B:15:0x00a5, B:19:0x00b7, B:21:0x00fe, B:23:0x0114, B:24:0x011f, B:26:0x012e, B:28:0x0135, B:33:0x013c, B:36:0x0148, B:43:0x0117, B:45:0x007d), top: B:2:0x001d }] */
    /* JADX WARN: Removed duplicated region for block: B:44:0x0152 A[ORIG_RETURN, RETURN] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final double fetchDynamicDistance(java.lang.String r21, java.lang.String r22, double r23, double r25) {
        /*
            Method dump skipped, instructions count: 341
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.PhysicalTrackerHook.fetchDynamicDistance(java.lang.String, java.lang.String, double, double):double");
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
    public final void showResult(final Activity activity, final boolean success, final String msg, final double lat, final double lng) {
        mainHandler.post(new Runnable() { // from class: com.bood.hook.PhysicalTrackerHook$$ExternalSyntheticLambda3
            @Override // java.lang.Runnable
            public final void run() {
                PhysicalTrackerHook.showResult$lambda$9(activity, success, msg, lat, lng);
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showResult$lambda$9(final Activity activity, boolean z, String msg, final double d, final double d2) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(msg, "$msg");
        Activity activity2 = activity;
        AlertDialog.Builder message = new AlertDialog.Builder(activity2, (activity.getResources().getConfiguration().uiMode & 48) == 32 ? android.R.style.Theme.DeviceDefault.Dialog.Alert : android.R.style.Theme.DeviceDefault.Light.Dialog.Alert).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, z ? "物理追踪锁定" : "物理追踪失败", z ? "已计算到目标真实坐标" : "暂未捕获目标坐标")).setMessage(msg);
        if (z) {
            message.setPositiveButton("前往地图查看", new DialogInterface.OnClickListener() { // from class: com.bood.hook.PhysicalTrackerHook$$ExternalSyntheticLambda1
                @Override // android.content.DialogInterface.OnClickListener
                public final void onClick(DialogInterface dialogInterface, int i) {
                    PhysicalTrackerHook.showResult$lambda$9$lambda$7(activity, d, d2, dialogInterface, i);
                }
            });
            message.setNeutralButton("复制坐标", new DialogInterface.OnClickListener() { // from class: com.bood.hook.PhysicalTrackerHook$$ExternalSyntheticLambda2
                @Override // android.content.DialogInterface.OnClickListener
                public final void onClick(DialogInterface dialogInterface, int i) {
                    PhysicalTrackerHook.showResult$lambda$9$lambda$8(activity, d, d2, dialogInterface, i);
                }
            });
        }
        DialogTheme.INSTANCE.style(message.setNegativeButton("关闭", (DialogInterface.OnClickListener) null).show());
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showResult$lambda$9$lambda$7(Activity activity, double d, double d2, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        try {
            PhysicalTrackerOverlay.INSTANCE.showMap(activity, d, d2);
        } catch (Exception unused) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showResult$lambda$9$lambda$8(Activity activity, double d, double d2, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Object systemService = activity.getSystemService("clipboard");
        Intrinsics.checkNotNull(systemService, "null cannot be cast to non-null type android.content.ClipboardManager");
        ((ClipboardManager) systemService).setPrimaryClip(ClipData.newPlainText("PhysTrack", d + ", " + d2));
        Toast.makeText(activity, "坐标已复制", 0).show();
    }
}
