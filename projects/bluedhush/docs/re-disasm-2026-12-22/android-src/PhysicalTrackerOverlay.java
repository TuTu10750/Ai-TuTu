package com.bood.hook;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.os.Handler;
import android.os.Looper;
import android.util.TypedValue;
import android.view.View;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.core.internal.view.SupportMenu;
import de.robv.android.xposed.XposedHelpers;
import kotlin.Metadata;
import kotlin.jvm.functions.Function0;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.functions.Function3;
import kotlin.jvm.functions.Function4;
import kotlin.jvm.functions.Function5;
import kotlin.jvm.internal.Intrinsics;
import kotlin.ranges.RangesKt;
import kotlin.text.CharsKt;
import kotlin.text.StringsKt;

/* compiled from: PhysicalTrackerOverlay.kt */
@Metadata(d1 = {"\u0000N\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0007\n\u0000\n\u0002\u0010\u0006\n\u0000\n\u0002\u0010\b\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0010\u000e\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0005\bÆ\u0002\u0018\u00002\u00020\u0001:\u0001\u001eB\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010\u0005\u001a\u00020\u00062\u0006\u0010\u0007\u001a\u00020\bH\u0002J\u0018\u0010\t\u001a\u00020\n2\u0006\u0010\u000b\u001a\u00020\f2\u0006\u0010\r\u001a\u00020\u0006H\u0002J\u0010\u0010\u000e\u001a\u00020\n2\u0006\u0010\u000f\u001a\u00020\u0010H\u0002J\u0010\u0010\u0011\u001a\u00020\n2\u0006\u0010\u000f\u001a\u00020\u0010H\u0002J2\u0010\u0012\u001a\u00020\u00132\u0006\u0010\u0014\u001a\u00020\u00152\u0006\u0010\u0016\u001a\u00020\b2\u0006\u0010\u0017\u001a\u00020\b2\u0012\u0010\u0018\u001a\u000e\u0012\u0004\u0012\u00020\u001a\u0012\u0004\u0012\u00020\u00130\u0019J\u001e\u0010\u001b\u001a\u00020\u00132\u0006\u0010\u0014\u001a\u00020\u00152\u0006\u0010\u001c\u001a\u00020\b2\u0006\u0010\u001d\u001a\u00020\bR\u000e\u0010\u0003\u001a\u00020\u0004X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006\u001f"}, d2 = {"Lcom/bood/hook/PhysicalTrackerOverlay;", "", "()V", "mainHandler", "Landroid/os/Handler;", "calculateZoomLevel", "", "distanceKm", "", "dp2px", "", "context", "Landroid/content/Context;", "dp", "parseColor", "colorStr", "", "parseColorStatic", "showLiveTracking", "", "activity", "Landroid/app/Activity;", "startLat", "startLng", "onMapReady", "Lkotlin/Function1;", "Lcom/bood/hook/PhysicalTrackerOverlay$MapOps;", "showMap", "lat", "lng", "MapOps", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: classes.dex */
public final class PhysicalTrackerOverlay {
    public static final PhysicalTrackerOverlay INSTANCE = new PhysicalTrackerOverlay();
    private static final Handler mainHandler = new Handler(Looper.getMainLooper());

    private PhysicalTrackerOverlay() {
    }

    private final float calculateZoomLevel(double distanceKm) {
        if (distanceKm >= 2000.0d) {
            return 3.0f;
        }
        if (distanceKm <= 0.01d) {
            return 18.0f;
        }
        return (float) RangesKt.coerceIn(18 - (Math.log(distanceKm) / Math.log(2.0d)), 3.0d, 18.0d);
    }

    /* JADX WARN: Can't wrap try/catch for region: R(19:8|(1:10)|11|(2:12|13)|14|(2:15|16)|17|18|(12:61|(1:(1:(10:67|22|23|(6:(3:48|49|50)|26|(11:31|32|33|34|35|36|37|39|40|29|30)|28|29|30)(3:55|56|57)|51|26|(0)|28|29|30)))|64|22|23|(0)(0)|51|26|(0)|28|29|30)|21|22|23|(0)(0)|51|26|(0)|28|29|30) */
    /* JADX WARN: Code restructure failed: missing block: B:60:0x010a, code lost:
    
        r16 = "MapView";
     */
    /* JADX WARN: Multi-variable type inference failed */
    /* JADX WARN: Removed duplicated region for block: B:25:0x00bb  */
    /* JADX WARN: Removed duplicated region for block: B:31:0x012e A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:55:0x010d A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /* JADX WARN: Type inference failed for: r11v0, types: [com.bood.hook.PhysicalTrackerOverlay$showLiveTracking$mapContainer$1] */
    /* JADX WARN: Type inference failed for: r1v6, types: [T, android.view.View] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final void showLiveTracking(final android.app.Activity r22, final double r23, final double r25, final kotlin.jvm.functions.Function1<? super com.bood.hook.PhysicalTrackerOverlay.MapOps, kotlin.Unit> r27) {
        /*
            Method dump skipped, instructions count: 706
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.PhysicalTrackerOverlay.showLiveTracking(android.app.Activity, double, double, kotlin.jvm.functions.Function1):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showLiveTracking$lambda$9$lambda$8(Function0 closeOverlay, View view) {
        Intrinsics.checkNotNullParameter(closeOverlay, "$closeOverlay");
        closeOverlay.invoke();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showLiveTracking$lambda$10(MapOps mapOps, double d, double d2, Function1 onMapReady) {
        Intrinsics.checkNotNullParameter(mapOps, "$mapOps");
        Intrinsics.checkNotNullParameter(onMapReady, "$onMapReady");
        MapOps.moveCamera$default(mapOps, d, d2, INSTANCE.calculateZoomLevel(50.0d), false, 8, null);
        onMapReady.invoke(mapOps);
    }

    /* compiled from: PhysicalTrackerOverlay.kt */
    @Metadata(d1 = {"\u00004\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0010\u0006\n\u0002\b\t\n\u0002\u0010\u0007\n\u0000\n\u0002\u0010\u000b\n\u0000\u0018\u00002\u00020\u0001B\u001f\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\b\u0010\u0004\u001a\u0004\u0018\u00010\u0001\u0012\u0006\u0010\u0005\u001a\u00020\u0006¢\u0006\u0002\u0010\u0007J.\u0010\b\u001a\u00020\t2\u0006\u0010\n\u001a\u00020\u000b2\u0006\u0010\f\u001a\u00020\u000b2\u0006\u0010\r\u001a\u00020\u000b2\u0006\u0010\u000e\u001a\u00020\u00062\u0006\u0010\u000f\u001a\u00020\u0006J\u001e\u0010\u0010\u001a\u00020\t2\u0006\u0010\n\u001a\u00020\u000b2\u0006\u0010\f\u001a\u00020\u000b2\u0006\u0010\u0011\u001a\u00020\u0006J\u0006\u0010\u0012\u001a\u00020\tJ(\u0010\u0013\u001a\u00020\t2\u0006\u0010\n\u001a\u00020\u000b2\u0006\u0010\f\u001a\u00020\u000b2\u0006\u0010\u0014\u001a\u00020\u00152\b\b\u0002\u0010\u0016\u001a\u00020\u0017R\u000e\u0010\u0002\u001a\u00020\u0003X\u0082\u0004¢\u0006\u0002\n\u0000R\u0010\u0010\u0004\u001a\u0004\u0018\u00010\u0001X\u0082\u0004¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0006X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006\u0018"}, d2 = {"Lcom/bood/hook/PhysicalTrackerOverlay$MapOps;", "", "classLoader", "Ljava/lang/ClassLoader;", "mapInstance", "pkgPrefix", "", "(Ljava/lang/ClassLoader;Ljava/lang/Object;Ljava/lang/String;)V", "addCircle", "", "lat", "", "lng", "radiusMeters", "strokeColor", "fillColor", "addMarker", "title", "clearOverlays", "moveCamera", "zoom", "", "animate", "", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    /* loaded from: classes.dex */
    public static final class MapOps {
        private final ClassLoader classLoader;
        private final Object mapInstance;
        private final String pkgPrefix;

        public MapOps(ClassLoader classLoader, Object obj, String pkgPrefix) {
            Intrinsics.checkNotNullParameter(classLoader, "classLoader");
            Intrinsics.checkNotNullParameter(pkgPrefix, "pkgPrefix");
            this.classLoader = classLoader;
            this.mapInstance = obj;
            this.pkgPrefix = pkgPrefix;
        }

        public final void addMarker(double lat, double lng, String title) {
            Intrinsics.checkNotNullParameter(title, "title");
            if (this.mapInstance != null) {
                if (!(this.pkgPrefix.length() == 0)) {
                    try {
                        Object newInstance = XposedHelpers.newInstance(this.classLoader.loadClass(this.pkgPrefix + ".model.LatLng"), new Object[]{Double.valueOf(lat), Double.valueOf(lng)});
                        Object newInstance2 = XposedHelpers.newInstance(this.classLoader.loadClass(this.pkgPrefix + ".model.MarkerOptions"), new Object[0]);
                        XposedHelpers.callMethod(newInstance2, "position", new Object[]{newInstance});
                        XposedHelpers.callMethod(newInstance2, "title", new Object[]{title});
                        XposedHelpers.callMethod(this.mapInstance, "addMarker", new Object[]{newInstance2});
                    } catch (Throwable unused) {
                    }
                }
            }
        }

        public final void addCircle(double lat, double lng, double radiusMeters, String strokeColor, String fillColor) {
            Intrinsics.checkNotNullParameter(strokeColor, "strokeColor");
            Intrinsics.checkNotNullParameter(fillColor, "fillColor");
            if (this.mapInstance != null) {
                if (!(this.pkgPrefix.length() == 0)) {
                    try {
                        Object newInstance = XposedHelpers.newInstance(this.classLoader.loadClass(this.pkgPrefix + ".model.LatLng"), new Object[]{Double.valueOf(lat), Double.valueOf(lng)});
                        Object newInstance2 = XposedHelpers.newInstance(this.classLoader.loadClass(this.pkgPrefix + ".model.CircleOptions"), new Object[0]);
                        XposedHelpers.callMethod(newInstance2, "center", new Object[]{newInstance});
                        XposedHelpers.callMethod(newInstance2, "radius", new Object[]{Double.valueOf(radiusMeters)});
                        XposedHelpers.callMethod(newInstance2, "strokeColor", new Object[]{Integer.valueOf(PhysicalTrackerOverlay.INSTANCE.parseColorStatic(strokeColor))});
                        XposedHelpers.callMethod(newInstance2, "fillColor", new Object[]{Integer.valueOf(PhysicalTrackerOverlay.INSTANCE.parseColorStatic(fillColor))});
                        XposedHelpers.callMethod(newInstance2, "strokeWidth", new Object[]{Float.valueOf(2.0f)});
                        XposedHelpers.callMethod(this.mapInstance, "addCircle", new Object[]{newInstance2});
                    } catch (Throwable unused) {
                    }
                }
            }
        }

        public static /* synthetic */ void moveCamera$default(MapOps mapOps, double d, double d2, float f, boolean z, int i, Object obj) {
            if ((i & 8) != 0) {
                z = true;
            }
            mapOps.moveCamera(d, d2, f, z);
        }

        public final void moveCamera(double lat, double lng, float zoom, boolean animate) {
            if (this.mapInstance != null) {
                if (!(this.pkgPrefix.length() == 0)) {
                    try {
                        Object callStaticMethod = XposedHelpers.callStaticMethod(this.classLoader.loadClass(this.pkgPrefix + ".CameraUpdateFactory"), "newLatLngZoom", new Object[]{XposedHelpers.newInstance(this.classLoader.loadClass(this.pkgPrefix + ".model.LatLng"), new Object[]{Double.valueOf(lat), Double.valueOf(lng)}), Float.valueOf(zoom)});
                        if (animate) {
                            try {
                                XposedHelpers.callMethod(this.mapInstance, "animateCamera", new Object[]{callStaticMethod});
                            } catch (Throwable unused) {
                                XposedHelpers.callMethod(this.mapInstance, "moveCamera", new Object[]{callStaticMethod});
                            }
                        } else {
                            XposedHelpers.callMethod(this.mapInstance, "moveCamera", new Object[]{callStaticMethod});
                        }
                    } catch (Throwable unused2) {
                    }
                }
            }
        }

        public final void clearOverlays() {
            Object obj = this.mapInstance;
            if (obj == null) {
                return;
            }
            try {
                XposedHelpers.callMethod(obj, "clear", new Object[0]);
            } catch (Throwable unused) {
            }
        }
    }

    /* JADX WARN: Can't wrap try/catch for region: R(16:8|(1:10)|11|(3:12|13|14)|(3:15|16|17)|18|(1:19)|(10:55|(1:(1:61)(1:(1:63)(8:64|24|25|(4:(3:42|43|44)|(6:29|30|31|33|34|35)|40|41)(3:49|50|51)|45|(0)|40|41)))(1:58)|59|24|25|(0)(0)|45|(0)|40|41)(1:22)|23|24|25|(0)(0)|45|(0)|40|41) */
    /* JADX WARN: Code restructure failed: missing block: B:54:0x0121, code lost:
    
        r5 = "MapView";
     */
    /* JADX WARN: Multi-variable type inference failed */
    /* JADX WARN: Removed duplicated region for block: B:27:0x00c0  */
    /* JADX WARN: Removed duplicated region for block: B:29:0x0164 A[Catch: all -> 0x01e2, TRY_ENTER, TRY_LEAVE, TryCatch #2 {all -> 0x01e2, blocks: (B:22:0x009f, B:29:0x0164, B:35:0x01ae, B:58:0x00a9, B:61:0x00ae, B:63:0x00b3), top: B:19:0x009b }] */
    /* JADX WARN: Removed duplicated region for block: B:49:0x0123 A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /* JADX WARN: Type inference failed for: r13v0, types: [com.bood.hook.PhysicalTrackerOverlay$showMap$mapContainer$1] */
    /* JADX WARN: Type inference failed for: r1v59, types: [T, android.view.View] */
    /* JADX WARN: Type inference failed for: r1v63, types: [T, java.lang.Object] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final void showMap(final android.app.Activity r20, final double r21, final double r23) {
        /*
            Method dump skipped, instructions count: 1066
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.PhysicalTrackerOverlay.showMap(android.app.Activity, double, double):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$13(Function3 moveCameraTo, double d, double d2, Function4 addMarker, Function5 addCircle, Activity activity) {
        Intrinsics.checkNotNullParameter(moveCameraTo, "$moveCameraTo");
        Intrinsics.checkNotNullParameter(addMarker, "$addMarker");
        Intrinsics.checkNotNullParameter(addCircle, "$addCircle");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        moveCameraTo.invoke(Double.valueOf(d), Double.valueOf(d2), Float.valueOf(16.0f));
        addMarker.invoke(Double.valueOf(d), Double.valueOf(d2), "物理追踪目标", Integer.valueOf(SupportMenu.CATEGORY_MASK));
        addCircle.invoke(Double.valueOf(d), Double.valueOf(d2), Double.valueOf(100.0d), "#FF6D00", "#1AFF6D00");
        Toast.makeText(activity, "物理追踪目标已锁定", 0).show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$27$lambda$26(Activity activity, double d, double d2, Function0 closeOverlay, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(closeOverlay, "$closeOverlay");
        Activity activity2 = activity;
        Config.INSTANCE.setFeatureEnabled("switch_virtual_location", true, activity2);
        Config.INSTANCE.setCustomLocation(d, d2, activity2);
        activity.getSharedPreferences("llhook_blued_local_v2", 0).edit().putString("custom_lat", String.valueOf(d)).putString("custom_lng", String.valueOf(d2)).putLong("master_timestamp", System.currentTimeMillis()).apply();
        MapHelper.INSTANCE.pushOfflineLocation(activity2, d, d2);
        Intent intent = new Intent("com.bood.hook.MAIN_SYNC_PUSH");
        intent.putExtra("key", "custom_lat");
        intent.putExtra("value", String.valueOf(d));
        activity.sendBroadcast(intent);
        Intent intent2 = new Intent("com.bood.hook.MAIN_SYNC_PUSH");
        intent2.putExtra("key", "custom_lng");
        intent2.putExtra("value", String.valueOf(d2));
        activity.sendBroadcast(intent2);
        Toast.makeText(activity2, "已定位到物理追踪目标！", 1).show();
        closeOverlay.invoke();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$31$lambda$30(Function0 closeOverlay, View view) {
        Intrinsics.checkNotNullParameter(closeOverlay, "$closeOverlay");
        closeOverlay.invoke();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final int parseColorStatic(String colorStr) {
        if (!StringsKt.startsWith$default(colorStr, "#", false, 2, (Object) null)) {
            colorStr = "#" + colorStr;
        }
        if (colorStr.length() == 4) {
            colorStr = "#" + colorStr.charAt(1) + colorStr.charAt(1) + colorStr.charAt(2) + colorStr.charAt(2) + colorStr.charAt(3) + colorStr.charAt(3);
        } else if (colorStr.length() == 7) {
            String substring = colorStr.substring(1);
            Intrinsics.checkNotNullExpressionValue(substring, "substring(...)");
            colorStr = "#FF" + substring;
        }
        String substring2 = colorStr.substring(1);
        Intrinsics.checkNotNullExpressionValue(substring2, "substring(...)");
        return (int) Long.parseLong(substring2, CharsKt.checkRadix(16));
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final int parseColor(String colorStr) {
        return parseColorStatic(colorStr);
    }

    private final int dp2px(Context context, float dp) {
        return (int) TypedValue.applyDimension(1, dp, context.getResources().getDisplayMetrics());
    }
}
