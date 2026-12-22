package com.bood.hook;

import android.util.Log;
import androidx.constraintlayout.core.motion.utils.TypedValues;
import androidx.constraintlayout.widget.ConstraintLayout;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import kotlin.Metadata;
import kotlin.Pair;
import kotlin.TuplesKt;
import kotlin.collections.CollectionsKt;
import kotlin.jvm.internal.Intrinsics;
import kotlin.jvm.internal.StringCompanionObject;

/* compiled from: CircleIntersectionLocator.kt */
@Metadata(d1 = {"\u0000L\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0010\u0006\n\u0002\b\u0004\n\u0002\u0010\b\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u000f\n\u0002\u0010 \n\u0002\u0018\u0002\n\u0002\b\u0006\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0014\n\u0002\u0018\u0002\n\u0002\b\b\bÆ\u0002\u0018\u00002\u00020\u0001:\u0004ABCDB\u0007\b\u0002¢\u0006\u0002\u0010\u0002J(\u0010\r\u001a\u00020\f2\u0006\u0010\u000e\u001a\u00020\u00042\u0006\u0010\u000f\u001a\u00020\u00042\u0006\u0010\u0010\u001a\u00020\u00042\u0006\u0010\u0011\u001a\u00020\tH\u0002J8\u0010\u0012\u001a\u00020\f2\u0006\u0010\u0013\u001a\u00020\u00042\u0006\u0010\u0014\u001a\u00020\u00042\u0006\u0010\u000e\u001a\u00020\u00042\u0006\u0010\u000f\u001a\u00020\u00042\u0006\u0010\u0015\u001a\u00020\u00042\u0006\u0010\u0011\u001a\u00020\tH\u0002J(\u0010\u0016\u001a\u00020\u00042\u0006\u0010\u0017\u001a\u00020\u00042\u0006\u0010\u0018\u001a\u00020\u00042\u0006\u0010\u0019\u001a\u00020\u00042\u0006\u0010\u001a\u001a\u00020\u0004H\u0002J>\u0010\u001b\u001a\b\u0012\u0004\u0012\u00020\u001d0\u001c2\u0006\u0010\u0017\u001a\u00020\u00042\u0006\u0010\u0018\u001a\u00020\u00042\u0006\u0010\u001e\u001a\u00020\u00042\u0006\u0010\u0019\u001a\u00020\u00042\u0006\u0010\u001a\u001a\u00020\u00042\u0006\u0010\u001f\u001a\u00020\u0004H\u0002J4\u0010 \u001a\u0004\u0018\u00010\u001d2\u0006\u0010!\u001a\u00020\f2\f\u0010\"\u001a\b\u0012\u0004\u0012\u00020\u001d0\u001c2\u0006\u0010#\u001a\u00020$2\n\b\u0002\u0010%\u001a\u0004\u0018\u00010&H\u0002JB\u0010'\u001a\u00020(2\u0006\u0010!\u001a\u00020\f2\u0006\u0010\u0013\u001a\u00020\u00042\u0006\u0010\u0014\u001a\u00020\u00042\u0006\u0010)\u001a\u00020\u00042\u0006\u0010#\u001a\u00020$2\b\u0010%\u001a\u0004\u0018\u00010&2\u0006\u0010*\u001a\u00020\tH\u0002J(\u0010+\u001a\u00020\u00042\u0006\u0010\u0017\u001a\u00020\u00042\u0006\u0010\u0018\u001a\u00020\u00042\u0006\u0010\u0019\u001a\u00020\u00042\u0006\u0010\u001a\u001a\u00020\u0004H\u0002J\u0010\u0010,\u001a\u00020\u00042\u0006\u0010-\u001a\u00020\u0004H\u0002J\u0018\u0010.\u001a\u00020\u00042\u0006\u0010-\u001a\u00020\u00042\u0006\u0010/\u001a\u00020\u0004H\u0002JD\u00100\u001a\u00020(2\u0006\u0010!\u001a\u00020\f2\u0006\u0010\u0013\u001a\u00020\u00042\u0006\u0010\u0014\u001a\u00020\u00042\u0006\u00101\u001a\u00020\u00042\b\b\u0002\u00102\u001a\u00020\t2\u0006\u0010#\u001a\u00020$2\n\b\u0002\u0010%\u001a\u0004\u0018\u00010&J:\u00103\u001a\u00020(2\u0006\u0010!\u001a\u00020\f2\u0006\u00104\u001a\u00020\u00042\u0006\u00105\u001a\u00020\u00042\u0006\u00106\u001a\u00020\u00042\u0006\u0010#\u001a\u00020$2\n\b\u0002\u0010%\u001a\u0004\u0018\u00010&JD\u00107\u001a\u00020(2\u0006\u0010!\u001a\u00020\f2\u0006\u00104\u001a\u00020\u00042\u0006\u00105\u001a\u00020\u00042\u0006\u00106\u001a\u00020\u00042\u0006\u0010#\u001a\u00020$2\b\b\u0002\u00102\u001a\u00020\t2\n\b\u0002\u0010%\u001a\u0004\u0018\u00010&J(\u00108\u001a\u00020\u001d2\u0006\u0010/\u001a\u00020\u00042\u0006\u00109\u001a\u00020\u00042\u0006\u0010:\u001a\u00020\u00042\u0006\u0010;\u001a\u00020\u0004H\u0002J6\u0010<\u001a\u0010\u0012\u0004\u0012\u00020\u0004\u0012\u0004\u0012\u00020\u0004\u0018\u00010=2\u0006\u00106\u001a\u00020\u00042\u0006\u0010>\u001a\u00020\u00042\u0006\u0010?\u001a\u00020\u00042\u0006\u0010@\u001a\u00020\u0004H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u0007\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\b\u001a\u00020\tX\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\n\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u000b\u001a\u00020\fX\u0082T¢\u0006\u0002\n\u0000¨\u0006E"}, d2 = {"Lcom/bood/hook/CircleIntersectionLocator;", "", "()V", "CONVERGENCE_THRESHOLD_KM", "", "DEFAULT_LAT", "DEFAULT_LNG", "FINE_CONVERGENCE_THRESHOLD_KM", "MAX_NO_INTERSECTION_ATTEMPTS", "", "NO_INTERSECTION_OFFSET_RATIO", "TAG", "", "buildPartialMessage", "targetLat", "targetLng", "remainingDist", "iterations", "buildSuccessMessage", "startLat", "startLng", "finalDist", "calculateBearing", "lat1", "lng1", "lat2", "lng2", "calculateCircleIntersections", "", "Lcom/bood/hook/CircleIntersectionLocator$LatLng;", "r1", "r2", "evaluateIntersections", "uid", "intersections", "distanceProvider", "Lcom/bood/hook/CircleIntersectionLocator$DistanceProvider;", "callback", "Lcom/bood/hook/CircleIntersectionLocator$TrackingCallback;", "fineTuneLocation", "Lcom/bood/hook/CircleIntersectionLocator$TrackResult;", "startDist", "baseIterations", "haversineDistanceKm", "kmToDegreesLatitude", "km", "kmToDegreesLongitude", "lat", "locate", "initialDistanceKm", "maxIterations", "locateFastAnalytic", "centerLat", "centerLng", "r0", "locateWithTripleCircle", "moveAlongBearing", "lng", "bearing", "distanceKm", "solveTrilateration", "Lkotlin/Pair;", "rNorth", "rEast", TypedValues.CycleType.S_WAVE_OFFSET, "DistanceProvider", "LatLng", "TrackResult", "TrackingCallback", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: classes.dex */
public final class CircleIntersectionLocator {
    private static final double CONVERGENCE_THRESHOLD_KM = 0.001d;
    public static final double DEFAULT_LAT = 39.9042d;
    public static final double DEFAULT_LNG = 116.4074d;
    private static final double FINE_CONVERGENCE_THRESHOLD_KM = 0.005d;
    public static final CircleIntersectionLocator INSTANCE = new CircleIntersectionLocator();
    private static final int MAX_NO_INTERSECTION_ATTEMPTS = 8;
    private static final double NO_INTERSECTION_OFFSET_RATIO = 0.1d;
    private static final String TAG = "llhook-CircleLocator";

    /* compiled from: CircleIntersectionLocator.kt */
    @Metadata(d1 = {"\u0000\u0018\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u0006\n\u0000\n\u0002\u0010\u000e\n\u0002\b\u0003\bf\u0018\u00002\u00020\u0001J \u0010\u0002\u001a\u00020\u00032\u0006\u0010\u0004\u001a\u00020\u00052\u0006\u0010\u0006\u001a\u00020\u00032\u0006\u0010\u0007\u001a\u00020\u0003H&¨\u0006\b"}, d2 = {"Lcom/bood/hook/CircleIntersectionLocator$DistanceProvider;", "", "queryDistance", "", "uid", "", "lat", "lng", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    /* loaded from: classes.dex */
    public interface DistanceProvider {
        double queryDistance(String uid, double lat, double lng);
    }

    /* compiled from: CircleIntersectionLocator.kt */
    @Metadata(d1 = {"\u0000(\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0010\u000e\n\u0002\b\u0002\n\u0002\u0010\u0006\n\u0002\b\u0007\n\u0002\u0010\b\n\u0002\b\u0006\bf\u0018\u00002\u00020\u0001J\u0010\u0010\u0002\u001a\u00020\u00032\u0006\u0010\u0004\u001a\u00020\u0005H\u0016J \u0010\u0006\u001a\u00020\u00032\u0006\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\b2\u0006\u0010\n\u001a\u00020\bH\u0016J \u0010\u000b\u001a\u00020\u00032\u0006\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\b2\u0006\u0010\n\u001a\u00020\bH\u0016J \u0010\f\u001a\u00020\u00032\u0006\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\b2\u0006\u0010\r\u001a\u00020\bH\u0016J(\u0010\u000e\u001a\u00020\u00032\u0006\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\b2\u0006\u0010\n\u001a\u00020\b2\u0006\u0010\u000f\u001a\u00020\u0010H\u0016J(\u0010\u0011\u001a\u00020\u00032\u0006\u0010\u0012\u001a\u00020\b2\u0006\u0010\u0013\u001a\u00020\b2\u0006\u0010\n\u001a\u00020\b2\u0006\u0010\u0014\u001a\u00020\u0010H\u0016J \u0010\u0015\u001a\u00020\u00032\u0006\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\b2\u0006\u0010\r\u001a\u00020\bH\u0016¨\u0006\u0016"}, d2 = {"Lcom/bood/hook/CircleIntersectionLocator$TrackingCallback;", "", "onError", "", "message", "", "onFinalLocation", "lat", "", "lng", "radiusKm", "onInitialLocation", "onIntersection", "distanceKm", "onNewCenter", "iteration", "", "onNoIntersection", "newLat", "newLng", "attempt", "onProbeLocation", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    /* loaded from: classes.dex */
    public interface TrackingCallback {

        /* compiled from: CircleIntersectionLocator.kt */
        @Metadata(k = 3, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
        /* loaded from: classes.dex */
        public static final class DefaultImpls {
            public static void onError(TrackingCallback trackingCallback, String message) {
                Intrinsics.checkNotNullParameter(message, "message");
            }

            public static void onFinalLocation(TrackingCallback trackingCallback, double d, double d2, double d3) {
            }

            public static void onInitialLocation(TrackingCallback trackingCallback, double d, double d2, double d3) {
            }

            public static void onIntersection(TrackingCallback trackingCallback, double d, double d2, double d3) {
            }

            public static void onNewCenter(TrackingCallback trackingCallback, double d, double d2, double d3, int i) {
            }

            public static void onNoIntersection(TrackingCallback trackingCallback, double d, double d2, double d3, int i) {
            }

            public static void onProbeLocation(TrackingCallback trackingCallback, double d, double d2, double d3) {
            }
        }

        void onError(String message);

        void onFinalLocation(double lat, double lng, double radiusKm);

        void onInitialLocation(double lat, double lng, double radiusKm);

        void onIntersection(double lat, double lng, double distanceKm);

        void onNewCenter(double lat, double lng, double radiusKm, int iteration);

        void onNoIntersection(double newLat, double newLng, double radiusKm, int attempt);

        void onProbeLocation(double lat, double lng, double distanceKm);
    }

    private final double kmToDegreesLatitude(double km) {
        return km / 111.32d;
    }

    private CircleIntersectionLocator() {
    }

    /* compiled from: CircleIntersectionLocator.kt */
    @Metadata(d1 = {"\u0000&\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u0006\n\u0002\b\t\n\u0002\u0010\u000b\n\u0002\b\u0002\n\u0002\u0010\b\n\u0000\n\u0002\u0010\u000e\n\u0000\b\u0086\b\u0018\u00002\u00020\u0001B\u0015\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\u0006\u0010\u0004\u001a\u00020\u0003¢\u0006\u0002\u0010\u0005J\t\u0010\t\u001a\u00020\u0003HÆ\u0003J\t\u0010\n\u001a\u00020\u0003HÆ\u0003J\u001d\u0010\u000b\u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\b\b\u0002\u0010\u0004\u001a\u00020\u0003HÆ\u0001J\u0013\u0010\f\u001a\u00020\r2\b\u0010\u000e\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010\u000f\u001a\u00020\u0010HÖ\u0001J\t\u0010\u0011\u001a\u00020\u0012HÖ\u0001R\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u0006\u0010\u0007R\u0011\u0010\u0004\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\b\u0010\u0007¨\u0006\u0013"}, d2 = {"Lcom/bood/hook/CircleIntersectionLocator$LatLng;", "", "latitude", "", "longitude", "(DD)V", "getLatitude", "()D", "getLongitude", "component1", "component2", "copy", "equals", "", "other", "hashCode", "", "toString", "", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    /* loaded from: classes.dex */
    public static final /* data */ class LatLng {
        private final double latitude;
        private final double longitude;

        public static /* synthetic */ LatLng copy$default(LatLng latLng, double d, double d2, int i, Object obj) {
            if ((i & 1) != 0) {
                d = latLng.latitude;
            }
            if ((i & 2) != 0) {
                d2 = latLng.longitude;
            }
            return latLng.copy(d, d2);
        }

        /* renamed from: component1, reason: from getter */
        public final double getLatitude() {
            return this.latitude;
        }

        /* renamed from: component2, reason: from getter */
        public final double getLongitude() {
            return this.longitude;
        }

        public final LatLng copy(double latitude, double longitude) {
            return new LatLng(latitude, longitude);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof LatLng)) {
                return false;
            }
            LatLng latLng = (LatLng) other;
            return Double.compare(this.latitude, latLng.latitude) == 0 && Double.compare(this.longitude, latLng.longitude) == 0;
        }

        public int hashCode() {
            return (Double.hashCode(this.latitude) * 31) + Double.hashCode(this.longitude);
        }

        public String toString() {
            return "LatLng(latitude=" + this.latitude + ", longitude=" + this.longitude + ")";
        }

        public LatLng(double d, double d2) {
            this.latitude = d;
            this.longitude = d2;
        }

        public final double getLatitude() {
            return this.latitude;
        }

        public final double getLongitude() {
            return this.longitude;
        }
    }

    /* compiled from: CircleIntersectionLocator.kt */
    @Metadata(d1 = {"\u0000&\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u000b\n\u0000\n\u0002\u0010\u000e\n\u0000\n\u0002\u0010\u0006\n\u0002\b\u0003\n\u0002\u0010\b\n\u0002\b\u0017\b\u0086\b\u0018\u00002\u00020\u0001B5\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\u0006\u0010\u0004\u001a\u00020\u0005\u0012\u0006\u0010\u0006\u001a\u00020\u0007\u0012\u0006\u0010\b\u001a\u00020\u0007\u0012\u0006\u0010\t\u001a\u00020\u0007\u0012\u0006\u0010\n\u001a\u00020\u000b¢\u0006\u0002\u0010\fJ\t\u0010\u0017\u001a\u00020\u0003HÆ\u0003J\t\u0010\u0018\u001a\u00020\u0005HÆ\u0003J\t\u0010\u0019\u001a\u00020\u0007HÆ\u0003J\t\u0010\u001a\u001a\u00020\u0007HÆ\u0003J\t\u0010\u001b\u001a\u00020\u0007HÆ\u0003J\t\u0010\u001c\u001a\u00020\u000bHÆ\u0003JE\u0010\u001d\u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\b\b\u0002\u0010\u0004\u001a\u00020\u00052\b\b\u0002\u0010\u0006\u001a\u00020\u00072\b\b\u0002\u0010\b\u001a\u00020\u00072\b\b\u0002\u0010\t\u001a\u00020\u00072\b\b\u0002\u0010\n\u001a\u00020\u000bHÆ\u0001J\u0013\u0010\u001e\u001a\u00020\u00032\b\u0010\u001f\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010 \u001a\u00020\u000bHÖ\u0001J\t\u0010!\u001a\u00020\u0005HÖ\u0001R\u0011\u0010\t\u001a\u00020\u0007¢\u0006\b\n\u0000\u001a\u0004\b\r\u0010\u000eR\u0011\u0010\n\u001a\u00020\u000b¢\u0006\b\n\u0000\u001a\u0004\b\u000f\u0010\u0010R\u0011\u0010\u0006\u001a\u00020\u0007¢\u0006\b\n\u0000\u001a\u0004\b\u0011\u0010\u000eR\u0011\u0010\b\u001a\u00020\u0007¢\u0006\b\n\u0000\u001a\u0004\b\u0012\u0010\u000eR\u0011\u0010\u0004\u001a\u00020\u0005¢\u0006\b\n\u0000\u001a\u0004\b\u0013\u0010\u0014R\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u0015\u0010\u0016¨\u0006\""}, d2 = {"Lcom/bood/hook/CircleIntersectionLocator$TrackResult;", "", "success", "", "message", "", "lat", "", "lng", "finalDistanceKm", "iterations", "", "(ZLjava/lang/String;DDDI)V", "getFinalDistanceKm", "()D", "getIterations", "()I", "getLat", "getLng", "getMessage", "()Ljava/lang/String;", "getSuccess", "()Z", "component1", "component2", "component3", "component4", "component5", "component6", "copy", "equals", "other", "hashCode", "toString", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    /* loaded from: classes.dex */
    public static final /* data */ class TrackResult {
        private final double finalDistanceKm;
        private final int iterations;
        private final double lat;
        private final double lng;
        private final String message;
        private final boolean success;

        /* renamed from: component1, reason: from getter */
        public final boolean getSuccess() {
            return this.success;
        }

        /* renamed from: component2, reason: from getter */
        public final String getMessage() {
            return this.message;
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
        public final double getFinalDistanceKm() {
            return this.finalDistanceKm;
        }

        /* renamed from: component6, reason: from getter */
        public final int getIterations() {
            return this.iterations;
        }

        public final TrackResult copy(boolean success, String message, double lat, double lng, double finalDistanceKm, int iterations) {
            Intrinsics.checkNotNullParameter(message, "message");
            return new TrackResult(success, message, lat, lng, finalDistanceKm, iterations);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof TrackResult)) {
                return false;
            }
            TrackResult trackResult = (TrackResult) other;
            return this.success == trackResult.success && Intrinsics.areEqual(this.message, trackResult.message) && Double.compare(this.lat, trackResult.lat) == 0 && Double.compare(this.lng, trackResult.lng) == 0 && Double.compare(this.finalDistanceKm, trackResult.finalDistanceKm) == 0 && this.iterations == trackResult.iterations;
        }

        public int hashCode() {
            return (((((((((Boolean.hashCode(this.success) * 31) + this.message.hashCode()) * 31) + Double.hashCode(this.lat)) * 31) + Double.hashCode(this.lng)) * 31) + Double.hashCode(this.finalDistanceKm)) * 31) + Integer.hashCode(this.iterations);
        }

        public String toString() {
            return "TrackResult(success=" + this.success + ", message=" + this.message + ", lat=" + this.lat + ", lng=" + this.lng + ", finalDistanceKm=" + this.finalDistanceKm + ", iterations=" + this.iterations + ")";
        }

        public TrackResult(boolean z, String message, double d, double d2, double d3, int i) {
            Intrinsics.checkNotNullParameter(message, "message");
            this.success = z;
            this.message = message;
            this.lat = d;
            this.lng = d2;
            this.finalDistanceKm = d3;
            this.iterations = i;
        }

        public final boolean getSuccess() {
            return this.success;
        }

        public final String getMessage() {
            return this.message;
        }

        public final double getLat() {
            return this.lat;
        }

        public final double getLng() {
            return this.lng;
        }

        public final double getFinalDistanceKm() {
            return this.finalDistanceKm;
        }

        public final int getIterations() {
            return this.iterations;
        }
    }

    public final TrackResult locate(String uid, double startLat, double startLng, double initialDistanceKm, int maxIterations, DistanceProvider distanceProvider, TrackingCallback callback) {
        int i;
        TrackingCallback trackingCallback;
        String str;
        TrackingCallback trackingCallback2 = callback;
        Intrinsics.checkNotNullParameter(uid, "uid");
        Intrinsics.checkNotNullParameter(distanceProvider, "distanceProvider");
        String str2 = ", ";
        if (initialDistanceKm < CONVERGENCE_THRESHOLD_KM) {
            if (trackingCallback2 != null) {
                callback.onFinalLocation(startLat, startLng, initialDistanceKm);
            }
            return new TrackResult(true, "目标就在脚下！\n📍 " + startLat + ", " + startLng, startLat, startLng, initialDistanceKm, 0);
        }
        if (trackingCallback2 != null) {
            callback.onInitialLocation(startLat, startLng, initialDistanceKm);
        }
        double d = startLng;
        double d2 = initialDistanceKm;
        int i2 = maxIterations;
        double d3 = startLat;
        int i3 = 0;
        int i4 = 0;
        while (i2 > 0 && d2 >= CONVERGENCE_THRESHOLD_KM) {
            int i5 = i3 + 1;
            double kmToDegreesLongitude = d + kmToDegreesLongitude(d2, d3);
            double d4 = d;
            double d5 = d3;
            double queryDistance = distanceProvider.queryDistance(uid, d3, kmToDegreesLongitude);
            if (queryDistance < 0.0d) {
                String str3 = "第" + i5 + "轮：查询探测点距离失败";
                if (trackingCallback2 != null) {
                    trackingCallback2.onError(str3);
                }
                return new TrackResult(false, str3, 0.0d, 0.0d, d2, i5);
            }
            if (trackingCallback2 != null) {
                i = 1;
                callback.onProbeLocation(d5, kmToDegreesLongitude, queryDistance);
            } else {
                i = 1;
            }
            double d6 = d2;
            String str4 = str2;
            List<LatLng> calculateCircleIntersections = calculateCircleIntersections(d5, d4, d2, d5, kmToDegreesLongitude, queryDistance);
            if (calculateCircleIntersections.isEmpty()) {
                int i6 = i4 + 1;
                if (i6 >= 8) {
                    String format = String.format("%.3f", Arrays.copyOf(new Object[]{Double.valueOf(d6)}, i));
                    Intrinsics.checkNotNullExpressionValue(format, "format(...)");
                    String str5 = "连续8次无交点，定位终止于\n📍 " + d5 + str4 + d4 + "\n当前半径: " + format + "km";
                    if (callback != null) {
                        callback.onError(str5);
                    }
                    if (callback != null) {
                        callback.onFinalLocation(d5, d4, d6);
                    }
                    return new TrackResult(false, str5, d5, d4, d6, i5);
                }
                trackingCallback = callback;
                str = str4;
                double kmToDegreesLongitude2 = d4 + kmToDegreesLongitude(NO_INTERSECTION_OFFSET_RATIO * d6, d5);
                if (trackingCallback != null) {
                    callback.onNoIntersection(d5, kmToDegreesLongitude2, d6, i6);
                }
                i2--;
                d3 = d5;
                i3 = i5;
                d = kmToDegreesLongitude2;
                d2 = d6;
                i4 = i6;
            } else {
                trackingCallback = callback;
                str = str4;
                LatLng evaluateIntersections = evaluateIntersections(uid, calculateCircleIntersections, distanceProvider, trackingCallback);
                if (evaluateIntersections == null) {
                    if (trackingCallback != null) {
                        trackingCallback.onError("交点评估失败");
                    }
                    return new TrackResult(false, "交点评估失败", 0.0d, 0.0d, d6, i5);
                }
                double queryDistance2 = distanceProvider.queryDistance(uid, evaluateIntersections.getLatitude(), evaluateIntersections.getLongitude());
                if (queryDistance2 < 0.0d) {
                    if (trackingCallback != null) {
                        trackingCallback.onError("查询最佳交点距离失败");
                    }
                    return new TrackResult(false, "查询最佳交点距离失败", 0.0d, 0.0d, d6, i5);
                }
                if (queryDistance2 < CONVERGENCE_THRESHOLD_KM) {
                    if (trackingCallback != null) {
                        callback.onFinalLocation(evaluateIntersections.getLatitude(), evaluateIntersections.getLongitude(), queryDistance2);
                    }
                    return new TrackResult(true, buildSuccessMessage(startLat, startLng, evaluateIntersections.getLatitude(), evaluateIntersections.getLongitude(), queryDistance2, i5), evaluateIntersections.getLatitude(), evaluateIntersections.getLongitude(), queryDistance2, i5);
                }
                if (trackingCallback != null) {
                    callback.onNewCenter(evaluateIntersections.getLatitude(), evaluateIntersections.getLongitude(), queryDistance2, i5);
                }
                d3 = evaluateIntersections.getLatitude();
                d = evaluateIntersections.getLongitude();
                i2--;
                i3 = i5;
                i4 = 0;
                d2 = queryDistance2;
            }
            TrackingCallback trackingCallback3 = trackingCallback;
            str2 = str;
            trackingCallback2 = trackingCallback3;
        }
        boolean z = true;
        double d7 = d2;
        double d8 = d3;
        if (trackingCallback2 != null) {
            callback.onFinalLocation(d8, d, d7);
        }
        if (d7 >= 1.0d) {
            z = false;
        }
        return new TrackResult(z, buildPartialMessage(d8, d, d7, i3), d8, d, d7, i3);
    }

    public final TrackResult locateFastAnalytic(String uid, double centerLat, double centerLng, double r0, DistanceProvider distanceProvider, TrackingCallback callback) {
        CircleIntersectionLocator circleIntersectionLocator;
        long j;
        Intrinsics.checkNotNullParameter(uid, "uid");
        Intrinsics.checkNotNullParameter(distanceProvider, "distanceProvider");
        if (r0 < CONVERGENCE_THRESHOLD_KM) {
            if (callback != null) {
                callback.onFinalLocation(centerLat, centerLng, r0);
            }
            return new TrackResult(true, "目标就在脚下！", centerLat, centerLng, r0, 0);
        }
        if (callback != null) {
            callback.onInitialLocation(centerLat, centerLng, r0);
        }
        double d = centerLat;
        double d2 = centerLng;
        double d3 = r0;
        int i = 0;
        int i2 = 0;
        while (i < 3) {
            int i3 = i2 + 1;
            double d4 = d3 > 100.0d ? 50.0d : d3 > 20.0d ? 10.0d : d3 > 5.0d ? 2.0d : d3 > 0.01d ? 0.6d * d3 : FINE_CONVERGENCE_THRESHOLD_KM;
            CircleIntersectionLocator circleIntersectionLocator2 = INSTANCE;
            double kmToDegreesLatitude = d + circleIntersectionLocator2.kmToDegreesLatitude(d4);
            double queryDistance = distanceProvider.queryDistance(uid, kmToDegreesLatitude, d2);
            if (queryDistance >= 0.0d) {
                if (callback != null) {
                    callback.onProbeLocation(kmToDegreesLatitude, d2, queryDistance);
                }
                double kmToDegreesLongitude = d2 + circleIntersectionLocator2.kmToDegreesLongitude(d4, d);
                double queryDistance2 = distanceProvider.queryDistance(uid, d, kmToDegreesLongitude);
                if (queryDistance2 >= 0.0d) {
                    if (callback != null) {
                        callback.onProbeLocation(d, kmToDegreesLongitude, queryDistance2);
                    }
                    Pair<Double, Double> solveTrilateration = circleIntersectionLocator2.solveTrilateration(d3, queryDistance, queryDistance2, d4);
                    if (solveTrilateration != null) {
                        double doubleValue = solveTrilateration.component1().doubleValue();
                        double doubleValue2 = d + (solveTrilateration.component2().doubleValue() / 111.32d);
                        double cos = d2 + (doubleValue / (Math.cos(Math.toRadians(d)) * 111.32d));
                        double queryDistance3 = distanceProvider.queryDistance(uid, doubleValue2, cos);
                        if (queryDistance3 >= 0.0d) {
                            if (callback != null) {
                                circleIntersectionLocator = circleIntersectionLocator2;
                                callback.onNewCenter(doubleValue2, cos, queryDistance3, i3);
                            } else {
                                circleIntersectionLocator = circleIntersectionLocator2;
                            }
                            j = 4562254508917369340L;
                            if (queryDistance3 < CONVERGENCE_THRESHOLD_KM) {
                                TrackResult fineTuneLocation = circleIntersectionLocator.fineTuneLocation(uid, doubleValue2, cos, queryDistance3, distanceProvider, callback, i3);
                                if (callback != null) {
                                    callback.onFinalLocation(fineTuneLocation.getLat(), fineTuneLocation.getLng(), fineTuneLocation.getFinalDistanceKm());
                                }
                                return new TrackResult(true, circleIntersectionLocator.buildSuccessMessage(centerLat, centerLng, fineTuneLocation.getLat(), fineTuneLocation.getLng(), fineTuneLocation.getFinalDistanceKm(), fineTuneLocation.getIterations()), fineTuneLocation.getLat(), fineTuneLocation.getLng(), fineTuneLocation.getFinalDistanceKm(), fineTuneLocation.getIterations());
                            }
                            if (queryDistance3 >= d3 * 0.95d) {
                                TrackResult fineTuneLocation2 = circleIntersectionLocator.fineTuneLocation(uid, doubleValue2, cos, queryDistance3, distanceProvider, callback, i3);
                                if (callback != null) {
                                    callback.onFinalLocation(fineTuneLocation2.getLat(), fineTuneLocation2.getLng(), fineTuneLocation2.getFinalDistanceKm());
                                }
                                return new TrackResult(true, circleIntersectionLocator.buildSuccessMessage(centerLat, centerLng, fineTuneLocation2.getLat(), fineTuneLocation2.getLng(), fineTuneLocation2.getFinalDistanceKm(), fineTuneLocation2.getIterations()), fineTuneLocation2.getLat(), fineTuneLocation2.getLng(), fineTuneLocation2.getFinalDistanceKm(), fineTuneLocation2.getIterations());
                            }
                            d = doubleValue2;
                            d2 = cos;
                            d3 = queryDistance3;
                            i++;
                            i2 = i3;
                        } else if (callback != null) {
                            callback.onError("验证距离失败");
                        }
                    } else if (callback != null) {
                        callback.onError("三边测量计算失败");
                    }
                } else if (callback != null) {
                    callback.onError("获取正东探测点距离失败");
                }
            } else if (callback != null) {
                callback.onError("获取正北探测点距离失败");
            }
            j = 4562254508917369340L;
            i++;
            i2 = i3;
        }
        TrackResult fineTuneLocation3 = fineTuneLocation(uid, d, d2, d3, distanceProvider, callback, i2);
        if (callback != null) {
            callback.onFinalLocation(fineTuneLocation3.getLat(), fineTuneLocation3.getLng(), fineTuneLocation3.getFinalDistanceKm());
        }
        return new TrackResult(true, buildSuccessMessage(centerLat, centerLng, fineTuneLocation3.getLat(), fineTuneLocation3.getLng(), fineTuneLocation3.getFinalDistanceKm(), fineTuneLocation3.getIterations()), fineTuneLocation3.getLat(), fineTuneLocation3.getLng(), fineTuneLocation3.getFinalDistanceKm(), fineTuneLocation3.getIterations());
    }

    private final Pair<Double, Double> solveTrilateration(double r0, double rNorth, double rEast, double offset) {
        if (offset <= 0.0d) {
            return null;
        }
        double d = r0 * r0;
        double d2 = offset * offset;
        double d3 = 2 * offset;
        double d4 = ((d - (rEast * rEast)) + d2) / d3;
        double d5 = ((d - (rNorth * rNorth)) + d2) / d3;
        double sqrt = Math.sqrt((d4 * d4) + (d5 * d5));
        if (Math.abs(sqrt - r0) > 0.3d * r0) {
            Log.w(TAG, "三边测量误差较大: expected=" + sqrt + ", actual=" + r0);
        }
        return new Pair<>(Double.valueOf(d4), Double.valueOf(d5));
    }

    /* JADX WARN: Removed duplicated region for block: B:49:0x01be  */
    /* JADX WARN: Removed duplicated region for block: B:51:0x01c5  */
    /* JADX WARN: Removed duplicated region for block: B:54:0x01d4  */
    /* JADX WARN: Removed duplicated region for block: B:57:0x01e3  */
    /* JADX WARN: Removed duplicated region for block: B:58:0x01c1  */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final com.bood.hook.CircleIntersectionLocator.TrackResult locateWithTripleCircle(java.lang.String r32, double r33, double r35, double r37, com.bood.hook.CircleIntersectionLocator.DistanceProvider r39, int r40, com.bood.hook.CircleIntersectionLocator.TrackingCallback r41) {
        /*
            Method dump skipped, instructions count: 546
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.CircleIntersectionLocator.locateWithTripleCircle(java.lang.String, double, double, double, com.bood.hook.CircleIntersectionLocator$DistanceProvider, int, com.bood.hook.CircleIntersectionLocator$TrackingCallback):com.bood.hook.CircleIntersectionLocator$TrackResult");
    }

    private final TrackResult fineTuneLocation(String uid, double startLat, double startLng, double startDist, DistanceProvider distanceProvider, TrackingCallback callback, int baseIterations) {
        double d = startDist > 0.003d ? 3.0d : startDist > CONVERGENCE_THRESHOLD_KM ? 1.5d : 0.8d;
        char c = 0;
        double d2 = startLat;
        double d3 = startLng;
        double d4 = startDist;
        int i = baseIterations;
        int i2 = 0;
        while (i2 < 3) {
            i2++;
            i++;
            Pair[] pairArr = new Pair[9];
            pairArr[c] = TuplesKt.to(Double.valueOf(0.0d), Double.valueOf(0.0d));
            pairArr[1] = TuplesKt.to(Double.valueOf(1.0d), Double.valueOf(0.0d));
            pairArr[2] = TuplesKt.to(Double.valueOf(-1.0d), Double.valueOf(0.0d));
            pairArr[3] = TuplesKt.to(Double.valueOf(0.0d), Double.valueOf(1.0d));
            pairArr[4] = TuplesKt.to(Double.valueOf(0.0d), Double.valueOf(-1.0d));
            pairArr[5] = TuplesKt.to(Double.valueOf(1.0d), Double.valueOf(1.0d));
            pairArr[6] = TuplesKt.to(Double.valueOf(1.0d), Double.valueOf(-1.0d));
            pairArr[7] = TuplesKt.to(Double.valueOf(-1.0d), Double.valueOf(1.0d));
            pairArr[8] = TuplesKt.to(Double.valueOf(-1.0d), Double.valueOf(-1.0d));
            double d5 = d2;
            double d6 = d3;
            double d7 = d4;
            for (Pair pair : CollectionsKt.listOf((Object[]) pairArr)) {
                double doubleValue = (((((Number) pair.component1()).doubleValue() * d) / 1000.0d) / 111.32d) + d2;
                double doubleValue2 = (((((Number) pair.component2()).doubleValue() * d) / 1000.0d) / (Math.cos(Math.toRadians(d2)) * 111.32d)) + d3;
                double queryDistance = distanceProvider.queryDistance(uid, doubleValue, doubleValue2);
                if (queryDistance >= 0.0d && queryDistance < d7) {
                    d6 = doubleValue2;
                    d5 = doubleValue;
                    d7 = queryDistance;
                }
            }
            if (d7 >= d4) {
                break;
            }
            if (callback != null) {
                callback.onNewCenter(d5, d6, d7, i);
            }
            d2 = d5;
            d3 = d6;
            d4 = d7;
            if (d7 < 5.0E-4d) {
                break;
            }
            c = 0;
        }
        return new TrackResult(true, "精细收敛完成", d2, d3, d4, i);
    }

    private final List<LatLng> calculateCircleIntersections(double lat1, double lng1, double r1, double lat2, double lng2, double r2) {
        double haversineDistanceKm;
        ArrayList arrayList = new ArrayList();
        try {
            haversineDistanceKm = haversineDistanceKm(lat1, lng1, lat2, lng2);
        } catch (Exception e) {
            Log.e(TAG, "计算交点时出错: " + e.getMessage());
        }
        if (haversineDistanceKm <= r1 + r2 && haversineDistanceKm >= Math.abs(r1 - r2)) {
            double calculateBearing = calculateBearing(lat1, lng1, lat2, lng2);
            double d = r1 * r1;
            double d2 = ((d - (r2 * r2)) + (haversineDistanceKm * haversineDistanceKm)) / (2 * haversineDistanceKm);
            double d3 = d - (d2 * d2);
            if (d3 < 0.0d) {
                return arrayList;
            }
            double sqrt = Math.sqrt(d3);
            LatLng moveAlongBearing = moveAlongBearing(lat1, lng1, calculateBearing, d2);
            double longitude = moveAlongBearing.getLongitude();
            double latitude = moveAlongBearing.getLatitude();
            LatLng moveAlongBearing2 = moveAlongBearing(latitude, longitude, calculateBearing + 90.0d, sqrt);
            arrayList.add(new LatLng(moveAlongBearing2.getLatitude(), moveAlongBearing2.getLongitude()));
            LatLng moveAlongBearing3 = moveAlongBearing(latitude, longitude, calculateBearing - 90.0d, sqrt);
            arrayList.add(new LatLng(moveAlongBearing3.getLatitude(), moveAlongBearing3.getLongitude()));
            return arrayList;
        }
        StringCompanionObject stringCompanionObject = StringCompanionObject.INSTANCE;
        String format = String.format("无交点: d=%.2fkm, r1=%.2fkm, r2=%.2fkm", Arrays.copyOf(new Object[]{Double.valueOf(haversineDistanceKm), Double.valueOf(r1), Double.valueOf(r2)}, 3));
        Intrinsics.checkNotNullExpressionValue(format, "format(...)");
        Log.d(TAG, format);
        return arrayList;
    }

    static /* synthetic */ LatLng evaluateIntersections$default(CircleIntersectionLocator circleIntersectionLocator, String str, List list, DistanceProvider distanceProvider, TrackingCallback trackingCallback, int i, Object obj) {
        if ((i & 8) != 0) {
            trackingCallback = null;
        }
        return circleIntersectionLocator.evaluateIntersections(str, list, distanceProvider, trackingCallback);
    }

    private final LatLng evaluateIntersections(String uid, List<LatLng> intersections, DistanceProvider distanceProvider, TrackingCallback callback) {
        if (intersections.isEmpty()) {
            return null;
        }
        if (intersections.size() == 1) {
            LatLng latLng = intersections.get(0);
            double queryDistance = distanceProvider.queryDistance(uid, latLng.getLatitude(), latLng.getLongitude());
            if (queryDistance >= 0.0d && callback != null) {
                callback.onIntersection(latLng.getLatitude(), latLng.getLongitude(), queryDistance);
            }
            return latLng;
        }
        LatLng latLng2 = null;
        double d = Double.MAX_VALUE;
        for (LatLng latLng3 : intersections) {
            double queryDistance2 = distanceProvider.queryDistance(uid, latLng3.getLatitude(), latLng3.getLongitude());
            if (queryDistance2 >= 0.0d) {
                if (callback != null) {
                    callback.onIntersection(latLng3.getLatitude(), latLng3.getLongitude(), queryDistance2);
                }
                if (queryDistance2 < d) {
                    latLng2 = latLng3;
                    d = queryDistance2;
                }
            }
        }
        return latLng2;
    }

    private final double haversineDistanceKm(double lat1, double lng1, double lat2, double lng2) {
        double radians = Math.toRadians(lat2 - lat1);
        double radians2 = Math.toRadians(lng2 - lng1);
        double d = 2;
        double d2 = radians / d;
        double d3 = radians2 / d;
        double sin = (Math.sin(d2) * Math.sin(d2)) + (Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2)) * Math.sin(d3) * Math.sin(d3));
        return d * Math.atan2(Math.sqrt(sin), Math.sqrt(1 - sin)) * 6371.0d;
    }

    private final double calculateBearing(double lat1, double lng1, double lat2, double lng2) {
        double radians = Math.toRadians(lng2 - lng1);
        double radians2 = Math.toRadians(lat1);
        double radians3 = Math.toRadians(lat2);
        double degrees = Math.toDegrees(Math.atan2(Math.sin(radians) * Math.cos(radians3), (Math.cos(radians2) * Math.sin(radians3)) - ((Math.sin(radians2) * Math.cos(radians3)) * Math.cos(radians))));
        double d = 360;
        return (degrees + d) % d;
    }

    private final LatLng moveAlongBearing(double lat, double lng, double bearing, double distanceKm) {
        double d = distanceKm / 6371.0d;
        double radians = Math.toRadians(lat);
        double radians2 = Math.toRadians(lng);
        double radians3 = Math.toRadians(bearing);
        double asin = Math.asin((Math.sin(radians) * Math.cos(d)) + (Math.cos(radians) * Math.sin(d) * Math.cos(radians3)));
        return new LatLng(Math.toDegrees(asin), Math.toDegrees(radians2 + Math.atan2(Math.sin(radians3) * Math.sin(d) * Math.cos(radians), Math.cos(d) - (Math.sin(radians) * Math.sin(asin)))));
    }

    private final double kmToDegreesLongitude(double km, double lat) {
        return km / (Math.cos(Math.toRadians(lat)) * 111.32d);
    }

    private final String buildSuccessMessage(double startLat, double startLng, double targetLat, double targetLng, double finalDist, int iterations) {
        double cos = (targetLng - startLng) * 111.32d * Math.cos(Math.toRadians(startLat));
        double d = (targetLat - startLat) * 111.32d;
        String format = cos > 0.0d ? String.format("向东偏 %.0f 米", Arrays.copyOf(new Object[]{Double.valueOf(cos * 1000)}, 1)) : String.format("向西偏 %.0f 米", Arrays.copyOf(new Object[]{Double.valueOf((-cos) * 1000)}, 1));
        Intrinsics.checkNotNullExpressionValue(format, "format(...)");
        String format2 = d > 0.0d ? String.format("向北偏 %.0f 米", Arrays.copyOf(new Object[]{Double.valueOf(d * 1000)}, 1)) : String.format("向南偏 %.0f 米", Arrays.copyOf(new Object[]{Double.valueOf((-d) * 1000)}, 1));
        Intrinsics.checkNotNullExpressionValue(format2, "format(...)");
        StringBuilder sb = new StringBuilder();
        StringBuilder append = sb.append("交圆定位完成！共迭代 " + iterations + " 轮");
        Intrinsics.checkNotNullExpressionValue(append, "append(...)");
        Intrinsics.checkNotNullExpressionValue(append.append('\n'), "append(...)");
        Intrinsics.checkNotNullExpressionValue(sb.append('\n'), "append(...)");
        StringBuilder append2 = sb.append("📍 纬度: " + targetLat);
        Intrinsics.checkNotNullExpressionValue(append2, "append(...)");
        Intrinsics.checkNotNullExpressionValue(append2.append('\n'), "append(...)");
        StringBuilder append3 = sb.append("📍 经度: " + targetLng);
        Intrinsics.checkNotNullExpressionValue(append3, "append(...)");
        Intrinsics.checkNotNullExpressionValue(append3.append('\n'), "append(...)");
        Intrinsics.checkNotNullExpressionValue(sb.append('\n'), "append(...)");
        String format3 = String.format("%.0f", Arrays.copyOf(new Object[]{Double.valueOf(1000 * finalDist)}, 1));
        Intrinsics.checkNotNullExpressionValue(format3, "format(...)");
        StringBuilder append4 = sb.append("📐 剩余误差: " + format3 + "米");
        Intrinsics.checkNotNullExpressionValue(append4, "append(...)");
        Intrinsics.checkNotNullExpressionValue(append4.append('\n'), "append(...)");
        Intrinsics.checkNotNullExpressionValue(sb.append('\n'), "append(...)");
        StringBuilder append5 = sb.append("[相对起点偏移]");
        Intrinsics.checkNotNullExpressionValue(append5, "append(...)");
        Intrinsics.checkNotNullExpressionValue(append5.append('\n'), "append(...)");
        StringBuilder append6 = sb.append(String.valueOf(format));
        Intrinsics.checkNotNullExpressionValue(append6, "append(...)");
        Intrinsics.checkNotNullExpressionValue(append6.append('\n'), "append(...)");
        StringBuilder append7 = sb.append(String.valueOf(format2));
        Intrinsics.checkNotNullExpressionValue(append7, "append(...)");
        Intrinsics.checkNotNullExpressionValue(append7.append('\n'), "append(...)");
        String sb2 = sb.toString();
        Intrinsics.checkNotNullExpressionValue(sb2, "toString(...)");
        return sb2;
    }

    private final String buildPartialMessage(double targetLat, double targetLng, double remainingDist, int iterations) {
        StringBuilder sb = new StringBuilder();
        StringBuilder append = sb.append("交圆定位部分收敛（" + iterations + " 轮）");
        Intrinsics.checkNotNullExpressionValue(append, "append(...)");
        Intrinsics.checkNotNullExpressionValue(append.append('\n'), "append(...)");
        Intrinsics.checkNotNullExpressionValue(sb.append('\n'), "append(...)");
        StringBuilder append2 = sb.append("📍 纬度: " + targetLat);
        Intrinsics.checkNotNullExpressionValue(append2, "append(...)");
        Intrinsics.checkNotNullExpressionValue(append2.append('\n'), "append(...)");
        StringBuilder append3 = sb.append("📍 经度: " + targetLng);
        Intrinsics.checkNotNullExpressionValue(append3, "append(...)");
        Intrinsics.checkNotNullExpressionValue(append3.append('\n'), "append(...)");
        Intrinsics.checkNotNullExpressionValue(sb.append('\n'), "append(...)");
        String format = String.format("%.3f", Arrays.copyOf(new Object[]{Double.valueOf(remainingDist)}, 1));
        Intrinsics.checkNotNullExpressionValue(format, "format(...)");
        StringBuilder append4 = sb.append("📐 剩余半径: " + format + "km");
        Intrinsics.checkNotNullExpressionValue(append4, "append(...)");
        Intrinsics.checkNotNullExpressionValue(append4.append('\n'), "append(...)");
        String sb2 = sb.toString();
        Intrinsics.checkNotNullExpressionValue(sb2, "toString(...)");
        return sb2;
    }
}
