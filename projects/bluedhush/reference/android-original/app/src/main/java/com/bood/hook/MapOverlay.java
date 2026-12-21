package com.bood.hook;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Handler;
import android.os.Looper;
import android.text.Editable;
import android.util.TypedValue;
import android.view.View;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.core.view.ViewCompat;
import de.robv.android.xposed.XposedHelpers;
import java.util.List;
import kotlin.Metadata;
import kotlin.Pair;
import kotlin.Unit;
import kotlin.jvm.functions.Function0;
import kotlin.jvm.functions.Function2;
import kotlin.jvm.functions.Function3;
import kotlin.jvm.internal.Intrinsics;
import kotlin.jvm.internal.Ref;
import kotlin.sequences.SequencesKt;
import kotlin.text.MatchResult;
import kotlin.text.Regex;
import kotlin.text.StringsKt;

/* compiled from: MapOverlay.kt */
@Metadata(d1 = {"\u00008\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\b\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0007\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0006\n\u0002\b\u0002\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0018\u0010\u0005\u001a\u00020\u00062\u0006\u0010\u0007\u001a\u00020\b2\u0006\u0010\t\u001a\u00020\nH\u0002J\"\u0010\u000b\u001a\u00020\f2\u0006\u0010\r\u001a\u00020\u000e2\b\b\u0002\u0010\u000f\u001a\u00020\u00102\b\b\u0002\u0010\u0011\u001a\u00020\u0010R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082\u0004¢\u0006\u0002\n\u0000¨\u0006\u0012"}, d2 = {"Lcom/bood/hook/MapOverlay;", "", "()V", "mainHandler", "Landroid/os/Handler;", "dp2px", "", "context", "Landroid/content/Context;", "dp", "", "showMap", "", "activity", "Landroid/app/Activity;", "radarLat", "", "radarLng", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class MapOverlay {
    public static final MapOverlay INSTANCE = new MapOverlay();
    private static final Handler mainHandler = new Handler(Looper.getMainLooper());

    private MapOverlay() {
    }

    /* JADX WARN: Can't wrap try/catch for region: R(30:17|(1:19)|20|(3:21|22|23)|(3:24|25|26)|27|(1:28)|(25:100|101|(1:(1:108)(1:(1:110)(21:111|33|(7:86|87|88|89|90|91|92)(2:35|(4:78|79|80|81)(1:37))|38|(6:40|41|42|44|45|46)(1:76)|47|48|(1:50)|51|(1:71)|53|54|(1:56)|57|(1:70)(1:60)|61|(1:63)|64|(1:66)(1:69)|67|68)))(1:104)|105|33|(0)(0)|38|(0)(0)|47|48|(0)|51|(0)|53|54|(0)|57|(0)|70|61|(0)|64|(0)(0)|67|68)(1:31)|32|33|(0)(0)|38|(0)(0)|47|48|(0)|51|(0)|53|54|(0)|57|(0)|70|61|(0)|64|(0)(0)|67|68) */
    /* JADX WARN: Multi-variable type inference failed */
    /* JADX WARN: Removed duplicated region for block: B:16:0x0037 A[RETURN] */
    /* JADX WARN: Removed duplicated region for block: B:17:0x0038  */
    /* JADX WARN: Removed duplicated region for block: B:35:0x0147  */
    /* JADX WARN: Removed duplicated region for block: B:40:0x01b3 A[Catch: all -> 0x0240, TRY_ENTER, TRY_LEAVE, TryCatch #0 {all -> 0x0240, blocks: (B:40:0x01b3, B:46:0x01fb, B:76:0x0230), top: B:38:0x01b1 }] */
    /* JADX WARN: Removed duplicated region for block: B:50:0x02aa  */
    /* JADX WARN: Removed duplicated region for block: B:56:0x072a  */
    /* JADX WARN: Removed duplicated region for block: B:59:0x07f7 A[ADDED_TO_REGION] */
    /* JADX WARN: Removed duplicated region for block: B:63:0x0835  */
    /* JADX WARN: Removed duplicated region for block: B:66:0x0915  */
    /* JADX WARN: Removed duplicated region for block: B:69:0x097e  */
    /* JADX WARN: Removed duplicated region for block: B:71:0x033f  */
    /* JADX WARN: Removed duplicated region for block: B:76:0x0230 A[Catch: all -> 0x0240, TRY_LEAVE, TryCatch #0 {all -> 0x0240, blocks: (B:40:0x01b3, B:46:0x01fb, B:76:0x0230), top: B:38:0x01b1 }] */
    /* JADX WARN: Removed duplicated region for block: B:86:0x00fc A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /* JADX WARN: Type inference failed for: r0v69, types: [T, java.lang.Object] */
    /* JADX WARN: Type inference failed for: r1v109, types: [T, android.view.View] */
    /* JADX WARN: Type inference failed for: r4v0, types: [com.bood.hook.MapOverlay$showMap$mapContainer$1] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final void showMap(final android.app.Activity r39, final double r40, final double r42) {
        /*
            Method dump skipped, instructions count: 2682
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.MapOverlay.showMap(android.app.Activity, double, double):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$2(boolean z, Function3 moveCameraTo, double d, double d2, Ref.ObjectRef mapInstance, Ref.ObjectRef pkgPrefix, ClassLoader classLoader, Activity activity) {
        Intrinsics.checkNotNullParameter(moveCameraTo, "$moveCameraTo");
        Intrinsics.checkNotNullParameter(mapInstance, "$mapInstance");
        Intrinsics.checkNotNullParameter(pkgPrefix, "$pkgPrefix");
        Intrinsics.checkNotNullParameter(classLoader, "$classLoader");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Float valueOf = Float.valueOf(18.0f);
        if (z) {
            moveCameraTo.invoke(Double.valueOf(d), Double.valueOf(d2), valueOf);
            if (mapInstance.element != 0) {
                if (((CharSequence) pkgPrefix.element).length() > 0) {
                    try {
                        Object newInstance = XposedHelpers.newInstance(classLoader.loadClass(pkgPrefix.element + ".model.LatLng"), new Object[]{Double.valueOf(d), Double.valueOf(d2)});
                        Object newInstance2 = XposedHelpers.newInstance(classLoader.loadClass(pkgPrefix.element + ".model.MarkerOptions"), new Object[0]);
                        XposedHelpers.callMethod(newInstance2, "position", new Object[]{newInstance});
                        XposedHelpers.callMethod(newInstance2, "title", new Object[]{"雷达锁定目标"});
                        XposedHelpers.callMethod(mapInstance.element, "addMarker", new Object[]{newInstance2});
                    } catch (Throwable unused) {
                    }
                }
            }
            Toast.makeText(activity, "目标锁定", 0).show();
            return;
        }
        Activity activity2 = activity;
        double customLat = Config.INSTANCE.getCustomLat(activity2);
        double customLng = Config.INSTANCE.getCustomLng(activity2);
        if (customLat == 0.0d) {
            return;
        }
        if (customLng == 0.0d) {
            return;
        }
        moveCameraTo.invoke(Double.valueOf(customLat), Double.valueOf(customLng), valueOf);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$23$lambda$15(final SharedPreferences sharedPreferences, final Activity activity, final Function0 closeMapOverlay, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(closeMapOverlay, "$closeMapOverlay");
        Activity activity2 = activity;
        DialogTheme.INSTANCE.style(new AlertDialog.Builder(activity2, (activity.getResources().getConfiguration().uiMode & 48) == 32 ? android.R.style.Theme.DeviceDefault.Dialog.Alert : android.R.style.Theme.DeviceDefault.Light.Dialog.Alert).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "切换地图内核", "保存后请关闭面板重新打开生效")).setSingleChoiceItems(new String[]{"自动检测 (推荐)", "强制腾讯地图", "强制高德地图"}, sharedPreferences.getInt("map_engine_pref", 0), new DialogInterface.OnClickListener() { // from class: com.bood.hook.MapOverlay$$ExternalSyntheticLambda5
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i) {
                MapOverlay.showMap$lambda$23$lambda$15$lambda$13(sharedPreferences, activity, closeMapOverlay, dialogInterface, i);
            }
        }).show());
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$23$lambda$15$lambda$13(SharedPreferences sharedPreferences, Activity activity, Function0 closeMapOverlay, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(closeMapOverlay, "$closeMapOverlay");
        sharedPreferences.edit().putInt("map_engine_pref", i).apply();
        Toast.makeText(activity, "保存成功！请关闭面板后重新打开生效。", 1).show();
        dialogInterface.dismiss();
        closeMapOverlay.invoke();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean showMap$lambda$23$lambda$22(final Activity activity, final SharedPreferences sharedPreferences, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        boolean z = (activity.getResources().getConfiguration().uiMode & 48) == 32;
        int i = z ? -1 : ViewCompat.MEASURED_STATE_MASK;
        int i2 = z ? -7829368 : -3355444;
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setColor(Color.parseColor(z ? "#333333" : "#F5F5F5"));
        gradientDrawable.setCornerRadius(15.0f);
        Activity activity2 = activity;
        LinearLayout linearLayout = new LinearLayout(activity2);
        linearLayout.setOrientation(1);
        linearLayout.setPadding(50, 20, 50, 20);
        final EditText editText = new EditText(activity2);
        editText.setHint("请粘贴你的高德 Web服务 Key");
        editText.setHintTextColor(i2);
        editText.setText(Config.INSTANCE.getApiKey(activity2));
        editText.setTextSize(14.0f);
        editText.setPadding(30, 30, 30, 30);
        editText.setBackground(gradientDrawable);
        editText.setTextColor(i);
        TextView textView = new TextView(activity2);
        textView.setText("提示: 请前往 高德开放平台(lbs.amap.com) 免费申请【Web服务】类型的 Key，填入后即可永久激活上方搜索框的智能地点联想功能。");
        textView.setTextSize(12.0f);
        textView.setTextColor(-7829368);
        textView.setPadding(0, 20, 0, 0);
        linearLayout.addView(editText);
        linearLayout.addView(textView);
        DialogTheme.INSTANCE.style(new AlertDialog.Builder(activity2, z ? android.R.style.Theme.DeviceDefault.Dialog.Alert : android.R.style.Theme.DeviceDefault.Light.Dialog.Alert).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "设置 API Key", "用于解锁地点联想搜索")).setView(linearLayout).setPositiveButton("保存", new DialogInterface.OnClickListener() { // from class: com.bood.hook.MapOverlay$$ExternalSyntheticLambda0
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i3) {
                MapOverlay.showMap$lambda$23$lambda$22$lambda$20(editText, sharedPreferences, activity, dialogInterface, i3);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show());
        return true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$23$lambda$22$lambda$20(EditText input, SharedPreferences sharedPreferences, Activity activity, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(input, "$input");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        String obj = StringsKt.trim((CharSequence) input.getText().toString()).toString();
        sharedPreferences.edit().putString("amap_api_key", obj).apply();
        Intent intent = new Intent("com.bood.hook.MAIN_SYNC_PUSH");
        intent.putExtra("key", "amap_api_key");
        intent.putExtra("value", obj);
        activity.sendBroadcast(intent);
        Toast.makeText(activity, "API Key 已保存！现在可以直接在上方搜索地名了。", 0).show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$27$lambda$26(EditText searchInput, Ref.BooleanRef isAutoFilling, ScrollView suggestionScrollView, Function0 closeMapOverlay, View view) {
        Intrinsics.checkNotNullParameter(searchInput, "$searchInput");
        Intrinsics.checkNotNullParameter(isAutoFilling, "$isAutoFilling");
        Intrinsics.checkNotNullParameter(suggestionScrollView, "$suggestionScrollView");
        Intrinsics.checkNotNullParameter(closeMapOverlay, "$closeMapOverlay");
        Editable text = searchInput.getText();
        Intrinsics.checkNotNullExpressionValue(text, "getText(...)");
        if (text.length() > 0) {
            isAutoFilling.element = true;
            searchInput.setText("");
            isAutoFilling.element = false;
            suggestionScrollView.setVisibility(8);
            return;
        }
        closeMapOverlay.invoke();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$51$lambda$50(LinearLayout coordInputLayout, Button this_apply, View view) {
        Intrinsics.checkNotNullParameter(coordInputLayout, "$coordInputLayout");
        Intrinsics.checkNotNullParameter(this_apply, "$this_apply");
        coordInputLayout.setVisibility(coordInputLayout.getVisibility() == 8 ? 0 : 8);
        this_apply.setText(coordInputLayout.getVisibility() == 0 ? "▼ 收起面板" : "📍 输入经纬度定位");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$52(EditText latInput, EditText lngInput, Ref.DoubleRef blindLat, Ref.DoubleRef blindLng, Ref.ObjectRef mapInstance, Function3 moveCameraTo, Activity activity, View view) {
        Intrinsics.checkNotNullParameter(latInput, "$latInput");
        Intrinsics.checkNotNullParameter(lngInput, "$lngInput");
        Intrinsics.checkNotNullParameter(blindLat, "$blindLat");
        Intrinsics.checkNotNullParameter(blindLng, "$blindLng");
        Intrinsics.checkNotNullParameter(mapInstance, "$mapInstance");
        Intrinsics.checkNotNullParameter(moveCameraTo, "$moveCameraTo");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Double doubleOrNull = StringsKt.toDoubleOrNull(StringsKt.trim((CharSequence) latInput.getText().toString()).toString());
        Double doubleOrNull2 = StringsKt.toDoubleOrNull(StringsKt.trim((CharSequence) lngInput.getText().toString()).toString());
        if (doubleOrNull != null && doubleOrNull2 != null && doubleOrNull.doubleValue() >= -90.0d && doubleOrNull.doubleValue() <= 90.0d && doubleOrNull2.doubleValue() >= -180.0d && doubleOrNull2.doubleValue() <= 180.0d) {
            blindLat.element = doubleOrNull.doubleValue();
            blindLng.element = doubleOrNull2.doubleValue();
            if (mapInstance.element != 0) {
                moveCameraTo.invoke(doubleOrNull, doubleOrNull2, Float.valueOf(18.0f));
                return;
            } else {
                Toast.makeText(activity, "坐标已锁定，点击确认即可", 0).show();
                return;
            }
        }
        Toast.makeText(activity, "请输入有效的经纬度", 0).show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$53(Activity activity, EditText latInput, EditText lngInput, Ref.DoubleRef blindLat, Ref.DoubleRef blindLng, Ref.ObjectRef mapInstance, Function3 moveCameraTo, View view) {
        String str;
        String obj;
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(latInput, "$latInput");
        Intrinsics.checkNotNullParameter(lngInput, "$lngInput");
        Intrinsics.checkNotNullParameter(blindLat, "$blindLat");
        Intrinsics.checkNotNullParameter(blindLng, "$blindLng");
        Intrinsics.checkNotNullParameter(mapInstance, "$mapInstance");
        Intrinsics.checkNotNullParameter(moveCameraTo, "$moveCameraTo");
        Object systemService = activity.getSystemService("clipboard");
        Intrinsics.checkNotNull(systemService, "null cannot be cast to non-null type android.content.ClipboardManager");
        ClipData primaryClip = ((ClipboardManager) systemService).getPrimaryClip();
        if (primaryClip != null && primaryClip.getItemCount() > 0) {
            CharSequence text = primaryClip.getItemAt(0).getText();
            if (text == null || (obj = text.toString()) == null || (str = StringsKt.trim((CharSequence) obj).toString()) == null) {
                str = "";
            }
            List list = SequencesKt.toList(Regex.findAll$default(new Regex("(-?\\d+\\.\\d+)"), str, 0, 2, null));
            if (list.size() >= 2) {
                double parseDouble = Double.parseDouble(((MatchResult) list.get(0)).getValue());
                double parseDouble2 = Double.parseDouble(((MatchResult) list.get(1)).getValue());
                if (Math.abs(parseDouble) > 90.0d && Math.abs(parseDouble2) <= 90.0d) {
                    parseDouble = parseDouble2;
                    parseDouble2 = parseDouble;
                }
                latInput.setText(String.valueOf(parseDouble));
                lngInput.setText(String.valueOf(parseDouble2));
                blindLat.element = parseDouble;
                blindLng.element = parseDouble2;
                if (mapInstance.element != 0) {
                    moveCameraTo.invoke(Double.valueOf(parseDouble), Double.valueOf(parseDouble2), Float.valueOf(18.0f));
                    Toast.makeText(activity, "坐标已粘贴并锁定！", 0).show();
                    return;
                } else {
                    Toast.makeText(activity, "坐标已粘入面板", 0).show();
                    return;
                }
            }
            Toast.makeText(activity, "剪贴板中未找到有效的经纬度", 0).show();
            return;
        }
        Toast.makeText(activity, "剪贴板为空", 0).show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$62$lambda$61(Function0 getCenterCoordinate, Activity activity, View view) {
        Intrinsics.checkNotNullParameter(getCenterCoordinate, "$getCenterCoordinate");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Pair pair = (Pair) getCenterCoordinate.invoke();
        if (pair != null) {
            Config.INSTANCE.setCustomLocation(((Number) pair.getFirst()).doubleValue(), ((Number) pair.getSecond()).doubleValue(), activity);
            MapHelper.INSTANCE.showAddFavoriteDialog(activity, new Function0<Unit>() { // from class: com.bood.hook.MapOverlay$showMap$btnAddFav$1$3$1
                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2() {
                }

                @Override // kotlin.jvm.functions.Function0
                public /* bridge */ /* synthetic */ Unit invoke() {
                    invoke2();
                    return Unit.INSTANCE;
                }
            });
        } else {
            Toast.makeText(activity, "请先搜索或输入坐标", 0).show();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$66$lambda$65(final Activity activity, final Ref.DoubleRef blindLat, final Ref.DoubleRef blindLng, final Ref.ObjectRef mapInstance, final Function3 moveCameraTo, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(blindLat, "$blindLat");
        Intrinsics.checkNotNullParameter(blindLng, "$blindLng");
        Intrinsics.checkNotNullParameter(mapInstance, "$mapInstance");
        Intrinsics.checkNotNullParameter(moveCameraTo, "$moveCameraTo");
        MapHelper.INSTANCE.showFavoriteListDialog(activity, new Function2<Double, Double, Unit>() { // from class: com.bood.hook.MapOverlay$showMap$btnListFav$1$3$1
            /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
            /* JADX WARN: Multi-variable type inference failed */
            {
                super(2);
            }

            @Override // kotlin.jvm.functions.Function2
            public /* bridge */ /* synthetic */ Unit invoke(Double d, Double d2) {
                invoke(d.doubleValue(), d2.doubleValue());
                return Unit.INSTANCE;
            }

            public final void invoke(double d, double d2) {
                Ref.DoubleRef.this.element = d;
                blindLng.element = d2;
                if (mapInstance.element != null) {
                    moveCameraTo.invoke(Double.valueOf(d), Double.valueOf(d2), Float.valueOf(18.0f));
                } else {
                    Toast.makeText(activity, "坐标已提取，点击确认", 0).show();
                }
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$72$lambda$71(Function0 getCenterCoordinate, Activity activity, Function0 closeMapOverlay, View view) {
        Intrinsics.checkNotNullParameter(getCenterCoordinate, "$getCenterCoordinate");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(closeMapOverlay, "$closeMapOverlay");
        Pair pair = (Pair) getCenterCoordinate.invoke();
        if (pair != null) {
            Activity activity2 = activity;
            Config.INSTANCE.setCustomLocation(((Number) pair.getFirst()).doubleValue(), ((Number) pair.getSecond()).doubleValue(), activity2);
            activity.getSharedPreferences("llhook_blued_local_v2", 0).edit().putString("custom_lat", String.valueOf(((Number) pair.getFirst()).doubleValue())).putString("custom_lng", String.valueOf(((Number) pair.getSecond()).doubleValue())).putLong("master_timestamp", System.currentTimeMillis()).apply();
            MapHelper.INSTANCE.pushOfflineLocation(activity2, ((Number) pair.getFirst()).doubleValue(), ((Number) pair.getSecond()).doubleValue());
            Intent intent = new Intent("com.bood.hook.MAIN_SYNC_PUSH");
            intent.putExtra("key", "custom_lat");
            intent.putExtra("value", String.valueOf(((Number) pair.getFirst()).doubleValue()));
            activity.sendBroadcast(intent);
            Intent intent2 = new Intent("com.bood.hook.MAIN_SYNC_PUSH");
            intent2.putExtra("key", "custom_lng");
            intent2.putExtra("value", String.valueOf(((Number) pair.getSecond()).doubleValue()));
            activity.sendBroadcast(intent2);
            Toast.makeText(activity2, "已定位", 1).show();
            closeMapOverlay.invoke();
            return;
        }
        Toast.makeText(activity, "获取坐标失败！请手动搜索或输入", 0).show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$80$lambda$79(Activity activity, double d, double d2, Function0 closeMapOverlay, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(closeMapOverlay, "$closeMapOverlay");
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
        Toast.makeText(activity2, " 已成功将位置锁定至目标附近！", 1).show();
        closeMapOverlay.invoke();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showMap$lambda$84$lambda$83(Function0 closeMapOverlay, View view) {
        Intrinsics.checkNotNullParameter(closeMapOverlay, "$closeMapOverlay");
        closeMapOverlay.invoke();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final int dp2px(Context context, float dp) {
        return (int) TypedValue.applyDimension(1, dp, context.getResources().getDisplayMetrics());
    }
}
