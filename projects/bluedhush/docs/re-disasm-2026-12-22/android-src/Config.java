package com.bood.hook;

import android.app.AndroidAppHelper;
import android.app.Application;
import android.content.ContentValues;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.database.Cursor;
import android.net.Uri;
import androidx.constraintlayout.widget.ConstraintLayout;
import de.robv.android.xposed.XSharedPreferences;
import java.util.Set;
import kotlin.Metadata;
import kotlin.Unit;
import kotlin.collections.SetsKt;
import kotlin.io.CloseableKt;
import kotlin.jvm.internal.Intrinsics;
import kotlin.text.StringsKt;

/* compiled from: Config.kt */
@Metadata(d1 = {"\u0000:\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0004\n\u0002\u0010\"\n\u0002\b\t\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0010\u0006\n\u0002\b\u0006\n\u0002\u0010\u000b\n\u0000\n\u0002\u0010\u0002\n\u0002\b\u0012\bÆ\u0002\u0018\u00002\u00020\u0001:\u00011B\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0012\u0010\u0011\u001a\u00020\u00042\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013J\u0012\u0010\u0014\u001a\u00020\u00042\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013J\u0016\u0010\u0015\u001a\u0004\u0018\u00010\u00132\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013H\u0002J\u0012\u0010\u0016\u001a\u00020\u00172\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013J\u0012\u0010\u0018\u001a\u00020\u00172\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013J\u0012\u0010\u0019\u001a\u00020\u00042\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013J$\u0010\u001a\u001a\u00020\u00042\u0006\u0010\u001b\u001a\u00020\u00042\u0006\u0010\u001c\u001a\u00020\u00042\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013H\u0002J\u0012\u0010\u001d\u001a\u00020\u001e2\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013J\u0006\u0010\u001f\u001a\u00020 J\u001a\u0010!\u001a\u00020\u001e2\u0006\u0010\"\u001a\u00020\u00042\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013J\u000e\u0010#\u001a\u00020\u001e2\u0006\u0010$\u001a\u00020\u0004J\u001a\u0010%\u001a\u00020 2\u0006\u0010\u001b\u001a\u00020\u00042\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013J\u001a\u0010&\u001a\u00020 2\u0006\u0010'\u001a\u00020\u00042\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013J\"\u0010(\u001a\u00020 2\u0006\u0010)\u001a\u00020\u00172\u0006\u0010*\u001a\u00020\u00172\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013J\u001a\u0010+\u001a\u00020 2\u0006\u0010,\u001a\u00020\u00042\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013J\"\u0010-\u001a\u00020 2\u0006\u0010\"\u001a\u00020\u00042\u0006\u0010.\u001a\u00020\u001e2\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013J$\u0010/\u001a\u00020 2\u0006\u0010\u001b\u001a\u00020\u00042\u0006\u00100\u001a\u00020\u00042\n\b\u0002\u0010\u0012\u001a\u0004\u0018\u00010\u0013H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0007\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u0017\u0010\b\u001a\b\u0012\u0004\u0012\u00020\u00040\t¢\u0006\b\n\u0000\u001a\u0004\b\n\u0010\u000bR\u001a\u0010\f\u001a\u00020\u0004X\u0086\u000e¢\u0006\u000e\n\u0000\u001a\u0004\b\r\u0010\u000e\"\u0004\b\u000f\u0010\u0010¨\u00062"}, d2 = {"Lcom/bood/hook/Config;", "", "()V", "AUTHORITY", "", "LOCAL_PREFS", "PACKAGE_NAME", "PREF_NAME", "SUPPORTED_PACKAGES", "", "getSUPPORTED_PACKAGES", "()Ljava/util/Set;", "currentTargetPackage", "getCurrentTargetPackage", "()Ljava/lang/String;", "setCurrentTargetPackage", "(Ljava/lang/String;)V", "getApiKey", "ctx", "Landroid/content/Context;", "getAuthToken", "getContext", "getCustomLat", "", "getCustomLng", "getCustomSavePath", "getValue", "key", "defaultValue", "hasCustomSavePath", "", "invalidateCache", "", "isFeatureEnabled", "prefKey", "isTargetPackage", "packageName", "setApiKey", "setAuthToken", "token", "setCustomLocation", "lat", "lng", "setCustomSavePath", "path", "setFeatureEnabled", "enabled", "setValue", "value", "TargetClasses", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: classes.dex */
public final class Config {
    private static final String AUTHORITY = "content://com.bood.hook.settings";
    private static final String LOCAL_PREFS = "llhook_blued_local_v2";
    private static final String PACKAGE_NAME = "com.bood.hook";
    private static final String PREF_NAME = "llhook_settings";
    public static final Config INSTANCE = new Config();
    private static final Set<String> SUPPORTED_PACKAGES = SetsKt.setOf((Object[]) new String[]{"com.soft.blued", "com.danlan.xiaolan"});
    private static volatile String currentTargetPackage = "com.soft.blued";

    public final void invalidateCache() {
    }

    private Config() {
    }

    public final Set<String> getSUPPORTED_PACKAGES() {
        return SUPPORTED_PACKAGES;
    }

    public final String getCurrentTargetPackage() {
        return currentTargetPackage;
    }

    public final void setCurrentTargetPackage(String str) {
        Intrinsics.checkNotNullParameter(str, "<set-?>");
        currentTargetPackage = str;
    }

    public final boolean isTargetPackage(String packageName) {
        Intrinsics.checkNotNullParameter(packageName, "packageName");
        return SUPPORTED_PACKAGES.contains(packageName);
    }

    /* compiled from: Config.kt */
    @Metadata(d1 = {"\u0000\u0014\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0002\b\u0002\n\u0002\u0010\u000e\n\u0002\b\u0012\bÆ\u0002\u0018\u00002\u00020\u0001B\u0007\b\u0002¢\u0006\u0002\u0010\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u0006\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u0007\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\b\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\t\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\n\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u000b\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\f\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\r\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u000e\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u000f\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u0010\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u0011\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u0012\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u0013\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u0014\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000R\u000e\u0010\u0015\u001a\u00020\u0004X\u0086T¢\u0006\u0002\n\u0000¨\u0006\u0016"}, d2 = {"Lcom/bood/hook/Config$TargetClasses;", "", "()V", "ABOUT_BLUED_FRAGMENT", "", "CHAT_HELPER_V4", "CHAT_MANAGER", "CHAT_WORKER", "GRPC_METHOD_DESCRIPTOR", "LOGIN_RESULT", "MINE_NEW_FRAGMENT", "MINE_PAGE_MODEL", "MSG_CHATTING_ADAPTER", "MSG_CHATTING_FRAGMENT", "MSG_CHATTING_PRESENT", "PRIVATE_PHOTO", "PUSH_MSG_PACKAGE", "SETTING_FRAGMENT", "USER_INFO", "USER_INFO_FRAGMENT_NEW", "VISITOR_LIST_ADAPTER", "VISITOR_LIST_RECYCLE_VIEW_ADAPTER", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    /* loaded from: classes.dex */
    public static final class TargetClasses {
        public static final String ABOUT_BLUED_FRAGMENT = "com.soft.blued.ui.setting.fragment.AboutBluedFragment";
        public static final String CHAT_HELPER_V4 = "com.soft.blued.ui.msg.controller.tools.ChatHelperV4";
        public static final String CHAT_MANAGER = "com.blued.android.chat.ChatManager";
        public static final String CHAT_WORKER = "com.blued.android.chat.core.worker.chat.Chat";
        public static final String GRPC_METHOD_DESCRIPTOR = "io.grpc.MethodDescriptor";
        public static final TargetClasses INSTANCE = new TargetClasses();
        public static final String LOGIN_RESULT = "com.blued.android.module.common.user.model.BluedLoginResult";
        public static final String MINE_NEW_FRAGMENT = "com.soft.blued.ui.mine.fragment.MineNewFragment";
        public static final String MINE_PAGE_MODEL = "com.soft.blued.ui.mine.model.MinePageModel";
        public static final String MSG_CHATTING_ADAPTER = "com.soft.blued.ui.msg.adapter.MsgChattingAdapter";
        public static final String MSG_CHATTING_FRAGMENT = "com.soft.blued.ui.msg.MsgChattingFragment";
        public static final String MSG_CHATTING_PRESENT = "com.soft.blued.ui.msg.presenter.MsgChattingPresent";
        public static final String PRIVATE_PHOTO = "com.soft.blued.ui.user.adapter.UserInfoPrivateAlbumAdapter";
        public static final String PUSH_MSG_PACKAGE = "com.blued.android.chat.core.pack.PushMsgPackage";
        public static final String SETTING_FRAGMENT = "com.soft.blued.ui.setting.fragment.SettingFragment";
        public static final String USER_INFO = "com.blued.android.module.common.user.model.UserInfo";
        public static final String USER_INFO_FRAGMENT_NEW = "com.soft.blued.ui.user.fragment.UserInfoFragmentNew";
        public static final String VISITOR_LIST_ADAPTER = "com.soft.blued.ui.find.adapter.VisitorListAdapter";
        public static final String VISITOR_LIST_RECYCLE_VIEW_ADAPTER = "com.soft.blued.ui.find.adapter.VisitorListRecycleViewAdapter";

        private TargetClasses() {
        }
    }

    static /* synthetic */ Context getContext$default(Config config, Context context, int i, Object obj) {
        if ((i & 1) != 0) {
            context = null;
        }
        return config.getContext(context);
    }

    private final Context getContext(Context ctx) {
        if (ctx != null) {
            return ctx;
        }
        try {
            return AndroidAppHelper.currentApplication();
        } catch (Throwable unused) {
            return null;
        }
    }

    static /* synthetic */ String getValue$default(Config config, String str, String str2, Context context, int i, Object obj) {
        if ((i & 4) != 0) {
            context = null;
        }
        return config.getValue(str, str2, context);
    }

    private final String getValue(String key, String defaultValue, Context ctx) {
        String str;
        String obj;
        String obj2;
        try {
            str = AndroidAppHelper.currentPackageName();
        } catch (Throwable unused) {
            str = "";
        }
        Intrinsics.checkNotNull(str);
        if (isTargetPackage(str)) {
            Application currentApplication = AndroidAppHelper.currentApplication();
            SharedPreferences sharedPreferences = currentApplication != null ? currentApplication.getSharedPreferences(LOCAL_PREFS, 0) : null;
            if (sharedPreferences != null && sharedPreferences.contains(key)) {
                Object obj3 = sharedPreferences.getAll().get(key);
                return (obj3 == null || (obj2 = obj3.toString()) == null) ? defaultValue : obj2;
            }
            Context context = getContext(ctx);
            if (context != null) {
                try {
                    Cursor query = context.getContentResolver().query(Uri.parse("content://com.bood.hook.settings/" + key), null, null, null, null);
                    if (query != null) {
                        Cursor cursor = query;
                        try {
                            Cursor cursor2 = cursor;
                            if (cursor2.moveToFirst()) {
                                String string = cursor2.getString(0);
                                SharedPreferences.Editor edit = sharedPreferences != null ? sharedPreferences.edit() : null;
                                if (Intrinsics.areEqual(string, "true")) {
                                    if (edit != null) {
                                        edit.putBoolean(key, true);
                                    }
                                } else if (Intrinsics.areEqual(string, "false")) {
                                    if (edit != null) {
                                        edit.putBoolean(key, false);
                                    }
                                } else if (edit != null) {
                                    edit.putString(key, string);
                                }
                                if (edit != null) {
                                    edit.apply();
                                }
                                Intrinsics.checkNotNull(string);
                                CloseableKt.closeFinally(cursor, null);
                                return string;
                            }
                            Unit unit = Unit.INSTANCE;
                            CloseableKt.closeFinally(cursor, null);
                        } finally {
                        }
                    }
                } catch (Throwable unused2) {
                }
            }
            try {
                XSharedPreferences xSharedPreferences = new XSharedPreferences(PACKAGE_NAME, PREF_NAME);
                xSharedPreferences.makeWorldReadable();
                xSharedPreferences.reload();
                if (xSharedPreferences.getAll().containsKey(key)) {
                    Object obj4 = xSharedPreferences.getAll().get(key);
                    if (obj4 != null) {
                        String obj5 = obj4.toString();
                        if (obj5 != null) {
                            return obj5;
                        }
                    }
                    return defaultValue;
                }
            } catch (Throwable unused3) {
            }
            return defaultValue;
        }
        Context context2 = getContext(ctx);
        if (context2 == null || !Intrinsics.areEqual(context2.getPackageName(), PACKAGE_NAME)) {
            return defaultValue;
        }
        Object obj6 = context2.getSharedPreferences(PREF_NAME, 1).getAll().get(key);
        return (obj6 == null || (obj = obj6.toString()) == null) ? defaultValue : obj;
    }

    static /* synthetic */ void setValue$default(Config config, String str, String str2, Context context, int i, Object obj) {
        if ((i & 4) != 0) {
            context = null;
        }
        config.setValue(str, str2, context);
    }

    private final void setValue(String key, String value, Context ctx) {
        String str;
        Context context = getContext(ctx);
        if (context == null) {
            return;
        }
        try {
            str = AndroidAppHelper.currentPackageName();
        } catch (Throwable unused) {
            str = "";
        }
        Intrinsics.checkNotNull(str);
        if (isTargetPackage(str)) {
            try {
                Application currentApplication = AndroidAppHelper.currentApplication();
                SharedPreferences.Editor edit = currentApplication.getSharedPreferences(LOCAL_PREFS, 0).edit();
                if (Intrinsics.areEqual(value, "true")) {
                    edit.putBoolean(key, true);
                } else if (Intrinsics.areEqual(value, "false")) {
                    edit.putBoolean(key, false);
                } else {
                    edit.putString(key, value);
                }
                edit.apply();
                Intent intent = new Intent("com.bood.hook.SYNC_PUSH");
                intent.setPackage(PACKAGE_NAME);
                intent.putExtra("key", key);
                intent.putExtra("value", value);
                currentApplication.sendBroadcast(intent);
                return;
            } catch (Throwable unused2) {
                return;
            }
        }
        try {
            ContentValues contentValues = new ContentValues();
            contentValues.put("value", value);
            context.getContentResolver().update(Uri.parse("content://com.bood.hook.settings/" + key), contentValues, null, null);
            Intent intent2 = new Intent("com.bood.hook.MAIN_SYNC_PUSH");
            intent2.setPackage(currentTargetPackage);
            intent2.putExtra("key", key);
            intent2.putExtra("value", value);
            context.sendBroadcast(intent2);
        } catch (Throwable th) {
            th.printStackTrace();
        }
    }

    public static /* synthetic */ boolean isFeatureEnabled$default(Config config, String str, Context context, int i, Object obj) {
        if ((i & 2) != 0) {
            context = null;
        }
        return config.isFeatureEnabled(str, context);
    }

    public final boolean isFeatureEnabled(String prefKey, Context ctx) {
        Intrinsics.checkNotNullParameter(prefKey, "prefKey");
        return Boolean.parseBoolean(getValue(prefKey, "false", ctx));
    }

    public static /* synthetic */ void setFeatureEnabled$default(Config config, String str, boolean z, Context context, int i, Object obj) {
        if ((i & 4) != 0) {
            context = null;
        }
        config.setFeatureEnabled(str, z, context);
    }

    public final void setFeatureEnabled(String prefKey, boolean enabled, Context ctx) {
        Intrinsics.checkNotNullParameter(prefKey, "prefKey");
        setValue(prefKey, String.valueOf(enabled), ctx);
    }

    public static /* synthetic */ double getCustomLat$default(Config config, Context context, int i, Object obj) {
        if ((i & 1) != 0) {
            context = null;
        }
        return config.getCustomLat(context);
    }

    public final double getCustomLat(Context ctx) {
        Double doubleOrNull = StringsKt.toDoubleOrNull(getValue("custom_lat", "39.9042", ctx));
        if (doubleOrNull != null) {
            return doubleOrNull.doubleValue();
        }
        return 39.9042d;
    }

    public static /* synthetic */ double getCustomLng$default(Config config, Context context, int i, Object obj) {
        if ((i & 1) != 0) {
            context = null;
        }
        return config.getCustomLng(context);
    }

    public final double getCustomLng(Context ctx) {
        Double doubleOrNull = StringsKt.toDoubleOrNull(getValue("custom_lng", "116.4074", ctx));
        if (doubleOrNull != null) {
            return doubleOrNull.doubleValue();
        }
        return 116.4074d;
    }

    public static /* synthetic */ void setCustomLocation$default(Config config, double d, double d2, Context context, int i, Object obj) {
        if ((i & 4) != 0) {
            context = null;
        }
        config.setCustomLocation(d, d2, context);
    }

    public final void setCustomLocation(double lat, double lng, Context ctx) {
        setValue("custom_lat", String.valueOf(lat), ctx);
        setValue("custom_lng", String.valueOf(lng), ctx);
    }

    public static /* synthetic */ String getApiKey$default(Config config, Context context, int i, Object obj) {
        if ((i & 1) != 0) {
            context = null;
        }
        return config.getApiKey(context);
    }

    public final String getApiKey(Context ctx) {
        return getValue("amap_api_key", "", ctx);
    }

    public static /* synthetic */ void setApiKey$default(Config config, String str, Context context, int i, Object obj) {
        if ((i & 2) != 0) {
            context = null;
        }
        config.setApiKey(str, context);
    }

    public final void setApiKey(String key, Context ctx) {
        Intrinsics.checkNotNullParameter(key, "key");
        setValue("amap_api_key", key, ctx);
    }

    public static /* synthetic */ String getAuthToken$default(Config config, Context context, int i, Object obj) {
        if ((i & 1) != 0) {
            context = null;
        }
        return config.getAuthToken(context);
    }

    public final String getAuthToken(Context ctx) {
        return getValue("blued_auth_token", "", ctx);
    }

    public static /* synthetic */ void setAuthToken$default(Config config, String str, Context context, int i, Object obj) {
        if ((i & 2) != 0) {
            context = null;
        }
        config.setAuthToken(str, context);
    }

    public final void setAuthToken(String token, Context ctx) {
        Intrinsics.checkNotNullParameter(token, "token");
        setValue("blued_auth_token", token, ctx);
    }

    public static /* synthetic */ String getCustomSavePath$default(Config config, Context context, int i, Object obj) {
        if ((i & 1) != 0) {
            context = null;
        }
        return config.getCustomSavePath(context);
    }

    public final String getCustomSavePath(Context ctx) {
        return getValue("custom_save_path", "", ctx);
    }

    public static /* synthetic */ void setCustomSavePath$default(Config config, String str, Context context, int i, Object obj) {
        if ((i & 2) != 0) {
            context = null;
        }
        config.setCustomSavePath(str, context);
    }

    public final void setCustomSavePath(String path, Context ctx) {
        Intrinsics.checkNotNullParameter(path, "path");
        setValue("custom_save_path", path, ctx);
    }

    public static /* synthetic */ boolean hasCustomSavePath$default(Config config, Context context, int i, Object obj) {
        if ((i & 1) != 0) {
            context = null;
        }
        return config.hasCustomSavePath(context);
    }

    public final boolean hasCustomSavePath(Context ctx) {
        return getCustomSavePath(ctx).length() > 0;
    }
}
