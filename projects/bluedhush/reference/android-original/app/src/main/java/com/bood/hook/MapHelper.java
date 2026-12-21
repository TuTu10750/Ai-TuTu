package com.bood.hook;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Context;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.util.TypedValue;
import android.view.View;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.core.app.NotificationCompat;
import androidx.core.view.ViewCompat;
import androidx.vectordrawable.graphics.drawable.PathInterpolatorCompat;
import java.io.BufferedReader;
import java.io.File;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.Reader;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLConnection;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.io.CloseableKt;
import kotlin.io.FilesKt;
import kotlin.io.TextStreamsKt;
import kotlin.jvm.functions.Function0;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.functions.Function2;
import kotlin.jvm.internal.Intrinsics;
import kotlin.jvm.internal.Ref;
import kotlin.text.Charsets;
import kotlin.text.StringsKt;
import org.json.JSONArray;
import org.json.JSONObject;

/* compiled from: MapHelper.kt */
@Metadata(d1 = {"\u0000r\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0010\b\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0007\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u000b\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0002\n\u0000\n\u0002\u0010\u0006\n\u0002\b\u0005\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0018\u0002\n\u0002\b\u0003\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0018\u0010\u0003\u001a\u00020\u00042\u0006\u0010\u0005\u001a\u00020\u00062\u0006\u0010\u0007\u001a\u00020\bH\u0002J\u000e\u0010\t\u001a\u00020\n2\u0006\u0010\u0005\u001a\u00020\u0006J\u0018\u0010\u000b\u001a\n \r*\u0004\u0018\u00010\f0\f2\u0006\u0010\u0005\u001a\u00020\u0006H\u0002J\u0010\u0010\u000e\u001a\u00020\u000f2\u0006\u0010\u0005\u001a\u00020\u0006H\u0002J\u0010\u0010\u0010\u001a\u00020\u00112\u0006\u0010\u0005\u001a\u00020\u0006H\u0002J\u0010\u0010\u0012\u001a\u00020\u00132\u0006\u0010\u0005\u001a\u00020\u0006H\u0002J\u0010\u0010\u0014\u001a\u0004\u0018\u00010\u00152\u0006\u0010\u0005\u001a\u00020\u0006J\u001e\u0010\u0016\u001a\u00020\u00172\u0006\u0010\u0005\u001a\u00020\u00062\u0006\u0010\u0018\u001a\u00020\u00192\u0006\u0010\u001a\u001a\u00020\u0019J\u0016\u0010\u001b\u001a\u00020\u00172\u0006\u0010\u0005\u001a\u00020\u00062\u0006\u0010\u001c\u001a\u00020\nJ2\u0010\u001d\u001a\u00020\u00172\u0006\u0010\u001e\u001a\u00020\u001f2\u0006\u0010 \u001a\u00020\u000f2\u0006\u0010!\u001a\u00020\u000f2\u0012\u0010\"\u001a\u000e\u0012\u0004\u0012\u00020\n\u0012\u0004\u0012\u00020\u00170#J\u001c\u0010$\u001a\u00020\u00172\u0006\u0010\u001e\u001a\u00020\u001f2\f\u0010%\u001a\b\u0012\u0004\u0012\u00020\u00170&J(\u0010'\u001a\u00020\u00172\u0006\u0010\u001e\u001a\u00020\u001f2\u0018\u0010(\u001a\u0014\u0012\u0004\u0012\u00020\u0019\u0012\u0004\u0012\u00020\u0019\u0012\u0004\u0012\u00020\u00170)J$\u0010*\u001a\u00020\u00172\u0006\u0010\u0005\u001a\u00020\u00062\u0012\u0010+\u001a\u000e\u0012\u0004\u0012\u00020\u0015\u0012\u0004\u0012\u00020\u00170#H\u0002¨\u0006,"}, d2 = {"Lcom/bood/hook/MapHelper;", "", "()V", "dp2px", "", "context", "Landroid/content/Context;", "dp", "", "getFavArray", "Lorg/json/JSONArray;", "getPrefs", "Landroid/content/SharedPreferences;", "kotlin.jvm.PlatformType", "getSyncAction", "", "getSyncDir", "Ljava/io/File;", "isDarkMode", "", "pullOfflineData", "Lorg/json/JSONObject;", "pushOfflineLocation", "", "lat", "", "lng", "saveFavArray", "array", "searchAMapSuggestionOnline", "activity", "Landroid/app/Activity;", "query", "apiKey", "onSuccess", "Lkotlin/Function1;", "showAddFavoriteDialog", "onLocationSaved", "Lkotlin/Function0;", "showFavoriteListDialog", "onLocationSelected", "Lkotlin/Function2;", "updateSyncFile", "block", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class MapHelper {
    public static final MapHelper INSTANCE = new MapHelper();

    private MapHelper() {
    }

    private final boolean isDarkMode(Context context) {
        return (context.getResources().getConfiguration().uiMode & 48) == 32;
    }

    private final SharedPreferences getPrefs(Context context) {
        Config config = Config.INSTANCE;
        String packageName = context.getPackageName();
        Intrinsics.checkNotNullExpressionValue(packageName, "getPackageName(...)");
        return context.getSharedPreferences(config.isTargetPackage(packageName) ? "llhook_blued_local_v2" : "llhook_settings", 0);
    }

    private final String getSyncAction(Context context) {
        Config config = Config.INSTANCE;
        String packageName = context.getPackageName();
        Intrinsics.checkNotNullExpressionValue(packageName, "getPackageName(...)");
        return config.isTargetPackage(packageName) ? "com.bood.hook.MAIN_SYNC_PUSH" : "com.bood.hook.SYNC_PUSH";
    }

    private final File getSyncDir(Context context) {
        File file = new File(context.getExternalFilesDir(null), ".llhook_blued");
        if (!file.exists()) {
            file.mkdirs();
        }
        return file;
    }

    private final void updateSyncFile(Context context, Function1<? super JSONObject, Unit> block) {
        try {
            File file = new File(getSyncDir(context), "llhook_sync.json");
            JSONObject jSONObject = file.exists() ? new JSONObject(FilesKt.readText$default(file, null, 1, null)) : new JSONObject();
            block.invoke(jSONObject);
            jSONObject.put("ts", System.currentTimeMillis());
            String jSONObject2 = jSONObject.toString();
            Intrinsics.checkNotNullExpressionValue(jSONObject2, "toString(...)");
            FilesKt.writeText$default(file, jSONObject2, null, 2, null);
        } catch (Exception unused) {
        }
    }

    public final void pushOfflineLocation(Context context, final double lat, final double lng) {
        Intrinsics.checkNotNullParameter(context, "context");
        updateSyncFile(context, new Function1<JSONObject, Unit>() { // from class: com.bood.hook.MapHelper$pushOfflineLocation$1
            /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
            {
                super(1);
            }

            @Override // kotlin.jvm.functions.Function1
            public /* bridge */ /* synthetic */ Unit invoke(JSONObject jSONObject) {
                invoke2(jSONObject);
                return Unit.INSTANCE;
            }

            /* renamed from: invoke, reason: avoid collision after fix types in other method */
            public final void invoke2(JSONObject it) {
                Intrinsics.checkNotNullParameter(it, "it");
                it.put("lat", lat);
                it.put("lng", lng);
            }
        });
    }

    public final JSONObject pullOfflineData(Context context) {
        Intrinsics.checkNotNullParameter(context, "context");
        try {
            File file = new File(getSyncDir(context), "llhook_sync.json");
            if (file.exists()) {
                return new JSONObject(FilesKt.readText$default(file, null, 1, null));
            }
        } catch (Exception unused) {
        }
        return null;
    }

    public final JSONArray getFavArray(Context context) {
        Intrinsics.checkNotNullParameter(context, "context");
        String string = getPrefs(context).getString("fav_locations", "[]");
        try {
            return new JSONArray(string != null ? string : "[]");
        } catch (Exception unused) {
            return new JSONArray();
        }
    }

    public final void saveFavArray(Context context, final JSONArray array) {
        Intrinsics.checkNotNullParameter(context, "context");
        Intrinsics.checkNotNullParameter(array, "array");
        getPrefs(context).edit().putString("fav_locations", array.toString()).apply();
        Intent intent = new Intent(getSyncAction(context));
        intent.putExtra("key", "fav_locations");
        intent.putExtra("value", array.toString());
        context.sendBroadcast(intent);
        updateSyncFile(context, new Function1<JSONObject, Unit>() { // from class: com.bood.hook.MapHelper$saveFavArray$1
            /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
            {
                super(1);
            }

            @Override // kotlin.jvm.functions.Function1
            public /* bridge */ /* synthetic */ Unit invoke(JSONObject jSONObject) {
                invoke2(jSONObject);
                return Unit.INSTANCE;
            }

            /* renamed from: invoke, reason: avoid collision after fix types in other method */
            public final void invoke2(JSONObject it) {
                Intrinsics.checkNotNullParameter(it, "it");
                it.put("favs", array);
            }
        });
    }

    public final void searchAMapSuggestionOnline(final Activity activity, final String query, final String apiKey, final Function1<? super JSONArray, Unit> onSuccess) {
        Intrinsics.checkNotNullParameter(activity, "activity");
        Intrinsics.checkNotNullParameter(query, "query");
        Intrinsics.checkNotNullParameter(apiKey, "apiKey");
        Intrinsics.checkNotNullParameter(onSuccess, "onSuccess");
        new Thread(new Runnable() { // from class: com.bood.hook.MapHelper$$ExternalSyntheticLambda6
            @Override // java.lang.Runnable
            public final void run() {
                MapHelper.searchAMapSuggestionOnline$lambda$5(query, apiKey, activity, onSuccess);
            }
        }).start();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void searchAMapSuggestionOnline$lambda$5(String query, String apiKey, Activity activity, final Function1 onSuccess) {
        final JSONArray optJSONArray;
        Intrinsics.checkNotNullParameter(query, "$query");
        Intrinsics.checkNotNullParameter(apiKey, "$apiKey");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(onSuccess, "$onSuccess");
        try {
            URLConnection openConnection = new URL("https://restapi.amap.com/v3/assistant/inputtips?keywords=" + query + "&key=" + apiKey).openConnection();
            Intrinsics.checkNotNull(openConnection, "null cannot be cast to non-null type java.net.HttpURLConnection");
            HttpURLConnection httpURLConnection = (HttpURLConnection) openConnection;
            httpURLConnection.setRequestMethod("GET");
            httpURLConnection.setConnectTimeout(PathInterpolatorCompat.MAX_NUM_POINTS);
            if (httpURLConnection.getResponseCode() == 200) {
                InputStream inputStream = httpURLConnection.getInputStream();
                Intrinsics.checkNotNullExpressionValue(inputStream, "getInputStream(...)");
                Reader inputStreamReader = new InputStreamReader(inputStream, Charsets.UTF_8);
                BufferedReader bufferedReader = inputStreamReader instanceof BufferedReader ? (BufferedReader) inputStreamReader : new BufferedReader(inputStreamReader, 8192);
                try {
                    String readText = TextStreamsKt.readText(bufferedReader);
                    CloseableKt.closeFinally(bufferedReader, null);
                    JSONObject jSONObject = new JSONObject(readText);
                    if (Intrinsics.areEqual(jSONObject.optString(NotificationCompat.CATEGORY_STATUS), "1") && (optJSONArray = jSONObject.optJSONArray("tips")) != null) {
                        activity.runOnUiThread(new Runnable() { // from class: com.bood.hook.MapHelper$$ExternalSyntheticLambda1
                            @Override // java.lang.Runnable
                            public final void run() {
                                MapHelper.searchAMapSuggestionOnline$lambda$5$lambda$2(Function1.this, optJSONArray);
                            }
                        });
                        return;
                    }
                } finally {
                }
            }
            activity.runOnUiThread(new Runnable() { // from class: com.bood.hook.MapHelper$$ExternalSyntheticLambda2
                @Override // java.lang.Runnable
                public final void run() {
                    MapHelper.searchAMapSuggestionOnline$lambda$5$lambda$3(Function1.this);
                }
            });
        } catch (Exception unused) {
            activity.runOnUiThread(new Runnable() { // from class: com.bood.hook.MapHelper$$ExternalSyntheticLambda3
                @Override // java.lang.Runnable
                public final void run() {
                    MapHelper.searchAMapSuggestionOnline$lambda$5$lambda$4(Function1.this);
                }
            });
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void searchAMapSuggestionOnline$lambda$5$lambda$2(Function1 onSuccess, JSONArray jSONArray) {
        Intrinsics.checkNotNullParameter(onSuccess, "$onSuccess");
        Intrinsics.checkNotNull(jSONArray);
        onSuccess.invoke(jSONArray);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void searchAMapSuggestionOnline$lambda$5$lambda$3(Function1 onSuccess) {
        Intrinsics.checkNotNullParameter(onSuccess, "$onSuccess");
        onSuccess.invoke(new JSONArray());
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void searchAMapSuggestionOnline$lambda$5$lambda$4(Function1 onSuccess) {
        Intrinsics.checkNotNullParameter(onSuccess, "$onSuccess");
        onSuccess.invoke(new JSONArray());
    }

    public final void showAddFavoriteDialog(final Activity activity, final Function0<Unit> onLocationSaved) {
        Intrinsics.checkNotNullParameter(activity, "activity");
        Intrinsics.checkNotNullParameter(onLocationSaved, "onLocationSaved");
        Activity activity2 = activity;
        boolean isDarkMode = isDarkMode(activity2);
        int i = isDarkMode ? -1 : ViewCompat.MEASURED_STATE_MASK;
        int parseColor = isDarkMode ? Color.parseColor("#B0B0B0") : -7829368;
        if (isDarkMode) {
            Color.parseColor("#2B2B2B");
        }
        final EditText editText = new EditText(activity2);
        editText.setHint("输入收藏名称 (如: 三里屯)");
        editText.setPadding(50, 50, 50, 50);
        editText.setTextColor(i);
        editText.setHintTextColor(parseColor);
        DialogTheme.INSTANCE.style(DialogTheme.INSTANCE.builder(activity2).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "收藏当前位置", "为当前坐标取一个易记的名称")).setView(editText).setPositiveButton("保存", new DialogInterface.OnClickListener() { // from class: com.bood.hook.MapHelper$$ExternalSyntheticLambda0
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i2) {
                MapHelper.showAddFavoriteDialog$lambda$8(editText, activity, onLocationSaved, dialogInterface, i2);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show());
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showAddFavoriteDialog$lambda$8(EditText input, Activity activity, Function0 onLocationSaved, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(input, "$input");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(onLocationSaved, "$onLocationSaved");
        String obj = StringsKt.trim((CharSequence) input.getText().toString()).toString();
        if (obj.length() > 0) {
            MapHelper mapHelper = INSTANCE;
            Activity activity2 = activity;
            JSONArray favArray = mapHelper.getFavArray(activity2);
            double customLat = Config.INSTANCE.getCustomLat(activity2);
            double customLng = Config.INSTANCE.getCustomLng(activity2);
            JSONObject jSONObject = new JSONObject();
            jSONObject.put("name", obj);
            jSONObject.put("lat", customLat);
            jSONObject.put("lng", customLng);
            favArray.put(jSONObject);
            mapHelper.saveFavArray(activity2, favArray);
            Toast.makeText(activity2, "收藏成功！", 0).show();
            onLocationSaved.invoke();
        }
    }

    /* JADX WARN: Multi-variable type inference failed */
    /* JADX WARN: Type inference failed for: r0v6, types: [T, android.app.AlertDialog] */
    public final void showFavoriteListDialog(final Activity activity, final Function2<? super Double, ? super Double, Unit> onLocationSelected) {
        int i;
        Intrinsics.checkNotNullParameter(activity, "activity");
        Intrinsics.checkNotNullParameter(onLocationSelected, "onLocationSelected");
        Activity activity2 = activity;
        final JSONArray favArray = getFavArray(activity2);
        if (favArray.length() == 0) {
            Toast.makeText(activity2, "暂无收藏，请先点击【收藏当前】", 0).show();
            return;
        }
        boolean isDarkMode = isDarkMode(activity2);
        int i2 = isDarkMode ? -1 : -16777216;
        int parseColor = isDarkMode ? Color.parseColor("#B0B0B0") : -7829368;
        int parseColor2 = isDarkMode ? Color.parseColor("#2B2B2B") : -1;
        int parseColor3 = Color.parseColor(isDarkMode ? "#444444" : "#E0E0E0");
        LinearLayout linearLayout = new LinearLayout(activity2);
        linearLayout.setOrientation(1);
        MapHelper mapHelper = INSTANCE;
        linearLayout.setPadding(mapHelper.dp2px(activity2, 40.0f), mapHelper.dp2px(activity2, 10.0f), mapHelper.dp2px(activity2, 40.0f), mapHelper.dp2px(activity2, 20.0f));
        linearLayout.setBackgroundColor(parseColor2);
        ScrollView scrollView = new ScrollView(activity2);
        scrollView.addView(linearLayout);
        final Ref.ObjectRef objectRef = new Ref.ObjectRef();
        int length = favArray.length();
        int i3 = 0;
        while (i3 < length) {
            JSONObject jSONObject = favArray.getJSONObject(i3);
            final String string = jSONObject.getString("name");
            int i4 = length;
            final int i5 = i3;
            final double d = jSONObject.getDouble("lat");
            LinearLayout linearLayout2 = linearLayout;
            final double d2 = jSONObject.getDouble("lng");
            LinearLayout linearLayout3 = new LinearLayout(activity2);
            linearLayout3.setOrientation(1);
            MapHelper mapHelper2 = INSTANCE;
            int i6 = parseColor3;
            linearLayout3.setPadding(0, mapHelper2.dp2px(activity2, 30.0f), 0, mapHelper2.dp2px(activity2, 30.0f));
            TextView textView = new TextView(activity2);
            textView.setText("📍 " + string);
            textView.setTextSize(16.0f);
            textView.setTextColor(i2);
            textView.setTypeface(null, 1);
            linearLayout3.addView(textView);
            TextView textView2 = new TextView(activity2);
            textView2.setText(d + ", " + d2);
            textView2.setTextSize(12.0f);
            textView2.setTextColor(parseColor);
            textView2.setPadding(mapHelper2.dp2px(activity2, 15.0f), mapHelper2.dp2px(activity2, 10.0f), 0, 0);
            linearLayout3.addView(textView2);
            ScrollView scrollView2 = scrollView;
            int i7 = parseColor;
            int i8 = i2;
            linearLayout3.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.MapHelper$$ExternalSyntheticLambda4
                @Override // android.view.View.OnClickListener
                public final void onClick(View view) {
                    MapHelper.showFavoriteListDialog$lambda$16$lambda$13(Function2.this, d, d2, activity, string, objectRef, view);
                }
            });
            linearLayout3.setOnLongClickListener(new View.OnLongClickListener() { // from class: com.bood.hook.MapHelper$$ExternalSyntheticLambda5
                @Override // android.view.View.OnLongClickListener
                public final boolean onLongClick(View view) {
                    boolean showFavoriteListDialog$lambda$16$lambda$15;
                    showFavoriteListDialog$lambda$16$lambda$15 = MapHelper.showFavoriteListDialog$lambda$16$lambda$15(activity, string, favArray, i5, objectRef, onLocationSelected, view);
                    return showFavoriteListDialog$lambda$16$lambda$15;
                }
            });
            linearLayout2.addView(linearLayout3);
            if (i5 < favArray.length() - 1) {
                View view = new View(activity2);
                i = i6;
                view.setBackgroundColor(i);
                view.setLayoutParams(new LinearLayout.LayoutParams(-1, 2));
                linearLayout2.addView(view);
            } else {
                i = i6;
            }
            i3 = i5 + 1;
            parseColor3 = i;
            linearLayout = linearLayout2;
            length = i4;
            scrollView = scrollView2;
            parseColor = i7;
            i2 = i8;
        }
        objectRef.element = DialogTheme.INSTANCE.builder(activity2).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "坐标收藏夹", "点击切换 · 长按删除")).setView(scrollView).setNegativeButton("关闭", (DialogInterface.OnClickListener) null).show();
        DialogTheme.INSTANCE.style((AlertDialog) objectRef.element);
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Multi-variable type inference failed */
    public static final void showFavoriteListDialog$lambda$16$lambda$13(Function2 onLocationSelected, double d, double d2, Activity activity, String str, Ref.ObjectRef dialog, View view) {
        Intrinsics.checkNotNullParameter(onLocationSelected, "$onLocationSelected");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(dialog, "$dialog");
        onLocationSelected.invoke(Double.valueOf(d), Double.valueOf(d2));
        Toast.makeText(activity, "已切换到: " + str, 0).show();
        AlertDialog alertDialog = (AlertDialog) dialog.element;
        if (alertDialog != null) {
            alertDialog.dismiss();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean showFavoriteListDialog$lambda$16$lambda$15(final Activity activity, String str, final JSONArray favArray, final int i, final Ref.ObjectRef dialog, final Function2 onLocationSelected, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(favArray, "$favArray");
        Intrinsics.checkNotNullParameter(dialog, "$dialog");
        Intrinsics.checkNotNullParameter(onLocationSelected, "$onLocationSelected");
        Activity activity2 = activity;
        DialogTheme.INSTANCE.style(DialogTheme.INSTANCE.builder(activity2).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "删除收藏", "确认删除以下坐标？")).setMessage(str).setPositiveButton("删除", new DialogInterface.OnClickListener() { // from class: com.bood.hook.MapHelper$$ExternalSyntheticLambda7
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i2) {
                MapHelper.showFavoriteListDialog$lambda$16$lambda$15$lambda$14(favArray, i, activity, dialog, onLocationSelected, dialogInterface, i2);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show());
        return true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Multi-variable type inference failed */
    public static final void showFavoriteListDialog$lambda$16$lambda$15$lambda$14(JSONArray favArray, int i, Activity activity, Ref.ObjectRef dialog, Function2 onLocationSelected, DialogInterface dialogInterface, int i2) {
        Intrinsics.checkNotNullParameter(favArray, "$favArray");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(dialog, "$dialog");
        Intrinsics.checkNotNullParameter(onLocationSelected, "$onLocationSelected");
        favArray.remove(i);
        MapHelper mapHelper = INSTANCE;
        Activity activity2 = activity;
        mapHelper.saveFavArray(activity2, favArray);
        Toast.makeText(activity2, "已删除", 0).show();
        AlertDialog alertDialog = (AlertDialog) dialog.element;
        if (alertDialog != null) {
            alertDialog.dismiss();
        }
        mapHelper.showFavoriteListDialog(activity, onLocationSelected);
    }

    private final int dp2px(Context context, float dp) {
        return (int) TypedValue.applyDimension(1, dp, context.getResources().getDisplayMetrics());
    }
}
