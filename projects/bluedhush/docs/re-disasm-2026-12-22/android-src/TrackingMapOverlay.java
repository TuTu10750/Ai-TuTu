package com.bood.hook;

import android.app.Activity;
import android.content.Context;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.util.TypedValue;
import android.view.KeyEvent;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import de.robv.android.xposed.XposedHelpers;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.jvm.functions.Function0;
import kotlin.jvm.functions.Function3;
import kotlin.jvm.internal.Intrinsics;
import kotlin.jvm.internal.Ref;

/* compiled from: TrackingMapOverlay.kt */
@Metadata(d1 = {"\u0000:\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\b\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0007\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0006\n\u0002\b\u0002\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0018\u0010\u0005\u001a\u00020\u00062\u0006\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0002J\u000e\u0010\u000b\u001a\u00020\f2\u0006\u0010\r\u001a\u00020\u000eJ\"\u0010\u000f\u001a\u00020\f2\u0006\u0010\r\u001a\u00020\u000e2\b\b\u0002\u0010\u0010\u001a\u00020\u00112\b\b\u0002\u0010\u0012\u001a\u00020\u0011R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006\u0013"}, d2 = {"Lcom/bood/hook/TrackingMapOverlay;", "", "()V", "mainHandler", "Landroid/os/Handler;", "dp2px", "", "context", "Landroid/content/Context;", "dp", "", "hideTrackingMap", "", "activity", "Landroid/app/Activity;", "showTrackingMap", "initialLat", "", "initialLng", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: classes.dex */
public final class TrackingMapOverlay {
    public static final TrackingMapOverlay INSTANCE = new TrackingMapOverlay();
    private static final Handler mainHandler = new Handler(Looper.getMainLooper());

    private TrackingMapOverlay() {
    }

    /* JADX WARN: Type inference failed for: r0v12, types: [T, java.lang.Object] */
    /* JADX WARN: Type inference failed for: r5v2, types: [com.bood.hook.TrackingMapOverlay$showTrackingMap$mapContainer$1] */
    public final void showTrackingMap(final Activity activity, double initialLat, double initialLng) {
        final ViewGroup viewGroup;
        double customLat;
        View view;
        Intrinsics.checkNotNullParameter(activity, "activity");
        final ClassLoader hostClassLoader = FloatingUI.INSTANCE.getHostClassLoader();
        if (hostClassLoader == null || (viewGroup = (ViewGroup) activity.findViewById(android.R.id.content)) == null) {
            return;
        }
        View findViewWithTag = viewGroup.findViewWithTag("llhook_tracking_map");
        if (findViewWithTag != null) {
            viewGroup.removeView(findViewWithTag);
        }
        final Ref.ObjectRef objectRef = new Ref.ObjectRef();
        final Ref.ObjectRef objectRef2 = new Ref.ObjectRef();
        final Function0<Unit> function0 = new Function0<Unit>() { // from class: com.bood.hook.TrackingMapOverlay$showTrackingMap$closeMapOverlay$1
            /* JADX INFO: Access modifiers changed from: package-private */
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
                try {
                    View findViewWithTag2 = viewGroup.findViewWithTag("llhook_tracking_map");
                    if (findViewWithTag2 != null) {
                        if (objectRef.element != null) {
                            try {
                                XposedHelpers.callMethod(objectRef.element, "onPause", new Object[0]);
                            } catch (Throwable unused) {
                            }
                            try {
                                XposedHelpers.callMethod(objectRef.element, "onDestroy", new Object[0]);
                            } catch (Throwable unused2) {
                            }
                        }
                        viewGroup.removeView(findViewWithTag2);
                    }
                } catch (Throwable unused3) {
                }
            }
        };
        ?? r5 = new FrameLayout(activity, function0) { // from class: com.bood.hook.TrackingMapOverlay$showTrackingMap$mapContainer$1
            final /* synthetic */ Function0<Unit> $closeMapOverlay;

            /* JADX INFO: Access modifiers changed from: package-private */
            /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
            {
                super(activity);
                this.$closeMapOverlay = function0;
            }

            @Override // android.view.ViewGroup, android.view.View
            public boolean dispatchKeyEvent(KeyEvent event) {
                Intrinsics.checkNotNullParameter(event, "event");
                if (event.getKeyCode() == 4 && event.getAction() == 1) {
                    this.$closeMapOverlay.invoke();
                    return true;
                }
                return super.dispatchKeyEvent(event);
            }
        };
        r5.setBackgroundColor(-1);
        FrameLayout.LayoutParams layoutParams = new FrameLayout.LayoutParams(-1, (int) (r5.getResources().getDisplayMetrics().heightPixels * 0.55d));
        layoutParams.gravity = 80;
        r5.setLayoutParams(layoutParams);
        r5.setClickable(true);
        r5.setFocusable(true);
        r5.setFocusableInTouchMode(true);
        r5.setTag("llhook_tracking_map");
        r5.setTranslationZ(999.0f);
        try {
            Class<?> loadClass = hostClassLoader.loadClass("com.amap.api.maps.MapsInitializer");
            XposedHelpers.callStaticMethod(loadClass, "updatePrivacyShow", new Object[]{activity, true, true});
            XposedHelpers.callStaticMethod(loadClass, "updatePrivacyAgree", new Object[]{activity, true});
        } catch (Throwable unused) {
        }
        if (initialLat == 0.0d) {
            try {
                customLat = Config.INSTANCE.getCustomLat(activity);
            } catch (Throwable th) {
                Toast.makeText(activity, "高德地图加载失败：" + th.getMessage(), 1).show();
            }
        } else {
            customLat = initialLat;
        }
        double customLng = !((initialLng > 0.0d ? 1 : (initialLng == 0.0d ? 0 : -1)) == 0) ? initialLng : Config.INSTANCE.getCustomLng(activity);
        Class<?> loadClass2 = hostClassLoader.loadClass("com.amap.api.maps.MapView");
        try {
            Object newInstance = XposedHelpers.newInstance(hostClassLoader.loadClass("com.amap.api.maps.AMapOptions"), new Object[0]);
            if (!(customLat == 0.0d)) {
                if (!(customLng == 0.0d)) {
                    XposedHelpers.callMethod(newInstance, "camera", new Object[]{XposedHelpers.newInstance(hostClassLoader.loadClass("com.amap.api.maps.model.CameraPosition"), new Object[]{XposedHelpers.newInstance(hostClassLoader.loadClass("com.amap.api.maps.model.LatLng"), new Object[]{Double.valueOf(customLat), Double.valueOf(customLng)}), Float.valueOf(16.0f), Float.valueOf(0.0f), Float.valueOf(0.0f)})});
                }
            }
            Object newInstance2 = XposedHelpers.newInstance(loadClass2, new Object[]{activity, newInstance});
            Intrinsics.checkNotNull(newInstance2, "null cannot be cast to non-null type android.view.View");
            view = (View) newInstance2;
        } catch (Throwable unused2) {
            Object newInstance3 = XposedHelpers.newInstance(loadClass2, new Object[]{activity});
            Intrinsics.checkNotNull(newInstance3, "null cannot be cast to non-null type android.view.View");
            view = (View) newInstance3;
        }
        try {
            XposedHelpers.callMethod(view, "onCreate", new Object[]{new Bundle()});
        } catch (Throwable unused3) {
        }
        try {
            XposedHelpers.callMethod(view, "onResume", new Object[0]);
        } catch (Throwable unused4) {
        }
        r5.addView(view, new FrameLayout.LayoutParams(-1, -1));
        objectRef2.element = XposedHelpers.callMethod(view, "getMap", new Object[0]);
        Button button = new Button(activity);
        button.setText("⏹️ 停止");
        button.setTextSize(14.0f);
        button.setTextColor(-1);
        button.setPadding(20, 10, 20, 10);
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setColor(Color.parseColor("#F44336"));
        gradientDrawable.setCornerRadius(20.0f);
        button.setBackground(gradientDrawable);
        FrameLayout.LayoutParams layoutParams2 = new FrameLayout.LayoutParams(-2, -2);
        layoutParams2.gravity = 8388661;
        layoutParams2.topMargin = 50;
        layoutParams2.setMarginEnd(20);
        button.setLayoutParams(layoutParams2);
        button.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.TrackingMapOverlay$$ExternalSyntheticLambda1
            @Override // android.view.View.OnClickListener
            public final void onClick(View view2) {
                TrackingMapOverlay.showTrackingMap$lambda$6$lambda$5(activity, view2);
            }
        });
        r5.addView(button);
        Function3<Double, Double, Float, Object> function3 = new Function3<Double, Double, Float, Object>() { // from class: com.bood.hook.TrackingMapOverlay$showTrackingMap$moveCameraTo$1
            /* JADX INFO: Access modifiers changed from: package-private */
            /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
            {
                super(3);
            }

            @Override // kotlin.jvm.functions.Function3
            public /* bridge */ /* synthetic */ Object invoke(Double d, Double d2, Float f) {
                return invoke(d.doubleValue(), d2.doubleValue(), f.floatValue());
            }

            public final Object invoke(double d, double d2, float f) {
                try {
                    return XposedHelpers.callMethod(objectRef2.element, "moveCamera", new Object[]{XposedHelpers.callStaticMethod(hostClassLoader.loadClass("com.amap.api.maps.CameraUpdateFactory"), "newLatLngZoom", new Object[]{XposedHelpers.newInstance(hostClassLoader.loadClass("com.amap.api.maps.model.LatLng"), new Object[]{Double.valueOf(d), Double.valueOf(d2)}), Float.valueOf(f)})});
                } catch (Throwable th2) {
                    th2.printStackTrace();
                    return Unit.INSTANCE;
                }
            }
        };
        if (!(customLat == 0.0d)) {
            if (!(customLng == 0.0d)) {
                function3.invoke(Double.valueOf(customLat), Double.valueOf(customLng), Float.valueOf(16.0f));
            }
        }
        viewGroup.addView((View) r5);
        r5.requestFocus();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showTrackingMap$lambda$6$lambda$5(Activity activity, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Toast.makeText(activity, "定位已停止", 0).show();
    }

    public final void hideTrackingMap(final Activity activity) {
        Intrinsics.checkNotNullParameter(activity, "activity");
        mainHandler.post(new Runnable() { // from class: com.bood.hook.TrackingMapOverlay$$ExternalSyntheticLambda0
            @Override // java.lang.Runnable
            public final void run() {
                TrackingMapOverlay.hideTrackingMap$lambda$8(activity);
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void hideTrackingMap$lambda$8(Activity activity) {
        View findViewWithTag;
        Intrinsics.checkNotNullParameter(activity, "$activity");
        try {
            ViewGroup viewGroup = (ViewGroup) activity.findViewById(android.R.id.content);
            if (viewGroup == null || (findViewWithTag = viewGroup.findViewWithTag("llhook_tracking_map")) == null) {
                return;
            }
            viewGroup.removeView(findViewWithTag);
        } catch (Throwable unused) {
        }
    }

    private final int dp2px(Context context, float dp) {
        return (int) TypedValue.applyDimension(1, dp, context.getResources().getDisplayMetrics());
    }
}
