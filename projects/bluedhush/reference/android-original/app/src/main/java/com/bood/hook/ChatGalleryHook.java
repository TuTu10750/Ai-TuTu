package com.bood.hook;

import android.app.Activity;
import android.app.AlertDialog;
import android.app.Application;
import android.content.ContentResolver;
import android.content.Context;
import android.content.DialogInterface;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Bundle;
import android.os.Environment;
import android.os.Handler;
import android.os.Looper;
import android.provider.MediaStore;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewParent;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.core.view.ViewCompat;
import com.bood.hook.Config;
import com.github.kyuubiran.ezxhelper.utils.HookUtilsKt;
import com.github.kyuubiran.ezxhelper.utils.MethodUtilsKt;
import com.google.android.material.card.MaterialCardViewHelper;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileFilter;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.Reader;
import java.lang.reflect.Method;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLConnection;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.Date;
import java.util.Iterator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.WeakHashMap;
import kotlin.Metadata;
import kotlin.Pair;
import kotlin.TuplesKt;
import kotlin.Unit;
import kotlin.collections.ArraysKt;
import kotlin.collections.CollectionsKt;
import kotlin.comparisons.ComparisonsKt;
import kotlin.concurrent.ThreadsKt;
import kotlin.io.CloseableKt;
import kotlin.io.TextStreamsKt;
import kotlin.jvm.functions.Function0;
import kotlin.jvm.functions.Function1;
import kotlin.jvm.internal.Intrinsics;
import kotlin.jvm.internal.Ref;
import kotlin.text.Charsets;
import kotlin.text.Regex;
import kotlin.text.StringsKt;
import org.json.JSONObject;

/* compiled from: ChatGalleryHook.kt */
@Metadata(d1 = {"\u0000²\u0001\n\u0002\u0018\u0002\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\b\n\u0000\n\u0002\u0010\u000e\n\u0002\b\u0004\n\u0002\u0010#\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\"\n\u0002\b\u0002\n\u0002\u0010\u0000\n\u0002\b\u0007\n\u0002\u0010\u000b\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010%\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0002\n\u0002\u0010\u0002\n\u0000\n\u0002\u0018\u0002\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\u0006\n\u0002\u0018\u0002\n\u0002\b\u0004\n\u0002\u0018\u0002\n\u0000\n\u0002\u0010\u0007\n\u0002\b\u0003\n\u0002\u0018\u0002\n\u0002\b\b\n\u0002\u0018\u0002\n\u0002\b\n\n\u0002\u0018\u0002\n\u0002\b\u0006\n\u0002\u0018\u0002\n\u0002\b\u0015\n\u0002\u0018\u0002\n\u0002\b\u0006\bÆ\u0002\u0018\u00002\u00020\u0001:\u0002tuB\u0007\b\u0002¢\u0006\u0002\u0010\u0002J\u0010\u0010&\u001a\u00020'2\u0006\u0010(\u001a\u00020)H\u0002J\u0010\u0010*\u001a\u00020'2\u0006\u0010(\u001a\u00020)H\u0002J \u0010+\u001a\u00020\u00042\u0006\u0010,\u001a\u00020-2\u0006\u0010.\u001a\u00020\u00042\u0006\u0010/\u001a\u00020\u0004H\u0002J\u0018\u00100\u001a\u00020\u00062\u0006\u00101\u001a\u00020\u001b2\u0006\u00102\u001a\u00020\u0006H\u0002J\u001a\u00103\u001a\u0004\u0018\u0001042\u0006\u00105\u001a\u00020\u00062\u0006\u00106\u001a\u00020\u0006H\u0002J\u0018\u00107\u001a\u00020\u00042\u0006\u00108\u001a\u0002092\u0006\u0010:\u001a\u00020;H\u0002J\u0010\u0010<\u001a\u00020'2\u0006\u00108\u001a\u000209H\u0002J\u0010\u0010=\u001a\u00020'2\u0006\u0010(\u001a\u00020)H\u0002J\u001c\u0010>\u001a\u000e\u0012\u0004\u0012\u00020\u0006\u0012\u0004\u0012\u00020\u00060?2\u0006\u0010@\u001a\u00020\u0011H\u0002J:\u0010A\u001a\u00020'2\u0006\u0010(\u001a\u00020)2\b\u0010@\u001a\u0004\u0018\u00010\u00112\u0006\u0010B\u001a\u00020\u00062\u0006\u0010C\u001a\u00020\u00062\u0006\u00106\u001a\u00020\u00062\u0006\u00101\u001a\u00020\u001bH\u0002J \u0010D\u001a\u00020\"2\u0006\u0010B\u001a\u00020\u00062\u0006\u0010E\u001a\u00020\u00062\u0006\u00108\u001a\u000209H\u0002J\u001a\u0010F\u001a\u0004\u0018\u00010\f2\u0006\u0010G\u001a\u00020H2\u0006\u0010I\u001a\u00020\u0006H\u0002J\u001a\u0010J\u001a\u0004\u0018\u00010\f2\u0006\u0010K\u001a\u00020H2\u0006\u0010L\u001a\u00020\u0006H\u0002J\u0010\u0010M\u001a\u00020\u00062\u0006\u0010N\u001a\u00020\u0006H\u0002J \u0010O\u001a\u00020\u00042\u0006\u0010(\u001a\u00020)2\u0006\u0010I\u001a\u00020\u00062\u0006\u0010P\u001a\u00020\u0004H\u0002J\u0010\u0010Q\u001a\u00020\"2\u0006\u00108\u001a\u000209H\u0002J\u001a\u0010R\u001a\u0004\u0018\u00010S2\u0006\u0010T\u001a\u00020\"2\u0006\u0010U\u001a\u00020\u0004H\u0002J\u0018\u0010V\u001a\u00020'2\u0006\u0010(\u001a\u00020)2\u0006\u0010W\u001a\u00020\"H\u0002J\u0010\u0010X\u001a\u00020'2\u0006\u0010Y\u001a\u00020ZH\u0002J\u0010\u0010[\u001a\u00020'2\u0006\u0010Y\u001a\u00020ZH\u0002J\u0010\u0010\\\u001a\u00020'2\u0006\u0010(\u001a\u00020)H\u0002J\u0010\u0010]\u001a\u00020'2\u0006\u0010Y\u001a\u00020ZH\u0016J\u0010\u0010^\u001a\u00020'2\u0006\u0010(\u001a\u00020)H\u0002J\u001a\u0010_\u001a\u00020'2\u0006\u0010(\u001a\u00020)2\b\b\u0002\u0010`\u001a\u00020\u0004H\u0002J\u0010\u0010a\u001a\u00020\u00192\u0006\u00108\u001a\u000209H\u0002J\u0010\u0010b\u001a\u00020\u00192\u0006\u0010c\u001a\u000209H\u0002J\u0010\u0010d\u001a\u00020\u00192\u0006\u0010c\u001a\u000209H\u0002J\u0010\u0010e\u001a\u00020\u00062\u0006\u0010f\u001a\u00020\u0006H\u0002J\u0018\u0010g\u001a\u00020'2\u0006\u0010c\u001a\u0002092\u0006\u0010h\u001a\u00020\u0019H\u0002J\u0018\u0010i\u001a\u00020'2\u0006\u0010c\u001a\u0002092\u0006\u0010h\u001a\u00020\u0019H\u0002J\u0010\u0010j\u001a\u00020'2\u0006\u0010(\u001a\u00020)H\u0002J:\u0010k\u001a\u00020'2\u0006\u0010(\u001a\u00020)2\u0006\u0010B\u001a\u00020\u00062\u0006\u0010l\u001a\u00020$2\u0006\u00106\u001a\u00020\u00062\u0006\u00101\u001a\u00020\u001b2\b\u0010@\u001a\u0004\u0018\u00010\u0011H\u0002J\u0018\u0010m\u001a\u00020'2\u0006\u0010(\u001a\u00020)2\u0006\u0010T\u001a\u00020\"H\u0002J\u001e\u0010n\u001a\u00020'2\u0006\u0010(\u001a\u00020)2\f\u0010o\u001a\b\u0012\u0004\u0012\u00020'0pH\u0002J \u0010q\u001a\u00020'2\u0006\u0010(\u001a\u00020)2\u0006\u0010B\u001a\u00020\u00062\u0006\u0010C\u001a\u00020\u0006H\u0002J\u0010\u0010r\u001a\u00020'2\u0006\u0010s\u001a\u00020\"H\u0002R\u000e\u0010\u0003\u001a\u00020\u0004X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0005\u001a\u00020\u0006X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\u0007\u001a\u00020\u0006X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\b\u001a\u00020\u0006X\u0082T¢\u0006\u0002\n\u0000R\u000e\u0010\t\u001a\u00020\u0006X\u0082T¢\u0006\u0002\n\u0000R2\u0010\n\u001a&\u0012\f\u0012\n \r*\u0004\u0018\u00010\f0\f \r*\u0012\u0012\f\u0012\n \r*\u0004\u0018\u00010\f0\f\u0018\u00010\u000e0\u000bX\u0082\u0004¢\u0006\u0002\n\u0000R\u000e\u0010\u000f\u001a\u00020\u0006X\u0082\u000e¢\u0006\u0002\n\u0000R\u0010\u0010\u0010\u001a\u0004\u0018\u00010\u0011X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0012\u001a\u00020\u0006X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0013\u001a\u00020\u0006X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0014\u001a\u00020\u0006X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0015\u001a\u00020\u0006X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0016\u001a\u00020\u0006X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0017\u001a\u00020\u0006X\u0082\u000e¢\u0006\u0002\n\u0000R\u000e\u0010\u0018\u001a\u00020\u0019X\u0082\u000e¢\u0006\u0002\n\u0000R\u0010\u0010\u001a\u001a\u0004\u0018\u00010\u001bX\u0082\u000e¢\u0006\u0002\n\u0000R\u001a\u0010\u001c\u001a\u000e\u0012\u0004\u0012\u00020\u0006\u0012\u0004\u0012\u00020\u001e0\u001dX\u0082\u0004¢\u0006\u0002\n\u0000R\u000e\u0010\u001f\u001a\u00020 X\u0082\u0004¢\u0006\u0002\n\u0000R\u0010\u0010!\u001a\u0004\u0018\u00010\"X\u0082\u000e¢\u0006\u0002\n\u0000R\u001a\u0010#\u001a\u000e\u0012\u0004\u0012\u00020\u0006\u0012\u0004\u0012\u00020$0\u001dX\u0082\u0004¢\u0006\u0002\n\u0000R\u000e\u0010%\u001a\u00020\u0019X\u0082\u000e¢\u0006\u0002\n\u0000¨\u0006v"}, d2 = {"Lcom/bood/hook/ChatGalleryHook;", "Lcom/bood/hook/BaseHook;", "()V", "BT_IMG_RES_ID_FALLBACK", "", "KEY_GALLERY_VISIBLE", "", "KEY_USERINFO_VISIBLE", "PREFS_NAME", "TAG", "boundViews", "", "Landroid/view/View;", "kotlin.jvm.PlatformType", "", "currentAge", "currentFragmentInstance", "", "currentHeight", "currentLastOperate", "currentName", "currentRole", "currentUid", "currentWeight", "galleryIconVisible", "", "hostClassLoader", "Ljava/lang/ClassLoader;", "injectedSnapshots", "", "Lcom/bood/hook/ChatGalleryHook$InjectedSnapshot;", "mainHandler", "Landroid/os/Handler;", "rootStorageDir", "Ljava/io/File;", "userInfoCache", "Lcom/bood/hook/ChatGalleryHook$CachedUserInfo;", "userInfoVisible", "bindLongPressToBtEmotion", "", "activity", "Landroid/app/Activity;", "bindLongPressToBtImg", "calculateInSampleSize", "options", "Landroid/graphics/BitmapFactory$Options;", "reqWidth", "reqHeight", "decryptBluedData", "classLoader", "encryptedText", "doHttpGet", "Lorg/json/JSONObject;", "urlStr", "token", "dp2px", "context", "Landroid/content/Context;", "dp", "", "ensureNomedia", "exportGalleryToZip", "extractUidAndName", "Lkotlin/Pair;", "fragmentInstance", "fetchAndShowUserInfoCard", "uid", "name", "findUserDir", "safeName", "findViewByIdName", "root", "Landroid/view/ViewGroup;", "idName", "findViewByTraversal", "viewGroup", "targetIdName", "formatLastOperate", "timestamp", "getResourceIdDynamic", "fallbackId", "getRootStorageDir", "getThumbnail", "Landroid/graphics/Bitmap;", "file", "reqSize", "handleImportZipFromFile", "zipFile", "hookChatFragment", "lpparam", "Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;", "hookChattingPresentForRole", "importGalleryFromZip", "init", "injectCameraIcon", "injectRoleLabel", "retryCount", "isDarkMode", "isGalleryVisible", "ctx", "isUserInfoVisible", "parseRole", "role", "setGalleryVisible", "visible", "setUserInfoVisible", "showExportImportDialog", "showFloatingUserInfoCard", "userInfo", "showImagePreview", "showPathSelectionDialog", "onPathSet", "Lkotlin/Function0;", "showSecretGalleryDialog", "triggerMediaScan", "directory", "CachedUserInfo", "InjectedSnapshot", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
/* loaded from: /root/android-original-work/dex/classes.dex */
public final class ChatGalleryHook implements BaseHook {
    private static final int BT_IMG_RES_ID_FALLBACK = 2131362644;
    private static final String KEY_GALLERY_VISIBLE = "gallery_icon_visible";
    private static final String KEY_USERINFO_VISIBLE = "user_info_visible";
    private static final String PREFS_NAME = "llhook_chat_gallery";
    private static final String TAG = "llhook-ChatGallery";
    private static volatile Object currentFragmentInstance;
    private static boolean galleryIconVisible;
    private static volatile ClassLoader hostClassLoader;
    private static File rootStorageDir;
    private static boolean userInfoVisible;
    public static final ChatGalleryHook INSTANCE = new ChatGalleryHook();
    private static final Handler mainHandler = new Handler(Looper.getMainLooper());
    private static final Set<View> boundViews = Collections.newSetFromMap(new WeakHashMap());
    private static volatile String currentUid = "";
    private static volatile String currentName = "未命名";
    private static volatile String currentRole = "";
    private static String currentAge = "";
    private static String currentHeight = "";
    private static String currentWeight = "";
    private static String currentLastOperate = "";
    private static final Map<String, CachedUserInfo> userInfoCache = new LinkedHashMap();
    private static final Map<String, InjectedSnapshot> injectedSnapshots = new LinkedHashMap();

    private ChatGalleryHook() {
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final File getRootStorageDir(Context context) {
        if (rootStorageDir == null) {
            String customSavePath = Config.INSTANCE.getCustomSavePath(context);
            if (customSavePath.length() > 0) {
                File file = new File(customSavePath);
                if (!file.exists()) {
                    file.mkdirs();
                }
                rootStorageDir = file;
            } else {
                rootStorageDir = new File(context.getExternalFilesDir(null), ".llhook_blued");
            }
            File file2 = rootStorageDir;
            Intrinsics.checkNotNull(file2);
            if (!file2.exists()) {
                File file3 = rootStorageDir;
                Intrinsics.checkNotNull(file3);
                file3.mkdirs();
            }
        }
        File file4 = rootStorageDir;
        Intrinsics.checkNotNull(file4);
        return file4;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void ensureNomedia(Context context) {
        try {
            File rootStorageDir2 = getRootStorageDir(context);
            if (!rootStorageDir2.exists()) {
                rootStorageDir2.mkdirs();
            }
            File file = new File(rootStorageDir2, ".nomedia");
            if (file.exists()) {
                return;
            }
            file.createNewFile();
            triggerMediaScan(rootStorageDir2);
        } catch (Throwable unused) {
        }
    }

    private final void triggerMediaScan(File directory) {
        try {
            Uri contentUri = MediaStore.Files.getContentUri("external");
            String[] strArr = {directory.getAbsolutePath() + "/%"};
            Object invoke = Class.forName("android.app.ActivityThread").getMethod("currentApplication", new Class[0]).invoke(null, new Object[0]);
            Application application = invoke instanceof Application ? (Application) invoke : null;
            ContentResolver contentResolver = application != null ? application.getContentResolver() : null;
            if (contentResolver != null) {
                contentResolver.delete(contentUri, "_data LIKE ?", strArr);
                XposedBridge.log("llhook-ChatGallery: 已触发 MediaStore 清理: " + directory.getAbsolutePath());
            }
        } catch (Throwable th) {
            XposedBridge.log("llhook-ChatGallery: 触发 MediaScanner 失败: " + th.getMessage());
        }
    }

    private final int getResourceIdDynamic(Activity activity, String idName, int fallbackId) {
        int identifier = activity.getResources().getIdentifier(idName, "id", activity.getPackageName());
        return identifier != 0 ? identifier : fallbackId;
    }

    private final boolean isGalleryVisible(Context ctx) {
        try {
            return ctx.getSharedPreferences(PREFS_NAME, 0).getBoolean(KEY_GALLERY_VISIBLE, true);
        } catch (Throwable unused) {
            return true;
        }
    }

    private final void setGalleryVisible(Context ctx, boolean visible) {
        try {
            ctx.getSharedPreferences(PREFS_NAME, 0).edit().putBoolean(KEY_GALLERY_VISIBLE, visible).apply();
        } catch (Throwable unused) {
        }
    }

    private final boolean isUserInfoVisible(Context ctx) {
        try {
            return ctx.getSharedPreferences(PREFS_NAME, 0).getBoolean(KEY_USERINFO_VISIBLE, true);
        } catch (Throwable unused) {
            return true;
        }
    }

    private final void setUserInfoVisible(Context ctx, boolean visible) {
        try {
            ctx.getSharedPreferences(PREFS_NAME, 0).edit().putBoolean(KEY_USERINFO_VISIBLE, visible).apply();
        } catch (Throwable unused) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* compiled from: ChatGalleryHook.kt */
    @Metadata(d1 = {"\u0000 \n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u000e\n\u0000\n\u0002\u0010\b\n\u0002\b\u001b\n\u0002\u0010\u000b\n\u0002\b\u0004\b\u0082\b\u0018\u00002\u00020\u0001BE\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\u0006\u0010\u0004\u001a\u00020\u0005\u0012\u0006\u0010\u0006\u001a\u00020\u0005\u0012\u0006\u0010\u0007\u001a\u00020\u0005\u0012\u0006\u0010\b\u001a\u00020\u0003\u0012\u0006\u0010\t\u001a\u00020\u0003\u0012\u0006\u0010\n\u001a\u00020\u0003\u0012\u0006\u0010\u000b\u001a\u00020\u0003¢\u0006\u0002\u0010\fJ\t\u0010\u0017\u001a\u00020\u0003HÆ\u0003J\t\u0010\u0018\u001a\u00020\u0005HÆ\u0003J\t\u0010\u0019\u001a\u00020\u0005HÆ\u0003J\t\u0010\u001a\u001a\u00020\u0005HÆ\u0003J\t\u0010\u001b\u001a\u00020\u0003HÆ\u0003J\t\u0010\u001c\u001a\u00020\u0003HÆ\u0003J\t\u0010\u001d\u001a\u00020\u0003HÆ\u0003J\t\u0010\u001e\u001a\u00020\u0003HÆ\u0003JY\u0010\u001f\u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\b\b\u0002\u0010\u0004\u001a\u00020\u00052\b\b\u0002\u0010\u0006\u001a\u00020\u00052\b\b\u0002\u0010\u0007\u001a\u00020\u00052\b\b\u0002\u0010\b\u001a\u00020\u00032\b\b\u0002\u0010\t\u001a\u00020\u00032\b\b\u0002\u0010\n\u001a\u00020\u00032\b\b\u0002\u0010\u000b\u001a\u00020\u0003HÆ\u0001J\u0013\u0010 \u001a\u00020!2\b\u0010\"\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010#\u001a\u00020\u0005HÖ\u0001J\t\u0010$\u001a\u00020\u0003HÖ\u0001R\u0011\u0010\u0004\u001a\u00020\u0005¢\u0006\b\n\u0000\u001a\u0004\b\r\u0010\u000eR\u0011\u0010\u0006\u001a\u00020\u0005¢\u0006\b\n\u0000\u001a\u0004\b\u000f\u0010\u000eR\u0011\u0010\n\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u0010\u0010\u0011R\u0011\u0010\u000b\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u0012\u0010\u0011R\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u0013\u0010\u0011R\u0011\u0010\t\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u0014\u0010\u0011R\u0011\u0010\b\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u0015\u0010\u0011R\u0011\u0010\u0007\u001a\u00020\u0005¢\u0006\b\n\u0000\u001a\u0004\b\u0016\u0010\u000e¨\u0006%"}, d2 = {"Lcom/bood/hook/ChatGalleryHook$CachedUserInfo;", "", "name", "", "age", "", "height", "weight", "role", "regTime", "lastActive", "location", "(Ljava/lang/String;IIILjava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V", "getAge", "()I", "getHeight", "getLastActive", "()Ljava/lang/String;", "getLocation", "getName", "getRegTime", "getRole", "getWeight", "component1", "component2", "component3", "component4", "component5", "component6", "component7", "component8", "copy", "equals", "", "other", "hashCode", "toString", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    static final /* data */ class CachedUserInfo {
        private final int age;
        private final int height;
        private final String lastActive;
        private final String location;
        private final String name;
        private final String regTime;
        private final String role;
        private final int weight;

        /* renamed from: component1, reason: from getter */
        public final String getName() {
            return this.name;
        }

        /* renamed from: component2, reason: from getter */
        public final int getAge() {
            return this.age;
        }

        /* renamed from: component3, reason: from getter */
        public final int getHeight() {
            return this.height;
        }

        /* renamed from: component4, reason: from getter */
        public final int getWeight() {
            return this.weight;
        }

        /* renamed from: component5, reason: from getter */
        public final String getRole() {
            return this.role;
        }

        /* renamed from: component6, reason: from getter */
        public final String getRegTime() {
            return this.regTime;
        }

        /* renamed from: component7, reason: from getter */
        public final String getLastActive() {
            return this.lastActive;
        }

        /* renamed from: component8, reason: from getter */
        public final String getLocation() {
            return this.location;
        }

        public final CachedUserInfo copy(String name, int age, int height, int weight, String role, String regTime, String lastActive, String location) {
            Intrinsics.checkNotNullParameter(name, "name");
            Intrinsics.checkNotNullParameter(role, "role");
            Intrinsics.checkNotNullParameter(regTime, "regTime");
            Intrinsics.checkNotNullParameter(lastActive, "lastActive");
            Intrinsics.checkNotNullParameter(location, "location");
            return new CachedUserInfo(name, age, height, weight, role, regTime, lastActive, location);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof CachedUserInfo)) {
                return false;
            }
            CachedUserInfo cachedUserInfo = (CachedUserInfo) other;
            return Intrinsics.areEqual(this.name, cachedUserInfo.name) && this.age == cachedUserInfo.age && this.height == cachedUserInfo.height && this.weight == cachedUserInfo.weight && Intrinsics.areEqual(this.role, cachedUserInfo.role) && Intrinsics.areEqual(this.regTime, cachedUserInfo.regTime) && Intrinsics.areEqual(this.lastActive, cachedUserInfo.lastActive) && Intrinsics.areEqual(this.location, cachedUserInfo.location);
        }

        public int hashCode() {
            return (((((((((((((this.name.hashCode() * 31) + Integer.hashCode(this.age)) * 31) + Integer.hashCode(this.height)) * 31) + Integer.hashCode(this.weight)) * 31) + this.role.hashCode()) * 31) + this.regTime.hashCode()) * 31) + this.lastActive.hashCode()) * 31) + this.location.hashCode();
        }

        public String toString() {
            return "CachedUserInfo(name=" + this.name + ", age=" + this.age + ", height=" + this.height + ", weight=" + this.weight + ", role=" + this.role + ", regTime=" + this.regTime + ", lastActive=" + this.lastActive + ", location=" + this.location + ")";
        }

        public CachedUserInfo(String name, int i, int i2, int i3, String role, String regTime, String lastActive, String location) {
            Intrinsics.checkNotNullParameter(name, "name");
            Intrinsics.checkNotNullParameter(role, "role");
            Intrinsics.checkNotNullParameter(regTime, "regTime");
            Intrinsics.checkNotNullParameter(lastActive, "lastActive");
            Intrinsics.checkNotNullParameter(location, "location");
            this.name = name;
            this.age = i;
            this.height = i2;
            this.weight = i3;
            this.role = role;
            this.regTime = regTime;
            this.lastActive = lastActive;
            this.location = location;
        }

        public final String getName() {
            return this.name;
        }

        public final int getAge() {
            return this.age;
        }

        public final int getHeight() {
            return this.height;
        }

        public final int getWeight() {
            return this.weight;
        }

        public final String getRole() {
            return this.role;
        }

        public final String getRegTime() {
            return this.regTime;
        }

        public final String getLastActive() {
            return this.lastActive;
        }

        public final String getLocation() {
            return this.location;
        }
    }

    /* compiled from: ChatGalleryHook.kt */
    @Metadata(d1 = {"\u0000\"\n\u0002\u0018\u0002\n\u0002\u0010\u0000\n\u0000\n\u0002\u0010\u000e\n\u0002\b\u0012\n\u0002\u0010\u000b\n\u0002\b\u0002\n\u0002\u0010\b\n\u0002\b\u0002\b\u0082\b\u0018\u00002\u00020\u0001B-\u0012\u0006\u0010\u0002\u001a\u00020\u0003\u0012\u0006\u0010\u0004\u001a\u00020\u0003\u0012\u0006\u0010\u0005\u001a\u00020\u0003\u0012\u0006\u0010\u0006\u001a\u00020\u0003\u0012\u0006\u0010\u0007\u001a\u00020\u0003¢\u0006\u0002\u0010\bJ\t\u0010\u000f\u001a\u00020\u0003HÆ\u0003J\t\u0010\u0010\u001a\u00020\u0003HÆ\u0003J\t\u0010\u0011\u001a\u00020\u0003HÆ\u0003J\t\u0010\u0012\u001a\u00020\u0003HÆ\u0003J\t\u0010\u0013\u001a\u00020\u0003HÆ\u0003J;\u0010\u0014\u001a\u00020\u00002\b\b\u0002\u0010\u0002\u001a\u00020\u00032\b\b\u0002\u0010\u0004\u001a\u00020\u00032\b\b\u0002\u0010\u0005\u001a\u00020\u00032\b\b\u0002\u0010\u0006\u001a\u00020\u00032\b\b\u0002\u0010\u0007\u001a\u00020\u0003HÆ\u0001J\u0013\u0010\u0015\u001a\u00020\u00162\b\u0010\u0017\u001a\u0004\u0018\u00010\u0001HÖ\u0003J\t\u0010\u0018\u001a\u00020\u0019HÖ\u0001J\t\u0010\u001a\u001a\u00020\u0003HÖ\u0001R\u0011\u0010\u0004\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\t\u0010\nR\u0011\u0010\u0005\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u000b\u0010\nR\u0011\u0010\u0007\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\f\u0010\nR\u0011\u0010\u0002\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\r\u0010\nR\u0011\u0010\u0006\u001a\u00020\u0003¢\u0006\b\n\u0000\u001a\u0004\b\u000e\u0010\n¨\u0006\u001b"}, d2 = {"Lcom/bood/hook/ChatGalleryHook$InjectedSnapshot;", "", "role", "", "age", "height", "weight", "lastOperate", "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V", "getAge", "()Ljava/lang/String;", "getHeight", "getLastOperate", "getRole", "getWeight", "component1", "component2", "component3", "component4", "component5", "copy", "equals", "", "other", "hashCode", "", "toString", "app_release"}, k = 1, mv = {1, 9, 0}, xi = ConstraintLayout.LayoutParams.Table.LAYOUT_CONSTRAINT_VERTICAL_CHAINSTYLE)
    private static final /* data */ class InjectedSnapshot {
        private final String age;
        private final String height;
        private final String lastOperate;
        private final String role;
        private final String weight;

        public static /* synthetic */ InjectedSnapshot copy$default(InjectedSnapshot injectedSnapshot, String str, String str2, String str3, String str4, String str5, int i, Object obj) {
            if ((i & 1) != 0) {
                str = injectedSnapshot.role;
            }
            if ((i & 2) != 0) {
                str2 = injectedSnapshot.age;
            }
            String str6 = str2;
            if ((i & 4) != 0) {
                str3 = injectedSnapshot.height;
            }
            String str7 = str3;
            if ((i & 8) != 0) {
                str4 = injectedSnapshot.weight;
            }
            String str8 = str4;
            if ((i & 16) != 0) {
                str5 = injectedSnapshot.lastOperate;
            }
            return injectedSnapshot.copy(str, str6, str7, str8, str5);
        }

        /* renamed from: component1, reason: from getter */
        public final String getRole() {
            return this.role;
        }

        /* renamed from: component2, reason: from getter */
        public final String getAge() {
            return this.age;
        }

        /* renamed from: component3, reason: from getter */
        public final String getHeight() {
            return this.height;
        }

        /* renamed from: component4, reason: from getter */
        public final String getWeight() {
            return this.weight;
        }

        /* renamed from: component5, reason: from getter */
        public final String getLastOperate() {
            return this.lastOperate;
        }

        public final InjectedSnapshot copy(String role, String age, String height, String weight, String lastOperate) {
            Intrinsics.checkNotNullParameter(role, "role");
            Intrinsics.checkNotNullParameter(age, "age");
            Intrinsics.checkNotNullParameter(height, "height");
            Intrinsics.checkNotNullParameter(weight, "weight");
            Intrinsics.checkNotNullParameter(lastOperate, "lastOperate");
            return new InjectedSnapshot(role, age, height, weight, lastOperate);
        }

        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof InjectedSnapshot)) {
                return false;
            }
            InjectedSnapshot injectedSnapshot = (InjectedSnapshot) other;
            return Intrinsics.areEqual(this.role, injectedSnapshot.role) && Intrinsics.areEqual(this.age, injectedSnapshot.age) && Intrinsics.areEqual(this.height, injectedSnapshot.height) && Intrinsics.areEqual(this.weight, injectedSnapshot.weight) && Intrinsics.areEqual(this.lastOperate, injectedSnapshot.lastOperate);
        }

        public int hashCode() {
            return (((((((this.role.hashCode() * 31) + this.age.hashCode()) * 31) + this.height.hashCode()) * 31) + this.weight.hashCode()) * 31) + this.lastOperate.hashCode();
        }

        public String toString() {
            return "InjectedSnapshot(role=" + this.role + ", age=" + this.age + ", height=" + this.height + ", weight=" + this.weight + ", lastOperate=" + this.lastOperate + ")";
        }

        public InjectedSnapshot(String role, String age, String height, String weight, String lastOperate) {
            Intrinsics.checkNotNullParameter(role, "role");
            Intrinsics.checkNotNullParameter(age, "age");
            Intrinsics.checkNotNullParameter(height, "height");
            Intrinsics.checkNotNullParameter(weight, "weight");
            Intrinsics.checkNotNullParameter(lastOperate, "lastOperate");
            this.role = role;
            this.age = age;
            this.height = height;
            this.weight = weight;
            this.lastOperate = lastOperate;
        }

        public final String getRole() {
            return this.role;
        }

        public final String getAge() {
            return this.age;
        }

        public final String getHeight() {
            return this.height;
        }

        public final String getWeight() {
            return this.weight;
        }

        public final String getLastOperate() {
            return this.lastOperate;
        }
    }

    @Override // com.bood.hook.BaseHook
    public void init(XC_LoadPackage.LoadPackageParam lpparam) {
        Intrinsics.checkNotNullParameter(lpparam, "lpparam");
        hostClassLoader = lpparam.classLoader;
        hookChatFragment(lpparam);
        hookChattingPresentForRole(lpparam);
    }

    private final void hookChattingPresentForRole(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Method[] declaredMethods = lpparam.classLoader.loadClass(Config.TargetClasses.MSG_CHATTING_FRAGMENT).getDeclaredMethods();
            Intrinsics.checkNotNullExpressionValue(declaredMethods, "getDeclaredMethods(...)");
            for (Method method : declaredMethods) {
                if (method.getParameterTypes().length == 1 && Intrinsics.areEqual(method.getParameterTypes()[0].getName(), "android.os.Message")) {
                    Intrinsics.checkNotNull(method);
                    HookUtilsKt.hookAfter(method, new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.ChatGalleryHook$hookChattingPresentForRole$1$1
                        @Override // kotlin.jvm.functions.Function1
                        public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                            invoke2(methodHookParam);
                            return Unit.INSTANCE;
                        }

                        /* JADX WARN: Removed duplicated region for block: B:34:0x0078 A[Catch: all -> 0x00e3, TryCatch #0 {all -> 0x00e3, blocks: (B:10:0x001c, B:12:0x0020, B:14:0x002a, B:15:0x002e, B:17:0x0038, B:18:0x003c, B:20:0x0046, B:21:0x004a, B:23:0x0055, B:24:0x0059, B:26:0x0063, B:27:0x0066, B:29:0x006c, B:34:0x0078, B:36:0x0088, B:37:0x008d, B:39:0x0092, B:44:0x009e, B:45:0x00a3, B:47:0x00a8, B:52:0x00b4, B:53:0x00b9, B:55:0x00be, B:60:0x00ca, B:61:0x00cf, B:63:0x00d4, B:66:0x00dd), top: B:9:0x001c }] */
                        /* JADX WARN: Removed duplicated region for block: B:44:0x009e A[Catch: all -> 0x00e3, TryCatch #0 {all -> 0x00e3, blocks: (B:10:0x001c, B:12:0x0020, B:14:0x002a, B:15:0x002e, B:17:0x0038, B:18:0x003c, B:20:0x0046, B:21:0x004a, B:23:0x0055, B:24:0x0059, B:26:0x0063, B:27:0x0066, B:29:0x006c, B:34:0x0078, B:36:0x0088, B:37:0x008d, B:39:0x0092, B:44:0x009e, B:45:0x00a3, B:47:0x00a8, B:52:0x00b4, B:53:0x00b9, B:55:0x00be, B:60:0x00ca, B:61:0x00cf, B:63:0x00d4, B:66:0x00dd), top: B:9:0x001c }] */
                        /* JADX WARN: Removed duplicated region for block: B:47:0x00a8 A[Catch: all -> 0x00e3, TryCatch #0 {all -> 0x00e3, blocks: (B:10:0x001c, B:12:0x0020, B:14:0x002a, B:15:0x002e, B:17:0x0038, B:18:0x003c, B:20:0x0046, B:21:0x004a, B:23:0x0055, B:24:0x0059, B:26:0x0063, B:27:0x0066, B:29:0x006c, B:34:0x0078, B:36:0x0088, B:37:0x008d, B:39:0x0092, B:44:0x009e, B:45:0x00a3, B:47:0x00a8, B:52:0x00b4, B:53:0x00b9, B:55:0x00be, B:60:0x00ca, B:61:0x00cf, B:63:0x00d4, B:66:0x00dd), top: B:9:0x001c }] */
                        /* JADX WARN: Removed duplicated region for block: B:52:0x00b4 A[Catch: all -> 0x00e3, TryCatch #0 {all -> 0x00e3, blocks: (B:10:0x001c, B:12:0x0020, B:14:0x002a, B:15:0x002e, B:17:0x0038, B:18:0x003c, B:20:0x0046, B:21:0x004a, B:23:0x0055, B:24:0x0059, B:26:0x0063, B:27:0x0066, B:29:0x006c, B:34:0x0078, B:36:0x0088, B:37:0x008d, B:39:0x0092, B:44:0x009e, B:45:0x00a3, B:47:0x00a8, B:52:0x00b4, B:53:0x00b9, B:55:0x00be, B:60:0x00ca, B:61:0x00cf, B:63:0x00d4, B:66:0x00dd), top: B:9:0x001c }] */
                        /* JADX WARN: Removed duplicated region for block: B:55:0x00be A[Catch: all -> 0x00e3, TryCatch #0 {all -> 0x00e3, blocks: (B:10:0x001c, B:12:0x0020, B:14:0x002a, B:15:0x002e, B:17:0x0038, B:18:0x003c, B:20:0x0046, B:21:0x004a, B:23:0x0055, B:24:0x0059, B:26:0x0063, B:27:0x0066, B:29:0x006c, B:34:0x0078, B:36:0x0088, B:37:0x008d, B:39:0x0092, B:44:0x009e, B:45:0x00a3, B:47:0x00a8, B:52:0x00b4, B:53:0x00b9, B:55:0x00be, B:60:0x00ca, B:61:0x00cf, B:63:0x00d4, B:66:0x00dd), top: B:9:0x001c }] */
                        /* JADX WARN: Removed duplicated region for block: B:60:0x00ca A[Catch: all -> 0x00e3, TryCatch #0 {all -> 0x00e3, blocks: (B:10:0x001c, B:12:0x0020, B:14:0x002a, B:15:0x002e, B:17:0x0038, B:18:0x003c, B:20:0x0046, B:21:0x004a, B:23:0x0055, B:24:0x0059, B:26:0x0063, B:27:0x0066, B:29:0x006c, B:34:0x0078, B:36:0x0088, B:37:0x008d, B:39:0x0092, B:44:0x009e, B:45:0x00a3, B:47:0x00a8, B:52:0x00b4, B:53:0x00b9, B:55:0x00be, B:60:0x00ca, B:61:0x00cf, B:63:0x00d4, B:66:0x00dd), top: B:9:0x001c }] */
                        /* JADX WARN: Removed duplicated region for block: B:63:0x00d4 A[Catch: all -> 0x00e3, TryCatch #0 {all -> 0x00e3, blocks: (B:10:0x001c, B:12:0x0020, B:14:0x002a, B:15:0x002e, B:17:0x0038, B:18:0x003c, B:20:0x0046, B:21:0x004a, B:23:0x0055, B:24:0x0059, B:26:0x0063, B:27:0x0066, B:29:0x006c, B:34:0x0078, B:36:0x0088, B:37:0x008d, B:39:0x0092, B:44:0x009e, B:45:0x00a3, B:47:0x00a8, B:52:0x00b4, B:53:0x00b9, B:55:0x00be, B:60:0x00ca, B:61:0x00cf, B:63:0x00d4, B:66:0x00dd), top: B:9:0x001c }] */
                        /* JADX WARN: Removed duplicated region for block: B:66:0x00dd A[Catch: all -> 0x00e3, TRY_LEAVE, TryCatch #0 {all -> 0x00e3, blocks: (B:10:0x001c, B:12:0x0020, B:14:0x002a, B:15:0x002e, B:17:0x0038, B:18:0x003c, B:20:0x0046, B:21:0x004a, B:23:0x0055, B:24:0x0059, B:26:0x0063, B:27:0x0066, B:29:0x006c, B:34:0x0078, B:36:0x0088, B:37:0x008d, B:39:0x0092, B:44:0x009e, B:45:0x00a3, B:47:0x00a8, B:52:0x00b4, B:53:0x00b9, B:55:0x00be, B:60:0x00ca, B:61:0x00cf, B:63:0x00d4, B:66:0x00dd), top: B:9:0x001c }] */
                        /* JADX WARN: Removed duplicated region for block: B:69:? A[RETURN, SYNTHETIC] */
                        /* renamed from: invoke, reason: avoid collision after fix types in other method */
                        /*
                            Code decompiled incorrectly, please refer to instructions dump.
                            To view partially-correct add '--show-bad-code' argument
                        */
                        public final void invoke2(de.robv.android.xposed.XC_MethodHook.MethodHookParam r8) {
                            /*
                                Method dump skipped, instructions count: 251
                                To view this dump add '--comments-level debug' option
                            */
                            throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.ChatGalleryHook$hookChattingPresentForRole$1$1.invoke2(de.robv.android.xposed.XC_MethodHook$MethodHookParam):void");
                        }
                    });
                }
            }
            XposedBridge.log("llhook-ChatGallery: 无痕角色提取Hook初始化成功");
        } catch (Throwable th) {
            XposedBridge.log("llhook-ChatGallery: 无痕角色提取Hook初始化失败: " + th.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Removed duplicated region for block: B:14:0x0064 A[RETURN, SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:18:0x0070 A[RETURN, SYNTHETIC] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final java.lang.String parseRole(java.lang.String r4) {
        /*
            r3 = this;
            int r0 = r4.hashCode()
            java.lang.String r1 = "1"
            java.lang.String r2 = "0"
            switch(r0) {
                case 48: goto L8b;
                case 49: goto L82;
                case 126: goto L74;
                case 1444: goto L67;
                case 1445: goto L5b;
                case 47602: goto L52;
                case 47607: goto L47;
                case 48563: goto L3e;
                case 1389158: goto L35;
                case 1390119: goto L2b;
                case 1475777: goto L1c;
                case 1475932: goto Ld;
                default: goto Lb;
            }
        Lb:
            goto L93
        Ld:
            java.lang.String r0 = "0.75"
            boolean r0 = r4.equals(r0)
            if (r0 != 0) goto L17
            goto L93
        L17:
            java.lang.String r4 = "偏1"
            goto L93
        L1c:
            java.lang.String r0 = "0.25"
            boolean r0 = r4.equals(r0)
            if (r0 != 0) goto L26
            goto L93
        L26:
            java.lang.String r4 = "偏0"
            goto L93
        L2b:
            java.lang.String r0 = "-2.0"
            boolean r0 = r4.equals(r0)
            if (r0 != 0) goto L64
            goto L93
        L35:
            java.lang.String r0 = "-1.0"
            boolean r0 = r4.equals(r0)
            if (r0 != 0) goto L70
            goto L93
        L3e:
            java.lang.String r0 = "1.0"
            boolean r0 = r4.equals(r0)
            if (r0 != 0) goto L89
            goto L93
        L47:
            java.lang.String r0 = "0.5"
            boolean r1 = r4.equals(r0)
            if (r1 != 0) goto L50
            goto L93
        L50:
            r4 = r0
            goto L93
        L52:
            java.lang.String r0 = "0.0"
            boolean r0 = r4.equals(r0)
            if (r0 != 0) goto L92
            goto L93
        L5b:
            java.lang.String r0 = "-2"
            boolean r0 = r4.equals(r0)
            if (r0 != 0) goto L64
            goto L93
        L64:
            java.lang.String r4 = "side"
            goto L93
        L67:
            java.lang.String r0 = "-1"
            boolean r0 = r4.equals(r0)
            if (r0 != 0) goto L70
            goto L93
        L70:
            java.lang.String r4 = "其他"
            goto L93
        L74:
            java.lang.String r0 = "~"
            boolean r0 = r4.equals(r0)
            if (r0 != 0) goto L7e
            goto L93
        L7e:
            java.lang.String r4 = "保密"
            goto L93
        L82:
            boolean r0 = r4.equals(r1)
            if (r0 != 0) goto L89
            goto L93
        L89:
            r4 = r1
            goto L93
        L8b:
            boolean r0 = r4.equals(r2)
            if (r0 != 0) goto L92
            goto L93
        L92:
            r4 = r2
        L93:
            return r4
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.ChatGalleryHook.parseRole(java.lang.String):java.lang.String");
    }

    private final void hookChatFragment(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class<?> loadClass = lpparam.classLoader.loadClass(Config.TargetClasses.MSG_CHATTING_FRAGMENT);
            Intrinsics.checkNotNull(loadClass);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.ChatGalleryHook$hookChatFragment$1
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onResume"));
                }
            }), ChatGalleryHook$hookChatFragment$2.INSTANCE);
            HookUtilsKt.hookAfter(MethodUtilsKt.findMethod(loadClass, false, new Function1<Method, Boolean>() { // from class: com.bood.hook.ChatGalleryHook$hookChatFragment$3
                @Override // kotlin.jvm.functions.Function1
                public final Boolean invoke(Method findMethod) {
                    Intrinsics.checkNotNullParameter(findMethod, "$this$findMethod");
                    return Boolean.valueOf(Intrinsics.areEqual(findMethod.getName(), "onPause"));
                }
            }), new Function1<XC_MethodHook.MethodHookParam, Unit>() { // from class: com.bood.hook.ChatGalleryHook$hookChatFragment$4
                @Override // kotlin.jvm.functions.Function1
                public /* bridge */ /* synthetic */ Unit invoke(XC_MethodHook.MethodHookParam methodHookParam) {
                    invoke2(methodHookParam);
                    return Unit.INSTANCE;
                }

                /* renamed from: invoke, reason: avoid collision after fix types in other method */
                public final void invoke2(XC_MethodHook.MethodHookParam it) {
                    Set set;
                    Intrinsics.checkNotNullParameter(it, "it");
                    set = ChatGalleryHook.boundViews;
                    set.clear();
                    ChatGalleryHook chatGalleryHook = ChatGalleryHook.INSTANCE;
                    ChatGalleryHook.currentUid = "";
                    ChatGalleryHook chatGalleryHook2 = ChatGalleryHook.INSTANCE;
                    ChatGalleryHook.currentName = "未命名";
                    ChatGalleryHook chatGalleryHook3 = ChatGalleryHook.INSTANCE;
                    ChatGalleryHook.currentRole = "";
                    ChatGalleryHook chatGalleryHook4 = ChatGalleryHook.INSTANCE;
                    ChatGalleryHook.currentAge = "";
                    ChatGalleryHook chatGalleryHook5 = ChatGalleryHook.INSTANCE;
                    ChatGalleryHook.currentHeight = "";
                    ChatGalleryHook chatGalleryHook6 = ChatGalleryHook.INSTANCE;
                    ChatGalleryHook.currentWeight = "";
                    ChatGalleryHook chatGalleryHook7 = ChatGalleryHook.INSTANCE;
                    ChatGalleryHook.currentLastOperate = "";
                    ChatGalleryHook chatGalleryHook8 = ChatGalleryHook.INSTANCE;
                    ChatGalleryHook.currentFragmentInstance = null;
                }
            });
            XposedBridge.log("llhook-ChatGallery: ChatGalleryHook 初始化成功");
        } catch (Throwable th) {
            XposedBridge.log("llhook-ChatGallery: 初始化失败: " + th.getMessage());
        }
    }

    private final String formatLastOperate(String timestamp) {
        try {
            Long longOrNull = StringsKt.toLongOrNull(timestamp);
            String format = (longOrNull == null || longOrNull.longValue() <= 0) ? timestamp : new SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.getDefault()).format(new Date(longOrNull.longValue() * 1000));
            Intrinsics.checkNotNull(format);
            return format;
        } catch (Throwable unused) {
            return timestamp;
        }
    }

    private final boolean isDarkMode(Context context) {
        return (context.getResources().getConfiguration().uiMode & 48) == 32;
    }

    static /* synthetic */ void injectRoleLabel$default(ChatGalleryHook chatGalleryHook, Activity activity, int i, int i2, Object obj) {
        if ((i2 & 2) != 0) {
            i = 0;
        }
        chatGalleryHook.injectRoleLabel(activity, i);
    }

    /* JADX WARN: Removed duplicated region for block: B:108:0x01ba  */
    /* JADX WARN: Removed duplicated region for block: B:111:0x01bf A[SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:114:? A[LOOP:7: B:94:0x0181->B:114:?, LOOP_END, SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:139:0x0213  */
    /* JADX WARN: Removed duplicated region for block: B:142:0x0218 A[SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:145:? A[LOOP:8: B:125:0x01da->B:145:?, LOOP_END, SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:169:0x026b  */
    /* JADX WARN: Removed duplicated region for block: B:172:0x0270 A[SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:175:? A[LOOP:9: B:155:0x0232->B:175:?, LOOP_END, SYNTHETIC] */
    /* JADX WARN: Removed duplicated region for block: B:202:0x02f8 A[Catch: all -> 0x03b2, TryCatch #0 {all -> 0x03b2, blocks: (B:9:0x001d, B:11:0x002a, B:16:0x003b, B:18:0x0046, B:22:0x0052, B:20:0x005a, B:24:0x005d, B:29:0x0064, B:31:0x006c, B:36:0x007b, B:38:0x0086, B:42:0x0092, B:40:0x009a, B:44:0x009d, B:49:0x00a4, B:51:0x00b1, B:53:0x00bc, B:76:0x00f9, B:78:0x00fe, B:80:0x0142, B:81:0x014c, B:83:0x0152, B:87:0x016a, B:91:0x016d, B:93:0x0177, B:94:0x0181, B:96:0x0187, B:98:0x019e, B:100:0x01a4, B:113:0x01c1, B:121:0x01c4, B:124:0x01d0, B:125:0x01da, B:127:0x01e0, B:129:0x01f5, B:131:0x01fb, B:144:0x021a, B:152:0x021d, B:154:0x0228, B:155:0x0232, B:157:0x0238, B:159:0x024d, B:161:0x0253, B:174:0x0272, B:182:0x0275, B:184:0x027f, B:185:0x0289, B:187:0x028f, B:191:0x02a7, B:195:0x02a9, B:197:0x02ec, B:202:0x02f8, B:203:0x02fe, B:205:0x0303, B:210:0x030f, B:211:0x0311, B:213:0x0316, B:218:0x0322, B:219:0x0324, B:221:0x0329, B:226:0x0335, B:227:0x0337, B:229:0x033c, B:234:0x0348, B:235:0x034a, B:240:0x035b, B:250:0x036a, B:254:0x038f), top: B:8:0x001d }] */
    /* JADX WARN: Removed duplicated region for block: B:210:0x030f A[Catch: all -> 0x03b2, TryCatch #0 {all -> 0x03b2, blocks: (B:9:0x001d, B:11:0x002a, B:16:0x003b, B:18:0x0046, B:22:0x0052, B:20:0x005a, B:24:0x005d, B:29:0x0064, B:31:0x006c, B:36:0x007b, B:38:0x0086, B:42:0x0092, B:40:0x009a, B:44:0x009d, B:49:0x00a4, B:51:0x00b1, B:53:0x00bc, B:76:0x00f9, B:78:0x00fe, B:80:0x0142, B:81:0x014c, B:83:0x0152, B:87:0x016a, B:91:0x016d, B:93:0x0177, B:94:0x0181, B:96:0x0187, B:98:0x019e, B:100:0x01a4, B:113:0x01c1, B:121:0x01c4, B:124:0x01d0, B:125:0x01da, B:127:0x01e0, B:129:0x01f5, B:131:0x01fb, B:144:0x021a, B:152:0x021d, B:154:0x0228, B:155:0x0232, B:157:0x0238, B:159:0x024d, B:161:0x0253, B:174:0x0272, B:182:0x0275, B:184:0x027f, B:185:0x0289, B:187:0x028f, B:191:0x02a7, B:195:0x02a9, B:197:0x02ec, B:202:0x02f8, B:203:0x02fe, B:205:0x0303, B:210:0x030f, B:211:0x0311, B:213:0x0316, B:218:0x0322, B:219:0x0324, B:221:0x0329, B:226:0x0335, B:227:0x0337, B:229:0x033c, B:234:0x0348, B:235:0x034a, B:240:0x035b, B:250:0x036a, B:254:0x038f), top: B:8:0x001d }] */
    /* JADX WARN: Removed duplicated region for block: B:213:0x0316 A[Catch: all -> 0x03b2, TryCatch #0 {all -> 0x03b2, blocks: (B:9:0x001d, B:11:0x002a, B:16:0x003b, B:18:0x0046, B:22:0x0052, B:20:0x005a, B:24:0x005d, B:29:0x0064, B:31:0x006c, B:36:0x007b, B:38:0x0086, B:42:0x0092, B:40:0x009a, B:44:0x009d, B:49:0x00a4, B:51:0x00b1, B:53:0x00bc, B:76:0x00f9, B:78:0x00fe, B:80:0x0142, B:81:0x014c, B:83:0x0152, B:87:0x016a, B:91:0x016d, B:93:0x0177, B:94:0x0181, B:96:0x0187, B:98:0x019e, B:100:0x01a4, B:113:0x01c1, B:121:0x01c4, B:124:0x01d0, B:125:0x01da, B:127:0x01e0, B:129:0x01f5, B:131:0x01fb, B:144:0x021a, B:152:0x021d, B:154:0x0228, B:155:0x0232, B:157:0x0238, B:159:0x024d, B:161:0x0253, B:174:0x0272, B:182:0x0275, B:184:0x027f, B:185:0x0289, B:187:0x028f, B:191:0x02a7, B:195:0x02a9, B:197:0x02ec, B:202:0x02f8, B:203:0x02fe, B:205:0x0303, B:210:0x030f, B:211:0x0311, B:213:0x0316, B:218:0x0322, B:219:0x0324, B:221:0x0329, B:226:0x0335, B:227:0x0337, B:229:0x033c, B:234:0x0348, B:235:0x034a, B:240:0x035b, B:250:0x036a, B:254:0x038f), top: B:8:0x001d }] */
    /* JADX WARN: Removed duplicated region for block: B:218:0x0322 A[Catch: all -> 0x03b2, TryCatch #0 {all -> 0x03b2, blocks: (B:9:0x001d, B:11:0x002a, B:16:0x003b, B:18:0x0046, B:22:0x0052, B:20:0x005a, B:24:0x005d, B:29:0x0064, B:31:0x006c, B:36:0x007b, B:38:0x0086, B:42:0x0092, B:40:0x009a, B:44:0x009d, B:49:0x00a4, B:51:0x00b1, B:53:0x00bc, B:76:0x00f9, B:78:0x00fe, B:80:0x0142, B:81:0x014c, B:83:0x0152, B:87:0x016a, B:91:0x016d, B:93:0x0177, B:94:0x0181, B:96:0x0187, B:98:0x019e, B:100:0x01a4, B:113:0x01c1, B:121:0x01c4, B:124:0x01d0, B:125:0x01da, B:127:0x01e0, B:129:0x01f5, B:131:0x01fb, B:144:0x021a, B:152:0x021d, B:154:0x0228, B:155:0x0232, B:157:0x0238, B:159:0x024d, B:161:0x0253, B:174:0x0272, B:182:0x0275, B:184:0x027f, B:185:0x0289, B:187:0x028f, B:191:0x02a7, B:195:0x02a9, B:197:0x02ec, B:202:0x02f8, B:203:0x02fe, B:205:0x0303, B:210:0x030f, B:211:0x0311, B:213:0x0316, B:218:0x0322, B:219:0x0324, B:221:0x0329, B:226:0x0335, B:227:0x0337, B:229:0x033c, B:234:0x0348, B:235:0x034a, B:240:0x035b, B:250:0x036a, B:254:0x038f), top: B:8:0x001d }] */
    /* JADX WARN: Removed duplicated region for block: B:221:0x0329 A[Catch: all -> 0x03b2, TryCatch #0 {all -> 0x03b2, blocks: (B:9:0x001d, B:11:0x002a, B:16:0x003b, B:18:0x0046, B:22:0x0052, B:20:0x005a, B:24:0x005d, B:29:0x0064, B:31:0x006c, B:36:0x007b, B:38:0x0086, B:42:0x0092, B:40:0x009a, B:44:0x009d, B:49:0x00a4, B:51:0x00b1, B:53:0x00bc, B:76:0x00f9, B:78:0x00fe, B:80:0x0142, B:81:0x014c, B:83:0x0152, B:87:0x016a, B:91:0x016d, B:93:0x0177, B:94:0x0181, B:96:0x0187, B:98:0x019e, B:100:0x01a4, B:113:0x01c1, B:121:0x01c4, B:124:0x01d0, B:125:0x01da, B:127:0x01e0, B:129:0x01f5, B:131:0x01fb, B:144:0x021a, B:152:0x021d, B:154:0x0228, B:155:0x0232, B:157:0x0238, B:159:0x024d, B:161:0x0253, B:174:0x0272, B:182:0x0275, B:184:0x027f, B:185:0x0289, B:187:0x028f, B:191:0x02a7, B:195:0x02a9, B:197:0x02ec, B:202:0x02f8, B:203:0x02fe, B:205:0x0303, B:210:0x030f, B:211:0x0311, B:213:0x0316, B:218:0x0322, B:219:0x0324, B:221:0x0329, B:226:0x0335, B:227:0x0337, B:229:0x033c, B:234:0x0348, B:235:0x034a, B:240:0x035b, B:250:0x036a, B:254:0x038f), top: B:8:0x001d }] */
    /* JADX WARN: Removed duplicated region for block: B:226:0x0335 A[Catch: all -> 0x03b2, TryCatch #0 {all -> 0x03b2, blocks: (B:9:0x001d, B:11:0x002a, B:16:0x003b, B:18:0x0046, B:22:0x0052, B:20:0x005a, B:24:0x005d, B:29:0x0064, B:31:0x006c, B:36:0x007b, B:38:0x0086, B:42:0x0092, B:40:0x009a, B:44:0x009d, B:49:0x00a4, B:51:0x00b1, B:53:0x00bc, B:76:0x00f9, B:78:0x00fe, B:80:0x0142, B:81:0x014c, B:83:0x0152, B:87:0x016a, B:91:0x016d, B:93:0x0177, B:94:0x0181, B:96:0x0187, B:98:0x019e, B:100:0x01a4, B:113:0x01c1, B:121:0x01c4, B:124:0x01d0, B:125:0x01da, B:127:0x01e0, B:129:0x01f5, B:131:0x01fb, B:144:0x021a, B:152:0x021d, B:154:0x0228, B:155:0x0232, B:157:0x0238, B:159:0x024d, B:161:0x0253, B:174:0x0272, B:182:0x0275, B:184:0x027f, B:185:0x0289, B:187:0x028f, B:191:0x02a7, B:195:0x02a9, B:197:0x02ec, B:202:0x02f8, B:203:0x02fe, B:205:0x0303, B:210:0x030f, B:211:0x0311, B:213:0x0316, B:218:0x0322, B:219:0x0324, B:221:0x0329, B:226:0x0335, B:227:0x0337, B:229:0x033c, B:234:0x0348, B:235:0x034a, B:240:0x035b, B:250:0x036a, B:254:0x038f), top: B:8:0x001d }] */
    /* JADX WARN: Removed duplicated region for block: B:229:0x033c A[Catch: all -> 0x03b2, TryCatch #0 {all -> 0x03b2, blocks: (B:9:0x001d, B:11:0x002a, B:16:0x003b, B:18:0x0046, B:22:0x0052, B:20:0x005a, B:24:0x005d, B:29:0x0064, B:31:0x006c, B:36:0x007b, B:38:0x0086, B:42:0x0092, B:40:0x009a, B:44:0x009d, B:49:0x00a4, B:51:0x00b1, B:53:0x00bc, B:76:0x00f9, B:78:0x00fe, B:80:0x0142, B:81:0x014c, B:83:0x0152, B:87:0x016a, B:91:0x016d, B:93:0x0177, B:94:0x0181, B:96:0x0187, B:98:0x019e, B:100:0x01a4, B:113:0x01c1, B:121:0x01c4, B:124:0x01d0, B:125:0x01da, B:127:0x01e0, B:129:0x01f5, B:131:0x01fb, B:144:0x021a, B:152:0x021d, B:154:0x0228, B:155:0x0232, B:157:0x0238, B:159:0x024d, B:161:0x0253, B:174:0x0272, B:182:0x0275, B:184:0x027f, B:185:0x0289, B:187:0x028f, B:191:0x02a7, B:195:0x02a9, B:197:0x02ec, B:202:0x02f8, B:203:0x02fe, B:205:0x0303, B:210:0x030f, B:211:0x0311, B:213:0x0316, B:218:0x0322, B:219:0x0324, B:221:0x0329, B:226:0x0335, B:227:0x0337, B:229:0x033c, B:234:0x0348, B:235:0x034a, B:240:0x035b, B:250:0x036a, B:254:0x038f), top: B:8:0x001d }] */
    /* JADX WARN: Removed duplicated region for block: B:234:0x0348 A[Catch: all -> 0x03b2, TryCatch #0 {all -> 0x03b2, blocks: (B:9:0x001d, B:11:0x002a, B:16:0x003b, B:18:0x0046, B:22:0x0052, B:20:0x005a, B:24:0x005d, B:29:0x0064, B:31:0x006c, B:36:0x007b, B:38:0x0086, B:42:0x0092, B:40:0x009a, B:44:0x009d, B:49:0x00a4, B:51:0x00b1, B:53:0x00bc, B:76:0x00f9, B:78:0x00fe, B:80:0x0142, B:81:0x014c, B:83:0x0152, B:87:0x016a, B:91:0x016d, B:93:0x0177, B:94:0x0181, B:96:0x0187, B:98:0x019e, B:100:0x01a4, B:113:0x01c1, B:121:0x01c4, B:124:0x01d0, B:125:0x01da, B:127:0x01e0, B:129:0x01f5, B:131:0x01fb, B:144:0x021a, B:152:0x021d, B:154:0x0228, B:155:0x0232, B:157:0x0238, B:159:0x024d, B:161:0x0253, B:174:0x0272, B:182:0x0275, B:184:0x027f, B:185:0x0289, B:187:0x028f, B:191:0x02a7, B:195:0x02a9, B:197:0x02ec, B:202:0x02f8, B:203:0x02fe, B:205:0x0303, B:210:0x030f, B:211:0x0311, B:213:0x0316, B:218:0x0322, B:219:0x0324, B:221:0x0329, B:226:0x0335, B:227:0x0337, B:229:0x033c, B:234:0x0348, B:235:0x034a, B:240:0x035b, B:250:0x036a, B:254:0x038f), top: B:8:0x001d }] */
    /* JADX WARN: Removed duplicated region for block: B:237:0x0354  */
    /* JADX WARN: Removed duplicated region for block: B:239:0x0359 A[ADDED_TO_REGION] */
    /* JADX WARN: Removed duplicated region for block: B:243:0x0356  */
    /* JADX WARN: Removed duplicated region for block: B:272:0x0435  */
    /* JADX WARN: Removed duplicated region for block: B:274:0x044c  */
    /* JADX WARN: Removed duplicated region for block: B:66:0x00ea A[Catch: all -> 0x00f6, TRY_LEAVE, TryCatch #1 {all -> 0x00f6, blocks: (B:56:0x00ca, B:58:0x00d5, B:59:0x00d9, B:61:0x00de, B:66:0x00ea), top: B:55:0x00ca }] */
    /* JADX WARN: Removed duplicated region for block: B:69:0x00f6 A[SYNTHETIC] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    private final void injectRoleLabel(final android.app.Activity r28, final int r29) {
        /*
            Method dump skipped, instructions count: 1878
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.ChatGalleryHook.injectRoleLabel(android.app.Activity, int):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void injectRoleLabel$lambda$9(Activity activity, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        INSTANCE.injectRoleLabel(activity, i + 1);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void injectRoleLabel$lambda$10(Activity activity, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        INSTANCE.injectRoleLabel(activity, i + 1);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void injectRoleLabel$lambda$11(Activity activity, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        INSTANCE.injectRoleLabel(activity, i + 1);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void injectRoleLabel$lambda$12(Activity activity, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        INSTANCE.injectRoleLabel(activity, i + 1);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void bindLongPressToBtImg(Activity activity) {
        final ViewGroup viewGroup = (ViewGroup) activity.findViewById(android.R.id.content);
        if (viewGroup == null) {
            return;
        }
        View findViewById = viewGroup.findViewById(getResourceIdDynamic(activity, "bt_img", BT_IMG_RES_ID_FALLBACK));
        if (findViewById == null) {
            findViewById = findViewByIdName(viewGroup, "bt_img");
        }
        if (findViewById == null) {
            XposedBridge.log("llhook-ChatGallery: 未找到 bt_img 按钮");
            return;
        }
        Set<View> set = boundViews;
        if (set.contains(findViewById)) {
            return;
        }
        galleryIconVisible = isGalleryVisible(activity);
        findViewById.setOnLongClickListener(new View.OnLongClickListener() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda16
            @Override // android.view.View.OnLongClickListener
            public final boolean onLongClick(View view) {
                boolean bindLongPressToBtImg$lambda$14;
                bindLongPressToBtImg$lambda$14 = ChatGalleryHook.bindLongPressToBtImg$lambda$14(viewGroup, view);
                return bindLongPressToBtImg$lambda$14;
            }
        });
        set.add(findViewById);
        try {
            findViewById.setAlpha(0.85f);
        } catch (Throwable unused) {
        }
        XposedBridge.log("llhook-ChatGallery: bt_img 长按绑定成功(切换🎞), uid=" + currentUid + ", name=" + currentName);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean bindLongPressToBtImg$lambda$14(ViewGroup rootView, View view) {
        Intrinsics.checkNotNullParameter(rootView, "$rootView");
        ChatGalleryHook chatGalleryHook = INSTANCE;
        galleryIconVisible = !galleryIconVisible;
        Context context = view.getContext();
        Intrinsics.checkNotNullExpressionValue(context, "getContext(...)");
        chatGalleryHook.setGalleryVisible(context, galleryIconVisible);
        View findViewWithTag = rootView.findViewWithTag("llhook_camera_icon");
        if (findViewWithTag != null) {
            findViewWithTag.setVisibility(galleryIconVisible ? 0 : 8);
        }
        Toast.makeText(view.getContext(), galleryIconVisible ? "🎞 已开启" : "🎞 已关闭", 0).show();
        return true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void bindLongPressToBtEmotion(Activity activity) {
        final ViewGroup viewGroup = (ViewGroup) activity.findViewById(android.R.id.content);
        if (viewGroup == null) {
            return;
        }
        View findViewById = viewGroup.findViewById(getResourceIdDynamic(activity, "bt_emotion", 2131362640));
        if (findViewById == null) {
            findViewById = findViewByIdName(viewGroup, "bt_emotion");
        }
        if (findViewById == null) {
            XposedBridge.log("llhook-ChatGallery: 未找到 bt_emotion 按钮");
            return;
        }
        Set<View> set = boundViews;
        if (set.contains(findViewById)) {
            return;
        }
        userInfoVisible = isUserInfoVisible(activity);
        findViewById.setOnLongClickListener(new View.OnLongClickListener() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda14
            @Override // android.view.View.OnLongClickListener
            public final boolean onLongClick(View view) {
                boolean bindLongPressToBtEmotion$lambda$15;
                bindLongPressToBtEmotion$lambda$15 = ChatGalleryHook.bindLongPressToBtEmotion$lambda$15(viewGroup, view);
                return bindLongPressToBtEmotion$lambda$15;
            }
        });
        set.add(findViewById);
        try {
            findViewById.setAlpha(0.85f);
        } catch (Throwable unused) {
        }
        XposedBridge.log("llhook-ChatGallery: bt_emotion 长按绑定成功(切换用户信息), uid=" + currentUid + ", name=" + currentName);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean bindLongPressToBtEmotion$lambda$15(ViewGroup rootView, View view) {
        Intrinsics.checkNotNullParameter(rootView, "$rootView");
        ChatGalleryHook chatGalleryHook = INSTANCE;
        userInfoVisible = !userInfoVisible;
        Context context = view.getContext();
        Intrinsics.checkNotNullExpressionValue(context, "getContext(...)");
        chatGalleryHook.setUserInfoVisible(context, userInfoVisible);
        View findViewWithTag = rootView.findViewWithTag("UserInfoTag");
        if (findViewWithTag != null) {
            findViewWithTag.setVisibility(userInfoVisible ? 0 : 8);
        }
        Toast.makeText(view.getContext(), userInfoVisible ? "用户信息已显示" : "用户信息已隐藏", 0).show();
        return true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final void injectCameraIcon(final Activity activity) {
        try {
            ViewGroup viewGroup = (ViewGroup) activity.findViewById(android.R.id.content);
            if (viewGroup == null) {
                return;
            }
            int resourceIdDynamic = getResourceIdDynamic(activity, "ctt_right_collection", 2131363442);
            String str = null;
            View findViewById = resourceIdDynamic != 0 ? viewGroup.findViewById(resourceIdDynamic) : null;
            if (findViewById == null) {
                XposedBridge.log("llhook-ChatGallery: 未找到 ctt_right_collection 按钮");
                return;
            }
            ViewParent parent = findViewById.getParent();
            ViewGroup viewGroup2 = parent instanceof ViewGroup ? (ViewGroup) parent : null;
            if (viewGroup2 == null) {
                ChatGalleryHook chatGalleryHook = this;
                XposedBridge.log("llhook-ChatGallery: 收藏按钮父容器为空");
                return;
            }
            ViewParent parent2 = viewGroup2.getParent();
            ViewGroup viewGroup3 = parent2 instanceof ViewGroup ? (ViewGroup) parent2 : null;
            if (viewGroup3 == null) {
                ChatGalleryHook chatGalleryHook2 = this;
                ViewParent parent3 = viewGroup2.getParent();
                if (parent3 != null) {
                    Intrinsics.checkNotNull(parent3);
                    Class<?> cls = parent3.getClass();
                    if (cls != null) {
                        str = cls.getName();
                    }
                }
                XposedBridge.log("llhook-ChatGallery: 标题栏容器为空: " + str);
                return;
            }
            if (viewGroup3.findViewWithTag("llhook_camera_icon") != null) {
                XposedBridge.log("llhook-ChatGallery: 📷 图标已存在，跳过");
                return;
            }
            int indexOfChild = viewGroup3.indexOfChild(viewGroup2);
            if (indexOfChild < 0) {
                XposedBridge.log("llhook-ChatGallery: 未找到收藏容器在标题栏中的位置");
                return;
            }
            XposedBridge.log("llhook-ChatGallery: 开始注入 📷 图标, collectionContainerClass=" + viewGroup2.getClass().getSimpleName() + ", titleBarClass=" + viewGroup3.getClass().getSimpleName() + ", collectionContainerIndex=" + indexOfChild + ", titleBarChildCount=" + viewGroup3.getChildCount());
            TextView textView = new TextView(activity);
            textView.setTag("llhook_camera_icon");
            textView.setText("🎞");
            textView.setTextSize(20.0f);
            textView.setGravity(17);
            ChatGalleryHook chatGalleryHook3 = INSTANCE;
            textView.setVisibility(chatGalleryHook3.isGalleryVisible(activity) ? 0 : 8);
            textView.setPadding(chatGalleryHook3.dp2px(activity, 6.0f), chatGalleryHook3.dp2px(activity, 6.0f), chatGalleryHook3.dp2px(activity, 6.0f), chatGalleryHook3.dp2px(activity, 6.0f));
            textView.setBackgroundColor(0);
            textView.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda17
                @Override // android.view.View.OnClickListener
                public final void onClick(View view) {
                    ChatGalleryHook.injectCameraIcon$lambda$19$lambda$18(activity, view);
                }
            });
            LinearLayout linearLayout = new LinearLayout(activity);
            linearLayout.setOrientation(0);
            linearLayout.setGravity(16);
            linearLayout.setLayoutParams(viewGroup2.getLayoutParams());
            LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(dp2px(activity, 40.0f), dp2px(activity, 40.0f));
            layoutParams.setMarginEnd(chatGalleryHook3.dp2px(activity, 4.0f));
            viewGroup3.removeViewAt(indexOfChild);
            linearLayout.addView(textView, layoutParams);
            linearLayout.addView(viewGroup2);
            viewGroup3.addView(linearLayout, indexOfChild);
            viewGroup3.requestLayout();
            viewGroup3.invalidate();
            XposedBridge.log("llhook-ChatGallery: 📷 图标注入完成, linearLayoutChildCount=" + linearLayout.getChildCount() + ", titleBarChildCount=" + viewGroup3.getChildCount());
        } catch (Throwable th) {
            XposedBridge.log("llhook-ChatGallery: 注入 📷 图标失败: " + th.getMessage());
            th.printStackTrace();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void injectCameraIcon$lambda$19$lambda$18(Activity activity, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        String str = currentUid;
        String str2 = currentName;
        if ((str.length() == 0) || Intrinsics.areEqual(str, "0")) {
            Toast.makeText(activity, "未找到聊天对象UID", 0).show();
        } else {
            INSTANCE.showSecretGalleryDialog(activity, str, str2);
        }
    }

    private final View findViewByIdName(ViewGroup root, String idName) {
        Context context = root.getContext();
        int identifier = context.getResources().getIdentifier(idName, "id", context.getPackageName());
        if (identifier != 0) {
            return root.findViewById(identifier);
        }
        return findViewByTraversal(root, idName);
    }

    private final View findViewByTraversal(ViewGroup viewGroup, String targetIdName) {
        View findViewByTraversal;
        int childCount = viewGroup.getChildCount();
        for (int i = 0; i < childCount; i++) {
            View childAt = viewGroup.getChildAt(i);
            try {
                if (Intrinsics.areEqual(childAt.getContext().getResources().getResourceEntryName(childAt.getId()), targetIdName)) {
                    return childAt;
                }
            } catch (Throwable unused) {
            }
            if ((childAt instanceof ViewGroup) && (findViewByTraversal = findViewByTraversal((ViewGroup) childAt, targetIdName)) != null) {
                return findViewByTraversal;
            }
        }
        return null;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public final Pair<String, String> extractUidAndName(Object fragmentInstance) {
        String str;
        String str2;
        boolean z;
        String str3 = "";
        String str4 = "未命名";
        try {
            Object callMethod = XposedHelpers.callMethod(fragmentInstance, "getArguments", new Object[0]);
            Bundle bundle = callMethod instanceof Bundle ? (Bundle) callMethod : null;
            if (bundle != null) {
                Iterator it = CollectionsKt.listOf((Object[]) new String[]{"passby_session_id", "sessionId", "session_id", "uid", "target_uid"}).iterator();
                try {
                    while (it.hasNext()) {
                        Object obj = bundle.get((String) it.next());
                        str = obj != null ? obj.toString() : null;
                        String str5 = str;
                        if (str5 != null && str5.length() != 0) {
                            z = false;
                            if (!z || Intrinsics.areEqual(str, "0") || !new Regex("\\d+").matches(str)) {
                            }
                            break;
                        }
                        z = true;
                        if (!z) {
                        }
                    }
                    break;
                    if ((str.length() == 0) || Intrinsics.areEqual(str, "0")) {
                        Iterator<String> it2 = bundle.keySet().iterator();
                        while (it2.hasNext()) {
                            Object obj2 = bundle.get(it2.next());
                            if (obj2 == null || (str2 = obj2.toString()) == null) {
                                str2 = "";
                            }
                            if (new Regex("\\d{5,}").matches(str2)) {
                                str3 = str2;
                                break;
                            }
                        }
                    }
                    str3 = str;
                    String string = bundle.getString("passby_nick_name");
                    if (string == null && (string = bundle.getString("session_name")) == null) {
                        string = bundle.getString("name");
                    }
                    str4 = string == null ? "神秘人" : string;
                } catch (Throwable th) {
                    th = th;
                    str3 = str;
                    XposedBridge.log("llhook-ChatGallery: 提取UID失败: " + th.getMessage());
                    return new Pair<>(str3, str4);
                }
                str = "";
            }
        } catch (Throwable th2) {
            th = th2;
        }
        return new Pair<>(str3, str4);
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Multi-variable type inference failed */
    /* JADX WARN: Removed duplicated region for block: B:19:0x008c  */
    /* JADX WARN: Removed duplicated region for block: B:22:0x008f A[SYNTHETIC] */
    /* JADX WARN: Type inference failed for: r0v14, types: [T, android.app.AlertDialog] */
    /* JADX WARN: Type inference failed for: r1v46, types: [T, android.widget.LinearLayout] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final void showSecretGalleryDialog(final android.app.Activity r26, final java.lang.String r27, final java.lang.String r28) {
        /*
            Method dump skipped, instructions count: 1264
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.ChatGalleryHook.showSecretGalleryDialog(android.app.Activity, java.lang.String, java.lang.String):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showSecretGalleryDialog$lambda$30$lambda$29(final Activity activity, final Ref.ObjectRef dialog, final String uid, final String name, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(dialog, "$dialog");
        Intrinsics.checkNotNullParameter(uid, "$uid");
        Intrinsics.checkNotNullParameter(name, "$name");
        INSTANCE.showPathSelectionDialog(activity, new Function0<Unit>() { // from class: com.bood.hook.ChatGalleryHook$showSecretGalleryDialog$pathBtn$1$2$1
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
                AlertDialog alertDialog = dialog.element;
                if (alertDialog != null) {
                    alertDialog.dismiss();
                }
                ChatGalleryHook.INSTANCE.showSecretGalleryDialog(activity, uid, name);
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showSecretGalleryDialog$lambda$37$lambda$36(final Activity activity, int i, final File userDir, final Ref.ObjectRef dialog, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(userDir, "$userDir");
        Intrinsics.checkNotNullParameter(dialog, "$dialog");
        Activity activity2 = activity;
        DialogTheme.INSTANCE.style(new AlertDialog.Builder(activity2, i).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "选择销毁方式", "请选择本相册的清理范围")).setItems(new String[]{"仅停止自动保存（保留照片）", "彻底销毁（停止保存 + 删除照片）"}, new DialogInterface.OnClickListener() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda13
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i2) {
                ChatGalleryHook.showSecretGalleryDialog$lambda$37$lambda$36$lambda$34(userDir, activity, dialog, dialogInterface, i2);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show());
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Multi-variable type inference failed */
    /* JADX WARN: Removed duplicated region for block: B:22:0x0071 A[Catch: all -> 0x00b2, TryCatch #1 {all -> 0x00b2, blocks: (B:3:0x0012, B:5:0x0021, B:8:0x0029, B:10:0x002f, B:12:0x003a, B:14:0x0042, B:16:0x0051, B:18:0x0060, B:22:0x0071, B:24:0x0074, B:28:0x0077, B:30:0x007c, B:31:0x0082, B:33:0x0088, B:41:0x0092, B:48:0x00a2), top: B:2:0x0012 }] */
    /* JADX WARN: Removed duplicated region for block: B:25:0x0074 A[SYNTHETIC] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public static final void showSecretGalleryDialog$lambda$37$lambda$36$lambda$34(java.io.File r9, android.app.Activity r10, kotlin.jvm.internal.Ref.ObjectRef r11, android.content.DialogInterface r12, int r13) {
        /*
            java.lang.String r12 = "getName(...)"
            java.lang.String r0 = "$userDir"
            kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r9, r0)
            java.lang.String r0 = "$activity"
            kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r10, r0)
            java.lang.String r0 = "$dialog"
            kotlin.jvm.internal.Intrinsics.checkNotNullParameter(r11, r0)
            r0 = 0
            java.io.File r1 = new java.io.File     // Catch: java.lang.Throwable -> Lb2
            java.lang.String r2 = "disable_autosave.jpg"
            r1.<init>(r9, r2)     // Catch: java.lang.Throwable -> Lb2
            boolean r2 = r1.exists()     // Catch: java.lang.Throwable -> Lb2
            r3 = 2
            r4 = 0
            if (r2 != 0) goto L26
            java.lang.String r2 = "disabled"
            kotlin.io.FilesKt.writeText$default(r1, r2, r4, r3, r4)     // Catch: java.lang.Throwable -> Lb2
        L26:
            r1 = 1
            if (r13 != r1) goto La2
            java.io.File[] r9 = r9.listFiles()     // Catch: java.lang.Throwable -> Lb2
            if (r9 == 0) goto L7a
            java.util.ArrayList r13 = new java.util.ArrayList     // Catch: java.lang.Throwable -> Lb2
            r13.<init>()     // Catch: java.lang.Throwable -> Lb2
            java.util.Collection r13 = (java.util.Collection) r13     // Catch: java.lang.Throwable -> Lb2
            int r2 = r9.length     // Catch: java.lang.Throwable -> Lb2
            r5 = r0
        L38:
            if (r5 >= r2) goto L77
            r6 = r9[r5]     // Catch: java.lang.Throwable -> Lb2
            boolean r7 = r6.isFile()     // Catch: java.lang.Throwable -> Lb2
            if (r7 == 0) goto L6e
            java.lang.String r7 = r6.getName()     // Catch: java.lang.Throwable -> Lb2
            kotlin.jvm.internal.Intrinsics.checkNotNullExpressionValue(r7, r12)     // Catch: java.lang.Throwable -> Lb2
            java.lang.String r8 = "disable_autosave"
            boolean r7 = kotlin.text.StringsKt.startsWith$default(r7, r8, r0, r3, r4)     // Catch: java.lang.Throwable -> Lb2
            if (r7 != 0) goto L6e
            java.lang.String r7 = r6.getName()     // Catch: java.lang.Throwable -> Lb2
            kotlin.jvm.internal.Intrinsics.checkNotNullExpressionValue(r7, r12)     // Catch: java.lang.Throwable -> Lb2
            java.lang.String r8 = "deleted_"
            boolean r7 = kotlin.text.StringsKt.startsWith$default(r7, r8, r0, r3, r4)     // Catch: java.lang.Throwable -> Lb2
            if (r7 != 0) goto L6e
            java.lang.String r7 = r6.getName()     // Catch: java.lang.Throwable -> Lb2
            java.lang.String r8 = ".nomedia"
            boolean r7 = r7.equals(r8)     // Catch: java.lang.Throwable -> Lb2
            if (r7 != 0) goto L6e
            r7 = r1
            goto L6f
        L6e:
            r7 = r0
        L6f:
            if (r7 == 0) goto L74
            r13.add(r6)     // Catch: java.lang.Throwable -> Lb2
        L74:
            int r5 = r5 + 1
            goto L38
        L77:
            r4 = r13
            java.util.List r4 = (java.util.List) r4     // Catch: java.lang.Throwable -> Lb2
        L7a:
            if (r4 == 0) goto L92
            java.lang.Iterable r4 = (java.lang.Iterable) r4     // Catch: java.lang.Throwable -> Lb2
            java.util.Iterator r9 = r4.iterator()     // Catch: java.lang.Throwable -> Lb2
        L82:
            boolean r12 = r9.hasNext()     // Catch: java.lang.Throwable -> Lb2
            if (r12 == 0) goto L92
            java.lang.Object r12 = r9.next()     // Catch: java.lang.Throwable -> Lb2
            java.io.File r12 = (java.io.File) r12     // Catch: java.lang.Throwable -> Lb2
            r12.delete()     // Catch: java.lang.Throwable -> L82
            goto L82
        L92:
            r9 = r10
            android.content.Context r9 = (android.content.Context) r9     // Catch: java.lang.Throwable -> Lb2
            java.lang.String r12 = "已彻底销毁，照片已删除！"
            java.lang.CharSequence r12 = (java.lang.CharSequence) r12     // Catch: java.lang.Throwable -> Lb2
            android.widget.Toast r9 = android.widget.Toast.makeText(r9, r12, r0)     // Catch: java.lang.Throwable -> Lb2
            r9.show()     // Catch: java.lang.Throwable -> Lb2
            goto Le8
        La2:
            r9 = r10
            android.content.Context r9 = (android.content.Context) r9     // Catch: java.lang.Throwable -> Lb2
            java.lang.String r12 = "已停止自动保存，照片已保留！"
            java.lang.CharSequence r12 = (java.lang.CharSequence) r12     // Catch: java.lang.Throwable -> Lb2
            android.widget.Toast r9 = android.widget.Toast.makeText(r9, r12, r0)     // Catch: java.lang.Throwable -> Lb2
            r9.show()     // Catch: java.lang.Throwable -> Lb2
            goto Le8
        Lb2:
            r9 = move-exception
            java.lang.String r12 = r9.getMessage()
            java.lang.StringBuilder r13 = new java.lang.StringBuilder
            java.lang.String r1 = "llhook-ChatGallery: 销毁失败: "
            r13.<init>(r1)
            java.lang.StringBuilder r12 = r13.append(r12)
            java.lang.String r12 = r12.toString()
            de.robv.android.xposed.XposedBridge.log(r12)
            android.content.Context r10 = (android.content.Context) r10
            java.lang.String r9 = r9.getMessage()
            java.lang.StringBuilder r12 = new java.lang.StringBuilder
            java.lang.String r13 = "销毁失败: "
            r12.<init>(r13)
            java.lang.StringBuilder r9 = r12.append(r9)
            java.lang.String r9 = r9.toString()
            java.lang.CharSequence r9 = (java.lang.CharSequence) r9
            android.widget.Toast r9 = android.widget.Toast.makeText(r10, r9, r0)
            r9.show()
        Le8:
            T r9 = r11.element
            android.app.AlertDialog r9 = (android.app.AlertDialog) r9
            if (r9 == 0) goto Lf1
            r9.dismiss()
        Lf1:
            return
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.ChatGalleryHook.showSecretGalleryDialog$lambda$37$lambda$36$lambda$34(java.io.File, android.app.Activity, kotlin.jvm.internal.Ref$ObjectRef, android.content.DialogInterface, int):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Multi-variable type inference failed */
    public static final void showSecretGalleryDialog$lambda$43$lambda$42(File userDir, Activity activity, Ref.ObjectRef dialog, View view) {
        Intrinsics.checkNotNullParameter(userDir, "$userDir");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(dialog, "$dialog");
        try {
            File file = new File(userDir, "disable_autosave.jpg");
            if (file.exists()) {
                file.delete();
            }
            File[] listFiles = userDir.listFiles();
            if (listFiles != null) {
                ArrayList arrayList = new ArrayList();
                for (File file2 : listFiles) {
                    String name = file2.getName();
                    Intrinsics.checkNotNullExpressionValue(name, "getName(...)");
                    if (StringsKt.startsWith$default(name, "deleted_", false, 2, (Object) null)) {
                        arrayList.add(file2);
                    }
                }
                Iterator it = arrayList.iterator();
                while (it.hasNext()) {
                    ((File) it.next()).delete();
                }
            }
            Toast.makeText(activity, "已恢复自动入库功能", 0).show();
        } catch (Throwable th) {
            XposedBridge.log("llhook-ChatGallery: 恢复自动入库失败: " + th.getMessage());
            Toast.makeText(activity, "操作失败", 0).show();
        }
        AlertDialog alertDialog = (AlertDialog) dialog.element;
        if (alertDialog != null) {
            alertDialog.dismiss();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showSecretGalleryDialog$lambda$47$lambda$46(Activity activity, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        INSTANCE.showExportImportDialog(activity);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showSecretGalleryDialog$lambda$64$lambda$61$lambda$57(Activity activity, File file, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        ChatGalleryHook chatGalleryHook = INSTANCE;
        Intrinsics.checkNotNull(file);
        chatGalleryHook.showImagePreview(activity, file);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean showSecretGalleryDialog$lambda$64$lambda$61$lambda$60(final Activity activity, int i, final File file, final File userDir, final FrameLayout imgContainer, View view) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(userDir, "$userDir");
        Intrinsics.checkNotNullParameter(imgContainer, "$imgContainer");
        Activity activity2 = activity;
        DialogTheme.INSTANCE.style(new AlertDialog.Builder(activity2, i).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "删除照片", "删除后不再自动重下")).setMessage("确定要删除这张照片吗？").setPositiveButton("删除", new DialogInterface.OnClickListener() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda24
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i2) {
                ChatGalleryHook.showSecretGalleryDialog$lambda$64$lambda$61$lambda$60$lambda$58(file, userDir, imgContainer, activity, dialogInterface, i2);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show());
        return true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showSecretGalleryDialog$lambda$64$lambda$61$lambda$60$lambda$58(File file, File userDir, FrameLayout imgContainer, Activity activity, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(userDir, "$userDir");
        Intrinsics.checkNotNullParameter(imgContainer, "$imgContainer");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        try {
            file.delete();
            new File(userDir, "deleted_" + file.getName()).createNewFile();
            imgContainer.setVisibility(8);
            Toast.makeText(activity, "已删除，不再自动恢复", 0).show();
        } catch (Throwable unused) {
            Toast.makeText(activity, "删除失败", 0).show();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showSecretGalleryDialog$lambda$64$lambda$63(File file, final ImageView imageView) {
        Intrinsics.checkNotNullParameter(imageView, "$imageView");
        ChatGalleryHook chatGalleryHook = INSTANCE;
        Intrinsics.checkNotNull(file);
        final Bitmap thumbnail = chatGalleryHook.getThumbnail(file, MaterialCardViewHelper.DEFAULT_FADE_ANIM_DURATION);
        if (thumbnail != null) {
            mainHandler.post(new Runnable() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda11
                @Override // java.lang.Runnable
                public final void run() {
                    ChatGalleryHook.showSecretGalleryDialog$lambda$64$lambda$63$lambda$62(imageView, thumbnail);
                }
            });
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showSecretGalleryDialog$lambda$64$lambda$63$lambda$62(ImageView imageView, Bitmap bitmap) {
        Intrinsics.checkNotNullParameter(imageView, "$imageView");
        imageView.setImageBitmap(bitmap);
    }

    private final void showPathSelectionDialog(final Activity activity, final Function0<Unit> onPathSet) {
        Activity activity2 = activity;
        boolean isDarkMode = isDarkMode(activity2);
        String customSavePath = Config.INSTANCE.getCustomSavePath(activity2);
        LinearLayout linearLayout = new LinearLayout(activity2);
        linearLayout.setOrientation(1);
        ChatGalleryHook chatGalleryHook = INSTANCE;
        linearLayout.setPadding(chatGalleryHook.dp2px(activity2, 24.0f), chatGalleryHook.dp2px(activity2, 16.0f), chatGalleryHook.dp2px(activity2, 24.0f), chatGalleryHook.dp2px(activity2, 8.0f));
        String str = customSavePath;
        if (str.length() == 0) {
            customSavePath = new File(activity.getExternalFilesDir(null), ".llhook_blued").getAbsolutePath() + "（默认）";
        }
        TextView textView = new TextView(activity2);
        textView.setText("当前路径：" + customSavePath);
        textView.setTextSize(13.0f);
        textView.setTextColor(Color.parseColor(isDarkMode ? "#CCCCCC" : "#666666"));
        textView.setPadding(0, 0, 0, chatGalleryHook.dp2px(activity2, 12.0f));
        linearLayout.addView(textView);
        final EditText editText = new EditText(activity2);
        editText.setHint("/sdcard/Download/蓝照片");
        editText.setText(str);
        editText.setTextSize(14.0f);
        editText.setTextColor(isDarkMode ? -1 : ViewCompat.MEASURED_STATE_MASK);
        editText.setHintTextColor(isDarkMode ? Color.parseColor("#888888") : Color.parseColor("#AAAAAA"));
        editText.setPadding(chatGalleryHook.dp2px(activity2, 12.0f), chatGalleryHook.dp2px(activity2, 10.0f), chatGalleryHook.dp2px(activity2, 12.0f), chatGalleryHook.dp2px(activity2, 10.0f));
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setStroke(2, Color.parseColor(isDarkMode ? "#555555" : "#DDDDDD"));
        gradientDrawable.setCornerRadius(10.0f);
        gradientDrawable.setColor(isDarkMode ? Color.parseColor("#2A2A2A") : -1);
        editText.setBackground(gradientDrawable);
        editText.setLayoutParams(new LinearLayout.LayoutParams(-1, -2));
        linearLayout.addView(editText);
        List<String> listOf = CollectionsKt.listOf("/sdcard/Download/蓝照片");
        TextView textView2 = new TextView(activity2);
        textView2.setText("快捷路径：");
        textView2.setTextSize(12.0f);
        textView2.setTextColor(isDarkMode ? Color.parseColor("#999999") : Color.parseColor("#888888"));
        textView2.setPadding(0, chatGalleryHook.dp2px(activity2, 12.0f), 0, chatGalleryHook.dp2px(activity2, 4.0f));
        linearLayout.addView(textView2);
        for (final String str2 : listOf) {
            TextView textView3 = new TextView(activity2);
            textView3.setText(str2);
            textView3.setTextSize(12.0f);
            textView3.setTextColor(Color.parseColor("#2196F3"));
            ChatGalleryHook chatGalleryHook2 = INSTANCE;
            textView3.setPadding(chatGalleryHook2.dp2px(activity2, 4.0f), chatGalleryHook2.dp2px(activity2, 4.0f), 0, chatGalleryHook2.dp2px(activity2, 4.0f));
            textView3.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda22
                @Override // android.view.View.OnClickListener
                public final void onClick(View view) {
                    ChatGalleryHook.showPathSelectionDialog$lambda$74$lambda$73(editText, str2, view);
                }
            });
            linearLayout.addView(textView3);
        }
        DialogTheme.INSTANCE.style(new AlertDialog.Builder(activity2, isDarkMode ? android.R.style.Theme.DeviceDefault.Dialog.Alert : 0).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "设置照片保存路径", "支持自定义路径或恢复默认")).setView(linearLayout).setPositiveButton("确定", new DialogInterface.OnClickListener() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda26
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i) {
                ChatGalleryHook.showPathSelectionDialog$lambda$75(editText, activity, onPathSet, dialogInterface, i);
            }
        }).setNeutralButton("恢复默认", new DialogInterface.OnClickListener() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda27
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i) {
                ChatGalleryHook.showPathSelectionDialog$lambda$76(activity, onPathSet, dialogInterface, i);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show());
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showPathSelectionDialog$lambda$74$lambda$73(EditText pathInput, String quickPath, View view) {
        Intrinsics.checkNotNullParameter(pathInput, "$pathInput");
        Intrinsics.checkNotNullParameter(quickPath, "$quickPath");
        pathInput.setText(quickPath);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showPathSelectionDialog$lambda$75(EditText pathInput, Activity activity, Function0 onPathSet, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(pathInput, "$pathInput");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(onPathSet, "$onPathSet");
        String obj = StringsKt.trim((CharSequence) pathInput.getText().toString()).toString();
        if (obj.length() > 0) {
            File file = new File(obj);
            try {
                if (!file.exists()) {
                    file.mkdirs();
                }
                if (!file.isDirectory()) {
                    Toast.makeText(activity, "路径无效，无法创建目录", 0).show();
                    return;
                }
                File file2 = new File(file, ".llhook_test");
                file2.createNewFile();
                file2.delete();
                Activity activity2 = activity;
                Config.INSTANCE.setCustomSavePath(obj, activity2);
                rootStorageDir = null;
                ChatSpyHook.INSTANCE.resetStorageDir();
                Toast.makeText(activity2, "保存路径已设置为:\n" + obj, 1).show();
                onPathSet.invoke();
                return;
            } catch (Throwable th) {
                Toast.makeText(activity, "路径无写入权限: " + th.getMessage(), 0).show();
                return;
            }
        }
        Activity activity3 = activity;
        Config.INSTANCE.setCustomSavePath("", activity3);
        rootStorageDir = null;
        ChatSpyHook.INSTANCE.resetStorageDir();
        Toast.makeText(activity3, "已恢复默认路径", 0).show();
        onPathSet.invoke();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showPathSelectionDialog$lambda$76(Activity activity, Function0 onPathSet, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(onPathSet, "$onPathSet");
        Activity activity2 = activity;
        Config.INSTANCE.setCustomSavePath("", activity2);
        rootStorageDir = null;
        ChatSpyHook.INSTANCE.resetStorageDir();
        Toast.makeText(activity2, "已恢复默认路径", 0).show();
        onPathSet.invoke();
    }

    private final File findUserDir(final String uid, String safeName, Context context) {
        File rootStorageDir2 = getRootStorageDir(context);
        if (!rootStorageDir2.exists()) {
            rootStorageDir2.mkdirs();
            ensureNomedia(context);
        }
        File[] listFiles = rootStorageDir2.listFiles(new FileFilter() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda15
            @Override // java.io.FileFilter
            public final boolean accept(File file) {
                boolean findUserDir$lambda$78;
                findUserDir$lambda$78 = ChatGalleryHook.findUserDir$lambda$78(uid, file);
                return findUserDir$lambda$78;
            }
        });
        boolean z = true;
        if (listFiles != null) {
            if (!(listFiles.length == 0)) {
                z = false;
            }
        }
        if (z) {
            return new File(rootStorageDir2, uid + "_" + safeName);
        }
        File file = listFiles[0];
        Intrinsics.checkNotNullExpressionValue(file, "get(...)");
        return file;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean findUserDir$lambda$78(String uid, File file) {
        Intrinsics.checkNotNullParameter(uid, "$uid");
        if (!file.isDirectory()) {
            return false;
        }
        String name = file.getName();
        Intrinsics.checkNotNullExpressionValue(name, "getName(...)");
        return StringsKt.startsWith$default(name, new StringBuilder().append(uid).append("_").toString(), false, 2, (Object) null);
    }

    private final int dp2px(Context context, float dp) {
        return (int) ((dp * context.getResources().getDisplayMetrics().density) + 0.5f);
    }

    private final Bitmap getThumbnail(File file, int reqSize) {
        try {
            BitmapFactory.Options options = new BitmapFactory.Options();
            options.inJustDecodeBounds = true;
            BitmapFactory.decodeFile(file.getAbsolutePath(), options);
            options.inSampleSize = calculateInSampleSize(options, reqSize, reqSize);
            options.inJustDecodeBounds = false;
            return BitmapFactory.decodeFile(file.getAbsolutePath(), options);
        } catch (Throwable unused) {
            return null;
        }
    }

    private final int calculateInSampleSize(BitmapFactory.Options options, int reqWidth, int reqHeight) {
        Pair pair = TuplesKt.to(Integer.valueOf(options.outHeight), Integer.valueOf(options.outWidth));
        int intValue = ((Number) pair.component1()).intValue();
        int intValue2 = ((Number) pair.component2()).intValue();
        int i = 1;
        if (intValue > reqHeight || intValue2 > reqWidth) {
            int i2 = intValue / 2;
            int i3 = intValue2 / 2;
            while (i2 / i >= reqHeight && i3 / i >= reqWidth) {
                i *= 2;
            }
        }
        return i;
    }

    private final void showImagePreview(Activity activity, File file) {
        try {
            boolean isDarkMode = isDarkMode(activity);
            int i = isDarkMode ? android.R.style.Theme.DeviceDefault.Dialog.Alert : 0;
            BitmapFactory.Options options = new BitmapFactory.Options();
            options.inJustDecodeBounds = true;
            BitmapFactory.decodeFile(file.getAbsolutePath(), options);
            options.inSampleSize = calculateInSampleSize(options, 1080, 1920);
            options.inJustDecodeBounds = false;
            final Bitmap decodeFile = BitmapFactory.decodeFile(file.getAbsolutePath(), options);
            ImageView imageView = new ImageView(activity);
            imageView.setImageBitmap(decodeFile);
            imageView.setAdjustViewBounds(true);
            imageView.setLayoutParams(new ViewGroup.LayoutParams(-1, -2));
            ScrollView scrollView = new ScrollView(activity);
            scrollView.setBackgroundColor(isDarkMode ? Color.parseColor("#1A1A1A") : 0);
            scrollView.addView(imageView);
            DialogTheme.INSTANCE.style(new AlertDialog.Builder(activity, i).setCustomTitle(DialogTheme.INSTANCE.titleView(activity, "大图预览", file.getName())).setView(scrollView).setPositiveButton("关闭", new DialogInterface.OnClickListener() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda0
                @Override // android.content.DialogInterface.OnClickListener
                public final void onClick(DialogInterface dialogInterface, int i2) {
                    ChatGalleryHook.showImagePreview$lambda$81(decodeFile, dialogInterface, i2);
                }
            }).show());
        } catch (Throwable unused) {
            Toast.makeText(activity, "无法预览该文件", 0).show();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showImagePreview$lambda$81(Bitmap bitmap, DialogInterface dialogInterface, int i) {
        if (bitmap != null) {
            bitmap.recycle();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Failed to restore switch over string. Please report as a decompilation issue
    java.lang.NullPointerException: Cannot invoke "java.util.List.iterator()" because the return value of "jadx.core.dex.visitors.regions.SwitchOverStringVisitor$SwitchData.getNewCases()" is null
    	at jadx.core.dex.visitors.regions.SwitchOverStringVisitor.restoreSwitchOverString(SwitchOverStringVisitor.java:109)
    	at jadx.core.dex.visitors.regions.SwitchOverStringVisitor.visitRegion(SwitchOverStringVisitor.java:66)
    	at jadx.core.dex.visitors.regions.DepthRegionTraversal.traverseIterativeStepInternal(DepthRegionTraversal.java:77)
    	at jadx.core.dex.visitors.regions.DepthRegionTraversal.traverseIterativeStepInternal(DepthRegionTraversal.java:82)
     */
    /* JADX WARN: Removed duplicated region for block: B:102:0x026e A[Catch: all -> 0x0304, TryCatch #0 {all -> 0x0304, blocks: (B:3:0x000f, B:5:0x0019, B:8:0x0030, B:11:0x004d, B:13:0x0053, B:15:0x005b, B:16:0x0060, B:18:0x0079, B:20:0x007f, B:22:0x0085, B:23:0x008a, B:24:0x0096, B:26:0x009c, B:28:0x00aa, B:29:0x00b1, B:31:0x00b7, B:33:0x00c5, B:35:0x00cb, B:38:0x00f1, B:39:0x00f5, B:41:0x00fa, B:45:0x0108, B:49:0x0114, B:53:0x011d, B:57:0x0126, B:61:0x0132, B:65:0x013b, B:68:0x0148, B:72:0x016e, B:75:0x0188, B:80:0x019f, B:84:0x01de, B:86:0x01e4, B:87:0x01f7, B:95:0x0231, B:97:0x0248, B:99:0x024e, B:100:0x0262, B:102:0x026e, B:104:0x02d3, B:106:0x0283, B:110:0x029c, B:112:0x02a8, B:115:0x02b0, B:135:0x01c7, B:140:0x0155, B:143:0x0161), top: B:2:0x000f }] */
    /* JADX WARN: Removed duplicated region for block: B:106:0x0283 A[Catch: all -> 0x0304, TryCatch #0 {all -> 0x0304, blocks: (B:3:0x000f, B:5:0x0019, B:8:0x0030, B:11:0x004d, B:13:0x0053, B:15:0x005b, B:16:0x0060, B:18:0x0079, B:20:0x007f, B:22:0x0085, B:23:0x008a, B:24:0x0096, B:26:0x009c, B:28:0x00aa, B:29:0x00b1, B:31:0x00b7, B:33:0x00c5, B:35:0x00cb, B:38:0x00f1, B:39:0x00f5, B:41:0x00fa, B:45:0x0108, B:49:0x0114, B:53:0x011d, B:57:0x0126, B:61:0x0132, B:65:0x013b, B:68:0x0148, B:72:0x016e, B:75:0x0188, B:80:0x019f, B:84:0x01de, B:86:0x01e4, B:87:0x01f7, B:95:0x0231, B:97:0x0248, B:99:0x024e, B:100:0x0262, B:102:0x026e, B:104:0x02d3, B:106:0x0283, B:110:0x029c, B:112:0x02a8, B:115:0x02b0, B:135:0x01c7, B:140:0x0155, B:143:0x0161), top: B:2:0x000f }] */
    /* JADX WARN: Removed duplicated region for block: B:119:0x0241  */
    /* JADX WARN: Removed duplicated region for block: B:120:0x021f  */
    /* JADX WARN: Removed duplicated region for block: B:123:0x01b0  */
    /* JADX WARN: Removed duplicated region for block: B:125:0x01b5  */
    /* JADX WARN: Removed duplicated region for block: B:137:0x01b2  */
    /* JADX WARN: Removed duplicated region for block: B:138:0x0198  */
    /* JADX WARN: Removed duplicated region for block: B:139:0x0187  */
    /* JADX WARN: Removed duplicated region for block: B:74:0x0185  */
    /* JADX WARN: Removed duplicated region for block: B:77:0x0195  */
    /* JADX WARN: Removed duplicated region for block: B:89:0x021d  */
    /* JADX WARN: Removed duplicated region for block: B:92:0x0226  */
    /* JADX WARN: Removed duplicated region for block: B:95:0x0231 A[Catch: all -> 0x0304, TryCatch #0 {all -> 0x0304, blocks: (B:3:0x000f, B:5:0x0019, B:8:0x0030, B:11:0x004d, B:13:0x0053, B:15:0x005b, B:16:0x0060, B:18:0x0079, B:20:0x007f, B:22:0x0085, B:23:0x008a, B:24:0x0096, B:26:0x009c, B:28:0x00aa, B:29:0x00b1, B:31:0x00b7, B:33:0x00c5, B:35:0x00cb, B:38:0x00f1, B:39:0x00f5, B:41:0x00fa, B:45:0x0108, B:49:0x0114, B:53:0x011d, B:57:0x0126, B:61:0x0132, B:65:0x013b, B:68:0x0148, B:72:0x016e, B:75:0x0188, B:80:0x019f, B:84:0x01de, B:86:0x01e4, B:87:0x01f7, B:95:0x0231, B:97:0x0248, B:99:0x024e, B:100:0x0262, B:102:0x026e, B:104:0x02d3, B:106:0x0283, B:110:0x029c, B:112:0x02a8, B:115:0x02b0, B:135:0x01c7, B:140:0x0155, B:143:0x0161), top: B:2:0x000f }] */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final void fetchAndShowUserInfoCard(final android.app.Activity r24, final java.lang.Object r25, final java.lang.String r26, java.lang.String r27, final java.lang.String r28, final java.lang.ClassLoader r29) {
        /*
            Method dump skipped, instructions count: 828
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.bood.hook.ChatGalleryHook.fetchAndShowUserInfoCard(android.app.Activity, java.lang.Object, java.lang.String, java.lang.String, java.lang.String, java.lang.ClassLoader):void");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void fetchAndShowUserInfoCard$lambda$83(Activity activity, String uid, CachedUserInfo cachedUserInfo, String token, ClassLoader classLoader, Object obj) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(uid, "$uid");
        Intrinsics.checkNotNullParameter(token, "$token");
        Intrinsics.checkNotNullParameter(classLoader, "$classLoader");
        INSTANCE.showFloatingUserInfoCard(activity, uid, cachedUserInfo, token, classLoader, obj);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void fetchAndShowUserInfoCard$lambda$86(Activity activity, String uid, CachedUserInfo userInfo, String token, ClassLoader classLoader, Object obj) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(uid, "$uid");
        Intrinsics.checkNotNullParameter(userInfo, "$userInfo");
        Intrinsics.checkNotNullParameter(token, "$token");
        Intrinsics.checkNotNullParameter(classLoader, "$classLoader");
        INSTANCE.showFloatingUserInfoCard(activity, uid, userInfo, token, classLoader, obj);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void fetchAndShowUserInfoCard$lambda$87(Activity activity, Throwable e) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(e, "$e");
        Toast.makeText(activity, "获取用户信息失败: " + e.getMessage(), 0).show();
    }

    private final void showFloatingUserInfoCard(final Activity activity, final String uid, final CachedUserInfo userInfo, final String token, final ClassLoader classLoader, final Object fragmentInstance) {
        final ViewGroup viewGroup = (ViewGroup) activity.findViewById(android.R.id.content);
        if (viewGroup == null) {
            return;
        }
        View findViewWithTag = viewGroup.findViewWithTag("UserInfoCard");
        if (findViewWithTag != null) {
            viewGroup.removeView(findViewWithTag);
        }
        Activity activity2 = activity;
        boolean isDarkMode = isDarkMode(activity2);
        int parseColor = Color.parseColor(isDarkMode ? "#E02D2D2D" : "#E0FFFFFF");
        int parseColor2 = Color.parseColor(isDarkMode ? "#80888888" : "#80000000");
        int i = ViewCompat.MEASURED_STATE_MASK;
        int parseColor3 = isDarkMode ? Color.parseColor("#FFFFFF") : -16777216;
        if (isDarkMode) {
            i = Color.parseColor("#D0D0D0");
        }
        int parseColor4 = Color.parseColor(isDarkMode ? "#999999" : "#666666");
        final FrameLayout frameLayout = new FrameLayout(activity2);
        frameLayout.setTag("UserInfoCard");
        frameLayout.setPadding(20, 15, 20, 15);
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setColor(parseColor);
        gradientDrawable.setCornerRadius(15.0f);
        gradientDrawable.setStroke(2, parseColor2);
        frameLayout.setBackground(gradientDrawable);
        FrameLayout.LayoutParams layoutParams = new FrameLayout.LayoutParams(-2, -2);
        layoutParams.gravity = 17;
        frameLayout.setLayoutParams(layoutParams);
        final Ref.FloatRef floatRef = new Ref.FloatRef();
        final Ref.FloatRef floatRef2 = new Ref.FloatRef();
        final Ref.FloatRef floatRef3 = new Ref.FloatRef();
        final Ref.FloatRef floatRef4 = new Ref.FloatRef();
        final Ref.BooleanRef booleanRef = new Ref.BooleanRef();
        frameLayout.setOnTouchListener(new View.OnTouchListener() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda20
            @Override // android.view.View.OnTouchListener
            public final boolean onTouch(View view, MotionEvent motionEvent) {
                boolean showFloatingUserInfoCard$lambda$109$lambda$91;
                showFloatingUserInfoCard$lambda$109$lambda$91 = ChatGalleryHook.showFloatingUserInfoCard$lambda$109$lambda$91(Ref.FloatRef.this, frameLayout, floatRef2, floatRef3, floatRef4, booleanRef, view, motionEvent);
                return showFloatingUserInfoCard$lambda$109$lambda$91;
            }
        });
        LinearLayout linearLayout = new LinearLayout(activity2);
        linearLayout.setOrientation(1);
        linearLayout.setPadding(0, 25, 0, 0);
        TextView textView = new TextView(activity2);
        textView.setText("👤 " + userInfo.getName());
        textView.setTextSize(16.0f);
        textView.setTextColor(parseColor3);
        textView.setPadding(0, 0, 0, 8);
        linearLayout.addView(textView);
        TextView textView2 = new TextView(activity2);
        textView2.setText("📊 " + userInfo.getAge() + "岁 / " + userInfo.getHeight() + "cm / " + userInfo.getWeight() + "kg");
        textView2.setTextSize(13.0f);
        textView2.setTextColor(i);
        textView2.setPadding(0, 0, 0, 5);
        linearLayout.addView(textView2);
        TextView textView3 = new TextView(activity2);
        textView3.setText("⚡ 角色: " + userInfo.getRole());
        textView3.setTextSize(13.0f);
        textView3.setTextColor(i);
        textView3.setPadding(0, 0, 0, 5);
        linearLayout.addView(textView3);
        TextView textView4 = new TextView(activity2);
        textView4.setText("📍 " + userInfo.getLocation());
        textView4.setTextSize(13.0f);
        textView4.setTextColor(i);
        textView4.setPadding(0, 0, 0, 5);
        linearLayout.addView(textView4);
        TextView textView5 = new TextView(activity2);
        textView5.setText("⏰ 活跃: " + userInfo.getLastActive());
        textView5.setTextSize(11.0f);
        textView5.setTextColor(parseColor4);
        textView5.setPadding(0, 0, 0, 10);
        linearLayout.addView(textView5);
        frameLayout.addView(linearLayout);
        LinearLayout linearLayout2 = new LinearLayout(activity2);
        linearLayout2.setOrientation(0);
        FrameLayout.LayoutParams layoutParams2 = new FrameLayout.LayoutParams(-2, -2);
        layoutParams2.gravity = 8388661;
        linearLayout2.setLayoutParams(layoutParams2);
        linearLayout2.setPadding(0, 5, 5, 0);
        TextView textView6 = new TextView(activity2);
        textView6.setText("🔄");
        textView6.setTextSize(18.0f);
        textView6.setPadding(8, 5, 8, 5);
        GradientDrawable gradientDrawable2 = new GradientDrawable();
        gradientDrawable2.setColor(Color.parseColor("#2196F3"));
        gradientDrawable2.setCornerRadius(10.0f);
        textView6.setBackground(gradientDrawable2);
        LinearLayout.LayoutParams layoutParams3 = new LinearLayout.LayoutParams(-2, -2);
        layoutParams3.setMarginEnd(5);
        textView6.setLayoutParams(layoutParams3);
        textView6.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda21
            @Override // android.view.View.OnClickListener
            public final void onClick(View view) {
                ChatGalleryHook.showFloatingUserInfoCard$lambda$109$lambda$108$lambda$103$lambda$102(uid, viewGroup, fragmentInstance, activity, userInfo, token, classLoader, view);
            }
        });
        TextView textView7 = new TextView(activity2);
        textView7.setText("✕");
        textView7.setTextSize(18.0f);
        textView7.setPadding(8, 5, 8, 5);
        GradientDrawable gradientDrawable3 = new GradientDrawable();
        gradientDrawable3.setColor(Color.parseColor("#F44336"));
        gradientDrawable3.setCornerRadius(10.0f);
        textView7.setBackground(gradientDrawable3);
        textView7.setOnClickListener(new View.OnClickListener() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda23
            @Override // android.view.View.OnClickListener
            public final void onClick(View view) {
                ChatGalleryHook.showFloatingUserInfoCard$lambda$109$lambda$108$lambda$107$lambda$106(viewGroup, view);
            }
        });
        linearLayout2.addView(textView6);
        linearLayout2.addView(textView7);
        frameLayout.addView(linearLayout2);
        viewGroup.addView(frameLayout);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean showFloatingUserInfoCard$lambda$109$lambda$91(Ref.FloatRef initialX, FrameLayout this_apply, Ref.FloatRef initialY, Ref.FloatRef initialTouchX, Ref.FloatRef initialTouchY, Ref.BooleanRef isDragging, View view, MotionEvent motionEvent) {
        Intrinsics.checkNotNullParameter(initialX, "$initialX");
        Intrinsics.checkNotNullParameter(this_apply, "$this_apply");
        Intrinsics.checkNotNullParameter(initialY, "$initialY");
        Intrinsics.checkNotNullParameter(initialTouchX, "$initialTouchX");
        Intrinsics.checkNotNullParameter(initialTouchY, "$initialTouchY");
        Intrinsics.checkNotNullParameter(isDragging, "$isDragging");
        int action = motionEvent.getAction();
        if (action == 0) {
            Intrinsics.checkNotNull(this_apply.getLayoutParams(), "null cannot be cast to non-null type android.widget.FrameLayout.LayoutParams");
            initialX.element = ((FrameLayout.LayoutParams) r10).leftMargin;
            Intrinsics.checkNotNull(this_apply.getLayoutParams(), "null cannot be cast to non-null type android.widget.FrameLayout.LayoutParams");
            initialY.element = ((FrameLayout.LayoutParams) r4).topMargin;
            initialTouchX.element = motionEvent.getRawX();
            initialTouchY.element = motionEvent.getRawY();
            isDragging.element = false;
            return true;
        }
        if (action == 2) {
            float rawX = motionEvent.getRawX() - initialTouchX.element;
            float rawY = motionEvent.getRawY() - initialTouchY.element;
            if (Math.abs(rawX) <= 10.0f && Math.abs(rawY) <= 10.0f) {
                return true;
            }
            isDragging.element = true;
            ViewGroup.LayoutParams layoutParams = this_apply.getLayoutParams();
            Intrinsics.checkNotNull(layoutParams, "null cannot be cast to non-null type android.widget.FrameLayout.LayoutParams");
            FrameLayout.LayoutParams layoutParams2 = (FrameLayout.LayoutParams) layoutParams;
            layoutParams2.gravity = 8388659;
            layoutParams2.leftMargin = (int) (initialX.element + rawX);
            layoutParams2.topMargin = (int) (initialY.element + rawY);
            if (layoutParams2.leftMargin < 0) {
                layoutParams2.leftMargin = 0;
            }
            if (layoutParams2.topMargin < 0) {
                layoutParams2.topMargin = 0;
            }
            this_apply.setLayoutParams(layoutParams2);
            return true;
        }
        return isDragging.element;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showFloatingUserInfoCard$lambda$109$lambda$108$lambda$103$lambda$102(final String uid, ViewGroup rootLayout, final Object obj, final Activity activity, final CachedUserInfo userInfo, final String token, final ClassLoader classLoader, View view) {
        Intrinsics.checkNotNullParameter(uid, "$uid");
        Intrinsics.checkNotNullParameter(rootLayout, "$rootLayout");
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(userInfo, "$userInfo");
        Intrinsics.checkNotNullParameter(token, "$token");
        Intrinsics.checkNotNullParameter(classLoader, "$classLoader");
        userInfoCache.remove(uid);
        View findViewWithTag = rootLayout.findViewWithTag("UserInfoCard");
        if (findViewWithTag != null) {
            rootLayout.removeView(findViewWithTag);
        }
        if (obj != null) {
            ThreadsKt.thread$default(false, false, null, null, 0, new Function0<Unit>() { // from class: com.bood.hook.ChatGalleryHook$showFloatingUserInfoCard$card$1$iconRow$1$refreshBtn$1$3$2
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
                    ChatGalleryHook.INSTANCE.fetchAndShowUserInfoCard(activity, obj, uid, userInfo.getName(), token, classLoader);
                }
            }, 31, null);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showFloatingUserInfoCard$lambda$109$lambda$108$lambda$107$lambda$106(ViewGroup rootLayout, View view) {
        Intrinsics.checkNotNullParameter(rootLayout, "$rootLayout");
        View findViewWithTag = rootLayout.findViewWithTag("UserInfoCard");
        if (findViewWithTag != null) {
            rootLayout.removeView(findViewWithTag);
        }
    }

    private final void showExportImportDialog(final Activity activity) {
        Activity activity2 = activity;
        DialogTheme.INSTANCE.style(new AlertDialog.Builder(activity2, isDarkMode(activity2) ? android.R.style.Theme.DeviceDefault.Dialog.Alert : android.R.style.Theme.DeviceDefault.Light.Dialog.Alert).setCustomTitle(DialogTheme.INSTANCE.titleView(activity2, "照片墙 导出 / 导入", "便于跨设备 / 跨账号迁移相册")).setItems(new String[]{"导出照片墙（打包为 ZIP 到下载目录）", "导入照片墙（从 ZIP 恢复）"}, new DialogInterface.OnClickListener() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda25
            @Override // android.content.DialogInterface.OnClickListener
            public final void onClick(DialogInterface dialogInterface, int i) {
                ChatGalleryHook.showExportImportDialog$lambda$110(activity, dialogInterface, i);
            }
        }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show());
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void showExportImportDialog$lambda$110(Activity activity, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        if (i == 0) {
            INSTANCE.exportGalleryToZip(activity);
        } else {
            if (i != 1) {
                return;
            }
            INSTANCE.importGalleryFromZip(activity);
        }
    }

    private final void exportGalleryToZip(Activity activity) {
        Activity activity2 = activity;
        File[] listFiles = getRootStorageDir(activity2).listFiles(new FileFilter() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda18
            @Override // java.io.FileFilter
            public final boolean accept(File file) {
                boolean isDirectory;
                isDirectory = file.isDirectory();
                return isDirectory;
            }
        });
        boolean z = true;
        if (listFiles != null) {
            if (!(listFiles.length == 0)) {
                z = false;
            }
        }
        if (z) {
            Toast.makeText(activity2, "照片墙为空，无需导出", 0).show();
            return;
        }
        Ref.IntRef intRef = new Ref.IntRef();
        Intrinsics.checkNotNull(listFiles);
        for (File file : listFiles) {
            int i = intRef.element;
            File[] listFiles2 = file.listFiles(new FileFilter() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda19
                @Override // java.io.FileFilter
                public final boolean accept(File file2) {
                    boolean exportGalleryToZip$lambda$114$lambda$113;
                    exportGalleryToZip$lambda$114$lambda$113 = ChatGalleryHook.exportGalleryToZip$lambda$114$lambda$113(file2);
                    return exportGalleryToZip$lambda$114$lambda$113;
                }
            });
            intRef.element = i + (listFiles2 != null ? listFiles2.length : 0);
        }
        if (intRef.element == 0) {
            Toast.makeText(activity2, "照片墙没有照片，无需导出", 0).show();
        } else {
            Toast.makeText(activity2, "正在导出 " + intRef.element + " 张照片...", 0).show();
            ThreadsKt.thread$default(false, false, null, null, 0, new ChatGalleryHook$exportGalleryToZip$2(intRef, activity.getApplicationContext(), listFiles), 31, null);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean exportGalleryToZip$lambda$114$lambda$113(File file) {
        if (!file.isFile()) {
            return false;
        }
        String name = file.getName();
        Intrinsics.checkNotNullExpressionValue(name, "getName(...)");
        if (StringsKt.startsWith$default(name, "disable_autosave", false, 2, (Object) null)) {
            return false;
        }
        String name2 = file.getName();
        Intrinsics.checkNotNullExpressionValue(name2, "getName(...)");
        return (StringsKt.startsWith$default(name2, "deleted_", false, 2, (Object) null) || file.getName().equals(".nomedia")) ? false : true;
    }

    private final void importGalleryFromZip(final Activity activity) {
        final List emptyList;
        try {
            File externalStoragePublicDirectory = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS);
            if (externalStoragePublicDirectory.exists() && externalStoragePublicDirectory.isDirectory()) {
                File[] listFiles = externalStoragePublicDirectory.listFiles(new FileFilter() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda28
                    @Override // java.io.FileFilter
                    public final boolean accept(File file) {
                        boolean importGalleryFromZip$lambda$115;
                        importGalleryFromZip$lambda$115 = ChatGalleryHook.importGalleryFromZip$lambda$115(file);
                        return importGalleryFromZip$lambda$115;
                    }
                });
                if (listFiles == null || (emptyList = ArraysKt.sortedWith(listFiles, new Comparator() { // from class: com.bood.hook.ChatGalleryHook$importGalleryFromZip$$inlined$sortedByDescending$1
                    /* JADX WARN: Multi-variable type inference failed */
                    @Override // java.util.Comparator
                    public final int compare(T t, T t2) {
                        return ComparisonsKt.compareValues(Long.valueOf(((File) t2).lastModified()), Long.valueOf(((File) t).lastModified()));
                    }
                })) == null) {
                    emptyList = CollectionsKt.emptyList();
                }
                if (emptyList.isEmpty()) {
                    Toast.makeText(activity, "Downloads 目录中没有找到 chat_gallery_backup_*.zip 文件", 1).show();
                    return;
                }
                List list = emptyList;
                ArrayList arrayList = new ArrayList(CollectionsKt.collectionSizeOrDefault(list, 10));
                Iterator it = list.iterator();
                while (it.hasNext()) {
                    arrayList.add(((File) it.next()).getName());
                }
                DialogTheme.INSTANCE.style(new AlertDialog.Builder(activity, isDarkMode(activity) ? android.R.style.Theme.DeviceDefault.Dialog.Alert : android.R.style.Theme.DeviceDefault.Light.Dialog.Alert).setCustomTitle(DialogTheme.INSTANCE.titleView(activity, "选择要导入的备份", "已按时间倒序排列")).setItems((String[]) arrayList.toArray(new String[0]), new DialogInterface.OnClickListener() { // from class: com.bood.hook.ChatGalleryHook$$ExternalSyntheticLambda29
                    @Override // android.content.DialogInterface.OnClickListener
                    public final void onClick(DialogInterface dialogInterface, int i) {
                        ChatGalleryHook.importGalleryFromZip$lambda$118(activity, emptyList, dialogInterface, i);
                    }
                }).setNegativeButton("取消", (DialogInterface.OnClickListener) null).show());
                return;
            }
            Toast.makeText(activity, "Downloads 目录不存在或无法访问", 0).show();
        } catch (Throwable th) {
            Toast.makeText(activity, "导入失败: " + th.getMessage(), 0).show();
            XposedBridge.log("llhook-ChatGallery: 打开导入列表失败: " + th.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final boolean importGalleryFromZip$lambda$115(File file) {
        if (!file.isFile()) {
            return false;
        }
        String name = file.getName();
        Intrinsics.checkNotNullExpressionValue(name, "getName(...)");
        if (!StringsKt.startsWith$default(name, "chat_gallery_backup_", false, 2, (Object) null)) {
            return false;
        }
        String name2 = file.getName();
        Intrinsics.checkNotNullExpressionValue(name2, "getName(...)");
        return StringsKt.endsWith$default(name2, ".zip", false, 2, (Object) null);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final void importGalleryFromZip$lambda$118(Activity activity, List zipFiles, DialogInterface dialogInterface, int i) {
        Intrinsics.checkNotNullParameter(activity, "$activity");
        Intrinsics.checkNotNullParameter(zipFiles, "$zipFiles");
        ChatGalleryHook chatGalleryHook = INSTANCE;
        Object obj = zipFiles.get(i);
        Intrinsics.checkNotNullExpressionValue(obj, "get(...)");
        chatGalleryHook.handleImportZipFromFile(activity, (File) obj);
    }

    private final void handleImportZipFromFile(Activity activity, File zipFile) {
        Context applicationContext = activity.getApplicationContext();
        Toast.makeText(applicationContext, "正在导入照片墙...", 0).show();
        ThreadsKt.thread$default(false, false, null, null, 0, new ChatGalleryHook$handleImportZipFromFile$1(activity, zipFile, applicationContext), 31, null);
    }

    private final String decryptBluedData(ClassLoader classLoader, String encryptedText) {
        try {
            if (encryptedText.length() == 0) {
                return "";
            }
            Object callStaticMethod = XposedHelpers.callStaticMethod(classLoader.loadClass("com.blued.android.framework.utils.AesCrypto"), "e", new Object[]{encryptedText});
            String str = callStaticMethod instanceof String ? (String) callStaticMethod : null;
            return str == null ? "" : str;
        } catch (Throwable unused) {
            return "";
        }
    }

    private final JSONObject doHttpGet(String urlStr, String token) {
        try {
            URLConnection openConnection = new URL(urlStr).openConnection();
            Intrinsics.checkNotNull(openConnection, "null cannot be cast to non-null type java.net.HttpURLConnection");
            HttpURLConnection httpURLConnection = (HttpURLConnection) openConnection;
            httpURLConnection.setRequestMethod("GET");
            httpURLConnection.setRequestProperty("authorization", token);
            httpURLConnection.setRequestProperty("user-agent", "Mozilla/5.0 (Linux; U; Android 13; ...) Android/300237_0.23.7_2842_0221 app/1");
            httpURLConnection.setConnectTimeout(5000);
            if (httpURLConnection.getResponseCode() == 200) {
                InputStream inputStream = httpURLConnection.getInputStream();
                Intrinsics.checkNotNullExpressionValue(inputStream, "getInputStream(...)");
                Reader inputStreamReader = new InputStreamReader(inputStream, Charsets.UTF_8);
                BufferedReader bufferedReader = inputStreamReader instanceof BufferedReader ? (BufferedReader) inputStreamReader : new BufferedReader(inputStreamReader, 8192);
                try {
                    String readText = TextStreamsKt.readText(bufferedReader);
                    CloseableKt.closeFinally(bufferedReader, null);
                    return new JSONObject(readText);
                } finally {
                }
            }
        } catch (Throwable unused) {
        }
        return null;
    }
}
